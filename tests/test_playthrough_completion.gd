extends SceneTree
## Completion is evidence of the escape prologue handoff, both player arrivals, and location-bound reads.
var passed := 0
var failures := 0
var contract: Script

func check(ok: bool, message: String) -> void:
	if ok: passed += 1
	else: failures += 1; print("FAIL " + message)

func world(target: String, state := "arrived", phase := "at_rest", tick := 40) -> Dictionary:
	return {"tick": tick, "journey": {"state": state, "plan": {"target": {"id": target}}}, "ship": {"phase": phase, "beta": 0.0}}

func recording(player_commits := 2, games := 1, prologue_commits := 1, finishes := 1,
		prologue_target: Variant = {"kind": "body", "id": "earth"}, scenario := "ergosphere_escape") -> Array:
	var rows: Array = []
	for i in games:
		var ng := {"v": 2, "type": "new_game"}
		if not scenario.is_empty(): ng["scenario"] = scenario
		rows.append(ng)
	if scenario == "ergosphere_escape":
		for i in prologue_commits:
			if prologue_target is Dictionary and not (prologue_target as Dictionary).is_empty():
				rows.append({"v": 2, "type": "input", "intents": [{"k": "plan", "target": prologue_target}]})
			rows.append({"v": 2, "type": "input", "intents": [{"k": "commit"}]})
		for i in finishes:
			rows.append({"v": 2, "type": "input", "intents": [{"k": "finish_escape_prologue"}]})
	for i in player_commits:
		rows.append({"v": 2, "type": "input", "intents": [{"k": "commit"}]})
	return rows

func recording_finish_after_first_player() -> Array:
	return [
		{"v": 2, "type": "new_game", "scenario": "ergosphere_escape"},
		{"v": 2, "type": "input", "intents": [{"k": "plan", "target": {"kind": "body", "id": "earth"}}]},
		{"v": 2, "type": "input", "intents": [{"k": "commit"}]},
		{"v": 2, "type": "input", "intents": [{"k": "plan", "target": {"kind": "star", "id": "CNS5:3627"}}]},
		{"v": 2, "type": "input", "intents": [{"k": "commit"}]},
		{"v": 2, "type": "input", "intents": [{"k": "finish_escape_prologue"}]},
		{"v": 2, "type": "input", "intents": [{"k": "plan", "target": {"kind": "star", "id": "Sol"}}]},
		{"v": 2, "type": "input", "intents": [{"k": "commit"}]},
	]

func read_at(target: String, what: String, tick: int) -> Dictionary:
	return {"type": "read", "what": what, "location": target, "tick": tick, "journey_state": "arrived", "phase": "at_rest"}

func journey(skip_phase := "", skip_arrival := "") -> RefCounted:
	var c: RefCounted = contract.new()
	for target in ["CNS5:3627", "Sol"]:
		for phase in ["boosting", "cruising", "braking"]:
			if target + "/" + phase != skip_phase: c.observe_world(world(target, "committed", phase))
		if target != skip_arrival: c.observe_world(world(target))
	return c

func reads(c: RefCounted, home_news := true, final_log := true) -> void:
	c.observe_event(read_at("CNS5:3627", "news", 10))
	if home_news: c.observe_event(read_at("Sol", "news", 30))
	if final_log: c.observe_event(read_at("Sol", "log", 40))

func _initialize() -> void:
	contract = load("res://tests/playthrough_completion.gd")
	check(contract != null, "completion contract exists")
	if contract != null:
		check(contract.target({"journey": {"plan": null}}) == "", "rest before first plan has no target")
		# Static commit-split helper: prologue vs guided/non-prologue sessions.
		var sp: Dictionary = contract.split_commits(recording())
		check(sp.get("has_prologue") == true and sp.get("prologue_commits") == 1 and sp.get("finishes") == 1 and sp.get("player_commits") == 2,
			"split_commits separates 1 prologue commit, 1 finish, and 2 player commits")
		var sg: Dictionary = contract.split_commits(recording(1, 1, 0, 0, {}, "solar_departure"))
		check(sg.get("has_prologue") == false and sg.get("prologue_commits") == 0 and sg.get("finishes") == 0 and sg.get("player_commits") == 1,
			"split_commits treats non-prologue (guided) commits as player commits with 0 prologue commits")
		var sp_only: Dictionary = contract.split_commits(recording(0, 1, 1, 0))
		check(sp_only.get("prologue_commits") == 1 and sp_only.get("player_commits") == 0,
			"split_commits never counts an unfinished prologue commit as a player commit")
		# Accepted voyages.
		var c := journey(); reads(c)
		check(c.errors(recording(), world("Sol")).is_empty(), "complete voyage with prologue accepted")
		check(c.errors(recording(2, 1, 0, 0, {}, "sol"), world("Sol")).has("completion must start in the escape prologue"), "complete voyage that never opened the prologue rejected")
		# Rejected commit/prologue shapes.
		check(c.errors(recording(3), world("Sol")).has("completion exactly two player commits"), "extra player commit rejected")
		check(c.errors(recording(1), world("Sol")).has("completion exactly two player commits"), "missing player commit rejected")
		check(c.errors(recording(2, 1, 2, 1), world("Sol")).has("completion exactly one prologue commit"), "second prologue commit rejected")
		check(c.errors(recording(2, 1, 1, 0), world("Sol")).has("completion exactly one finish_escape_prologue"), "missing finish rejected")
		var late_finish_errs: Array = c.errors(recording_finish_after_first_player(), world("Sol"))
		check(late_finish_errs.has("completion exactly one prologue commit") and late_finish_errs.has("completion exactly two player commits"),
			"finish after first player commit rejected")
		check(c.errors(recording(2, 1, 1, 1, {"kind": "body", "id": "mars"}), world("Sol")).has("completion prologue leg must plan body earth"),
			"first leg planned to non-earth body rejected")
		check(c.errors(recording(2, 1, 1, 1, {"kind": "star", "id": "earth"}), world("Sol")).has("completion prologue leg must plan body earth"),
			"first leg planned to star instead of body rejected")
		check(c.errors(recording(2, 1, 1, 1, {}), world("Sol")).has("completion prologue leg must plan body earth"),
			"first leg committed without plan rejected")
		# Existing completion contract cases updated for the prologue recording shape.
		check(c.errors(recording(2, 2), world("Sol")).has("completion exactly one new_game"), "restart rejected")
		check(c.errors(recording(), world("Sol", "committed", "braking")).has("completion missing return to Sol at rest"), "unfinished return rejected")
		c = journey("", "Sol"); reads(c)
		check(c.errors(recording(), world("Sol")).has("completion missing observed arrival: Sol"), "unobserved return cannot pass from final snapshot")
		c = journey("Sol/cruising"); reads(c)
		check(c.errors(recording(), world("Sol")).has("completion missing phase: Sol/cruising"), "outbound phases cannot stand in for return phases")
		c = journey(); reads(c, false)
		check(c.errors(recording(), world("Sol")).has("completion missing home news"), "home news required")
		c = journey(); reads(c, true, false)
		check(c.errors(recording(), world("Sol")).has("completion missing final home log"), "home log required")
		c = journey(); c.observe_event(read_at("CNS5:3627", "news", 10)); c.observe_event(read_at("CNS5:3627", "news", 30)); c.observe_event(read_at("Sol", "log", 40))
		check(c.errors(recording(), world("Sol")).has("completion missing home news"), "duplicate away news cannot satisfy home read")
		c = journey(); c.observe_event(read_at("Sol", "news", 10)); c.observe_event(read_at("CNS5:3627", "news", 30)); c.observe_event(read_at("Sol", "log", 40))
		check(not c.errors(recording(), world("Sol")).is_empty(), "wrong read order rejected")
		c = journey(); reads(c); c.reads[1].tick = 5
		check(c.errors(recording(), world("Sol")).has("completion read ticks do not go backwards"), "stale read tick rejected")
		c = journey(); reads(c); c.reads[1].journey_state = "committed"
		check(c.errors(recording(), world("Sol")).has("completion missing home news"), "in-transit read cannot satisfy home read")
	print("playthrough-completion: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)
