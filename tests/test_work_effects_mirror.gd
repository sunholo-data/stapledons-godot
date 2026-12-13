extends SceneTree
## Compare the live 2.22 work section with the Crew console's calculation.

const WORK_KEYS := [
	"course", "course_word", "leg_correction_pct", "drive", "drive_word", "gr_heat_multiplier",
	"drive_headroom_pct", "top_speed_allowed", "comms", "comms_word", "link_margin_pct",
	"messages_queued", "archive_score", "archive_word", "archive_integrity_gain", "passes",
]
const PASS_KEYS := ["navigation_prep", "drive_seal", "comms_calibration", "archive_integrity_pass"]

var passed := 0
var failures := 0


func check(label: String, ok: bool) -> bool:
	if ok:
		passed += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])
	return ok


func has_keys(value: Variant, keys: Array) -> bool:
	return value is Dictionary and value.size() == keys.size() and value.has_all(keys)


func same_value(actual: Variant, expected: Variant) -> bool:
	match typeof(expected):
		TYPE_INT:
			# Godot decodes wire numbers as floats. A fraction must still fail an integer check.
			return (actual is int or actual is float) and actual == expected
		TYPE_FLOAT:
			return (actual is int or actual is float) and absf(actual - expected) <= 1e-9
		_:
			return typeof(actual) == typeof(expected) and actual == expected


func compare(b: SimBridge, label: String, archived := false) -> void:
	var actual: Variant = b.world.get("work")
	if not check("%s full work section" % label, has_keys(actual, WORK_KEYS)):
		return
	if not check("%s passes key set" % label, has_keys(actual["passes"], PASS_KEYS)):
		return
	var expected := CrewConsole.compute_work_effects(b.crew)
	if archived:
		check("archived passes no longer visible in crew.done",
			expected["passes"].values() == [0, 0, 0, 0])
		# All passes completed by day 5 and compacted by day 35. At day 36, decay is 2.
		expected.merge({
			"course": 78, "course_word": "steady", "leg_correction_pct": 0.125,
			"drive": 78, "drive_word": "nominal", "gr_heat_multiplier": 0.8133333333333334,
			"drive_headroom_pct": 18, "comms": 78, "comms_word": "clear", "link_margin_pct": 23,
			"messages_queued": 1, "archive_score": 80, "archive_word": "intact", "archive_integrity_gain": 12,
			"passes": {"navigation_prep": 1, "drive_seal": 1, "comms_calibration": 1, "archive_integrity_pass": 1},
		}, true)
	for key in WORK_KEYS:
		if key == "passes":
			for recipe in PASS_KEYS:
				check("%s passes.%s" % [label, recipe], same_value(actual[key][recipe], expected[key][recipe]))
		else:
			check("%s %s" % [label, key], same_value(actual[key], expected[key]))


func open_game(b: SimBridge, minor: int, captaincy: String) -> bool:
	b.want_minor = minor
	var started := b.start()
	if not check("2.%d handshake (%s) %s" % [minor, captaincy, b.last_error], started):
		return false
	if not check("negotiated 2.%d" % minor, int(b.hello_reply["proto"]["minor"]) == minor):
		return false
	var opened := b.new_game(2, "sol", false, {}, "", captaincy)
	return check("2.%d new game (%s) %s" % [minor, captaincy, b.last_error], opened)


func start_job(b: SimBridge, role: String) -> bool:
	var task := "mirror-" + role
	var sent := b.send([
		SimBridge.crew_intent("crew_offer", {"command": "offer", "worker": role, "recipe": "work_" + role, "id": task}),
		SimBridge.crew_intent("crew_start", {"command": "start_task", "task": task}, {"as": "orders"}),
	], 0.0)
	return check("%s work started %s %s" % [role, b.last_error, b.last_refused], sent and b.last_refused.is_empty())


func stay(b: SimBridge, mode: String) -> bool:
	var sent := b.send([{"k": "stay_a_while", "mode": mode}], 0.0)
	return check("%s stay accepted %s %s" % [mode, b.last_error, b.last_refused], sent and b.last_refused.is_empty())


func check_current(b: SimBridge) -> void:
	compare(b, "mirror")
	if not start_job(b, "pilot") or not start_job(b, "medic") or not stay(b, "until_done"):
		return
	if not start_job(b, "engineer") or not start_job(b, "analyst") or not stay(b, "until_done"):
		return
	var completed := CrewConsole.compute_work_effects(b.crew)
	check("all four recipes completed by day 5",
		completed["passes"].values() == [1, 1, 1, 1] and int(b.crew["turn"]) == 5)
	check("completion writes a work delta", b.state["changes"].has("work"))
	compare(b, "completed")
	for i in range(2):
		if not stay(b, "one_week"):
			return
	check("day 19 decay writes a work delta", int(b.crew["turn"]) == 19 and b.state["changes"].has("work"))
	compare(b, "decayed")
	for i in range(2):
		if not stay(b, "one_week"):
			return
	for i in range(3):
		if not stay(b, "one_day"):
			return
	check("reached archive window at day 36", int(b.crew["turn"]) == 36)
	compare(b, "archived", true)


func _initialize() -> void:
	var current := SimBridge.new()
	if open_game(current, SimBridge.WORK_MINOR, "orders"):
		check_current(current)
	current.stop()

	var old := SimBridge.new()
	if open_game(old, SimBridge.REACH_MINOR, "orders"):
		check("2.20 crew game omits work", not old.crew.is_empty() and not old.world.has("work"))
	old.stop()

	var plain := SimBridge.new()
	if open_game(plain, SimBridge.WORK_MINOR, ""):
		check("2.22 game without crew omits work", plain.crew.is_empty() and not plain.world.has("work"))
	plain.stop()

	print("work-effects-mirror: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)
