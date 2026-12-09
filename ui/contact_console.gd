class_name ContactConsole
extends Control
## Wave 8 IO4: 5-Pane Orbital Contact Console & Arrival Hindsight Workspace.
##
## Styled strictly with StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
## Framed as a compact top Arrival Hindsight Strip + lower 5-pane console deck,
## leaving the central Bridge bow window (starfield & orbital target) open.
## Enforces D-11 strictly: light/information payloads only, zero physical mass trade.

signal closed
signal pane_changed(pane_id: String)
signal contact_action(action: Dictionary)
signal transmission_sent(entry: Dictionary)
signal blueprint_discovered(bp: Dictionary)

const PANES := [
	{"id": "listen", "label": "Listen"},
	{"id": "decode", "label": "Decode"},
	{"id": "compose", "label": "Compose"},
	{"id": "exchange_log", "label": "Exchange Log"},
	{"id": "worlds", "label": "Worlds"},
]

## Strict D-11 light-only payload blocks (zero physical mass / cargo / ore transfer).
const PAYLOAD_BLOCKS := [
	{
		"id": "efficiency_blueprint",
		"label": "Efficiency Blueprint",
		"summary": "Light-encoded recycling, thermal, or sensor schematics (0 kg transferred).",
		"risk_tag": "low",
	},
	{
		"id": "star_map",
		"label": "Star Map",
		"summary": "Astrometric coordinates of observed neighbour stars (seeds inter-civ links).",
		"risk_tag": "medium",
	},
	{
		"id": "town_philosophy",
		"label": "Town Philosophy",
		"summary": "Cultural thesis voiced by your ship's cohorts and education lineage.",
		"risk_tag": "low",
	},
	{
		"id": "earth_threat_warning",
		"label": "Earth Threat Warning",
		"summary": "Light-cone dossier on Sol's crisis and gravitational horizon.",
		"risk_tag": "high",
	},
	{
		"id": "relay_sol_aid",
		"label": "Relay / Sol Aid Request",
		"summary": "Request a civilization to beam physics or relay findings toward Sol.",
		"risk_tag": "medium",
	},
]

# Top Arrival Hindsight strip & lower 5-pane console deck (center bow open).
var hindsight_panel := PanelContainer.new()
var deck_panel := PanelContainer.new()
var close_button := Button.new()

# Hindsight labels.
var target_title_label := Label.new()
var hindsight_line_label := Label.new()

# Tab bar & pane containers.
var tab_buttons := {} # pane_id -> Button
var pane_containers := {} # pane_id -> Control

# Pane 1: Listen.
var listen_carriers_box := VBoxContainer.new()
var listen_earth_label := Label.new()

# Pane 2: Decode (Lincos + Biosphere / PreTech orbital regime).
var decode_progress_bar := ProgressBar.new()
var decode_confidence_label := Label.new()
var decode_boost_label := Label.new()
var decode_assign_button := Button.new()
var decode_axes_box := VBoxContainer.new()
var non_tech_box := VBoxContainer.new()
var biosphere_button := Button.new()
var pretech_witness_button := Button.new()
var pretech_reveal_button := Button.new()
var decode_status_label := Label.new()

# Pane 3: Compose (D-11 light-only blocks + living speaker voice + D-21 consent).
var payload_buttons := {} # payload_id -> CheckButton
var speaker_buttons := {} # voice_id -> Button
var speaker_box := VBoxContainer.new()
var consent_label := Label.new()
var rogue_risk_label := Label.new()
var transmit_button := Button.new()
var beam_sol_button := Button.new()
var compose_status_label := Label.new()

# Pane 4: Exchange Log.
var exchange_log_box := VBoxContainer.new()

# Pane 5: Worlds & Earth Salvation Network.
var worlds_network_box := VBoxContainer.new()
var earth_salvation_label := Label.new()

# State model.
var active_pane := "listen"
var target_star_id := "syn1:18,-4,2:7f9a31c2e4"
var target_name := "Kepler-Field Relay 18"
var target_distance_ly := 742.6
var orbital_regime := "technological" # "technological" | "biosphere" | "pretech" | "remnant"
var ship_year := 14.2
var galaxy_year := 1248.5
var hindsight := {
	"last_light_age_yr": 742.6,
	"last_light_summary": "Narrowband 1.42 GHz beacon + 10 um mid-IR excess",
	"commit_prediction": "Technological beacon (71%) or lingering remnant (29%)",
	"present_in_orbit": "Active orbital relay array with multi-frequency carrier",
}
var carriers := [
	{"channel": "1.42 GHz Narrowband", "source": "Orbital Relay Ring", "snr": 28.4, "light_lag_yr": 0.0004, "doppler": 1.0001},
	{"channel": "Optical Lincos Primer", "source": "High-Orbit Beacon", "snr": 19.7, "light_lag_yr": 0.0004, "doppler": 1.0000},
	{"channel": "Sol Earth Beam", "source": "Sol Optical Corridor", "snr": 11.2, "light_lag_yr": 742.6, "doppler": 0.9984},
]
var earth_beam_status := {
	"in_beam": true,
	"newest_light_year": 505.9,
	"rd_packet_note": "In Earth beam · archival R&D packet received (closed-cycle catalysis).",
}
var translation_confidence := 42.0 # 0..100%
var linguist_shifts_assigned := 1
var correlator_unlocked := false
var alien_axes := [
	{"axis": "Consensus-Tempo", "reading": "Deliberative (long pause before replies)", "value": 0.78},
	{"axis": "Silence-As-Courtesy", "reading": "Values measured restraint over rapid pings", "value": 0.64},
	{"axis": "Archival-Reverence", "reading": "High respect for verifiable sky records", "value": 0.85},
]
var picked_payloads := {"efficiency_blueprint": true}
var voices: Array = [
	{"id": "voice_marta_okonkwo", "name": "Marta Okonkwo", "guild": "gardeners", "generation": "founders", "skill_rating": 0.88, "tone": "steward", "status": "alive", "death_reason": ""},
	{"id": "voice_tomas_lindholm", "name": "Tomas Lindholm", "guild": "engineers", "generation": "founders", "skill_rating": 0.90, "tone": "pragmatist", "status": "alive", "death_reason": ""},
	{"id": "voice_saira_qadri", "name": "Saira Qadri", "guild": "linguists", "generation": "founders", "skill_rating": 0.92, "tone": "diplomat", "status": "alive", "death_reason": ""},
	{"id": "voice_kenji_takahashi", "name": "Kenji Takahashi", "guild": "navigators", "generation": "founders", "skill_rating": 0.89, "tone": "explorer", "status": "alive", "death_reason": ""},
	{"id": "voice_ines_carvalho", "name": "Ines Carvalho", "guild": "gardeners", "generation": "ship_born", "skill_rating": 0.82, "tone": "ecologist", "status": "alive", "death_reason": ""},
	{"id": "voice_darius_mensah", "name": "Darius Mensah", "guild": "engineers", "generation": "ship_born", "skill_rating": 0.84, "tone": "builder", "status": "alive", "death_reason": ""},
	{"id": "voice_nadia_voronova", "name": "Nadia Voronova", "guild": "linguists", "generation": "ship_native", "skill_rating": 0.94, "tone": "xenolinguist", "status": "alive", "death_reason": ""},
	{"id": "voice_arjun_nair", "name": "Arjun Nair", "guild": "navigators", "generation": "ship_native", "skill_rating": 0.86, "tone": "relativist", "status": "alive", "death_reason": ""},
]
var active_speaker_id := "voice_nadia_voronova"
var cohort_consent := {
	"support_pct": 74,
	"oppose_pct": 18,
	"breaking_pct": 4,
	"hedged": false,
	"rogue_hijack_risk": "Low",
	"note": "Linguists & Navigators back a calm primer; Gardeners request caution with Earth coordinates.",
}
var exchange_log: Array = [
	{
		"kind": "received",
		"speaker": "Orbital Relay Ring",
		"payload": "Prime-number calibration & hydrogen-line timing pulse",
		"ship_year": 14.1,
		"galaxy_year_sent": 1248.4,
		"galaxy_year_reply": 1248.5,
		"hedged": false,
	},
]
var known_worlds: Array = [
	{
		"name": "Kepler-Field Relay 18",
		"star_id": "syn1:18,-4,2:7f9a31c2e4",
		"regime": "Technological",
		"trajectory": "Active orbital Lincos dialogue",
		"league": "Candidate Relay Partner",
	},
	{
		"name": "Cygni-Ridge Basin",
		"star_id": "syn1:9,12,-1:4c2019ab11",
		"regime": "PreTech",
		"trajectory": "Witnessed silently (undisturbed sky)",
		"league": "Non-interfering observation",
	},
]
var earth_salvation_clues := {
	"sargasso_shelter": "Light-lagged readiness: moderate (ecological packet pending arrival at Sol)",
	"stellar_engine": "Light-lagged readiness: early (awaiting alien gravitational-physics exchange)",
	"diaspora_arks": "Light-lagged readiness: survey coordinates queued",
}


func _init() -> void:
	name = "ContactConsole"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = StapledonTheme.theme()
	_build_ui()
	_refresh_all()


func _make_label(text: String, variation := "HUDLabel", font_size := 13, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", font_size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_ui() -> void:
	# 1. Top Arrival Hindsight Strip (Bridge bow starfield remains open below it).
	hindsight_panel.name = "ArrivalHindsightStrip"
	hindsight_panel.theme_type_variation = "HUDPanel"
	hindsight_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hindsight_panel.anchor_left = 0.015
	hindsight_panel.anchor_right = 0.985
	hindsight_panel.anchor_top = 0.015
	hindsight_panel.anchor_bottom = 0.125
	hindsight_panel.offset_left = 0.0
	hindsight_panel.offset_right = 0.0
	hindsight_panel.offset_top = 0.0
	hindsight_panel.offset_bottom = 0.0
	add_child(hindsight_panel)

	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	hindsight_panel.add_child(hbox)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 12)
	hbox.add_child(head_row)

	target_title_label = _make_label("ORBITAL CONTACT CONSOLE", "HUDTitle", 16, false)
	target_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(target_title_label)

	close_button.name = "CloseContactConsole"
	close_button.text = "Close [Esc]"
	close_button.theme_type_variation = "HUDButton"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close_panel)
	head_row.add_child(close_button)

	hindsight_line_label = _make_label("", "HUDCaption", 12)
	hbox.add_child(hindsight_line_label)

	# 2. Lower 5-Pane Console Deck (leaves center 0.125..0.44 Bridge bow completely unobstructed).
	deck_panel.name = "ContactDeckPanel"
	deck_panel.theme_type_variation = "HUDPanel"
	deck_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	deck_panel.anchor_left = 0.015
	deck_panel.anchor_right = 0.985
	deck_panel.anchor_top = 0.44
	deck_panel.anchor_bottom = 0.90
	deck_panel.offset_left = 0.0
	deck_panel.offset_right = 0.0
	deck_panel.offset_top = 0.0
	deck_panel.offset_bottom = 0.0
	add_child(deck_panel)

	var deck_col := VBoxContainer.new()
	deck_col.add_theme_constant_override("separation", 8)
	deck_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_panel.add_child(deck_col)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	deck_col.add_child(tab_row)
	for p: Dictionary in PANES:
		var pid: String = p.id
		var b := Button.new()
		b.name = "ContactTab_" + pid
		b.text = p.label
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: select_pane(pid))
		tab_row.add_child(b)
		tab_buttons[pid] = b

	var body_scroll := ScrollContainer.new()
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_col.add_child(body_scroll)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.add_child(stack)

	_build_listen_pane(stack)
	_build_decode_pane(stack)
	_build_compose_pane(stack)
	_build_exchange_log_pane(stack)
	_build_worlds_pane(stack)


func _build_listen_pane(parent: Control) -> void:
	var pane := VBoxContainer.new()
	pane.name = "Pane_listen"
	pane.add_theme_constant_override("separation", 6)
	parent.add_child(pane)
	pane_containers["listen"] = pane

	var card := PanelContainer.new()
	card.theme_type_variation = "HUDCard"
	pane.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(_make_label("INCOMING ORBITAL & INTERSTELLAR CARRIERS", "HUDCardTitle", 13, false))
	listen_carriers_box.add_theme_constant_override("separation", 4)
	box.add_child(listen_carriers_box)

	var earth_card := PanelContainer.new()
	earth_card.theme_type_variation = "HUDCard"
	pane.add_child(earth_card)
	var ebox := VBoxContainer.new()
	ebox.add_theme_constant_override("separation", 4)
	earth_card.add_child(ebox)
	ebox.add_child(_make_label("EARTH BEAM R&D LINK", "HUDCardTitle", 13, false))
	listen_earth_label = _make_label("", "HUDOk", 12)
	ebox.add_child(listen_earth_label)


func _build_decode_pane(parent: Control) -> void:
	var pane := VBoxContainer.new()
	pane.name = "Pane_decode"
	pane.add_theme_constant_override("separation", 6)
	parent.add_child(pane)
	pane_containers["decode"] = pane

	var top_card := PanelContainer.new()
	top_card.theme_type_variation = "HUDCard"
	pane.add_child(top_card)
	var tbox := VBoxContainer.new()
	tbox.add_theme_constant_override("separation", 5)
	top_card.add_child(tbox)
	tbox.add_child(_make_label("LINCOS MATHEMATICAL PRIMER DECODING", "HUDCardTitle", 13, false))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	tbox.add_child(row)
	decode_progress_bar.min_value = 0.0
	decode_progress_bar.max_value = 100.0
	decode_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decode_progress_bar.custom_minimum_size = Vector2(200, 18)
	row.add_child(decode_progress_bar)

	decode_confidence_label = _make_label("42% confidence", "HUDValue", 12, false)
	row.add_child(decode_confidence_label)

	decode_assign_button.name = "AssignLinguistDecode"
	decode_assign_button.text = "Assign Linguist Shift (+Decode)"
	decode_assign_button.theme_type_variation = "HUDButton"
	decode_assign_button.focus_mode = Control.FOCUS_NONE
	decode_assign_button.pressed.connect(assign_linguist_decode)
	row.add_child(decode_assign_button)

	decode_boost_label = _make_label("", "HUDHint", 11)
	tbox.add_child(decode_boost_label)

	decode_axes_box.add_theme_constant_override("separation", 3)
	tbox.add_child(decode_axes_box)

	# Non-tech orbital regime actions (Biosphere Spectroscopy / PreTech Witness vs Sky-Reveal).
	var non_card := PanelContainer.new()
	non_card.theme_type_variation = "HUDCard"
	pane.add_child(non_card)
	non_tech_box.add_theme_constant_override("separation", 5)
	non_card.add_child(non_tech_box)
	non_tech_box.add_child(_make_label("BIOSPHERE & PRE-TECH ORBITAL PROTOCOLS", "HUDCardTitle", 13, false))
	var act_row := HFlowContainer.new()
	act_row.add_theme_constant_override("h_separation", 8)
	act_row.add_theme_constant_override("v_separation", 6)
	non_tech_box.add_child(act_row)

	biosphere_button.name = "BiosphereSpectroscopy"
	biosphere_button.text = "Run Orbital Biosphere Spectroscopy (30 d)"
	biosphere_button.theme_type_variation = "HUDButton"
	biosphere_button.focus_mode = Control.FOCUS_NONE
	biosphere_button.pressed.connect(run_biosphere_spectroscopy)
	act_row.add_child(biosphere_button)

	pretech_witness_button.name = "PreTechWitness"
	pretech_witness_button.text = "PreTech: Witness Silently"
	pretech_witness_button.theme_type_variation = "HUDButton"
	pretech_witness_button.focus_mode = Control.FOCUS_NONE
	pretech_witness_button.pressed.connect(func() -> void: execute_pretech_action("witness"))
	act_row.add_child(pretech_witness_button)

	pretech_reveal_button.name = "PreTechSkyReveal"
	pretech_reveal_button.text = "PreTech: Illuminate Sky Primer"
	pretech_reveal_button.theme_type_variation = "HUDButton"
	pretech_reveal_button.focus_mode = Control.FOCUS_NONE
	pretech_reveal_button.pressed.connect(func() -> void: execute_pretech_action("sky_reveal"))
	act_row.add_child(pretech_reveal_button)

	decode_status_label = _make_label("Only light crosses the Higgs wall (0.0 kg physical transfer).", "HUDHint", 11)
	non_tech_box.add_child(decode_status_label)


func _build_compose_pane(parent: Control) -> void:
	var pane := VBoxContainer.new()
	pane.name = "Pane_compose"
	pane.add_theme_constant_override("separation", 6)
	parent.add_child(pane)
	pane_containers["compose"] = pane

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	pane.add_child(split)

	# Left: D-11 light-only payload blocks.
	var p_card := PanelContainer.new()
	p_card.theme_type_variation = "HUDCard"
	p_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(p_card)
	var p_box := VBoxContainer.new()
	p_box.add_theme_constant_override("separation", 4)
	p_card.add_child(p_box)
	p_box.add_child(_make_label("PAYLOAD BLOCKS · LIGHT ONLY", "HUDCardTitle", 13, false))
	for spec: Dictionary in PAYLOAD_BLOCKS:
		var pid: String = spec.id
		var cb := CheckButton.new()
		cb.name = "Payload_" + pid
		cb.text = "%s — %s" % [spec.label, spec.summary]
		cb.button_pressed = bool(picked_payloads.get(pid, false))
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", 11)
		cb.toggled.connect(func(on: bool) -> void: set_payload_enabled(pid, on))
		p_box.add_child(cb)
		payload_buttons[pid] = cb

	# Right: Living Speaker Voice Picker & Cohort Consent (D-21).
	var v_card := PanelContainer.new()
	v_card.theme_type_variation = "HUDCard"
	v_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(v_card)
	var v_box := VBoxContainer.new()
	v_box.add_theme_constant_override("separation", 5)
	v_card.add_child(v_box)
	v_box.add_child(_make_label("SPEAKER VOICE (LIVING CREW ONLY)", "HUDCardTitle", 13, false))
	speaker_box.add_theme_constant_override("separation", 4)
	v_box.add_child(speaker_box)
	consent_label = _make_label("", "HUDLabel", 11)
	v_box.add_child(consent_label)
	rogue_risk_label = _make_label("", "HUDWarn", 11)
	v_box.add_child(rogue_risk_label)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	v_box.add_child(act_row)
	transmit_button.name = "TransmitLightPacket"
	transmit_button.text = "Transmit Light Packet"
	transmit_button.theme_type_variation = "HUDButton"
	transmit_button.focus_mode = Control.FOCUS_NONE
	transmit_button.pressed.connect(send_composed_transmission)
	act_row.add_child(transmit_button)

	beam_sol_button.name = "BeamFindingsToSol"
	beam_sol_button.text = "Beam Findings to Sol"
	beam_sol_button.theme_type_variation = "HUDButton"
	beam_sol_button.focus_mode = Control.FOCUS_NONE
	beam_sol_button.pressed.connect(beam_findings_to_sol)
	act_row.add_child(beam_sol_button)

	compose_status_label = _make_label("", "HUDHint", 11)
	v_box.add_child(compose_status_label)


func _build_exchange_log_pane(parent: Control) -> void:
	var pane := VBoxContainer.new()
	pane.name = "Pane_exchange_log"
	pane.add_theme_constant_override("separation", 6)
	parent.add_child(pane)
	pane_containers["exchange_log"] = pane

	var card := PanelContainer.new()
	card.theme_type_variation = "HUDCard"
	pane.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(_make_label("EXCHANGE LOG · DUAL-FRAME SHIP & GALAXY TIMESTAMPS", "HUDCardTitle", 13, false))
	exchange_log_box.add_theme_constant_override("separation", 4)
	box.add_child(exchange_log_box)


func _build_worlds_pane(parent: Control) -> void:
	var pane := VBoxContainer.new()
	pane.name = "Pane_worlds"
	pane.add_theme_constant_override("separation", 6)
	parent.add_child(pane)
	pane_containers["worlds"] = pane

	var w_card := PanelContainer.new()
	w_card.theme_type_variation = "HUDCard"
	pane.add_child(w_card)
	var w_box := VBoxContainer.new()
	w_box.add_theme_constant_override("separation", 4)
	w_card.add_child(w_box)
	w_box.add_child(_make_label("PERTURBED GALACTIC CONTACT NETWORK & RELAY LEAGUES", "HUDCardTitle", 13, false))
	worlds_network_box.add_theme_constant_override("separation", 4)
	w_box.add_child(worlds_network_box)

	var e_card := PanelContainer.new()
	e_card.theme_type_variation = "HUDCard"
	pane.add_child(e_card)
	var e_box := VBoxContainer.new()
	e_box.add_theme_constant_override("separation", 4)
	e_card.add_child(e_box)
	e_box.add_child(_make_label("LIGHT-LAGGED EARTH SALVATION READINESS", "HUDCardTitle", 13, false))
	earth_salvation_label = _make_label("", "HUDLabel", 12)
	e_box.add_child(earth_salvation_label)


func open_panel(pane := "") -> void:
	visible = true
	if not pane.is_empty():
		select_pane(pane)
	else:
		_refresh_all()


func close_panel() -> void:
	visible = false
	closed.emit()


## Fraction of viewport left unobstructed by docked strips (verifies 3D Bridge bow visibility).
func viewport_open_fraction() -> float:
	var covered := 0.0
	for p: Control in [hindsight_panel, deck_panel]:
		var w := clampf(p.anchor_right - p.anchor_left, 0.0, 1.0)
		var h := clampf(p.anchor_bottom - p.anchor_top, 0.0, 1.0)
		covered += w * h
	return clampf(1.0 - covered, 0.0, 1.0)


func select_pane(pane_id: String) -> bool:
	if not pane_containers.has(pane_id):
		return false
	active_pane = pane_id
	_refresh_all()
	pane_changed.emit(pane_id)
	return true


func unlock_blueprint(bp_id: String) -> void:
	if bp_id == "bp_lincos_correlator":
		correlator_unlocked = true
		_refresh_decode()


func sync_voices(new_voices: Array) -> void:
	voices = []
	for raw_v in new_voices:
		if raw_v is Dictionary:
			var nv := (raw_v as Dictionary).duplicate(true)
			if not nv.has("status"):
				nv["status"] = "alive" if bool(nv.get("alive", true)) else "murdered"
			nv["alive"] = str(nv.get("status", "alive")) == "alive"
			if nv.get("death_reason") == null:
				nv["death_reason"] = ""
			voices.append(nv)
	# Ensure active_speaker_id is still alive; otherwise fall back to first living voice.
	if not _is_voice_alive(active_speaker_id):
		active_speaker_id = ""
		for v: Dictionary in voices:
			if bool(v.get("alive", true)):
				active_speaker_id = str(v.get("id", ""))
				break
	_refresh_compose()


func _is_voice_alive(voice_id: String) -> bool:
	for v: Dictionary in voices:
		if str(v.get("id", "")) == voice_id:
			return str(v.get("status", "alive")) == "alive" and bool(v.get("alive", true))
	return false


func select_speaker(voice_id: String) -> bool:
	if not _is_voice_alive(voice_id):
		compose_status_label.text = "That featured voice is no longer living and cannot transmit."
		compose_status_label.theme_type_variation = "HUDWarn"
		return false
	active_speaker_id = voice_id
	_refresh_compose()
	return true


func set_payload_enabled(payload_id: String, on: bool) -> void:
	if not payload_buttons.has(payload_id):
		return
	picked_payloads[payload_id] = on
	var cb := payload_buttons[payload_id] as CheckButton
	if cb != null:
		cb.set_pressed_no_signal(on)
	_refresh_compose()


func assign_linguist_decode() -> void:
	linguist_shifts_assigned += 1
	var step := 12.0 * (1.40 if correlator_unlocked else 1.0)
	translation_confidence = clampf(translation_confidence + step, 0.0, 100.0)
	decode_status_label.text = "Linguist shift assigned (+%.1f%% Lincos confidence; now %.1f%%)." % [step, translation_confidence]
	decode_status_label.theme_type_variation = "HUDOk"
	_refresh_decode()
	contact_action.emit({"kind": "decode_assign", "confidence": translation_confidence, "shifts": linguist_shifts_assigned})


func run_biosphere_spectroscopy() -> void:
	var bp := {
		"id": "bp_extremophile_membranes",
		"name": "Extremophile Brine Membranes",
		"origin": "biosphere",
		"domain": "biodome",
		"fabrication_shifts": 10,
		"internal_mass_blocks": 4,
		"summary": "Upgrades Commons filtration loops with bio-templated nanopores, boosting closed-loop water recovery by 25%.",
		"discovered": true,
		"fabricated": false,
	}
	decode_status_label.text = "Orbital spectroscopy complete: sequenced Extremophile Brine Membranes blueprint (0.0 kg physical mass)."
	decode_status_label.theme_type_variation = "HUDOk"
	blueprint_discovered.emit(bp)
	contact_action.emit({"kind": "biosphere_study", "target": target_star_id, "blueprint_id": bp.id})


func execute_pretech_action(mode: String) -> void:
	if mode == "witness":
		decode_status_label.text = "PreTech world witnessed silently: Commons purpose steadied with zero cultural disruption."
		decode_status_label.theme_type_variation = "HUDOk"
	else:
		decode_status_label.text = "Orbital sky primer illuminated: PreTech trajectory perturbed for future centuries."
		decode_status_label.theme_type_variation = "HUDAccent"
		for w: Dictionary in known_worlds:
			if str(w.get("regime", "")) == "PreTech":
				w["trajectory"] = "Sky-Primer Perturbed (Wanderer Mythology seeded)"
	_refresh_worlds()
	contact_action.emit({"kind": "pretech_action", "mode": mode, "target": target_star_id})


func send_composed_transmission() -> bool:
	if active_speaker_id.is_empty() or not _is_voice_alive(active_speaker_id):
		compose_status_label.text = "No living featured speaker available to voice this transmission."
		compose_status_label.theme_type_variation = "HUDWarn"
		return false
	var chosen_labels: Array[String] = []
	var chosen_ids: Array[String] = []
	for spec: Dictionary in PAYLOAD_BLOCKS:
		if bool(picked_payloads.get(spec.id, false)):
			chosen_labels.append(spec.label)
			chosen_ids.append(spec.id)
	if chosen_ids.is_empty():
		compose_status_label.text = "Pick at least one light-only payload block before transmitting."
		compose_status_label.theme_type_variation = "HUDWarn"
		return false
	var speaker_name := active_speaker_id
	for v: Dictionary in voices:
		if str(v.get("id", "")) == active_speaker_id:
			var role_or_tone := str(v.get("role", v.get("tone", "")))
			speaker_name = "%s (%s)" % [v.name, role_or_tone]
			break
	var round_trip_yr := 0.001 if orbital_regime == "technological" else target_distance_ly * 2.0
	var entry := {
		"kind": "sent",
		"speaker": speaker_name,
		"speaker_id": active_speaker_id,
		"payload": ", ".join(chosen_labels),
		"payload_ids": chosen_ids,
		"ship_year": ship_year,
		"galaxy_year_sent": galaxy_year,
		"galaxy_year_reply": galaxy_year + round_trip_yr,
		"hedged": bool(cohort_consent.get("hedged", false)),
	}
	add_exchange_entry(entry)
	compose_status_label.text = "Light packet transmitted by %s (%s)." % [speaker_name, "hedged" if entry.hedged else "un-hedged"]
	compose_status_label.theme_type_variation = "HUDOk"
	transmission_sent.emit(entry)
	contact_action.emit({"kind": "compose_send", "entry": entry})
	return true


func beam_findings_to_sol() -> Dictionary:
	var arrival_yr := galaxy_year + target_distance_ly
	var entry := {
		"kind": "sent",
		"speaker": "Bridge Optical Beam → Sol",
		"payload": "Sol Return Beam · astrometric, biosphere & gravitational dossier",
		"ship_year": ship_year,
		"galaxy_year_sent": galaxy_year,
		"galaxy_year_reply": arrival_yr + target_distance_ly,
		"hedged": false,
	}
	add_exchange_entry(entry)
	compose_status_label.text = "Findings beamed toward Sol · arrival at Earth at galaxy year %.1f." % arrival_yr
	compose_status_label.theme_type_variation = "HUDOk"
	transmission_sent.emit(entry)
	contact_action.emit({"kind": "beam_earth", "arrival_galaxy_year": arrival_yr})
	return entry


func add_exchange_entry(entry: Dictionary) -> void:
	exchange_log.push_front(entry.duplicate(true))
	_refresh_exchange_log()


func record_rogue_broadcast(entry: Dictionary) -> void:
	var row := entry.duplicate(true)
	row["kind"] = "rogue"
	if not row.has("ship_year"):
		row["ship_year"] = ship_year
	if not row.has("galaxy_year_sent"):
		row["galaxy_year_sent"] = galaxy_year
	if not row.has("galaxy_year_reply"):
		row["galaxy_year_reply"] = galaxy_year + target_distance_ly * 2.0
	add_exchange_entry(row)


func apply_contact_state(state: Dictionary) -> void:
	if state.has("target_star_id"):
		target_star_id = str(state.target_star_id)
	if state.has("target_name"):
		target_name = str(state.target_name)
	if state.has("target_distance_ly"):
		target_distance_ly = float(state.target_distance_ly)
	if state.has("orbital_regime"):
		orbital_regime = str(state.orbital_regime)
	if state.has("ship_year"):
		ship_year = float(state.ship_year)
	if state.has("galaxy_year"):
		galaxy_year = float(state.galaxy_year)
	if state.get("hindsight") is Dictionary:
		hindsight = (state.hindsight as Dictionary).duplicate(true)
	if state.get("carriers") is Array:
		carriers = (state.carriers as Array).duplicate(true)
	if state.get("earth_beam") is Dictionary:
		earth_beam_status = (state.earth_beam as Dictionary).duplicate(true)
	if state.has("translation_confidence"):
		translation_confidence = clampf(float(state.translation_confidence), 0.0, 100.0)
	if state.get("alien_axes") is Array:
		alien_axes = (state.alien_axes as Array).duplicate(true)
	if state.get("cohort_consent") is Dictionary:
		cohort_consent = (state.cohort_consent as Dictionary).duplicate(true)
	if state.get("voices") is Array:
		sync_voices(state.voices as Array)
	if state.get("exchange_log") is Array:
		exchange_log = (state.exchange_log as Array).duplicate(true)
	if state.get("known_worlds") is Array:
		known_worlds = (state.known_worlds as Array).duplicate(true)
	if state.get("earth_salvation") is Dictionary:
		earth_salvation_clues = (state.earth_salvation as Dictionary).duplicate(true)
	_refresh_all()


func _refresh_all() -> void:
	target_title_label.text = "ORBITAL CONTACT CONSOLE · %s (%s · %.1f ly)" % [target_name, target_star_id, target_distance_ly]
	hindsight_line_label.text = "Last light seen (%.1f yr old): %s  →  Commit prediction: %s  →  Present in orbit: %s" % [
		float(hindsight.get("last_light_age_yr", target_distance_ly)),
		str(hindsight.get("last_light_summary", "")),
		str(hindsight.get("commit_prediction", "")),
		str(hindsight.get("present_in_orbit", "")),
	]
	for pid: String in pane_containers:
		(pane_containers[pid] as Control).visible = (pid == active_pane)
		var b := tab_buttons.get(pid) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if pid == active_pane else "HUDButton"
	_refresh_listen()
	_refresh_decode()
	_refresh_compose()
	_refresh_exchange_log()
	_refresh_worlds()


func _refresh_listen() -> void:
	for c in listen_carriers_box.get_children():
		listen_carriers_box.remove_child(c)
		c.queue_free()
	for row: Dictionary in carriers:
		listen_carriers_box.add_child(_make_label(
			"%s · %s · SNR %.1f · light-lag %.4f yr · Doppler %.4f" % [
				str(row.get("channel", "")),
				str(row.get("source", "")),
				float(row.get("snr", 0.0)),
				float(row.get("light_lag_yr", 0.0)),
				float(row.get("doppler", 1.0)),
			],
			"HUDLabel", 12))
	var in_beam := bool(earth_beam_status.get("in_beam", false))
	listen_earth_label.text = "%s (newest Earth light: yr %.1f)" % [
		str(earth_beam_status.get("rd_packet_note", "")),
		float(earth_beam_status.get("newest_light_year", 0.0)),
	]
	listen_earth_label.theme_type_variation = "HUDOk" if in_beam else "HUDWarn"


func _refresh_decode() -> void:
	decode_progress_bar.value = translation_confidence
	decode_confidence_label.text = "%.0f%% Lincos confidence" % translation_confidence
	if correlator_unlocked:
		decode_boost_label.text = "Lincos Pulse Auto-Correlator active · +40% (1.40x) primer decoding rate."
		decode_boost_label.theme_type_variation = "HUDOk"
	else:
		decode_boost_label.text = "Baseline Lincos decoder (fabricate Lincos Pulse Auto-Correlator from Sol Optical Beam R&D for +40% / 1.40x speed)."
		decode_boost_label.theme_type_variation = "HUDHint"
	for c in decode_axes_box.get_children():
		decode_axes_box.remove_child(c)
		c.queue_free()
	var ambiguous := translation_confidence < 65.0
	for a: Dictionary in alien_axes:
		var amb_str := " [AMBIGUITY BAND: +/-%.0f%%]" % (65.0 - translation_confidence) if ambiguous else " [Resolved]"
		decode_axes_box.add_child(_make_label(
			"%s (%.0f%%): %s%s" % [str(a.get("axis", "")), float(a.get("value", 0.5)) * 100.0, str(a.get("reading", "")), amb_str],
			"HUDCaption" if ambiguous else "HUDAccent", 11))


func _refresh_compose() -> void:
	speaker_buttons.clear()
	for c in speaker_box.get_children():
		speaker_box.remove_child(c)
		c.queue_free()
	var living_count := 0
	for v: Dictionary in voices:
		var vid := str(v.get("id", ""))
		var alive := str(v.get("status", "alive")) == "alive" and bool(v.get("alive", true))
		var b := Button.new()
		b.name = "Speaker_" + vid
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		var g_str := str(v.get("guild", ""))
		var tone_str := str(v.get("tone", v.get("trait", "")))
		if alive:
			living_count += 1
			b.text = "%s · %s (%s)" % [v.name, g_str, tone_str]
			b.disabled = false
			b.theme_type_variation = "HUDSelected" if vid == active_speaker_id else "HUDButton"
			b.pressed.connect(func() -> void: select_speaker(vid))
		else:
			var reason := str(v.get("death_reason", ""))
			if reason.is_empty():
				reason = "Assassinated in factional feud"
			b.text = "%s · %s · [Unavailable — %s]" % [v.name, g_str, reason]
			b.disabled = true
			b.theme_type_variation = "HUDFlat"
		speaker_box.add_child(b)
		speaker_buttons[vid] = b

	var hedged := bool(cohort_consent.get("hedged", false))
	var sup := int(cohort_consent.get("support_pct", 0))
	var opp := int(cohort_consent.get("oppose_pct", 0))
	consent_label.text = "Cohort Consent: %d%% support / %d%% oppose · Tone: %s · %s" % [
		sup, opp, "Hedged (internal dissent audible)" if hedged else "Un-hedged clarity", str(cohort_consent.get("note", ""))
	]
	consent_label.theme_type_variation = "HUDWarn" if hedged else "HUDOk"
	var brk := int(cohort_consent.get("breaking_pct", 0))
	rogue_risk_label.text = "Rogue-Hijack Risk: %s (%d%% breaking cohort)" % [str(cohort_consent.get("rogue_hijack_risk", "Low")), brk]
	rogue_risk_label.theme_type_variation = "HUDWarn" if brk >= 5 else "HUDHint"
	transmit_button.disabled = (living_count == 0 or active_speaker_id.is_empty())


func _refresh_exchange_log() -> void:
	for c in exchange_log_box.get_children():
		exchange_log_box.remove_child(c)
		c.queue_free()
	if exchange_log.is_empty():
		exchange_log_box.add_child(_make_label("No transmissions recorded yet.", "HUDHint", 12))
		return
	for e: Dictionary in exchange_log:
		var kind := str(e.get("kind", "sent"))
		var prefix := "[ROGUE UNAUTHORIZED]" if kind == "rogue" else ("[RECEIVED]" if kind == "received" else "[SENT]")
		var hedge_tag := " · hedged" if bool(e.get("hedged", false)) else ""
		var var_kind := "HUDWarn" if kind == "rogue" else ("HUDAccent" if kind == "received" else "HUDLabel")
		exchange_log_box.add_child(_make_label(
			"%s %s%s · %s\nShip yr %.1f · Galaxy sent yr %.1f · Arrival/reply yr %.1f" % [
				prefix,
				str(e.get("speaker", "")),
				hedge_tag,
				str(e.get("payload", "")),
				float(e.get("ship_year", 0.0)),
				float(e.get("galaxy_year_sent", 0.0)),
				float(e.get("galaxy_year_reply", 0.0)),
			],
			var_kind, 11))


func _refresh_worlds() -> void:
	for c in worlds_network_box.get_children():
		worlds_network_box.remove_child(c)
		c.queue_free()
	for w: Dictionary in known_worlds:
		worlds_network_box.add_child(_make_label(
			"%s (%s) · %s · %s · Network: %s" % [
				str(w.get("name", "")),
				str(w.get("star_id", "")),
				str(w.get("regime", "")),
				str(w.get("trajectory", "")),
				str(w.get("league", "")),
			],
			"HUDLabel", 11))
	earth_salvation_label.text = "Sargasso Shelter: %s\nStellar Engine: %s\nDiaspora Arks: %s" % [
		str(earth_salvation_clues.get("sargasso_shelter", "")),
		str(earth_salvation_clues.get("stellar_engine", "")),
		str(earth_salvation_clues.get("diaspora_arks", "")),
	]
