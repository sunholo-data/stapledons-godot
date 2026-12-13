extends SceneTree
## The map is nested in an embedded Window on the ship. Its logical height can
## be just 537.5 even on a large Retina display. Use viewport hit testing, not
## pressed.emit(), so a button outside the playable area fails this test.
const A := {"index":0, "id":"alpha", "pos":{"x":1., "y":1., "z":1.}}
const B := {"index":1, "id":"proxima", "pos":{"x":2., "y":1., "z":1.}}

class Orders extends SimBridge:
	var sent := []
	var refuse := false
	var wait_one := false
	func drain_tick() -> int:
		if wait_one:
			wait_one = false
			return DRAIN_LATE
		return DRAIN_OK
	func send(intents: Array, _dtau: float, _pipelined_ok := false) -> bool:
		last_refused = []
		for intent: Dictionary in intents:
			sent.append(intent)
			if intent.k == "plan":
				if refuse:
					last_refused = [{"i":0, "reason":"collision"}]
				else:
					world.journey.state = "planned"
					world.journey.plan_id += 1
					world.journey.plan.target = intent.target
		return true

var failures := 0
var passed := 0

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	run.call_deferred()

func settle() -> void:
	for i in 5: await process_frame

func click(button: Button, between := Callable()) -> bool:
	var viewport := button.get_viewport()
	var point := button.get_global_rect().get_center()
	if not button.is_visible_in_tree() or not viewport.get_visible_rect().has_point(point):
		return false
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	viewport.push_input(move, true)
	await process_frame
	if viewport.gui_get_hovered_control() != button:
		return false
	for down in [true, false]:
		var pointer := InputEventMouseButton.new()
		pointer.position = point
		pointer.global_position = point
		pointer.button_index = MOUSE_BUTTON_LEFT
		pointer.pressed = down
		viewport.push_input(pointer, true)
		if down and between.is_valid(): between.call()
		await process_frame
	return true

func tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)

func helm(sim: Orders, parent: Node = null) -> GalaxyMap:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	var rows: Array = raw.finder.candidates
	rows.resize(3)
	for i in rows.size():
		rows[i].host = B.id
		rows[i].name = "Proxima " + ["d", "c", "b"][i]
		rows[i].id = ["proxima-d", "proxima-c", "proxima-b"][i]
	rows[2].cost.ship_years = 0.0257
	rows[0].kind = "hz"
	rows[0].spectrum = {}
	rows[0].signals = ["planet"]
	rows[0].methods = ["radio"]
	rows[0].records = [{"quantity":"leakage","detected":false}]
	sim.world = {
		"params":{"cruise_phi_min":0.1, "cruise_phi_max":3., "cruise_phi_default":0.5},
		"journey":{"state":"planned", "plan_id":1, "plan":{"target":A, "distance":1.0, "ship_years":0.61, "earth_years":4.36, "arrive_year":4.36, "years_left":99.38}},
		"evidence":raw.finder,
	}
	var map := GalaxyMap.new()
	map.auto_tick = false
	(parent if parent != null else root).add_child(map)
	for target in [A, B]:
		map.index_by_id[target.id] = map.catalogue.size()
		map.catalogue.append({"id":target.id, "x":target.pos.x, "y":target.pos.y, "z":target.pos.z})
	map.attach(sim)
	return map

func screen_click(window: Window, button: Button) -> void:
	# Deliver pointer events to the outer window, as in ship_ui_window_check.
	var content := button.get_global_rect().get_center()
	var point := root.get_stretch_transform() * (Vector2(window.position) + content * window.content_scale_factor)
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	Input.parse_input_event(move)
	await process_frame
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(event)
		await process_frame
	await settle()

func embedded_helm() -> void:
	var window := Window.new()
	window.position = Vector2i(70, 107)
	window.size = Vector2i(920, 301)
	window.content_scale_factor = 0.56
	window.own_world_3d = true
	root.add_child(window)
	var sim := Orders.new()
	var map := helm(sim, window)
	# The interior parks the chart outside the tree until the captain reopens it.
	# In particular the evidence control may never have been shown before parking.
	window.remove_child(map)
	window.add_child(map)
	window.show()
	if not is_instance_valid(map.commit_reason_card):
		check(false, "the review panel survives a trip away from the helm")
		window.free()
		return
	check(map.commit_reason_card.is_inside_tree() and not map.commit_reason_card.visible,
		"the map still owns its unused evidence panel after reattachment")
	await settle()
	check(window.is_embedded() and is_equal_approx(window.get_visible_rect().size.y, 537.5), "same logical height as the post-arrival helm")
	await screen_click(window, map.discovery_spotlight_button)
	check(map.reason_card_sheet.visible and map.reason_card.candidate().get("id") == "proxima-b", "embedded spotlight opens the intended planet")
	check(map.reason_card_sheet.get_viewport_rect().encloses(map.reason_plot_button.get_global_rect()), "review fits within the embedded helm")
	await screen_click(window, map.reason_plot_button)
	check(map.dialog.visible and map._queue.is_empty() and sim.world.journey.plan.target.id == B.id, "embedded mouse reaches review with no automatic departure")
	check(map.commit_reason_card.is_visible_in_tree() and map.commit_reason_card.candidate().get("id") == "proxima-b",
		"the first review after reattachment shows the selected planet")
	window.free()

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280,720)
	var sim := Orders.new()
	var map := helm(sim)
	map.select(1)
	check(map._active_candidate_index() == -1, "a host with multiple planets cannot select one arbitrarily")
	map.set_finder_visible(true)
	await settle()
	var finder_row: Button = map.finder_overlay.find_child("CandidateRow_2", true, false)
	check(finder_row != null and finder_row.text.contains("S 0.026 yr"), "the actual crossing between neighbouring stars is visible in the list")
	check(finder_row != null and await click(finder_row, map.refresh) and map.reason_card_sheet.visible, "Finder click survives a heartbeat")
	map.reason_card_sheet.hide()
	map.set_finder_visible(false)
	for screen in [Vector2i(1401,757), Vector2i(1280,720), Vector2i(1367,600), Vector2i(1642,537), Vector2i(960,540)]:
		root.size = screen
		await settle()
		check(await click(map.discovery_spotlight_button), "spotlight is clickable at %s" % screen)
		await settle()
		var bounds := root.get_visible_rect()
		check(bounds.encloses(map.reason_card_sheet.get_global_rect()) and map.reason_card_sheet.visible, "card fits %s" % screen)
		check(bounds.encloses(map.reason_plot_button.get_global_rect()) and bounds.encloses(map.reason_browse_button.get_global_rect()), "actions fit %s" % screen)
		check(map.reason_card.candidate().get("id") == "proxima-b", "reason identifies the strongest body")
		var scroll := map.reason_card.get_parent() as ScrollContainer
		if scroll != null:
			scroll.scroll_vertical = 10000
			scroll.scroll_horizontal = 10000
			await process_frame
		check(scroll != null and bounds.has_point(map.reason_card.get_global_rect().end - Vector2.ONE), "all evidence reachable at %s" % screen)
		check(await click(map.reason_plot_button), "plot receives pointer at %s" % screen)
		await settle()
		check(map.dialog.visible and sim.world.journey.plan.target == B and map.commit_reason_card.candidate().get("id") == "proxima-b", "review keeps host and body at %s" % screen)
		check(map._queue.is_empty() and not map.armed and await click(map.back_button), "Back is reachable before commitment at %s" % screen)
		map.close_commit_dialog()
		map.reason_card_sheet.hide()

	root.size = Vector2i(1280,720)
	await settle()
	var obs := map.observation_panel
	map.open_observation({}, "sky_survey")
	await settle()
	check(obs.visible_sky_detections().size() == 3, "live data excludes demo beacons")
	check(obs.current_sky_detection().get("world_id") == "proxima-b", "the telescope opens on the chart's chosen planet")
	check(obs.visible_sky_detections()[2].channel == "Planet candidate", "checking for radio leakage does not establish a detection")
	check(FinderOverlay.filter_candidates([sim.world.evidence.candidates[0]], "leakage", "").is_empty(), "a silent planet stays out of radio results")
	var old: Dictionary = obs.current_sky_detection()
	obs.update_world(sim.world)
	check(obs.current_sky_detection().get("world_id") == old.get("world_id") and old.get("world_id") == "proxima-b", "heartbeat preserves the observed planet")
	var ref: Dictionary = obs.focus_spotlight_on_chart()
	await settle()
	check(ref.get("world_id") == "proxima-b" and ref.get("star_id") == B.id and not ref.has("pos"), "survey preserves the strongest planet and uses catalogue coordinates")
	check(not obs.visible and map.reason_card_sheet.visible and map.reason_card.candidate().get("id") == "proxima-b", "telescope opens the same reason card")
	var rows: Array = sim.world.evidence.candidates
	rows.reverse()
	map.refresh()
	check(map.reason_card.candidate().get("id") == "proxima-b", "refresh tracks the planet when rows change order")
	map.apply_burn_profile("conserve_mass")
	sim.wait_one = true
	tap(KEY_ENTER)
	check(not map.dialog.visible and map.reason_computing_label.visible, "pending review explains its wait")
	map.tick()
	check(map.dialog.visible and map._queue.is_empty(), "Enter opens deferred review without committing")
	check(map.hold_commit(GalaxyMap.HOLD_S), "a separate hold authorizes departure")
	check(map.has_method("committed_world_id") and map.call("committed_world_id", B.id) == "proxima-b" and map.call("committed_world_id", A.id) == "", "arrival gets the selected planet only for the matching host")
	sim.world.journey.state = "arrived"
	map.refresh()
	check(map._arrival_hindsight.is_empty(), "arrival cannot invent complex life")
	map.free()

	sim = Orders.new()
	map = helm(sim)
	map._on_finder_candidate_picked(0, sim.world.evidence.candidates[0])
	var heading := map.reason_card_sheet.find_child("DestinationEvidence", true, false) as Label
	check(heading != null and heading.text.contains("Proxima d") and heading.text.contains("No evidence of life or a transmitter"), "the heading distinguishes a planet from a life or signal lead")
	var unlocated: Dictionary = sim.world.evidence.candidates[2]
	unlocated.host = "unknown"
	map._on_finder_candidate_picked(2, unlocated)
	map.refresh()
	tap(KEY_ENTER)
	check(map.reason_card_sheet.visible and map.reason_plot_button.disabled and map.reason_computing_label.visible and not map.reason_computing_label.text.is_empty(), "unlocated target stays visible with an explanation")
	check(sim.sent.is_empty() and not map.dialog.visible and not map.open_commit_dialog(), "no fabricated coordinates or stale review")
	unlocated.host = B.id
	sim.refuse = true
	map._on_finder_candidate_picked(2, unlocated)
	map.plot_and_review_reason_candidate()
	check(map.reason_card_sheet.visible and map.reason_computing_label.visible and map.reason_computing_label.text.contains("intersects") and not map.dialog.visible, "the route refusal appears on the card")
	sim.refuse = false
	sim.world.evidence.candidates.pop_back()
	map.refresh()
	check(map.reason_computing_label.visible and map._active_candidate_index() == -1, "a withdrawn observation cannot select a sibling")
	tap(KEY_ENTER)
	check(map.dialog.visible and not map.commit_reason_card.visible and map.dialog_title.text.contains("no longer visible") and sim.world.journey.plan.target.id == B.id, "a known star remains reviewable with the evidence change disclosed")
	map.close_commit_dialog()
	var external := {"star_id":"FAR", "label":"Infrared lead", "kind":"technosignature", "channel":"10 um", "distance_ly":1010., "snr":5.5, "pos":[1000., 10., 50.]}
	obs = map.observation_panel
	obs.set_sky_detections([external])
	var survey: Array = obs.export_sync_detections()
	check(survey.size() == 1 and not survey[0].get("signals", []).has("beacon") and not survey[0].has("cost"), "a thermal excess cannot invent a beacon or a flight time")
	check(map.focus_sky_detection(external) and map.reason_card_sheet.visible and map.plot_and_review_reason_candidate() and sim.world.journey.plan.target.id == "FAR", "an external measurement uses its own review")
	map.close_commit_dialog()
	check(not map.select_sky_lead({"star_id":"absent", "pos":[0,0,0]}) and not map.select_sky_lead({"star_id":"absent", "pos":[1.0,2.0,"3"]}), "invalid positions cannot turn into routes")
	map.free()
	await embedded_helm()
	print("arrival-course: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)
