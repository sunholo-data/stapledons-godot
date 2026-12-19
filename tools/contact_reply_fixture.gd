extends SceneTree
## W16-3 M2: records the Contact workspace's fixtures from the REAL sim at protocol 2.23 (never typed).
## Seed 7, free_nav, Sol -> Alpha Centauri with the real plan/commit/ticks. Each line of
## tests/fixtures/contact_reply/<case>.ndjson is one frame, a trim of the sim's own world:
##   {"case", "at", "refused", ["hello"], "world": {tick, clock, journey_state, ship_phase, contact, blueprints}}
## Cases: sol_standby (before the burn), en_route (cruising), orbital_reply (arrived at the target: decode,
## before-send, sent / not yet arrived, arrived with reply + reward + one reply event, duplicate refusal).
## Run: make contact-reply-fixture (rewrites the fixtures: review the diff). `-- --out=<dir>` redirects the
## output (the bridge test records twice and compares bytes).

const DEFAULT_OUT := "res://tests/fixtures/contact_reply"
const TARGET := {"index": 2, "id": "CNS5:3627", "pos": {"x": 3.094521, "y": -3.015404, "z": -0.051608}}
const PHI := 2.6466524123622457 # atanh(0.99)
const PAYLOAD := "efficiency_blueprint"
const TX := "tx1"

var sim: SimBridge
var failures := 0
var rows := {"sol_standby": [], "en_route": [], "orbital_reply": []}


func _initialize() -> void:
	_run.call_deferred()


func journey() -> Dictionary:
	return sim.world.get("journey", {})


func frame(case_name: String, at: String, with_hello := false) -> void:
	var civic: Dictionary = sim.civic if sim.civic is Dictionary else {}
	var town: Dictionary = civic.get("town", {})
	var row := {
		"case": case_name, "at": at, "refused": sim.last_refused.duplicate(true),
		"world": {
			"tick": sim.world.get("tick"), "clock": sim.world.get("clock"),
			"journey_state": journey().get("state"), "ship_phase": sim.world.get("ship", {}).get("phase"),
			"contact": (civic.get("contact", {}) as Dictionary).duplicate(true),
			"blueprints": (town.get("blueprints", {}) as Dictionary).get("discovered", []).duplicate(true),
		},
	}
	if with_hello:
		row["hello"] = sim.hello_reply.get("proto", {}).duplicate(true)
	rows[case_name].append(row)


func until(pred: Callable) -> bool:
	for i in 20000:
		if pred.call():
			return true
		if not sim.send([], 0.02):
			return false
	return pred.call()


func need(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL %s (%s %s)" % [what, sim.last_error, sim.last_refused])


func _out_dir() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			return a.substr(6)
	return ProjectSettings.globalize_path(DEFAULT_OUT)


func _run() -> void:
	sim = SimBridge.new()
	sim.want_minor = SimBridge.CHARTER_MINOR
	need(sim.start() and sim.new_game(7, "free_nav", false), "session")
	need(int(sim.hello_reply.get("proto", {}).get("minor", 0)) == SimBridge.CHARTER_MINOR, "hello minor is the charter minor")
	frame("sol_standby", "standby", true)
	need(sim.send([{"k": "plan", "target": TARGET, "cruise_phi": PHI}], 0.0), "plan")
	need(sim.send([{"k": "commit", "plan_id": int(journey().get("plan_id", -1))}], 0.0), "commit")
	need(until(func() -> bool: return str(sim.world.get("ship", {}).get("phase", "")) == "cruising"), "cruising")
	frame("en_route", "cruising", true)
	need(until(func() -> bool: return str(journey().get("state", "")) == "arrived"), "arrived")
	frame("orbital_reply", "arrived", true)
	for i in 9:
		need(sim.civic_contact_action(TARGET.id, "decode", "deep"), "decode")
	frame("orbital_reply", "before_send")
	need(sim.civic_contact_compose(TARGET.id, TX, [PAYLOAD]), "send")
	frame("orbital_reply", "sent")
	for i in 3:
		need(sim.send([], 1.0), "tick")
	frame("orbital_reply", "arrived_reply")
	need(sim.civic_contact_compose(TARGET.id, TX, [PAYLOAD]), "duplicate send")
	frame("orbital_reply", "duplicate_refused")
	sim.stop()

	var dir := _out_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var files := 0
	for case_name: String in rows:
		var lines := PackedStringArray()
		for r: Dictionary in rows[case_name]:
			lines.append(JSON.stringify(r))
		var f := FileAccess.open(dir.path_join(case_name + ".ndjson"), FileAccess.WRITE)
		if f == null:
			failures += 1
			print("FAIL write %s" % case_name)
			continue
		f.store_string("\n".join(lines) + "\n")
		f.close()
		files += 1
	print("contact-reply-fixture: %d files, %d failures" % [files, failures])
	quit(1 if failures else 0)
