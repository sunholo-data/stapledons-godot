extends Control
const Info = preload("res://ui/star_info.gd")
const StarProjection = preload("res://sky/star_projection.gd")
const Occlusion = preload("res://ui/star_occlusion.gd")
const BodyInfo = preload("res://ui/body_info.gd")
const StarLight = preload("res://demos/ship_star_light.gd")
const Constellations = preload("res://ui/constellation_overlay.gd")
const BODY_PREFIX := "body:"
const DIRECT_BODY_MIN_RADIUS_PX := 6.0
signal open_map(id: String)
signal open_telescope(reference: Dictionary)
var info := Info.new()
var occlusion := Occlusion.new()
var demo: Node
var held := false
var suppressed := false
var candidates: Array = []
var eligible: Array = []
## Sky row -> the catalogue record id it is inspected as (record_id).
var record_ids := {}
var selected_id := ""
var card := PanelContainer.new()
var content := VBoxContainer.new()
var hovered: Array = []
var direct_candidates: Array = []
var direct_hovered: Array = []
var _direct_had_hover := false
var _field_count := -1
var _identity_revision := -1
var _sample_cache := {}
var _cache_signature: Array = []
var constellations: Control
func setup(host: Node) -> void:
	demo = host
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.load_files()
	var guide_canvas := CanvasLayer.new();guide_canvas.layer=-30;demo.add_child(guide_canvas)
	constellations=Constellations.new();guide_canvas.add_child(constellations);constellations.setup(demo,self)
	occlusion.build(demo.geometry)
	add_child(card)
	var margin := MarginContainer.new();card.add_child(margin);margin.add_child(content)
	for side in ["left","top","right","bottom"]:margin.add_theme_constant_override("margin_"+side,12)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.hide()
	demo.get_window().focus_exited.connect(func():set_held(false))
func set_held(value: bool) -> void:
	held = value and not suppressed
	if not held:candidates.clear(); hovered.clear()
	else:direct_candidates.clear(); direct_hovered.clear()
	if constellations!=null:constellations.update_view()
	queue_redraw()
## The catalogue record a sky row stands for. Tiers store Gaia sources as the bare
## source number while the catalogue (and navigation) key them "Gaia DR3 n", and a
## fallback pin is "pin:<id>": without this every Gaia-identified star, among them most
## free-navigation destinations (Barnard's Star), was never offered to I.
func record_id(row_id: String) -> String:
	var id := row_id.trim_prefix("pin:")
	if info.records.has(id):return id
	if not id.is_empty() and id.is_valid_int() and info.records.has("Gaia DR3 "+id):return "Gaia DR3 "+id
	return ""
func reindex() -> void:
	eligible.clear();record_ids.clear()
	var field: Starfield = demo.sky.starfield
	var counts := {}
	var rows := {}
	for i in field.count:
		if i >= field.ids.size() or field.ids[i] in field.pinned_ids:continue
		var id := record_id(field.ids[i])
		if id.is_empty():continue
		counts[id] = counts.get(id,0)+1;rows[i] = id
	for i in rows:
		if counts[rows[i]] == 1:eligible.append(i);record_ids[i] = rows[i]
	_field_count = field.count
	_identity_revision = field.identity_revision
func update_candidates() -> void:
	candidates.clear()
	if suppressed or not held:return
	var sky: InteriorSky = demo.sky
	var field := sky.starfield
	if field.identity_revision != _identity_revision:reindex()
	if not demo.sky_only:occlusion.refresh(demo.camera)
	var px := Vector2(demo.geometry_view.size)
	var ctx := StarProjection.context(field)
	# Camera pan changes projection/occlusion, not the apparent physics ray.
	# Invalidate on actual uploaded observer/photometry or identity changes.
	var signature: Array = [field.identity_revision,field.replacement_revision,field.rebases,field.origin,ctx.ship,ctx.b,ctx.g,ctx.bh,ctx.om,ctx.exposure,ctx.floor_flux,ctx.floor_peak,ctx.min_r2,ctx.cull_peak]
	if signature != _cache_signature:
		_sample_cache.clear();_cache_signature = signature
	var view := sky.camera.global_basis.transposed()
	var focal := .5*px.y/tan(deg_to_rad(sky.camera.fov)*.5)
	var canvas_to_pixel := get_viewport().get_stretch_transform()*get_global_transform_with_canvas()
	for k in eligible:
		if not _sample_cache.has(k):_sample_cache[k] = StarProjection.direction(field,k,ctx)
		var sample: Dictionary = _sample_cache[k]
		if sample.is_empty():continue
		var local: Vector3 = view*sample.direction
		if local.z >= 0.:continue
		var point := Vector2(px.x*.5-focal*local.x/local.z,px.y*.5+focal*local.y/local.z)
		if not Rect2(Vector2.ZERO,px).has_point(point):continue
		if not sample.has("visible"):sample.visible = StarProjection.visible(field,k,sample,ctx)
		if not sample.visible:continue
		# The astronomical renderer has opaque foreground surfaces too.
		# Ship BVH alone cannot hide a background star behind a planet or Sun.
		var observed:Vector3=sample.direction
		var replacement:Dictionary=sample.get("replacement",{})
		if sky.system_view!=null and sky.system_view.visible and sky.system_view.occludes_direction(PackedFloat64Array([observed.x,observed.y,observed.z]),replacement.get("body_id",""),replacement.get("distance",INF)):continue
		var ray: Vector3 = demo.camera.project_ray_normal(point)
		if not demo.sky_only and occlusion.blocked(demo.camera.global_position,ray):continue
		candidates.append({id=record_ids[k],point=canvas_to_pixel.affine_inverse()*point,pixel=point,index=k})
	_add_body_candidates(sky,view,focal,px,canvas_to_pixel)
	queue_redraw()

## Finite bodies the sky renderer draws (Sun, planets, moons, finite stars, exoplanets):
## at the drawn, aberrated centre, sized by their apparent disc, hidden by the ship and
## by nearer bodies exactly as catalogue stars are.
func _add_body_candidates(sky: InteriorSky, view: Basis, focal: float, px: Vector2, canvas_to_pixel: Transform2D) -> void:
	var sv: SystemView = sky.system_view
	if sv == null or not sv.visible:return
	for b: Dictionary in sv.last_system.get("bodies", []):
		var dist := Planets.length64(Planets.world_of(b.rel_km))
		# The initial Sol snapshot can put the observer at the Sun's catalogue origin.
		# There is no direction or projected disc at zero distance; never offer an I ring.
		if not is_finite(dist) or dist <= 0.0:continue
		var dir := StarLight.apparent_direction(sv, b.rel_km, b.radius_km)
		var observed := Vector3(dir[0], dir[1], dir[2])
		var local: Vector3 = view*observed
		if not local.is_finite() or local.z >= 0.:continue
		var point := Vector2(px.x*.5-focal*local.x/local.z,px.y*.5+focal*local.y/local.z)
		var radius_px := focal*tan(Planets.angular_radius(b.radius_km, dist))
		if not point.is_finite() or not is_finite(radius_px):continue
		if not Rect2(-Vector2.ONE*radius_px,px+Vector2.ONE*2.*radius_px).has_point(point):continue
		# A planet or moon of a distant system is an unresolved, invisible speck; offer
		# only stars there (Mark at TRAPPIST-1 should not get 21 Solar System bodies).
		if b.get("kind","") != "star" and radius_px < .5 and dist > 1000.*BodyInfo.AU_KM:continue
		if sv.occludes_direction(dir, b.id, dist):continue
		var ray: Vector3 = demo.camera.project_ray_normal(point.clamp(Vector2.ZERO, px))
		if not demo.sky_only and occlusion.blocked(demo.camera.global_position,ray):continue
		var scale := (canvas_to_pixel.affine_inverse().basis_xform(Vector2(1,0))).length()
		candidates.append({id=BODY_PREFIX+b.id,body=b,point=canvas_to_pixel.affine_inverse()*point,pixel=point,radius=radius_px*scale,radius_px=radius_px,distance_km=dist})
func _process(_delta: float) -> void:
	if demo == null:return
	suppressed = demo.benchmark.running or (demo.navigation_window != null and demo.navigation_window.visible) or demo.controls.visible or demo.camera_mode == "console"
	if suppressed:set_held(false)
	if held:
		update_candidates()
		hovered = at_point(get_local_mouse_position())
		queue_redraw()
	else:
		if _direct_pick_allowed():
			update_direct_candidates()
			direct_hovered = direct_at_point(get_local_mouse_position())
			var has_h := not direct_hovered.is_empty()
			if has_h or _direct_had_hover:
				_direct_had_hover = has_h
				queue_redraw()
		elif not direct_candidates.is_empty() or not direct_hovered.is_empty() or _direct_had_hover:
			direct_candidates.clear()
			direct_hovered.clear()
			_direct_had_hover = false
			queue_redraw()
	if constellations!=null:constellations.update_view()

## Wave-15 Slice F: Passive direct hover & 1-click nearby 3D body picking through the Bridge window
## (active when not holding I, in strategy_mode, outside display-audit recordings, and unblocked by modals).
func _direct_pick_allowed() -> bool:
	if demo == null or held or suppressed:
		return false
	if not str(demo.setup_options.get("record", "")).is_empty():
		return false
	var cons: Variant = demo.get("consoles")
	if cons == null or not bool(cons.get("strategy_mode")):
		return false
	if cons.panel != null and cons.panel.visible:
		return false
	if cons.command != null and cons.command.visible:
		return false
	if demo.navigation_window != null and demo.navigation_window.visible:
		return false
	if demo.telescope != null and demo.telescope.visible:
		return false
	if demo.crossing_review != null and demo.crossing_review.visible:
		return false
	if demo.codex != null and demo.codex.panel != null and demo.codex.panel.visible:
		return false
	if demo.has_method("body_closeup_open") and demo.body_closeup_open():
		return false
	if demo.has_method("ai_keys_open") and demo.ai_keys_open():
		return false
	if demo.ship_hud != null and demo.ship_hud.tab_panel != null and demo.ship_hud.tab_panel.visible:
		return false
	if card.visible:
		return false
	return true

func _control_blocks_point(ctrl: Control, point: Vector2) -> bool:
	if ctrl == null or not ctrl.visible or not ctrl.is_visible_in_tree():
		return false
	if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP and ctrl.get_global_rect().has_point(point):
		return true
	for child in ctrl.get_children():
		if child is Control and _control_blocks_point(child as Control, point):
			return true
	return false

func _point_over_blocking_ui(point: Vector2) -> bool:
	if demo == null:
		return false
	if is_inside_tree():
		var hovered_ctrl := get_viewport().gui_get_hovered_control()
		if hovered_ctrl != null and hovered_ctrl != self and hovered_ctrl.visible and hovered_ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			if hovered_ctrl.get_global_rect().has_point(point):
				return true
	if demo.ship_hud != null:
		for hud_ctrl in [demo.ship_hud.strip, demo.ship_hud.column, demo.ship_hud.corner]:
			if hud_ctrl is Control and _control_blocks_point(hud_ctrl as Control, point):
				return true
	var cons: Variant = demo.get("consoles")
	if cons != null and cons.get("panel_layer") != null:
		for child in (cons.get("panel_layer") as Node).get_children():
			if child is Control and _control_blocks_point(child as Control, point):
				return true
	return false

func _ray_unoccluded(px_point: Vector2, radius_px: float, viewport_px: Vector2) -> bool:
	if demo.sky_only:
		return true
	var c_clamped := px_point.clamp(Vector2.ZERO, viewport_px)
	if not occlusion.blocked(demo.camera.global_position, demo.camera.project_ray_normal(c_clamped)):
		return true
	if radius_px >= 14.0:
		var r := minf(radius_px * 0.55, 160.0)
		for offset: Vector2 in [Vector2(0.0, -r), Vector2(r, 0.0), Vector2(-r, 0.0), Vector2(0.0, r)]:
			var probe_px := (px_point + offset).clamp(Vector2.ZERO, viewport_px)
			if not occlusion.blocked(demo.camera.global_position, demo.camera.project_ray_normal(probe_px)):
				return true
	return false

func update_direct_candidates() -> Array:
	direct_candidates.clear()
	if not _direct_pick_allowed():
		direct_hovered.clear()
		return direct_candidates
	var sky: InteriorSky = demo.sky
	if sky == null or sky.camera == null:
		return direct_candidates
	var px := Vector2(demo.geometry_view.size)
	if px.x <= 0.0 or px.y <= 0.0:
		return direct_candidates
	if not demo.sky_only:
		occlusion.refresh(demo.camera)
	var view := sky.camera.global_basis.transposed()
	var focal := 0.5 * px.y / tan(deg_to_rad(sky.camera.fov) * 0.5)
	var canvas_to_pixel := get_viewport().get_stretch_transform() * get_global_transform_with_canvas()
	var inv_c2p := canvas_to_pixel.affine_inverse()
	var scale := (inv_c2p.basis_xform(Vector2(1.0, 0.0))).length()

	# 1. Nearby resolved 3D bodies in sky.system_view (radius_px >= 6.0).
	var sv: SystemView = sky.system_view
	if sv != null and sv.visible:
		for b: Dictionary in sv.last_system.get("bodies", []):
			var dist := Planets.length64(Planets.world_of(b.rel_km))
			if not is_finite(dist) or dist <= 0.0:
				continue
			var dir := StarLight.apparent_direction(sv, b.rel_km, b.radius_km)
			var observed := Vector3(dir[0], dir[1], dir[2])
			var local: Vector3 = view * observed
			if not local.is_finite() or local.z >= 0.0:
				continue
			var point := Vector2(px.x * 0.5 - focal * local.x / local.z, px.y * 0.5 + focal * local.y / local.z)
			var radius_px := focal * tan(Planets.angular_radius(b.radius_km, dist))
			if not point.is_finite() or not is_finite(radius_px) or radius_px < DIRECT_BODY_MIN_RADIUS_PX:
				continue
			if not Rect2(-Vector2.ONE * radius_px, px + Vector2.ONE * 2.0 * radius_px).has_point(point):
				continue
			if sv.occludes_direction(dir, b.id, dist):
				continue
			if not _ray_unoccluded(point, radius_px, px):
				continue
			direct_candidates.append({
				"id": BODY_PREFIX + str(b.id),
				"body_id": str(b.id),
				"name": str(b.get("name", b.id)),
				"kind": str(b.get("kind", "planet")),
				"source": "system_view",
				"body": b,
				"point": inv_c2p * point,
				"pixel": point,
				"radius": radius_px * scale,
				"radius_px": radius_px,
				"distance_km": dist,
			})

	# 2. Active procedural arrival exoplanet globe (ExoplanetArrivalView).
	var exo: Variant = demo.get("exoplanet_arrival_view")
	if exo is ExoplanetArrivalView and (exo as ExoplanetArrivalView).is_active():
		var pick: Dictionary = (exo as ExoplanetArrivalView).screen_pick_info(sky.camera, px)
		if bool(pick.get("active", false)):
			var center_px: Vector2 = pick["center_px"]
			var radius_px := float(pick.get("radius_px", 24.0))
			if radius_px > 0.0 and _ray_unoccluded(center_px, radius_px, px):
				direct_candidates.append({
					"id": "exoplanet:" + str(pick.get("id", (exo as ExoplanetArrivalView).planet_id)),
					"body_id": str(pick.get("id", (exo as ExoplanetArrivalView).planet_id)),
					"name": str(pick.get("name", (exo as ExoplanetArrivalView).planet_name)),
					"kind": "exoplanet",
					"regime": str(pick.get("regime", (exo as ExoplanetArrivalView).regime)),
					"regime_label": str(pick.get("regime_label", (exo as ExoplanetArrivalView).regime_label())),
					"source": "exoplanet_arrival",
					"spec": pick.get("spec", (exo as ExoplanetArrivalView).target_descriptor()),
					"point": inv_c2p * center_px,
					"pixel": center_px,
					"radius": radius_px * scale,
					"radius_px": radius_px,
					"distance_km": 50000.0,
				})

	# 3. Active spinning Kerr black hole backdrop (ArrivalKerrBackdrop).
	var kerr: Variant = demo.get("arrival_kerr_backdrop")
	if kerr is ArrivalKerrBackdrop and (kerr as ArrivalKerrBackdrop).is_active():
		var kb := kerr as ArrivalKerrBackdrop
		var local_k: Vector3 = view * kb.hole_dir_world.normalized()
		if local_k.is_finite() and local_k.z < 0.0:
			var point_k := Vector2(px.x * 0.5 - focal * local_k.x / local_k.z, px.y * 0.5 + focal * local_k.y / local_k.z)
			var psi_rad := maxf(maxf(kb.prograde_psi_rad, kb.retrograde_psi_rad), 0.025)
			var radius_k := focal * tan(clampf(psi_rad, 0.01, 1.2))
			if point_k.is_finite() and is_finite(radius_k) and radius_k > 0.0:
				if Rect2(-Vector2.ONE * radius_k, px + Vector2.ONE * 2.0 * radius_k).has_point(point_k) and _ray_unoccluded(point_k, radius_k, px):
					var kslug := kb.label.to_lower().replace(" ", "_")
					direct_candidates.append({
						"id": "kerr:" + kslug,
						"body_id": "kerr:" + kslug,
						"name": kb.label,
						"kind": "black_hole",
						"source": "arrival_kerr",
						"spec": {
							"id": "kerr:" + kslug,
							"name": kb.label,
							"kind": "black_hole",
							"mass_msun": kb.mass_msun,
							"spin": kb.spin,
							"r_rs": kb.r_rs,
							"prograde_psi_rad": kb.prograde_psi_rad,
							"retrograde_psi_rad": kb.retrograde_psi_rad,
							"hole_dir_world": kb.hole_dir_world,
							"spin_axis_world": kb.spin_axis_world,
						},
						"point": inv_c2p * point_k,
						"pixel": point_k,
						"radius": radius_k * scale,
						"radius_px": radius_k,
						"distance_km": kb.r_rs * (Kerr.rs_metres(kb.mass_msun) / 1000.0),
					})

	return direct_candidates

func direct_at_point(point: Vector2) -> Array:
	if direct_candidates.is_empty() or _point_over_blocking_ui(point):
		return []
	if not demo.sky_only:
		var px := Vector2(demo.geometry_view.size)
		var c2p := get_viewport().get_stretch_transform() * get_global_transform_with_canvas()
		var pixel := (c2p * point).clamp(Vector2.ZERO, px)
		if occlusion.blocked(demo.camera.global_position, demo.camera.project_ray_normal(pixel)):
			return []
	var hits := direct_candidates.filter(func(c: Dictionary) -> bool:
		return (c["point"] as Vector2).distance_to(point) <= maxf(14.0, float(c.get("radius", 0.0)) + 8.0))
	if hits.is_empty():
		return []
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_in: bool = (a["point"] as Vector2).distance_to(point) <= float(a.get("radius", 0.0))
		var b_in: bool = (b["point"] as Vector2).distance_to(point) <= float(b.get("radius", 0.0))
		if a_in != b_in:
			return a_in
		var a_exo := str(a.get("source", "")) == "exoplanet_arrival"
		var b_exo := str(b.get("source", "")) == "exoplanet_arrival"
		if a_exo != b_exo:
			return a_exo
		return float(a.get("distance_km", INF)) < float(b.get("distance_km", INF)))
	return [hits[0]]

func build_closeup_spec(candidate: Dictionary) -> Dictionary:
	if candidate.has("spec") and candidate["spec"] is Dictionary:
		var s: Dictionary = (candidate["spec"] as Dictionary).duplicate(true)
		if not s.has("name"):
			s["name"] = str(candidate.get("name", s.get("id", "Body")))
		if not s.has("kind"):
			s["kind"] = str(candidate.get("kind", "exoplanet"))
		if not s.has("distance_km"):
			s["distance_km"] = float(candidate.get("distance_km", 0.0))
		return s
	var b: Dictionary = candidate.get("body", {}) if candidate.get("body") is Dictionary else {}
	var bid := str(b.get("id", candidate.get("body_id", "")))
	var out := {
		"id": bid,
		"body_id": bid,
		"name": str(b.get("name", candidate.get("name", bid.capitalize()))),
		"kind": str(b.get("kind", candidate.get("kind", "planet"))),
		"radius_km": float(b.get("radius_km", 6371.0)),
		"teff_k": float(b.get("teff_k", 5772.0)),
		"distance_km": float(candidate.get("distance_km", 0.0)),
		"catalogue_id": str(b.get("catalogue_id", "")),
		"host": str(b.get("host", "")),
		"source": str(b.get("source", "")),
	}
	if b.has("rel_km"):
		out["rel_km"] = b["rel_km"]
	if b.has("sun_dir"):
		out["sun_dir"] = b["sun_dir"]
	return out

func click_direct_at(point: Vector2) -> bool:
	if not _direct_pick_allowed():
		return false
	if direct_candidates.is_empty():
		update_direct_candidates()
	var hits := direct_at_point(point)
	if hits.is_empty():
		return false
	var spec := build_closeup_spec(hits[0])
	if demo != null and demo.has_method("open_body_closeup"):
		return bool(demo.open_body_closeup(spec))
	return false
## R1-SHIP-UI dwell label: the same pick as I + click, read only, at one point (no card,
## no hold left behind).
func probe(point: Vector2) -> Array:
	if suppressed:return []
	var was := held
	held = true
	update_candidates()
	var hits := at_point(point)
	held = was
	if not was:candidates.clear()
	return hits
func at_point(point: Vector2) -> Array:
	var hits := candidates.filter(func(candidate):return candidate.point.distance_to(point) <= maxf(12., candidate.get("radius", 0.)+4.))
	# A click on a body's disc means that body (the nearest drawn one if several overlap),
	# not the catalogue stars that happen to lie behind or around it.
	var bodies := hits.filter(func(c):return c.has("body"))
	if not bodies.is_empty():
		bodies.sort_custom(func(a,b):return a.distance_km < b.distance_km)
		var inside := bodies.filter(func(c):return c.point.distance_to(point) <= maxf(12., c.radius))
		# On a drawn disc, the nearest body whose disc it is; otherwise (two small discs
		# inside the 12 px pick radius, alpha Cen A beside the nearer B) the closest centre.
		var on_disc := inside.filter(func(c):return c.point.distance_to(point) <= c.radius)
		if not on_disc.is_empty():return [on_disc[0]]
		if not inside.is_empty():
			inside.sort_custom(func(a,b):return a.point.distance_to(point) < b.point.distance_to(point))
			return [inside[0]]
	return hits
func inspect(id: String) -> bool:
	if id.begins_with(BODY_PREFIX):return inspect_body(id.trim_prefix(BODY_PREFIX))
	if not info.records.has(id):return false
	if demo.ship_hud != null: demo.ship_hud.hide_card("medium_here")
	selected_id = id
	_clear_card()
	var facts := Label.new(); facts.text = info.text(id)
	facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; facts.custom_minimum_size.x = 310
	content.add_child(facts)
	var row := HBoxContainer.new();content.add_child(row)
	var map := Button.new();map.text = "Open in map";map.pressed.connect(func():open_map.emit(id));row.add_child(map)
	var telescope := Button.new();telescope.text = "Telescope";telescope.pressed.connect(func():open_telescope.emit({"kind":"catalogue","id":id}));row.add_child(telescope)
	var close := Button.new();close.text = "Close";close.pressed.connect(close_card);row.add_child(close)
	_show_card()
	return true
func _body_of(body_id: String) -> Dictionary:
	var sv: SystemView = demo.sky.system_view
	if sv == null:return {}
	for b: Dictionary in sv.last_system.get("bodies", []):
		if b.id == body_id:return b
	return {}
func inspect_body(body_id: String) -> bool:
	if demo.ship_hud != null: demo.ship_hud.hide_card("medium_here")
	var b := _body_of(body_id)
	if b.is_empty():return false
	selected_id = BODY_PREFIX+body_id
	_clear_card()
	var facts := Label.new(); facts.text = BodyInfo.text(b, info)
	facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; facts.custom_minimum_size.x = 310
	content.add_child(facts)
	var row := HBoxContainer.new();content.add_child(row)
	var cat := str(b.get("catalogue_id",""))
	var telescope := Button.new();telescope.text = "Telescope";telescope.pressed.connect(func():open_telescope.emit({"kind":"body","id":body_id}));row.add_child(telescope)
	if not cat.is_empty() and info.records.has(cat):
		var map := Button.new();map.text = "Open in map";map.pressed.connect(func():open_map.emit(cat));row.add_child(map)
	var close := Button.new();close.text = "Close";close.pressed.connect(close_card);row.add_child(close)
	_show_card()
	return true
func _label_of(c: Dictionary) -> String:
	return str(c.body.get("name", c.body.id)) if c.has("body") else info.display_name(c.id)
func _clear_card() -> void:
	for child in content.get_children():content.remove_child(child);child.queue_free()
func _show_card() -> void:
	card.position = Vector2(maxf(12.,size.x-350.),maxf(160.,size.y-235.));card.size = Vector2(330,0);card.show()
	_place_card.call_deferred()
## Keep the whole card on screen once its wrapped text has a height (body cards are
## longer than catalogue cards).
func _place_card() -> void:
	card.reset_size()
	var h := card.get_combined_minimum_size().y
	card.position.y = clampf(size.y-h-12.,12.,maxf(12.,size.y-235.))
func close_card() -> void:
	selected_id = "";card.hide()
func click_at(point: Vector2) -> bool:
	if not held or suppressed:return false
	var hits := at_point(point)
	if hits.is_empty(): demo.show_medium_at(point)
	if hits.size() == 1:return inspect(hits[0].id)
	if hits.size() > 1:
		selected_id = ""
		_clear_card()
		var title := Label.new();title.text = "Overlapping sources — choose exact ID";content.add_child(title)
		var scroll := ScrollContainer.new();scroll.custom_minimum_size = Vector2(310,130);scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;content.add_child(scroll)
		var list := VBoxContainer.new();list.size_flags_horizontal = Control.SIZE_EXPAND_FILL;scroll.add_child(list)
		for hit in hits:
			var button := Button.new();button.text = _label_of(hit) if hit.has("body") else "%s · %s" % [info.display_name(hit.id),hit.id]
			button.tooltip_text = button.text;button.clip_text = true;button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(inspect.bind(hit.id));list.add_child(button)
		var close := Button.new();close.text = "Close";close.pressed.connect(close_card);content.add_child(close)
		_show_card()
	return true # I-click never propagates to walking, even on empty sky
## A text field has keyboard focus: on the main screen, or on the captain's chair display, whose
## controls live in their own SubViewport (D-150), so the main viewport reports no focus there.
func typing() -> bool:
	if not is_inside_tree():return false
	if _is_text(get_viewport().gui_get_focus_owner()):return true
	var consoles: Variant = demo.get("consoles") if demo != null else null
	var command: Variant = consoles.command if consoles != null else null
	return command != null and command.visible and _is_text(command.screen_host.viewport.gui_get_focus_owner())
static func _is_text(c: Control) -> bool:
	return c is LineEdit or c is TextEdit
func handle_input(event: InputEvent) -> bool:
	# A text field gaining focus during a hold must still let the release clear it.
	if event is InputEventKey and event.physical_keycode==KEY_I and not event.pressed:
		set_held(false);return true
	# R1-ARCHIVE-VOICE: typing a question at the Archive terminal is text, not the I key.
	if event is InputEventKey and typing():return false
	if event is InputEventKey and event.physical_keycode == KEY_I:
		set_held(event.pressed)
		if held and not event.echo:
			update_candidates()
			demo.show_medium_at(get_local_mouse_position())
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE and card.visible:
		close_card();return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not event.alt_pressed:
		if card.visible and card.get_global_rect().has_point(event.position):return false
		if held:
			return click_at(event.position)
		if _direct_pick_allowed():
			update_direct_candidates()
			return click_direct_at(event.position)
		return false
	return false
func _input(event: InputEvent) -> void:
	if handle_input(event):get_viewport().set_input_as_handled()
func _draw() -> void:
	if suppressed:return
	if not held:
		_draw_direct_hover()
		return
	if constellations!=null:
		draw_string(ThemeDB.fallback_font,Vector2(16,size.y-72),constellations.status,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(.58,.80,.85,.7))
	var cells := {}
	for candidate in candidates:
		if candidate.has("body"):
			draw_arc(candidate.point,maxf(7.,candidate.radius+3.),0.,TAU,48,Color(1.,.78,.45,.9),1.5,true)
			continue
		var cell := Vector2i(candidate.point/10.)
		if cells.has(cell):continue
		cells[cell] = true
		draw_arc(candidate.point,5.,0.,TAU,16,Color(.55,.85,.9,.85),1.2,true)
	if not hovered.is_empty():
		var title := _label_of(hovered[0]) if hovered.size() == 1 else "%d overlapping known sources" % hovered.size()
		draw_string(ThemeDB.fallback_font,Vector2(clampf(get_local_mouse_position().x+15,10,size.x-260),clampf(get_local_mouse_position().y-12,20,size.y-20)),title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)

func _draw_direct_hover() -> void:
	if direct_hovered.is_empty():
		return
	var c: Dictionary = direct_hovered[0]
	var pt: Vector2 = c["point"]
	var r := clampf(float(c.get("radius", 18.0)) + 6.0, 16.0, 260.0)
	var ochre := Color(0.89, 0.70, 0.42, 0.88)
	var teal := Color(0.56, 0.83, 0.84, 0.55)
	# Subtle outer teal orbital circle + 4 crisp ochre quadrant brackets.
	draw_arc(pt, r, 0.0, TAU, 56, teal, 1.2, true)
	var arc_span := 0.42
	for q in 4:
		var a0 := float(q) * (PI * 0.5) - arc_span * 0.5
		draw_arc(pt, r + 4.0, a0, a0 + arc_span, 12, ochre, 2.0, true)
		var dir := Vector2(cos(float(q) * PI * 0.5), sin(float(q) * PI * 0.5))
		draw_line(pt + dir * (r + 4.0), pt + dir * (r + 11.0), ochre, 1.5, true)
	# Floating dark-ink callout badge (no unbound Label node).
	var bname := str(c.get("name", "Body"))
	var callout := "%s · Click to examine up close" % bname
	var font := ThemeDB.fallback_font
	var font_sz := 13
	var text_sz := font.get_string_size(callout, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
	var pad := Vector2(10.0, 6.0)
	var box_sz := text_sz + pad * 2.0
	var bx := clampf(pt.x - box_sz.x * 0.5, 12.0, maxf(12.0, size.x - box_sz.x - 12.0))
	var by := pt.y - r - box_sz.y - 14.0
	if by < 56.0:
		by = minf(pt.y + r + 14.0, maxf(56.0, size.y - box_sz.y - 12.0))
	var rect := Rect2(Vector2(bx, by), box_sz)
	draw_rect(rect, Color(0.043, 0.051, 0.086, 0.88), true)
	draw_rect(rect, ochre, false, 1.2)
	draw_string(font, Vector2(bx + pad.x, by + pad.y + text_sz.y - 2.0), callout, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color(0.937, 0.890, 0.784, 1.0))
