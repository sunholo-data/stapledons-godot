extends SceneTree
## W16-2 M1: file logging, bounded redacted traces and the pure secret guard
## (design wave16-live-ai-contact-and-charter-policies, W16-2; sprint wave16-w16-2-sprint.md M1).
## Fixtures live under .godot/tmp/playtest-exporter; no real user key is read: the guard's settings
## directory is a fixture directory and every candidate value is a fixture. Values are never printed.
##   (default)       M1.1 .. M1.6
##   --only=a,b      just those tests (the named-mutation runs use it): logging, rings, scrub,
##                   candidates, parity, positive
## Run:  godot --headless --path . --script tests/test_playtest_exporter.gd

const Exporter := preload("res://ui/playtest_exporter.gd")
const Guard := Exporter.PlaytestSecretGuard

const FAKE_REGEX_KEY := "AIzaFAKE_playtest_9f27"
const FAKE_PLAIN := "plain-playtest-canary-9f27"
const FILES := ["screenshot.png", "state.json", "sim_trace.ndjson", "godot_tail.log"]
const PROSE := "unrelated prose keeps flowing"
const CANARY := "CANARY_w16_2_"

var passes := 0
var failures := 0
var scratch := ProjectSettings.globalize_path("res://.godot/tmp/playtest-exporter")
var _ran := false


func check(label: String, ok: bool) -> void:
	if ok: passes += 1
	else: failures += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", label])


func fresh(name: String) -> String:
	var d := scratch.path_join(name)
	OS.execute("/bin/rm", PackedStringArray(["-rf", d]))
	DirAccess.make_dir_recursive_absolute(d)
	return d


func put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func put_bytes(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func png_bytes() -> PackedByteArray:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.4, 0.6))
	return img.save_png_to_buffer()


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	run_all()
	return false


func run_all() -> void:
	DirAccess.make_dir_recursive_absolute(scratch)
	for v in ["GOOGLE_API_KEY", "OPENROUTER_API_KEY", "GEMINI_API_KEY", "AI_LIVE"]:
		OS.unset_environment(v)
	var tests := ["logging", "rings", "scrub", "candidates", "parity", "positive", "survivors"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			tests = Array(a.substr(7).split(","))
	for t in tests:
		if call("test_" + t) != true:
			check("test_%s ran to its end" % t, false)
	print("playtest-exporter: %d passed, %d failures" % [passes, failures])
	quit(1 if failures > 0 else 0)


# M1.1 ------------------------------------------------------------------------------------------

func test_logging() -> bool:
	var cf := ConfigFile.new()
	var err := cf.load("res://project.godot")
	check("project.godot loads", err == OK)
	check("file logging is enabled with five rotations: enable_file_logging", cf.get_value("debug", "file_logging/enable_file_logging", false) == true)
	check("file logging is enabled with five rotations: max_log_files", cf.get_value("debug", "file_logging/max_log_files", -1) == 5)
	check("file logging is enabled with five rotations: only those two keys in [debug]", cf.has_section("debug") and cf.get_section_keys("debug").size() == 2)
	return true


# M1.2 ------------------------------------------------------------------------------------------

func canary_intent(i: int) -> Dictionary:
	return {"k": "ai_open", "kind": "text", "entity_id": "e%d" % i, "req": "r%d" % i,
		"prompt": CANARY + "prompt", "body": CANARY + "body", "env": CANARY + "env",
		"cast": {"name": CANARY + "cast"}, "segments": [CANARY + "segments"], "api_key": CANARY + "key"}


func no_canary(rows: Array) -> bool:
	return not JSON.stringify(rows).contains("CANARY")


func test_rings() -> bool:
	var allowed := ["d", "tick", "k", "kind", "req", "entity_id", "reason", "outcome", "status", "route", "code"]
	var keys_ok := func(rows: Array) -> bool:
		for r in rows:
			if not r is Dictionary:
				return false
			for k in r:
				if not k in allowed:
					return false
		return true
	# SimBridge, outbound: 105 sends, one intent each.
	var sb := SimBridge.new()
	for i in 105:
		sb.trace_out(i, [canary_intent(i)])
	var rows: Array = sb.trace_rows()
	check("sim ring retains 100 summaries", rows.size() == 100)
	check("sim ring evicted the oldest five", rows[0].get("tick") == 5 and rows[99].get("tick") == 104)
	var ordered := true
	for i in range(1, rows.size()):
		ordered = ordered and rows[i]["tick"] == rows[i - 1]["tick"] + 1
	check("sim ring is chronological", ordered)
	check("sim ring rows hold allow-listed keys only", keys_ok.call(rows))
	check("sim ring rows carry the intent kind and ids", rows[0].get("k") == "ai_open" and rows[0].get("entity_id") == "e5" and rows[0].get("req") == "r5")
	check("sim ring holds no canary field or value", no_canary(rows))
	rows.clear()
	check("sim ring export is a copy, not the internal storage", sb.trace_rows().size() == 100)
	# Inbound: events, refusals, a failed status.
	var sb2 := SimBridge.new()
	for i in 105:
		sb2.trace_in(i, {"type": "state", "status": "ok", "tick": i,
			"refused": [{"i": 0, "reason": "bad_intent", "prompt": CANARY + "prompt"}],
			"events": [{"k": "ai_request", "kind": "text", "req": "r%d" % i, "entity_id": "e", "key": {"x": CANARY + "key"},
				"cast": {"name": CANARY + "cast"}, "segments": [CANARY + "segments"], "body": CANARY + "body"}]})
	var rin: Array = sb2.trace_rows()
	check("sim ring inbound: 100 summaries, newest last", rin.size() == 100 and rin[99].get("tick") == 104)
	check("sim ring inbound: allow-listed keys only", keys_ok.call(rin))
	check("sim ring inbound: no canary", no_canary(rin))
	var kinds := {}
	for r in rin:
		kinds[str(r.get("k", r.get("reason", "")))] = true
	check("sim ring inbound: event kind and refusal code are kept", kinds.has("ai_request") and kinds.has("bad_intent"))
	var sb3 := SimBridge.new()
	sb3.trace_in(1, {"type": "state", "status": "step_timeout", "tick": 1})
	check("sim ring inbound: a failed status is recorded", sb3.trace_rows().size() == 1 and sb3.trace_rows()[0].get("status") == "step_timeout")
	# Boundary 99 / 100 / 101.
	for n in [99, 100, 101]:
		var b := SimBridge.new()
		for i in n:
			b.trace_out(i, [{"k": "x"}])
		var br: Array = b.trace_rows()
		var want := mini(n, 100)
		check("sim ring boundary %d: size %d, first tick %d" % [n, want, n - want], br.size() == want and br[0]["tick"] == n - want and br[-1]["tick"] == n - 1)
	# Bounded ids.
	var bb := SimBridge.new()
	bb.trace_out(1, [{"k": "ai_open", "entity_id": "x".repeat(500), "req": "a b\"\n" + CANARY}])
	var br2: Array = bb.trace_rows()
	check("ids are bounded in length", str(br2[0].get("entity_id", "")).length() <= 64)
	check("ids carry no free text", no_canary(br2) and not str(br2[0].get("req", "")).contains(" "))
	# AiRelay ring: open() and outcomes.
	var r := AiRelay.new()
	r.enabled = true
	for i in 105:
		r.open("text", "p", "e%d" % i, {"prompt": CANARY + "prompt", "body": CANARY + "body", "cast": {"n": CANARY}, "segments": [CANARY], "api_key": CANARY})
	var ar: Array = r.trace_rows()
	check("ai ring retains 100 summaries, oldest evicted", ar.size() == 100 and ar[0].get("entity_id") == "e5" and ar[99].get("entity_id") == "e104")
	check("ai ring rows hold allow-listed keys only", keys_ok.call(ar))
	check("ai ring holds no canary field or value", no_canary(ar))
	var r2 := AiRelay.new()
	for i in 105:
		r2._on_outcome({"type": "result", "status": "error", "req": "r%d" % i, "kind": "text", "code": "timeout",
			"body": CANARY + "body", "prompt": CANARY + "prompt", "cast": CANARY})
	var or2: Array = r2.trace_rows()
	check("ai ring outcomes: 100 summaries, newest last", or2.size() == 100 and or2[99].get("req") == "r104")
	check("ai ring outcomes: code kept, allow-listed keys only, no canary", keys_ok.call(or2) and no_canary(or2) and or2[99].get("code", or2[99].get("reason")) != null)
	var r3 := AiRelay.new()
	r3.on_events([{"k": "ai_request", "kind": "text", "req": "r1", "entity_id": "e", "key": {"entity_id": "e"}, "cast": CANARY, "segments": [CANARY]}])
	var r3r: Array = r3.trace_rows()
	check("ai ring events: request summarised without bodies", r3r.size() == 1 and r3r[0].get("req") == "r1" and no_canary(r3r))
	r3r.clear()
	check("ai ring export is a copy", r3.trace_rows().size() == 1)
	return true


# M1.3 ------------------------------------------------------------------------------------------

func shape_regexes() -> Array:
	var out := []
	for p in ["AIza[0-9A-Za-z_-]+", "AQ\\.[0-9A-Za-z._-]+", "sk-[0-9A-Za-z_-]+", "Bearer\\s+\\S+", "x-goog-api-key\\S*"]:
		var re := RegEx.new()
		re.compile(p)
		out.append(re)
	return out


func has_shape(text: String) -> bool:
	for re in shape_regexes():
		if re.search(text) != null:
			return true
	return false


func test_scrub() -> bool:
	var shapes := ["AIzaSyFAKE_scrub-1234", "AQ.Ab8RN6FAKEscrub.9", "sk-fakeScrub_9981", "Bearer fakebearer.tok-77", "x-goog-api-key: fakegoogle77"]
	var d := fresh("scrub")
	var png := png_bytes()
	put_bytes(d.path_join("screenshot.png"), png)
	put(d.path_join("state.json"), JSON.stringify({"note": PROSE, "a": shapes, "nested": {"h": "Authorization: Bearer\nmultiline.tok-88"}}))
	var nd := PackedStringArray()
	for i in shapes.size():
		nd.append(JSON.stringify({"d": "out", "tick": i, "note": PROSE, "leak": shapes[i]}))
	nd.append(JSON.stringify({"note": "Bearer\nsecond.line.tok"}))
	put(d.path_join("sim_trace.ndjson"), "\n".join(nd) + "\n")
	put(d.path_join("godot_tail.log"), "line one %s\nAuthorization: Bearer\n   multiline.tok-99 trailing\n%s\n%s %s\n" % [PROSE, " ".join(shapes), shapes[0], PROSE])
	for f in ["state.json", "sim_trace.ndjson", "godot_tail.log"]:
		check("scrub fixture %s starts with a credential shape" % f, has_shape(FileAccess.get_file_as_string(d.path_join(f))))
	Guard.scrub_bundle(d)
	var state_text := FileAccess.get_file_as_string(d.path_join("state.json"))
	var state = JSON.parse_string(state_text)
	check("regex scrub: state.json still valid JSON", state is Dictionary and state.get("note") == PROSE)
	check("regex scrub: state.json has no credential shape", not has_shape(state_text))
	var nd_text := FileAccess.get_file_as_string(d.path_join("sim_trace.ndjson"))
	var valid := true
	var lines := 0
	for line in nd_text.split("\n"):
		if line == "":
			continue
		lines += 1
		valid = valid and JSON.parse_string(line) is Dictionary
	check("regex scrub: sim_trace.ndjson lines stay valid JSON", valid and lines == shapes.size() + 1)
	check("regex scrub: sim_trace.ndjson has no credential shape", not has_shape(nd_text))
	check("regex scrub: ndjson prose retained", nd_text.contains(PROSE))
	var log_text := FileAccess.get_file_as_string(d.path_join("godot_tail.log"))
	check("regex scrub: godot_tail.log has no credential shape (multiline Bearer included)", not has_shape(log_text))
	check("regex scrub: godot_tail.log prose retained", log_text.contains(PROSE) and log_text.contains("line one"))
	for s in shapes:
		check("regex scrub: shape removed everywhere: %s" % s.substr(0, 4), not (state_text + nd_text + log_text).contains(s))
	check("regex scrub does not alter PNG bytes", FileAccess.get_file_as_bytes(d.path_join("screenshot.png")) == png)
	var again := FileAccess.get_file_as_string(d.path_join("godot_tail.log"))
	Guard.scrub_bundle(d)
	check("regex scrub is deterministic and idempotent", FileAccess.get_file_as_string(d.path_join("godot_tail.log")) == again)
	return true


# M1.4 ------------------------------------------------------------------------------------------

func candidate_sources(g) -> Array:
	var out := []
	for c in g.candidates():
		out.append(str(c["source"]))
	out.sort()
	return out


func test_candidates() -> bool:
	var dir := fresh("candidates")
	var g := Guard.new()
	g.settings_dir = dir
	# Names: matching, case-insensitive, and not matching.
	g.env = {"MY_TOKEN": "tokenvalue1", "api_key": "keyvalue12", "X_SECRET": "secretval1", "DB_PASSWD": "passwdval1", "A_PASSWORD": "passwordv1",
		"BOT_PAT": "patvalue12", "SSH_AUTH_SOCK": "/tmp/authsock", "CREDENTIAL_Z": "credvalue1", "PATH": "/usr/bin:/bin:/opt", "HOME": "/home/fixture",
		"USER_NAME": "fixture-user", "9BAD_KEY": "badnamevalue", "KEY NAME": "badname-value"}
	var got := candidate_sources(g)
	check("candidates: matching names are candidates (case-insensitive, all eight filter words)", got == ["A_PASSWORD", "BOT_PAT", "CREDENTIAL_Z", "DB_PASSWD", "MY_TOKEN", "SSH_AUTH_SOCK", "X_SECRET", "api_key"])
	check("candidates: non-matching and invalid names are not", not got.has("PATH") and not got.has("HOME") and not got.has("USER_NAME") and not got.has("9BAD_KEY") and not got.has("KEY NAME"))
	# Lengths.
	g.env = {"A_KEY": "1234567", "B_KEY": "12345678", "C_KEY": ""}
	check("candidates: 7 bytes ignored, 8 bytes kept", candidate_sources(g) == ["B_KEY"])
	# Lines: CRLF, multiline, trim, PEM.
	g.env = {"M_KEY": "firstvalue1\r\nsecondvalue2", "T_KEY": "  \t spaced-value-1 \t \n\ttabbed-value-2\t", "P_KEY": "-----BEGIN PRIVATE KEY-----\nMIIBVgIBADANBgkqhkiGinner\n-----END PRIVATE KEY-----\n", "S_KEY": "short\nlongvalue-ok1\nx"}
	var vals := []
	for c in g.candidates():
		vals.append(c["value"])
	vals.sort()
	check("candidates: CRLF stripped, lines split, trimmed, PEM markers skipped, short lines dropped",
		vals == ["MIIBVgIBADANBgkqhkiGinner", "firstvalue1", "longvalue-ok1", "secondvalue2", "spaced-value-1", "tabbed-value-2"])
	check("candidates: no value keeps a CR or edge space", vals.all(func(v): return not v.contains("\r") and v == v.strip_edges()))
	# Key files.
	g.env = {}
	put(dir.path_join("ai_key_gemini"), "gemini-fixture-key-01\n")
	put(dir.path_join("ai_key_openrouter"), "openrouter-fixture-key-02")
	put(dir.path_join(".ai_key_session_gemini"), "session-gemini-fixture-03\r\n")
	put(dir.path_join(".ai_key_session_openrouter"), "session-openrouter-fixture-04")
	put(dir.path_join(".ai_key_session_other"), "session-other-fixture-05")
	put(dir.path_join("ai_key_other"), "not-a-listed-key-file-06")
	put(dir.path_join("ai_settings.cfg"), "not-a-key-file-contents-07")
	var files := candidate_sources(g)
	check("candidates: both saved and every session key file, nothing else (count %d)" % files.size(), files.size() == 5 and g.candidates().size() == 5)
	var all := ""
	for c in g.candidates():
		all += str(c["value"]) + "|"
	check("candidates: key file values read, trimmed, CR stripped", all.contains("gemini-fixture-key-01|") and all.contains("session-gemini-fixture-03|") and not all.contains("not-a-listed") and not all.contains("not-a-key-file"))
	put(dir.path_join("ai_key_gemini"), "short77")
	check("candidates: a 7-byte key file is ignored", candidate_sources(g).size() == 4)
	put(dir.path_join("ai_key_gemini"), "gemini-fixture-key-01\n")
	g.settings_dir = dir.path_join("absent")
	check("candidates: a missing settings directory yields none", g.candidates().is_empty())
	check("candidates: production default settings directory is user://", Guard.new().settings_dir == "user://")
	# Never log values: the diagnostic helper names sources only.
	g.settings_dir = dir
	check("candidates: describe() names sources and counts, never values", not g.describe().contains("fixture-key") and g.describe().contains("ai_key_gemini"))
	return true


# M1.5 / M1.6 -----------------------------------------------------------------------------------

const SHELL_ENV := {"PLAYTEST_FAKE_KEY": FAKE_REGEX_KEY, "PLAYTEST_FAKE_PLAIN_KEY": FAKE_PLAIN}


func set_shell_env(on: bool) -> void:
	for k in SHELL_ENV:
		if on:
			OS.set_environment(k, SHELL_ENV[k])
		else:
			OS.unset_environment(k)


## Shell verdict for a bundle directory: true = blocked (rc 1). rc 2 is a harness error (reported as such).
func shell_blocked(bundle: String, tmp: String) -> int:
	var out := []
	OS.set_environment("TMPDIR", tmp)
	var rc := OS.execute("sh", PackedStringArray([ProjectSettings.globalize_path("res://tools/evidence_secret_guard.sh"), bundle]), out, true)
	OS.unset_environment("TMPDIR")
	return rc


func make_bundle(name: String, plant: Dictionary = {}) -> String:
	var d := fresh(name)
	var texts := {"state.json": "{\"note\":\"" + PROSE + "\"}", "sim_trace.ndjson": "{\"d\":\"out\",\"tick\":1}\n", "godot_tail.log": "boot ok " + PROSE + "\n"}
	for f in texts:
		var t: String = texts[f]
		if plant.has(f):
			t += " " + str(plant[f]) + "\n"
		put(d.path_join(f), t)
	var png := png_bytes()
	if plant.has("screenshot.png"):
		png.append_array(str(plant["screenshot.png"]).to_utf8_buffer())
	put_bytes(d.path_join("screenshot.png"), png)
	return d


func guard_for(keys_dir: String) -> Object:
	var g := Guard.new()
	g.settings_dir = keys_dir
	return g


func test_parity() -> bool:
	var keys := fresh("parity_keys")
	put(keys.path_join("ai_key_gemini"), FAKE_REGEX_KEY)
	put(keys.path_join("ai_key_openrouter"), FAKE_PLAIN)
	var tmp := fresh("parity_tmp")
	set_shell_env(true)
	var g := guard_for(keys)
	for f in FILES:
		for value in [FAKE_REGEX_KEY, FAKE_PLAIN]:
			var tag := "%s in %s" % ["regex-shaped value" if value == FAKE_REGEX_KEY else "non-regex value", f]
			var d := make_bundle("parity_" + f.get_basename() + str(value.length()), {f: value})
			var gd_pre: bool = not g.scan_bundle(d).is_empty()
			var sh_pre := shell_blocked(d, tmp)
			check("parity pre-scrub, %s: both block" % tag, gd_pre and sh_pre == 1)
			Guard.scrub_bundle(d)
			var gd_post: bool = not g.scan_bundle(d).is_empty()
			var sh_post := shell_blocked(d, tmp)
			check("parity post-scrub, %s: verdicts agree (shell rc %d)" % [tag, sh_post], gd_post == (sh_post == 1) and sh_post != 2)
			if f == "screenshot.png" or value == FAKE_PLAIN:
				check("scrub alone cannot clear %s: both still block" % tag, gd_post and sh_post == 1)
			else:
				check("scrub clears the regex-shaped value in %s: both pass" % tag, not gd_post and sh_post == 0)
	set_shell_env(false)
	return true


func test_positive() -> bool:
	var keys := fresh("positive_keys")
	put(keys.path_join("ai_key_gemini"), FAKE_REGEX_KEY)
	put(keys.path_join("ai_key_openrouter"), FAKE_PLAIN)
	var tmp := fresh("positive_tmp")
	set_shell_env(true)
	OS.set_environment("PLAYTEST_FAKE_SHORT_KEY", "short77")
	var g := guard_for(keys)
	check("positive: the candidates are present", g.candidates().size() >= 2 and candidate_sources(g).has("ai_key_gemini"))
	var clean := make_bundle("positive_clean")
	check("clean four-file bundle: GDScript guard passes", g.scan_bundle(clean).is_empty())
	check("clean four-file bundle: shell guard passes (rc 0)", shell_blocked(clean, tmp) == 0)
	var shapes := make_bundle("positive_shapes", {"state.json": "AIzaUNKNOWN_regex_only_77 sk-unknownvalue99", "sim_trace.ndjson": "Bearer unknownbearer77", "godot_tail.log": "AQ.UnknownShape.88 x-goog-api-key: unknown77", "screenshot.png": ""})
	var pre_gd: bool = g.scan_bundle(shapes).is_empty()
	var pre_sh := shell_blocked(shapes, tmp)
	check("regex-only unknown values, pre-scrub: guards agree and pass (value-based)", pre_gd and pre_sh == 0)
	Guard.scrub_bundle(shapes)
	check("regex-only bundle, scrubbed: GDScript guard passes", g.scan_bundle(shapes).is_empty())
	check("regex-only bundle, scrubbed: shell guard passes (rc 0)", shell_blocked(shapes, tmp) == 0)
	check("regex-only bundle, scrubbed: no credential shape remains", not has_shape(FileAccess.get_file_as_string(shapes.path_join("state.json")) + FileAccess.get_file_as_string(shapes.path_join("godot_tail.log"))))
	var short := make_bundle("positive_short", {"state.json": "short77", "godot_tail.log": "short77", "screenshot.png": "short77", "sim_trace.ndjson": "short77"})
	check("7-byte value is ignored by the GDScript guard", g.scan_bundle(short).is_empty())
	check("7-byte value is ignored by the shell guard (rc 0)", shell_blocked(short, tmp) == 0)
	OS.unset_environment("PLAYTEST_FAKE_SHORT_KEY")
	set_shell_env(false)
	return true


# M1 judge survivors: the production call sites, not the helpers ---------------------------------

class AcceptBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return true


func rows_with(rows: Array, d: String) -> Array:
	return rows.filter(func(r): return r.get("d") == d)


func relay_in(name: String) -> AiRelay:
	var cache := AiCache.new()
	cache.library_dir = fresh(name)
	cache.core_dir = cache.library_dir.path_join("no_core")
	var r := AiRelay.new(AcceptBridge.new(), cache)
	r.enabled = true
	return r


func test_survivors() -> bool:
	# 1 and 2: SimBridge._send and ._finish on a fake sim process (tests/fixtures/fake_sim.py, mode ok).
	var b := SimBridge.new()
	b.launch_override = {"bin": "python3", "args": PackedStringArray([ProjectSettings.globalize_path("res://tests/fixtures/fake_sim.py"), "ok"])}
	var up: bool = b.start() and b.new_game(1)
	check("survivors: fake sim starts", up)
	if up:
		var sent: bool = b.send([{"k": "ai_open", "kind": "text", "entity_id": "orb_sol-a:1", "prompt": CANARY + "p"}], 0.0)
		var out_rows := rows_with(b.trace_rows(), "out")
		check("_send records the outbound intent (production path)", sent and out_rows.size() == 1 and out_rows[0].get("k") == "ai_open" and out_rows[0].get("tick") == int(b.world["tick"]))
		b.state = {"type": "state", "status": "ok", "tick": 99, "changes": {}, "refused": [{"i": 0, "reason": "bad_intent"}],
			"events": [{"k": "ai_request", "kind": "text", "req": "r7", "entity_id": "e7", "body": CANARY}]}
		var before := b.trace_rows().size()
		var fin: bool = b._finish(99)
		var rows: Array = b.trace_rows()
		check("_finish records the inbound refusal and event (production path)", fin and rows.size() == before + 2
			and rows_with(rows, "refused").size() == 1 and rows_with(rows, "event").size() == 1 and rows_with(rows, "event")[0].get("req") == "r7" and no_canary(rows))
		b.stop()
	# 3: AiRelay forward (a cache miss, a route, the bridge accepts).
	var r := relay_in("surv_forward")
	r.on_events([{"k": "ai_request", "req": "f1", "kind": "text", "purpose": "line", "entity_id": "medic",
		"key": {"kind": "text", "entity_id": "medic", "emotion": "-", "age_stage": 0, "variant": "-"}}])
	var fw := rows_with(r.trace_rows(), "forward")
	check("AiRelay records a forwarded request with its route", fw.size() == 1 and fw[0].get("req") == "f1" and fw[0].get("kind") == "text" and fw[0].get("route", "") != "")
	# 4: AiRelay hit (a library portrait).
	var hr := relay_in("surv_hit")
	var entry := {"key": {"kind": "portrait", "entity_id": "medic", "emotion": "sad", "age_stage": 0, "variant": "0"}, "sha256": "h1", "mime": "image/png", "bytes": 3, "ext": "png", "width": 2, "height": 2}
	FileAccess.open(hr.cache.library_dir.path_join("index.ndjson"), FileAccess.WRITE).store_string(JSON.stringify(entry) + "\n")
	hr.cache.load_layers()
	hr.on_events([{"k": "ai_request", "req": "h9", "kind": "portrait", "purpose": "line", "entity_id": "medic", "key": entry["key"]}])
	var hits := rows_with(hr.trace_rows(), "hit")
	check("AiRelay records a cache hit", hr.hits == 1 and hits.size() == 1 and hits[0].get("req") == "h9" and hits[0].get("kind") == "portrait")
	# 5: outcome, the ok path.
	var orr := relay_in("surv_outcome")
	orr._on_outcome({"type": "result", "status": "ok", "req": "o1", "kind": "text", "sha256": "abc", "body": CANARY + "body"})
	var oc := rows_with(orr.trace_rows(), "outcome")
	check("AiRelay records an ok outcome", oc.size() == 1 and oc[0].get("status") == "ok" and oc[0].get("req") == "o1" and oc[0].get("kind") == "text" and no_canary(orr.trace_rows()))
	# 6: cancel.
	var cr := relay_in("surv_cancel")
	cr._on_outcome({"type": "result", "status": "error", "req": "c1", "kind": "text", "code": "timeout"})
	var cc := rows_with(cr.trace_rows(), "cancel")
	check("AiRelay records a cancel with its reason", cc.size() == 1 and cc[0].get("req") == "c1" and cc[0].get("reason") == "timeout")
	# 7: the outcome code survives the allow-list.
	var ob := SimBridge.new()
	ob.trace_in(3, {"status": "ok", "events": [{"k": "ai_accepted", "req": "a1", "outcome": "accepted", "body": CANARY}]})
	var orows := ob.trace_rows()
	check("the outcome field survives the allow-list", orows.size() == 1 and orows[0].get("outcome") == "accepted" and no_canary(orows))
	# 8: ids with - and : are kept verbatim.
	check("trace_clean keeps an id like orb_sol-a:1 verbatim", SimBridge.trace_clean("orb_sol-a:1") == "orb_sol-a:1" and SimBridge.trace_clean("a b") == "?")
	var ib := SimBridge.new()
	ib.trace_out(1, [{"k": "ai_open", "entity_id": "orb_sol-a:1", "req": "r-1:2"}])
	check("a row keeps - and : in ids", ib.trace_rows()[0].get("entity_id") == "orb_sol-a:1" and ib.trace_rows()[0].get("req") == "r-1:2")
	return true
