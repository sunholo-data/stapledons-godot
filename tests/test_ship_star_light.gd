extends SceneTree
## R1-SHIP-STAR-LIGHT: the ship's star light follows the star the player sees.
## Inputs are recorded sim state (tests/fixtures/system_sol.ndjson) with bodies moved
## in controlled ways; the renderer under test is the real InteriorSky/SystemView.
const StarLight := preload("res://demos/ship_star_light.gd")
const Lighting := preload("res://demos/ship_lighting.gd")
const Camera := preload("res://demos/ship_demo_camera.gd")
const Attitude := preload("res://demos/ship_attitude.gd")
const FIXTURE := "res://tests/fixtures/system_sol.ndjson"
const PX := Vector2i(1280, 720)
var passed := 0
var failures := 0

func check(name: String, ok: bool) -> void:
	if ok: passed += 1
	else: failures += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", name])

func _initialize() -> void: _run.call_deferred()

func fixture_world() -> Dictionary:
	var lines := FileAccess.get_file_as_string(FIXTURE).strip_edges().split("\n")
	var world: Dictionary = JSON.parse_string(lines[1]).changes
	world.system = SimBridge.parse_system(world.system)
	# The recorded epoch has the ship at the Sun's centre. Move the observer to Earth
	# (every rel_km minus Earth's), Earth itself two radii into the night side, and the
	# Sun's illuminance to the sim's 1.27e5 lx x (1 AU / d)^2 (checkSysSunLux).
	var e: Dictionary = body(world, "earth").rel_km.duplicate()
	for b: Dictionary in world.system.bodies:
		b.rel_km = {"x": b.rel_km.x - e.x, "y": b.rel_km.y - e.y, "z": b.rel_km.z - e.z}
	var sun := body(world, "sun")
	var d := sqrt(sun.rel_km.x * sun.rel_km.x + sun.rel_km.y * sun.rel_km.y + sun.rel_km.z * sun.rel_km.z)
	sun.e_v_lux = 1.27e5 * pow(SystemView.AU_KM / d, 2.0)
	var earth := body(world, "earth")
	var r: float = 2.0 * earth.radius_km / d
	earth.rel_km = {"x": -sun.rel_km.x * r, "y": -sun.rel_km.y * r, "z": -sun.rel_km.z * r}
	return world

func body(world: Dictionary, id: String) -> Dictionary:
	for b: Dictionary in world.system.bodies:
		if b.id == id: return b
	return {}

func vec_of(a: PackedFloat64Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func cdist(c: Color, v: Vector3) -> float: return Vector3(c.r, c.g, c.b).distance_to(v)

## The photometric output of a light: its energy x the CIE Y of its (linear) colour.
func light_y(l: Light3D) -> float:
	var c := l.light_color.srgb_to_linear()
	return l.light_energy * StarLight.luminance(Vector3(c.r, c.g, c.b))

## Galactic rel_km for a world (SkyFrame) direction at distance d.
func rel_at(world_dir: Vector3, d_km: float) -> Dictionary:
	var g := SkyFrame.to_galactic64([world_dir.x, world_dir.y, world_dir.z])
	return {"x": g[0] * d_km, "y": g[1] * d_km, "z": g[2] * d_km}

func angle_deg(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(atan2(a.normalized().cross(b.normalized()).length(), a.normalized().dot(b.normalized())))

func _run() -> void:
	var world := fixture_world()
	var sun := body(world, "sun")
	check("fixture carries the Sun as a finite star with e_v_lux near 1.3e5 lx", sun.kind == "star" and sun.e_v_lux > 1.0e5 and sun.e_v_lux < 1.6e5)

	# --- 1. Compressed energy: zero below the floor, monotonic, bounded.
	check("no light at or below the floor, at zero or NaN", StarLight.energy_of(0.0) == 0.0 and StarLight.energy_of(StarLight.LUX_FLOOR) == 0.0 and StarLight.energy_of(1e-6) == 0.0 and StarLight.energy_of(NAN) == 0.0 and StarLight.energy_of(-5.0) == 0.0)
	var monotonic := true
	var bounded := true
	var last := -1.0
	for i in 121:
		var lux := pow(10.0, -2.0 + i * 0.1)
		var e := StarLight.energy_of(lux)
		if e < last: monotonic = false
		if e < 0.0 or e > StarLight.ENERGY_MAX: bounded = false
		last = e
	check("energy is monotonic in illuminance from 1e-2 to 1e10 lx", monotonic)
	check("energy is bounded by ENERGY_MAX", bounded and StarLight.energy_of(1e12) == StarLight.ENERGY_MAX and StarLight.energy_of(StarLight.LUX_FULL) == StarLight.ENERGY_MAX)
	check("energy is logarithmic: one decade below full loses one decade's share", is_equal_approx(StarLight.energy_of(StarLight.LUX_FULL / 10.0), StarLight.ENERGY_MAX * (1.0 - 1.0 / log(StarLight.LUX_FULL / StarLight.LUX_FLOOR) * log(10.0))))
	check("Jupiter-distance sunlight (~4.7e3 lx) is between half and full", StarLight.energy_of(4.7e3) > 0.5 * StarLight.ENERGY_MAX and StarLight.energy_of(4.7e3) < StarLight.ENERGY_MAX)

	# --- 2. Colour by temperature (the renderer's blackbody lookup).
	var trappist := StarLight.colour_of(2566.0, 1.0)
	var aldebaran := StarLight.colour_of(3927.0, 1.0)
	var sol := StarLight.colour_of(Planets.T_SUN, 1.0)
	check("colour is normalised to a unit max channel", is_equal_approx(maxf(sol.x, maxf(sol.y, sol.z)), 1.0) and is_equal_approx(maxf(trappist.x, maxf(trappist.y, trappist.z)), 1.0))
	check("blue/red rises with Teff: TRAPPIST-1 < Aldebaran < Sun", trappist.z / trappist.x < aldebaran.z / aldebaran.x and aldebaran.z / aldebaran.x < sol.z / sol.x)
	check("TRAPPIST-1 light is redder than sunlight", trappist.x >= trappist.z * 2.0 and sol.z / sol.x > 0.6)
	check("Doppler D > 1 blueshifts the light colour (T x D)", StarLight.colour_of(Planets.T_SUN, 1.5).z / StarLight.colour_of(Planets.T_SUN, 1.5).x > sol.z / sol.x)

	# --- 3. Direction = rendered disc direction (rest and moving).
	var host := Node3D.new(); root.add_child(host)
	var rig := Lighting.install(host)
	var star := StarLight.new(); star.install(rig)
	var sky := InteriorSky.new(); root.add_child(sky)
	sky.setup({"position_m": [8, 4.8, 83.7], "forward": [1, 0, 0], "up": [0, 0, 1]}, 78.0, PX, {"stars": false, "background": false, "planet_textures": false, "planet_relativistic": true, "planet_preload": false})
	var near := world.duplicate(true)
	var sun_dir_w := Vector3(0.3, 0.5, -0.81).normalized()
	body(near, "sun").rel_km = rel_at(sun_dir_w, 0.05 * SystemView.AU_KM) # a resolved disc
	sky.apply(near)
	star.update(rig, sky, 0.0, true)
	var sv: SystemView = sky.system_view
	check("the close Sun is a resolved disc", sv.drawn_discs.has("sun"))
	var rest_centre: Vector3 = sv.discs.sun.material_override.get_shader_parameter("centre_w") if sv.discs.has("sun") else Vector3.ZERO
	check("at rest the light's sky direction is the disc centre (< 0.01 deg)", star.source_id == "sun" and angle_deg(star.dir_world, rest_centre) < 0.01)
	var moving := near.duplicate(true)
	moving.ship.beta = 0.6; moving.ship.gamma = 1.25; moving.ship.one_minus_beta = 0.4
	sky.apply(moving); star.update(rig, sky, 0.0, true)
	var app_centre: Vector3 = sv.discs.sun.material_override.get_shader_parameter("apparent_centre_w")
	check("at 0.6c the light follows the aberrated disc centre (< 0.01 deg)", angle_deg(star.dir_world, app_centre) < 0.01)
	# Textbook check on the 1 AU Sun (0.27 deg: the cap centre is the aberrated centre).
	var far := world.duplicate(true)
	body(far, "sun").rel_km = rel_at(sun_dir_w, SystemView.AU_KM)
	far.ship.beta = 0.6; far.ship.gamma = 1.25; far.ship.one_minus_beta = 0.4
	sky.apply(far); star.update(rig, sky, 0.0, true)
	var h := sky.heading_world
	var cos_rest := sun_dir_w.dot(h)
	var cos_app := (cos_rest + 0.6) / (1.0 + 0.6 * cos_rest) # textbook aberration, independent of the package mirror
	var app_deg := rad_to_deg(acos(clampf(star.dir_world.normalized().dot(h), -1.0, 1.0)))
	check("aberration matches cos' = (cos + b)/(1 + b cos) (%.4f vs %.4f deg)" % [app_deg, rad_to_deg(acos(cos_app))], absf(app_deg - rad_to_deg(acos(cos_app))) < 0.02)
	check("the light moved toward the heading under aberration", star.dir_world.normalized().dot(h) > cos_rest + 0.1)
	var d_seen := 1.0 / (1.25 * (1.0 - 0.6 * cos_app))
	check("light Doppler is D = 1/(g(1 - b cos')) at the apparent angle (%.6f vs %.6f)" % [star.target.doppler, d_seen], absf(star.target.doppler - d_seen) < 1e-4)
	# Independent colour check: the shaders' lookup at a hand-computed T x D (textbook D above).
	var lut_hand := Blackbody.lut_rgb(Planets.T_SUN * d_seen)
	lut_hand /= maxf(lut_hand.x, maxf(lut_hand.y, lut_hand.z))
	check("light colour is the blackbody at 5772 K x D(textbook) = %.0f K" % (Planets.T_SUN * d_seen), star.target.colour.distance_to(lut_hand) < 1e-3)

	# Spec check values, stapledons-design physics/relativity-spec.md §2 (Aberration, Doppler)
	# and §7 RS-1: a source at 90 deg (rest frame) seen from 0.9c appears at 25.842 deg;
	# its Doppler factor is D = gamma (1 + b cos 90) = gamma = 2.29416.
	var rs := world.duplicate(true)
	var h0 := sky.heading_world.normalized()
	var side := h0.cross(Vector3.UP if absf(h0.y) < 0.9 else Vector3.RIGHT).normalized()
	body(rs, "sun").rel_km = rel_at(side, SystemView.AU_KM)
	var g09 := 1.0 / sqrt(1.0 - 0.81)
	rs.ship.beta = 0.9; rs.ship.gamma = g09; rs.ship.one_minus_beta = 0.1
	sky.apply(rs); star.update(rig, sky, 0.0, true)
	check("RS-1: the 90 deg Sun at 0.9c lights the ship from 25.842 deg off the heading (%.4f)" % angle_deg(star.dir_world, sky.heading_world), absf(angle_deg(star.dir_world, sky.heading_world) - 25.842) < 0.002)
	check("spec Doppler: D = gamma = 2.29416 for the 90 deg source at 0.9c (%.5f)" % star.target.doppler, absf(star.target.doppler - 2.29416) < 1e-4)
	var rs_rgb := Blackbody.lut_rgb(5772.0 * 2.29416)
	rs_rgb /= maxf(rs_rgb.x, maxf(rs_rgb.y, rs_rgb.z))
	check("spec colour: the light is the blackbody at 5772 x 2.29416 = 13242 K", star.target.colour.distance_to(rs_rgb) < 1e-3)

	# R3-TRUE-PROCESSED (eval B3): the production emitters' received flux at RS-3 / RS-4. The Sun on the
	# heading (D = sqrt 19) and straight astern (D = 0.22942) at 0.9c: the seen illuminance the star light
	# carries is e_v_lux x the package's pointFluxRatio(5772 K, D) (spec §2, Y(D T)/Y(T) / D^2), which a
	# D^2 for 1/D^2 mutation (a factor of 361 at RS-3) cannot pass.
	for row: Array in [["RS-3", 1.0, sqrt(19.0)], ["RS-4", -1.0, 0.22942]]:
		var fx := world.duplicate(true)
		body(fx, "sun").rel_km = rel_at(h0 * float(row[1]), SystemView.AU_KM)
		fx.ship.beta = 0.9; fx.ship.gamma = g09; fx.ship.one_minus_beta = 0.1
		sky.apply(fx)
		var e_sun := {}
		for em: Dictionary in StarLight.emitters(sky):
			if em.id == "sun": e_sun = em
		var e_v: float = body(fx, "sun").e_v_lux
		var want := e_v * Relativity.point_flux_ratio(Planets.T_SUN, float(row[2]))
		check("%s: the production emitter's Doppler factor is %.5f (%.5f)" % [row[0], float(row[2]), float(e_sun.get("doppler", 0.0))], absf(float(e_sun.get("doppler", 0.0)) / float(row[2]) - 1.0) < 1e-4)
		check("%s: the production emitter's seen illuminance is e_v_lux x pointFluxRatio (%s vs %s lx)" % [row[0], String.num_scientific(float(e_sun.get("seen_lux", 0.0))), String.num_scientific(want)], absf(float(e_sun.get("seen_lux", 0.0)) / want - 1.0) < 5e-3)

	# Point-source stars: the renderer draws them in the starfield, whose aberration is
	# Relativity.aberrate (CPU mirror of the shader, `make golden` off-axis cases).
	# The light's apparent_direction must agree, at rest and at 0.9999c.
	for beta in [0.0, 0.9999]:
		var far_stars := world.duplicate(true)
		var sun_row: Dictionary = body(far_stars, "sun")
		body(far_stars, "earth").rel_km = rel_at(Vector3.UP, 1.0e9) # keep the night-side Earth out of these sight lines
		var dirs := {"trappist-1": Vector3(0.2, -0.7, 0.68).normalized(), "aldebaran": Vector3(-0.8, 0.3, -0.52).normalized()}
		for id: String in dirs:
			var row: Dictionary = sun_row.duplicate(true)
			row.id = id; row.name = id
			row["teff_k"] = 2566.0 if id == "trappist-1" else 3927.0
			row.radius_km = 82800.0 if id == "trappist-1" else 3.13e7
			row.rel_km = rel_at(dirs[id], 1000.0 * SystemView.AU_KM)
			row.e_v_lux = 1.0
			far_stars.system.bodies.append(row)
		var g := 1.0 / sqrt((1.0 - beta) * (1.0 + beta)) if beta > 0.0 else 1.0
		far_stars.ship.beta = beta; far_stars.ship.gamma = g; far_stars.ship.one_minus_beta = 1.0 - beta
		sky.apply(far_stars)
		for id: String in dirs:
			var row := body(far_stars, id)
			var mine := vec_of(StarLight.apparent_direction(sv, row.rel_km, row.radius_km))
			var drawn := Relativity.aberrate(dirs[id], sky.heading_world.normalized(), beta)
			check("%s at %.4fc is a point and the light matches the starfield's aberration (%.5f deg)" % [id, beta, angle_deg(mine, drawn)], sv.drawn_points.has(id) and angle_deg(mine, drawn) < 0.01)
	# The resolved Sun near c too.
	var near_fast := near.duplicate(true)
	near_fast.ship.beta = 0.9999; near_fast.ship.gamma = 1.0 / sqrt(0.0001 * 1.9999); near_fast.ship.one_minus_beta = 0.0001
	sky.apply(near_fast); star.update(rig, sky, 0.0, true)
	var fast_centre: Vector3 = sv.discs.sun.material_override.get_shader_parameter("apparent_centre_w") if sv.drawn_discs.has("sun") else Vector3.ZERO
	check("at 0.9999c the light follows the resolved Sun's drawn centre (%.4f deg)" % angle_deg(star.dir_world, fast_centre), sv.drawn_discs.has("sun") and angle_deg(star.dir_world, fast_centre) < 0.01)

	# --- 4. Frame: the light comes from where the Sun is drawn through the bubble.
	var vp := SubViewport.new(); vp.size = PX; vp.own_world_3d = true; root.add_child(vp)
	var cam: Camera3D = Camera.new(); vp.add_child(cam); cam.current = true
	var at_rest := world.duplicate(true)
	var bases := []
	for heading in [[0.0, 0.0, -1.0], [0.6, -0.3, 0.74], [-0.2, 0.95, 0.1]]:
		bases.append(ShipFrame.ship_basis(PackedFloat64Array(heading)))
	var sun_gal := PackedFloat64Array([sun.rel_km.x, sun.rel_km.y, sun.rel_km.z])
	bases.append(Attitude.side_basis(sun_gal)) # the tour's stop attitude toward the Sun
	var e_rel: Dictionary = body(world, "earth").rel_km
	bases.append(Attitude.side_basis(PackedFloat64Array([e_rel.x, e_rel.y, e_rel.z])))
	var worst_px := 0.0
	var mirrored_px := 0.0
	var worst_axis := 0.0
	var all_front := true
	for i in bases.size():
		cam.attitude_basis = bases[i]
		sky.apply(at_rest)
		cam.follow(Vector3(8, 82, -4.8), 0.0, 0.0, 0.0); cam.sync_sky(sky, PX)
		star.update(rig, sky, 0.0, true)
		var d: Vector3 = star.interior_dir
		# Point the eye 12 degrees off the Sun, in two different offsets.
		for off in [Vector2(12, 0), Vector2(-5, 9)]:
			var yaw := atan2(d.z, d.x) + deg_to_rad(off.x)
			var tilt := clampf(rad_to_deg(asin(clampf(d.y, -1, 1))) + off.y, -80.0, 80.0)
			cam.follow(Vector3(8, 82, -4.8), tilt, yaw, 0.0); cam.sync_sky(sky, PX)
			star.update(rig, sky, 0.0, true)
			var sky_px := sky.camera.project(star.dir_world, Vector2(PX))
			var p := cam.global_position + star.interior_dir * 50.0
			if cam.is_position_behind(p) or sky.camera.is_behind(star.dir_world): all_front = false; continue
			var ship_px := cam.unproject_position(p)
			worst_px = maxf(worst_px, sky_px.distance_to(ship_px))
			# Negative control: a mirrored ship axis (the D-28 class of bug) must be caught.
			var bad := cam.global_position + Vector3(star.interior_dir.x, star.interior_dir.y, -star.interior_dir.z) * 50.0
			if not cam.is_position_behind(bad): mirrored_px = maxf(mirrored_px, sky_px.distance_to(cam.unproject_position(bad)))
		var light: DirectionalLight3D = star.light
		worst_axis = maxf(worst_axis, angle_deg(light.global_transform.basis.z, star.interior_dir))
	check("Sun in front of both cameras for every pose", all_front)
	check("ship camera and sky camera put the Sun on the same pixel in 5 attitudes x 2 views (worst %.4f px < 0.5)" % worst_px, worst_px < 0.5)
	check("negative control: a mirrored interior axis is caught: it misses by > 20 px in some pose (max %.1f px)" % mirrored_px, mirrored_px > 20.0)
	check("the DirectionalLight3D shines from the Sun (its +Z is the Sun direction, worst %.4f deg)" % worst_axis, worst_axis < 0.01)
	cam.attitude_basis = bases[0]; cam.follow(Vector3(8, 82, -4.8), 0.0, 0.0, 0.0); cam.sync_sky(sky, PX)

	# --- 5. Energy at Earth, at the ship's key, and the dark cruise. R2-BRIDGE-STYLE S1: the broad
	# key is retired on the bridge only, so these checks keep their form on the lower decks (the
	# Commons, level 1); section 5b checks the bridge (level 0), where the spire keys the deck.
	var has_levels: bool = Lighting.new().has_method("set_level")
	check("the rig switches by level (Lighting.set_level)", has_levels)
	if has_levels: Lighting.set_level(rig, 1)
	sky.apply(at_rest); star.update(rig, sky, 0.0, true)
	var key: DirectionalLight3D = rig.key
	check("at Earth the Sun light is full and shadowed (moody)", is_equal_approx(star.light.light_energy, StarLight.ENERGY_MAX) and star.light.visible and star.light.shadow_enabled)
	check("lower decks: at Earth the broad key sits at its 25%% readability floor and casts no shadow", is_equal_approx(key.light_energy, StarLight.KEY_FLOOR_SHARE * rig.key_base) and not key.shadow_enabled and StarLight.KEY_FLOOR_SHARE == 0.25)
	# Shadow ownership across the whole range: exactly one shadowed directional light.
	var one_owner := true
	var key_floor_ok := true
	var key_monotonic := true
	var key_prev := INF
	var opacity_jump := 0.0
	var op_prev := [1.0, 0.0]
	var levels := at_rest.duplicate(true)
	var lux_earth: float = body(at_rest, "sun").e_v_lux
	for i in 81:
		body(levels, "sun").e_v_lux = pow(10.0, -0.5 + i * 0.08)
		sky.apply(levels); star.update(rig, sky, 0.0, true)
		var casters := int(star.light.shadow_enabled) + int(key.shadow_enabled) + int(rig.fill.shadow_enabled)
		if casters != 1: one_owner = false
		if key.light_energy < StarLight.KEY_FLOOR_SHARE * rig.key_base - 1e-6: key_floor_ok = false
		if key.light_energy > key_prev + 1e-6: key_monotonic = false
		key_prev = key.light_energy
		var key_op: float = key.shadow_opacity if key.shadow_enabled else 0.0
		var star_op: float = star.light.shadow_opacity if star.light.shadow_enabled else 0.0
		opacity_jump = maxf(opacity_jump, maxf(absf(key_op - op_prev[0]), absf(star_op - op_prev[1])))
		op_prev = [key_op, star_op]
	check("lower decks: exactly one shadow-casting directional light from 0.3 lx to 1e6 lx (moody)", one_owner)
	# R2-DECK-LAYOUT §D5a (D-96): the spire is the bridge's own light. It shares the broad key's
	# dimming: full with no star close, never below the floor, monotonic as the star rises; its
	# lamp's glow tracks it; no shadow in DL2; its reach ends above the Commons' deck (57 m).
	var spire: OmniLight3D = rig.get("spire")
	check("the rig has the SpireLight on the mast axis above the bridge deck", spire != null and spire.name == "SpireLight" and is_zero_approx(spire.position.x) and is_zero_approx(spire.position.z) and spire.position.y > 84.0 and spire.position.y < 98.0)
	if spire != null:
		check("the spire's reach ends above the Commons' deck (%.1f m to %.1f m)" % [spire.position.y, spire.position.y - spire.omni_range], spire.position.y - spire.omni_range > 57.5 and spire.omni_range > 20.0)
		var spire_ok := true
		var spire_prev := INF
		var lamp_ok := true
		for i in 81:
			body(levels, "sun").e_v_lux = pow(10.0, -0.5 + i * 0.08)
			sky.apply(levels); star.update(rig, sky, 0.0, true)
			var share: float = key.light_energy / rig.key_base
			if not is_equal_approx(spire.light_energy, rig.spire_base * share) or spire.light_energy > spire_prev + 1e-6 or spire.light_energy < StarLight.KEY_FLOOR_SHARE * rig.spire_base - 1e-6 or spire.shadow_enabled:
				spire_ok = false
			spire_prev = spire.light_energy
			var lamp_mat: StandardMaterial3D = rig.spire_lamp.material_override
			if not is_equal_approx(lamp_mat.emission_energy_multiplier, rig.spire_lamp_base * share):
				lamp_ok = false
		check("the spire light follows the broad key's share: monotonic, never below the floor, no shadow", spire_ok)
		check("the spire lamp's glow tracks the spire light", lamp_ok)
	check("the broad key never drops below its 25% floor and dims monotonically", key_floor_ok and key_monotonic)
	check("the shadow handover is continuous (max opacity step %.3f per 0.08 decade < 0.2)" % opacity_jump, opacity_jump < 0.2)
	body(levels, "sun").e_v_lux = lux_earth
	check("star and key share two shadow zones, the near one 40 m deep (no cut across the deck)", [star.light, key].all(func(l: DirectionalLight3D) -> bool: return l.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and is_equal_approx(l.directional_shadow_split_1 * l.directional_shadow_max_distance, 40.0)))
	check("the shadow bias is the tuned ship key's", star.light.shadow_bias == key.shadow_bias and star.light.shadow_normal_bias == key.shadow_normal_bias)
	var dark := world.duplicate(true)
	for b: Dictionary in dark.system.bodies:
		var r: Dictionary = b.rel_km
		var s := 2.5e8 # interstellar: the system ~1.7 light-years away
		b.rel_km = {"x": r.x * s, "y": r.y * s, "z": r.z * s}
		b.e_v_lux = b.e_v_lux / (s * s)
	sky.apply(dark); star.update(rig, sky, 0.0, true)
	check("interstellar cruise: no star light (below the floor)", star.light.light_energy == 0.0 and not star.light.visible and not star.light.shadow_enabled)
	check("lower decks: interstellar cruise: the moody broad key is fully restored", is_equal_approx(key.light_energy, rig.key_base) and key.shadow_enabled)
	check("interstellar cruise: the spire is the bridge's key at full (§D5a)", rig.has("spire") and is_equal_approx(rig.spire.light_energy, rig.spire_base) and rig.spire_base > 0.0 and rig.spire.visible)

	# --- 5b. The bridge (R2-BRIDGE-STYLE S1, AC1): the broad key retired, the spire keys the deck in
	# deep space with the shadow (the mast a non-caster while it does), the star takes over near a
	# star, and exactly one of spire and star holds a shadow map, with a continuous handover.
	if has_levels:
		var spire_b: OmniLight3D = rig.spire
		var mast := MeshInstance3D.new(); mast.name = "spire_needle"; mast.mesh = BoxMesh.new(); host.add_child(mast)
		Lighting.set_mast(rig, [mast])
		Lighting.set_level(rig, 0)
		check("set_level: level 0 is the bridge, level 1 is not", rig.bridge == true)
		sky.apply(dark); star.update(rig, sky, 0.0, true)
		check("bridge, no star close: the broad key is off (0, hidden, no shadow)", key.light_energy == 0.0 and not key.visible and not key.shadow_enabled)
		check("bridge, no star close: the spire is at spire_base and holds the only shadow (cube map, soft)", is_equal_approx(spire_b.light_energy, rig.spire_base) and spire_b.shadow_enabled and is_equal_approx(spire_b.shadow_opacity, 1.0) and spire_b.omni_shadow_mode == OmniLight3D.SHADOW_CUBE and spire_b.shadow_blur > 1.0 and not star.light.shadow_enabled and not rig.fill.shadow_enabled)
		check("bridge, no star close: the mast does not cast the spire's shadow", mast.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		sky.apply(at_rest); star.update(rig, sky, 0.0, true)
		check("bridge, at Earth: the key is 0, the spire sits at its floor, the star holds the shadow and the mast casts it", key.light_energy == 0.0 and is_equal_approx(spire_b.light_energy, StarLight.KEY_FLOOR_SHARE * rig.spire_base) and not spire_b.shadow_enabled and star.light.shadow_enabled and mast.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		var owner_ok := true
		var key_zero := true
		var share_ok := true
		var mast_ok := true
		var jump := 0.0
		var prev_op := [1.0, 0.0]
		var prev_e := INF
		for i in 81:
			body(levels, "sun").e_v_lux = pow(10.0, -0.5 + i * 0.08)
			sky.apply(levels); star.update(rig, sky, 0.0, true)
			var lvl: float = star.energy / StarLight.ENERGY_MAX
			if int(star.light.shadow_enabled) + int(spire_b.shadow_enabled) + int(key.shadow_enabled) + int(rig.fill.shadow_enabled) != 1: owner_ok = false
			if key.light_energy != 0.0 or key.visible: key_zero = false
			var want: float = rig.spire_base * maxf(StarLight.KEY_FLOOR_SHARE, 1.0 - lvl)
			if not is_equal_approx(spire_b.light_energy, want) or spire_b.light_energy > prev_e + 1e-6: share_ok = false
			prev_e = spire_b.light_energy
			if (mast.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON) != star.light.shadow_enabled: mast_ok = false
			var sp_op: float = spire_b.shadow_opacity if spire_b.shadow_enabled else 0.0
			var st_op: float = star.light.shadow_opacity if star.light.shadow_enabled else 0.0
			jump = maxf(jump, maxf(absf(sp_op - prev_op[0]), absf(st_op - prev_op[1])))
			prev_op = [sp_op, st_op]
		body(levels, "sun").e_v_lux = lux_earth
		check("bridge: exactly one shadow owner among spire and star from 0.3 lx to 1e6 lx", owner_ok)
		check("bridge: the broad key is 0 at every level", key_zero)
		check("bridge: the spire takes the key's share rule (monotonic, never below the floor)", share_ok)
		check("bridge: the mast casts only while the star holds the shadow", mast_ok)
		check("bridge: the spire-to-star shadow handover is continuous (max opacity step %.3f < 0.2)" % jump, jump < 0.2)
		# The ramp's boundaries, set directly: level 0, HANDOVER - eps, HANDOVER, 2 x HANDOVER, 1.
		var hh := StarLight.SHADOW_HANDOVER
		var bounds := []
		for lv: float in [0.0, hh - 1e-3, hh, 2.0 * hh, 1.0]:
			star.energy = lv * StarLight.ENERGY_MAX
			star.apply_rig(rig)
			bounds.append([spire_b.shadow_enabled, spire_b.shadow_opacity if spire_b.shadow_enabled else 0.0, star.light.shadow_enabled, star.light.shadow_opacity if star.light.shadow_enabled else 0.0])
		var b_ok: bool = bounds[0][0] and is_equal_approx(bounds[0][1], 1.0) and not bounds[0][2] \
			and bounds[1][0] and bounds[1][1] > 0.0 and bounds[1][1] < 0.01 and not bounds[1][2] \
			and not bounds[2][0] and bounds[2][2] and is_zero_approx(bounds[2][3]) \
			and bounds[3][2] and is_equal_approx(bounds[3][3], 1.0) and not bounds[3][0] \
			and bounds[4][2] and is_equal_approx(bounds[4][3], 1.0) and not bounds[4][0]
		check("bridge: the handover ramp's boundaries (0, H-eps, H, 2H, 1): %s" % [bounds], b_ok)
		var amb_bridge: float = rig.environment.ambient_light_energy
		Lighting.set_level(rig, 1)
		check("set_level(1): the lower decks get the broad key back and the spire gives up the shadow", rig.bridge == false and key.light_energy > 0.0 and not spire_b.shadow_enabled and mast.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		check("the bridge's ambient floor is raised (%.3f) and the lower decks keep theirs (%.3f)" % [amb_bridge, rig.environment.ambient_light_energy], is_equal_approx(amb_bridge, rig.ambient_base * Lighting.BRIDGE_AMBIENT_GAIN) and is_equal_approx(rig.environment.ambient_light_energy, rig.ambient_base) and Lighting.BRIDGE_AMBIENT_GAIN > 1.0)
		Lighting.set_level(rig, 0)
		sky.apply(dark); star.update(rig, sky, 0.0, true)
		check("bridge: interstellar cruise: the spire is at spire_base (the key stays retired)", is_equal_approx(spire_b.light_energy, rig.spire_base) and key.light_energy == 0.0)
		Lighting.set_level(rig, 1)
	var empty := world.duplicate(true); empty.erase("system")
	sky.apply(empty); star.update(rig, sky, 0.0, true)
	check("a world without a system section gives no star light", star.light.light_energy == 0.0 and star.source_id == "")

	# --- 6. Smooth transitions: energy, colour and direction never pop.
	sky.apply(at_rest); star.update(rig, sky, 0.0, true)
	sky.apply(dark)
	var max_step := 0.0
	var e_prev: float = star.light.light_energy
	for f in 240:
		star.update(rig, sky, 1.0 / 60.0)
		max_step = maxf(max_step, absf(star.light.light_energy - e_prev)); e_prev = star.light.light_energy
	check("leaving the Sun fades out over frames (max %.3f per 60 Hz frame < 4%% of max)" % max_step, max_step < 0.04 * StarLight.ENERGY_MAX and max_step > 0.0)
	check("after 4 s the fade has settled to the dark cruise", star.light.light_energy < 0.01 * StarLight.ENERGY_MAX)
	sky.apply(at_rest); star.update(rig, sky, 0.0, true)
	var jumped := at_rest.duplicate(true)
	var cur := vec_of(Planets.world_of(sun.rel_km)).normalized()
	var rotated := cur.rotated(Vector3.UP.cross(cur).normalized(), deg_to_rad(40.0))
	body(jumped, "sun").rel_km = rel_at(rotated, Planets.length64(Planets.world_of(sun.rel_km)))
	sky.apply(jumped)
	var max_turn := 0.0
	var d_prev := star.dir_world
	for f in 240:
		star.update(rig, sky, 1.0 / 60.0)
		max_turn = maxf(max_turn, angle_deg(d_prev, star.dir_world)); d_prev = star.dir_world
	check("a 40 deg jump (skip stage) turns the light smoothly (max %.2f deg/frame < 2)" % max_turn, max_turn < 2.0 and max_turn > 0.0)
	check("and it converges on the new Sun direction", angle_deg(star.dir_world, rotated) < 0.1)

	# --- 7. No flicker when two stars are nearly equal (alpha Cen-like pair).
	var pair := at_rest.duplicate(true)
	var twin: Dictionary = body(pair, "sun").duplicate(true)
	twin.id = "twin"; twin.name = "Twin"; twin["teff_k"] = 5231.0
	twin.rel_km = rel_at(rotated, Planets.length64(Planets.world_of(sun.rel_km)))
	pair.system.bodies.append(twin)
	sky.apply(pair); star.update(rig, sky, 0.0, true)
	var first: String = star.source_id
	var switches := 0
	for f in 120:
		var wobble := 1.0 + (0.08 if f % 2 == 0 else -0.08)
		body(pair, "twin").e_v_lux = body(pair, "sun").e_v_lux * wobble
		sky.apply(pair); star.update(rig, sky, 1.0 / 60.0)
		if star.source_id != first: switches += 1; first = star.source_id
	check("a near-equal pair (+-8%% alternating) never switches the dominant star (%d switches)" % switches, switches == 0)
	body(pair, "twin").e_v_lux = body(pair, "sun").e_v_lux * 4.0
	sky.apply(pair); star.update(rig, sky, 1.0 / 60.0)
	check("a clearly brighter star takes over", star.source_id == "twin")

	# --- 8. Eclipse: a body on the line of sight blocks the light.
	var eclipse := at_rest.duplicate(true)
	body(eclipse, "earth").rel_km = rel_at(cur, 50000.0)
	sky.apply(eclipse); star.update(rig, sky, 0.0, true)
	check("Earth in front of the Sun: the transmitted illuminance is zero, no light", star.target.transmission == 0.0 and star.light.light_energy == 0.0)

	# --- 9. Labels: what is physical and what is not.
	sky.apply(at_rest); star.update(rig, sky, 0.0, true)
	var m: Dictionary = Lighting.manifest(rig)
	check("manifest names the source star and its seen illuminance", m.star_light.source == "sun" and m.star_light.seen_lux > 1.0e5)
	check("manifest says the brightness is log-compressed and not physical", str(m.star_light.brightness).contains("log") and str(m.star_light.brightness).contains("not physical"))
	check("manifest says direction and colour are physical", str(m.star_light.direction).contains("aberrated") and str(m.star_light.colour).contains("Doppler"))
	check("HUD line labels the compression", star.hud_line().contains("compressed") and star.hud_line().contains("Sun"))
	Lighting.apply(rig, "moody_no_shadows"); star.update(rig, sky, 0.0, true)
	check("the shadow-disabled profile also disables star shadows", not star.light.shadow_enabled and star.light.visible)
	if has_levels:
		Lighting.set_level(rig, 0); sky.apply(dark); star.update(rig, sky, 0.0, true)
		check("the shadow-disabled profile also disables the spire's shadow on the bridge", not rig.spire.shadow_enabled and rig.spire.visible)
		Lighting.set_level(rig, 1); sky.apply(at_rest); star.update(rig, sky, 0.0, true)
	Lighting.apply(rig, "moody"); star.update(rig, sky, 0.0, true)

	# --- 11. R3-TRUE-PROCESSED: True is physical (design r3/true-processed-fixes.md D2.3). The star's
	# energy is linear in the seen illuminance, the ship's lamps keep their own, the deck is exposed for
	# the eye adapted to it, the star's bounce fills the shadows; Processed is everything above.
	check("a bare StarLight is Processed (today's numbers)", StarLight.new().mode == "processed")
	var spire_lin := Lighting.SPIRE_COLOUR.srgb_to_linear()
	check("the calibration is photometric (eval B7): SPIRE_Y is Y(SPIRE_COLOUR) linear and SPIRE_BASE_ENERGY the rig's", absf(StarLight.SPIRE_Y - StarLight.luminance(Vector3(spire_lin.r, spire_lin.g, spire_lin.b))) < 1e-7 and StarLight.SPIRE_BASE_ENERGY == Lighting.SPIRE_BASE)
	check("LUX_PER_ENERGY = 80 lx / (8 x Y(spire)) = 15.0185 lx per photometric unit (Mark's 80 lx)", absf(StarLight.LUX_PER_ENERGY - 80.0 / (8.0 * StarLight.SPIRE_Y)) < 1e-12 and absf(StarLight.LUX_PER_ENERGY - 15.0185452867) < 1e-6)
	check("True energy is linear: the Sun at 1 AU, 1.27e5 lx -> 1.27e5 / 15.0185 photometric", is_equal_approx(StarLight.true_energy(1.27e5), 1.27e5 / StarLight.LUX_PER_ENERGY))
	check("True energy follows the inverse square: 1 AU / 5.2 AU = 27.04", is_equal_approx(StarLight.true_energy(1.27e5) / StarLight.true_energy(1.27e5 / (5.2 * 5.2)), 27.04))
	check("True energy is zero for none, negative or NaN", StarLight.true_energy(0.0) == 0.0 and StarLight.true_energy(-3.0) == 0.0 and StarLight.true_energy(NAN) == 0.0)
	check("the eye meter's weight: 1 overhead, 1/2 level, 0.225 at y -0.1, 0 below -0.2", is_equal_approx(StarLight.meter_weight(1.0), 1.0) and is_equal_approx(StarLight.meter_weight(0.0), 0.5) and is_equal_approx(StarLight.meter_weight(-0.1), 0.225) and StarLight.meter_weight(-0.3) == 0.0 and StarLight.meter_weight(-1.0) == 0.0)
	check("the meter is continuous across the deck plane", absf(StarLight.meter_weight(1e-6) - StarLight.meter_weight(-1e-6)) < 1e-5)
	check("deck exposure, the Sun overhead at 1 AU, spire-lit bridge (80 lx): 1/1588.5", is_equal_approx(StarLight.deck_exposure(80.0, 1.27e5, 1.0), 80.0 / 127080.0))
	check("deck exposure, the Sun level with the deck at 1 AU: about 1/795", absf(1.0 / StarLight.deck_exposure(80.0, 1.27e5, 0.0) - 794.75) < 1e-6)
	check("deck exposure is 1 with no star, and never above 1", StarLight.deck_exposure(80.0, 0.0, 1.0) == 1.0 and StarLight.deck_exposure(80.0, 5.0, -0.5) == 1.0)
	check("the share of the direct light: 1.27e5 lx against 80 lx = 0.99937", absf(StarLight.share_of(80.0, 1.27e5) - 127000.0 / 127080.0) < 1e-12)
	# D2.4's table: star : lamps at the bridge's 80 lx (independent of direction at rest, D = 1).
	for row: Array in [[1.0, 1587.5], [5.2, 58.71], [9.6, 17.22], [30.0, 1.764]]:
		var e_au := 1.27e5 / (float(row[0]) * float(row[0]))
		check("D2.4: at %s AU the Sun is %s x the bridge's lamps" % [row[0], row[1]], absf(e_au / 80.0 / float(row[1]) - 1.0) < 2e-3)
	if has_levels:
		var env: Environment = rig.environment
		Lighting.set_level(rig, 0)
		star.set_mode("true")
		check("set_mode switches the setting", star.mode == "true")
		sky.apply(at_rest); star.update(rig, sky, 0.0, true)
		var e_seen: float = star.target.seen_lux
		var e_ship := StarLight.ship_lux(rig)
		var y := star.interior_dir.y
		check("bridge lamps in physical units: the spire's base lights the deck at 80 lx photometric (energy x Y(colour), eval B7)", absf(e_ship - 80.0) < 1e-4 and is_equal_approx(rig.spire_base, 8.0))
		var x := e_ship / (e_ship + e_seen * StarLight.meter_weight(y))
		check("True, at Earth: the eye's adaptation is E_ship / (E_ship + E f(y)) (1/%.0f)" % (1.0 / star.exposure), is_equal_approx(star.exposure, x) and x < 0.01)
		var y_star := light_y(star.light)
		check("True, at Earth: the star light's photometric output is E / LUX_PER_ENERGY x the adaptation (%.3f)" % y_star, absf(y_star / (e_seen / StarLight.LUX_PER_ENERGY * x) - 1.0) < 1e-5 and e_seen > 1.0e5)
		var ratio_sp := y_star / light_y(rig.spire)
		print("  measured star : spire photometric at %.0f lx = %.2f (E / 80 lx = %.2f)" % [e_seen, ratio_sp, e_seen / 80.0])
		check("True, at Earth: star : spire photometric is E / 80 lx (eval B7; lamps do not dim)", absf(ratio_sp / (e_seen / 80.0) - 1.0) < 1e-5 and is_equal_approx(rig.spire.light_energy, rig.spire_base * x))
		# B7: an 80 lx True star and the production spire give equal photometric light, at any star colour.
		var eighty := at_rest.duplicate(true)
		for tk: float in [2566.0, 5772.0, 11544.0]:
			body(eighty, "sun").e_v_lux = 80.0; body(eighty, "sun").teff_k = tk
			sky.apply(eighty); star.update(rig, sky, 0.0, true)
			check("B7: an 80 lx %.0f K star and the spire give equal photometric light (%.6f)" % [tk, light_y(star.light) / light_y(rig.spire)], absf(light_y(star.light) / light_y(rig.spire) - 1.0) < 1e-5)
		body(eighty, "sun").e_v_lux = 127000.0; body(eighty, "sun").teff_k = Planets.T_SUN
		sky.apply(eighty); star.update(rig, sky, 0.0, true)
		var r127 := light_y(star.light) / light_y(rig.spire)
		print("  measured star : spire photometric at 127000 lx = %.4f" % r127)
		check("B7: at 127,000 lx the Sun is 1,587.5 x the spire, photometric (%.4f)" % r127, absf(r127 / 1587.5 - 1.0) < 1e-5)
		sky.apply(at_rest); star.update(rig, sky, 0.0, true)
		check("True: the exposure is one gain, the tonemap untouched; the spire lamp's glow is under it too (eval B2)", env.tonemap_exposure == 1.0 and is_equal_approx((rig.spire_lamp.material_override as StandardMaterial3D).emission_energy_multiplier, rig.spire_lamp_base * x))
		check("True, at Earth: the fill and the practical share the gain", is_equal_approx(rig.fill.light_energy, rig.fill_base * x) and is_equal_approx(rig.practical.light_energy, rig.practical_base * x))
		check("True, at Earth: the star owns the only shadow map, the spire none", star.light.shadow_enabled and not rig.spire.shadow_enabled and is_equal_approx(star.light.shadow_opacity, 1.0) and not key.shadow_enabled)
		var bounce := StarLight.BOUNCE * e_seen * StarLight.meter_weight(y) / StarLight.LUX_PER_ENERGY
		# The ambient's luminance (colour x energy) is the ship's own plus the bounce at unit luminance, under the gain.
		# Linear luminance of the Environment's sRGB ambient colour x energy (eval B8: decode before measuring).
		var amb_lin: Color = env.ambient_light_color.srgb_to_linear()
		var ship_lin: Color = (rig.ambient_colour as Color).srgb_to_linear()
		var amb_y: float = StarLight.luminance(Vector3(amb_lin.r, amb_lin.g, amb_lin.b)) * env.ambient_light_energy
		var want_y: float = (StarLight.luminance(Vector3(ship_lin.r, ship_lin.g, ship_lin.b)) * rig.ambient_energy + bounce) * x
		check("True, at Earth: the star's bounce (Y %.1f) adds to the ship's ambient, both under the gain" % bounce, absf(amb_y / want_y - 1.0) < 1e-4 and bounce > 0.0)
		var sunc: Vector3 = star.colour
		check("True, at Earth: the ambient leans toward the star's colour (compared in linear)", env.ambient_light_color.r > rig.ambient_colour.r and cdist(env.ambient_light_color.srgb_to_linear(), sunc) < cdist((rig.ambient_colour as Color).srgb_to_linear(), sunc))
		# B8: ambient_mix keeps photometry: Y(decoded colour) x energy = ship Y + bounce, at any star colour.
		var mix_ok := true
		for tk: float in [2566.0, 5772.0, 11544.0]:
			var sc: Vector3 = StarLight.colour_of(tk, 1.0)
			var am: Array = StarLight.ambient_mix(Color(.31, .37, .51), 0.32, sc, 0.8)
			var l: Color = (am[0] as Color).srgb_to_linear()
			var sl := Color(.31, .37, .51).srgb_to_linear()
			var want := StarLight.luminance(Vector3(sl.r, sl.g, sl.b)) * 0.32 + 0.8
			if absf(StarLight.luminance(Vector3(l.r, l.g, l.b)) * float(am[1]) / want - 1.0) > 1e-5: mix_ok = false
		check("B8: the ambient mix keeps linear luminance (ship ambient + bounce) at 2566, 5772 and 11544 K", mix_ok)
		check("True: the manifest says the illuminance is physical, the exposure presentation, and lists what is display-referred", star.manifest().mode == "true" and str(star.manifest().brightness).begins_with("True: physical illuminance") and str(star.manifest().exposure_model).begins_with("presentation, not a physical claim") and str(star.manifest().display_referred).contains("captain"))
		check("True: the HUD names the setting and the display-referred exemptions, with no renderer-derived ratio or exposure numbers (eval B5)", star.hud_line().contains("True:") and star.hud_line().contains("display-referred (Processed)") and not star.hud_line().contains("lamps") and not star.hud_line().contains("adapted to 1/"))
		# The controlled-distance sweep: 1 AU out to interstellar, monotonic and finite, one shadow owner.
		var sweep := at_rest.duplicate(true)
		var prev_e := INF; var prev_x := 0.0; var mono := true; var finite := true; var owners := true
		for au: float in [1.0, 2.0, 5.2, 9.6, 19.2, 30.0, 100.0, 1000.0, 1.0e5]:
			body(sweep, "sun").e_v_lux = 1.27e5 / (au * au)
			sky.apply(sweep); star.update(rig, sky, 0.0, true)
			var en: float = star.light.light_energy
			if en > prev_e + 1e-9 or star.exposure < prev_x - 1e-12: mono = false
			if not is_finite(en) or not is_finite(star.exposure) or star.exposure <= 0.0 or star.exposure > 1.0: finite = false
			if int(star.light.shadow_enabled) + int(rig.spire.shadow_enabled) + int(key.shadow_enabled) != 1: owners = false
			prev_e = en; prev_x = star.exposure
		check("True sweep 1 AU to 1e5 AU: energy falls and exposure rises monotonically, all finite", mono and finite)
		check("True sweep: exactly one shadow map (star or spire) at every distance", owners)
		check("True sweep: at 1e5 AU the deck is the spire's (adaptation > 0.99)", star.exposure > 0.99)
		# The guided tour's last stops at their planned distances (eval non-blocking): sim/data/stars.ail
		# (V at Earth, galactic position, radius, Teff, luminosity) and sim/destination_stars.ail
		# (TRAPPIST-1 at its habitable-zone distance sqrt(L) AU; Aldebaran, a giant, where it spans 20 deg),
		# through the package mirrors (illuminanceFromV, starIlluminanceAt) and the production path.
		var ly_km := 9.4607304725808e12
		for st: Array in [["TRAPPIST-1", 18.7290668487549, Vector3(7.742, 20.946483, -33.930598), 0.1192, 2566.0, sqrt(0.000553)],
				["Aldebaran", 0.87, Vector3(-62.516711, -1.060038, -23.064639), 45.212, 3927.0, -1.0]]:
			var r_km: float = float(st[3]) * 695700.0
			var stop_au: float = float(st[5]) if float(st[5]) > 0.0 else r_km / sin(deg_to_rad(20.0)) / SystemView.AU_KM
			var earth_au: float = (st[2] as Vector3).length() * ly_km / SystemView.AU_KM
			var e_stop := Planets.star_illuminance_at(Relativity.illuminance_from_v(float(st[1])) * earth_au * earth_au, stop_au)
			var at_stop := at_rest.duplicate(true)
			var sb := body(at_stop, "sun")
			sb.teff_k = float(st[4]); sb.e_v_lux = e_stop; sb.radius_km = r_km
			sb.rel_km = rel_at(sun_dir_w, stop_au * SystemView.AU_KM)
			sky.apply(at_stop); star.update(rig, sky, 0.0, true)
			var ok_flux: bool = star.target.get("id", "") == "sun" and absf(float(star.target.seen_lux) / e_stop - 1.0) < 1e-9
			var ok_light := absf(light_y(star.light) / (e_stop / StarLight.LUX_PER_ENERGY * star.exposure) - 1.0) < 1e-5 and is_finite(star.exposure) and star.exposure > 0.0 and star.exposure <= 1.0
			print("  %s at its stop (%.4f AU): E = %s lx, %s x the bridge's 80 lx lamps, adaptation 1/%.1f" % [st[0], stop_au, String.num_scientific(e_stop), String.num(e_stop / e_ship, 1), 1.0 / star.exposure])
			check("%s at its planned stop: the star light carries the sim-path illuminance and its photometric output is E / LUX_PER_ENERGY x the adaptation" % st[0], ok_flux and ok_light)
		var red := at_rest.duplicate(true)
		body(red, "sun").teff_k = 2566.0
		sky.apply(red); star.update(rig, sky, 0.0, true)
		check("True: a red dwarf's light at the same illuminance has the same photometric output, a redder colour (eval B1)", absf(light_y(star.light) / (e_seen / StarLight.LUX_PER_ENERGY * star.exposure) - 1.0) < 1e-5 and star.colour.z < sunc.z)
		# B1: equal lux, equal light, at any temperature or Doppler colour (the old unit-max colour gave
		# 2566 K only 55.6% of the Sun's Y). Same direction, so the same adaptation.
		var ys := []
		for tk: float in [2566.0, 3927.0, 5772.0, 11544.0, 40000.0]:
			body(red, "sun").teff_k = tk
			sky.apply(red); star.update(rig, sky, 0.0, true)
			ys.append(light_y(star.light) / star.exposure)
		var spread: float = (ys.max() - ys.min()) / ys.min()
		check("B1: at equal illuminance the star light's Y is the same from 2566 K to 40 kK (spread %.2e)" % spread, spread < 1e-5)
		check("B1: the old unit-max-channel energy would not be (2566 K at %.1f%% of the Sun's Y)" % (100.0 * StarLight.luminance(StarLight.colour_of(2566.0, 1.0)) / StarLight.luminance(StarLight.colour_of(5772.0, 1.0))), StarLight.luminance(StarLight.colour_of(2566.0, 1.0)) / StarLight.luminance(StarLight.colour_of(5772.0, 1.0)) < 0.6)
		sky.apply(dark); star.update(rig, sky, 0.0, true)
		check("True, interstellar: no star light, adaptation 1, the ambient the ship's own, the spire at base with the shadow", star.light.light_energy == 0.0 and star.exposure == 1.0 and is_equal_approx(env.ambient_light_energy, rig.ambient_energy) and env.ambient_light_color == rig.ambient_colour and is_equal_approx(rig.spire.light_energy, rig.spire_base) and rig.spire.shadow_enabled)
		Lighting.set_level(rig, 1); sky.apply(at_rest); star.update(rig, sky, 0.0, true)
		var e_key := StarLight.ship_lux(rig)
		check("True, lower decks: the broad key keeps its own %.2f lx beside the Sun (star : key = E / E_key photometric)" % e_key, is_equal_approx(key.light_energy, rig.key_base * star.exposure) and absf(e_key - 15.70) < 0.01 and absf(light_y(star.light) / light_y(key) / (star.target.seen_lux / e_key) - 1.0) < 1e-5)
		star.set_mode("processed")
		sky.apply(at_rest); star.update(rig, sky, 0.0, true)
		check("back to Processed: today's full compressed light, the key at its floor, exposure 1, the ship's ambient", is_equal_approx(star.light.light_energy, StarLight.ENERGY_MAX) and is_equal_approx(key.light_energy, StarLight.KEY_FLOOR_SHARE * rig.key_base) and star.exposure == 1.0 and is_equal_approx(env.ambient_light_energy, rig.ambient_energy) and env.ambient_light_color == rig.ambient_colour and is_equal_approx(rig.fill.light_energy, rig.fill_base))
		check("Processed: the HUD names the ship's controller", star.hud_line().contains("Processed") and star.manifest().mode == "processed")

	# --- 10. Integration: the playable demo carries the star light.
	if FileAccess.file_exists("res://assets/ship_demo/ship.glb") or FileAccess.file_exists("res://ship_demo_bundle/ship.glb.bin"):
		var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
		demo.setup_options = {"size": PX, "sky_state": "rest", "stars": false, "background": false, "planet_textures": false, "planet_preload": false}
		root.add_child(demo); await process_frame
		var rig2: Dictionary = demo.lighting
		check("demo installs a StarLight next to the internal lights", rig2.has("star") and rig2.star.light.get_parent() == rig2.key.get_parent() and rig2.star.light.name == "StarLight")
		demo.sky_world = at_rest.duplicate(true); demo.sky.apply(demo.sky_world)
		for f in 90: await process_frame
		check("demo frames converge the light on the Sun's rendered direction", rig2.star.source_id == "sun" and angle_deg(rig2.star.dir_world, vec_of(StarLight.apparent_direction(demo.sky.system_view, sun.rel_km, sun.radius_km))) < 0.5 and rig2.star.light.light_energy > 0.9 * StarLight.ENERGY_MAX)
		check("demo lighting manifest carries the star light", demo.lighting_manifest().has("star_light"))
		var needle: Node = demo.geometry.find_child("spire_needle", true, false)
		check("demo: the captain spawns on the bridge level, the key retired, the ship's spire_needle the mast", rig2.get("bridge", false) and rig2.key.light_energy == 0.0 and needle != null and rig2.get("mast", []).has(needle))
		demo.active_level = 1
		check("demo: arriving on the lower deck restores the broad key (active_level 1)", not rig2.bridge and rig2.key.light_energy > 0.0)
		demo.active_level = 0
		check("demo: back on the bridge the key is retired again", rig2.bridge and rig2.key.light_energy == 0.0)
		# R3-TRUE-PROCESSED (D2.6): the star light follows the view, Realistic -> True, Auto -> Processed.
		check("demo: a developer launch is Realistic, and the star light True", not demo.sky.system_view.body_fader and rig2.star.mode == "true")
		demo.set_auto_view(true)
		check("demo: Auto -> Processed, named on the view button", rig2.star.mode == "processed" and demo.view_button.text.contains("follow the star") and rig2.star.exposure == 1.0)
		demo.set_auto_view(false)
		check("demo: Realistic -> True, named on the view button", rig2.star.mode == "true" and demo.view_button.text.contains("true starlight"))
		demo.queue_free(); await process_frame
	else:
		check("ship demo assets present (make ship-demo-assets)", false)

	sky.queue_free(); host.queue_free(); vp.queue_free(); await process_frame
	print("ship-star-light: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)
