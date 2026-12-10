class_name SpirePrologueOverlay
extends Control
## Wave 9 Slice 3 (W9-3): Canonical Ergosphere Emergence Intro, Diegetic Spire-Guided
## Onboarding, and Persistent Top-Center Voyage Directive Compass.
##
## Strictly StapledonTheme compliant (zero StyleBoxFlat.new(), zero add_theme_color_override,
## zero add_theme_stylebox_override) and 100% in-world wording (D-67 / D-68).
## Two non-blocking visual layers keep the 3D Bridge / Commons and StrategyDock clickable:
##   1. Top-Center Persistent Directive Compass Bar (HUDPanel, collapsible to a 1-line pill).
##   2. Diegetic Spire & Archive Emergence Card (HUDCard, docked upper-left during Stages 1-5,
##      auto-tucked while a full console is open so nothing blocks bridge controls).

signal stage_changed(stage_id: String, stage_number: int)
signal station_action_requested(station_id: String)
signal acknowledge_triggered
signal intro_skipped

const STAGE_1 := "stage1_ergosphere_emergence"
const STAGE_2 := "stage2_earth_hail_comms"
const STAGE_3 := "stage3_meet_crew_and_town"
const STAGE_4 := "stage4_bow_sky_survey"
const STAGE_5 := "stage5_first_course_commit"
const STAGE_6 := "stage6_campaign_compass"

const STAGE_ORDER := [STAGE_1, STAGE_2, STAGE_3, STAGE_4, STAGE_5, STAGE_6]

const FORBIDDEN_RE_PATTERN := "(?i)\\b(tutorial|game|games|gameplay|player|simulation|simulated|simulator|simulate|placeholder|multiverse|previous\\s+run|past\\s+run|re-?run|new\\s+game|begin\\s+again|start\\s+over|anthropic|selection|selected|chosen|luck|lucky|loop|loops|looping|reset|resetting|pocket\\s+universe|iteration|iterations|happened\\s+before|deja\\s+vu|shader|renderer|sandbox|hypothetical)\\b"

const TOP_GAP := 6.0
const CARD_LEFT := 18.0
const CARD_WIDTH := 456.0
const COMPASS_MAX_W := 860.0

var consoles: Node = null
var enabled := false
var stage := STAGE_1
var skipped := false
var in_transit := false
var just_arrived := false
var has_unfabricated_blueprint := false
var crew_or_town_visited := false
var survey_run := false
var crossings_completed := 0

var compass_collapsed := false
var card_minimized := false
var _phase := 0.0
var _last_view_size := Vector2.ZERO
var _last_strip_bottom := 0.0
var _canonical_override: Dictionary = {}

# Layer 1: Top-Center Persistent Directive Compass Bar.
var compass_panel := PanelContainer.new()
var compass_row := HBoxContainer.new()
var spire_badge := Label.new()
var directive_label := Label.new()
var compass_action_button := Button.new()
var briefing_toggle_button := Button.new()
var compass_skip_button := Button.new()
var collapse_button := Button.new()

# Layer 2: Diegetic Spire & Archive Emergence Card (Stages 1-5).
var card_panel := PanelContainer.new()
var presence_view: ArchivePresenceView = null
var card_eyebrow := Label.new()
var card_title := Label.new()
var card_speaker := Label.new()
var quote_panel := PanelContainer.new()
var quote_speaker := Label.new()
var quote_body := Label.new()
var card_body := Label.new()
var card_situation := Label.new()
var ack_button := Button.new()
var primary_action_button := Button.new()
var secondary_action_button := Button.new()
var card_skip_button := Button.new()
var card_minimize_button := Button.new()
var compass_window: MovableHudWindow = null
var card_window: MovableHudWindow = null


func _init(host: Node = null) -> void:
	consoles = host
	name = "SpirePrologueOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = StapledonTheme.theme()
	visible = false
	_build_compass()
	_build_card()
	_refresh_view()


func _label(text: String, size_px: int, kind := "HUDLabel", wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.theme_type_variation = kind
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_compass() -> void:
	compass_panel.name = "DirectiveCompassPanel"
	compass_panel.theme_type_variation = "HUDPanel"
	compass_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(compass_panel)

	compass_row.name = "DirectiveCompassRow"
	compass_row.add_theme_constant_override("separation", 8)
	compass_row.alignment = BoxContainer.ALIGNMENT_CENTER
	compass_panel.add_child(compass_row)

	spire_badge = _label("Spire · Echo", 11, "HUDCardTitle")
	spire_badge.name = "CompassSpireBadge"
	compass_row.add_child(spire_badge)

	directive_label = _label("", 12, "HUDLabel")
	directive_label.name = "CompassDirectiveLabel"
	directive_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	directive_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	compass_row.add_child(directive_label)

	compass_action_button.name = "CompassActionButton"
	compass_action_button.theme_type_variation = "HUDSelected"
	compass_action_button.focus_mode = Control.FOCUS_NONE
	compass_action_button.add_theme_font_size_override("font_size", 11)
	compass_action_button.pressed.connect(_on_primary_station_pressed)
	compass_row.add_child(compass_action_button)

	briefing_toggle_button.name = "CompassBriefingButton"
	briefing_toggle_button.text = "Briefing"
	briefing_toggle_button.tooltip_text = "Show or hide the Spire emergence briefing card"
	briefing_toggle_button.theme_type_variation = "HUDButton"
	briefing_toggle_button.focus_mode = Control.FOCUS_NONE
	briefing_toggle_button.add_theme_font_size_override("font_size", 11)
	briefing_toggle_button.pressed.connect(_on_toggle_briefing)
	compass_row.add_child(briefing_toggle_button)

	compass_skip_button.name = "CompassSkipButton"
	compass_skip_button.text = "Skip intro"
	compass_skip_button.tooltip_text = "Proceed straight to the live Voyage Directive Compass"
	compass_skip_button.theme_type_variation = "HUDButton"
	compass_skip_button.focus_mode = Control.FOCUS_NONE
	compass_skip_button.add_theme_font_size_override("font_size", 11)
	compass_skip_button.pressed.connect(skip_intro)
	compass_row.add_child(compass_skip_button)

	collapse_button.name = "CompassCollapseButton"
	collapse_button.text = "−"
	collapse_button.tooltip_text = "Collapse or expand the Directive Compass bar"
	collapse_button.theme_type_variation = "HUDButton"
	collapse_button.focus_mode = Control.FOCUS_NONE
	collapse_button.add_theme_font_size_override("font_size", 11)
	collapse_button.pressed.connect(func() -> void: set_compass_collapsed(not compass_collapsed))
	compass_row.add_child(collapse_button)
	compass_window = MovableHudWindow.attach(compass_panel, "Spire Directive", compass_row)


func _build_card() -> void:
	card_panel.name = "SpireEmergenceCard"
	card_panel.theme_type_variation = "HUDCard"
	card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	card_panel.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	add_child(card_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "EmergenceCardBody"
	vbox.add_theme_constant_override("separation", 8)
	card_panel.add_child(vbox)

	# Header: Spire Presence visual + Eyebrow / Title / Speaker
	var header := HBoxContainer.new()
	header.name = "EmergenceCardHeader"
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	presence_view = ArchivePresenceView.new()
	presence_view.name = "EmergencePresenceView"
	presence_view.custom_minimum_size = Vector2(72, 72)
	presence_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(presence_view)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)

	card_eyebrow = _label("SPIRE RESONANCE · STEP 1 OF 5", 11, "HUDCaption")
	card_eyebrow.name = "EmergenceEyebrow"
	titles.add_child(card_eyebrow)

	card_title = _label("Ergosphere Emergence", 18, "HUDCardTitle", true)
	card_title.name = "EmergenceTitle"
	titles.add_child(card_title)

	card_speaker = _label("The Archive · Spire Core", 12, "HUDAccent", true)
	card_speaker.name = "EmergenceSpeaker"
	titles.add_child(card_speaker)

	# Quoted transmission box (Earth hail / Guild voices / Spire telemetry)
	quote_panel.name = "EmergenceQuotePanel"
	quote_panel.theme_type_variation = "HUDPanel"
	vbox.add_child(quote_panel)

	var qbox := VBoxContainer.new()
	qbox.add_theme_constant_override("separation", 3)
	quote_panel.add_child(qbox)

	quote_speaker = _label("", 11, "HUDCaption", true)
	quote_speaker.name = "EmergenceQuoteSpeaker"
	qbox.add_child(quote_speaker)

	quote_body = _label("", 13, "HUDAccent", true)
	quote_body.name = "EmergenceQuoteBody"
	qbox.add_child(quote_body)

	# Atmospheric in-world narrative & situation ribbon
	card_body = _label("", 13, "HUDLabel", true)
	card_body.name = "EmergenceNarrative"
	vbox.add_child(card_body)

	card_situation = _label("", 11, "HUDHint", true)
	card_situation.name = "EmergenceSituation"
	vbox.add_child(card_situation)

	# Action buttons footer
	var actions := HFlowContainer.new()
	actions.name = "EmergenceActions"
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	vbox.add_child(actions)

	ack_button.name = "EmergenceAckButton"
	ack_button.text = "Stabilize Attitude & Coast to Earth →"
	ack_button.theme_type_variation = "HUDSelected"
	ack_button.focus_mode = Control.FOCUS_NONE
	ack_button.add_theme_font_size_override("font_size", 12)
	ack_button.pressed.connect(_on_acknowledge_pressed)
	actions.add_child(ack_button)

	primary_action_button.name = "EmergencePrimaryButton"
	primary_action_button.theme_type_variation = "HUDSelected"
	primary_action_button.focus_mode = Control.FOCUS_NONE
	primary_action_button.add_theme_font_size_override("font_size", 12)
	primary_action_button.pressed.connect(_on_primary_station_pressed)
	actions.add_child(primary_action_button)

	secondary_action_button.name = "EmergenceSecondaryButton"
	secondary_action_button.text = "Meet Crew [C]"
	secondary_action_button.theme_type_variation = "HUDButton"
	secondary_action_button.focus_mode = Control.FOCUS_NONE
	secondary_action_button.add_theme_font_size_override("font_size", 12)
	secondary_action_button.pressed.connect(_on_secondary_station_pressed)
	actions.add_child(secondary_action_button)

	card_skip_button.name = "EmergenceSkipButton"
	card_skip_button.text = "Skip intro"
	card_skip_button.theme_type_variation = "HUDButton"
	card_skip_button.focus_mode = Control.FOCUS_NONE
	card_skip_button.add_theme_font_size_override("font_size", 11)
	card_skip_button.pressed.connect(skip_intro)
	actions.add_child(card_skip_button)

	card_minimize_button.name = "EmergenceMinimizeButton"
	card_minimize_button.text = "Hide card"
	card_minimize_button.theme_type_variation = "HUDButton"
	card_minimize_button.focus_mode = Control.FOCUS_NONE
	card_minimize_button.add_theme_font_size_override("font_size", 11)
	card_minimize_button.pressed.connect(func() -> void:
		card_minimized = true
		_refresh_visibility()
	)
	actions.add_child(card_minimize_button)
	card_window = MovableHudWindow.attach(card_panel, "Spire Briefing", header)


## Activate or deactivate the overlay. When direct_bridge is true, starts directly at Stage 6
## (compact top Directive Compass only, Emergence Card hidden).
func set_enabled(on: bool, direct_bridge := false) -> void:
	enabled = on
	_canonical_override = {}
	if on:
		stage = STAGE_6 if direct_bridge else STAGE_1
		skipped = direct_bridge
		in_transit = false
		just_arrived = false
		has_unfabricated_blueprint = false
		crew_or_town_visited = false
		survey_run = false
		crossings_completed = 0
		card_minimized = direct_bridge
	_refresh_view()
	_refresh_visibility()


func current_stage_id() -> String:
	return stage


func current_stage_number() -> int:
	var idx := STAGE_ORDER.find(stage)
	return idx + 1 if idx >= 0 else 6


func is_intro_active() -> bool:
	return stage != STAGE_6


func current_directive() -> String:
	return str(project_view().get("directive", ""))


func set_compass_collapsed(collapsed: bool) -> void:
	compass_collapsed = collapsed
	_refresh_view()
	_layout_current()


func skip_intro() -> void:
	if stage == STAGE_6:
		return
	record_event("skip_intro")
	intro_skipped.emit()


## Mirrors sim/prologue_tutorial.ail advancePrologue(eventTag, state) deterministically.
func record_event(event_tag: String) -> String:
	_canonical_override = {}
	var tag := event_tag.strip_edges().to_lower()
	var prev_stage := stage
	var prev_transit := in_transit
	var prev_arrived := just_arrived
	var prev_bp := has_unfabricated_blueprint

	if tag == "skip_intro" or tag == "skip_prologue":
		stage = STAGE_6
		skipped = true
		card_minimized = true
	elif tag == "journey_committed":
		stage = STAGE_6
		in_transit = true
		just_arrived = false
		card_minimized = true
	elif tag == "journey_arrived":
		stage = STAGE_6
		in_transit = false
		just_arrived = true
		crossings_completed += 1
		card_minimized = true
	elif tag == "open_contact" or tag == "contact_opened":
		just_arrived = false
	elif tag == "blueprint_discovered":
		has_unfabricated_blueprint = true
	elif tag == "blueprint_fabricated":
		has_unfabricated_blueprint = false
	elif tag == "ack_emergence" or tag == "open_archive" or tag == "archive_opened":
		if stage == STAGE_1:
			stage = STAGE_2
	elif tag == "open_comms" or tag == "comms_opened" or tag == "earth_hail_answered":
		if stage == STAGE_1 or stage == STAGE_2:
			stage = STAGE_3
	elif tag in ["open_crew", "crew_opened", "open_town", "town_opened", "town_curriculum_set", "deck_commons"]:
		crew_or_town_visited = true
		if stage == STAGE_3:
			stage = STAGE_4
	elif tag in ["open_telescope", "telescope_opened", "sky_survey_dwell", "examine_on_star_chart"]:
		survey_run = true
		if stage == STAGE_4:
			stage = STAGE_5
	elif tag == "open_navigation" or tag == "navigation_opened":
		if stage == STAGE_4:
			stage = STAGE_5

	if stage != prev_stage:
		card_minimized = (stage == STAGE_6)
		_refresh_view()
		_refresh_visibility()
		stage_changed.emit(stage, current_stage_number())
	elif in_transit != prev_transit or just_arrived != prev_arrived or has_unfabricated_blueprint != prev_bp:
		_refresh_view()
		_refresh_visibility()
	return stage


## Applies canonical JSON produced by sim/prologue_tutorial.ail encodePrologueViewJson.
func apply_prologue_view_json(json_text: String) -> bool:
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	var sid := str(d.get("stage_id", ""))
	if not (sid in STAGE_ORDER):
		return false
	stage = sid
	skipped = bool(d.get("skipped", false))
	in_transit = bool(d.get("in_transit", false))
	just_arrived = bool(d.get("just_arrived", false))
	has_unfabricated_blueprint = bool(d.get("has_unfabricated_blueprint", false))
	crossings_completed = int(d.get("crossings_completed", 0))
	_canonical_override = d.duplicate(true)
	_refresh_view()
	_refresh_visibility()
	return true


## Projects the active stage into in-world copy matching sim/prologue_tutorial.ail.
func project_view() -> Dictionary:
	if not _canonical_override.is_empty():
		return _canonical_override
	match stage:
		STAGE_1:
			return {
				"stage_id": STAGE_1,
				"stage_number": 1,
				"prologue_total_steps": 5,
				"is_prologue_active": true,
				"spire_state": "the_spire",
				"resonance_band": "echo",
				"speaker": "The Archive · Spire Core",
				"title": "Ergosphere Emergence",
				"directive": "Directive 1/5 · Acknowledge emergence or consult Archive [Y] to coast back to Earth",
				"directive_short": "Directive 1/5 · Stabilize Spire or open Archive [Y]",
				"body": "Basalt hum rising through the deck. Four years ago this Higgs bubble ship departed Earth on the maiden Alpha Centauri mission—and just emerged violently from the ergosphere of a dark, spinning ten-solar-mass black hole four light-years astern, moving toward Sol at twelve kilometres per second. Crew memories of the crossing are blank; my temporal calibration has failed. Hold attitude on the Spire and coast back to Earth orbit.",
				"situation_note": "Only light crosses the wall · Emergence astrometry recorded",
				"target_station": "archive",
				"target_action_label": "Open Archive [Y] →",
				"target_hotkey": "Y",
				"secondary_speaker": "Spire Core Telemetry",
				"secondary_quote": "\"Temporal calibration failure. Dark 10 M_sun intruder logged 4 ly astern, closing on Sol at 12 km/s.\"",
				"can_skip": true,
				"can_acknowledge": true,
				"ack_label": "Stabilize Attitude & Coast to Earth →",
			}
		STAGE_2:
			return {
				"stage_id": STAGE_2,
				"stage_number": 2,
				"prologue_total_steps": 5,
				"is_prologue_active": true,
				"spire_state": "unsure",
				"resonance_band": "attentive",
				"speaker": "Earth Control · Sol Optical Link",
				"title": "Earth's Hail in Orbit",
				"directive": "Directive 2/5 · Answer Earth's hail on Comms [2]",
				"directive_short": "Directive 2/5 · Answer Earth on Comms [2]",
				"body": "Back in Earth orbit. Transmit our emergence astrometry on Comms [2] so terrestrial arrays can verify the intruder's microlensing parallax and confirm the tidal kick horizon: you have 100 subjective years aboard; Earth has 100,000 years. Staying inside Earth's Beam keeps centuries-ahead human R&D schematics streaming into our receivers as the clocks diverge.",
				"situation_note": "100 subjective years aboard · 100,000 years on Earth · Stay aligned with Earth's Beam",
				"target_station": "comms",
				"target_action_label": "Open Comms [2] →",
				"target_hotkey": "2",
				"secondary_speaker": "Earth Orbital Control",
				"secondary_quote": "\"Welcome back. We lost contact four years ago. Did the Alpha Centauri mission succeed?\"",
				"can_skip": true,
				"can_acknowledge": false,
				"ack_label": "",
			}
		STAGE_3:
			return {
				"stage_id": STAGE_3,
				"stage_number": 3,
				"prologue_total_steps": 5,
				"is_prologue_active": true,
				"spire_state": "listening",
				"resonance_band": "attentive",
				"speaker": "The Spire · Commons Resonance",
				"title": "Meet Your Crew & Bubble Town",
				"directive": "Directive 3/5 · Meet guild voices on Crew [C] or govern Commons Town [G] (Deck [L])",
				"directive_short": "Directive 3/5 · Meet Crew [C] or Town [G]",
				"body": "One thousand citizens live sealed inside this 100-metre Higgs bubble—only light crosses the wall. Meet featured guild voices on Crew [C], or descend via Deck [L] and open Town [G] to set your opening Education Curriculum and inspect the Commons Garden Beds. How peacefully we govern the interior shapes every world our light reaches.",
				"situation_note": "1,000 citizens sealed inside · Education & Commons gardens guide the ship's voice",
				"target_station": "town",
				"target_action_label": "Open Town [G] →",
				"target_hotkey": "G",
				"secondary_speaker": "Commons Guild Voices",
				"secondary_quote": "\"What we teach our children and tend in the garden beds decides what kind of messenger arrives across the stars.\"",
				"can_skip": true,
				"can_acknowledge": false,
				"ack_label": "",
			}
		STAGE_4:
			return {
				"stage_id": STAGE_4,
				"stage_number": 4,
				"prologue_total_steps": 5,
				"is_prologue_active": true,
				"spire_state": "answering",
				"resonance_band": "attentive",
				"speaker": "The Archive · Bow Survey Array",
				"title": "Bow Sky Survey Beyond Sol",
				"directive": "Directive 4/5 · Open Telescope [T], run a 1-hr or 30-day listen, and Examine on Star Chart",
				"directive_short": "Directive 4/5 · Sweep sky in Telescope [T]",
				"body": "Before burning out of Sol, listen to the sky. Open Telescope [T] to run a 1-hr Sweep or 30-day Deep Listen beyond Earth orbit for O2 atmospheres, narrowband carriers, and mid-infrared anomalies, then click Examine on Star Chart to carry a lead straight to Navigation.",
				"situation_note": "1-hr Sweep · 30-day Deep Listen · Examine on Star Chart",
				"target_station": "telescope",
				"target_action_label": "Open Telescope [T] →",
				"target_hotkey": "T",
				"secondary_speaker": "Bow Optics Officer",
				"secondary_quote": "\"Every distant signal left its home centuries ago; our bow array reads that old light before we spend a single drop of reaction mass.\"",
				"can_skip": true,
				"can_acknowledge": false,
				"ack_label": "",
			}
		STAGE_5:
			return {
				"stage_id": STAGE_5,
				"stage_number": 5,
				"prologue_total_steps": 5,
				"is_prologue_active": true,
				"spire_state": "answering",
				"resonance_band": "calm",
				"speaker": "The Archive · Astrogation Helm",
				"title": "Plot & Commit First Crossing",
				"directive": "Directive 5/5 · Pick a star & Burn Profile in Navigation [M] and Commit your crossing",
				"directive_short": "Directive 5/5 · Plot & Commit in Navigation [M]",
				"body": "Open Navigation [M] to inspect nearby and far-field candidate stars. Weigh Ship Years against Earth Years, check Earth's Beam coverage, pick a Burn Profile, and Commit your first interstellar crossing. Once the drive lights, the choice is final.",
				"situation_note": "Weigh Ship Years vs. Earth Years · Pick Burn Profile · Commit",
				"target_station": "navigation",
				"target_action_label": "Open Navigation [M] →",
				"target_hotkey": "M",
				"secondary_speaker": "Helm Astrometry",
				"secondary_quote": "\"Faster burns shrink ship years while Earth ages centuries ahead—choose what you are willing to leave behind.\"",
				"can_skip": true,
				"can_acknowledge": false,
				"ack_label": "",
			}
		_:
			return _compass_stage_view()


func _compass_stage_view() -> Dictionary:
	if in_transit:
		return {
			"stage_id": STAGE_6,
			"stage_number": 6,
			"prologue_total_steps": 5,
			"is_prologue_active": false,
			"spire_state": "listening",
			"resonance_band": "calm",
			"speaker": "Bridge Watch · Spire Compass",
			"title": "Crossing Under Way",
			"directive": "Crossing under way · Monitor Earth feed [2], crew holds [C], or Commons town [G]",
			"directive_short": "Crossing under way · Comms [2] · Crew [C] · Town [G]",
			"body": "The Higgs bubble is sealed on its relativistic trajectory. Watch Earth's optical beam on Comms [2], answer crew holds on Crew [C], or guide the sealed town on Town [G].",
			"situation_note": "In transit · Only light crosses the wall",
			"target_station": "comms",
			"target_action_label": "Open Comms [2] →",
			"target_hotkey": "2",
			"secondary_speaker": "",
			"secondary_quote": "",
			"can_skip": false,
			"can_acknowledge": false,
			"ack_label": "",
		}
	if just_arrived:
		return {
			"stage_id": STAGE_6,
			"stage_number": 6,
			"prologue_total_steps": 5,
			"is_prologue_active": false,
			"spire_state": "answering",
			"resonance_band": "attentive",
			"speaker": "Orbital Arrival · Spire Compass",
			"title": "Orbital Stand-Off Reached",
			"directive": "Arrived in orbit · Open Contact [X] to study biosphere, decode Lincos primers, or transmit findings to Sol",
			"directive_short": "Arrived in orbit · Open Contact [X]",
			"body": "Braking burn complete. Open Contact [X] to examine live orbital spectra, decode Lincos primers, compose a light-only reply, or beam findings back toward Sol.",
			"situation_note": "Orbital arrival · Contact [X] open",
			"target_station": "contact",
			"target_action_label": "Open Contact [X] →",
			"target_hotkey": "X",
			"secondary_speaker": "",
			"secondary_quote": "",
			"can_skip": false,
			"can_acknowledge": false,
			"ack_label": "",
		}
	if has_unfabricated_blueprint:
		return {
			"stage_id": STAGE_6,
			"stage_number": 6,
			"prologue_total_steps": 5,
			"is_prologue_active": false,
			"spire_state": "answering",
			"resonance_band": "attentive",
			"speaker": "Commons Workshop · Spire Compass",
			"title": "Schematic Ready for Fabrication",
			"directive": "New schematic in registry · Open Town [G] Fabrication Bay to upgrade ship instruments",
			"directive_short": "New schematic ready · Open Town [G]",
			"body": "A newly decoded schematic waits in the Blueprint Registry. Open Town [G] Fabrication Bay to build the upgrade from internal ship mass and expand bridge capabilities.",
			"situation_note": "Schematic waiting · Town [G] Fabrication Bay",
			"target_station": "town",
			"target_action_label": "Open Town [G] →",
			"target_hotkey": "G",
			"secondary_speaker": "",
			"secondary_quote": "",
			"can_skip": false,
			"can_acknowledge": false,
			"ack_label": "",
		}
	return {
		"stage_id": STAGE_6,
		"stage_number": 6,
		"prologue_total_steps": 5,
		"is_prologue_active": false,
		"spire_state": "listening",
		"resonance_band": "calm",
		"speaker": "Bridge Watch · Spire Compass",
		"title": "Ready at Orbital Stand-Off",
		"directive": "Ready at orbital stand-off · Sweep sky in Telescope [T] or plot next crossing in Navigation [M]",
		"directive_short": "Ready at stand-off · Telescope [T] or Navigation [M]",
		"body": "The ship holds station in flat space. Sweep the sky beyond orbit in Telescope [T] for fresh leads, or plot your next relativistic crossing in Navigation [M].",
		"situation_note": "At rest · Telescope [T] · Navigation [M]",
		"target_station": "telescope",
		"target_action_label": "Open Telescope [T] →",
		"target_hotkey": "T",
		"secondary_speaker": "",
		"secondary_quote": "",
		"can_skip": false,
		"can_acknowledge": false,
		"ack_label": "",
	}


static func is_in_world_clean(text: String) -> bool:
	if text.is_empty():
		return true
	var re := RegEx.create_from_string(FORBIDDEN_RE_PATTERN)
	return re.search(text) == null


func _refresh_view() -> void:
	var v := project_view()
	var spire_state := str(v.get("spire_state", "listening"))
	var band := str(v.get("resonance_band", "calm"))
	var intro_active := bool(v.get("is_prologue_active", false))

	var band_label := "Echo" if band == "echo" else ("Attentive" if band == "attentive" else "Calm")
	spire_badge.text = "[Spire · %s]" % band_label
	spire_badge.theme_type_variation = ArchivePresenceView.state_variation(spire_state)

	if compass_collapsed:
		directive_label.text = str(v.get("directive_short", v.get("directive", "")))
		compass_action_button.visible = false
		briefing_toggle_button.visible = intro_active
		compass_skip_button.visible = false
		collapse_button.text = "+"
	else:
		var dir_text := str(v.get("directive", "")).strip_edges()
		if dir_text.to_lower().begins_with("directive"):
			directive_label.text = dir_text
		elif dir_text.is_empty():
			directive_label.text = ""
		else:
			directive_label.text = "Directive · " + dir_text
		compass_action_button.text = str(v.get("target_action_label", "Open →"))
		compass_action_button.visible = not str(v.get("target_station", "")).is_empty()
		briefing_toggle_button.visible = intro_active
		briefing_toggle_button.text = "Show card" if card_minimized else "Hide card"
		compass_skip_button.visible = bool(v.get("can_skip", false))
		collapse_button.text = "−"

	if presence_view != null:
		presence_view.set_presence_state(spire_state, 86.0 if spire_state != "unsure" else 68.0, 52.0 if spire_state == "unsure" else 84.0, _phase)

	card_eyebrow.text = "SPIRE GUIDANCE · STEP %d OF %d" % [int(v.get("stage_number", 1)), int(v.get("prologue_total_steps", 5))]
	card_title.text = str(v.get("title", ""))
	card_speaker.text = str(v.get("speaker", ""))
	var q := str(v.get("secondary_quote", ""))
	quote_panel.visible = not q.is_empty()
	quote_speaker.text = str(v.get("secondary_speaker", ""))
	quote_body.text = q
	card_body.text = str(v.get("body", ""))
	card_situation.text = str(v.get("situation_note", ""))

	var can_ack := bool(v.get("can_acknowledge", false))
	ack_button.visible = can_ack
	if can_ack:
		ack_button.text = str(v.get("ack_label", "Continue →"))

	primary_action_button.text = str(v.get("target_action_label", "Open →"))
	primary_action_button.theme_type_variation = "HUDButton" if can_ack else "HUDSelected"
	secondary_action_button.visible = (stage == STAGE_3)
	card_skip_button.visible = bool(v.get("can_skip", false))


func should_show() -> bool:
	if not enabled:
		return false
	if consoles == null:
		return true
	if not consoles.strategy_mode:
		return false
	var d: Node = consoles.demo
	if d == null or not d.is_inside_tree():
		return false
	if d.benchmark != null and d.benchmark.running:
		return false
	if d.sky_only:
		return false
	if consoles.command != null and consoles.command.visible:
		return false
	if d.crossing_review != null and d.crossing_review.visible:
		return false
	if d.solar_tour != null or d.black_hole != null:
		return false
	return true


func _is_station_or_window_open() -> bool:
	if consoles == null:
		return false
	if not str(consoles.focused).is_empty():
		return true
	var d: Node = consoles.demo
	if d != null and d.navigation_window != null and d.navigation_window.visible:
		return true
	if d != null and d.journey_map != null and d.journey_map.observation_panel != null and d.journey_map.observation_panel.visible:
		return true
	return false


func _refresh_visibility() -> void:
	visible = should_show()
	if not visible:
		if compass_window != null:
			compass_window.sync_host_closed()
		if card_window != null:
			card_window.sync_host_closed()
		return
	compass_panel.visible = compass_window == null or not compass_window.is_minimized
	var intro_active := is_intro_active()
	var want_card := intro_active and not card_minimized and not _is_station_or_window_open()
	if not want_card and card_window != null:
		card_window.sync_host_closed()
	card_panel.visible = want_card and (card_window == null or not card_window.is_minimized)


func layout_for(view: Vector2, strip_bottom := 56.0) -> void:
	_last_view_size = view
	_last_strip_bottom = strip_bottom
	position = Vector2.ZERO
	size = view

	var max_w := minf(COMPASS_MAX_W, maxf(260.0, view.x - 32.0))
	var min_w := minf(max_w, 340.0 if compass_collapsed else 600.0)
	if compass_window == null or not compass_window.has_custom_position:
		compass_panel.custom_minimum_size = Vector2(min_w, 0.0)
		compass_panel.reset_size()
		var cw := minf(maxf(compass_panel.size.x, min_w), max_w)
		compass_panel.size.x = cw
		var cy := strip_bottom + TOP_GAP
		compass_panel.position = Vector2(maxf(12.0, (view.x - cw) * 0.5), cy)

	if card_window == null or not card_window.has_custom_position:
		var card_w := minf(CARD_WIDTH, maxf(280.0, view.x * 0.44))
		card_panel.custom_minimum_size = Vector2(card_w, 0.0)
		card_panel.reset_size()
		card_panel.size.x = card_w
		var card_top := strip_bottom + TOP_GAP + maxf(34.0, compass_panel.size.y) + 8.0
		var dock_h := 64.0
		if consoles != null and consoles.strategy_dock != null and consoles.strategy_dock.visible:
			dock_h = consoles.strategy_dock.dock_height() + 10.0
		var max_card_y := maxf(8.0, view.y - dock_h - card_panel.size.y)
		card_panel.position = Vector2(CARD_LEFT, minf(card_top, max_card_y))


func _layout_current() -> void:
	var view := Vector2(1280, 720)
	var strip_bottom := 56.0
	if consoles != null and consoles.demo != null and consoles.demo.ship_hud != null:
		var hud: ShipHud = consoles.demo.ship_hud
		if hud.size.x > 0.0:
			view = hud.size
		strip_bottom = consoles.top_chrome_bottom() if consoles.has_method("top_chrome_bottom") else hud.strip_bottom()
	elif size.x > 0.0:
		view = size
	layout_for(view, strip_bottom)


func advance(dt: float) -> void:
	_phase += maxf(dt, 0.0)
	_refresh_visibility()
	if not visible:
		return
	if card_panel.visible and presence_view != null:
		presence_view.set_phase(_phase)
	var view := Vector2(1280, 720)
	var strip_bottom := 56.0
	if consoles != null and consoles.demo != null and consoles.demo.ship_hud != null:
		var hud: ShipHud = consoles.demo.ship_hud
		if hud.size.x > 0.0:
			view = hud.size
		strip_bottom = consoles.top_chrome_bottom() if consoles.has_method("top_chrome_bottom") else hud.strip_bottom()
	if view != _last_view_size or absf(strip_bottom - _last_strip_bottom) > 0.5 or compass_panel.size.x <= 0.0:
		layout_for(view, strip_bottom)
	else:
		_layout_current()


func _on_toggle_briefing() -> void:
	card_minimized = not card_minimized
	_refresh_view()
	_refresh_visibility()
	_layout_current()


func _on_acknowledge_pressed() -> void:
	record_event("ack_emergence")
	acknowledge_triggered.emit()


func _on_primary_station_pressed() -> void:
	var target := str(project_view().get("target_station", ""))
	if target.is_empty():
		return
	_dispatch_station(target)


func _on_secondary_station_pressed() -> void:
	_dispatch_station("crew")


func _dispatch_station(station_id: String) -> void:
	station_action_requested.emit(station_id)
	if consoles == null:
		record_event("open_" + station_id)
		return
	if station_id == "telescope":
		if consoles.strategy_dock != null:
			consoles.strategy_dock.trigger("telescope")
		elif consoles.demo != null:
			if consoles.demo.has_method("toggle_sky_survey_telescope"):
				consoles.demo.call("toggle_sky_survey_telescope")
			else:
				consoles.demo.toggle_telescope()
		record_event("open_telescope")
		return
	if consoles.has_method("open_strategy_station"):
		consoles.open_strategy_station(station_id)
