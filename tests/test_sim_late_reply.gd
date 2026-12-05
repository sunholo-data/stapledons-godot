extends SceneTree

const OK := 1
const LATE := 0
const FAIL := -1
const SLOT_US := 50000
const POLL_FLOOR_US := 10000
const POLL_CEILING_US := 50000
const POLL_HARD_CAP_US := 80000
const EXPIRY_US := 2000000
const STIMULUS_LABEL := "stimulus"
const STIMULUS_PENDING_SAMPLES := 20
const STIMULUS_RELEASE_AGE_US := 1300000
const STIMULUS_APPLICATION_AGE_US := 1450000
const STALL_ATTEMPTS := 6
const MIN_BUDGET_US := 32000
const CALL_ENTRY_LIMIT_US := 300000
const SCRATCH := "res://.godot/tmp/late-reply"
const FIXTURE := "res://tests/fixtures/fake_sim.py"

class CountedBridge extends SimBridge:
	var completions := 0
	var release_path := ""
	var ready_path := ""
	var force_inconclusive := false
	var valid_control := false
	var ready := false
	var forced := false
	var a_read := 0
	var budget_us := 0
	var super_entries := 0
	var super_us := -1
	var completion_until := 0

	func complete_reply(allowance: int, until: int) -> SimBridge.ReplyPass:
		completions += 1
		if release_path.is_empty():
			return super(allowance, until)
		completion_until = until
		a_read = _line_bytes.size()
		var release := FileAccess.open(release_path, FileAccess.WRITE)
		release_path = ""
		if release != null:
			release.store_string("release")
			release.close()
		var setup_until := until - MIN_BUDGET_US
		while not FileAccess.file_exists(ready_path) and Time.get_ticks_usec() < setup_until:
			OS.delay_usec(100)
		ready = FileAccess.file_exists(ready_path)
		budget_us = until - Time.get_ticks_usec()
		var has_budget := ready and budget_us >= MIN_BUDGET_US
		forced = force_inconclusive and has_budget
		valid_control = has_budget and not forced
		if not valid_control:
			return SimBridge.ReplyPass.new()
		super_entries = 1
		var entry := Time.get_ticks_usec()
		var result := super(allowance, until)
		super_us = Time.get_ticks_usec() - entry
		return result


class ExitRaceBridge extends SimBridge:
	var release_path := ""
	var fired := 0
	var setup_error := ""

	func _child_running() -> bool:
		if release_path.is_empty():
			return OS.is_process_running(_pid)
		fired += 1
		var release := FileAccess.open(release_path, FileAccess.WRITE)
		release_path = ""
		if release == null:
			setup_error = "could not publish release"
			return OS.is_process_running(_pid)
		release.store_string("release")
		release.close()
		var until := Time.get_ticks_usec() + 2000000
		var running := OS.is_process_running(_pid)
		while running and Time.get_ticks_usec() < until:
			OS.delay_msec(1)
			running = OS.is_process_running(_pid)
		if running:
			setup_error = "child stayed live after release"
		return running


var passed := 0
var failures := 0
var stepped := 0
var wake_lateness: Array[int] = []
var bound_min_us := POLL_CEILING_US
var bound_max_us := POLL_FLOOR_US
var max_poll_elapsed_us := 0
var force_inconclusive := clampi(OS.get_environment("LATE_REPLY_FORCE_INCONCLUSIVE").to_int(), 0, STALL_ATTEMPTS)


class PollTiming:
	var exceedances := 0
	var needs_recovery := false
	var confirmed := 0

	func record_pending(elapsed_us: int, bound_us: int) -> bool:
		if elapsed_us < 0 or elapsed_us > POLL_HARD_CAP_US:
			return false
		if elapsed_us > bound_us:
			if exceedances > 0:
				return false
			exceedances += 1
			needs_recovery = true
		elif needs_recovery:
			needs_recovery = false
			confirmed += 1
		return true

	func can_finish() -> bool:
		return not needs_recovery


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	ProjectSettings.set_setting("application/run/flush_stdout_on_print", true)
	print("late_poll_contract %d %d %d" % [POLL_FLOOR_US, POLL_CEILING_US, POLL_HARD_CAP_US])
	var stimulus_timing := PollTiming.new()
	var stream_timing := PollTiming.new()
	_arm("late_poll_stimulus", _late_poll_stimulus(stimulus_timing))
	_arm("late_stream_no_newline", _late_stream_no_newline(stream_timing))
	_arm("late_bound", _late_bound())
	_arm("late_timeout", _late_timeout())
	_arm("late_send_during_inflight", _late_send_during_inflight())
	_arm("late_map_boundary", _late_map_boundary())
	_arm("late_tour_boundary", _late_tour_boundary())
	_arm("late_order_identity", _late_order_identity())
	_arm("late_child_exit", _late_child_exit())
	_arm("late_child_exit_race", _late_child_exit_race())
	_arm("late_cleanup_cursor", _late_cleanup_cursor())
	_arm("late_partial_reply", _late_partial_reply())
	print("late-reply stimulus: samples=%d q90_us=%d max_us=%d bound_min_us=%d bound_max_us=%d force_inconclusive=%d" % [
		wake_lateness.size(), _q90(wake_lateness), wake_lateness.max() if not wake_lateness.is_empty() else 0,
		bound_min_us, bound_max_us, force_inconclusive])
	print("late_poll tolerated=%d max_elapsed_us=%d" % [
		stimulus_timing.confirmed + stream_timing.confirmed, max_poll_elapsed_us])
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
	var args := [ProjectSettings.globalize_path(FIXTURE), mode, ProjectSettings.globalize_path(b.record_path + ".child")]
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


func _wait_until(at: int) -> int:
	var now := Time.get_ticks_usec()
	if now >= at:
		return 0
	while now < at:
		OS.delay_usec(mini(at - now, 2000))
		now = Time.get_ticks_usec()
	var late := now - at
	wake_lateness.append(late)
	return late


func _q90(samples: Array[int]) -> int:
	if samples.is_empty():
		return 0
	var ordered := samples.duplicate()
	ordered.sort()
	return ordered[ceili(0.9 * ordered.size()) - 1]


func _bounded_lateness(local_late: int, q90: int) -> int:
	return clampi(2 * maxi(local_late, q90), POLL_FLOOR_US, POLL_CEILING_US)


func _poll_bound(local_late: int) -> int:
	var bound := _bounded_lateness(local_late, _q90(wake_lateness))
	bound_min_us = mini(bound_min_us, bound)
	bound_max_us = maxi(bound_max_us, bound)
	return bound


func _fixed_poll_policy() -> String:
	var timing := PollTiming.new()
	if not timing.record_pending(56478, 32222) or timing.confirmed != 0 \
			or not timing.record_pending(2100, 32222) or timing.confirmed != 1 or not timing.can_finish():
		return "56,478 us did not recover within the next poll's 32,222 us bound"
	timing = PollTiming.new()
	if not timing.record_pending(60000, 50000) or timing.record_pending(60000, 50000):
		return "accepted a consecutive second 60,000 us exceedance"
	timing = PollTiming.new()
	if not timing.record_pending(60000, 50000) or not timing.record_pending(1, 10000) \
			or timing.record_pending(60000, 50000):
		return "accepted a second 60,000 us exceedance after recovery"
	timing = PollTiming.new()
	if not timing.record_pending(80000, 50000) or not timing.record_pending(10000, 10000) \
			or timing.confirmed != 1 or not timing.can_finish():
		return "80,000 us did not recover"
	timing = PollTiming.new()
	if timing.record_pending(80001, 50000):
		return "accepted 80,001 us"
	timing = PollTiming.new()
	if not timing.record_pending(60000, 50000) or timing.can_finish():
		return "allowed terminal state before recovery"
	return ""


func _next_stimulus_boundary(sent: int, now: int) -> int:
	return now + SLOT_US - posmod(now - sent, SLOT_US)


func _late_poll_stimulus(timing: PollTiming) -> String:
	var policy := _fixed_poll_policy()
	if not policy.is_empty():
		return "fixed-input poll policy: " + policy
	if _next_stimulus_boundary(0, 1299999) != 1300000:
		return "fixed-input application schedule: 1,299,999 us must advance to 1,300,000 us"
	if _next_stimulus_boundary(0, 1300000) != 1350000:
		return "fixed-input application schedule: 1,300,000 us must advance to 1,350,000 us"
	var samples: Array[int] = [11, 6, 8, 2, 9, 4, 10, 5, 1, 7, 3]
	var empty: Array[int] = []
	if _q90(samples) != 10 or samples[0] != 11 or _q90(empty) != 0 \
			or _bounded_lateness(0, 0) != POLL_FLOOR_US \
			or _bounded_lateness(3000000, 0) != POLL_CEILING_US \
			or _bounded_lateness(6000, 9000) != clampi(18000, POLL_FLOOR_US, POLL_CEILING_US):
		return "fixed-input wake bound or nearest-rank Q90 failed"
	var sample_count := wake_lateness.size()
	if _wait_until(Time.get_ticks_usec()) != 0 or wake_lateness.size() != sample_count:
		return "a no-sleep boundary added a lateness sample"
	var marker := ProjectSettings.globalize_path(SCRATCH.path_join(STIMULUS_LABEL + ".ndjson.ready"))
	var markers: Array[String] = [marker, marker + ".tmp", marker + ".release"]
	if not _clear_markers(markers):
		return "could not clear stimulus fixture markers"
	var b := SimBridge.new()
	var detail := _stimulus_result(b, marker, timing)
	b.stop()
	if not _clear_markers(markers):
		return "could not clear stimulus fixture markers (%s)" % detail
	return detail


func _stimulus_result(b: SimBridge, marker: String, timing: PollTiming) -> String:
	if not _start(b, "stimulus_step", STIMULUS_LABEL, [marker]) or not b.send([], 0.125, true):
		return "fixture start/send: " + b.last_error
	if marker != ProjectSettings.globalize_path(b.record_path + ".ready"):
		return "stimulus fixture marker does not match the record path"
	var sent := b._inflight_at * 1000
	var expiry := sent + EXPIRY_US
	var sample_count := wake_lateness.size()
	var first_poll := true
	while wake_lateness.size() - sample_count < STIMULUS_PENDING_SAMPLES:
		var boundary := _next_stimulus_boundary(sent, Time.get_ticks_usec())
		if boundary >= expiry:
			break
		var late := _wait_until(boundary)
		var bound := _poll_bound(late)
		var entry := Time.get_ticks_usec()
		if first_poll and entry - sent > (EXPIRY_US >> 1):
			return "first poll lacks blocking witness age_us=%d" % (entry - sent)
		if entry >= expiry:
			break
		first_poll = false
		var result := b.drain_tick()
		var elapsed := Time.get_ticks_usec() - entry
		max_poll_elapsed_us = maxi(max_poll_elapsed_us, elapsed)
		var prior_exceedances := timing.exceedances
		if result != LATE or not b.in_flight() or b.world.tick != 0 or stepped != 0 \
				or not timing.record_pending(elapsed, bound):
			return "pending poll result=%d elapsed_us=%d bound_us=%d late_us=%d prior_exceedances=%d" % [
				result, elapsed, bound, late, prior_exceedances]
	var pending_samples := wake_lateness.size() - sample_count
	if pending_samples != STIMULUS_PENDING_SAMPLES or first_poll:
		if not timing.can_finish():
			return "unconfirmed pending poll recovery"
		return "fixture pending samples=%d expected=%d" % [pending_samples, STIMULUS_PENDING_SAMPLES]

	var release_entry_us := Time.get_ticks_usec()
	if release_entry_us - sent > STIMULUS_RELEASE_AGE_US:
		return "fixture release age_us=%d limit_us=%d" % [release_entry_us - sent, STIMULUS_RELEASE_AGE_US]
	var release := FileAccess.open(marker + ".release", FileAccess.WRITE)
	if release == null:
		return "could not publish stimulus fixture release"
	release.store_string("release")
	release.close()
	var release_us := Time.get_ticks_usec()
	if release_us - sent > STIMULUS_RELEASE_AGE_US:
		return "fixture release age_us=%d limit_us=%d" % [release_us - sent, STIMULUS_RELEASE_AGE_US]

	var ready := _marker(marker, expiry, 1000)
	var ready_seen_us := Time.get_ticks_usec()
	if ready.is_empty() or ready_seen_us >= expiry:
		return "fixture readiness missing"
	var application_due_us := _next_stimulus_boundary(sent, ready_seen_us)
	if application_due_us >= expiry:
		return "application boundary at expiry"
	var deadline_us := sent + STIMULUS_APPLICATION_AGE_US
	var late := _wait_until(application_due_us)
	var bound := _poll_bound(late)
	var entry := Time.get_ticks_usec()
	if entry < application_due_us or entry >= deadline_us:
		return "application missed boundary due_us=%d entry_us=%d deadline_us=%d" % [
			application_due_us - sent, entry - sent, deadline_us - sent]
	var result := b.drain_tick()
	var application_returned_us := Time.get_ticks_usec()
	var elapsed := application_returned_us - entry
	max_poll_elapsed_us = maxi(max_poll_elapsed_us, elapsed)
	if result != OK or b.world.tick != 1 or stepped != 1 or b.in_flight():
		return ("application ready boundary result=%d release_us=%d ready_us=%d due_us=%d "
			+ "entry_us=%d tick=%s stepped=%d inflight=%s") % [
			result, release_us - sent, ready_seen_us - sent, application_due_us - sent, entry - sent,
			b.world.tick, stepped, b.in_flight()]
	if application_returned_us > deadline_us:
		return "application deadline returned_us=%d deadline_us=%d" % [
			application_returned_us - sent, deadline_us - sent]
	if elapsed < 0 or elapsed > bound or not timing.record_pending(elapsed, bound):
		return "application poll elapsed_us=%d bound_us=%d" % [elapsed, bound]
	print(("late_poll application: release_us=%d ready_us=%d due_us=%d entry_us=%d "
		+ "bound_us=%d deadline_us=%d returned_us=%d samples=%d") % [
		release_us - sent, ready_seen_us - sent, application_due_us - sent, entry - sent, bound,
		deadline_us - sent, application_returned_us - sent, pending_samples])
	return ""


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
	var late := 0
	while result == LATE and Time.get_ticks_usec() < attempt + 500000:
		var bound := _poll_bound(late)
		var entry := Time.get_ticks_usec()
		result = b.call("drain_tick")
		var elapsed := Time.get_ticks_usec() - entry
		if result == LATE:
			skips += 1
			if elapsed > bound or b.get("_inflight") != pending or not b.in_flight() or b.world != original \
					or b.sent_log != journal or wire.size() != 1 or _wire(b) != wire or stepped != 0 \
					or b.get("late_skips") != skips or b.get("late_ms_total") != 50 * skips:
				return _done(b, "late poll changed state or counters (elapsed_us=%d skips=%d bound_us=%d late_us=%d)" % [
					elapsed, skips, bound, late])
			late = _wait_until(attempt + skips * SLOT_US)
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
	var first_poll := true
	var boundary := sent
	while Time.get_ticks_usec() < sent + 3000000:
		var late := _wait_until(boundary)
		var bound := _poll_bound(late)
		var entry := Time.get_ticks_usec()
		if first_poll and entry - sent > (EXPIRY_US >> 1):
			return _done(b, "first poll lacks blocking witness age_us=%d" % (entry - sent))
		first_poll = false
		var result: int = b.call("drain_tick")
		var returned := Time.get_ticks_usec()
		if result == FAIL or entry - sent >= EXPIRY_US and result != LATE:
			return _done(b, _timeout_result(b, result, sent, entry, returned))
		if result != LATE or returned - entry > bound or not b.in_flight():
			return _done(b, "pending poll result=%d elapsed_us=%d bound_us=%d late_us=%d" % [
				result, returned - entry, bound, late])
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
	_wait_until(sent + EXPIRY_US - clampi(4 * _q90(wake_lateness), 100000, 500000))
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
	_wait_until(sent + EXPIRY_US - clampi(4 * _q90(wake_lateness), 100000, 500000))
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
		var bound := _poll_bound(0)
		var entry := Time.get_ticks_usec()
		var ok := map.tick()
		var elapsed := Time.get_ticks_usec() - entry
		if not ok or elapsed > bound or b.world != before or map._queue != actions \
				or _wire(b).size() != 1 or not b.last_error.is_empty() or not b.in_flight():
			detail = "tick=%s elapsed_us=%d world.tick=%s inputs=%d queue=%s bound_us=%d late_us=0" % [
				ok, elapsed, b.world.tick, _wire(b).size(), map._queue, bound]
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
	var bound := _poll_bound(0)
	var entry := Time.get_ticks_usec()
	var ok := tour.step()
	var elapsed := Time.get_ticks_usec() - entry
	if not ok or elapsed > bound or b.world != before or b.queued != actions or _wire(b).size() != 1 \
			or not b.in_flight() or not tour.failed.is_empty() or tour.dwell_left != 3.0 \
			or not tour._arrival_pending or tour.pending_index != 1:
		return _done(b, "step=%s elapsed_us=%d tick=%s inputs=%d dwell=%s pending=%d bound_us=%d late_us=0" % [
			ok, elapsed, b.world.tick, _wire(b).size(), tour.dwell_left, tour.pending_index, bound])
	var boundary := entry + SLOT_US
	while ok and b.world.tick == 0 and Time.get_ticks_usec() < entry + 1000000:
		_wait_until(boundary)
		ok = tour.step()
		boundary += SLOT_US
	var progressed: bool = ok and b.world.tick == 2 and not b.in_flight() and not tour._arrival_pending \
			and tour.dwell_left == tour.DWELL_SECONDS and tour.pending_index == 1 and tour.failed.is_empty() \
			and b.queued.is_empty() and _wire(b).size() == 2 and b.sent_log[1].intents == actions
	return _done(b, "" if progressed else "queued decision and arrival did not progress (tick=%s error=%s)" % [b.world.tick, tour.failed])


func _late_order_identity() -> String:
	var sync_run := _identity_run(false)
	var pipelined_run := _identity_run(true)
	if sync_run.has("error") or pipelined_run.has("error"):
		return "sync=%s pipelined=%s" % [sync_run.get("error", "ok"), pipelined_run.get("error", "ok")]
	for field in ["wire", "journal", "world", "crew", "refused"]:
		if sync_run[field] != pipelined_run[field]:
			return "%s differs between runs" % field
	return ""


func _identity_run(pipelined: bool) -> Dictionary:
	var b := SimBridge.new()
	if not _start(b, "slow_step", "identity-" + str(pipelined), [70]):
		return {"error": _done(b, "fixture start: " + b.last_error)}
	b.pipelined = pipelined
	if not b.send([], 0.125, true):
		return {"error": _done(b, "heartbeat send: " + b.last_error)}
	var queued := [{"k": "crew_order_probe"}]
	b.queue(queued)
	if pipelined:
		var result := b.drain_tick()
		if result != LATE or not b.in_flight() or b.queued != queued or _wire(b).size() != 1:
			return {"error": _done(b, "heartbeat skip did not retain the pending tick and queue")}
		var boundary: int = b._inflight_at * 1000 + SLOT_US
		var until := boundary + 1000000
		while result == LATE and Time.get_ticks_usec() < until:
			_wait_until(boundary)
			result = b.drain_tick()
			boundary += SLOT_US
		if result != OK or b.world.tick != 1 or b.in_flight() or b.queued != queued:
			return {"error": _done(b, "heartbeat did not apply before intent send")}
	var caller := [{"k": "cancel"}]
	var entry := Time.get_ticks_usec()
	var sent := b.send(caller, 0.25, true)
	var elapsed := Time.get_ticks_usec() - entry
	var wire := _wire(b)
	if not sent or elapsed < 60000 or b.in_flight() or b.world.tick != 2 or stepped != 2 \
			or wire.size() != 2 or JSON.parse_string(wire[0]).tick != 1 or JSON.parse_string(wire[1]).tick != 2 \
			or b.sent_log[1].tick != 2 or b.sent_log[1].intents != caller + queued:
		return {"error": _done(b, "intent did not apply synchronously on tick 2 (elapsed_us=%d)" % elapsed)}
	if b.last_refused.size() != 1 or b.last_refused[0].reason != "fixture_refusal" \
			or int(b.last_refused[0].i) != 1 or b.queued_refused().size() != 1:
		return {"error": _done(b, "no exercised queued refusal")}
	if b.crew.is_empty() or b.crew.members.is_empty():
		return {"error": _done(b, "no crew witness")}
	var snapshot := {"wire": wire, "journal": JSON.stringify(b.sent_log), "world": JSON.stringify(b.world),
		"crew": JSON.stringify(b.crew), "refused": JSON.stringify(b.last_refused)}
	b.stop()
	return snapshot


func _late_child_exit() -> String:
	for mode in ["reply_then_exit", "empty_exit"]:
		var b := SimBridge.new()
		if not _start(b, mode, mode) or not b.send([], 0.125, true):
			return _done(b, mode + " fixture start/send: " + b.last_error)
		var until := Time.get_ticks_usec() + 1000000
		while OS.is_process_running(b.child_pid) and Time.get_ticks_usec() < until:
			OS.delay_msec(2)
		if OS.is_process_running(b.child_pid):
			return _done(b, mode + " child stayed live")
		var result := b.drain_tick()
		var applied: bool = result == OK and b.world.tick == 1 and stepped == 1 and b.last_error.is_empty() \
				and b.drain_tick() == OK and stepped == 1
		var eof: bool = result == FAIL and b.last_error == "child_eof" and b.world.tick == 0 and stepped == 0
		b.stop()
		if not (applied if mode == "reply_then_exit" else eof):
			return "%s result=%d tick=%s stepped=%d error=%s" % [mode, result, b.world.tick, stepped, b.last_error]
	return ""


func _marker(path: String, until: int, interval_us: int = 2000) -> String:
	while Time.get_ticks_usec() < until:
		if FileAccess.file_exists(path):
			var value := FileAccess.get_file_as_string(path)
			if not value.is_empty():
				return value
		OS.delay_usec(interval_us)
	return ""


func _clear_markers(paths: Array[String]) -> bool:
	var cleared := true
	for path in paths:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != 0:
			cleared = false
	return cleared


func _late_child_exit_race() -> String:
	var b := ExitRaceBridge.new()
	var marker := ProjectSettings.globalize_path(SCRATCH.path_join("child-exit-race.flushed"))
	var markers: Array[String] = [marker, marker + ".release"]
	if not _clear_markers(markers):
		return "could not clear exit-race fixture markers"
	var detail := _exit_race_result(b, marker)
	b.stop()
	if not _clear_markers(markers):
		return "could not clear exit-race fixture markers (%s)" % detail
	return detail


func _exit_race_result(b: ExitRaceBridge, marker: String) -> String:
	if not _start(b, "exit_on_release", "child-exit-race", [marker]) or not b.send([], 0.125, true):
		return "fixture start/send: " + b.last_error
	var pid := b.child_pid
	b.release_path = marker + ".release"
	var result := b.drain_tick()
	if result == FAIL or b.fired != 1 or not b.setup_error.is_empty():
		return "result=%d error=%s fired=%d tick=%s setup=%s" % [
			result, b.last_error, b.fired, b.world.tick, b.setup_error]
	var boundary := Time.get_ticks_usec() + SLOT_US
	for _i in range(3):
		if result != LATE:
			break
		_wait_until(boundary)
		result = b.drain_tick()
		boundary += SLOT_US
	if result != OK or b.world.tick != 1 or stepped != 1 or not b.last_error.is_empty() \
			or OS.is_process_running(pid) or not FileAccess.file_exists(marker):
		return "result=%d error=%s fired=%d tick=%s stepped=%d child_alive=%s" % [
			result, b.last_error, b.fired, b.world.tick, stepped, OS.is_process_running(pid)]
	return ""


func _late_cleanup_cursor() -> String:
	var b := SimBridge.new()
	var marker := ProjectSettings.globalize_path(SCRATCH.path_join("cleanup.ready"))
	if not _clear_markers([marker]):
		return "could not clear cleanup fixture marker"
	var detail := _cleanup_cursor_result(b, marker)
	b.stop()
	if not _clear_markers([marker]):
		return "could not clear cleanup fixture marker (%s)" % detail
	return detail


func _cleanup_cursor_result(b: SimBridge, marker: String) -> String:
	if not _start(b, "newline_free_stream", "cleanup", [marker]) or not b.send([], 0.125, true):
		return "fixture start/send: " + b.last_error
	var pid := b.child_pid
	var sent := b._inflight_at * 1000
	if _marker(marker, sent + EXPIRY_US).is_empty():
		return "stream readiness missing"
	for slot in [1, 2]:
		_wait_until(sent + slot * SLOT_US)
		if Time.get_ticks_usec() - sent >= EXPIRY_US or b.drain_tick() != LATE:
			return "stream did not stay pending before cleanup (slot=%d error=%s)" % [slot, b.last_error]
	if b._line_scan_at < 4096 or b._line_bytes.size() < b._line_scan_at:
		return "stream cursor precondition cursor=%d bytes=%d" % [b._line_scan_at, b._line_bytes.size()]
	b._fail("step_timeout")
	var cursor := b._line_scan_at
	var bytes := b._line_bytes.size()
	var cleanup_pid := b._pid
	var alive := OS.is_process_running(pid)
	var pending := b.in_flight()
	b.launch_override = {"bin": "python3", "args": [ProjectSettings.globalize_path(FIXTURE), "default"]}
	b.record_path = ""
	stepped = 0
	var result := FAIL
	var restarted := false
	if b.start() and b.new_game(7) and b.send([], 0.125, true):
		var boundary := b._inflight_at * 1000
		var until := boundary + 1000000
		result = LATE
		while result == LATE and boundary <= until and Time.get_ticks_usec() < until:
			_wait_until(boundary)
			result = b.drain_tick()
			boundary += SLOT_US
		restarted = result == OK and Time.get_ticks_usec() <= until and b.world.tick == 1 and stepped == 1
	if cursor != 0 or bytes != 0 or cleanup_pid != -1 or alive or pending or not restarted:
		return ("after cleanup cursor=%d bytes=%d pid=%d child_alive=%s pending=%s "
				+ "restart=%s result=%d tick=%s error=%s") % [
			cursor, bytes, cleanup_pid, alive, pending, restarted, result, b.world.get("tick"), b.last_error]
	return ""


func _late_partial_reply() -> String:
	var normal := _late_partial_normal()
	if not normal.is_empty():
		return normal
	var marker := ProjectSettings.globalize_path(SCRATCH.path_join("partial-stall.flushed"))
	var markers: Array[String] = [marker, marker + ".ready", marker + ".release", marker + ".tmp"]
	var inconclusive: Array[String] = []
	for attempt in range(1, STALL_ATTEMPTS + 1):
		if not _clear_markers(markers):
			return "could not clear stall fixture markers"
		var b := CountedBridge.new()
		var detail := _stall_attempt(b, marker, attempt)
		b.stop()
		if not _clear_markers(markers):
			return "could not clear stall fixture markers after attempt %d (%s)" % [attempt, detail]
		if not detail.is_empty() or b.valid_control:
			return detail
		inconclusive.append("ready=%d forced=%d a_read=%d budget_us=%d" % [
			int(b.ready), int(b.forced), b.a_read, b.budget_us])
	return "partial-stall no valid control in %d attempts (%s)" % [STALL_ATTEMPTS, " | ".join(inconclusive)]


func _late_partial_normal() -> String:
	var b := CountedBridge.new()
	var marker := ProjectSettings.globalize_path(SCRATCH.path_join("partial-normal.flushed"))
	if not _clear_markers([marker, marker + ".ready"]):
		return "could not clear split fixture marker"
	if not _start(b, "big_reply", "partial-normal", [marker]) or not b.send([], 0.125, true):
		return _done(b, "split fixture start/send: " + b.last_error)
	b.completions = 0
	var sent := b._inflight_at * 1000
	if _marker(marker + ".ready", sent + EXPIRY_US).is_empty():
		return _done(b, "split payload readiness missing")
	var boundary := sent + SLOT_US
	var saw_partial := false
	var pending_after_flush := false
	var result := LATE
	while result == LATE and boundary <= sent + 1000000:
		_wait_until(boundary)
		var entry_wall := int(Time.get_unix_time_from_system() * 1.0e9)
		var bytes_before := b._line_bytes.size()
		var entry := Time.get_ticks_usec()
		result = b.drain_tick()
		var elapsed := Time.get_ticks_usec() - entry
		if pending_after_flush and result != OK:
			return _done(b, "split reply did not apply at the next boundary after final flush")
		if result == LATE:
			var flush_ns := FileAccess.get_file_as_string(marker).to_int() if FileAccess.file_exists(marker) else 0
			if flush_ns > 0 and flush_ns <= entry_wall:
				if elapsed < SimBridge.POLL_RETRY_US:
					return _done(b, "still pending at the first boundary after final flush (elapsed_us=%d)" % elapsed)
				pending_after_flush = true
			saw_partial = saw_partial or b._line_bytes.size() > bytes_before
		boundary += SLOT_US
	var flushed := _marker(marker, Time.get_ticks_usec() + 100000).to_int()
	if not _split_applied(b, result) or flushed <= 0 or b.completions != 0 or not saw_partial:
		return _done(b, "partial-normal result=%d bytes=%d completions=%d partial=%s error=%s" % [
			result, b.last_line.length() + 1, b.completions, saw_partial, b.last_error])
	return _done(b)


func _split_applied(b: CountedBridge, result: int) -> bool:
	return result == OK and b.world.tick == 1 and stepped == 1 and b.last_error.is_empty() \
			and b.last_line.to_utf8_buffer().size() + 1 == 81921 and b.drain_tick() == OK and stepped == 1


func _stall_attempt(b: CountedBridge, marker: String, attempt: int) -> String:
	var label := "partial-stall attempt %d" % attempt
	if not _start(b, "big_reply", "partial-stall", [marker, "gated"]) or not b.send([], 0.125, true):
		return "%s fixture start/send: %s" % [label, b.last_error]
	b.completions = 0
	b.release_path = marker + ".release"
	b.ready_path = marker
	b.force_inconclusive = attempt <= force_inconclusive
	var pid := b.child_pid
	var sent := b._inflight_at * 1000
	if _marker(marker + ".ready", sent + EXPIRY_US).is_empty():
		return "%s split payload readiness missing" % label
	var late := _wait_until(sent + 2500000)
	var bound := _poll_bound(late)
	var entry := Time.get_ticks_usec()
	var result := b.drain_tick()
	var elapsed := Time.get_ticks_usec() - entry
	var window := b.completion_until - entry
	var setup := "valid" if b.valid_control else "inconclusive"
	print(("late_partial_reply stall attempt %d class=%s result=%d ready=%d forced=%d a_read=%d "
			+ "budget_us=%d super_entries=%d super_us=%d window_us=%d elapsed_us=%d") % [
		attempt, setup, result, int(b.ready), int(b.forced), b.a_read, b.budget_us, b.super_entries, b.super_us,
		window, elapsed])
	if b.completions != 1:
		return "%s completions=%d result=%d error=%s child_alive=%s" % [
			label, b.completions, result, b.last_error, OS.is_process_running(pid)]
	if window < SLOT_US or window > SLOT_US + bound:
		return "%s window_us=%d bound_us=%d late_us=%d" % [label, window, bound, late]
	if elapsed > CALL_ENTRY_LIMIT_US:
		return "%s elapsed_us=%d window_us=%d super_entries=%d" % [label, elapsed, window, b.super_entries]
	if b.super_entries != int(b.valid_control):
		return "%s super_entries=%d class=%s" % [label, b.super_entries, setup]
	if b.valid_control:
		if not _split_applied(b, result):
			return ("%s valid control result=%d error=%s budget_us=%d super_us=%d stepped=%d "
					+ "completions=%d child_alive=%s") % [
				label, result, b.last_error, b.budget_us, b.super_us, stepped, b.completions,
				OS.is_process_running(pid)]
	elif result != FAIL or b.last_error != "step_timeout" or b._pid != -1 \
			or OS.is_process_running(pid) or b.world.tick != 0 or stepped != 0:
		return "%s inconclusive result=%d error=%s tick=%s stepped=%d child_alive=%s" % [
			label, result, b.last_error, b.world.tick, stepped, OS.is_process_running(pid)]
	return ""


func _late_stream_no_newline(timing: PollTiming) -> String:
	var b := CountedBridge.new()
	var marker := ProjectSettings.globalize_path(SCRATCH.path_join("stream.ready"))
	if FileAccess.file_exists(marker) and DirAccess.remove_absolute(marker) != 0:
		return "could not clear stream readiness marker"
	if not _start(b, "newline_free_stream", "stream", [marker]) or not b.send([], 0.125, true):
		return _done(b, "stream fixture start/send: " + b.last_error)
	b.completions = 0
	var sent := b._inflight_at * 1000
	var ready := _marker(marker, sent + EXPIRY_US)
	if ready.is_empty():
		return _done(b, "stream readiness missing")
	print("late_stream fixture %s" % ready)
	var boundary := sent + SLOT_US
	var call_index := 0
	var cursor := 0
	var bytes := 0
	var progress := -1
	while Time.get_ticks_usec() < sent + 3000000:
		var late := _wait_until(boundary)
		var bound := _poll_bound(late)
		call_index += 1
		var entry := Time.get_ticks_usec()
		print("late_stream begin %d %d %d" % [call_index, entry - sent, bound])
		var result := b.drain_tick()
		var returned := Time.get_ticks_usec()
		print("late_stream end %d %d %d" % [call_index, result, returned - entry])
		if entry - sent >= EXPIRY_US:
			if not timing.can_finish():
				return _done(b, "unconfirmed pending poll recovery")
			if b.completions != 1 or cursor == 0:
				return _done(b, "expired stream poll: completion_calls=%d prior_cursor=%d" % [b.completions, cursor])
			return _done(b, _timeout_result(b, result, sent, entry, returned))
		var elapsed := returned - entry
		max_poll_elapsed_us = maxi(max_poll_elapsed_us, elapsed)
		var prior_exceedances := timing.exceedances
		if result != LATE or not b.in_flight() or b.world.tick != 0 \
				or stepped != 0 or b.completions != 0 or b._line_bytes.size() < bytes or b._line_scan_at < cursor \
				or b._line_scan_at <= 0 or b._line_scan_at > b._line_bytes.size() or b._inflight_progress_at < progress \
				or not timing.record_pending(elapsed, bound):
			return _done(b, ("pending stream result=%d elapsed_us=%d bytes=%d cursor=%d progress_us=%d "
				+ "bound_us=%d late_us=%d prior_exceedances=%d") % [
				result, elapsed, b._line_bytes.size(), b._line_scan_at, b._inflight_progress_at, bound, late, prior_exceedances])
		cursor = b._line_scan_at
		bytes = b._line_bytes.size()
		progress = b._inflight_progress_at
		boundary += SLOT_US
	if not timing.can_finish():
		return _done(b, "unconfirmed pending poll recovery")
	return _done(b, "3000 ms wall bound")
