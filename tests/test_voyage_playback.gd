extends SceneTree
const Playback := preload("res://tools/voyage_playback.gd")
const Compare := preload("res://tools/voyage_compare.gd")
var passed := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		printerr("FAIL ", label)
		failures += 1

func _initialize() -> void:
	var prefix := PackedStringArray(['{"type":"hello","proto":{"major":2,"minor":21}}',
			'{"type":"state","status":"ok","tick":0,"full":true,"changes":{"test":0}}'])
	var body := PackedStringArray(['{"type":"state","tick":1,"status":"ok","changes":{"test":25},"events":[{"k":"report"}]}'])
	var ref := {"initial":Compare.digest(prefix), "replies":Compare.digest(body), "ticks":1, "seed":42}
	var tape := prefix + body
	var worlds := []
	for raw in [false, true]:
		var sim := Playback.SnapshotBridge.new()
		check(sim.read_snapshots(tape, ref, raw), "accept authentic fixture")
		check(sim.start() and sim._pid == -1, "no live simulation")
		check(not sim.new_game(8, "free_nav"), "reject different world")
		check(sim.new_game(42, "free_nav") and sim.world.test == 0, "apply initial full state")
		check(sim.send([], 0.) and sim.last_events[0].k == "report" and sim.world.test == 25, "present tick, receipt and change")
		worlds.append(Compare.world_digest(sim))
		check(not sim.send([], 0.) and sim.world.tick == 1, "no synthetic tick after end")
	check(worlds[0] == worlds[1], "raw and decoded applications agree")
	var trial := Playback.SnapshotBridge.new()
	check(not trial.read_snapshots(prefix, ref, true), "reject truncated source")
	tape[2] = tape[2].replace("25", "26")
	check(not trial.read_snapshots(tape, ref, true), "reject altered source")
	tape[2] = body[0]
	tape[1] = tape[1].replace("true", "false")
	check(not trial.read_snapshots(tape, ref, false), "reject altered initial")
	print("voyage-playback-test: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)
