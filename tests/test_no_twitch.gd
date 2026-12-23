extends SceneTree
## R1-SHIP-UI (D-56: "no twitch gaming ever") §E. make no-twitch-test.
##   NT1 (AC4) with no console focused, no key, mouse button, pan gesture or HUD element sends
##       a player-originated decision intent (plan, commit, cancel, approach, leave) or starts or
##       drops a session, aboard at rest, in transit, on the guided voyage and at Sgr A*. Tour
##       intents (the itinerary's own legs) are allowed and must be the itinerary's next leg.
##       These sections start aboard (the player's own "direct" opening choice), and each state
##       asserts that it is the state it names, before the first input and after the last.
##   NT1 the opening: the same rule while the opening escape plays. Every key, click, gesture and
##       visible button is tried with it playing: whatever stops it (ends, pauses or moves it on)
##       is recorded and the next input gets a fresh opening. Red until Mark rules: one press of M
##       (or the dock's or radar's chart button) ends the opening, jumps to Earth orbit and sends
##       the crew's default orders as the player's.
##   NT3 (R2-CREW AC15) with the crew aboard and a crew hold open, one press of any button at the
##       Crew console (the situations view it opens on, the roster board, every call) queues no crew
##       decision (an offer, start, relief, a reply, the captaincy switch, an auto-run preset,
##       Resume): each arms its confirm first.
##   NT4 (R2-INTERLUDE AC7) the crossing review: every page, the Hold page included, stays shown
##       through 600 s of fake time with the sim ticking; nothing turns or dismisses it but input.
##   NT2 (AC5) an open commit dialog, an open console panel and an unanswered confirm survive
##       600 s of fake time unchanged (the sim keeps its host tick).
## Deterministic (AC13): fixed seed, fake clock, no wall-clock reads; the log has no timings,
## so two runs print identical logs.

var failures := 0
var passes := 0
const KEYS := [KEY_A, KEY_B, KEY_C, KEY_D, KEY_E, KEY_F, KEY_G, KEY_H, KEY_I, KEY_J, KEY_K, KEY_L, KEY_M,
	KEY_N, KEY_O, KEY_P, KEY_Q, KEY_R, KEY_S, KEY_T, KEY_U, KEY_V, KEY_W, KEY_X, KEY_Y, KEY_Z,
	KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9,
	KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12,
	KEY_ENTER, KEY_SPACE, KEY_TAB, KEY_ESCAPE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
	KEY_EQUAL, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT] # R2-CAMERA: the level keys
const DECISIONS := ["plan", "commit", "cancel", "body_plan"]


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await sweep_state("at rest")
	await sweep_state("in transit")
	await sweep_state("guided voyage")
	await sweep_state("Sgr A*")
	await sweep_opening()
	await sweep_crew()
	await test_no_deadlines()
	await test_review_no_deadlines()
	print("no-twitch: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func new_demo(extra := {}) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	demo.setup_options = {"stars": false, "background": false, "live_start": true, "sky_state": "rest", "from_menu": true, "opening_mode": "direct", "settings_dir": "user://test_no_twitch"}
	demo.setup_options.merge(extra, true)
	DirAccess.make_dir_recursive_absolute("user://test_no_twitch")
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	return demo


func step(demo: Node, seconds: float, dt := 0.05) -> void:
	var t := 0.0
	while t < seconds - 1e-9:
		demo._process(dt)
		t += dt


func session(demo: Node) -> SimBridge:
	return demo.black_hole.sim if demo.black_hole != null else demo.journey_sim


## Put the ship in a state the honest way (through the consoles).
func enter(demo: Node, state: String) -> void:
	var c: ShipConsoles = demo.consoles
	match state:
		"in transit":
			c.go_to("navigation")
			c.use("navigation", "open")
			c.use("navigation", "commit")
			demo.journey_tick()
		"guided voyage":
			c.go_to("voyage")
			c.use("voyage", "open")
			c.use("voyage", "begin")
		"Sgr A*":
			c.go_to("navigation")
			c.use("navigation", "open")
			c.use("navigation", "sgr_a")
	c.leave()
	step(demo, 0.7)
	demo.set_preset("reset")


## Whether the ship really is in the state the sweep names, read from the sim and the demo.
func in_state(demo: Node, state: String) -> bool:
	if opening_active(demo):
		return state == "the opening"
	var journey := str(GalaxyMap.field_value(session(demo).world, "journey.state"))
	var phase := str(GalaxyMap.field_value(session(demo).world, "ship.phase"))
	var free: bool = demo.solar_tour == null and demo.black_hole == null
	match state:
		"at rest":
			return free and not demo.live_journey and journey != "committed" and phase == "at_rest"
		"in transit":
			return free and demo.live_journey and journey == "committed" and phase in ["boosting", "cruising", "braking"]
		"guided voyage":
			return demo.solar_tour != null and demo.black_hole == null
		"Sgr A*":
			return demo.black_hole != null and demo.solar_tour == null
	return false


func opening_active(demo: Node) -> bool:
	return demo.escape_controller != null and demo.escape_controller.is_active()


func events() -> Array:
	var out: Array = []
	for k in KEYS:
		for pressed in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			e.keycode = k
			e.pressed = pressed
			out.append(e)
	for pos in [Vector2(480, 270), Vector2(820, 200), Vector2(60, 30), Vector2(480, 500)]:
		for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			for pressed in [true, false]:
				var m := InputEventMouseButton.new()
				m.button_index = button
				m.pressed = pressed
				m.position = pos
				m.global_position = pos
				out.append(m)
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(0, 1)
	out.append(pan)
	# R2-CAMERA: the camera's gestures and controller inputs decide nothing either (NT1).
	for d in [Vector2(0, -1), Vector2(0, 0.4), Vector2(3, 0)]:
		var p := InputEventPanGesture.new()
		p.delta = d
		out.append(p)
	for f in [1.2, 0.8]:
		var g := InputEventMagnifyGesture.new()
		g.factor = f
		out.append(g)
	for b in [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
		for pressed in [true, false]:
			var j := InputEventJoypadButton.new()
			j.button_index = b
			j.pressed = pressed
			out.append(j)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_X
	stick.axis_value = 1.0
	out.append(stick)
	return out


func sweep_state(state: String) -> void:
	var demo: Node = await new_demo()
	await enter(demo, state)
	check("NT1 %s: the ship really is in that state before the first input" % state, in_state(demo, state))
	var sim := session(demo)
	sim.record_sent = true
	sim.sent_log.clear()
	var tour = demo.solar_tour
	var bh = demo.black_hole
	var journey_state := str(GalaxyMap.field_value(sim.world, "journey.state"))
	var plan: Variant = GalaxyMap.field_value(sim.world, "journey.plan")
	var plan_before := [GalaxyMap.field_value(sim.world, "journey.plan_id"), GalaxyMap.field_value(sim.world, "journey.plan.target.id")]
	var bad: Array = []
	var tour_bad: Array = []
	for e in events():
		root.push_input(e, false)
		await process_frame
		demo._process(0.05)
		if demo.consoles.focused != "":
			demo.consoles.leave() # E or a click may open a console: that is not a decision
		if demo.navigation_window != null and demo.navigation_window.visible:
			demo.close_navigation()
		# Flush: anything a key queued in the map is sent on the next tick.
		if demo.black_hole != null:
			demo.bh_tick()
		elif demo.journey_map != null:
			demo.journey_tick()
		for entry: Dictionary in sim.sent_log:
			if entry.source == "player":
				bad.append([OS.get_keycode_string(e.keycode) if e is InputEventKey else e.get_class(), entry.intents])
			elif entry.source == "tour":
				for i: Dictionary in entry.intents:
					if i.get("k", "") == "plan" and not _is_next_leg(tour, i):
						tour_bad.append(i)
		sim.sent_log.clear()
	# Every button the HUD shows (strip, Tab panel open, cards) pressed once: none decides.
	demo.consoles.walk_to("voyage")
	demo.consoles.cancel_walk()
	if not demo.ship_hud.tab_panel.visible:
		demo.toggle_controls()
	var pressed := 0
	var buttons: Array = demo.ship_hud.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and b != demo.menu_button and b != demo.ship_hud.help_button)
	for b in buttons:
		if not is_instance_valid(b) or b.disabled:
			continue
		if not demo.ship_hud.tab_panel.visible:
			demo.toggle_controls()
		b.pressed.emit()
		if b is BaseButton and b.toggle_mode:
			b.toggled.emit(not b.button_pressed)
		pressed += 1
		demo._process(0.05)
		demo.consoles.cancel_walk()
		if demo.consoles.focused != "":
			demo.consoles.leave()
		if demo.black_hole != null:
			demo.bh_tick()
		elif demo.journey_map != null:
			demo.journey_tick()
		for entry: Dictionary in sim.sent_log:
			if entry.source == "player":
				bad.append([b.name, entry.intents])
		sim.sent_log.clear()
	check("NT1 %s: the ship is still in that state after the last input" % state, in_state(demo, state))
	check("NT1 %s: %d HUD buttons pressed" % [state, pressed], pressed >= 5)
	check("NT1 %s: no player decision intent from any key, click, gesture or HUD button %s" % [state, bad.slice(0, 3)], bad.is_empty())
	check("NT1 %s: every tour intent is the itinerary's own next leg" % state, tour_bad.is_empty())
	check("NT1 %s: no session started or dropped" % state, demo.solar_tour == tour and demo.black_hole == bh and session(demo) == sim)
	if tour == null and bh == null:
		var now := [GalaxyMap.field_value(sim.world, "journey.plan_id"), GalaxyMap.field_value(sim.world, "journey.plan.target.id")]
		check("NT1 %s: journey state and plan unchanged (%s)" % [state, journey_state], str(GalaxyMap.field_value(sim.world, "journey.state")) in [journey_state, "arrived"] and (journey_state != "planned" or now == plan_before))
	demo.queue_free()
	await process_frame


## The buttons openly labelled "Skip intro". Ending the opening is what they say they do, so it is
## not held against them; a player intent is, as for any other input. "Slingshot" and "Pause" need
## no exemption: they move or hold the opening without ending it.
const OPENING_SKIPS := ["CompassSkipButton", "EmergenceSkipButton"]
## The guide's own first steps: Acknowledge, Open Archive (button or Y) and Comms (2). They end the
## opening by design since Wave 12; tests/test_spire_prologue.gd asserts it. A player intent still counts.
const OPENING_STEPS := ["EmergenceAckButton", "EmergencePrimaryButton", "Y", "2"]
const OPENING_OWN := ["plan", "commit", "finish_escape_prologue"] # what the escape itself sends, as "tour"


func opening_demo() -> Node:
	var demo: Node = await new_demo({"opening_mode": "emergence"})
	demo.journey_sim.record_sent = true
	demo.journey_sim.sent_log.clear()
	return demo


## Playing as it began: under way, not paused, still on the first orbit.
func opening_playing(demo: Node) -> bool:
	return opening_active(demo) and not demo.escape_controller.paused and demo.escape_controller.escape_phase == ErgosphereEscapeController.PHASE_KERR_ORBIT


## NT1 while the opening plays: every input gets a playing opening, so one that ends it cannot
## leave the rest being tried at Earth.
func sweep_opening() -> void:
	var inputs := events()
	# Control: left alone for longer than the whole sweep, the opening neither ends nor decides.
	var demo: Node = await opening_demo()
	check("NT1 the opening: the escape is playing at the start", in_state(demo, "the opening") and opening_playing(demo))
	for i in inputs.size() + 100:
		demo._process(0.05)
		demo.journey_tick()
	check("NT1 the opening: left alone it plays on and sends nothing", opening_playing(demo) and demo.journey_sim.sent_log.all(func(e: Dictionary) -> bool: return e.intents.is_empty()))
	demo.queue_free()
	await process_frame
	demo = await opening_demo()
	var found := {"tried": 0, "unready": [], "decided": [], "ended": [], "stopped": []}
	for e in inputs:
		if not opening_playing(demo):
			found.unready.append(input_name(e))
		root.push_input(e, false)
		await process_frame
		demo = await after_opening_input(demo, input_name(e), found)
	# Then every button on screen, once each, in the three layouts the player can have: the compass,
	# the dock and the radar; the opening's briefing card open; the Tab panel open (it covers the
	# rest). The layout is set and the list read afresh every time, so a new demo is covered too.
	var done := {}
	for layout in ["compass", "card", "panel"]:
		while true:
			if demo.ship_hud.tab_panel.visible != (layout == "panel"):
				demo.toggle_controls()
			var opening_ui: SpirePrologueOverlay = demo.consoles.spire_prologue
			if layout == "card" and not opening_ui.card_panel.visible:
				opening_ui.briefing_toggle_button.pressed.emit()
			demo._process(0.05)
			var next: BaseButton = null
			for b: BaseButton in demo.ship_hud.find_children("*", "BaseButton", true, false) + demo.consoles.panel_layer.find_children("*", "BaseButton", true, false):
				if b.is_visible_in_tree() and not b.disabled and b != demo.menu_button and b != demo.ship_hud.help_button and not done.has(button_key(demo, b)):
					next = b
					break
			if next == null:
				break
			var label: String = str(next.name) if not str(next.name).begins_with("@") else "button " + next.text
			done[button_key(demo, next)] = label
			if not opening_playing(demo):
				found.unready.append(label)
			next.pressed.emit()
			if is_instance_valid(next) and next.toggle_mode:
				next.toggled.emit(not next.button_pressed)
			demo = await after_opening_input(demo, label, found)
	print("NT1 the opening: inputs that paused it or moved it on, without ending it: %s" % [found.stopped])
	check("NT1 the opening: %d inputs tried, %d of them buttons, each with the opening playing %s" % [found.tried, done.size(), found.unready], found.unready.is_empty() and done.size() >= 5 and OPENING_SKIPS.all(func(n): return n in done.values()))
	check("NT1 the opening: no player decision intent from any key, click, gesture or button %s" % [found.decided], found.decided.is_empty())
	check("NT1 the opening: nothing but Skip intro and the guide's own steps ends it %s" % [found.ended], found.ended.is_empty())
	demo.queue_free()
	await process_frame


## A button's place in the tree, the same in every demo (generated names carry a running number).
func button_key(demo: Node, b: Node) -> String:
	return "%s#%d" % [RegEx.create_from_string("@\\d+").sub(str(demo.get_path_to(b)), "@", true), b.get_index()]


func input_name(e: InputEvent) -> String:
	var up: bool = (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and not e.is_pressed()
	var what := OS.get_keycode_string(e.keycode) if e is InputEventKey else e.as_text()
	return what + (" at %s" % e.position if e is InputEventMouseButton else "") + (" (release)" if up else "")


## What one input did to the opening. Returns the demo for the next input: the same one if the
## opening plays on, otherwise a fresh one.
func after_opening_input(demo: Node, label: String, found: Dictionary) -> Node:
	found.tried += 1
	demo._process(0.05)
	demo.consoles.cancel_walk()
	if demo.consoles.focused != "":
		demo.consoles.leave()
	if demo.navigation_window != null and demo.navigation_window.visible:
		demo.close_navigation()
	demo._process(0.05) # a console holds the opening while it is open; closed, it plays on
	demo.journey_tick()
	var playing := opening_playing(demo)
	if not playing: # this demo is dropped: let everything the press queued go out first
		for i in 3:
			demo._process(0.05)
			demo.journey_tick()
	# A choice queued during the opening leaves on the escape's own heartbeat, marked "tick", and one
	# queued in the map waits there unsent. Neither says "player", so both are looked for here.
	var sent: Array = []
	var own: Array = []
	for entry: Dictionary in demo.journey_sim.sent_log:
		for i: Dictionary in entry.intents:
			if entry.source == "tour" and i.get("k", "") in OPENING_OWN:
				own.append(i.get("k", ""))
			else:
				sent.append(i)
	sent.append_array(demo.journey_map._queue)
	demo.journey_sim.sent_log.clear()
	if not sent.is_empty():
		found.decided.append([label, sent])
	if not opening_active(demo):
		if not label in OPENING_SKIPS + OPENING_STEPS:
			found.ended.append([label, "player intents %d" % sent.size(), "own %s" % [own]])
	elif not playing:
		found.stopped.append(label)
	if playing and sent.is_empty():
		return demo
	demo.queue_free()
	await process_frame
	return await opening_demo()


## A tour plan intent's target is the next leg of the itinerary (by catalogue id or body).
const CREW_CONFIRMED := ["crew_offer", "crew_ask", "crew_start", "crew_relief", "crew_policy", "crew_orders", "crew_resume", "crew_reply"] # R2-CREW-CONSOLE-V2: every crew decision, the offer included, is confirmed
func sweep_crew() -> void:
	var demo: Node = await new_demo()
	var sim := session(demo)
	check("NT3 the live game has the crew aboard (R2-CREW C4)", sim != null and not sim.crew.is_empty())
	if sim == null or sim.crew.is_empty():
		return
	# A real hold: hands-on auto-run escalates the medic's stress within a few crew days.
	sim.send([SimBridge.crew_intent("crew_orders", {"command": "orders", "preset": "hands_on"})], 0.0)
	sim.send([], 3.0 / 365.25 + 0.000001)
	sim.drain() # the live demo pipelines heartbeats (performance pass): take this one's reply
	check("NT3 a crew hold is open", not (sim.crew.get("holds", []) as Array).is_empty())
	var c: ShipConsoles = demo.consoles
	c.go_to("voyage")
	c.use("voyage", "open")
	check("NT3 the Voyage console says the hold needs you at the Crew console", c.crew_summary != null and c.crew_summary.text.begins_with("Needs you at the Crew console:"))
	c.go_to("crew") # crew-work W1: the Crew page lives on its own console
	c.use("crew", "open")
	var page: CrewConsole = c.crew_console
	var held_id := str(sim.crew.holds[0].get("actor", "")) if not (sim.crew.get("holds", []) as Array).is_empty() else ""
	# It opens on the situations view (Wave 9 W9-4): the held person's card is there, and one press of
	# any of its buttons decides nothing (D-228 A). Each is found again by name: a press may rebuild the deck.
	var bad: Array = []
	check("NT3 the Crew console opens on the situations view with a card for the held person", page != null and page.active_view == "decisions" and page.decision_cards != null and page.decision_cards.get_situations().any(func(s: Dictionary) -> bool:
		var sid := str(s.id)
		return (sid.begins_with("hold_") or sid.begins_with("concern_")) and str(s.candidates[0].id) == held_id and page.find_child("SituationCard_" + sid, true, false) != null and not (page.find_child("Assign_%s_%s" % [sid, held_id], true, false) as Button).disabled))
	var names: Array = page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.disabled).map(func(b: Button) -> String: return str(b.name)) if page != null else []
	var armed_first := 0
	for n: String in names:
		if page.active_view != "decisions": page.show_decisions_view()
		page.armed = ""
		sim.queued.clear()
		var b := page.find_child(n, true, false) as Button
		if b == null or b.disabled:
			bad.append([n, "not there to press"])
			continue
		b.pressed.emit()
		if n.begins_with("Assign_") and page.armed != "": armed_first += 1
		for i: Dictionary in sim.queued:
			if CREW_CONFIRMED.has(i.get("k", "")):
				bad.append([n, i["k"]])
	sim.queued.clear()
	var assigns := names.filter(func(n: String) -> bool: return n.begins_with("Assign_")).size()
	check("NT3 %d situations buttons pressed once each; %d of %d Assign buttons armed a confirm" % [names.size(), armed_first, assigns], names.size() >= 10 and assigns >= 6 and armed_first == assigns)
	if page != null:
		if page.active_view != "decisions": page.show_decisions_view()
		# Esc and B at the ship back out of an armed Assign and do not step back from the console.
		for key: bool in [true, false]:
			var back: InputEvent = InputEventKey.new() if key else InputEventJoypadButton.new()
			if key: (back as InputEventKey).physical_keycode = KEY_ESCAPE
			else: (back as InputEventJoypadButton).button_index = JOY_BUTTON_B
			back.set("pressed", true)
			page.armed = ""
			var assign := page.find_children("Assign_*", "Button", true, false).filter(func(b: Button) -> bool: return not b.disabled)[0] as Button
			assign.pressed.emit()
			var was := page.armed != "" and assign.text.begins_with("Confirm: ")
			demo._unhandled_input(back)
			check("NT3 %s disarms Assign and stays at the Crew console" % ("Esc" if key else "B"), was and page.armed == "" and not assign.text.begins_with("Confirm: ") and c.focused == "crew" and page.active_view == "decisions" and sim.queued.is_empty())
		page.armed = ""
		(page.find_child("Tab_Roster", true, false) as Button).pressed.emit()
	var quick := page.find_child("Quick_" + held_id, true, false) as Button if page != null else null
	check("NT3 the Crew console shows the held row", page != null and held_id != "" and page.find_child("Member_" + held_id, true, false) != null and quick != null and quick.text == "Resume ▸")
	var pressed := 0
	var ids: Array = [""] + sim.crew.members.map(func(m): return str(m.id))
	for who in ids: # the board, then each member's call
		if page == null: break
		if who != "": page.press("call:" + who)
		for b in page.find_children("*", "Button", true, false):
			if not is_instance_valid(b) or (b as Button).disabled or str(b.name) == "EndCall": continue
			sim.queued.clear()
			page.armed = ""
			(b as Button).pressed.emit()
			pressed += 1
			for i: Dictionary in sim.queued:
				if CREW_CONFIRMED.has(i.get("k", "")):
					bad.append([str(b.name), i["k"]])
			if page.call_id != who and who != "": page.press("call:" + who)
		page.armed = ""
	sim.queued.clear()
	check("NT3 %d Crew console buttons pressed once each, on the board and in every call" % pressed, pressed >= 20)
	check("NT3 no crew decision on one press, the offer included %s" % [bad.slice(0, 3)], bad.is_empty())
	# NT5 (R2-CREW-CONSOLE-V2 AC10): the board, a call and a hold left for 600 s of fake time with the
	# sim ticking: nothing closes and nothing is decided.
	page.end_call()
	page.press("call:" + held_id)
	sim.record_sent = true
	sim.sent_log.clear()
	demo.journey_auto_tick = true
	step(demo, 600.0, 1.0)
	demo.journey_auto_tick = false
	check("NT5 600 s later the Crew console and the held call are still open", c.focused == "crew" and page.call_id == held_id and page.find_child("HoldBanner", true, false) != null)
	check("NT5 nothing was decided on the timer", sim.sent_log.all(func(e: Dictionary) -> bool: return e.source == "tick" and not e.intents.any(func(i): return str(i.get("k", "")).begins_with("crew_"))))
	c.leave()
	demo.queue_free()
	await process_frame


func _is_next_leg(tour, intent: Dictionary) -> bool:
	if tour == null:
		return false
	var next: Dictionary = tour.itinerary[tour.pending_index] if tour.pending_index >= 0 else tour.itinerary[mini(tour.leg_index + 1, tour.itinerary.size() - 1)]
	var t: Dictionary = intent.get("target", {}) if intent.get("target") is Dictionary else {}
	return str(t.get("id", intent.get("body", ""))) == str(next.id) or str(intent.get("body", "")) == str(next.id)


func test_no_deadlines() -> void:
	var demo: Node = await new_demo()
	var c: ShipConsoles = demo.consoles
	demo.journey_sim.record_sent = true
	c.go_to("navigation")
	c.use("navigation", "open")
	demo.journey_tick()
	demo.journey_sim.sent_log.clear()
	demo.journey_auto_tick = true # the sim keeps its normal host tick (D-12)
	check("NT2 setup: the commit dialog is open at the helm", demo.journey_map.open_commit_dialog())
	var tick0: int = demo.journey_sim.world.tick
	step(demo, 600.0, 1.0)
	check("NT2 600 s later: the dialog, the helm and the plan are unchanged", demo.journey_map.dialog.visible and c.focused == "navigation" and demo.journey_map.journey_state() == "planned")
	check("NT2 the sim kept its host tick (%d ticks)" % (demo.journey_sim.world.tick - tick0), demo.journey_sim.world.tick > tick0)
	check("NT2 nothing was decided on the timer", demo.journey_sim.sent_log.all(func(e: Dictionary) -> bool: return e.source == "tick"))
	demo.journey_map.close_commit_dialog()
	c.leave()
	step(demo, 0.7)
	demo.journey_auto_tick = false
	c.go_to("voyage")
	c.use("voyage", "open")
	c.set_confirm_mode("twice")
	var b: Button = c.panel_body.find_child("Confirm_begin", true, false)
	b.button_down.emit()
	step(demo, 600.0, 5.0)
	check("NT2 an armed press-twice confirm and its panel survive 600 s; nothing starts", c.confirm_armed() and c.focused == "voyage" and demo.solar_tour == null)
	c.set_confirm_mode("hold")
	b = c.panel_body.find_child("Confirm_begin", true, false)
	step(demo, 600.0, 5.0)
	check("NT2 an open panel with an unpressed hold survives 600 s; nothing starts", c.focused == "voyage" and demo.solar_tour == null)
	demo.queue_free()
	await process_frame


## NT4 (R2-INTERLUDE I3, AC7): the crossing review is the player's to read. On the guided voyage's
## Alpha Centauri leg (an orders crew under critical_only, as the live game queues it), the Hold
## page and then every page of the finished crossing stay shown through 600 s of fake time with the
## sim ticking: no page turns, nothing is dismissed, ship time does not move on.
const ReviewDrive := preload("res://tests/review_drive.gd")
func test_review_no_deadlines() -> void:
	var demo: Node = await new_demo({"crew": "orders"})
	check("NT4 setup: the guided voyage begins at the Voyage console", ReviewDrive.begin(demo, 4))
	var r: CrossingReview = demo.crossing_review
	var state := ReviewDrive.reach(demo, true)
	demo.journey_auto_tick = true # the sim keeps its normal host tick (D-12)
	check("NT4 setup: the crossing stopped for a hold (%s)" % state, state == "held")
	if state == "held":
		var tau0: float = demo.journey_sim.world.clock.tau
		step(demo, 600.0, 5.0)
		check("NT4 the Hold page survives 600 s; ship time waits (%s)" % r.current(), r.visible and r.current() == "hold" and demo.solar_tour.crew_held() and demo.journey_sim.world.clock.tau == tau0)
		demo.journey_auto_tick = false
		state = ReviewDrive.reach(demo, false)
		demo.journey_auto_tick = true
	check("NT4 setup: the crossing reached its review (%s)" % state, state == "crossed" and r.visible)
	if state != "crossed":
		demo.queue_free(); await process_frame; return
	var tau := float(demo.journey_sim.world.clock.tau)
	var card: CardInterlude = demo.solar_tour.interlude
	demo._process(0.05)
	# I3 polish (A3): the sim's phase reads braking at the boundary, but the player has not braked.
	check("NT4 no Braking notice while the review waits at the braking boundary (phase %s)" % demo.journey_sim.world.ship.phase,
		str(demo.journey_sim.world.ship.phase) == "braking" and not demo.ship_hud.has_card("notice") and not demo.ship_hud.all_text().contains(JourneyHud.BRAKE_NOTICE))
	var kept := []
	var ids: Array = r.page_ids() # taken once: a dismissed review rebuilds (or empties) its pages
	for i in ids.size():
		if not r.visible or demo.solar_tour.interlude != card:
			kept.append("%s: the review was gone before it" % ids[i])
			break
		r.go(i)
		step(demo, 600.0, 5.0)
		if not (r.visible and r.page == i and demo.solar_tour.interlude == card and not card.done()):
			kept.append(ids[i])
	check("NT4 every page of the review survives 600 s of fake time (%d pages) %s" % [ids.size(), kept], kept.is_empty() and ids.size() >= 3)
	check("NT4 ship time waits at the braking boundary while the review is read", float(demo.journey_sim.world.clock.tau) == tau)
	r.go(r.page_ids().size() - 1)
	r.key(KEY_ENTER)
	demo.journey_tick()
	demo._process(0.05)
	check("NT4 the last page's Brake ends the review and the leg brakes", demo.solar_tour.interlude == null and not r.visible)
	demo._process(0.05)
	check("NT4 the Braking notice shows once the player has braked", demo.ship_hud.has_card("notice") and demo.ship_hud.all_text().contains(JourneyHud.BRAKE_NOTICE))
	demo.queue_free()
	await process_frame
