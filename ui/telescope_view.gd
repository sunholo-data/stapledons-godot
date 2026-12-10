class_name TelescopeView
extends PanelContainer
## R2-STAR-SURFACES D-111 A1 + Wave 10 W10-2: the helm's & ObservationPanel's live optical telescope.
## Resolves stars, Solar System planets/moons (Earth, Jupiter, Saturn, etc.), and arrived procedural
## exoplanet globes (ExoplanetArrivalView) at true optical magnification ("whole disc" and "close limb").
## The disc is drawn at N times its angular radius in a fixed 14 deg field (Camera3D stops at 1 deg).
## The Bow view stays true-size. Self-contained: its own SubViewport and World3D.

const PANEL_PX := 520
const FOV_DEG := 14.0 # the telescope camera's field; magnification scales the disc, not the field (Camera3D stops at 1 deg)
const FILL := 0.7 # "whole disc": the disc's diameter as a fraction of the panel
const FILL_RINGED := 0.46 # "whole disc" for ringed planets/exoplanets so the orbital rings fit in frame
const CELL_PX := 2.5 # "close": the magnification at which a convection cell is 2.5 px across
const MAX_HALF_RAD := 1.0 # the magnified disc's largest angular radius (rad): the camera stays outside the sphere
const N_MIN := 1.0
const N_MAX := 5000.0

var sv: SystemView
var exoplanet_view: ExoplanetArrivalView = null
var view_fov_deg := 78.0
var star_id := ""
var target_id := ""
var target_kind := ""
var requested_star_id := ""
var magnification := 1.0
var field_cropped := false
## 1 "whole disc" (the disc fills FILL of the panel), 2 "close" / "close limb" (cells CELL_PX across
## for stars, or zoomed limb/terminator view for planets & arrived exoplanets).
var level := 1
var _vp: SubViewport
var _cam: Camera3D
var _disc: MeshInstance3D
var _mat: ShaderMaterial
var _exo_disc: MeshInstance3D
var _exo_mat: ShaderMaterial
var _label: Label


func _init() -> void:
	name = "Telescope"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	add_child(box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	box.add_child(_label)
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(PANEL_PX, PANEL_PX)
	tex.name = "StellarDisc"
	box.add_child(tex)
	var hint := Label.new()
	hint.text = "true magnification · the Bow view is true size · T: whole disc, close, off"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 180
	hint.add_theme_font_size_override("font_size", 13)
	box.add_child(hint)
	_vp = SubViewport.new()
	_vp.size = Vector2i(PANEL_PX, PANEL_PX)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_AGX # the sky's one tonemap (InteriorSky)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 0.05
	_cam.far = 4000.0
	_vp.add_child(_cam)
	_cam.current = true
	_disc = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_disc.mesh = q
	_disc.extra_cull_margin = 16384.0
	_mat = ShaderMaterial.new()
	_mat.shader = SystemView.SHADER
	_disc.material_override = _mat
	_vp.add_child(_disc)
	_exo_disc = MeshInstance3D.new()
	_exo_disc.name = "ExoplanetDisc"
	var eq := QuadMesh.new()
	eq.size = Vector2(2, 2)
	_exo_disc.mesh = eq
	_exo_disc.extra_cull_margin = 16384.0
	_exo_mat = ShaderMaterial.new()
	_exo_mat.shader = ExoplanetArrivalView.get_shader()
	_exo_disc.material_override = _exo_mat
	_exo_disc.visible = false
	_vp.add_child(_exo_disc)
	tex.texture = _vp.get_texture()
	visibility_changed.connect(func(): set_active(is_visible_in_tree()))


func set_target(id: String) -> void:
	requested_star_id = id


func set_active(on: bool) -> void:
	if _vp != null: _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func has_visible_disc() -> bool:
	return (_disc != null and _disc.visible) or (_exo_disc != null and _exo_disc.visible)


func _resolve_exoplanet_view(override_view = null) -> ExoplanetArrivalView:
	if override_view is ExoplanetArrivalView:
		return override_view
	if exoplanet_view != null and is_instance_valid(exoplanet_view):
		return exoplanet_view
	if sv != null and sv.has_meta("exoplanet_arrival_view"):
		var meta_v: Variant = sv.get_meta("exoplanet_arrival_view")
		if meta_v is ExoplanetArrivalView and is_instance_valid(meta_v):
			return meta_v
	return null


## Legacy star-only selector (preserved strictly for helm/star tests: hidden explicit star never falls back).
func pick_star(world: Dictionary) -> String:
	if sv == null:
		return ""
	var best := ""
	var best_ang := 0.0
	for b_row: Variant in world.get("system", {}).get("bodies", []):
		if not (b_row is Dictionary):
			continue
		var bid := str(b_row.get("id", ""))
		if not requested_star_id.is_empty() and bid != requested_star_id:
			continue
		if str(b_row.get("kind", "")) != "star" or not sv.discs.has(bid) or not (sv.discs[bid] as MeshInstance3D).visible:
			continue
		var d := Planets.length64(Planets.world_of(b_row["rel_km"]))
		var a := Planets.angular_radius(float(b_row["radius_km"]), d)
		if a > best_ang:
			best_ang = a
			best = bid
	return best


## Unified optical target selector: resolves BOTH stars AND Sol planets/moons AND arrived exoplanets.
func pick_target(world: Dictionary, exo_view = null) -> Dictionary:
	var ev := _resolve_exoplanet_view(exo_view)
	var req := requested_star_id
	var req_clean := req.trim_prefix("unavailable:") if req.begins_with("unavailable:") else req
	var bodies: Array = world.get("system", {}).get("bodies", []) if world.get("system") is Dictionary else []

	if not req.is_empty():
		for b_row: Variant in bodies:
			if not (b_row is Dictionary):
				continue
			var bid := str(b_row.get("id", ""))
			if bid != req and bid != req_clean:
				continue
			var bkind := str(b_row.get("kind", ""))
			if bkind == "star":
				if sv != null and sv.discs.has(bid) and (sv.discs[bid] as MeshInstance3D).visible:
					return {"id": bid, "kind": "star", "source": "system_disc", "body": b_row}
				# Hidden explicit star never falls back to another star, unless an active exoplanet matches req_clean.
				if ev != null and ev.is_active() and _exoplanet_matches(ev, req, req_clean):
					return {"id": ev.planet_id, "kind": "exoplanet", "source": "exoplanet_view", "body": ev.target_descriptor()}
				return {}
			# Sol planets & moons (Earth, Jupiter, Saturn, Mars, Venus, etc.):
			if sv != null and sv.discs.has(bid) and (sv.discs[bid] as MeshInstance3D).visible:
				return {"id": bid, "kind": bkind, "source": "system_disc", "body": b_row}
			return {"id": bid, "kind": bkind, "source": "system_body_synthesized", "body": b_row}
		# Check active arrived exoplanet (matches planet_id, target_id, "exoplanet", or planet_name).
		if ev != null and ev.is_active() and _exoplanet_matches(ev, req, req_clean):
			return {"id": ev.planet_id, "kind": "exoplanet", "source": "exoplanet_view", "body": ev.target_descriptor()}
		return {}

	# No explicit target requested: prefer largest visible star disc, then active arrived exoplanet, then largest visible planet disc.
	var best_star := pick_star(world)
	if not best_star.is_empty():
		for b_row: Variant in bodies:
			if b_row is Dictionary and str(b_row.get("id", "")) == best_star:
				return {"id": best_star, "kind": "star", "source": "system_disc", "body": b_row}
	if ev != null and ev.is_active():
		return {"id": ev.planet_id, "kind": "exoplanet", "source": "exoplanet_view", "body": ev.target_descriptor()}
	if sv != null:
		var best_body: Dictionary = {}
		var best_ang := 0.0
		for b_row: Variant in bodies:
			if not (b_row is Dictionary):
				continue
			var bid := str(b_row.get("id", ""))
			if not sv.discs.has(bid) or not (sv.discs[bid] as MeshInstance3D).visible:
				continue
			var d := Planets.length64(Planets.world_of(b_row["rel_km"]))
			var a := Planets.angular_radius(float(b_row["radius_km"]), d)
			if a > best_ang:
				best_ang = a
				best_body = b_row
		if not best_body.is_empty():
			return {"id": str(best_body["id"]), "kind": str(best_body.get("kind", "planet")), "source": "system_disc", "body": best_body}
	return {}


static func _exoplanet_matches(ev: ExoplanetArrivalView, req: String, req_clean: String) -> bool:
	var rl := req_clean.to_lower()
	return req == ev.planet_id or req_clean == ev.planet_id \
		or req == ev.target_id or req_clean == ev.target_id \
		or rl == "exoplanet" \
		or rl == ev.planet_name.to_lower()


## Draw the star, planet, or arrived exoplanet in the live telescope SubViewport.
## Returns false when no live resolvable target matches.
func refresh(world: Dictionary, exo_view = null) -> bool:
	field_cropped = false
	var ev := _resolve_exoplanet_view(exo_view)
	if sv == null and ev == null:
		star_id = ""
		target_id = ""
		target_kind = ""
		_disc.visible = false
		_exo_disc.visible = false
		return false

	var picked := pick_target(world, ev)
	if picked.is_empty():
		star_id = ""
		target_id = ""
		target_kind = ""
		_label.text = "telescope · no live resolved view" if not requested_star_id.is_empty() else "telescope · no star or world in view"
		_disc.visible = false
		_exo_disc.visible = false
		return false

	target_id = str(picked["id"])
	target_kind = str(picked["kind"])
	star_id = target_id
	var source := str(picked["source"])
	var body: Dictionary = picked["body"]

	if source == "system_disc" and target_kind == "star":
		return _refresh_star_disc(body)
	if source == "system_disc":
		return _refresh_system_planet_disc(body)
	if source == "system_body_synthesized":
		return _refresh_synthesized_planet(body, world)
	if source == "exoplanet_view" and ev != null:
		return _refresh_exoplanet(ev)
	_disc.visible = false
	_exo_disc.visible = false
	return false


func _refresh_star_disc(body: Dictionary) -> bool:
	var bid := str(body["id"])
	var src: ShaderMaterial = (sv.discs[bid] as MeshInstance3D).material_override
	for u: Dictionary in src.shader.get_shader_uniform_list():
		_mat.set_shader_parameter(u.name, src.get_shader_parameter(u.name))
	var centre: Vector3 = src.get_shader_parameter("centre_w")
	var d := Planets.length64(Planets.world_of(body["rel_km"]))
	var ang := Planets.angular_radius(float(body["radius_km"]), d)
	var px_rad := deg_to_rad(FOV_DEG) / float(_vp.size.y)
	var surface0: Dictionary = body.get("surface", {})
	var cells := 2.0 * float(body["radius_km"]) / float(surface0.cell_km) if not surface0.is_empty() else 0.0
	var sc := scale_for(ang, level, cells, _vp.size.y)
	var half: float = sc.half
	field_cropped = half > deg_to_rad(FOV_DEG) * 0.5
	magnification = sc.n
	# Magnify by drawing the same star at N times its angular radius (the sky's material; surface
	# brightness, colour and Doppler are unchanged, as through a real telescope)
	_mat.set_shader_parameter("radius", centre.length() * sin(half))
	_mat.set_shader_parameter("bounded_draw", false)
	_mat.set_shader_parameter("beta_mag", 0.0)
	_cam.fov = FOV_DEG
	_cam.look_at_from_position(Vector3.ZERO, centre, Vector3.UP if absf(centre.normalized().y) < 0.95 else Vector3.RIGHT)
	var px_r := half / px_rad
	_mat.set_shader_parameter("ss", 3)
	var surface: Dictionary = body.get("surface", {})
	if not surface.is_empty():
		var basis := StarSurface.basis_of(body["pole"])
		var u := StarSurface.uniforms(surface, bid, float(body["radius_km"]), px_r, basis, -centre.normalized())
		_mat.set_shader_parameter("px_per_radius", px_r)
		_mat.set_shader_parameter("surf_on", u.surf_on and sv.surfaces_enabled)
		if u.surf_on and sv.surfaces_enabled:
			for k: String in ["cells_across", "sigma_t", "facula_sigma_t", "salt0", "salt1", "spot_count", "spots", "spot_temps"]:
				_mat.set_shader_parameter(k, u[k])
			_mat.set_shader_parameter("fade_w", u.fade_w)
			_mat.set_shader_parameter("body_basis", basis)
			_mat.set_shader_parameter("bb_lut", sv.bb_lut if sv.bb_lut != null else Blackbody.build_lut())
			_mat.set_shader_parameter("lut_log_tmin", log(Blackbody.LUT_T_MIN))
			_mat.set_shader_parameter("lut_log_tmax", log(Blackbody.LUT_T_MAX))
			_mat.set_shader_parameter("surf_norm", sv.surface_norm(bid + "@telescope", u.params, u.view_star, sv.surface_norm_wait).n)
	_disc.visible = true
	_exo_disc.visible = false
	_label.text = "telescope ×%s %s · %s" % [_fmt(magnification), field_label(half, level), str(body.get("name", bid))]
	return true


func _refresh_system_planet_disc(body: Dictionary) -> bool:
	var bid := str(body["id"])
	var src: ShaderMaterial = (sv.discs[bid] as MeshInstance3D).material_override
	for u: Dictionary in src.shader.get_shader_uniform_list():
		_mat.set_shader_parameter(u.name, src.get_shader_parameter(u.name))
	var centre: Vector3 = src.get_shader_parameter("centre_w")
	var d := Planets.length64(Planets.world_of(body["rel_km"]))
	var ang := maxf(Planets.angular_radius(float(body["radius_km"]), d), 1.0e-7)
	var ringed := int(src.get_shader_parameter("ring_count")) > 0 or bid == "saturn"
	var sc := planet_scale_for(ang, level, ringed)
	var half: float = sc.half
	field_cropped = half > deg_to_rad(FOV_DEG) * 0.5
	magnification = sc.n
	var drawn_r := centre.length() * sin(half)
	_mat.set_shader_parameter("radius", drawn_r)
	_mat.set_shader_parameter("bounded_draw", false)
	_mat.set_shader_parameter("beta_mag", 0.0)
	_mat.set_shader_parameter("ss", 3)
	# Ensure a legible eyepiece exposure for resolved planetary discs.
	var rho_v := float(src.get_shader_parameter("rho"))
	var lux_v := float(src.get_shader_parameter("lux"))
	if rho_v > 0.0 and lux_v > 0.0:
		var peak_l := rho_v * lux_v / PI
		var ideal_k := 0.85 / maxf(peak_l, 1.0e-6)
		_mat.set_shader_parameter("exposure", ideal_k)
	var sun_dir: Variant = src.get_shader_parameter("sun_dir_w")
	_aim_planet_camera(centre, sun_dir if sun_dir is Vector3 else Vector3(0.7, 0.2, 0.65), half)
	_disc.visible = true
	_exo_disc.visible = false
	_label.text = "telescope ×%s %s · %s" % [_fmt(magnification), planet_field_label(half, level), str(body.get("name", bid))]
	return true


func _refresh_synthesized_planet(body: Dictionary, world: Dictionary) -> bool:
	var bid := str(body["id"])
	var w := Planets.world_of(body["rel_km"]) if body.has("rel_km") else PackedFloat64Array([0.0, 0.0, -1.0e8])
	var dist := maxf(Planets.length64(w), float(body.get("radius_km", 6371.0)) * 2.0)
	var dir_w := Vector3(w[0] / dist, w[1] / dist, w[2] / dist).normalized()
	var centre := dir_w * Planets.PLACE
	var ang := maxf(Planets.angular_radius(float(body.get("radius_km", 6371.0)), dist), 1.0e-7)
	var sun_dir := Vector3(0.72, 0.22, 0.65).normalized()
	if body.has("sun_dir"):
		var sd := Planets.world_of(body["sun_dir"])
		var sl := Planets.length64(sd)
		if sl > 1.0e-12:
			sun_dir = Vector3(sd[0] / sl, sd[1] / sl, sd[2] / sl).normalized()
	var ringed := bid == "saturn" or not str(body.get("ring_id", "")).is_empty()
	var sc := planet_scale_for(ang, level, ringed)
	var half: float = sc.half
	field_cropped = half > deg_to_rad(FOV_DEG) * 0.5
	magnification = sc.n
	var drawn_r := centre.length() * sin(half)

	# Prefer SystemView's real planetary albedo/cloud maps + ring bands when textures are available.
	var used_sv_tex := false
	if sv != null and sv.use_textures and sv.albedo_table.has(bid):
		var tex := sv._textures(bid)
		var row: Dictionary = sv.albedo_table.get(bid, {})
		var kk := float(body.get("minnaert_k", row.get("k", 1.0)))
		if not tex.is_empty() and is_equal_approx(float(row.get("k", -1.0)), kk):
			_mat.set_shader_parameter("centre_w", centre)
			_mat.set_shader_parameter("radius", drawn_r)
			_mat.set_shader_parameter("star", false)
			_mat.set_shader_parameter("bounded_draw", false)
			_mat.set_shader_parameter("beta_mag", 0.0)
			_mat.set_shader_parameter("ss", 3)
			_mat.set_shader_parameter("sun_dir_w", sun_dir)
			_mat.set_shader_parameter("tint", Blackbody.rgb_unit_luminance(Planets.T_SUN))
			_mat.set_shader_parameter("minnaert_k", kk)
			var rho_v := Planets.rho_from_geometric_albedo(float(body.get("p_v", 0.35)), kk)
			_mat.set_shader_parameter("rho", rho_v)
			var lux_v := 1000.0
			_mat.set_shader_parameter("lux", lux_v)
			_mat.set_shader_parameter("exposure", 0.85 / maxf(rho_v * lux_v / PI, 1.0e-5))
			_mat.set_shader_parameter("body_basis", Planets.body_basis(body["pole"], float(body["w_deg"])) if body.has("pole") and body.has("w_deg") else Basis.IDENTITY)
			_mat.set_shader_parameter("textured", true)
			_mat.set_shader_parameter("albedo_tex", tex[0])
			_mat.set_shader_parameter("clouds", tex.size() > 1)
			if tex.size() > 1:
				_mat.set_shader_parameter("cloud_tex", tex[1])
			_mat.set_shader_parameter("albedo_mean", float(row["mean"]))
			_mat.set_shader_parameter("tex_lod", 0.0)
			# Upload rings if present in world.system.rings.
			var bands := PackedVector4Array()
			var outer_r := 1.0
			var r_tint := Vector3.ONE
			var ring_id := str(body.get("ring_id", ""))
			if not ring_id.is_empty():
				for r_row: Variant in world.get("system", {}).get("rings", []):
					if r_row is Dictionary and str(r_row.get("host", "")) == ring_id:
						var rad_km := maxf(float(body.get("radius_km", 58232.0)), 1.0)
						for bnd: Dictionary in r_row.get("bands", []):
							bands.append(Vector4(float(bnd.r_in_km) / rad_km, float(bnd.r_out_km) / rad_km, float(bnd.tau), float(bnd.w0)))
							outer_r = maxf(outer_r, float(bnd.r_out_km) / rad_km)
						var rt: Dictionary = r_row.get("tint", {"r": 1.0, "g": 1.0, "b": 1.0})
						r_tint = Vector3(float(rt.r), float(rt.g), float(rt.b))
						break
			var rc := bands.size()
			while bands.size() < 16:
				bands.append(Vector4.ZERO)
			_mat.set_shader_parameter("ring_count", rc)
			_mat.set_shader_parameter("ring_bands", bands)
			_mat.set_shader_parameter("ring_outer", outer_r)
			_mat.set_shader_parameter("ring_tint", r_tint)
			_disc.visible = true
			_exo_disc.visible = false
			used_sv_tex = true

	if not used_sv_tex:
		ExoplanetArrivalView.apply_sol_planet_to_material(_exo_mat, body, centre, drawn_r, sun_dir)
		_disc.visible = false
		_exo_disc.visible = true

	_aim_planet_camera(centre, sun_dir, half)
	_label.text = "telescope ×%s %s · %s" % [_fmt(magnification), planet_field_label(half, level), str(body.get("name", bid.capitalize()))]
	return true


func _refresh_exoplanet(ev: ExoplanetArrivalView) -> bool:
	var centre := ev.direction_world * Planets.PLACE
	var ang := maxf(ev.angular_radius_rad, 1.0e-4)
	var sc := planet_scale_for(ang, level, ev.has_ring)
	var half: float = sc.half
	field_cropped = half > deg_to_rad(FOV_DEG) * 0.5
	magnification = sc.n
	var drawn_r := centre.length() * sin(half)
	ev.apply_to_material(_exo_mat, centre, drawn_r, 1.2)
	_aim_planet_camera(centre, ev.sun_dir_world, half)
	_disc.visible = false
	_exo_disc.visible = true
	_label.text = "telescope ×%s %s · %s (%s)" % [_fmt(magnification), planet_field_label(half, level), ev.planet_name, ev.regime_label()]
	return true


func _aim_planet_camera(centre: Vector3, sun_dir_w: Vector3, half_rad: float) -> void:
	_cam.fov = FOV_DEG
	var aim_dir := centre.normalized()
	if level >= 2:
		# Offset slightly toward the sunlit terminator/limb on close-limb view so surface & atmosphere detail shine.
		var tangent := sun_dir_w - aim_dir * sun_dir_w.dot(aim_dir)
		if tangent.length_squared() > 1.0e-6:
			var shift := minf(half_rad * 0.42, deg_to_rad(FOV_DEG) * 0.35)
			aim_dir = (aim_dir * cos(shift) + tangent.normalized() * sin(shift)).normalized()
	var up := Vector3.UP if absf(aim_dir.y) < 0.95 else Vector3.RIGHT
	_cam.look_at_from_position(Vector3.ZERO, aim_dir * centre.length(), up)


static func field_label(half: float, lvl: int) -> String:
	if half > deg_to_rad(FOV_DEG) * 0.5: return "native field crop"
	return "whole disc" if lvl == 1 else "close"


static func planet_field_label(half: float, lvl: int) -> String:
	if lvl >= 2:
		return "close limb"
	if half > deg_to_rad(FOV_DEG) * 0.5:
		return "native field crop"
	return "whole disc"


## Optical scaling for planets & exoplanets: level 1 fills FILL (or FILL_RINGED) of the panel,
## level 2 ("close limb") zooms ~3x beyond whole disc into the illuminated limb & terminator.
static func planet_scale_for(ang: float, lvl: int, ringed: bool = false) -> Dictionary:
	var fill_frac := FILL_RINGED if ringed else FILL
	var base_half := fill_frac * 0.5 * deg_to_rad(FOV_DEG)
	var want_half := base_half * 3.1 if lvl >= 2 else base_half
	var safe_ang := maxf(ang, 1.0e-7)
	var n := clampf(want_half / safe_ang, N_MIN, N_MAX)
	var half := minf(safe_ang * n, MAX_HALF_RAD)
	# Guarantee distant planets (e.g. Jupiter/Saturn at >5 AU) still resolve cleanly at telescope aperture.
	if half < want_half * 0.35 and want_half <= MAX_HALF_RAD:
		half = want_half
		n = clampf(half / safe_ang, N_MIN, N_MAX)
	return {"half": half, "n": n}


## The magnified disc's angular radius in the panel and the true magnification N for a star of
## angular radius ang: level 1 fills FILL of the panel, level 2 makes a convection cell CELL_PX
## across (cells: across the diameter, 0 if unknown); N is clamped to [N_MIN, N_MAX] and the drawn
## radius to MAX_HALF_RAD.
static func scale_for(ang: float, lvl: int, cells: float, panel_px: int) -> Dictionary:
	var px_rad := deg_to_rad(FOV_DEG) / float(panel_px)
	var want_half := FILL * 0.5 * deg_to_rad(FOV_DEG)
	if lvl == 2 and cells > 0.0:
		want_half = CELL_PX * cells * 0.5 * px_rad
	var n := clampf(want_half / ang, N_MIN, N_MAX)
	var half := minf(ang * n, MAX_HALF_RAD)
	return {"half": half, "n": half / ang}


static func _fmt(n: float) -> String:
	return "%d" % roundi(n) if n >= 10.0 else "%.1f" % n
