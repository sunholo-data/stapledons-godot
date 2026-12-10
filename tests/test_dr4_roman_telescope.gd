extends SceneTree
## Wave-10 Slice 2 (W10-Scope): ESA Gaia DR4 Dormant Black Holes / Astrometric Hosts
## and NASA Nancy Grace Roman WFI/CGI Multi-Observatory Telescope & 3D Map Beacons.
## Run: make dr4-roman-test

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


func _run() -> void:
	await test_manifest_and_credits()
	await test_multi_observatory_instrument_switching_and_blueprints()
	await test_gaia_dr4_dormant_bh_cards_and_handoff()
	await test_finder_overlay_dormant_bh_beacons()
	await test_live_evidence_parity_and_finder_sync()
	print("dr4-roman-test: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_manifest_and_credits() -> void:
	check("Roman/DR4 manifest.json exists", FileAccess.file_exists(ObsPanel.ROMAN_DR4_MANIFEST_PATH))
	check("Roman/DR4 credits.md exists", FileAccess.file_exists("res://data/observations/roman_dr4/credits.md"))
	var credits := FileAccess.get_file_as_string("res://data/observations/roman_dr4/credits.md")
	check("credits.md attributes ESA Gaia DR4 and NASA Nancy Grace Roman",
		credits.contains("Gaia Data Release 4") and credits.contains("Nancy Grace Roman Space Telescope")
		and credits.contains("CC BY-SA 3.0 IGO") and credits.contains("STScI"))

	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(ObsPanel.ROMAN_DR4_MANIFEST_PATH))
	check("manifest.json parses as Dictionary with canonical id",
		raw is Dictionary and str(raw.get("id", "")) == "roman-dr4-survey-2026-12")
	var manifest: Dictionary = raw
	var insts: Array = manifest.get("instruments", [])
	var bhs: Array = manifest.get("dormant_black_holes", [])
	var hosts: Array = manifest.get("astrometric_hosts", [])
	check("manifest lists 3 observatories, >= 10 dormant BHs, and >= 12 astrometric hosts",
		insts.size() == 3 and bhs.size() >= 10 and hosts.size() >= 12)

	var seen_bh21 := false
	var seen_bh1 := false
	var seen_bh3 := false
	var seen_bh15 := false
	var all_bh_valid := true
	for bh: Dictionary in bhs:
		var nm := str(bh.get("name", ""))
		if nm == "Gaia BH21": seen_bh21 = true
		elif nm == "Gaia BH1": seen_bh1 = true
		elif nm == "Gaia BH3": seen_bh3 = true
		elif nm == "Gaia BH15": seen_bh15 = true
		if float(bh.get("distance_ly", 9999.0)) >= 3000.0: all_bh_valid = false
		if float(bh.get("mass_function_msun", 0.0)) <= 3.0: all_bh_valid = false
		if float(bh.get("snr_66mo", 0.0)) < 5.0: all_bh_valid = false
		var spin := float(bh.get("kerr_spin", -1.0))
		if spin < 0.0 or spin > 0.95: all_bh_valid = false
	check("manifest dormant BHs include BH21/BH1/BH3/BH15 and satisfy <3,000 ly, f(M)>3, SNR>=5, spin in [0,0.95]",
		seen_bh21 and seen_bh1 and seen_bh3 and seen_bh15 and all_bh_valid)

	var dust_piercing_count := 0
	for h: Dictionary in hosts:
		if float(h.get("av_mag", 0.0)) >= 4.5 and float(h.get("nir_transmission", 0.0)) > 20.0 * float(h.get("vis_transmission", 1.0)):
			dust_piercing_count += 1
	check("manifest includes dust-obscured Galactic-plane Roman WFI hosts where T_H > 20x T_VIS",
		dust_piercing_count >= 4)


func test_multi_observatory_instrument_switching_and_blueprints() -> void:
	var obs := ObsPanel.new()
	obs.size = Vector2(1024, 620)
	root.add_child(obs)
	var changed_log: Array = []
	obs.observatory_changed.connect(func(inst_id: String) -> void: changed_log.append(inst_id))

	obs.open_sky_survey()
	await process_frame

	check("Observatory Instrument Selector Bar is visible in sky_survey mode with 3 observatories",
		obs.observatory_bar.visible
		and obs.observatory_instrument == "euclid_vis"
		and obs.instrument_euclid_button.text.contains("Euclid VIS")
		and obs.instrument_roman_button.text.contains("Roman WFI + CGI")
		and obs.instrument_gaia_button.text.contains("Gaia DR4")
		and obs.instrument_euclid_button.theme_type_variation == "HUDSelected")

	# Switch to Archive mode and confirm Observatory Bar hides cleanly.
	obs.set_mode("archive")
	check("Observatory Instrument Selector Bar hides in archive mode", not obs.observatory_bar.visible)
	obs.set_mode("sky_survey")
	check("Observatory Instrument Selector Bar reappears in sky_survey mode", obs.observatory_bar.visible)

	# Switch to Roman WFI + CGI via button click.
	obs.instrument_roman_button.pressed.emit()
	await process_frame
	check("Clicking Roman WFI + CGI switches observatory, emits signal, and highlights button",
		obs.observatory_instrument == "roman_wfi_cgi"
		and changed_log.size() == 1 and changed_log[0] == "roman_wfi_cgi"
		and obs.instrument_roman_button.theme_type_variation == "HUDSelected"
		and obs.instrument_euclid_button.theme_type_variation == "HUDButton"
		and obs.source_line.text.contains("Roman WFI Near-IR + CGI"))

	var roman_vis := obs.visible_sky_detections()
	var saw_carina := roman_vis.any(func(d: Dictionary) -> bool: return str(d.get("label", "")) == "Carina Plane IR-4")
	var saw_tau := roman_vis.any(func(d: Dictionary) -> bool: return str(d.get("star_id", "")) == "DR4-HOST:TAU-CETI")
	check("Roman WFI + CGI reveals both dust-piercing Galactic-plane hosts (Carina Plane IR-4) and CGI hosts (Tau Ceti)",
		roman_vis.size() >= 8 and saw_carina and saw_tau)

	# Verify blueprint coronagraph nuller boost on Tau Ceti Outer-HZ.
	check("Select Tau Ceti Outer-HZ in Roman CGI mode", obs.select_sky_detection("DR4-HOST:TAU-CETI"))
	var tau_base := obs.current_sky_detection()
	var snr_base := float(tau_base.get("snr", 0.0))
	check("Tau Ceti baseline Roman CGI SNR is below 5.0 before Coronagraph Nuller blueprint",
		snr_base > 1.5 and snr_base < 5.0 and obs.coronagraph_nuller_button.disabled)

	obs.unlock_blueprint("bp_coronagraph_nuller")
	await process_frame
	var tau_null := obs.current_sky_detection()
	var snr_null := float(tau_null.get("snr", 0.0))
	check("Unlocking bp_coronagraph_nuller enables slot and boosts Tau Ceti CGI SNR above 8.0",
		not obs.coronagraph_nuller_button.disabled
		and obs.coronagraph_nuller_button.button_pressed
		and snr_null > 3.0 * snr_base and snr_null >= 8.0
		and str(tau_null.get("ambiguity", "")).contains("Coronagraph Adaptive Nuller"))

	obs.unlock_blueprint("bp_fabry_perot_etalon")
	await process_frame
	var tau_fp := obs.current_sky_detection()
	check("Unlocking bp_fabry_perot_etalon applies additional 1.45x high-R NIR spectroscopy boost",
		not obs.fabry_perot_button.disabled and float(tau_fp.get("snr", 0.0)) > snr_null * 1.4)

	# Switch back to Euclid VIS and confirm baseline Wave 9 detections remain intact.
	obs.instrument_euclid_button.pressed.emit()
	await process_frame
	var euclid_vis := obs.visible_sky_detections()
	check("Returning to Euclid VIS restores baseline sky detections (Alpha Cen A)",
		obs.observatory_instrument == "euclid_vis"
		and euclid_vis.any(func(d: Dictionary) -> bool: return str(d.get("star_id", "")) == "CNS5:3627"))

	obs.queue_free()
	await process_frame


func test_gaia_dr4_dormant_bh_cards_and_handoff() -> void:
	var obs := ObsPanel.new()
	obs.size = Vector2(1024, 620)
	root.add_child(obs)
	obs.open_sky_survey()
	obs.instrument_gaia_button.pressed.emit()
	await process_frame

	var vis := obs.visible_sky_detections()
	var bh_ids: Array = []
	for d: Dictionary in vis:
		if ObsPanel.classify_sky_detection(d) == "dormant_bh":
			bh_ids.append(str(d.get("star_id", "")))
	check("Gaia DR4 Astrometry lists >= 10 dormant black holes including Gaia BH21, BH1, BH3, BH15",
		obs.observatory_instrument == "gaia_dr4"
		and bh_ids.size() >= 10
		and bh_ids.has("GAIA-DR4:BH21") and bh_ids.has("GAIA-DR4:BH1")
		and bh_ids.has("GAIA-DR4:BH3") and bh_ids.has("GAIA-DR4:BH15"))

	var bh_hdr := obs._survey_detections_box.find_child("SkyDormantBhHeader", true, false)
	var first_btn: Button = obs._detection_buttons[0] if not obs._detection_buttons.is_empty() else null
	check("Gaia DR4 renders Dormant Black Holes section header and [◉ DARK MASS · GAIA DR4] badge",
		bh_hdr != null and first_btn != null and first_btn.text.contains("[◉ DARK MASS · GAIA DR4]"))

	check("Gaia DR4 Discovery Spotlight highlights dormant black hole with zero optical/radio excess",
		obs.discovery_spotlight.visible
		and obs.discovery_spotlight_label.text.contains("◉ DORMANT BLACK HOLE DETECTED")
		and obs.discovery_spotlight_label.text.contains("zero optical/radio excess")
		and obs.discovery_spotlight_button.text.contains("Focus & Plot Course"))

	# Select Gaia BH21 and click Examine on 3D Star Chart ->
	var emitted: Array = []
	obs.open_map.connect(func(ref: Dictionary) -> void: emitted.append(ref))
	check("Select Gaia BH21 (~650 ly) in Gaia DR4 panel", obs.select_sky_detection("GAIA-DR4:BH21"))
	obs.examine_chart_button.pressed.emit()
	check("Examine on 3D Star Chart emits complete Gaia BH21 payload (pos, dark_mass_msun, kerr_spin, wobble_mas)",
		emitted.size() == 1
		and str(emitted[0].get("star_id", "")) == "GAIA-DR4:BH21"
		and str(emitted[0].get("observatory", "")) == "gaia_dr4"
		and str(emitted[0].get("signal_class", "")) == "dormant_bh"
		and float(emitted[0].get("distance_ly", 0.0)) > 640.0 and float(emitted[0].get("distance_ly", 0.0)) < 660.0
		and is_equal_approx(float(emitted[0].get("dark_mass_msun", 0.0)), 8.9))

	# Also verify Gaia BH1 handoff cleanly.
	check("Select Gaia BH1 (1,560 ly) and hand off to 3D Star Chart", obs.select_sky_detection("GAIA-DR4:BH1"))
	obs.examine_chart_button.pressed.emit()
	check("Gaia BH1 handoff preserves exact 1,560 ly / 9.62 M_sun properties",
		emitted.size() == 2
		and str(emitted[1].get("star_id", "")) == "GAIA-DR4:BH1"
		and absf(float(emitted[1].get("distance_ly", 0.0)) - 1560.0) < 5.0
		and absf(float(emitted[1].get("dark_mass_msun", 0.0)) - 9.62) < 0.05)

	obs.queue_free()
	await process_frame


func test_finder_overlay_dormant_bh_beacons() -> void:
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	await process_frame

	var cands := [
		{
			"id": "bio-cand",
			"host": str(map.catalogue[0].id),
			"name": "Alpha Cen A",
			"kind": "bio",
			"signals": ["o2_ch4"],
			"snr": 9.4,
			"distance_ly": 4.34,
			"cost": {"earth_years": 6.2, "ship_years": 3.1},
			"belief": {"light_age_years": 4.34, "snr": 9.4},
			"offer": {"garden": 0.4},
		},
		{
			"id": "tech-cand",
			"host": str(map.catalogue[1].id),
			"name": "Vela Beacon",
			"kind": "technosignature",
			"signals": ["beacon"],
			"snr": 11.2,
			"distance_ly": 18.0,
			"cost": {"earth_years": 22.0, "ship_years": 6.4},
			"belief": {"light_age_years": 18.0, "snr": 11.2},
			"offer": {"signal": 0.8},
		},
		{
			"id": "GAIA-DR4:BH21",
			"host": str(map.catalogue[2].id),
			"name": "Gaia BH21",
			"kind": "dormant_bh",
			"signals": ["dormant_bh", "dark_mass"],
			"methods": ["astrometry_bh"],
			"dark_mass_msun": 8.9,
			"snr": 117.4,
			"distance_ly": 649.9,
			"cost": {"earth_years": 660.0, "ship_years": 14.5},
			"belief": {"light_age_years": 649.9, "snr": 117.4},
			"offer": {"compute": 0.2},
		},
		{
			"id": "GAIA-DR4:BH1",
			"host": str(map.catalogue[3].id),
			"name": "Gaia BH1",
			"kind": "dormant_bh",
			"signals": ["dark_mass"],
			"dark_mass_msun": 9.62,
			"snr": 124.7,
			"distance_ly": 1560.0,
			"cost": {"earth_years": 1575.0, "ship_years": 16.8},
			"belief": {"light_age_years": 1560.0, "snr": 124.7},
			"offer": {"compute": 0.2},
		},
	]
	check("FinderOverlay classifies dormant BHs with [◉ DARK MASS · GAIA DR4] badge",
		FinderOverlay.classify_signal(cands[2]) == "dormant_bh"
		and FinderOverlay.is_major_signal(cands[2])
		and FinderOverlay.signal_badge(cands[2]) == "[◉ DARK MASS · GAIA DR4]")
	var only_bh := FinderOverlay.filter_candidates(cands, "dormant_bh", "")
	check("FinderOverlay 'dormant_bh' filter isolates dormant black holes cleanly",
		only_bh.size() == 2 and str(only_bh[0].name) == "Gaia BH21" and str(only_bh[1].name) == "Gaia BH1")

	map._last_view = {
		"tick": 0,
		"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest"},
		"evidence": {"candidates": cands, "needs": ["water"]},
	}
	map.finder_overlay.refresh(map._last_view)
	map.finder_overlay.visible = true
	check("FinderOverlay collapses Filters & Sort drawer by default with 1-line quick-filter pills visible",
		not map.finder_overlay.filters_drawer.visible
		and map.finder_overlay.filters_toggle_button.text == "Filters & Sort ▾"
		and map.finder_overlay.quick_filter_buttons.size() == 3)
	(map.finder_overlay.quick_filter_buttons["major"] as Button).pressed.emit()
	check("FinderOverlay quick-filter '★ Life & Signals' isolates bio + techno leads",
		map.finder_overlay.filtered_entries().size() == 2)
	(map.finder_overlay.quick_filter_buttons["dormant_bh"] as Button).pressed.emit()
	check("FinderOverlay quick-filter '◉ Dark Mass' isolates Gaia BH21 and Gaia BH1",
		map.finder_overlay.filtered_entries().size() == 2)
	(map.finder_overlay.quick_filter_buttons["all"] as Button).pressed.emit()
	map.finder_overlay.set_filters_expanded(true)
	check("Expanding Filters & Sort drawer reveals resource/sort controls cleanly",
		map.finder_overlay.filters_drawer.visible and map.finder_overlay.filters_toggle_button.text.contains("▴"))
	map.finder_overlay.set_filters_expanded(false)
	map.dist = 160.0
	map.pitch = -0.7
	map._update_camera()
	map._overlay.size = Vector2(1280, 720)
	map._overlay.queue_redraw()
	await process_frame
	await process_frame

	var saw_bio := false
	var saw_tech := false
	var saw_bh21 := false
	var saw_bh1 := false
	for m: Dictionary in map.finder_overlay.drawn_marks:
		var callout := str(m.get("callout", ""))
		var beacon := str(m.get("beacon", ""))
		var pulsing := bool(m.get("pulsing", false))
		if beacon == "bio" and pulsing and callout.begins_with("★ BIO ·"): saw_bio = true
		if beacon == "techno" and pulsing and callout.begins_with("◈ SIGNAL ·"): saw_tech = true
		if beacon == "dormant_bh" and pulsing and callout == "◉ BH · Gaia BH21": saw_bh21 = true
		if beacon == "dormant_bh" and pulsing and callout == "◉ BH · Gaia BH1": saw_bh1 = true
	check("3D FinderOverlay renders pulsing '◉ BH · Gaia BH21' & '◉ BH · Gaia BH1' beacons alongside ★ BIO & ◈ SIGNAL",
		saw_bio and saw_tech and saw_bh21 and saw_bh1)

	map.queue_free()
	await process_frame


func test_live_evidence_parity_and_finder_sync() -> void:
	# Exact #209 scenario: live SimBridge-shaped world["evidence"] where CNS5:3627 (Alpha Cen A)
	# has NO O2 biosignature (plain HZ transit census), while HIP 8102 (Tau Ceti e) has O2+CH4.
	var live_world := {
		"tick": 12,
		"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest"},
		"evidence": {
			"doom_years": 16000.0,
			"voyage_years": 100.0,
			"free_mass_kg": 20000.0,
			"needs": ["water"],
			"candidates": [
				{
					"id": "acen-a-b",
					"host": "CNS5:3627",
					"name": "alpha Centauri A b",
					"distance_ly": 4.344,
					"kind": "hz",
					"signals": ["transit"],
					"methods": ["transit"],
					"belief": {"sure": "hint", "snr": 6.1, "light_age_years": 4.344},
					"cost": {"earth_years": 5.2, "ship_years": 1.8},
					"offer": {"water": 0.12},
					"seen": "Temperate transit candidate; no atmospheric O2 detected.",
					"records": [{"quantity": "transit", "method": "transit", "detected": true, "snr": 6.1}],
				},
				{
					"id": "tau-ceti-e",
					"host": "HIP 8102",
					"name": "Tau Ceti e",
					"distance_ly": 11.9,
					"kind": "bio",
					"signals": ["o2", "ch4"],
					"methods": ["direct"],
					"belief": {"sure": "strong", "snr": 10.4, "light_age_years": 11.9},
					"cost": {"earth_years": 13.5, "ship_years": 3.4},
					"offer": {"garden": 0.5, "water": 0.4},
					"seen": "Simultaneous O2 and CH4 absorption bands above 10 sigma.",
					"records": [{"quantity": "o2", "method": "direct", "detected": true, "snr": 10.4}],
				},
			],
		},
	}

	var obs := ObsPanel.new()
	obs.size = Vector2(1024, 620)
	root.add_child(obs)
	var finder := FinderOverlay.new()
	root.add_child(finder)
	obs.attach_finder_overlay(finder)
	var synced_batches: Array = []
	obs.survey_detections_synced.connect(func(rows: Array) -> void: synced_batches.append(rows))

	obs.update_world(live_world)
	finder.refresh(live_world)
	obs.open_sky_survey()
	await process_frame

	# 1. Verify CNS5:3627 (Alpha Cen A) is NOT misclassified as a fake O2 bio hit in live world!
	var vis := obs.visible_sky_detections()
	var acen_obs: Dictionary = {}
	var tauceti_obs: Dictionary = {}
	for d: Dictionary in vis:
		if str(d.get("star_id", "")) == "CNS5:3627":
			acen_obs = d
		elif str(d.get("star_id", "")) == "HIP 8102":
			tauceti_obs = d
	var finder_cands: Array = live_world.evidence.candidates
	check("Live world['evidence']: Alpha Cen A (CNS5:3627) has NO fake O2 bio hit and agrees 100% with FinderOverlay",
		not acen_obs.is_empty()
		and ObsPanel.classify_sky_detection(acen_obs) == "census"
		and FinderOverlay.classify_signal(finder_cands[0]) == "census"
		and not str(acen_obs.get("channel", "")).to_lower().contains("o2"))
	check("Live world['evidence']: Tau Ceti e (HIP 8102) agrees 100% as bio in both ObservationPanel and FinderOverlay",
		not tauceti_obs.is_empty()
		and ObsPanel.classify_sky_detection(tauceti_obs) == "bio"
		and FinderOverlay.classify_signal(finder_cands[1]) == "bio"
		and obs.discovery_spotlight_label.text.contains("Tau Ceti e")
		and not obs.discovery_spotlight_label.text.contains("Alpha Cen A"))

	# 2. Switch to Gaia DR4 -> syncs dormant BHs (Gaia BH21, Gaia BH1, Gaia BH3) into FinderOverlay!
	obs.instrument_gaia_button.pressed.emit()
	await process_frame
	var finder_names_dr4: Array = []
	for e: Dictionary in finder.filtered_entries():
		finder_names_dr4.append(str(e.candidate.get("name", "")))
	check("Switching to Gaia DR4 syncs Gaia BH21, BH1, BH3 into FinderOverlay while preserving live Alpha Cen A parity",
		not synced_batches.is_empty()
		and finder_names_dr4.has("Gaia BH21")
		and finder_names_dr4.has("Gaia BH1")
		and finder_names_dr4.has("Gaia BH3")
		and finder_names_dr4.has("alpha Centauri A b"))

	# 3. Switch to Roman WFI + CGI -> syncs dust-piercing Galactic-plane hosts (Carina Plane IR-4) into FinderOverlay!
	obs.instrument_roman_button.pressed.emit()
	await process_frame
	var finder_names_roman: Array = []
	for e: Dictionary in finder.filtered_entries():
		finder_names_roman.append(str(e.candidate.get("name", "")))
	check("Switching to Roman WFI + CGI syncs dust-piercing Roman hosts (Carina Plane IR-4) into FinderOverlay",
		finder_names_roman.has("Carina Plane IR-4"))

	# 4. Also verify sync_external_detections() alias directly on FinderOverlay.
	finder.clear_synced_survey_detections()
	finder.sync_external_detections([{"id": "GAIA-DR4:BH3", "name": "Gaia BH3", "kind": "dormant_bh", "distance_ly": 1926.0, "dark_mass_msun": 32.7, "snr": 1822.0}])
	check("FinderOverlay.sync_external_detections() alias surfaces Gaia BH3 cleanly",
		finder.filtered_entries().any(func(e: Dictionary) -> bool: return str(e.candidate.get("name", "")) == "Gaia BH3"))

	obs.queue_free()
	finder.queue_free()
	await process_frame

	# 5. Live SimBridge (free_nav) parity check: ObservationPanel & FinderOverlay agree 100% on CNS5:3627 and all local hosts!
	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	var started: bool = sim.start() and sim.new_game(424242, "free_nav", false, {"standoff_au": 1000.0, "stop_rule": 54.0})
	check("Live SimBridge (free_nav) starts for ObservationPanel <-> FinderOverlay parity check", started and sim.world.get("evidence") is Dictionary)
	if started and sim.world.get("evidence") is Dictionary:
		var live_obs := ObsPanel.new()
		live_obs.size = Vector2(1024, 620)
		root.add_child(live_obs)
		var live_finder := FinderOverlay.new()
		root.add_child(live_finder)
		live_obs.attach_finder_overlay(live_finder)
		live_obs.update_world(sim.world)
		live_finder.refresh(sim.world)
		live_obs.open_sky_survey()
		await process_frame

		var ev_cands: Array = sim.world["evidence"].get("candidates", [])
		var finder_class_by_host := {}
		for c_v: Variant in ev_cands:
			if c_v is Dictionary:
				var c: Dictionary = c_v
				var h := str(c.get("host", c.get("id", "")))
				var cls := FinderOverlay.classify_signal(c)
				if not finder_class_by_host.has(h) or cls in ["bio", "techno", "dormant_bh"]:
					finder_class_by_host[h] = cls
		var obs_class_by_host := {}
		for d: Dictionary in live_obs.visible_sky_detections():
			if float(d.get("distance_ly", 0.0)) <= ObsPanel.LOCAL_SPHERE_LY:
				var h := str(d.get("star_id", ""))
				var cls := ObsPanel.classify_sky_detection(d)
				if not obs_class_by_host.has(h) or cls in ["bio", "techno", "dormant_bh"]:
					obs_class_by_host[h] = cls
		var all_agree := obs_class_by_host.size() == finder_class_by_host.size()
		for h: String in finder_class_by_host:
			if str(obs_class_by_host.get(h, "")) != str(finder_class_by_host[h]):
				all_agree = false
		var acen_finder_cls := str(finder_class_by_host.get("CNS5:3627", "absent"))
		var acen_obs_cls := str(obs_class_by_host.get("CNS5:3627", "absent"))
		check("Live SimBridge (free_nav): ObservationPanel & FinderOverlay agree 100% on CNS5:3627 (%s == %s) and all %d local hosts" % [acen_obs_cls, acen_finder_cls, finder_class_by_host.size()],
			all_agree and acen_obs_cls == acen_finder_cls)

		live_obs.instrument_gaia_button.pressed.emit()
		await process_frame
		check("Live SimBridge (free_nav): Gaia DR4 syncs Gaia BH21 into live FinderOverlay",
			live_finder.filtered_entries().any(func(e: Dictionary) -> bool: return str(e.candidate.get("name", "")) == "Gaia BH21"))

		live_obs.queue_free()
		live_finder.queue_free()
		await process_frame
	sim.stop()
