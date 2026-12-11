extends SceneTree
## Integration test: spawn the AILANG sim over the protocol v2 NDJSON bridge,
## check it against closed-form constant-acceleration kinematics, the float64
## round trip (AC9), the handshake, the mirrored world, the input recording and
## the failure paths (timeouts, cleanup).
## Run:  godot --headless --path . --script tests/test_sim_bridge.gd

const A := 1.032295275553596 # 1 g in c/yr, sunholo/relativity standardGravity()
const MAX_INT := 9007199254740991 # 2^53 - 1

var failures := 0
var passes := 0
var scratch :=ProjectSettings.globalize_path("res://.godot/tmp")

func assert_bool(name: String, ok: bool) -> void:
	if ok: passes += 1
	else: failures += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", name])

func fake(mode: String, dump: String = "") -> SimBridge:
	var s := SimBridge.new()
	var args := PackedStringArray([ProjectSettings.globalize_path("res://tests/fixtures/fake_sim.py"), mode])
	if dump != "":
		args.append(dump)
	s.launch_override = {"bin": "python3", "args": args}
	return s

func child_gone(pid: int) -> bool:
	return OS.execute("/bin/kill", PackedStringArray(["-0", str(pid)]), []) != 0

## Floats are built from their IEEE-754 bit patterns: the GDScript tokenizer
## misreads some literals (9007199254740991.0 parses as ...990, -0.0 as +0.0).
func f64(bits: int) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, bits)
	return b.decode_double(0)

func bits_of(x: Variant) -> int:
	if typeof(x) != TYPE_FLOAT:
		return 0x7ff8dead0000beef # never equal to a real pattern
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, x)
	return b.decode_s64(0)

func same(a: Variant, b: float) -> bool:
	return bits_of(a) == bits_of(b)

func vec(x: float, y: float, z: float) -> Dictionary:
	return {"x": x, "y": y, "z": z}

func diag_sim(record: String = "") -> SimBridge:
	var s := SimBridge.new()
	s.record_path = record
	if not s.start() or not s.new_game(7, "sol", true):
		assert_bool("diag session starts (%s)" % s.last_error, false)
	return s


func check(name: String, got: float, want: float, tol: float) -> void:
	var ok := absf(got - want) <= tol * maxf(1.0, absf(want))
	if ok: passes += 1
	else: failures += 1
	print("  %s  %-44s got %.12f want %.12f" % ["ok  " if ok else "FAIL", name, got, want])


func test_closed_form() -> bool:
	var sim := diag_sim()
	check("initial beta", sim.world["ship"]["beta"], 0.0, 0.0)
	var t0 := Time.get_ticks_usec()
	for i in 200: # 2 ship-years at 1 g
		sim.send([{"k": "thrust", "thrust": 1.0}], 0.01)
	var per_tick_us := (Time.get_ticks_usec() - t0) / 200.0
	var phi := A * 2.0
	check("beta after 2 ship-yr = tanh(2a)", sim.world["ship"]["beta"], tanh(phi), 1e-12)
	check("gamma = cosh(2a)", sim.world["ship"]["gamma"], cosh(phi), 1e-12)
	check("Earth time = sinh(2a)/a", sim.world["clock"]["t"], sinh(phi) / A, 1e-12)
	check("distance = (cosh(2a) - 1)/a", sim.world["ship"]["x"], (cosh(phi) - 1.0) / A, 1e-12)
	for i in 200: # decelerate back to rest
		sim.send([{"k": "thrust", "thrust": -1.0}], 0.01)
	check("symmetric burn returns to rest", sim.world["ship"]["beta"], 0.0, 1e-12)
	check("Earth time for 4 ship-yr round burn", sim.world["clock"]["t"], 2.0 * sinh(phi) / A, 1e-12)
	for i in 100: # coast at rest
		sim.send([], 0.01)
	check("coasting at rest: Earth time advances 1:1", sim.world["clock"]["t"], 2.0 * sinh(phi) / A + 1.0, 1e-12)
	assert_bool("world tick follows the sim", sim.world["tick"] == 500)
	print("  round trip per tick: %.0f us" % per_tick_us)
	sim.stop()
	return true


func test_v2_hello() -> bool:
	var s := SimBridge.new()
	var ok := s.start()
	var p: Dictionary = s.hello_reply.get("proto", {})
	assert_bool("v2 hello: proto 2.1 (AI.3), rng splitmix64-1", ok and p.get("major") == 2 and p.get("minor") == 1 and s.hello_reply.get("rng") == "splitmix64-1")
	s.stop()
	return true


## AC1 (AI.3): the bridge accepts any minor of major 2 (a 2.1 sim) and still
## refuses every other major, a 3.1 included.
func test_minor_accepted() -> bool:
	var s := fake("proto_21")
	var ok := s.start()
	var p: Dictionary = s.hello_reply.get("proto", {})
	assert_bool("accept proto 2.1 from a fake sim", ok and p.get("major") == 2 and p.get("minor") == 1)
	s.stop()
	return true


func test_major_refused() -> bool:
	for mode in ["proto_v1", "proto_v3", "proto_v31", "proto_frac", "proto_string", "v11"]:
		var s := fake(mode)
		assert_bool("refuse %s (bad_proto)" % mode, not s.start() and s.last_error == "bad_proto")
		assert_bool("refused %s child cleaned" % mode, child_gone(s.child_pid))
	return true


## AC9: every float the bridge sends comes back bit for bit. The diag `echo`
## hook returns a plan payload (target.pos, cruise_phi) until M2.3a's planner.
func test_float_echo() -> bool:
	var neg_zero := f64(-9223372036854775808)
	var almost_one := f64(0x3feffffffffffffe)
	var e308 := f64(0x7fe1ccf385ebc8a0)
	var phi_cap := f64(0x401d046eb8b8ab58)
	var cases := [
		["1e308, -0.0, 1-2^-52, phi cap", vec(e308, neg_zero, almost_one), phi_cap],
		["0.1, -4.09, 0.1+0.2, phi 0.1", vec(f64(0x3fb999999999999a), f64(-4607081087808401572), f64(0x3fd3333333333334)), f64(0x3fb999999999999a)],
		["-1e308, max double, 1, phi -0.0", vec(-e308, f64(0x7fefffffffffffff), 1.0), neg_zero],
	]
	var s := diag_sim()
	for c in cases:
		var pos: Dictionary = c[1]
		var ok := s.send([{"k": "echo", "target": {"index": MAX_INT, "id": "Gl 559", "pos": pos}, "cruise_phi": c[2]}], 0.0)
		var ev: Dictionary = s.last_events[0] if ok and s.last_events.size() == 1 else {}
		var t: Dictionary = ev.get("target", {})
		var p: Dictionary = t.get("pos", {})
		assert_bool("echo bit-exact: %s" % c[0], ev.get("k") == "echo" and same(p.get("x"), pos["x"]) and same(p.get("y"), pos["y"])
			and same(p.get("z"), pos["z"]) and same(ev.get("cruise_phi"), c[2]))
		assert_bool("echo index 2^53-1 exact, id intact: %s" % c[0], int(t.get("index", 0)) == MAX_INT and t.get("id") == "Gl 559")
	# Known divergence (Godot 4.7.2): String::to_float, used by JSON.parse_string,
	# returns 0.0 for |x| <= DBL_MIN, so subnormals and DBL_MIN cannot come back.
	# The sim received them exactly: its reply prints their shortest digits.
	var tiny := f64(1)
	var dbl_min := f64(0x0010000000000000)
	var ok := s.send([{"k": "echo", "target": {"index": 0, "id": "tiny", "pos": vec(tiny, dbl_min, 0.0)}, "cruise_phi": 0.1}], 0.0)
	assert_bool("sim receives 5e-324 and DBL_MIN exactly (reply text)", ok and s.last_line.contains('"x":5e-324') and s.last_line.contains('"y":2.2250738585072014e-308'))
	var got: Dictionary = s.last_events[0]["target"]["pos"] if ok else {}
	var godot_ok := same(got.get("x"), tiny) and same(got.get("y"), dbl_min)
	print("  info  Godot JSON parse of 5e-324 / DBL_MIN: %s" % ("exact (Godot fixed: drop the known-divergence note)" if godot_ok else "flushed to 0.0 (known-divergent, Godot bug)"))
	assert_bool("subnormal echo is exact or the documented Godot flush", godot_ok or (same(got.get("x"), 0.0) and same(got.get("y"), 0.0)))
	s.stop()
	var play := SimBridge.new()
	ok = play.start() and play.new_game(7, "sol", false)
	ok = ok and play.send([{"k": "echo", "target": {"index": 0, "id": "x", "pos": vec(0.0, 0.0, 0.0)}, "cruise_phi": 0.1}], 0.0)
	assert_bool("echo outside diag refused diag_only, tick proceeds", ok and play.world["tick"] == 1 and play.last_events.is_empty()
		and play.last_refused.size() == 1 and play.last_refused[0]["reason"] == "diag_only")
	play.stop()
	return true


func test_encode() -> bool:
	assert_bool("encode -0.0 keeps its sign", SimBridge.number(f64(-9223372036854775808)) == "-0.0" and SimBridge.number(0.0) == "0.0")
	assert_bool("encode shortest round trip", SimBridge.number(f64(0x3feffffffffffffe)) == "0.9999999999999998" and SimBridge.number(f64(0x3fb999999999999a)) == "0.1")
	assert_bool("encode keeps ints and key order", SimBridge.encode({"v": 2, "b": [1, 2.5, true, "x"], "a": null}) == '{"v":2,"b":[1,2.5,true,"x"],"a":null}')
	return true


func test_heading_round_trip() -> bool:
	var s := diag_sim()
	var heading := vec(f64(0x3fe3333333333333), f64(0x3fe999999999999a), 0.0) # 0.6, 0.8, 0
	assert_bool("turn accepted", s.send([{"k": "heading", "heading": heading}], 0.0) and s.last_refused.is_empty())
	var h: Dictionary = s.world["ship"]["heading"]
	assert_bool("heading float64 round trip", same(h["x"], heading["x"]) and same(h["y"], heading["y"]) and same(h["z"], 0.0))
	assert_bool("echo heading with thrust on next tick", s.send([{"k": "heading", "heading": h}, {"k": "thrust", "thrust": 1.0}], 0.01))
	assert_bool("off-axis position", s.world["ship"]["pos"]["x"] > 0.0 and s.world["ship"]["pos"]["y"] > 0.0)
	s.stop()
	return true


## A change-set replaces the sections it carries and keeps the rest.
func test_mirror_merges() -> bool:
	var s := diag_sim()
	var full := s.world.duplicate(true)
	var ok: bool = full.has("clock") and full.has("ship") and full.has("params") and s.state["full"] == true
	ok = ok and s.send([{"k": "heading", "heading": vec(1.0, 0.0, 0.0)}], 0.0)
	var partial: Dictionary = s.state["changes"]
	assert_bool("turn sends only the ship section", ok and partial.has("ship") and not partial.has("clock") and not partial.has("params"))
	assert_bool("mirror keeps clock and params, takes the new ship", JSON.stringify(s.world.get("clock")) == JSON.stringify(full["clock"])
		and JSON.stringify(s.world.get("params")) == JSON.stringify(full["params"]) and s.world["ship"]["heading"]["x"] == 1.0 and s.world["tick"] == 1)
	assert_bool("params echo the sol defaults", s.world.get("params", {}).get("boost_g") == 750000.0 and s.world.get("params", {}).get("cap_one_minus_beta") == 0.000001)
	s.stop()
	return true


## Malformed lines change nothing (child kept); refused intents proceed.
func test_malformed_and_refused() -> bool:
	var s := diag_sim()
	s.send([{"k": "thrust", "thrust": 1.0}], 0.5)
	for item in [[[{"k": "warp"}], 0.1, "bad_intent"], [[], 1.5, "bad_step"], [[{"k": "thrust", "thrust": 2.0}], 0.1, "bad_step"],
			[[{"k": "heading", "heading": {"x": 1.0, "y": 0.0}}], 0.1, "bad_heading"]]:
		var before := JSON.stringify(s.world)
		var ok := s.send(item[0], item[1])
		assert_bool("malformed %s: false, world unchanged, child alive" % item[2], not ok and s.last_error == item[2]
			and JSON.stringify(s.world) == before and OS.is_process_running(s.child_pid))
	var ok := s.send([{"k": "heading", "heading": vec(1.0, 0.0, 0.0)}], 0.1)
	assert_bool("refused moving: tick proceeds", ok and s.world["tick"] == 2 and s.last_refused.size() == 1 and s.last_refused[0]["reason"] == "moving")
	s.stop()
	var play := SimBridge.new()
	ok = play.start() and play.new_game(7, "sol", false)
	ok = ok and play.send([{"k": "thrust", "thrust": 1.0}], 0.5)
	assert_bool("thrust outside diag refused diag_only", ok and play.last_refused[0]["reason"] == "diag_only" and play.world["ship"]["beta"] == 0.0)
	assert_bool("bad scenario refused bad_game", not play.new_game(1, "andromeda") and play.last_error == "bad_game")
	play.stop()
	return true


## The bridge never sends an input before new_game (the sim would answer tick 0).
func test_no_input_before_new_game() -> bool:
	var rec := scratch.path_join("bridge_no_game.ndjson")
	var s := SimBridge.new()
	s.record_path = rec
	var started := s.start()
	var sent := s.send([], 0.1)
	s.stop()
	var lines := FileAccess.get_file_as_string(rec).split("\n", false)
	assert_bool("send before new_game: false, no_game, nothing written", started and not sent and s.last_error == "no_game"
		and lines.size() == 2 and lines[0].contains('"type":"hello"') and lines[1] == '{"v":2,"type":"quit"}')
	return true


## record_path tees every stdin line byte for byte (cmp against what the child read).
## The comparison happens while the child is alive and has answered every
## line: the fake flushes its dump before it replies, so the dump is complete
## with no race. (Comparing after stop() raced the child's read of `quit`
## against the bridge's 1 s kill under load; M2.5.) The quit line is then
## checked on the tee alone: whether the child read it is not a tee property.
func test_record_tee() -> bool:
	var rec := scratch.path_join("bridge_tee.ndjson")
	var dump := scratch.path_join("bridge_tee_child.ndjson")
	var s := fake("ok", dump)
	s.record_path = rec
	var ok := s.start() and s.new_game(MAX_INT, "sol", true, {"epoch": f64(-9223372036854775808)})
	ok = ok and s.send([{"k": "thrust", "thrust": 1.0}], 0.1) and s.send([{"k": "echo", "target": {"index": 1, "id": "Proxima \"Cen\" ☉", "pos": vec(0.1, -0.0, 1e300)}, "cruise_phi": 2.6}], 0.0)
	var a := FileAccess.get_file_as_bytes(rec)
	var b := FileAccess.get_file_as_bytes(dump)
	assert_bool("tee == bytes the child read (%d bytes, 4 answered lines)" % a.size(), ok and a.size() > 0 and a == b and a.get_string_from_utf8().split("\n", false).size() == 4)
	s.stop()
	var after := FileAccess.get_file_as_bytes(rec)
	var quit_line := '{"v":2,"type":"quit"}\n'.to_utf8_buffer()
	assert_bool("tee ends with the quit line after stop", after.size() == a.size() + quit_line.size() and after.slice(a.size()) == quit_line)
	return true


const PY_CORRECTION_RETRY := """
import json, sys
mode, path = sys.argv[1:]
attempts = {}
def out(msg): print(json.dumps(msg, separators=(",", ":")), flush=True)
def state(tick, **fields):
	msg = dict(v=2, type="state", tick=tick, status="ok", changes={}, events=[], refused=[], full=False)
	msg.update(fields)
	out(msg)
with open(path, "wb") as dump:
	for raw in sys.stdin.buffer:
		dump.write(raw)
		dump.flush()
		msg = json.loads(raw)
		if msg["type"] == "hello":
			out(dict(v=2, type="hello", proto=dict(major=2, minor=21 if mode == "below_minor" else 22)))
		elif msg["type"] == "new_game":
			state(0, full=True)
		elif msg["type"] == "input":
			tick = msg["tick"]
			attempts[tick] = attempts.get(tick, 0) + 1
			if mode == "refused":
				state(tick, refused=[dict(i=0, reason="moving")])
			elif tick == 1 and (attempts[tick] == 1 or mode == "repeated"):
				state(tick if mode == "wrong_tick" else tick - 1, status="retry", code="correction_headroom")
			else:
				refused = [dict(i=1, reason="queued"), dict(i=2, reason="relay")] if len(msg["intents"]) == 3 else []
				state(tick, events=[dict(k="correction")], refused=refused)
		elif msg["type"] == "quit":
			break
"""


class CorrectionRelay extends RefCounted:
	var intents: Array = []
	var takes := 0
	var deliveries: Array = []

	func take_intents() -> Array:
		takes += 1
		var taken := intents
		intents = []
		return taken

	func on_events(events: Array) -> void:
		deliveries.append(events)


func fake_correction_retry(mode: String, dump: String) -> SimBridge:
	var s := SimBridge.new()
	s.want_minor = SimBridge.WORK_MINOR
	s.launch_override = {"bin": "python3", "args": PackedStringArray(["-c", PY_CORRECTION_RETRY, mode, dump])}
	return s


func correction_wire_inputs(dump: String, tick: int) -> Array:
	var inputs: Array = []
	for line in FileAccess.get_file_as_string(dump).split("\n", false):
		var msg: Variant = JSON.parse_string(line)
		if msg is Dictionary and msg.get("type") == "input" and msg.get("tick") == tick:
			inputs.append(msg)
	return inputs


func check_correction_retry(pipeline: bool) -> void:
	var label := "correction retry pipeline" if pipeline else "correction retry sync"
	var dump := scratch.path_join("%s child.ndjson" % label)
	var s := fake_correction_retry("ok", dump)
	s.pipelined = pipeline
	s.record_sent = true
	s.record_path = scratch.path_join("%s record.ndjson" % label)
	var relay := CorrectionRelay.new()
	s.ai_relay = relay
	var stepped_events: Array = []
	s.stepped.connect(func(events: Array) -> void: stepped_events.append(events))
	var ok := s.start() and s.new_game(7)
	var caller := [] if pipeline else [{"k": "heading", "heading": vec(1.0, 0.0, 0.0)}]
	var queued_intents := [] if pipeline else [{"k": "crew_resume"}]
	var relay_intents := [] if pipeline else [{"k": "ai_open", "kind": "portrait", "purpose": "line", "entity_id": "medic"}]
	relay.intents = relay_intents
	var assembled := caller + queued_intents + relay.intents
	s.queue(queued_intents)
	s.intent_source = "correction-test"
	ok = ok and s.send(caller, 0.99, pipeline)
	if pipeline:
		assert_bool("correction retry pipeline waits for drain", ok and s.in_flight() and s.world.get("tick") == 0
			and stepped_events.is_empty() and relay.deliveries.is_empty())
		ok = ok and s.drain()
	var want_events := [[{"k": "correction"}]]
	assert_bool(label + " delivers final reply once", ok and relay.takes == 1 and stepped_events == want_events
		and relay.deliveries == want_events and not s.in_flight())
	assert_bool(label + " logs one logical send", s.sent_log == [{"tick": 1, "source": "correction-test", "intents": assembled}]
		and s.intent_source.is_empty() and s.queued.is_empty() and s.last_queued == queued_intents
		and s.relay_intents == relay_intents and s.queued_from == caller.size() and s.relay_from == caller.size() + queued_intents.size())
	if not pipeline:
		assert_bool("correction retry sync preserves refusal offsets", s.queued_refused() == [{"i": 1.0, "reason": "queued", "intent": queued_intents[0]}]
			and s.caller_refused() == [{"i": 2.0, "reason": "relay"}])
	var next_ok: bool = ok and s.world.get("tick") == 1 and s.send([], 0.1) and s.world.get("tick") == 2
	s.stop()
	var attempts := correction_wire_inputs(dump, 1)
	assert_bool(label + " resends same tick and intents at zero dtau", attempts.size() == 2
		and attempts[0]["dtau"] == 0.99 and attempts[1]["dtau"] == 0.0
		and attempts[0]["intents"] == assembled and attempts[1]["intents"] == assembled)
	assert_bool(label + " advances exactly one tick", next_ok and correction_wire_inputs(dump, 2).size() == 1)
	var wire := FileAccess.get_file_as_bytes(dump)
	var initial_start := wire.find(10, wire.find(10) + 1) + 1
	var retry_start := wire.find(10, initial_start) + 1
	var recorded := FileAccess.get_file_as_bytes(s.record_path)
	assert_bool("correction retry pipeline records normalized input" if pipeline else "correction retry records normalized input",
		attempts.size() == 2 and recorded == wire.slice(0, initial_start) + wire.slice(retry_start)
		and recorded.get_string_from_utf8().ends_with('{"v":2,"type":"quit"}\n'))


func correction_retry_rejected(mode: String, dtau: float, attempts: int) -> bool:
	var dump := scratch.path_join("correction_retry_%s.ndjson" % mode)
	var s := fake_correction_retry(mode, dump)
	var closed: bool = s.start() and s.new_game(7) and not s.send([], dtau) and s.last_error == "bad_response" \
		and s.world.get("tick") == 0 and not OS.is_process_running(s.child_pid)
	s.stop()
	return closed and correction_wire_inputs(dump, 1).size() == attempts


## A pipelined heartbeat may be drained long after it was sent (a slow frame, a scene load):
## its 2 s reply window starts at drain(), not at send(), so a late drain still takes the reply.
func test_pipelined_late_drain() -> bool:
	var s := fake("ok")
	s.pipelined = true
	var ok := s.start() and s.new_game(7) and s.send([], 0.1, true) and s.in_flight()
	OS.delay_msec(2100)
	ok = ok and s.drain() and s.world.get("tick") == 1 and not s.in_flight()
	assert_bool("pipelined tick drained 2.1 s after send still takes its reply (%s)" % s.last_error, ok)
	s.stop()
	return true


## An input the sim never answers is still in the record, before the quit line: the held tick
## line is flushed on cleanup (timeout here; EOF and stop() take the same _cleanup path).
func test_record_unanswered_input() -> bool:
	var rec := scratch.path_join("bridge_unanswered.ndjson")
	var dump := scratch.path_join("bridge_unanswered_child.ndjson")
	var s := fake("silent_step", dump)
	s.record_path = rec
	var ok := s.start() and s.new_game(1) and not s.send([], 0.01) and s.last_error == "step_timeout"
	var a := FileAccess.get_file_as_bytes(rec)
	var b := FileAccess.get_file_as_bytes(dump)
	var lines := a.get_string_from_utf8().split("\n", false)
	assert_bool("unanswered input recorded before quit (%d lines)" % lines.size(), ok and a == b and lines.size() == 4
		and lines[2].contains('"type":"input"') and lines[3] == '{"v":2,"type":"quit"}')
	return true


func test_correction_retry() -> bool:
	check_correction_retry(false)
	check_correction_retry(true)
	assert_bool("correction retry rejects a second retry", correction_retry_rejected("repeated", 1.0, 2))
	assert_bool("correction retry rejects a wrong tick", correction_retry_rejected("wrong_tick", 1.0, 1))
	assert_bool("correction retry rejects zero dtau", correction_retry_rejected("zero_dtau", 0.0, 1))
	assert_bool("correction retry rejects negotiated minor 21", correction_retry_rejected("below_minor", 1.0, 1))
	var dump := scratch.path_join("correction_retry_refused.ndjson")
	var s := fake_correction_retry("refused", dump)
	var ok := s.start() and s.new_game(7) and s.send([{"k": "heading"}], 1.0)
	s.stop()
	assert_bool("correction retry leaves an unrelated refusal alone", ok and correction_wire_inputs(dump, 1).size() == 1
		and s.last_refused == [{"i": 0.0, "reason": "moving"}])
	return true


## The recorded log replays the session headless: same reply lines, byte for byte.
func test_record_replays() -> bool:
	var rec := scratch.path_join("bridge_replay.ndjson")
	var s := diag_sim(rec)
	var replies := PackedStringArray(["", s.last_line]) # [0]: the hello reply, checked by prefix below
	s.send([{"k": "heading", "heading": vec(0.0, 1.0, 0.0)}], 0.0)
	replies.append(s.last_line)
	for i in 5:
		s.send([{"k": "thrust", "thrust": 1.0}], 0.1)
		replies.append(s.last_line)
	s.send([{"k": "warp"}], 0.1)
	replies.append(s.last_line)
	s.stop()
	var out := []
	var cmd := "'%s' run --quiet --bytecode --package-dir '%s' --caps IO --entry main '%s' < '%s'" % [SimBridge.find_ailang(),
		ProjectSettings.globalize_path("res://sim"), ProjectSettings.globalize_path("res://sim/ship.ail"), rec]
	OS.execute("/bin/sh", PackedStringArray(["-c", cmd]), out)
	var lines: PackedStringArray = (out[0] as String).strip_edges().split("\n")
	var ok := lines.size() == replies.size() and lines[0].begins_with('{"v":2,"type":"hello"')
	for i in range(1, mini(lines.size(), replies.size())):
		ok = ok and lines[i] == replies[i]
	assert_bool("recorded input log replays to identical state lines (%d lines)" % lines.size(), ok)
	return true


## Godot's OS.execute_with_pipe marks no descriptor close-on-exec, so a child
## inherits every pipe Godot holds. SimBridge starts the sim through
## AiBridge.FD_SCRUB (as AiBridge does): with another sim's pipes open in
## Godot, the new sim holds no pipe beyond its own stdin, stdout and stderr.
func test_no_inherited_pipe() -> bool:
	var other := SimBridge.new()
	var s := SimBridge.new()
	var ok := other.start() and s.start() and s.new_game(1)
	var fds := FdProbe.inherited_pipes(s.child_pid)
	assert_bool("the sim inherits no pipe of Godot's (another sim's included): %s" % [fds], ok and fds.is_empty())
	ok = ok and s.send([{"k": "thrust", "thrust": 1.0}], 0.01)
	assert_bool("the scrubbed sim still runs the session", ok and s.world["tick"] == 1 and s.child_pid > 0)
	other.stop()
	s.stop()
	return true


func test_startup_timeout() -> bool:
	var s := fake("silent_start")
	var t := Time.get_ticks_msec()
	var ok := s.start()
	assert_bool("startup_timeout code and bound", not ok and s.last_error == "startup_timeout" and Time.get_ticks_msec() - t < 6500)
	assert_bool("startup timeout has no substitute state", s.world.is_empty())
	assert_bool("startup child cleaned", child_gone(s.child_pid))
	return true

func test_step_timeout(mode: String = "silent_step") -> bool:
	var s := fake(mode)
	assert_bool("fake child starts " + mode, s.start() and s.new_game(1))
	var before := s.world.duplicate(true)
	var t := Time.get_ticks_msec()
	var ok := s.send([], 0.01)
	assert_bool("step_timeout code and bound " + mode, not ok and s.last_error == "step_timeout" and Time.get_ticks_msec() - t < 3500)
	var after := s.world.duplicate(true)
	after.erase("status")
	before.erase("status")
	assert_bool("timeout preserves world " + mode, JSON.stringify(after) == JSON.stringify(before) and s.world.get("status") == "step_timeout")
	assert_bool("child cleaned " + mode, child_gone(s.child_pid))
	return true

func test_truncated_line_timeout() -> bool:
	return test_step_timeout("truncated")

func test_forced_child_cleanup() -> bool:
	return test_step_timeout("ignore_quit")

func test_wrong_tick_reply() -> bool:
	var s := fake("skip_tick")
	var ok := s.start() and s.new_game(1)
	assert_bool("reply with wrong tick: bad_response, world kept", ok and not s.send([], 0.01) and s.last_error == "bad_response" and s.world["tick"] == 0)
	assert_bool("wrong tick child cleaned", child_gone(s.child_pid))
	return true

## M5.1b: protocol 2.3's `system` section through the real sim. A client that
## opts in (want_minor = SYSTEM_MINOR) gets Sol's 21 bodies at system.jd =
## epoch_jd + t x 365.25; the default client's stream has no system at all.
func test_system_section() -> bool:
	var s := SimBridge.new()
	s.want_minor = SimBridge.SYSTEM_MINOR
	var ok: bool = s.start() and s.hello_reply.get("proto", {}).get("minor") == float(SimBridge.SYSTEM_MINOR) \
		and s.new_game(7, "sol", true, {"epoch_jd": 2460251.5})
	assert_bool("2.3 session starts (%s)" % s.last_error, ok)
	if not ok:
		return true
	var bodies: Array = s.system.get("bodies", [])
	assert_bool("system in the full state: jd = epoch_jd, galactic, 21 bodies, the Sun first",
		s.system.get("jd") == 2460251.5 and s.system.get("frame") == "galactic" and s.system.get("ephemeris") == "jpl-approx"
		and bodies.size() == 21 and bodies[0]["id"] == "sun" and bodies[0]["kind"] == "star")
	var jup: Dictionary = {}
	for b in bodies:
		if b["id"] == "jupiter":
			jup = b
	assert_bool("Jupiter: radius, ring, light age, visitable", jup.get("radius_km") == 71492.0 and jup.get("ring_id") == "jupiter"
		and jup.get("light_age_s", 0.0) > 2000.0 and jup.get("visitable") == true)
	assert_bool("dtau 0 at rest: no system section, the last one kept", s.send([], 0.0) and not s.state["changes"].has("system") and s.system.get("jd") == 2460251.5)
	assert_bool("0.5 yr later: jd + 182.625 d", s.send([], 0.5) and s.state["changes"].has("system") and s.system.get("jd") == 2460434.125)
	s.stop()
	var d := SimBridge.new()
	var dok: bool = d.start() and d.new_game(7, "sol", true)
	assert_bool("default client: no system section", dok and d.system.is_empty() and not d.world.has("system") and d.send([], 0.5) and not d.world.has("system"))
	d.stop()
	return true

## The recorded 2.3 stream M5.2a starts from (tests/fixtures/system_sol.ndjson,
## the sim's own output: hello, new_game at epoch_jd 2460251.5, one tick) parses;
## a section with a wrong frame or a missing field does not.
func test_system_fixture() -> bool:
	var lines := FileAccess.get_file_as_string("res://tests/fixtures/system_sol.ndjson").strip_edges().split("\n")
	var parsed := 0
	var first: Dictionary = {}
	for line in lines:
		var m = JSON.parse_string(line)
		if typeof(m) == TYPE_DICTIONARY and m.get("type") == "state" and m["changes"].has("system"):
			var sys := SimBridge.parse_system(m["changes"]["system"])
			if not sys.is_empty() and sys["bodies"].size() == 21:
				parsed += 1
				if first.is_empty():
					first = m["changes"]["system"]
	assert_bool("system_sol fixture: both system sections parse (21 bodies)", parsed == 2)
	var wrong := first.duplicate(true)
	wrong["frame"] = "ecliptic"
	var missing := first.duplicate(true)
	missing["bodies"][3].erase("e_v_lux")
	assert_bool("wrong frame or a missing body field is refused", SimBridge.parse_system(wrong).is_empty() and SimBridge.parse_system(missing).is_empty())
	return true

## 2.4 (M5.5a) live: a body plan needs minor 4 (bad_intent below it, the tick not
## advanced). Diag: two 0.004 yr ticks at +1 g then -1 g leave the ship at rest
## about 1 AU below the Sun; a Saturn flyby then carries a pass, a Mars stop a hold.
func test_nav_plan_live() -> bool:
	var s := SimBridge.new()
	s.want_minor = SimBridge.NAV_MINOR
	var ok: bool = s.start() and s.hello_reply.get("proto", {}).get("minor") == float(SimBridge.NAV_MINOR) \
		and s.hello_reply.get("relativity") == "0.9.0" and s.new_game(7, "sol", true)
	assert_bool("2.4 session starts (%s)" % s.last_error, ok)
	if not ok:
		return true
	ok = s.send([{"k": "thrust", "thrust": 1.0}], 0.004) and s.send([{"k": "thrust", "thrust": -1.0}], 0.004)
	var fly := SimBridge.body_plan("saturn", 0.5493061443340548, {"mode": "flyby", "b_km": 180804.0, "clock_deg": 0.0})
	ok = ok and s.send([fly], 0.0) and s.last_refused.is_empty()
	var p: Dictionary = s.world.get("journey", {}).get("plan", {})
	assert_bool("Saturn flyby: target is index 6 at the sim's point, pass at b = 180804 km, beta 0.5",
		ok and p.get("target", {}).get("id") == "saturn" and int(p["target"]["index"]) == 6 and s.plan_nav.get("pass", {}).get("b_km") == 180804.0
		and absf(float(s.plan_nav["pass"]["beta"]) - 0.5) < 1e-12 and s.plan_nav.has("intercept"))
	var stop := SimBridge.body_plan("mars", 0.1003353477310756)
	# D-54: the default stop shows Mars 2 atan(tan 15 deg sqrt(R/R_earth)) across: R / sin(atan(tan 15 deg sqrt(3396.19/6378.1366))).
	var mars_d54 := 3396.19 / sin(atan(tan(deg_to_rad(15.0)) * sqrt(3396.19 / 6378.1366)))
	assert_bool("Mars stop (D-54 default stand-off, 17,698.5 km): hold, no pass", s.send([stop], 0.0) and absf(float(s.plan_nav.get("hold", {}).get("offset_km", 0.0)) - mars_d54) < 1e-6 and not s.plan_nav.has("pass"))
	assert_bool("a star plan clears plan_nav", s.send([{"k": "cancel"}], 0.0) and s.plan_nav.is_empty())
	s.stop()
	var d := SimBridge.new()
	d.want_minor = SimBridge.SYSTEM_MINOR
	var dok: bool = d.start() and d.new_game(7, "sol", true)
	assert_bool("below minor 4 a body plan is bad_intent and the tick does not advance", dok and not d.send([fly], 0.0) and d.last_error == "bad_intent" and int(d.world["tick"]) == 0)
	d.stop()
	return true

## The recorded 2.4 stream (tests/fixtures/nav_session.ndjson, the sim's own
## output from navigationVm): the flyby and stop plans parse; a bad shape does not.
func test_nav_fixture() -> bool:
	var lines := FileAccess.get_file_as_string("res://tests/fixtures/nav_session.ndjson").strip_edges().split("\n")
	var kinds: Array = []
	var fly_plan: Dictionary = {}
	for line in lines:
		var m = JSON.parse_string(line)
		if typeof(m) == TYPE_DICTIONARY and m.get("type") == "state" and m["changes"].has("journey") and m["changes"]["journey"].has("plan"):
			var nav := SimBridge.parse_plan_nav(m["changes"]["journey"]["plan"])
			kinds.append("pass" if nav.has("pass") else ("hold" if nav.has("hold") else "none"))
			if nav.has("pass"):
				fly_plan = m["changes"]["journey"]["plan"]
	assert_bool("nav_session fixture: flyby, stop, committed stop (%s)" % [kinds], kinds == ["pass", "hold", "hold"])
	var bad := fly_plan.duplicate(true)
	bad["pass"].erase("d_at_pass")
	var star := fly_plan.duplicate(true)
	star.erase("target_kind")
	assert_bool("a pass missing d_at_pass is refused; a plan without target_kind is a star plan",
		SimBridge.parse_plan_nav(bad).get("ok") == false and SimBridge.parse_plan_nav(star).is_empty())
	return true

## 2.6 (M3.4b) live: sgr_a at 100 r_s (bh_r), an approach to 10 r_s at beta 0.5 that
## arrives within the tick (bh_hover), then an orbit. Every number shown is the sim's
## gr section; here it is compared with the design's AC-11 values. Below 2.6 sgr_a is bad_game.
func test_gr_live() -> bool:
	var s := SimBridge.new()
	s.want_minor = SimBridge.GR_MINOR
	var ok: bool = s.start() and s.hello_reply.get("proto", {}).get("minor") == float(SimBridge.GR_MINOR) \
		and s.hello_reply.get("relativity") == "0.10.0" and s.new_game(7, "sgr_a", false, {"bh_r": 100.0})
	assert_bool("2.6 session starts with sgr_a (%s)" % s.last_error, ok)
	if not ok:
		return true
	assert_bool("sgr_a: Sgr A* 4.297e6 Msun hovering at 100 r_s, bh_enter, no system section",
		s.gr.get("hole_id") == "Sgr A*" and s.gr.get("mass_msun") == 4297000.0 and s.gr.get("r") == 100.0 and s.gr.get("mode") == "hover"
		and s.state.get("events", []) == [{"k": "archive", "event": "bh_enter"}] and s.system.is_empty() and not s.world.has("system"))
	ok = s.send([{"k": "thrust", "thrust": 1.0}, SimBridge.gr_approach(10.0, 0.5)], 0.001)
	assert_bool("flat thrust refused in_gr; the approach arrives at 10 r_s and fires bh_hover",
		ok and s.last_refused == [{"i": 0.0, "reason": "in_gr"}] and s.gr.get("r") == 10.0 and s.gr.get("mode") == "hover"
		and s.last_events == [{"k": "archive", "event": "bh_hover"}])
	check("static clock at 10 r_s (sim)", s.gr.get("static_clock", 0.0), 0.948683298050514, 1e-15)
	check("blueshift at 10 r_s (sim)", s.gr.get("blueshift", 0.0), 1.0540925533894598, 1e-15)
	check("tide across 100 m, g (sim)", s.gr.get("tidal_radial_g", 0.0) / 5.691e-6, 1.0, 1e-3)
	check("hover power W/kg (sim)", s.gr.get("hover_power_w_per_kg", 0.0) / 1.1190e13, 1.0, 1e-3)
	ok = s.send([{"k": "gr_orbit"}, {"k": "gr_ring"}], 0.0)
	assert_bool("orbit at 10 r_s: free fall (no hover power), local beta from the sim; bh_ring echoed",
		ok and s.gr.get("mode") == "orbit" and s.gr.get("hover_power_w") == 0.0 and absf(float(s.gr.get("beta_local", 0.0)) - 0.23570226039551584) < 1e-15
		and s.gr.get("gamma_local", 0.0) > 1.0 and s.last_events == [{"k": "archive", "event": "bh_ring"}])
	assert_bool("a malformed approach is a bad_gr line; the tick does not advance", not s.send([{"k": "gr_approach", "to_r": 5.0}], 0.0) and s.last_error == "bad_gr")
	s.stop()
	var d := SimBridge.new()
	d.want_minor = SimBridge.DEPARTURE_MINOR
	assert_bool("below 2.6 sgr_a is bad_game", d.start() and not d.new_game(7, "sgr_a") and d.last_error == "bad_game")
	d.stop()
	var bad := {"hole_id": "Sgr A*", "mode": "hover", "orbit_stable": true}
	assert_bool("a gr section missing fields is refused", SimBridge.parse_gr(bad).is_empty() and SimBridge.parse_gr(null).is_empty())
	return true


## Inline 2.14 stand-in (S0.3): mode "two" sends `similar` on the first new_game only; "broken" a string.
const PY_SIMILAR := """
import json, sys
mode, games = sys.argv[1], 0
def out(m): print(json.dumps(m, separators=(",", ":")), flush=True)
for raw in sys.stdin:
	msg = json.loads(raw)
	if msg["type"] == "hello":
		out({"v": 2, "type": "hello", "proto": {"major": 2, "minor": 14}, "sim": "fake", "relativity": "0", "rng": "none-0"})
	elif msg["type"] == "new_game":
		games += 1
		ch = {}
		if mode == "broken": ch["similar"] = "broken"
		elif mode == "empty": ch["similar"] = {}
		elif games == 1: ch["similar"] = {"model": "fake", "worlds": [{"name": "w", "near": [{"d": 0.5}]}]}
		out({"v": 2, "type": "state", "tick": 0, "status": "ok", "changes": ch, "events": [], "refused": [], "full": True})
"""

func fake_similar(mode: String) -> SimBridge:
	var s := SimBridge.new()
	s.want_minor = SimBridge.SIMILAR_MINOR
	s.launch_override = {"bin": "python3", "args": PackedStringArray(["-c", PY_SIMILAR, mode])}
	return s

## AC11 (S0.3): the `similar` section at 2.14, 2.15 and 2.16 is stored exactly as sent; 2.14 survives ticks.
func test_similar_real() -> bool:
	assert_bool("SIMILAR_MINOR is the literal 14 (not merely equal to the request)", SimBridge.SIMILAR_MINOR == 14)
	for m in [SimBridge.SIMILAR_MINOR, SimBridge.ARCHIVE_MINOR, SimBridge.EARTH_MINOR]:
		var s := SimBridge.new()
		s.want_minor = m
		var ok: bool = s.start() and s.hello_reply.get("proto", {}).get("minor") == float(m) and s.new_game(7, "sol")
		var raw: Variant = s.state.get("changes", {}).get("similar")
		ok = ok and typeof(raw) == TYPE_DICTIONARY and not raw.is_empty()
		assert_bool("similar at 2.%d: sent, stored and parsed exactly (%s)" % [m, s.last_error], ok and s.similar == raw \
			and SimBridge.parse_similar(raw) == raw and JSON.stringify(s.similar) == JSON.stringify(raw))
		if ok and m == SimBridge.SIMILAR_MINOR:
			var before := JSON.stringify(s.similar)
			ok = s.send([], 0.1) and s.send([], 0.1)
			assert_bool("similar at 2.14 survives two ticks; the tick's changes carry none", ok and not s.state["changes"].has("similar") and JSON.stringify(s.similar) == before)
		s.stop()
	var lit := {"worlds": [{"near": [{"d": 0.5}]}], "surprise": {"n": [1, 2]}}
	var got := SimBridge.parse_similar(lit)
	assert_bool("parse_similar keeps unknown keys as sent; non-dictionaries give {}", got == lit and SimBridge.parse_similar("x").is_empty())
	got["surprise"]["n"].append(9)
	got["worlds"][0]["near"][0]["d"] = 0.0
	assert_bool("parse_similar deep-copies: the source is untouched", lit["surprise"]["n"] == [1, 2] and lit["worlds"][0]["near"][0]["d"] == 0.5)
	return true

func test_similar_below_and_reset() -> bool:
	var b := SimBridge.new()
	b.want_minor = SimBridge.SURFACE_MINOR
	var ok: bool = b.start() and b.new_game(7, "sol")
	assert_bool("2.13 session: no similar section, stored similar empty (%s)" % b.last_error, ok and b.similar.is_empty() and not b.state.get("changes", {}).has("similar"))
	b.stop()
	var f := fake_similar("two")
	ok = f.start() and f.new_game(7, "sol") and not f.similar.is_empty()
	ok = ok and f.new_game(7, "sol") and f.similar.is_empty()
	assert_bool("2.14 fake: the second new game (no section) clears the first game's ranking", ok)
	f.stop()
	return true

func test_similar_malformed() -> bool:
	var f := fake_similar("broken")
	var ok := f.start() and not f.new_game(7, "sol") and f.last_error == "bad_response" and f.similar.is_empty()
	assert_bool("new_game with changes.similar = \"broken\" is bad_response; similar stays empty (%s)" % f.last_error, ok)
	f.stop()
	return true

## S3: an empty Dictionary is a valid section: sent, accepted and stored as {}.
func test_similar_empty_section() -> bool:
	var e := fake_similar("empty")
	var ok := e.start() and e.new_game(7, "sol")
	ok = ok and e.state["changes"].has("similar") and e.state["changes"]["similar"] == {} and e.similar == {}
	assert_bool("2.14 empty similar {} is sent, accepted and stored as {} (%s)" % e.last_error, ok)
	e.stop()
	return true

## S4: the store is a deep copy of what was sent; a bare assignment would follow the wire source.
func test_similar_store_is_own_copy() -> bool:
	var f := fake_similar("two")
	var ok: bool = f.start() and f.new_game(7, "sol") and f.similar["worlds"][0]["near"][0]["d"] == 0.5
	f.state["changes"]["similar"]["worlds"][0]["near"][0]["d"] = 9.0
	ok = ok and f.similar["worlds"][0]["near"][0]["d"] == 0.5
	assert_bool("stored similar is its own copy: a write to the wire source does not reach it (%s)" % f.last_error, ok)
	f.stop()
	return true


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(scratch)
	var probe := SimBridge.new()
	if not probe.start():
		print("sim does not start")
		quit(2)
		return
	probe.stop()
	var tests: Array[Callable] = [
		test_closed_form,
		test_v2_hello,
		test_minor_accepted,
		test_major_refused,
		test_encode,
		test_float_echo,
		test_heading_round_trip,
		test_mirror_merges,
		test_malformed_and_refused,
		test_no_input_before_new_game,
		test_record_tee,
		test_correction_retry,
		test_pipelined_late_drain,
		test_record_unanswered_input,
		test_record_replays,
		test_no_inherited_pipe,
		test_startup_timeout,
		test_step_timeout,
		test_truncated_line_timeout,
		test_forced_child_cleanup,
		test_wrong_tick_reply,
		test_system_section,
		test_system_fixture,
		test_nav_plan_live,
		test_nav_fixture,
		test_gr_live,
		test_similar_real,
		test_similar_below_and_reset,
		test_similar_malformed,
		test_similar_empty_section,
		test_similar_store_is_own_copy,
	]
	for t in tests:
		# a GDScript runtime error aborts the function and returns null: count it
		if t.call() != true:
			assert_bool("%s ran to completion" % t.get_method(), false)
	print("sim bridge: %d passed, %d failures" % [passes, failures])
	quit(1 if failures > 0 else 0)
