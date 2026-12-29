extends SceneTree
## Wave 5 Track 1: Strategy-First Mouse & Hotkey Command Dock headless gate.
## Verifies:
##   (a) 0 ms instant open/switch/close across navigation (helm mode!), comms, crew,
##       archive, telescope, voyage via mouse button press AND keyboard shortcuts from
##       both Bridge and Commons (avatar_pos >10 m away from consoles);
##   (b) clicking a 3D console in strategy_mode opens its panel on the very same frame (0 ms)
##       while starting non-blocking ambient Captain glide in the background;
##   (c) StrategyDock fast-pace toggle (1x / 4x), pause/resume, and 1-click Bridge <-> Commons
##       deck switch; visibility & legacy reach preservation.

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


func new_demo(opts := {}) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	var o := {"stars": false, "background": false, "live_start": true, "sky_state": "rest", "from_menu": true, "settings_dir": "user://test_strategy_dock"}
	o.merge(opts, true)
	DirAccess.make_dir_recursive_absolute("user://test_strategy_dock")
	demo.setup_options = o
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)
	return demo


func key_ev(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


func far_bridge_pos(demo: Node, station: String) -> Vector3:
	var st_pos: Vector3 = demo.consoles.stations[station].use
	var best: Vector3 = demo.bridge_spawn()
	var best_d := best.distance_to(st_pos)
	for candidate: Vector3 in [Vector3(19.0, 82.0, 8.0), Vector3(-19.0, 82.0, 8.0), Vector3(18.0, 82.0, -10.0), Vector3(-18.0, 82.0, -10.0), Vector3(8.0, 82.0, 14.0), Vector3(-8.0, 82.0, 14.0)]:
		var w: Vector3 = demo.walk_bridge.closest_walkable(candidate, 4.0)
		if demo.walk_bridge.is_walkable(w):
			var d := w.distance_to(st_pos)
			if d > best_d:
				best = w
				best_d = d
	return best


func _run() -> void:
	await test_instant_dock_and_hotkeys()
	await test_3d_click_and_ambient_glide()
	await test_deck_pace_and_modes()
	print("strategy-dock: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_instant_dock_and_hotkeys() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	var dock: StrategyDock = c.strategy_dock
	check("StrategyDock installed on consoles.panel_layer with 11 ConsoleIcons.Glyph buttons",
		dock != null and dock.get_parent() == c.panel_layer and dock.visible
		and dock.glyphs.size() == 11 and dock.button("navigation").text == ""
		and dock.button("navigation").tooltip_text.contains("[M]"))
	check("strategy_mode defaults to true", c.strategy_mode)
	# Place captain far (>10 m) from Navigation station on Bridge.
	demo.avatar_pos = far_bridge_pos(demo, "navigation")
	var dist_nav: float = demo.avatar_pos.distance_to(c.stations.navigation.use)
	check("Bridge test starts >10 m from navigation (%.1f m)" % dist_nav, dist_nav > 10.0)
	# 1. Mouse button presses on StrategyDock: 0 ms open & swap across every screen.
	dock.button("navigation").pressed.emit()
	check("mouse Navigation opens full actionable helm in 0 ms (not read-only)", c.focused == "navigation" and c.interaction_origin == "strategy" and demo.navigation_window != null and demo.navigation_window.visible and demo.journey_map.mode == "helm" and demo.journey_map.commit_button.visible and demo.journey_map.slider.visible and c.panel.get_parent() == c.panel_layer)
	check("Navigation dock button highlights with HUDSelected", dock.button("navigation").theme_type_variation == "HUDSelected")
	check("strategy navigation authorizes ShipConsoles.use(select) from >10 m away", c.use("navigation", "select", "Gaia DR3 4472832130942575872"))
	# Instant 0 ms swap: Navigation -> Comms -> Crew -> Archive -> Voyage -> Esc close.
	dock.button("comms").pressed.emit()
	check("mouse Comms swaps from Navigation in 0 ms", c.focused == "comms" and c.interaction_origin == "strategy" and c.panel.visible and not demo.navigation_window.visible and dock.button("comms").theme_type_variation == "HUDSelected" and dock.button("navigation").theme_type_variation == "HUDButton")
	dock.button("crew").pressed.emit()
	check("mouse Crew swaps from Comms in 0 ms with CrewConsole", c.focused == "crew" and c.interaction_origin == "strategy" and c.panel.visible and c.crew_console != null and c.crew_console.get_parent() == c.panel_body and dock.button("crew").theme_type_variation == "HUDSelected")
	dock.button("archive").pressed.emit()
	check("mouse Archive swaps from Crew in 0 ms with Codex", c.focused == "archive" and c.interaction_origin == "strategy" and c.panel.visible and demo.codex != null and demo.codex.panel.visible and dock.button("archive").theme_type_variation == "HUDSelected")
	# Typing inside Archive LineEdit must never trigger dock hotkeys.
	c.ask_field.grab_focus()
	await process_frame
	check("typing in Archive LineEdit suppresses dock shortcuts", not dock.key(key_ev(KEY_C)) and not dock.key(key_ev(KEY_L)) and c.focused == "archive")
	c.ask_field.release_focus()
	dock.button("voyage").pressed.emit()
	check("mouse Voyage swaps from Archive in 0 ms (closes codex)", c.focused == "voyage" and c.interaction_origin == "strategy" and c.panel.visible and not demo.codex.panel.visible and dock.button("voyage").theme_type_variation == "HUDSelected")
	dock.button("telescope").pressed.emit()
	demo._process(0.05)
	check("mouse Telescope opens interactive Sky Survey ObservationPanel (not stuck Sun box) and persists across frames", not demo.at_helm_closeup() and demo.journey_map != null and demo.journey_map.observation_panel != null and demo.journey_map.observation_panel.visible and demo.journey_map.observation_panel.mode == "sky_survey" and (demo.telescope == null or not demo.telescope.visible) and dock.button("telescope").theme_type_variation == "HUDSelected")
	dock.button("telescope").pressed.emit() # open -> closed
	check("mouse Telescope toggles closed cleanly", not demo.journey_map.observation_panel.visible and dock.button("telescope").theme_type_variation == "HUDButton")
	demo._unhandled_input(key_ev(KEY_ESCAPE))
	check("Esc closes open strategy station in 0 ms", c.focused == "" and not c.panel.visible and c.interaction_origin == "station")
	# 2. Keyboard shortcuts on Bridge from >10 m away.
	demo._unhandled_input(key_ev(KEY_M))
	check("KEY_M opens full actionable helm in 0 ms on Bridge", c.focused == "navigation" and demo.navigation_window.visible and demo.journey_map.mode == "helm")
	demo.navigation_window.window_input.emit(key_ev(KEY_2))
	check("KEY_2 swaps directly from navigation window to Comms in 0 ms", c.focused == "comms" and not demo.navigation_window.visible and c.panel.visible)
	demo._unhandled_input(key_ev(KEY_C))
	check("KEY_C swaps to Crew in 0 ms", c.focused == "crew" and c.panel.visible)
	demo._unhandled_input(key_ev(KEY_Y))
	check("KEY_Y swaps to Archive in 0 ms", c.focused == "archive" and demo.codex.panel.visible)
	demo._unhandled_input(key_ev(KEY_U))
	check("KEY_U swaps to Voyage in 0 ms", c.focused == "voyage" and not demo.codex.panel.visible)
	demo._unhandled_input(key_ev(KEY_T))
	demo._process(0.05)
	check("KEY_T toggles Sky Survey Telescope from anywhere on Bridge", demo.journey_map != null and demo.journey_map.observation_panel != null and demo.journey_map.observation_panel.visible and demo.journey_map.observation_panel.mode == "sky_survey")
	demo.toggle_sky_survey_telescope()
	demo._unhandled_input(key_ev(KEY_U))
	check("KEY_U toggles Voyage closed", c.focused == "" and not c.panel.visible)
	# 3. Same 0 ms access from Commons (active_level == 1, >25 m below Bridge)!
	dock.button("deck").pressed.emit()
	check("Deck [L] switches Bridge -> Commons in 0 ms", demo.active_level == 1)
	demo._process(0.016)
	check("now on Commons (active_level == 1) with StrategyDock visible", demo.active_level == 1 and dock.visible and dock.button("deck").theme_type_variation == "HUDSelected")
	demo.avatar_pos = demo.walk_lower.closest_walkable(Vector3(24.0, 57.025, -4.0), 4.0)
	demo._unhandled_input(key_ev(KEY_M))
	check("Commons KEY_M opens full actionable helm in 0 ms", demo.active_level == 1 and c.focused == "navigation" and demo.navigation_window.visible and demo.journey_map.mode == "helm")
	demo.navigation_window.window_input.emit(key_ev(KEY_Y))
	check("Commons KEY_Y swaps to Archive in 0 ms", demo.active_level == 1 and c.focused == "archive" and demo.codex.panel.visible)
	demo._unhandled_input(key_ev(KEY_2))
	check("Commons KEY_2 swaps to Comms in 0 ms", demo.active_level == 1 and c.focused == "comms" and c.panel.visible)
	demo._unhandled_input(key_ev(KEY_C))
	check("Commons KEY_C swaps to Crew in 0 ms", demo.active_level == 1 and c.focused == "crew" and c.panel.visible)
	demo._unhandled_input(key_ev(KEY_U))
	check("Commons KEY_U swaps to Voyage in 0 ms", demo.active_level == 1 and c.focused == "voyage" and c.panel.visible)
	demo._unhandled_input(key_ev(KEY_T))
	demo._process(0.05)
	check("Commons KEY_T opens Sky Survey Telescope from Commons", demo.active_level == 1 and demo.journey_map != null and demo.journey_map.observation_panel != null and demo.journey_map.observation_panel.visible and demo.journey_map.observation_panel.mode == "sky_survey")
	demo.toggle_sky_survey_telescope()
	demo._unhandled_input(key_ev(KEY_ESCAPE))
	check("Commons Esc closes station cleanly", c.focused == "" and not c.panel.visible)
	# 4. Guided tour preserves read-only chart via Navigation [M] AND direct open_chart().
	check("start guided tour", demo.start_solar_departure())
	demo._unhandled_input(key_ev(KEY_M))
	check("guided tour KEY_M preserves read-only chart (never pauses tour)", demo.navigation_window.visible and demo.journey_map.mode == "chart" and demo.journey_map.guided_read_only and not demo.solar_tour.paused)
	demo.close_navigation()
	demo.open_chart()
	check("open_chart() remains directly callable", demo.navigation_window.visible and demo.journey_map.mode == "chart")
	demo.close_navigation()
	demo.queue_free()
	await process_frame
	# 5. Solo voyage Crew button opens cleanly with crisp status note.
	var solo: Node = await new_demo({"crew": ""})
	solo.consoles.strategy_dock.button("crew").pressed.emit()
	check("solo voyage Crew opens with crisp status note", solo.consoles.focused == "crew" and solo.consoles.panel.visible and solo.ship_hud.has_card("notice") and solo.caption.to_lower().contains("solo"))
	solo.queue_free()
	await process_frame


func test_3d_click_and_ambient_glide() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	# Wait physics frames so trimesh console colliders are active.
	await physics_frame
	await physics_frame
	# Pick a console (comms) and place captain far away on Bridge.
	var target_id := "comms"
	demo.avatar_pos = far_bridge_pos(demo, target_id)
	var start_pos: Vector3 = demo.avatar_pos
	var start_dist: float = start_pos.distance_to(c.stations[target_id].use)
	check("3D click test starts far from %s (%.1f m)" % [target_id, start_dist], start_dist > 5.0)
	# Aim camera directly at the comms console mesh so station_at(aim) hits it via raycast.
	var mesh_info: Dictionary = c._mesh(ShipConsoles.STATIONS[target_id].walk)
	var mesh_center: Vector3 = mesh_info.box.get_center()
	demo.director.override()
	demo.camera.global_transform = Transform3D(Basis.looking_at(mesh_center - (mesh_center + Vector3(0.0, 1.5, 3.0)), Vector3.UP), mesh_center + Vector3(0.0, 1.5, 3.0))
	var screen_px: Vector2 = demo.camera.unproject_position(mesh_center)
	var aim_pt: Vector2 = demo.get_viewport().get_stretch_transform().affine_inverse() * screen_px
	check("raycast hits 3D %s console mesh" % target_id, c.station_at(aim_pt) == target_id)
	# Click in strategy_mode: opens panel on the VERY SAME FRAME (0 ms) + starts ambient glide!
	var clicked: bool = c.click(aim_pt)
	check("strategy_mode click opens panel in 0 ms (no _open_on_arrival block)", clicked and c.focused == target_id and c.panel.visible and c.interaction_origin == "strategy" and c._open_on_arrival == "")
	check("strategy_mode click starts non-blocking ambient Captain glide", c.is_ambient_gliding() and c.walk_target == target_id)
	# Advance background glide and confirm Captain moves closer while open panel stays open!
	for i in 40:
		demo._process(0.05)
	var mid_dist: float = demo.avatar_pos.distance_to(c.stations[target_id].use)
	check("ambient glide moves Captain toward station without closing panel (%.1f m -> %.1f m)" % [start_dist, mid_dist], mid_dist < start_dist - 1.0 and c.focused == target_id and c.panel.visible)
	# Run until arrival and confirm panel STILL stays open!
	for i in ceili(44.0 / ShipConsoles.WALK_SPEED_MPS / 0.05): # 44 m of deck, whatever her pace
		if not c.is_ambient_gliding():
			break
		demo._process(0.05)
	check("ambient glide arrives cleanly and keeps strategy panel open", not c.is_ambient_gliding() and demo.avatar_pos.distance_to(c.stations[target_id].use) < 0.2 and c.focused == target_id and c.panel.visible)
	c.leave()
	# Legacy reach mode (strategy_mode = false): click walks instead of opening, use(open) refuses out of reach.
	c.strategy_mode = false
	demo.avatar_pos = start_pos
	demo._process(0.016)
	demo.camera.global_transform = Transform3D(Basis.looking_at(mesh_center - (mesh_center + Vector3(0.0, 1.5, 3.0)), Vector3.UP), mesh_center + Vector3(0.0, 1.5, 3.0))
	screen_px = demo.camera.unproject_position(mesh_center)
	aim_pt = demo.get_viewport().get_stretch_transform().affine_inverse() * screen_px
	check("legacy strategy_mode=false hides StrategyDock", not c.strategy_dock.visible)
	check("legacy strategy_mode=false click walks instead of instant open", c.click(aim_pt) and c.focused == "" and c.walk_target == target_id)
	c.cancel_walk()
	check("legacy use(open) out of reach still refuses", not c.use(target_id, "open") and c.focused == "")
	demo.queue_free()
	await process_frame


func test_deck_pace_and_modes() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	var dock: StrategyDock = c.strategy_dock
	# 1. Deck [L] round-trip Bridge -> Commons -> Bridge via hotkey & mouse.
	check("starts on Bridge (active_level == 0)", demo.active_level == 0)
	demo._unhandled_input(key_ev(KEY_L))
	check("KEY_L switches Bridge -> Commons in 0 ms", demo.active_level == 1 and demo.walk == demo.walk_lower and demo.lift.state == "lower_ready")
	dock.button("deck").pressed.emit()
	check("Deck button switches Commons -> Bridge in 0 ms", demo.active_level == 0 and demo.walk == demo.walk_bridge and demo.lift.state == "bridge_ready")
	# 2. Pace [P] pause/resume + Fast-Pace (1x / 4x) toggle and actual sim tick speedup.
	check("default strategy_pace_mult is 1.0", is_equal_approx(demo.strategy_pace_mult, 1.0) and dock.button("fast_pace").text == "1×")
	dock.button("pace").pressed.emit()
	check("Pace button pauses time and highlights HUDSelected", demo.is_time_paused() and dock.button("pace").theme_type_variation == "HUDSelected")
	dock.button("pace").pressed.emit()
	check("Pace button resumes time", not demo.is_time_paused() and dock.button("pace").theme_type_variation == "HUDButton")
	# Measure ticks over 0.25 s at 1x vs 4x.
	demo.journey_auto_tick = true
	demo._journey_accum = 0.0
	var tick0: int = int(demo.journey_sim.world.tick)
	for i in 5:
		demo._process(0.05)
	var ticks_1x: int = int(demo.journey_sim.world.tick) - tick0
	dock.button("fast_pace").pressed.emit()
	check("Fast-Pace button toggles to 4x with HUDSelected", is_equal_approx(demo.strategy_pace_mult, 4.0) and dock.button("fast_pace").text == "4×" and dock.button("fast_pace").theme_type_variation == "HUDSelected")
	demo._journey_accum = 0.0
	var tick1: int = int(demo.journey_sim.world.tick)
	for i in 5:
		demo._process(0.05)
	var ticks_4x: int = int(demo.journey_sim.world.tick) - tick1
	check("4x fast-pace drives ~4x sim ticks (%d vs %d)" % [ticks_4x, ticks_1x], ticks_1x >= 1 and ticks_4x >= ticks_1x * 3)
	dock.button("fast_pace").pressed.emit()
	check("Fast-Pace button toggles back to 1x", is_equal_approx(demo.strategy_pace_mult, 1.0) and dock.button("fast_pace").text == "1×")
	demo.journey_auto_tick = false
	# 3. Visibility gating: hidden during sky_only and benchmark.running, restored after.
	demo.toggle_sky_only()
	demo._process(0.016)
	check("StrategyDock hides during sky_only", not dock.visible)
	demo.toggle_sky_only()
	demo._process(0.016)
	check("StrategyDock reappears after sky_only", dock.visible)
	demo.benchmark.running = true
	demo._process(0.016)
	check("StrategyDock hides during benchmark.running", not dock.visible)
	demo.benchmark.running = false
	demo._process(0.016)
	check("StrategyDock reappears after benchmark.running", dock.visible)
	demo.queue_free()
	await process_frame
