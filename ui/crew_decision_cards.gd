class_name CrewDecisionCards
extends VBoxContainer
## Wave 9 W9-4 / Wave 15 Slice C: Visual Situation -> Assign-a-Crew-Member Deck
## with Live Ship Resource Baselines, Explicit Scope (Officer vs Ship-Wide),
## Quantified Gain/Cost Trade-Offs, Hold/Conserve Controls, and 1-Situation-Per-Officer Exclusivity.
##
## Styled strictly with StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
##
## A press on Assign or Reassign decides nothing here (D-56, D-228 A): it is reported as
## assign_pressed, and CrewConsole, which alone holds the armed decision, arms on the first press and
## calls assign_member on the second. show_armed() draws what the console says is armed.

signal assign_pressed(member_id: String, situation_id: String, approach_tag: String)
signal assign_requested(member_id: String, situation_id: String, approach_tag: String)
signal member_inspected(member_id: String)
signal resource_impact_changed(net_deltas: Dictionary)
signal assignment_held(situation_id: String, prev_member_id: String)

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

const DEFAULT_SHIP_BASELINES := {
	"biodome": 81.0,
	"power": 88.0,
	"trust": 60.0,
	"free_compute": 3,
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
		"unresolved_risk": "⚠ If unassigned: −6% Biodome Reserves next watch",
		"candidates": [
			{
				"id": "medic",
				"approach": "clear_scope",
				"tag": "✦ Methodical · Zero Power",
				"note": "Methodical · Protects ship-wide morale, uses zero reactor power over 1 shift.",
				"gain_text": "▲ +6% Biodome · +4% Ship-Wide Morale",
				"cost_text": "▼ Cost: +12% {name} Fatigue · 1 Shift (0% Power)",
				"deltas": {"biodome_pct": 6.0, "power_pct": 0.0, "ship_morale_pct": 4.0, "trust_pct": 0.0, "compute_used": 0, "officer_fatigue_pct": 12.0, "officer_morale_pct": 4.0},
			},
			{
				"id": "engineer",
				"approach": "stage_plan",
				"tag": "⚡ Direct · Instant Half-Shift",
				"note": "Direct hardware flush · Fast half-shift recovery, draws reactor power and heavy strain.",
				"gain_text": "▲ +10% Biodome (Half-shift fix)",
				"cost_text": "▼ Cost: −6% Reactor Power · +18% {name} Fatigue",
				"deltas": {"biodome_pct": 10.0, "power_pct": -6.0, "ship_morale_pct": 0.0, "trust_pct": 0.0, "compute_used": 0, "officer_fatigue_pct": 18.0, "officer_morale_pct": -2.0},
			},
			{
				"id": "counselor",
				"approach": "ask_advice",
				"tag": "🤝 Collaborative · Civic Trust",
				"note": "Collaborative · Coordinates citizen gardeners with Archive telemetry, raises town trust.",
				"gain_text": "▲ +5% Biodome · +7% Town Trust",
				"cost_text": "▼ Cost: −1 Free Compute · +10% {name} Fatigue",
				"deltas": {"biodome_pct": 5.0, "power_pct": 0.0, "ship_morale_pct": 2.0, "trust_pct": 7.0, "compute_used": 1, "officer_fatigue_pct": 10.0, "officer_morale_pct": 3.0},
			},
		],
	},
	{
		"id": "sky_signal_triage",
		"badge": "📡 BOW ARRAY",
		"title": "Faint Sky Signal Triage",
		"summary": "Receiver logs show narrowband interference on the bow dish that needs careful sorting.",
		"unresolved_risk": "⚠ If unassigned: −15% Faint Signal SNR on Bow Array",
		"candidates": [
			{
				"id": "analyst",
				"approach": "clear_scope",
				"tag": "◈ Analytical · Spectral Sort",
				"note": "Analytical · Separates real leads cleanly using one free compute partition.",
				"gain_text": "▲ +18% Bow Signal SNR · +2% Ship-Wide Morale",
				"cost_text": "▼ Cost: −1 Free Compute · +12% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 2.0, "trust_pct": 0.0, "compute_used": 1, "officer_fatigue_pct": 12.0, "officer_morale_pct": 4.0},
			},
			{
				"id": "pilot",
				"approach": "explain_priority",
				"tag": "✦ Swift · Helm Ready",
				"note": "Swift · Re-aims bow array fast via reaction thrusters, saves compute at power cost.",
				"gain_text": "▲ +14% Bow Signal SNR (Half-shift)",
				"cost_text": "▼ Cost: −5% Reactor Power · +16% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": -5.0, "ship_morale_pct": 0.0, "trust_pct": 2.0, "compute_used": 0, "officer_fatigue_pct": 16.0, "officer_morale_pct": 0.0},
			},
			{
				"id": "engineer",
				"approach": "stage_plan",
				"tag": "⚙ Hardware · Saves Compute",
				"note": "Hardware-first · Filters dish noise at the waveguide, saves compute with higher fatigue.",
				"gain_text": "▲ +12% Bow Signal SNR (0 Compute)",
				"cost_text": "▼ Cost: −4% Reactor Power · +18% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": -4.0, "ship_morale_pct": 0.0, "trust_pct": 0.0, "compute_used": 0, "officer_fatigue_pct": 18.0, "officer_morale_pct": -2.0},
			},
		],
	},
	{
		"id": "founder_homesickness",
		"badge": "🤝 MORALE",
		"title": "Founder Homesickness",
		"summary": "Older citizens are gathering at the Comms wall asking for fresh word from Earth.",
		"unresolved_risk": "⚠ If unassigned: −5% Ship-Wide Crew Morale",
		"candidates": [
			{
				"id": "counselor",
				"approach": "ask_advice",
				"tag": "🤝 Open Watch · Ship Morale",
				"note": "Empathetic · Holds an open watch in Commons, lifts ship-wide morale and town trust.",
				"gain_text": "▲ +7% Ship-Wide Morale · +6% Town Trust",
				"cost_text": "▼ Cost: +14% {name} Fatigue · 1 Shift (0% Power)",
				"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 7.0, "trust_pct": 6.0, "compute_used": 0, "officer_fatigue_pct": 14.0, "officer_morale_pct": 3.0},
			},
			{
				"id": "medic",
				"approach": "clear_scope",
				"tag": "✚ Grounded · Elder Care",
				"note": "Grounded · Checks strained elders and garden clinics, steadies morale with zero power.",
				"gain_text": "▲ +5% Ship-Wide Morale · +3% Biodome",
				"cost_text": "▼ Cost: +15% {name} Fatigue · 1 Shift (0% Power)",
				"deltas": {"biodome_pct": 3.0, "power_pct": 0.0, "ship_morale_pct": 5.0, "trust_pct": 3.0, "compute_used": 0, "officer_fatigue_pct": 15.0, "officer_morale_pct": 2.0},
			},
			{
				"id": "analyst",
				"approach": "explain_priority",
				"tag": "◈ Transparent · Sol Lag",
				"note": "Transparent · Publishes verified Sol light-lag charts, costs 1 compute but light fatigue.",
				"gain_text": "▲ +4% Ship-Wide Morale · +5% Town Trust",
				"cost_text": "▼ Cost: −1 Free Compute · +9% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 4.0, "trust_pct": 5.0, "compute_used": 1, "officer_fatigue_pct": 9.0, "officer_morale_pct": 2.0},
			},
		],
	},
	{
		"id": "spire_harmonic_hum",
		"badge": "✦ ARCHIVE",
		"title": "Spire Harmonic Hum",
		"summary": "Archive memory sensors report a faint calibration tremor along the central mast.",
		"unresolved_risk": "⚠ If unassigned: −5% Spire Archive Clarity",
		"candidates": [
			{
				"id": "engineer",
				"approach": "stage_plan",
				"tag": "⚙ Thorough · Damps Mast",
				"note": "Thorough · Damps mast struts directly, protects Archive memory at high power cost.",
				"gain_text": "▲ +8% Spire Clarity · Protects Memory",
				"cost_text": "▼ Cost: −7% Reactor Power · +18% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": -7.0, "ship_morale_pct": 1.0, "trust_pct": 0.0, "compute_used": 0, "officer_fatigue_pct": 18.0, "officer_morale_pct": -2.0},
			},
			{
				"id": "analyst",
				"approach": "clear_scope",
				"tag": "◈ Diagnostic · Saves Power",
				"note": "Diagnostic · Logs tremor spectra via Archive compute, saves reactor power.",
				"gain_text": "▲ +6% Spire Clarity · +3% Town Trust",
				"cost_text": "▼ Cost: −1 Free Compute · +11% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 2.0, "trust_pct": 3.0, "compute_used": 1, "officer_fatigue_pct": 11.0, "officer_morale_pct": 3.0},
			},
			{
				"id": "pilot",
				"approach": "explain_priority",
				"tag": "✦ Cautious · 0 Compute",
				"note": "Cautious · Trims ship attitude thrusters, zero compute load and moderate power.",
				"gain_text": "▲ +5% Spire Clarity · 0 Compute Used",
				"cost_text": "▼ Cost: −4% Reactor Power · +13% {name} Fatigue",
				"deltas": {"biodome_pct": 0.0, "power_pct": -4.0, "ship_morale_pct": 1.0, "trust_pct": 0.0, "compute_used": 0, "officer_fatigue_pct": 13.0, "officer_morale_pct": 2.0},
			},
		],
	},
]

const PORTRAIT_SIZE := 42.0
const MAX_SITUATIONS := 3

var crew_data: Dictionary = {}
var situations: Array = []
var assignments: Dictionary = {} # situation_id -> {situation_id, member_id, member_name, first_name, approach, status, deltas}
var held_situations: Dictionary = {} # situation_id -> true (explicitly deferred to conserve resources)
var ship_baselines: Dictionary = DEFAULT_SHIP_BASELINES.duplicate(true)
var _baseline_overrides: Dictionary = {}
var net_deltas: Dictionary = {}
var summary_bar: PanelContainer = null
var situation_cards: Array = []
var assign_buttons: Dictionary = {} # "situation_id:member_id" -> Button
var shown_armed := "" # the assign_buttons key drawn as armed; CrewConsole.armed decides it
var hold_buttons: Dictionary = {} # situation_id -> Button
var status_labels: Dictionary = {} # situation_id -> Label


func _init() -> void:
	name = "CrewDecisionCards"
	theme = StapledonTheme.theme()
	add_theme_constant_override("separation", 4)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _make_label(text: String, variation := "HUDLabel", font_size := 13, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", font_size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func set_ship_baselines(b: Dictionary) -> void:
	for k: String in ["biodome", "power", "trust", "free_compute"]:
		if b.has(k):
			_baseline_overrides[k] = b[k]
	ship_baselines = _resolved_ship_baselines()
	net_deltas = _compute_net_deltas()
	if not situations.is_empty() or get_child_count() > 0:
		_rebuild_ui()


func show_situations(crew_section: Dictionary, assigned_map: Dictionary = {}) -> void:
	crew_data = crew_section.duplicate(true)
	ship_baselines = _resolved_ship_baselines()
	situations = _derive_situations(crew_data)
	for sid: String in assigned_map:
		var val: Variant = assigned_map[sid]
		var mid := ""
		var rec: Dictionary = {}
		if val is Dictionary:
			rec = (val as Dictionary).duplicate(true)
			mid = str(rec.get("member_id", ""))
		elif val is String and not (val as String).is_empty():
			mid = str(val)
			var m := _find_member(mid)
			var full_name := str(m.get("name", ROLE_TITLES.get(mid, mid)))
			rec = {
				"situation_id": sid,
				"member_id": mid,
				"member_name": full_name,
				"first_name": full_name.split(" ")[0],
				"status": "in_progress",
			}
		if not mid.is_empty():
			_evict_member_from_other_situations(mid, sid)
			if not (rec.get("deltas") is Dictionary) or (rec.get("deltas") as Dictionary).is_empty():
				rec["deltas"] = _candidate_deltas(sid, mid)
			assignments[sid] = rec
			held_situations.erase(sid)
	net_deltas = _compute_net_deltas()
	_rebuild_ui()


## The assign_buttons key of one candidate for one situation.
static func assign_key(situation_id: String, member_id: String) -> String:
	return "%s:%s" % [situation_id, member_id]


## Draw this Assign button as armed ("" for none), in place: the cards and their Hold marks stay.
func show_armed(key: String) -> void:
	shown_armed = key
	for k: String in assign_buttons:
		_dress_assign(k)


## Whether the deck still offers this assignment (its button is there and can be pressed).
func offers(key: String) -> bool:
	return assign_buttons.has(key) and not (assign_buttons[key] as Button).disabled


func _dress_assign(key: String) -> void:
	var btn := assign_buttons[key] as Button
	if btn.disabled:
		return # already assigned: nothing to confirm
	var is_armed := key == shown_armed
	btn.text = ("Confirm: " if is_armed else "") + str(btn.get_meta("label"))
	btn.theme_type_variation = "HUDSelected" if is_armed else "HUDButton"


func get_situations() -> Array:
	return situations.duplicate(true)


func get_net_deltas() -> Dictionary:
	return net_deltas.duplicate(true)


func get_effective_resources() -> Dictionary:
	var base_morale := _mean_crew_morale()
	var mor_d := float(net_deltas.get("ship_morale_pct", 0.0))
	var bio_d := float(net_deltas.get("biodome_pct", 0.0))
	var pow_d := float(net_deltas.get("power_pct", 0.0))
	var tr_d := float(net_deltas.get("trust_pct", 0.0))
	var comp_used := int(net_deltas.get("compute_used", 0))
	return {
		"ship_morale_base": base_morale,
		"ship_morale": clampf(base_morale + mor_d, 0.0, 100.0),
		"ship_morale_delta": mor_d,
		"biodome_base": float(ship_baselines.get("biodome", 81.0)),
		"biodome": clampf(float(ship_baselines.get("biodome", 81.0)) + bio_d, 0.0, 100.0),
		"biodome_delta": bio_d,
		"power_base": float(ship_baselines.get("power", 88.0)),
		"power": clampf(float(ship_baselines.get("power", 88.0)) + pow_d, 0.0, 100.0),
		"power_delta": pow_d,
		"trust_base": float(ship_baselines.get("trust", 60.0)),
		"trust": clampf(float(ship_baselines.get("trust", 60.0)) + tr_d, 0.0, 100.0),
		"trust_delta": tr_d,
		"free_compute_base": int(ship_baselines.get("free_compute", 3)),
		"free_compute": maxi(0, int(ship_baselines.get("free_compute", 3)) - comp_used),
		"compute_used": comp_used,
		"assigned_count": int(net_deltas.get("assigned_count", 0)),
		"total_officers": _members_list().size(),
	}


func assign_member(situation_id: String, member_id: String, approach_tag := "clear_scope") -> Dictionary:
	_evict_member_from_other_situations(member_id, situation_id)
	held_situations.erase(situation_id)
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
		"deltas": _candidate_deltas(situation_id, member_id),
	}
	assignments[situation_id] = record
	net_deltas = _compute_net_deltas()
	_rebuild_ui()
	resource_impact_changed.emit(net_deltas.duplicate(true))
	assign_requested.emit(member_id, situation_id, approach_tag)
	return record


func hold_situation(situation_id: String) -> void:
	var prev_mid := ""
	if assignments.has(situation_id) and assignments[situation_id] is Dictionary:
		prev_mid = str((assignments[situation_id] as Dictionary).get("member_id", ""))
		assignments.erase(situation_id)
		held_situations[situation_id] = true
	elif held_situations.has(situation_id):
		held_situations.erase(situation_id)
	else:
		held_situations[situation_id] = true
	net_deltas = _compute_net_deltas()
	_rebuild_ui()
	resource_impact_changed.emit(net_deltas.duplicate(true))
	assignment_held.emit(situation_id, prev_mid)


func _evict_member_from_other_situations(member_id: String, target_sid: String) -> void:
	var to_erase: Array[String] = []
	for sid: String in assignments:
		if sid == target_sid:
			continue
		var rec: Variant = assignments[sid]
		if rec is Dictionary and str((rec as Dictionary).get("member_id", "")) == member_id:
			to_erase.append(sid)
	for sid: String in to_erase:
		assignments.erase(sid)


func _assigned_situation_for(member_id: String) -> String:
	for sid: String in assignments:
		var rec: Variant = assignments[sid]
		if rec is Dictionary and str((rec as Dictionary).get("member_id", "")) == member_id:
			return sid
	return ""


func _situation_title(sid: String) -> String:
	for s_raw in situations:
		if s_raw is Dictionary and str((s_raw as Dictionary).get("id", "")) == sid:
			return str((s_raw as Dictionary).get("title", sid))
	for s_raw in SHIP_SITUATIONS:
		if s_raw is Dictionary and str((s_raw as Dictionary).get("id", "")) == sid:
			return str((s_raw as Dictionary).get("title", sid))
	return sid


func _candidate_deltas(sid: String, mid: String) -> Dictionary:
	for s_raw in situations:
		if s_raw is Dictionary and str((s_raw as Dictionary).get("id", "")) == sid:
			for c_raw in (s_raw as Dictionary).get("candidates", []):
				if c_raw is Dictionary and str((c_raw as Dictionary).get("id", "")) == mid:
					var d: Variant = (c_raw as Dictionary).get("deltas", {})
					if d is Dictionary:
						return (d as Dictionary).duplicate(true)
	for s_raw in SHIP_SITUATIONS:
		if s_raw is Dictionary and str((s_raw as Dictionary).get("id", "")) == sid:
			for c_raw in (s_raw as Dictionary).get("candidates", []):
				if c_raw is Dictionary and str((c_raw as Dictionary).get("id", "")) == mid:
					var d: Variant = (c_raw as Dictionary).get("deltas", {})
					if d is Dictionary:
						return (d as Dictionary).duplicate(true)
	return {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 0.0, "trust_pct": 0.0, "compute_used": 0, "officer_fatigue_pct": 12.0, "officer_morale_pct": 2.0}


func _compute_net_deltas() -> Dictionary:
	var totals := {
		"biodome_pct": 0.0,
		"power_pct": 0.0,
		"ship_morale_pct": 0.0,
		"trust_pct": 0.0,
		"compute_used": 0,
		"assigned_count": 0,
		"officer_deltas": {},
	}
	for sid: String in assignments:
		var rec: Variant = assignments[sid]
		if not (rec is Dictionary):
			continue
		var r := rec as Dictionary
		var mid := str(r.get("member_id", ""))
		if mid.is_empty():
			continue
		var d: Dictionary = r.get("deltas", {}) if (r.get("deltas") is Dictionary and not (r.get("deltas") as Dictionary).is_empty()) else _candidate_deltas(sid, mid)
		totals["biodome_pct"] = float(totals["biodome_pct"]) + float(d.get("biodome_pct", 0.0))
		totals["power_pct"] = float(totals["power_pct"]) + float(d.get("power_pct", 0.0))
		totals["ship_morale_pct"] = float(totals["ship_morale_pct"]) + float(d.get("ship_morale_pct", 0.0))
		totals["trust_pct"] = float(totals["trust_pct"]) + float(d.get("trust_pct", 0.0))
		totals["compute_used"] = int(totals["compute_used"]) + int(d.get("compute_used", 0))
		totals["assigned_count"] = int(totals["assigned_count"]) + 1
		var off_map: Dictionary = totals["officer_deltas"]
		off_map[mid] = {
			"fatigue_pct": float(d.get("officer_fatigue_pct", 0.0)),
			"morale_pct": float(d.get("officer_morale_pct", 0.0)),
			"situation_id": sid,
		}
	return totals


func _resolved_ship_baselines() -> Dictionary:
	var out := DEFAULT_SHIP_BASELINES.duplicate(true)
	if crew_data.get("ship_baselines") is Dictionary:
		var sb := crew_data["ship_baselines"] as Dictionary
		for k: String in ["biodome", "power", "trust", "free_compute"]:
			if sb.has(k):
				out[k] = sb[k]
	if crew_data.get("resources") is Array:
		for r_raw in (crew_data["resources"] as Array):
			if r_raw is Dictionary and str((r_raw as Dictionary).get("id", "")) == "compute":
				out["free_compute"] = int((r_raw as Dictionary).get("available", out["free_compute"]))
	for k: String in _baseline_overrides:
		out[k] = _baseline_overrides[k]
	return out


func _mean_crew_morale() -> float:
	var members := _members_list()
	if members.is_empty():
		return 68.0
	var total := 0.0
	var count := 0
	for m_raw in members:
		if m_raw is Dictionary:
			var ind: Dictionary = (m_raw as Dictionary).get("indicators", {}) if (m_raw as Dictionary).get("indicators") is Dictionary else {}
			total += float(ind.get("morale", 65.0))
			count += 1
	return total / float(maxi(count, 1))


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
			"unresolved_risk": "⚠ If unassigned: −6% Officer Morale · shift stalled",
			"issue": str(q.get("issue", "")),
			"candidates": [
				{
					"id": actor,
					"approach": "clear_scope",
					"tag": "✦ Clarify Scope · Trust +",
					"note": "Clarify scope directly · Builds trust and personal morale over 1 shift.",
					"gain_text": "▲ +6% Personal Morale · +5% Town Trust",
					"cost_text": "▼ Cost: +10% {name} Fatigue · 1 Shift (0% Power)",
					"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 3.0, "trust_pct": 5.0, "compute_used": 0, "officer_fatigue_pct": 10.0, "officer_morale_pct": 6.0},
					"offer_text": str(opt_texts.get("clear_scope", "")),
				},
				{
					"id": alt_id,
					"approach": "ask_advice",
					"tag": "🤝 Second Voice · Balanced",
					"note": "Bring a second voice · Lifts ship-wide morale using 1 free compute.",
					"gain_text": "▲ +5% Ship-Wide Morale · +4% Town Trust",
					"cost_text": "▼ Cost: −1 Free Compute · +12% {name} Fatigue",
					"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 5.0, "trust_pct": 4.0, "compute_used": 1, "officer_fatigue_pct": 12.0, "officer_morale_pct": 3.0},
					"offer_text": str(opt_texts.get("ask_advice", "")),
				},
				{
					"id": third_id,
					"approach": "stage_plan",
					"tag": "⚙ Staged Plan · Fast Resume",
					"note": "Stage the watch · Resumes work quickly at reactor power and fatigue cost.",
					"gain_text": "▲ +4% Personal Morale · Fast Watch Resume",
					"cost_text": "▼ Cost: −5% Reactor Power · +16% {name} Fatigue",
					"deltas": {"biodome_pct": 0.0, "power_pct": -5.0, "ship_morale_pct": 2.0, "trust_pct": 2.0, "compute_used": 0, "officer_fatigue_pct": 16.0, "officer_morale_pct": 4.0},
					"offer_text": str(opt_texts.get("stage_plan", opt_texts.get("explain_priority", ""))),
				},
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
			"unresolved_risk": "⚠ If unassigned: −5% Watch Readiness · shift held",
			"hold_id": str(h.get("id", "")),
			"candidates": [
				{
					"id": actor,
					"approach": "clear_scope",
					"tag": "✦ Hear Out · Steady",
					"note": "Hear them out · Restores momentum cleanly with zero reactor power.",
					"gain_text": "▲ +5% Personal Morale · Clears Hold",
					"cost_text": "▼ Cost: +12% {name} Fatigue · 1 Shift (0% Power)",
					"deltas": {"biodome_pct": 0.0, "power_pct": 0.0, "ship_morale_pct": 3.0, "trust_pct": 3.0, "compute_used": 0, "officer_fatigue_pct": 12.0, "officer_morale_pct": 5.0},
				},
				{
					"id": alt_id,
					"approach": "ask_advice",
					"tag": "🤝 Relieve Watch · Morale +",
					"note": "Step in to relieve · Lifts ship-wide morale at power and stamina cost.",
					"gain_text": "▲ +6% Ship-Wide Morale · Relieves Watch",
					"cost_text": "▼ Cost: −4% Reactor Power · +14% {name} Fatigue",
					"deltas": {"biodome_pct": 0.0, "power_pct": -4.0, "ship_morale_pct": 6.0, "trust_pct": 4.0, "compute_used": 0, "officer_fatigue_pct": 14.0, "officer_morale_pct": 4.0},
				},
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
	var b := _make_label("[?]", "HUDCaption", 10, false)
	if not badge_name.is_empty():
		b.name = badge_name
	b.tooltip_text = tip
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b


func _make_mini_meter(label_txt: String, value: float, warn: bool, bar_name: String, tip: String, label_name := "", label_var := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.tooltip_text = tip
	var lbl_variation := label_var if not label_var.is_empty() else ("HUDWarn" if warn else "HUDHint")
	var lbl := _make_label(label_txt, lbl_variation, 9, false)
	if not label_name.is_empty():
		lbl.name = label_name
	lbl.tooltip_text = tip
	row.add_child(lbl)
	var bar := ProgressBar.new()
	bar.name = bar_name
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(36, 5)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.theme_type_variation = "HUDProgress" if warn else ""
	bar.tooltip_text = tip
	row.add_child(bar)
	return row


func _fmt_pct_metric(prefix: String, base_val: float, delta: float) -> String:
	var cur := clampf(base_val + delta, 0.0, 100.0)
	if absf(delta) < 0.05:
		return "%s: %.0f%%" % [prefix, cur]
	var sign_s := "+" if delta > 0.0 else "−"
	return "%s: %.0f%% (%s%.0f%%)" % [prefix, cur, sign_s, absf(delta)]


func _metric_variation(val: float, delta: float, low_thresh: float) -> String:
	if delta > 0.05:
		return "HUDOk"
	if delta < -0.05 or val < low_thresh:
		return "HUDWarn"
	return "HUDValue"


func _build_summary_bar() -> PanelContainer:
	var eff := get_effective_resources()
	var bar := PanelContainer.new()
	bar.name = "ShipResourceSummaryBar"
	bar.theme_type_variation = "HUDPanel"
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.tooltip_text = "Live ship-wide resource baselines and active assignment deltas. Ship-Wide Crew Morale is the mean across all %d officers; individual officer cards show personal morale and fatigue." % int(eff["total_officers"])

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	bar.add_child(box)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	box.add_child(row1)

	var mor_box := HBoxContainer.new()
	mor_box.add_theme_constant_override("separation", 4)
	mor_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mor_val := float(eff["ship_morale"])
	var mor_d := float(eff["ship_morale_delta"])
	var mor_lbl := _make_label(_fmt_pct_metric("👥 Ship-Wide Crew Morale", float(eff["ship_morale_base"]), mor_d), _metric_variation(mor_val, mor_d, 45.0), 10, false)
	mor_lbl.name = "SummaryMoraleLabel"
	mor_lbl.tooltip_text = "Live mean morale across all %d officers (base %.0f%%, active delta %+.0f%%)." % [int(eff["total_officers"]), float(eff["ship_morale_base"]), mor_d]
	mor_box.add_child(mor_lbl)

	var mor_bar := ProgressBar.new()
	mor_bar.name = "ShipMoraleBar"
	mor_bar.min_value = 0.0
	mor_bar.max_value = 100.0
	mor_bar.value = mor_val
	mor_bar.show_percentage = false
	mor_bar.custom_minimum_size = Vector2(54, 6)
	mor_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mor_bar.theme_type_variation = "HUDProgress" if mor_val < 45.0 else ""
	mor_bar.tooltip_text = mor_lbl.tooltip_text
	mor_box.add_child(mor_bar)
	row1.add_child(mor_box)

	var bio_val := float(eff["biodome"])
	var bio_d := float(eff["biodome_delta"])
	var bio_lbl := _make_label(_fmt_pct_metric("🌱 Biodome", float(eff["biodome_base"]), bio_d), _metric_variation(bio_val, bio_d, 45.0), 10, false)
	bio_lbl.name = "SummaryBiodomeLabel"
	bio_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bio_lbl.tooltip_text = "Commons biodome reserves (base %.0f%%, active delta %+.0f%%)." % [float(eff["biodome_base"]), bio_d]
	row1.add_child(bio_lbl)

	var pow_val := float(eff["power"])
	var pow_d := float(eff["power_delta"])
	var pow_lbl := _make_label(_fmt_pct_metric("⚡ Reactor Power", float(eff["power_base"]), pow_d), _metric_variation(pow_val, pow_d, 40.0), 10, false)
	pow_lbl.name = "SummaryPowerLabel"
	pow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pow_lbl.tooltip_text = "Reactor power reserve (base %.0f%%, active delta %+.0f%%)." % [float(eff["power_base"]), pow_d]
	row1.add_child(pow_lbl)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	box.add_child(row2)

	var tr_val := float(eff["trust"])
	var tr_d := float(eff["trust_delta"])
	var tr_lbl := _make_label(_fmt_pct_metric("🤝 Town Trust", float(eff["trust_base"]), tr_d), _metric_variation(tr_val, tr_d, 40.0), 10, false)
	tr_lbl.name = "SummaryTrustLabel"
	tr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_lbl.tooltip_text = "Commons citizen trust (base %.0f%%, active delta %+.0f%%)." % [float(eff["trust_base"]), tr_d]
	row2.add_child(tr_lbl)

	var comp_cur := int(eff["free_compute"])
	var comp_used := int(eff["compute_used"])
	var comp_txt := "⚙ Free Compute: %d" % comp_cur if comp_used == 0 else "⚙ Free Compute: %d (−%d)" % [comp_cur, comp_used]
	var comp_var := "HUDWarn" if (comp_used > 0 or comp_cur <= 0) else "HUDValue"
	var comp_lbl := _make_label(comp_txt, comp_var, 10, false)
	comp_lbl.name = "SummaryComputeLabel"
	comp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comp_lbl.tooltip_text = "Available Spire compute partitions (base %d, active assignments using %d)." % [int(eff["free_compute_base"]), comp_used]
	row2.add_child(comp_lbl)

	var asgn_n := int(eff["assigned_count"])
	var tot_n := int(eff["total_officers"])
	var off_lbl := _make_label("⏱ Officers Assigned: %d / %d" % [asgn_n, tot_n], "HUDAccent" if asgn_n > 0 else "HUDHint", 10, false)
	off_lbl.name = "SummaryOfficersLabel"
	off_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	off_lbl.tooltip_text = "Each officer can lead only one active situation at a time. Reassigning pulls them off their prior post."
	row2.add_child(off_lbl)

	return bar


func _rebuild_ui() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	summary_bar = null
	situation_cards.clear()
	assign_buttons.clear()
	hold_buttons.clear()
	status_labels.clear()

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	add_child(head_row)
	var intro := _make_label("Active Shipboard Situations — Pick an Officer", "HUDCardTitle", 13, false)
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(intro)
	head_row.add_child(_make_tip_badge(
		"Each officer can hold one active post at a time. Compare quantified gains, reactor power, compute, and personal fatigue before committing, or Hold to conserve reserves.",
		"CrewDeckTip"))

	summary_bar = _build_summary_bar()
	add_child(summary_bar)

	for sit: Dictionary in situations:
		var card := _build_situation_card(sit)
		add_child(card)
		situation_cards.append(card)


func _build_situation_card(sit: Dictionary) -> PanelContainer:
	var sid := str(sit.get("id", ""))
	var assigned: Dictionary = assignments.get(sid, {}) if assignments.get(sid) is Dictionary else {}
	var assigned_id := str(assigned.get("member_id", ""))
	var is_held := held_situations.has(sid) and assigned_id.is_empty()
	var summary_txt := str(sit.get("summary", ""))
	var risk_txt := str(sit.get("unresolved_risk", "⚠ If unassigned: watch drift next cycle"))
	var sit_tip := "%s — %s\n%s\n%s" % [str(sit.get("badge", "SITUATION")), str(sit.get("title", "")), summary_txt, risk_txt]

	var card := PanelContainer.new()
	card.name = "SituationCard_" + sid
	card.theme_type_variation = "HUDPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = sit_tip

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)

	var badge := _make_label(str(sit.get("badge", "SITUATION")), "HUDCaption", 10, false)
	badge.tooltip_text = sit_tip
	head.add_child(badge)

	var title := _make_label(str(sit.get("title", "")), "HUDTitle", 13, false)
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
	elif is_held:
		status.text = "Held — Power Saved"
		status.theme_type_variation = "HUDWarn"
	else:
		status.text = "Awaiting Assignment"
		status.theme_type_variation = "HUDAccent"
	head.add_child(status)
	status_labels[sid] = status

	var hold_btn := Button.new()
	hold_btn.name = "Hold_" + sid
	hold_btn.focus_mode = Control.FOCUS_NONE
	hold_btn.add_theme_font_size_override("font_size", 10)
	if is_held:
		hold_btn.text = "✓ Held (Save Power)"
		hold_btn.theme_type_variation = "HUDFlat"
		hold_btn.tooltip_text = "Situation deferred to save Reactor Power, Free Compute, and stamina. Click to release hold or assign any officer below."
	else:
		hold_btn.text = "Hold (Save Power)"
		hold_btn.theme_type_variation = "HUDFlat"
		hold_btn.tooltip_text = "Defer this situation (reclaiming any assigned officer, power, and compute). %s" % risk_txt
	hold_btn.pressed.connect(func() -> void: hold_situation(sid))
	head.add_child(hold_btn)
	hold_buttons[sid] = hold_btn

	var risk_lbl := _make_label(risk_txt, "HUDWarn", 11, false)
	risk_lbl.name = "UnresolvedRisk_" + sid
	if not assigned_id.is_empty():
		risk_lbl.text = "✓ Covered · avoids: %s" % risk_txt.replace("⚠ If unassigned: ", "")
		risk_lbl.theme_type_variation = "HUDOk"
	risk_lbl.tooltip_text = risk_txt
	col.add_child(risk_lbl)

	var row := HBoxContainer.new()
	row.name = "Candidates_" + sid
	row.add_theme_constant_override("separation", 5)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(row)

	var officer_deltas_map: Dictionary = net_deltas.get("officer_deltas", {}) if net_deltas.get("officer_deltas") is Dictionary else {}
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
		var gain_txt := str(cand.get("gain_text", "▲ Stabilizes watch"))
		var cost_txt := str(cand.get("cost_text", "▼ Cost: +12% {name} Fatigue")).replace("{name}", first_name)

		var busy_sid := _assigned_situation_for(mid)
		var busy_elsewhere := not busy_sid.is_empty() and busy_sid != sid
		var busy_title := _situation_title(busy_sid) if busy_elsewhere else ""

		var off_d: Dictionary = officer_deltas_map.get(mid, {}) if officer_deltas_map.get(mid) is Dictionary else {}
		var active_mor_d := float(off_d.get("morale_pct", 0.0))
		var active_fat_d := float(off_d.get("fatigue_pct", 0.0))
		var proj_morale := clampf(morale + active_mor_d, 0.0, 100.0)
		var proj_fatigue := clampf(fatigue + active_fat_d, 0.0, 100.0)

		var cand_tip := "%s · %s\n• %s\n• %s\n• %s\n• Personal Morale %.0f%% · Personal Fatigue %.0f%% · Stress %.0f%% · Trust %.0f%%" % [
			full_name, role_txt, gain_txt, cost_txt, note_txt, proj_morale, proj_fatigue, stress, trust
		]
		if busy_elsewhere:
			cand_tip += "\n• ⚠ Currently on %s — reassigning pulls %s from there." % [busy_title, first_name]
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
		c_col.add_theme_constant_override("separation", 2)
		c_card.add_child(c_col)

		var who_row := HBoxContainer.new()
		who_row.add_theme_constant_override("separation", 5)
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

		var name_lbl := _make_label(full_name, "HUDLabel", 11, false)
		name_lbl.tooltip_text = cand_tip
		name_col.add_child(name_lbl)

		var role_line := "%s %s%s" % [role_glyph, role_txt, " · On Shift" if work_state == "working" else ""]
		var role_lbl := _make_label(role_line, "HUDCaption", 10, false)
		role_lbl.tooltip_text = cand_tip
		name_col.add_child(role_lbl)

		var mor_lbl_txt := "Personal Morale %.0f%%" % morale if absf(active_mor_d) < 0.05 else "Personal Morale %.0f%%→%.0f%%" % [morale, proj_morale]
		var mor_var := "HUDWarn" if proj_morale < 40.0 else ("HUDOk" if active_mor_d > 0.05 else "HUDHint")
		var mor_tip := "%s's Personal Morale: %.0f%% (distinct from Ship-Wide Crew Morale)." % [full_name, proj_morale]
		name_col.add_child(_make_mini_meter(mor_lbl_txt, proj_morale, proj_morale < 40.0, "MoraleBar_%s_%s" % [sid, mid], mor_tip, "MoraleLabel_%s_%s" % [sid, mid], mor_var))

		var fat_lbl_txt := "Personal Fatigue %.0f%%" % fatigue if absf(active_fat_d) < 0.05 else "Personal Fatigue %.0f%%→%.0f%%" % [fatigue, proj_fatigue]
		var fat_var := "HUDWarn" if proj_fatigue >= 60.0 else "HUDHint"
		var fat_tip := "%s's Personal Fatigue: %.0f%% (strained at 60%%+)." % [full_name, proj_fatigue]
		name_col.add_child(_make_mini_meter(fat_lbl_txt, proj_fatigue, proj_fatigue >= 60.0, "FatigueBar_%s_%s" % [sid, mid], fat_tip, "FatigueLabel_%s_%s" % [sid, mid], fat_var))

		var gain_row := HBoxContainer.new()
		gain_row.add_theme_constant_override("separation", 4)
		c_col.add_child(gain_row)
		var gain_lbl := _make_label(gain_txt, "HUDOk", 10, false)
		gain_lbl.name = "Gain_%s_%s" % [sid, mid]
		gain_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gain_lbl.tooltip_text = cand_tip
		gain_row.add_child(gain_lbl)
		gain_row.add_child(_make_tip_badge(cand_tip, "CandidateTip_%s_%s" % [sid, mid]))

		var cost_lbl := _make_label(cost_txt, "HUDWarn", 10, false)
		cost_lbl.name = "Cost_%s_%s" % [sid, mid]
		cost_lbl.tooltip_text = cand_tip
		c_col.add_child(cost_lbl)

		if busy_elsewhere:
			var short_other := busy_title if busy_title.length() <= 24 else busy_title.substr(0, 23) + "…"
			var busy_lbl := _make_label("⚠ On %s — reassigning pulls from there" % short_other, "HUDWarn", 10, false)
			busy_lbl.name = "BusyNotice_%s_%s" % [sid, mid]
			busy_lbl.tooltip_text = "⚠ Currently on %s — reassigning pulls %s from there." % [busy_title, first_name]
			c_col.add_child(busy_lbl)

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
			btn.set_meta("label", ("Reassign %s" if busy_elsewhere else "Assign %s") % first_name)
			btn.pressed.connect(func() -> void: assign_pressed.emit(mid, sid, approach))
		c_col.add_child(btn)
		var key := assign_key(sid, mid)
		assign_buttons[key] = btn
		_dress_assign(key)

	return card
