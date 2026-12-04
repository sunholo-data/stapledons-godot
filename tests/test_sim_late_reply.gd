extends SceneTree

const OK := 1
const LATE := 0
const FAIL := -1
const SLOT_US := 50000
const EXPIRY_US := 2000000
const SCRATCH := "res://.godot/tmp/late-reply"
var passed := 0
var failures := 0
var stepped := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	_arm("late_bound", _late_bound())
	_arm("late_timeout", _late_timeout())
	_arm("late_send_during_inflight", _late_send_during_inflight())
	_arm("late_map_boundary", _late_map_boundary())
	_arm("late_tour_boundary", _late_tour_boundary())
	print("sim-late-reply: %d passed, %d failures" % [passed, failures])
	quit(0 if failures == 0 else 1)


func _arm(label: String, detail: String) -> void:
	if detail.is_empty():
		passed += 1
		print("ok " + label)
	else:
		failures += 1
		print("FAIL %s: %s" % [label, detail])


func _start(b: SimBridge, mode: String, label: String, extra: Array = []) -> bool:
	b.pipelined = true
	b.record_sent = true
	b.record_path = SCRATCH.path_join(label + ".ndjson")
	var args := ["res://tests/fixtures/fake_sim.py", mode, ProjectSettings.globalize_path(b.record_path + ".child")]
	args[0] = ProjectSettings.globalize_path(args[0])
	args.append_array(extra)
	b.launch_override = {"bin": "python3", "args": args}
	stepped = 0
	b.stepped.connect(func(_events): stepped += 1)
	return b.start() and b.new_game(7)


func _done(b: SimBridge, detail: String = "") -> String:
	b.stop()
	return detail


func _wire(b: SimBridge, suffix: String = "") -> PackedStringArray:
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(b.record_path + suffix).split("\n", false):
		var msg = JSON.parse_string(line)
		if msg is Dictionary and msg.get("type") == "input":
			lines.append(line)
	return lines


func _wait_until(at: int) -> void:
	while Time.get_ticks_usec() < at:
		OS.delay_usec(clampi(at - Time.get_ticks_usec(), 1, 2000))


func _late_bound() -> String:
	var b := SimBridge.new()
	if not _start(b, "slow_step", "bound", [120]) or not b.send([], 0.125, true):
		return _done(b, "fixture start/send: " + b.last_error)
	if not b.has_method("drain_tick"):
		return _done(b, "drain_tick missing")
	var attempt := Time.get_ticks_usec()
	var original := b.world.duplicate(true)
	var journal := b.sent_log.duplicate(true)
	var wire := _wire(b)
	var pending: int = b.get("_inflight")
	var skips := 0
	var result := LATE
	while result == LATE and Time.get_ticks_usec() < attempt + 500000:
		var entry := Time.get_ticks_usec()
		result = b.call("drain_tick")
		var elapsed := Time.get_ticks_usec() - entry
		if result == LATE:
			skips += 1
			if elapsed > 10000 or b.get("_inflight") != pending or not b.in_flight() or b.world != original \
					or b.sent_log != journal or wire.size() != 1 or _wire(b) != wire or stepped != 0 \
					or b.get("late_skips") != skips or b.get("late_ms_total") != 50 * skips:
				return _done(b, "late poll changed state or counters (elapsed_us=%d, skips=%d)" % [elapsed, skips])
			_wait_until(attempt + skips * SLOT_US)
	if result != OK or skips == 0 or b.in_flight() or b.world.tick != 1 or stepped != 1 \
			or b.call("drain_tick") != OK or b.get("late_skips") != skips or b.get("late_ms_total") != 50 * skips:
		return _done(b, "expected a skip, one application and unchanged counters on success/idle")
	b.stop()
	b = SimBridge.new()
	if not _start(b, "slow_step", "blocking", [120]) or not b.send([], 0.125, true):
		return _done(b, "blocking control start/send: " + b.last_error)
	var entry := Time.get_ticks_usec()
	var applied := b.drain()
	var elapsed := Time.get_ticks_usec() - entry
	return _done(b, "" if applied and elapsed >= 100000 else "blocking drain elapsed_us=%d" % elapsed)


func _late_timeout() -> String:
	var b := SimBridge.new()
	if not _start(b, "silent_step", "timeout") or not b.send([], 0.125, true):
		return _done(b, "fixture start/send: " + b.last_error)
	if not b.has_method("drain_tick"):
		return _done(b, "drain_tick missing")
	var sent: int = b.get("_inflight_at") * 1000
	var boundary := sent
	while Time.get_ticks_usec() < sent + 3000000:
		_wait_until(boundary)
		var entry := Time.get_ticks_usec()
		var result: int = b.call("drain_tick")
		var returned := Time.get_ticks_usec()
		if result == FAIL or entry - sent >= EXPIRY_US and result != LATE:
			return _done(b, _timeout_result(b, result, sent, entry, returned))
		if result != LATE or returned - entry > 10000 or not b.in_flight():
			return _done(b, "pending poll result=%d elapsed_us=%d" % [result, returned - entry])
		boundary += SLOT_US
	return _done(b, "3000 ms wall bound")


func _timeout_result(b: SimBridge, result: int, sent: int, entry: int, returned: int) -> String:
	if result == FAIL and entry - sent >= EXPIRY_US and returned - sent <= 2500000 \
			and returned - entry <= 300000 and b.last_error == "step_timeout" \
			and not b.in_flight() and not OS.is_process_running(b.child_pid):
		return ""
	return "result=%d error=%s age_us=%d elapsed_us=%d child_alive=%s" % [
		result, b.last_error, returned - sent, returned - entry, OS.is_process_running(b.child_pid)]


func _late_send_during_inflight() -> String:
	var b := SimBridge.new()
	if not _start(b, "silent_step", "direct-send"):
		return _done(b, "fixture start: " + b.last_error)
	var sent := Time.get_ticks_usec()
	if not b.send([], 0.125, true):
		return _done(b, "heartbeat send: " + b.last_error)
	if b.has_method("drain_tick"):
		sent = b.get("_inflight_at") * 1000
	_wait_until(sent + 1900000)
	var entry := Time.get_ticks_usec()
	var accepted := b.send([{"k": "test"}], 0.25)
	var age := Time.get_ticks_usec() - sent
	var inputs := _wire(b, ".child").size()
	if accepted or b.last_error != "step_timeout" or entry - sent >= EXPIRY_US \
			or age < EXPIRY_US or age > 2500000 or inputs != 1:
		return _done(b, "direct send: entry_us=%d age_us=%d inputs=%d error=%s" % [
			entry - sent, age, inputs, b.last_error])
	b.stop()
	b = SimBridge.new()
	if not _start(b, "silent_step", "direct-new-game") or not b.send([], 0.125, true):
		return _done(b, "new_game control start/send: " + b.last_error)
	sent = b.get("_inflight_at") * 1000
	_wait_until(sent + 1900000)
	entry = Time.get_ticks_usec()
	accepted = b.new_game(8)
	age = Time.get_ticks_usec() - sent
	var written := FileAccess.get_file_as_string(b.record_path + ".child")
	if accepted or b.last_error != "step_timeout" or entry - sent >= EXPIRY_US \
			or age < EXPIRY_US or age > 2500000 or written.count('"type":"new_game"') != 1 \
			or _wire(b, ".child").size() != 1 or OS.is_process_running(b.child_pid):
		return _done(b, "new_game after heartbeat: entry_us=%d age_us=%d error=%s" % [
			entry - sent, age, b.last_error])
	return _done(b)


func _late_map_boundary() -> String:
	var b := SimBridge.new()
	if not _start(b, "slow_step", "map", [120]):
		return _done(b, "fixture start: " + b.last_error)
	b.world["params"] = {"cruise_phi_min": 0.1, "cruise_phi_max": 2.0, "cruise_phi_default": 0.5}
	b.world["journey"] = {"state": "idle"}
	var map := GalaxyMap.new()
	map.auto_tick = false
	root.add_child(map)
	map.attach(b)
	map.press_cancel()
	var actions := map._queue.duplicate(true)
	var before := b.world.duplicate(true)
	var detail := "heartbeat send or queued cancel missing"
	if not actions.is_empty() and b.send([], 0.125, true):
		var entry := Time.get_ticks_usec()
		var ok := map.tick()
		var elapsed := Time.get_ticks_usec() - entry
		if not ok or elapsed > 10000 or b.world != before or map._queue != actions \
				or _wire(b).size() != 1 or not b.last_error.is_empty() or not b.in_flight():
			detail = "tick=%s elapsed_us=%d world.tick=%s inputs=%d queue=%s" % [
				ok, elapsed, b.world.tick, _wire(b).size(), map._queue]
		else:
			var boundary := entry + SLOT_US
			while ok and b.world.tick == 0 and Time.get_ticks_usec() < entry + 1000000:
				_wait_until(boundary)
				ok = map.tick()
				boundary += SLOT_US
			detail = "" if ok and b.world.tick == 2 and not b.in_flight() \
					and map._queue.is_empty() and _wire(b).size() == 2 and b.sent_log[1].intents == actions \
					and b.last_error.is_empty() else "queued cancel did not advance (tick=%s error=%s)" % [b.world.tick, b.last_error]
	map.free()
	return _done(b, detail)


func _late_tour_boundary() -> String:
	var b := SimBridge.new()
	if not _start(b, "slow_step", "tour", [120]):
		return _done(b, "fixture start: " + b.last_error)
	var tour := preload("res://demos/solar_departure.gd").new()
	b.world["journey"] = {"state": "arrived"}
	b.world["solar_departure"] = {"legs": [{"kind": "body", "id": "earth"}, {"kind": "body", "id": "mars"}]}
	if not tour.attach(b, []) or not b.send([], 0.125, true):
		return _done(b, "tour attach or heartbeat send failed")
	tour.leg_index = 0
	tour.pending_index = 1
	tour.dwell_left = 3.0
	tour._arrival_pending = true
	var actions := [{"k": "test"}]
	b.queue(actions)
	var before := b.world.duplicate(true)
	var entry := Time.get_ticks_usec()
	var ok := tour.step()
	var elapsed := Time.get_ticks_usec() - entry
	if not ok or elapsed > 10000 or b.world != before or b.queued != actions or _wire(b).size() != 1 \
			or not b.in_flight() or not tour.failed.is_empty() or tour.dwell_left != 3.0 \
			or not tour._arrival_pending or tour.pending_index != 1:
		return _done(b, "step=%s elapsed_us=%d tick=%s inputs=%d dwell=%s pending=%d" % [
			ok, elapsed, b.world.tick, _wire(b).size(), tour.dwell_left, tour.pending_index])
	var boundary := entry + SLOT_US
	while ok and b.world.tick == 0 and Time.get_ticks_usec() < entry + 1000000:
		_wait_until(boundary)
		ok = tour.step()
		boundary += SLOT_US
	var progressed: bool = ok and b.world.tick == 2 and not b.in_flight() and not tour._arrival_pending \
			and tour.dwell_left == tour.DWELL_SECONDS and tour.pending_index == 1 and tour.failed.is_empty() \
			and b.queued.is_empty() and _wire(b).size() == 2 and b.sent_log[1].intents == actions
	return _done(b, "" if progressed else "queued decision and arrival did not progress (tick=%s error=%s)" % [b.world.tick, tour.failed])
