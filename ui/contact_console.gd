class_name ContactConsole
extends Control
## Wave 9 W9-4: Context-Aware, Single-Step Deep-Space & Orbital Contact Console.
##
## Styled strictly with StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
## - In Earth orbit / open space (has_active_alien_target == false): displays ONE clear
##   Standby Card with Earth Link summary and 2 next-step buttons (Sweep Sky / Star Chart).
## - In orbit around an alien target (has_active_alien_target == true): guides the Captain
##   ONE clear step at a time (Biosphere / Pre-Tech / Step 1 Decode -> Step 2 Compose).
## - Keeps the full 5-Pane Signal Console (Listen/Decode/Compose/Exchange Log/Worlds)
##   tucked cleanly behind a collapsible disclosure toggle.
## Enforces strict light/information payloads only (zero physical mass trade).

signal closed
signal pane_changed(pane_id: String)
signal contact_action(action: Dictionary)
signal transmission_sent(entry: Dictionary)
signal blueprint_discovered(bp: Dictionary)
signal sky_survey_requested
signal star_chart_requested
signal inbox_requested

const FlightContact := preload("res://ui/flight_contact.gd")
var flight: FlightContact

const PANES := [
	{"id": "listen", "label": "Listen"},
	{"id": "decode", "label": "Decode"},
	{"id": "compose", "label": "Compose"},
	{"id": "exchange_log", "label": "Exchange Log"},
	{"id": "worlds", "label": "Worlds"},
]

## Strict light-only payload blocks (zero physical mass transfer).
const PAYLOAD_BLOCKS := [
	{
		"id": "efficiency_blueprint",
		"label": "Efficiency Blueprint",
		"chip": "Low · 0 kg",
		"summary": "Light-encoded recycling, thermal, or sensor schematics (0 kg transferred).",
		"risk_tag": "low",
	},
	{
		"id": "star_map",
		"label": "Star Map",
		"chip": "Med · 0 kg",
		"summary": "Astrometric coordinates of observed neighbour stars (seeds inter-civ links).",
		"risk_tag": "medium",
	},
	{
		"id": "town_philosophy",
		"label": "Town Philosophy",
		"chip": "Low · 0 kg",
		"summary": "Cultural thesis voiced by your ship's cohorts and education lineage.",
		"risk_tag": "low",
	},
	{
		"id": "earth_threat_warning",
		"label": "Earth Threat Warning",
		"chip": "High · 0 kg",
		"summary": "Light-cone dossier on Sol's crisis and gravitational horizon.",
		"risk_tag": "high",
	},
	{
		"id": "relay_sol_aid",
		"label": "Relay / Sol Aid Request",
		"chip": "Med · 0 kg",
		"summary": "Request a civilization to beam physics or relay findings toward Sol.",
		"risk_tag": "medium",
	},
]

const LIGHT_ONLY_TOOLTIP := "Only modulated light crosses the Higgs wall (0.0 kg physical mass transferred). Zero physical samples, artifacts, or vessels leave or enter the hull."

# Top status strip & lower console deck (leaves >= 50% of 3D Bridge bow open).
var hindsight_panel := PanelContainer.new()
var deck_panel := PanelContainer.new()
var close_button := Button.new()
var window_ctrl: MovableHudWindow = null

# Header strip labels & compact visual meters.
var target_title_label := Label.new()
var hindsight_line_label := Label.new()
var light_only_chip := Label.new()
var risk_tier_badge := Label.new()
var signal_link_bar := ProgressBar.new()
var signal_link_value := Label.new()
var lincos_meter_bar := ProgressBar.new()
var lincos_meter_value := Label.new()
var perturbation_risk_bar := ProgressBar.new()
var perturbation_risk_value := Label.new()

# Earth-Orbit Standby View (shown when has_active_alien_target == false).
var standby_card := PanelContainer.new()
var standby_title_label := Label.new()
var standby_summary_label := Label.new()
var standby_earth_pill := Label.new()
var sweep_sky_button := Button.new()
var star_chart_button := Button.new()

# Guided Single-Step Orbital Contact View (shown when has_active_alien_target == true).
var guided_card := PanelContainer.new()
var orbital_visual_plate: OrbitalVisualPlate = OrbitalVisualPlate.new()
var situation_header_label := Label.new()
var inspect_body_button := Button.new()
var step_pill_1 := Label.new()
var step_pill_2 := Label.new()
var step_pill_3 := Label.new()
var guided_step_banner := Label.new()
var guided_summary_label := Label.new()
var guided_body_box := VBoxContainer.new()
var outcome_card := PanelContainer.new()
var outcome_title_label := Label.new()
var outcome_banner_label := Label.new()
var guided_status_label := Label.new()
var current_contact_stage := "arrival"
var _has_performed_action := false
var _last_outcome_summary := ""
var _last_outcome_detail := ""
var _last_outcome_variation := "HUDLabel"

# Guided step controls (kept accessible for tests & clean wiring).
var guided_decode_bar := ProgressBar.new()
var guided_decode_button := Button.new()
var guided_biosphere_button := Button.new()
var guided_witness_button := Button.new()
var guided_reveal_button := Button.new()
var guided_transmit_button := Button.new()
var guided_beam_sol_button := Button.new()
var guided_payload_row := HFlowContainer.new()
var guided_speaker_row := HFlowContainer.new()
var _guided_pool := Control.new()

# Collapsible 5-Pane Signal Console disclosure.
var details_toggle_button := Button.new()
var details_container := VBoxContainer.new()
var details_expanded := false

# 5-pane tab bar & pane containers.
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

# Pane 3: Compose (light-only blocks + living speaker voice + cohort consent).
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

# State model — defaults cleanly to Earth Orbit (no alien target yet!).
var has_active_alien_target := false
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
	"newest_light_year": 0.0,
	"rd_packet_note": "Sol Laser Link: Active (real-time at 1 AU) · Receiving human R&D",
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


func _make_tip_badge(tip: String, badge_name := "") -> Label:
	var b := _make_label("[?]", "HUDCaption", 11, false)
	if not badge_name.is_empty():
		b.name = badge_name
	b.tooltip_text = tip
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b


func _make_meter_cell(parent: Control, label_txt: String, bar: ProgressBar, val_lbl: Label, bar_name: String, tip: String) -> void:
	var mbox := VBoxContainer.new()
	mbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mbox.add_theme_constant_override("separation", 2)
	mbox.tooltip_text = tip
	parent.add_child(mbox)

	var mhead := HBoxContainer.new()
	mhead.add_theme_constant_override("separation", 4)
	mbox.add_child(mhead)
	var lbl := _make_label(label_txt, "HUDHint", 10, false)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.tooltip_text = tip
	mhead.add_child(lbl)
	val_lbl.theme_type_variation = "HUDValue"
	val_lbl.add_theme_font_size_override("font_size", 10)
	val_lbl.tooltip_text = tip
	mhead.add_child(val_lbl)

	bar.name = bar_name
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 7)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.tooltip_text = tip
	mbox.add_child(bar)


func _build_ui() -> void:
	# 1. Top compact Contact Strip (leaves center Bridge bow wide open).
	hindsight_panel.name = "ArrivalHindsightStrip"
	hindsight_panel.theme_type_variation = "HUDPanel"
	hindsight_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hindsight_panel.anchor_left = 0.015
	hindsight_panel.anchor_right = 0.985
	hindsight_panel.anchor_top = 0.015
	hindsight_panel.anchor_bottom = 0.108
	hindsight_panel.offset_left = 0.0
	hindsight_panel.offset_right = 0.0
	hindsight_panel.offset_top = 0.0
	hindsight_panel.offset_bottom = 0.0
	add_child(hindsight_panel)

	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 3)
	hindsight_panel.add_child(hbox)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	hbox.add_child(head_row)

	target_title_label = _make_label("DEEP-SPACE CONTACT · STANDING BY IN EARTH ORBIT", "HUDTitle", 15, false)
	target_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(target_title_label)

	light_only_chip = _make_label("✦ 0.0 kg · Light-Only", "HUDAccent", 11, false)
	light_only_chip.name = "LightOnlyChip"
	light_only_chip.tooltip_text = LIGHT_ONLY_TOOLTIP
	light_only_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	head_row.add_child(light_only_chip)

	risk_tier_badge = _make_label("🛡 Risk: Low", "HUDOk", 11, false)
	risk_tier_badge.name = "RiskTierBadge"
	risk_tier_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	head_row.add_child(risk_tier_badge)

	close_button.name = "CloseContactConsole"
	close_button.text = "Close [Esc]"
	close_button.theme_type_variation = "HUDButton"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 11)
	close_button.pressed.connect(close_panel)
	head_row.add_child(close_button)

	hindsight_line_label = _make_label("", "HUDCaption", 11, false)
	hindsight_line_label.mouse_filter = Control.MOUSE_FILTER_STOP
	hbox.add_child(hindsight_line_label)

	# 2. Lower Context-Aware Contact Deck (0.50..0.895 leaves >50% of 3D Bridge bow open).
	deck_panel.name = "ContactDeckPanel"
	deck_panel.theme_type_variation = "HUDPanel"
	deck_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	deck_panel.anchor_left = 0.015
	deck_panel.anchor_right = 0.985
	deck_panel.anchor_top = 0.50
	deck_panel.anchor_bottom = 0.895
	deck_panel.offset_left = 0.0
	deck_panel.offset_right = 0.0
	deck_panel.offset_top = 0.0
	deck_panel.offset_bottom = 0.0
	add_child(deck_panel)

	var deck_scroll := ScrollContainer.new()
	deck_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	deck_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_panel.add_child(deck_scroll)

	var deck_col := VBoxContainer.new()
	deck_col.add_theme_constant_override("separation", 6)
	deck_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_scroll.add_child(deck_col)

	# Compact visual telemetry meters strip (Signal Link · Lincos Lexicon · Perturbation Risk).
	var meters_grid := GridContainer.new()
	meters_grid.name = "ContactTelemetryMeters"
	meters_grid.columns = 3
	meters_grid.add_theme_constant_override("h_separation", 12)
	meters_grid.add_theme_constant_override("v_separation", 2)
	deck_col.add_child(meters_grid)

	_make_meter_cell(meters_grid, "📡 Signal Link", signal_link_bar, signal_link_value, "SignalLinkBar",
		"Carrier signal-to-noise strength across active orbital and Sol optical links.")
	_make_meter_cell(meters_grid, "🗣 Lincos Lexicon", lincos_meter_bar, lincos_meter_value, "LincosLexiconBar",
		"Mathematical primer decoding confidence. Reach 65% to open live light-only dialogue.")
	_make_meter_cell(meters_grid, "⚠ Perturbation Risk", perturbation_risk_bar, perturbation_risk_value, "PerturbationRiskBar",
		"Estimated diplomatic, cultural, and unauthorized-broadcast risk for current orbital posture.")

	_build_standby_card(deck_col)
	_build_guided_card(deck_col)
	_build_details_drawer(deck_col)
	window_ctrl = MovableHudWindow.attach(hindsight_panel, "Deep-Space Contact", head_row, {
		"companion_controls": [deck_panel],
		"minimize_insert_index": 1,
	})


func _build_standby_card(parent: Control) -> void:
	var standby_tip := "No alien world or structured extraterrestrial transmission is in range yet. Sweep the sky for candidates, then plot a course into orbital range to decode or communicate (0.0 kg light-only protocol)."
	standby_card.name = "EarthOrbitStandbyCard"
	standby_card.theme_type_variation = "HUDCard"
	standby_card.tooltip_text = standby_tip
	parent.add_child(standby_card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	standby_card.add_child(box)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	box.add_child(title_row)
	standby_title_label = _make_label("Deep-Space Contact · Standing By in Earth Orbit", "HUDTitle", 15, false)
	standby_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(standby_title_label)
	title_row.add_child(_make_tip_badge(standby_tip, "StandbyCardTip"))

	var chips_row := HFlowContainer.new()
	chips_row.add_theme_constant_override("h_separation", 12)
	chips_row.add_theme_constant_override("v_separation", 2)
	box.add_child(chips_row)

	standby_earth_pill = _make_label("📡 Sol Laser Link: Active (1 AU) · R&D Live", "HUDOk", 11, false)
	standby_earth_pill.name = "StandbyEarthLinkPill"
	standby_earth_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	chips_row.add_child(standby_earth_pill)

	standby_summary_label = _make_label("◌ 0 Alien Carriers in Range  ·  0.0 kg Light-Only  [?]", "HUDHint", 11, false)
	standby_summary_label.tooltip_text = standby_tip
	standby_summary_label.mouse_filter = Control.MOUSE_FILTER_STOP
	chips_row.add_child(standby_summary_label)

	var act_row := HBoxContainer.new()
	act_row.name = "StandbyNextStepActions"
	act_row.add_theme_constant_override("separation", 10)
	box.add_child(act_row)

	sweep_sky_button.name = "StandbySweepSky"
	sweep_sky_button.text = "1. Sweep Sky for Signals [T] →"
	sweep_sky_button.tooltip_text = "Open the Bow Telescope sky survey to detect narrowband, O2, and mid-IR leads."
	sweep_sky_button.theme_type_variation = "HUDSelected"
	sweep_sky_button.focus_mode = Control.FOCUS_NONE
	sweep_sky_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sweep_sky_button.add_theme_font_size_override("font_size", 12)
	sweep_sky_button.pressed.connect(func() -> void:
		sky_survey_requested.emit()
		contact_action.emit({"kind": "open_sky_survey"}))
	act_row.add_child(sweep_sky_button)

	star_chart_button.name = "StandbyStarChart"
	star_chart_button.text = "2. Plot Course on Star Chart [M] →"
	star_chart_button.tooltip_text = "Open the 3D Star Chart to review flight cost and commit a course to an alien star."
	star_chart_button.theme_type_variation = "HUDButton"
	star_chart_button.focus_mode = Control.FOCUS_NONE
	star_chart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	star_chart_button.add_theme_font_size_override("font_size", 12)
	star_chart_button.pressed.connect(func() -> void:
		star_chart_requested.emit()
		contact_action.emit({"kind": "open_star_chart"}))
	act_row.add_child(star_chart_button)


func _build_guided_card(parent: Control) -> void:
	guided_card.name = "GuidedContactCard"
	guided_card.theme_type_variation = "HUDCard"
	guided_card.visible = false
	parent.add_child(guided_card)

	var split := HBoxContainer.new()
	split.name = "OrbitalVisualAndDeckSplit"
	split.add_theme_constant_override("separation", 12)
	guided_card.add_child(split)

	# Left: Illustrated & AI-cached 16:9 Orbital Visual Plate.
	orbital_visual_plate.name = "OrbitalVisualPlate"
	orbital_visual_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	orbital_visual_plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	split.add_child(orbital_visual_plate)

	# Right: Self-Explanatory 3-Stage Orbital Action Deck.
	var box := VBoxContainer.new()
	box.name = "OrbitalActionDeck"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 5)
	split.add_child(box)

	# Situation Header + [Examine World Up Close] action.
	var sit_row := HBoxContainer.new()
	sit_row.name = "SituationHeaderRow"
	sit_row.add_theme_constant_override("separation", 8)
	box.add_child(sit_row)

	situation_header_label = _make_label("", "HUDAccent", 12, false)
	situation_header_label.name = "SituationHeaderLabel"
	situation_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	situation_header_label.mouse_filter = Control.MOUSE_FILTER_STOP
	sit_row.add_child(situation_header_label)

	inspect_body_button.name = "InspectBodyCloseUpButton"
	inspect_body_button.text = "🔍 Examine World Up Close"
	inspect_body_button.tooltip_text = "Open the close-up 3D world inspector to examine continents, clouds, and night-side signals in fine detail."
	inspect_body_button.theme_type_variation = "HUDButton"
	inspect_body_button.focus_mode = Control.FOCUS_NONE
	inspect_body_button.add_theme_font_size_override("font_size", 11)
	inspect_body_button.pressed.connect(open_body_closeup)
	sit_row.add_child(inspect_body_button)

	# Numbered 3-stage orbital contact flow ribbon.
	var flow_row := HBoxContainer.new()
	flow_row.name = "ThreeStageFlowRibbon"
	flow_row.add_theme_constant_override("separation", 10)
	box.add_child(flow_row)

	step_pill_1 = _make_label("1. Scan & Decode", "HUDAccent", 11, false)
	step_pill_1.name = "FlowStep1Pill"
	step_pill_1.mouse_filter = Control.MOUSE_FILTER_STOP
	step_pill_1.tooltip_text = "Stage 1: Survey the biosphere or decode the mathematical Lincos carrier."
	flow_row.add_child(step_pill_1)

	flow_row.add_child(_make_label("→", "HUDHint", 11, false))

	step_pill_2 = _make_label("2. Protocol & Message", "HUDHint", 11, false)
	step_pill_2.name = "FlowStep2Pill"
	step_pill_2.mouse_filter = Control.MOUSE_FILTER_STOP
	step_pill_2.tooltip_text = "Stage 2: Choose orbital posture (witness, sky primer, or 0.0 kg light-only exchange)."
	flow_row.add_child(step_pill_2)

	flow_row.add_child(_make_label("→", "HUDHint", 11, false))

	step_pill_3 = _make_label("3. Illustrated Outcome", "HUDHint", 11, false)
	step_pill_3.name = "FlowStep3Pill"
	step_pill_3.mouse_filter = Control.MOUSE_FILTER_STOP
	step_pill_3.tooltip_text = "Stage 3: See the illustrated orbital consequence cached into your Codex."
	flow_row.add_child(step_pill_3)

	var g_head := HBoxContainer.new()
	g_head.add_theme_constant_override("separation", 8)
	box.add_child(g_head)
	guided_step_banner = _make_label("", "HUDCardTitle", 14, false)
	guided_step_banner.name = "GuidedStepBanner"
	guided_step_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_head.add_child(guided_step_banner)

	guided_summary_label = _make_label("", "HUDAccent", 11, false)
	guided_summary_label.mouse_filter = Control.MOUSE_FILTER_STOP
	g_head.add_child(guided_summary_label)

	guided_body_box.name = "GuidedStepBody"
	guided_body_box.add_theme_constant_override("separation", 5)
	box.add_child(guided_body_box)

	# Outcome Chronicle Card (Stage 3 visual summary).
	outcome_card.name = "OutcomeChronicleCard"
	outcome_card.theme_type_variation = "HUDPanel"
	box.add_child(outcome_card)
	var out_box := VBoxContainer.new()
	out_box.add_theme_constant_override("separation", 2)
	outcome_card.add_child(out_box)

	outcome_title_label = _make_label("3. Illustrated Outcome · Arrival Orbit", "HUDCaption", 11, false)
	outcome_title_label.name = "OutcomeChronicleTitle"
	outcome_title_label.mouse_filter = Control.MOUSE_FILTER_STOP
	out_box.add_child(outcome_title_label)

	outcome_banner_label = _make_label("Orbital sensors locked · Choose an action above to begin.", "HUDLabel", 11, false)
	outcome_banner_label.name = "OutcomeBannerLabel"
	outcome_banner_label.mouse_filter = Control.MOUSE_FILTER_STOP
	out_box.add_child(outcome_banner_label)

	# Pre-build reusable guided controls parked in a hidden pool (zero orphan nodes on free).
	_guided_pool.name = "GuidedControlPool"
	_guided_pool.visible = false
	add_child(_guided_pool)

	guided_decode_bar.name = "GuidedDecodeBar"
	guided_decode_bar.min_value = 0.0
	guided_decode_bar.max_value = 100.0
	guided_decode_bar.custom_minimum_size = Vector2(180, 16)
	guided_decode_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guided_pool.add_child(guided_decode_bar)

	guided_decode_button.name = "GuidedAssignLinguists"
	guided_decode_button.text = "Assign Linguist Decode (+12% Lincos · 0% Risk)"
	guided_decode_button.theme_type_variation = "HUDSelected"
	guided_decode_button.focus_mode = Control.FOCUS_NONE
	guided_decode_button.add_theme_font_size_override("font_size", 12)
	guided_decode_button.pressed.connect(assign_linguist_decode)
	_guided_pool.add_child(guided_decode_button)

	guided_biosphere_button.name = "GuidedSequenceBiosphere"
	guided_biosphere_button.text = "Run 30-Day Biosphere Scan  [+Blueprint · 0% Risk · 0.0 kg]"
	guided_biosphere_button.theme_type_variation = "HUDSelected"
	guided_biosphere_button.focus_mode = Control.FOCUS_NONE
	guided_biosphere_button.add_theme_font_size_override("font_size", 12)
	guided_biosphere_button.pressed.connect(run_biosphere_spectroscopy)
	_guided_pool.add_child(guided_biosphere_button)

	guided_witness_button.name = "GuidedObserveQuietly"
	guided_witness_button.text = "Witness Silently  [0% Perturbation · +4% Archive Clarity]"
	guided_witness_button.theme_type_variation = "HUDSelected"
	guided_witness_button.focus_mode = Control.FOCUS_NONE
	guided_witness_button.add_theme_font_size_override("font_size", 12)
	guided_witness_button.pressed.connect(func() -> void: execute_pretech_action("witness"))
	_guided_pool.add_child(guided_witness_button)

	guided_reveal_button.name = "GuidedIlluminatePrimer"
	guided_reveal_button.text = "Illuminate Sky Primer  [High Perturbation · Shapes Civ]"
	guided_reveal_button.theme_type_variation = "HUDButton"
	guided_reveal_button.focus_mode = Control.FOCUS_NONE
	guided_reveal_button.add_theme_font_size_override("font_size", 12)
	guided_reveal_button.pressed.connect(func() -> void: execute_pretech_action("sky_reveal"))
	_guided_pool.add_child(guided_reveal_button)

	guided_transmit_button.name = "GuidedTransmitLightLag"
	guided_transmit_button.text = "Transmit Lincos Exchange (0.0 kg)"
	guided_transmit_button.theme_type_variation = "HUDSelected"
	guided_transmit_button.focus_mode = Control.FOCUS_NONE
	guided_transmit_button.add_theme_font_size_override("font_size", 12)
	guided_transmit_button.pressed.connect(send_composed_transmission)
	_guided_pool.add_child(guided_transmit_button)

	guided_beam_sol_button.name = "GuidedBeamToEarth"
	guided_beam_sol_button.text = "Beam Discovery Back to Earth  [+6% Sol Science Link]"
	guided_beam_sol_button.theme_type_variation = "HUDButton"
	guided_beam_sol_button.focus_mode = Control.FOCUS_NONE
	guided_beam_sol_button.add_theme_font_size_override("font_size", 12)
	guided_beam_sol_button.pressed.connect(beam_findings_to_sol)
	_guided_pool.add_child(guided_beam_sol_button)

	_guided_pool.add_child(guided_payload_row)
	_guided_pool.add_child(guided_speaker_row)

	guided_status_label = _make_label("", "HUDHint", 11, false)
	guided_status_label.visible = false
	box.add_child(guided_status_label)


func _build_details_drawer(parent: Control) -> void:
	details_toggle_button.name = "DetailsConsoleToggle"
	details_toggle_button.text = "Detailed 5-Pane Signal Console ▾"
	details_toggle_button.theme_type_variation = "HUDFlat"
	details_toggle_button.focus_mode = Control.FOCUS_NONE
	details_toggle_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	details_toggle_button.add_theme_font_size_override("font_size", 12)
	details_toggle_button.pressed.connect(func() -> void: set_details_expanded(not details_expanded))
	parent.add_child(details_toggle_button)

	details_container.name = "DetailedSignalConsole"
	details_container.visible = false
	details_container.add_theme_constant_override("separation", 6)
	parent.add_child(details_container)

	var tab_row := HBoxContainer.new()
	tab_row.name = "FivePaneTabs"
	tab_row.add_theme_constant_override("separation", 6)
	details_container.add_child(tab_row)
	for p: Dictionary in PANES:
		var pid: String = p.id
		var b := Button.new()
		b.name = "ContactTab_" + pid
		b.text = p.label
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: select_pane(pid))
		tab_row.add_child(b)
		tab_buttons[pid] = b

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_container.add_child(stack)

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

	decode_status_label = _make_label("✦ 0.0 kg · Light-Only Protocol  [?]", "HUDHint", 11, false)
	decode_status_label.tooltip_text = LIGHT_ONLY_TOOLTIP
	decode_status_label.mouse_filter = Control.MOUSE_FILTER_STOP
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

	var p_card := PanelContainer.new()
	p_card.theme_type_variation = "HUDCard"
	p_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_card.tooltip_text = LIGHT_ONLY_TOOLTIP
	split.add_child(p_card)
	var p_box := VBoxContainer.new()
	p_box.add_theme_constant_override("separation", 3)
	p_card.add_child(p_box)
	var p_head := HBoxContainer.new()
	p_head.add_theme_constant_override("separation", 6)
	p_box.add_child(p_head)
	var p_title := _make_label("PAYLOAD BLOCKS · 0.0 kg LIGHT-ONLY", "HUDCardTitle", 12, false)
	p_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_head.add_child(p_title)
	p_head.add_child(_make_tip_badge(LIGHT_ONLY_TOOLTIP, "PayloadBlocksTip"))
	for spec: Dictionary in PAYLOAD_BLOCKS:
		var pid: String = spec.id
		var risk_str := str(spec.get("risk_tag", "low")).capitalize()
		var chip_txt := str(spec.get("chip", "%s · 0 kg" % risk_str))
		var cb := CheckButton.new()
		cb.name = "Payload_" + pid
		cb.text = "%s  [%s]" % [str(spec.label), chip_txt]
		cb.tooltip_text = "%s\n%s\nRisk tier: %s · 0.0 kg physical mass transfer." % [
			str(spec.label), str(spec.summary), risk_str
		]
		cb.button_pressed = bool(picked_payloads.get(pid, false))
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", 11)
		cb.toggled.connect(func(on: bool) -> void: set_payload_enabled(pid, on))
		p_box.add_child(cb)
		payload_buttons[pid] = cb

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


## Keep standalone demonstration panels out of the game. A live console is
## always rebuilt from the simulation, including when there is no carrier.
func present_flight(orb: Dictionary, state: Dictionary, people: Array) -> void:
	if flight == null:
		flight = FlightContact.new()
		add_child(flight)
		flight.request.connect(func(act: Dictionary): contact_action.emit(act))
		flight.inspect.connect(open_body_closeup)
		flight.closed.connect(close_panel)
		flight.chart.connect(func(): star_chart_requested.emit())
		flight.telescope.connect(func(): sky_survey_requested.emit())
		flight.inbox.connect(func(): inbox_requested.emit())
		if window_ctrl != null:
			window_ctrl.sync_host_closed()
		window_ctrl = flight.window_ctrl
		hindsight_panel.hide()
		deck_panel.hide()
		alien_axes.clear()
		cohort_consent.clear()
		hindsight.clear()
		carriers.clear()
		picked_payloads.clear()
	target_star_id = str(orb.get("star_id",""))
	target_name = str(orb.get("name",""))
	target_distance_ly = float(orb.get("distance_ly",0.0))
	has_active_alien_target = not target_star_id.is_empty() and state.get("carrier_host_id") == target_star_id and state.get("survey_host_id") == target_star_id
	translation_confidence = float(state.get("active_target_decoding",{}).get("translation_confidence",0)) if has_active_alien_target else 0.0
	orbital_regime = "radio" if has_active_alien_target else str(orb.get("evidence_kind","none"))
	known_worlds = state.get("known_hosts",[])
	exchange_log = state.get("exchanges",[])
	voices = people
	flight.present(orb,state,people,PAYLOAD_BLOCKS)


func flight_failed(reason: String) -> void:
	if flight != null:
		flight.refusal(reason)


func open_panel(pane := "") -> void:
	if flight != null:
		window_ctrl.sync_host_closed()
		visible = true
		flight.show()
		flight._layout()
		return
	if window_ctrl != null:
		window_ctrl.sync_host_closed()
	hindsight_panel.visible = true
	deck_panel.visible = true
	visible = true
	if not pane.is_empty():
		select_pane(pane)
	else:
		_refresh_all()


func close_panel() -> void:
	if window_ctrl != null:
		window_ctrl.sync_host_closed()
	visible = false
	closed.emit()


func set_details_expanded(expanded: bool) -> void:
	details_expanded = expanded
	details_container.visible = expanded
	details_toggle_button.text = "Detailed 5-Pane Signal Console ▴" if expanded else "Detailed 5-Pane Signal Console ▾"


func set_ai_relay(relay: AiRelay) -> void:
	if orbital_visual_plate != null:
		orbital_visual_plate.set_ai_relay(relay)


func _find_demo_with_closeup() -> Node:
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
		if n != self and n.has_method("open_body_closeup"):
			return n
		for ch in n.get_children():
			queue.append(ch)
	return null


func open_body_closeup() -> bool:
	var demo := _find_demo_with_closeup()
	contact_action.emit({"kind": "inspect_body_closeup", "target": target_star_id, "name": target_name})
	if demo != null and demo.has_method("open_body_closeup"):
		demo.call("open_body_closeup")
		return true
	return false


func _set_guided_status(msg: String, variation := "HUDOk") -> void:
	var clean := msg.replace("\n", " ").strip_edges()
	if clean.length() > 68:
		clean = clean.substr(0, 65) + "..."
	guided_status_label.text = clean
	guided_status_label.tooltip_text = msg
	guided_status_label.theme_type_variation = variation
	guided_status_label.visible = not clean.is_empty()


func _record_outcome(stage: String, short_summary: String, full_detail: String, variation := "HUDOk") -> void:
	current_contact_stage = OrbitalVisualPlate.normalize_stage(stage)
	_has_performed_action = true
	var clean := short_summary.replace("\n", " ").strip_edges()
	if clean.length() > 68:
		clean = clean.substr(0, 65) + "..."
	_last_outcome_summary = clean
	_last_outcome_detail = full_detail
	_last_outcome_variation = variation
	if orbital_visual_plate != null:
		orbital_visual_plate.set_scene(target_name, target_star_id, orbital_regime, current_contact_stage)
	_refresh_outcome_card()


func _refresh_outcome_card() -> void:
	var stage_name := OrbitalVisualPlate._stage_label(current_contact_stage)
	if not _has_performed_action:
		outcome_title_label.text = "3. Illustrated Outcome · %s" % stage_name
		outcome_title_label.theme_type_variation = "HUDCaption"
		outcome_banner_label.text = "Sensors locked · Choose an orbital action above to begin."
		outcome_banner_label.theme_type_variation = "HUDHint"
		var init_tip := "Every orbital action updates the illustrated plate on the left and caches the scene permanently to your Orbital Codex."
		outcome_banner_label.tooltip_text = init_tip
		outcome_card.tooltip_text = init_tip
	else:
		outcome_title_label.text = "3. Illustrated Outcome · %s" % stage_name
		outcome_title_label.theme_type_variation = _last_outcome_variation
		outcome_banner_label.text = _last_outcome_summary
		outcome_banner_label.theme_type_variation = _last_outcome_variation
		outcome_banner_label.tooltip_text = _last_outcome_detail
		outcome_card.tooltip_text = _last_outcome_detail


func set_orbital_target(target: Dictionary) -> void:
	if flight != null:
		return
	var prev_id := target_star_id
	var prev_name := target_name
	var prev_regime := orbital_regime
	has_active_alien_target = true
	if target.has("star_id"):
		target_star_id = str(target.star_id)
	elif target.has("target_star_id"):
		target_star_id = str(target.target_star_id)
	if target.has("name"):
		target_name = str(target.name)
	elif target.has("target_name"):
		target_name = str(target.target_name)
	if target.has("distance_ly"):
		target_distance_ly = float(target.distance_ly)
	elif target.has("target_distance_ly"):
		target_distance_ly = float(target.target_distance_ly)
	if target.has("orbital_regime"):
		orbital_regime = str(target.orbital_regime)
	elif target.has("regime"):
		orbital_regime = str(target.regime).to_lower()
	if target.has("translation_confidence"):
		translation_confidence = clampf(float(target.translation_confidence), 0.0, 100.0)
	if target.get("hindsight") is Dictionary:
		hindsight = (target.hindsight as Dictionary).duplicate(true)
	if target.get("carriers") is Array:
		carriers = (target.carriers as Array).duplicate(true)
	if target_star_id != prev_id or target_name != prev_name or orbital_regime != prev_regime:
		current_contact_stage = "arrival"
		_has_performed_action = false
		_last_outcome_summary = ""
		_last_outcome_detail = ""
		guided_status_label.text = ""
		guided_status_label.visible = false
	if orbital_visual_plate != null:
		orbital_visual_plate.set_scene(target_name, target_star_id, orbital_regime, current_contact_stage)
	_refresh_all()


func clear_orbital_target() -> void:
	has_active_alien_target = false
	_refresh_all()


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
	set_details_expanded(true)
	_refresh_all()
	pane_changed.emit(pane_id)
	return true


func unlock_blueprint(bp_id: String) -> void:
	if bp_id == "bp_lincos_correlator":
		correlator_unlocked = true
		if flight != null:
			return # only the crew simulation can apply the change in decode speed
		_refresh_decode()
		_refresh_guided()


func apply_town_state_json(payload: Variant) -> void:
	var parsed: Variant = JSON.parse_string(payload) if payload is String else payload
	if not (parsed is Dictionary):
		return
	var st := parsed as Dictionary
	if st.has("earth_in_beam"):
		earth_beam_status["in_beam"] = bool(st.earth_in_beam)
	if st.get("voices") is Array:
		sync_voices(st.voices as Array)
	_refresh_all()


func sync_voices(new_voices: Array) -> void:
	if flight != null:
		# A town roster can withdraw a voice immediately. It cannot grant an
		# extra speaker that isn't in the last acknowledged crew frame.
		var unavailable := {}
		for person: Dictionary in new_voices:
			if person.get("status","alive") != "alive" or not person.get("alive",true):
				unavailable[person.id] = true
		if not unavailable.is_empty():
			voices = voices.filter(func(v):return not unavailable.has(v.id))
			flight._update_options(voices)
			flight._render()
		return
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
	if not _is_voice_alive(active_speaker_id):
		active_speaker_id = ""
		for v: Dictionary in voices:
			if bool(v.get("alive", true)):
				active_speaker_id = str(v.get("id", ""))
				break
	_refresh_compose()
	_refresh_guided()


func _is_voice_alive(voice_id: String) -> bool:
	for v: Dictionary in voices:
		if str(v.get("id", "")) == voice_id:
			return str(v.get("status", "alive")) == "alive" and bool(v.get("alive", true))
	return false


func select_speaker(voice_id: String) -> bool:
	if not _is_voice_alive(voice_id):
		compose_status_label.text = "That featured voice is no longer living and cannot transmit."
		compose_status_label.theme_type_variation = "HUDWarn"
		_set_guided_status(compose_status_label.text, "HUDWarn")
		return false
	active_speaker_id = voice_id
	_refresh_compose()
	_refresh_guided()
	return true


func set_payload_enabled(payload_id: String, on: bool) -> void:
	if not payload_buttons.has(payload_id):
		return
	picked_payloads[payload_id] = on
	var cb := payload_buttons[payload_id] as CheckButton
	if cb != null:
		cb.set_pressed_no_signal(on)
	_refresh_compose()
	_refresh_guided()


func assign_linguist_decode() -> void:
	if flight != null:
		return
	linguist_shifts_assigned += 1
	var step := 12.0 * (1.40 if correlator_unlocked else 1.0)
	translation_confidence = clampf(translation_confidence + step, 0.0, 100.0)
	decode_status_label.text = "Linguist shift assigned (+%.1f%% Lincos confidence; now %.1f%%)." % [step, translation_confidence]
	decode_status_label.theme_type_variation = "HUDOk"
	_set_guided_status("Linguists decoded +%.0f%% Lincos (now %.0f%%)." % [step, translation_confidence], "HUDOk")
	var unlocked_note := "Channel unlocked — choose payload blocks and a living speaker." if translation_confidence >= 65.0 else "Harmonic prime-pulse lock strengthened (%.0f%% / 65%%)." % translation_confidence
	_record_outcome(
		"lincos_decoded",
		"Lincos +%.0f%% → %.0f%% · %s" % [step, translation_confidence, "Channel open!" if translation_confidence >= 65.0 else "Lock building"],
		"%s\n%s\n0.0 kg light-only protocol · Scene cached to Orbital Codex." % [decode_status_label.text, unlocked_note],
		"HUDOk"
	)
	_refresh_meters()
	_refresh_decode()
	_refresh_guided()
	contact_action.emit({"kind": "decode_assign", "confidence": translation_confidence, "shifts": linguist_shifts_assigned})


func run_biosphere_spectroscopy() -> void:
	if flight != null:
		return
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
	_set_guided_status("Sequenced Extremophile Membranes blueprint (0.0 kg).", "HUDOk")
	_record_outcome(
		"biosphere_scan",
		"Biosphere mapped · Extremophile Membranes unlocked (0.0 kg)",
		"30-day hyperspectral sweep over %s completed with zero physical sampling (0.0 kg).\nUnlocked Extremophile Brine Membranes blueprint for Commons water filtration (+25%% recovery)." % target_name,
		"HUDOk"
	)
	_refresh_guided()
	blueprint_discovered.emit(bp)
	contact_action.emit({"kind": "biosphere_study", "target": target_star_id, "blueprint_id": bp.id})


func execute_pretech_action(mode: String) -> void:
	if flight != null:
		return
	if mode == "witness":
		decode_status_label.text = "PreTech world witnessed silently: Commons purpose steadied with zero cultural disruption."
		decode_status_label.theme_type_variation = "HUDOk"
		_set_guided_status("Witnessed silently · 0% perturbation (+4% Archive clarity).", "HUDOk")
		_record_outcome(
			"silent_witness",
			"Silent watch kept · 0% perturbation · +4% Archive clarity",
			"Observed %s quietly from high orbit without touching their night sky.\nTheir civilizations remain undisturbed while ship cohorts steady their purpose (+4%% Archive clarity)." % target_name,
			"HUDOk"
		)
	else:
		decode_status_label.text = "Orbital sky primer illuminated: PreTech trajectory perturbed for future centuries."
		decode_status_label.theme_type_variation = "HUDAccent"
		for w: Dictionary in known_worlds:
			if str(w.get("regime", "")) == "PreTech":
				w["trajectory"] = "Sky-Primer Perturbed (Wanderer Mythology seeded)"
		_set_guided_status("Sky primer lit · Civilization trajectory shaped for centuries.", "HUDAccent")
		_record_outcome(
			"sky_primer",
			"Prime constellation lit · Wanderer Mythology seeded below",
			"Projected a mathematical prime-number light arc across the night sky of %s.\nHigh perturbation: astronomers below will chronicle this sign for centuries (0.0 kg light-only)." % target_name,
			"HUDAccent"
		)
	_refresh_worlds()
	_refresh_guided()
	contact_action.emit({"kind": "pretech_action", "mode": mode, "target": target_star_id})


func send_composed_transmission() -> bool:
	if flight != null:
		return false
	if active_speaker_id.is_empty() or not _is_voice_alive(active_speaker_id):
		compose_status_label.text = "No living featured speaker available to voice this transmission."
		compose_status_label.theme_type_variation = "HUDWarn"
		_set_guided_status(compose_status_label.text, "HUDWarn")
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
		_set_guided_status(compose_status_label.text, "HUDWarn")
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
	_set_guided_status("Light packet sent by %s (0.0 kg)." % speaker_name, "HUDOk")
	_record_outcome(
		"first_exchange",
		"First exchange sent · %d blocks via %s" % [chosen_labels.size(), speaker_name.get_slice(" (", 0)],
		"Modulated optical transmission sent to %s by %s (0.0 kg physical mass).\nPayloads: %s\nReply expected at galaxy year %.3f." % [
			target_name, speaker_name, ", ".join(chosen_labels), float(entry.galaxy_year_reply)
		],
		"HUDOk"
	)
	_refresh_guided()
	transmission_sent.emit(entry)
	contact_action.emit({"kind": "compose_send", "entry": entry})
	return true


func beam_findings_to_sol() -> Dictionary:
	if flight != null:
		if flight.beam_button.is_visible_in_tree() and not flight.beam_button.disabled:
			flight.beam_button.pressed.emit()
		return {}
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
	_set_guided_status("Beamed to Sol (+6%% Sol Science Link · yr %.1f)." % arrival_yr, "HUDOk")
	_record_outcome(
		"first_exchange",
		"Beamed to Sol · +6%% Sol Science Link · arrives yr %.1f" % arrival_yr,
		"High-gain optical return beam fired from %s toward Sol (0.0 kg).\nAstrometric, biosphere, and contact dossier reaches Earth at galaxy year %.1f." % [target_name, arrival_yr],
		"HUDOk"
	)
	_refresh_guided()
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
	if state.has("has_active_alien_target"):
		has_active_alien_target = bool(state.has_active_alien_target)
	elif state.has("target_star_id") and not str(state.target_star_id).is_empty():
		has_active_alien_target = true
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


func _compute_perturbation_risk() -> Dictionary:
	var brk := int(cohort_consent.get("breaking_pct", 0))
	var score := float(brk) * 3.0
	if has_active_alien_target:
		if orbital_regime == "pretech":
			score = maxf(score, 45.0)
		elif orbital_regime == "biosphere":
			score = maxf(score, 10.0)
		else:
			for spec: Dictionary in PAYLOAD_BLOCKS:
				if bool(picked_payloads.get(spec.id, false)):
					var rt := str(spec.get("risk_tag", "low"))
					if rt == "high":
						score += 45.0
					elif rt == "medium":
						score += 22.0
					else:
						score += 8.0
	score = clampf(score, 0.0, 100.0)
	var tier := "High" if score >= 60.0 else ("Med" if score >= 28.0 else "Low")
	var variation := "HUDWarn" if score >= 60.0 else ("HUDCaption" if score >= 28.0 else "HUDOk")
	return {"score": score, "tier": tier, "variation": variation}


func _refresh_meters() -> void:
	var in_beam := bool(earth_beam_status.get("in_beam", true))
	var link_pct := 96.0 if in_beam else 18.0
	var link_tip := str(earth_beam_status.get("rd_packet_note", "Sol Laser Link: Active (1 AU)"))
	if has_active_alien_target:
		var max_snr := 0.0
		var chan_lines: Array[String] = []
		for row: Dictionary in carriers:
			var snr := float(row.get("snr", 0.0))
			max_snr = maxf(max_snr, snr)
			chan_lines.append("%s (%s): SNR %.1f · lag %.4f yr" % [
				str(row.get("channel", "")), str(row.get("source", "")), snr, float(row.get("light_lag_yr", 0.0))
			])
		link_pct = clampf(max_snr * 3.2, 12.0, 100.0)
		if not chan_lines.is_empty():
			link_tip = "Active Carriers:\n" + "\n".join(chan_lines)
	signal_link_bar.value = link_pct
	signal_link_bar.theme_type_variation = "HUDProgress" if link_pct < 35.0 else ""
	signal_link_bar.tooltip_text = link_tip
	signal_link_value.text = "%.0f%%" % link_pct
	signal_link_value.tooltip_text = link_tip

	var lincos_pct := translation_confidence if has_active_alien_target else 0.0
	lincos_meter_bar.value = lincos_pct
	lincos_meter_bar.theme_type_variation = "HUDProgress" if (has_active_alien_target and lincos_pct < 65.0) else ""
	var lincos_tip := "Lincos Primer Confidence: %.0f%% (65%% needed for live orbital reply). %s" % [
		translation_confidence,
		"Lincos Pulse Correlator active (+40% speed)." if correlator_unlocked else "Build Lincos Pulse Correlator in Town Upgrades for +40% decode speed.",
	]
	lincos_meter_bar.tooltip_text = lincos_tip
	lincos_meter_value.text = ("%.0f%%" % lincos_pct) if has_active_alien_target else "—"
	lincos_meter_value.tooltip_text = lincos_tip

	var risk := _compute_perturbation_risk()
	var risk_score: float = float(risk.score)
	var risk_tier: String = str(risk.tier)
	var risk_var: String = str(risk.variation)
	var risk_tip := "Perturbation Risk: %s (%.0f%%)\n• Rogue-Hijack Risk: %s (%d%% breaking cohort)\n• %s" % [
		risk_tier, risk_score,
		str(cohort_consent.get("rogue_hijack_risk", "Low")),
		int(cohort_consent.get("breaking_pct", 0)),
		LIGHT_ONLY_TOOLTIP,
	]
	perturbation_risk_bar.value = risk_score
	perturbation_risk_bar.theme_type_variation = "HUDProgress" if risk_score >= 28.0 else ""
	perturbation_risk_bar.tooltip_text = risk_tip
	perturbation_risk_value.text = risk_tier
	perturbation_risk_value.tooltip_text = risk_tip

	risk_tier_badge.text = ("⚠ Risk: %s" if risk_score >= 28.0 else "🛡 Risk: %s") % risk_tier
	risk_tier_badge.theme_type_variation = risk_var
	risk_tier_badge.tooltip_text = risk_tip


func _refresh_all() -> void:
	if flight != null:
		return
	var in_beam := bool(earth_beam_status.get("in_beam", true))
	var earth_full := str(earth_beam_status.get("rd_packet_note", "Sol Laser Link: Active (real-time at 1 AU) · Receiving human R&D"))
	if not in_beam:
		earth_full = "Sol Laser Link: Off Beam · Re-enter corridor to resume Earth R&D"
	var earth_short := "📡 Sol Laser Link: Active · R&D Live" if in_beam else "⚠ Sol Laser Link: Off Beam"

	if has_active_alien_target:
		target_title_label.text = "ORBITAL CONTACT · %s (%.1f ly)" % [target_name, target_distance_ly]
		var full_hindsight := "Last light seen (%.1f yr old): %s\nCommit estimate: %s\nPresent in orbit: %s" % [
			float(hindsight.get("last_light_age_yr", target_distance_ly)),
			str(hindsight.get("last_light_summary", "")),
			str(hindsight.get("commit_prediction", "")),
			str(hindsight.get("present_in_orbit", "")),
		]
		hindsight_line_label.text = "✦ Last Light %.1f yr  →  %s Orbit  [?]" % [
			float(hindsight.get("last_light_age_yr", target_distance_ly)),
			orbital_regime.capitalize(),
		]
		hindsight_line_label.tooltip_text = full_hindsight
		hindsight_panel.tooltip_text = full_hindsight
	else:
		target_title_label.text = "DEEP-SPACE CONTACT · STANDING BY IN EARTH ORBIT"
		hindsight_line_label.text = "%s  [?]" % earth_short
		hindsight_line_label.tooltip_text = "%s\n%s" % [earth_full, LIGHT_ONLY_TOOLTIP]
		hindsight_panel.tooltip_text = hindsight_line_label.tooltip_text

	standby_card.visible = not has_active_alien_target
	guided_card.visible = has_active_alien_target
	standby_earth_pill.text = earth_short
	standby_earth_pill.tooltip_text = earth_full
	standby_earth_pill.theme_type_variation = "HUDOk" if in_beam else "HUDWarn"
	details_container.visible = details_expanded

	for pid: String in pane_containers:
		(pane_containers[pid] as Control).visible = (pid == active_pane)
		var b := tab_buttons.get(pid) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if pid == active_pane else "HUDButton"

	_refresh_meters()
	_refresh_guided()
	_refresh_listen()
	_refresh_decode()
	_refresh_compose()
	_refresh_exchange_log()
	_refresh_worlds()


func _detach_reusable_guided_controls() -> void:
	for ctrl: Control in [
		guided_decode_bar,
		guided_decode_button,
		guided_biosphere_button,
		guided_witness_button,
		guided_reveal_button,
		guided_transmit_button,
		guided_beam_sol_button,
		guided_payload_row,
		guided_speaker_row,
	]:
		var p := ctrl.get_parent()
		if p != null and p != _guided_pool:
			p.remove_child(ctrl)
			_guided_pool.add_child(ctrl)
	for c in guided_body_box.get_children():
		guided_body_box.remove_child(c)
		c.queue_free()


func _move_from_pool(ctrl: Control, target: Node) -> void:
	var p := ctrl.get_parent()
	if p != null:
		p.remove_child(ctrl)
	target.add_child(ctrl)


func _refresh_situation_and_flow() -> void:
	var short_name := target_name.substr(0, 20)
	var sit_line := ""
	var sit_tip := ""
	match orbital_regime:
		"biosphere":
			sit_line = "%s Orbit · Living ocean & oxygen atmosphere below" % short_name
			sit_tip = "%s Orbit (%.1f ly)\nOrbital sensors confirm a tidally or sunlit living biosphere with free oxygen and cloud-band water vapor below.\nChoose Step 1 to run a 30-day hyperspectral scan (0.0 kg light-only)." % [target_name, target_distance_ly]
		"pretech":
			sit_line = "%s Orbit · Pre-radio surface hearthfires detected" % short_name
			sit_tip = "%s Orbit (%.1f ly)\nOptical night-side sweeps detect pre-industrial settlements and valley hearthfires with an unlit radio sky.\nChoose whether to watch silently or illuminate a mathematical sky primer." % [target_name, target_distance_ly]
		"remnant":
			sit_line = "%s Orbit · Fractured ring & silent surface ruins" % short_name
			sit_tip = "%s Orbit (%.1f ly)\nHigh-orbit radar traces a broken ring and weathered megastructures along the terminator.\nDecode any lingering beacon telemetry or beam your survey back to Sol." % [target_name, target_distance_ly]
		_:
			sit_line = "%s Orbit · Active carrier & night-side lattice" % short_name
			sit_tip = "%s Orbit (%.1f ly)\nOrbital sensors detect a structured narrowband carrier and glowing night-side lattices below.\nDecode the mathematical Lincos primer to 65%%, then compose a 0.0 kg light-only exchange." % [target_name, target_distance_ly]
	situation_header_label.text = sit_line
	situation_header_label.tooltip_text = sit_tip

	var on_step2 := (orbital_regime == "pretech") or (orbital_regime != "biosphere" and translation_confidence >= 65.0)
	step_pill_1.theme_type_variation = "HUDOk" if (on_step2 or current_contact_stage in ["biosphere_scan", "lincos_decoded"]) else "HUDAccent"
	step_pill_2.theme_type_variation = "HUDOk" if current_contact_stage in ["silent_witness", "sky_primer", "first_exchange"] else ("HUDAccent" if on_step2 else "HUDHint")
	step_pill_3.theme_type_variation = "HUDOk" if _has_performed_action else "HUDHint"

	if orbital_visual_plate != null:
		var want_key := OrbitalVisualPlate.cache_key(OrbitalVisualPlate.slugify(target_name), orbital_regime, current_contact_stage)
		if orbital_visual_plate.current_key != want_key or orbital_visual_plate.get_current_texture() == null:
			orbital_visual_plate.set_scene(target_name, target_star_id, orbital_regime, current_contact_stage)
		else:
			orbital_visual_plate.poll_ai_cache()
	_refresh_outcome_card()


func _refresh_guided() -> void:
	if not has_active_alien_target:
		return
	_detach_reusable_guided_controls()
	_refresh_situation_and_flow()

	if orbital_regime == "biosphere":
		var bio_tip := "Orbital spectroscopy confirms living atmospheric chemistry at %s. Only modulated light crosses the hull — zero physical samples (0.0 kg)." % target_name
		guided_step_banner.text = "Step 1: Living Biosphere Below"
		guided_summary_label.text = "🌱 Living Atmosphere · 0.0 kg Light-Only  [?]"
		guided_summary_label.tooltip_text = bio_tip
		guided_card.tooltip_text = bio_tip
		guided_biosphere_button.text = "Run 30-Day Biosphere Scan  [+Blueprint · 0% Risk · 0.0 kg]"
		guided_biosphere_button.tooltip_text = "Run 30-day orbital spectroscopy to sequence Extremophile Brine Membranes for Commons gardens (+25% water recovery, 0% perturbation, 0.0 kg)."
		_move_from_pool(guided_biosphere_button, guided_body_box)
		guided_body_box.add_child(_make_label("Gain: +Extremophile Blueprint · Cost: 30 d · Risk: 0%", "HUDHint", 10, false))
		return

	if orbital_regime == "pretech":
		var pre_tip := "Optical sweeps show pre-radio settlements on %s. Observe silently to protect their sky, or illuminate a primer to perturb their cultural trajectory." % target_name
		guided_step_banner.text = "Step 1: Pre-Industrial Culture Below"
		guided_summary_label.text = "◉ Pre-Radio Settlements · Observe or Reveal  [?]"
		guided_summary_label.tooltip_text = pre_tip
		guided_card.tooltip_text = pre_tip
		guided_witness_button.text = "Witness Silently  [0% Risk · +4% Archive]"
		guided_witness_button.tooltip_text = "Watch quietly from orbit with zero sky interference: 0% Perturbation · +4% Archive Clarity."
		guided_reveal_button.text = "Illuminate Sky Primer  [High Risk · Shapes Civ]"
		guided_reveal_button.tooltip_text = "Project a mathematical light primer onto their night sky: High Perturbation · Shapes civilization for centuries (0.0 kg)."
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		guided_witness_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		guided_reveal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_move_from_pool(guided_witness_button, row)
		_move_from_pool(guided_reveal_button, row)
		guided_body_box.add_child(row)
		guided_body_box.add_child(_make_label("Silent: 0% Risk (+4% Clarity) · Primer: High Perturbation", "HUDHint", 10, false))
		return

	if translation_confidence < 65.0:
		var step_gain := 12.0 * (1.40 if correlator_unlocked else 1.0)
		var dec_tip := "Assign ship linguists to lock onto %s's mathematical primer before opening a live reply channel (65%% confidence needed). Gain: +%.0f%% Lincos decode per shift, 0%% perturbation." % [target_name, step_gain]
		guided_step_banner.text = "Step 1 of 2: Decode Alien Mathematical Primer (%.0f%%)" % translation_confidence
		guided_summary_label.text = "🗣 %.0f%% / 65%% Primer Lock  [?]" % translation_confidence
		guided_summary_label.tooltip_text = dec_tip
		guided_card.tooltip_text = dec_tip
		guided_decode_button.text = "Assign Linguist Decode (+%.0f%% Lincos)" % step_gain
		guided_decode_button.tooltip_text = dec_tip
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		guided_decode_bar.value = translation_confidence
		guided_decode_bar.tooltip_text = dec_tip
		_move_from_pool(guided_decode_bar, row)
		_move_from_pool(guided_decode_button, row)
		guided_body_box.add_child(row)
		guided_body_box.add_child(_make_label("Gain: +%.0f%% Decode · Risk: 0%% · Unlocks Dialogue at 65%%" % step_gain, "HUDHint", 10, false))
		return

	# Step 2 of 2: Channel Open — Choose Message & Speaker.
	var comp_tip := "Lincos primer locked at %.0f%% confidence. Select light-only payload blocks (0.0 kg) and a living crew voice to speak for the ship." % translation_confidence
	guided_step_banner.text = "Step 2 of 2: Channel Open — Choose Message & Speaker"
	guided_summary_label.text = "✓ Lincos %.0f%% · 0.0 kg Light-Only  [?]" % translation_confidence
	guided_summary_label.tooltip_text = comp_tip
	guided_card.tooltip_text = comp_tip

	for c in guided_payload_row.get_children():
		guided_payload_row.remove_child(c)
		c.queue_free()
	guided_payload_row.add_theme_constant_override("h_separation", 6)
	guided_payload_row.add_theme_constant_override("v_separation", 4)
	for spec: Dictionary in PAYLOAD_BLOCKS:
		var pid: String = spec.id
		var on := bool(picked_payloads.get(pid, false))
		var risk_str := str(spec.get("risk_tag", "low")).capitalize()
		var pb := Button.new()
		pb.name = "GuidedPayload_" + pid
		pb.text = "%s%s [%s]" % ["✓ " if on else "", str(spec.label), risk_str]
		pb.tooltip_text = "%s\n%s\nRisk: %s · 0.0 kg light-only transfer." % [str(spec.label), str(spec.summary), risk_str]
		pb.theme_type_variation = "HUDSelected" if on else "HUDButton"
		pb.focus_mode = Control.FOCUS_NONE
		pb.add_theme_font_size_override("font_size", 11)
		pb.pressed.connect(func() -> void: set_payload_enabled(pid, not bool(picked_payloads.get(pid, false))))
		guided_payload_row.add_child(pb)
	guided_body_box.add_child(_make_label("Payload Blocks (0.0 kg Light-Only):", "HUDCaption", 11, false))
	_move_from_pool(guided_payload_row, guided_body_box)

	for c in guided_speaker_row.get_children():
		guided_speaker_row.remove_child(c)
		c.queue_free()
	guided_speaker_row.add_theme_constant_override("h_separation", 6)
	guided_speaker_row.add_theme_constant_override("v_separation", 4)
	var living := 0
	for v: Dictionary in voices:
		var vid := str(v.get("id", ""))
		var alive := str(v.get("status", "alive")) == "alive" and bool(v.get("alive", true))
		if not alive:
			continue
		living += 1
		var sb := Button.new()
		sb.name = "GuidedSpeaker_" + vid
		sb.text = str(v.name)
		sb.tooltip_text = "%s · %s (%s) · Living ship voice" % [
			str(v.name), str(v.get("guild", "")), str(v.get("tone", v.get("trait", "")))
		]
		sb.theme_type_variation = "HUDSelected" if vid == active_speaker_id else "HUDButton"
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size", 11)
		sb.pressed.connect(func() -> void: select_speaker(vid))
		guided_speaker_row.add_child(sb)
	guided_body_box.add_child(_make_label("Speaker Voice (Living Crew):", "HUDCaption", 11, false))
	_move_from_pool(guided_speaker_row, guided_body_box)

	var send_row := HBoxContainer.new()
	send_row.add_theme_constant_override("separation", 10)
	guided_transmit_button.disabled = (living == 0 or active_speaker_id.is_empty())
	guided_transmit_button.text = "Transmit Lincos Exchange (0.0 kg)"
	guided_transmit_button.tooltip_text = "Transmit selected light-only blocks across orbital light-lag (0.0 kg · Opens First Exchange)."
	guided_beam_sol_button.text = "Beam Discovery to Earth (+6% Sol Link)"
	guided_beam_sol_button.tooltip_text = "Beam astrometric and biosphere findings toward Sol (+6%% Sol Science Link · arrives at galaxy year %.1f)." % (galaxy_year + target_distance_ly)
	guided_transmit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guided_beam_sol_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_move_from_pool(guided_transmit_button, send_row)
	_move_from_pool(guided_beam_sol_button, send_row)
	guided_body_box.add_child(send_row)


func _refresh_listen() -> void:
	for c in listen_carriers_box.get_children():
		listen_carriers_box.remove_child(c)
		c.queue_free()
	if not has_active_alien_target:
		var empty_l := _make_label("◌ Earth Orbit · 0 Alien Carriers", "HUDHint", 11, false)
		empty_l.tooltip_text = "Standing by in Earth orbit — no alien orbital carriers in range."
		listen_carriers_box.add_child(empty_l)
	else:
		for row: Dictionary in carriers:
			var snr := float(row.get("snr", 0.0))
			var tip := "%s · %s\nSNR %.1f · light-lag %.4f yr · Doppler %.4f" % [
				str(row.get("channel", "")), str(row.get("source", "")), snr,
				float(row.get("light_lag_yr", 0.0)), float(row.get("doppler", 1.0))
			]
			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 8)
			var clbl := _make_label("%s · SNR %.1f" % [str(row.get("channel", "")), snr], "HUDLabel", 11, false)
			clbl.custom_minimum_size = Vector2(210, 0)
			clbl.tooltip_text = tip
			clbl.mouse_filter = Control.MOUSE_FILTER_STOP
			crow.add_child(clbl)
			var cbar := ProgressBar.new()
			cbar.min_value = 0.0
			cbar.max_value = 35.0
			cbar.value = clampf(snr, 0.0, 35.0)
			cbar.show_percentage = false
			cbar.custom_minimum_size = Vector2(80, 7)
			cbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cbar.tooltip_text = tip
			crow.add_child(cbar)
			var lag_lbl := _make_label("%.4f yr" % float(row.get("light_lag_yr", 0.0)), "HUDHint", 10, false)
			lag_lbl.tooltip_text = tip
			crow.add_child(lag_lbl)
			listen_carriers_box.add_child(crow)
	var in_beam := bool(earth_beam_status.get("in_beam", false))
	listen_earth_label.text = ("📡 Sol Beam Active · yr %.1f  [?]" if in_beam else "⚠ Sol Beam Off-Corridor · yr %.1f  [?]") % float(earth_beam_status.get("newest_light_year", 0.0))
	listen_earth_label.tooltip_text = "%s (newest Earth light: yr %.1f)" % [
		str(earth_beam_status.get("rd_packet_note", "")),
		float(earth_beam_status.get("newest_light_year", 0.0)),
	]
	listen_earth_label.mouse_filter = Control.MOUSE_FILTER_STOP
	listen_earth_label.theme_type_variation = "HUDOk" if in_beam else "HUDWarn"


func _refresh_decode() -> void:
	decode_progress_bar.value = translation_confidence
	decode_confidence_label.text = "%.0f%% Lincos" % translation_confidence
	decode_boost_label.mouse_filter = Control.MOUSE_FILTER_STOP
	if correlator_unlocked:
		decode_boost_label.text = "⚡ Correlator Active (+40% / 1.40×)  [?]"
		decode_boost_label.tooltip_text = "Lincos Pulse Correlator active: +40% (1.40x) primer decoding rate."
		decode_boost_label.theme_type_variation = "HUDOk"
	else:
		decode_boost_label.text = "Baseline Decoder 1.0×  [?]"
		decode_boost_label.tooltip_text = "Baseline Lincos decoder — build Lincos Pulse Correlator in Town Upgrades for +40% speed."
		decode_boost_label.theme_type_variation = "HUDHint"
	for c in decode_axes_box.get_children():
		decode_axes_box.remove_child(c)
		c.queue_free()
	var ambiguous := translation_confidence < 65.0
	for a: Dictionary in alien_axes:
		var pct := float(a.get("value", 0.5)) * 100.0
		var amb_str := "±%.0f%%" % (65.0 - translation_confidence) if ambiguous else "Resolved"
		var tip := "%s (%.0f%% · %s)\n%s" % [str(a.get("axis", "")), pct, amb_str, str(a.get("reading", ""))]
		var arow := HBoxContainer.new()
		arow.add_theme_constant_override("separation", 8)
		var albl := _make_label(str(a.get("axis", "")), "HUDCaption" if ambiguous else "HUDAccent", 11, false)
		albl.custom_minimum_size = Vector2(145, 0)
		albl.tooltip_text = tip
		albl.mouse_filter = Control.MOUSE_FILTER_STOP
		arow.add_child(albl)
		var abar := ProgressBar.new()
		abar.min_value = 0.0
		abar.max_value = 100.0
		abar.value = clampf(pct, 0.0, 100.0)
		abar.show_percentage = false
		abar.custom_minimum_size = Vector2(70, 7)
		abar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		abar.tooltip_text = tip
		arow.add_child(abar)
		var aval := _make_label("%.0f%% [%s]" % [pct, amb_str], "HUDHint" if ambiguous else "HUDOk", 10, false)
		aval.tooltip_text = tip
		arow.add_child(aval)
		decode_axes_box.add_child(arow)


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
			b.tooltip_text = "%s · %s guild (%s tone)" % [v.name, g_str, tone_str]
			b.disabled = false
			b.theme_type_variation = "HUDSelected" if vid == active_speaker_id else "HUDButton"
			b.pressed.connect(func() -> void: select_speaker(vid))
		else:
			var reason := str(v.get("death_reason", ""))
			if reason.is_empty():
				reason = "Assassinated in factional feud"
			b.text = "%s · %s · [Unavailable — %s]" % [v.name, g_str, reason]
			b.tooltip_text = "%s cannot transmit (%s)." % [v.name, reason]
			b.disabled = true
			b.theme_type_variation = "HUDFlat"
		speaker_box.add_child(b)
		speaker_buttons[vid] = b

	var hedged := bool(cohort_consent.get("hedged", false))
	var sup := int(cohort_consent.get("support_pct", 0))
	var opp := int(cohort_consent.get("oppose_pct", 0))
	consent_label.text = "🤝 Consent: %d%% For / %d%% Oppose · %s  [?]" % [
		sup, opp, "Hedged" if hedged else "Un-hedged"
	]
	consent_label.tooltip_text = "Cohort Consent: %d%% support / %d%% oppose · Tone: %s\n%s" % [
		sup, opp, "Hedged (internal dissent audible)" if hedged else "Un-hedged clarity", str(cohort_consent.get("note", ""))
	]
	consent_label.mouse_filter = Control.MOUSE_FILTER_STOP
	consent_label.theme_type_variation = "HUDWarn" if hedged else "HUDOk"
	var brk := int(cohort_consent.get("breaking_pct", 0))
	rogue_risk_label.text = "⚠ Rogue Risk: %s (%d%% breaking)" % [str(cohort_consent.get("rogue_hijack_risk", "Low")), brk]
	rogue_risk_label.tooltip_text = "Risk of unauthorized factional broadcast if interior strain continues."
	rogue_risk_label.mouse_filter = Control.MOUSE_FILTER_STOP
	rogue_risk_label.theme_type_variation = "HUDWarn" if brk >= 5 else "HUDHint"
	transmit_button.disabled = (living_count == 0 or active_speaker_id.is_empty())
	_refresh_meters()


func _refresh_exchange_log() -> void:
	for c in exchange_log_box.get_children():
		exchange_log_box.remove_child(c)
		c.queue_free()
	if exchange_log.is_empty():
		exchange_log_box.add_child(_make_label("◌ No transmissions recorded yet", "HUDHint", 11, false))
		return
	for e: Dictionary in exchange_log:
		var kind := str(e.get("kind", "sent"))
		var prefix := "[ROGUE UNAUTHORIZED]" if kind == "rogue" else ("[RECEIVED]" if kind == "received" else "[SENT]")
		var hedge_tag := " · hedged" if bool(e.get("hedged", false)) else ""
		var var_kind := "HUDWarn" if kind == "rogue" else ("HUDAccent" if kind == "received" else "HUDLabel")
		var lbl := _make_label(
			"%s %s%s · Ship yr %.1f · Gal yr %.1f  [?]" % [
				prefix,
				str(e.get("speaker", "")),
				hedge_tag,
				float(e.get("ship_year", 0.0)),
				float(e.get("galaxy_year_sent", 0.0)),
			],
			var_kind, 11, false)
		lbl.tooltip_text = "%s %s%s\nPayload: %s\nShip yr %.1f · Galaxy sent yr %.1f · Arrival/reply yr %.1f" % [
			prefix, str(e.get("speaker", "")), hedge_tag, str(e.get("payload", "")),
			float(e.get("ship_year", 0.0)), float(e.get("galaxy_year_sent", 0.0)), float(e.get("galaxy_year_reply", 0.0))
		]
		lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		exchange_log_box.add_child(lbl)


func _refresh_worlds() -> void:
	for c in worlds_network_box.get_children():
		worlds_network_box.remove_child(c)
		c.queue_free()
	for w: Dictionary in known_worlds:
		var wlbl := _make_label(
			"◈ %s · %s · %s  [?]" % [
				str(w.get("name", "")),
				str(w.get("regime", "")),
				str(w.get("league", "")),
			],
			"HUDLabel", 11, false)
		wlbl.tooltip_text = "%s (%s)\nRegime: %s\nTrajectory: %s\nNetwork: %s" % [
			str(w.get("name", "")), str(w.get("star_id", "")),
			str(w.get("regime", "")), str(w.get("trajectory", "")), str(w.get("league", ""))
		]
		wlbl.mouse_filter = Control.MOUSE_FILTER_STOP
		worlds_network_box.add_child(wlbl)
	earth_salvation_label.text = "📡 Sol Readiness: Shelter · Engine · Arks  [?]"
	earth_salvation_label.tooltip_text = "Sargasso Shelter: %s\nStellar Engine: %s\nDiaspora Arks: %s" % [
		str(earth_salvation_clues.get("sargasso_shelter", "")),
		str(earth_salvation_clues.get("stellar_engine", "")),
		str(earth_salvation_clues.get("diaspora_arks", "")),
	]
	earth_salvation_label.mouse_filter = Control.MOUSE_FILTER_STOP
