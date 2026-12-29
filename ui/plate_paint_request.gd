class_name PlatePaintRequest
extends RefCounted
## W16-1 M4: the one lifecycle both plate views (OrbitalVisualPlate and BodyCloseUpInspector) use for
## an AI paint request of kind `plate`. It owns:
##   * the canonical cache key (entity id + decimal variant), used to open, to look up the library
##     and to ingest a result, so the three can never drift apart;
##   * the one pending request and how it is linked: by the exact plate key through `relay.seen`
##     (the sim's `ai_request`), then every outcome is matched on that `req` alone;
##   * the deadline: `AiBridge.TIMEOUT_MS["plate"]` from the moment of `relay.open`, the sole backstop;
##   * the terminal reasons (a sim refusal, `ai_fallback`, a relay cancel, a bridge drop, the backstop)
##     and the block that keeps a late result for a timed-out key from repainting until Retry.
## Nothing here touches the sim, the replay format or any recorded decision.

const KIND := "plate"
const STATE_IDLE := "idle"
const STATE_WAITING := "waiting"
const STATE_READY := "ready" # the matching ai_accepted arrived: the view may load the cache entry
const STATE_ENDED := "ended"

var entity_id := ""
var stage := ""
var variant := ""
var state := STATE_IDLE
var reason := ""
var req := ""
var open_ms := 0
var deadline_ms := 0
## Tests inject the clock; otherwise the bridge's clock (offset-aware) or the engine's.
var now_fn := Callable()

var _seen_from := 0
var _notes_from := 0
## stem -> reason for every key whose last attempt ended; an ended key is never reopened automatically.
var _ended := {}
## stem -> true for a key that ended in `timeout`: its late cache entry is not promoted until Retry.
var _late := {}


## "orb_" + the slug cut to 18 chars (trailing "_" dropped) + "_" + sha256("<slug>|<regime>")[0:8].
static func orbital_id(slug: String, regime: String) -> String:
	var s := OrbitalVisualPlate.slugify(slug)
	return "orb_%s_%s" % [_stem(s), ("%s|%s" % [s, regime]).sha256_text().substr(0, 8)]


## "cls_" + the same stem + "_" + sha256("<slug>")[0:8]. The full slug is hashed, never the stem.
static func closeup_id(slug: String) -> String:
	var s := OrbitalVisualPlate.slugify(slug)
	return "cls_%s_%s" % [_stem(s), s.sha256_text().substr(0, 8)]


static func _stem(slug: String) -> String:
	return slug.substr(0, 18).rstrip("_")


static func key_of(p_entity_id: String, p_variant: String) -> Dictionary:
	return {"kind": KIND, "entity_id": p_entity_id, "emotion": "-", "variant": p_variant}


static func stem_of(p_entity_id: String, p_variant: String) -> String:
	return AiCache.stem(key_of(p_entity_id, p_variant))


func stem() -> String:
	return stem_of(entity_id, variant)


func now_msec(relay: AiRelay) -> int:
	if now_fn.is_valid():
		return int(now_fn.call())
	if relay != null and relay.bridge != null:
		return relay.bridge.now_msec()
	return Time.get_ticks_msec()


## The library entry for (entity, variant), or {}.
func lookup(relay: AiRelay, p_entity_id: String, p_variant: String) -> Dictionary:
	if relay == null or relay.cache == null:
		return {}
	relay.cache.refresh()
	return relay.cache.lookup(key_of(p_entity_id, p_variant), 0)


func has_ended(p_entity_id: String, p_variant: String) -> bool:
	return _ended.has(stem_of(p_entity_id, p_variant))


func ended_reason(p_entity_id: String, p_variant: String) -> String:
	return str(_ended.get(stem_of(p_entity_id, p_variant), ""))


## True while a timed-out key's late cache entry must not be promoted automatically.
func late_blocked(p_entity_id: String, p_variant: String) -> bool:
	return _late.has(stem_of(p_entity_id, p_variant))


func is_waiting_for(p_entity_id: String, p_variant: String) -> bool:
	return state == STATE_WAITING and entity_id == p_entity_id and variant == p_variant


## Retry: forget how the key ended (and its late block); the caller then checks the cache first.
func clear(p_entity_id: String, p_variant: String) -> void:
	var s := stem_of(p_entity_id, p_variant)
	_ended.erase(s)
	_late.erase(s)
	if entity_id == p_entity_id and variant == p_variant and state != STATE_WAITING:
		state = STATE_IDLE
		reason = ""
		req = ""


## Queue the `ai_open` for the key and start the one deadline. False (ended `not_sent`) when the relay
## refuses it synchronously. `extra` is merged into the context (star, regime, scene).
func open(relay: AiRelay, p_entity_id: String, p_stage: String, p_variant: String, extra: Dictionary) -> bool:
	entity_id = p_entity_id
	stage = p_stage
	variant = p_variant
	req = ""
	reason = ""
	var ctx := extra.duplicate()
	ctx["stage"] = p_stage
	ctx["variant"] = p_variant
	if relay == null or not relay.open(KIND, KIND, p_entity_id, {"age_stage": 0, "context": ctx}):
		_end("not_sent")
		return false
	state = STATE_WAITING
	open_ms = now_msec(relay)
	deadline_ms = open_ms + int(AiBridge.TIMEOUT_MS[KIND])
	_seen_from = relay.seen.size()
	_notes_from = relay.plate_notes.size()
	return true


## Consume what the relay has seen since the last call: link the `ai_request` for the exact plate key,
## then only outcomes carrying that `req` (and the relay's plate refusals/cancels for it). Reads every
## new event, so several sim ticks in one frame still end the wait. Returns the state.
func poll(relay: AiRelay) -> String:
	if state != STATE_WAITING:
		return state
	if relay == null:
		_end("offline")
		return state
	var seen := relay.seen
	while _seen_from < seen.size() and state == STATE_WAITING:
		var e: Dictionary = seen[_seen_from]
		_seen_from += 1
		var k := str(e.get("k", ""))
		if k == "ai_request":
			var key: Variant = e.get("key")
			if req.is_empty() and key is Dictionary and str(e.get("kind", key.get("kind", ""))) == KIND \
					and str(key.get("entity_id", "")) == entity_id and str(key.get("variant", "")) == variant:
				req = str(e.get("req", ""))
		elif not req.is_empty() and str(e.get("req", "")) == req:
			if k == "ai_accepted":
				state = STATE_READY
			elif k == "ai_fallback":
				_end(str(e.get("reason", "provider_error")))
	var notes := relay.plate_notes
	while _notes_from < notes.size() and state == STATE_WAITING:
		var n: Dictionary = notes[_notes_from]
		_notes_from += 1
		if str(n.get("type", "")) == "cancel":
			if not req.is_empty() and str(n.get("req", "")) == req:
				_end(str(n.get("reason", "provider_error")))
		elif req.is_empty() and str(n.get("entity_id", "")) == entity_id and str(n.get("variant", "")) == variant:
			_end(str(n.get("reason", "refused")))
	if state == STATE_WAITING and now_msec(relay) >= deadline_ms:
		_end("timeout")
	return state


## The view took the result (or has nothing left to do).
func finish() -> void:
	if state == STATE_READY or state == STATE_WAITING:
		state = STATE_IDLE
		req = ""


func fail(p_reason: String) -> void:
	_end(p_reason)


func _end(why: String) -> void:
	state = STATE_ENDED
	reason = why
	_ended[stem()] = why
	if why == "timeout":
		_late[stem()] = true
