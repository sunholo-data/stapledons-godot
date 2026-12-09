class_name TownCouncilPanel
extends Control
## Wave 8 IO4: Commons Town Council, Education Curricula, Biodome Curation,
## Unauthorized Escalation Monitor & Blueprint Fabrication Bay.
##
## Styled strictly with StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
## Framed as top + left/right translucent HUDPanel wings leaving the center 3D
## painted Commons garden court, citizens, and open-rim starbow visible.

signal closed
signal policy_changed(change: Dictionary)
signal ritual_enacted(ritual_id: String)
signal blueprint_fabricated(bp_id: String)
signal voice_status_changed(voice_id: String, alive: bool)

const CURRICULA := [
	{
		"id": "earth_heritage",
		"label": "Earth Heritage",
		"internal": "Stabilizes Founder-Ship-Native trust; +50% adoption of Earth-beam R&D packets.",
		"external": "Outbound beams to Sol carry political legitimacy for coordinated Earth survival.",
		"risk": "Long Earth-clock jumps or off-ray silence strike morale twice as hard.",
	},
	{
		"id": "closed_loop_ecology",
		"label": "Closed-Loop Ecology",
		"internal": "+25% Commons garden & water resilience; halves biodome blight loss.",
		"external": "Signals stewardship that earns high trust with long-lived consensus worlds.",
		"risk": "Grows cautious Preserver majorities opposing high-gamma sprints or sky-reveals.",
	},
	{
		"id": "xenolinguistics_philosophy",
		"label": "Xenolinguistics & Philosophy",
		"internal": "2.0x Lincos primer and remnant archive decoding speed; higher confidence cap.",
		"external": "Unlocks multi-axiom Contact framing across unfamiliar alien value axes.",
		"risk": "Youth cohorts grow porous to contagious alien fatalism or collectivism.",
	},
	{
		"id": "relativistic_spire_science",
		"label": "Relativistic & Spire Science",
		"internal": "+1 effective compute & signal throughput; steadier crew under high-gamma cruise.",
		"external": "Unlocks precise astrometric and gravitational exchanges with advanced worlds.",
		"risk": "Empowers Wanderer factions reluctant to return toward Sol.",
	},
]

const BIRTH_POLICIES := [
	{
		"id": "encourage",
		"label": "Encourage",
		"note": "Grows the town toward 1,500 (more bay-shifts & linguists) while tightening water, garden, and drive mass margins.",
	},
	{
		"id": "hold",
		"label": "Hold",
		"note": "Steady replacement pace with modest growth; preserves balanced reserves across multi-decade crossings.",
	},
	{
		"id": "restrict",
		"label": "Restrict",
		"note": "Conserves water, garden, and mass headroom; accumulates grievance among younger cohorts if held too long.",
	},
]

const BED_ZONES := [
	{"id": "staple_pct", "label": "Staple Crops"},
	{"id": "water_membrane_pct", "label": "Membrane Water Loop"},
	{"id": "xeno_trial_pct", "label": "Xenobiology Trial Beds"},
	{"id": "civic_park_pct", "label": "Civic Parklands"},
]

const RITUALS := [
	{"id": "founding_day", "label": "Founding Day", "cost": "1 shift · 4 garden"},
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
	"telescope": "Bow Telescope & Finder",
	"biodome": "Commons Biodome",
	"drive_ism": "Drive & ISM Engineering",
	"archive_spire": "Archive & Spire",
}

const ORIGIN_LABELS := {
	"earth_beam": "Sol Optical Beam R&D",
	"town_rnd": "Commons Workshop R&D",
	"biosphere": "Orbital Biosphere Study",
	"alien_exchange": "Contact Exchange",
	"remnant_salvage": "Remnant Beacon Excavation",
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

## All 12 canonical blueprints matching sim/blueprints.ail (strict 0.0 kg external mass).
const DEFAULT_BLUEPRINTS := [
	{
		"id": "bp_phased_array_1km2",
		"name": "Virtual Phased-Array Feed (1 km2)",
		"domain": "telescope",
		"origin": "earth_beam",
		"fabrication_shifts": 14,
		"internal_mass_blocks": 6,
		"prerequisite_id": "",
		"summary": "Synthesises a 1 km2 aperture feed across the bow hull receivers, opening deep far-field Telescope dwells.",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_mir_nuller_10um",
		"name": "10 um Mid-IR Nulling Interferometer",
		"domain": "telescope",
		"origin": "alien_exchange",
		"fabrication_shifts": 18,
		"internal_mass_blocks": 8,
		"prerequisite_id": "",
		"summary": "Cuts the 10 um mid-infrared SED floor from 5% to 0.5%, separating faint waste heat from zodiacal dust.",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_lincos_correlator",
		"name": "Lincos Pulse Auto-Correlator",
		"domain": "telescope",
		"origin": "earth_beam",
		"fabrication_shifts": 10,
		"internal_mass_blocks": 3,
		"prerequisite_id": "",
		"summary": "Accelerates mathematical primer correlation and symbol alignment by 40% (1.40x) during Contact decoding.",
		"discovered": true,
		"fabricated": false,
	},
	{
		"id": "bp_red_edge_pigments",
		"name": "Second-Genesis Red-Edge Pigments",
		"domain": "biodome",
		"origin": "biosphere",
		"fabrication_shifts": 8,
		"internal_mass_blocks": 2,
		"prerequisite_id": "",
		"summary": "Adapts broad-spectrum photosynthetic pathways from orbital spectroscopy, raising Commons garden yield by 30% per power unit.",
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
		"summary": "Upgrades Commons filtration loops with bio-templated nanopores, boosting closed-loop water recovery by 25%.",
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
		"summary": "Balances Commons root microbiota across staple and trial beds, halving crop blight risk.",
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
		"summary": "Ionises and steers interstellar dust ahead of the bow, cutting high-gamma ISM shielding overhead by 35% within strict relativistic energy bounds.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_closed_cycle_radiators",
		"name": "Closed-Cycle Droplet Radiators",
		"domain": "drive_ism",
		"origin": "earth_beam",
		"fabrication_shifts": 12,
		"internal_mass_blocks": 7,
		"prerequisite_id": "",
		"summary": "Expands internal thermal rejection manifolds, adding 25% heat headroom without altering total hull mass.",
		"discovered": false,
		"fabricated": false,
	},
	{
		"id": "bp_fabrication_recycler",
		"name": "Zero-Slag Fabrication Recycler",
		"domain": "drive_ism",
		"origin": "earth_beam",
		"fabrication_shifts": 10,
		"internal_mass_blocks": 4,
		"prerequisite_id": "",
		"summary": "Reclaims sinter dust and tooling swarf inside the ship bays, cutting internal fabrication waste and shift demand by 25%.",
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
		"summary": "Brings a third Archive compute slot online and enables a 70/30 Primary + Minor curriculum split in the Commons school.",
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
		"summary": "Completes the quad-lattice Archive core, unlocking a fourth concurrent compute slot for deep-sky and Lincos work.",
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
		"summary": "Damps standing acoustic and field harmonics around the Spire column, strengthening resonance damping during high-stress legs.",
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

# Panel containers (framed around open center 3D Commons viewport).
var header_panel := PanelContainer.new()
var left_panel := PanelContainer.new()
var right_panel := PanelContainer.new()
var close_button := Button.new()

# Header labels.
var pop_label := Label.new()
var gen_label := Label.new()
var earth_link_label := Label.new()
var resources_label := Label.new()

# Governance controls.
var curriculum_buttons := {} # id -> Button
var curriculum_note := Label.new()
var minor_curriculum_option := OptionButton.new()
var minor_curriculum_status := Label.new()
var birth_buttons := {} # id -> Button
var birth_note := Label.new()
var bed_sliders := {} # zone_id -> HSlider
var bed_labels := {} # zone_id -> Label
var bed_advisory := Label.new()
var ritual_buttons := {} # id -> Button
var ritual_status := Label.new()

# Cohort, Voices, Escalation & Blueprint controls.
var guild_box := VBoxContainer.new()
var voices_box := VBoxContainer.new()
var escalation_banner := Label.new()
var dissent_warning_label := Label.new()
var unauthorized_log_box := VBoxContainer.new()
var blueprint_box := VBoxContainer.new()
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
	# 1. Top compact header strip (leaves center 3D Commons unobstructed).
	header_panel.name = "TownHeaderPanel"
	header_panel.theme_type_variation = "HUDPanel"
	header_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	header_panel.anchor_left = 0.015
	header_panel.anchor_right = 0.985
	header_panel.anchor_top = 0.015
	header_panel.anchor_bottom = 0.125
	header_panel.offset_left = 0.0
	header_panel.offset_right = 0.0
	header_panel.offset_top = 0.0
	header_panel.offset_bottom = 0.0
	add_child(header_panel)

	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	header_panel.add_child(hbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	hbox.add_child(top_row)

	var title := _make_label("COMMONS TOWN COUNCIL · +57 m BIODOME", "HUDTitle", 17, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title)

	pop_label.theme_type_variation = "HUDValue"
	pop_label.add_theme_font_size_override("font_size", 13)
	top_row.add_child(pop_label)

	gen_label.theme_type_variation = "HUDHint"
	gen_label.add_theme_font_size_override("font_size", 12)
	top_row.add_child(gen_label)

	close_button.name = "CloseTownCouncil"
	close_button.text = "Close [Esc]"
	close_button.theme_type_variation = "HUDButton"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close_panel)
	top_row.add_child(close_button)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 14)
	hbox.add_child(sub_row)

	earth_link_label.theme_type_variation = "HUDOk"
	earth_link_label.add_theme_font_size_override("font_size", 12)
	sub_row.add_child(earth_link_label)

	resources_label.theme_type_variation = "HUDCaption"
	resources_label.add_theme_font_size_override("font_size", 12)
	resources_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_child(resources_label)

	# 2. Left docked column: Education Curricula, Birth Policy, Biodome Beds & Rituals.
	left_panel.name = "TownGovernanceWing"
	left_panel.theme_type_variation = "HUDPanel"
	left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	left_panel.anchor_left = 0.015
	left_panel.anchor_right = 0.345
	left_panel.anchor_top = 0.14
	left_panel.anchor_bottom = 0.90
	left_panel.offset_left = 0.0
	left_panel.offset_right = 0.0
	left_panel.offset_top = 0.0
	left_panel.offset_bottom = 0.0
	add_child(left_panel)

	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(left_scroll)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(left_col)

	# Education Curriculum section (OQ1).
	var edu_card := PanelContainer.new()
	edu_card.theme_type_variation = "HUDCard"
	left_col.add_child(edu_card)
	var edu_box := VBoxContainer.new()
	edu_box.add_theme_constant_override("separation", 5)
	edu_card.add_child(edu_box)
	edu_box.add_child(_make_label("EDUCATION CURRICULUM", "HUDCardTitle", 13, false))
	var cur_grid := GridContainer.new()
	cur_grid.columns = 2
	cur_grid.add_theme_constant_override("h_separation", 6)
	cur_grid.add_theme_constant_override("v_separation", 6)
	edu_box.add_child(cur_grid)
	for c: Dictionary in CURRICULA:
		var cid: String = c.id
		var b := Button.new()
		b.name = "Curriculum_" + cid
		b.text = c.label
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: set_curriculum(cid))
		cur_grid.add_child(b)
		curriculum_buttons[cid] = b
	curriculum_note = _make_label("", "HUDHint", 11)
	edu_box.add_child(curriculum_note)

	var minor_row := HBoxContainer.new()
	minor_row.add_theme_constant_override("separation", 6)
	edu_box.add_child(minor_row)
	minor_row.add_child(_make_label("Minor (30%):", "HUDCaption", 12, false))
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
	minor_curriculum_status = _make_label("", "HUDDisabled", 11)
	edu_box.add_child(minor_curriculum_status)

	# Birth Policy section (D-71).
	var birth_card := PanelContainer.new()
	birth_card.theme_type_variation = "HUDCard"
	left_col.add_child(birth_card)
	var birth_box := VBoxContainer.new()
	birth_box.add_theme_constant_override("separation", 5)
	birth_card.add_child(birth_box)
	birth_box.add_child(_make_label("BIRTH POLICY & DEMOGRAPHICS", "HUDCardTitle", 13, false))
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 6)
	birth_box.add_child(b_row)
	for bp: Dictionary in BIRTH_POLICIES:
		var bid: String = bp.id
		var b := Button.new()
		b.name = "Birth_" + bid
		b.text = bp.label
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: set_birth_policy(bid))
		b_row.add_child(b)
		birth_buttons[bid] = b
	birth_note = _make_label("", "HUDHint", 11)
	birth_box.add_child(birth_note)

	# Commons 100 m^2 Biodome Beds section.
	var bed_card := PanelContainer.new()
	bed_card.theme_type_variation = "HUDCard"
	left_col.add_child(bed_card)
	var bed_box := VBoxContainer.new()
	bed_box.add_theme_constant_override("separation", 5)
	bed_card.add_child(bed_box)
	bed_box.add_child(_make_label("COMMONS BIODOME · 100 m^2 LIT BEDS", "HUDCardTitle", 13, false))
	for z: Dictionary in BED_ZONES:
		var zid: String = z.id
		var zlabel := _make_label(z.label, "HUDLabel", 12, false)
		bed_box.add_child(zlabel)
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
		bed_box.add_child(sl)
		bed_sliders[zid] = sl
	bed_advisory = _make_label("", "HUDHint", 11)
	bed_box.add_child(bed_advisory)

	# Civic Rituals section.
	var rit_card := PanelContainer.new()
	rit_card.theme_type_variation = "HUDCard"
	left_col.add_child(rit_card)
	var rit_box := VBoxContainer.new()
	rit_box.add_theme_constant_override("separation", 5)
	rit_card.add_child(rit_box)
	rit_box.add_child(_make_label("CIVIC RITUALS · MEANING WATCH", "HUDCardTitle", 13, false))
	var r_row := HBoxContainer.new()
	r_row.add_theme_constant_override("separation", 6)
	rit_box.add_child(r_row)
	for r: Dictionary in RITUALS:
		var rid: String = r.id
		var b := Button.new()
		b.name = "Ritual_" + rid
		b.text = r.label
		b.tooltip_text = r.cost
		b.theme_type_variation = "HUDButton"
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: enact_ritual(rid))
		r_row.add_child(b)
		ritual_buttons[rid] = b
	ritual_status = _make_label("Periodic observances steady cohort morale across multi-century crossings.", "HUDHint", 11)
	rit_box.add_child(ritual_status)

	# 3. Right docked column: Cohort Mood/Trust Split, Unauthorized Escalation & Blueprint Bay.
	right_panel.name = "TownSocietyWing"
	right_panel.theme_type_variation = "HUDPanel"
	right_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	right_panel.anchor_left = 0.655
	right_panel.anchor_right = 0.985
	right_panel.anchor_top = 0.14
	right_panel.anchor_bottom = 0.90
	right_panel.offset_left = 0.0
	right_panel.offset_right = 0.0
	right_panel.offset_top = 0.0
	right_panel.offset_bottom = 0.0
	add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(right_scroll)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 8)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(right_col)

	# Cohort Mood/Trust & Escalation card (OQ5).
	var coh_card := PanelContainer.new()
	coh_card.theme_type_variation = "HUDCard"
	right_col.add_child(coh_card)
	var coh_box := VBoxContainer.new()
	coh_box.add_theme_constant_override("separation", 5)
	coh_card.add_child(coh_box)
	coh_box.add_child(_make_label("COHORT MOOD & UNAUTHORIZED WATCH", "HUDCardTitle", 13, false))
	escalation_banner = _make_label("", "HUDOk", 12)
	coh_box.add_child(escalation_banner)
	guild_box.add_theme_constant_override("separation", 3)
	coh_box.add_child(guild_box)
	dissent_warning_label = _make_label("", "HUDWarn", 11)
	coh_box.add_child(dissent_warning_label)

	# Featured Voices card.
	var voice_card := PanelContainer.new()
	voice_card.theme_type_variation = "HUDCard"
	right_col.add_child(voice_card)
	var v_outer := VBoxContainer.new()
	v_outer.add_theme_constant_override("separation", 4)
	voice_card.add_child(v_outer)
	v_outer.add_child(_make_label("FEATURED CIVIC VOICES", "HUDCardTitle", 13, false))
	voices_box.add_theme_constant_override("separation", 3)
	v_outer.add_child(voices_box)

	# Unauthorized Escalation log card.
	var log_card := PanelContainer.new()
	log_card.theme_type_variation = "HUDCard"
	right_col.add_child(log_card)
	var log_outer := VBoxContainer.new()
	log_outer.add_theme_constant_override("separation", 4)
	log_card.add_child(log_outer)
	log_outer.add_child(_make_label("RECENT UNAUTHORIZED ACTS", "HUDCardTitle", 13, false))
	unauthorized_log_box.add_theme_constant_override("separation", 3)
	log_outer.add_child(unauthorized_log_box)

	# Blueprint Fabrication Bay card.
	var bp_card := PanelContainer.new()
	bp_card.theme_type_variation = "HUDCard"
	right_col.add_child(bp_card)
	var bp_outer := VBoxContainer.new()
	bp_outer.add_theme_constant_override("separation", 5)
	bp_card.add_child(bp_outer)
	bp_outer.add_child(_make_label("BLUEPRINT FABRICATION BAY · INTERNAL MASS", "HUDCardTitle", 13, false))
	blueprint_box.add_theme_constant_override("separation", 5)
	bp_outer.add_child(blueprint_box)
	fabrication_status = _make_label("Blueprints reallocate internal bay-shifts and internal mass blocks only; zero external mass crosses the wall.", "HUDHint", 11)
	bp_outer.add_child(fabrication_status)


func open_panel() -> void:
	visible = true
	_refresh_all()


func close_panel() -> void:
	visible = false
	closed.emit()


## Fraction of viewport left unobstructed by docked panels (verifies 3D Commons visibility).
func viewport_open_fraction() -> float:
	var covered := 0.0
	for p: Control in [header_panel, left_panel, right_panel]:
		var w := clampf(p.anchor_right - p.anchor_left, 0.0, 1.0)
		var h := clampf(p.anchor_bottom - p.anchor_top, 0.0, 1.0)
		covered += w * h
	return clampf(1.0 - covered, 0.0, 1.0)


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
	# Rebalance remaining zones proportionally so total stays 100%.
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


func enact_ritual(ritual_id: String) -> bool:
	for r: Dictionary in RITUALS:
		if r.id == ritual_id:
			last_ritual = r.label
			ritual_status.text = "Enacted %s (%s): town morale steadied against deep-time strain." % [r.label, r.cost]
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
			return
	var row := bp.duplicate(true)
	row["discovered"] = true
	if not row.has("fabricated"):
		row["fabricated"] = false
	blueprints.append(row)
	_refresh_blueprints()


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
				fabrication_status.text = "Requires %s before fabricating %s." % [prereq, bp.name]
				fabrication_status.theme_type_variation = "HUDWarn"
				return false
			var shifts := int(bp.get("fabrication_shifts", bp.get("bay_shifts", 1)))
			var mass_cost := int(bp.get("internal_mass_blocks", bp.get("mass_blocks", 1)))
			if int(bubble_resources.get("fabrication", 0)) < shifts or int(bubble_resources.get("mass", 0)) < mass_cost:
				fabrication_status.text = "Insufficient internal bay-shifts (%d needed) or mass blocks (%d needed)." % [shifts, mass_cost]
				fabrication_status.theme_type_variation = "HUDWarn"
				return false
			bubble_resources["fabrication"] = int(bubble_resources.get("fabrication", 0)) - shifts
			bubble_resources["mass"] = int(bubble_resources.get("mass", 0)) - mass_cost
			bp["discovered"] = true
			bp["fabricated"] = true
			unlocked_blueprints[bp_id] = true
			fabrication_status.text = "Fabricated %s using %d internal bay-shifts and %d internal mass blocks (0.0 kg external)." % [bp.name, shifts, mass_cost]
			fabrication_status.theme_type_variation = "HUDOk"
			_refresh_all()
			blueprint_fabricated.emit(bp_id)
			policy_changed.emit({"kind": "fabricate_blueprint", "bp_id": bp_id})
			return true
	return false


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


func _refresh_all() -> void:
	_refresh_header()
	_refresh_curriculum()
	_refresh_birth()
	_refresh_beds()
	_refresh_cohorts()
	_refresh_voices()
	_refresh_blueprints()


func _refresh_header() -> void:
	pop_label.text = "Pop: %d / %d" % [population_total, population_cap]
	gen_label.text = "Founders %d%% · Ship-Born %d%% · Ship-Native %d%%" % [
		int(generations.get("founders", 0)),
		int(generations.get("ship_born", 0)),
		int(generations.get("ship_native", 0)),
	]
	if earth_in_beam:
		earth_link_label.text = "In Earth beam · receiving centuries-ahead R&D (packet every %.0f Earth yr)" % earth_rd_epoch_yr
		earth_link_label.theme_type_variation = "HUDOk"
	else:
		earth_link_label.text = "Off Earth ray · R&D paused until beam corridor re-entered"
		earth_link_label.theme_type_variation = "HUDWarn"
	# Show all 8 closed-loop Bubble resources with tightest highlighted first.
	var pairs: Array = []
	for k: String in RESOURCE_KEYS:
		pairs.append({"k": k, "v": int(bubble_resources.get(k, 0))})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.v) < int(b.v))
	var tightest := "%s %d" % [RESOURCE_LABELS[pairs[0].k], int(pairs[0].v)]
	var parts: Array[String] = []
	for k: String in RESOURCE_KEYS:
		parts.append("%s %d" % [RESOURCE_LABELS[k], int(bubble_resources.get(k, 0))])
	resources_label.text = "Tightest: %s  |  %s" % [tightest, " · ".join(parts)]


func _refresh_curriculum() -> void:
	for c: Dictionary in CURRICULA:
		var b := curriculum_buttons.get(c.id) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if c.id == primary_curriculum else "HUDButton"
		if c.id == primary_curriculum:
			curriculum_note.text = "%s\nExternal: %s\nTrade-off: %s" % [c.internal, c.external, c.risk]
	var unlocked := is_minor_curriculum_unlocked()
	minor_curriculum_option.disabled = not unlocked
	if unlocked:
		minor_curriculum_status.text = "Primary (70%) + Minor (30%) active via 3rd Quantum-Lattice Compute Slot."
		minor_curriculum_status.theme_type_variation = "HUDOk"
		for i in minor_curriculum_option.item_count:
			if str(minor_curriculum_option.get_item_metadata(i)) == minor_curriculum:
				minor_curriculum_option.select(i)
				break
	else:
		minor_curriculum_option.select(0)
		minor_curriculum_status.text = "Minor Curriculum locked · Awaiting fabricated blueprint (3rd Quantum-Lattice Compute Slot)."
		minor_curriculum_status.theme_type_variation = "HUDDisabled"


func _refresh_birth() -> void:
	for bp: Dictionary in BIRTH_POLICIES:
		var b := birth_buttons.get(bp.id) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if bp.id == birth_policy else "HUDButton"
		if bp.id == birth_policy:
			birth_note.text = bp.note


func _refresh_beds() -> void:
	_updating_sliders = true
	for z: Dictionary in BED_ZONES:
		var pct := float(bed_mix.get(z.id, 25.0))
		var beds := pct * 0.01 * float(total_lit_beds)
		var l := bed_labels.get(z.id) as Label
		if l != null:
			l.text = "%s · %.0f%% (%.1f × 100 m^2 beds)" % [z.label, pct, beds]
		var sl := bed_sliders.get(z.id) as HSlider
		if sl != null:
			sl.value = pct
	_updating_sliders = false
	var staple := float(bed_mix.get("staple_pct", 0.0))
	var park := float(bed_mix.get("civic_park_pct", 0.0))
	var xeno := float(bed_mix.get("xeno_trial_pct", 0.0))
	if staple >= 80.0:
		bed_advisory.text = "High staple intensity (%.0f%%): elevated nitrogen & blight risk; parklands pinched." % staple
		bed_advisory.theme_type_variation = "HUDWarn"
	elif park < 10.0:
		bed_advisory.text = "Civic Parklands below 10%%: Commons gathering spaces strained."
		bed_advisory.theme_type_variation = "HUDWarn"
	elif xeno >= 20.0:
		bed_advisory.text = "Active Xenobiology Trial Beds (%.0f%%): testing alien pigments with bounded crop shock risk." % xeno
		bed_advisory.theme_type_variation = "HUDAccent"
	else:
		bed_advisory.text = "Balanced Commons biodome: steady water cycle and gathering parklands."
		bed_advisory.theme_type_variation = "HUDOk"


func _refresh_cohorts() -> void:
	for c in guild_box.get_children():
		guild_box.remove_child(c)
		c.queue_free()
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
		var kind := "HUDWarn" if c3 >= 12 or c2 >= 45 else ("HUDCaption" if c1 >= 70 else "HUDLabel")
		guild_box.add_child(_make_label(
			"%s  [Content %d | Uneasy %d | Strained %d | Breaking %d]" % [g.label, c0, c1, c2, c3],
			kind, 11))
	var breaking_share := float(total_breaking) / maxf(1.0, float(total_all))
	var strained_share := float(total_strained + total_breaking) / maxf(1.0, float(total_all))
	if breaking_share >= 0.12:
		escalation_banner.text = "TIER 3-4 RISK · Acute factional fracture (sabotage, murder, or mutiny risk)"
		escalation_banner.theme_type_variation = "HUDWarn"
	elif breaking_share >= 0.05 or strained_share >= 0.18:
		escalation_banner.text = "TIER 2 RISK · Rogue antenna hijack & unauthorized broadcasts likely"
		escalation_banner.theme_type_variation = "HUDWarn"
	elif strained_share >= 0.08:
		escalation_banner.text = "TIER 1 WATCH · Civic defiance / guild stand-down warnings active"
		escalation_banner.theme_type_variation = "HUDCaption"
	else:
		escalation_banner.text = "PEACE DIVIDEND ACTIVE · Cohesive interior town speaks with un-hedged moral clarity"
		escalation_banner.theme_type_variation = "HUDOk"

	if dissent_warnings.is_empty():
		dissent_warning_label.text = "D-21 Dissent Watch: no active factional confrontation holds."
		dissent_warning_label.theme_type_variation = "HUDHint"
	else:
		dissent_warning_label.text = "D-21 Dissent Warning: " + " | ".join(dissent_warnings)
		dissent_warning_label.theme_type_variation = "HUDWarn"

	for c in unauthorized_log_box.get_children():
		unauthorized_log_box.remove_child(c)
		c.queue_free()
	if unauthorized_events.is_empty():
		unauthorized_log_box.add_child(_make_label("No unauthorized acts recorded on this leg.", "HUDHint", 11))
	else:
		for ev: Dictionary in unauthorized_events:
			var tier_label := str(ev.get("tier", "1"))
			unauthorized_log_box.add_child(_make_label(
				"[%s] %s" % [tier_label, str(ev.get("summary", ev.get("kind", "Unauthorized act")))],
				"HUDWarn", 11))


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
				"%s · %s · %s" % [nv.name, g_label, tone_label],
				"HUDAccent", 11))
		else:
			var reason := str(nv.get("death_reason", ""))
			if reason.is_empty():
				reason = "Assassinated in factional feud"
			voices_box.add_child(_make_label(
				"%s · %s · %s" % [nv.name, g_label, reason],
				"HUDWarn", 11))


func _refresh_blueprints() -> void:
	blueprint_buttons.clear()
	for c in blueprint_box.get_children():
		blueprint_box.remove_child(c)
		c.queue_free()
	for bp: Dictionary in blueprints:
		var bid := str(bp.get("id", ""))
		var fab := bool(bp.get("fabricated", false)) or bool(unlocked_blueprints.get(bid, false))
		var disc := bool(bp.get("discovered", true)) or fab
		var domain_label := str(DOMAIN_LABELS.get(str(bp.get("domain", "")), str(bp.get("domain", ""))))
		var origin_label := str(ORIGIN_LABELS.get(str(bp.get("origin", "")), str(bp.get("source", ""))))
		var shifts := int(bp.get("fabrication_shifts", bp.get("bay_shifts", 0)))
		var mass_b := int(bp.get("internal_mass_blocks", bp.get("mass_blocks", 0)))
		var summary_txt := str(bp.get("summary", bp.get("effect", "")))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		blueprint_box.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_make_label("%s (%s)" % [bp.name, domain_label], "HUDOk" if fab else ("HUDLabel" if disc else "HUDDisabled"), 12))
		info.add_child(_make_label(
			"%s · %d bay-shifts, %d internal mass · %s" % [origin_label, shifts, mass_b, summary_txt],
			"HUDHint", 11))
		var btn := Button.new()
		btn.name = "Fabricate_" + bid
		btn.text = "Fabricated" if fab else ("Fabricate" if disc else "Undiscovered")
		btn.disabled = fab or not disc
		btn.focus_mode = Control.FOCUS_NONE
		btn.theme_type_variation = "HUDSelected" if fab else "HUDButton"
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func() -> void: fabricate_blueprint(bid))
		row.add_child(btn)
		blueprint_buttons[bid] = btn
