extends SceneTree
## Exercise the same late heartbeat and ordered decision at both strategy speeds.
## Deadlines and reply fragmentation are covered independently by late-reply-test.
const FAKE := "res://tests/fixtures/fake_sim.py"
var failures := 0
var passed := 0

func check(result: bool, label: String) -> void:
	if result:
		passed += 1
	else:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	for pace in [1, 4]:
		for delay in [85, 250]:
			for baseline in [false, true]:
				var sim := SimBridge.new()
				run_trial(sim, pace, delay, baseline)
				sim.stop()
	print("voyage-transport: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)

func run_trial(sim: SimBridge, pace: int, delay: int, baseline: bool) -> void:
	var name := "%dx %dms %s" % [pace, delay, "control" if baseline else "poll"]
	sim.launch_override = {"bin":"python3", "args":[ProjectSettings.globalize_path(FAKE), "slow_step", "", str(delay)]}
	sim.pipelined = true
	sim.blocking_control = baseline
	sim.record_sent = true
	var receipt_ticks := []
	var weak: WeakRef = weakref(sim)
	sim.stepped.connect(func(_events): receipt_ticks.append(int(weak.get_ref().world.tick)))
	var opened := sim.start() and sim.new_game(7) and sim.send([], 0.125, true)
	check(opened and sim.in_flight(), name + " launched")
	if not opened:
		return
	var before := sim.world.duplicate(true)
	var queued := [{"k":"crew_order_probe"}]
	sim.queue(queued)
	var t := Time.get_ticks_usec()
	var result := SimBridge.DRAIN_LATE
	var worst := 0
	var slots := 0
	while result == SimBridge.DRAIN_LATE and Time.get_ticks_usec() - t < 1500000:
		var enter := Time.get_ticks_usec()
		result = sim.drain_tick()
		worst = maxi(worst, Time.get_ticks_usec() - enter)
		if result == SimBridge.DRAIN_LATE:
			slots += 1
			check(sim.world == before and sim.queued == queued and receipt_ticks.is_empty() and sim.sent_log.size() == 1, name + " nothing advanced")
			OS.delay_usec(50000 / pace)
	check(result == SimBridge.DRAIN_OK and receipt_ticks == [1], name + " single receipt")
	if baseline:
		check(slots == 0 and worst >= (delay - 20) * 1000, name + " blocking witness")
	else:
		check(slots > 0 and slots == sim.late_skips and worst < 50000, name + " returns before 50 ms")
	var commit := [{"k":"commit", "plan_id":1}]
	var start := Time.get_ticks_usec()
	var sent := sim.send(commit, 0.0, true)
	var decision := Time.get_ticks_usec() - start
	check(sent and receipt_ticks == [1, 2] and sim.sent_log.size() == 2 and sim.sent_log[1].intents == commit + queued, name + " no duplicate commit")
	check(sim.caller_refused().is_empty() and sim.queued_refused().size() == 1 and sim.crew.turn == 2, name + " queued refusal delivered")
	print("boundary ", name, " max_us=", worst, " late=", slots, " order_us=", decision)
