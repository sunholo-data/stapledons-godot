class_name OrbitalVisualPlate
extends PanelContainer
## Wave 15 Slice E: AI-Generated & Permanently Cached Orbital World / Contact Visual Plate.
##
## Three-layer visual pipeline (100% StapledonTheme compliant; zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override):
##   Layer 1 — Persistent disk cache (`user://orbital_illustrations/`) + `manifest.json`,
##             keyed deterministically by (star_slug, orbital_regime, scene_stage).
##   Layer 2 — Live AI painting hook via `AiRelay` (the `plate` kind; the request, its key and
##             its deadline live in PlatePaintRequest, shared with the close-up inspector), saving arrived AI scenes permanently to the codex.
##   Layer 3 — High-detail 320x180 procedural orbital illustration tailored to star class,
##             regime (biosphere/technological/pretech/remnant), and contact stage.

signal ai_paint_requested(meta: Dictionary)
signal scene_updated(meta: Dictionary)

const DEFAULT_CACHE_DIR := "user://orbital_illustrations"
const CANVAS_W := 320
const CANVAS_H := 180
const VALID_STAGES := [
	"arrival",
	"biosphere_scan",
	"lincos_decoded",
	"silent_witness",
	"sky_primer",
	"first_exchange",
]
const AI_OFF_TOOLTIP := "Click AI badge (top-right) to enable live AI painting — scenes cache permanently to your Orbital Codex"

# Scene identity & cache state.
var cache_dir := DEFAULT_CACHE_DIR
var star_name := "Proxima Centauri"
var star_id := "proxima_centauri"
var star_slug := "proxima_centauri"
var orbital_regime := "technological"
var scene_stage := "arrival"
var current_key := ""
var current_source := "procedural_live" # "ai_codex" | "procedural_cached" | "procedural_live"
var current_prompt := ""

var _relay: AiRelay = null
var _asked_keys := {} # key -> true
var _pending_ai_key := ""
var _pending_entity_key := ""
var _pending_stage := ""
## The shared plate request lifecycle (key, pending request, `AiBridge.TIMEOUT_MS["plate"]` backstop).
var paint_request := PlatePaintRequest.new()
var _poll_accum := 0.0
var _mem_textures := {} # "<cache_dir>|<source>|<key>" -> ImageTexture
var _manifest_cache := {} # loaded manifest dict for active cache_dir

# UI nodes (strictly StapledonTheme variations; all visible labels single-line <= 64 chars).
var viewport_frame := Control.new()
var image_rect := TextureRect.new()
var cache_badge := Label.new()
var stage_badge := Label.new()
var caption_label := Label.new()
var codex_count_label := Label.new()
var paint_button := Button.new()


func _init() -> void:
	name = "OrbitalVisualPlate"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDCard"
	custom_minimum_size = Vector2(340, 218)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_build_ui()


func _process(delta: float) -> void:
	if _pending_ai_key.is_empty():
		return
	_poll_accum += maxf(delta, 0.0)
	if _poll_accum < 0.75:
		return
	_poll_accum = 0.0
	poll_ai_cache()


func _build_ui() -> void:
	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 5)
	add_child(root_col)

	# 16:9 clipped orbital visual frame.
	viewport_frame.name = "OrbitalViewportFrame"
	viewport_frame.clip_contents = true
	viewport_frame.custom_minimum_size = Vector2(CANVAS_W, CANVAS_H)
	viewport_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	root_col.add_child(viewport_frame)

	image_rect.name = "OrbitalPlateTexture"
	image_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_frame.add_child(image_rect)

	cache_badge.name = "CacheSourceBadge"
	cache_badge.theme = StapledonTheme.theme()
	cache_badge.theme_type_variation = "HUDEarthFeed"
	cache_badge.add_theme_font_size_override("font_size", 10)
	cache_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	cache_badge.grow_horizontal = Control.GROW_DIRECTION_END
	cache_badge.grow_vertical = Control.GROW_DIRECTION_END
	cache_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_frame.add_child(cache_badge)

	stage_badge.name = "StageBadge"
	stage_badge.theme = StapledonTheme.theme()
	stage_badge.theme_type_variation = "HUDEarthFeed"
	stage_badge.add_theme_font_size_override("font_size", 10)
	stage_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	stage_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stage_badge.grow_vertical = Control.GROW_DIRECTION_END
	stage_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_frame.add_child(stage_badge)

	caption_label.name = "PlateCaption"
	caption_label.theme = StapledonTheme.theme()
	caption_label.theme_type_variation = "HUDEarthFeed"
	caption_label.add_theme_font_size_override("font_size", 11)
	caption_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	caption_label.grow_horizontal = Control.GROW_DIRECTION_END
	caption_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caption_label.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_frame.add_child(caption_label)

	# Compact footer bar: persistent codex library tally + Paint AI Scene trigger.
	var footer := HBoxContainer.new()
	footer.name = "PlateFooter"
	footer.add_theme_constant_override("separation", 6)
	root_col.add_child(footer)

	codex_count_label.name = "CodexCountLabel"
	codex_count_label.theme_type_variation = "HUDHint"
	codex_count_label.add_theme_font_size_override("font_size", 10)
	codex_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_count_label.mouse_filter = Control.MOUSE_FILTER_STOP
	footer.add_child(codex_count_label)

	paint_button.name = "PaintAiSceneButton"
	paint_button.text = "✦ Paint AI Scene"
	paint_button.theme_type_variation = "HUDButton"
	paint_button.focus_mode = Control.FOCUS_NONE
	paint_button.add_theme_font_size_override("font_size", 11)
	paint_button.pressed.connect(_on_paint_pressed)
	footer.add_child(paint_button)

	_refresh_paint_button_state()


func _on_paint_pressed() -> void:
	if _current_ended():
		retry_ai_paint()
	else:
		request_ai_paint(true)


func _current_ended() -> bool:
	return paint_request.has_ended(PlatePaintRequest.orbital_id(star_slug, orbital_regime), _variant_of(scene_stage))


## Redirect persistent cache folder (used by headless tests and custom profiles).
func set_cache_dir(dir: String) -> void:
	if dir.is_empty():
		return
	cache_dir = dir.trim_suffix("/")
	_manifest_cache = {}
	_refresh_codex_count()


func manifest_path() -> String:
	return cache_dir.path_join("manifest.json")


func set_ai_relay(relay_ref: AiRelay) -> void:
	_relay = relay_ref
	_refresh_paint_button_state()


func get_current_texture() -> Texture2D:
	return image_rect.texture


func get_current_stage() -> String:
	return scene_stage


func get_current_source() -> String:
	return current_source


static func slugify(raw: String) -> String:
	var low := raw.strip_edges().to_lower()
	var out := ""
	var prev_us := false
	for i in low.length():
		var ch := low.unicode_at(i)
		var is_alnum := (ch >= 97 and ch <= 122) or (ch >= 48 and ch <= 57)
		if is_alnum:
			out += char(ch)
			prev_us = false
		elif not prev_us and not out.is_empty():
			out += "_"
			prev_us = true
	out = out.trim_suffix("_")
	return out if not out.is_empty() else "uncharted_world"


static func normalize_regime(regime: String) -> String:
	var r := regime.strip_edges().to_lower()
	if r in ["technological", "biosphere", "pretech", "remnant"]:
		return r
	if r.contains("bio"):
		return "biosphere"
	if r.contains("pre"):
		return "pretech"
	if r.contains("rem"):
		return "remnant"
	return "technological"


static func normalize_stage(stage: String) -> String:
	var s := stage.strip_edges().to_lower()
	return s if s in VALID_STAGES else "arrival"


static func cache_key(slug: String, regime: String, stage: String) -> String:
	return "%s__%s__%s" % [slugify(slug), normalize_regime(regime), normalize_stage(stage)]


static func entity_key_for(slug: String, regime: String) -> String:
	return "orbital_%s_%s" % [slugify(slug), normalize_regime(regime)]


## Update the displayed world and contact stage, resolving AI cache -> disk cache -> procedural plate.
func set_scene(p_star_name: String, p_star_id: String, p_regime: String, p_stage := "arrival", _extra := {}) -> void:
	star_name = p_star_name.strip_edges() if not p_star_name.strip_edges().is_empty() else "Uncharted World"
	star_id = p_star_id.strip_edges() if not p_star_id.strip_edges().is_empty() else star_name
	star_slug = slugify(star_name if not star_name.is_empty() else star_id)
	orbital_regime = normalize_regime(p_regime)
	scene_stage = normalize_stage(p_stage)
	current_key = cache_key(star_slug, orbital_regime, scene_stage)
	current_prompt = _build_scene_prompt()

	var relay := _resolve_relay()
	var ent_key := PlatePaintRequest.orbital_id(star_slug, orbital_regime)
	var variant := _variant_of(scene_stage)
	var ai_png := cache_dir.path_join(current_key + ".png")
	var loaded_ai := false

	# Layer 1A: Permanent AI painting already cached in user://orbital_illustrations/<key>.png.
	if FileAccess.file_exists(ai_png):
		var tex := _load_cached_texture(ai_png, "ai")
		if tex != null:
			image_rect.texture = tex
			current_source = "ai_codex"
			loaded_ai = true
			_record_manifest_entry(current_key, "ai", current_key + ".png")

	# Layer 2A: Check AiRelay.cache for the canonical plate key (a timed-out key waits for Retry).
	if not loaded_ai and relay != null and relay.cache != null and not paint_request.late_blocked(ent_key, variant):
		var hit := paint_request.lookup(relay, ent_key, variant)
		if not hit.is_empty():
			var blob := relay.cache.blob_path(hit)
			if FileAccess.file_exists(blob):
				var tex := _ingest_ai_blob(blob, ai_png, current_key)
				if tex != null:
					image_rect.texture = tex
					current_source = "ai_codex"
					loaded_ai = true

	# Layer 2B: Automatically request live AI illustration once per (star_slug, stage) when AI is live.
	var painting_live := false
	if not loaded_ai:
		if _can_live_paint(relay) and not _asked_keys.has(current_key) and not paint_request.has_ended(ent_key, variant):
			painting_live = request_ai_paint(false)
		elif _pending_ai_key == current_key:
			painting_live = true

	# Layer 3: High-detail 320x180 procedural canvas (cached permanently as proc_<key>.png).
	if not loaded_ai:
		var proc_file := "proc_" + current_key + ".png"
		var proc_png := cache_dir.path_join(proc_file)
		var tex: Texture2D = null
		if FileAccess.file_exists(proc_png):
			tex = _load_cached_texture(proc_png, "proc")
			if tex != null:
				current_source = "procedural_cached"
		if tex == null:
			var img := _render_procedural_image(star_slug, star_name, orbital_regime, scene_stage)
			_save_png(img, proc_png)
			tex = ImageTexture.create_from_image(img)
			_mem_textures[_tex_mem_key("proc", current_key)] = tex
			current_source = "procedural_live"
		image_rect.texture = tex
		_record_manifest_entry(current_key, "procedural", proc_file)

	_refresh_overlay_copy(painting_live)
	_refresh_paint_button_state()
	_refresh_codex_count()
	scene_updated.emit({
		"key": current_key,
		"star_name": star_name,
		"star_slug": star_slug,
		"regime": orbital_regime,
		"stage": scene_stage,
		"source": current_source,
	})


## Transition the current world to a new orbital action stage.
func set_stage(p_stage: String) -> void:
	set_scene(star_name, star_id, orbital_regime, p_stage)


## The plate variant for a stage: its decimal index in VALID_STAGES (the sim's `plateStageIndex`).
static func _variant_of(stage: String) -> String:
	return str(maxi(VALID_STAGES.find(stage), 0))


## Trigger or re-request a live AI illustration via AiRelay (kind `plate`).
func request_ai_paint(force := false) -> bool:
	var relay := _resolve_relay()
	if current_key.is_empty():
		current_key = cache_key(star_slug, orbital_regime, scene_stage)
	var ent_key := PlatePaintRequest.orbital_id(star_slug, orbital_regime)
	var variant := _variant_of(scene_stage)
	if not _can_live_paint(relay):
		_refresh_paint_button_state()
		return false
	if not force and _asked_keys.has(current_key):
		return false
	var extra := {
		"star": star_name,
		"regime": orbital_regime,
		"scene": _build_scene_prompt(),
	}
	_asked_keys[current_key] = true
	if paint_request.open(relay, ent_key, scene_stage, variant, extra):
		_pending_ai_key = current_key
		_pending_entity_key = ent_key
		_pending_stage = scene_stage
		_poll_accum = 0.0
		_refresh_overlay_copy(true)
		_refresh_paint_button_state()
		ai_paint_requested.emit({
			"key": current_key,
			"entity_key": ent_key,
			"stage": scene_stage,
			"prompt": extra.scene,
		})
		return true
	_pending_ai_key = ""
	_refresh_overlay_copy(false)
	_refresh_paint_button_state()
	return false


## Retry AI paint: the cache first (even with live AI since off), else one new request when eligible.
func retry_ai_paint() -> bool:
	var relay := _resolve_relay()
	if current_key.is_empty():
		current_key = cache_key(star_slug, orbital_regime, scene_stage)
	var ent_key := PlatePaintRequest.orbital_id(star_slug, orbital_regime)
	var variant := _variant_of(scene_stage)
	paint_request.clear(ent_key, variant)
	var hit := paint_request.lookup(relay, ent_key, variant)
	if not hit.is_empty() and _promote_hit(relay, hit, current_key, true):
		_pending_ai_key = ""
		return true
	if not _can_live_paint(relay):
		paint_request.fail("offline")
		_refresh_overlay_copy(false)
		_refresh_paint_button_state()
		return false
	return request_ai_paint(true)


## Poll the plate request and AiRelay.cache for an arriving AI illustration; promote it into the persistent codex.
func poll_ai_cache() -> bool:
	if _pending_ai_key.is_empty():
		return false
	var relay := _resolve_relay()
	if relay == null or relay.cache == null:
		return false
	var st := paint_request.poll(relay)
	if st == PlatePaintRequest.STATE_ENDED:
		_pending_ai_key = ""
		_refresh_overlay_copy(false)
		_refresh_paint_button_state()
		return false
	if st == PlatePaintRequest.STATE_WAITING:
		# A hit that landed before its outcome (a library hit, a result a tick ahead) is promoted too.
		var early := paint_request.lookup(relay, _pending_entity_key, _variant_of(_pending_stage))
		if early.is_empty():
			return false
		if not _promote_hit(relay, early, _pending_ai_key, _pending_ai_key == current_key):
			return false
		paint_request.finish()
		_pending_ai_key = ""
		return true
	var hit := paint_request.lookup(relay, _pending_entity_key, _variant_of(_pending_stage))
	if hit.is_empty() or not _promote_hit(relay, hit, _pending_ai_key, _pending_ai_key == current_key):
		paint_request.fail("bad_image")
		_pending_ai_key = ""
		_refresh_overlay_copy(false)
		_refresh_paint_button_state()
		return false
	paint_request.finish()
	_pending_ai_key = ""
	return true


## Load the cache entry's blob (JPG or PNG by its own extension), keep the Codex PNG copy, and show it.
func _promote_hit(relay: AiRelay, hit: Dictionary, key: String, show: bool) -> bool:
	var blob := relay.cache.blob_path(hit)
	if not FileAccess.file_exists(blob):
		return false
	var tex := _ingest_ai_blob(blob, cache_dir.path_join(key + ".png"), key)
	if tex == null:
		return false
	if show:
		image_rect.texture = tex
		current_source = "ai_codex"
		_refresh_overlay_copy(false)
		_refresh_paint_button_state()
	_refresh_codex_count()
	return true


func load_manifest() -> Dictionary:
	if not _manifest_cache.is_empty():
		return _manifest_cache
	var path := manifest_path()
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_manifest_cache = parsed as Dictionary
			if not (_manifest_cache.get("entries") is Dictionary):
				_manifest_cache["entries"] = {}
			return _manifest_cache
	_manifest_cache = {"version": 1, "entries": {}}
	return _manifest_cache


func _save_manifest() -> void:
	_ensure_cache_dir()
	var f := FileAccess.open(manifest_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_manifest_cache, "\t"))
		f.close()


func _record_manifest_entry(key: String, source_kind: String, filename: String) -> void:
	var m := load_manifest()
	var entries: Dictionary = m.get("entries", {})
	var prev: Variant = entries.get(key)
	if prev is Dictionary and str((prev as Dictionary).get("source", "")) == "ai" and source_kind != "ai":
		return
	entries[key] = {
		"star_slug": star_slug,
		"star_name": star_name,
		"regime": orbital_regime,
		"stage": scene_stage,
		"source": source_kind,
		"file": filename,
		"prompt": current_prompt,
		"updated_unix": int(Time.get_unix_time_from_system()),
	}
	m["entries"] = entries
	_manifest_cache = m
	_save_manifest()


func _ensure_cache_dir() -> void:
	DirAccess.make_dir_recursive_absolute(cache_dir)


func _save_png(img: Image, path: String) -> void:
	_ensure_cache_dir()
	img.save_png(path)


func _tex_mem_key(kind: String, key: String) -> String:
	return "%s|%s|%s" % [cache_dir, kind, key]


func _load_cached_texture(path: String, kind: String) -> Texture2D:
	var mk := _tex_mem_key(kind, current_key)
	if _mem_textures.has(mk):
		return _mem_textures[mk] as Texture2D
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	_mem_textures[mk] = tex
	return tex


func _ingest_ai_blob(blob_path: String, dest_png: String, key: String) -> Texture2D:
	var img := Image.load_from_file(blob_path)
	if img == null or img.is_empty():
		return null
	_save_png(img, dest_png)
	var tex := ImageTexture.create_from_image(img)
	_mem_textures[_tex_mem_key("ai", key)] = tex
	_record_manifest_entry(key, "ai", key + ".png")
	return tex


func _resolve_relay() -> AiRelay:
	if _relay != null:
		return _relay
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	var queue: Array[Node] = [tree.root]
	var visited := 0
	while not queue.is_empty() and visited < 128:
		var n: Node = queue.pop_front()
		visited += 1
		var jsim: Variant = n.get("journey_sim")
		if jsim is Object:
			var r: Variant = (jsim as Object).get("ai_relay")
			if r is AiRelay:
				_relay = r as AiRelay
				return _relay
		var direct: Variant = n.get("ai_relay")
		if direct is AiRelay:
			_relay = direct as AiRelay
			return _relay
		for ch in n.get_children():
			queue.append(ch)
	return null


func _can_live_paint(relay: AiRelay) -> bool:
	return relay != null and relay.enabled and relay.mode not in ["off", "replay"] and relay.route_for("plate") != ""


func _refresh_paint_button_state() -> void:
	var relay := _resolve_relay()
	if _current_ended() and current_source != "ai_codex":
		paint_button.disabled = false
		paint_button.text = "✦ Retry AI paint"
		paint_button.tooltip_text = "Retry AI paint (reason: %s). The procedural orbital vista stays until a painting arrives." % \
			paint_request.ended_reason(PlatePaintRequest.orbital_id(star_slug, orbital_regime), _variant_of(scene_stage))
	elif _can_live_paint(relay):
		paint_button.disabled = false
		if current_source == "ai_codex":
			paint_button.text = "✦ AI Scene Cached"
			paint_button.tooltip_text = "AI illustration cached in your permanent Orbital Codex. Click to paint a fresh orbital pass."
		elif not _pending_ai_key.is_empty() and _pending_ai_key == current_key:
			paint_button.text = "✦ Painting Scene..."
			paint_button.tooltip_text = "Live AI painting requested via ship relay; scene will cache permanently to your Orbital Codex."
		else:
			paint_button.text = "✦ Paint AI Scene"
			paint_button.tooltip_text = "Paint a live AI illustration of %s (%s) and cache it permanently in your Orbital Codex." % [star_name, _stage_label(scene_stage)]
	else:
		paint_button.disabled = true
		paint_button.text = "✦ Paint AI Scene"
		paint_button.tooltip_text = AI_OFF_TOOLTIP


func _refresh_codex_count() -> void:
	var entries: Dictionary = load_manifest().get("entries", {})
	var total := entries.size()
	var ai_count := 0
	for k in entries:
		var row: Variant = entries[k]
		if row is Dictionary and str((row as Dictionary).get("source", "")) == "ai":
			ai_count += 1
	if ai_count > 0:
		codex_count_label.text = "Codex: %d scenes (%d AI cached)" % [total, ai_count]
	elif total == 1:
		codex_count_label.text = "Codex: 1 orbital scene cached"
	else:
		codex_count_label.text = "Codex: %d orbital scenes cached" % total
	codex_count_label.tooltip_text = "Persistent Orbital Codex library stored in %s (%d total scenes, %d AI-painted)." % [cache_dir, total, ai_count]


func _refresh_overlay_copy(painting_live: bool) -> void:
	var stage_lbl := _stage_label(scene_stage)
	stage_badge.text = stage_lbl
	stage_badge.tooltip_text = "Current orbital contact stage: %s." % stage_lbl

	if current_source == "ai_codex":
		cache_badge.text = "✦ AI Codex · Cached"
		cache_badge.tooltip_text = "Permanent AI-painted illustration loaded from your Orbital Codex."
	elif painting_live:
		cache_badge.text = "✦ Painting AI Scene..."
		cache_badge.tooltip_text = "Showing cached orbital vista while live AI painting completes."
	else:
		cache_badge.text = "✦ Orbital Codex · Cached"
		cache_badge.tooltip_text = "Cached high-detail orbital vista. " + AI_OFF_TOOLTIP

	var cap := _stage_caption(star_name, orbital_regime, scene_stage)
	caption_label.text = cap
	var full_tip := "%s · %s\nStage: %s\n%s" % [star_name, orbital_regime.capitalize(), stage_lbl, current_prompt]
	caption_label.tooltip_text = full_tip
	viewport_frame.tooltip_text = full_tip


static func _stage_label(stage: String) -> String:
	match stage:
		"biosphere_scan": return "Biosphere Scan"
		"lincos_decoded": return "Lincos Decoded"
		"silent_witness": return "Silent Witness"
		"sky_primer": return "Sky Primer Lit"
		"first_exchange": return "First Exchange"
		_: return "Arrival Orbit"


static func _stage_caption(world_name: String, regime: String, stage: String) -> String:
	var short_name := world_name.substr(0, 22)
	match stage:
		"biosphere_scan":
			return "%s · O2/H2O spectroscopy sweep" % short_name
		"lincos_decoded":
			return "%s · Lincos prime carrier locked" % short_name
		"silent_witness":
			return "%s · Unperturbed night-side watch" % short_name
		"sky_primer":
			return "%s · Prime constellation lit overhead" % short_name
		"first_exchange":
			return "%s · Light-only dialogue in flight" % short_name
		_:
			match regime:
				"biosphere": return "%s · Living cloud-deck & ocean limb" % short_name
				"pretech": return "%s · Twilight hearthfires below" % short_name
				"remnant": return "%s · Broken ring & weathered crust" % short_name
				_: return "%s · Orbital relay & night lattices" % short_name


func _build_scene_prompt() -> String:
	var regime_desc := ""
	match orbital_regime:
		"biosphere":
			regime_desc = "living ocean world with swirling cyclone clouds, emerald-blue limb haze, and organic atmospheric shimmer"
		"pretech":
			regime_desc = "twilight habitable world with unlit skies and tiny warm amber hearthfire settlements along river valleys on the night hemisphere"
		"remnant":
			regime_desc = "ancient weathered world encircled by a fractured orbital ring and shadowed megastructure ruins along the terminator"
		_:
			regime_desc = "inhabited world with glowing amber night-side city hex-lattices and a slender active orbital relay ring"
	var stage_desc := ""
	match scene_stage:
		"biosphere_scan":
			stage_desc = "hyperspectral emerald-teal scanning fans sweeping softly from high orbit over cloud decks"
		"lincos_decoded":
			stage_desc = "luminous cyan-gold mathematical prime-pulse harmonics bridging an orbital beacon and the ship bow"
		"silent_witness":
			stage_desc = "quiet dark-sky observation from high orbit with zero optical beams disturbing the pristine night sky"
		"sky_primer":
			stage_desc = "radiant geometric prime-number constellation arcs projected cleanly across the upper night sky above the clouds"
		"first_exchange":
			stage_desc = "counter-propagating golden outbound and teal inbound modulated light beams exchanging first contact across orbit"
		_:
			stage_desc = "first orbital arrival vantage looking past the starlit bow across the planetary horizon and host star corona"
	return "Illustrated astronomical orbital vista of %s: %s; %s." % [star_name, regime_desc, stage_desc]


# ==============================================================================
# Layer 3: Deterministic High-Detail 320x180 Procedural Orbital Illustration
# ==============================================================================

static func _star_palette(slug: String, world_name: String) -> Dictionary:
	var low := (slug + " " + world_name).to_lower()
	if low.contains("proxima") or low.contains("trappist") or low.contains("barnard") or low.contains("wolf") or low.contains("ross") or low.contains("gliese") or low.contains("gj "):
		return {"core": Color("#FFE0B8"), "corona": Color("#FF6A2B"), "limb_tint": Color("#D96236"), "space_tint": Color("#190D16")}
	if low.contains("sirius") or low.contains("vega") or low.contains("altair") or low.contains("fomalhaut") or low.contains("deneb"):
		return {"core": Color("#F0F8FF"), "corona": Color("#6BB4FF"), "limb_tint": Color("#7EC8FF"), "space_tint": Color("#0B1326")}
	if low.contains("cygni") or low.contains("eridani") or low.contains("epsilon"):
		return {"core": Color("#FFE9BE"), "corona": Color("#E08B3C"), "limb_tint": Color("#DBA35A"), "space_tint": Color("#141022")}
	return {"core": Color("#FFF5D6"), "corona": Color("#E3B26B"), "limb_tint": Color("#8FD3D6"), "space_tint": Color("#0D1224")}


static func _blend_pixel(img: Image, x: int, y: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= CANVAS_W or y < 0 or y >= CANVAS_H or alpha <= 0.0:
		return
	var a := clampf(alpha, 0.0, 1.0)
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(col, a))


static func _add_pixel(img: Image, x: int, y: int, col: Color, strength: float) -> void:
	if x < 0 or x >= CANVAS_W or y < 0 or y >= CANVAS_H or strength <= 0.0:
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, Color(
		minf(1.0, dst.r + col.r * strength),
		minf(1.0, dst.g + col.g * strength),
		minf(1.0, dst.b + col.b * strength)
	))


static func _draw_line_add(img: Image, p0: Vector2, p1: Vector2, col: Color, strength: float, radius := 0) -> void:
	var d := p1 - p0
	var steps := maxi(int(ceilf(maxf(absf(d.x), absf(d.y)))), 1)
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var px := int(roundf(p0.x + d.x * t))
		var py := int(roundf(p0.y + d.y * t))
		_add_pixel(img, px, py, col, strength)
		if radius > 0:
			for oy in range(-radius, radius + 1):
				for ox in range(-radius, radius + 1):
					if ox == 0 and oy == 0:
						continue
					var dist2 := ox * ox + oy * oy
					if dist2 <= radius * radius:
						_add_pixel(img, px + ox, py + oy, col, strength * 0.45 / float(dist2))


static func _render_procedural_image(slug: String, world_name: String, regime: String, stage: String) -> Image:
	var img := Image.create(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["orbital_plate_v1", slug, regime])

	var pal := _star_palette(slug, world_name)
	var star_core: Color = pal.core
	var star_corona: Color = pal.corona
	var space_top := Color("#070912")
	var space_low: Color = pal.space_tint

	# Host star position on upper-left or upper-right sky.
	var sun_left := (hash(slug) & 1) == 0
	var sun_pos := Vector2(62.0 if sun_left else 258.0, 44.0)
	var light_dir := Vector2(-0.78 if sun_left else 0.78, -0.62).normalized()

	# Planetary horizon circle rising across lower half.
	var pcx := 172.0 if sun_left else 148.0
	var pcy := 274.0
	var prad := 182.0
	var prad2 := prad * prad
	var atmo_outer := prad + 16.0
	var atmo_outer2 := atmo_outer * atmo_outer

	# Regime palette.
	var day_ocean := Color("#1E5A78")
	var day_land := Color("#4B7C5C")
	var night_base := Color("#0D1120")
	var atmo_col := Color("#62C6DA")
	match regime:
		"biosphere":
			day_ocean = Color("#1A6A7C")
			day_land = Color("#3F8F64")
			night_base = Color("#0B1622")
			atmo_col = Color("#63E0C6")
		"pretech":
			day_ocean = Color("#24527A")
			day_land = Color("#6C7D4E")
			night_base = Color("#121226")
			atmo_col = Color("#D69E6B")
		"remnant":
			day_ocean = Color("#4A4452")
			day_land = Color("#8C6A54")
			night_base = Color("#15111B")
			atmo_col = Color("#C98963")
		_:
			day_ocean = Color("#1D4873")
			day_land = Color("#4E667A")
			night_base = Color("#0B0F1E")
			atmo_col = Color("#6CB8E6")

	var phase_a := rng.randf_range(0.0, TAU)
	var phase_b := rng.randf_range(0.0, TAU)

	# 1. Background space gradient + host star corona + curved planet & atmospheric limb.
	for y in CANVAS_H:
		var yf := float(y)
		var bg_row := space_top.lerp(space_low, yf / float(CANVAS_H))
		var dy_p := yf - pcy
		var dy_p2 := dy_p * dy_p
		var dy_s := yf - sun_pos.y
		var dy_s2 := dy_s * dy_s
		for x in CANVAS_W:
			var xf := float(x)
			var dx_p := xf - pcx
			var dist_p2 := dx_p * dx_p + dy_p2
			var col := bg_row

			# Host star radial glow in sky behind/above horizon.
			var dx_s := xf - sun_pos.x
			var dist_s2 := dx_s * dx_s + dy_s2
			if dist_s2 < 5200.0:
				var ds := sqrt(dist_s2)
				if ds < 9.5:
					col = star_core
				elif ds < 22.0:
					col = col.lerp(star_core, clampf(1.0 - (ds - 9.5) / 12.5, 0.0, 1.0))
				var glow := clampf(1.0 - ds / 72.0, 0.0, 1.0)
				col = Color(
					minf(1.0, col.r + star_corona.r * glow * glow * 0.72),
					minf(1.0, col.g + star_corona.g * glow * glow * 0.72),
					minf(1.0, col.b + star_corona.b * glow * glow * 0.72)
				)

			if dist_p2 <= prad2:
				# Inside planet disc.
				var dist_p := sqrt(dist_p2)
				var nx := dx_p / maxf(dist_p, 1.0)
				var ny := dy_p / maxf(dist_p, 1.0)
				var ndotl := nx * light_dir.x + ny * light_dir.y
				var illum := clampf((ndotl + 0.14) * 1.45, 0.0, 1.0)
				var limb_t := clampf((dist_p - (prad - 18.0)) / 18.0, 0.0, 1.0)

				# Procedural banded continents + cyclone cloud texture.
				var u := dx_p * 0.042 + phase_a
				var v := (yf - 92.0) * 0.068 + phase_b
				var terrain := sin(u * 1.7 + sin(v * 1.3)) * 0.5 + cos(u * 3.1 - v * 2.2) * 0.32
				var cloud := sin(u * 2.6 + v * 3.8 + phase_b) * 0.5 + cos(u * 5.2 - v * 1.9) * 0.35
				var surf := day_ocean.lerp(day_land, smoothstep(-0.15, 0.35, terrain))

				# Ocean specular glint on sunlit biosphere/tech seas.
				if terrain < -0.1 and illum > 0.45 and regime != "remnant":
					var spec := pow(clampf(ndotl, 0.0, 1.0), 4.0) * 0.35
					surf = surf.lerp(star_core, spec)

				# Cloud cyclone wisps.
				if cloud > 0.28:
					var c_alpha := clampf((cloud - 0.28) * 1.35, 0.0, 0.78)
					var c_tint := Color("#F5ECE0") if regime != "remnant" else Color("#C9B09E")
					surf = surf.lerp(c_tint, c_alpha)

				# Terminator golden-coral scattering band.
				var term_band := clampf(1.0 - absf(ndotl + 0.03) * 5.2, 0.0, 1.0)
				col = night_base.lerp(surf, illum)
				col = col.lerp(star_corona.lerp(atmo_col, 0.45), term_band * 0.36)
				# Limb Rayleigh glow along upper horizon.
				col = col.lerp(atmo_col.lerp(star_core, 0.25), limb_t * limb_t * (0.35 + 0.55 * illum))
			elif dist_p2 <= atmo_outer2:
				# Outer atmospheric halo above horizon.
				var dist_p := sqrt(dist_p2)
				var h_t := clampf(1.0 - (dist_p - prad) / (atmo_outer - prad), 0.0, 1.0)
				var nx := dx_p / maxf(dist_p, 1.0)
				var ny := dy_p / maxf(dist_p, 1.0)
				var illum := clampf((nx * light_dir.x + ny * light_dir.y + 0.35) * 1.15, 0.18, 1.0)
				col = col.lerp(atmo_col, h_t * h_t * 0.78 * illum)

			img.set_pixel(x, y, col)

	# 2. Crisp multi-tier background starfield above the planet limb.
	for i in 130:
		var sx := rng.randi_range(2, CANVAS_W - 3)
		var sy := rng.randi_range(2, CANVAS_H - 12)
		var dxp := float(sx) - pcx
		var dyp := float(sy) - pcy
		if dxp * dxp + dyp * dyp <= (prad + 4.0) * (prad + 4.0):
			continue
		var bright := rng.randf_range(0.35, 1.0)
		var scol := Color("#F4EBD6").lerp(Color("#A8D4FF"), rng.randf_range(0.0, 0.45)) * bright
		_add_pixel(img, sx, sy, scol, 0.85)
		if bright > 0.82:
			_add_pixel(img, sx + 1, sy, scol, 0.35)
			_add_pixel(img, sx - 1, sy, scol, 0.35)
			_add_pixel(img, sx, sy + 1, scol, 0.35)
			_add_pixel(img, sx, sy - 1, scol, 0.35)

	# Diffraction spikes on host star.
	for k in range(-24, 25):
		var fade := clampf(1.0 - absf(float(k)) / 24.0, 0.0, 1.0)
		_add_pixel(img, int(sun_pos.x) + k, int(sun_pos.y), star_core, fade * fade * 0.65)
		_add_pixel(img, int(sun_pos.x), int(sun_pos.y) + k, star_core, fade * fade * 0.50)

	# 3. Regime-specific planetary night-side lights / orbital rings / megastructures.
	if regime == "technological":
		# Sweeping orbital relay ring + glowing amber night-side city hex-lattices.
		for x in range(18, CANVAS_W - 18):
			var t := (float(x) - 160.0) / 145.0
			var ry := 102.0 + t * t * 28.0 + (t * -10.0 if sun_left else t * 10.0)
			_add_pixel(img, x, int(ry), Color("#8FD3D6"), 0.55)
			_add_pixel(img, x, int(ry) + 1, Color("#E3B26B"), 0.30)
		for c_idx in 22:
			var cx := rng.randi_range(24, CANVAS_W - 24)
			var cy := rng.randi_range(106, CANVAS_H - 12)
			var dxp := float(cx) - pcx
			var dyp := float(cy) - pcy
			if dxp * dxp + dyp * dyp >= (prad - 8.0) * (prad - 8.0):
				continue
			var nd := (dxp * light_dir.x + dyp * light_dir.y) / prad
			if nd > 0.10:
				continue
			_add_pixel(img, cx, cy, Color("#FFC970"), 0.95)
			for spoke: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(2, 2), Vector2i(-2, -2), Vector2i(2, -2)]:
				_add_pixel(img, cx + spoke.x, cy + spoke.y, Color("#E39B46"), 0.60)
				_add_pixel(img, cx + spoke.x / 2, cy + spoke.y / 2, Color("#F5BA62"), 0.40)
	elif regime == "pretech":
		# Warm hearthfire ember clusters along night-side valleys.
		for h_idx in 16:
			var hx := rng.randi_range(28, CANVAS_W - 28)
			var hy := rng.randi_range(112, CANVAS_H - 14)
			var dxp := float(hx) - pcx
			var dyp := float(hy) - pcy
			if dxp * dxp + dyp * dyp >= (prad - 10.0) * (prad - 10.0):
				continue
			var nd := (dxp * light_dir.x + dyp * light_dir.y) / prad
			if nd > 0.08:
				continue
			_add_pixel(img, hx, hy, Color("#FFB057"), 0.92)
			_add_pixel(img, hx + 1, hy, Color("#D97436"), 0.50)
			_add_pixel(img, hx, hy + 1, Color("#D97436"), 0.45)
	elif regime == "remnant":
		# Fractured orbital ring with missing gap segments + dark monolithic horizon spires.
		for x in range(14, CANVAS_W - 14):
			if (x / 18) % 3 == 1:
				continue
			var t := (float(x) - 160.0) / 145.0
			var ry := 96.0 + t * t * 32.0
			_add_pixel(img, x, int(ry), Color("#D69E78"), 0.55)
			_add_pixel(img, x, int(ry) + 2, Color("#7A5E56"), 0.40)
		for m_idx in 6:
			var mx := 95 + m_idx * 24
			for mh in range(10):
				_blend_pixel(img, mx, 108 - mh, Color("#1A1320"), 0.85)
				_blend_pixel(img, mx + 1, 108 - mh, Color("#3B2B3C"), 0.65)
	else:
		# Biosphere: subtle emerald-teal auroral ribbons above the upper limb.
		for x in range(85, 240):
			var wave := int(86.0 + 4.0 * sin(float(x) * 0.08))
			_add_pixel(img, x, wave, Color("#56E3B8"), 0.32)
			_add_pixel(img, x, wave + 1, Color("#4AC2D6"), 0.24)

	# 4. Stage-specific visual transformation (visibly changes on every orbital action!).
	match stage:
		"biosphere_scan":
			# Hyperspectral emerald-teal scanning fan from orbit + absorption band strip.
			var origin := Vector2(160.0, 22.0)
			for i in range(-4, 5):
				var target := Vector2(160.0 + float(i) * 24.0, 128.0 + absf(float(i)) * 4.0)
				_draw_line_add(img, origin, target, Color("#5CE6C4"), 0.38, 1)
			for x in range(44, CANVAS_W - 44):
				var wave := int(156.0 - 9.0 * absf(sin(float(x) * 0.11)) - 5.0 * absf(cos(float(x) * 0.045)))
				for y in range(wave, 166):
					_add_pixel(img, x, y, Color("#62E8C0"), 0.42)
		"lincos_decoded":
			# Luminous cyan-gold Lincos mathematical prime-pulse waveform & geometric lattice.
			var primes: Array[int] = [2, 3, 5, 7, 11, 13, 17]
			var bx := 48
			for p: int in primes:
				for k in p:
					var px := bx + k * 3
					for py in range(44, 62):
						_add_pixel(img, px, py, Color("#8FD3D6"), 0.65)
				bx += p * 3 + 10
			var prev := Vector2(24.0, 74.0)
			for x in range(28, CANVAS_W - 24, 4):
				var wy := 74.0 + sin(float(x) * 0.14) * 12.0 * cos(float(x) * 0.03)
				var pt := Vector2(float(x), wy)
				_draw_line_add(img, prev, pt, Color("#F2C97D"), 0.72, 1)
				prev = pt
		"silent_witness":
			# Serene hushed silver-indigo observation arc — zero beam touching the world.
			for x in range(36, CANVAS_W - 36):
				var t := (float(x) - 160.0) / 124.0
				var ay := int(58.0 + t * t * 18.0)
				if (x / 4) % 2 == 0:
					_add_pixel(img, x, ay, Color("#C6D4F0"), 0.55)
			for corner: Vector2i in [Vector2i(14, 14), Vector2i(CANVAS_W - 14, 14)]:
				for s in range(-6, 7):
					_add_pixel(img, corner.x + s, corner.y, Color("#9EB4DC"), 0.45)
					_add_pixel(img, corner.x, corner.y + s, Color("#9EB4DC"), 0.45)
		"sky_primer":
			# Radiant mathematical sky-primer constellation arcs illuminated across upper night sky.
			var nodes := [
				Vector2(76.0, 56.0), Vector2(118.0, 36.0), Vector2(160.0, 52.0),
				Vector2(204.0, 34.0), Vector2(246.0, 58.0), Vector2(160.0, 26.0),
			]
			for idx in range(nodes.size() - 1):
				_draw_line_add(img, nodes[idx], nodes[idx + 1], Color("#F7D486"), 0.85, 1)
			_draw_line_add(img, nodes[1], nodes[5], Color("#8FD3D6"), 0.78, 1)
			_draw_line_add(img, nodes[5], nodes[3], Color("#8FD3D6"), 0.78, 1)
			for n_pt: Vector2 in nodes:
				for oy in range(-3, 4):
					for ox in range(-3, 4):
						if ox * ox + oy * oy <= 9:
							_add_pixel(img, int(n_pt.x) + ox, int(n_pt.y) + oy, Color("#FFF3CC"), 0.85)
		"first_exchange":
			# Dual counter-propagating light-only beams (gold outbound + teal inbound) & phase rings.
			var ship_pt := Vector2(34.0, 42.0)
			var relay_pt := Vector2(268.0, 108.0)
			_draw_line_add(img, ship_pt, relay_pt, Color("#F5C469"), 0.88, 2)
			_draw_line_add(img, ship_pt + Vector2(0, 7), relay_pt + Vector2(0, -6), Color("#6EE6E0"), 0.82, 1)
			for r: int in [8, 16, 24]:
				for deg in range(0, 360, 8):
					var rad := deg_to_rad(float(deg))
					var rx := int(relay_pt.x + cos(rad) * float(r))
					var ry := int(relay_pt.y + sin(rad) * float(r) * 0.65)
					_add_pixel(img, rx, ry, Color("#8FD3D6"), 0.58)
		_:
			# Arrival orbit: subtle corner framing ticks.
			for k in range(10):
				_add_pixel(img, 10 + k, 10, Color("#EFE3C8"), 0.35)
				_add_pixel(img, 10, 10 + k, Color("#EFE3C8"), 0.35)
				_add_pixel(img, CANVAS_W - 11 - k, 10, Color("#EFE3C8"), 0.35)
				_add_pixel(img, CANVAS_W - 11, 10 + k, Color("#EFE3C8"), 0.35)

	return img
