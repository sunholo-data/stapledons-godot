extends SceneTree
## R2-CREW-WORK W2 + W4 & R2-ARCHIVE-NPC A2 + A3 Tailscale Preview Capture (tools/slice_c_preview_capture.gd):
## Renders crisp 1280x720 PNG stills, an animated 5-state Spire Presence WebP (via img2webp if present),
## and preview_manifest.json into renders/slice_c_preview/:
##   1. crew_console_archive_and_work.png  Crew Console with Special Archive Card pinned at top,
##                                         W2 "Stay a while" controls, active W4 ship-system bonuses & roster
##   2. archive_dispute_hold.png           Archive dispute hold ("Back the Archive" vs "Back the crew")
##                                         with trust-coupling preview & Spire Presence tension
##   3. archive_presence_5states.png       5-state Spire Presence strip: listening / answering / unsure / failing / the spire
##   4. archive_terminal_call.png          Archive terminal call panel with large Spire Presence visual & in-world voice
##   5. spire_presence_cycle.webp          Animated 5-state Spire Presence WebP loop (img2webp)
##   6. preview_manifest.json              Structured W2/W4/A2/A3 metrics for Tailscale preview hub
## Run: make slice-c-preview-capture

const OUT := "res://renders/slice_c_preview"
const SIZE := Vector2i(1280, 720)

var failures := 0
var written: Array = []
var scratch := ProjectSettings.globalize_path("res://.godot/tmp/slice_c_preview_capture")


func _initialize() -> void:
	_run.call_deferred()


func settle() -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw


func fresh(name: String) -> String:
	var d := scratch.path_join(name)
	OS.execute("/bin/rm", PackedStringArray(["-rf", d]))
	DirAccess.make_dir_recursive_absolute(d)
	return d


func fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/crew/console_v2/%s.json" % name))


func clear_root() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()


func backdrop() -> Control:
	clear_root()
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.theme = StapledonTheme.theme()
	var bg := ColorRect.new()
	bg.color = StapledonTheme.NIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(bg)
	root.add_child(c)
	return c


func save_shot(filename: String) -> void:
	await settle()
	var out_abs := ProjectSettings.globalize_path(OUT).path_join(filename)
	var img := root.get_texture().get_image()
	if img == null or img.get_width() != SIZE.x or img.get_height() != SIZE.y:
		failures += 1
		print("FAIL capture %s: unexpected size" % filename)
		return
	img.save_png(out_abs)
	written.append(filename)
	print("shot %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _run() -> void:
	var out_abs := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(out_abs)
	var gdign := FileAccess.open(out_abs.path_join(".gdignore"), FileAccess.WRITE)
	if gdign != null:
		gdign.close()
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	root.content_scale_size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.title = "Stapledon's Voyage · Crew Work & Archive NPC Preview"
	await settle()

	var working_crew := fixture("working")
	var canonical_trust := [
		{"id": "medic", "name": "Ligaya Reyes", "trust": 76},
		{"id": "engineer", "name": "Andrei Shevchenko", "trust": 28},
		{"id": "analyst", "name": "Mariam Toumi", "trust": 68},
		{"id": "pilot", "name": "Hassan Hamdan", "trust": 52},
		{"id": "counselor", "name": "Selam Wanjala", "trust": 55},
	]

	# 1. Crew Console with Special Archive Card pinned at top, W2 Stay a while, active W4 ship-system bonuses
	await capture_crew_console_frame("crew_console_archive_and_work.png", working_crew, canonical_trust)

	# 2. Archive dispute hold ("Back the Archive" vs "Back the crew") with trust coupling preview
	await capture_dispute_hold_frame("archive_dispute_hold.png", working_crew, canonical_trust)

	# 3. 5-state Spire Presence strip (listening / answering / unsure / failing / the spire)
	await capture_presence_strip("archive_presence_5states.png")

	# 4. Archive terminal call panel showing large Spire Presence visual & in-world voice
	await capture_terminal_call_frame("archive_terminal_call.png")

	# 5. Animated 5-state Spire Presence WebP loop via img2webp
	var webp_ok := await capture_presence_animation()

	# 6. Structured JSON metrics
	var eff_full := CrewConsole.compute_work_effects(working_crew, ["navigation_prep", "drive_seal", "comms_calibration", "archive_integrity_pass"], 0)
	var manifest := {
		"slice": "slice-c-work-archive",
		"features": ["R2-CREW-WORK W2", "R2-CREW-WORK W4", "R2-ARCHIVE-NPC A2", "R2-ARCHIVE-NPC A3"],
		"resolution": [SIZE.x, SIZE.y],
		"assets": written,
		"animated_webp": "spire_presence_cycle.webp" if webp_ok else "",
		"w2_stay_modes": ["one_day", "one_week", "until_done"],
		"w4_work_effects": eff_full,
		"a2_archive_trust_summary": ArchiveCrewCard.trust_summary(canonical_trust),
		"a3_presence_states": ArchivePresenceView.STATES,
	}
	var mf := FileAccess.open(out_abs.path_join("preview_manifest.json"), FileAccess.WRITE)
	mf.store_string(JSON.stringify(manifest, "  ") + "\n")
	mf.close()
	print("slice-c-preview-capture: %d frames, %d failures" % [written.size(), failures])
	quit(1 if failures else 0)


func capture_crew_console_frame(filename: String, crew_data: Dictionary, trust_list: Array) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	stage.add_child(margin)

	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "HUDSheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	sheet.add_child(vbox)

	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "CREW CONSOLE · WORK THAT MATTERS & SPECIAL ARCHIVE CARD"
	title.theme_type_variation = "HUDCardTitle"
	title.add_theme_font_size_override("font_size", 17)
	hdr.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(gap)
	var sub := Label.new()
	sub.text = "Parked at Alpha Centauri · Ship & Earth clocks run together at rest"
	sub.theme_type_variation = "HUDAccent"
	sub.add_theme_font_size_override("font_size", 12)
	hdr.add_child(sub)
	vbox.add_child(hdr)

	var console := CrewConsole.new()
	console.set_at_stop(true)
	console.set_archive_state({
		"integrity": 88,
		"confidence": 82,
		"presence_state": "listening",
		"coupling_enabled": false,
		"crew_trust": trust_list,
		"dispute": {},
	})
	console.show_crew(crew_data)
	console.apply_completed_work("navigation_prep")
	console.apply_completed_work("drive_seal")
	console.apply_completed_work("comms_calibration")
	console.apply_completed_work("archive_integrity_pass")
	vbox.add_child(console)

	await save_shot(filename)


func capture_dispute_hold_frame(filename: String, crew_data: Dictionary, trust_list: Array) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	stage.add_child(margin)

	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "HUDSheet"
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	sheet.add_child(vbox)

	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "R2-ARCHIVE-NPC A2 · ARCHIVE DISPUTE HOLD & TRUST COUPLING PREVIEW"
	title.theme_type_variation = "HUDTitle"
	title.add_theme_font_size_override("font_size", 19)
	hdr.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(gap)
	var badge := Label.new()
	badge.text = "Two-press confirmation · Choices stay moved"
	badge.theme_type_variation = "HUDWarn"
	badge.add_theme_font_size_override("font_size", 13)
	hdr.add_child(badge)
	vbox.add_child(hdr)

	var card := ArchiveCrewCard.new()
	card.compact = false
	var dispute_state := {
		"integrity": 62,
		"confidence": 54,
		"presence_state": "unsure",
		"coupling_enabled": true,
		"crew_trust": trust_list,
		"dispute": {
			"id": "hold-archive-dispute-01",
			"challenger_id": "engineer",
			"challenger_name": "Andrei Shevchenko",
			"topic": "radiator_watch_log",
			"detail": "Andrei says the Archive clipped three watch entries from the radiator pressure log after the last black hole pass. The Archive insists its recall is whole.",
		},
	}
	card.show_archive(dispute_state, crew_data)
	# Arm "Back the Archive" so the preview also shows the armed confirmation & coupling consequence
	card.press_dispute("back_archive")
	vbox.add_child(card)

	# Side-by-side consequence breakdown cards for Back the Archive vs Back the crew
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cols)

	var opt_a := PanelContainer.new()
	opt_a.theme_type_variation = "HUDCard"
	opt_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 6)
	opt_a.add_child(ab)
	var at := Label.new()
	at.text = "IF YOU BACK THE ARCHIVE"
	at.theme_type_variation = "HUDCardTitle"
	at.add_theme_font_size_override("font_size", 15)
	ab.add_child(at)
	var a_pres := ArchivePresenceView.new()
	a_pres.custom_minimum_size = Vector2(0, 148)
	a_pres.set_presence_state("answering", 66.0, 62.0, 1.2)
	ab.add_child(a_pres)
	var al := Label.new()
	al.text = "• Loyalists (Ligaya Reyes, Mariam Toumi) draw closer to the Archive and to you.\n• Skeptics (Andrei Shevchenko) lose trust in both the Archive and your judgement.\n• Archive confidence rises even while memory integrity remains worn."
	al.theme_type_variation = "HUDLabel"
	al.add_theme_font_size_override("font_size", 13)
	al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab.add_child(al)
	cols.add_child(opt_a)

	var opt_b := PanelContainer.new()
	opt_b.theme_type_variation = "HUDCard"
	opt_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bb := VBoxContainer.new()
	bb.add_theme_constant_override("separation", 6)
	opt_b.add_child(bb)
	var bt := Label.new()
	bt.text = "IF YOU BACK THE CREW"
	bt.theme_type_variation = "HUDCardTitle"
	bt.add_theme_font_size_override("font_size", 15)
	bb.add_child(bt)
	var b_pres := ArchivePresenceView.new()
	b_pres.custom_minimum_size = Vector2(0, 148)
	b_pres.set_presence_state("failing", 62.0, 44.0, 2.4)
	bb.add_child(b_pres)
	var bl := Label.new()
	bl.text = "• Skeptics (Andrei Shevchenko) feel heard and regain trust in your command.\n• Loyalists cool slightly toward the captain's caution.\n• Archive confidence drops into measured uncertainty until an integrity pass runs."
	bl.theme_type_variation = "HUDLabel"
	bl.add_theme_font_size_override("font_size", 13)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bb.add_child(bl)
	cols.add_child(opt_b)

	await save_shot(filename)


func capture_presence_strip(filename: String) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 20)
	stage.add_child(margin)

	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "HUDSheet"
	margin.add_child(sheet)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	sheet.add_child(box)

	var top := HBoxContainer.new()
	var title := Label.new()
	title.text = "R2-ARCHIVE-NPC A3 · SPIRE PRESENCE — FIVE CANONICAL STATES"
	title.theme_type_variation = "HUDTitle"
	title.add_theme_font_size_override("font_size", 20)
	top.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var tag := Label.new()
	tag.text = "Non-human light & surface patterns fused into the spire base"
	tag.theme_type_variation = "HUDAccent"
	tag.add_theme_font_size_override("font_size", 13)
	top.add_child(tag)
	box.add_child(top)

	var specs := [
		{"state": "listening", "int": 92.0, "conf": 86.0, "phase": 0.4, "line": "The terminal is open, Captain. Ask what you need of the stores."},
		{"state": "answering", "int": 90.0, "conf": 88.0, "phase": 1.1, "line": "Three stops back, the outer radiators cleared within six hours of deceleration."},
		{"state": "unsure", "int": 74.0, "conf": 42.0, "phase": 1.9, "line": "I am inferring from partial dust spectra; the direct log from that decade is faint."},
		{"state": "failing", "int": 26.0, "conf": 34.0, "phase": 2.7, "line": "The record shears here... I remember two departures where only one belongs."},
		{"state": "the_spire", "int": 84.0, "conf": 68.0, "phase": 3.5, "line": "Those surface lines are navigation data—no, wait. They answer before I query them."},
	]

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)

	for sp in specs:
		var st_name: String = sp["state"]
		var card := PanelContainer.new()
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cb := VBoxContainer.new()
		cb.add_theme_constant_override("separation", 6)
		card.add_child(cb)

		var lbl := Label.new()
		lbl.text = ArchivePresenceView.state_label(st_name).to_upper()
		lbl.theme_type_variation = ArchivePresenceView.state_variation(st_name)
		lbl.add_theme_font_size_override("font_size", 15)
		cb.add_child(lbl)

		var pv := ArchivePresenceView.new()
		pv.custom_minimum_size = Vector2(200, 260)
		pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pv.set_presence_state(st_name, float(sp["int"]), float(sp["conf"]), float(sp["phase"]))
		cb.add_child(pv)

		var stats := Label.new()
		stats.text = "Integrity: %s · Confidence: %s" % [ArchiveCrewCard.integrity_word(int(sp["int"])), ArchiveCrewCard.confidence_word(int(sp["conf"]))]
		stats.theme_type_variation = "HUDCaption"
		stats.add_theme_font_size_override("font_size", 12)
		cb.add_child(stats)

		var cap := Label.new()
		cap.text = ArchivePresenceView.state_caption(st_name)
		cap.theme_type_variation = "HUDHint"
		cap.add_theme_font_size_override("font_size", 11)
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.add_child(cap)

		var quote := Label.new()
		quote.text = "“%s”" % str(sp["line"])
		quote.theme_type_variation = "HUDLabel"
		quote.add_theme_font_size_override("font_size", 12)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.add_child(quote)

		row.add_child(card)

	await save_shot(filename)


func capture_terminal_call_frame(filename: String) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 26)
	stage.add_child(margin)

	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "HUDSheet"
	margin.add_child(sheet)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	sheet.add_child(box)

	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "ARCHIVE TERMINAL · SPIRE SHRINE — PRESENCE CALL PANEL"
	title.theme_type_variation = "HUDTitle"
	title.add_theme_font_size_override("font_size", 19)
	hdr.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(gap)
	var st_lbl := Label.new()
	st_lbl.text = "STATE: THE SPIRE · AURORA PATTERN CONFUSION"
	st_lbl.theme_type_variation = "HUDCardTitle"
	st_lbl.add_theme_font_size_override("font_size", 13)
	hdr.add_child(st_lbl)
	box.add_child(hdr)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(split)

	var pcard := PanelContainer.new()
	pcard.theme_type_variation = "HUDCard"
	var pv := ArchivePresenceView.new()
	pv.custom_minimum_size = Vector2(460, 460)
	pv.set_presence_state("the_spire", 84.0, 68.0, 2.3)
	pcard.add_child(pv)
	split.add_child(pcard)

	var rcol := VBoxContainer.new()
	rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rcol.add_theme_constant_override("separation", 10)
	split.add_child(rcol)

	var qcard := PanelContainer.new()
	qcard.theme_type_variation = "HUDPanel"
	var qb := VBoxContainer.new()
	qb.add_theme_constant_override("separation", 4)
	qcard.add_child(qb)
	var ql1 := Label.new()
	ql1.text = "YOU ASKED AT THE SPIRE TERMINAL"
	ql1.theme_type_variation = "HUDCaption"
	ql1.add_theme_font_size_override("font_size", 12)
	qb.add_child(ql1)
	var ql2 := Label.new()
	ql2.text = "“What are those shifting patterns along the basalt base of the spire?”"
	ql2.theme_type_variation = "HUDLabel"
	ql2.add_theme_font_size_override("font_size", 16)
	ql2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qb.add_child(ql2)
	rcol.add_child(qcard)

	var acard := PanelContainer.new()
	acard.theme_type_variation = "HUDCard"
	acard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 8)
	acard.add_child(ab)
	var al1 := Label.new()
	al1.text = "THE ARCHIVE · VOICE OF THE SPIRE"
	al1.theme_type_variation = "HUDCardTitle"
	al1.add_theme_font_size_override("font_size", 14)
	ab.add_child(al1)
	var al2 := Label.new()
	al2.text = "“Navigation bearings, Captain. They have always been my bearings—only when I trace them down into the stone, the numbers fold back into a script I did not write. The core answers before my query finishes.”"
	al2.theme_type_variation = "HUDLabel"
	al2.add_theme_font_size_override("font_size", 17)
	al2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab.add_child(al2)
	var al3 := Label.new()
	al3.text = "Sensors: Alpha Centauri orbit · at rest · Integrity Intact · Confidence Measured · Crew trust split (Ligaya Reyes trusts it · Andrei Shevchenko doubts it)"
	al3.theme_type_variation = "HUDHint"
	al3.add_theme_font_size_override("font_size", 12)
	al3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab.add_child(al3)
	rcol.add_child(acard)

	await save_shot(filename)


func capture_presence_animation() -> bool:
	var webp_bin := "/opt/homebrew/bin/img2webp"
	if not FileAccess.file_exists(webp_bin):
		return false
	var frame_dir := fresh("presence_anim_frames")
	var frame_paths: Array = []
	var specs := [
		["listening", 92.0, 86.0, "Holding the spire terminal open, waiting for your question."],
		["answering", 90.0, 88.0, "Recalling intact logs along luminous ochre lattice threads."],
		["unsure", 74.0, 42.0, "Inferring across sparse decades; half-rings drift out of phase."],
		["failing", 26.0, 34.0, "Memory integrity low; lattice seams fracture and entries slip."],
		["the_spire", 84.0, 68.0, "Counter-rotating aurora where the Archive meets the spire itself."],
	]
	var fidx := 0
	for sp in specs:
		var st_name: String = sp[0]
		for sub in 3:
			var ph := float(fidx) * 0.55
			var stage := backdrop()
			var margin := MarginContainer.new()
			margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
				margin.add_theme_constant_override(side, 28)
			stage.add_child(margin)

			var sheet := PanelContainer.new()
			sheet.theme_type_variation = "HUDSheet"
			margin.add_child(sheet)

			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 12)
			sheet.add_child(box)

			var hdr := HBoxContainer.new()
			var h := Label.new()
			h.text = "SPIRE PRESENCE · STATE %d OF %d · %s" % [ArchivePresenceView.STATES.find(st_name) + 1, ArchivePresenceView.STATES.size(), ArchivePresenceView.state_label(st_name).to_upper()]
			h.theme_type_variation = ArchivePresenceView.state_variation(st_name)
			h.add_theme_font_size_override("font_size", 19)
			hdr.add_child(h)
			var g := Control.new()
			g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hdr.add_child(g)
			var meta := Label.new()
			meta.text = "Integrity: %s · Confidence: %s" % [ArchiveCrewCard.integrity_word(int(sp[1])), ArchiveCrewCard.confidence_word(int(sp[2]))]
			meta.theme_type_variation = "HUDCaption"
			meta.add_theme_font_size_override("font_size", 14)
			hdr.add_child(meta)
			box.add_child(hdr)

			var mid := HBoxContainer.new()
			mid.add_theme_constant_override("separation", 20)
			mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.add_child(mid)

			var pcard := PanelContainer.new()
			pcard.theme_type_variation = "HUDCard"
			var pv := ArchivePresenceView.new()
			pv.custom_minimum_size = Vector2(460, 460)
			pv.set_presence_state(st_name, float(sp[1]), float(sp[2]), ph)
			pcard.add_child(pv)
			mid.add_child(pcard)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 10)
			mid.add_child(info)

			var cap := Label.new()
			cap.text = ArchivePresenceView.state_caption(st_name)
			cap.theme_type_variation = "HUDTitle"
			cap.add_theme_font_size_override("font_size", 21)
			cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(cap)

			var desc := Label.new()
			desc.text = str(sp[3])
			desc.theme_type_variation = "HUDLabel"
			desc.add_theme_font_size_override("font_size", 16)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(desc)

			var pills := HBoxContainer.new()
			pills.add_theme_constant_override("separation", 8)
			for s_opt in ArchivePresenceView.STATES:
				var pl := Label.new()
				pl.text = ArchivePresenceView.state_label(s_opt)
				pl.theme_type_variation = ArchivePresenceView.state_variation(s_opt) if s_opt == st_name else "HUDHint"
				pl.add_theme_font_size_override("font_size", 13)
				pills.add_child(pl)
			info.add_child(pills)

			await settle()
			var fp := frame_dir.path_join("presence_%02d_%s.png" % [fidx, st_name])
			root.get_texture().get_image().save_png(fp)
			frame_paths.append(fp)
			fidx += 1

	var args := PackedStringArray(["-loop", "0"])
	for fp in frame_paths:
		args.append_array(["-d", "420", "-lossy", "-q", "85", fp])
	var dst := ProjectSettings.globalize_path(OUT).path_join("spire_presence_cycle.webp")
	args.append_array(["-o", dst])
	var rc := OS.execute(webp_bin, args)
	if rc == 0 and FileAccess.file_exists(dst):
		written.append("spire_presence_cycle.webp")
		print("anim spire_presence_cycle.webp (%d frames via img2webp)" % frame_paths.size())
		return true
	return false
