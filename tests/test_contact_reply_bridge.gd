extends SceneTree
## W16-3 M2 (AC6b): the production Contact path against the REAL sim at protocol 2.23.
## Every check goes through the real ShipConsoles Contact ensure path (`contact_action` connection) and the
## real SimBridge; effects are asserted from the sim's own output (exchange records, blueprint set, trust,
## refusal codes, civic JSON bytes). There is no stub dictionary of sim output anywhere in this file.

const TARGET := {"index": 2, "id": "CNS5:3627", "pos": {"x": 3.094521, "y": -3.015404, "z": -0.051608}}
const PHI := 2.6466524123622457
const FIXTURE_DIR := "res://tests/fixtures/contact_reply"
const DemoStubSrc := "extends Node\nvar journey_sim\n"

var passes := 0
var failures := 0
var _keep: Array = []


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


# ---- real-sim helpers ------------------------------------------------------------------------------------------

func _journey(sim: SimBridge) -> Dictionary:
	return sim.world.get("journey", {})


## A fresh 2.23 free_nav session flown to the target (the same route as the fixture tool).
func _arrived(minor := SimBridge.CHARTER_MINOR) -> SimBridge:
	var sim := SimBridge.new()
	sim.want_minor = minor
	if not (sim.start() and sim.new_game(7, "free_nav", false)):
		return sim
	if not (sim.send([{"k": "plan", "target": TARGET, "cruise_phi": PHI}], 0.0) and sim.send([{"k": "commit", "plan_id": int(_journey(sim).get("plan_id", -1))}], 0.0)):
		return sim
	for i in 20000:
		if str(_journey(sim).get("state", "")) == "arrived":
			break
		if not sim.send([], 0.02):
			break
	return sim


func _contact(sim: SimBridge) -> Dictionary:
	return (sim.civic.get("contact", {}) as Dictionary) if sim.civic is Dictionary else {}


func _blueprints(sim: SimBridge) -> Array:
	return (sim.civic.town.blueprints.discovered as Array).duplicate()


func _civic_bytes(sim: SimBridge) -> String:
	return JSON.stringify(sim.civic)


func _tick_n(sim: SimBridge, n: int) -> void:
	for i in n:
		sim.send([], 1.0)


func _exchange(sim: SimBridge, tx: String) -> Dictionary:
	for e: Variant in _contact(sim).get("exchanges", []):
		if e is Dictionary and str(e.get("tx_id", "")) == tx:
			return e
	return {}


func _host_trust(sim: SimBridge, host: String) -> float:
	for h: Variant in _contact(sim).get("known_hosts", []):
		if h is Dictionary and str(h.get("host_id", "")) == host:
			return float(h.get("trust", -1.0))
	return -1.0


func _decode_raw(sim: SimBridge) -> void:
	for i in 9:
		sim.civic_contact_action(TARGET.id, "decode", "deep")


## The real ShipConsoles Contact ensure path over a real sim. `demo` is only the holder of `journey_sim`.
func _rig(sim: SimBridge) -> Dictionary:
	var stub_script := GDScript.new()
	stub_script.source_code = DemoStubSrc
	stub_script.reload()
	var holder := Node.new()
	holder.set_script(stub_script)
	holder.set("journey_sim", sim)
	root.add_child(holder)
	var consoles := ShipConsoles.new()
	consoles.demo = holder
	root.add_child(consoles)
	var cc: ContactConsole = consoles._ensure_contact_console()
	cc.target_star_id = TARGET.id
	_keep.append(holder)
	_keep.append(consoles)
	return {"consoles": consoles, "cc": cc, "holder": holder}


func _decode_via_signal(cc: ContactConsole) -> void:
	for i in 9:
		cc.contact_action.emit({"kind": "decode_assign", "target": TARGET.id})


func _entry(payload: String, extra := {}) -> Dictionary:
	var e := {"kind": "sent", "payload_ids": [payload]}
	e.merge(extra, true)
	return e


func _compose(cc: ContactConsole, entry: Dictionary) -> void:
	cc.contact_action.emit({"kind": "compose_send", "entry": entry})


func _read_ndjson(path: String) -> Array:
	var rows: Array = []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var v: Variant = JSON.parse_string(line)
		if v is Dictionary:
			rows.append(v)
	return rows


func _frame(rows: Array, at: String) -> Dictionary:
	for r: Dictionary in rows:
		if str(r.get("at", "")) == at:
			return r
	return {}


# ---- the suite --------------------------------------------------------------------------------------------------

## `-- --only=m23,m25` runs a subset (used to aim one mutation at its row); the make gate runs everything.
func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for step: Array in [["m21", _m21], ["m22_m24", _m22_m24], ["m23", _m23], ["m25", _m25], ["m26", _m26], ["m27", _m27], ["m28", _m28]]:
		if only == "" or only.split(",").has(step[0]):
			(step[1] as Callable).call()
	print("contact-reply-bridge: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func _record_fixture_to(dir: String) -> int:
	var out: Array = []
	var rc := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "tools/contact_reply_fixture.gd", "--", "--out=" + dir], out, true)
	return rc


func _m21() -> void:
	var rows_s := _read_ndjson(FIXTURE_DIR + "/sol_standby.ndjson")
	var rows_e := _read_ndjson(FIXTURE_DIR + "/en_route.ndjson")
	var rows_o := _read_ndjson(FIXTURE_DIR + "/orbital_reply.ndjson")
	var s0: Dictionary = rows_s[0] if not rows_s.is_empty() else {}
	var e0: Dictionary = rows_e[0] if not rows_e.is_empty() else {}
	var arrived: Dictionary = _frame(rows_o, "arrived_reply")
	var sent: Dictionary = _frame(rows_o, "sent")
	var before: Dictionary = _frame(rows_o, "before_send")
	var dup: Dictionary = _frame(rows_o, "duplicate_refused")
	check("M2.1 every phase's hello is protocol 2.23 and the three phases really differ",
		int(s0.get("hello", {}).get("minor", 0)) == SimBridge.CHARTER_MINOR and int(e0.get("hello", {}).get("minor", 0)) == SimBridge.CHARTER_MINOR
		and int(_frame(rows_o, "arrived").get("hello", {}).get("minor", 0)) == SimBridge.CHARTER_MINOR
		and s0.get("world", {}).get("journey_state") == "idle" and e0.get("world", {}).get("ship_phase") == "cruising"
		and _frame(rows_o, "arrived").get("world", {}).get("journey_state") == "arrived"
		and float(s0.world.clock.t) < float(e0.world.clock.t) and float(e0.world.clock.t) < float(_frame(rows_o, "arrived").world.clock.t))
	check("M2.1 orbital frames: nothing before the send, sent/not-arrived hides the reply, arrival carries reply/reward/one event",
		before.get("world", {}).get("contact", {}).get("exchanges", []).is_empty() and int(before.world.contact.transmission_seq) == 1
		and sent.get("world", {}).get("contact", {}).get("exchanges", []).size() == 1 and int(sent.world.contact.transmission_seq) == 2
		and not bool(sent.world.contact.exchanges[0].get("arrived", true)) and not sent.world.contact.exchanges[0].has("outcome")
		and sent.world.contact.reply_events.is_empty()
		and arrived.get("world", {}).get("contact", {}).get("reply_events", []).size() == 1
		and str(arrived.world.contact.exchanges[0].get("outcome", "")) != "" and str(arrived.world.contact.exchanges[0].get("blueprint_id", "")) != "")
	check("M2.1 duplicate frame: already_resolved and the exchange list unchanged",
		dup.get("refused", []).size() == 1 and str(dup.refused[0].get("reason", "")) == "civic:transmission_already_resolved"
		and JSON.stringify(dup.get("world", {}).get("contact", {}).get("exchanges", [])) == JSON.stringify(arrived.get("world", {}).get("contact", {}).get("exchanges", [])))
	# An independent live bridge send must reproduce the fixture's exchange fields exactly.
	var live := _arrived()
	_decode_raw(live)
	var sent_ok := live.send([{"k": "civic_contact_action", "host_id": TARGET.id, "action": "compose_send", "tx_id": "tx1", "payload_ids": ["efficiency_blueprint"]}], 0.0)
	_tick_n(live, 3)
	var live_ex := _exchange(live, "tx1")
	var live_ev: Array = _contact(live).get("reply_events", [])
	check("M2.1 fixture exchange/reply fields equal an independent live bridge send (outcome, blueprint, trustDelta, clocks, event JSON)",
		sent_ok and not live_ex.is_empty() and not arrived.is_empty()
		and JSON.stringify(live_ex) == JSON.stringify(arrived.world.contact.exchanges[0])
		and JSON.stringify(live_ev) == JSON.stringify(arrived.world.contact.reply_events))
	live.stop()
	# Determinism: the producer run twice writes byte-identical files, equal to the checked-in ones.
	var base := ProjectSettings.globalize_path("res://.godot/tmp/contact-reply-det")
	var rc_a := _record_fixture_to(base + "-a")
	var rc_b := _record_fixture_to(base + "-b")
	var same := rc_a == 0 and rc_b == 0
	for n in ["sol_standby", "en_route", "orbital_reply"]:
		var a := FileAccess.get_file_as_bytes("%s-a/%s.ndjson" % [base, n])
		var b := FileAccess.get_file_as_bytes("%s-b/%s.ndjson" % [base, n])
		var c := FileAccess.get_file_as_bytes("%s/%s.ndjson" % [ProjectSettings.globalize_path("res://tests/fixtures/contact_reply"), n])
		same = same and a.size() > 0 and a == b and a == c
	check("M2.1 fixture producer is deterministic: two runs byte-identical and equal to the checked-in fixture", same)


func _m22_m24() -> void:
	# M2.2: one composed entry through the production signal.
	var sim := _arrived()
	_decode_raw(sim)
	var bps0 := _blueprints(sim)
	var rig := _rig(sim)
	var cc: ContactConsole = rig.cc
	_compose(cc, _entry("star_map"))
	var ex := _exchange(sim, "tx1")
	check("M2.2 production contact_action connection forwards the composed entry (a sim exchange, host and sent clock from the sim)",
		_contact(sim).get("exchanges", []).size() == 1 and str(ex.get("host_id", "")) == TARGET.id and int(_contact(sim).get("transmission_seq", 0)) == 2
		and not ex.get("arrived", true))
	_tick_n(sim, 3)
	var ex2 := _exchange(sim, "tx1")
	var bps1 := _blueprints(sim)
	check("M2.2 the payload's existing effect lands: reply, reward blueprint and host trust come from the sim",
		bool(ex2.get("arrived", false)) and str(ex2.get("outcome", "")) != "" and _host_trust(sim, TARGET.id) > 0.0
		and bps1.size() == bps0.size() + 1 and bps1.has(str(ex2.get("blueprint_id", "x"))) and not bps0.has(str(ex2.get("blueprint_id", "x"))))
	sim.stop()

	# M2.4: the identical entry (explicit tx) twice, then arrival.
	var a := _arrived()
	var single := _arrived()
	_decode_raw(a)
	_decode_raw(single)
	var bps_a0 := _blueprints(a)
	var rig_a := _rig(a)
	var entry := _entry("efficiency_blueprint", {"tx_id": "tx1"})
	_compose(rig_a.cc, entry)
	var tick_before_dup: int = int(a.world.get("tick", 0))
	_compose(rig_a.cc, entry)
	var refused_dup := a.last_refused.duplicate(true)
	_tick_n(a, 3)
	single.civic_contact_compose(TARGET.id, "tx1", ["efficiency_blueprint"])
	_tick_n(single, 3)
	var exa := _exchange(a, "tx1")
	var bps_a1 := _blueprints(a)
	var evs: Array = _contact(a).get("reply_events", [])
	check("M2.4 same entry twice resolves once: second send is already_resolved",
		int(a.world.get("tick", 0)) > tick_before_dup and refused_dup.size() == 1 and str(refused_dup[0].get("reason", "")) == "civic:transmission_already_resolved")
	check("M2.4 one exchange, one new blueprint (the record's own), seq advanced once",
		_contact(a).get("exchanges", []).size() == 1 and bps_a1.size() == bps_a0.size() + 1 and bps_a1.has(str(exa.get("blueprint_id", "x")))
		and str(exa.get("blueprint_id", "")) != "" and int(_contact(a).get("transmission_seq", 0)) == 2)
	check("M2.4 host trust delta applied exactly once (equals a single-send session) and one encoded reply event per snapshot",
		is_equal_approx(_host_trust(a, TARGET.id), _host_trust(single, TARGET.id)) and _host_trust(a, TARGET.id) > 0.0
		and JSON.stringify(_contact(a).get("exchanges", [])) == JSON.stringify(_contact(single).get("exchanges", []))
		and evs.size() == 1 and str(evs[0].get("tx_id", "")) == "tx1"
		and str((JSON.parse_string(str(evs[0].get("event_json", ""))) as Dictionary).get("id", "")) == "ev_first_contact_tx1")
	a.stop()
	single.stop()


func _m23() -> void:
	var sim := _arrived()
	_decode_raw(sim)
	var rig := _rig(sim)
	_compose(rig.cc, _entry("star_map"))
	_compose(rig.cc, _entry("efficiency_blueprint"))
	var ids: Array = []
	for e: Variant in _contact(sim).get("exchanges", []):
		ids.append(str(e.get("tx_id", "")))
	check("M2.3 forwarder tx comes only from the sim sequence: two entries record tx1 then tx2, next seq 3",
		ids == ["tx1", "tx2"] and int(_contact(sim).get("transmission_seq", 0)) == 3)
	sim.stop()
	# Negative control: a 2.21 session has no transmission_seq, so the forwarder sends nothing at all.
	var old := _arrived(SimBridge.CIVIC_MINOR)
	var orig := _rig(old)
	var tick0 := int(old.world.get("tick", -1))
	var civic0 := _civic_bytes(old)
	_compose(orig.cc, _entry("star_map"))
	check("M2.3 negative control: without the sim's transmission_seq nothing is sent (no tick, no refusal, civic unchanged)",
		not _contact(old).has("transmission_seq") and int(old.world.get("tick", -2)) == tick0 and old.last_refused.is_empty() and _civic_bytes(old) == civic0)
	# The 2.21 session still forwards the legacy actions (the civic gate is the old one, not the charter minor).
	old.civic_contact_action(TARGET.id, "decode", "deep")
	var conf_before := float(_contact(old).get("active_target_decoding", {}).get("translation_confidence", 0.0))
	orig.cc.contact_action.emit({"kind": "decode_assign", "target": TARGET.id})
	check("M2.3 a 2.21 session still forwards legacy Contact actions through the production connection (decode raises confidence)",
		float(_contact(old).get("active_target_decoding", {}).get("translation_confidence", 0.0)) > conf_before)
	old.stop()

	# The id is the sim's next sequence, not a count of forwards: after one raw send (seq 2) the first forwarded entry is tx2.
	var ahead := _arrived()
	_decode_raw(ahead)
	ahead.civic_contact_compose(TARGET.id, "tx1", ["star_map"])
	var rig_ahead := _rig(ahead)
	_compose(rig_ahead.cc, _entry("efficiency_blueprint"))
	check("M2.3 the forwarded id follows the sim sequence, not a GDScript count (raw tx1 first, then the forwarded entry is tx2, seq 3)",
		ahead.last_refused.is_empty() and not _exchange(ahead, "tx2").is_empty() and int(_contact(ahead).get("transmission_seq", 0)) == 3)
	var bare := SimBridge.civic_contact_compose_intent(TARGET.id)
	check("M2.3 the intent builder puts only the given fields on the wire (no null tx_id, payload_ids, speaker_id or hedged)",
		bare == {"k": "civic_contact_action", "host_id": TARGET.id, "action": "compose_send"}
		and SimBridge.civic_contact_compose_intent(TARGET.id, "t", ["star_map"], "v", false).size() == 7)
	ahead.stop()


func _m25() -> void:
	var sim := _arrived()
	_decode_raw(sim)
	var bps0 := _blueprints(sim)
	var base := _civic_bytes(sim)
	var host := TARGET.id
	var rows := [
		["missing tx", {"k": "civic_contact_action", "host_id": host, "action": "compose_send", "payload_ids": ["star_map"]}, "civic:transmission_missing_tx_id"],
		["empty tx", {"k": "civic_contact_action", "host_id": host, "action": "compose_send", "tx_id": "", "payload_ids": ["star_map"]}, "civic:transmission_missing_tx_id"],
		["missing payload", {"k": "civic_contact_action", "host_id": host, "action": "compose_send", "tx_id": "tx1"}, "civic:transmission_missing_payload"],
		["empty payload", {"k": "civic_contact_action", "host_id": host, "action": "compose_send", "tx_id": "tx1", "payload_ids": []}, "civic:transmission_missing_payload"],
		["unknown payload", {"k": "civic_contact_action", "host_id": host, "action": "compose_send", "tx_id": "tx1", "payload_ids": ["star_map", "not_a_payload"]}, "civic:transmission_unknown_payload"],
		["ambiguous multi", {"k": "civic_contact_action", "host_id": host, "action": "compose_send", "tx_id": "tx1", "payload_ids": ["star_map", "efficiency_blueprint"]}, "civic:transmission_ambiguous_payload"],
	]
	for row: Array in rows:
		var ok := sim.send([row[1]], 0.0)
		var untouched: bool = _civic_bytes(sim) == base and _contact(sim).get("exchanges", []).is_empty() and _contact(sim).get("reply_events", []).is_empty() \
			and int(_contact(sim).get("transmission_seq", 0)) == 1 and _blueprints(sim) == bps0
		check("M2.5 %s refuses as %s with zero effects" % [row[0], row[2]],
			ok and sim.last_refused.size() == 1 and str(sim.last_refused[0].get("reason", "")) == row[2] and untouched)
	# After every refusal the sim still has seq 1: a valid send is tx1 and records exactly one exchange.
	sim.civic_contact_compose(host, "tx1", ["star_map"])
	check("M2.5 after the whole matrix the sim state is pristine: tx1 records once and seq becomes 2",
		sim.last_refused.is_empty() and _contact(sim).get("exchanges", []).size() == 1 and int(_contact(sim).get("transmission_seq", 0)) == 2)
	sim.stop()


func _m26() -> void:
	var voice := ""
	# Oracles: the same explicit fields sent as raw wire intents to independent sessions.
	var hedged_raw := _arrived()
	voice = str(hedged_raw.civic.town.voices[0].get("id", ""))
	_decode_raw(hedged_raw)
	hedged_raw.send([{"k": "civic_contact_action", "host_id": TARGET.id, "action": "compose_send", "tx_id": "tx1", "payload_ids": ["efficiency_blueprint"], "speaker_id": voice, "hedged": true}], 0.0)
	_tick_n(hedged_raw, 3)
	var plain_raw := _arrived()
	_decode_raw(plain_raw)
	plain_raw.send([{"k": "civic_contact_action", "host_id": TARGET.id, "action": "compose_send", "tx_id": "tx1", "payload_ids": ["efficiency_blueprint"], "speaker_id": voice, "hedged": false}], 0.0)
	_tick_n(plain_raw, 3)
	var hedged_ex := _exchange(hedged_raw, "tx1")
	var plain_ex := _exchange(plain_raw, "tx1")
	check("M2.6 oracle sanity: the hedge changes the resolver's outcome (so ignoring it is detectable)",
		not hedged_ex.is_empty() and not plain_ex.is_empty() and JSON.stringify(hedged_ex) != JSON.stringify(plain_ex))
	var sim := _arrived()
	_decode_raw(sim)
	var rig := _rig(sim)
	_compose(rig.cc, _entry("efficiency_blueprint", {"speaker_id": voice, "hedged": true}))
	_tick_n(sim, 3)
	check("M2.6 explicit speaker and hedge through the production forwarder equal the raw-wire resolver record",
		JSON.stringify(_exchange(sim, "tx1")) == JSON.stringify(hedged_ex) and is_equal_approx(_host_trust(sim, TARGET.id), _host_trust(hedged_raw, TARGET.id)))
	var sim2 := _arrived()
	_decode_raw(sim2)
	var rig2 := _rig(sim2)
	_compose(rig2.cc, _entry("efficiency_blueprint", {"speaker_id": voice, "hedged": false}))
	_tick_n(sim2, 3)
	check("M2.6 an explicit un-hedged entry equals the un-hedged oracle (hedge is carried, not defaulted)",
		JSON.stringify(_exchange(sim2, "tx1")) == JSON.stringify(plain_ex))
	var ghost := _arrived()
	_decode_raw(ghost)
	var rig3 := _rig(ghost)
	var base := _civic_bytes(ghost)
	_compose(rig3.cc, _entry("efficiency_blueprint", {"speaker_id": "voice_nobody"}))
	check("M2.6 an unknown speaker is refused by the sim and leaves the civic bytes unchanged",
		ghost.last_refused.size() == 1 and str(ghost.last_refused[0].get("reason", "")) == "civic:transmission_unknown_speaker"
		and _civic_bytes(ghost) == base and _contact(ghost).get("exchanges", []).is_empty() and int(_contact(ghost).get("transmission_seq", 0)) == 1)
	for s in [hedged_raw, plain_raw, sim, sim2, ghost]:
		s.stop()


func _m27() -> void:
	var src := FileAccess.get_file_as_string("res://tests/test_protocol_221.gd")
	check("M2.7 the 2.21 test names CIVIC_MINOR for its session and never SESSION_MINOR as the ask",
		src.contains("sim.want_minor = SimBridge.CIVIC_MINOR") and not src.contains("want_minor = SimBridge.SESSION_MINOR"))
	var negotiated := {}
	for want in [21, 22, 23]:
		var s := SimBridge.new()
		s.want_minor = want
		var ok := s.start()
		negotiated[want] = int(s.hello_reply.get("proto", {}).get("minor", 0)) if ok else -1
		s.stop()
	check("M2.7 a 2.21 session stays 2.21, 22 negotiates 21 (reserved) and 23 is the latest; SESSION_MINOR is the latest",
		negotiated == {21: 21, 22: 21, 23: 23} and SimBridge.SESSION_MINOR == SimBridge.CHARTER_MINOR and SimBridge.CIVIC_MINOR == 21)
	var old := SimBridge.new()
	old.want_minor = SimBridge.CIVIC_MINOR
	var ok := old.start() and old.new_game(7, "free_nav", false)
	check("M2.7 a 2.21 civic section carries none of the 2.23 contact keys",
		ok and not _contact(old).has("transmission_seq") and not _contact(old).has("exchanges") and not _contact(old).has("reply_events"))
	old.stop()


func _m28() -> void:
	var mk := FileAccess.get_file_as_string("res://mk/contact-reply.mk")
	var bridge_ok := mk.contains("@$(SCRIPT_GATE) contact-reply-bridge-test") and mk.contains("[1-9][0-9]* passed, 0 failures$$") \
		and mk.contains("--script tests/test_contact_reply_bridge.gd") and mk.contains("test: contact-reply-bridge-test")
	var fixture_ok := mk.contains("@$(SCRIPT_GATE) contact-reply-fixture") and mk.contains("[1-9][0-9]* files, 0 failures$$") and mk.contains("--script tools/contact_reply_fixture.gd")
	check("M2.8 both new targets run through SCRIPT_GATE with a nonzero-count summary regex, and the bridge test is in make test", bridge_ok and fixture_ok)
	var tool_src := FileAccess.get_file_as_string("res://tools/contact_reply_fixture.gd")
	check("M2.8 the fixture tool exits nonzero on failures and prints its summary", tool_src.contains("quit(1 if failures else 0)") and tool_src.contains("contact-reply-fixture: %d files, %d failures"))
	var root_mk := FileAccess.get_file_as_string("res://Makefile")
	check("M2.8 Makefile includes mk/contact-reply.mk", root_mk.contains("include mk/contact-reply.mk"))
