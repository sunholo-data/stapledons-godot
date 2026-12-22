extends SceneTree
## R0. Exercise the exported app's main entry through the real bridge. This is
## an isolated host measurement. It cannot say anything about display FPS.
const TAPE := "res://tests/replays/scene/m4_scene_session.ndjson"
const Summary := preload("res://demos/ship_demo_benchmark.gd")
const N := 2425

class ReplayBridge extends SimBridge:
	var original := PackedStringArray()
	var requests := PackedStringArray()
	var bad_write := -1
	var writes := PackedStringArray()
	var lines := PackedStringArray()
	var decoded: Array[Dictionary] = []
	var saved_world := {}
	var arrival_count := 0
	var last_tick_us := 0
	var by_phase := {}
	var is_order: Array[bool] = []
	var sent_at := 0
	var order_receipts := []
	var beat_receipts := []

	func prepare(source: PackedStringArray) -> void:
		original = source
		for i in original.size():
			var row: Dictionary = JSON.parse_string(original[i])
			if row.has("tick"):
				row.tick = int(row.tick)
				is_order.append(not row.intents.is_empty())
			if row.has("seed"):
				row.seed = int(row.seed)
			if row.has("want"):
				row.want = {"major":int(row.want.major), "minor":int(row.want.minor)}
			row.v = int(row.v)
			requests.append(encode(row))

	func wire_line(i: int, line: String) -> String:
		# Godot parses all JSON numbers as float. Re-encoding changes some
		# dtau values by one ULP, and turns integer plan IDs into floats.
		# Verify the host-generated request first, then play the exact bytes.
		return original[i] if i < requests.size() and line == requests[i] else ""

	func _launch_plan() -> Dictionary:
		# Match exported main without importing a different survey registry.
		var args := _run_args(find_ailang(), ProjectSettings.globalize_path("res://sim"))
		return {"bin":args[0], "args":args.slice(1)}

	func _write(line: String) -> void:
		var wire := wire_line(writes.size(), line)
		if wire == "":
			if bad_write == -1:
				bad_write = writes.size()
			wire = line
		writes.append(wire)
		sent_at = Time.get_ticks_usec()
		super(wire)

	# A heartbeat may span several polls. Record one full time until
	# confirmed for each logical input, regardless of how often we looked.
	func record_receipt(tick: int, now: int) -> void:
		var elapsed := (now - sent_at) / 1000.
		if is_order[tick - 1]:
			order_receipts.append(elapsed)
		else:
			beat_receipts.append(elapsed)

	func _finish(tick: int) -> bool:
		var old := str(world.get("journey", {}).get("state", ""))
		if not super(tick):
			return false
		var now := Time.get_ticks_usec()
		record_receipt(tick, now)
		lines.append(last_line)
		decoded.append(state)
		var phase := str(world.get("ship", {}).get("phase", "unknown"))
		if not by_phase.has(phase):
			by_phase[phase] = []
		by_phase[phase].append((now - last_tick_us) / 1000.)
		last_tick_us = now
		if old == "committed" and world.journey.state == "arrived":
			arrival_count += 1
		return true

static func original_lines(minor := SimBridge.SESSION_MINOR) -> PackedStringArray:
	var lines := FileAccess.get_file_as_string(TAPE).split("\n", false)
	if lines.size() == N + 3:
		lines[0] = lines[0].replace('"minor":15', '"minor":%d' % minor)
	return lines

static func read_tape() -> Array[Dictionary]:
	var lines := original_lines()
	var tape: Array[Dictionary] = []
	for i in range(2, lines.size() - 1):
		var row = JSON.parse_string(lines[i])
		if not row is Dictionary:
			return []
		tape.append(row)
	return tape

static func valid_tape(tape: Array) -> bool:
	if tape.size() != N:
		return false
	for i in tape.size():
		if tape[i].get("tick") != i + 1 or tape[i].get("type") != "input":
			return false
	return true

static func stats(samples: Array) -> Dictionary:
	var out: Dictionary = Summary.summarize(samples)
	for threshold in [33.3, 50., 100.]:
		out["over_%d" % threshold] = samples.filter(func(v): return v > threshold).size()
	return out

static func digest(lines: PackedStringArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for line in lines:
		ctx.update((line + "\n").to_utf8_buffer())
	return ctx.finish().hex_encode()

static func world_digest(s: SimBridge) -> String:
	return JSON.stringify(s.world, "", true, true).sha256_text()

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["blocking", "poll"] or args[1] not in ["1", "4"]:
		printerr("voyage-compare: expected blocking|poll 1|4 OUTPUT.json")
		quit(2)
		return
	var sim := ReplayBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	sim.blocking_control = args[0] == "blocking"
	var result := run_pair(sim, int(args[1]))
	sim.stop()
	if result.is_empty() or not Summary.write_report(result, args[2]):
		printerr("voyage-compare: failed at tick ", sim.lines.size(), " ", sim.last_error)
		quit(1)
		return
	print("voyage-compare: %d ticks, %d arrivals, 0 failures" % [result.ticks, result.arrivals])
	quit(0)

func run_pair(sim: ReplayBridge, pace: int) -> Dictionary:
	var tape := read_tape()
	if not valid_tape(tape):
		return {}
	sim.prepare(original_lines())
	var ng: Dictionary = JSON.parse_string(sim.original[1])
	sim.archive_rows = ng.archive
	var start := Time.get_ticks_usec()
	if not sim.start():
		return {}
	var hello := Time.get_ticks_usec()
	var initial := PackedStringArray([sim.last_line])
	if int(sim.hello_reply.proto.minor) != sim.want_minor or not sim.new_game(ng.seed, ng.scenario, false, ng.params, "", ng.crew):
		return {}
	var ready := Time.get_ticks_usec()
	initial.append(sim.last_line)
	sim.saved_world = sim.world.duplicate(true)
	sim.pipelined = true
	var boundaries := []
	var orders := []
	var beats := []
	var slot_us := 50000 / pace
	var turn := 0
	var begun := Time.get_ticks_usec()
	sim.last_tick_us = begun
	var due := begun
	while true:
		var left := due - Time.get_ticks_usec()
		if left > 0:
			OS.delay_usec(left)
		var entry := Time.get_ticks_usec()
		# Bound catch-up to the live host's four frames of accumulated time.
		due = maxi(due + slot_us, entry - 200000 + slot_us)
		var drain := sim.drain_tick()
		if drain == SimBridge.DRAIN_FAIL:
			return {}
		var finish := turn == tape.size() and drain == SimBridge.DRAIN_OK
		var order := false
		if drain == SimBridge.DRAIN_OK and not finish:
			var row: Dictionary = tape[turn]
			order = not row.intents.is_empty()
			if not sim.send(row.intents, row.dtau, true):
				return {}
			turn += 1
		var cost := (Time.get_ticks_usec() - entry) / 1000.
		boundaries.append(cost)
		if order:
			orders.append(cost)
		else:
			beats.append(cost)
		if finish:
			break
	var elapsed := (Time.get_ticks_usec() - begun) / 1000000.
	if sim.lines.size() != N or sim.arrival_count != 2 or sim.world.tick != N:
		printerr("voyage-compare: incomplete round trip ", sim.arrival_count, " arrivals")
		return {}
	sim.stop()
	if sim.bad_write >= 0 or sim.writes != sim.original:
		printerr("voyage-compare: request mismatch at line ", sim.bad_write + 1)
		return {}
	if sim.order_receipts.size() != 9 or sim.beat_receipts.size() != N - 9:
		printerr("voyage-compare: missing confirmed input")
		return {}
	var phases := {}
	for phase in sim.by_phase:
		var intervals: Array = sim.by_phase[phase]
		phases[phase] = stats(intervals)
		phases[phase]["ticks_per_second"] = 1000. * intervals.size() / maxf(0.001, intervals.reduce(func(a,b): return a + b, 0.))
	var report := {"mode":"blocking" if sim.blocking_control else "poll", "pace":pace,
		"entry":"main", "minor":sim.want_minor, "headless":true, "seed":ng.seed,
		"start_ms":(hello-start)/1000., "new_game_ms":(ready-hello)/1000.,
		"seconds":elapsed, "ticks":turn, "arrivals":sim.arrival_count, "ticks_per_second":turn/elapsed,
		"tick_intervals_ms":phases, "initial":digest(initial),
		"late_slots":sim.late_skips, "boundary":stats(boundaries),
		"receipt":{"heartbeat":stats(sim.beat_receipts), "orders":stats(sim.order_receipts)},
		"heartbeat":stats(beats), "orders":stats(orders), "order_ms":orders,
		"inputs":digest(sim.writes), "replies":digest(sim.lines), "world":world_digest(sim)}
	if OS.get_environment("VOYAGE_SNAPSHOT") != "":
		var capture := FileAccess.open(OS.get_environment("VOYAGE_SNAPSHOT"), FileAccess.WRITE)
		if capture == null:
			return {}
		for group in [initial, sim.lines]:
			for line in group:
				capture.store_line(line)
		capture.close()
	for raw in [false, true]:
		var applied := replay(sim, raw)
		if applied.is_empty() or applied.world != report.world:
			printerr("voyage-compare: replay mismatch, raw=", raw)
			return {}
		report["raw" if raw else "decoded"] = applied
	return report

func replay(source: ReplayBridge, raw: bool) -> Dictionary:
	var sink := SimBridge.new()
	sink.want_minor = source.want_minor
	sink.hello_reply = source.hello_reply
	sink.world = source.saved_world.duplicate(true)
	var times := []
	for i in source.lines.size():
		var started := Time.get_ticks_usec()
		if raw:
			sink._line_bytes = (source.lines[i] + "\n").to_utf8_buffer()
			if sink._parse_reply_line(sink._line_bytes.size() - 1) != SimBridge.REPLY_READY:
				return {}
		else:
			sink.state = source.decoded[i]
		if not sink._finish(i + 1):
			return {}
		times.append((Time.get_ticks_usec() - started) / 1000.)
	return {"world":world_digest(sink), "apply":stats(times)}
