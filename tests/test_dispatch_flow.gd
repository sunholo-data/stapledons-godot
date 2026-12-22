extends SceneTree
## The fixture supplies the ship. The captain can only use visible controls.
class RecordedShip extends SimBridge:
	var confirmed: Dictionary
	func civic_event_choice(event_id: String, choice_id: String, _dtau := 0.0) -> bool:
		var order: Dictionary = confirmed.events.last_order
		if event_id != order.event_id or choice_id != order.choice_id:
			return false
		civic = confirmed
		return true

var failures := 0
var checks := 0

func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok " if ok else "FAIL ") + label)

func _initialize() -> void:
	run.call_deferred()

func key(vp: SubViewport, code: Key) -> void:
	for pressed in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = pressed
		vp.push_input(k, true)

func click(vp: SubViewport, btn: Button) -> void:
	var point := btn.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	vp.push_input(motion, true)
	for pressed in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = pressed
		mouse.position = point
		vp.push_input(mouse, true)

func settle(vp: SubViewport, stage: String) -> void:
	for i in 5:
		await process_frame
	if OS.get_cmdline_user_args().has("--dispatch-capture"):
		await RenderingServer.frame_post_draw
		var path := "res://.godot/tmp/dispatch-%d-%s.png" % [vp.size.x, stage]
		check(path, vp.get_texture().get_image().save_png(path) == OK)

func run() -> void:
	var states: Array = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/tmp/dispatch-fixture.json"))
	for resolution in [Vector2i(1280,720), Vector2i(1440,900)]:
		var vp := SubViewport.new()
		vp.size = resolution
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var deck := VoyageEventDeck.new()
		vp.add_child(deck)
		var ship := RecordedShip.new()
		ship.civic = states[0]
		ship.confirmed = states[1]
		var relay := AiRelay.new()
		relay.mode = "live"
		relay.enabled = true
		# Capture only the outgoing intent. No service is attached.
		ship.ai_relay = relay
		deck.sync_civic(ship)
		check("A civic session cannot also author local arrival or fabrication orders",
			deck.announce_orbital_arrival("tau_ceti", "Tau Ceti").is_empty() and
			deck.announce_blueprint_completed("bp_lincos_correlator", "Correlator").is_empty())
		check("A new modal signals an order without covering the bridge", deck.has_pending_alert() and not deck.is_card_open())
		await settle(vp, "inbox")
		key(vp, KEY_F6)
		deck.complete_stream()
		await settle(vp, "choices")
		check("F6 opens the order", deck.is_card_open())
		if not deck.is_card_open():
			vp.free()
			continue
		var later := deck.find_child("DismissCardButton", true, false) as Button
		var record := deck.find_child("ChoiceButton_leave_diagnostics_open", true, false) as Button
		var area := Rect2(Vector2.ZERO, Vector2(vp.size))
		print("viewport ", resolution, " order ", record.get_global_rect())
		check("Cost and action visible", record.is_visible_in_tree() and area.encloses(record.get_global_rect()) and record.text.contains("content citizens"))
		var cover := ColorRect.new()
		cover.position = record.get_global_rect().position
		cover.size = record.size
		vp.add_child(cover)
		click(vp, record)
		check("A covered order cannot receive a click", deck.get_pending_decision_count() == 1)
		cover.free()
		click(vp, later)
		check("Defer without losing the order", not deck.is_card_open() and deck.get_pending_decision_count() == 1)
		key(vp, KEY_F6)
		await settle(vp, "return")
		deck.station_open = true
		key(vp, KEY_2)
		check("A station owns its number keys", deck.get_pending_decision_count() == 1)
		deck.station_open = false
		ship.civic = ship.civic.duplicate(true)
		ship.civic.events.pending[0].effects[1].content += 1
		key(vp, KEY_2)
		check("Changing terms require another confirmation", deck.get_pending_decision_count() == 1)
		ship.civic = states[0]
		deck.sync_civic(ship)
		await process_frame
		await process_frame
		if resolution.x == 1280:
			key(vp, KEY_2)
		else:
			click(vp, deck.find_child("ChoiceButton_leave_diagnostics_open", true, false))
		await settle(vp, "receipt")
		var queued := relay.take_intents()
		check("Only legal choices go to the director", queued.size() == 1 and queued[0].purpose == "director" and
			queued[0].entity_id == ship.confirmed.events.watch_key and
			queued[0].context.candidates == ["read_trace", "watch_debrief"])
		var heading := deck.find_child("EventChoicesHeading", true, false) as Label
		check("Recording acknowledged", heading != null and heading.text.contains("Order recorded") and deck.get_pending_decision_count() == 0)
		click(vp, deck.find_child("DismissCardButton", true, false))
		ship.civic = states[2 if resolution.x == 1280 else 3]
		deck.sync_civic(ship)
		key(vp, KEY_F6)
		deck.complete_stream()
		await settle(vp, "watch")
		var summary := deck.find_child("EventSummary", true, false) as Label
		check("Watch explains earlier order", summary != null and summary.is_visible_in_tree() and summary.text.contains("recorder"))
		vp.free()
	print("dispatch-flow: %d passed, %d failures" % [checks - failures, failures])
	quit(1 if failures else 0)
