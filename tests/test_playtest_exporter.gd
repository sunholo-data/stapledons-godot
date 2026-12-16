extends SceneTree
## W16-2 M1: file logging, bounded redacted traces and the pure secret guard
## (design wave16-live-ai-contact-and-charter-policies, W16-2; sprint wave16-w16-2-sprint.md M1).
## Fixtures live under .godot/tmp/playtest-exporter; no real user key is read: the guard's settings
## directory is a fixture directory and every candidate value is a fixture. Values are never printed.
##   (default)       M1.1 .. M1.6, then M2.1 .. M2.7 and the hook checks
##   --only=a,b      just those tests (the named-mutation runs use it): logging, rings, scrub,
##                   candidates, parity, positive, survivors, bundle, entry, inert, refuse, pngguard,
##                   success, failures, pipe, exitleak, termtrap, sigkilled, toast, teardown, review, wrapper, signals
##   --only=groupstress  opt-in, required for M6 (3,000 serial wrapper runs)
## M2 fixtures: tests/fixtures/playtest_gcloud.sh is the fake gcloud (never a real upload); the seams on
## PlaytestExporter replace only display/automation predicates, capture, scratch paths, clock/id and the CLI.
## Run:  godot --headless --path . --script tests/test_playtest_exporter.gd

var Exporter: GDScript
var Guard: GDScript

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
	Exporter = load("res://ui/playtest_exporter.gd") as GDScript
	if Exporter == null or not Exporter.can_instantiate():
		print("playtest-exporter: FAIL cannot load res://ui/playtest_exporter.gd")
		quit(1)
		return
	Guard = Exporter.PlaytestSecretGuard
	clear_fake()
	DirAccess.make_dir_recursive_absolute(scratch)
	for v in ["GOOGLE_API_KEY", "OPENROUTER_API_KEY", "GEMINI_API_KEY", "AI_LIVE"]:
		OS.unset_environment(v)
	var tests := ["logging", "rings", "scrub", "candidates", "parity", "positive", "survivors",
		"bundle", "entry", "inert", "refuse", "pngguard", "success", "failures", "pipe", "exitleak", "termtrap", "sigkilled", "toast", "teardown", "review", "wrapper", "signals"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			tests = Array(a.substr(7).split(","))
	for t in tests:
		if await call("test_" + t) != true:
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
	var g = Guard.new()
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
	var g = Guard.new()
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


# M2 ----------------------------------------------------------------------------------------------

const FAKE_CLI := "res://tests/fixtures/playtest_gcloud.sh"
const MISSING_CLI := "res://tests/fixtures/playtest_gcloud_missing"
const DEV := "gs://stapledons-voyage-dev-builds/playtest-logs/"
const REFUSE := "Close AI settings to export a playtest log"
const SECTIONS := ["build", "os", "station", "clock", "journey", "orbit", "contact", "charter", "event_deck", "ai"]

var captures := 0
var id_seq := 0


func g(p: String) -> String:
	return ProjectSettings.globalize_path(p)


func set_fake(log: String, mode := "ok", fail_cp := 0) -> void:
	OS.set_environment("PLAYTEST_FAKE_GCLOUD_LOG", log)
	OS.set_environment("PLAYTEST_FAKE_GCLOUD_MODE", mode)
	OS.set_environment("PLAYTEST_FAKE_GCLOUD_FAIL_CP", str(fail_cp))


func clear_fake() -> void:
	for v in ["PLAYTEST_FAKE_GCLOUD_LOG", "PLAYTEST_FAKE_GCLOUD_MODE", "PLAYTEST_FAKE_GCLOUD_FAIL_CP"]:
		OS.unset_environment(v)


func receipts(log: String) -> Array:
	return Array(FileAccess.get_file_as_string(log).split("\n")).filter(func(l): return l.begins_with("ARGV "))


func test_wrapper() -> bool:
	var raw: String = Exporter.build_argv("c", ["a"], "d", 60, "p")[1]
	const DOLLAR_ESCAPE := "\\$"
	check("M5.5 shell escapes", raw.contains(DOLLAR_ESCAPE) and not raw.replace(DOLLAR_ESCAPE, "").contains("$"))
	var whitespace := RegEx.create_from_string("\\s+")
	var program := whitespace.sub(raw.replace(DOLLAR_ESCAPE, "$"), " ", true)
	var wait_for_exit := program.find("sigsuspend($mask) until $done;")
	var disarm := program.find("alarm 0;")
	var kill_group := program.find("kill 9, -$p;", disarm) if disarm >= 0 else -1
	var reap := program.find("waitpid($p, 0)")
	check("M5.2 kill before reap", wait_for_exit >= 0 and wait_for_exit < disarm
		and disarm < kill_group and kill_group < reap and program.count("waitpid") == 1)
	check("M5.2 wrapper failure codes", program.contains("exit 125 unless defined $p;")
		and program.contains("setpgrp(0, 0) or getpgrp() == $$ or exit 125;") and program.contains("exec @ARGV; exit 127;"))
	check("M7.1 child mask restore or exit 125",
		program.contains("sigprocmask(SIG_SETMASK, $mask) or exit 125;"))
	check("M7.2 block signals or exit 125",
		program.contains("sigprocmask(SIG_BLOCK, POSIX::SigSet->new(SIGCHLD, SIGALRM), $mask) or exit 125;"))
	check("M7.3 install CHLD handler or exit 125",
		program.contains("sigaction(SIGCHLD, $act) or exit 125;"))
	check("M7.4 reap expected child or exit 125",
		program.contains("waitpid($p, 0) == $p or exit 125;"))
	check("M6.7 alarm TERM before KILL",
		program.contains("local $SIG{ALRM} = sub { kill 15, -$p; kill 9, -$p; exit 142 };"))

	var dir := fresh("wrapper_auth")
	var log := dir.path_join("fake.log")
	set_fake(log, "auth")
	var result: Dictionary = Exporter._upload(g(FAKE_CLI), [dir.path_join("state.json")], dir,
		dir.path_join("latest.json"), dir.path_join("remote.json"), 10, OS.get_environment("PATH"))
	clear_fake()
	check("M5.5 captured auth stderr", result.rc == 1 and result.out.contains("gcloud auth login"))
	check("M5.5 one auth receipt", receipts(log).size() == 1)
	return true


const M6_DRIVER := r"""
use POSIX qw(SIG_SETMASK SIGCHLD SIGALRM sigprocmask);
my ($path, $fixture, $mode) = @ARGV;
open my $fh, "<", $path or die "$path: $!";
my $w = do { local $/; <$fh> };
close $fh;
if ($mode eq "stress") {
  my ($runs, $ok, $setup, $other) = (0, 0, 0, 0);
  for (1..3000) {
    my $s = system("/usr/bin/perl", "-e", $w, "/usr/bin/true");
    ++$runs;
    if ($s == 0) { ++$ok }
    elsif ($s == (125 << 8)) { ++$setup }
    else { ++$other }
  }
  print "runs=$runs ok=$ok setup=$setup other=$other\n";
  exit($ok == $runs ? 0 : 1);
}
if ($mode eq "leader" || $mode eq "nonleader") {
  exec "/usr/bin/perl", "-e", $w, "/usr/bin/true";
  exit 126;
}
my $m = POSIX::SigSet->new();
$m->addset(SIGCHLD) if $mode eq "chld";
$m->addset(SIGALRM) if $mode eq "slow";
sigprocmask(SIG_SETMASK, $m) or exit 126;
exec "/usr/bin/perl", "-e", $w, "/usr/bin/perl", $fixture, $mode;
exit 126;
"""

const M6_CLI := r"""
use POSIX qw(SIG_BLOCK SIGCHLD SIGALRM sigprocmask);
my $m = POSIX::SigSet->new();
sigprocmask(SIG_BLOCK, POSIX::SigSet->new(), $m) or exit 126;
$| = 1;
print 0+$m->ismember(SIGCHLD), " ", 0+$m->ismember(SIGALRM), "\n";
sleep 3 if $ARGV[0] eq "slow";
if ($ARGV[0] eq "stop") {
  my $id = $$;
  my $watch = fork();
  exit 126 unless defined $watch;
  if (!$watch) { sleep 4; kill "CONT", $id if getppid() == $id; exit 0 }
  print "stopping\n";
  kill "STOP", $$ or exit 126;
}
exit 42;
"""


func m6_scratch() -> String:
	var dir := fresh("m6")
	put(dir.path_join("driver.pl"), M6_DRIVER)
	put(dir.path_join("cli.pl"), M6_CLI)
	return dir


func m6_program(seconds: int) -> String:
	return Exporter.build_argv("c", ["a"], "d", seconds, "p")[1].replace("\\$", "$")


func m6_run(dir: String, program: String, mode: String) -> Dictionary:
	var path := dir.path_join(mode + ".pl")
	put(path, program)
	var out := []
	var start := Time.get_ticks_msec()
	var rc := OS.execute("/usr/bin/perl",
		PackedStringArray([dir.path_join("driver.pl"), path, dir.path_join("cli.pl"), mode]), out, true)
	var elapsed := Time.get_ticks_msec() - start
	var output := str(out[0]).strip_edges() if not out.is_empty() else ""
	print("  M6 %s rc=%d elapsed=%d ms" % [mode, rc, elapsed])
	print("  M6 %s output=%s" % [mode, JSON.stringify(output)])
	return {"rc": rc, "out": output, "elapsed": elapsed}


func test_groupstress() -> bool:
	var result := m6_run(m6_scratch(), m6_program(10), "stress")
	check("M6.1 true x3000 no exit 125",
		result.rc == 0 and result.out == "runs=3000 ok=3000 setup=0 other=0")
	return true


func test_signals() -> bool:
	var dir := m6_scratch()
	var program := m6_program(10)
	const CHILD_GROUP := "setpgrp(0, 0)"
	const PARENT_GROUP := "setpgrp($p, $p);\n"
	const FORCE_LEADER_FAILURE := "do { for (1..2000) { last if getpgrp() == $$; select undef, undef, undef, 0.001 } exit 126 unless getpgrp() == $$; 0 }"
	var leader := m6_run(dir, program.replace(CHILD_GROUP, FORCE_LEADER_FAILURE), "leader")
	var nonleader := m6_run(dir, program.replace(PARENT_GROUP, "").replace(CHILD_GROUP, "0"), "nonleader")
	check("M6.2 group leadership required", program.count(CHILD_GROUP) == 1 and program.count(PARENT_GROUP) == 1
		and leader.rc == 0 and leader.out == "" and nonleader.rc == 125 and nonleader.out == "")

	var clear := m6_run(dir, program, "clear")
	check("M6.3 CLI mask restored", clear.out == "0 0" and clear.rc == 42)
	var chld := m6_run(dir, m6_program(2), "chld")
	check("M6.4 inherited CHLD wakes", chld.out == "1 0" and chld.rc == 42)
	var slow := m6_run(dir, m6_program(1), "slow")
	check("M6.5 inherited ALRM fires", slow.out == "0 1" and slow.rc == 142 and slow.elapsed < 5000)
	var stopped := m6_run(dir, m6_program(1), "stop")
	check("M6.6 stopped CLI times out", stopped.out == "0 0\nstopping"
		and stopped.rc == 142 and stopped.elapsed < 5000)
	return true


## The seams of a windowed-behaviour exporter: only display/automation predicates, capture, scratch paths,
## clock/id and the CLI are replaced; everything else is the production code.
func seams(ex, base: String) -> void:
	DirAccess.make_dir_recursive_absolute(base.path_join("keys"))
	ex.export_root = base.path_join("exports")
	ex.log_path = base.path_join("godot.log")
	ex.settings_dir = base.path_join("keys")
	ex.headless_fn = func() -> bool: return false
	ex.args = {}
	ex.panel_visible_fn = func() -> bool: return false
	ex.capture_fn = func() -> PackedByteArray:
		captures += 1
		return png_bytes()
	ex.id_fn = func() -> String:
		id_seq += 1
		return "20261213T1015%02d-ab12cd" % id_seq
	ex.env = {}
	ex.alarm_seconds = 10
	ex.cli_path_override = "/nonexistent/playtest/gcloud"
	ex.trace_fn = func() -> Array: return []


func make_ex(name: String, in_tree := true) -> Node:
	captures = 0
	id_seq = 0
	var host := Node.new()
	root.add_child(host)
	var ex = Exporter.new()
	seams(ex, fresh(name))
	if in_tree:
		root.add_child(ex)
	ex.setup(host)
	return ex


## Wait (bounded) until the exporter has no export in flight.
func settle(ex, ms := 5000) -> bool:
	var deadline := Time.get_ticks_msec() + ms
	while ex.busy() and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout
	return not ex.busy()


func export_dirs(ex) -> Array:
	var da := DirAccess.open(ex.export_root)
	return Array(da.get_directories()) if da != null else []


func f9() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_F9
	e.physical_keycode = KEY_F9
	e.pressed = true
	return e


func local_toast(id: String, reason: String) -> String:
	return "\u26a0 Upload failed (%s), saved locally: user://playtest_exports/%s" % [reason, id]


func blocked_toast(id: String) -> String:
	return "\u26a0 Upload blocked (secret value found), saved locally: user://playtest_exports/%s" % id


func new_demo() -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	demo.setup_options = {"stars": false, "background": false, "live_start": true, "sky_state": "rest", "from_menu": true, "settings_dir": "user://test_playtest_exporter"}
	DirAccess.make_dir_recursive_absolute("user://test_playtest_exporter")
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	return demo


# M2.1 -------------------------------------------------------------------------------------------

func test_bundle() -> bool:
	var ex = make_ex("bundle")
	var text := ""
	var i := 0
	while text.length() < 70000:
		text += "line %06d ok\n" % i
		i += 1
	put(ex.log_path, text)
	var src := text.to_utf8_buffer()
	ex.trace_fn = func() -> Array:
		var rows := []
		for k in 105:
			rows.append({"d": "out", "tick": k, "k": "plan", "req": "r%d" % k})
		return rows
	ex.state_fn = func() -> Dictionary:
		var s: Dictionary = ex.build_state()
		s["prompt"] = "say AIzaSyCANARY_w16_2 and sk-canary123 then Bearer tok123canary ok"
		s["nested"] = {"k": ["AQ.Ab8canary", "x-goog-api-key: zzz"]}
		return s
	var st = await ex.request_export()
	check("M2.1 the export reaches the upload step (%s)" % st, st == "failed" and await settle(ex))
	var id := "20261213T101501-ab12cd"
	var dir: String = ex.export_root.path_join(id)
	check("M2.1 the bundle lives at export_root/<UTC-stamp>-<shortid>", export_dirs(ex) == [id])
	var da := DirAccess.open(dir)
	var files: Array = Array(da.get_files()) if da != null else []
	files.sort()
	var want := FILES.duplicate()
	want.sort()
	check("M2.1 exactly four files %s" % [files], files == want and da.get_directories().is_empty())
	var img := Image.new()
	check("M2.1 screenshot.png is a valid 2x2 PNG", img.load_png_from_buffer(FileAccess.get_file_as_bytes(dir.path_join("screenshot.png"))) == OK and img.get_size() == Vector2i(2, 2))
	var state = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("state.json")))
	check("M2.1 state.json has every required section", state is Dictionary and SECTIONS.all(func(k): return state.has(k)))
	var trace := Array(FileAccess.get_file_as_string(dir.path_join("sim_trace.ndjson")).strip_edges().split("\n"))
	var first = JSON.parse_string(trace[0]) if trace.size() > 0 else null
	var last = JSON.parse_string(trace[-1]) if trace.size() > 0 else null
	check("M2.1 sim_trace.ndjson has 100 rows, the newest (%d)" % trace.size(), trace.size() == 100 and first is Dictionary and int(first["tick"]) == 5 and int(last["tick"]) == 104)
	var tail := FileAccess.get_file_as_bytes(dir.path_join("godot_tail.log"))
	check("M2.1 godot_tail.log is exactly the last 65536 bytes of the log", tail.size() == 65536 and tail == src.slice(src.size() - 65536))
	var shapes := false
	for f in ["state.json", "sim_trace.ndjson", "godot_tail.log"]:
		shapes = shapes or has_shape(FileAccess.get_file_as_string(dir.path_join(f)))
	check("M2.1 no unredacted credential shape in any text artifact", not shapes)
	check("M2.1 a missing CLI is 'no gcloud' and the bundle is kept", ex.toast_log == [local_toast(id, "no gcloud")])
	var re := RegEx.new()
	re.compile("^[0-9]{8}T[0-9]{6}-[0-9a-f]{6,}$")
	check("M2.1 the default id is <UTC-stamp>-<shortid>", re.search(Exporter.new().new_id()) != null)
	ex.queue_free()
	return true


# M2.2 + hooks (the production entry points, through the demo) ---------------------------------------

func test_entry() -> bool:
	var demo = await new_demo()
	var cons = demo.consoles
	var ex = cons.exporter
	check("hook: ShipConsoles.setup owns one exporter in the tree (it polls the worker) with a tree-attached button", ex != null and ex.is_inside_tree() and ex.button != null and ex.button.is_inside_tree() and ex.button.text.contains("F9"))
	if ex == null:
		demo.queue_free()
		return true
	captures = 0
	id_seq = 0
	seams(ex, fresh("entry"))
	ex.button.pressed.emit()
	await settle(ex)
	check("M2.2 the button exports once (capture %d)" % captures, captures == 1 and export_dirs(ex) == ["20261213T101501-ab12cd"])
	root.push_input(f9(), false)
	await process_frame
	await settle(ex)
	check("hook: F9 through ShipConsoles' key handler exports once (capture %d)" % captures, captures == 2 and export_dirs(ex).size() == 2 and ex.guard_scans == 2)
	var spare := f9()
	spare.pressed = false
	root.push_input(spare, false)
	await process_frame
	check("M2.2 a key release does not export", captures == 2)
	demo.setup_options["record"] = "audit"
	cons._layout_panel()
	check("hook: the audit refresh hides the button in the chrome layout (_keep_chrome_z_order)", not ex.button.visible)
	cons._keep_chrome_z_order()
	check("M2.2 the button stays hidden at every audit layout update", not ex.button.visible)
	demo.setup_options.erase("record")
	cons._layout_panel()
	check("M2.2 the button returns when the audit ends", ex.button.visible)
	ex.button.position = Vector2.ZERO
	cons._keep_chrome_z_order()
	check("hook: the chrome layout places the button top-right", ex.button.position.x > 100.0)
	# M2.4 production predicate: the AI settings panel read through demo.ai_session.indicator.panel.
	var ind = demo.ai_session.indicator if demo.ai_session != null else null
	check("M2.4 the demo has an AI indicator to read", ind != null)
	if ind != null:
		ex.panel_visible_fn = Callable()
		ind.toggle_panel()
		var toasts: int = ex.toast_log.size()
		var dirs := export_dirs(ex).size()
		ex.button.pressed.emit()
		check("M2.4 the default predicate sees the open AI panel and refuses before capture", ind.panel.visible and captures == 2 and export_dirs(ex).size() == dirs and ex.toast_log.size() == toasts + 1 and ex.toast_log[-1] == REFUSE)
	demo.queue_free()
	await process_frame
	return true


# M2.3 -------------------------------------------------------------------------------------------

func test_inert() -> bool:
	var ex = make_ex("inert")
	ex.cli_path_override = g(FAKE_CLI)
	var log: String = ex.export_root.get_base_dir().path_join("fake.log")
	set_fake(log)
	check("M2.3 the test host is headless", DisplayServer.get_name() == "headless")
	ex.headless_fn = Callable()
	var st = await ex.request_export()
	var quiet := func(label: String, st2) -> void:
		check("M2.3 %s: inert, no directory, capture, worker, receipt or toast" % label, st2 == "inert" and not DirAccess.dir_exists_absolute(ex.export_root)
			and captures == 0 and ex.threads_started == 0 and not FileAccess.file_exists(log) and ex.toast_log.is_empty())
	quiet.call("natural headless", st)
	check("M2.3 headless F9 is not consumed", not ex.handle_key(f9()))
	for flag in AiSettings.AUTOMATION_FLAGS:
		ex.headless_fn = func() -> bool: return false
		ex.args = {flag: "x"}
		quiet.call("--" + flag, await ex.request_export())
	ex.args = {}
	var ok = await ex.request_export()
	await settle(ex)
	check("M2.3 control: no flag and not headless exports", ok != "inert" and captures == 1 and DirAccess.dir_exists_absolute(ex.export_root))
	clear_fake()
	ex.queue_free()
	return true


# M2.4 -------------------------------------------------------------------------------------------

func test_refuse() -> bool:
	var ex = make_ex("refuse")
	ex.cli_path_override = g(FAKE_CLI)
	var log: String = ex.export_root.get_base_dir().path_join("fake.log")
	set_fake(log)
	ex.panel_visible_fn = func() -> bool: return true
	var a = await ex.request_export()
	var b = ex.handle_key(f9())
	ex.button.pressed.emit()
	check("M2.4 refused through request, F9 and the button", a == "panel" and b)
	check("M2.4 exact refusal toast each time", ex.toast_log == [REFUSE, REFUSE, REFUSE])
	check("M2.4 nothing is captured, written or sent", captures == 0 and not DirAccess.dir_exists_absolute(ex.export_root) and not FileAccess.file_exists(log) and ex.threads_started == 0)
	clear_fake()
	ex.queue_free()
	return true


# M2.5 -------------------------------------------------------------------------------------------

func test_pngguard() -> bool:
	var ex = make_ex("pngguard")
	ex.cli_path_override = g(FAKE_CLI)
	var log: String = ex.export_root.get_base_dir().path_join("fake.log")
	set_fake(log)
	put(ex.settings_dir.path_join("ai_key_gemini"), FAKE_PLAIN + "\n")
	var dirty := png_bytes()
	dirty.append_array(FAKE_PLAIN.to_utf8_buffer())
	ex.capture_fn = func() -> PackedByteArray: return dirty
	var st = await ex.request_export()
	var id := "20261213T101501-ab12cd"
	var dir: String = ex.export_root.path_join(id)
	var files: Array = Array(DirAccess.open(dir).get_files())
	files.sort()
	var want := FILES.duplicate()
	want.sort()
	check("M2.5 a value only in the PNG blocks the upload with the exact toast", st == "blocked" and ex.toast_log == [blocked_toast(id)])
	check("M2.5 zero CLI calls (no receipt, no worker)", not FileAccess.file_exists(log) and ex.threads_started == 0)
	check("M2.5 all four local files remain", files == want)
	var gd = Guard.new()
	gd.settings_dir = ex.settings_dir
	gd.env = {}
	check("M2.5 the guard hit is the PNG alone", gd.scan_bundle(dir) == ["ai_key_gemini@screenshot.png"])
	ex.capture_fn = func() -> PackedByteArray: return png_bytes()
	var st2 = await ex.request_export()
	await settle(ex)
	check("M2.5 control: the same keys with a clean PNG reach the CLI", st2 == "uploading" and receipts(log).size() == 2 and ex.toast_log[-1].begins_with("\u2713 Playtest log uploaded"))
	clear_fake()
	ex.queue_free()
	return true


# M2.6 -------------------------------------------------------------------------------------------

func test_success() -> bool:
	var had := OS.has_environment("CLOUDSDK_CONFIG")
	var orig := OS.get_environment("CLOUDSDK_CONFIG")
	var sentinel := "/sentinel/cloudsdk-playtest-fixture"
	check("M2.6 the default alarm is 60 s", Exporter.new().alarm_seconds == 60)
	for arm in ["unset", "sentinel"]:
		if arm == "unset":
			OS.unset_environment("CLOUDSDK_CONFIG")
		else:
			OS.set_environment("CLOUDSDK_CONFIG", sentinel)
		var ex = make_ex("success_" + arm)
		ex.alarm_seconds = 60
		ex.cli_path_override = g(FAKE_CLI)
		var log: String = ex.export_root.get_base_dir().path_join("fake.log")
		set_fake(log)
		var want_path := "PATH=/opt/homebrew/bin:/usr/local/bin:" + OS.get_environment("PATH")
		var st = await ex.request_export()
		var done: bool = await settle(ex)
		var id := "20261213T101501-ab12cd"
		check("M2.6 [%s] uploading, then both copies done" % arm, st == "uploading" and done)
		check("M2.6 [%s] exactly the success toast" % arm, ex.toast_log == ["\u2713 Playtest log uploaded: " + id])
		var rc := receipts(log)
		check("M2.6 [%s] two copies, the directory then latest.json, dev bucket only" % arm, rc.size() == 2
			and rc[0].ends_with(" " + DEV + id + "/") and rc[1].ends_with(" " + DEV + "latest.json")
			and Array(FileAccess.get_file_as_string(log).split(" ")).filter(func(t): return t.begins_with("gs://") and not t.begins_with(DEV)).is_empty())
		var toks: PackedStringArray = rc[1].split(" ")
		var ptr = JSON.parse_string(FileAccess.get_file_as_string(toks[toks.size() - 2]))
		var re := RegEx.new()
		re.compile("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")
		check("M2.6 [%s] latest.json is {id, prefix, created_utc}" % arm, ptr is Dictionary and ptr.size() == 3 and ptr.get("id") == id
			and ptr.get("prefix") == "playtest-logs/%s/" % id and re.search(str(ptr.get("created_utc", ""))) != null)
		check("M2.6 [%s] the argv is perl alarm 60 then /usr/bin/env PATH=..." % arm, ex.argv_log.size() == 2 and not Array(ex.argv_log[0]).has("--content-type=application/json") and Array(ex.argv_log[1]).has("--content-type=application/json") and str(ex.argv_log[0][0]) == "-e" and str(ex.argv_log[0][1]).contains("alarm 60;")
			and ex.argv_log[0][2] == "/usr/bin/env" and ex.argv_log[0][3] == want_path and ex.argv_log[0][4] == g(FAKE_CLI) and ex.argv_log[1][3] == want_path)
		check("M2.6 [%s] second program embeds alarm 60" % arm, ex.argv_log.size() == 2 and str(ex.argv_log[1][1]).contains("alarm 60;"))
		var argv_named = ex.argv_log.any(func(a): return Array(a).any(func(t): return str(t).contains("CLOUDSDK_CONFIG")))
		var want_env := "ENV CLOUDSDK_CONFIG=" + ("<unset>" if arm == "unset" else sentinel)
		var env_lines := Array(FileAccess.get_file_as_string(log).split("\n")).filter(func(l): return l.begins_with("ENV "))
		if arm == "unset":
			check("M2.6 [unset] the fake gcloud saw no CLOUDSDK_CONFIG and argv never names it", env_lines == [want_env, want_env] and not argv_named and not FileAccess.get_file_as_string(log).contains("CLOUDSDK_CONFIG ") )
		else:
			check("M2.6 [sentinel] the inherited value arrives unchanged (never /nonexistent) and argv never names it", env_lines == [want_env, want_env] and not argv_named)
		clear_fake()
		ex.queue_free()
		if had:
			OS.set_environment("CLOUDSDK_CONFIG", orig)
		else:
			OS.unset_environment("CLOUDSDK_CONFIG")
	return true


# M2.7 -------------------------------------------------------------------------------------------

func test_failures() -> bool:
	# [label, cli, mode, fail_cp, reason, receipts]
	var rows := [
		["nonexistent CLI", "/nonexistent/playtest/gcloud", "ok", 0, "no gcloud", 0],
		["non-executable placeholder CLI", g(MISSING_CLI), "ok", 0, "no gcloud", 0],
		["auth stderr", g(FAKE_CLI), "auth", 0, "not signed in", 1],
		["permission stderr", g(FAKE_CLI), "permission", 0, "permission denied", 1],
		["rc 42 on the directory copy", g(FAKE_CLI), "exit42", 1, "exit 42", 1],
		["rc 42 on the latest.json copy", g(FAKE_CLI), "exit42", 2, "exit 42", 2],
		["sleeping CLI, 1 s alarm", g(FAKE_CLI), "sleep", 0, "timeout", 1],
	]
	for r in rows:
		var ex = make_ex("fail_" + str(rows.find(r)))
		var timeout: bool = r[4] == "timeout"
		if timeout:
			ex.alarm_seconds = 1
		check("M5.1 %s alarm: %s" % ["timeout" if timeout else "normal", r[0]],
			ex.alarm_seconds == (1 if timeout else 10))
		ex.cli_path_override = r[1]
		var log: String = ex.export_root.get_base_dir().path_join("fake.log")
		set_fake(log, r[2], r[3])
		var t0 := Time.get_ticks_msec()
		await ex.request_export()
		var done: bool = await settle(ex)
		var elapsed := Time.get_ticks_msec() - t0
		if not done:
			ex.shutdown()
		var id := "20261213T101501-ab12cd"
		check("M2.7 %s: exact reason and local path" % r[0], ex.toast_log == [local_toast(id, r[4])])
		check("M2.7 %s: no success string, worker gone, under 5 s (%d ms)" % [r[0], elapsed], done and not ex.has_thread() and not ex.toast_log.any(func(t): return t.contains("\u2713")) and elapsed < 5000)
		check("M2.7 %s: %d CLI call(s) and the bundle kept" % [r[0], r[5]], (receipts(log).size() if FileAccess.file_exists(log) else 0) == r[5]
			and FileAccess.file_exists(ex.export_root.path_join(id).path_join("screenshot.png")))
		clear_fake()
		ex.queue_free()
	return true


# M4.1 -------------------------------------------------------------------------------------------

## A fixture CLI that leaves a background sleep holding the inherited OS.execute pipe after the shell is killed.
func test_pipe() -> bool:
	var ex = make_ex("pipe")
	ex.alarm_seconds = 1
	check("M5.1 timeout alarm: pipe", ex.alarm_seconds == 1)
	var script := scratch.path_join("pipe_child.sh")
	put(script, "#!/bin/sh\nprintf 'ARGV %s\\n' \"$*\" >> \"$PLAYTEST_FAKE_GCLOUD_LOG\"\n/bin/sleep 30 &\nwait\n")
	OS.execute("/bin/chmod", PackedStringArray(["+x", script]))
	ex.cli_path_override = script
	var log: String = ex.export_root.get_base_dir().path_join("fake.log")
	set_fake(log)
	var t0 := Time.get_ticks_msec()
	await ex.request_export()
	var done: bool = await settle(ex)
	var elapsed := Time.get_ticks_msec() - t0
	if not done:
		ex.shutdown() # joins the doomed worker so the run stays bounded and leaves no child behind
	var id := "20261213T101501-ab12cd"
	check("M4.1 a descendant-held pipe is closed by the group alarm: done in %d ms (< 5000)" % elapsed, done and elapsed < 5000)
	check("M4.1 exact timeout toast, no success tick, worker gone", ex.toast_log == [local_toast(id, "timeout")] and not ex.has_thread())
	check("M4.1 one fixture receipt and four local files kept", receipts(log).size() == 1 and FILES.all(func(f): return FileAccess.file_exists(ex.export_root.path_join(id).path_join(f))))
	clear_fake()
	ex.queue_free()
	return true


# M4.9 / N1 / N2 (round 2) -----------------------------------------------------------------------

## Run one fixture CLI (body = shell lines after the ARGV log line) through the real export; returns [done, elapsed, ex, id, log].
## Normal results get a 10 s alarm so a slow first exec has time to run. Timeout fixtures pass 1 s.
func run_fixture(name: String, body: String, alarm := 10) -> Array:
	var ex = make_ex(name)
	ex.alarm_seconds = alarm
	var timeout := name == "termtrap"
	check("M5.1 %s alarm: %s" % ["timeout" if timeout else "normal", name],
		ex.alarm_seconds == (1 if timeout else 10))
	var script := scratch.path_join(name + ".sh")
	put(script, "#!/bin/sh\nprintf 'ARGV %s\\n' \"$*\" >> \"$PLAYTEST_FAKE_GCLOUD_LOG\"\n" + body)
	OS.execute("/bin/chmod", PackedStringArray(["+x", script]))
	ex.cli_path_override = script
	var log: String = ex.export_root.get_base_dir().path_join("fake.log")
	set_fake(log)
	var t0 := Time.get_ticks_msec()
	await ex.request_export()
	var done: bool = await settle(ex)
	var elapsed := Time.get_ticks_msec() - t0
	if not done:
		ex.shutdown()
	return [done, elapsed, ex, "20261213T101501-ab12cd", log]


func test_exitleak() -> bool:
	var r: Array = await run_fixture("exitleak_ok", "/bin/sleep 30 &\nexit 0\n")
	check("M4.9 exit 0 with a leftover pipe holder: done in %d ms (< 5000)" % r[1], r[0] and r[1] < 5000)
	check("M4.9 exact success toast, worker gone", r[2].toast_log == ["✓ Playtest log uploaded: " + r[3]] and not r[2].has_thread())
	clear_fake()
	r[2].queue_free()
	r = await run_fixture("exitleak_perm", "echo 'permission denied' >&2\necho 'permission denied'\n/bin/sleep 30 &\nexit 1\n")
	check("M4.9 exit 1 permission denied with a leftover holder: done in %d ms (< 5000)" % r[1], r[0] and r[1] < 5000)
	check("M4.9 exact permission denied toast, worker gone", r[2].toast_log == [local_toast(r[3], "permission denied")] and not r[2].has_thread())
	clear_fake()
	r[2].queue_free()
	r = await run_fixture("exitleak_ignore", "exec /usr/bin/perl -e '$SIG{TERM}=q(IGNORE); my $c=fork(); exit 125 unless defined $c; exit 0 if $c; sleep 12'\n", 10)
	check("M5.3 TERM-ignoring orphan after exit 0: done in %d ms (< 5000), worker gone" % r[1],
		r[0] and r[1] < 5000 and not r[2].has_thread())
	check("M5.3 exact success", r[2].toast_log == ["✓ Playtest log uploaded: " + r[3]])
	check("M5.3 two receipts", receipts(r[4]).size() == 2)
	clear_fake()
	r[2].queue_free()
	return true


func test_termtrap() -> bool:
	var r: Array = await run_fixture("termtrap", "( trap '' TERM; /bin/sleep 30 ) &\nwait\n", 1)
	check("N1 a TERM-ignoring descendant is KILLed by the alarm: done in %d ms (< 5000)" % r[1], r[0] and r[1] < 5000)
	check("N1 exact timeout toast, worker gone", r[2].toast_log == [local_toast(r[3], "timeout")] and not r[2].has_thread())
	clear_fake()
	r[2].queue_free()
	return true


func test_sigkilled() -> bool:
	var r: Array = await run_fixture("sigkilled", "kill -9 $$\n")
	check("N2 a signal-killed CLI is not a success: done in %d ms" % r[1], r[0])
	check("N2 exact failure toast (exit 137), no success tick", r[2].toast_log == [local_toast(r[3], "exit 137")])
	clear_fake()
	r[2].queue_free()
	return true


# M4.4 -------------------------------------------------------------------------------------------

func test_toast() -> bool:
	var ex = make_ex("toast")
	ex.toast("fixture")
	check("M4.4 the toast is visible with its text", ex.toast_label.visible and ex.toast_label.text == "fixture")
	ex.set_process(false)
	ex._process(2.9)
	check("M4.4 still visible at 2.9 s", ex.toast_label.visible)
	ex._process(0.2)
	check("M4.4 hidden at 3.1 s", not ex.toast_label.visible)
	ex.queue_free()
	return true


# Teardown and single-flight hooks ----------------------------------------------------------------------

func test_teardown() -> bool:
	var ex = make_ex("teardown_tree")
	ex.cli_path_override = g(FAKE_CLI)
	ex.alarm_seconds = 2
	var log: String = ex.export_root.get_base_dir().path_join("fake.log")
	set_fake(log, "sleep", 0)
	var st = await ex.request_export()
	check("hook: a sleeping upload is in flight", st == "uploading" and ex.has_thread() and ex.busy())
	var again = await ex.request_export()
	check("hook: a second request while the worker is alive is refused without another thread", again == "busy" and ex.threads_started == 1 and captures == 1)
	var before: int = Exporter.teardown_joins
	var t1: Thread = ex._thread
	check("hook: the worker thread is started before teardown", t1 != null and t1.is_started())
	root.remove_child(ex)
	check("hook: leaving the tree (_exit_tree) joins the worker (the Thread itself is finished)", Exporter.teardown_joins == before + 1 and not ex.has_thread() and not t1.is_started())
	check("hook: no toast after teardown", ex.toast_log.is_empty())
	ex.free()
	var ex2 = make_ex("teardown_free", false)
	ex2.cli_path_override = g(FAKE_CLI)
	ex2.alarm_seconds = 2
	var st2 = await ex2.request_export()
	check("hook: an exporter outside the tree also starts a worker", st2 == "uploading" and ex2.has_thread())
	var b2: int = Exporter.teardown_joins
	var t2: Thread = ex2._thread
	ex2.free()
	check("hook: freeing (predelete) joins the worker (the Thread itself is finished)", Exporter.teardown_joins == b2 + 1 and t2 != null and not t2.is_started())
	clear_fake()
	return true


# Round-1 review fixes -----------------------------------------------------------------------------------

class StubDemo extends Node:
	var journey_sim: SimBridge
	var ai_session = null


func test_review() -> bool:
	# B1: the contact state lives at world.civic.contact; the charter policy state does not exist until W16-4.
	var sd := StubDemo.new()
	sd.journey_sim = SimBridge.new()
	sd.journey_sim.world = {"clock": {"tau": 1.5}, "civic": {"contact": {"known_hosts": [{"host_id": "orb_sol-a:1", "trust": 0.5, "relay_favour": false, "perturbed_at_yr": 0.0}, {"host_id": "orb_sol-b:2", "trust": 0.25, "relay_favour": true, "perturbed_at_yr": 1.5}], "active_host_id": "orb_sol-a:1", "active_target_decoding": {"status": "no_active_carrier"}, "last_contact_outcome": "radio_silence"}}}
	var ex = Exporter.new()
	ex.demo = sd
	var st: Dictionary = ex.build_state()
	check("B1 the bundle's contact comes from world.civic.contact, non-empty", st.get("contact") is Dictionary and not st["contact"].is_empty() and st["contact"].get("known_hosts") is Array and st["contact"]["known_hosts"].size() == 2)
	var ct: Dictionary = st.get("contact", {})
	check("M5.4 known_hosts objects after _brief", ct.get("known_hosts") == [
		{"host_id": "orb_sol-a:1", "trust": 0.5, "relay_favour": false, "perturbed_at_yr": 0.0},
		{"host_id": "orb_sol-b:2", "trust": 0.25, "relay_favour": true, "perturbed_at_yr": 1.5},
	])
	check("B1 contact uses the real civic.contact keys, not an invented state", ct.get("active_host_id") == "orb_sol-a:1" and ct.get("active_target_decoding") == {"status": "no_active_carrier"} and ct.get("last_contact_outcome") == "radio_silence" and not ct.has("state"))
	check("B1 charter stays empty until W16-4", st.get("charter") == {})
	ex.free()
	sd.free()
	# N1: URLs in stderr carry the timestamp id; only an HTTP status phrase classifies.
	check("N1 an id containing 401/403 digits and a 404 is exit 1", Exporter.classify(1, "gs://x/playtest-logs/20261213T140130-ab12cd/: HTTPError 404 not found") == "exit 1"
		and Exporter.classify(1, "gs://x/20261203T140130-4010cd/screenshot.png failed") == "exit 1" and Exporter.classify(1, "gs://x/20261203T140130-4030cd/screenshot.png failed") == "exit 1")
	check("N1 HTTPError 401 / 403 still classify", Exporter.classify(1, "HTTPError 401: x") == "not signed in" and Exporter.classify(1, "HTTPError 403: x") == "permission denied")
	# N2: 142 is the alarm; rc 14 is just an exit code.
	check("N2 rc 142 is timeout and rc 14 is exit 14", Exporter.classify(142, "") == "timeout" and Exporter.classify(14, "") == "exit 14")
	# N3: a missing-file CLI is rc 127; the content type is for latest.json alone.
	check("N3 rc 127 and 126 are no gcloud", Exporter.classify(127, "") == "no gcloud" and Exporter.classify(126, "") == "no gcloud")
	check("N3 --content-type only on the latest.json argv", Exporter.build_argv("c", ["a"], "d", 60, "p", true).has("--content-type=application/json") and not Exporter.build_argv("c", ["a"], "d", 60, "p", false).has("--content-type=application/json"))
	# N4: a failed write is not "saved locally"; a failed pointer write is a local error, not exit 1.
	for victim in ["screenshot.png", "state.json", "sim_trace.ndjson", "godot_tail.log"]:
		var wx = make_ex("nowrite_" + victim)
		wx.cli_path_override = g(FAKE_CLI)
		var log: String = wx.export_root.get_base_dir().path_join("fake.log")
		set_fake(log)
		DirAccess.make_dir_recursive_absolute(wx.export_root.path_join("20261213T101501-ab12cd").path_join(victim))
		var r = await wx.request_export()
		check("N4 an unwritable %s: exact failure toast without 'saved locally', no CLI" % victim, r == "failed" and wx.toast_log == ["\u26a0 Playtest export failed (cannot write)"] and not FileAccess.file_exists(log) and wx.threads_started == 0 and not wx.busy())
		clear_fake()
		wx.queue_free()
	var px = make_ex("nopointer")
	px.cli_path_override = g(FAKE_CLI)
	var plog: String = px.export_root.get_base_dir().path_join("fake.log")
	set_fake(plog)
	DirAccess.make_dir_recursive_absolute(px.export_root.path_join("latest.json"))
	var pr = await px.request_export()
	check("N4 an unwritable latest.json is 'local error', not a made-up exit code", pr == "failed" and px.toast_log == [local_toast("20261213T101501-ab12cd", "local error")] and not FileAccess.file_exists(plog) and not px.busy())
	clear_fake()
	px.queue_free()
	return true
