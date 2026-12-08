extends SceneTree
## Slice A Tailscale Preview Capture (1280x720 PNGs + metrics.json -> renders/slice_a_preview/):
##   1. galaxy_map_326ly.png                 Live GalaxyMap zoomed to 326 ly with 300k Gaia stars,
##                                           reach rings, probable-binary badge & Finder overlay
##   2. hindsight_living_confirmed.png       Arrival Hindsight Card: confirmed living biosphere
##   3. hindsight_late_contact.png           Arrival Hindsight Card: late-contact remnant arrival
##   4. hindsight_mdwarf_false_positive.png  Arrival Hindsight Card: desiccated M-dwarf O2 false positive
##   5. metrics.json                         Live 2.20 protocol + 300k star LOD + pick latency + AC12 hash
##
## Usage (through $(SCRIPT_GATE)):
##   godot --audio-driver Dummy --path . --resolution 1280x720 --script tools/slice_a_preview_capture.gd

const OUT_DIR := "res://renders/slice_a_preview"
const PX := Vector2i(1280, 720)


func _initialize() -> void:
	_run.call_deferred()


func _find_showcase_pbin(reg: ReachRegistry) -> int:
	for i in reg.count:
		var d := reg.distance_ly(i)
		if d >= 140.0 and d <= 220.0 and reg.is_probable_binary(i) and reg.vmag(i) < 10.5:
			return i
	for i in reg.count:
		if reg.distance_ly(i) >= 100.0 and reg.is_probable_binary(i):
			return i
	return 0


func _find_far_clean(reg: ReachRegistry, lo_ly: float, hi_ly: float) -> int:
	for i in reg.count:
		var d := reg.distance_ly(i)
		if d >= lo_ly and d <= hi_ly and reg.is_destination(i) and not reg.is_probable_binary(i) and reg.vmag(i) < 11.0:
			return i
	return 0


func _load_sim_hindsight_reports() -> Array:
	var ail := SimBridge.find_ailang()
	if ail == "":
		return []
	var out := []
	var sim_dir := ProjectSettings.globalize_path("res://sim")
	var script_path := ProjectSettings.globalize_path("res://sim/hindsight_test.ail")
	var rc := OS.execute(ail, PackedStringArray(["run", "--quiet", "--bytecode", "--package-dir", sim_dir, "--entry", "hindsightProbe", "--args-json", "0", script_path]), out)
	if rc != 0 or out.is_empty():
		return []
	var reports: Array = []
	for line in str(out[0]).strip_edges().split("\n"):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			reports.append(parsed)
	return reports


func _run() -> void:
	var out := OUT_DIR
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var abs_out := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(abs_out)

	root.size = PX
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = PX

	var frames := 0
	var files: Array = []
	var metrics := {}

	# 1. Live GalaxyMap zoomed to 326 ly with 300k Gaia stars, reach rings, probable-binary badge & Finder overlay.
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	var reg_ok := map.load_reach_registry("res://data/starmap")
	await process_frame

	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	var reg := map.reach_registry
	var pbin_idx := _find_showcase_pbin(reg) if reg != null else -1
	var radio_far_idx := _find_far_clean(reg, 120.0, 165.0) if reg != null else -1
	var outer_far_idx := _find_far_clean(reg, 230.0, 305.0) if reg != null else -1

	var ev: Dictionary = fixture.finder.duplicate(true)
	var mapped: Array = []
	var host_targets := [
		"CNS5:3627",
		"HIP 8102",
		reg.id_of(radio_far_idx) if reg != null and radio_far_idx >= 0 else "HIP 27913",
		reg.id_of(pbin_idx) if reg != null and pbin_idx >= 0 else "HIP 27913",
	]
	for i in fixture.finder.candidates.size():
		var c: Dictionary = fixture.finder.candidates[i].duplicate(true)
		c["host"] = host_targets[i]
		if i == 3 and reg != null and pbin_idx >= 0:
			c["name"] = "%s (160 ly)" % reg.id_of(pbin_idx).left(18)
			c["distance_ly"] = reg.distance_ly(pbin_idx)
		mapped.append(c)
	if reg != null and outer_far_idx >= 0:
		var extra: Dictionary = fixture.finder.candidates[3].duplicate(true)
		extra["id"] = "reach-outer-cand"
		extra["host"] = reg.id_of(outer_far_idx)
		extra["name"] = "Outer Tier-A (%.0f ly)" % reg.distance_ly(outer_far_idx)
		extra["distance_ly"] = reg.distance_ly(outer_far_idx)
		mapped.append(extra)
	ev["candidates"] = mapped

	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	var proto_minor := 0
	var hosts_count := 0
	var beyond_flag := false
	var pbin_flag := false
	if sim.start() and sim.new_game(42, "sol", false):
		proto_minor = int(sim.hello_reply.get("proto", {}).get("minor", 0))
		hosts_count = (sim.world.get("worlds", {}).get("hosts", []) as Array).size()
		map.attach(sim)
		if pbin_idx >= 0:
			map.select_reach_star(pbin_idx)
			map.tick()
			beyond_flag = GalaxyMap.field_value(sim.world, "journey.plan.beyond_surveyed_medium") == true
			pbin_flag = GalaxyMap.field_value(sim.world, "journey.plan.probable_binary") == true
		map._last_view["evidence"] = ev
		sim.stop()
	else:
		map._last_view = {
			"tick": 0,
			"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest"},
			"evidence": ev,
		}
		if pbin_idx >= 0:
			map.select_reach_star(pbin_idx)
			map._probable_binary_badge.visible = true
			map._unsurveyed_medium_notice.visible = true

	map.set_ism_visible(false)
	map.dist = 560.0
	map.yaw = 0.78
	map.pitch = -0.68
	map.pivot = Vector3(-40.0, 0.0, 0.0)
	map._overlay.size = Vector2(PX.x, PX.y)
	map._update_camera()
	map.finder_overlay.refresh(map._last_view)
	map.finder_overlay.visible = true
	map.finder_overlay.show_marks = true
	map.finder_overlay.show_reach_rings = true
	map._overlay.queue_redraw()
	for _k in 6:
		await process_frame
	await RenderingServer.frame_post_draw

	var pick_ms := 0.0
	if reg != null and pbin_idx >= 0:
		var sp := map.camera.unproject_position(reg.world_position(pbin_idx))
		map.pick_reach(sp)
		pick_ms = map.last_pick_ms

	var map_img := root.get_texture().get_image()
	var map_path := abs_out.path_join("galaxy_map_326ly.png")
	if map_img.save_png(map_path) == OK:
		frames += 1
		files.append({"file": "galaxy_map_326ly.png", "label": "Galaxy Map zoomed to 326 ly (300k Gaia stars, reach rings, probable binary, Finder)", "width": map_img.get_width(), "height": map_img.get_height()})

	metrics["reach_registry_loaded"] = reg_ok
	metrics["reach_registry_rows"] = reg.count if reg != null else 0
	metrics["stars_json_rows"] = map.catalogue.size()
	metrics["total_measured_stars"] = (reg.count if reg != null else 0) + map.catalogue.size()
	metrics["reach_load_ms"] = snapped(reg.load_ms, 0.1) if reg != null else 0.0
	metrics["reach_drawn_lod_points"] = map.reach_drawn_count
	metrics["reach_leaves_active"] = map.reach_leaves_active
	metrics["cell_pick_ms"] = snapped(pick_ms, 0.01)
	metrics["view_width_ly"] = snapped(map.view_width_ly(), 0.1)
	metrics["protocol_minor"] = proto_minor
	metrics["worlds_hosts_100pc"] = hosts_count
	metrics["plan_by_id_beyond_surveyed_medium"] = beyond_flag
	metrics["plan_by_id_probable_binary"] = pbin_flag

	root.remove_child(map)
	map.queue_free()
	await process_frame

	# 2. Arrival Hindsight Card captures (from real sim/hindsight.ail reports).
	var sim_reports := _load_sim_hindsight_reports()
	var card_root := Control.new()
	card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(card_root)
	var bg := ColorRect.new()
	bg.color = StapledonTheme.NIGHT
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_root.add_child(bg)
	var hcard := HindsightCard.new()
	hcard.position = Vector2(40, 36)
	hcard.size = Vector2(PX.x - 80, PX.y - 72)
	card_root.add_child(hcard)

	var shot_specs := [
		{"idx": 0, "file": "hindsight_living_confirmed.png", "label": "Arrival Hindsight Card: Living biosphere confirmed"},
		{"idx": 2, "file": "hindsight_late_contact.png", "label": "Arrival Hindsight Card: Late contact civilisation fell silent in flight"},
		{"idx": 1, "file": "hindsight_mdwarf_false_positive.png", "label": "Arrival Hindsight Card: Desiccated M-dwarf O2 false positive"},
	]
	var ac12_sigs := {}
	for spec: Dictionary in shot_specs:
		var rep: Dictionary = {}
		var idx: int = int(spec.idx)
		if idx < sim_reports.size() and sim_reports[idx] is Dictionary:
			rep = sim_reports[idx]
		else:
			var fallback_state := "complex" if idx == 0 else ("sterile" if idx == 1 else "remnant")
			rep = HindsightCard.from_commit_and_arrival(fixture.finder.candidates[mini(idx + 1, fixture.finder.candidates.size() - 1)], fallback_state, 2024.0, 2189.0)
		hcard.refresh(rep)
		ac12_sigs[str(rep.get("outcome", ""))] = hcard.predicted_signature().sha256_text()
		for _k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var p := abs_out.path_join(str(spec.file))
		if img.save_png(p) == OK:
			frames += 1
			files.append({"file": str(spec.file), "label": str(spec.label), "width": img.get_width(), "height": img.get_height()})

	metrics["hindsight_source"] = "sim/hindsight.ail" if sim_reports.size() >= 3 else "fixture_fallback"
	metrics["ac12_predicted_sha256"] = ac12_sigs
	metrics["assets"] = files

	var mf := FileAccess.open(abs_out.path_join("metrics.json"), FileAccess.WRITE)
	if mf != null:
		mf.store_string(JSON.stringify(metrics, "  ") + "\n")
		mf.close()

	print("slice-a-preview-capture: %d frames" % frames)
	quit(0 if frames == 4 else 1)
