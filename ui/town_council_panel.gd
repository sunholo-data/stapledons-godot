class_name TownCouncilPanel
extends Control
## Wave 9 W9-4: Visual-First 3-Step Commons Town Council Cards.
##
## Styled strictly with StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
## Framed as ONE compact left-docked Town Card Workspace (<= 38% viewport width),
## leaving >= 62% of the 3D Commons garden court and open-rim starbow unobstructed.
## Shows ONE clear focal step at a time:
##   1. Town School (Default)  — Choose what the next generation learns (4 concise cards)
##   2. Families & Gardens     — Growth presets, morale festival, collapsed advanced sliders
##   3. Build Upgrades         — Ready-to-build blueprints first, locked schematics collapsed

signal closed
signal mode_changed(mode_id: String)
signal policy_changed(change: Dictionary)
signal ritual_enacted(ritual_id: String)
signal blueprint_fabricated(bp_id: String)
signal voice_status_changed(voice_id: String, alive: bool)

const MODES := [
	{"id": "school", "label": "1. Town School"},
	{"id": "families", "label": "2. Families & Gardens"},
	{"id": "upgrades", "label": "3. Build Upgrades"},
]

const CURRICULA := [
	{
		"id": "earth_heritage",
		"label": "Earth Heritage",
		"short": "🤝 Trust +  ·  📡 Sol R&D +50%",
		"chips": ["🤝 Trust +", "📡 Sol R&D +50%"],
		"risk_chip": "⚠ Off-Beam Strain ×2",
		"internal": "Stabilizes Founder-Ship-Native trust; +50% adoption of Earth-beam R&D packets.",
		"external": "Outbound beams to Sol carry political legitimacy for coordinated Earth survival.",
		"risk": "Long Earth-clock jumps or off-ray silence strike morale twice as hard.",
	},
	{
		"id": "closed_loop_ecology",
		"label": "Closed-Loop Gardens",
		"short": "🌱 Gardens +25%  ·  🛡 Blight −50%",
		"chips": ["🌱 Gardens +25%", "🛡 Blight −50%"],
		"risk_chip": "⚠ Preserver Caution",
		"internal": "+25% Commons garden & water resilience; halves biodome blight loss.",
		"external": "Signals stewardship that earns high trust with long-lived consensus worlds.",
		"risk": "Grows cautious Preserver majorities opposing high-gamma sprints or sky-reveals.",
	},
	{
		"id": "xenolinguistics_philosophy",
		"label": "Alien Languages & Thought",
		"short": "🗣 Decode 2.0×  ·  ◈ Multi-Axiom",
		"chips": ["🗣 Decode 2.0×", "◈ Multi-Axiom"],
		"risk_chip": "⚠ Youth Drift Risk",
		"internal": "2.0x Lincos primer and remnant archive decoding speed; higher confidence cap.",
		"external": "Unlocks multi-axiom Contact framing across unfamiliar alien value axes.",
		"risk": "Youth cohorts grow porous to contagious alien fatalism or collectivism.",
	},
	{
		"id": "relativistic_spire_science",
		"label": "Spire & Relativistic Physics",
		"short": "⚡ Compute +1  ·  ✦ High-γ Poise",
		"chips": ["⚡ Compute +1", "✦ High-γ Poise"],
		"risk_chip": "⚠ Wanderer Drift",
		"internal": "+1 effective compute & signal throughput; steadier crew under high-gamma cruise.",
		"external": "Unlocks precise astrometric and gravitational exchanges with advanced worlds.",
		"risk": "Empowers Wanderer factions reluctant to return toward Sol.",
	},
]

const BIRTH_POLICIES := [
	{
		"id": "encourage",
		"label": "Grow Families",
		"short": "👥 → 1,500  ·  💧 Food/Water −",
		"chips": ["👥 → 1,500", "💧 Food/Water −"],
		"note": "Grows the town toward 1,500 (more bay-shifts & linguists) while tightening water, garden, and drive mass margins.",
		"beds": {"staple_pct": 50.0, "water_membrane_pct": 20.0, "xeno_trial_pct": 10.0, "civic_park_pct": 20.0},
	},
	{
		"id": "hold",
		"label": "Steady Balance",
		"short": "👥 Steady  ·  ⚖ Balanced Reserves",
		"chips": ["👥 Steady", "⚖ Balanced Reserves"],
		"note": "Steady replacement pace with modest growth; preserves balanced reserves across multi-decade crossings.",
		"beds": {"staple_pct": 45.0, "water_membrane_pct": 20.0, "xeno_trial_pct": 10.0, "civic_park_pct": 25.0},
	},
	{
		"id": "restrict",
		"label": "Conserve Reserves",
		"short": "🛡 Mass/Water +  ·  ⚠ Youth Strain",
		"chips": ["🛡 Mass/Water +", "⚠ Youth Strain"],
		"note": "Conserves water, garden, and mass headroom; accumulates grievance among younger cohorts if held too long.",
		"beds": {"staple_pct": 40.0, "water_membrane_pct": 25.0, "xeno_trial_pct": 10.0, "civic_park_pct": 25.0},
	},
]

const BED_ZONES := [
	{"id": "staple_pct", "label": "Staple Crops"},
	{"id": "water_membrane_pct", "label": "Membrane Water Loop"},
	{"id": "xeno_trial_pct", "label": "Xenobiology Trial Beds"},
	{"id": "civic_park_pct", "label": "Civic Parklands"},
]

const RITUALS := [
	{"id": "founding_day", "label": "Hold Commons Festival", "cost": "1 shift · 4 garden"},
	{"id": "garden_renewal", "label": "Garden Renewal", "cost": "1 shift · 3 water"},
	{"id": "light_watch", "label": "Light-Watch", "cost": "1 shift · 2 power"},
]

const GUILD_LABELS := {
	"gardeners": "Gardeners",
	"engineers": "Engineers",
	"linguists": "Linguists & Archivists",
	"navigators": "Navigators",
}

const DOMAIN_LABELS := {
	"telescope": "Bow Telescope",
	"biodome": "Commons Biodome",
	"drive_ism": "Drive & Hull",
	"archive_spire": "Archive & Spire",
}

const ORIGIN_LABELS := {
	"earth_beam": "Sol Beam R&D",
	"town_rnd": "Commons Workshop",
	"biosphere": "Biosphere Study",
	"alien_exchange": "Contact Exchange",
	"remnant_salvage": "Remnant Beacon",
}

const RESOURCE_KEYS := ["mass", "water", "power", "heat", "garden", "fabrication", "compute", "signal"]
const RESOURCE_LABELS := {
	"mass": "Mass",
	"water": "Water",
	"power": "Power",
	"heat": "Heat",
	"garden": "Garden",
	"fabrication": "Fab",
	"compute": "Comp",
	"signal": "Signal",
}

const HEADER_METERS := [
	{"key": "garden", "label": "Food & Gardens"},
	{"key": "water", "label": "Water"},
	{"key": "power", "label": "Power"},
	{"key": "mass", "label": "Drive Mass"},
]

const BLUEPRINT_TAGS := {
	"bp_phased_array_1km2": "📡 Deep-Sky Radio",
	"bp_mir_nuller_10um": "🔭 10 μm Nuller · 0.5%",
	"bp_lincos_correlator": "🗣 Lincos Decode +40%",
	"bp_red_edge_pigments": "🌱 Garden Yield +30%",
	"bp_extremophile_membranes": "💧 Water Loop +25%",
	"bp_mycelial_soil": "🛡 Blight Risk −50%",
	"bp_magnetic_dust_deflector": "⚡ Dust Draw −35%",
	"bp_closed_cycle_radiators": "♨ Thermal +25%",
	"bp_fabrication_recycler": "⚙ Fab Waste −25%",
	"bp_quantum_lattice_slot3": "◈ Slot 3 + Minor",
	"bp_quantum_lattice_slot4": "◈ Compute Slot 4",
	"bp_spire_harmonic_baffle": "✦ Spire Dampener",
}

## All 12 canonical blueprints matching sim/blueprints.ail (strict 0.0 kg external mass).
const DEFAULT_BLUEPRINTS := [
	{
		"id": "bp_phased_array_1km2",
		"name": "1 km² Phased Array",
		"domain": "telescope",
		"origin": "earth_beam",
		"fabrication_shifts": 14,
		"internal_mass_blocks": 6,
		"prerequisite_id": "",
		"summary": "Unlocks deep-sky radio detection across the bow hull.",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_mir_nuller_10um",
		"name": "10 um Mid-IR Nuller",
		"domain": "telescope",
		"origin": "alien_exchange",
		"fabrication_shifts": 18,
		"internal_mass_blocks": 8,
		"prerequisite_id": "",
		"summary": "Separates faint waste heat from zodiacal dust (0.5% floor).",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_lincos_correlator",
		"name": "Lincos Pulse Correlator",
		"domain": "telescope",
		"origin": "earth_beam",
		"fabrication_shifts": 10,
		"internal_mass_blocks": 3,
		"prerequisite_id": "",
		"summary": "Accelerates alien mathematical primer decoding by 40%.",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_red_edge_pigments",
		"name": "Red-Edge Garden Pigments",
		"domain": "biodome",
		"origin": "biosphere",
		"fabrication_shifts": 8,
		"internal_mass_blocks": 2,
		"prerequisite_id": "",
		"summary": "Raises Commons garden yield by 30% per power unit.",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_extremophile_membranes",
		"name": "Extremophile Brine Membranes",
		"domain": "biodome",
		"origin": "biosphere",
		"fabrication_shifts": 10,
		"internal_mass_blocks": 4,
		"prerequisite_id": "",
		"summary": "Boosts closed-loop Commons water recovery by 25%.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_mycelial_soil",
		"name": "Closed-Cycle Mycelial Soil",
		"domain": "biodome",
		"origin": "biosphere",
		"fabrication_shifts": 9,
		"internal_mass_blocks": 3,
		"prerequisite_id": "",
		"summary": "Balances Commons root soil, halving crop blight risk.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_magnetic_dust_deflector",
		"name": "Magnetic Dust Deflector",
		"domain": "drive_ism",
		"origin": "alien_exchange",
		"fabrication_shifts": 20,
		"internal_mass_blocks": 10,
		"prerequisite_id": "",
		"summary": "Cuts high-speed interstellar dust shielding draw by 35%.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_closed_cycle_radiators",
		"name": "Droplet Heat Radiators",
		"domain": "drive_ism",
		"origin": "earth_beam",
		"fabrication_shifts": 12,
		"internal_mass_blocks": 7,
		"prerequisite_id": "",
		"summary": "Adds 25% internal thermal headroom at constant hull mass.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_fabrication_recycler",
		"name": "Zero-Slag Bay Recycler",
		"domain": "drive_ism",
		"origin": "earth_beam",
		"fabrication_shifts": 10,
		"internal_mass_blocks": 4,
		"prerequisite_id": "",
		"summary": "Cuts internal fabrication waste and shift demand by 25%.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_quantum_lattice_slot3",
		"name": "Quantum-Lattice Compute Bank III",
		"domain": "archive_spire",
		"origin": "earth_beam",
		"fabrication_shifts": 16,
		"internal_mass_blocks": 5,
		"prerequisite_id": "",
		"summary": "Unlocks a 3rd Archive slot and Minor School focus (70/30).",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_quantum_lattice_slot4",
		"name": "Quantum-Lattice Compute Bank IV",
		"domain": "archive_spire",
		"origin": "alien_exchange",
		"fabrication_shifts": 22,
		"internal_mass_blocks": 7,
		"prerequisite_id": "bp_quantum_lattice_slot3",
		"summary": "Unlocks a 4th compute slot for deep-sky and Lincos work.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_spire_harmonic_baffle",
		"name": "Spire Harmonic Baffle",
		"domain": "archive_spire",
		"origin": "remnant_salvage",
		"fabrication_shifts": 18,
		"internal_mass_blocks": 6,
		"prerequisite_id": "",
		"summary": "Damps standing Spire resonance during high-stress legs.",
		"discovered": false,
		"fabricated": false,
	},
]

## All 8 canonical featured voices matching sim/town_governance.ail initialVoices().
const DEFAULT_VOICES := [
	{"id": "voice_marta_okonkwo", "name": "Marta Okonkwo", "guild": "gardeners", "generation": "founders", "skill_rating": 0.88, "tone": "steward", "status": "alive", "death_reason": ""},
	{"id": "voice_tomas_lindholm", "name": "Tomas Lindholm", "guild": "engineers", "generation": "founders", "skill_rating": 0.90, "tone": "pragmatist", "status": "alive", "death_reason": ""},
	{"id": "voice_saira_qadri", "name": "Saira Qadri", "guild": "linguists", "generation": "founders", "skill_rating": 0.92, "tone": "diplomat", "status": "alive", "death_reason": ""},
	{"id": "voice_kenji_takahashi", "name": "Kenji Takahashi", "guild": "navigators", "generation": "founders", "skill_rating": 0.89, "tone": "explorer", "status": "alive", "death_reason": ""},
	{"id": "voice_ines_carvalho", "name": "Ines Carvalho", "guild": "gardeners", "generation": "ship_born", "skill_rating": 0.82, "tone": "ecologist", "status": "alive", "death_reason": ""},
	{"id": "voice_darius_mensah", "name": "Darius Mensah", "guild": "engineers", "generation": "ship_born", "skill_rating": 0.84, "tone": "builder", "status": "alive", "death_reason": ""},
	{"id": "voice_nadia_voronova", "name": "Nadia Voronova", "guild": "linguists", "generation": "ship_native", "skill_rating": 0.94, "tone": "xenolinguist", "status": "alive", "death_reason": ""},
	{"id": "voice_arjun_nair", "name": "Arjun Nair", "guild": "navigators", "generation": "ship_native", "skill_rating": 0.86, "tone": "relativist", "status": "alive", "death_reason": ""},
]

# Single docked left workspace (<= 38% width, keeping >= 62% of the 3D Commons open).
var header_panel := PanelContainer.new()
var workspace_panel := PanelContainer.new()
var close_button := Button.new()
var window_ctrl: MovableHudWindow = null

# Compact visual header widgets.
var pop_label := Label.new()
var mood_badge := Label.new()
var earth_link_label := Label.new()
var resource_bars := {} # key -> ProgressBar
var resource_bar_values := {} # key -> Label

# 3-Step Mode Pills & Step Containers (only ONE visible at a time).
var active_mode := "school" # "school" | "families" | "upgrades"
var mode_buttons := {} # mode_id -> Button
var mode_containers := {} # mode_id -> Control

# Step 1: Town School.
var curriculum_cards := {} # id -> PanelContainer
var curriculum_buttons := {} # id -> Button
var curriculum_note := Label.new()
var minor_curriculum_option := OptionButton.new()
var minor_curriculum_status := Label.new()

# Step 2: Families & Gardens.
var birth_buttons := {} # id -> Button
var birth_note := Label.new()
var ritual_buttons := {} # id -> Button
var ritual_status := Label.new()
var escalation_banner := Label.new()
var cohesion_bar := ProgressBar.new()
var dissent_warning_label := Label.new()
var advanced_beds_toggle := Button.new()
var advanced_beds_box := VBoxContainer.new()
var advanced_beds_expanded := false
var bed_sliders := {} # zone_id -> HSlider
var bed_labels := {} # zone_id -> Label
var bed_advisory := Label.new()
var civic_details_toggle := Button.new()
var civic_details_box := VBoxContainer.new()
var civic_details_expanded := false
var guild_box := VBoxContainer.new()
var voices_box := VBoxContainer.new()
var unauthorized_log_box := VBoxContainer.new()

# Step 3: Build Upgrades.
var ready_blueprints_box := VBoxContainer.new()
var locked_blueprints_toggle := Button.new()
var locked_blueprints_box := VBoxContainer.new()
var locked_blueprints_expanded := false
var blueprint_buttons := {} # bp_id -> Button
var fabrication_status := Label.new()

# Live state model.
var population_total := 1000
var population_cap := 1500
var generations := {"founders": 52, "ship_born": 25, "ship_native": 23}
var earth_in_beam := true
var earth_rd_epoch_yr := 250.0
var bubble_resources := {
	"mass": 78,
	"water": 82,
	"power": 88,
	"heat": 74,
	"garden": 80,
	"fabrication": 64,
	"compute": 18,
	"signal": 72,
}
var primary_curriculum := "earth_heritage"
var minor_curriculum := ""
var birth_policy := "hold"
var total_lit_beds := 20 # units of 100 m^2 lit beds in the Commons
var bed_mix := {
	"staple_pct": 45.0,
	"water_membrane_pct": 20.0,
	"xeno_trial_pct": 10.0,
	"civic_park_pct": 25.0,
}
var guilds := [
	{"id": "gardeners", "label": "Gardeners", "mood": [206, 48, 11, 0]},
	{"id": "engineers", "label": "Engineers", "mood": [206, 48, 11, 0]},
	{"id": "linguists", "label": "Linguists & Archivists", "mood": [183, 42, 10, 0]},
	{"id": "navigators", "label": "Navigators", "mood": [183, 42, 10, 0]},
]
var featured_voices: Array = []
var dissent_warnings: Array = []
var unauthorized_events: Array = []
var blueprints: Array = []
var unlocked_blueprints: Dictionary = {}
var last_ritual := ""
var _updating_sliders := false


func _init() -> void:
	name = "TownCouncilPanel"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = StapledonTheme.theme()
	for bp: Dictionary in DEFAULT_BLUEPRINTS:
		blueprints.append(bp.duplicate(true))
	for v: Dictionary in DEFAULT_VOICES:
		featured_voices.append(v.duplicate(true))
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
	# 1. Compact Visual Header (left-docked, 38% width, leaves 3D Commons wide open).
	header_panel.name = "TownHeaderPanel"
	header_panel.theme_type_variation = "HUDPanel"
	header_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	header_panel.anchor_left = 0.015
	header_panel.anchor_right = 0.395
	header_panel.anchor_top = 0.015
	header_panel.anchor_bottom = 0.165
	header_panel.offset_left = 0.0
	header_panel.offset_right = 0.0
	header_panel.offset_top = 0.0
	header_panel.offset_bottom = 0.0
	add_child(header_panel)

	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	header_panel.add_child(hbox)

	var top_row := HBoxContainer.new()
	top_row.name = "TownWindowHeader"
	top_row.add_theme_constant_override("separation", 8)
	hbox.add_child(top_row)

	var title := _make_label("COMMONS TOWN", "HUDTitle", 16, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title)

	close_button.name = "CloseTownCouncil"
	close_button.text = "Close [Esc]"
	close_button.theme_type_variation = "HUDButton"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 12)
	close_button.pressed.connect(close_panel)
	top_row.add_child(close_button)

	# Visual status pills: Citizens · Town Mood · Earth Link.
	var status_row := HFlowContainer.new()
	status_row.add_theme_constant_override("h_separation", 10)
	status_row.add_theme_constant_override("v_separation", 2)
	hbox.add_child(status_row)

	pop_label = _make_label("1,000 Citizens", "HUDValue", 12, false)
	status_row.add_child(pop_label)

	mood_badge = _make_label("Town Mood: Calm", "HUDOk", 12, false)
	status_row.add_child(mood_badge)

	earth_link_label = _make_label("Earth Link: Receiving R&D", "HUDAccent", 12, false)
	status_row.add_child(earth_link_label)

	# 4 clean progress bars: Food & Gardens, Water, Power, Drive Mass.
	var meters_grid := GridContainer.new()
	meters_grid.name = "HeaderResourceMeters"
	meters_grid.columns = 4
	meters_grid.add_theme_constant_override("h_separation", 8)
	meters_grid.add_theme_constant_override("v_separation", 2)
	hbox.add_child(meters_grid)

	for m: Dictionary in HEADER_METERS:
		var mbox := VBoxContainer.new()
		mbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbox.add_theme_constant_override("separation", 2)
		meters_grid.add_child(mbox)

		var mhead := HBoxContainer.new()
		mbox.add_child(mhead)
		var mlbl := _make_label(m.label, "HUDHint", 10, false)
		mlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mhead.add_child(mlbl)
		var mval := _make_label("80%", "HUDValue", 10, false)
		mhead.add_child(mval)
		resource_bar_values[m.key] = mval

		var bar := ProgressBar.new()
		bar.name = "Meter_" + str(m.key)
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbox.add_child(bar)
		resource_bars[m.key] = bar

	# 2. Single Docked Town Card Workspace (left side, 38% width, ONE step at a time).
	workspace_panel.name = "TownCardWorkspace"
	workspace_panel.theme_type_variation = "HUDPanel"
	workspace_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	workspace_panel.anchor_left = 0.015
	workspace_panel.anchor_right = 0.395
	workspace_panel.anchor_top = 0.175
	workspace_panel.anchor_bottom = 0.895
	workspace_panel.offset_left = 0.0
	workspace_panel.offset_right = 0.0
	workspace_panel.offset_top = 0.0
	workspace_panel.offset_bottom = 0.0
	add_child(workspace_panel)

	var ws_col := VBoxContainer.new()
	ws_col.add_theme_constant_override("separation", 8)
	ws_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace_panel.add_child(ws_col)

	# 3 Simple Mode Pills.
	var pill_row := HBoxContainer.new()
	pill_row.name = "TownModePills"
	pill_row.add_theme_constant_override("separation", 6)
	ws_col.add_child(pill_row)
	for m: Dictionary in MODES:
		var mid: String = m.id
		var b := Button.new()
		b.name = "TownMode_" + mid
		b.text = m.label
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: select_mode(mid))
		pill_row.add_child(b)
		mode_buttons[mid] = b

	var ws_scroll := ScrollContainer.new()
	ws_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ws_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ws_col.add_child(ws_scroll)

	var ws_stack := VBoxContainer.new()
	ws_stack.add_theme_constant_override("separation", 8)
	ws_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ws_scroll.add_child(ws_stack)

	_build_school_step(ws_stack)
	_build_families_step(ws_stack)
	_build_upgrades_step(ws_stack)
	window_ctrl = MovableHudWindow.attach(header_panel, "Commons Town", top_row, {
		"companion_controls": [workspace_panel],
		"minimize_insert_index": 1,
	})


func _make_tip_badge(tip: String, badge_name := "") -> Label:
	var b := _make_label("[?]", "HUDCaption", 11, false)
	if not badge_name.is_empty():
		b.name = badge_name
	b.tooltip_text = tip
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b


func _build_school_step(parent: Control) -> void:
	var step := VBoxContainer.new()
	step.name = "Step_school"
	step.add_theme_constant_override("separation", 5)
	parent.add_child(step)
	mode_containers["school"] = step

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	step.add_child(head_row)
	var step_title := _make_label("Next-Generation School Focus", "HUDCardTitle", 13, false)
	step_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(step_title)
	head_row.add_child(_make_tip_badge(
		"Sets what the ship's youth cohorts master over multi-decade legs. Hover any focus card for internal, diplomatic, and cultural trade-offs.",
		"SchoolStepTip"))

	for c: Dictionary in CURRICULA:
		var cid: String = c.id
		var tip := "%s\n• Ship Interior: %s\n• Deep-Space Contact: %s\n• Trade-off: %s" % [
			str(c.label), str(c.internal), str(c.external), str(c.risk)
		]
		var card := PanelContainer.new()
		card.name = "CurriculumCard_" + cid
		card.theme_type_variation = "HUDCard"
		card.tooltip_text = tip
		step.add_child(card)
		curriculum_cards[cid] = card

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 5)
		info.add_child(title_row)
		var lbl := _make_label(c.label, "HUDLabel", 13, false)
		lbl.tooltip_text = tip
		title_row.add_child(lbl)
		title_row.add_child(_make_tip_badge(tip, "CurriculumTip_" + cid))

		var chip_row := HFlowContainer.new()
		chip_row.name = "CurriculumChips_" + cid
		chip_row.add_theme_constant_override("h_separation", 8)
		chip_row.add_theme_constant_override("v_separation", 2)
		info.add_child(chip_row)
		var chips: Array = c.get("chips", [])
		for idx in chips.size():
			var pill := _make_label(str(chips[idx]), "HUDOk" if idx == 0 else "HUDAccent", 11, false)
			pill.tooltip_text = tip
			chip_row.add_child(pill)
		var risk_pill := _make_label(str(c.get("risk_chip", "")), "HUDHint", 11, false)
		risk_pill.tooltip_text = "Trade-off: " + str(c.risk)
		chip_row.add_child(risk_pill)

		var b := Button.new()
		b.name = "Curriculum_" + cid
		b.text = "Select Focus"
		b.tooltip_text = tip
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func() -> void: set_curriculum(cid))
		row.add_child(b)
		curriculum_buttons[cid] = b

	curriculum_note = _make_label("", "HUDHint", 11, false)
	curriculum_note.mouse_filter = Control.MOUSE_FILTER_STOP
	step.add_child(curriculum_note)

	# Minor Focus slot (compact, unlocked via bp_quantum_lattice_slot3).
	var minor_card := PanelContainer.new()
	minor_card.name = "MinorFocusCard"
	minor_card.theme_type_variation = "HUDCard"
	minor_card.tooltip_text = "Secondary 30% youth track alongside the 70% primary focus. Unlocked by building Quantum-Lattice Compute Bank III in Step 3."
	step.add_child(minor_card)
	var mbox := VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 3)
	minor_card.add_child(mbox)

	var minor_row := HBoxContainer.new()
	minor_row.add_theme_constant_override("separation", 6)
	mbox.add_child(minor_row)
	minor_row.add_child(_make_label("Minor (30%):", "HUDCaption", 11, false))
	minor_curriculum_option.name = "MinorCurriculumOption"
	minor_curriculum_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	minor_curriculum_option.add_item("None (Primary 100%)", 0)
	minor_curriculum_option.set_item_metadata(0, "")
	for i in CURRICULA.size():
		minor_curriculum_option.add_item(CURRICULA[i].label, i + 1)
		minor_curriculum_option.set_item_metadata(i + 1, CURRICULA[i].id)
	minor_curriculum_option.item_selected.connect(func(idx: int) -> void:
		set_minor_curriculum(str(minor_curriculum_option.get_item_metadata(idx))))
	minor_row.add_child(minor_curriculum_option)

	minor_curriculum_status = _make_label("", "HUDDisabled", 11, false)
	minor_curriculum_status.mouse_filter = Control.MOUSE_FILTER_STOP
	mbox.add_child(minor_curriculum_status)


func _build_families_step(parent: Control) -> void:
	var step := VBoxContainer.new()
	step.name = "Step_families"
	step.add_theme_constant_override("separation", 6)
	parent.add_child(step)
	mode_containers["families"] = step

	step.add_child(_make_label("Town Growth & Commons Balance", "HUDCardTitle", 13, false))

	# 3 clear preset buttons.
	var growth_card := PanelContainer.new()
	growth_card.name = "GrowthPolicyCard"
	growth_card.theme_type_variation = "HUDCard"
	growth_card.tooltip_text = "Sets family growth cadence and Commons garden bed mix. Hover any preset for population and reserve trade-offs."
	step.add_child(growth_card)
	var gbox := VBoxContainer.new()
	gbox.add_theme_constant_override("separation", 5)
	growth_card.add_child(gbox)
	var g_head := HBoxContainer.new()
	g_head.add_theme_constant_override("separation", 6)
	gbox.add_child(g_head)
	var g_cap := _make_label("GROWTH & RESERVES", "HUDCaption", 11, false)
	g_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_head.add_child(g_cap)
	g_head.add_child(_make_tip_badge(growth_card.tooltip_text, "GrowthPolicyTip"))

	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 5)
	gbox.add_child(b_row)
	for bp: Dictionary in BIRTH_POLICIES:
		var bid: String = bp.id
		var b := Button.new()
		b.name = "Birth_" + bid
		b.text = bp.label
		b.tooltip_text = "%s\n%s\n%s" % [str(bp.label), str(bp.short), str(bp.note)]
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func() -> void: _apply_family_preset(bid))
		b_row.add_child(b)
		birth_buttons[bid] = b

	birth_note = _make_label("", "HUDAccent", 11, false)
	birth_note.mouse_filter = Control.MOUSE_FILTER_STOP
	gbox.add_child(birth_note)

	# Morale & Security Alert + Cohesion Meter + Commons Festival button.
	var morale_card := PanelContainer.new()
	morale_card.name = "MoraleCivicCard"
	morale_card.theme_type_variation = "HUDCard"
	morale_card.tooltip_text = "Tracks interior cohort cohesion and unauthorized broadcast risk. Enact civic gatherings to steady morale during long crossings."
	step.add_child(morale_card)
	var mbox := VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 5)
	morale_card.add_child(mbox)

	var m_head := HBoxContainer.new()
	m_head.add_theme_constant_override("separation", 6)
	mbox.add_child(m_head)
	var m_cap := _make_label("COMMONS COHESION & WATCH", "HUDCaption", 11, false)
	m_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_head.add_child(m_cap)
	m_head.add_child(_make_tip_badge(morale_card.tooltip_text, "MoraleWatchTip"))

	var coh_row := HBoxContainer.new()
	coh_row.add_theme_constant_override("separation", 8)
	mbox.add_child(coh_row)
	escalation_banner = _make_label("", "HUDOk", 11, false)
	escalation_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	coh_row.add_child(escalation_banner)

	cohesion_bar.name = "TownCohesionBar"
	cohesion_bar.min_value = 0.0
	cohesion_bar.max_value = 100.0
	cohesion_bar.show_percentage = false
	cohesion_bar.custom_minimum_size = Vector2(72, 8)
	cohesion_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cohesion_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coh_row.add_child(cohesion_bar)

	dissent_warning_label = _make_label("", "HUDWarn", 11, false)
	dissent_warning_label.mouse_filter = Control.MOUSE_FILTER_STOP
	mbox.add_child(dissent_warning_label)

	var r_row := HFlowContainer.new()
	r_row.add_theme_constant_override("h_separation", 6)
	r_row.add_theme_constant_override("v_separation", 4)
	mbox.add_child(r_row)
	for r: Dictionary in RITUALS:
		var rid: String = r.id
		var b := Button.new()
		b.name = "Ritual_" + rid
		b.text = r.label
		b.tooltip_text = "%s\nCost: %s · Steadies town morale across cohorts." % [str(r.label), str(r.cost)]
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func() -> void: enact_ritual(rid))
		r_row.add_child(b)
		ritual_buttons[rid] = b

	ritual_status = _make_label("✦ Gatherings steady morale · 1 shift", "HUDHint", 11, false)
	ritual_status.tooltip_text = "Hold a Commons gathering to steady morale during long relativistic crossings."
	ritual_status.mouse_filter = Control.MOUSE_FILTER_STOP
	mbox.add_child(ritual_status)

	# Collapsed Advanced Bed Ratios disclosure (hidden by default).
	advanced_beds_toggle.name = "AdvancedBedsToggle"
	advanced_beds_toggle.text = "Advanced bed ratios ▾"
	advanced_beds_toggle.theme_type_variation = "HUDFlat"
	advanced_beds_toggle.focus_mode = Control.FOCUS_NONE
	advanced_beds_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	advanced_beds_toggle.add_theme_font_size_override("font_size", 12)
	advanced_beds_toggle.pressed.connect(func() -> void: toggle_advanced_beds(not advanced_beds_expanded))
	step.add_child(advanced_beds_toggle)

	advanced_beds_box.name = "AdvancedBedsBox"
	advanced_beds_box.visible = false
	advanced_beds_box.add_theme_constant_override("separation", 5)
	step.add_child(advanced_beds_box)

	var bed_card := PanelContainer.new()
	bed_card.theme_type_variation = "HUDCard"
	advanced_beds_box.add_child(bed_card)
	var bed_inner := VBoxContainer.new()
	bed_inner.add_theme_constant_override("separation", 4)
	bed_card.add_child(bed_inner)
	for z: Dictionary in BED_ZONES:
		var zid: String = z.id
		var zlabel := _make_label(z.label, "HUDLabel", 11, false)
		bed_inner.add_child(zlabel)
		bed_labels[zid] = zlabel
		var sl := HSlider.new()
		sl.name = "BedSlider_" + zid
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 1.0
		sl.value = float(bed_mix.get(zid, 25.0))
		sl.value_changed.connect(func(v: float) -> void:
			if not _updating_sliders:
				set_bed_allocation(zid, v))
		bed_inner.add_child(sl)
		bed_sliders[zid] = sl
	bed_advisory = _make_label("", "HUDHint", 11, true)
	bed_inner.add_child(bed_advisory)

	# Collapsed Civic Voices & Guilds disclosure (hidden by default).
	civic_details_toggle.name = "CivicDetailsToggle"
	civic_details_toggle.text = "Guilds & featured voices ▾"
	civic_details_toggle.theme_type_variation = "HUDFlat"
	civic_details_toggle.focus_mode = Control.FOCUS_NONE
	civic_details_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	civic_details_toggle.add_theme_font_size_override("font_size", 12)
	civic_details_toggle.pressed.connect(func() -> void: toggle_civic_details(not civic_details_expanded))
	step.add_child(civic_details_toggle)

	civic_details_box.name = "CivicDetailsBox"
	civic_details_box.visible = false
	civic_details_box.add_theme_constant_override("separation", 6)
	step.add_child(civic_details_box)

	var guilds_card := PanelContainer.new()
	guilds_card.theme_type_variation = "HUDCard"
	civic_details_box.add_child(guilds_card)
	var g_inner := VBoxContainer.new()
	g_inner.add_theme_constant_override("separation", 3)
	guilds_card.add_child(g_inner)
	g_inner.add_child(_make_label("GUILD MOOD SPLIT", "HUDCaption", 11, false))
	guild_box.add_theme_constant_override("separation", 2)
	g_inner.add_child(guild_box)

	var voices_card := PanelContainer.new()
	voices_card.theme_type_variation = "HUDCard"
	civic_details_box.add_child(voices_card)
	var v_inner := VBoxContainer.new()
	v_inner.add_theme_constant_override("separation", 3)
	voices_card.add_child(v_inner)
	v_inner.add_child(_make_label("FEATURED CIVIC VOICES", "HUDCaption", 11, false))
	voices_box.add_theme_constant_override("separation", 2)
	v_inner.add_child(voices_box)

	var log_card := PanelContainer.new()
	log_card.theme_type_variation = "HUDCard"
	civic_details_box.add_child(log_card)
	var l_inner := VBoxContainer.new()
	l_inner.add_theme_constant_override("separation", 3)
	log_card.add_child(l_inner)
	l_inner.add_child(_make_label("RECENT UNAUTHORIZED ACTS", "HUDCaption", 11, false))
	unauthorized_log_box.add_theme_constant_override("separation", 2)
	l_inner.add_child(unauthorized_log_box)


func _build_upgrades_step(parent: Control) -> void:
	var step := VBoxContainer.new()
	step.name = "Step_upgrades"
	step.add_theme_constant_override("separation", 6)
	parent.add_child(step)
	mode_containers["upgrades"] = step

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	step.add_child(head_row)
	var up_title := _make_label("Ship Upgrades · Internal Mass Only", "HUDCardTitle", 13, false)
	up_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(up_title)
	head_row.add_child(_make_tip_badge(
		"All ship upgrades reallocate internal bay-shifts and internal mass blocks only (0.0 kg external mass).",
		"UpgradesStepTip"))

	ready_blueprints_box.name = "ReadyBlueprintsBox"
	ready_blueprints_box.add_theme_constant_override("separation", 5)
	step.add_child(ready_blueprints_box)

	fabrication_status = _make_label("✦ 0.0 kg external · Internal shifts & mass only", "HUDHint", 11, false)
	fabrication_status.tooltip_text = "Upgrades reallocate internal bay-shifts and internal mass blocks only (0.0 kg external mass)."
	fabrication_status.mouse_filter = Control.MOUSE_FILTER_STOP
	step.add_child(fabrication_status)

	locked_blueprints_toggle.name = "LockedBlueprintsToggle"
	locked_blueprints_toggle.text = "Locked Schematics ▾"
	locked_blueprints_toggle.theme_type_variation = "HUDFlat"
	locked_blueprints_toggle.focus_mode = Control.FOCUS_NONE
	locked_blueprints_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	locked_blueprints_toggle.add_theme_font_size_override("font_size", 12)
	locked_blueprints_toggle.pressed.connect(func() -> void: toggle_locked_blueprints(not locked_blueprints_expanded))
	step.add_child(locked_blueprints_toggle)

	locked_blueprints_box.name = "LockedBlueprintsBox"
	locked_blueprints_box.visible = false
	locked_blueprints_box.add_theme_constant_override("separation", 5)
	step.add_child(locked_blueprints_box)


func open_panel() -> void:
	if window_ctrl != null:
		window_ctrl.sync_host_closed()
	header_panel.visible = true
	workspace_panel.visible = true
	visible = true
	_refresh_all()


func close_panel() -> void:
	if window_ctrl != null:
		window_ctrl.sync_host_closed()
	visible = false
	closed.emit()


func select_mode(mode_id: String) -> bool:
	if not mode_containers.has(mode_id):
		return false
	active_mode = mode_id
	_refresh_modes()
	mode_changed.emit(mode_id)
	return true


func toggle_advanced_beds(open: bool) -> void:
	advanced_beds_expanded = open
	advanced_beds_box.visible = open
	advanced_beds_toggle.text = "Advanced bed ratios ▴" if open else "Advanced bed ratios ▾"


func toggle_civic_details(open: bool) -> void:
	civic_details_expanded = open
	civic_details_box.visible = open
	civic_details_toggle.text = "Guilds & featured voices ▴" if open else "Guilds & featured voices ▾"


func toggle_locked_blueprints(open: bool) -> void:
	locked_blueprints_expanded = open
	locked_blueprints_box.visible = open
	_update_locked_toggle_label()


func _apply_family_preset(policy: String) -> void:
	if not set_birth_policy(policy):
		return
	for bp: Dictionary in BIRTH_POLICIES:
		if bp.id == policy and bp.get("beds") is Dictionary:
			var beds := bp.beds as Dictionary
			for k: String in beds:
				if bed_mix.has(k):
					bed_mix[k] = float(beds[k])
			_refresh_beds()
			break


## Fraction of viewport left unobstructed by the docked workspace (verifies 3D Commons visibility).
func viewport_open_fraction() -> float:
	var covered := 0.0
	for p: Control in [header_panel, workspace_panel]:
		var w := clampf(p.anchor_right - p.anchor_left, 0.0, 1.0)
		var h := clampf(p.anchor_bottom - p.anchor_top, 0.0, 1.0)
		covered += w * h
	return clampf(1.0 - covered, 0.0, 1.0)


func apply_town_state_json(payload: Variant) -> void:
	var parsed: Variant = JSON.parse_string(payload) if payload is String else payload
	if parsed is Dictionary:
		apply_town_state(parsed as Dictionary)


func apply_blueprint_registry_json(payload: Variant) -> void:
	var parsed: Variant = JSON.parse_string(payload) if payload is String else payload
	if parsed is Dictionary:
		apply_blueprint_registry(parsed as Dictionary)
		_refresh_all()


## Ingests canonical sim/town_governance.ail `townStateJson` & sim/blueprints.ail
## `blueprintRegistryJson` dictionaries (as well as partial UI overrides).
func apply_town_state(state: Dictionary) -> void:
	if state.has("total_headcount"):
		population_total = int(state.total_headcount)
	elif state.has("population"):
		population_total = int(state.population)
	if state.has("population_cap"):
		population_cap = int(state.population_cap)
	if state.get("generations") is Dictionary:
		generations = (state.generations as Dictionary).duplicate(true)
	if state.has("earth_in_beam"):
		earth_in_beam = bool(state.earth_in_beam)
	if state.has("earth_rd_epoch_yr"):
		earth_rd_epoch_yr = float(state.earth_rd_epoch_yr)
	if state.get("resources") is Dictionary:
		for k: String in RESOURCE_KEYS:
			if (state.resources as Dictionary).has(k):
				bubble_resources[k] = int(state.resources[k])
	if state.has("primary_curriculum") and state.primary_curriculum != null:
		primary_curriculum = str(state.primary_curriculum)
	elif state.has("curriculum"):
		primary_curriculum = str(state.curriculum)
	if state.has("minor_curriculum"):
		minor_curriculum = "" if state.minor_curriculum == null else str(state.minor_curriculum)
	if state.has("birth_policy"):
		birth_policy = str(state.birth_policy)
	var beds_in: Variant = state.get("commons_beds", state.get("bed_mix", null))
	if beds_in is Dictionary:
		var bd := beds_in as Dictionary
		for z: Dictionary in BED_ZONES:
			if bd.has(z.id):
				bed_mix[z.id] = float(bd[z.id])
	if state.get("cohorts") is Array:
		_ingest_canonical_cohorts(state.cohorts as Array)
	elif state.get("guilds") is Array:
		guilds = (state.guilds as Array).duplicate(true)
	if state.get("voices") is Array:
		featured_voices = []
		for raw_v in (state.voices as Array):
			if raw_v is Dictionary:
				featured_voices.append(_normalize_voice(raw_v as Dictionary))
	if state.get("dissent_warnings") is Array:
		dissent_warnings = (state.dissent_warnings as Array).duplicate(true)
	elif state.has("dissent_warning_active"):
		if bool(state.dissent_warning_active):
			dissent_warnings = ["Active cohort strain — review Commons policies before unrest escalates."]
		else:
			dissent_warnings = []
	if state.get("unauthorized_events") is Array:
		unauthorized_events = (state.unauthorized_events as Array).duplicate(true)
	var bps_in: Variant = state.get("blueprints", null)
	if bps_in is Dictionary:
		apply_blueprint_registry(bps_in as Dictionary)
	elif bps_in is Array:
		blueprints = (bps_in as Array).duplicate(true)
		for bp: Dictionary in blueprints:
			if bool(bp.get("fabricated", false)):
				unlocked_blueprints[str(bp.get("id", ""))] = true
	_refresh_all()


func apply_blueprint_registry(reg: Dictionary) -> void:
	var disc: Array = reg.get("discovered", []) if reg.get("discovered") is Array else []
	var fab: Array = reg.get("fabricated", []) if reg.get("fabricated") is Array else []
	for bp: Dictionary in blueprints:
		var bid := str(bp.get("id", ""))
		if disc.has(bid) or fab.has(bid):
			bp["discovered"] = true
		if fab.has(bid):
			bp["fabricated"] = true
			unlocked_blueprints[bid] = true
	var unlocks: Variant = reg.get("unlocks", null)
	if unlocks is Dictionary:
		var u := unlocks as Dictionary
		if bool(u.get("archive_slot3_and_minor", false)) or bool(u.get("minor_curriculum_unlocked", false)):
			unlocked_blueprints["bp_quantum_lattice_slot3"] = true
		if bool(u.get("phased_array_1km2", false)):
			unlocked_blueprints["bp_phased_array_1km2"] = true
		if bool(u.get("mir_nuller_10um", false)):
			unlocked_blueprints["bp_mir_nuller_10um"] = true
		if bool(u.get("lincos_correlator", false)):
			unlocked_blueprints["bp_lincos_correlator"] = true


func _ingest_canonical_cohorts(cohorts: Array) -> void:
	var guild_order := ["gardeners", "engineers", "linguists", "navigators"]
	var agg := {}
	for gid: String in guild_order:
		agg[gid] = [0, 0, 0, 0]
	var gen_totals := {"founders": 0, "ship_born": 0, "ship_native": 0}
	var total := 0
	for raw_c in cohorts:
		if not (raw_c is Dictionary):
			continue
		var c := raw_c as Dictionary
		var gid := str(c.get("guild", "gardeners"))
		var gen := str(c.get("generation", "founders"))
		var hc := int(c.get("headcount", 0))
		total += hc
		if gen_totals.has(gen):
			gen_totals[gen] = int(gen_totals[gen]) + hc
		var m_raw: Variant = c.get("mood", {})
		if agg.has(gid) and m_raw is Dictionary:
			var m := m_raw as Dictionary
			var cur: Array = agg[gid]
			cur[0] = int(cur[0]) + int(m.get("content", 0))
			cur[1] = int(cur[1]) + int(m.get("uneasy", 0))
			cur[2] = int(cur[2]) + int(m.get("strained", 0))
			cur[3] = int(cur[3]) + int(m.get("breaking", 0))
	if total > 0:
		population_total = total
		for gk: String in gen_totals:
			generations[gk] = int(round(float(gen_totals[gk]) * 100.0 / float(total)))
	guilds = []
	for gid: String in guild_order:
		guilds.append({"id": gid, "label": GUILD_LABELS.get(gid, gid), "mood": agg[gid]})


static func _normalize_voice(v: Dictionary) -> Dictionary:
	var out := v.duplicate(true)
	if not out.has("status"):
		out["status"] = "alive" if bool(out.get("alive", true)) else "murdered"
	out["alive"] = str(out.get("status", "alive")) == "alive"
	if out.get("death_reason") == null:
		out["death_reason"] = ""
	return out


func set_curriculum(id: String) -> bool:
	var valid := false
	for c: Dictionary in CURRICULA:
		if c.id == id:
			valid = true
			break
	if not valid:
		return false
	primary_curriculum = id
	if minor_curriculum == primary_curriculum:
		minor_curriculum = ""
	_refresh_all()
	policy_changed.emit({"kind": "curriculum", "curriculum": primary_curriculum, "minor_curriculum": minor_curriculum})
	return true


func is_minor_curriculum_unlocked() -> bool:
	return bool(unlocked_blueprints.get("bp_quantum_lattice_slot3", false))


func set_minor_curriculum(id: String) -> bool:
	if not is_minor_curriculum_unlocked():
		return false
	if id.is_empty():
		minor_curriculum = ""
		_refresh_all()
		policy_changed.emit({"kind": "minor_curriculum", "minor_curriculum": ""})
		return true
	if id == primary_curriculum:
		return false
	for c: Dictionary in CURRICULA:
		if c.id == id:
			minor_curriculum = id
			_refresh_all()
			policy_changed.emit({"kind": "minor_curriculum", "minor_curriculum": minor_curriculum})
			return true
	return false


func set_birth_policy(policy: String) -> bool:
	if policy not in ["encourage", "hold", "restrict"]:
		return false
	birth_policy = policy
	_refresh_all()
	policy_changed.emit({"kind": "birth_policy", "birth_policy": birth_policy})
	return true


func set_bed_allocation(zone_id: String, pct: float) -> void:
	if not bed_mix.has(zone_id):
		return
	var clamped := clampf(pct, 0.0, 100.0)
	var old_val := float(bed_mix[zone_id])
	bed_mix[zone_id] = clamped
	var others: Array[String] = []
	var other_sum := 0.0
	for z: Dictionary in BED_ZONES:
		if z.id != zone_id:
			others.append(z.id)
			other_sum += float(bed_mix[z.id])
	var target_rest := maxf(0.0, 100.0 - clamped)
	if other_sum > 0.001:
		for oid: String in others:
			bed_mix[oid] = float(bed_mix[oid]) * (target_rest / other_sum)
	elif not others.is_empty():
		var share := target_rest / float(others.size())
		for oid: String in others:
			bed_mix[oid] = share
	if not is_equal_approx(old_val, clamped):
		policy_changed.emit({"kind": "garden_mix", "bed_mix": bed_mix.duplicate(true)})
	_refresh_beds()


func trigger_ritual(ritual_id: String) -> bool:
	return enact_ritual(ritual_id)


func enact_ritual(ritual_id: String) -> bool:
	for r: Dictionary in RITUALS:
		if r.id == ritual_id:
			last_ritual = r.label
			ritual_status.text = "Enacted %s (%s): town morale steadied." % [r.label, r.cost]
			ritual_status.theme_type_variation = "HUDOk"
			ritual_enacted.emit(ritual_id)
			policy_changed.emit({"kind": "ritual", "ritual": ritual_id})
			return true
	return false


func add_discovered_blueprint(bp: Dictionary) -> void:
	var bid := str(bp.get("id", ""))
	if bid.is_empty():
		return
	for existing: Dictionary in blueprints:
		if str(existing.get("id", "")) == bid:
			existing["discovered"] = true
			_refresh_blueprints()
			_refresh_modes()
			return
	var row := bp.duplicate(true)
	row["discovered"] = true
	if not row.has("fabricated"):
		row["fabricated"] = false
	blueprints.append(row)
	_refresh_blueprints()
	_refresh_modes()


func unlock_blueprint(bp_id: String) -> void:
	unlocked_blueprints[bp_id] = true
	for bp: Dictionary in blueprints:
		if str(bp.get("id", "")) == bp_id:
			bp["discovered"] = true
			bp["fabricated"] = true
	_refresh_all()


func fabricate_blueprint(bp_id: String) -> bool:
	for bp: Dictionary in blueprints:
		if str(bp.get("id", "")) == bp_id:
			if bool(bp.get("fabricated", false)):
				return true
			var prereq := str(bp.get("prerequisite_id", ""))
			if not prereq.is_empty() and not bool(unlocked_blueprints.get(prereq, false)):
				fabrication_status.text = "Build %s first before %s." % [prereq, bp.name]
				fabrication_status.theme_type_variation = "HUDWarn"
				return false
			var shifts := int(bp.get("fabrication_shifts", bp.get("bay_shifts", 1)))
			var mass_cost := int(bp.get("internal_mass_blocks", bp.get("mass_blocks", 1)))
			if int(bubble_resources.get("fabrication", 0)) < shifts or int(bubble_resources.get("mass", 0)) < mass_cost:
				fabrication_status.text = "Needs %d shifts and %d internal mass blocks." % [shifts, mass_cost]
				fabrication_status.theme_type_variation = "HUDWarn"
				return false
			bubble_resources["fabrication"] = int(bubble_resources.get("fabrication", 0)) - shifts
			bubble_resources["mass"] = int(bubble_resources.get("mass", 0)) - mass_cost
			bp["discovered"] = true
			bp["fabricated"] = true
			unlocked_blueprints[bp_id] = true
			fabrication_status.text = "Built %s (%d shifts, %d internal mass · 0.0 kg external)." % [bp.name, shifts, mass_cost]
			fabrication_status.theme_type_variation = "HUDOk"
			_refresh_all()
			blueprint_fabricated.emit(bp_id)
			policy_changed.emit({"kind": "fabricate_blueprint", "bp_id": bp_id})
			return true
	return false


func simulate_voice_murder(voice_id: String, reason := "Assassinated in factional feud") -> bool:
	return mark_voice_murdered(voice_id, reason)


func mark_voice_murdered(voice_id: String, reason := "Assassinated in factional feud") -> bool:
	for v: Dictionary in featured_voices:
		if str(v.get("id", "")) == voice_id:
			v["status"] = "murdered"
			v["alive"] = false
			v["death_reason"] = reason
			record_unauthorized_event({
				"tier": "tier3_sabotage_or_murder",
				"kind": "political_murder",
				"summary": "%s (%s): %s." % [v.name, GUILD_LABELS.get(str(v.get("guild", "")), str(v.get("guild", ""))), reason],
			})
			_refresh_all()
			voice_status_changed.emit(voice_id, false)
			return true
	return false


func record_unauthorized_event(ev: Dictionary) -> void:
	unauthorized_events.push_front(ev.duplicate(true))
	if unauthorized_events.size() > 8:
		unauthorized_events.resize(8)
	_refresh_cohorts()


func get_living_voices() -> Array:
	var out: Array = []
	for v: Dictionary in featured_voices:
		if str(v.get("status", "alive")) == "alive" and bool(v.get("alive", true)):
			out.append(v.duplicate(true))
	return out


func get_all_voices() -> Array:
	var out: Array = []
	for v: Dictionary in featured_voices:
		out.append(_normalize_voice(v))
	return out


func ready_blueprint_count() -> int:
	var n := 0
	for bp: Dictionary in blueprints:
		var bid := str(bp.get("id", ""))
		var fab := bool(bp.get("fabricated", false)) or bool(unlocked_blueprints.get(bid, false))
		var disc := bool(bp.get("discovered", false))
		if disc and not fab:
			n += 1
	return n


func _refresh_all() -> void:
	_refresh_header()
	_refresh_modes()
	_refresh_curriculum()
	_refresh_birth()
	_refresh_beds()
	_refresh_cohorts()
	_refresh_voices()
	_refresh_blueprints()


static func _format_thousands(n: int) -> String:
	var s := str(n)
	if s.length() <= 3:
		return s
	return s.left(s.length() - 3) + "," + s.right(3)


func _mood_word() -> Array:
	var total_all := 0
	var total_strained := 0
	var total_breaking := 0
	for g: Dictionary in guilds:
		var m: Array = g.get("mood", [0, 0, 0, 0])
		var c0 := int(m[0]) if m.size() > 0 else 0
		var c1 := int(m[1]) if m.size() > 1 else 0
		var c2 := int(m[2]) if m.size() > 2 else 0
		var c3 := int(m[3]) if m.size() > 3 else 0
		total_all += c0 + c1 + c2 + c3
		total_strained += c2
		total_breaking += c3
	var breaking_share := float(total_breaking) / maxf(1.0, float(total_all))
	var strained_share := float(total_strained + total_breaking) / maxf(1.0, float(total_all))
	if breaking_share >= 0.12:
		return ["Acute Unrest", "HUDWarn"]
	if breaking_share >= 0.05 or strained_share >= 0.18:
		return ["Strained", "HUDWarn"]
	if strained_share >= 0.08:
		return ["Watchful", "HUDCaption"]
	return ["Calm", "HUDOk"]


func _refresh_header() -> void:
	pop_label.text = "%s Citizens" % _format_thousands(population_total)
	pop_label.tooltip_text = "Generations: Founders %d%% · Ship-Born %d%% · Ship-Native %d%% (Cap %s)" % [
		int(generations.get("founders", 0)),
		int(generations.get("ship_born", 0)),
		int(generations.get("ship_native", 0)),
		_format_thousands(population_cap),
	]
	pop_label.mouse_filter = Control.MOUSE_FILTER_STOP
	var mw := _mood_word()
	mood_badge.text = "Town Mood: %s" % str(mw[0])
	mood_badge.theme_type_variation = str(mw[1])
	mood_badge.tooltip_text = "Interior civic cohesion across Gardeners, Engineers, Linguists, and Navigators."
	mood_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	if earth_in_beam:
		earth_link_label.text = "Earth Link: Receiving R&D"
		earth_link_label.theme_type_variation = "HUDAccent"
		earth_link_label.tooltip_text = "Inside Sol optical corridor · Earth R&D epoch yr %.0f (0.0 kg light-only transfer)." % earth_rd_epoch_yr
	else:
		earth_link_label.text = "Earth Link: Off Beam"
		earth_link_label.theme_type_variation = "HUDWarn"
		earth_link_label.tooltip_text = "Outside Sol optical beam · Re-enter corridor to resume Earth R&D packets."
	earth_link_label.mouse_filter = Control.MOUSE_FILTER_STOP
	for m: Dictionary in HEADER_METERS:
		var k: String = m.key
		var v := clampi(int(bubble_resources.get(k, 0)), 0, 100)
		var bar := resource_bars.get(k) as ProgressBar
		if bar != null:
			bar.value = float(v)
			bar.theme_type_variation = "HUDProgress" if v < 35 else ""
			bar.tooltip_text = "%s: %d%% internal reserve" % [str(m.label), v]
		var val_lbl := resource_bar_values.get(k) as Label
		if val_lbl != null:
			val_lbl.text = "%d%%" % v


func _refresh_modes() -> void:
	var ready_n := ready_blueprint_count()
	for m: Dictionary in MODES:
		var mid: String = m.id
		var pane := mode_containers.get(mid) as Control
		if pane != null:
			pane.visible = (mid == active_mode)
		var btn := mode_buttons.get(mid) as Button
		if btn != null:
			btn.theme_type_variation = "HUDSelected" if mid == active_mode else "HUDButton"
			if mid == "upgrades":
				btn.text = "3. Build Upgrades (%d ready)" % ready_n
			else:
				btn.text = m.label


func _refresh_curriculum() -> void:
	for c: Dictionary in CURRICULA:
		var b := curriculum_buttons.get(c.id) as Button
		var active: bool = (c.id == primary_curriculum)
		if b != null:
			b.theme_type_variation = "HUDSelected" if active else "HUDButton"
			b.text = "✓ Active" if active else "Select Focus"
		if active:
			curriculum_note.text = "Active Trade-off: %s  [?]" % str(c.get("risk_chip", c.risk))
			curriculum_note.tooltip_text = "%s — Trade-off:\n%s" % [str(c.label), str(c.risk)]
	var unlocked := is_minor_curriculum_unlocked()
	minor_curriculum_option.disabled = not unlocked
	if unlocked:
		minor_curriculum_status.text = "✓ 70% / 30% Split Active  [?]"
		minor_curriculum_status.tooltip_text = "Primary (70%) + Minor (30%) youth focus unlocked via Quantum-Lattice Compute Bank III."
		minor_curriculum_status.theme_type_variation = "HUDOk"
		for i in minor_curriculum_option.item_count:
			if str(minor_curriculum_option.get_item_metadata(i)) == minor_curriculum:
				minor_curriculum_option.select(i)
				break
	else:
		minor_curriculum_option.select(0)
		minor_curriculum_status.text = "🔒 Needs Compute Bank III (Step 3)  [?]"
		minor_curriculum_status.tooltip_text = "Build Quantum-Lattice Compute Bank III in Step 3 to unlock a 30% Minor school focus."
		minor_curriculum_status.theme_type_variation = "HUDDisabled"


func _refresh_birth() -> void:
	for bp: Dictionary in BIRTH_POLICIES:
		var b := birth_buttons.get(bp.id) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if bp.id == birth_policy else "HUDButton"
		if bp.id == birth_policy:
			birth_note.text = "%s  [?]" % str(bp.short)
			birth_note.tooltip_text = "%s: %s" % [str(bp.label), str(bp.note)]


func _refresh_beds() -> void:
	_updating_sliders = true
	for z: Dictionary in BED_ZONES:
		var pct := float(bed_mix.get(z.id, 25.0))
		var beds := pct * 0.01 * float(total_lit_beds)
		var l := bed_labels.get(z.id) as Label
		if l != null:
			l.text = "%s · %.0f%% (%.1f × 100 m²)" % [z.label, pct, beds]
		var sl := bed_sliders.get(z.id) as HSlider
		if sl != null:
			sl.value = pct
	_updating_sliders = false
	var staple := float(bed_mix.get("staple_pct", 0.0))
	var park := float(bed_mix.get("civic_park_pct", 0.0))
	var xeno := float(bed_mix.get("xeno_trial_pct", 0.0))
	bed_advisory.mouse_filter = Control.MOUSE_FILTER_STOP
	if staple >= 80.0:
		bed_advisory.text = "⚠ High staple (%.0f%%) · blight risk  [?]" % staple
		bed_advisory.tooltip_text = "High staple intensity (%.0f%%): elevated nitrogen & blight risk; civic parklands pinched." % staple
		bed_advisory.theme_type_variation = "HUDWarn"
	elif park < 10.0:
		bed_advisory.text = "⚠ Parklands < 10%% · Morale Strain  [?]"
		bed_advisory.tooltip_text = "Civic Parklands below 10%%: Commons gathering spaces strained."
		bed_advisory.theme_type_variation = "HUDWarn"
	elif xeno >= 20.0:
		bed_advisory.text = "◈ Xeno Trial Beds (%.0f%%) · Active  [?]" % xeno
		bed_advisory.tooltip_text = "Active Xenobiology Trial Beds (%.0f%%): testing alien pigments with bounded shock risk." % xeno
		bed_advisory.theme_type_variation = "HUDAccent"
	else:
		bed_advisory.text = "✓ Balanced Biodome · Steady Water  [?]"
		bed_advisory.tooltip_text = "Balanced Commons biodome: steady water cycle and gathering parklands."
		bed_advisory.theme_type_variation = "HUDOk"


func _refresh_cohorts() -> void:
	for c in guild_box.get_children():
		guild_box.remove_child(c)
		c.queue_free()
	var total_all := 0
	var total_content := 0
	var total_strained := 0
	var total_breaking := 0
	for g: Dictionary in guilds:
		var m: Array = g.get("mood", [0, 0, 0, 0])
		var c0 := int(m[0]) if m.size() > 0 else 0
		var c1 := int(m[1]) if m.size() > 1 else 0
		var c2 := int(m[2]) if m.size() > 2 else 0
		var c3 := int(m[3]) if m.size() > 3 else 0
		var g_sum := maxi(1, c0 + c1 + c2 + c3)
		total_all += c0 + c1 + c2 + c3
		total_content += c0
		total_strained += c2
		total_breaking += c3
		var kind := "HUDWarn" if c3 >= 12 or c2 >= 45 else ("HUDCaption" if c1 >= 70 else "HUDLabel")
		var g_row := HBoxContainer.new()
		g_row.add_theme_constant_override("separation", 6)
		var g_tip := "%s · Content %d | Uneasy %d | Strained %d | Breaking %d" % [g.label, c0, c1, c2, c3]
		var g_lbl := _make_label(str(g.label), kind, 11, false)
		g_lbl.custom_minimum_size = Vector2(120, 0)
		g_lbl.tooltip_text = g_tip
		g_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		g_row.add_child(g_lbl)
		var g_bar := ProgressBar.new()
		g_bar.min_value = 0.0
		g_bar.max_value = 100.0
		g_bar.value = float(c0) * 100.0 / float(g_sum)
		g_bar.show_percentage = false
		g_bar.custom_minimum_size = Vector2(60, 7)
		g_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g_bar.theme_type_variation = "HUDProgress" if c3 >= 12 or c2 >= 45 else ""
		g_bar.tooltip_text = g_tip
		g_row.add_child(g_bar)
		var g_pct := _make_label("%d%%" % int(round(g_bar.value)), kind, 10, false)
		g_pct.tooltip_text = g_tip
		g_row.add_child(g_pct)
		guild_box.add_child(g_row)

	var breaking_share := float(total_breaking) / maxf(1.0, float(total_all))
	var strained_share := float(total_strained + total_breaking) / maxf(1.0, float(total_all))
	var cohesion_pct := clampf((1.0 - strained_share * 2.5 - breaking_share * 4.0) * 100.0, 0.0, 100.0)
	cohesion_bar.value = cohesion_pct
	cohesion_bar.theme_type_variation = "HUDProgress" if cohesion_pct < 60.0 else ""
	if breaking_share >= 0.12:
		escalation_banner.text = "⚠ Fracture Risk · %.0f%%  [?]" % cohesion_pct
		escalation_banner.tooltip_text = "Security Alert: Acute factional fracture (%.0f%% breaking) — hold a Commons Festival now to prevent unauthorized acts." % (breaking_share * 100.0)
		escalation_banner.theme_type_variation = "HUDWarn"
	elif breaking_share >= 0.05 or strained_share >= 0.18:
		escalation_banner.text = "⚠ Broadcast Risk · %.0f%%  [?]" % cohesion_pct
		escalation_banner.tooltip_text = "Security Alert: Unauthorized broadcast risk rising (%.0f%% strained/breaking)." % (strained_share * 100.0)
		escalation_banner.theme_type_variation = "HUDWarn"
	elif strained_share >= 0.08:
		escalation_banner.text = "◈ Guild Strain · %.0f%%  [?]" % cohesion_pct
		escalation_banner.tooltip_text = "Civic Watch: Early guild strain detected — a Commons gathering will restore cohesion."
		escalation_banner.theme_type_variation = "HUDCaption"
	else:
		escalation_banner.text = "✓ Town Calm · %.0f%%  [?]" % cohesion_pct
		escalation_banner.tooltip_text = "Cohesive interior (%d content / %d citizens) speaks with clear consensus." % [total_content, total_all]
		escalation_banner.theme_type_variation = "HUDOk"
	cohesion_bar.tooltip_text = escalation_banner.tooltip_text

	if dissent_warnings.is_empty():
		dissent_warning_label.visible = false
		dissent_warning_label.text = ""
		dissent_warning_label.tooltip_text = ""
	else:
		dissent_warning_label.visible = true
		dissent_warning_label.text = "⚠ Cohort Strain Active (%d)  [?]" % dissent_warnings.size()
		dissent_warning_label.tooltip_text = " | ".join(dissent_warnings)
		dissent_warning_label.theme_type_variation = "HUDWarn"

	for c in unauthorized_log_box.get_children():
		unauthorized_log_box.remove_child(c)
		c.queue_free()
	if unauthorized_events.is_empty():
		var empty_lbl := _make_label("✓ Zero unauthorized acts on this leg", "HUDHint", 11, false)
		empty_lbl.tooltip_text = "No rogue broadcasts, sabotage, or factional acts recorded on this leg."
		unauthorized_log_box.add_child(empty_lbl)
	else:
		for ev: Dictionary in unauthorized_events:
			var full_sum := str(ev.get("summary", ev.get("kind", "Unauthorized act")))
			var short_ev := _make_label("⚠ %s  [?]" % str(ev.get("kind", "Unauthorized act")).replace("_", " ").capitalize(), "HUDWarn", 11, false)
			short_ev.tooltip_text = full_sum
			short_ev.mouse_filter = Control.MOUSE_FILTER_STOP
			unauthorized_log_box.add_child(short_ev)


func _refresh_voices() -> void:
	for c in voices_box.get_children():
		voices_box.remove_child(c)
		c.queue_free()
	for v: Dictionary in featured_voices:
		var nv := _normalize_voice(v)
		var g_label := str(GUILD_LABELS.get(str(nv.get("guild", "")), str(nv.get("guild", ""))))
		var tone_label := str(nv.get("tone", nv.get("trait", "")))
		if bool(nv.get("alive", true)):
			voices_box.add_child(_make_label(
				"%s · %s (%s)" % [nv.name, g_label, tone_label],
				"HUDAccent", 11))
		else:
			var reason := str(nv.get("death_reason", ""))
			if reason.is_empty():
				reason = "Assassinated in factional feud"
			voices_box.add_child(_make_label(
				"%s · %s · %s" % [nv.name, g_label, reason],
				"HUDWarn", 11))


func _update_locked_toggle_label() -> void:
	var locked_n := 0
	for bp: Dictionary in blueprints:
		var bid := str(bp.get("id", ""))
		var fab := bool(bp.get("fabricated", false)) or bool(unlocked_blueprints.get(bid, false))
		var disc := bool(bp.get("discovered", false)) or fab
		if not disc:
			locked_n += 1
	locked_blueprints_toggle.text = "Locked Schematics (%d) %s" % [locked_n, "▴" if locked_blueprints_expanded else "▾"]


func _refresh_blueprints() -> void:
	blueprint_buttons.clear()
	for c in ready_blueprints_box.get_children():
		ready_blueprints_box.remove_child(c)
		c.queue_free()
	for c in locked_blueprints_box.get_children():
		locked_blueprints_box.remove_child(c)
		c.queue_free()

	var ready_list: Array = []
	var built_list: Array = []
	var locked_list: Array = []
	for bp: Dictionary in blueprints:
		var bid := str(bp.get("id", ""))
		var fab := bool(bp.get("fabricated", false)) or bool(unlocked_blueprints.get(bid, false))
		var disc := bool(bp.get("discovered", false)) or fab
		if fab:
			built_list.append(bp)
		elif disc:
			ready_list.append(bp)
		else:
			locked_list.append(bp)

	for bp: Dictionary in ready_list:
		ready_blueprints_box.add_child(_make_blueprint_card(bp, false, true))
	for bp: Dictionary in built_list:
		ready_blueprints_box.add_child(_make_blueprint_card(bp, true, true))
	if ready_list.is_empty() and built_list.is_empty():
		ready_blueprints_box.add_child(_make_label("No discovered schematics ready yet. Study biospheres or receive Earth beam R&D.", "HUDHint", 12))

	for bp: Dictionary in locked_list:
		locked_blueprints_box.add_child(_make_blueprint_card(bp, false, false))
	_update_locked_toggle_label()
	_refresh_modes()


func _make_blueprint_card(bp: Dictionary, fab: bool, disc: bool) -> PanelContainer:
	var bid := str(bp.get("id", ""))
	var shifts := int(bp.get("fabrication_shifts", bp.get("bay_shifts", 0)))
	var mass_b := int(bp.get("internal_mass_blocks", bp.get("mass_blocks", 0)))
	var summary_txt := str(bp.get("summary", bp.get("effect", "")))
	var domain_label := str(DOMAIN_LABELS.get(str(bp.get("domain", "")), str(bp.get("domain", ""))))
	var origin_label := str(ORIGIN_LABELS.get(str(bp.get("origin", "")), str(bp.get("source", ""))))
	var short_tag := str(BLUEPRINT_TAGS.get(bid, domain_label if not domain_label.is_empty() else "Ship Upgrade"))
	var tip := "%s (%s)\n• Effect: %s\n• Cost: %d bay-shifts · %d internal mass blocks (0.0 kg external)\n• Source: %s" % [
		str(bp.name), domain_label, summary_txt, shifts, mass_b, origin_label
	]

	var card := PanelContainer.new()
	card.name = "UpgradeCard_" + bid
	card.theme_type_variation = "HUDCard"
	card.tooltip_text = tip

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 5)
	info.add_child(title_row)
	var name_lbl := _make_label(str(bp.name), "HUDOk" if fab else ("HUDLabel" if disc else "HUDDisabled"), 12, false)
	name_lbl.tooltip_text = tip
	title_row.add_child(name_lbl)
	title_row.add_child(_make_tip_badge(tip, "UpgradeTip_" + bid))

	var meta_row := HFlowContainer.new()
	meta_row.add_theme_constant_override("h_separation", 8)
	meta_row.add_theme_constant_override("v_separation", 1)
	info.add_child(meta_row)
	var tag_lbl := _make_label(short_tag, "HUDOk" if fab else ("HUDAccent" if disc else "HUDDisabled"), 11, false)
	tag_lbl.tooltip_text = tip
	meta_row.add_child(tag_lbl)
	var cost_lbl := _make_label("⚙ %d sh · ■ %d mass" % [shifts, mass_b], "HUDHint" if disc else "HUDDisabled", 11, false)
	cost_lbl.tooltip_text = tip
	meta_row.add_child(cost_lbl)
	if not disc:
		var src_lbl := _make_label("🔒 %s" % origin_label, "HUDDisabled", 10, false)
		src_lbl.tooltip_text = tip
		meta_row.add_child(src_lbl)

	var avail_shifts := float(bubble_resources.get("fabrication", 0))
	var avail_mass := float(bubble_resources.get("mass", 0))
	var shift_ratio := 1.0 if shifts <= 0 else clampf(avail_shifts / float(shifts), 0.0, 1.0)
	var mass_ratio := 1.0 if mass_b <= 0 else clampf(avail_mass / float(mass_b), 0.0, 1.0)
	var ready_pct := 100.0 if fab else (minf(shift_ratio, mass_ratio) * 100.0 if disc else 0.0)
	var rbar := ProgressBar.new()
	rbar.name = "UpgradeBar_" + bid
	rbar.min_value = 0.0
	rbar.max_value = 100.0
	rbar.value = ready_pct
	rbar.show_percentage = false
	rbar.custom_minimum_size = Vector2(0, 5)
	rbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rbar.theme_type_variation = "HUDProgress" if (disc and not fab and ready_pct < 100.0) else ""
	rbar.tooltip_text = tip
	info.add_child(rbar)

	var btn := Button.new()
	btn.name = "Fabricate_" + bid
	btn.text = "✓ Built" if fab else ("Build Upgrade" if disc else "Locked")
	btn.tooltip_text = tip
	btn.disabled = fab or not disc
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.theme_type_variation = "HUDSelected" if fab else "HUDButton"
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(func() -> void: fabricate_blueprint(bid))
	row.add_child(btn)
	blueprint_buttons[bid] = btn
	return card
