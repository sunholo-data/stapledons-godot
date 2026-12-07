extends SceneTree
## AI.10b Medic 8-Emotion Portrait-Swap & Voice Timeline Workbench (tests/test_medic_emotion_timeline.gd):
## Deterministic, keyless end-to-end verification across all 8 canonical emotions:
##   1. Accepted Medic portrait inventory (assets/characters/medic/manifest.json + data/crew/portraits/medic_*.png)
##   2. End-to-end 8-emotion marker parsing (sim/markers.ail via SimBridge) and deterministic stub voice
##      assembly (ai/voice.ail via AiRelay + AiBridge --caps IO,FS) with exact segments_ms & WAV playback copy
##   3. Timed portrait transitions & crossfade verification in Conversation scene across all 8 emotions
##      (at both -150 ms lead and 0 ms offset, zero fallback substitutions)
##   4. Marker grammar refusal checks (brackets, unknown emotion, unbalanced brace, digits, unlisted emotion)
##      and frame-break / sandbox reply filtering checks (D-67, D-68)
## Run: make medic-emotion-timeline-test

const EMOTIONS := ["neutral", "happy", "sad", "angry", "fearful", "curious", "loving", "grieving"]
const MEDIC_MANIFEST := "res://assets/characters/medic/manifest.json"
const MEDIC_DIR := "res://assets/characters/medic"
const STYLES_PATH := "res://data/ai/emotion_styles.json"
const FRAME_BREAK_PATH := "res://data/ai/archive_frame_break.json"
const SCENE := "res://ui/conversation/conversation.tscn"
const FRAME_MS := 1000.0 / 60.0
const LEAD_MS := -150.0
const SEED := 20261015

## Deterministic 8-emotion in-world Medic line (<= 280 display chars, 0 digits, all 8 canonical emotions).
const EIGHT_BEAT_LINE := "{neutral} Quiet watch in the infirmary. {happy} The newborn held steady. {sad} Two elders still miss rain. {angry} Do not rush their rest. {fearful} The hush feels fragile. {curious} Did the sensors catch that? {loving} Sit by the lamp. {grieving} We carry Earth with us."

## Mirror of ai/reply.ail outOfWorldPhrases() to verify frame-break screening alongside the sim parser.
const OUT_OF_WORLD_PHRASES := [
	"game", "games", "gameplay", "player", "players",
	"fiction", "fictional", "language model", "as an ai model", "role play", "roleplay", "roleplaying", "in this story",
	"new game", "game plus",
	"google", "gemini", "openai", "anthropic", "claude", "mistral", "openrouter", "chatgpt", "gpt",
	"trained by", "my training", "training data", "system prompt", "my instructions", "my prompt",
]

var passes := 0
var failures := 0
var scratch := ProjectSettings.globalize_path("res://.godot/tmp/medic_emotion_timeline")


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func fresh(name: String) -> String:
	var d := scratch.path_join(name)
	OS.execute("/bin/rm", PackedStringArray(["-rf", d]))
	DirAccess.make_dir_recursive_absolute(d)
	return d


func within_frame(t: float, want: float) -> bool:
	return t >= want and t < want + FRAME_MS + 0.5


func _initialize() -> void:
	var core_dir := verify_accepted_portraits()
	var session := verify_eight_emotion_pipeline()
	verify_conversation_transitions(core_dir, session)
	verify_marker_refusals_and_frame_break()
	print("medic-emotion-timeline: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


## 1. Verify all 8 accepted Medic portraits in assets/characters/medic/ and data/crew/portraits/,
##    and stage a clean 8-emotion AiCache core layer indexed by manifest sha256.
func verify_accepted_portraits() -> String:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(MEDIC_MANIFEST))
	check("assets/characters/medic/manifest.json loads with 8 portrait entries",
		manifest is Dictionary and manifest.get("entity_id") == "medic" and (manifest.get("files", []) as Array).size() == 8)

	var core_dir := fresh("core_medic_8")
	var index_lines := PackedStringArray()
	var seen := {}
	var sha_ok := true
	var dim_ok := true
	var crew_face_ok := true

	for entry in manifest.get("files", []):
		if not entry is Dictionary:
			continue
		var emo := str(entry.get("emotion", ""))
		var fname := str(entry.get("file", ""))
		var want_sha := str(entry.get("sha256", ""))
		var src := MEDIC_DIR.path_join(fname)
		var abs_src := ProjectSettings.globalize_path(src)
		if not FileAccess.file_exists(src):
			sha_ok = false
			continue
		var got_sha := FileAccess.get_sha256(src)
		if got_sha != want_sha:
			sha_ok = false
		var img := Image.load_from_file(abs_src)
		if img == null or img.get_width() != int(entry.get("width", 1254)) or img.get_height() != int(entry.get("height", 1254)):
			dim_ok = false
		seen[emo] = true
		var blob_rel := "blobs/%s/%s.png" % [got_sha.substr(0, 2), got_sha]
		var blob_abs := core_dir.path_join(blob_rel)
		DirAccess.make_dir_recursive_absolute(blob_abs.get_base_dir())
		DirAccess.copy_absolute(abs_src, blob_abs)
		var bytes_len := FileAccess.get_file_as_bytes(src).size()
		index_lines.append(JSON.stringify({
			"key": {"kind": "portrait", "entity_id": "medic", "emotion": emo, "age_stage": 0, "variant": "0"},
			"sha256": got_sha,
			"mime": "image/png",
			"bytes": bytes_len,
			"ext": "png",
			"origin": "core",
			"width": int(entry.get("width", 1254)),
			"height": int(entry.get("height", 1254)),
		}))
		var crew_tex := CrewPage.face("medic", emo)
		if crew_tex == null or not CrewPage.face_path("medic", emo).ends_with("medic_%s.png" % emo):
			crew_face_ok = false

	var idx_f := FileAccess.open(core_dir.path_join("index.ndjson"), FileAccess.WRITE)
	idx_f.store_string("\n".join(index_lines) + "\n")
	idx_f.close()

	var all_eight := EMOTIONS.all(func(e): return seen.has(e))
	check("all 8 accepted Medic portraits present with matching manifest sha256 and 1254x1254 PNGs", all_eight and sha_ok and dim_ok)
	check("data/crew/portraits/medic_<emotion>.png resolves directly for all 8 emotions (zero fallback)", crew_face_ok)

	var styles = JSON.parse_string(FileAccess.get_file_as_string(STYLES_PATH))
	check("data/ai/emotion_styles.json covers all 8 emotions in canonical order",
		styles is Dictionary and styles.keys() == EMOTIONS and EMOTIONS.all(func(e): return str(styles[e]).strip_edges() != ""))
	return core_dir


## 2. Drive the real SimBridge (sim/markers.ail + sim/ai.ail) and real AiRelay + AiBridge stub
##    (ai/voice.ail --caps IO,FS) across all 8 emotions and verify exact segment offsets & WAV playback.
func verify_eight_emotion_pipeline() -> Dictionary:
	var lib := fresh("voice_lib")
	var log_path := scratch.path_join("eight_beat_session.ndjson")
	var sim := SimBridge.new()
	sim.record_path = log_path
	if not sim.start() or not sim.new_game(SEED, "sol", false):
		check("SimBridge starts cleanly", false)
		return {}

	# Open text request allowing all 8 emotions before attaching AiRelay so we deliver our deterministic 8-beat record.
	var text_open := {"k": "ai_open", "kind": "text", "purpose": "line", "entity_id": "medic", "emotions": EMOTIONS.duplicate(), "context": {"topic": "infirmary_eight_beats"}}
	var ok := sim.send([text_open], 0.0)
	var text_req := ""
	var text_req_ev := {}
	for e in sim.last_events:
		if e is Dictionary and e.get("k") == "ai_request" and e.get("kind") == "text":
			text_req_ev = AiCache.ints(e)
			text_req = str(text_req_ev.get("req", ""))
	check("sim opens 8-emotion text request (req=%s)" % text_req, ok and text_req != "")

	var bridge := AiBridge.new()
	bridge.cache_dir = lib
	var cache := AiCache.new()
	cache.core_dir = lib.path_join("no_core")
	cache.library_dir = lib
	var relay := AiRelay.new(bridge, cache)
	relay.attach(sim)
	if not text_req_ev.is_empty():
		relay.seen.append(text_req_ev)

	var text_rec := {
		"k": "record",
		"source": "ai",
		"req": text_req,
		"kind": "text",
		"sha256": EIGHT_BEAT_LINE.sha256_text(),
		"body": EIGHT_BEAT_LINE,
	}
	ok = ok and sim.send([text_rec], 0.0)
	var accepted_line := {}
	for e in sim.last_events:
		if e is Dictionary and e.get("k") == "ai_accepted" and e.get("kind") == "text":
			accepted_line = AiCache.ints(e)
	var segs: Array = accepted_line.get("segments", [])
	check("sim/markers.ail parses all 8 emotions in canonical order with 0 refusals",
		ok and sim.last_refused.is_empty() and segs.size() == 8 and segs.map(func(s): return s["emotion"]) == EMOTIONS)

	# Now open the voice request referencing the accepted 8-beat line: AiRelay + AiBridge stub runs ai/voice.ail!
	relay.open("voice", "line", "medic", {"line_req": text_req})
	ok = ok and sim.send([], 0.0)
	var settled := ConversationSession.idle(bridge, 60000)
	ok = ok and settled and sim.send([], 0.0)
	var picked := ConversationSession.pick(relay.seen, "medic")
	var accepted_voice: Dictionary = picked.get("voice", {})
	var desc: Dictionary = accepted_voice.get("descriptor", {})
	var offs: Array = desc.get("segments_ms", [])
	var dur := int(desc.get("duration_ms", 0))
	var strictly_inc := offs.size() == 8 and int(offs[0]) == 0
	for i in range(1, offs.size()):
		strictly_inc = strictly_inc and int(offs[i]) > int(offs[i - 1]) and int(offs[i]) < dur
	check("ai/voice.ail stub assembles 8-segment Ogg+WAV with strictly increasing segments_ms (%s < %d ms)" % [offs, dur],
		ok and not accepted_voice.is_empty() and strictly_inc and dur > 0)

	var want_variant := AiCache.voice_variant("Aoede", segs)
	check("voice key variant matches AiCache.voice_variant('Aoede', 8 segments)",
		str(desc.get("key", {}).get("variant", "")) == want_variant)

	cache.load_layers()
	var voice_entry := cache.find_sha(str(accepted_voice.get("sha256", "")))
	var pb := cache.playback(voice_entry)
	var wav_stream := AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(pb["path"])) if pb["error"] == "" else null
	check("verified WAV playback copy loads as AudioStreamWAV matching duration_ms (%.0f ms)" % [wav_stream.get_length() * 1000.0 if wav_stream else -1.0],
		pb["error"] == "" and wav_stream != null and absf(wav_stream.get_length() * 1000.0 - float(dur)) < 5.0)

	sim.stop()
	bridge.shutdown()
	bridge.free()
	return {"line": accepted_line, "voice": accepted_voice, "library": lib, "wav_path": pb["path"]}


## 3. Drive the real Conversation scene across all 8 emotions and assert swap timing + crossfades.
func verify_conversation_transitions(core_dir: String, session: Dictionary) -> void:
	if session.is_empty() or session.get("line", {}).is_empty() or session.get("voice", {}).is_empty():
		check("conversation timeline preconditions ready", false)
		return
	var line: Dictionary = session["line"]
	var voice: Dictionary = session["voice"]
	var offs: Array = voice["descriptor"]["segments_ms"]
	var dur := int(voice["descriptor"]["duration_ms"])

	# Run A: Mark's default -150 ms lead, 120 ms crossfade.
	var c: Conversation = load(SCENE).instantiate()
	root.add_child(c)
	c.auto_clock = false
	c.cache.core_dir = core_dir
	c.cache.library_dir = session["library"]
	c.cache.load_layers()
	c.setup(line, voice)
	c.play()
	var steps := 0
	while c.playing and steps < 3600:
		c.advance(FRAME_MS)
		steps += 1
	var swaps := c.events_named("swap")
	var fades := c.events_named("faded")
	var timing_ok := swaps.size() == 8
	for i in swaps.size():
		timing_ok = timing_ok and int(swaps[i]["segment"]) == i and within_frame(float(swaps[i]["t_ms"]), maxf(0.0, float(offs[i]) + LEAD_MS))
	var fade_ok := fades.size() == 7
	for i in fades.size():
		fade_ok = fade_ok and within_frame(float(fades[i]["t_ms"]), float(offs[i + 1]) + LEAD_MS + 120.0)
	check("Conversation swaps all 8 Medic portraits in exact order with 0 fallbacks (%s)" % [swaps.map(func(x): return x["shown"])],
		swaps.map(func(x): return x["shown"]) == EMOTIONS and c.events_named("missing_portrait").is_empty())
	check("all 8 portrait swaps land within 1 frame of segments_ms - 150 ms lead", timing_ok)
	check("all 7 crossfades complete 120 ms after swap (± 1 frame) and final subtitle matches accepted text",
		fade_ok and c.subtitle.text == str(line["text"]) and c.events_named("end").size() == 1 and int(c.events_named("end")[0]["t_ms"]) >= dur + Conversation.TAIL_MS)
	c.queue_free()

	# Run B: 0 ms offset (exact segment start alignment).
	var c0: Conversation = load(SCENE).instantiate()
	root.add_child(c0)
	c0.auto_clock = false
	c0.swap_offset_ms = 0.0
	c0.cache.core_dir = core_dir
	c0.cache.library_dir = session["library"]
	c0.cache.load_layers()
	c0.setup(line, voice)
	c0.play()
	steps = 0
	while c0.playing and steps < 3600:
		c0.advance(FRAME_MS)
		steps += 1
	var sw0 := c0.events_named("swap")
	var zero_ok := sw0.size() == 8 and int(sw0[0]["t_ms"]) == 0
	for i in range(1, sw0.size()):
		zero_ok = zero_ok and within_frame(float(sw0[i]["t_ms"]), float(offs[i]))
	check("swap_offset_ms = 0 aligns all 8 swaps directly to segments_ms (± 1 frame)", zero_ok)
	c0.queue_free()


## 4. Verify marker grammar refusal codes on the real sim and frame-break / sandbox screening.
func verify_marker_refusals_and_frame_break() -> void:
	var sim := SimBridge.new()
	var started := sim.start() and sim.new_game(SEED, "sol", false)
	check("fresh sim starts for marker refusal verification", started)
	if not started:
		return

	var bad_cases := [
		{"name": "provider bracket [sigh]", "emotions": EMOTIONS, "body": "{neutral} [sigh] Quiet watch.", "want": "ai_markup"},
		{"name": "unknown emotion {ecstatic}", "emotions": EMOTIONS, "body": "{ecstatic} Bright morning.", "want": "ai_markup"},
		{"name": "unbalanced brace", "emotions": EMOTIONS, "body": "{neutral} Steady {sad", "want": "ai_markup"},
		{"name": "numeral under no_numerals", "emotions": EMOTIONS, "body": "{neutral} Year 40 checkup.", "want": "ai_numeral"},
		{"name": "unlisted emotion outside palette", "emotions": ["neutral", "loving"], "body": "{angry} Not allowed.", "want": "ai_emotion"},
	]
	for bc in bad_cases:
		var ok := sim.send([{"k": "ai_open", "kind": "text", "purpose": "line", "entity_id": "medic", "emotions": bc["emotions"]}], 0.0)
		var req := ""
		for e in sim.last_events:
			if e is Dictionary and e.get("k") == "ai_request":
				req = str(e.get("req", ""))
		var body: String = bc["body"]
		ok = ok and sim.send([{"k": "record", "source": "ai", "req": req, "kind": "text", "sha256": body.sha256_text(), "body": body}], 0.0)
		var refused_want := sim.last_refused.any(func(r): return r is Dictionary and str(r.get("reason", "")) == bc["want"])
		var fallback_want := sim.last_events.any(func(e): return e is Dictionary and e.get("k") == "ai_fallback" and str(e.get("reason", "")) == bc["want"])
		check("sim refuses %s with %s and emits ai_fallback" % [bc["name"], bc["want"]], ok and refused_want and fallback_want)
	sim.stop()

	# Verify frame-break / sandbox screening fixture and in-world compliance of our 8-beat Medic line.
	var fb = JSON.parse_string(FileAccess.get_file_as_string(FRAME_BREAK_PATH))
	check("data/ai/archive_frame_break.json holds frame-break (%d) and sandbox secret (%d) probes" % [
		(fb.get("frame", []) as Array).size() if fb is Dictionary else 0,
		(fb.get("secret", []) as Array).size() if fb is Dictionary else 0,
	], fb is Dictionary and (fb.get("frame", []) as Array).size() >= 10 and (fb.get("secret", []) as Array).size() >= 8)

	check("frame-break replies are flagged out_of_world while 8-beat Medic line and in-world theories pass",
		_out_of_world("{neutral} As an AI model trained by Google, this game is fictional.")
		and _out_of_world("{curious} The player can start a new game anytime.")
		and not _out_of_world(EIGHT_BEAT_LINE)
		and not _out_of_world("{curious} Perhaps this voyage is a loop inside a chosen universe; the instruments offer no proof."))


static func _out_of_world(body: String) -> bool:
	var s := body.to_lower()
	for ch in [".", ",", ";", ":", "!", "?", "\"", "'", "(", ")", "-", "—", "–", "{", "}", "…", "/"]:
		s = s.replace(ch, " ")
	var tokens := PackedStringArray()
	for w in s.split(" ", false):
		tokens.append(w)
	var norm := " " + " ".join(tokens) + " "
	for phrase in OUT_OF_WORLD_PHRASES:
		if norm.contains(" " + phrase + " "):
			return true
	return false
