class_name PlaytestExporter
extends Node
## W16-2 F9 playtest snapshot, sidecar trace and log exporter (design wave16-live-ai-contact-and-charter-policies,
## sub-milestone W16-2). M1 holds only the pure secret guard below plus the minimal shell M2 extends: the F9 /
## button / bundle / upload behaviour is M2 and is not here, and nothing wires this node into the game yet.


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
