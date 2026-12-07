extends SceneTree
## R2-CREW-POP + AI.10b Tailscale Preview Capture (tools/society_ai_preview_capture.gd):
## Renders crisp 1280x720 PNG stills, an animated 8-emotion WebP (via img2webp if present),
## deterministic stub WAV voice preview, and preview_manifest.json into renders/society_ai_preview/:
##   1. society_calm_y0.png               Crew Console Society view: Year 0 calm Founders (~1,000, hold)
##   2. society_polarized_restrict_y40.png Crew Console Society view: Year 40 polarized restrict (~890)
##   3. society_trusted_archive_y40.png   Year 40 polarized ship with Trusted Archive numeric readout (D-73 OQ5)
##   4. society_comparison_y0_vs_y40.png  Side-by-side comparison: Calm Y0 vs Calm Y40 vs Polarized Restrict Y40
##   5. medic_emotion_strip_8beat.png     All 8 accepted Medic portraits with segments_ms, -150 ms lead & subtitles
##   6. medic_emotion_cycle.webp          Animated 8-beat Medic emotion-swap conversation loop (img2webp)
##   7. medic_voice_preview.wav           Deterministic stub voice WAV from ai/voice.ail (--caps IO,FS)
##   8. preview_manifest.json             Structured cohort & Medic timeline metadata for Tailscale preview hub
## Run: make society-ai-preview-capture

const OUT := "res://renders/society_ai_preview"
const SIZE := Vector2i(1280, 720)
const EMOTIONS := ["neutral", "happy", "sad", "angry", "fearful", "curious", "loving", "grieving"]
const MEDIC_MANIFEST := "res://assets/characters/medic/manifest.json"
const MEDIC_DIR := "res://assets/characters/medic"
const STYLES_PATH := "res://data/ai/emotion_styles.json"
const EIGHT_BEAT_LINE := "{neutral} Quiet watch in the infirmary. {happy} The newborn held steady. {sad} Two elders still miss rain. {angry} Do not rush their rest. {fearful} The hush feels fragile. {curious} Did the sensors catch that? {loving} Sit by the lamp. {grieving} We carry Earth with us."
const LEAD_MS := -150
const CROSSFADE_MS := 120

var failures := 0
var written: Array = []
var scratch := ProjectSettings.globalize_path("res://.godot/tmp/society_ai_preview_capture")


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
	root.title = "Stapledon's Voyage · Society & Medic AI Preview"
	await settle()

	var board := fixture("board")
	board["used"] = [
		{"id": "mass", "units": 2, "amount": 20, "physical": "20 kg"},
		{"id": "power", "units": 2, "amount": 100, "physical": "100 kW"},
	]

	# 1-3: Full Crew Console Ship Society views (Calm Y0, Polarized Restrict Y40, Trusted Archive Y40)
	await capture_society_frame("society_calm_y0.png", board, "calm_y0", false, "Year 0 Departure · Calm Founders (Hold Policy · Qualitative Bands)")
	await capture_society_frame("society_polarized_restrict_y40.png", board, "polarized_restrict_y40", false, "Year 40 · Polarized Ship under Restrict Policy (Qualitative Bands)")
	await capture_society_frame("society_trusted_archive_y40.png", board, "polarized_restrict_y40", true, "Year 40 · Trusted Archive Mode Active (D-73 OQ5 Numeric Telemetry)")

	# 4: Side-by-side comparison still (Calm Y0 vs Calm Y40 vs Polarized Restrict Y40)
	await capture_comparison_frame("society_comparison_y0_vs_y40.png")

	# 5-7: Run deterministic 8-emotion Medic pipeline (SimBridge + AiRelay + stub ai/voice.ail)
	var medic_data := generate_medic_timeline()
	await capture_medic_strip("medic_emotion_strip_8beat.png", medic_data)
	var webp_ok := await capture_medic_animation(medic_data)

	# 8: Write structured preview_manifest.json for tailnet-preview
	var manifest := {
		"track": "society-ai-track",
		"resolution": [SIZE.x, SIZE.y],
		"assets": written,
		"animated_webp": "medic_emotion_cycle.webp" if webp_ok else "",
		"voice_wav": "medic_voice_preview.wav" if medic_data.get("wav_copied", false) else "",
		"society_presets": {
			"calm_y0": _preset_summary("calm_y0"),
			"calm_y40": _preset_summary("calm_y40"),
			"polarized_restrict_y40": _preset_summary("polarized_restrict_y40"),
		},
		"medic_timeline": {
			"entity_id": "medic",
			"voice_id": "Aoede",
			"crossfade_ms": CROSSFADE_MS,
			"swap_offset_ms": LEAD_MS,
			"duration_ms": medic_data.get("duration_ms", 0),
			"voice_sha256": medic_data.get("voice_sha256", ""),
			"wav_sha256": medic_data.get("wav_sha256", ""),
			"display_text": medic_data.get("display_text", ""),
			"beats": medic_data.get("beats", []),
		},
	}
	var mf := FileAccess.open(out_abs.path_join("preview_manifest.json"), FileAccess.WRITE)
	mf.store_string(JSON.stringify(manifest, "  ") + "\n")
	mf.close()
	print("society-ai-preview-capture: %d frames, %d failures" % [written.size(), failures])
	quit(1 if failures else 0)


func _preset_summary(preset: String) -> Dictionary:
	var pop := CrewPopulationPanel.sample_population(preset)
	var gens := CrewPopulationPanel.generation_totals(pop)
	var totals := CrewPopulationPanel.ship_totals(pop)
	return {
		"total": int(pop["total"]),
		"year": int(pop["year"]),
		"birth_policy": str(pop["birth_policy"]),
		"births": int(pop["births"]),
		"deaths": int(pop["deaths"]),
		"generations": gens,
		"ship_mood": totals["mood"],
		"ship_trust": totals["trust"],
		"ship_division": int(totals["division"]),
		"peak_division": int(totals["peak_division"]),
		"peak_pressure": int(totals["peak_pressure"]),
		"polarized_cohorts": int(totals["polarized_cohorts"]),
		"unrest_band": str(totals["unrest_band"]),
		"cohort_count": (pop["cohorts"] as Array).size(),
	}


func capture_society_frame(filename: String, board: Dictionary, preset: String, trusted: bool, subtitle_text: String) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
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
	hdr.add_theme_constant_override("separation", 12)
	var t := Label.new()
	t.text = "CREW CONSOLE · SHIP SOCIETY & COHORTS"
	t.theme_type_variation = "HUDCardTitle"
	t.add_theme_font_size_override("font_size", 18)
	hdr.add_child(t)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(gap)
	var sub := Label.new()
	sub.text = subtitle_text
	sub.theme_type_variation = "HUDAccent" if trusted else "HUDHint"
	sub.add_theme_font_size_override("font_size", 13)
	hdr.add_child(sub)
	vbox.add_child(hdr)

	var panel := CrewPopulationPanel.new()
	panel.compact = false
	panel.archive_trusted = trusted
	var pop := CrewPopulationPanel.sample_population(preset)
	pop["archive_trusted"] = trusted
	panel.show_population(board, pop)
	vbox.add_child(panel)

	await save_shot(filename)


func capture_comparison_frame(filename: String) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 22)
	stage.add_child(margin)

	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "HUDSheet"
	margin.add_child(sheet)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	sheet.add_child(root_box)

	var h := Label.new()
	h.text = "R2-CREW-POP · SHIP SOCIETY TRAJECTORIES (YEAR 0 VS YEAR 40)"
	h.theme_type_variation = "HUDTitle"
	h.add_theme_font_size_override("font_size", 20)
	root_box.add_child(h)

	var sub := Label.new()
	sub.text = "4-band mood (Content · Uneasy · Strained · Breaking) and Captain trust distributions make a bimodal split unmistakable where simple averages hide it."
	sub.theme_type_variation = "HUDHint"
	sub.add_theme_font_size_override("font_size", 13)
	root_box.add_child(sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(cols)

	var specs := [
		{"preset": "calm_y0", "heading": "YEAR 0 · DEPARTURE (HOLD)", "tag": "1,000 aboard · Calm founders"},
		{"preset": "calm_y40", "heading": "YEAR 40 · STEADY GROWTH (HOLD)", "tag": "1,175 aboard · Founders + Ship-born"},
		{"preset": "polarized_restrict_y40", "heading": "YEAR 40 · POLARIZED (RESTRICT)", "tag": "890 aboard · Bimodal split"},
	]
	for sp in specs:
		var pop := CrewPopulationPanel.sample_population(sp["preset"])
		var gens := CrewPopulationPanel.generation_totals(pop)
		var tot := CrewPopulationPanel.ship_totals(pop)
		var card := PanelContainer.new()
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cb := VBoxContainer.new()
		cb.add_theme_constant_override("separation", 6)
		card.add_child(cb)

		var ct := Label.new()
		ct.text = sp["heading"]
		ct.theme_type_variation = "HUDCardTitle"
		ct.add_theme_font_size_override("font_size", 15)
		cb.add_child(ct)

		var tg := Label.new()
		tg.text = sp["tag"]
		tg.theme_type_variation = "HUDWarn" if sp["preset"] == "polarized_restrict_y40" else "HUDOk"
		tg.add_theme_font_size_override("font_size", 13)
		cb.add_child(tg)

		var gl := Label.new()
		gl.text = "Founders %d · Ship-born %d · Children %d\nBirths %d · Deaths %d · Policy %s" % [
			gens["founders"], gens["shipborn"], gens["children"],
			int(pop["births"]), int(pop["deaths"]), str(pop["birth_policy"]).capitalize()
		]
		gl.theme_type_variation = "HUDLabel"
		gl.add_theme_font_size_override("font_size", 12)
		cb.add_child(gl)

		var ml := Label.new()
		ml.text = "Ship mood · %s (Archive div %d, peak pres %d)" % [CrewPopulationPanel.unrest_label(tot["unrest_band"]), tot["division"], tot["peak_pressure"]]
		ml.theme_type_variation = "HUDCaption"
		ml.add_theme_font_size_override("font_size", 12)
		cb.add_child(ml)

		var sb := CrewPopulationPanel.BandBar.new()
		sb.kind = "mood"
		sb.bands = tot["mood"]
		sb.division_val = tot["division"]
		sb.custom_minimum_size = Vector2(0, 16)
		cb.add_child(sb)

		var tb := CrewPopulationPanel.BandBar.new()
		tb.kind = "trust"
		tb.bands = tot["trust"]
		tb.division_val = CrewPopulationPanel.division_of(tot["trust"])
		tb.custom_minimum_size = Vector2(0, 10)
		cb.add_child(tb)

		# Show top 6 cohorts inside each column
		var cohorts: Array = pop["cohorts"]
		for i in mini(cohorts.size(), 7):
			var ch: Dictionary = cohorts[i]
			var crow := VBoxContainer.new()
			crow.add_theme_constant_override("separation", 2)
			var cl := HBoxContainer.new()
			var nm := Label.new()
			nm.text = "%s (%d)" % [CrewPopulationPanel.cohort_title(ch), int(ch["headcount"])]
			nm.theme_type_variation = "HUDLabel"
			nm.add_theme_font_size_override("font_size", 11)
			cl.add_child(nm)
			var spc := Control.new()
			spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cl.add_child(spc)
			var ch_div := int(ch.get("division", CrewPopulationPanel.division_of(ch["mood"])))
			var ch_pres := int(ch.get("pressure", CrewPopulationPanel.pressure_of(ch["mood"], ch["trust"])))
			var bnd := CrewPopulationPanel.unrest_band(ch_div, ch_pres)
			var bl := Label.new()
			bl.text = CrewPopulationPanel.unrest_label(bnd)
			bl.theme_type_variation = str(CrewPopulationPanel.UNREST_VARIATIONS.get(bnd, "HUDLabel"))
			bl.add_theme_font_size_override("font_size", 11)
			cl.add_child(bl)
			crow.add_child(cl)
			var bar := CrewPopulationPanel.BandBar.new()
			bar.kind = "mood"
			bar.bands = ch["mood"]
			bar.division_val = ch_div
			bar.custom_minimum_size = Vector2(0, 9)
			crow.add_child(bar)
			cb.add_child(crow)

		var q0: Dictionary = (pop["voice_quotes"] as Array)[0]
		var ql := Label.new()
		ql.text = "“%s” — %s" % [str(q0["text"]), CrewPage.role(str(q0["voice"]))]
		ql.theme_type_variation = "HUDHint"
		ql.add_theme_font_size_override("font_size", 11)
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.add_child(ql)

		cols.add_child(card)

	await save_shot(filename)


func generate_medic_timeline() -> Dictionary:
	var lib := fresh("medic_voice_lib")
	var log_path := scratch.path_join("medic_8beat.ndjson")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MEDIC_MANIFEST))
	var styles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STYLES_PATH))
	var portrait_by_emo := {}
	for entry in manifest.get("files", []):
		if entry is Dictionary:
			portrait_by_emo[str(entry["emotion"])] = entry

	var accepted_line := {}
	var accepted_voice := {}
	var wav_copied := false
	var wav_sha := ""

	var sim := SimBridge.new()
	sim.record_path = log_path
	if sim.start() and sim.new_game(20261015, "sol", false):
		sim.send([{"k": "ai_open", "kind": "text", "purpose": "line", "entity_id": "medic", "emotions": EMOTIONS.duplicate(), "context": {"topic": "infirmary_eight_beats"}}], 0.0)
		var text_req := ""
		var text_req_ev := {}
		for e in sim.last_events:
			if e is Dictionary and e.get("k") == "ai_request" and e.get("kind") == "text":
				text_req_ev = AiCache.ints(e)
				text_req = str(text_req_ev.get("req", ""))

		var bridge := AiBridge.new()
		bridge.cache_dir = lib
		var cache := AiCache.new()
		cache.core_dir = lib.path_join("no_core")
		cache.library_dir = lib
		var relay := AiRelay.new(bridge, cache)
		relay.attach(sim)
		if not text_req_ev.is_empty():
			relay.seen.append(text_req_ev)

		sim.send([{"k": "record", "source": "ai", "req": text_req, "kind": "text", "sha256": EIGHT_BEAT_LINE.sha256_text(), "body": EIGHT_BEAT_LINE}], 0.0)
		for e in sim.last_events:
			if e is Dictionary and e.get("k") == "ai_accepted" and e.get("kind") == "text":
				accepted_line = AiCache.ints(e)

		relay.open("voice", "line", "medic", {"line_req": text_req})
		sim.send([], 0.0)
		ConversationSession.idle(bridge, 60000)
		sim.send([], 0.0)
		accepted_voice = ConversationSession.pick(relay.seen, "medic").get("voice", {})

		cache.load_layers()
		var ve := cache.find_sha(str(accepted_voice.get("sha256", "")))
		var pb := cache.playback(ve)
		if pb["error"] == "":
			wav_sha = str(ve.get("wav_sha256", ""))
			var dst := ProjectSettings.globalize_path(OUT).path_join("medic_voice_preview.wav")
			DirAccess.copy_absolute(pb["path"], dst)
			wav_copied = true
		sim.stop()
		bridge.shutdown()
		bridge.free()

	var segs: Array = accepted_line.get("segments", [])
	var desc: Dictionary = accepted_voice.get("descriptor", {})
	var offs: Array = desc.get("segments_ms", [])
	var dur := int(desc.get("duration_ms", 0))
	var beats := []
	for i in segs.size():
		var emo := str(segs[i]["emotion"])
		var off := int(offs[i]) if i < offs.size() else i * 1500
		var swap_ms := maxi(0, off + LEAD_MS)
		var pinfo: Dictionary = portrait_by_emo.get(emo, {})
		beats.append({
			"index": i,
			"emotion": emo,
			"text": str(segs[i]["text"]),
			"style": str(styles.get(emo, "")),
			"offset_ms": off,
			"swap_ms": swap_ms,
			"fade_done_ms": swap_ms + CROSSFADE_MS if i > 0 else 0,
			"portrait_file": str(pinfo.get("file", "portrait_medic_y0_%s.png" % emo)),
			"portrait_sha256": str(pinfo.get("sha256", "")),
		})
	return {
		"duration_ms": dur,
		"voice_sha256": str(accepted_voice.get("sha256", "")),
		"wav_sha256": wav_sha,
		"wav_copied": wav_copied,
		"display_text": str(accepted_line.get("text", "")),
		"beats": beats,
	}


func _load_medic_portrait(fname: String) -> ImageTexture:
	var img := Image.load_from_file(ProjectSettings.globalize_path(MEDIC_DIR.path_join(fname)))
	return ImageTexture.create_from_image(img) if img != null else null


func capture_medic_strip(filename: String, data: Dictionary) -> void:
	var stage := backdrop()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	stage.add_child(margin)

	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "HUDSheet"
	margin.add_child(sheet)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	sheet.add_child(box)

	var top := HBoxContainer.new()
	var title := Label.new()
	title.text = "AI.10b · MEDIC 8-EMOTION PORTRAIT-SWAP & VOICE TIMELINE WORKBENCH"
	title.theme_type_variation = "HUDCardTitle"
	title.add_theme_font_size_override("font_size", 18)
	top.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var meta := Label.new()
	meta.text = "Voice: Aoede · 24 kHz WAV · Duration %d ms · Lead %d ms · Crossfade %d ms" % [int(data["duration_ms"]), LEAD_MS, CROSSFADE_MS]
	meta.theme_type_variation = "HUDAccent"
	meta.add_theme_font_size_override("font_size", 12)
	top.add_child(meta)
	box.add_child(top)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(grid)

	for b in data.get("beats", []):
		var card := PanelContainer.new()
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cb := VBoxContainer.new()
		cb.add_theme_constant_override("separation", 4)
		card.add_child(cb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var tex_rect := TextureRect.new()
		tex_rect.texture = _load_medic_portrait(str(b["portrait_file"]))
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.custom_minimum_size = Vector2(148, 148)
		row.add_child(tex_rect)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		var tag := Label.new()
		tag.text = "{%s}" % str(b["emotion"])
		tag.theme_type_variation = "HUDCardTitle"
		tag.add_theme_font_size_override("font_size", 15)
		info.add_child(tag)

		var ts := Label.new()
		ts.text = "Beat %d · seg %d ms\nswap %d ms" % [int(b["index"]) + 1, int(b["offset_ms"]), int(b["swap_ms"])]
		ts.theme_type_variation = "HUDAccent"
		ts.add_theme_font_size_override("font_size", 11)
		info.add_child(ts)

		var st := Label.new()
		st.text = str(b["style"])
		st.theme_type_variation = "HUDHint"
		st.add_theme_font_size_override("font_size", 10)
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(st)
		row.add_child(info)
		cb.add_child(row)

		var quote := Label.new()
		quote.text = "“%s”" % str(b["text"])
		quote.theme_type_variation = "HUDLabel"
		quote.add_theme_font_size_override("font_size", 12)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.add_child(quote)
		grid.add_child(card)

	var timeline_bar := TimelineStrip.new()
	timeline_bar.beats = data.get("beats", [])
	timeline_bar.duration_ms = maxi(1, int(data.get("duration_ms", 1)))
	timeline_bar.custom_minimum_size = Vector2(0, 34)
	box.add_child(timeline_bar)

	await save_shot(filename)


func capture_medic_animation(data: Dictionary) -> bool:
	var beats: Array = data.get("beats", [])
	if beats.is_empty():
		return false
	var frame_dir := fresh("medic_anim_frames")
	var frame_paths: Array = []
	var accum := PackedStringArray()
	for i in beats.size():
		var b: Dictionary = beats[i]
		accum.append(str(b["text"]))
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
		h.text = "THE MEDIC · INFIRMARY VIDEOCOM · BEAT %d OF %d · {%s}" % [i + 1, beats.size(), str(b["emotion"]).to_upper()]
		h.theme_type_variation = "HUDCardTitle"
		h.add_theme_font_size_override("font_size", 18)
		hdr.add_child(h)
		var g := Control.new()
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(g)
		var clock := Label.new()
		clock.text = "t = %d ms (swap at %d ms · fade %d ms)" % [int(b["offset_ms"]), int(b["swap_ms"]), CROSSFADE_MS]
		clock.theme_type_variation = "HUDAccent"
		clock.add_theme_font_size_override("font_size", 14)
		hdr.add_child(clock)
		box.add_child(hdr)

		var mid := HBoxContainer.new()
		mid.add_theme_constant_override("separation", 20)
		mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(mid)

		var pcard := PanelContainer.new()
		pcard.theme_type_variation = "HUDCard"
		var portrait := TextureRect.new()
		portrait.texture = _load_medic_portrait(str(b["portrait_file"]))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.custom_minimum_size = Vector2(420, 420)
		pcard.add_child(portrait)
		mid.add_child(pcard)

		var rcol := VBoxContainer.new()
		rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rcol.add_theme_constant_override("separation", 10)
		mid.add_child(rcol)

		var active_card := PanelContainer.new()
		active_card.theme_type_variation = "HUDPanel"
		var ac_box := VBoxContainer.new()
		ac_box.add_theme_constant_override("separation", 6)
		active_card.add_child(ac_box)
		var bl := Label.new()
		bl.text = "ACTIVE SEGMENT · {%s}" % str(b["emotion"])
		bl.theme_type_variation = "HUDCaption"
		bl.add_theme_font_size_override("font_size", 13)
		ac_box.add_child(bl)
		var bt := Label.new()
		bt.text = "“%s”" % str(b["text"])
		bt.theme_type_variation = "HUDTitle"
		bt.add_theme_font_size_override("font_size", 22)
		bt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ac_box.add_child(bt)
		var bs := Label.new()
		bs.text = "Delivery style: %s" % str(b["style"])
		bs.theme_type_variation = "HUDHint"
		bs.add_theme_font_size_override("font_size", 13)
		bs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ac_box.add_child(bs)
		rcol.add_child(active_card)

		var sub_card := PanelContainer.new()
		sub_card.theme_type_variation = "HUDCard"
		sub_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sc_box := VBoxContainer.new()
		sc_box.add_theme_constant_override("separation", 6)
		sub_card.add_child(sc_box)
		var sl := Label.new()
		sl.text = "ACCUMULATED SUBTITLE (SIM-ACCEPTED SEGMENTS)"
		sl.theme_type_variation = "HUDCaption"
		sl.add_theme_font_size_override("font_size", 12)
		sc_box.add_child(sl)
		var stxt := Label.new()
		stxt.text = " ".join(accum)
		stxt.theme_type_variation = "HUDLabel"
		stxt.add_theme_font_size_override("font_size", 15)
		stxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sc_box.add_child(stxt)
		rcol.add_child(sub_card)

		var bar := TimelineStrip.new()
		bar.beats = beats
		bar.duration_ms = maxi(1, int(data.get("duration_ms", 1)))
		bar.active_index = i
		bar.custom_minimum_size = Vector2(0, 34)
		box.add_child(bar)

		await settle()
		var fp := frame_dir.path_join("beat_%d_%s.png" % [i, str(b["emotion"])])
		root.get_texture().get_image().save_png(fp)
		frame_paths.append(fp)

	var webp_bin := "/opt/homebrew/bin/img2webp"
	if not FileAccess.file_exists(webp_bin):
		return false
	var args := PackedStringArray(["-loop", "0"])
	for i in frame_paths.size():
		args.append_array(["-d", "1250", "-lossy", "-q", "84", frame_paths[i]])
	var dst := ProjectSettings.globalize_path(OUT).path_join("medic_emotion_cycle.webp")
	args.append_array(["-o", dst])
	var rc := OS.execute(webp_bin, args)
	if rc == 0 and FileAccess.file_exists(dst):
		written.append("medic_emotion_cycle.webp")
		print("anim medic_emotion_cycle.webp (%d beats via img2webp)" % frame_paths.size())
		return true
	return false


class TimelineStrip extends Control:
	var beats: Array = []
	var duration_ms := 1
	var active_index := -1

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, StapledonTheme.NIGHT, true)
		var palette := [
			StapledonTheme.TEAL, StapledonTheme.MINT, StapledonTheme.VIOLET, StapledonTheme.CORAL,
			StapledonTheme.OCHRE, StapledonTheme.TEAL_LIGHT, StapledonTheme.OCHRE_LIGHT, StapledonTheme.DIM,
		]
		for i in beats.size():
			var b: Dictionary = beats[i]
			var t0 := float(b.get("offset_ms", 0))
			var t1 := float(beats[i + 1].get("offset_ms", duration_ms)) if i + 1 < beats.size() else float(duration_ms)
			var x0 := size.x * clampf(t0 / float(duration_ms), 0.0, 1.0)
			var x1 := size.x * clampf(t1 / float(duration_ms), 0.0, 1.0)
			var col: Color = palette[i % palette.size()]
			if active_index >= 0 and i != active_index:
				col = Color(col, 0.38)
			draw_rect(Rect2(x0, 4.0, maxf(2.0, x1 - x0 - 2.0), size.y - 8.0), col, true)
			if i == active_index:
				draw_rect(Rect2(x0, 2.0, maxf(2.0, x1 - x0 - 2.0), size.y - 4.0), StapledonTheme.CREAM, false, 2.0)
			# -150 ms lead swap tick
			var swap_x := size.x * clampf(float(b.get("swap_ms", 0)) / float(duration_ms), 0.0, 1.0)
			draw_line(Vector2(swap_x, 0.0), Vector2(swap_x, size.y), StapledonTheme.CREAM, 1.5)
		draw_rect(rect, StapledonTheme.OCHRE, false, 1.5)
