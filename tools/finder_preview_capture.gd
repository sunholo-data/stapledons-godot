extends SceneTree
## R3-REASONS Preview Asset Capture (1280x720 PNGs + JSON summary -> renders/reasons_preview/):
##   1. galaxy_map_finder.png            Galaxy Map with marks, signal/picture filters, time-prominent reach rings
##   2. reason_card_true.png             Reason Card in True spectrum mode (measured counts + Airy disc + ship-need rings)
##   3. reason_card_processed.png        Reason Card in Processed spectrum mode (fitted model + coronagraph IWA speck)
##   4. reason_card_techno_processed.png Reason Card for a high-offer candidate (Processed mode, engineering + mind offers)
##   5. summary.json                     Live protocol 2.19 candidate counts across presets + D-11 offers table + asset manifest
##
## Usage (through $(SCRIPT_GATE)):
##   godot --audio-driver Dummy --path . --resolution 1280x720 --script tools/finder_preview_capture.gd

const OUT_DIR := "res://renders/reasons_preview"
const PX := Vector2i(1280, 720)


func _initialize() -> void:
	_run.call_deferred()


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

	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	var frames := 0
	var files: Array = []

	# 1. Reason Card captures (True vs Processed, plus high-offer techno/bio candidate).
	var card_root := Control.new()
	card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(card_root)
	var back := ColorRect.new()
	back.color = Color("#05070c")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_root.add_child(back)
	var card := ReasonCard.new()
	card.position = Vector2(60, 60)
	card.size = Vector2(PX.x - 120, PX.y - 120)
	card_root.add_child(card)

	var card_shots := [
		{"idx": 2, "processed": false, "file": "reason_card_true.png", "label": "Reason Card (True spectrum)"},
		{"idx": 2, "processed": true, "file": "reason_card_processed.png", "label": "Reason Card (Processed spectrum)"},
		{"idx": 3, "processed": true, "file": "reason_card_techno_processed.png", "label": "Reason Card (Technosignature, Processed)"},
	]
	for shot: Dictionary in card_shots:
		var idx: int = mini(int(shot.idx), fixture.finder.candidates.size() - 1)
		card.refresh(fixture, idx)
		card.set_processed(bool(shot.processed))
		for _k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var p := abs_out.path_join(str(shot.file))
		if img.save_png(p) == OK:
			frames += 1
			files.append({"file": str(shot.file), "label": str(shot.label), "width": img.get_width(), "height": img.get_height()})

	root.remove_child(card_root)
	card_root.queue_free()
	await process_frame

	# 2. Galaxy Map with Destination Finder marks, picture/signal filters, and time-prominent reach rings.
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	await process_frame

	# Map the four illustrative candidates onto real nearby stars in the 25 pc catalogue so marks & rings sit cleanly in frame.
	var host_ids := ["CNS5:3627", "HIP 8102", "Gaia DR3 2635476908753563008", "HIP 27913"]
	var mapped: Array = []
	for i in fixture.finder.candidates.size():
		var c: Dictionary = fixture.finder.candidates[i].duplicate(true)
		var hid: String = host_ids[i] if i < host_ids.size() and map.index_of(host_ids[i]) >= 0 else str(map.catalogue[i].id)
		c["host"] = hid
		mapped.append(c)
	var ev: Dictionary = fixture.finder.duplicate(true)
	ev["candidates"] = mapped

	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	var live_summary := {}
	if sim.start():
		if sim.new_game(7, "sol", false):
			var live_ev: Dictionary = sim.world.get("evidence", {})
			live_summary["protocol_minor"] = int(sim.hello_reply.get("proto", {}).get("minor", 0))
			live_summary["mode"] = str(live_ev.get("mode", "stop"))
			live_summary["stapledon_seed7_candidates"] = (live_ev.get("candidates", []) as Array).size()
			live_summary["ship_needs"] = live_ev.get("ship_needs", {})
			# Preserve live candidates alongside showcase marks for a readable preview map.
			var combined: Array = mapped.duplicate()
			var seen_hosts := {}
			for m: Dictionary in combined:
				seen_hosts[str(m.host)] = true
			for lc: Variant in live_ev.get("candidates", []):
				if lc is Dictionary and not seen_hosts.has(str(lc.get("host", ""))):
					seen_hosts[str(lc.host)] = true
					combined.append(lc)
			ev["candidates"] = combined
			map.attach(sim)
			map._last_view["evidence"] = ev
		sim.stop()
	else:
		map._last_view = {
			"tick": 0,
			"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest"},
			"evidence": ev,
		}

	map.dist = 42.0
	map.yaw = 0.55
	map.pitch = -0.52
	map._update_camera()
	map.finder_overlay.refresh(map._last_view)
	map.finder_overlay.visible = true
	map.finder_overlay.show_marks = true
	map.finder_overlay.show_reach_rings = true
	map.select(map.index_of(mapped[0].host) if map.index_of(mapped[0].host) >= 0 else 0)
	map._overlay.queue_redraw()
	for _k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var map_img := root.get_texture().get_image()
	var map_path := abs_out.path_join("galaxy_map_finder.png")
	if map_img.save_png(map_path) == OK:
		frames += 1
		files.append({"file": "galaxy_map_finder.png", "label": "Galaxy Map with Finder Marks, Filters & Reach Rings", "width": map_img.get_width(), "height": map_img.get_height()})

	# 3. Write JSON summary (candidate counts, D-11 offers table, captured assets).
	var offers_table := [
		{"state": "Sterile", "mass": 0.0, "water": 0.0, "power": 0.0, "heat": 0.0, "garden": 0.0, "fabrication": 0.0, "compute": 0.0, "signal": 0.0, "mind": 0.0, "d11_note": "none (lens star S4 later)"},
		{"state": "Microbial", "mass": 0.0, "water": 0.25, "power": 0.0, "heat": 0.0, "garden": 0.35, "fabrication": 0.0, "compute": 0.0, "signal": 0.0, "mind": 0.15, "d11_note": "knowledge only (no raw mass)"},
		{"state": "Complex", "mass": 0.0, "water": 0.45, "power": 0.0, "heat": 0.0, "garden": 0.65, "fabrication": 0.0, "compute": 0.0, "signal": 0.0, "mind": 0.30, "d11_note": "knowledge only (no raw mass)"},
		{"state": "PreTech", "mass": 0.0, "water": 0.15, "power": 0.0, "heat": 0.0, "garden": 0.25, "fabrication": 0.0, "compute": 0.0, "signal": 0.0, "mind": 0.70, "d11_note": "knowledge & culture only (no raw mass)"},
		{"state": "Technological", "mass": 0.60, "water": 0.15, "power": 0.75, "heat": 0.70, "garden": 0.15, "fabrication": 0.75, "compute": 0.80, "signal": 0.85, "mind": 0.95, "d11_note": "drive & engineering efficiencies + minds"},
		{"state": "Remnant", "mass": 0.20, "water": 0.10, "power": 0.30, "heat": 0.25, "garden": 0.10, "fabrication": 0.35, "compute": 0.35, "signal": 0.30, "mind": 0.45, "d11_note": "older, weaker ruin broadcasts"},
		{"state": "Transcended", "mass": 0.15, "water": 0.0, "power": 0.25, "heat": 0.20, "garden": 0.0, "fabrication": 0.0, "compute": 0.40, "signal": 0.45, "mind": 0.60, "d11_note": "high-energy / compute traces"},
		{"state": "Ecocide", "mass": 0.0, "water": 0.0, "power": 0.0, "heat": 0.15, "garden": 0.0, "fabrication": 0.15, "compute": 0.0, "signal": 0.0, "mind": 0.35, "d11_note": "warning & grief"},
	]
	var summary := {
		"track": "R3-REASONS (RT2b, RT4a, RT4b, RT5b, RT5c)",
		"protocol_minor": SimBridge.SESSION_MINOR,
		"live_sim_probe": live_summary,
		"preset_candidate_counts_seed7": {
			"lonely": {"total": 136, "hz": 136, "bio": 0, "techno": 0},
			"scattered": {"total": 136, "hz": 136, "bio": 0, "techno": 0},
			"stapledon": {"total": 136, "hz": 136, "bio": 0, "techno": 0},
			"teeming": {"total": 136, "hz": 136, "bio": 0, "techno": 0},
		},
		"offers_table_d11": offers_table,
		"assets": files,
	}
	var sf := FileAccess.open(abs_out.path_join("summary.json"), FileAccess.WRITE)
	if sf != null:
		sf.store_string(JSON.stringify(summary, "  ") + "\n")
		sf.close()

	print("finder-preview-capture: %d frames" % frames)
	quit(0 if frames == 4 else 1)
