extends Node
## Offline review of a forced incident. Only the simulator authors the branches.
class ReviewShip extends SimBridge:
	var node: Dictionary
	var result: Dictionary

	func load_watch(watch: Dictionary) -> void:
		node = watch
		civic = node.civic
		result = {}

	func civic_event_choice(event_id: String, choice_id: String, _dtau := 0.0) -> bool:
		if not result.is_empty() or not node.branches.has(choice_id):
			return false
		var candidate: Dictionary = node.branches[choice_id]
		var order: Dictionary = candidate.receipt.events.last_order
		if order.event_id != event_id or order.choice_id != choice_id:
			return false
		result = candidate
		civic = candidate.receipt
		return true

var ship := ReviewShip.new()
var first: Dictionary
var deck: VoyageEventDeck
var next_watch := Button.new()
var clock_label := Label.new()

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var root := get_tree().root
	var path := "res://runtime/dispatch-review.json" if OS.has_feature("template") else "res://.godot/tmp/dispatch-review.json"
	if not FileAccess.file_exists(path):
		push_error("Missing dispatch fixture. Run make dispatch-review-data before launching from source.")
		get_tree().quit(1)
		return
	first = JSON.parse_string(FileAccess.get_file_as_string(path))
	root.title = "Stapledon’s Voyage · Dispatch review"
	root.theme = StapledonTheme.theme()
	var sky := ColorRect.new()
	sky.color = Color("101b26")
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sky)
	clock_label.position = Vector2(26, 22)
	clock_label.theme_type_variation = "HUDCaption"
	root.add_child(clock_label)
	next_watch.text = "Advance three ship years   ›"
	next_watch.theme_type_variation = "HUDSelected"
	next_watch.pressed.connect(advance)
	next_watch.visible = false
	root.add_child(next_watch)
	next_watch.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	deck = VoyageEventDeck.new()
	root.add_child(deck)
	deck.choice_selected.connect(on_choice)
	start_watch(first)
	print("dispatch-preview: %d orders ready" % first.branches.size())
	if OS.get_cmdline_user_args().has("--dispatch-check"):
		var paths := 0
		for a in first.branches:
			for b in first.branches[a].next.branches:
				if not deck.open_pending_alert() or deck.select_choice(a).is_empty() or not next_watch.visible:
					get_tree().quit(1)
					return
				advance()
				if not deck.open_pending_alert() or deck.select_choice(b).is_empty() or ship.result.next != null:
					get_tree().quit(1)
					return
				var summary := deck.find_child("EventSummary", true, false) as Label
				var outcome := str(ship.civic.events.order_summary)
				if summary == null or summary.text != outcome or outcome == ship.node.civic.events.active_modal.summary:
					get_tree().quit(1)
					return
				next_watch.pressed.emit()
				paths += 1
		print("dispatch-review: %d paths passed" % paths)
		get_tree().quit(0 if paths == 4 else 1)

func start_watch(watch: Dictionary) -> void:
	ship.load_watch(watch)
	clock_label.text = "BRIDGE    /    SHIP YEAR %.2f" % ship.civic.events.active_modal.ship_year
	next_watch.visible = false
	deck.sync_civic(ship)

func on_choice(_event_id: String, _choice_id: String, _action: String) -> void:
	next_watch.visible = true
	next_watch.text = "Advance three ship years   ›" if ship.result.next != null else "Replay from ship year 4   ↺"
	if ship.result.next == null:
		clock_label.text += "    /    WATCH COMPLETE"

func advance() -> void:
	if ship.result.is_empty():
		return
	deck.dismiss_card()
	if ship.result.next is Dictionary:
		start_watch(ship.result.next)
	else:
		deck.sync_civic(null)
		start_watch(first)
