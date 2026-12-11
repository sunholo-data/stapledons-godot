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

const ROLE_GLYPHS := {
	"medic": "✚",
	"engineer": "⚙",
	"analyst": "◈",
	"pilot": "✦",
	"counselor": "🤝",
}

const DEFAULT_MEMBERS := [
	{"id": "medic", "name": "Farah Khan", "emotion": "neutral", "work_state": "free", "indicators": {"morale": 65.0, "fatigue": 25.0, "stress": 35.0}, "trust": 60.0},
	{"id": "engineer", "name": "Elena Horvat", "emotion": "neutral", "work_state": "free", "indicators": {"morale": 68.0, "fatigue": 30.0, "stress": 35.0}, "trust": 60.0},
	{"id": "analyst", "name": "Mariam Toumi", "emotion": "neutral", "work_state": "free", "indicators": {"morale": 64.0, "fatigue": 22.0, "stress": 30.0}, "trust": 60.0},
	{"id": "pilot", "name": "Hassan Hamdan", "emotion": "neutral", "work_state": "free", "indicators": {"morale": 72.0, "fatigue": 20.0, "stress": 28.0}, "trust": 60.0},
	{"id": "counselor", "name": "Selam Wanjala", "emotion": "neutral", "work_state": "free", "indicators": {"morale": 70.0, "fatigue": 24.0, "stress": 30.0}, "trust": 60.0},
]

const SHIP_SITUATIONS := [
	{
		"id": "hydroponic_drift",
		"badge": "🌱 GARDENS",
		"title": "Commons Hydroponic Drift",
		"summary": "Nitrate balance is slipping in the lower garden beds and needs a steady hand before harvest.",
		"candidates": [
			{"id": "medic", "approach": "clear_scope", "tag": "✦ Methodical · Morale +", "note": "Methodical · Protects morale, takes 1 shift."},
			{"id": "engineer", "approach": "stage_plan", "tag": "⚡ Direct · Fast Fix", "note": "Direct · Fast resolution, uses extra power."},
			{"id": "counselor", "approach": "ask_advice", "tag": "🤝 Collaborative · Trust +", "note": "Collaborative · Calms gardeners, builds trust."},
		],
	},
	{
		"id": "sky_signal_triage",
		"badge": "📡 BOW ARRAY",
		"title": "Faint Sky Signal Triage",
		"summary": "Receiver logs show narrowband interference on the bow dish that needs careful sorting.",
		"candidates": [
			{"id": "analyst", "approach": "clear_scope", "tag": "◈ Analytical · Low Strain", "note": "Analytical · Separates real leads cleanly, low strain."},
			{"id": "pilot", "approach": "explain_priority", "tag": "✦ Swift · Helm Ready", "note": "Swift · Re-aims bow array fast, keeps helm ready."},
			{"id": "engineer", "approach": "stage_plan", "tag": "⚙ Hardware · Saves Comp", "note": "Hardware-first · Filters dish noise, saves compute."},
		],
	},
	{
		"id": "founder_homesickness",
		"badge": "🤝 MORALE",
		"title": "Founder Homesickness",
		"summary": "Older citizens are gathering at the Comms wall asking for fresh word from Earth.",
		"candidates": [
			{"id": "counselor", "approach": "ask_advice", "tag": "🤝 Open Watch · Morale +", "note": "Empathetic · Holds an open watch, steadies morale."},
			{"id": "medic", "approach": "clear_scope", "tag": "✚ Grounded · Fatigue −", "note": "Grounded · Checks strained elders, eases fatigue."},
			{"id": "analyst", "approach": "explain_priority", "tag": "◈ Transparent · Sol Lag", "note": "Transparent · Shares verified Sol light-lag timelines."},
		],
	},
	{
		"id": "spire_harmonic_hum",
		"badge": "✦ ARCHIVE",
		"title": "Spire Harmonic Hum",
		"summary": "Archive memory sensors report a faint calibration tremor along the central mast.",
		"candidates": [
			{"id": "engineer", "approach": "stage_plan", "tag": "⚙ Thorough · Damps Mast", "note": "Thorough · Damps mast struts, protects Archive memory."},
			{"id": "analyst", "approach": "clear_scope", "tag": "◈ Diagnostic · Clarity +", "note": "Diagnostic · Logs tremor spectra, preserves clarity."},
			{"id": "pilot", "approach": "explain_priority", "tag": "✦ Cautious · 0 Power Spike", "note": "Cautious · Trims ship attitude, zero power spike."},
		],
	},
]

const PORTRAIT_SIZE := 50.0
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
	add_theme_constant_override("separation", 6)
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
		var opt_texts := {}
		if q.get("options") is Array:
			for opt_raw in (q.options as Array):
				if opt_raw is Dictionary:
					opt_texts[str(opt_raw.get("approach", ""))] = str(opt_raw.get("text", ""))
		var alt_id := "counselor" if actor != "counselor" else "engineer"
		var third_id := "analyst" if actor != "analyst" and alt_id != "analyst" else "pilot"
		out.append({
			"id": sid,
			"badge": "CREW PRIORITY",
			"title": "%s Needs a Decision" % first_name,
			"summary": prompt_txt,
			"issue": str(q.get("issue", "")),
			"candidates": [
				{"id": actor, "approach": "clear_scope", "tag": "✦ Clarify Scope · Trust +", "note": "Clarify scope directly · Builds trust, steady pace.", "offer_text": str(opt_texts.get("clear_scope", ""))},
				{"id": alt_id, "approach": "ask_advice", "tag": "🤝 Second Voice · Balanced", "note": "Bring a second voice · Eases tension, balanced pace.", "offer_text": str(opt_texts.get("ask_advice", ""))},
				{"id": third_id, "approach": "stage_plan", "tag": "⚙ Staged Plan · Strain −", "note": "Break into stages · Lower strain, takes extra time.", "offer_text": str(opt_texts.get("stage_plan", opt_texts.get("explain_priority", "")))},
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
				{"id": actor, "approach": "clear_scope", "tag": "✦ Hear Out · Steady", "note": "Hear them out · Restores momentum cleanly."},
				{"id": alt_id, "approach": "ask_advice", "tag": "🤝 Relieve Watch · Morale +", "note": "Step in to relieve · Protects crew wellbeing."},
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


func _make_tip_badge(tip: String, badge_name := "") -> Label:
	var b := _make_label("[?]", "HUDCaption", 11, false)
	if not badge_name.is_empty():
		b.name = badge_name
	b.tooltip_text = tip
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b


func _make_mini_meter(label_txt: String, value: float, warn: bool, bar_name: String, tip: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.tooltip_text = tip
	var lbl := _make_label(label_txt, "HUDHint", 10, false)
	lbl.custom_minimum_size = Vector2(28, 0)
	lbl.tooltip_text = tip
	row.add_child(lbl)
	var bar := ProgressBar.new()
	bar.name = bar_name
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(44, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.theme_type_variation = "HUDProgress" if warn else ""
	bar.tooltip_text = tip
	row.add_child(bar)
	return row


func _rebuild_ui() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	situation_cards.clear()
	assign_buttons.clear()
	status_labels.clear()

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	add_child(head_row)
	var intro := _make_label("Active Shipboard Situations — Pick an Officer", "HUDCardTitle", 14, false)
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(intro)
	head_row.add_child(_make_tip_badge(
		"Each officer brings a different specialty, morale reserve, and approach trade-off. Hover any situation or portrait card for full background and assign one officer per situation.",
		"CrewDeckTip"))

	for sit: Dictionary in situations:
		var card := _build_situation_card(sit)
		add_child(card)
		situation_cards.append(card)


func _build_situation_card(sit: Dictionary) -> PanelContainer:
	var sid := str(sit.get("id", ""))
	var assigned: Dictionary = assignments.get(sid, {}) if assignments.get(sid) is Dictionary else {}
	var assigned_id := str(assigned.get("member_id", ""))
	var summary_txt := str(sit.get("summary", ""))
	var sit_tip := "%s — %s\n%s" % [str(sit.get("badge", "SITUATION")), str(sit.get("title", "")), summary_txt]

	var card := PanelContainer.new()
	card.name = "SituationCard_" + sid
	card.theme_type_variation = "HUDPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = sit_tip

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)

	var badge := _make_label(str(sit.get("badge", "SITUATION")), "HUDCaption", 10, false)
	badge.tooltip_text = sit_tip
	head.add_child(badge)

	var title := _make_label(str(sit.get("title", "")), "HUDTitle", 14, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.tooltip_text = sit_tip
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	head.add_child(title)

	head.add_child(_make_tip_badge(sit_tip, "SituationTip_" + sid))

	var status := _make_label("", "HUDOk", 11, false)
	status.name = "Status_" + sid
	if not assigned_id.is_empty():
		status.text = "✓ %s Assigned — In Progress" % str(assigned.get("member_name", assigned_id))
		status.theme_type_variation = "HUDOk"
	else:
		status.text = "Awaiting Assignment"
		status.theme_type_variation = "HUDAccent"
	head.add_child(status)
	status_labels[sid] = status

	var row := HBoxContainer.new()
	row.name = "Candidates_" + sid
	row.add_theme_constant_override("separation", 6)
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
		var role_glyph := str(ROLE_GLYPHS.get(mid, "◈"))
		var emotion := str(m.get("emotion", "neutral"))
		var work_state := str(m.get("work_state", "free"))
		var approach := str(cand.get("approach", "clear_scope"))
		var ind: Dictionary = m.get("indicators", {}) if m.get("indicators") is Dictionary else {}
		var morale := float(ind.get("morale", 65.0))
		var fatigue := float(ind.get("fatigue", 25.0))
		var stress := float(ind.get("stress", 35.0))
		var trust := float(m.get("trust", 60.0))
		var note_txt := str(cand.get("note", ""))
		var offer_txt := str(cand.get("offer_text", ""))
		var tag_txt := str(cand.get("tag", note_txt.split("·")[0].strip_edges()))

		var cand_tip := "%s · %s\n• Approach: %s\n• Morale %.0f%% · Fatigue %.0f%% · Stress %.0f%% · Trust %.0f%%" % [
			full_name, role_txt, note_txt, morale, fatigue, stress, trust
		]
		if not offer_txt.is_empty():
			cand_tip += "\n• Response: \"%s\"" % offer_txt
		if not summary_txt.is_empty():
			cand_tip += "\n• Situation: %s" % summary_txt

		var c_card := PanelContainer.new()
		c_card.name = "Candidate_%s_%s" % [sid, mid]
		c_card.theme_type_variation = "HUDCard"
		c_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_card.tooltip_text = cand_tip
		row.add_child(c_card)

		var c_col := VBoxContainer.new()
		c_col.add_theme_constant_override("separation", 4)
		c_card.add_child(c_col)

		var who_row := HBoxContainer.new()
		who_row.add_theme_constant_override("separation", 6)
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
		name_col.add_theme_constant_override("separation", 2)
		who_row.add_child(name_col)

		var name_lbl := _make_label(full_name, "HUDLabel", 12, false)
		name_lbl.tooltip_text = cand_tip
		name_col.add_child(name_lbl)

		var role_line := "%s %s%s" % [role_glyph, role_txt, " · On Shift" if work_state == "working" else ""]
		var role_lbl := _make_label(role_line, "HUDCaption", 10, false)
		role_lbl.tooltip_text = cand_tip
		name_col.add_child(role_lbl)

		name_col.add_child(_make_mini_meter("Mor", morale, morale < 40.0, "MoraleBar_%s_%s" % [sid, mid], "Morale: %.0f%%" % morale))
		name_col.add_child(_make_mini_meter("Fat", fatigue, fatigue >= 60.0, "FatigueBar_%s_%s" % [sid, mid], "Fatigue: %.0f%%" % fatigue))

		var tag_row := HBoxContainer.new()
		tag_row.add_theme_constant_override("separation", 4)
		c_col.add_child(tag_row)
		var tag_lbl := _make_label(tag_txt, "HUDAccent", 10, false)
		tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_lbl.tooltip_text = cand_tip
		tag_row.add_child(tag_lbl)
		tag_row.add_child(_make_tip_badge(cand_tip, "CandidateTip_%s_%s" % [sid, mid]))

		var btn := Button.new()
		btn.name = "Assign_%s_%s" % [sid, mid]
		btn.tooltip_text = cand_tip
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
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
