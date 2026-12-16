class_name AiRelay
extends RefCounted
## Turns the sim's AI events into AI work and the outcomes back into intents
## (design ai-service-foundation (a3)). Attached to a SimBridge
## (`attach(sim)` sets `sim.ai_relay`), it sees each accepted tick's events
## and its queued intents ride on the next `send`, so the tick never waits
## and the bridge's tee logs them like any intent. For each `ai_request`:
##   1. text-only mode and a media kind: `ai_cancel{text_only}`;
##   2. a cache hit (AiCache): `record` straight away, no service call;
##   3. live AI off: `ai_cancel{offline}`; no key for the kind's route:
##      `ai_cancel{no_key}`;
##   4. else forward to AiBridge; an `ok` result becomes a `record`, an error
##      or a bridge cancel an `ai_cancel` with the mapped reason.
## Replay mode observes only: the log already holds every record and cancel,
## so nothing is queued and the service is never started. The relay is
## enabled only when the sim's hello says protocol minor >= 1.

## Mode: "stub" (tests, CI: the stub service), "live" (opt-in, AI.9), "off"
## (live AI off: no service), "replay" (observe only).
var mode := "stub"
var bridge: AiBridge
var cache: AiCache
var text_only := false
## Providers whose key is present (stub: the set the stub pretends to have).
var keys: Array = ["gemini", "openrouter"]
var routing_path := "res://data/ai/routing.json"
## Cast entries sent with a request (the voice id names a voice line's
## variant), from data/ai/cast/<entity_id>.json (AI.10a).
const CAST_DIR := "res://data/ai/cast"
var cast: Dictionary = load_cast(CAST_DIR)

var enabled := false
var hits := 0
var forwarded := 0
var cancelled := 0
var missing_blobs := 0
## Every AI event seen, in order (tests and the visual replay read them).
var seen: Array = []
## Plate-only observations the sim's events do not carry: a pre-request refusal of this relay's own
## `ai_open` ({type: "refused", entity_id, variant, reason}) and a local cancel of a plate request
## ({type: "cancel", req, reason}: no_key, offline, text_only, a bridge drop). Nothing is sent to the
## sim or recorded for them; the plate views (ui/plate_paint_request.gd) read them with a cursor.
var plate_notes: Array = []

var _queue: Array = []
var _routes: Dictionary = {}
## Accepted text lines by req: a voice request names one (`line_req`).
var _lines: Dictionary = {}
## Requests of kind plate by req (so a local cancel can be observed for them alone).
var _plate_reqs: Dictionary = {}
## W16-2 playtest trace: the last SimBridge.TRACE_MAX summaries, oldest first, from the allow-list
## SimBridge.TRACE_CODES only (kind, req/entity ids, route, outcome, refusal and cancel codes). No prompt,
## body, key, cast or segments. `trace_rows()` hands out a copy.
var _trace: Array = []


func trace_rows() -> Array:
	return _trace.duplicate(true)


func _note(d: String, src: Dictionary) -> void:
	SimBridge.trace_push(_trace, SimBridge.trace_summary(d, 0, src))


## {entity_id: {name, voice}} from every <entity_id>.json in `dir`.
static func load_cast(dir: String) -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(dir):
		var c = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f))) if f.ends_with(".json") else null
		if c is Dictionary and typeof(c.get("entity_id")) == TYPE_STRING and typeof(c.get("voice_id")) == TYPE_STRING:
			var who := {"name": c.get("name", c["entity_id"]), "voice": c["voice_id"]}
			# R1-ARCHIVE-VOICE: the persona reaches the prompt (ai/prompt.ail), not only the name.
			for k in ["persona", "style"]:
				if typeof(c.get(k)) == TYPE_STRING:
					who[k] = c[k]
			if c.get("bounds") is Array: # R1-ARCHIVE-VOICE: what the Archive knows and how it reasons (no lore mechanics)
				who["bounds"] = (c["bounds"] as Array).filter(func(x): return x is Dictionary and typeof(x.get("rule")) == TYPE_STRING).map(func(x): return str(x["rule"]))
			out[c["entity_id"]] = who
	return out


func _init(b: AiBridge = null, c: AiCache = null) -> void:
	bridge = b
	cache = c if c != null else AiCache.new()
	var r = JSON.parse_string(FileAccess.get_file_as_string(routing_path))
	_routes = r["routes"] if r is Dictionary and r.get("routes") is Dictionary else {}
	cache.load_layers()
	if bridge != null:
		bridge.outcome.connect(_on_outcome)


## Hook into `sim` and enable when its hello answers minor >= 1. An older sim
## runs on templates: the relay stays off and queues nothing.
func attach(sim: SimBridge) -> bool:
	var proto = sim.hello_reply.get("proto", {})
	enabled = proto is Dictionary and SimBridge._is_count(proto.get("minor")) and int(proto["minor"]) >= 1
	sim.ai_relay = self if enabled else null
	return enabled


## Queue an `ai_open` (the game's way to ask). Text-only mode never opens voice
## or portrait: false, nothing queued.
func open(kind: String, purpose: String, entity_id: String, fields: Dictionary = {}) -> bool:
	if not enabled or mode == "replay" or (text_only and kind != "text"):
		return false
	var o := {"k": "ai_open", "kind": kind, "purpose": purpose, "entity_id": entity_id}
	o.merge(fields)
	_note("open", {"k": "ai_open", "kind": kind, "entity_id": entity_id})
	_queue.append(o)
	return true


func take_intents() -> Array:
	var out := _queue
	_queue = []
	return out


func queued() -> int:
	return _queue.size()


## The provider the routing table picks for `kind` with the keys present, or
## "" (no_key). Mirrors ai/route.ail resolve; tests compare it with the
## service's hello `routes`.
func route_for(kind: String) -> String:
	return route_in(_routes, kind, keys, text_only)


## The same over any routing table and key set (AiSettings uses it).
static func route_in(routes: Dictionary, kind: String, have: Array, only_text: bool) -> String:
	if only_text and kind != "text":
		return ""
	for hop in routes.get(kind, []):
		var p: String = hop.get("provider", "")
		if p in have and (p == "gemini" or (p == "openrouter" and kind == "text")):
			return p
	return ""


func on_events(events: Array) -> void:
	for e in events:
		var k = e.get("k") if e is Dictionary else null
		if typeof(k) != TYPE_STRING or not k.begins_with("ai_"):
			continue
		e = AiCache.ints(e)
		seen.append(e)
		_note("event", e)
		match k:
			"ai_request":
				if e.get("kind") == "plate":
					_plate_reqs[str(e.get("req"))] = true
				if enabled and mode != "replay":
					_on_request(e)
			"ai_accepted":
				if e.get("kind") == "text":
					_lines[e["req"]] = e.get("segments", [])
				elif not cache.has_blob(str(e.get("sha256"))):
					missing_blobs += 1 # a visual replay flags it and skips the asset


## The sim refused some of this relay's own intents (`refused` rows carry the intent's index in the
## whole line; `relay_from` is where the relay's intents start, as ArchiveAsk reads it). Only a refused
## plate `ai_open` is observed, scoped to the intent that was refused.
func on_refused(refused: Array, intents: Array, relay_from: int) -> void:
	for r in refused:
		var k := int(r.get("i", -1)) - relay_from if r is Dictionary else -1
		if k < 0 or k >= intents.size() or not intents[k] is Dictionary:
			continue
		var it: Dictionary = intents[k]
		if it.get("k") != "ai_open" or it.get("kind") != "plate":
			continue
		var ctx: Variant = it.get("context")
		plate_notes.append({"type": "refused", "entity_id": str(it.get("entity_id", "")),
			"variant": str(ctx.get("variant", "")) if ctx is Dictionary else "", "reason": str(r.get("reason", "refused"))})


func _on_request(r: Dictionary) -> void:
	var kind: String = r.get("kind", "")
	if text_only and kind != "text":
		_cancel(r["req"], "text_only")
		return
	var req := r.duplicate(true)
	req.erase("k")
	var who: Dictionary = cast.get(r.get("entity_id", r["key"].get("entity_id")), {})
	if not who.is_empty():
		req["cast"] = who
	var key: Dictionary = r["key"].duplicate()
	if kind == "voice":
		if not _lines.has(r.get("line_req")):
			_cancel(r["req"], "provider_error") # a line this relay never saw: nothing to voice
			return
		req["segments"] = _lines[r["line_req"]]
		key["variant"] = AiCache.voice_variant(who.get("voice", "Aoede"), req["segments"])
	var hit := cache.lookup(key, int(key.get("age_stage", 0)))
	if not hit.is_empty():
		hits += 1
		_record_hit(r, hit)
		return
	if mode == "off":
		_cancel(r["req"], "offline")
		return
	if route_for(kind) == "" or bridge == null:
		_cancel(r["req"], "no_key")
		return
	forwarded += 1
	_note("forward", {"kind": kind, "req": r.get("req"), "entity_id": r.get("entity_id"), "route": route_for(kind)})
	# Feed requests retain their existing drop behavior while feed admission is disabled.
	if not bridge.request(req) and kind != "feed":
		_cancel(r["req"], "provider_error")


func _record_hit(r: Dictionary, e: Dictionary) -> void:
	_note("hit", {"kind": r.get("kind"), "req": r.get("req"), "entity_id": r.get("entity_id")})
	if r["kind"] == "text":
		var body := FileAccess.get_file_as_string(cache.blob_path(e))
		_queue.append(_record(r["req"], "text", e["sha256"], body))
	else:
		_queue.append(_record(r["req"], r["kind"], e["sha256"], SimBridge.encode(cache.descriptor(e, r["key"]))))


func _record(req: String, kind: String, sha: String, body: String) -> Dictionary:
	return {"k": "record", "source": "ai", "req": req, "kind": kind, "sha256": sha, "body": body}


## Service error codes and bridge cancels -> the sim's ai_cancel reasons.
const REASONS := {"no_key": "no_key", "budget": "budget", "text_only": "text_only", "timeout_internal": "timeout",
	"timeout": "timeout", "service_down": "service_down"}


func _on_outcome(o: Dictionary) -> void:
	if mode == "replay":
		return
	_note("outcome", {"kind": o.get("kind"), "req": o.get("req"), "status": o.get("status"), "code": o.get("code", o.get("reason"))})
	if o.get("type") == "result" and o.get("status") == "ok":
		_queue.append(_record(o["req"], o["kind"], o["sha256"], o["body"]))
		cache.refresh()
	else:
		_cancel(o["req"], REASONS.get(o.get("code", o.get("reason")), "provider_error"))


func _cancel(req: String, reason: String) -> void:
	_note("cancel", {"req": req, "reason": reason})
	cancelled += 1
	if _plate_reqs.has(req):
		plate_notes.append({"type": "cancel", "req": req, "reason": reason})
	_queue.append({"k": "ai_cancel", "req": req, "reason": reason})
