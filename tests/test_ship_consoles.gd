extends SceneTree
## R1-SHIP-UI (D-56, D-57) U3-U5: the bridge consoles decide. make ship-console-test.
##   AC8   every station loads from ship.glb node names; each active one has a use point within
##         2.5 m and a non-empty WalkArea.path from the bridge spawn (lengths printed, 40 m
##         ceiling); the prompt shows in reach and facing only
##   AC6   NT3/NT4: hold and press-twice confirms; release restarts with no penalty; the intent
##         payload does not depend on the delay
##   AC9   each station's panel; helm commit = today's map commit; voyage = start_solar_departure();
##         Sgr A* approach / leave = bh_next_stop() / leave_black_hole(); the Archive opens the codex
##   AC10  the chart (M) has no slider, commit, cancel, Return to Sol, in-system list or Sgr A*
##         entry, does not pause the tour, sends no plan, and hands its selection to the helm
##   AC14a the Tab "Walk to" list is keyboard reachable and walks to each station; on the lower
##         deck the prompt says decisions need the bridge (lift)
## Time is the fake clock (_process(dt) / ShipConsoles.advance); no wall-clock reads (AC13).

const BlackHoleVisit := preload("res://demos/black_hole_visit.gd")
var failures := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await test_stations()
	await test_manifest_points()
	await test_confirm_and_helm()
	await test_chart()
	await test_voyage_archive_sgr()
	await test_archive_ask()
	await test_archive_wiring()
	await test_walk_to()
	await test_onboarding()
	print("ship-consoles: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func new_demo(opts := {}, legacy_controls := false) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	var o := {"stars": false, "background": false, "live_start": true, "sky_state": "rest"}
	o.merge(opts, true)
	demo.setup_options = o
	# This fixture owns the clock. A slow startup must not slip a live
	# heartbeat in between scene creation and the first scripted command.
	demo.journey_auto_tick = false
	root.add_child(demo)
	if legacy_controls: demo.consoles.strategy_mode = false
	await process_frame
	demo.auto = false
	demo.escape_exits = false
	return demo


func step(demo: Node, seconds: float, dt := 0.05) -> void:
	var t := 0.0
	while t < seconds - 1e-9:
		demo._process(dt)
		t += dt


func player_intents(sim: SimBridge) -> Array:
	return sim.sent_log.filter(func(e: Dictionary) -> bool: return e.source == "player").map(func(e: Dictionary) -> Array: return e.intents)


func test_stations() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	check("AC8 consoles built", c != null and c.stations.size() == ShipConsoles.STATIONS.size())
	for id: String in ShipConsoles.STATIONS:
		var st: Dictionary = c.stations[id]
		check("AC8 %s: every mesh found in ship.glb (%d)" % [id, st.meshes.size()], st.meshes.size() == ShipConsoles.STATIONS[id].meshes.size())
		var near := true
		for m: Dictionary in st.meshes:
			# Reach is the game's rule: the plan distance to the console's footprint (in_reach). R2-DECK-LAYOUT
			# authored operator points stand behind the console, ~2.5 m from its mesh origin.
			near = near and demo.walk_bridge.is_walkable(m.use) and ShipConsoles.footprint_distance(m.box, m.use) <= ShipConsoles.REACH_M
		check("AC8 %s: use points walkable within 2.5 m of the console" % id, near)
		if st.active:
			var length := c.path_length(id)
			print("path %s %.1f m" % [id, length])
			check("AC8 %s: a walkable path from the bridge spawn, %.1f m <= 40 m" % [id, length], length > 0.0 and length <= ShipConsoles.PATH_CEILING_M)
	check("AC8 the reserved console is dark and offline", ["reserved_3"].all(func(id: String) -> bool: return not c.stations[id].active and c.screen_text(id) == "offline"))
	check("crew-work W1: the first crew console is live (console_decision_1)", c.stations["crew"].active and c.screen_text("crew").begins_with("Crew console"))
	# The prompt: in reach and facing, not otherwise.
	c.go_to("navigation")
	demo._process(0.016)
	check("AC8 in reach and facing: the prompt names the station (%s)" % demo.ship_hud.prompt.text, demo.ship_hud.prompt.text == "Navigation station · E use")
	demo.captain_yaw += PI # R2-CAMERA: the captain's facing is separate from the camera
	demo._process(0.016)
	check("AC8 in reach, facing away: no station prompt (%s)" % demo.ship_hud.prompt.text, not demo.ship_hud.prompt.text.contains("Navigation station"))
	demo.avatar_pos = Vector3(8, 82, 4.0)
	demo._process(0.016)
	check("AC8 out of reach: no station prompt", not demo.ship_hud.prompt.text.contains("· E use"))
	c.go_to("voyage")
	demo._process(0.016)
	check("AC8 the Voyage console's prompt", demo.ship_hud.prompt.text == "Voyage console · E use")
	# E priority: the nearest interactable in reach and facing; the lift is one of them.
	demo.set_preset("reset")
	demo.avatar_pos = Vector3(8, 82, -4.8) # the lift's landing (R2-DECK-LAYOUT: no longer the spawn)
	demo._process(0.016)
	check("E priority: at the landing E names the lift", demo.ship_hud.prompt.text.begins_with("Lift · E") and c.e_target().kind == "lift")
	c.go_to("archive")
	step(demo, 1.0)
	demo.director.set_level(1) # remembered across the focus (D4)
	step(demo, 3.0)
	var start: Transform3D = demo.camera.global_transform
	check("E at the Archive terminal opens it (the director eases to the screen, panel)", c.press_e() and c.focused == "archive" and c.panel.visible and demo.camera_mode == "console" and demo.director.view_id == "console")
	step(demo, 0.3)
	check("the ease is under way at 0.3 s", c.dolly_active())
	step(demo, 3.0) # 0.6 s, longer for a large turn (<= 90 deg/s, AC7)
	check("the ease lands on the focus pose", not c.dolly_active() and demo.camera.global_transform.origin.distance_to(c.focus_pose(c.focus_mesh).origin) < 1e-3 and start.origin.distance_to(demo.camera.global_transform.origin) > 0.1)
	check("walking is suspended in console focus", demo.camera_mode == "console")
	# R2-CAMERA AC8: at a console the wheel, a scroll and a pinch belong to the panel.
	var at: Transform3D = demo.camera.global_transform
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(0, 2)
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 1.5
	for e: InputEvent in [wheel, pan, pinch]:
		demo._unhandled_input(e)
	var k3 := InputEventKey.new()
	k3.physical_keycode = KEY_3
	k3.pressed = true
	demo._unhandled_input(k3)
	step(demo, 0.2)
	check("AC8 wheel, scroll, pinch and level keys at a console never move the camera", demo.camera.global_transform.is_equal_approx(at) and demo.director.level == 1)
	check("Esc steps back", c.escape() and c.focused == "" and not c.panel.visible)
	step(demo, 3.0)
	check("AC8 back at the remembered level (Z1) and sector view", demo.camera_mode == "player" and demo.director.view_id == "z1" and demo.director.level == 1 and not c.dolly_active())
	demo.director.set_level(2)
	check("use() refuses a decision away from its console", not c.use("voyage", "begin") and demo.solar_tour == null and demo.ship_hud.has_card("refusal"))
	check("use() refuses to open a console out of reach", not c.use("navigation", "open") and c.focused == "")
	c.go_to("reserved_3")
	check("a reserved console refuses: offline", not c.use("reserved_3", "open") and c.focused == "")
	demo.queue_free()
	await process_frame


## R2-DECK-LAYOUT §D2 (AC4): the manifest drives the spawn and the operators' use points
## (spawn_captain, stations.<id>.use_m, ship metres); a manifest without them falls back to the R1
## spawn and to the closest-walkable rule (the pinned grounded-bridge-v2 deck, make ship-baseline).
func test_manifest_points() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	var m: Dictionary = demo.manifest
	var sc: Variant = m.get("spawn_captain")
	check("AC4 the manifest names the spawn (spawn_captain)", sc is Dictionary)
	if sc is Dictionary:
		var want := Vector3(float(sc.position_m[0]), 82.0, -float(sc.position_m[1]))
		check("AC4 the captain starts at the manifest's spawn %s (%s), and the spawn is walkable" % [want, demo.avatar_pos], demo.avatar_pos.distance_to(want) < 1e-3 and demo.walk_bridge.is_walkable(want) and demo.bridge_spawn().distance_to(want) < 1e-3)
	var authored := 0
	for id: String in m.get("stations", {}):
		var u: Array = m.stations[id].use_m
		var want := Vector3(float(u[0]), 82.0, -float(u[1]))
		var got: Vector3 = c.stations[id].use
		authored += 1
		var box: AABB = c._mesh(ShipConsoles.STATIONS[id].walk).box
		check("AC4 %s stands at its authored use point %s (%s, within 0.3 m), walkable and in reach (%.2f m)" % [id, want, got, ShipConsoles.footprint_distance(box, got)], Vector2(got.x, got.z).distance_to(Vector2(want.x, want.z)) <= 0.3 and demo.walk_bridge.is_walkable(got) and ShipConsoles.footprint_distance(box, got) <= ShipConsoles.REACH_M)
	check("AC4 the manifest authors navigation, voyage and crew use points (%d)" % authored, authored >= 3 and m.stations.has("navigation") and m.stations.has("voyage") and m.stations.has("crew"))
	demo.queue_free()
	await process_frame
	if not FileAccess.file_exists("res://build/ship-baseline/manifest.json"):
		check("AC4 fallback: the pinned baseline is fetched (make ship-baseline)", false)
		return
	demo = await new_demo({"asset_dir": "res://build/ship-baseline"})
	c = demo.consoles
	check("AC4 fallback: no spawn_captain -> the R1 spawn (8, 82, -4.8) (%s)" % demo.avatar_pos, demo.avatar_pos.distance_to(Vector3(8, 82, -4.8)) < 1e-3)
	var o: Vector3 = c._mesh("console_navigation_1").origin
	var rule: Vector3 = demo.walk_bridge.closest_walkable(Vector3(o.x, 82.0, o.z), ShipConsoles.REACH_M)
	check("AC4 fallback: no use_m -> the closest-walkable rule (navigation at %s, %.2f m from the rule's first point)" % [c.stations.navigation.use, c.stations.navigation.use.distance_to(rule)], c.stations.navigation.use.distance_to(rule) <= 0.95)
	demo.queue_free()
	await process_frame


func test_confirm_and_helm() -> void:
	# Today's map commit (the reference): the map's own dialog and hold, on a fresh session.
	var ref: Node = await new_demo()
	ref.journey_sim.record_sent = true
	ref.open_navigation()
	ref.journey_map.open_commit_dialog()
	ref.journey_map.hold_commit(GalaxyMap.HOLD_S)
	ref.journey_tick()
	var want: Array = player_intents(ref.journey_sim)
	check("reference: today's map commit sends a commit (%s)" % [want], want.size() >= 1 and want.back().any(func(i: Dictionary) -> bool: return i.k == "commit"))
	ref.queue_free()
	await process_frame
	# The helm, hold mode: release restarts with no penalty, 1.5 s commits.
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	demo.journey_sim.record_sent = true
	c.go_to("navigation")
	check("helm opens at the navigation station", c.use("navigation", "open") and demo.journey_map.mode == "helm" and demo.navigation_window.visible)
	check("helm has commit, cancel, slider, Return to Sol and the Sgr A* entry", demo.journey_map.commit_button.visible and demo.journey_map.cancel_button.visible and demo.journey_map.slider.visible and demo.journey_map.home_button.visible and demo.navigation_window.find_child("SgrAEntry", true, false).visible)
	check("the commit dialog opens on the plan", demo.journey_map.open_commit_dialog())
	demo.journey_map.hold_button.button_down.emit() # the button path, fake clock via the map's _process
	for i in 10:
		demo.journey_map._process(0.1)
	demo.journey_map.hold_button.button_up.emit()
	step(demo, 5.0, 0.5)
	check("NT3 hold released at 1.0 s: no commit, the hold restarts at 0", demo.journey_map.hold_s == 0.0 and demo.journey_map.dialog.visible and demo.journey_map.journey_state() == "planned" and player_intents(demo.journey_sim).is_empty())
	demo.journey_map.hold_commit(GalaxyMap.HOLD_S)
	demo.journey_tick()
	var got: Array = player_intents(demo.journey_sim)
	check("AC9 helm commit sends the same intent as today's map commit (%s)" % [got], got == want)
	check("committed: the ship is under way", demo.live_journey)
	# F5: a star plan made, then the host ticks on (the ship at rest moves with Earth), then
	# the commit: the map re-plans in the commit tick, so the sim never refuses it stale.
	var s: Node = await new_demo()
	s.consoles.go_to("navigation")
	s.consoles.use("navigation", "open")
	s.consoles.use("navigation", "select", "Gaia DR3 4472832130942575872")
	s.journey_tick()
	var plan_id: int = s.journey_sim.world.journey.plan_id
	var tick_before_reading := int(s.journey_sim.world.tick)
	s.journey_auto_tick = true
	step(s, 2.0) # the host ticks on while the captain reads the plan and holds
	# The fake clock advances much faster than the child. Require a real
	# reply before checking that the stale epoch can still be committed.
	check("the ship moved while the captain read the plot", s.journey_sim.drain() and int(s.journey_sim.world.tick) > tick_before_reading)
	check("a commit after 2 s of host ticks is not refused stale_plan (%s)" % s.journey_map.status_text(), s.consoles.use("navigation", "commit") and s.journey_tick() and s.live_journey and not s.journey_map.status_text().contains("stale"))
	check("the committed plan is the plotted star", str(GalaxyMap.field_value(s.journey_sim.world, "journey.plan.target.id")) == "Gaia DR3 4472832130942575872" and int(s.journey_sim.world.journey.plan_id) >= plan_id)
	s.queue_free()
	await process_frame
	demo.queue_free()
	await process_frame
	# NT4: the same plan commits the same way after 1 s or after 60 s at the helm.
	var payloads := []
	for wait_s in [1.0, 60.0]:
		var d: Node = await new_demo()
		d.journey_sim.record_sent = true
		d.consoles.go_to("navigation")
		d.consoles.use("navigation", "open")
		d.consoles.use("navigation", "select", "CNS5:3627")
		d.journey_tick()
		step(d, wait_s, 1.0)
		check("NT4 commit after %.0f s via use()" % wait_s, d.consoles.use("navigation", "commit") and d.journey_tick() and d.live_journey)
		payloads.append(player_intents(d.journey_sim))
		d.queue_free()
		await process_frame
	check("NT4 the plan and commit payloads do not depend on the delay", payloads[0] == payloads[1] and payloads[0].size() >= 2)
	# Press-twice (the accessibility setting): any interval, even zero frames; Esc backs out.
	var t: Node = await new_demo({"confirm_mode": "twice"})
	t.journey_sim.record_sent = true
	t.consoles.go_to("navigation")
	t.consoles.use("navigation", "open")
	check("press-twice mode reaches the map", t.journey_map.confirm_twice)
	t.journey_map.open_commit_dialog()
	t.journey_map.confirm_press()
	check("NT3 first press arms: relabelled Confirm, nothing sent", t.journey_map.armed and t.journey_map.hold_button.text.begins_with("Confirm") and player_intents(t.journey_sim).is_empty())
	t.consoles.escape()
	check("Esc backs out of an armed confirm only", not t.journey_map.armed and t.consoles.focused == "navigation")
	t.journey_map.open_commit_dialog()
	t.journey_map.confirm_press()
	t.journey_map.confirm_press()
	t.journey_tick()
	check("NT3 two presses zero frames apart commit", t.live_journey and player_intents(t.journey_sim).back()[0].k == "commit")
	t.queue_free()
	await process_frame


func test_chart() -> void:
	var demo: Node = await new_demo()
	demo.journey_sim.record_sent = true
	var e := InputEventKey.new()
	e.physical_keycode = KEY_M
	e.pressed = true
	demo._unhandled_input(e)
	var map: GalaxyMap = demo.journey_map
	check("strategy M opens the helm without confirming a course", demo.consoles.strategy_mode and map.mode == "helm" and demo.navigation_window.visible and player_intents(demo.journey_sim).is_empty())
	demo.consoles.leave()
	step(demo, 0.7)
	# The read-only M shortcut remains available in walk mode. The normal
	# strategy dock deliberately opens the actionable helm (Wave 5).
	demo.consoles.strategy_mode = false
	demo._unhandled_input(e)
	check("AC10 M opens the chart", map != null and map.mode == "chart" and demo.navigation_window.visible)
	check("AC10 chart: no slider, commit, cancel, Return to Sol, in-system list", not map.slider.visible and not map.commit_button.visible and not map.cancel_button.visible and not map.home_button.visible and not map.system_box.visible)
	check("AC10 chart: no Sgr A* entry", not demo.navigation_window.find_child("SgrAEntry", true, false).visible)
	check("AC10 chart: a banner sends plotting to the navigation station", map.chart_banner.visible and map.chart_banner.text.contains("navigation station"))
	var i := map.index_of("Gaia DR3 4472832130942575872")
	check("AC10 chart: a star selects", map.select(i) and map.selected_index == i)
	demo.journey_tick()
	check("AC10 chart: selecting sends no plan", player_intents(demo.journey_sim).is_empty() and not map.open_commit_dialog())
	demo.close_navigation()
	demo.consoles.go_to("navigation")
	demo.consoles.use("navigation", "open")
	demo.journey_tick()
	check("AC10 the chart's selection carries to the helm and plans there", map.mode == "helm" and map.selected_index == i and str(GalaxyMap.field_value(demo.journey_sim.world, "journey.plan.target.id")) == "Gaia DR3 4472832130942575872")
	demo.consoles.leave()
	step(demo, 0.7)
	check("stepping back closes the helm; the map rests in chart mode (plans nothing)", not demo.navigation_window.visible and map.mode == "chart")
	# The guided voyage: M browses without pausing it.
	demo.consoles.strategy_mode = true
	demo.consoles.go_to("voyage")
	demo.consoles.use("voyage", "open")
	demo.consoles.use("voyage", "begin")
	demo.consoles.leave()
	step(demo, 0.7)
	demo._unhandled_input(e)
	check("AC10 M during the guided voyage: the chart opens and the voyage is not paused", demo.navigation_window.visible and demo.journey_map.mode == "chart" and not demo.solar_tour.paused)
	demo.close_navigation()
	demo.queue_free()
	await process_frame


func test_voyage_archive_sgr() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	c.go_to("voyage")
	check("AC9 the Voyage console's panel shows the itinerary and Begin", c.use("voyage", "open") and c.panel_body.find_child("Confirm_begin", true, false) != null and _panel_text(c).contains("Aldebaran"))
	check("crew-work W1: the Voyage console has a crew summary line, not the Crew page", c.panel_body.find_child("CrewConsole", true, false) == null and (c.panel_body.find_child("CrewSummary", true, false) != null or demo.journey_sim.crew.is_empty()))
	c.go_to("crew")
	check("crew-work W1: the Crew console opens the crew and their work", c.use("crew", "open") and c.focused == "crew" and (c.panel_body.find_child("CrewConsole", true, false) != null or demo.journey_sim.crew.is_empty()))
	c.go_to("voyage")
	c.use("voyage", "open")
	var b: Button = c.panel_body.find_child("Confirm_begin", true, false)
	b.button_down.emit()
	step(demo, 1.0)
	b.button_up.emit()
	step(demo, 3.0)
	check("NT3 Begin held 1.0 s then released: nothing starts", demo.solar_tour == null)
	b = c.panel_body.find_child("Confirm_begin", true, false)
	b.button_down.emit()
	step(demo, 1.6)
	check("AC9 Begin held 1.5 s = start_solar_departure(): the guided voyage runs", demo.solar_tour != null and demo.journey_map.guided_read_only)
	c.leave()
	step(demo, 0.7)
	# The bot may switch stations: the old panel closes.
	c.go_to("archive")
	c.use("archive", "open")
	c.go_to("voyage")
	check("use(open) on another station closes the first panel", c.use("voyage", "open") and c.focused == "voyage" and not demo.codex.panel.visible)
	c.leave()
	step(demo, 0.7)
	# The Archive terminal.
	c.go_to("archive")
	check("AC9 the Archive terminal opens the codex", c.use("archive", "open") and demo.codex != null and demo.codex.panel.visible)
	c.leave()
	step(demo, 0.7)
	check("stepping back closes the codex", not demo.codex.panel.visible)
	# D-66 H2: news from home and the legacy log at the Archive terminal.
	c.go_to("archive")
	c.use("archive", "open")
	var read_news: Button = c.panel_body.find_child("ReadNews", true, false)
	check("H2 the terminal offers Read news from home and the Voyage log", read_news != null and c.panel_body.find_child("VoyageLog", true, false) != null)
	check("H2 with no news yet, Read news is disabled and refused", read_news != null and read_news.disabled and not c.use("archive", "news"))
	var saved_world = demo.sky_world
	var w: Dictionary = (demo.sky_world as Dictionary).duplicate(true)
	w["journey"] = {"state": "arrived"}
	w["consequence"] = {"news": {"star_id": "Sol", "body_source": "template", "slots": {}}, "legacy": {"count": 0, "appended": []}}
	demo.sky_world = w
	check("H2 with news, Read news opens the news panel over the terminal", c.use("archive", "news") and c.news_panel.visible and not c.legacy_screen.visible)
	check("H2 the Voyage log shows when home, with the closing line", c.use("archive", "log") and c.legacy_screen.visible and not c.news_panel.visible and c.legacy_screen.closing.visible)
	check("D-68 no console starts over: no Begin again on the terminal, the log or the action list", c.panel_body.find_child("*Begin*", true, false) == null and c.legacy_screen.find_child("*Begin*", true, false) == null and not c.ACTIONS["archive"].has("begin_again") and not c.use("archive", "begin_again"))
	c.leave()
	step(demo, 0.7)
	check("H2 stepping back closes the news and legacy panels", not c.news_panel.visible and not c.legacy_screen.visible)
	w["journey"] = {"state": "committed"}
	demo.sky_world = w
	c.go_to("archive")
	c.use("archive", "open")
	check("D-68 away from home the Voyage log opens without the closing line", c.use("archive", "log") and c.legacy_screen.visible and not c.legacy_screen.closing.visible)
	var top: float = c.panel_rect().position.y + c.READING_TOP
	check("the log sits where the other reading panels do, below the terminal's rows (not re-centred): %s vs %s" % [c.legacy_screen.position, c.answer_panel.position], is_equal_approx(c.legacy_screen.position.y, top) and c.legacy_screen.position == c.answer_panel.position)
	check("the log ends inside the terminal panel (%s vs %s)" % [c.legacy_screen.get_rect().end.y, c.panel.get_rect().end.y], c.legacy_screen.get_rect().end.y <= c.panel.get_rect().end.y + 0.5)
	check("the codex starts below the reading row, so Ask and the buttons stay uncovered", demo.codex.panel.position.y >= top - 0.5)
	check("Codex returns from the log to the entries", c.panel_body.find_child("ArchiveCodex", true, false) != null and c.use("archive", "codex") and not c.legacy_screen.visible and not c.news_panel.visible and not c.answer_panel.visible and demo.codex.panel.visible)
	c.leave()
	step(demo, 0.7)
	demo.sky_world = saved_world
	demo.queue_free()
	await process_frame
	# D-66 H1: setup_options["record"] tees the session's NDJSON to the file.
	var rec := OS.get_user_data_dir().path_join("test_ship_consoles_record.ndjson")
	DirAccess.remove_absolute(rec)
	var rd: Node = await new_demo({"record": rec})
	step(rd, 0.5)
	check("H1 the record option reaches the journey sim", rd.journey_sim != null and rd.journey_sim.record_path == rec)
	rd.queue_free()
	await process_frame
	await process_frame
	check("H1 the recording holds the session's NDJSON", FileAccess.file_exists(rec) and FileAccess.get_file_as_string(rec).strip_edges().begins_with("{"))
	DirAccess.remove_absolute(rec)
	# Sgr A*: the helm's entry, the stop ladder, approach and leave.
	var d: Node = await new_demo()
	c = d.consoles
	c.go_to("navigation")
	c.use("navigation", "open")
	check("AC9 helm: the Sgr A* entry starts the visit", c.use("navigation", "sgr_a") and d.black_hole != null)
	check("the helm shows the stop ladder with Approach and Leave", c.panel_body.find_child("Confirm_approach", true, false) != null and c.panel_body.find_child("Confirm_leave", true, false) != null and (d.navigation_window == null or not d.navigation_window.visible))
	var sim: SimBridge = d.black_hole.sim
	sim.record_sent = true
	check("AC9 Approach = bh_next_stop(): the first scripted stop's intents", c.use("navigation", "approach") and d.black_hole.stops_taken == 1 and player_intents(sim) == [BlackHoleVisit.STOPS[0].intents])
	d.bh_finish_approach()
	c.set_confirm_mode("twice")
	var leave: Button = c.panel_body.find_child("Confirm_leave", true, false)
	leave.button_down.emit()
	check("press-twice: Leave relabels to Confirm", d.black_hole != null and leave.text.begins_with("Confirm"))
	step(d, 600.0, 5.0)
	check("NT2 an armed confirm survives 600 s of fake time unchanged", d.black_hole != null and c.confirm_armed() and c.focused == "navigation")
	check("Esc backs out of an armed console confirm, keeping the station", c.escape() and not c.confirm_armed() and c.focused == "navigation" and d.black_hole != null)
	leave = c.panel_body.find_child("Confirm_leave", true, false)
	leave.button_down.emit()
	leave.button_down.emit()
	check("AC9 Leave = leave_black_hole(): back at Sol, GR off", d.black_hole == null and not d.sky.gr_lens.active)
	d.queue_free()
	await process_frame


func _panel_text(c: ShipConsoles) -> String:
	return "\n".join(c.panel_body.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


## R1-ARCHIVE-VOICE: Ask the Archive at the terminal. Offline (no live AI): the in-world line,
## nothing queued. With the stub service on the ship's own sim: one ai_open{archive} carrying the
## question, the sensors and the canon (at most 8 context fields), and the stub's answer shown.
func test_archive_ask() -> void:
	var demo: Node = await new_demo()
	var c = demo.consoles
	c.go_to("archive")
	c.use("archive", "open")
	check("AV the terminal offers a question field and Ask", c.ask_field != null and c.panel_body.find_child("AskArchive", true, false) != null)
	c.ask_field.text = "   "
	check("AV an empty question is refused", not c.use("archive", "ask") and c.archive_ask.asked == 0)
	c.ask_field.text = "Are you real?"
	check("AV offline: the Archive answers in-world and nothing is asked of the sim", c.use("archive", "ask") and c.archive_ask.state == "offline" and c.answer_panel.visible and c.answer_text.text == ArchiveAsk.OFFLINE and c.answer_question.text == "You asked: Are you real?")
	var f := ArchiveAsk.open_fields("Are you real?", {"hud": {"where": "Earth orbit", "speed": "at rest"}, "clock": {"tau": 0.5, "year": 0.6}, "journey": {"state": "idle"}}, "")
	var ctx: Dictionary = f["context"]
	check("AV the request carries the question, the sensors and the canon, at most 8 fields (%s)" % str(ctx.keys()), ctx.size() <= 8 and ctx["question"] == "Are you real?" and ctx["location"] == "Earth orbit" and ctx["speed"] == "at rest" and ctx.has("clocks") and ctx["journey"] == "idle" and ctx["canon"] == ArchiveAsk.CANON and f["emotions"] == ArchiveAsk.EMOTIONS)
	check("AV emotion markers are not shown", ArchiveAsk.unmarked("{curious} The hull is quiet. {sad} I miss the sun.") == "The hull is quiet. I miss the sun.")
	# The stub service on the ship's own sim (the relay the title-screen game would make, in stub mode).
	var lib := OS.get_user_data_dir().path_join("test_archive_ask_lib")
	DirAccess.make_dir_recursive_absolute(lib)
	var bridge := AiBridge.new(); bridge.cache_dir = lib
	var cache := AiCache.new(); cache.core_dir = lib.path_join("no_core"); cache.library_dir = lib
	var relay := AiRelay.new(bridge, cache)
	var session := AiSession.new({}, OS.get_user_data_dir().path_join("test_archive_ask_settings"))
	demo.add_child(session)
	session.relay = relay
	demo.ai_session = session
	var attached: bool = relay.attach(demo.journey_sim)
	c.ask_field.text = "What is the bubble?"
	var asked: bool = c.use("archive", "ask")
	check("AV live: asking queues one ai_open for the Archive", attached and asked and c.archive_ask.state == "waiting" and relay.queued() == 1 and c.answer_text.text == ArchiveAsk.THINKING)
	check("AV a second question waits for the first answer", not c.use("archive", "ask") and relay.queued() == 1 and c.ask_button.disabled)
	var opened: Dictionary = relay._queue[0] if relay.queued() == 1 else {}
	check("AV the ai_open is text, purpose archive, entity archive, with the question", opened.get("kind") == "text" and opened.get("purpose") == "archive" and opened.get("entity_id") == "archive" and opened.get("context", {}).get("question") == "What is the bubble?")
	for i in 6:
		demo.journey_tick()
		ConversationSession.idle(bridge, 30000)
		if c.archive_ask.state != "waiting":
			break
	check("AV the stub's answer reaches the terminal (%s: %s)" % [c.archive_ask.state, c.archive_ask.answer], c.archive_ask.state == "answered" and c.archive_ask.answer.begins_with("Stub archive entry") and c.answer_text.text == c.archive_ask.answer and not c.archive_ask.req.is_empty())
	c.leave()
	step(demo, 0.7)
	check("AV stepping back closes the answer", not c.answer_panel.visible)
	c.go_to("archive")
	c.use("archive", "open")
	await process_frame
	check("AV back at the terminal, the last answer is shown again", c.answer_panel.visible and c.answer_text.text == c.archive_ask.answer and c.archive_ask.state == "answered")
	c.leave()
	step(demo, 0.7)
	# The ways an open question ends without an answer: all leave the in-world damaged line.
	var a := ArchiveAsk.new()
	a.state = "waiting"; a.asked_at_ms = 0
	check("AV a question unanswered after the timeout is damaged", a.check_timeout(ArchiveAsk.TIMEOUT_MS + 1) and a.state == "damaged" and a.answer == ArchiveAsk.DAMAGED)
	a = ArchiveAsk.new(); a.state = "waiting"
	a.on_events([], [{"i": 2, "reason": "ai_max_open"}], [{"k": "ai_open", "purpose": "archive"}], 2)
	check("AV the sim refusing the Archive's ai_open is damaged at once", a.state == "damaged")
	a = ArchiveAsk.new(); a.state = "waiting"
	a.on_events([], [{"i": 0, "reason": "x"}], [{"k": "ai_open", "purpose": "archive"}], 2)
	check("AV another intent's refusal leaves the question waiting", a.state == "waiting")
	a.on_events([{"k": "ai_request", "req": "7", "purpose": "archive"}])
	a.on_events([{"k": "ai_fallback", "req": "7", "reason": "bad_output"}])
	check("AV a fallback (the reply filter, a numeral, an error) is the damaged line", a.state == "damaged" and a.answer == ArchiveAsk.DAMAGED)
	a = ArchiveAsk.new(); a.state = "waiting"; a.abandon()
	check("AV a question whose session closed is damaged, not left waiting", a.state == "damaged")
	bridge.stop() if bridge.has_method("stop") else null
	demo.queue_free()
	await process_frame


## R1-ARCHIVE-VOICE: the wiring a title-screen game gets (setup_options ai / from_menu): an
## AiSession on the journey session, its relay attached to the ship's sim, and sensors from the
## sim's real world.
func test_archive_wiring() -> void:
	var demo: Node = await new_demo({"ai": true, "settings_dir": OS.get_user_data_dir().path_join("test_archive_wiring")})
	var s: AiSession = demo.ai_session
	check("AV a title-screen game has an AI session on its journey", s != null and demo.journey_sim != null and demo.journey_sim.ai_relay == s.relay)
	check("AV the relay is attached and enabled (the sim speaks AI protocol)", s != null and s.relay.enabled)
	check("AV with AI not ticked the relay is off: nothing would be asked", s != null and s.relay.mode == "off")
	var f := ArchiveAsk.open_fields("Where are we?", demo.sky_world, demo.stop_name())
	var ctx: Dictionary = f["context"]
	check("AV the sensors come from the sim's own world (%s)" % str(ctx), ctx.get("location", "") != "" and ctx.has("clocks") and ctx.has("journey") and ctx.size() <= 8)
	step(demo, 1.0)
	var logged := int(GalaxyMap.field_value(demo.journey_sim.world, "consequence.legacy.count"))
	check("D-68 the Voyage log follows the session from its first step (%d entries, %d listed)" % [logged, demo.consoles.legacy_screen.entries.size()], logged > 0 and demo.consoles.legacy_screen.entries.size() == logged)
	var cast: Dictionary = AiRelay.load_cast("res://data/ai/cast").get("archive", {})
	var bounds: Array = cast.get("bounds", [])
	check("AV sandboxed: the Archive's cast carries its persona and the bounds of its knowledge, and no secrets (%d bounds)" % bounds.size(), cast.has("persona") and bounds.size() >= 2 and not cast.has("secrets")) # its wording is guarded by make in-world-voice-check (SANDBOX_RE)
	var plain: Node = await new_demo()
	check("AV captures, goldens and tests without the option get no AI session", plain.ai_session == null and plain.journey_sim.ai_relay == null)
	plain.queue_free()
	demo.queue_free()
	await process_frame


func test_walk_to() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	var hud: ShipHud = demo.ship_hud
	demo.toggle_controls()
	check("AC14a Tab shows the Walk to list, including the command chair", hud.tab_panel.visible and hud.walk_box.visible and hud.walk_buttons.size() == 5 and hud.walk_buttons.has("comms") and hud.walk_buttons.has("chair"))
	var first: Button = hud.walk_buttons["navigation"]
	first.grab_focus()
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	root.push_input(down)
	await process_frame
	check("AC14a arrows move the focus along the list", hud.walk_buttons["voyage"].has_focus())
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	root.push_input(accept)
	accept = accept.duplicate()
	accept.pressed = false
	root.push_input(accept)
	await process_frame
	check("AC14a Enter walks to the Voyage console", c.walk_target == "voyage" and not c.walking.is_empty())
	var walked := 0.0
	var from: Vector3 = demo.avatar_pos
	for i in 400:
		if c.walk_target.is_empty():
			break
		demo._process(0.05)
		walked += 0.05
	check("AC14a the captain arrives at its use point at the shared walk pace (%.1f s)" % walked, demo.avatar_pos.distance_to(c.stations.voyage.use) < 0.05 and walked >= from.distance_to(c.stations.voyage.use) / ShipConsoles.WALK_SPEED_MPS - 0.1)
	check("AC14a and faces it: the prompt says E use", hud.prompt.text == "Voyage console · E use")
	for id in ["navigation", "archive", "comms"]:
		c.walk_to(id)
		for i in 400:
			if c.walk_target.is_empty():
				break
			demo._process(0.05)
		check("AC14a Walk to %s arrives in reach" % id, c.e_target().get("id", "") == id)
	c.walk_to("voyage")
	demo._process(0.05)
	c.cancel_walk() # WASD takes over (the demo cancels on any WASD input)
	check("WASD cancels an auto-walk", c.walk_target.is_empty() and c.walking.is_empty())
	# The lower deck: decisions need the lift.
	demo.set_preset("reset")
	demo.avatar_pos = Vector3(8, 82, -4.8) # the lift's landing (R2-DECK-LAYOUT: no longer the spawn)
	demo.lift.board()
	demo.lift.advance(0.81); demo.lift.advance(11.01); demo.lift.advance(0.81)
	demo._process(0.016)
	check("AC14a lower deck: the prompt names the lift", demo.active_level == 1 and hud.prompt.text.contains("Lift · E to the bridge"))
	demo.avatar_pos += Vector3(4, 0, 0)
	demo._process(0.016)
	check("VFU Commons idle prompt stays quiet; Tab retains the bridge return route", hud.prompt.text.is_empty() and hud.route_guide.text.to_lower().contains("lift"))
	check("Walk to from the lower deck heads for the lift", c.walk_to("navigation") and c.walk_target == "lift")
	demo.queue_free()
	await process_frame


## §C5 onboarding: on a menu launch the Voyage console and the navigation station glow and
## one hint shows, until the first console use (a display cue: no timer ends it).
func test_onboarding() -> void:
	DirAccess.make_dir_recursive_absolute("user://test_ship_consoles")
	var menu := {"from_menu": true, "ai": false, "settings_dir": "user://test_ship_consoles"}
	var strategy: Node = await new_demo(menu)
	check("strategy onboarding suppresses the walk-to-chair hint", strategy.consoles.strategy_mode and not (strategy.ship_hud.hint.visible and strategy.ship_hud.hint_label.text == ShipConsoles.HINT))
	strategy.queue_free()
	await process_frame
	var demo: Node = await new_demo(menu, true)
	var c: ShipConsoles = demo.consoles
	check("menu launch: the consoles glow and the hint names the command chair", c.glowing() and demo.ship_hud.hint.visible and demo.ship_hud.hint_label.text.contains("captain's chair"))
	step(demo, 120.0, 1.0)
	check("the glow and hint do not end on a timer", c.glowing() and demo.ship_hud.hint.visible)
	c.go_to("voyage")
	c.use("voyage", "open")
	check("the first console use ends the glow and the hint", not c.glowing() and not demo.ship_hud.hint.visible)
	demo.queue_free()
	await process_frame
	var cli: Node = await new_demo()
	check("command-line launch: no onboarding glow or hint", not cli.consoles.glowing() and not cli.ship_hud.hint.visible)
	cli.queue_free()
	await process_frame
