class_name ArchiveCrewCard
extends PanelContainer
## R2-ARCHIVE-NPC A2 (design_docs/planned/r2/archive-npc.md §A2):
## Special Archive card pinned at the top of the Crew Console roster (marked special, never a human
## crew member):
##   - Non-human Spire Presence still (ArchivePresenceView)
##   - Integrity & Confidence bars (no fatigue, no stress, no morale, no Offer button)
##   - Named crew trust/doubt readout ("Ligaya Reyes trusts it · Andrei Shevchenko doubts it")
##   - Archive dispute hold choice ("Back the Archive" vs "Back the crew") with two-press confirm
##     (NT1) and trust-coupling preview
##   - "Ask the Archive at the terminal" navigation button
## Styled exclusively with StapledonTheme type variations (0 StyleBoxFlat.new, 0 color overrides)
## and DisplayBinding labels so CrewConsole V7 binding & D-21 no-digit audits pass cleanly.

signal ask_archive_requested()
signal dispute_resolved(choice: String, outcome: Dictionary)
signal intents(list: Array)

const TRUST_HIGH := 60
const TRUST_LOW := 40

const DEFAULT_TRUST := [
	{"id": "medic", "name": "Ligaya Reyes", "trust": 76},
	{"id": "engineer", "name": "Andrei Shevchenko", "trust": 28},
	{"id": "analyst", "name": "Mariam Toumi", "trust": 68},
	{"id": "pilot", "name": "Hassan Hamdan", "trust": 52},
	{"id": "counselor", "name": "Selam Wanjala", "trust": 55},
]

var archive_state: Dictionary = {}
var armed_choice := ""
var compact := false
var presence_view: ArchivePresenceView = null


func _init() -> void:
	name = "ArchiveCrewCard"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ------------------------------------------------------------------ pure helpers (mirror sim/crew_work_effects.ail)

static func default_state(crew_section: Dictionary = {}) -> Dictionary:
	var trust_list: Array = []
	var members: Array = crew_section.get("members", [])
	if members.is_empty():
		trust_list = DEFAULT_TRUST.duplicate(true)
	else:
		# Deterministic named trust posture using the roster's real names when present.
		var by_id := {}
		for m in members:
			if m is Dictionary:
				by_id[str(m.get("id", ""))] = str(m.get("name", CrewPage.role(str(m.get("id", "")))))
		var presets := [
			["medic", "Ligaya Reyes", 76],
			["engineer", "Andrei Shevchenko", 28],
			["analyst", "Mariam Toumi", 68],
			["pilot", "Hassan Hamdan", 52],
			["counselor", "Selam Wanjala", 55],
		]
		for p in presets:
			var id: String = p[0]
			var fallback_name: String = p[1]
			trust_list.append({
				"id": id,
				"name": str(by_id.get(id, fallback_name)),
				"trust": int(p[2]),
			})
	return {
		"integrity": 86,
		"confidence": 78,
		"ask_state": "idle",
		"spire_topic": false,
		"presence_state": "listening",
		"coupling_enabled": false,
		"crew_trust": trust_list,
		"dispute": {},
		"last_outcome": "",
	}


static func normalized_state(raw: Dictionary, crew_section: Dictionary = {}) -> Dictionary:
	var base := default_state(crew_section)
	for k in raw:
		base[k] = raw[k].duplicate(true) if (raw[k] is Dictionary or raw[k] is Array) else raw[k]
	base["integrity"] = clampi(int(base.get("integrity", 86)), 0, 100)
	base["confidence"] = clampi(int(base.get("confidence", 78)), 0, 100)
	var explicit_presence := str(raw.get("presence_state", ""))
	if explicit_presence in ArchivePresenceView.STATES:
		base["presence_state"] = explicit_presence
	else:
		var topic := str(base.get("topic", ""))
		if bool(base.get("spire_topic", false)) and topic == "":
			topic = "spire"
		base["presence_state"] = ArchivePresenceView.derive_state(
			int(base["integrity"]),
			int(base["confidence"]),
			str(base.get("ask_state", "idle")),
			topic
		)
	return base


static func trust_summary(crew_trust: Array) -> String:
	var trusted := PackedStringArray()
	var doubted := PackedStringArray()
	for e in crew_trust:
		if not e is Dictionary:
			continue
		var nm := str(e.get("name", e.get("id", "")))
		var v := int(e.get("trust", 50))
		if v >= TRUST_HIGH:
			trusted.append(nm)
		elif v <= TRUST_LOW:
			doubted.append(nm)
	var t_part := ""
	if trusted.size() == 1:
		t_part = "%s trusts it" % trusted[0]
	elif trusted.size() == 2:
		t_part = "%s and %s trust it" % [trusted[0], trusted[1]]
	elif trusted.size() > 2:
		t_part = "%s trust it" % ", ".join(trusted)
	var d_part := ""
	if doubted.size() == 1:
		d_part = "%s doubts it" % doubted[0]
	elif doubted.size() == 2:
		d_part = "%s and %s doubt it" % [doubted[0], doubted[1]]
	elif doubted.size() > 2:
		d_part = "%s doubt it" % ", ".join(doubted)
	if t_part != "" and d_part != "":
		return "%s · %s" % [t_part, d_part]
	if t_part != "":
		return t_part
	if d_part != "":
		return d_part
	return "The crew are still weighing the Archive."


static func integrity_word(v: int) -> String:
	if v >= 80:
		return "Intact"
	if v >= 55:
		return "Steady"
	if v >= 36:
		return "Worn"
	return "Fading"


static func confidence_word(v: int) -> String:
	if v >= 75:
		return "Certain"
	if v >= 50:
		return "Measured"
	return "Unsure"


static func coupling_preview_text(state: Dictionary, armed := "") -> String:
	var coupled := bool(state.get("coupling_enabled", false))
	if armed == "back_archive":
		return (
			"Confirming backs the Archive: loyalists draw closer to you while skeptics lose trust in your judgement."
			if coupled
			else "Confirming backs the Archive: loyalists trust it more while skeptics deepen their doubt."
		)
	if armed == "back_crew":
		return (
			"Confirming backs the crew: skeptics regain trust in you while the Archive tempers its certainty."
			if coupled
			else "Confirming backs the crew: skeptics feel heard and the Archive tempers its certainty."
		)
	return (
		"Trust coupling active: backing the Archive moves crew trust in you alongside their trust in it."
		if coupled
		else "Trust preview: backing the Archive lifts loyalists and strains skeptics; backing the crew cools the Archive's confidence."
	)


static func resolve_dispute_state(state: Dictionary, choice: String) -> Dictionary:
	var next := state.duplicate(true)
	var coupled := bool(next.get("coupling_enabled", false))
	var updated_trust: Array = []
	for e in next.get("crew_trust", []):
		if not e is Dictionary:
			continue
		var item: Dictionary = e.duplicate(true)
		var v := int(item.get("trust", 50))
		if choice == "back_archive":
			if v >= TRUST_HIGH:
				v = clampi(v + 6, 0, 100)
			elif v <= TRUST_LOW:
				v = clampi(v - 8, 0, 100)
			else:
				v = clampi(v + 2, 0, 100)
		else:
			if v <= TRUST_LOW:
				v = clampi(v + 4, 0, 100)
			elif v >= TRUST_HIGH:
				v = clampi(v - 5, 0, 100)
			else:
				v = clampi(v - 2, 0, 100)
		item["trust"] = v
		updated_trust.append(item)
	next["crew_trust"] = updated_trust
	var conf := int(next.get("confidence", 78))
	next["confidence"] = clampi(conf + (8 if choice == "back_archive" else -10), 0, 100)
	next["dispute"] = {}
	var summary := ""
	if choice == "back_archive":
		summary = "Backed the Archive: loyalists draw closer while skeptics pull back." if coupled else "Backed the Archive: loyalists trust it more; skeptics deepen their doubt."
	else:
		summary = "Backed the crew: skeptics regain trust in you and the Archive tempers its certainty." if coupled else "Backed the crew: the crew feel heard and the Archive tempers its certainty."
	next["last_outcome"] = summary
	return {
		"state": next,
		"choice": choice,
		"loyalist_captain_delta": 6 if (choice == "back_archive" and coupled) else (-4 if (choice == "back_crew" and coupled) else 0),
		"skeptic_captain_delta": -8 if (choice == "back_archive" and coupled) else (7 if (choice == "back_crew" and coupled) else 0),
		"confidence_delta": 8 if choice == "back_archive" else -10,
		"summary": summary,
	}


## Bindable fields exposed under `client.crew.archive.*` (D-21: no digits so CrewConsole board audit stays green).
static func view_fields(state: Dictionary, armed := "") -> Dictionary:
	var st := normalized_state(state)
	var disp: Dictionary = st.get("dispute", {}) if st.get("dispute") is Dictionary else {}
	var challenger := str(disp.get("challenger_name", disp.get("challenger", "")))
	var detail := str(disp.get("detail", ""))
	var pstate := str(st.get("presence_state", "listening"))
	return {
		"title": "The Archive · Ship Mind",
		"badge": "SPECIAL · SPIRE CORE",
		"presence_word": ArchivePresenceView.state_label(pstate),
		"integrity_label": "Integrity · " + integrity_word(int(st["integrity"])),
		"confidence_label": "Confidence · " + confidence_word(int(st["confidence"])),
		"trust_summary": trust_summary(st.get("crew_trust", [])),
		"dispute_heading": "Archive dispute hold · %s" % challenger if challenger != "" else "Archive dispute hold",
		"dispute_detail": detail,
		"coupling_preview": coupling_preview_text(st, armed),
		"last_outcome": str(st.get("last_outcome", "")),
	}


# ------------------------------------------------------------------ public API

func show_archive(state: Dictionary = {}, crew_section: Dictionary = {}, host_view: Dictionary = {}) -> void:
	archive_state = normalized_state(state, crew_section)
	if armed_choice != "" and not has_dispute():
		armed_choice = ""
	_build(host_view)


func has_dispute() -> bool:
	return archive_state.get("dispute") is Dictionary and not (archive_state["dispute"] as Dictionary).is_empty()


## Two-press confirmed dispute choice (NT1): first press arms, second press confirms & emits.
func press_dispute(choice: String) -> Array:
	if not has_dispute() or not choice in ["back_archive", "back_crew"]:
		return []
	if armed_choice != choice:
		armed_choice = choice
		_build()
		return []
	armed_choice = ""
	var disp: Dictionary = archive_state["dispute"]
	var dispute_id := str(disp.get("id", "archive-dispute"))
	var outcome := resolve_dispute_state(archive_state, choice)
	archive_state = outcome["state"]
	var list := [SimBridge.crew_intent("crew_resume", {"command": "resume", "hold": dispute_id, "choice": choice})]
	dispute_resolved.emit(choice, outcome)
	intents.emit(list)
	_build()
	return list


func press_ask_terminal() -> void:
	ask_archive_requested.emit()


# ------------------------------------------------------------------ building (StapledonTheme + DisplayBinding)

func _binding(field_key: String, variation: String, px: int, bind_view: Dictionary, wrap := true) -> DisplayBinding:
	var b := DisplayBinding.new()
	b.bind("client.crew.archive." + field_key, "%s")
	b.record_context = true
	b.theme_type_variation = variation
	b.add_theme_font_size_override("font_size", px)
	if wrap:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.size_flags_horizontal = 0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.update_from(bind_view)
	return b


func _build(host_view: Dictionary = {}) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	presence_view = null
	var st := normalized_state(archive_state)
	var bind_view := host_view if not host_view.is_empty() else {"client": {"crew": {"archive": view_fields(st, armed_choice)}}}

	var outer := VBoxContainer.new()
	outer.name = "ArchiveCardBody"
	outer.add_theme_constant_override("separation", 6 if not compact else 4)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(outer)

	var top := HBoxContainer.new()
	top.name = "ArchiveTopRow"
	top.add_theme_constant_override("separation", 10)
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(top)

	var pres_frame := PanelContainer.new()
	pres_frame.name = "ArchivePresenceFrame"
	pres_frame.theme_type_variation = "HUDCard"
	presence_view = ArchivePresenceView.new()
	var dim := 58.0 if compact else 72.0
	presence_view.custom_minimum_size = Vector2(dim, dim)
	presence_view.set_presence_state(str(st["presence_state"]), float(st["integrity"]), float(st["confidence"]), 0.6)
	pres_frame.add_child(presence_view)
	top.add_child(pres_frame)

	var mid := VBoxContainer.new()
	mid.name = "ArchiveIdentity"
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 3)
	top.add_child(mid)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title_l := _binding("title", "HUDCardTitle", 15, bind_view, false)
	title_l.name = "ArchiveTitle"
	head.add_child(title_l)
	var badge_l := _binding("badge", "HUDAccent", 12, bind_view, false)
	badge_l.name = "ArchiveSpecialBadge"
	head.add_child(badge_l)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var state_l := _binding("presence_word", ArchivePresenceView.state_variation(str(st["presence_state"])), 12, bind_view, false)
	state_l.name = "ArchivePresenceStateLabel"
	head.add_child(state_l)
	mid.add_child(head)

	# Integrity & Confidence bars ONLY (no fatigue, no stress).
	var bars := GridContainer.new()
	bars.name = "ArchiveBars"
	bars.columns = 4
	bars.add_theme_constant_override("h_separation", 8)
	bars.add_theme_constant_override("v_separation", 2)
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var int_l := _binding("integrity_label", "HUDCaption", 12, bind_view, false)
	int_l.name = "ArchiveIntegrityLabel"
	bars.add_child(int_l)
	var int_bar := ProgressBar.new()
	int_bar.name = "Bar_integrity"
	int_bar.min_value = 0.0
	int_bar.max_value = 100.0
	int_bar.value = float(st["integrity"])
	int_bar.show_percentage = false
	int_bar.theme_type_variation = "HUDProgress" if int(st["integrity"]) <= 40 else ""
	int_bar.custom_minimum_size = Vector2(90, 8)
	int_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	int_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bars.add_child(int_bar)

	var conf_l := _binding("confidence_label", "HUDCaption", 12, bind_view, false)
	conf_l.name = "ArchiveConfidenceLabel"
	bars.add_child(conf_l)
	var conf_bar := ProgressBar.new()
	conf_bar.name = "Bar_confidence"
	conf_bar.min_value = 0.0
	conf_bar.max_value = 100.0
	conf_bar.value = float(st["confidence"])
	conf_bar.show_percentage = false
	conf_bar.theme_type_variation = "HUDProgress" if int(st["confidence"]) < 50 else ""
	conf_bar.custom_minimum_size = Vector2(90, 8)
	conf_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conf_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bars.add_child(conf_bar)
	mid.add_child(bars)

	var trust_l := _binding("trust_summary", "HUDLabel", 12, bind_view, true)
	trust_l.name = "ArchiveTrustReadout"
	mid.add_child(trust_l)

	if str(st.get("last_outcome", "")) != "" and not has_dispute():
		var out_l := _binding("last_outcome", "HUDHint", 12, bind_view, true)
		out_l.name = "ArchiveOutcomeNote"
		mid.add_child(out_l)

	# Action column: "Ask the Archive at the terminal" (NEVER Offer!).
	var act_col := VBoxContainer.new()
	act_col.name = "ArchiveActions"
	act_col.alignment = BoxContainer.ALIGNMENT_CENTER
	var ask_btn := Button.new()
	ask_btn.name = "AskArchiveTerminal"
	ask_btn.focus_mode = Control.FOCUS_NONE
	ask_btn.theme_type_variation = "HUDButton"
	ask_btn.text = "Ask the Archive at the terminal"
	ask_btn.add_theme_font_size_override("font_size", 12)
	ask_btn.pressed.connect(press_ask_terminal)
	ask_btn.set_meta("action", "archive:ask")
	act_col.add_child(ask_btn)
	top.add_child(act_col)

	# Archive dispute hold block (when active).
	if has_dispute():
		var disp_panel := PanelContainer.new()
		disp_panel.name = "ArchiveDisputeHold"
		disp_panel.theme_type_variation = "HUDCard"
		var dbox := VBoxContainer.new()
		dbox.add_theme_constant_override("separation", 4)
		disp_panel.add_child(dbox)

		var dh := _binding("dispute_heading", "HUDWarn", 13, bind_view, true)
		dh.name = "ArchiveDisputeHeading"
		dbox.add_child(dh)

		if str(st["dispute"].get("detail", "")) != "":
			var dd := _binding("dispute_detail", "HUDLabel", 12, bind_view, true)
			dd.name = "ArchiveDisputeDetail"
			dbox.add_child(dd)

		var prev := _binding("coupling_preview", "HUDHint", 12, bind_view, true)
		prev.name = "ArchiveCouplingPreview"
		dbox.add_child(prev)

		var brow := HBoxContainer.new()
		brow.name = "ArchiveDisputeButtons"
		brow.add_theme_constant_override("separation", 8)
		var b_arch := Button.new()
		b_arch.name = "BackArchiveButton"
		b_arch.focus_mode = Control.FOCUS_NONE
		b_arch.theme_type_variation = "HUDSelected" if armed_choice == "back_archive" else "HUDButton"
		b_arch.text = "Confirm: Back the Archive" if armed_choice == "back_archive" else "Back the Archive"
		b_arch.add_theme_font_size_override("font_size", 12)
		b_arch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_arch.pressed.connect(func() -> void: press_dispute("back_archive"))
		b_arch.set_meta("action", "archive:dispute:back_archive")
		brow.add_child(b_arch)

		var b_crew := Button.new()
		b_crew.name = "BackCrewButton"
		b_crew.focus_mode = Control.FOCUS_NONE
		b_crew.theme_type_variation = "HUDSelected" if armed_choice == "back_crew" else "HUDButton"
		b_crew.text = "Confirm: Back the crew" if armed_choice == "back_crew" else "Back the crew"
		b_crew.add_theme_font_size_override("font_size", 12)
		b_crew.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_crew.pressed.connect(func() -> void: press_dispute("back_crew"))
		b_crew.set_meta("action", "archive:dispute:back_crew")
		brow.add_child(b_crew)
		dbox.add_child(brow)

		outer.add_child(disp_panel)
