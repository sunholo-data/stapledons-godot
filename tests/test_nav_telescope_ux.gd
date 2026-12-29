extends SceneTree
## Wave 9 Slice 2 (W9-2): Navigation Map, Telescope UX, 4-Bay Console Dock,
## Computing Indicators, and Biosignature / Technosignature Discovery Spotlight gate.
## Run: make nav-telescope-ux-test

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
		"live_start": false,
		"sky_state": "rest",
		"from_menu": true,
		"sound": false,
		"settings_dir": "user://test_nav_telescope_ux",
	}
	o.merge(opts, true)
	DirAccess.make_dir_recursive_absolute("user://test_nav_telescope_ux")
	demo.setup_options = o
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)
	return demo


func _run() -> void:
	await test_hero_figures_binding_contract()
	await test_dock_bays_and_telescope_sky_survey()
	await test_live_telescope_target_pan_zoom()
	await test_galaxy_map_reason_card_burn_profiles_and_chart_promotion()
	await test_biosignature_spotlight_priority_and_beacons()
	await test_w14_visual_chart_and_survey_sweep()
	await test_w15_thin_disc_and_survey_to_plot_handoff()
	print("nav-telescope-ux: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func _binding_reads_field(b: DisplayBinding, target: String, prefix_match := false) -> bool:
	var fields: Array[String] = []
	if b is ComposedBinding:
		for part in (b as ComposedBinding).parts:
			if part is Array and not part.is_empty():
				fields.append(str(part[0]))
	elif not b.field.is_empty():
		fields.append(b.field)
	for f: String in fields:
		if (f.begins_with(target) if prefix_match else f == target):
			return true
	return false


func test_hero_figures_binding_contract() -> void:
	var sim := SimBridge.new()
	sim.world = {
		"tick": 1,
		"params": {"cruise_phi_min": 0.1, "cruise_phi_max": 5.0, "cruise_phi_default": 2.6466524123622457},
		"clock": {"tau": 0.0, "year": 0.0, "age": 30.0},
		"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest", "beta": 0.0, "one_minus_beta": 1.0, "gamma": 1.0, "flown": 0.0},
		"journey": {"state": "idle"},
	}
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	map.attach(sim)
	await process_frame

	var heroes: Array[DisplayBinding] = [map.hero_distance, map.hero_ship_time, map.hero_earth_time, map.hero_mass]
	check("Hero figures with no plan read exactly '-' and have empty DisplayBinding.audit(hero_stats_row)",
		heroes.all(func(h: DisplayBinding) -> bool: return h.text == "-")
		and DisplayBinding.audit(map.hero_stats_row).is_empty())
	check("Hero figures with no plan read no journey.plan.* field",
		heroes.all(func(h: DisplayBinding) -> bool: return not _binding_reads_field(h, "journey.plan.", true)))

	sim.world["journey"] = {
		"state": "planned",
		"plan": {
			"target": {"index": 0, "id": str(map.catalogue[0].id), "pos": {"x": float(map.catalogue[0].x), "y": float(map.catalogue[0].y), "z": float(map.catalogue[0].z)}},
			"distance": 4.37,
			"ship_years": 0.62,
			"earth_years": 4.4,
			"arrive_year": 4.4,
			"age_on_arrival": 30.62,
			"years_left": 69.38,
			"cruise_beta": 0.99,
			"cruise_one_minus_beta": 0.01,
			"cruise_gamma": 7.0888,
			"boost_minutes": 1.0,
			"energy": {"boost_j": 1.0e18, "brake_j": 1.0e18, "drag_j": 1.0e15, "total_j": 2.0e18, "total_kg": 123.4},
			"ism": {"load_w_m2": 1.0, "glow_w_m2": 1.0, "drag_n": 1.0, "hold_w": 1.0},
			"cmb_forward_k": 20.0,
			"profile": "standard",
		},
	}
	map.refresh()
	check("Hero figures with a plan show exact literal text and empty DisplayBinding.audit(hero_stats_row)",
		map.hero_distance.text == "4.37 ly"
		and map.hero_ship_time.text == "0.62 yr"
		and map.hero_earth_time.text == "4.4 yr"
		and map.hero_mass.text == "123.4 kg"
		and DisplayBinding.audit(map.hero_stats_row).is_empty())
	check("Hero figures with a plan each read their journey.plan.* field",
		_binding_reads_field(map.hero_distance, "journey.plan.distance")
		and _binding_reads_field(map.hero_ship_time, "journey.plan.ship_years")
		and _binding_reads_field(map.hero_earth_time, "journey.plan.earth_years")
		and _binding_reads_field(map.hero_mass, "journey.plan.energy.total_kg"))

	sim.world["journey"] = {"state": "idle", "plan": null}
	map.refresh()
	check("Hero figures after clearing plan return to '-', clean audit, and no journey.plan.* field",
		heroes.all(func(h: DisplayBinding) -> bool: return h.text == "-")
		and DisplayBinding.audit(map.hero_stats_row).is_empty()
		and heroes.all(func(h: DisplayBinding) -> bool: return not _binding_reads_field(h, "journey.plan.", true)))

	map.queue_free()
	await process_frame


func test_dock_bays_and_telescope_sky_survey() -> void:
	var demo: Node = await _new_demo()
	var c: ShipConsoles = demo.consoles
	var dock: StrategyDock = c.strategy_dock

	# 1. 4-Bay Console-Style Bottom Command Bar.
	check("Dock groups controls into 4 diegetic console bays",
		dock.bays.size() == 4
		and dock.bays.has("helm_sky") and dock.bays.has("town_crew")
		and dock.bays.has("comms_archive") and dock.bays.has("chrono"))
	check("Dock bay headers use uppercase HUDCaption titles",
		dock.bay_headers["helm_sky"].text == "HELM & SKY"
		and dock.bay_headers["town_crew"].text == "TOWN & CREW"
		and dock.bay_headers["comms_archive"].text == "COMMS & ARCHIVE"
		and dock.bay_headers["chrono"].text == "CHRONO"
		and dock.bay_headers["helm_sky"].theme_type_variation == "HUDCaption")
	var sep_count := 0
	for ch in dock.row.get_children():
		if ch is VSeparator:
			sep_count += 1
	check("Dock separates the 4 bays with 3 VSeparators and preserves all 11 icon buttons with glyphs & tooltips",
		sep_count == 3 and dock.buttons.size() == 11
		and dock.button("telescope").text == "" and dock.glyph("telescope") != null
		and dock.button("navigation").text == "" and dock.glyph("navigation") != null
		and dock.button("telescope").tooltip_text.contains("Sky Survey")
		and dock.button("telescope").tooltip_text.contains("[T]")
		and dock.button("navigation").tooltip_text.contains("Star Chart")
		and dock.button("navigation").tooltip_text.contains("[M]"))

	# 2. Triggering StrategyDock telescope cold-inits host with loading banner, opens sky_survey (NOT legacy Sun box).
	check("Demo starts without navigation_window before first telescope click", demo.journey_map == null)
	check("StrategyDock.trigger('telescope') opens ObservationPanel in sky_survey mode",
		dock.trigger("telescope")
		and demo.journey_map != null
		and demo.journey_map.observation_panel != null
		and demo.journey_map.observation_panel.visible
		and demo.journey_map.observation_panel.mode == "sky_survey"
		and (demo.telescope == null or not demo.telescope.visible))
	check("Cold navigation init recorded loading banner message and hid banner after init",
		demo.last_loading_message.contains("Initialising star chart") and not demo.is_loading_banner_visible())
	check("Dock_telescope highlights HUDSelected while Sky Survey is open (and Dock_navigation does not)",
		dock.button("telescope").theme_type_variation == "HUDSelected"
		and dock.button("navigation").theme_type_variation == "HUDButton")

	# 3. Sky Survey dwell triggers integrating activity banner cleanly.
	var obs: Control = demo.journey_map.observation_panel
	obs.dwell_deep_button.pressed.emit()
	check("30-day Deep Listen activates ObservationPanel integrating activity banner",
		obs.dwell_mode == "deep_30d" and obs.is_activity_visible() and obs.activity_label.text.contains("Integrating"))
	obs._process(0.6)
	check("ObservationPanel integrating activity banner clears cleanly after duration", not obs.is_activity_visible())

	# 4. Triggering telescope again closes ObservationPanel AND hides navigation_window opened solely as host.
	check("Second StrategyDock.trigger('telescope') closes ObservationPanel and host window cleanly",
		dock.trigger("telescope")
		and not obs.visible
		and not demo.navigation_window.visible
		and dock.button("telescope").theme_type_variation == "HUDButton")

	# 5. Clicking Examine on Star Chart transitions cleanly to GalaxyMap focused on the selected lead.
	dock.trigger("telescope")
	check("Sky Survey reopens cleanly for Examine on Star Chart handoff", obs.visible and obs.mode == "sky_survey")
	obs.select_sky_detection("CNS5:3627")
	obs.examine_chart_button.pressed.emit()
	await process_frame
	check("Examine on Star Chart closes ObservationPanel and focuses target on Star Chart",
		not obs.visible and demo.navigation_window.visible
		and str(demo.journey_map.observation_selection.get("id", "")) == "CNS5:3627")
	demo.close_navigation()

	# 6. Legacy toggle_telescope() stays preserved for helm close-up tests; StrategyDock hides legacy box if open.
	check("Legacy demo.toggle_telescope(true) remains callable directly", demo.toggle_telescope(true) and demo.telescope != null and demo.telescope.visible)
	dock.trigger("telescope")
	check("StrategyDock.trigger('telescope') hides legacy Sun box and opens Sky Survey instead",
		not demo.telescope.visible and demo.journey_map.observation_panel.visible and demo.journey_map.observation_panel.mode == "sky_survey")
	dock.trigger("telescope")

	demo.queue_free()
	await process_frame


func test_live_telescope_target_pan_zoom() -> void:
	var obs := ObsPanel.new()
	obs.size = Vector2(960, 560)
	root.add_child(obs)
	var idx := preload("res://ui/observation_index.gd").new()
	idx.load_files()
	var sinfo := preload("res://ui/star_info.gd").new()
	sinfo.load_files()
	var sample_world := {
		"system": {
			"bodies": [
				{"id": "sun", "name": "Sun", "kind": "star", "radius_km": 696340.0, "rel_km": {"x": 1.496e8, "y": 0.0, "z": 0.0}},
				{"id": "earth", "name": "Earth", "kind": "planet", "radius_km": 6371.0, "rel_km": {"x": 42000.0, "y": 0.0, "z": 0.0}},
				{"id": "jupiter", "name": "Jupiter", "kind": "planet", "radius_km": 69911.0, "rel_km": {"x": 7.5e8, "y": 1.0e8, "z": 0.0}},
				{"id": "saturn", "name": "Saturn", "kind": "planet", "radius_km": 58232.0, "rel_km": {"x": -1.4e9, "y": 2.0e8, "z": 0.0}},
			]
		}
	}
	obs.configure(idx, sinfo, sample_world, null)
	obs.open_reference({"kind": "body", "id": "sun"}, "live")
	await process_frame

	check("Live mode exposes live_controls bar with target picker, pan/zoom, and Sky Survey CTA",
		obs.mode == "live" and obs.live_controls.visible
		and obs.live_target_picker.item_count >= 5
		and obs.live_whole_button.visible and obs.live_close_button.visible
		and obs.live_to_survey_button.visible)

	# Switch live target to Jupiter and verify optical slew + pan + magnification + reset.
	check("Live target selector switches to Jupiter cleanly", obs.select_live_target("jupiter") and obs.live_target_id == "jupiter" and obs.reference.get("id") == "jupiter")
	obs.live_pan_left_button.pressed.emit()
	obs.live_pan_up_button.pressed.emit()
	check("Live pan offset buttons move live_pan smoothly", obs.live_pan.x > 0.0 and obs.live_pan.y > 0.0)
	obs.live_zoom_in_button.pressed.emit()
	check("Live magnification + button increases live_zoom", obs.live_zoom > 1.2)
	obs.live_close_button.pressed.emit()
	check("Close limb button engages level 2 magnification", obs.live_view.level == 2 and obs.live_zoom >= 2.0 and obs.live_close_button.theme_type_variation == "HUDSelected")
	obs.live_reset_button.pressed.emit()
	check("Reset view restores level 1, zoom 1.0, pan (0, 0)", obs.live_view.level == 1 and is_equal_approx(obs.live_zoom, 1.0) and obs.live_pan.is_equal_approx(Vector2.ZERO))

	# 1-click button switches from Live straight to Sky Survey.
	obs.live_to_survey_button.pressed.emit()
	check("Live -> Sky Survey 1-click button switches mode to sky_survey", obs.mode == "sky_survey" and not obs.live_controls.visible)

	obs.queue_free()
	await process_frame


func test_galaxy_map_reason_card_burn_profiles_and_chart_promotion() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	check("Finder fixture loads for ReasonCard / BurnProfile tests", raw is Dictionary and raw.has("finder"))
	var cands: Array = raw.finder.candidates

	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	check("SimBridge starts for GalaxyMap UX test", sim.start() and sim.new_game(424242, "free_nav", false, {"standoff_au": 1000.0, "stop_rule": 54.0}))
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	map.attach(sim)
	await process_frame

	# Start in read-only "chart" mode (like Title Screen Galaxy Map or open_chart()).
	map.set_mode("chart")
	check("Read-only chart mode (not guided) shows Enable Course Plotting (Helm) button and hides slider",
		map.mode == "chart" and map.chart_banner.visible and map.enable_helm_button.visible
		and not map.slider.visible and not map.burn_profile_row.visible)

	# Clicking Enable Course Plotting (Helm) promotes directly to helm mode with Burn Profile presets visible.
	map.enable_helm_button.pressed.emit()
	check("Enable Course Plotting button promotes chart -> helm and reveals Burn Profile presets above slider",
		map.mode == "helm" and not map.chart_banner.visible and not map.enable_helm_button.visible
		and map.slider.visible and map.burn_profile_row.visible and map.burn_profile_buttons.size() == 3)

	# Switch back to "chart" mode, inject finder candidates mapped to real stars (Alpha Cen A & Tau Ceti), and click a candidate.
	map.set_mode("chart")
	var mapped_cands: Array = []
	var acen_idx := map.index_of("CNS5:3627")
	var host_ids := ["CNS5:3627", str(map.catalogue[1].id), str(map.catalogue[2].id)]
	for k in mini(3, cands.size()):
		var dup: Dictionary = cands[k].duplicate(true)
		dup["host"] = host_ids[k]
		mapped_cands.append(dup)
	var live_ev: Dictionary = raw.finder.duplicate(true)
	live_ev["candidates"] = mapped_cands
	map.sim.world["evidence"] = live_ev
	map.refresh()

	# Pick candidate 1 (bio) while still in chart mode!
	map._on_finder_candidate_picked(1, mapped_cands[1])
	await process_frame
	check("Clicking Finder candidate opens ReasonCardSheet with 3 Burn Profile quick-buttons + Plot & Review Journey",
		map.reason_card_sheet.visible
		and map.reason_profile_buttons.size() == 3
		and map.reason_plot_button.visible and not map.reason_plot_button.disabled
		and map.reason_browse_button.visible)

	# Click Conserve Mass then Relativistic Push on the Reason Card and verify cruise_phi changes immediately.
	var phi_std: float = map.burn_profile_phi("standard_cruise")
	(map.reason_profile_buttons["conserve_mass"] as Button).pressed.emit()
	var phi_low: float = map.cruise_phi
	(map.reason_profile_buttons["relativistic_push"] as Button).pressed.emit()
	var phi_high: float = map.cruise_phi
	check("Reason Card Burn Profile buttons update cruise_phi monotonically (%.3f < %.3f < %.3f)" % [phi_low, phi_std, phi_high],
		phi_low < phi_std and phi_std < phi_high)
	(map.reason_profile_buttons["standard_cruise"] as Button).pressed.emit()

	# Click "Plot & Review Journey ->" directly from ReasonCardSheet while starting in chart mode!
	map.reason_plot_button.pressed.emit()
	await process_frame
	check("Plot & Review Journey promotes chart -> helm, flushes plan in 0 frames, closes sheet, and opens Commit Dialog ready to hold",
		map.mode == "helm"
		and not map.reason_card_sheet.visible
		and map.journey_state() == "planned"
		and map.dialog.visible
		and map.hold_button.visible and not map.hold_button.disabled)
	map.close_commit_dialog()

	# Verify computing indicator appears on star click (_pending non-empty) and clears once ticked!
	map.select(acen_idx)
	check("Star click activates GalaxyMap computing banner while plan is pending",
		not map._pending.is_empty() and map.computing_banner.visible)
	map.tick()
	check("GalaxyMap computing banner clears once sim tick completes the plan",
		map._pending.is_empty() and not map.computing_banner.visible and map.journey_state() == "planned")

	# Guided read-only mode still hides Enable Course Plotting and disables ReasonCard Plot button.
	map.guided_read_only = true
	map.set_mode("chart")
	check("guided_read_only keeps Enable Course Plotting hidden and Plot button disabled",
		not map.enable_helm_button.visible and map.reason_plot_button.disabled)

	sim.stop()
	map.queue_free()
	await process_frame


func test_biosignature_spotlight_priority_and_beacons() -> void:
	# 1. ObservationPanel sky_survey priority grouping & Biosignature Discovery Spotlight.
	var obs := ObsPanel.new()
	obs.size = Vector2(960, 560)
	root.add_child(obs)
	obs.set_sky_detections([
		{"star_id": "census-1", "label": "Gliese Census 1", "pos": [12.0, 2.0, -1.0], "distance_ly": 12.2, "channel": "Transit HZ", "kind": "hz", "snr": 4.2, "light_age_yr": 12.2, "min_dwell": "sweep_1hr", "ambiguity": "Temperate transit only."},
		{"star_id": "tech-1", "label": "Vela Beacon", "pos": [40.0, -10.0, 5.0], "distance_ly": 41.5, "channel": "Targeted beacon", "kind": "technosignature", "snr": 11.4, "light_age_yr": 41.5, "min_dwell": "sweep_1hr", "ambiguity": "Repeating pulse train."},
		{"star_id": "bio-1", "label": "Tau Ceti f", "pos": [-3.0, 10.0, 5.0], "distance_ly": 11.9, "channel": "O2 + CH4 disequilibrium", "kind": "biosignature", "snr": 9.8, "light_age_yr": 11.9, "min_dwell": "sweep_1hr", "sure": "hint", "ambiguity": "Abiotic O2 photochemical ambiguity on M-dwarf."},
	])
	obs.open_sky_survey()
	await process_frame
	var vis := obs.visible_sky_detections()
	check("ObservationPanel priority-sorts Bio and Techno strictly above Census detections",
		vis.size() == 3 and str(vis[0].star_id) == "bio-1" and str(vis[1].star_id) == "tech-1" and str(vis[2].star_id) == "census-1")
	check("ObservationPanel displays Biosignature Discovery Spotlight Banner with caution and 1-click Plot CTA",
		obs.discovery_spotlight.visible
		and obs.discovery_spotlight_label.text.contains("★ BIOSIGNATURE EVIDENCE DETECTED")
		and obs.discovery_spotlight_label.text.contains("Tau Ceti f")
		and obs.discovery_spotlight_button.text.contains("Focus & Plot Course"))
	var spotlight_emitted := []
	obs.open_map.connect(func(ref: Dictionary) -> void: spotlight_emitted.append(ref))
	obs.discovery_spotlight_button.pressed.emit()
	check("ObservationPanel spotlight Focus & Plot Course emits open_map for the bio discovery",
		spotlight_emitted.size() == 1 and str(spotlight_emitted[0].get("star_id", "")) == "bio-1")
	obs.queue_free()
	await process_frame

	# 2. FinderOverlay priority grouping + GalaxyMap Discovery Spotlight + 3D pulsing bio/techno beacons.
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	var cands: Array = raw.finder.candidates
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	await process_frame
	var mapped_cands: Array = []
	for k in mini(4, cands.size()):
		var dup: Dictionary = cands[k].duplicate(true)
		dup["host"] = str(map.catalogue[k].id)
		mapped_cands.append(dup)
	var live_ev: Dictionary = raw.finder.duplicate(true)
	live_ev["candidates"] = mapped_cands
	map._last_view = {
		"tick": 0,
		"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest"},
		"evidence": live_ev,
	}
	map.finder_overlay.refresh(map._last_view)
	map.finder_overlay.visible = true
	map._refresh_discovery_spotlight()
	check("GalaxyMap displays Biosignature Discovery Spotlight Banner when bio candidate has SNR >= 5",
		map.discovery_spotlight.visible
		and map.discovery_spotlight_label.text.contains("★ BIOSIGNATURE EVIDENCE DETECTED")
		and map.discovery_spotlight_button.visible)

	# Verify FinderOverlay UI list puts ★ LIFE & SIGNAL LEADS strictly above PLANET CANDIDATES.
	var list_children := map.finder_overlay._list_box.get_children()
	var major_hdr_idx := -1
	var census_hdr_idx := -1
	var first_btn_text := ""
	for i in list_children.size():
		var ch := list_children[i]
		if ch is Label and (ch as Label).text.contains("LIFE & SIGNAL LEADS"):
			major_hdr_idx = i
		elif ch is Label and (ch as Label).text.contains("PLANET CANDIDATES"):
			census_hdr_idx = i
		elif ch is Button and first_btn_text.is_empty():
			first_btn_text = (ch as Button).text
	check("FinderOverlay groups ★ LIFE & SIGNAL LEADS above PLANET CANDIDATES with high-contrast badges",
		major_hdr_idx >= 0 and census_hdr_idx > major_hdr_idx
		and (first_btn_text.contains("[★ BIO · POSSIBLE]") or first_btn_text.contains("[◈ TECH · POSSIBLE]")))

	# Verify 3D map beacons draw pulsing bio/techno callouts!
	map.dist = 160.0
	map.pitch = -0.7
	map._update_camera()
	map._overlay.size = Vector2(1280, 720)
	map._overlay.queue_redraw()
	await process_frame
	await process_frame
	var saw_bio_beacon := false
	var saw_tech_beacon := false
	for m: Dictionary in map.finder_overlay.drawn_marks:
		if str(m.get("beacon", "")) == "bio" and bool(m.get("pulsing", false)) and str(m.get("callout", "")).begins_with("★ BIO ·"):
			saw_bio_beacon = true
		if str(m.get("beacon", "")) == "techno" and bool(m.get("pulsing", false)) and str(m.get("callout", "")).begins_with("◈ SIGNAL ·"):
			saw_tech_beacon = true
	check("3D GalaxyMap renders unmistakable pulsing bio (★ BIO) & techno (◈ SIGNAL) beacon callouts",
		saw_bio_beacon and saw_tech_beacon)

	map.queue_free()
	await process_frame


func test_w14_visual_chart_and_survey_sweep() -> void:
	# 1. GalaxyMap: 4-Metric Visual Summary Grid + above-the-fold CTA + collapsed Physics & ISM Telemetry drawer + tooltip chips.
	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	check("W14: SimBridge starts for visual Star Chart sweep checks",
		sim.start() and sim.new_game(424242, "free_nav", false, {"standoff_au": 1000.0, "stop_rule": 54.0}))
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	map.attach(sim)
	await process_frame

	var box: VBoxContainer = map.inspector_panel.get_child(0) as VBoxContainer
	var hero_idx := map.hero_stats_row.get_index()
	var cta_row: Control = map.commit_button.get_parent() as Control
	var cta_idx := cta_row.get_index()
	var enable_idx := map.enable_helm_button.get_index()
	var toggle_idx := map.engineering_toggle.get_index()
	var drawer_idx := map.engineering_drawer.get_index()
	check("W14: Star Chart 4-metric visual grid, burn presets, and Launch/Enable CTA sit strictly ABOVE collapsible Physics & ISM Telemetry drawer",
		map.hero_stats_row.get_child_count() == 4
		and hero_idx < cta_idx
		and enable_idx < toggle_idx
		and cta_idx < toggle_idx
		and toggle_idx < drawer_idx
		and box.get_child(drawer_idx) == map.engineering_drawer)

	check("W14: Physics & ISM Telemetry drawer defaults to collapsed (visible == false) with rich tooltip",
		not map.engineering_drawer.visible
		and map.engineering_toggle.text == "Physics & ISM Telemetry ▸"
		and not map.engineering_toggle.tooltip_text.is_empty())

	map.engineering_toggle.pressed.emit()
	check("W14: Clicking Physics & ISM Telemetry toggle opens drawer and flips arrow",
		map.engineering_drawer.visible and map.engineering_toggle.text == "Physics & ISM Telemetry ▾")
	map.engineering_toggle.pressed.emit()
	check("W14: Clicking Physics & ISM Telemetry toggle again collapses drawer cleanly",
		not map.engineering_drawer.visible and map.engineering_toggle.text == "Physics & ISM Telemetry ▸")

	# With no plan, all four hero figures read "-", audit clean, and none reads journey.plan.*.
	var w14_heroes: Array[DisplayBinding] = [map.hero_distance, map.hero_ship_time, map.hero_earth_time, map.hero_mass]
	check("W14: With no plan, hero figures read '-', audit clean, and none reads journey.plan.*",
		w14_heroes.all(func(h: DisplayBinding) -> bool: return h.text == "-")
		and DisplayBinding.audit(map.hero_stats_row).is_empty()
		and w14_heroes.all(func(h: DisplayBinding) -> bool: return not _binding_reads_field(h, "journey.plan.", true)))

	# Select a star and verify all 4 hero metric DisplayBindings populate cleanly and audit stays spotless.
	var acen_idx := map.index_of("CNS5:3627")
	map.select(acen_idx)
	map.tick()
	check("W14: 4-Metric Visual Summary Grid populates Distance, Ship Time, Earth Time, and Mass Cost via DisplayBinding",
		map.hero_distance.text.ends_with(" ly")
		and map.hero_ship_time.text.ends_with(" yr")
		and map.hero_earth_time.text.ends_with(" yr")
		and map.hero_mass.text.ends_with(" kg")
		and _binding_reads_field(map.hero_distance, "journey.plan.distance")
		and _binding_reads_field(map.hero_ship_time, "journey.plan.ship_years")
		and _binding_reads_field(map.hero_earth_time, "journey.plan.earth_years")
		and _binding_reads_field(map.hero_mass, "journey.plan.energy.total_kg")
		and map.engineering_toggle.tooltip_text.contains("Total radiated"))
	var allowed_captions := ["Cruise 1 - beta", "  its 1 - beta", "Grains swept (>= 1 um)", "1 - beta"]
	var unexpected_audit := DisplayBinding.audit(map.inspector_panel).filter(func(l: Label) -> bool: return not (l.text in allowed_captions))
	check("W14: Star Inspector panel keeps 100% clean DisplayBinding.audit with 4-metric grid and footer chips",
		unexpected_audit.is_empty())

	check("W14: Compact Chart Controls [?] and LISM Gas Map [D] [i] chips expose full controls & astrophysical citations in tooltip_text",
		map.chart_controls_chip.visible
		and map.chart_controls_chip.text == "Chart Controls [?]"
		and map.chart_controls_chip.tooltip_text.contains("Drag chart")
		and map.chart_controls_chip.tooltip_text.contains("Launch Journey")
		and map.lism_gas_chip.visible
		and map.lism_gas_chip.text == "LISM Gas Map [D] [i]"
		and map.lism_gas_chip.tooltip_text.contains("Redfield & Linsky 2008")
		and map.lism_gas_chip.tooltip_text.contains("Slavin & Frisch 2008"))

	sim.stop()
	map.queue_free()
	await process_frame

	# 2. ObservationPanel (Sky Survey): visual signal badges, SNR ProgressBar meters, 1-line distance/age tags, and rich tooltip_text without prose walls.
	var obs := ObsPanel.new()
	obs.size = Vector2(1024, 620)
	root.add_child(obs)
	obs.set_sky_detections([
		{"star_id": "census-1", "label": "Gliese Census 1", "pos": [12.0, 2.0, -1.0], "distance_ly": 12.2, "channel": "Transit HZ", "kind": "hz", "snr": 4.2, "light_age_yr": 12.2, "min_dwell": "sweep_1hr", "ambiguity": "Temperate transit only; follow-up photometry needed."},
		{"star_id": "tech-1", "label": "Vela Beacon", "pos": [40.0, -10.0, 5.0], "distance_ly": 41.5, "channel": "Targeted beacon", "kind": "technosignature", "snr": 11.4, "light_age_yr": 41.5, "min_dwell": "sweep_1hr", "ambiguity": "Repeating geometric pulse train across narrowband channels."},
		{"star_id": "bio-1", "label": "Tau Ceti f", "pos": [-3.0, 10.0, 5.0], "distance_ly": 11.9, "channel": "O2 + CH4 disequilibrium", "kind": "biosignature", "snr": 9.8, "light_age_yr": 11.9, "min_dwell": "sweep_1hr", "sure": "hint", "ambiguity": "Abiotic O2 photochemical ambiguity on M-dwarf."},
	])
	obs.open_sky_survey()
	await process_frame

	check("W14: ObservationPanel hides verbose observatory prose wall behind Spec [i] tooltip chip",
		not obs.observatory_summary_label.visible
		and obs.observatory_info_chip.visible
		and obs.observatory_info_chip.text == "Spec [i]"
		and obs.observatory_info_chip.tooltip_text.contains("Euclid"))

	check("W14: Sky Survey renders compact visual cards with ★ BIO / ◈ TECH / ◌ TRANSIT badges, SNR ProgressBar meters, 1-line distance/age tags, and full ambiguity in tooltip_text",
		obs._detection_cards.size() == 3
		and obs._detection_buttons.size() == 3
		and (obs._detection_buttons[0] as Button).text.contains("★ BIO")
		and (obs._detection_buttons[1] as Button).text.contains("◈ TECH")
		and (obs._detection_buttons[2] as Button).text.contains("◌ TRANSIT")
		and not (obs._detection_buttons[0] as Button).text.contains("photochemical ambiguity")
		and (obs._detection_buttons[0] as Button).tooltip_text.contains("Abiotic O2 photochemical ambiguity")
		and (obs._detection_cards[0] as Control).find_child("SnrMeter", true, false) is ProgressBar
		and ((obs._detection_cards[0] as Control).find_child("SnrMeter", true, false) as ProgressBar).value > 9.0
		and (obs._detection_cards[0] as Control).find_child("DistanceAgeTag", true, false) is Label
		and ((obs._detection_cards[0] as Control).find_child("DistanceAgeTag", true, false) as Label).text.contains("11.9 ly"))

	check("W14: Sky Survey trace header keeps 1-line compact telemetry + SNR bar + Notes [i] hover tooltip without multi-paragraph prose walls",
		not obs._survey_detail_label.text.contains("photochemical ambiguity")
		and not obs._survey_detail_label.text.contains("\n")
		and obs._survey_detail_snr_bar.value > 9.0
		and obs._survey_notes_chip.visible
		and obs._survey_notes_chip.tooltip_text.contains("Abiotic O2 photochemical ambiguity"))

	# Switch to Gaia DR4 and verify ◉ DARK MASS visual card + meter + rich tooltip.
	obs.instrument_gaia_button.pressed.emit()
	await process_frame
	var dr4_btn: Button = obs._detection_buttons[0] as Button
	var dr4_card: Control = obs._detection_cards[0] as Control
	check("W14: Gaia DR4 cards expose ◉ DARK MASS badge, SNR ProgressBar meter, and full companion notes in tooltip_text",
		dr4_btn.text.contains("◉ DARK MASS")
		and dr4_btn.tooltip_text.contains("Zero optical or radio accretion excess")
		and dr4_card.find_child("SnrMeter", true, false) is ProgressBar)

	obs.queue_free()
	await process_frame


func test_w15_thin_disc_and_survey_to_plot_handoff() -> void:
	# 1. FarFieldMapLod.generate_thin_disc_sample(): deterministic, 330..3250 ly, thin-disc scale height, Gaia attenuation.
	var sample_a := FarFieldMapLod.generate_thin_disc_sample(4800, 104729)
	var sample_b := FarFieldMapLod.generate_thin_disc_sample(4800, 104729)
	check("W15: FarFieldMapLod.generate_thin_disc_sample() is deterministic and populates 4,800 thin-disc stars",
		sample_a.size() == 4800 * FarFieldMapLod.THIN_DISC_STRIDE and sample_a == sample_b)
	var min_r := INF
	var max_r := 0.0
	var sum_abs_z := 0.0
	for i in 4800:
		var base := i * FarFieldMapLod.THIN_DISC_STRIDE
		var x := sample_a[base]
		var y := sample_a[base + 1]
		var z := sample_a[base + 2]
		var r := sqrt(x * x + y * y)
		min_r = minf(min_r, r)
		max_r = maxf(max_r, r)
		sum_abs_z += absf(z)
	var mean_abs_z := sum_abs_z / 4800.0
	check("W15: Thin-disc stars span 326..3,250 ly with exponential scale height |z| ~ 180 ly (r=[%.1f..%.1f], mean|z|=%.1f)" % [min_r, max_r, mean_abs_z],
		min_r >= 326.0 and max_r <= 3260.0 and max_r > 2900.0 and mean_abs_z > 90.0 and mean_abs_z < 260.0)
	check("W15: Gaia core attenuation stays 1.0 locally (<=320 ly) and dims/thins smoothly at 1,500 ly",
		is_equal_approx(FarFieldMapLod.gaia_core_attenuation(100.0), 1.0)
		and FarFieldMapLod.gaia_core_attenuation(1500.0) < 0.35
		and FarFieldMapLod.gaia_far_stride(1500.0) >= 6)

	# 2. Live GalaxyMap: _thin_disc_points MultiMesh + Scale Zoom Pills + 3-Step Voyage Breadcrumb.
	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	check("W15: SimBridge starts for 3,000 ly thin-disc & 1-click Survey->Plot test",
		sim.start() and sim.new_game(424242, "free_nav", false, {"standoff_au": 1000.0, "stop_rule": 54.0}))
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	map.attach(sim)
	await process_frame

	check("W15: GalaxyMap._thin_disc_points populates >= 2,000 thin-disc stars beyond 326 ly",
		map._thin_disc_points != null
		and map._thin_disc_points.multimesh != null
		and map._thin_disc_points.multimesh.instance_count >= 2000
		and map.thin_disc_star_count >= 2000)

	# Verify Scale Zoom Pills & scale indicator tooltip.
	check("W15: GalaxyMap exposes Local 50 ly, Gaia 326 ly, Galactic 1,500 ly zoom pills + honest scale tooltip",
		map.zoom_local_50_button.name == "ZoomLocal50Button" and map.zoom_local_50_button.text == "Local 50 ly"
		and map.zoom_gaia_326_button.name == "ZoomGaia326Button" and map.zoom_gaia_326_button.text == "Gaia 326 ly"
		and map.zoom_disc_1500_button.name == "ZoomDisc1500Button" and map.zoom_disc_1500_button.text == "Galactic 1,500 ly"
		and map.scale_indicator_label.tooltip_text.contains("Measured Gaia 3D stars inside 326 ly")
		and map.scale_indicator_label.tooltip_text.contains("Milky Way thin-disc field beyond 326 ly"))

	map.zoom_disc_1500_button.pressed.emit()
	check("W15: Galactic 1,500 ly zoom pill moves camera to 1,500 ly and highlights HUDSelected",
		is_equal_approx(map.dist, 1500.0) and map.zoom_disc_1500_button.theme_type_variation == "HUDSelected")
	map.zoom_gaia_326_button.pressed.emit()
	check("W15: Gaia 326 ly zoom pill frames the 100 pc Gaia sphere and highlights HUDSelected",
		map.dist > 320.0 and map.dist < 500.0 and map.zoom_gaia_326_button.theme_type_variation == "HUDSelected")
	map.zoom_local_50_button.pressed.emit()
	check("W15: Local 50 ly zoom pill restores local view and highlights HUDSelected",
		is_equal_approx(map.dist, 50.0) and map.zoom_local_50_button.theme_type_variation == "HUDSelected")

	# Verify 3-Step Voyage Breadcrumb on both ObservationPanel and GalaxyMap inspector.
	var obs: Control = map.observation_panel
	check("W15: 3-Step Voyage Breadcrumb appears on both ObservationPanel and GalaxyMap inspector",
		map.breadcrumb_survey_button.text == "1. Survey Sky [T]"
		and map.breadcrumb_plot_button.text == "2. Plot & Launch [M]"
		and map.breadcrumb_orbit_button.text == "3. Orbit & Contact [O]"
		and obs.breadcrumb_survey_button.text == "1. Survey Sky [T]"
		and obs.breadcrumb_plot_button.text == "2. Plot & Launch [M]"
		and obs.breadcrumb_orbit_button.text == "3. Orbit & Contact [O]")

	# 3. Seamless 1-Click Survey -> Course-Plotting Handoff for a 1,318 ly syn1:* beacon from read-only chart mode!
	map.set_mode("chart")
	var helm_promoted_count := [0]
	map.enable_course_plotting_requested.connect(func() -> void: helm_promoted_count[0] += 1)
	check("W15: Starting in read-only chart mode shows chart_banner and hides slider",
		map.mode == "chart" and map.chart_banner.visible and not map.slider.visible)

	# Open Sky Survey, select Vela-Rim Beacon 29 (1,318.3 ly, syn1:*), and click Focus & Plot Course / Examine on 3D Star Chart!
	# The synthetic lead belongs to the handoff fixture. A live survey can be silent.
	obs.set_sky_detections(ObsPanel.DEFAULT_SKY_DETECTIONS)
	map.open_observation({}, "sky_survey")
	obs.select_sky_detection("syn1:29,-14,6:9a31f0c412")
	obs.examine_chart_button.pressed.emit()
	await process_frame

	check("W15: Clicking Examine / Focus & Plot Course on 1,318 ly syn1 beacon auto-unlocks Helm plotting, closes Sky Survey, and plans target",
		not obs.visible
		and map.mode == "helm"
		and not map.chart_banner.visible
		and helm_promoted_count[0] >= 1
		and map.journey_state() == "planned"
		and map.target_name() == "Vela-Rim Beacon 29"
		and map.hero_distance.text.contains("1318")
		and not map.commit_button.disabled)

	# Verify glowing deep-sky beacon marker renders on _overlay for Vela-Rim Beacon 29!
	map._overlay.size = Vector2(1280, 720)
	map._overlay.queue_redraw()
	await process_frame
	await process_frame
	var saw_vela_pin := false
	for b: Dictionary in map.drawn_sky_beacons:
		if str(b.get("star_id", "")) == "syn1:29,-14,6:9a31f0c412" and bool(b.get("selected", false)) and str(b.get("callout", "")).contains("Vela-Rim Beacon 29"):
			saw_vela_pin = true
	check("W15: 3D Star Chart draws prominent pulsing target reticle & label for Vela-Rim Beacon 29 (1,318 ly)",
		saw_vela_pin)

	# Verify Gaia DR4 dormant black hole lead (GAIA-DR4:BH21, ~650 ly) also hands off & plans cleanly from read-only chart mode!
	map.set_mode("chart")
	map.open_observation({}, "sky_survey")
	obs.set_observatory_instrument("gaia_dr4")
	obs.select_sky_detection("GAIA-DR4:BH21")
	obs.examine_chart_button.pressed.emit()
	await process_frame
	check("W15: Gaia DR4 dormant BH lead (GAIA-DR4:BH21) auto-unlocks Helm and plans cleanly",
		not obs.visible
		and map.mode == "helm"
		and map.journey_state() == "planned"
		and map.target_name() == "Gaia BH21"
		and not map.commit_button.disabled)

	# Verify DisplayBinding.audit(map.inspector_panel) stays 100% spotless with breadcrumb, zoom pills, scale indicator, and planned syn1/dr4 target!
	var allowed_captions := ["Cruise 1 - beta", "  its 1 - beta", "Grains swept (>= 1 um)", "1 - beta"]
	var unexpected_audit := DisplayBinding.audit(map.inspector_panel).filter(func(l: Label) -> bool: return not (l.text in allowed_captions))
	check("W15: DisplayBinding.audit(map.inspector_panel) remains 100% clean with breadcrumb, scale pills & far-field target",
		unexpected_audit.is_empty())

	sim.stop()
	map.queue_free()
	await process_frame
