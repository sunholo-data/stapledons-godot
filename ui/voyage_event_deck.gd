class_name VoyageEventDeck
extends Control
## Wave 9 Slice 5 (W9-5) + Wave 13 Slice 3 (W13-3): Crusader Kings / Civ-Style General Events,
## Discovery Announcements, Attention-Drawing Alert Beacon, Live Streaming Typewriter Text,
## Living Crew-Reaction Card & Whisper-Compact Collapsible Dispatch Pill.
##
## Styled 100% via StapledonTheme type variations (zero StyleBoxFlat.new(), zero color overrides).
## Three non-intrusive visual surfaces leaving the 3D Bridge / Commons viewport open around them:
##   1. Incoming Event Alert Beacon (HUDCard centered top-center, ~420 px wide) pulsing softly
##      with "Read Live" and "Later" actions so quiet dispatches never ambush active flight.
##   2. Whisper-Compact Console Dispatch Pill (HUDPanel lower-left, collapsed by default to a
##      single-line pill with [▴] expand toggle, expanding to recent clickable dispatches).
##   3. Event & Discovery Card (HUDCard centered upper-middle, ~560 px wide) with live
##      typewriter streaming across EventSummary and ReactionLine_0..N, living crew portraits,
##      and 2..3 D-21 informed choice buttons with visible stakesTag subtitles.

signal choice_selected(event_id: String, choice_id: String, follow_up_action: String)
signal pause_requested(want_pause: bool)
signal event_opened(event_id: String)
signal library_updated(library_count: int)

const SHIPPED_LIBRARY_PATH := "res://data/ai/event_library.json"
const DEFAULT_USER_LIBRARY_DIR := "user://event_library"
const CUSTOM_LIBRARY_FILENAME := "custom_events.json"
const LIBRARY_SCHEMA := "voyage_event_library/1"
const MAX_DELTA := 0.15
const MAX_TICKER_ROWS := 2
const MAX_EVENT_LOG := 32
const CARD_WIDTH := 440.0
const TICKER_WIDTH := 368.0
const TICKER_COLLAPSED_WIDTH := 228.0
const ALERT_WIDTH := 360.0
const STREAM_CHARS_PER_SEC := 68.0
const STREAM_ROW_DIM_ALPHA := 0.35

## Canonical featured voices matching sim/town_governance.ail (all 8 ship citizens).
const CANONICAL_VOICES := [
	{"id": "voice_marta_okonkwo", "name": "Marta Okonkwo", "guild": "gardeners", "guild_label": "Gardeners", "generation": "founders", "portrait_role": "medic", "alive": true},
	{"id": "voice_tomas_lindholm", "name": "Tomas Lindholm", "guild": "engineers", "guild_label": "Engineers", "generation": "founders", "portrait_role": "engineer", "alive": true},
	{"id": "voice_saira_qadri", "name": "Saira Qadri", "guild": "linguists", "guild_label": "Linguists", "generation": "founders", "portrait_role": "analyst", "alive": true},
	{"id": "voice_kenji_takahashi", "name": "Kenji Takahashi", "guild": "navigators", "guild_label": "Navigators", "generation": "founders", "portrait_role": "pilot", "alive": true},
	{"id": "voice_ines_carvalho", "name": "Ines Carvalho", "guild": "gardeners", "guild_label": "Gardeners", "generation": "ship_born", "portrait_role": "counselor", "alive": true},
	{"id": "voice_darius_mensah", "name": "Darius Mensah", "guild": "engineers", "guild_label": "Engineers", "generation": "ship_born", "portrait_role": "engineer", "alive": true},
	{"id": "voice_nadia_voronova", "name": "Nadia Voronova", "guild": "linguists", "guild_label": "Linguists", "generation": "ship_native", "portrait_role": "analyst", "alive": true},
	{"id": "voice_arjun_nair", "name": "Arjun Nair", "guild": "navigators", "guild_label": "Navigators", "generation": "ship_native", "portrait_role": "pilot", "alive": true},
]

const VALID_CATEGORIES := ["commons_town", "crew_factions", "cosmic_transit", "spire_archive", "civic", "crew", "cosmic", "spire"]
const VALID_REACTION_GUILDS := [
	"science", "ecology", "navigation", "archive", "civic", "engineering",
	"gardeners", "engineers", "linguists", "navigators",
]
const BEAT_MIN_SPACING := {
	"quiet": 2.2,
	"rising": 1.4,
	"crisis": 0.9,
	"resolution": 1.8,
}

## D-67 / D-68 word firewall (checked case-insensitively on all ingested library events).
const VOICE_FIREWALL_PATTERN := "(?i)(\\b(tutorial|game|games|gameplay|player|simulation|simulated|simulator|simulate|placeholder|multiverse|anthropic|selection|selected|chosen|luck|lucky|loop|loops|looping|reset|resets|resetting|previous\\s+run|previous\\s+voyage|past\\s+runs|re-?run|new\\s+game|start\\s+over|begin\\s+again|pocket\\s+universe|d[eé]j[aà]\\s+vu|orchestrator|director|shader|renderer)\\b)"

var user_library_dir: String = DEFAULT_USER_LIBRARY_DIR
var shipped_library_path: String = SHIPPED_LIBRARY_PATH
var rng_seed: int = 2026

var _library_events: Array[Dictionary] = []
var _library_by_id: Dictionary = {}
var _event_log: Array[Dictionary] = []
var _civic_bridge: SimBridge
var _last_orders: Dictionary = {}
var _page := 0
var station_open := false
var _page_button: Button
var _read_ids: Dictionary = {}
var _fired_milestones: Dictionary = {}
var _cooldowns: Dictionary = {}
var _recent_template_ids: Array[String] = []
var _active_event: Dictionary = {}
var _next_seq: int = 1
var _pacing_ship_year: float = 0.0
var _last_paced_ship_year: float = -10.0
var _rng_step: int = 0
var _pause_claimed: bool = false
var _portrait_cache: Dictionary = {}
var _pending_alert_event: Dictionary = {}
var _contact_receipts := {}
var _spectacle_suppressed: bool = false
var _pulse_t: float = 0.0
var _stream_segments: Array[Dictionary] = []
var _stream_total_chars: int = 0
var _stream_chars_revealed: float = 0.0
var _streaming_active: bool = false
var _ticker_expanded: bool = false

# UI node references
var _alert_panel: PanelContainer = null
var _alert_pulse_dot: Label = null
var _alert_headline_label: Label = null
var _alert_subtitle_label: Label = null
var _alert_open_button: Button = null
var _alert_defer_button: Button = null
var _ticker_panel: PanelContainer = null
var _ticker_title_label: ComposedBinding = null
var _ticker_unread_label: ComposedBinding = null
var _ticker_expand_button: Button = null
var _ticker_library_label: Label = null
var _ticker_rows_box: VBoxContainer = null
var _card_anchor: Control = null
var _card_panel: PanelContainer = null
var _card_chrome_row: HBoxContainer = null
var _card_body: VBoxContainer = null
var _stream_status_label: Label = null
var _stream_skip_button: Button = null
var _card_full_height: float = 0.0
var card_window: MovableHudWindow = null
var ticker_window: MovableHudWindow = null


func _init(p_user_library_dir: String = DEFAULT_USER_LIBRARY_DIR, p_shipped_library_path: String = SHIPPED_LIBRARY_PATH) -> void:
	name = "VoyageEventDeck"
	user_library_dir = p_user_library_dir
	shipped_library_path = p_shipped_library_path
	theme = StapledonTheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_shell()
	reload_event_libraries()


func _unhandled_input(event: InputEvent) -> void:
	if station_open or not visible or (is_inside_tree() and not is_visible_in_tree()):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6 and not is_card_open():
		if not _spectacle_suppressed and not _event_log.is_empty() and not event.is_command_or_control_pressed() and not event.alt_pressed:
			if is_alert_active():
				open_pending_alert()
			else:
				open_dispatch(str(_ordered_dispatches()[0].id))
			get_viewport().set_input_as_handled()
		return
	if not is_card_open():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		dismiss_card()
		get_viewport().set_input_as_handled()
		return
	if not str(_active_event.get("resolved_choice_id", "")).is_empty():
		return
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo or ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed:
		return
	var idx := -1
	match ke.physical_keycode:
		KEY_1:
			idx = 0
		KEY_2:
			idx = 1
		KEY_3:
			idx = 2
	if idx < 0:
		return
	var choices_v: Variant = _active_event.get("choices", [])
	if choices_v is Array and idx < (choices_v as Array).size():
		var ch_v: Variant = (choices_v as Array)[idx]
		if ch_v is Dictionary:
			var cid := str((ch_v as Dictionary).get("id", ""))
			if not cid.is_empty():
				select_choice(cid)
				if get_viewport() != null:
					get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var dt := maxf(0.0, delta)
	if _alert_panel != null and _alert_panel.visible:
		_pulse_t += dt
		_alert_panel.modulate.a = 0.86 + 0.14 * sin(_pulse_t * TAU * 1.35)
		var alert_min_h := _alert_panel.get_combined_minimum_size().y
		if alert_min_h > 1.0 and absf(_alert_panel.size.y - alert_min_h) > 2.0:
			_shrink_wrap_panel(_alert_panel, ALERT_WIDTH)
		var want_y := _compute_alert_y()
		if absf(_alert_panel.position.y - want_y) > 0.5:
			_alert_panel.position.y = want_y
	if is_card_open() and _card_panel != null:
		var want_h := _card_panel.get_combined_minimum_size().y
		if _streaming_active and _card_full_height > 0.0:
			want_h = maxf(want_h, _card_full_height)
		if absf(_card_panel.size.y - want_h) > 2.0:
			var want_w := maxf(CARD_WIDTH, _card_panel.get_combined_minimum_size().x)
			_card_panel.size = Vector2(want_w, want_h)
	if is_card_open() and _streaming_active:
		_stream_chars_revealed += dt * STREAM_CHARS_PER_SEC
		if _stream_chars_revealed >= float(_stream_total_chars):
			_stream_chars_revealed = float(_stream_total_chars)
			_streaming_active = false
		_apply_stream_state()


# ------------------------------------------------------------------ Static Validation & Authoring Helpers

static func is_in_world_clean(text: String) -> bool:
	if text.is_empty():
		return true
	var re := RegEx.create_from_string(VOICE_FIREWALL_PATTERN)
	return re.search(text) == null


static func has_control_chars(text: String) -> bool:
	for i in text.length():
		var code := text.unicode_at(i)
		if code < 32:
			return true
	return false


static func is_valid_id(id_str: String) -> bool:
	if id_str.is_empty() or id_str.length() > 64:
		return false
	var re := RegEx.create_from_string("^[a-z][a-z0-9_-]*$")
	return re.search(id_str) != null


static func is_builtin_discovery_id(id_str: String) -> bool:
	return id_str.begins_with("disc_")


static func canonical_category(raw: String) -> String:
	var low := raw.strip_edges().to_lower()
	match low:
		"civic", "commons_town":
			return "commons_town"
		"crew", "crew_factions":
			return "crew_factions"
		"cosmic", "cosmic_transit":
			return "cosmic_transit"
		"spire", "spire_archive":
			return "spire_archive"
		_:
			return ""


static func map_reaction_guild(raw: String) -> String:
	var low := raw.strip_edges().to_lower()
	match low:
		"ecology", "civic", "gardeners":
			return "gardeners"
		"engineering", "engineers":
			return "engineers"
		"science", "archive", "linguists":
			return "linguists"
		"navigation", "navigators":
			return "navigators"
		_:
			return ""


static func stance_to_emotion(stance: String) -> String:
	var low := stance.strip_edges().to_lower()
	match low:
		"eager", "hopeful", "celebratory", "happy":
			return "happy"
		"cautious", "skeptical", "wary", "curious":
			return "curious"
		"alarmed", "urgent", "fearful":
			return "fearful"
		"angry", "defiant":
			return "angry"
		"somber", "reflective", "sad":
			return "sad"
		"grieving":
			return "grieving"
		_:
			return "neutral"


static func default_eyebrow_for(category: String) -> String:
	match category:
		"commons_town":
			return "COMMONS · DISPATCH"
		"crew_factions":
			return "CREW · DISPATCH"
		"cosmic_transit":
			return "COSMIC · TRANSIT"
		"spire_archive":
			return "SPIRE · ARCHIVE"
		_:
			return "DISCOVERY · LOG"


static func default_badge_for(category: String) -> String:
	match category:
		"commons_town", "crew_factions":
			return "society"
		"cosmic_transit":
			return "cosmic"
		"spire_archive":
			return "spire"
		_:
			return "milestone"


static func deterministic_hash(text: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(text.to_utf8_buffer())
	return ctx.finish().hex_encode()


static func build_author_prompt(category: String, ship_context: String = "") -> String:
	var cat := category.strip_edges()
	if cat.is_empty():
		cat = "commons_town"
	var ctx_note := ship_context.strip_edges()
	if ctx_note.is_empty():
		ctx_note = "mid-crossing aboard the relativistic Commons vessel"
	return (
		"Author one shipboard dispatch JSON object matching schema %s for category '%s'. " % [LIBRARY_SCHEMA, cat]
		+ "Current vessel context: %s. " % ctx_note
		+ "Include keys id, category, origin ('ai'), model, prompt_version ('v1'), eyebrow, title, "
		+ "summary (two concise sentences), ticker_line, badge_kind, is_modal, reactions (two or three distinct guilds "
		+ "from science/ecology/navigation/archive/civic/engineering with stance and line), and choices (two or three "
		+ "objects with id, label, stakes_tag, mood_delta in -0.15..0.15, trust_delta in -0.15..0.15, follow_up). "
		+ "Write strictly in-world with words rather than numerals in prose and never break the fourth wall."
	)


## Strict validator mirroring sim/voyage_events.ail decodeAndValidateLibraryEvent.
## Returns {"ok": bool, "error": String, "event": Dictionary}.
static func validate_library_event_dict(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return {"ok": false, "error": "empty event object", "event": {}}
	var ev_id := str(raw.get("id", "")).strip_edges()
	if not is_valid_id(ev_id):
		return {"ok": false, "error": "missing or invalid event id", "event": {}}
	if is_builtin_discovery_id(ev_id):
		return {"ok": false, "error": "event id collides with canonical discovery id", "event": {}}
	var cat := canonical_category(str(raw.get("category", "")))
	if cat.is_empty():
		return {"ok": false, "error": "invalid category", "event": {}}
	var origin := str(raw.get("origin", "ai")).strip_edges().to_lower()
	if origin != "authored" and origin != "ai":
		return {"ok": false, "error": "origin must be authored or ai", "event": {}}
	var title := str(raw.get("title", "")).strip_edges()
	var summary := str(raw.get("summary", "")).strip_edges()
	var eyebrow := str(raw.get("eyebrow", "")).strip_edges()
	var ticker_line := str(raw.get("ticker_line", "")).strip_edges()
	var badge_kind := str(raw.get("badge_kind", "")).strip_edges()
	var model := str(raw.get("model", "")).strip_edges()
	var prompt_version := str(raw.get("prompt_version", "v1")).strip_edges()
	var sha := str(raw.get("sha256", "")).strip_edges()
	if title.is_empty() or summary.is_empty():
		return {"ok": false, "error": "missing title or summary", "event": {}}
	for field_str: String in [ev_id, title, summary, eyebrow, ticker_line, model, prompt_version]:
		if has_control_chars(field_str):
			return {"ok": false, "error": "event text contains control characters", "event": {}}
	for prose: String in [title, summary, eyebrow, ticker_line]:
		if not is_in_world_clean(prose):
			return {"ok": false, "error": "failed D-67/D-68 in-world voice check", "event": {}}
		if origin == "ai" and not SpireResonanceCue.is_in_world_clean(prose):
			return {"ok": false, "error": "AI event prose violated strict D-21/D-67 firewall", "event": {}}

	var raw_reactions: Variant = raw.get("reactions", null)
	if not (raw_reactions is Array) or (raw_reactions as Array).size() < 2:
		return {"ok": false, "error": "event requires at least 2 crew reactions", "event": {}}
	var clean_reactions: Array[Dictionary] = []
	var seen_guild_tags: Dictionary = {}
	for r_var in (raw_reactions as Array):
		if not (r_var is Dictionary):
			return {"ok": false, "error": "reaction entry must be an object", "event": {}}
		var r: Dictionary = r_var
		var raw_guild := str(r.get("guild", "")).strip_edges().to_lower()
		var mapped_guild := map_reaction_guild(raw_guild)
		var stance := str(r.get("stance", r.get("emotion", "neutral"))).strip_edges()
		var line := str(r.get("line", "")).strip_edges()
		if raw_guild.is_empty() or mapped_guild.is_empty() or not (raw_guild in VALID_REACTION_GUILDS):
			return {"ok": false, "error": "reaction has missing or invalid guild", "event": {}}
		if line.is_empty():
			return {"ok": false, "error": "reaction has empty line", "event": {}}
		if has_control_chars(raw_guild) or has_control_chars(stance) or has_control_chars(line):
			return {"ok": false, "error": "reaction contains control characters", "event": {}}
		if not is_in_world_clean(line) or not is_in_world_clean(stance):
			return {"ok": false, "error": "reaction failed D-67/D-68 voice check", "event": {}}
		if origin == "ai" and not SpireResonanceCue.is_in_world_clean(line):
			return {"ok": false, "error": "AI reaction violated strict D-21/D-67 firewall", "event": {}}
		seen_guild_tags[raw_guild] = true
		clean_reactions.append({
			"guild": raw_guild,
			"mapped_guild": mapped_guild,
			"stance": stance,
			"emotion": stance_to_emotion(stance),
			"line": line,
		})
	if seen_guild_tags.size() < 2:
		return {"ok": false, "error": "event requires reactions from at least 2 distinct guilds", "event": {}}

	var raw_choices: Variant = raw.get("choices", null)
	if not (raw_choices is Array):
		return {"ok": false, "error": "event requires choices array", "event": {}}
	var c_arr: Array = raw_choices
	if c_arr.size() < 2 or c_arr.size() > 3:
		return {"ok": false, "error": "event requires 2..3 choices", "event": {}}
	var clean_choices: Array[Dictionary] = []
	var seen_choice_ids: Dictionary = {}
	for c_var in c_arr:
		if not (c_var is Dictionary):
			return {"ok": false, "error": "choice entry must be an object", "event": {}}
		var c: Dictionary = c_var
		var cid := str(c.get("id", "")).strip_edges()
		var label := str(c.get("label", "")).strip_edges()
		var stakes := str(c.get("stakes_tag", "")).strip_edges()
		var follow_up := str(c.get("follow_up", c.get("follow_up_action", ""))).strip_edges()
		var resource_note := str(c.get("resource_note", stakes)).strip_edges()
		if not is_valid_id(cid):
			return {"ok": false, "error": "choice has missing or invalid id", "event": {}}
		if seen_choice_ids.has(cid):
			return {"ok": false, "error": "duplicate choice id", "event": {}}
		if label.is_empty():
			return {"ok": false, "error": "choice has empty label", "event": {}}
		if stakes.is_empty():
			return {"ok": false, "error": "choice missing required D-21 stakes_tag", "event": {}}
		if has_control_chars(cid) or has_control_chars(label) or has_control_chars(stakes) or has_control_chars(follow_up):
			return {"ok": false, "error": "choice contains control characters", "event": {}}
		if not is_in_world_clean(label) or not is_in_world_clean(stakes):
			return {"ok": false, "error": "choice failed D-67/D-68 voice check", "event": {}}
		if not (c.get("mood_delta") is float or c.get("mood_delta") is int) or not (c.get("trust_delta") is float or c.get("trust_delta") is int):
			return {"ok": false, "error": "choice missing numeric mood_delta or trust_delta", "event": {}}
		var md := float(c.get("mood_delta", 0.0))
		var td := float(c.get("trust_delta", 0.0))
		if md < -MAX_DELTA - 0.00001 or md > MAX_DELTA + 0.00001:
			return {"ok": false, "error": "choice mood_delta out of bounds [-0.15, +0.15]", "event": {}}
		if td < -MAX_DELTA - 0.00001 or td > MAX_DELTA + 0.00001:
			return {"ok": false, "error": "choice trust_delta out of bounds [-0.15, +0.15]", "event": {}}
		seen_choice_ids[cid] = true
		clean_choices.append({
			"id": cid,
			"label": label,
			"stakes_tag": stakes,
			"mood_delta": md,
			"trust_delta": td,
			"resource_note": resource_note,
			"follow_up": follow_up,
			"follow_up_action": follow_up,
		})

	if eyebrow.is_empty():
		eyebrow = default_eyebrow_for(cat)
	if ticker_line.is_empty():
		ticker_line = "❖ " + title
	if badge_kind.is_empty():
		badge_kind = default_badge_for(cat)
	if sha.is_empty():
		sha = deterministic_hash("%s|%s|%s" % [ev_id, title, summary])

	return {
		"ok": true,
		"error": "",
		"event": {
			"id": ev_id,
			"template_id": ev_id,
			"category": cat,
			"origin": origin,
			"model": model,
			"prompt_version": prompt_version,
			"sha256": sha,
			"eyebrow": eyebrow,
			"title": title,
			"summary": summary,
			"ticker_line": ticker_line,
			"badge_kind": badge_kind,
			"is_modal": bool(raw.get("is_modal", false)),
			"reactions": clean_reactions,
			"choices": clean_choices,
		},
	}


# ------------------------------------------------------------------ Library Loading, Ingestion & Persistence

func reload_event_libraries() -> int:
	_library_events.clear()
	_library_by_id.clear()
	_load_library_file(shipped_library_path)
	_load_user_library_dir()
	_refresh_ticker()
	library_updated.emit(_library_events.size())
	return _library_events.size()


func _load_library_file(path: String) -> int:
	if path.is_empty() or not FileAccess.file_exists(path):
		return 0
	var raw_text := FileAccess.get_file_as_string(path)
	if raw_text.strip_edges().is_empty():
		return 0
	var parsed: Variant = JSON.parse_string(raw_text)
	var list: Array = []
	if parsed is Dictionary:
		var d: Dictionary = parsed
		if d.has("events") and d["events"] is Array:
			list = d["events"]
		elif d.has("id"):
			list = [d]
	elif parsed is Array:
		list = parsed
	var added := 0
	for item in list:
		if not (item is Dictionary):
			continue
		var res := validate_library_event_dict(item as Dictionary)
		if bool(res["ok"]):
			var ev: Dictionary = res["event"]
			var ev_id: String = str(ev["id"])
			if not _library_by_id.has(ev_id):
				_library_by_id[ev_id] = ev
				_library_events.append(ev)
				added += 1
	return added


func _load_user_library_dir() -> int:
	if user_library_dir.is_empty():
		return 0
	var dir := DirAccess.open(user_library_dir)
	if dir == null:
		return 0
	var files: PackedStringArray = dir.get_files()
	files.sort()
	var total := 0
	for fn: String in files:
		if fn.ends_with(".json"):
			total += _load_library_file(user_library_dir.path_join(fn))
	return total


## Validates, merges, and optionally persists an AI-authored event JSON object into the live library.
func ingest_ai_event_json(raw_json: String, persist := false) -> Dictionary:
	if raw_json.strip_edges().is_empty():
		return {"ok": false, "event_id": "", "error": "empty JSON input", "library_count": _library_events.size()}
	var parsed: Variant = JSON.parse_string(raw_json)
	if not (parsed is Dictionary):
		return {"ok": false, "event_id": "", "error": "malformed JSON object", "library_count": _library_events.size()}
	var res := validate_library_event_dict(parsed as Dictionary)
	if not bool(res["ok"]):
		return {"ok": false, "event_id": "", "error": str(res["error"]), "library_count": _library_events.size()}
	var ev: Dictionary = res["event"]
	var ev_id: String = str(ev["id"])
	if _library_by_id.has(ev_id):
		return {"ok": false, "event_id": ev_id, "error": "duplicate event id already in library", "library_count": _library_events.size()}
	_library_by_id[ev_id] = ev
	_library_events.append(ev)
	if persist:
		var persist_err := _persist_custom_event(ev)
		if not persist_err.is_empty():
			return {"ok": false, "event_id": ev_id, "error": persist_err, "library_count": _library_events.size()}
	_refresh_ticker()
	library_updated.emit(_library_events.size())
	return {"ok": true, "event_id": ev_id, "error": "", "library_count": _library_events.size()}


func _persist_custom_event(ev: Dictionary) -> String:
	if user_library_dir.is_empty():
		return "user_library_dir not configured"
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(user_library_dir))
	if err != OK and err != ERR_ALREADY_EXISTS:
		return "failed to create user event_library directory"
	var custom_path := user_library_dir.path_join(CUSTOM_LIBRARY_FILENAME)
	var existing_events: Array = []
	if FileAccess.file_exists(custom_path):
		var old_raw := FileAccess.get_file_as_string(custom_path)
		var old_parsed: Variant = JSON.parse_string(old_raw)
		if old_parsed is Dictionary and old_parsed.get("events") is Array:
			existing_events = (old_parsed["events"] as Array).duplicate(true)
	var found := false
	for item in existing_events:
		if item is Dictionary and str(item.get("id", "")) == str(ev["id"]):
			found = true
			break
	if not found:
		existing_events.append(_serializable_library_entry(ev))
	var payload := {
		"schema": LIBRARY_SCHEMA,
		"generated_by": "live-ai-library",
		"events": existing_events,
	}
	var fa := FileAccess.open(custom_path, FileAccess.WRITE)
	if fa == null:
		return "failed to open custom_events.json for writing"
	fa.store_string(JSON.stringify(payload, "  "))
	fa.close()
	return ""


static func _serializable_library_entry(ev: Dictionary) -> Dictionary:
	var out_reactions: Array = []
	for r in ev.get("reactions", []):
		if r is Dictionary:
			out_reactions.append({
				"guild": str(r.get("guild", "ecology")),
				"stance": str(r.get("stance", r.get("emotion", "neutral"))),
				"line": str(r.get("line", "")),
			})
	var out_choices: Array = []
	for c in ev.get("choices", []):
		if c is Dictionary:
			out_choices.append({
				"id": str(c.get("id", "")),
				"label": str(c.get("label", "")),
				"stakes_tag": str(c.get("stakes_tag", "")),
				"mood_delta": float(c.get("mood_delta", 0.0)),
				"trust_delta": float(c.get("trust_delta", 0.0)),
				"follow_up": str(c.get("follow_up", c.get("follow_up_action", ""))),
			})
	return {
		"id": str(ev.get("id", "")),
		"category": str(ev.get("category", "commons_town")),
		"origin": str(ev.get("origin", "ai")),
		"model": str(ev.get("model", "")),
		"prompt_version": str(ev.get("prompt_version", "v1")),
		"sha256": str(ev.get("sha256", "")),
		"eyebrow": str(ev.get("eyebrow", "")),
		"title": str(ev.get("title", "")),
		"summary": str(ev.get("summary", "")),
		"ticker_line": str(ev.get("ticker_line", "")),
		"badge_kind": str(ev.get("badge_kind", "society")),
		"is_modal": bool(ev.get("is_modal", false)),
		"reactions": out_reactions,
		"choices": out_choices,
	}


func get_library_count() -> int:
	return _library_events.size()


func get_library_ids() -> Array[String]:
	var ids: Array[String] = []
	for ev in _library_events:
		ids.append(str(ev.get("id", "")))
	return ids


func get_library_badge_text() -> String:
	return "Ship Dispatch Library · %d archived dispatches" % _library_events.size()


# ------------------------------------------------------------------ Living Crew Reactions & Portraits

static func _living_voices_from(context: Dictionary) -> Array[Dictionary]:
	var raw_voices: Variant = context.get("voices", null)
	var out: Array[Dictionary] = []
	if raw_voices is Array and not (raw_voices as Array).is_empty():
		for v_var in (raw_voices as Array):
			if not (v_var is Dictionary):
				continue
			var v: Dictionary = v_var
			var status := str(v.get("status", "alive")).to_lower()
			var alive_flag := bool(v.get("alive", true)) and status != "murdered" and status != "dead" and status != "dead_natural"
			if not alive_flag:
				continue
			var g := map_reaction_guild(str(v.get("guild", "gardeners")))
			if g.is_empty():
				g = "gardeners"
			var role := str(v.get("portrait_role", ""))
			if role.is_empty():
				role = _default_portrait_role(g, str(v.get("generation", "founders")))
			out.append({
				"id": str(v.get("id", "")),
				"name": str(v.get("name", "Crew Member")),
				"guild": g,
				"guild_label": _guild_label(g),
				"portrait_role": role,
				"alive": true,
			})
		if not out.is_empty():
			return out
	for cv: Dictionary in CANONICAL_VOICES:
		out.append(cv.duplicate(true))
	return out


static func _default_portrait_role(guild: String, generation: String) -> String:
	match guild:
		"gardeners":
			return "medic" if generation == "founders" else "counselor"
		"engineers":
			return "engineer"
		"linguists":
			return "analyst"
		"navigators":
			return "pilot"
		_:
			return "medic"


static func _guild_label(guild: String) -> String:
	match guild:
		"gardeners":
			return "Gardeners"
		"engineers":
			return "Engineers"
		"linguists":
			return "Linguists"
		"navigators":
			return "Navigators"
		_:
			return "Crew"


func _materialize_reactions(raw_reactions: Array, context: Dictionary) -> Array[Dictionary]:
	var alive := _living_voices_from(context)
	var used_ids: Dictionary = {}
	var out: Array[Dictionary] = []
	for r_var in raw_reactions:
		if not (r_var is Dictionary):
			continue
		var r: Dictionary = r_var
		if r.has("speaker_name") and r.has("portrait_role"):
			# Already materialized (e.g. direct from sim/voyage_events.ail JSON)
			out.append({
				"voice_id": str(r.get("voice_id", "")),
				"speaker_name": str(r.get("speaker_name", "Crew")),
				"guild_label": str(r.get("guild_label", "Crew")),
				"portrait_role": str(r.get("portrait_role", "medic")),
				"emotion": str(r.get("emotion", "neutral")),
				"line": str(r.get("line", "")),
			})
			continue
		var want_guild := map_reaction_guild(str(r.get("mapped_guild", r.get("guild", "gardeners"))))
		var picked: Dictionary = {}
		for v in alive:
			if str(v["guild"]) == want_guild and not used_ids.has(str(v["id"])):
				picked = v
				break
		if picked.is_empty():
			for v in alive:
				if not used_ids.has(str(v["id"])):
					picked = v
					break
		if picked.is_empty() and not alive.is_empty():
			picked = alive[0]
		if picked.is_empty():
			continue
		used_ids[str(picked["id"])] = true
		out.append({
			"voice_id": str(picked["id"]),
			"speaker_name": str(picked["name"]),
			"guild_label": str(picked["guild_label"]),
			"portrait_role": str(picked["portrait_role"]),
			"emotion": str(r.get("emotion", stance_to_emotion(str(r.get("stance", "neutral"))))),
			"line": str(r.get("line", "")),
		})
	return out


func _portrait_texture(role: String, emotion: String) -> Texture2D:
	var key := "%s:%s" % [role, emotion]
	if _portrait_cache.has(key):
		return _portrait_cache[key] as Texture2D
	var tex: Texture2D = null
	# 1. Canonical CrewPage portrait directory (res://data/crew/portraits/<role>_<emotion>.png)
	tex = CrewPage.face(role, emotion)
	# 2. Fallback NPC front sprite
	if tex == null:
		var npc_path := "res://assets/characters/npcs/%s_front.png" % role
		if FileAccess.file_exists(npc_path):
			tex = CaptainAvatar.make_texture(npc_path)
	_portrait_cache[key] = tex
	return tex


# ------------------------------------------------------------------ Public Discovery & Pacing Triggers

func announce_biosignature(star_id: String, star_name: String, dist_ly: float, snr: float, is_hint := false, context := {}) -> Dictionary:
	var mkey := "%s:%s" % ["bio_hint" if is_hint else "bio", star_id]
	if _fired_milestones.has(mkey):
		return {}
	_fired_milestones[mkey] = true
	var label := star_name if not star_name.is_empty() else star_id
	var eyebrow := "★ BIOSIGNATURE HINT" if is_hint else "★ BIOSIGNATURE DISCOVERY"
	var title := ("★ Faint Biosignature Hint — %s" % label) if is_hint else ("★ Potential Second Genesis — %s" % label)
	var summary := (
		"Long-baseline spectroscopy on %s (%.1f ly) logged a tentative atmospheric disequilibrium at %.1f sigma. Additional optical integration can separate living chemistry from photochemical haze." % [label, dist_ly, snr]
		if is_hint
		else "The bow spectrometer resolved paired oxygen, methane, and surface red-edge bands at %s (%.1f ly, %.1f sigma). Across the decks, word is already spreading that Earth may not be the only living world." % [label, dist_ly, snr]
	)
	var raw_reactions := [
		{"guild": "ecology", "stance": "hopeful", "line": "Oxygen and methane holding together at %s means a living metabolism is breathing under that sun. Our terraces will remember this watch." % label},
		{"guild": "science", "stance": "curious", "line": "Before we celebrate a second genesis at %s, we should ask how old that biosphere is and whether anything on it ever looked up." % label},
		{"guild": "engineering", "stance": "cautious", "line": "Hold the champagne until we clear photochemical false positives on %s. One clean Archive verification shift keeps our margins honest." % label},
	]
	var ev := {
		"id": "ev_disc_%d" % _next_seq,
		"template_id": "disc_first_biosignature",
		"stream": "discovery",
		"category": "discovery",
		"eyebrow": eyebrow,
		"title": title,
		"summary": summary,
		"ticker_line": "★ Bio candidate logged · %s (%.1f ly)" % [label, dist_ly],
		"badge_kind": "biosignature",
		"is_modal": true,
		"ship_year": _pacing_ship_year,
		"star_id": star_id,
		"origin": "authored",
		"model": "authored-canon",
		"reactions": _materialize_reactions(raw_reactions, context),
		"choices": [
			{
				"id": "announce_commons",
				"label": "Broadcast Discovery Across Commons",
				"stakes_tag": "+Morale · Celebrate across Commons",
				"mood_delta": 0.12,
				"trust_delta": 0.06,
				"follow_up_action": "open_town",
			},
			{
				"id": "verify_spectrum",
				"label": "Verify Spectrum With Archive",
				"stakes_tag": "Verify Spectrum · 1 Archive shift, cuts false-positive risk",
				"mood_delta": 0.02,
				"trust_delta": 0.08,
				"follow_up_action": "focus_star:" + star_id,
			},
			{
				"id": "plot_course",
				"label": "Plot Course on Star Chart →",
				"stakes_tag": "Priority Target · Opens star chart on candidate",
				"mood_delta": 0.06,
				"trust_delta": 0.04,
				"follow_up_action": "focus_star:" + star_id,
			},
		],
	}
	_next_seq += 1
	return push_event_dict(ev)


func announce_technosignature(star_id: String, star_name: String, dist_ly: float, channel: String, snr: float, context := {}) -> Dictionary:
	var ch := channel if not channel.is_empty() else "narrowband"
	var mkey := "tech:%s:%s" % [star_id, ch]
	if _fired_milestones.has(mkey):
		return {}
	_fired_milestones[mkey] = true
	var label := star_name if not star_name.is_empty() else star_id
	var raw_reactions := [
		{"guild": "science", "stance": "curious", "line": "That carrier line from %s is too narrow to be natural plasma. Give our linguists an Archive slice to test for prime cadence." % label},
		{"guild": "engineering", "stance": "alarmed", "line": "First we rule out sidelobe leakage on %s. Until calibration clears, every outbound transmitter lock stays shut." % label},
		{"guild": "navigation", "stance": "wary", "line": "Remember the light-cone lag on %s: whatever lit that beacon sent it years before our bow caught the wave." % label},
	]
	var ev := {
		"id": "ev_disc_%d" % _next_seq,
		"template_id": "disc_first_technosignature",
		"stream": "discovery",
		"category": "discovery",
		"eyebrow": "◈ ARTIFICIAL SIGNAL",
		"title": "◈ Artificial Carrier in the Dark — %s" % label,
		"summary": "Receiver arrays isolated a structured %s carrier from %s (%.1f ly) standing %.1f sigma above thermal background. No known stellar plasma sustains this narrow bandwidth." % [ch, label, dist_ly, snr],
		"ticker_line": "◈ Artificial carrier detected · %s (%s)" % [label, ch],
		"badge_kind": "technosignature",
		"is_modal": true,
		"ship_year": _pacing_ship_year,
		"star_id": star_id,
		"origin": "authored",
		"model": "authored-canon",
		"reactions": _materialize_reactions(raw_reactions, context),
		"choices": [
			{
				"id": "open_contact_protocol",
				"label": "Open Contact Console & Decode",
				"stakes_tag": "Linguists Mobilize · Allocates decode shifts; opens Contact console",
				"mood_delta": 0.06,
				"trust_delta": 0.08,
				"follow_up_action": "open_contact",
			},
			{
				"id": "silent_listen_verify",
				"label": "Enforce Radio Silence & Verify",
				"stakes_tag": "Signal Discipline · Locks outbound relays; calms skeptical Engineers",
				"mood_delta": -0.02,
				"trust_delta": 0.06,
				"follow_up_action": "focus_star:" + star_id,
			},
			{
				"id": "beam_earth_alert",
				"label": "Queue Findings for Sol Optical Beam",
				"stakes_tag": "Inform Sol · Shares raw spectrum with Earth",
				"mood_delta": 0.04,
				"trust_delta": 0.04,
				"follow_up_action": "beam_earth",
			},
		],
	}
	_next_seq += 1
	return push_event_dict(ev)


func announce_earth_beam_shift(in_beam: bool, earth_year: int, context := {}) -> Dictionary:
	var mkey := "%s:%d" % ["earth_in" if in_beam else "earth_out", earth_year]
	if _fired_milestones.has(mkey):
		return {}
	_fired_milestones[mkey] = true
	var raw_reactions := [
		{"guild": "engineering", "stance": "hopeful" if in_beam else "cautious", "line": "Sol optical carrier locked clean on the stern receiver; workshop schematics are spooling into the queue." if in_beam else "Carrier drop was geometric, not hardware wear. Our workshops remain self-reliant."},
		{"guild": "ecology", "stance": "happy" if in_beam else "somber", "line": "Hearing coastal weather and harvest notes from Sol lifts every Founder on deck." if in_beam else "Founders are quiet along the canal tonight; a shared vigil would steady the terraces."},
	]
	var ev := {
		"id": "ev_disc_%d" % _next_seq,
		"template_id": "disc_earth_beam_acquired" if in_beam else "disc_earth_beam_lost",
		"stream": "discovery",
		"category": "discovery",
		"eyebrow": "✦ SOL OPTICAL LINK" if in_beam else "✦ SOL LINK OCCULTED",
		"title": ("Sol Beam Acquired — Earth Year %d Packet" % earth_year) if in_beam else ("Sol Optical Beam Lost — Earth Year %d" % earth_year),
		"summary": (
			"The stern optical receiver locked onto Sol's directional laser from Earth Year %d. Centuries-ahead engineering packets and cultural dispatches are pouring into the Archive." % earth_year
			if in_beam
			else "Foreground dust eclipsed Sol's optical beam near Earth Year %d. The ship flies on its own memory until the next clear line of sight opens." % earth_year
		),
		"ticker_line": ("✦ Sol beam acquired · Earth Year %d R&D packet" % earth_year) if in_beam else ("✦ Sol beam eclipsed · Earth Year %d" % earth_year),
		"badge_kind": "milestone",
		"is_modal": true,
		"ship_year": _pacing_ship_year,
		"star_id": "sol",
		"origin": "authored",
		"model": "authored-canon",
		"reactions": _materialize_reactions(raw_reactions, context),
		"choices": [
			{
				"id": "ingest_rd_first" if in_beam else "hold_light_vigil",
				"label": "Prioritize Workshop R&D Schematics" if in_beam else "Hold Commons Light-Watch Vigil",
				"stakes_tag": "Engineering Gain · Unlocks fabrication packets first" if in_beam else "+Morale · Steadies Founders during silence",
				"mood_delta": -0.02 if in_beam else 0.06,
				"trust_delta": 0.04 if in_beam else 0.06,
				"follow_up_action": "open_town",
			},
			{
				"id": "broadcast_earth_news" if in_beam else "focus_forward_sky",
				"label": "Share Dispatches in Commons Hall" if in_beam else "Keep Watches Focused Ahead",
				"stakes_tag": "+Morale · Comforts Founders & ship-born" if in_beam else "Steady Tempo · Preserves full shift output",
				"mood_delta": 0.10 if in_beam else -0.04,
				"trust_delta": 0.06 if in_beam else 0.02,
				"follow_up_action": "beam_earth" if in_beam else "",
			},
		],
	}
	_next_seq += 1
	return push_event_dict(ev)


func announce_blueprint_completed(bp_id: String, bp_title: String, context := {}) -> Dictionary:
	if _last_orders.has("pending"):
		return {}
	var mkey := "blueprint:" + bp_id
	if _fired_milestones.has(mkey):
		return {}
	_fired_milestones[mkey] = true
	var raw_reactions := [
		{"guild": "engineering", "stance": "happy", "line": "Final acceptance trials passed with zero external hull mass added. Built from reclaimed stock and patience."},
		{"guild": "ecology", "stance": "hopeful", "line": "Every watt and drop saved by the new fabrication gives the Commons breathing room ahead."},
	]
	var ev := {
		"id": "ev_disc_%d" % _next_seq,
		"template_id": "disc_blueprint_completed",
		"stream": "discovery",
		"category": "discovery",
		"eyebrow": "⚙ FABRICATION COMPLETE",
		"title": "New Ship System Fabricated — %s" % bp_title,
		"summary": "The Commons workshops completed acceptance testing on %s using reclaimed internal stock. Systems are cleared for bridge integration immediately." % bp_title,
		"ticker_line": "⚙ System fabricated · %s" % bp_title,
		"badge_kind": "milestone",
		"is_modal": false,
		"ship_year": _pacing_ship_year,
		"star_id": str(context.get("active_star_id", "")),
		"origin": "authored",
		"model": "authored-canon",
		"reactions": _materialize_reactions(raw_reactions, context),
		"choices": [
			{
				"id": "commission_immediately",
				"label": "Commission System on Next Watch",
				"stakes_tag": "Immediate Upgrade · Brings hardware online",
				"mood_delta": 0.05,
				"trust_delta": 0.05,
				"follow_up_action": "open_town",
			},
			{
				"id": "commend_fabricators",
				"label": "Commend Workshop Crew in Log",
				"stakes_tag": "+Guild Trust · Honors fabrication guild craft",
				"mood_delta": 0.07,
				"trust_delta": 0.07,
				"follow_up_action": "open_town",
			},
		],
	}
	_next_seq += 1
	return push_event_dict(ev)


func announce_orbital_arrival(star_id: String, star_name: String, summary_kind := "", context := {}) -> Dictionary:
	var label := star_name if not star_name.is_empty() else star_id
	if _last_orders.has("pending"):
		return {}
	var kind_note := summary_kind if not summary_kind.is_empty() else "full-spectrum orbital survey"
	var mkey := "arrival:%s:%s" % [star_id, kind_note]
	if _fired_milestones.has(mkey):
		return {}
	_fired_milestones[mkey] = true
	var raw_reactions := [
		{"guild": "navigation", "stance": "happy", "line": "Braking profile complete around %s. Relative velocity is nulled and orbital passes stand ready." % label},
		{"guild": "ecology", "stance": "hopeful", "line": "Steady spin gravity feels merciful after deceleration at %s. The terraces held root cleanly." % label},
		{"guild": "engineering", "stance": "cautious", "line": "Radiator fins are glowing dull cherry after braking at %s. Give thermal circuits a quiet shift while sensors sweep." % label},
	]
	var ev := {
		"id": "ev_disc_%d" % _next_seq,
		"template_id": "disc_orbital_arrival",
		"stream": "discovery",
		"category": "discovery",
		"eyebrow": "◎ ORBITAL ARRIVAL",
		"title": "Braking Complete — Orbital Survey Ready at %s" % label,
		"summary": "Deceleration burn concluded cleanly in orbit around %s. Close-range optical, thermal, and radio arrays are standing by for %s." % [label, kind_note],
		"ticker_line": "◎ Orbital arrival · %s survey ready" % label,
		"badge_kind": "milestone",
		"is_modal": true,
		"ship_year": _pacing_ship_year,
		"star_id": star_id,
		"origin": "authored",
		"model": "authored-canon",
		"reactions": _materialize_reactions(raw_reactions, context),
		"choices": [
			{
				"id": "begin_orbital_survey",
				"label": "Begin High-Resolution Survey",
				"stakes_tag": "Full Scan · Prioritizes science arrays over radiator rest",
				"mood_delta": 0.04,
				"trust_delta": 0.06,
				"follow_up_action": "focus_star:" + star_id,
			},
			{
				"id": "rest_and_harvest_first",
				"label": "Stand Down One Shift for Terrace Recovery",
				"stakes_tag": "+Morale & Water Margin · Calms decks after braking",
				"mood_delta": 0.08,
				"trust_delta": 0.04,
				"follow_up_action": "open_town",
			},
		],
	}
	_next_seq += 1
	return push_event_dict(ev)


## Accepts either sim/voyage_events.ail JSON or GDScript event dictionaries and logs/opens them.
func reset_contact_log() -> void:
	_contact_receipts.clear()
	for item in _event_log.duplicate():
		if item.get("template_id") in ["first_contact_reply","contact_follow_up"]:
			_event_log.erase(item)
			_read_ids.erase(item.id)


func has_contact_reply(receipt: Dictionary) -> bool:
	return _contact_receipts.has(str(receipt.get("tx_id","")))


## Enrich the matching order with the star name, clocks and local receiver report.
func describe_orbital_arrival(place: Dictionary, finding: String) -> String:
	for item in _event_log:
		if item.get("template_id") != "disc_orbital_arrival" or item.get("star_id") != place.star_id or not item.has("order_id") or not event_needs_decision(item):
			continue
		item.title = "Arrived at %s" % place.name
		item.orbital_brief = true
		item.eyebrow = "BRAKING COMPLETE"
		item.summary = "%.3f years aboard  ·  %.3f years on Earth\n%s" % [place.ship_years, place.earth_years, finding]
		item.ticker_line = item.title
		for reaction in item.get("reactions",[]):
			reaction.line = str(reaction.line).replace(str(place.star_id),str(place.name))
		for action in item.get("choices",[]):
			if action.get("id") == "begin_orbital_survey":
				action.label = "Open orbital survey"
				action.stakes_tag = "Put the science teams on watch."
			elif action.get("id") == "rest_and_harvest_first":
				action.label = "Let the crew rest"
				action.stakes_tag = "Visit the Commons. Survey later with X."
		_refresh_ticker()
		return str(item.id)
	return ""


func accept_contact_reply(receipt: Dictionary) -> bool:
	var tx := str(receipt.get("tx_id",""))
	var event := str(receipt.get("event_json",""))
	if tx.is_empty() or _contact_receipts.has(tx) or event.is_empty() or receipt.get("status") not in ["received","silence"]:
		return false
	_contact_receipts[tx] = true
	if push_event_json(event).is_empty():
		_contact_receipts.erase(tx)
		return false
	if receipt.get("first_contact",false):
		complete_stream()
	return true


func push_event_json(raw_json: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(raw_json)
	if not (parsed is Dictionary):
		return {}
	return push_event_dict(parsed as Dictionary)


func push_alert_event(ev: Dictionary) -> Dictionary:
	if ev.is_empty():
		return {}
	var copy := ev.duplicate(true)
	copy["alert_first"] = true
	return push_event_dict(copy)


# Civic occurrence IDs and local library IDs can coincide. Only entries imported
# here carry an authoritative key. Never send a local announcement to the sim.
func sync_civic(sim: SimBridge) -> void:
	if sim == null and _civic_bridge == null:
		return
	var events: Dictionary = sim.civic.get("events", {}) if sim != null else {}
	if sim == _civic_bridge and (is_same(events, _last_orders) or (events.is_empty() and _last_orders.is_empty())):
		return
	if sim != _civic_bridge or events.is_empty() or int(events.get("count", 0)) == 0:
		for item in _event_log.duplicate():
			if item.has("order_id"):
				_read_ids.erase(item.id)
				_event_log.erase(item)
		if _pending_alert_event.has("order_id"):
			_pending_alert_event = {}
			_refresh_alert_beacon()
		if _active_event.has("order_id"):
			_close_event_card()
		_refresh_ticker()
	_civic_bridge = sim
	_last_orders = events
	var pending := {}
	for entry in events.get("pending", []):
		var raw: Dictionary = entry.event
		pending["civic/" + str(raw.id)] = entry
	var changed := false
	for item in _event_log:
		if not item.has("order_id") or not event_needs_decision(item):
			continue
		if pending.has(item.id):
			var effects: Array = pending[item.id].effects
			pending.erase(item.id)
			if effects == item.effects:
				continue
			item.effects = effects
		else:
			var receipt: Variant = events.get("last_order")
			if receipt is Dictionary and receipt.event_id == item.order_id:
				item.resolved_choice_id = receipt.choice_id
				item.receipt = receipt
				item.summary = events.get("order_summary", item.summary)
			else:
				item.choices = []
				item.summary = "This order is no longer available. " + str(item.summary)
				item.ticker_line = "Closed · " + str(item.title)
		changed = true
		if _pending_alert_event.get("id") == item.id and not event_needs_decision(item):
			_pending_alert_event = {}
		if _active_event.get("id") == item.id:
			_active_event = item.duplicate(true)
			_rebuild_event_card()
			complete_stream()
	var keys := pending.keys()
	keys.reverse()
	for key in keys:
		var order := _normalize_event(pending[key].event)
		order.order_id = order.id
		order.id = key
		order.effects = pending[key].effects
		_event_log.push_front(order)
		if order.get("is_modal", false) and _pending_alert_event.is_empty():
			_pending_alert_event = order
			_pulse_t = 0.0
		changed = true
	if changed:
		_trim_dispatches()
		_page = 0
		_refresh_alert_beacon()
		_refresh_ticker()


func _trim_dispatches() -> void:
	# Keep all open civic orders, plus a bounded history for local news.
	var kept := 0
	for item in _event_log.duplicate():
		if item.has("order_id") and event_needs_decision(item):
			continue
		kept += 1
		if kept > MAX_EVENT_LOG:
			_read_ids.erase(item.id)
			_event_log.erase(item)


func _ordered_dispatches() -> Array[Dictionary]:
	var decisions: Array[Dictionary] = []
	var news: Array[Dictionary] = []
	for item in _event_log:
		if event_needs_decision(item):
			decisions.append(item)
		else:
			news.append(item)
	decisions.append_array(news)
	return decisions


func push_event_dict(ev: Dictionary) -> Dictionary:
	if ev.is_empty():
		return {}
	var norm := _normalize_event(ev)
	norm.erase("order_id")
	_event_log.push_front(norm)
	_trim_dispatches()
	_page = 0
	if bool(norm.get("alert_first", false)):
		_pending_alert_event = norm.duplicate(true)
		_pulse_t = 0.0
		_refresh_alert_beacon()
		_refresh_ticker()
	elif bool(norm.get("is_modal", false)):
		_open_event_card(norm, true)
	else:
		_refresh_ticker()
	return norm


func is_alert_active() -> bool:
	return _alert_panel != null and _alert_panel.visible and not _pending_alert_event.is_empty()


func has_pending_alert() -> bool:
	return not _pending_alert_event.is_empty()


func open_pending_alert() -> bool:
	if _pending_alert_event.is_empty():
		return false
	var ev := _pending_alert_event.duplicate(true)
	_pending_alert_event = {}
	_refresh_alert_beacon()
	_open_event_card(ev, bool(ev.get("is_modal", false)))
	return true


func defer_pending_alert() -> void:
	if _pending_alert_event.is_empty():
		return
	_pending_alert_event = {}
	_refresh_alert_beacon()
	_refresh_ticker()


func set_spectacle_suppressed(suppressed: bool) -> void:
	_spectacle_suppressed = suppressed
	_refresh_alert_beacon()


func is_streaming() -> bool:
	return _streaming_active and _stream_total_chars > 0


func stream_progress() -> float:
	if _stream_total_chars <= 0 or not _streaming_active:
		return 1.0
	return clampf(_stream_chars_revealed / float(_stream_total_chars), 0.0, 1.0)


func complete_stream() -> void:
	_stream_chars_revealed = float(_stream_total_chars)
	_streaming_active = false
	_apply_stream_state()


func is_ticker_expanded() -> bool:
	return _ticker_expanded


func set_ticker_expanded(expanded: bool) -> void:
	_ticker_expanded = expanded
	_apply_ticker_layout()


func toggle_ticker_expanded() -> void:
	set_ticker_expanded(not _ticker_expanded)


## Deterministic beat-coupled pacing stepper drawing from the merged shipped + user AI library.
func advance_pacing(ship_years_delta: float, context := {}) -> Dictionary:
	_pacing_ship_year += maxf(0.0, ship_years_delta)
	if not _active_event.is_empty() and bool(_active_event.get("is_modal", false)):
		return {}
	var beat := str(context.get("beat", "quiet")).to_lower()
	var min_gap := float(BEAT_MIN_SPACING.get(beat, 2.0))
	if _pacing_ship_year - _last_paced_ship_year < min_gap:
		return {}
	if _library_events.is_empty():
		return {}
	var eligible: Array[Dictionary] = []
	for tpl in _library_events:
		var tid := str(tpl.get("id", ""))
		# Only the simulation can create a persistent echo investigation.
		if tid == "spire_archive_crosstalk":
			continue
		var ready_yr := float(_cooldowns.get(tid, -100.0))
		if _pacing_ship_year >= ready_yr:
			eligible.append(tpl)
	if eligible.is_empty():
		return {}

	# Deterministic seeded pick (D-7) using stable hash of seed + step + ship_year
	_rng_step += 1
	var h_hex := deterministic_hash("%d|%d|%d" % [rng_seed, _rng_step, eligible.size()])
	var idx := h_hex.substr(0, 8).hex_to_int() % eligible.size()
	var picked: Dictionary = eligible[idx]
	var picked_id := str(picked.get("id", ""))
	_last_paced_ship_year = _pacing_ship_year
	_cooldowns[picked_id] = _pacing_ship_year + 8.0
	_recent_template_ids.push_front(picked_id)
	if _recent_template_ids.size() > 5:
		_recent_template_ids.resize(5)

	var instance := picked.duplicate(true)
	instance["id"] = "ev_pace_%d" % _next_seq
	instance["template_id"] = picked_id
	instance["stream"] = "pacing"
	instance["ship_year"] = snappedf(_pacing_ship_year, 0.01)
	instance["star_id"] = str(context.get("active_star_id", ""))
	instance["reactions"] = _materialize_reactions(picked.get("reactions", []), context)
	_next_seq += 1
	return push_event_dict(instance)


## Draws a specific template from the live library by ID (useful for directed testing or AI cues).
func trigger_library_event_by_id(template_id: String, context := {}) -> Dictionary:
	if template_id == "spire_archive_crosstalk" or not _library_by_id.has(template_id):
		return {}
	var tpl: Dictionary = _library_by_id[template_id]
	var instance := tpl.duplicate(true)
	instance["id"] = "ev_lib_%d" % _next_seq
	instance["template_id"] = template_id
	instance["stream"] = "pacing"
	instance["ship_year"] = snappedf(_pacing_ship_year, 0.01)
	instance["star_id"] = str(context.get("active_star_id", ""))
	instance["reactions"] = _materialize_reactions(tpl.get("reactions", []), context)
	_next_seq += 1
	return push_event_dict(instance)


func open_dispatch(event_id: String) -> bool:
	for ev in _event_log:
		if str(ev.get("id", "")) == event_id:
			if str(_pending_alert_event.get("id", "")) == event_id:
				_pending_alert_event = {}
				_refresh_alert_beacon()
			_open_event_card(ev, (ev.has("order_id") or bool(ev.get("is_modal", false))) and event_needs_decision(ev))
			return true
	return false


func select_choice(choice_id: String) -> Dictionary:
	if not event_needs_decision(_active_event):
		return {}
	var ev_id := str(_active_event.get("id", ""))
	var matched: Dictionary = {}
	for c_var in _active_event.get("choices", []):
		if c_var is Dictionary and str(c_var.get("id", "")) == choice_id:
			matched = c_var
			break
	if matched.is_empty():
		return {}
	if _active_event.has("order_id"):
		var order_id := str(_active_event.order_id)
		var heading := _card_body.find_child("EventChoicesHeading", true, false) as Label
		# A prior pipelined tick may still change the preview. Require a fresh
		# confirmation if draining it changed the terms on the visible card.
		if _civic_bridge == null or not _civic_bridge.drain():
			heading.text = "Ship link unavailable · Order unconfirmed"
			return {}
		var forecast: Array = _active_event.effects
		sync_civic(_civic_bridge)
		if _active_event.get("id") != ev_id or not event_needs_decision(_active_event):
			return {}
		if _active_event.effects != forecast:
			var updated := _card_body.find_child("EventChoicesHeading", true, false) as Label
			updated.text = "Crew conditions changed · Review the new costs"
			return {}
		heading.text = "Sending order…"
		# SimBridge.send drains any prior tick and waits for this intent's reply.
		var sent := _civic_bridge.civic_event_choice(order_id, choice_id)
		var receipt: Variant = _civic_bridge.civic.get("events", {}).get("last_order") if sent else null
		if not sent:
			heading.text = "Ship link unavailable · Order unconfirmed"
			return {}
		if not _civic_bridge.caller_refused().is_empty():
			heading.text = "Order refused · Reopen Dispatches to check the latest report"
			return {}
		if not (receipt is Dictionary) or receipt.event_id != order_id or receipt.choice_id != choice_id:
			heading.text = "Order unconfirmed · Check Dispatches before trying again"
			return {}
		sync_civic(_civic_bridge)
		var candidates: Array = _last_orders.get("watch_candidates", [])
		var relay := _civic_bridge.ai_relay as AiRelay
		if candidates.size() > 1 and relay != null and relay.mode == "live":
			relay.open("text", "director", str(_last_orders.watch_key), {
				"emotions": ["neutral"],
				"context": {"candidates": candidates, "recent": [choice_id],
					"tradeoffs": ["A technical inquiry risks morale for evidence.", "A debrief trades calm for trust."]}
			})
		var action := str(matched.get("follow_up_action", ""))
		if not action.is_empty():
			_close_event_card()
		choice_selected.emit(ev_id, choice_id, action)
		return {"event_id": ev_id, "choice_id": choice_id, "follow_up_action": action, "choice": matched}
	_active_event["resolved_choice_id"] = choice_id
	_read_ids[ev_id] = true
	for i in _event_log.size():
		if str(_event_log[i].get("id", "")) == ev_id:
			_event_log[i]["resolved_choice_id"] = choice_id
			break
	var follow_up := str(matched.get("follow_up_action", matched.get("follow_up", "")))
	_close_event_card()
	choice_selected.emit(ev_id, choice_id, follow_up)
	return {
		"event_id": ev_id,
		"choice_id": choice_id,
		"follow_up_action": follow_up,
		"choice": matched.duplicate(true),
	}


func dismiss_card() -> void:
	if _active_event.is_empty():
		return
	var ev_id := str(_active_event.get("id", ""))
	_read_ids[ev_id] = true
	_close_event_card()


func is_card_open() -> bool:
	return _card_panel != null and _card_panel.visible and not _active_event.is_empty()


func get_active_event() -> Dictionary:
	return _active_event.duplicate(true)


func has_dispatches() -> bool:
	return not _event_log.is_empty()


func get_event_log() -> Array[Dictionary]:
	return _event_log.duplicate(true)


static func event_needs_decision(ev: Dictionary) -> bool:
	var choices_v: Variant = ev.get("choices", [])
	return choices_v is Array and not (choices_v as Array).is_empty() and str(ev.get("resolved_choice_id", "")).is_empty()


func get_pending_decision_count() -> int:
	var n := 0
	for ev in _event_log:
		if event_needs_decision(ev):
			n += 1
	return n


func get_unread_count() -> int:
	var n := 0
	for ev in _event_log:
		if not _read_ids.has(str(ev.get("id", ""))):
			n += 1
	return n


func _normalize_event(ev: Dictionary) -> Dictionary:
	var out := ev.duplicate(true)
	if str(out.get("id", "")).is_empty():
		out["id"] = "ev_%d" % _next_seq
		_next_seq += 1
	if str(out.get("eyebrow", "")).is_empty():
		out["eyebrow"] = default_eyebrow_for(str(out.get("category", "commons_town")))
	if str(out.get("ticker_line", "")).is_empty():
		out["ticker_line"] = "❖ " + str(out.get("title", "Ship Dispatch"))
	if str(out.get("badge_kind", "")).is_empty():
		out["badge_kind"] = default_badge_for(str(out.get("category", "commons_town")))
	if not out.has("resolved_choice_id"):
		out["resolved_choice_id"] = ""
	if not out.has("reactions") or not (out["reactions"] is Array):
		out["reactions"] = []
	if not out.has("choices") or not (out["choices"] is Array):
		out["choices"] = []
	return out


# ------------------------------------------------------------------ StapledonTheme UI Construction

func _build_shell() -> void:
	# 1. Attention-Drawing Incoming Event Alert Beacon (centered top-center at y=80, ~420px wide)
	_alert_panel = PanelContainer.new()
	_alert_panel.name = "IncomingEventAlert"
	_alert_panel.theme_type_variation = "HUDCard"
	_alert_panel.custom_minimum_size = Vector2(ALERT_WIDTH, 0.0)
	_alert_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_alert_panel.position = Vector2(maxf(12.0, (1280.0 - ALERT_WIDTH) * 0.5), 80.0)
	_alert_panel.visible = false
	add_child(_alert_panel)

	var alert_col := VBoxContainer.new()
	alert_col.name = "IncomingAlertVBox"
	alert_col.add_theme_constant_override("separation", 4)
	_alert_panel.add_child(alert_col)

	var alert_top := HBoxContainer.new()
	alert_top.name = "IncomingAlertHeaderRow"
	alert_top.add_theme_constant_override("separation", 6)
	alert_col.add_child(alert_top)

	_alert_pulse_dot = Label.new()
	_alert_pulse_dot.name = "AlertPulseIndicator"
	_alert_pulse_dot.text = "●"
	_alert_pulse_dot.theme_type_variation = "HUDWarn"
	_alert_pulse_dot.add_theme_font_size_override("font_size", 12)
	alert_top.add_child(_alert_pulse_dot)

	_alert_headline_label = Label.new()
	_alert_headline_label.name = "AlertHeadlineLabel"
	_alert_headline_label.text = "⚡ INCOMING TRANSMISSION"
	_alert_headline_label.theme_type_variation = "HUDCardTitle"
	_alert_headline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_alert_headline_label.custom_minimum_size = Vector2(ALERT_WIDTH - 44.0, 0.0)
	_alert_headline_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alert_headline_label.add_theme_font_size_override("font_size", 12)
	alert_top.add_child(_alert_headline_label)

	var alert_actions := HBoxContainer.new()
	alert_actions.name = "IncomingAlertActionsRow"
	alert_actions.add_theme_constant_override("separation", 8)
	alert_col.add_child(alert_actions)

	_alert_subtitle_label = Label.new()
	_alert_subtitle_label.name = "AlertSubtitleLabel"
	_alert_subtitle_label.text = "SHIP DISPATCH"
	_alert_subtitle_label.theme_type_variation = "HUDHint"
	_alert_subtitle_label.clip_text = true
	_alert_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alert_subtitle_label.add_theme_font_size_override("font_size", 11)
	alert_actions.add_child(_alert_subtitle_label)

	_alert_open_button = Button.new()
	_alert_open_button.name = "AlertOpenButton"
	_alert_open_button.text = "Read Live"
	_alert_open_button.theme_type_variation = "HUDSelected"
	_alert_open_button.focus_mode = Control.FOCUS_NONE
	_alert_open_button.add_theme_font_size_override("font_size", 11)
	_alert_open_button.pressed.connect(func() -> void: open_pending_alert())
	alert_actions.add_child(_alert_open_button)

	_alert_defer_button = Button.new()
	_alert_defer_button.name = "AlertDeferButton"
	_alert_defer_button.text = "Later"
	_alert_defer_button.theme_type_variation = "HUDButton"
	_alert_defer_button.focus_mode = Control.FOCUS_NONE
	_alert_defer_button.add_theme_font_size_override("font_size", 11)
	_alert_defer_button.pressed.connect(defer_pending_alert)
	alert_actions.add_child(_alert_defer_button)

	# 2. Whisper-Compact Collapsible Console Dispatch Pill (lower-left above StrategyDock; hidden while empty)
	_ticker_panel = PanelContainer.new()
	_ticker_panel.name = "ConsoleDispatchTicker"
	_ticker_panel.theme_type_variation = "HUDPanel"
	_ticker_panel.anchor_left = 0.0
	_ticker_panel.anchor_right = 0.0
	_ticker_panel.anchor_top = 1.0
	_ticker_panel.anchor_bottom = 1.0
	_ticker_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ticker_panel.offset_left = 14.0
	_ticker_panel.offset_right = 14.0 + TICKER_COLLAPSED_WIDTH
	_ticker_panel.offset_top = -54.0
	_ticker_panel.offset_bottom = -54.0
	_ticker_panel.custom_minimum_size = Vector2(TICKER_COLLAPSED_WIDTH, 0.0)
	_ticker_panel.visible = not _event_log.is_empty()
	add_child(_ticker_panel)

	var t_box := VBoxContainer.new()
	t_box.name = "TickerVBox"
	t_box.add_theme_constant_override("separation", 4)
	_ticker_panel.add_child(t_box)

	var t_head := HBoxContainer.new()
	t_head.name = "TickerHeader"
	t_head.add_theme_constant_override("separation", 6)
	t_box.add_child(t_head)

	_ticker_title_label = ComposedBinding.new()
	_ticker_title_label.name = "TickerTitle"
	_bind_dispatch(_ticker_title_label, ["◈ Dispatches (", ["client.dispatch.total", "%d"], ")"])
	_ticker_title_label.theme_type_variation = "HUDCaption"
	_ticker_title_label.add_theme_font_size_override("font_size", 11)
	t_head.add_child(_ticker_title_label)

	var t_spacer := Control.new()
	t_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_head.add_child(t_spacer)

	_ticker_unread_label = ComposedBinding.new()
	_ticker_unread_label.name = "TickerUnreadBadge"
	_bind_dispatch(_ticker_unread_label, ["Quiet watch", ["client.dispatch.empty", "text"]])
	_ticker_unread_label.theme_type_variation = "HUDHint"
	_ticker_unread_label.add_theme_font_size_override("font_size", 11)
	t_head.add_child(_ticker_unread_label)

	_ticker_expand_button = Button.new()
	_ticker_expand_button.name = "TickerExpandButton"
	_ticker_expand_button.text = "▴"
	_ticker_expand_button.tooltip_text = "Expand dispatches"
	_ticker_expand_button.theme_type_variation = "HUDFlat"
	_ticker_expand_button.focus_mode = Control.FOCUS_NONE
	_ticker_expand_button.add_theme_font_size_override("font_size", 11)
	_ticker_expand_button.pressed.connect(toggle_ticker_expanded)
	_page_button = Button.new()
	_page_button.name = "NextDispatchPage"
	_page_button.theme_type_variation = "HUDFlat"
	_page_button.add_theme_font_size_override("font_size", 11)
	_page_button.pressed.connect(func() -> void:
		_page += 1
		_refresh_ticker())
	t_head.add_child(_page_button)
	t_head.add_child(_ticker_expand_button)

	ticker_window = MovableHudWindow.attach(_ticker_panel, "Console Dispatches", t_head, {"add_minimize_button": false})

	_ticker_rows_box = VBoxContainer.new()
	_ticker_rows_box.name = "TickerRows"
	_ticker_rows_box.add_theme_constant_override("separation", 3)
	_ticker_rows_box.visible = _ticker_expanded
	t_box.add_child(_ticker_rows_box)

	_ticker_library_label = Label.new()
	_ticker_library_label.name = "LibraryProvenanceBadge"
	_ticker_library_label.text = get_library_badge_text()
	_ticker_library_label.theme_type_variation = "HUDHint"
	_ticker_library_label.add_theme_font_size_override("font_size", 10)
	_ticker_library_label.visible = false
	t_box.add_child(_ticker_library_label)

	# 3. Crusader Kings / Civ-Style Event & Discovery Card (movable & minimizable, centered initially)
	_card_anchor = Control.new()
	_card_anchor.name = "EventCardAnchor"
	_card_anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card_anchor)

	_card_panel = PanelContainer.new()
	_card_panel.name = "VoyageEventCard"
	_card_panel.theme_type_variation = "HUDCard"
	_card_panel.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	_card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_panel.visible = false
	_card_anchor.add_child(_card_panel)

	var card_root := VBoxContainer.new()
	card_root.name = "EventCardRoot"
	card_root.add_theme_constant_override("separation", 4)
	_card_panel.add_child(card_root)

	_card_chrome_row = HBoxContainer.new()
	_card_chrome_row.name = "EventCardChrome"
	_card_chrome_row.add_theme_constant_override("separation", 6)
	card_root.add_child(_card_chrome_row)

	var drag_grip := Label.new()
	drag_grip.text = "⋮⋮"
	drag_grip.theme_type_variation = "HUDHint"
	drag_grip.add_theme_font_size_override("font_size", 11)
	drag_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_chrome_row.add_child(drag_grip)

	var drag_lbl := Label.new()
	drag_lbl.text = "SHIP DISPATCH"
	drag_lbl.theme_type_variation = "HUDCaption"
	drag_lbl.add_theme_font_size_override("font_size", 11)
	drag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_chrome_row.add_child(drag_lbl)

	_stream_status_label = Label.new()
	_stream_status_label.name = "StreamStatusLabel"
	_stream_status_label.text = "● LOGGED"
	_stream_status_label.theme_type_variation = "HUDHint"
	_stream_status_label.add_theme_font_size_override("font_size", 10)
	_stream_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_chrome_row.add_child(_stream_status_label)

	_stream_skip_button = Button.new()
	_stream_skip_button.name = "StreamCompleteButton"
	_stream_skip_button.text = "Instant ▸▸"
	_stream_skip_button.theme_type_variation = "HUDFlat"
	_stream_skip_button.focus_mode = Control.FOCUS_NONE
	_stream_skip_button.add_theme_font_size_override("font_size", 10)
	_stream_skip_button.visible = false
	_stream_skip_button.pressed.connect(complete_stream)
	_card_chrome_row.add_child(_stream_skip_button)

	_card_body = VBoxContainer.new()
	_card_body.name = "EventCardBody"
	_card_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_card_body.add_theme_constant_override("separation", 5)
	_card_body.gui_input.connect(_on_stream_click_input)
	card_root.add_child(_card_body)

	card_window = MovableHudWindow.attach(_card_panel, "Ship Dispatch", _card_chrome_row)


static func _is_control_visible(node: Control) -> bool:
	if node == null or not node.visible:
		return false
	var cur: Node = node.get_parent()
	while cur != null:
		if cur is CanvasItem and not (cur as CanvasItem).visible:
			return false
		if cur is CanvasLayer and not (cur as CanvasLayer).visible:
			return false
		cur = cur.get_parent()
	return true


func _compute_alert_y() -> float:
	var alert_y := 80.0
	var parent_node := get_parent()
	if parent_node != null:
		var compass := parent_node.find_child("DirectiveCompassPanel", true, false) as Control
		if compass != null and _is_control_visible(compass) and compass.size.y > 0.0:
			alert_y = maxf(alert_y, compass.position.y + compass.size.y + 8.0)
	return alert_y


static func _shrink_wrap_panel(panel: PanelContainer, min_w: float) -> void:
	if panel == null:
		return
	panel.reset_size()
	var want := panel.get_combined_minimum_size()
	if want.y > 1.0:
		panel.size = Vector2(maxf(min_w, want.x), want.y)


func _center_alert_beacon() -> void:
	if _alert_panel == null:
		return
	_shrink_wrap_panel(_alert_panel, ALERT_WIDTH)
	var vp_size := Vector2(1280.0, 720.0)
	if is_inside_tree() and get_viewport() != null:
		var vr := get_viewport().get_visible_rect().size
		if vr.x > 0.0 and vr.y > 0.0:
			vp_size = vr
	var w := maxf(ALERT_WIDTH, _alert_panel.size.x)
	_alert_panel.position = Vector2(maxf(12.0, (vp_size.x - w) * 0.5), _compute_alert_y())


func _refresh_alert_beacon() -> void:
	if _alert_panel == null:
		return
	if _pending_alert_event.is_empty() or _spectacle_suppressed or is_card_open():
		_alert_panel.visible = false
		_alert_panel.modulate.a = 1.0
		return
	var title := str(_pending_alert_event.get("title", "Ship Dispatch"))
	var eyebrow := str(_pending_alert_event.get("eyebrow", "SHIP DISPATCH"))
	if _alert_headline_label != null:
		var order := _pending_alert_event.has("order_id")
		_alert_headline_label.text = ("DECISION NEEDED · " if order else "⚡ INCOMING TRANSMISSION · ") + title
		_alert_open_button.text = "Review [F6]" if order else "Read Live"
	if _alert_subtitle_label != null:
		_alert_subtitle_label.text = eyebrow
	_alert_panel.visible = true
	_alert_panel.modulate.a = 0.86 + 0.14 * sin(_pulse_t * TAU * 1.35)
	_center_alert_beacon()


func _center_card_if_unmoved() -> void:
	if _card_panel == null:
		return
	_shrink_wrap_panel(_card_panel, CARD_WIDTH)
	if card_window != null and card_window.has_custom_position:
		return
	var vp_size := Vector2(1280.0, 720.0)
	if is_inside_tree() and get_viewport() != null:
		var vr := get_viewport().get_visible_rect().size
		if vr.x > 0.0 and vr.y > 0.0:
			vp_size = vr
	var w := maxf(CARD_WIDTH, _card_panel.size.x)
	if _orbital_brief():
		var spare := vp_size.y-_card_panel.size.y
		_card_panel.position = Vector2(maxf(8, vp_size.x-w-24),maxf(8,minf(spare - 8,maxf(74,spare*0.5))))
		return
	_card_panel.position = Vector2(maxf(12.0, (vp_size.x - w) * 0.5), 76.0)


## D-181: every dispatch number on screen is a client.dispatch.* field; the words around it are copy.
func _bind_dispatch(l: ComposedBinding, parts: Array) -> void:
	var choices: Variant = _active_event.get("choices", [])
	l.record_context = true
	l.compose(parts)
	l.update_from({"client": {"dispatch": {
		"total": _event_log.size(),
		"pending": get_pending_decision_count(),
		"unread": get_unread_count(),
		"choices": (choices as Array).size() if choices is Array else 0,
		"empty": "",
	}}})


## The unread badge's words and colour (its only writer; the layout decides whether it shows).
func _refresh_unread_badge() -> void:
	if _ticker_unread_label == null:
		return
	var pending := get_pending_decision_count()
	if pending > 0:
		var after := (" decision%s pending" % ("" if pending == 1 else "s")) if _ticker_expanded else " to decide"
		_bind_dispatch(_ticker_unread_label, ["⚡ ", ["client.dispatch.pending", "%d"], after])
		_ticker_unread_label.theme_type_variation = "HUDWarn"
	elif get_unread_count() > 0:
		_bind_dispatch(_ticker_unread_label, [["client.dispatch.unread", "%d"], " unread" if _ticker_expanded else " new"])
		_ticker_unread_label.theme_type_variation = "HUDWarn"
	elif _event_log.is_empty():
		_bind_dispatch(_ticker_unread_label, ["Quiet watch", ["client.dispatch.empty", "text"]])
		_ticker_unread_label.theme_type_variation = "HUDHint"
	else:
		_bind_dispatch(_ticker_unread_label, ["All reviewed", ["client.dispatch.empty", "text"]])
		_ticker_unread_label.theme_type_variation = "HUDOk"


func _apply_ticker_layout() -> void:
	if _ticker_rows_box != null:
		_ticker_rows_box.visible = _ticker_expanded
		_page_button.visible = _ticker_expanded and _event_log.size() > MAX_TICKER_ROWS
	if _ticker_expand_button != null:
		_ticker_expand_button.text = "▾" if _ticker_expanded else "▴"
		_ticker_expand_button.tooltip_text = "Collapse dispatches" if _ticker_expanded else "Expand dispatches"
	if _ticker_unread_label != null:
		_refresh_unread_badge()
		_ticker_unread_label.visible = _ticker_expanded or get_pending_decision_count() > 0 or get_unread_count() > 0
	if _ticker_panel != null:
		var target_w := TICKER_WIDTH if _ticker_expanded else TICKER_COLLAPSED_WIDTH
		_ticker_panel.custom_minimum_size = Vector2(target_w, 0.0)
		if ticker_window == null or not ticker_window.has_custom_position:
			var min_sz := _ticker_panel.get_combined_minimum_size()
			var pill_h := maxf(32.0, min_sz.y)
			_ticker_panel.offset_left = 14.0
			_ticker_panel.offset_right = 14.0 + target_w
			_ticker_panel.offset_bottom = -54.0
			_ticker_panel.offset_top = -54.0 - pill_h
		else:
			_ticker_panel.size.x = target_w


func _refresh_ticker() -> void:
	if _ticker_rows_box == null:
		return
	for c in _ticker_rows_box.get_children():
		_ticker_rows_box.remove_child(c)
		c.queue_free()
	if _ticker_title_label != null:
		if get_pending_decision_count() > 0: # the key's name is copy, not a number
			_bind_dispatch(_ticker_title_label, ["Dispatches [F6]", ["client.dispatch.empty", "text"]])
		else:
			_bind_dispatch(_ticker_title_label, ["◈ Dispatches (", ["client.dispatch.total", "%d"], ")"])
		_ticker_title_label.tooltip_text = "F6 opens the first outstanding order or the latest report"
	_refresh_unread_badge()
	if _ticker_library_label != null:
		_ticker_library_label.text = get_library_badge_text()
		_ticker_library_label.visible = false

	if _event_log.is_empty():
		if _ticker_panel != null:
			_ticker_panel.visible = false
		if ticker_window != null:
			ticker_window.sync_host_closed()
		return

	if _ticker_panel != null and (ticker_window == null or not ticker_window.is_minimized):
		_ticker_panel.visible = not (is_card_open() and _orbital_brief())

	var ordered := _ordered_dispatches()
	var pages := ceili(float(ordered.size()) / MAX_TICKER_ROWS)
	_page %= pages
	_page_button.text = "%d/%d  ›" % [_page + 1, pages]
	_page_button.tooltip_text = "Next dispatches"
	var start := _page * MAX_TICKER_ROWS
	var shown := mini(ordered.size() - start, MAX_TICKER_ROWS)
	for i in shown:
		var ev: Dictionary = ordered[start + i]
		var ev_id := str(ev.get("id", ""))
		var resolved := not str(ev.get("resolved_choice_id", "")).is_empty()
		var needs_decision := event_needs_decision(ev)
		var is_unread := not _read_ids.has(ev_id)
		var base_line := str(ev.get("ticker_line", ev.get("title", "Dispatch")))
		var btn := Button.new()
		btn.name = "TickerRow_%d" % i
		if resolved:
			btn.theme_type_variation = "HUDFlat"
			btn.text = "✓ " + base_line
		elif needs_decision:
			btn.theme_type_variation = "HUDSelected"
			btn.text = "⚡ [DECIDE] " + base_line
		else:
			btn.theme_type_variation = "HUDButton" if is_unread else "HUDFlat"
			btn.text = ("● " if is_unread else "· ") + base_line
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.tooltip_text = btn.text
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void: open_dispatch(ev_id))
		_ticker_rows_box.add_child(btn)
	_apply_ticker_layout()


func _open_event_card(ev: Dictionary, want_pause: bool) -> void:
	_active_event = ev.duplicate(true)
	var ev_id := str(_active_event.get("id", ""))
	_read_ids[ev_id] = true
	if card_window != null:
		card_window.sync_host_closed()
		card_window.set_title(str(_active_event.get("title", "Ship Dispatch")))
	_rebuild_event_card()
	if _card_panel != null:
		_card_panel.visible = true
		_center_card_if_unmoved()
		_card_full_height = _card_panel.size.y
	_refresh_alert_beacon()
	_refresh_ticker()
	event_opened.emit(ev_id)
	if want_pause and not _pause_claimed:
		_pause_claimed = true
		pause_requested.emit(true)


func _close_event_card() -> void:
	_active_event = {}
	_stream_segments.clear()
	_stream_total_chars = 0
	_stream_chars_revealed = 0.0
	_streaming_active = false
	_refresh_stream_chrome()
	if card_window != null:
		card_window.sync_host_closed()
	if _card_panel != null:
		_card_panel.visible = false
	_refresh_alert_beacon()
	_refresh_ticker()
	if _pause_claimed:
		_pause_claimed = false
		pause_requested.emit(false)


func _on_stream_click_input(event: InputEvent) -> void:
	if is_streaming() and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			complete_stream()


func _apply_stream_state() -> void:
	var remaining := _stream_total_chars if not _streaming_active else clampi(int(floor(_stream_chars_revealed)), 0, _stream_total_chars)
	for seg in _stream_segments:
		var lbl := seg.get("label") as Label
		var row := seg.get("row") as Control
		var seg_len := int(seg.get("length", 0))
		if lbl == null or not is_instance_valid(lbl):
			continue
		if not _streaming_active:
			lbl.visible_characters = seg_len
			if row != null and is_instance_valid(row):
				row.modulate.a = 1.0
			continue
		var show_n := mini(remaining, seg_len)
		lbl.visible_characters = show_n
		if row != null and is_instance_valid(row):
			row.modulate.a = 1.0 if show_n > 0 else STREAM_ROW_DIM_ALPHA
		remaining = maxi(0, remaining - seg_len)
	_refresh_stream_chrome()


func _refresh_stream_chrome() -> void:
	var live := is_streaming()
	if _stream_status_label != null:
		_stream_status_label.text = "● LIVE STREAMING…" if live else "● LOGGED"
		_stream_status_label.theme_type_variation = "HUDAccent" if live else "HUDHint"
	if _stream_skip_button != null:
		_stream_skip_button.visible = live


func _eyebrow_variation_for(badge_kind: String) -> String:
	match badge_kind:
		"biosignature":
			return "HUDOk"
		"technosignature", "crisis":
			return "HUDWarn"
		"milestone", "cosmic":
			return "HUDAccent"
		_:
			return "HUDCaption"


func _orbital_brief() -> bool:
	return _active_event.get("orbital_brief",false) or _active_event.get("template_id") in ["first_contact_reply","contact_follow_up"]


func _rebuild_event_card() -> void:
	if _card_body == null:
		return
	for c in _card_body.get_children():
		_card_body.remove_child(c)
		c.queue_free()
	_stream_segments.clear()
	_stream_total_chars = 0
	_stream_chars_revealed = 0.0
	_streaming_active = false
	if _active_event.is_empty():
		_refresh_stream_chrome()
		return

	var badge_kind := str(_active_event.get("badge_kind", "society"))
	var resolved_id := str(_active_event.get("resolved_choice_id", ""))
	var is_modal := bool(_active_event.get("is_modal", false))
	var brief := _orbital_brief()

	# Top eyebrow + prominence badge + provenance + optional close button
	var top_row := HBoxContainer.new()
	top_row.name = "EventCardHeader"
	top_row.add_theme_constant_override("separation", 8)
	_card_body.add_child(top_row)

	var eyebrow_l := Label.new()
	eyebrow_l.name = "EventEyebrow"
	eyebrow_l.text = str(_active_event.get("eyebrow", "SHIP DISPATCH"))
	eyebrow_l.theme_type_variation = _eyebrow_variation_for(badge_kind)
	eyebrow_l.add_theme_font_size_override("font_size", 12)
	top_row.add_child(eyebrow_l)

	if badge_kind == "biosignature" or badge_kind == "technosignature":
		var banner := PanelContainer.new()
		banner.name = "DiscoveryHighlightBadge"
		banner.theme_type_variation = "HUDPanel"
		var b_lbl := Label.new()
		b_lbl.text = "★ BIOSIGNATURE DISCOVERY" if badge_kind == "biosignature" else "◈ ARTIFICIAL SIGNAL"
		b_lbl.theme_type_variation = "HUDOk" if badge_kind == "biosignature" else "HUDWarn"
		b_lbl.add_theme_font_size_override("font_size", 11)
		banner.add_child(b_lbl)
		top_row.add_child(banner)

	var head_gap := Control.new()
	head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(head_gap)

	var origin := str(_active_event.get("origin", "authored"))
	var prov_l := Label.new()
	prov_l.name = "EventOriginTag"
	prov_l.text = "AI Chronicle" if origin == "ai" else "Ship Log"
	prov_l.theme_type_variation = "HUDHint"
	prov_l.add_theme_font_size_override("font_size", 10)
	top_row.add_child(prov_l)

	var close_btn := Button.new()
	close_btn.name = "DismissCardButton"
	var defer_modal := (is_modal or event_needs_decision(_active_event)) and resolved_id.is_empty()
	close_btn.text = "Decide Later" if defer_modal else "Close"
	close_btn.tooltip_text = "Return to bridge — this dispatch stays flagged in your inbox until you decide" if defer_modal else "Close dispatch card"
	close_btn.theme_type_variation = "HUDFlat"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 11)
	close_btn.pressed.connect(dismiss_card)
	top_row.add_child(close_btn)

	# Dramatic title
	var title_l := Label.new()
	title_l.name = "EventTitle"
	title_l.text = str(_active_event.get("title", ""))
	title_l.theme_type_variation = "HUDTitle"
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.custom_minimum_size = Vector2(CARD_WIDTH - 28.0, 0.0)
	title_l.add_theme_font_size_override("font_size", 21 if brief else 16)
	_card_body.add_child(title_l)

	# Concise 2-sentence situation narrative (streams live via visible_characters)
	var summary_l := Label.new()
	summary_l.name = "EventSummary"
	summary_l.text = str(_active_event.get("summary", ""))
	summary_l.theme_type_variation = "HUDLabel"
	summary_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_l.custom_minimum_size = Vector2(CARD_WIDTH - 28.0, 0.0)
	summary_l.mouse_filter = Control.MOUSE_FILTER_PASS
	summary_l.add_theme_font_size_override("font_size", 15 if brief else 12)
	summary_l.gui_input.connect(_on_stream_click_input)
	_card_body.add_child(summary_l)
	if summary_l.text.length() > 0:
		_stream_segments.append({
			"label": summary_l,
			"row": null,
			"length": summary_l.text.length(),
		})
		_stream_total_chars += summary_l.text.length()

	# Crew reactions section (2..3 living crew voices with portraits)
	var reactions: Array = _active_event.get("reactions", [])
	if not reactions.is_empty():
		var r_head := Label.new()
		r_head.name = "CrewReactionsHeading"
		r_head.text = "CREW REACTIONS"
		r_head.theme_type_variation = "HUDCaption"
		r_head.add_theme_font_size_override("font_size", 11)
		_card_body.add_child(r_head)
		r_head.visible = not brief

		var r_box := VBoxContainer.new()
		r_box.name = "CrewReactionsList"
		r_box.add_theme_constant_override("separation", 4)
		if brief:
			# Only the crew quotes scroll. The report, both orders and their
			# forecast stay on-screen together in a 960 × 540 game viewport.
			var scroll := ScrollContainer.new()
			scroll.name = "CrewQuotes"
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.custom_minimum_size.y = 90
			_card_body.add_child(scroll)
			r_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(r_box)
		else:
			_card_body.add_child(r_box)

		for i in reactions.size():
			var r_var: Variant = reactions[i]
			if not (r_var is Dictionary):
				continue
			var r: Dictionary = r_var
			r_box.add_child(_build_reaction_row(r, i))

	# Action choices section (2..3 unmistakable numbered choice buttons inside a distinct DecisionFooterPanel)
	var choices: Array = _active_event.get("choices", [])
	if not choices.is_empty():
		var sep := HSeparator.new()
		sep.name = "DecisionFooterSeparator"
		_card_body.add_child(sep)

		var footer_panel := PanelContainer.new()
		footer_panel.name = "DecisionFooterPanel"
		footer_panel.theme_type_variation = "HUDPanel"
		footer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_card_body.add_child(footer_panel)

		var footer_box := VBoxContainer.new()
		footer_box.name = "DecisionFooterVBox"
		footer_box.add_theme_constant_override("separation", 4)
		footer_panel.add_child(footer_box)

		var c_head := ComposedBinding.new()
		c_head.name = "EventChoicesHeading"
		if resolved_id.is_empty(): # "1 OF" is fixed wording; the number of options is the field
			_bind_dispatch(c_head, ["⚡ DECISION REQUIRED · CHOOSE 1 OF ", ["client.dispatch.choices", "%d"], " OPTIONS"])
		else:
			_bind_dispatch(c_head, ["✓ DECISION RECORDED", ["client.dispatch.empty", "text"]])
		c_head.theme_type_variation = "HUDWarn" if resolved_id.is_empty() else "HUDOk"
		c_head.add_theme_font_size_override("font_size", 11)
		if _active_event.has("receipt"):
			var receipt: Dictionary = _active_event.receipt
			c_head.compose(["Order recorded · Ship year ", ["client.dispatch.receipt.year", "%.2f"], " · ", ["client.dispatch.receipt.content", "%+d"],
				" content citizens · ", ["client.dispatch.receipt.aligned", "%+d"], " aligned"])
			c_head.update_from({"client": {"dispatch": {"receipt": {"year": float(receipt.year), "content": int(receipt.content), "aligned": int(receipt.aligned)}}}})
		footer_box.add_child(c_head)

		if brief and resolved_id.is_empty():
			_bind_dispatch(c_head, ["Your orders", ["client.dispatch.empty", "text"]])
		var c_box: BoxContainer = HBoxContainer.new() if brief else VBoxContainer.new()
		c_box.name = "EventChoicesList"
		c_box.add_theme_constant_override("separation", 4)
		footer_box.add_child(c_box)

		for i in choices.size():
			var c_var: Variant = choices[i]
			if not (c_var is Dictionary):
				continue
			var ch: Dictionary = c_var
			c_box.add_child(_build_choice_button(ch, i, resolved_id))

	# Start live typewriter streaming from character 0 on fresh dispatches; resolved logs appear instantly
	if not brief and resolved_id.is_empty() and _stream_total_chars > 0:
		_streaming_active = true
		_stream_chars_revealed = 0.0
	else:
		_streaming_active = false
		_stream_chars_revealed = float(_stream_total_chars)
	_apply_stream_state()


func _build_reaction_row(r: Dictionary, idx: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "CrewReactionRow_%d" % idx
	panel.theme_type_variation = "HUDPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.gui_input.connect(_on_stream_click_input)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)

	var role := str(r.get("portrait_role", "medic"))
	var emotion := str(r.get("emotion", "neutral"))
	var speaker := str(r.get("speaker_name", "Crew"))
	var guild_lbl := str(r.get("guild_label", "Crew"))
	var tex := _portrait_texture(role, emotion)

	var portrait_rect := TextureRect.new()
	portrait_rect.name = "Portrait_%d" % idx
	portrait_rect.custom_minimum_size = Vector2(36.0, 36.0)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.texture = tex
	portrait_rect.tooltip_text = "%s (%s · %s)" % [speaker, guild_lbl, emotion]
	if tex != null:
		h.add_child(portrait_rect)
	else:
		# Graceful CrewPalette-keyed monogram fallback if portrait image is absent
		var badge := PanelContainer.new()
		badge.name = "PortraitFallback_%d" % idx
		badge.theme_type_variation = "HUDCard"
		badge.custom_minimum_size = Vector2(36.0, 36.0)
		var initials := Label.new()
		initials.text = speaker.substr(0, 2).to_upper()
		initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		initials.theme_type_variation = "HUDAccent"
		initials.tooltip_text = "%s (%s)" % [speaker, CrewPalette.word_of("working")]
		badge.add_child(initials)
		h.add_child(badge)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 2)
	h.add_child(text_col)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	text_col.add_child(name_row)

	var name_l := Label.new()
	name_l.name = "SpeakerName_%d" % idx
	name_l.text = speaker
	name_l.theme_type_variation = "HUDCardTitle"
	name_l.add_theme_font_size_override("font_size", 12)
	name_row.add_child(name_l)

	var role_l := Label.new()
	role_l.name = "SpeakerRole_%d" % idx
	role_l.text = "· %s" % guild_lbl
	role_l.theme_type_variation = "HUDAccent"
	role_l.add_theme_font_size_override("font_size", 11)
	name_row.add_child(role_l)

	var quote_l := Label.new()
	quote_l.name = "ReactionLine_%d" % idx
	quote_l.text = "\"%s\"" % str(r.get("line", ""))
	quote_l.theme_type_variation = "HUDLabel"
	quote_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_l.custom_minimum_size = Vector2(CARD_WIDTH - 96.0, 0.0)
	quote_l.mouse_filter = Control.MOUSE_FILTER_PASS
	quote_l.add_theme_font_size_override("font_size", 11)
	quote_l.gui_input.connect(_on_stream_click_input)
	text_col.add_child(quote_l)

	if quote_l.text.length() > 0:
		_stream_segments.append({
			"label": quote_l,
			"row": panel,
			"length": quote_l.text.length(),
		})
		_stream_total_chars += quote_l.text.length()

	return panel


static func _effect_text(effect: Dictionary) -> String:
	return "%+d content citizens · %+d aligned" % [int(effect.content), int(effect.aligned)]


func _build_choice_button(ch: Dictionary, idx: int, resolved_id: String) -> Button:
	var cid := str(ch.get("id", "choice_%d" % idx))
	var label := str(ch.get("label", "Proceed"))
	var stakes := str(ch.get("stakes_tag", ""))
	if resolved_id.is_empty():
		for effect in _active_event.get("effects", []):
			if effect.choice_id == cid:
				stakes += "\n" + _effect_text(effect)
	var is_picked := (not resolved_id.is_empty() and resolved_id == cid)

	var btn := Button.new()
	btn.name = "ChoiceButton_%s" % cid
	btn.theme_type_variation = "HUDSelected" if is_picked else "HUDButton"
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(CARD_WIDTH - 48.0, 38.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = not resolved_id.is_empty()
	if resolved_id.is_empty():
		btn.text = "[%d] ▶  %s\n%s" % [idx + 1, label, stakes]
	else:
		btn.text = "%s%s\n%s" % ["✓ " if is_picked else "", label, stakes]
	btn.add_theme_font_size_override("font_size", 11)
	if _orbital_brief():
		btn.custom_minimum_size = Vector2(188,58)
		btn.add_theme_font_size_override("font_size", 13)
		if resolved_id.is_empty() and idx == 0:
			btn.theme_type_variation = "HUDSelected"
	btn.set_meta("choice_id", cid)
	btn.set_meta("stakes_tag", stakes)
	btn.pressed.connect(func() -> void: select_choice(cid))
	return btn
