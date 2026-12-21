extends RefCounted
## Test-only observer. Real sim snapshots establish phases/arrivals; console reads carry their location.
const TARGETS := ["CNS5:3627", "Sol"]
const PHASES := ["boosting", "cruising", "braking"]
var phases := {}
var arrivals := {}
var reads: Array = []

static func target(world: Dictionary) -> String:
	var plan: Variant = world.get("journey", {}).get("plan")
	return str(plan.get("target", {}).get("id", "")) if plan is Dictionary else ""

func observe_world(world: Dictionary) -> void:
	var id := target(world)
	if id not in TARGETS: return
	var state: String = world.get("journey", {}).get("state", "")
	var phase: String = world.get("ship", {}).get("phase", "")
	if state == "committed" and phase in PHASES:
		if not phases.has(id): phases[id] = []
		if phase not in phases[id]: phases[id].append(phase)
	if state == "arrived" and phase == "at_rest" and world.ship.get("beta", -1.0) == 0.0:
		arrivals[id] = true

func observe_event(row: Dictionary) -> void:
	if row.get("type") != "read": return
	var read := {}
	for key in ["what", "location", "tick", "journey_state", "phase"]: read[key] = row.get(key)
	reads.append(read)

static func split_commits(session: Array) -> Dictionary:
	var has_prologue := false
	for row: Dictionary in session:
		if row.get("type") == "new_game" and str(row.get("scenario", "")) == "ergosphere_escape":
			has_prologue = true
			break
	var prologue_commits := 0
	var finishes := 0
	var player_commits := 0
	var prologue_targets: Array = []
	var finish_after_player := false
	var finished := not has_prologue
	var last_plan_target: Dictionary = {}
	for row: Dictionary in session:
		if row.get("type") == "new_game":
			last_plan_target = {}
			continue
		if row.get("type") != "input":
			continue
		for intent: Dictionary in row.get("intents", []):
			var k := str(intent.get("k", ""))
			if k == "plan":
				var t: Variant = intent.get("target")
				last_plan_target = t.duplicate(true) if t is Dictionary else {}
			elif k == "cancel":
				last_plan_target = {}
			elif k == "finish_escape_prologue":
				finishes += 1
				if player_commits > 0:
					finish_after_player = true
				finished = true
				last_plan_target = {}
			elif k == "commit":
				if finished:
					player_commits += 1
				else:
					prologue_commits += 1
					prologue_targets.append(last_plan_target)
				last_plan_target = {}
	return {
		"has_prologue": has_prologue,
		"prologue_commits": prologue_commits,
		"finishes": finishes,
		"player_commits": player_commits,
		"prologue_targets": prologue_targets,
		"finish_after_player": finish_after_player,
	}

func errors(session: Array, final_world: Dictionary) -> Array[String]:
	var failures: Array[String] = []
	var games := 0
	for row: Dictionary in session:
		if row.get("type") == "new_game": games += 1
	if games != 1: failures.append("completion exactly one new_game")
	var split := split_commits(session)
	if split.has_prologue:
		if split.prologue_commits != 1:
			failures.append("completion exactly one prologue commit")
		if split.prologue_commits >= 1:
			var t0: Variant = split.prologue_targets[0]
			if not (t0 is Dictionary and str((t0 as Dictionary).get("kind", "")) == "body" and str((t0 as Dictionary).get("id", "")) == "earth"):
				failures.append("completion prologue leg must plan body earth")
		if split.finishes != 1:
			failures.append("completion exactly one finish_escape_prologue")
		if split.finish_after_player:
			failures.append("completion finish_escape_prologue before first player commit")
	else:
		if split.finishes != 0:
			failures.append("completion unexpected finish_escape_prologue")
	if split.player_commits != 2:
		failures.append("completion exactly two player commits")
	if target(final_world) != "Sol" or final_world.get("journey", {}).get("state") != "arrived" or final_world.get("ship", {}).get("phase") != "at_rest" or final_world.ship.get("beta", -1.0) != 0.0:
		failures.append("completion missing return to Sol at rest")
	for id: String in TARGETS:
		if not arrivals.has(id): failures.append("completion missing observed arrival: " + id)
		for phase: String in PHASES:
			if phase not in phases.get(id, []): failures.append("completion missing phase: " + id + "/" + phase)
	var expected := [["CNS5:3627", "news", "destination news"], ["Sol", "news", "home news"], ["Sol", "log", "final home log"]]
	var next := 0
	var previous_tick := -1
	for read: Dictionary in reads:
		if not read.tick is int and not read.tick is float:
			failures.append("completion read tick missing"); continue
		if int(read.tick) < previous_tick or int(read.tick) > int(final_world.get("tick", -1)):
			failures.append("completion read ticks do not go backwards")
		previous_tick = int(read.tick)
		if next < expected.size() and read.location == expected[next][0] and read.what == expected[next][1] and read.journey_state == "arrived" and read.phase == "at_rest": next += 1
	for i in range(next, expected.size()): failures.append("completion missing " + expected[i][2])
	return failures

func witness() -> Dictionary:
	return {"phases": phases, "arrivals": arrivals.keys(), "reads": reads}
