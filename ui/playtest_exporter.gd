class_name PlaytestExporter
extends Node
## W16-2 F9 playtest snapshot, sidecar trace and log exporter (design wave16-live-ai-contact-and-charter-policies,
## sub-milestone W16-2). F9 and the top-chrome "📤 F9" button call `request_export()`: it captures the viewport,
## writes a four-file bundle under user://playtest_exports/<id>/, scrubs and guard-scans it, then (only if clean)
## uploads it off the main thread to the DEV bucket with the benchmark uploader's Perl-alarm pattern. The local
## bundle is kept after every outcome. The exporter is inert when Godot is headless or an automation flag is set.
## The exporter runs gcloud in its own process and inherits Godot's own environment (default gcloud config): the
## CLOUDSDK_CONFIG fence belongs to the AI child's wrapper only and is never named here.

const Benchmark := preload("res://demos/benchmark_upload.gd")
const Guard := PlaytestSecretGuard

const BUCKET_URL := "gs://stapledons-voyage-dev-builds/playtest-logs"
const DISPLAY_ROOT := "user://playtest_exports"
const FILES := ["screenshot.png", "state.json", "sim_trace.ndjson", "godot_tail.log"]
const LOG_TAIL_BYTES := 65536
const TRACE_ROWS := 100
const TOAST_S := 3.0
const ALARM_DEFAULT := 60
const REFUSE_PANEL := "Close AI settings to export a playtest log"
const RC_ALARM := [142] ## Godot reports a signal-killed child as 128 + signal; SIGALRM is 14. rc 14 itself is only an exit code
const RC_NO_CLI := [126, 127] ## env could not run / find the CLI

## Joins of a still-running worker by _exit_tree or predelete (tests read it).
static var teardown_joins := 0

# Seams: tests replace only these; production leaves the defaults.
var export_root := "user://playtest_exports"
var log_path := "user://logs/godot.log"
var settings_dir := "user://"
var env: Variant = null ## guard environment; null reads the real one
var args: Variant = null ## parsed launch flags; null parses OS.get_cmdline_user_args()
var alarm_seconds := ALARM_DEFAULT
var cli_path_override: Variant = null ## null: discover like the benchmark; a String is used as is (never falls back)
var headless_fn := Callable()
var panel_visible_fn := Callable()
var capture_fn := Callable()
var id_fn := Callable()
var state_fn := Callable()
var trace_fn := Callable()

var demo: Node ## the ship demo (state, AI panel); null in isolated tests
var consoles: Node
var button: Button
var toast_label: Label
var toast_log: Array = []
var argv_log: Array = []
var guard_scans := 0
var threads_started := 0

var _host: Node
var _thread: Thread
var _busy := false
var _down := false
var _toast_left := 0.0
var _result_id := ""
var _result_dir := ""


## Add the button and the toast to `host` (a CanvasLayer in the game) and wire the button.
func setup(host: Node) -> void:
	_host = host
	button = Button.new()
	button.name = "PlaytestExportButton"
	button.text = "\U0001F4E4 F9"
	button.tooltip_text = "Export a playtest log (F9)"
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.custom_minimum_size = Vector2(64.0, 26.0)
	button.pressed.connect(request_export)
	host.add_child(button)
	toast_label = Label.new()
	toast_label.name = "PlaytestExportToast"
	toast_label.visible = false
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.add_theme_font_size_override("font_size", 14)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.08, 0.1, 0.9)
	box.set_content_margin_all(8.0)
	toast_label.add_theme_stylebox_override("normal", box)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.position.y = 72.0
	host.add_child(toast_label)


## Top-right placement beside the AI badge; hidden for a display-audit recording.
func place(view: Vector2, gutter: float, audit: bool) -> void:
	if button == null:
		return
	button.visible = not audit
	var w := maxf(button.size.x, button.get_combined_minimum_size().x)
	button.position = Vector2(view.x - gutter - w - 8.0, 8.0)


func is_inert() -> bool:
	var headless: bool = headless_fn.call() if headless_fn.is_valid() else DisplayServer.get_name() == "headless"
	if headless:
		return true
	var a: Dictionary = args if args is Dictionary else _launch_flags()
	return AiSettings.AUTOMATION_FLAGS.any(func(f): return a.has(f))


static func _launch_flags() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			d[a.substr(2).get_slice("=", 0)] = true
	return d


func panel_visible() -> bool:
	if panel_visible_fn.is_valid():
		return panel_visible_fn.call()
	var sess: Variant = demo.get("ai_session") if demo != null else null
	var ind: Variant = sess.get("indicator") if sess != null else null
	var panel: Variant = ind.get("panel") if ind != null else null
	return panel != null and is_instance_valid(panel) and panel.visible


func busy() -> bool:
	return _busy


func has_thread() -> bool:
	return _thread != null


## F9 (press, not echo). Not consumed when the exporter is inert.
func handle_key(event: InputEvent) -> bool:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	if event.physical_keycode != KEY_F9 and event.keycode != KEY_F9:
		return false
	if is_inert():
		return false
	request_export()
	return true


func new_id() -> String:
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "").replace("-", "")
	return stamp + "-" + Crypto.new().generate_random_bytes(4).hex_encode()


## One export. Returns "inert", "busy", "panel", "nocapture", "blocked", "failed" (a local failure after the
## bundle was written) or "uploading" (the worker is running; the toast follows from poll()).
func request_export() -> String:
	if is_inert():
		return "inert"
	if _busy:
		return "busy"
	if panel_visible():
		toast(REFUSE_PANEL)
		return "panel"
	_busy = true
	if DisplayServer.get_name() != "headless": # the dummy renderer never draws a frame (behavioural tests inject the capture)
		await RenderingServer.frame_post_draw
	var png: PackedByteArray = capture_fn.call() if capture_fn.is_valid() else _capture()
	if png.is_empty():
		_busy = false
		toast("\u26a0 Playtest export failed (no screenshot)")
		return "nocapture"
	var id: String = id_fn.call() if id_fn.is_valid() else new_id()
	_result_id = id
	var dir := _abs(export_root).path_join(id)
	if DirAccess.make_dir_recursive_absolute(dir) != OK or not _write_bundle(dir, png):
		_busy = false
		toast("\u26a0 Playtest export failed (cannot write)")
		return "failed"
	_result_dir = dir
	Guard.scrub_bundle(dir)
	var guard := Guard.new()
	guard.settings_dir = settings_dir
	guard.env = env
	guard_scans += 1
	if not guard.scan_bundle(dir).is_empty():
		_busy = false
		toast("\u26a0 Upload blocked (secret value found), saved locally: %s/%s" % [DISPLAY_ROOT, id])
		return "blocked"
	var cli := _cli()
	if cli == "":
		_busy = false
		_fail(id, "no gcloud")
		return "failed"
	var pointer := _abs(export_root).path_join("latest.json")
	var pf := FileAccess.open(pointer, FileAccess.WRITE)
	if pf == null:
		_busy = false
		_fail(id, "local error")
		return "failed"
	pf.store_string(JSON.stringify({"id": id, "prefix": "playtest-logs/%s/" % id, "created_utc": Time.get_datetime_string_from_system(true) + "Z"}))
	pf.close()
	var srcs: Array = FILES.map(func(f): return dir.path_join(f))
	var path := "/opt/homebrew/bin:/usr/local/bin:" + OS.get_environment("PATH")
	_thread = Thread.new()
	threads_started += 1
	if _thread.start(_upload.bind(cli, srcs, "%s/%s/" % [BUCKET_URL, id], pointer, BUCKET_URL + "/latest.json", alarm_seconds, path)) != OK:
		_thread = null
		_busy = false
		_fail(id, "local error")
		return "failed"
	return "uploading"


func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


func _capture() -> PackedByteArray:
	var tex := get_viewport().get_texture() if is_inside_tree() else null
	var img: Image = tex.get_image() if tex != null else null
	return img.save_png_to_buffer() if img != null else PackedByteArray()


func _cli() -> String:
	if cli_path_override != null:
		var p := str(cli_path_override)
		return p if p != "" and FileAccess.file_exists(p) else ""
	return Benchmark.cli_path()


func _write_bundle(dir: String, png: PackedByteArray) -> bool:
	var f := FileAccess.open(dir.path_join("screenshot.png"), FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(png)
	f.close()
	var state: Dictionary = state_fn.call() if state_fn.is_valid() else build_state()
	var rows: Array = trace_fn.call() if trace_fn.is_valid() else _trace_rows()
	if rows.size() > TRACE_ROWS:
		rows = rows.slice(rows.size() - TRACE_ROWS)
	var ok := _put(dir.path_join("state.json"), JSON.stringify(state, "  "))
	ok = _put(dir.path_join("sim_trace.ndjson"), "\n".join(rows.map(func(r): return JSON.stringify(r))) + ("\n" if not rows.is_empty() else "")) and ok
	return _put(dir.path_join("godot_tail.log"), _log_tail()) and ok


static func _put(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


## At most the last LOG_TAIL_BYTES of the Godot log (seeks; never reads the whole file).
func _log_tail() -> String:
	var f := FileAccess.open(log_path, FileAccess.READ)
	if f == null:
		return ""
	f.seek(maxi(0, f.get_length() - LOG_TAIL_BYTES))
	return f.get_buffer(LOG_TAIL_BYTES).get_string_from_utf8()


func _trace_rows() -> Array:
	var rows: Array = []
	var sim: Variant = demo.get("journey_sim") if demo != null else null
	if sim is SimBridge:
		rows.append_array((sim as SimBridge).trace_rows())
	var sess: Variant = demo.get("ai_session") if demo != null else null
	if sess != null and sess.get("relay") != null:
		rows.append_array(sess.relay.trace_rows())
	return rows


## Key-free: scalars and bounded ids only; free text, floats' containers and anything outside the id alphabet
## become "?" (SimBridge.trace_clean), depth and width are capped.
static func _brief(v: Variant, depth := 0) -> Variant:
	match typeof(v):
		TYPE_BOOL, TYPE_INT:
			return v
		TYPE_FLOAT:
			return v if is_finite(v) else 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			return SimBridge.trace_clean(v)
		TYPE_ARRAY:
			if depth >= 3:
				return []
			return (v as Array).slice(0, 16).map(func(x): return _brief(x, depth + 1))
		TYPE_DICTIONARY:
			var d := {}
			if depth >= 3:
				return d
			var n := 0
			for k in v:
				if n >= 24:
					break
				d[str(SimBridge.trace_clean(str(k)))] = _brief(v[k], depth + 1)
				n += 1
			return d
	return null


func build_state() -> Dictionary:
	var world: Dictionary = {}
	var sim: Variant = demo.get("journey_sim") if demo != null else null
	if sim != null and sim.get("world") is Dictionary:
		world = sim.world
	var _civic: Dictionary = world.get("civic", {}) if world.get("civic") is Dictionary else {}
	var build := ""
	if FileAccess.file_exists("res://runtime/build_version.txt"):
		build = FileAccess.get_file_as_string("res://runtime/build_version.txt").strip_edges()
	var ai := {}
	var sess: Variant = demo.get("ai_session") if demo != null else null
	if sess != null:
		var ind: Variant = sess.get("indicator")
		ai["state"] = ind.state() if ind != null and ind.has_method("state") else "none"
		var codes: Array = []
		if sess.get("relay") != null:
			for r in sess.relay.trace_rows().slice(-20):
				codes.append({"d": r.get("d"), "status": r.get("status"), "reason": r.get("reason"), "kind": r.get("kind")})
		ai["recent"] = codes
	var deck: Variant = consoles.get("voyage_event_deck") if consoles != null else null
	return {
		"build": SimBridge.trace_clean(build) if build != "" else "dev",
		"os": {"name": OS.get_name(), "version": OS.get_version(), "engine": Engine.get_version_info().get("string", "")},
		"station": str(consoles.get("focused")) if consoles != null else "",
		"clock": _brief(world.get("clock", {})),
		"journey": _brief(world.get("journey", {})),
		"orbit": _brief(world.get("ship", {})),
		"contact": _brief(_civic.get("contact", {})),
		# The charter policy state does not exist until W16-4 builds it; the section stays empty until then.
		"charter": {},
		"event_deck": {"visible": deck != null and deck.visible, "enabled": consoles != null and bool(consoles.get("_event_deck_enabled"))},
		"ai": _brief(ai),
	}


## Worker: the directory copy, then latest.json. Never touches the scene tree.
static func _upload(cli: String, srcs: Array, dest_dir: String, pointer: String, dest_latest: String, alarm: int, path: String) -> Dictionary:
	var argvs: Array = []
	var steps := [[srcs, dest_dir, false], [[pointer], dest_latest, true]]
	for st in steps:
		var argv := build_argv(cli, st[0], st[1], alarm, path, st[2])
		var out := []
		# The output array selects Godot's double-quoted shell path on macOS. The shell
		# removes the dollar escapes in WRAPPER. Direct exec passes them to Perl.
		var rc := OS.execute("/usr/bin/perl", argv, out, true)
		argvs.append(argv)
		if rc != 0:
			return {"ok": false, "rc": rc, "out": str(out[0]) if not out.is_empty() else "", "argv": argvs}
	return {"ok": true, "rc": 0, "out": "", "argv": argvs}


## The CLI leads its own group. Descendants can hold the OS.execute pipe open after the CLI exits.
## Block CHLD and ALRM before fork and unblock them atomically during sigsuspend. On normal exit,
## cancel the alarm with ALRM blocked and KILL the group while the unreaped leader still reserves its PID.
## The child establishes its group or verifies that the parent already made it the leader before exec.
## The parent also attempts setup before arming the alarm so it can signal the group if the child has yet to run.
const WRAPPER := """
use POSIX qw(SIG_BLOCK SIG_SETMASK SIGCHLD SIGALRM SA_NOCLDSTOP sigaction sigprocmask sigsuspend);
my \\$mask = POSIX::SigSet->new();
sigprocmask(SIG_BLOCK, POSIX::SigSet->new(SIGCHLD, SIGALRM), \\$mask) or exit 125;
my \\$done = 0;
my \\$act = POSIX::SigAction->new(sub { \\$done = 1 }, POSIX::SigSet->new(), SA_NOCLDSTOP);
\\$act->safe(1);
sigaction(SIGCHLD, \\$act) or exit 125;
my \\$p = fork();
exit 125 unless defined \\$p;
if (\\$p == 0) {
  setpgrp(0, 0) or getpgrp() == \\$\\$ or exit 125;
  sigprocmask(SIG_SETMASK, \\$mask) or exit 125;
  exec @ARGV;
  exit 127;
}
setpgrp(\\$p, \\$p);
\\$mask->delset(SIGCHLD);
\\$mask->delset(SIGALRM);
local \\$SIG{ALRM} = sub { kill 15, -\\$p; kill 9, -\\$p; exit 142 };
alarm %d;
sigsuspend(\\$mask) until \\$done;
alarm 0;
kill 9, -\\$p;
waitpid(\\$p, 0) == \\$p or exit 125;
my \\$s = \\$?;
exit(\\$s & 127 ? 128 + (\\$s & 127) : \\$s >> 8);
"""

static func build_argv(cli: String, srcs: Array, dest: String, alarm: int, path: String, json := false) -> PackedStringArray:
	var a := PackedStringArray(["-e", WRAPPER % alarm, "/usr/bin/env", "PATH=" + path, cli, "storage", "cp", "--quiet"])
	if json:
		a.append("--content-type=application/json")
	for s in srcs:
		a.append(str(s))
	a.append(dest)
	return a


## The reason shown for a failed upload: no CLI, timeout, then stderr classes, then the exit code.
static func classify(rc: int, out: String) -> String:
	if rc in RC_NO_CLI:
		return "no gcloud"
	if rc in RC_ALARM:
		return "timeout"
	var t := out.to_lower()
	for m in ["gcloud auth login", "active account", "reauthentication", "unauthenticated", "not logged in", "httperror 401"]:
		if t.contains(m):
			return "not signed in"
	for m in ["httperror 403", "permission", "access denied", "accessdenied", "does not have"]:
		if t.contains(m):
			return "permission denied"
	return "exit %d" % rc


## Main thread: consume a finished worker. Returns true when a result was handled.
func poll() -> bool:
	if _thread == null or _thread.is_alive():
		return false
	var r: Dictionary = _thread.wait_to_finish()
	_thread = null
	_busy = false
	argv_log.append_array(r.get("argv", []))
	if r.get("ok", false):
		toast("\u2713 Playtest log uploaded: " + _result_id)
	else:
		_fail(_result_id, classify(int(r.get("rc", 1)), str(r.get("out", ""))))
	return true


func _fail(id: String, reason: String) -> void:
	toast("\u26a0 Upload failed (%s), saved locally: %s/%s" % [reason, DISPLAY_ROOT, id])


func toast(text: String) -> void:
	if _down:
		return
	toast_log.append(text)
	if toast_label != null and is_instance_valid(toast_label):
		toast_label.text = text
		toast_label.visible = true
		_toast_left = TOAST_S


func _process(delta: float) -> void:
	poll()
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0 and toast_label != null and is_instance_valid(toast_label):
			toast_label.visible = false


## Stop polling and join the (alarm-bounded) worker; no toast fires afterwards.
func shutdown() -> void:
	_down = true
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
		teardown_joins += 1
	_busy = false


func _exit_tree() -> void:
	shutdown()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		shutdown()


## Value guard and text scrubber for an export bundle: a pure GDScript mirror of tools/evidence_secret_guard.sh.
## Candidates are the environment values whose NAME matches NAME_FILTER (case-insensitive), plus the saved and
## session AI key files in `settings_dir`. A value line is a candidate when it is at least MIN_LEN bytes after
## stripping CR and trimming spaces/tabs; PEM BEGIN/END marker lines never are. A bundle is blocked when any
## candidate occurs as a byte substring of any file in it (screenshot.png included). Diagnostics name a source
## (an env var name or key file name) and never a value.
class PlaytestSecretGuard extends RefCounted:
	const NAME_FILTER := "TOKEN|KEY|SECRET|PASSWD|PASSWORD|_PAT|AUTH|CREDENTIAL"
	const MIN_LEN := 8
	const KEY_FILES := ["ai_key_gemini", "ai_key_openrouter"]
	const SESSION_PREFIX := ".ai_key_session_"
	## The five credential shapes the text scrubber removes.
	const PATTERNS := ["AIza[0-9A-Za-z_-]+", "AQ\\.[0-9A-Za-z._-]+", "sk-[0-9A-Za-z_-]+", "Bearer\\s+\\S+", "x-goog-api-key\\S*"]
	const REDACTED := "[redacted]"
	const TEXT_FILES := ["state.json", "sim_trace.ndjson", "godot_tail.log"]

	## Where the AI key files live; production is the player's user://. Tests point it at a fixture directory.
	var settings_dir := "user://"
	## Environment source: null reads the real process environment, a Dictionary {name: value} is injected.
	var env: Variant = null

	static var _patterns: Array = []

	## The process environment as {name: value}. Godot has no enumeration API, so this reads `env` into
	## memory (never printed); a line that does not start `NAME=` continues the previous value.
	static func read_environment() -> Dictionary:
		var out := []
		var d := {}
		if OS.execute("/usr/bin/env", PackedStringArray(), out, false) != 0 or out.is_empty():
			return d
		var re := RegEx.new()
		re.compile("^([A-Za-z_][A-Za-z0-9_]*)=(.*)$")
		var last := ""
		for line in str(out[0]).split("\n"):
			var m := re.search(line)
			if m != null:
				last = m.get_string(1)
				d[last] = m.get_string(2)
			elif last != "":
				d[last] = str(d[last]) + "\n" + line
		return d

	static func name_matches(n: String) -> bool:
		var valid := RegEx.new()
		valid.compile("^[A-Za-z_][A-Za-z0-9_]*$")
		var f := RegEx.new()
		f.compile(NAME_FILTER)
		return valid.search(n) != null and f.search(n.to_upper()) != null

	## The candidate lines of one value: CR stripped, split on newlines, trimmed of spaces/tabs, short lines
	## and PEM markers dropped.
	static func value_lines(value: String) -> PackedStringArray:
		var out := PackedStringArray()
		for line in value.replace("\r", "").split("\n"):
			var t := line.lstrip(" \t").rstrip(" \t")
			if t.to_utf8_buffer().size() < MIN_LEN or t.begins_with("-----BEGIN ") or t.begins_with("-----END "):
				continue
			out.append(t)
		return out

	## [{source, value}] over the environment and the key files. Callers must not print `value`.
	func candidates() -> Array:
		var out := []
		var e: Dictionary = env if env is Dictionary else read_environment()
		var names := e.keys()
		names.sort()
		for n in names:
			if name_matches(str(n)):
				for line in value_lines(str(e[n])):
					out.append({"source": str(n), "value": line})
		for f in _key_files():
			var p := settings_dir.path_join(f)
			for line in value_lines(FileAccess.get_file_as_string(p)):
				out.append({"source": f, "value": line})
		return out

	func _key_files() -> Array:
		var found := []
		var da := DirAccess.open(settings_dir)
		if da == null:
			return found
		da.include_hidden = true
		for f in da.get_files():
			if f in KEY_FILES or f.begins_with(SESSION_PREFIX):
				found.append(f)
		found.sort()
		return found

	## Sources and counts only, for diagnostics.
	func describe() -> String:
		var counts := {}
		for c in candidates():
			counts[c["source"]] = int(counts.get(c["source"], 0)) + 1
		var parts := []
		for s in counts:
			parts.append("%s x%d" % [s, counts[s]])
		return "%d candidate value line(s): %s" % [candidates().size(), ", ".join(parts)]

	static func _contains(hay: PackedByteArray, needle: PackedByteArray) -> bool:
		var n := needle.size()
		if n == 0 or hay.size() < n:
			return false
		var first := needle[0]
		var i := hay.find(first)
		var last := hay.size() - n
		while i >= 0 and i <= last:
			var j := 1
			while j < n and hay[i + j] == needle[j]:
				j += 1
			if j == n:
				return true
			i = hay.find(first, i + 1)
		return false

	## The sources (sorted, unique) whose value occurs as raw bytes in `path`.
	func scan_file(path: String) -> Array:
		return scan_bytes(FileAccess.get_file_as_bytes(path), candidates())

	## ["source@file", ...] for every regular file directly inside `dir`.
	func scan_bundle(dir: String) -> Array:
		var out := []
		var da := DirAccess.open(dir)
		if da == null:
			return ["unreadable@" + dir.get_file()]
		da.include_hidden = true
		var files := da.get_files()
		files.sort()
		var cands := candidates()
		for f in files:
			var bytes := FileAccess.get_file_as_bytes(dir.path_join(f))
			for s in scan_bytes(bytes, cands):
				out.append("%s@%s" % [s, f])
		return out

	func scan_bytes(bytes: PackedByteArray, cands: Array) -> Array:
		var hit := {}
		for c in cands:
			if not hit.has(c["source"]) and _contains(bytes, str(c["value"]).to_utf8_buffer()):
				hit[c["source"]] = true
		var out := hit.keys()
		out.sort()
		return out

	static func _regexes() -> Array:
		if _patterns.is_empty():
			for p in PATTERNS:
				var re := RegEx.new()
				re.compile(p)
				_patterns.append(re)
		return _patterns

	## Plain text with every credential shape replaced.
	static func scrub_text(text: String) -> String:
		for re in _regexes():
			text = re.sub(text, REDACTED, true)
		return text

	static func _scrub_variant(v: Variant) -> Variant:
		match typeof(v):
			TYPE_STRING:
				return scrub_text(v)
			TYPE_ARRAY:
				return v.map(func(x): return _scrub_variant(x))
			TYPE_DICTIONARY:
				var d := {}
				for k in v:
					d[scrub_text(str(k))] = _scrub_variant(v[k])
				return d
		return v

	## JSON text with every string (and key) scrubbed, re-serialised so it stays valid JSON. Unparseable text
	## falls back to plain-text scrubbing.
	static func scrub_json(text: String) -> String:
		var j := JSON.new()
		if j.parse(text) != OK or j.data == null:
			return scrub_text(text)
		return JSON.stringify(_scrub_variant(j.data))

	## One JSON document per line, each scrubbed on its own.
	static func scrub_ndjson(text: String) -> String:
		var out := PackedStringArray()
		for line in text.split("\n"):
			out.append(scrub_json(line) if line.strip_edges() != "" else line)
		return "\n".join(out)

	## Scrub the three text artifacts of a bundle in place; screenshot.png is never touched.
	static func scrub_bundle(dir: String) -> void:
		for f in TEXT_FILES:
			var p := dir.path_join(f)
			if not FileAccess.file_exists(p):
				continue
			var text := FileAccess.get_file_as_string(p)
			var clean := scrub_json(text) if f == "state.json" else (scrub_ndjson(text) if f == "sim_trace.ndjson" else scrub_text(text))
			var w := FileAccess.open(p, FileAccess.WRITE)
			w.store_string(clean)
			w.close()
