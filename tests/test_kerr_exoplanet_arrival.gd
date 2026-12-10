extends SceneTree
## Wave 10 Slice 3 (W10-2) + Wave 11 Slice 2 (W11-2):
##   - Real GPU `sky/kerr_sky.gdshader` spinning Kerr lensing via `KerrTableLoader`
##     (ZERO QuadMesh / KerrShadowQuad / star_cell artifacts, never co-visible with Earth)
##   - Live 3-Act `ErgosphereEscapeController` (4.0 ly Kerr Escape -> Relativistic Starbow
##     -> Neptune / Saturn / Jupiter / Mars Flybys -> Earth 50,000 km Orbit)
##   - Procedural Photometric Exoplanet Globes (~30 deg off Bridge bow) & Live TelescopeView
## Run: make kerr-exoplanet-arrival-test

const ObsPanel := preload("res://ui/observation_panel.gd")

var passes := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _new_demo(opts := {}) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	var o := {
		"stars": false,
		"background": false,
		"planet_textures": false,
		"planet_preload": false,
		"live_start": false,
		"sky_state": "rest",
		"sound": false,
		"settings_dir": "user://test_kerr_exoplanet_arrival",
	}
	o.merge(opts, true)
	DirAccess.make_dir_recursive_absolute("user://test_kerr_exoplanet_arrival")
	demo.setup_options = o
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)
	return demo


func _image_signature(img: Image) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var r_sum := 0.0
	var g_sum := 0.0
	var b_sum := 0.0
	var a_sum := 0.0
	var non_black := 0
	var count := 0
	var step_x := maxi(1, w / 32)
	var step_y := maxi(1, h / 16)
	for y in range(0, h, step_y):
		for x in range(0, w, step_x):
			var c := img.get_pixel(x, y)
			r_sum += c.r
			g_sum += c.g
			b_sum += c.b
			a_sum += c.a
			if c.r + c.g + c.b > 0.04:
				non_black += 1
			count += 1
	var inv := 1.0 / float(maxi(count, 1))
	return {
		"mean_r": r_sum * inv,
		"mean_g": g_sum * inv,
		"mean_b": b_sum * inv,
		"mean_a": a_sum * inv,
		"non_black": non_black,
		"count": count,
	}


func _images_differ(a: Image, b_img: Image) -> bool:
	var w := mini(a.get_width(), b_img.get_width())
	var h := mini(a.get_height(), b_img.get_height())
	var diff_acc := 0.0
	var count := 0
	for y in range(0, h, maxi(1, h / 16)):
		for x in range(0, w, maxi(1, w / 32)):
			var ca := a.get_pixel(x, y)
			var cb := b_img.get_pixel(x, y)
			diff_acc += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) + absf(ca.a - cb.a)
			count += 1
	return (diff_acc / float(maxi(count, 1))) > 0.04


func _synthetic_sky_pair() -> Array[Image]:
	var photo := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	photo.fill(Color(0.08, 0.10, 0.14, 1.0))
	for x in 64:
		photo.set_pixel(x, 16, Color(0.32, 0.30, 0.36, 1.0))
	var model := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	model.fill(Color(0.45, 0.0, 0.0, 1.0))
	return [photo, model]


func _run() -> void:
	await test_kerr_backdrop_gpu_shader_and_zero_quads()
	await test_ergosphere_escape_three_acts_and_skip()
	await test_exoplanet_regimes_and_textures()
	await test_non_sol_arrival_and_course_commit_lifecycle()
	await test_telescope_resolves_sol_planets_and_exoplanets()
	print("kerr-exoplanet-arrival: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_kerr_backdrop_gpu_shader_and_zero_quads() -> void:
	# 1. Source & scene-tree guard: ZERO QuadMesh / KerrShadowQuad / star_cell artifacts.
	var src := FileAccess.get_file_as_string("res://demos/arrival_kerr_backdrop.gd")
	check("ArrivalKerrBackdrop source contains ZERO QuadMesh / KerrShadowQuad / star_cell artifacts",
		not src.is_empty()
		and not src.contains("QuadMesh")
		and not src.contains("KerrShadowQuad")
		and not src.contains("star_cell"))

	var kerr_node := ArrivalKerrBackdrop.new()
	root.add_child(kerr_node)
	check("ArrivalKerrBackdrop spawns ZERO MeshInstance3D billboard children",
		kerr_node.find_children("*", "MeshInstance3D", true, false).is_empty())

	# 2. Exact Kerr physics from physics/kerr.gd (sunholo/relativity@0.14.1 mirror).
	var m := kerr_node.configure(10.0, 0.9, 18.0, "10 M_sun Kerr Ergosphere")
	var exact_pro := Kerr.boundary_angle(36.0, 0.9, PI)
	var exact_ret := Kerr.boundary_angle(36.0, 0.9, 0.0)
	check("ArrivalKerrBackdrop computes exact Kerr prograde/retrograde critical boundary (prograde < retrograde at s=0.9)",
		kerr_node.prograde_psi_rad < kerr_node.retrograde_psi_rad
		and absf(kerr_node.prograde_psi_rad - exact_pro) < 1.0e-12
		and absf(kerr_node.retrograde_psi_rad - exact_ret) < 1.0e-12
		and float(m["asymmetry_ratio"]) > 1.05)
	check("10 M_sun Kerr r_s matches Kerr.rs_metres (~29.53 km) and Bardeen critical curve is populated",
		absf(float(m["rs_km"]) - Kerr.rs_metres(10.0) / 1000.0) < 1.0e-9
		and float(m["rs_km"]) > 29.5 and float(m["rs_km"]) < 29.6
		and kerr_node.critical_curve.size() >= 64
		and is_finite(float(m["zamo_lapse"])) and float(m["zamo_lapse"]) > 0.9)

	var m0 := kerr_node.configure(10.0, 0.0, 18.0)
	check("Spin s=0 yields symmetric critical boundary (prograde == retrograde)",
		absf(float(m0["prograde_psi_rad"]) - float(m0["retrograde_psi_rad"])) < 1.0e-9)

	# 3. Real GPU kerr_sky.gdshader binding on InteriorSky with calibrated panorama + clean restore!
	var pair := _synthetic_sky_pair()
	var test_sky := InteriorSky.new()
	root.add_child(test_sky)
	test_sky.setup({"position_m": [8.0, 4.8, 83.7], "forward": [1.0, 0.0, 0.0], "up": [0.0, 0.0, 1.0]}, 78.0, Vector2i(320, 180), {
		"stars": false,
		"background": true,
		"photo": pair[0],
		"model": pair[1],
		"planet_textures": false,
		"planet_preload": false,
	})
	check("Test InteriorSky attaches synthetic panorama on SkyBackground.SHADER",
		test_sky.has_background
		and test_sky.background.material.shader == SkyBackground.SHADER
		and test_sky.starfield.visible
		and test_sky.system_view.visible)

	kerr_node.attach_sky(test_sky)
	kerr_node.configure(10.0, 0.9, 5.0, "10 M_sun Kerr Ergosphere")
	kerr_node.set_v_zamo(PackedFloat64Array([0.18, 0.0, 0.0]))
	kerr_node.set_active(true)
	var mat: ShaderMaterial = test_sky.background.material
	check("Activating ArrivalKerrBackdrop swaps sky.background.material to res://sky/kerr_sky.gdshader via KerrTableLoader",
		kerr_node.is_active()
		and kerr_node.is_shader_swapped()
		and mat.shader != null
		and mat.shader.resource_path == "res://sky/kerr_sky.gdshader"
		and bool(mat.get_shader_parameter("kerr_on"))
		and absf(float(mat.get_shader_parameter("kerr_spin")) - 0.9) < 1.0e-6
		and mat.get_shader_parameter("kerr_boundary_tex") != null
		and mat.get_shader_parameter("kerr_lens_tex") != null
		and int(kerr_node.current_table.get("n_chi", 0)) == ArrivalKerrBackdrop.KERR_TABLE_N_CHI
		and int(kerr_node.current_table.get("n_cols", 0)) == ArrivalKerrBackdrop.KERR_TABLE_N_COLS)
	check("Kerr sky preserves calibrated Milky Way panorama & photometric uniforms",
		bool(mat.get_shader_parameter("use_panorama"))
		and bool(mat.get_shader_parameter("starfield_on"))
		and mat.get_shader_parameter("photo") != null
		and mat.get_shader_parameter("model") != null
		and mat.get_shader_parameter("bb_lut") != null)
	check("Active spinning Kerr sky hides starfield (K1.5) and hides system_view (Earth never co-visible with BH)",
		not test_sky.starfield.visible and not test_sky.system_view.visible)

	# Guard survives InteriorSky.finish_exposure_frame().
	test_sky.finish_exposure_frame(0.016)
	kerr_node.apply_sky_guards()
	check("system_view and starfield stay hidden after exposure frame while Kerr sky is active",
		not test_sky.starfield.visible and not test_sky.system_view.visible)

	# Auto-handoff when r_rs > 160.0 restores SkyBackground.SHADER, starfield & system_view!
	kerr_node.set_escape_state(165.0, PackedFloat64Array([0.55, 0.0, 0.0]), true)
	check("Climbing past r_rs > 160 auto-deactivates Kerr sky and restores SkyBackground.SHADER + starfield + system_view",
		not kerr_node.is_active()
		and not kerr_node.is_shader_swapped()
		and mat.shader == SkyBackground.SHADER
		and test_sky.starfield.visible
		and test_sky.system_view.visible)

	# Smooth recede/dismiss animation.
	kerr_node.configure(10.0, 0.9, 18.0)
	kerr_node.set_active(true)
	check("set_active(true) re-activates Kerr sky cleanly", kerr_node.is_active() and kerr_node.visible and mat.shader.resource_path == "res://sky/kerr_sky.gdshader")
	kerr_node.dismiss_receding(1.0)
	check("dismiss_receding marks active=false and begins smooth recession", not kerr_node.is_active() and kerr_node.receding and kerr_node.visible)
	kerr_node.advance(0.5)
	check("Halfway through recession opacity drops and r_rs grows smoothly", kerr_node.opacity < 0.8 and kerr_node.opacity > 0.1 and kerr_node.r_rs > 25.0)
	kerr_node.advance(0.6)
	check("After full recession Kerr backdrop restores SkyBackground.SHADER cleanly",
		not kerr_node.receding and not kerr_node.visible and kerr_node.opacity <= 0.002 and mat.shader == SkyBackground.SHADER and test_sky.system_view.visible)

	kerr_node.queue_free()
	test_sky.queue_free()
	await process_frame


func test_ergosphere_escape_three_acts_and_skip() -> void:
	# 1. Plain CLI/smoke launch and Direct bridge launch keep Kerr OFF and no escape controller.
	var smoke_demo: Node = await _new_demo({"from_menu": false, "live_start": true})
	check("Plain CLI/smoke launch at Earth keeps ArrivalKerrBackdrop inactive and escape_controller null",
		smoke_demo.arrival_kerr_backdrop != null
		and not smoke_demo.arrival_kerr_backdrop.is_active()
		and not smoke_demo.arrival_kerr_backdrop.visible
		and smoke_demo.escape_controller == null
		and smoke_demo.sky.system_view.visible)
	smoke_demo.queue_free()
	await process_frame

	var disabled_demo: Node = await _new_demo({"from_menu": true, "prologue": false})
	check("from_menu with prologue=false keeps ArrivalKerrBackdrop off",
		disabled_demo.arrival_kerr_backdrop != null
		and not disabled_demo.arrival_kerr_backdrop.is_active()
		and disabled_demo.escape_controller == null)
	disabled_demo.queue_free()
	await process_frame

	var direct_demo: Node = await _new_demo({"from_menu": true, "live_start": true, "opening_mode": "direct"})
	check("Opening: Direct bridge readiness launches Earth orbit with ArrivalKerrBackdrop off",
		direct_demo.arrival_kerr_backdrop != null
		and not direct_demo.arrival_kerr_backdrop.is_active()
		and direct_demo.escape_controller == null)
	direct_demo.queue_free()
	await process_frame

	# 2. Prologue launch starts ErgosphereEscapeController in Act I (kerr_escape), NEVER showing Earth beside BH.
	var esc_demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var esc: ErgosphereEscapeController = esc_demo.escape_controller
	check("prologue=true launches ErgosphereEscapeController active in Act I (kerr_escape) with Kerr sky ON & system_view hidden",
		esc != null and esc.is_active() and not esc.is_complete()
		and esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_ESCAPE
		and esc_demo.arrival_kerr_backdrop.is_active()
		and is_equal_approx(esc_demo.arrival_kerr_backdrop.mass_msun, 10.0)
		and is_equal_approx(esc_demo.arrival_kerr_backdrop.spin, 0.9)
		and not esc_demo.sky.system_view.visible
		and not esc_demo.sky.starfield.visible
		and not esc_demo.where_text().contains("Near Earth"))

	# Step Act I (0..8 s) via controller steps: Leg 0 is already committed at attach(), so 5 steps
	# advance exactly 5 sim ticks (preserving 1x/4x fast-pace ratio) while r_rs climbs 5 -> 160 r_s!
	var tick_before: int = int(esc_demo.journey_sim.world.get("tick", 0))
	var r_start: float = esc.current_r_rs
	for _i in 5:
		esc_demo.journey_tick()
	var tick_after_5: int = int(esc_demo.journey_sim.world.get("tick", 0))
	check("Act I first 5 steps advance exact 5 sim ticks (no deferred plan+commit overhead: %d)" % (tick_after_5 - tick_before),
		tick_after_5 - tick_before == 5)
	for _i in 75:
		esc_demo.journey_tick()
	var r_mid: float = esc.current_r_rs
	check("Act I escape steps climb r_rs outward while still in kerr_escape (%.1f -> %.1f r_s)" % [r_start, r_mid],
		r_mid > r_start + 5.0 and esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_ESCAPE and esc_demo.arrival_kerr_backdrop.is_active())

	for _i in 100:
		if esc.escape_phase != ErgosphereEscapeController.PHASE_KERR_ESCAPE:
			break
		esc_demo.journey_tick()
	check("Act I -> Act II handoff at r_rs > 160 deactivates Kerr sky and enters relativistic_return",
		esc.escape_phase == ErgosphereEscapeController.PHASE_RELATIVISTIC_RETURN
		and not esc_demo.arrival_kerr_backdrop.is_active()
		and esc_demo.sky.starfield.visible
		and esc_demo.sky.system_view.visible)

	# Advance Act II -> Act III (solar_flyby) through Neptune -> Saturn -> Jupiter -> Mars -> Earth!
	check("skip_next_leg advances Act II relativistic_return -> Act III Neptune flyby",
		esc.skip_next_leg()
		and esc.escape_phase == ErgosphereEscapeController.PHASE_SOLAR_FLYBY
		and esc.current_leg_id() == "neptune")
	var expected_flybys := ["saturn", "jupiter", "mars"]
	var flyby_ok := true
	for planet_id: String in expected_flybys:
		if not esc.skip_next_leg() or esc.escape_phase != ErgosphereEscapeController.PHASE_SOLAR_FLYBY or esc.current_leg_id() != planet_id:
			flyby_ok = false
			break
	check("Act III sequences cleanly across Saturn -> Jupiter -> Mars flybys",
		flyby_ok and esc.visited_legs.has("neptune") and esc.visited_legs.has("saturn") and esc.visited_legs.has("jupiter") and esc.visited_legs.has("mars"))

	var completed_sig := [false]
	esc.escape_completed.connect(func() -> void: completed_sig[0] = true)
	check("Final Act III leg completes Earth 50,000 km arrival cleanly",
		esc.skip_next_leg()
		and esc.is_complete()
		and esc.escape_phase == ErgosphereEscapeController.PHASE_COMPLETE
		and completed_sig[0]
		and not esc_demo.arrival_kerr_backdrop.is_active()
		and esc_demo.sky.system_view.visible)

	# Dormant Gaia BH visual helper (both scalar and Dictionary overload).
	check("show_dormant_black_hole activates Gaia BH1 Kerr backdrop",
		esc_demo.show_dormant_black_hole(9.62, 0.72, "Gaia BH1")
		and esc_demo.arrival_kerr_backdrop.is_active()
		and is_equal_approx(esc_demo.arrival_kerr_backdrop.mass_msun, 9.62)
		and esc_demo.arrival_kerr_backdrop.label == "Gaia BH1"
		and not esc_demo.sky.system_view.visible)
	check("show_dormant_black_hole accepts Dictionary spec from ShipConsoles",
		esc_demo.show_dormant_black_hole({"name": "Gaia BH3", "mass_msun": 32.7, "spin": 0.65})
		and esc_demo.arrival_kerr_backdrop.is_active()
		and esc_demo.arrival_kerr_backdrop.label == "Gaia BH3")
	check("set_emergence_kerr_active(false) disables Kerr backdrop and restores system_view",
		not esc_demo.set_emergence_kerr_active(false)
		and not esc_demo.arrival_kerr_backdrop.is_active()
		and not esc_demo.arrival_kerr_backdrop.visible
		and esc_demo.sky.system_view.visible)

	esc_demo.queue_free()
	await process_frame

	# 3. Skip intro (skip_to_earth_orbit) jumps cleanly from Act I straight to Earth orbit!
	var skip_demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var skip_esc: ErgosphereEscapeController = skip_demo.escape_controller
	check("Fresh prologue starts in Act I before Skip intro",
		skip_esc != null and skip_esc.is_active() and skip_demo.arrival_kerr_backdrop.is_active())
	check("skip_to_earth_orbit jumps cleanly to Earth orbit with ArrivalKerrBackdrop OFF & system_view ON",
		skip_esc.skip_to_earth_orbit()
		and skip_esc.is_complete()
		and skip_esc.escape_phase == ErgosphereEscapeController.PHASE_COMPLETE
		and not skip_demo.arrival_kerr_backdrop.is_active()
		and not skip_demo.arrival_kerr_backdrop.visible
		and skip_demo.sky.system_view.visible
		and skip_demo.sky.starfield.visible)
	skip_demo.queue_free()
	await process_frame


func test_exoplanet_regimes_and_textures() -> void:
	var featured := ["biosphere", "eyeball_mdwarf", "technosignature", "remnant", "gas_giant"]
	var packs := {}
	var view := ExoplanetArrivalView.new()
	root.add_child(view)

	for reg: String in featured:
		view.configure_regime(reg, 777123, "Test " + reg, "exo:" + reg)
		packs[reg] = {
			"albedo": view.albedo_image,
			"cloud": view.cloud_image,
			"night": view.night_image,
			"has_ring": view.has_ring,
			"ring_broken": view.ring_broken,
			"ring_metallic": view.ring_metallic,
			"rot_rate": view.rotation_rate,
		}
		var sig := _image_signature(view.albedo_image)
		check("ExoplanetArrivalView regime '%s' generates non-empty procedural albedo texture (%dx%d)" % [reg, view.albedo_image.get_width(), view.albedo_image.get_height()],
			view.albedo_image != null and view.albedo_image.get_width() >= 128 and sig.non_black > sig.count / 2)

	var all_distinct := true
	for i in featured.size():
		for j in range(i + 1, featured.size()):
			var ra: String = featured[i]
			var rb: String = featured[j]
			if not _images_differ(packs[ra].albedo, packs[rb].albedo):
				all_distinct = false
	check("All 5 featured exoplanet regimes produce measurably distinct procedural surface textures", all_distinct)

	var bio_alb := _image_signature(packs["biosphere"].albedo)
	var bio_cld := _image_signature(packs["biosphere"].cloud)
	check("biosphere has ocean specular alpha and swirling cyclone cloud cover",
		bio_alb.mean_a > 0.15 and bio_cld.mean_a > 0.08)

	var eye_cld := _image_signature(packs["eyeball_mdwarf"].cloud)
	check("eyeball_mdwarf is tidally locked (rotation_rate == 0) with terminator cloud wall",
		is_equal_approx(float(packs["eyeball_mdwarf"].rot_rate), 0.0) and eye_cld.mean_a > 0.05)

	var tech_ngt := _image_signature(packs["technosignature"].night)
	check("technosignature has dark-hemisphere night lattice and metallic collector ring",
		tech_ngt.non_black > 5 and bool(packs["technosignature"].has_ring) and bool(packs["technosignature"].ring_metallic))

	check("remnant has silent broken orbital ring",
		bool(packs["remnant"].has_ring) and bool(packs["remnant"].ring_broken))

	var p1 := ExoplanetArrivalView.generate_regime_textures("biosphere", 9911, 64, 32)
	var p2 := ExoplanetArrivalView.generate_regime_textures("biosphere", 9911, 64, 32)
	check("Procedural exoplanet texture generation is byte-deterministic for a given seed",
		(p1["albedo_image"] as Image).get_data() == (p2["albedo_image"] as Image).get_data())

	var sol_spec := ExoplanetArrivalView.derive_arrival_spec({"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}}}, "sol", "Sol")
	check("derive_arrival_spec identifies Sol as is_sol=true", bool(sol_spec.get("is_sol", false)))

	var trappist_spec := ExoplanetArrivalView.derive_arrival_spec({
		"ship": {"pos": {"x": 39.5, "y": 0.0, "z": 0.0}},
		"system": {"bodies": [{"id": "trappist-1", "kind": "star", "teff_k": 2566.0, "name": "TRAPPIST-1"}]},
		"worlds": {"system": [{"id": "trappist-1e", "name": "TRAPPIST-1 e", "hab": "habitable", "radius_earth": 0.92}]},
	}, "trappist-1", "TRAPPIST-1")
	check("derive_arrival_spec classifies TRAPPIST-1 HZ world as eyeball_mdwarf",
		str(trappist_spec.get("regime", "")) == "eyeball_mdwarf" and str(trappist_spec.get("planet_name", "")) == "TRAPPIST-1 e")

	var techno_spec := ExoplanetArrivalView.derive_arrival_spec({
		"ship": {"pos": {"x": 1174.0, "y": -548.0, "z": 241.0}},
		"evidence": {"candidates": [{"id": "vela-b", "host": "syn1:29", "name": "Vela-Rim Beacon 29", "kind": "technosignature", "channel": "Targeted beacon"}]},
	}, "syn1:29", "Vela-Rim Beacon 29")
	check("derive_arrival_spec classifies beacon evidence as technosignature",
		str(techno_spec.get("regime", "")) == "technosignature")

	var bh_spec := ExoplanetArrivalView.derive_arrival_spec({
		"ship": {"pos": {"x": 1560.0, "y": 0.0, "z": 0.0}},
	}, "gaia-bh1", "Gaia BH1")
	check("derive_arrival_spec classifies Gaia BH1 as dormant black hole",
		bool(bh_spec.get("is_black_hole", false)) and float(bh_spec.get("mass_msun", 0.0)) > 9.0)

	view.queue_free()
	await process_frame


func test_non_sol_arrival_and_course_commit_lifecycle() -> void:
	var demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	check("Prologue launch starts with Kerr backdrop active before skip/commit",
		demo.arrival_kerr_backdrop.is_active())

	# Complete escape prologue into Earth orbit, then plot & commit Alpha Cen A!
	demo.escape_controller.skip_to_earth_orbit()
	demo.consoles.go_to("navigation")
	var nav_ok: bool = demo.consoles.use("navigation", "open") and demo.journey_map != null
	check("Navigation console opens for live interstellar leg after escape prologue", nav_ok)
	if nav_ok:
		var acen_idx: int = demo.journey_map.index_of("CNS5:3627")
		if acen_idx >= 0:
			demo.journey_map.select(acen_idx)
			demo.journey_tick()
		var committed: bool = demo.consoles.use("navigation", "commit") and demo.journey_tick()
		check("Committing interstellar course keeps Kerr backdrop clear and enters live_journey",
			committed and demo.live_journey
			and not demo.arrival_kerr_backdrop.is_active()
			and not demo.arrival_kerr_backdrop.visible)

		for _i in 1250:
			if not demo.live_journey:
				break
			demo.journey_tick()

		check("Non-Sol arrival automatically spawns ExoplanetArrivalView outside the Bridge bow",
			not demo.live_journey
			and demo.exoplanet_arrival_view != null
			and demo.exoplanet_arrival_view.is_active()
			and demo.exoplanet_arrival_view.albedo_image != null)

		var bow_world: Vector3 = demo._sky_dir_from_gltf(ShipCamera.BOW)
		var off_deg: float = demo.exoplanet_arrival_view.angular_offset_from_bow_deg(bow_world)
		check("Arrived exoplanet sits ~30 deg off Bridge bow (measured %.1f deg)" % off_deg,
			off_deg >= 25.0 and off_deg <= 36.0)

		demo.toggle_telescope(true)
		demo.telescope.set_target(demo.exoplanet_arrival_view.planet_id)
		var tele_ok: bool = demo.telescope.refresh(demo.sky_world)
		check("Helm TelescopeView resolves arrived exoplanet globe (whole disc)",
			tele_ok and demo.telescope.target_kind == "exoplanet"
			and demo.telescope.has_visible_disc()
			and demo.telescope._label.text.contains("whole disc"))
		demo.telescope.level = 2
		var tele_close: bool = demo.telescope.refresh(demo.sky_world)
		check("Helm TelescopeView resolves arrived exoplanet close limb",
			tele_close and demo.telescope._label.text.contains("close limb"))
		demo.toggle_telescope(false)

		demo.consoles.use("navigation", "open")
		var next_idx: int = demo.journey_map.index_of("HIP 71681")
		if next_idx < 0:
			next_idx = 0
		demo.journey_map.preselect(next_idx)
		demo.journey_tick()
		var committed2: bool = demo.consoles.use("navigation", "commit") and demo.journey_tick()
		check("Committing next journey clears arrived ExoplanetArrivalView cleanly",
			committed2 and demo.live_journey and not demo.exoplanet_arrival_view.is_active())

	demo.queue_free()
	await process_frame


func test_telescope_resolves_sol_planets_and_exoplanets() -> void:
	var sv := SystemView.new()
	sv.use_textures = false
	root.add_child(sv)
	var exo := ExoplanetArrivalView.new()
	root.add_child(exo)
	exo.configure_regime("technosignature", 4242, "Vela-Rim Beacon 29 b", "exo:vela29b")
	sv.set_meta("exoplanet_arrival_view", exo)

	var sample_world := {
		"system": {
			"bodies": [
				{"id": "sun", "name": "Sun", "kind": "star", "radius_km": 696340.0, "rel_km": {"x": 1.496e8, "y": 0.0, "z": 0.0}},
				{"id": "earth", "name": "Earth", "kind": "planet", "radius_km": 6371.0, "rel_km": {"x": 200000.0, "y": 0.0, "z": 0.0}, "sun_dir": {"x": 1.0, "y": 0.2, "z": 0.1}, "p_v": 0.367, "minnaert_k": 1.0, "r_au": 1.0},
				{"id": "jupiter", "name": "Jupiter", "kind": "planet", "radius_km": 69911.0, "rel_km": {"x": 7.5e8, "y": 1.0e8, "z": 0.0}, "sun_dir": {"x": 0.8, "y": 0.1, "z": 0.5}, "p_v": 0.52, "minnaert_k": 1.0, "r_au": 5.2},
				{"id": "saturn", "name": "Saturn", "kind": "planet", "radius_km": 58232.0, "rel_km": {"x": -1.4e9, "y": 2.0e8, "z": 0.0}, "sun_dir": {"x": 0.7, "y": 0.3, "z": 0.6}, "p_v": 0.47, "minnaert_k": 1.0, "r_au": 9.5},
			]
		}
	}

	var tv := TelescopeView.new()
	tv.sv = sv
	root.add_child(tv)

	for pid: String in ["earth", "jupiter", "saturn"]:
		tv.set_target(pid)
		tv.level = 1
		var picked := tv.pick_target(sample_world, exo)
		var ok_whole := tv.refresh(sample_world, exo)
		check("TelescopeView resolves Sol planet '%s' whole disc instead of 'no star in view'" % pid,
			str(picked.get("id", "")) == pid
			and ok_whole and tv.has_visible_disc()
			and not tv._label.text.contains("no star in view")
			and tv._label.text.contains("whole disc"))
		tv.level = 2
		var ok_close := tv.refresh(sample_world, exo)
		check("TelescopeView resolves Sol planet '%s' close limb magnification" % pid,
			ok_close and tv.has_visible_disc() and tv._label.text.contains("close limb"))

	tv.level = 1
	tv.set_target("exo:vela29b")
	var picked_exo := tv.pick_target(sample_world, exo)
	var ok_exo := tv.refresh(sample_world, exo)
	check("TelescopeView resolves explicit arrived exoplanet globe",
		str(picked_exo.get("kind", "")) == "exoplanet"
		and ok_exo and tv.has_visible_disc()
		and tv._label.text.contains("Vela-Rim Beacon 29 b"))

	var obs := ObsPanel.new()
	obs.size = Vector2(960, 560)
	root.add_child(obs)
	var idx := preload("res://ui/observation_index.gd").new()
	idx.load_files()
	var sinfo := preload("res://ui/star_info.gd").new()
	sinfo.load_files()
	obs.configure(idx, sinfo, sample_world, sv)
	obs.open_reference({"kind": "body", "id": "jupiter"}, "live")
	await process_frame
	check("ObservationPanel live mode displays resolved live Jupiter globe via TelescopeView",
		obs.mode == "live" and obs.live_view.visible
		and obs.live_view.target_id == "jupiter"
		and obs.live_view.has_visible_disc())

	check("ObservationPanel live mode switches to resolved live Saturn globe",
		obs.select_live_target("saturn")
		and obs.live_view.visible
		and obs.live_view.target_id == "saturn"
		and obs.live_view.has_visible_disc())

	obs.queue_free()
	tv.queue_free()
	exo.queue_free()
	sv.queue_free()
	await process_frame
