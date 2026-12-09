class_name CrewDecisionCards
extends VBoxContainer
## Wave 9 W9-4: Visual Situation -> Assign-a-Crew-Member Deck.
##
## Styled strictly with StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
## Translates live crew state (holds, concerns, available officers) into 1-3 clear,
## plain-English shipboard situations with side-by-side Crew Portrait Assignment Cards.

signal assign_requested(member_id: String, situation_id: String, approach_tag: String)
signal member_inspected(member_id: String)

const ROLE_TITLES := {
	"medic": "Ship Medic",
	"engineer": "Chief Engineer",
	"analyst": "Science Analyst",
	"pilot": "Helmsman",
	"counselor": "Ship Counselor",
}

const DEFAULT_MEMBERS := [
	{"id": "medic", "name": "Farah Khan", "emotion": "neutral", "work_state": "free"},
	{"id": "engineer", "name": "Elena Horvat", "emotion": "neutral", "work_state": "free"},
	{"id": "analyst", "name": "Mariam Toumi", "emotion": "neutral", "work_state": "free"},
	{"id": "pilot", "name": "Hassan Hamdan", "emotion": "neutral", "work_state": "free"},
	{"id": "counselor", "name": "Selam Wanjala", "emotion": "neutral", "work_state": "free"},
]

const SHIP_SITUATIONS := [
	{
		"id": "hydroponic_drift",
		"badge": "COMMONS GARDENS",
		"title": "Commons Hydroponic Drift",
		"summary": "Nitrate balance is slipping in the lower garden beds and needs a steady hand before harvest.",
		"candidates": [
			{"id": "medic", "approach": "clear_scope", "note": "Methodical · Protects morale, takes 1 shift."},
			{"id": "engineer", "approach": "stage_plan", "note": "Direct · Fast resolution, uses extra power."},
			{"id": "counselor", "approach": "ask_advice", "note": "Collaborative · Calms gardeners, builds trust."},
		],
	},
	{
		"id": "sky_signal_triage",
		"badge": "BOW ARRAY",
		"title": "Faint Sky Signal Triage",
		"summary": "Receiver logs show narrowband interference on the bow dish that needs careful sorting.",
		"candidates": [
			{"id": "analyst", "approach": "clear_scope", "note": "Analytical · Separates real leads cleanly, low strain."},
			{"id": "pilot", "approach": "explain_priority", "note": "Swift · Re-aims bow array fast, keeps helm ready."},
			{"id": "engineer", "approach": "stage_plan", "note": "Hardware-first · Filters dish noise, saves compute."},
		],
	},
	{
		"id": "founder_homesickness",
		"badge": "TOWN MORALE",
		"title": "Founder Homesickness",
		"summary": "Older citizens are gathering at the Comms wall asking for fresh word from Earth.",
		"candidates": [
			{"id": "counselor", "approach": "ask_advice", "note": "Empathetic · Holds an open watch, steadies morale."},
			{"id": "medic", "approach": "clear_scope", "note": "Grounded · Checks strained elders, eases fatigue."},
			{"id": "analyst", "approach": "explain_priority", "note": "Transparent · Shares verified Sol light-lag timelines."},
		],
	},
	{
		"id": "spire_harmonic_hum",
		"badge": "ARCHIVE MAST",
		"title": "Spire Harmonic Hum",
		"summary": "Archive memory sensors report a faint calibration tremor along the central mast.",
		"candidates": [
			{"id": "engineer", "approach": "stage_plan", "note": "Thorough · Damps mast struts, protects Archive memory."},
			{"id": "analyst", "approach": "clear_scope", "note": "Diagnostic · Logs tremor spectra, preserves clarity."},
			{"id": "pilot", "approach": "explain_priority", "note": "Cautious · Trims ship attitude, zero power spike."},
		],
	},
]

const PORTRAIT_SIZE := 56.0
const MAX_SITUATIONS := 3

var crew_data: Dictionary = {}
var situations: Array = []
var assignments: Dictionary = {} # situation_id -> {member_id, member_name, first_name, status}
var situation_cards: Array = []
var assign_buttons: Dictionary = {} # "situation_id:member_id" -> Button
var status_labels: Dictionary = {} # situation_id -> Label


func _init() -> void:
	name = "CrewDecisionCards"
	theme = StapledonTheme.theme()
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _make_label(text: String, variation := "HUDLabel", font_size := 13, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", font_size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func show_situations(crew_section: Dictionary, assigned_map: Dictionary = {}) -> void:
	crew_data = crew_section.duplicate(true)
	for sid: String in assigned_map:
		var val: Variant = assigned_map[sid]
		if val is Dictionary:
			assignments[sid] = (val as Dictionary).duplicate(true)
		elif val is String and not (val as String).is_empty():
			var m := _find_member(str(val))
			var full_name := str(m.get("name", ROLE_TITLES.get(str(val), str(val))))
			assignments[sid] = {
				"member_id": str(val),
				"member_name": full_name,
				"first_name": full_name.split(" ")[0],
				"status": "in_progress",
			}
	situations = _derive_situations(crew_data)
	_rebuild_ui()


func get_situations() -> Array:
	return situations.duplicate(true)


func assign_member(situation_id: String, member_id: String, approach_tag := "clear_scope") -> Dictionary:
	var m := _find_member(member_id)
	var full_name := str(m.get("name", ROLE_TITLES.get(member_id, member_id)))
	var first_name := full_name.split(" ")[0]
	var record := {
		"situation_id": situation_id,
		"member_id": member_id,
		"member_name": full_name,
		"first_name": first_name,
		"approach": approach_tag,
		"status": "in_progress",
	}
	assignments[situation_id] = record
	_rebuild_ui()
	assign_requested.emit(member_id, situation_id, approach_tag)
	return record


func _members_list() -> Array:
	var raw: Variant = crew_data.get("members", [])
	if raw is Array and not (raw as Array).is_empty():
		return raw as Array
	return DEFAULT_MEMBERS


func _find_member(member_id: String) -> Dictionary:
	for m in _members_list():
		if m is Dictionary and str(m.get("id", "")) == member_id:
			return m as Dictionary
	return {"id": member_id, "name": ROLE_TITLES.get(member_id, member_id), "emotion": "neutral", "work_state": "free"}


func _derive_situations(crew_section: Dictionary) -> Array:
	var out: Array = []
	var seen_ids := {}

	# 1. Surface live holds or crew concerns as urgent plain-English situations first.
	var concerns: Array = crew_section.get("concerns", []) if crew_section.get("concerns") is Array else []
	for q_raw in concerns:
		if out.size() >= MAX_SITUATIONS or not (q_raw is Dictionary):
			continue
		var q := q_raw as Dictionary
		var actor := str(q.get("actor", ""))
		var sid := "concern_" + str(q.get("issue", actor))
		if seen_ids.has(sid):
			continue
		seen_ids[sid] = true
		var m := _find_member(actor)
		var full_name := str(m.get("name", ROLE_TITLES.get(actor, actor)))
		var first_name := full_name.split(" ")[0]
		var prompt_txt := str(q.get("prompt", "Requests clear direction before beginning this shift."))
		var alt_id := "counselor" if actor != "counselor" else "engineer"
		var third_id := "analyst" if actor != "analyst" and alt_id != "analyst" else "pilot"
		out.append({
			"id": sid,
			"badge": "CREW PRIORITY",
			"title": "%s Needs a Decision" % first_name,
			"summary": prompt_txt,
			"issue": str(q.get("issue", "")),
			"candidates": [
				{"id": actor, "approach": "clear_scope", "note": "Clarify scope directly · Builds trust, steady pace."},
				{"id": alt_id, "approach": "ask_advice", "note": "Bring a second voice · Eases tension, balanced pace."},
				{"id": third_id, "approach": "stage_plan", "note": "Break into stages · Lower strain, takes extra time."},
			],
		})

	var holds: Array = crew_section.get("holds", []) if crew_section.get("holds") is Array else []
	for h_raw in holds:
		if out.size() >= MAX_SITUATIONS or not (h_raw is Dictionary):
			continue
		var h := h_raw as Dictionary
		var actor := str(h.get("actor", ""))
		if actor.is_empty():
			continue
		var already_for_actor := false
		for s_item: Dictionary in out:
			var cands: Array = s_item.get("candidates", [])
			if not cands.is_empty() and str(cands[0].get("id", "")) == actor:
				already_for_actor = true
				break
		if already_for_actor:
			continue
		var sid := "hold_" + str(h.get("id", actor))
		if seen_ids.has(sid):
			continue
		seen_ids[sid] = true
		var m := _find_member(actor)
		var full_name := str(m.get("name", ROLE_TITLES.get(actor, actor)))
		var first_name := full_name.split(" ")[0]
		var alt_id := "counselor" if actor != "counselor" else "medic"
		out.append({
			"id": sid,
			"badge": "BRIDGE HOLD",
			"title": "Pause on %s's Shift" % first_name,
			"summary": "%s paused the watch and is waiting for your call on how to proceed." % full_name,
			"hold_id": str(h.get("id", "")),
			"candidates": [
				{"id": actor, "approach": "clear_scope", "note": "Hear them out · Restores momentum cleanly."},
				{"id": alt_id, "approach": "ask_advice", "note": "Step in to relieve · Protects crew wellbeing."},
			],
		})

	# 2. Fill remaining slots (up to 3) with deterministic shipboard situations.
	var turn_idx := int(crew_section.get("turn", 0))
	var n_ship := SHIP_SITUATIONS.size()
	for i in n_ship:
		if out.size() >= MAX_SITUATIONS:
			break
		var spec: Dictionary = SHIP_SITUATIONS[(turn_idx + i) % n_ship]
		if seen_ids.has(spec.id):
			continue
		seen_ids[spec.id] = true
		out.append(spec.duplicate(true))

	return out


func _rebuild_ui() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	situation_cards.clear()
	assign_buttons.clear()
	status_labels.clear()

	var intro := _make_label("Active Shipboard Situations — Pick Who to Assign", "HUDCardTitle", 15, true)
	add_child(intro)
	add_child(_make_label("Each officer brings a different approach and trade-off. Assign one person per situation.", "HUDHint", 12, true))

	for sit: Dictionary in situations:
		var card := _build_situation_card(sit)
		add_child(card)
		situation_cards.append(card)


func _build_situation_card(sit: Dictionary) -> PanelContainer:
	var sid := str(sit.get("id", ""))
	var assigned: Dictionary = assignments.get(sid, {}) if assignments.get(sid) is Dictionary else {}
	var assigned_id := str(assigned.get("member_id", ""))

	var card := PanelContainer.new()
	card.name = "SituationCard_" + sid
	card.theme_type_variation = "HUDPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)

	var badge := _make_label(str(sit.get("badge", "SITUATION")), "HUDCaption", 11, false)
	head.add_child(badge)

	var title := _make_label(str(sit.get("title", "")), "HUDTitle", 15, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	var status := _make_label("", "HUDOk", 12, false)
	status.name = "Status_" + sid
	if not assigned_id.is_empty():
		status.text = "✓ %s Assigned — In Progress" % str(assigned.get("member_name", assigned_id))
		status.theme_type_variation = "HUDOk"
	else:
		status.text = "Awaiting Assignment"
		status.theme_type_variation = "HUDAccent"
	head.add_child(status)
	status_labels[sid] = status

	col.add_child(_make_label(str(sit.get("summary", "")), "HUDLabel", 12, true))

	var row := HBoxContainer.new()
	row.name = "Candidates_" + sid
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(row)

	var candidates: Array = sit.get("candidates", [])
	for cand_raw in candidates:
		if not (cand_raw is Dictionary):
			continue
		var cand := cand_raw as Dictionary
		var mid := str(cand.get("id", ""))
		var m := _find_member(mid)
		var full_name := str(m.get("name", ROLE_TITLES.get(mid, mid)))
		var first_name := full_name.split(" ")[0]
		var role_txt := str(ROLE_TITLES.get(mid, CrewPage.role(mid)))
		var emotion := str(m.get("emotion", "neutral"))
		var work_state := str(m.get("work_state", "free"))
		var approach := str(cand.get("approach", "clear_scope"))

		var c_card := PanelContainer.new()
		c_card.name = "Candidate_%s_%s" % [sid, mid]
		c_card.theme_type_variation = "HUDCard"
		c_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c_card)

		var c_col := VBoxContainer.new()
		c_col.add_theme_constant_override("separation", 5)
		c_card.add_child(c_col)

		var who_row := HBoxContainer.new()
		who_row.add_theme_constant_override("separation", 8)
		c_col.add_child(who_row)

		var portrait := TextureRect.new()
		portrait.name = "Portrait_%s_%s" % [sid, mid]
		portrait.texture = CrewPage.face(mid, emotion)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		who_row.add_child(portrait)

		var name_col := VBoxContainer.new()
		name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_col.alignment = BoxContainer.ALIGNMENT_CENTER
		name_col.add_theme_constant_override("separation", 1)
		who_row.add_child(name_col)

		name_col.add_child(_make_label(full_name, "HUDLabel", 13, false))
		name_col.add_child(_make_label(role_txt, "HUDCaption", 11, false))
		if work_state == "working":
			name_col.add_child(_make_label("Currently on shift", "HUDHint", 10, false))

		c_col.add_child(_make_label(str(cand.get("note", "")), "HUDHint", 11, true))

		var btn := Button.new()
		btn.name = "Assign_%s_%s" % [sid, mid]
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 12)
		if assigned_id == mid:
			btn.text = "✓ %s Assigned — In Progress" % first_name
			btn.theme_type_variation = "HUDSelected"
			btn.disabled = true
		else:
			btn.text = "Assign %s" % first_name
			btn.theme_type_variation = "HUDButton"
			btn.disabled = false
			btn.pressed.connect(func() -> void: assign_member(sid, mid, approach))
		c_col.add_child(btn)
		assign_buttons["%s:%s" % [sid, mid]] = btn

	return card
