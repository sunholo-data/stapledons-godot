extends SceneTree
## Player and guided boundaries while a heartbeat is outstanding. Exercise the
## real pipe and helm, with a tiny deterministic fixture for rejected plots.
const FAKE := "res://tests/fixtures/fake_sim.py"
const SolarDeparture := preload("res://demos/solar_departure.gd")
const A := {"index":-1, "id":"A", "pos":{"x":1.0, "y":1.0, "z":1.0}}
const B := {"index":-1, "id":"B", "pos":{"x":2.0, "y":1.0, "z":1.0}}
var failures := 0
var passed := 0

class Ship extends "res://demos/ship_geometry_demo.gd":
	var applications := 0
	func _apply_journey_world() -> void:
		applications += 1
	func _show_interlude() -> void:
		applications += 1

class Orders extends SimBridge:
	var calls := []
	var refuse_next_plot := false
	var replace_next_plot := false
	var drop_next_plot := false
	var stale_once := false
	var skip_once := false
	func drain_tick() -> int:
		if skip_once:
			skip_once = false
			late_skips += 1
			return DRAIN_LATE
		return DRAIN_OK
	func send(intents: Array, _dtau: float, _pipelined_ok := false) -> bool:
		last_refused = []
		for i in intents:
			calls.append(i.duplicate(true))
			if i.k == "plan":
				if drop_next_plot:
					last_error = "step_timeout"
					return false
				elif refuse_next_plot:
					last_refused = [{"i":0, "reason":"collision"}]
					refuse_next_plot = false
				else:
					world.journey.plan_id += 1
					world.journey.plan.target = B if replace_next_plot else i.target
			if i.k == "commit" and stale_once:
				last_refused = [{"i":0, "reason":"stale_plan"}]
				stale_once = false
		return true

func check(result: bool, label: String) -> void:
	if result:
		passed += 1
	else:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for control in [false, true]:
		var sim := start_sim(20)
		sim.blocking_control = control
		check(sim.send([], 0.125, true) and sim.in_flight(), "heartbeat before a pause")
		OS.delay_msec(2100)
		check(sim.drain() and sim.world.tick == 1 and not sim.in_flight(), "ready reply after a long pause, control=%s" % control)
		sim.stop()
	check_late_plot()
	check_deferred_review()
	check_dialog()
	await check_review_layout()
	check_refused_plot()
	check_failed_replan()
	check_guided()
	print("voyage-boundaries: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)

func start_sim(delay: int) -> SimBridge:
	var sim := SimBridge.new()
	sim.launch_override = {"bin":"python3", "args":[ProjectSettings.globalize_path(FAKE), "slow_step", "", str(delay)]}
	sim.pipelined = true
	sim.record_sent = true
	check(sim.start() and sim.new_game(7), "start delayed heartbeat")
	return sim

func helm(sim: SimBridge) -> GalaxyMap:
	sim.world.params = {"cruise_phi_min":0.1, "cruise_phi_max":3., "cruise_phi_default":0.5}
	sim.world.journey = {"state":"planned", "plan_id":1, "plan":{"target":A, "distance":1.0}}
	var map := GalaxyMap.new()
	map.auto_tick = false
	root.add_child(map)
	map.attach(sim)
	return map

func check_late_plot() -> void:
	var sim := start_sim(350)
	var map := helm(sim)
	map.reason_card_sheet.visible = true
	map.plan_target(B)
	check(sim.send([], 0.125, true), "heartbeat in front of plot")
	check(not map.plot_and_review_reason_candidate() and not map.dialog.visible and map.reason_card_sheet.visible, "pending B cannot review A")
	check(not map.open_commit_dialog() and map.commit_button.disabled, "helm disabled during pending B")
	check(not map.hold_commit(GalaxyMap.HOLD_S) and map._queue.is_empty(), "pending B cannot commit A")
	check(sim.late_skips == 1 and map._pending.target == B and sim.sent_log.size() == 1, "exactly one pending B")
	check(sim.drain() and map.tick() and sim.sent_log.size() == 2 and sim.sent_log[1].intents.size() == 1 and sim.sent_log[1].intents[0].target == B, "only B goes out")
	check(not map.open_commit_dialog(), "a reply with no new plan id cannot authorize departure")
	map.free()
	sim.stop()

func check_dialog() -> void:
	var sim := Orders.new()
	var map := helm(sim)
	check(map.open_commit_dialog() and not map.confirm_press() and map.armed, "first press arms A")
	sim.world.journey.plan_id += 1
	check(not map.confirm_press() and not map.armed and not map.dialog.visible and map._queue.is_empty(), "changed plan disarms second press")
	map._queue.clear()
	check(map.open_commit_dialog(), "open current plan")
	map.plan_target(B)
	check(not map.hold_commit(GalaxyMap.HOLD_S) and map._queue.is_empty(), "changing plot invalidates hold")
	map._queue.clear()
	check(map.tick() and map.open_commit_dialog() and map.hold_commit(GalaxyMap.HOLD_S), "review and confirm B")
	var id: int = sim.world.journey.plan_id
	check(not map.open_commit_dialog(), "no second confirmation while waiting")
	map.plan_target(A)
	sim.calls.clear()
	check(map.tick() and sim.calls == [{"k":"commit", "plan_id":id}], "a later selection cannot replace the confirmed order")
	map.free()

func choose_b(map: GalaxyMap) -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	map.catalogue = [{"id":"B", "x":2.0, "y":1.0, "z":1.0}]
	map.sim.world.evidence = raw.finder
	map.sim.world.evidence.candidates[0].host = "B"
	map.select(0)
	map.refresh()
	map.reason_card_sheet.visible = true

func canvas_layer(item: Node) -> int:
	while item != null and not item is CanvasLayer:
		item = item.get_parent()
	return item.layer if item is CanvasLayer else 0

func check_review_layout() -> void:
	# An intermediate screen capture showed the Finder above both clocks.
	# Check the actual bounds after layout, including a Finder raised by drag.
	var old_mode := root.content_scale_mode
	var old_size := root.size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sim := Orders.new()
	var map := helm(sim)
	choose_b(map)
	sim.world.journey.plan.merge({"ship_years":0.6157, "earth_years":4.365, "arrive_year":4.365, "years_left":99.38})
	map.set_finder_visible(true)
	check(map.plot_and_review_reason_candidate(), "review opens directly from a candidate")
	map.finder_window.raise_window()
	check(map.finder_overlay.visible and canvas_layer(map.dialog) > canvas_layer(map.finder_overlay), "Finder cannot cover confirmation")
	var warning: Label = map._dialog_box.get_child(2)
	check(warning.text.contains("Hold Space") and not warning.text.contains("twice"), "show only the active confirmation method")
	map.set_confirm_twice(true)
	check(warning.text.contains("twice") and not warning.text.contains("Hold"), "accessible instructions follow the option")
	map.set_confirm_twice(false)
	for size in [Vector2i(1580,600), Vector2i(960,540)]:
		root.size = size
		for i in 5: await process_frame
		var bounds := root.get_visible_rect()
		check(bounds.encloses(map.dialog.get_global_rect()), "review fits %s" % size)
		check(bounds.encloses(map.dialog_grid.get_global_rect()) and bounds.encloses(warning.get_global_rect()), "clock values and warning fit %s" % size)
		check(bounds.encloses(map.hold_button.get_global_rect()) and bounds.encloses(map.back_button.get_global_rect()), "confirmation and Back fit %s" % size)
		if size.x >= 1500:
			check(map.commit_reason_card.visible and bounds.encloses(map.commit_reason_card.get_global_rect()) and map.commit_reason_card.size.x >= ReasonCard.MIN_SIZE.x, "full evidence fits beside the decision")
		else:
			map._review_scroll.scroll_horizontal = 10000
			map._review_scroll.scroll_vertical = 10000
			await process_frame
			check(bounds.has_point(map.commit_reason_card.get_global_rect().end - Vector2.ONE), "narrow review can reach the end of the evidence")
			map.close_commit_dialog()
			check(map.open_commit_dialog(), "reopen scrolled review")
			for i in 3: await process_frame
			check(map._review_scroll.scroll_vertical == 0 and map._review_scroll.scroll_horizontal == 0 and bounds.encloses(map.dialog_grid.get_global_rect()), "reopened decision starts with both clocks")
	map.close_commit_dialog()
	check(map.finder_overlay.visible and map._queue.is_empty() and not map.armed, "Back preserves Finder with no order")
	map.free()
	root.content_scale_mode = old_mode
	root.size = old_size

func check_deferred_review() -> void:
	for change in ["none", "close", "replace"]:
		var sim := Orders.new()
		var map := helm(sim)
		choose_b(map)
		sim.skip_once = true
		check(not map.plot_and_review_reason_candidate() and not map.dialog.visible and map.reason_card_sheet.visible, "defer review for one slot")
		if change == "close":map.reason_card_sheet.visible = false
		if change == "replace":map.plan_target(A)
		check(map.tick() and sim.calls.size() == 1 and map.dialog.visible == (change == "none"), "deferred review " + change)
		if change == "none":
			check(map.dialog_plan_id == sim.world.journey.plan_id and sim.world.journey.plan.target.id == "B" and not map.armed, "accepted B needs a fresh confirmation")
		map.free()

func check_refused_plot() -> void:
	var sim := Orders.new()
	var map := helm(sim)
	map.plan_target(A)
	check(map.tick(), "accepted A")
	choose_b(map)
	sim.refuse_next_plot = true
	check(not map.plot_and_review_reason_candidate() and map.reason_card_sheet.visible and not map.dialog.visible, "refused B cannot open a dialog for A")
	check(map._last_plan.target == A, "a refusal never replaces the accepted plot")
	map.reason_card_sheet.visible = false
	map.plan_target(A)
	check(map.tick() and map.open_commit_dialog() and map.hold_commit(GalaxyMap.HOLD_S), "confirm A")
	sim.calls.clear()
	sim.stale_once = true
	check(map.tick() and sim.calls.size() == 3 and sim.calls[1].target == A and sim.calls[2].plan_id == sim.world.journey.plan_id, "stale epoch refreshes the same accepted A")
	check(map.open_commit_dialog() and map.hold_commit(GalaxyMap.HOLD_S), "confirm prior plan")
	sim.world.journey.plan_id += 1
	sim.stale_once = true
	sim.calls.clear()
	check(map.tick() and sim.calls.size() <= 1, "a changed plan id cannot redirect a commitment")
	map.free()

func check_failed_replan() -> void:
	for body in [false, true]:
		for lost in [false, true]:
			var sim := Orders.new()
			var map := helm(sim)
			map.plan_target(A)
			check(map.tick() and map.open_commit_dialog() and map.hold_commit(GalaxyMap.HOLD_S), "confirm A before refresh")
			sim.world.journey.plan.target_kind = "body" if body else "star"
			sim.stale_once = not body
			sim.drop_next_plot = lost
			sim.replace_next_plot = not lost
			sim.calls.clear()
			var sent := map.tick()
			check(not sim.calls.any(func(i):return i.k == "commit" and i.plan_id > 2), "a substituted target is never committed")
			if lost:check(not sent and sim.calls.back().k == "plan", "failed refresh stops the route")
			else:check(not map.open_commit_dialog(), "an unsolicited refresh cannot be confirmed")
			map.free()

func check_guided() -> void:
	var sim := start_sim(350)
	var map := helm(sim)
	sim.world.solar_departure = {"legs":[{"kind":"body", "id":"earth"}]}
	sim.world.journey.state = "arrived"
	var ship := Ship.new()
	ship.journey_sim = sim
	ship.journey_map = map
	var tour := SolarDeparture.new()
	check(tour.attach(sim, []), "attach guided tour")
	tour.complete = true
	ship.solar_tour = tour
	check(sim.send([], 0.125, true) and ship.journey_tick() and sim.late_skips == 1, "guided late slot")
	check(ship._finale_ticks == 0 and ship.applications == 0, "no finale countdown or repeated presentation during late slot")
	check(sim.drain() and ship.journey_tick() and ship._finale_ticks == 1 and ship.applications == 2, "one normal tick resumes finale")
	ship.free()
	map.free()
	sim.stop()
