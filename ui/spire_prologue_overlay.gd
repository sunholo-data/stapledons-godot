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
const CARD_WIDTH := 340.0
const COMPASS_MAX_W := 1160.0
const DIRECTIVE_MIN_W := 340.0
const STREAM_CHARS_PER_SEC := 68.0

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
var _flight_briefing_open := false
var _phase := 0.0
var _last_view_size := Vector2.ZERO
var _last_strip_bottom := 0.0
var _layout_dirty := true
var _canonical_override: Dictionary = {}
var _escape_was_active := false
var _last_escape_sig := ""
var _body_stream_chars := 0.0
var _body_stream_total := 0
var _last_card_body_text := ""

# Layer 1: Top-Center Persistent Directive Compass Bar.
var compass_panel := PanelContainer.new()
var compass_row := HBoxContainer.new()
var spire_badge := Label.new()
var directive_label := ComposedBinding.new()
var compass_pause_button := Button.new()
var compass_hold_button := Button.new()
var compass_next_button := Button.new()
var compass_action_button := Button.new()
var briefing_toggle_button := Button.new()
var compass_skip_button := Button.new()

# Layer 2: Diegetic Spire & Archive Emergence Card (Stages 1-5).
var card_panel := PanelContainer.new()
var presence_view: ArchivePresenceView = null
var card_eyebrow := ComposedBinding.new()
var card_title := Label.new()
var card_speaker := Label.new()
var flight_status_label := Label.new()
var quote_panel := PanelContainer.new()
var quote_speaker := Label.new()
var quote_body := Label.new()
var card_body := ComposedBinding.new()
var card_situation := ComposedBinding.new()
var hold_orbit_button := Button.new()
var next_flyby_button := Button.new()
var ack_button := Button.new()
var primary_action_button := Button.new()
var secondary_action_button := Button.new()
var card_skip_button := Button.new()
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
	return _styled(l, size_px, kind, wrap)


func _styled(l: Label, size_px: int, kind: String, wrap := false) -> Label:
	l.add_theme_font_size_override("font_size", size_px)
	l.theme_type_variation = kind
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## D-181: a card label's numbers and authored words are client.prologue.* fields.
func _bind_card(l: ComposedBinding, parts: Array, fields: Dictionary) -> void:
	l.record_context = true
	l.compose(parts)
	l.update_from({"client": {"prologue": fields}})


func _build_compass() -> void:
	compass_panel.name = "DirectiveCompassPanel"
	compass_panel.theme_type_variation = "HUDPanel"
	compass_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(compass_panel)

	compass_row.name = "DirectiveCompassRow"
	compass_row.add_theme_constant_override("separation", 6)
	compass_row.alignment = BoxContainer.ALIGNMENT_CENTER
	compass_panel.add_child(compass_row)

	spire_badge = _label("Spire · Echo", 11, "HUDCardTitle")
	spire_badge.name = "CompassSpireBadge"
	compass_row.add_child(spire_badge)

	directive_label = ComposedBinding.new()
	directive_label.name = "CompassDirectiveLabel"
	directive_label.add_theme_font_size_override("font_size", 12)
	directive_label.theme_type_variation = "HUDLabel"
	directive_label.record_context = true
	directive_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	directive_label.custom_minimum_size = Vector2(DIRECTIVE_MIN_W, 0.0)
	directive_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	compass_row.add_child(directive_label)

	compass_pause_button.name = "CompassPauseButton"
	compass_pause_button.text = "Pause [P]"
	compass_pause_button.tooltip_text = "Pause or resume the return flight [P]"
	compass_pause_button.theme_type_variation = "HUDButton"
	compass_pause_button.focus_mode = Control.FOCUS_NONE
	compass_pause_button.add_theme_font_size_override("font_size", 11)
	compass_pause_button.visible = false
	compass_pause_button.pressed.connect(_on_compass_pause_pressed)
	compass_row.add_child(compass_pause_button)

	compass_hold_button.name = "CompassHoldButton"
	compass_hold_button.text = "Hold Orbit"
	compass_hold_button.tooltip_text = "Linger in prograde orbit around the spinning black hole until you fire the slingshot"
	compass_hold_button.theme_type_variation = "HUDButton"
	compass_hold_button.focus_mode = Control.FOCUS_NONE
	compass_hold_button.add_theme_font_size_override("font_size", 11)
	compass_hold_button.visible = false
	compass_hold_button.pressed.connect(_on_hold_orbit_pressed)
	compass_row.add_child(compass_hold_button)

	compass_next_button.name = "CompassNextButton"
	compass_next_button.text = "Slingshot →"
	compass_next_button.tooltip_text = "Advance to the next phase of the return trajectory"
	compass_next_button.theme_type_variation = "HUDSelected"
	compass_next_button.focus_mode = Control.FOCUS_NONE
	compass_next_button.add_theme_font_size_override("font_size", 11)
	compass_next_button.visible = false
	compass_next_button.pressed.connect(_on_next_flyby_pressed)
	compass_row.add_child(compass_next_button)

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
	compass_skip_button.tooltip_text = "Proceed straight to Earth orbit and the live Voyage Directive Compass"
	compass_skip_button.theme_type_variation = "HUDButton"
	compass_skip_button.focus_mode = Control.FOCUS_NONE
	compass_skip_button.add_theme_font_size_override("font_size", 11)
	compass_skip_button.pressed.connect(skip_intro)
	compass_row.add_child(compass_skip_button)

	compass_window = MovableHudWindow.attach(compass_panel, "Spire Directive", compass_row)


func _build_card() -> void:
	card_panel.name = "SpireEmergenceCard"
	card_panel.theme_type_variation = "HUDCard"
	card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	card_panel.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	add_child(card_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "EmergenceCardBody"
	vbox.add_theme_constant_override("separation", 6)
	card_panel.add_child(vbox)

	# Header: Spire Presence visual + Eyebrow / Title / Speaker
	var header := HBoxContainer.new()
	header.name = "EmergenceCardHeader"
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	presence_view = ArchivePresenceView.new()
	presence_view.name = "EmergencePresenceView"
	presence_view.custom_minimum_size = Vector2(44, 44)
	presence_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(presence_view)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)

	_styled(card_eyebrow, 10, "HUDCaption")
	_bind_card(card_eyebrow, ["SPIRE RESONANCE · STEP ", ["client.prologue.step", "%d"], " OF ", ["client.prologue.steps", "%d"]], {"step": 1, "steps": 5})
	card_eyebrow.name = "EmergenceEyebrow"
	titles.add_child(card_eyebrow)

	card_title = _label("Ergosphere Orbit · Slingshot to Sol", 16, "HUDCardTitle", true)
	card_title.name = "EmergenceTitle"
	titles.add_child(card_title)

	card_speaker = _label("The Archive · Spire Core", 11, "HUDAccent", true)
	card_speaker.name = "EmergenceSpeaker"
	titles.add_child(card_speaker)

	# Live escape & Solar System flyby status ribbon (shown during active escape_controller flight)
	flight_status_label = _label("", 11, "HUDCardTitle", true)
	flight_status_label.name = "EmergenceFlightStatus"
	flight_status_label.visible = false
	vbox.add_child(flight_status_label)

	# Quoted transmission box (Earth hail / Guild voices / Spire telemetry)
	quote_panel.name = "EmergenceQuotePanel"
	quote_panel.theme_type_variation = "HUDPanel"
	vbox.add_child(quote_panel)

	var qbox := VBoxContainer.new()
	qbox.add_theme_constant_override("separation", 2)
	quote_panel.add_child(qbox)

	quote_speaker = _label("", 10, "HUDCaption", true)
	quote_speaker.name = "EmergenceQuoteSpeaker"
	qbox.add_child(quote_speaker)

	quote_body = _label("", 12, "HUDAccent", true)
	quote_body.name = "EmergenceQuoteBody"
	qbox.add_child(quote_body)

	# Atmospheric in-world narrative & situation ribbon
	_styled(card_body, 12, "HUDLabel", true)
	_bind_card(card_body, [["client.prologue.empty", "text"]], {"empty": ""})
	card_body.name = "EmergenceNarrative"
	card_body.mouse_filter = Control.MOUSE_FILTER_PASS
	card_body.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and is_body_streaming():
			complete_body_stream())
	vbox.add_child(card_body)

	_styled(card_situation, 11, "HUDHint", true)
	_bind_card(card_situation, [["client.prologue.empty", "text"]], {"empty": ""})
	card_situation.name = "EmergenceSituation"
	vbox.add_child(card_situation)

	# Action buttons footer
	var actions := HFlowContainer.new()
	actions.name = "EmergenceActions"
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	vbox.add_child(actions)

	hold_orbit_button.name = "EmergenceHoldOrbitButton"
	hold_orbit_button.text = "Hold Kerr Orbit"
	hold_orbit_button.tooltip_text = "Linger in prograde orbit around the spinning black hole until you fire the slingshot burn"
	hold_orbit_button.theme_type_variation = "HUDButton"
	hold_orbit_button.focus_mode = Control.FOCUS_NONE
	hold_orbit_button.add_theme_font_size_override("font_size", 12)
	hold_orbit_button.visible = false
	hold_orbit_button.pressed.connect(_on_hold_orbit_pressed)
	actions.add_child(hold_orbit_button)

	next_flyby_button.name = "EmergenceNextFlybyButton"
	next_flyby_button.text = "Fire Slingshot →"
	next_flyby_button.tooltip_text = "Fire the periapsis frame-dragging slingshot burn toward Sol immediately"
	next_flyby_button.theme_type_variation = "HUDSelected"
	next_flyby_button.focus_mode = Control.FOCUS_NONE
	next_flyby_button.add_theme_font_size_override("font_size", 12)
	next_flyby_button.visible = false
	next_flyby_button.pressed.connect(_on_next_flyby_pressed)
	actions.add_child(next_flyby_button)

	ack_button.name = "EmergenceAckButton"
	ack_button.text = "Acknowledge & Continue Return →"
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

	card_window = MovableHudWindow.attach(card_panel, "Spire Briefing", header, {
		"on_minimized_changed": func(_m: bool) -> void:
			_refresh_view()
			_refresh_visibility(),
	})


func _is_stage6_idle_at_rest() -> bool:
	return stage == STAGE_6 and not in_transit and not just_arrived and not has_unfabricated_blueprint


func _sync_default_compass_collapse() -> void:
	compass_collapsed = _is_stage6_idle_at_rest()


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
		_flight_briefing_open = false
		_last_card_body_text = ""
		_layout_dirty = true
		_sync_default_compass_collapse()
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
	var ctrl := escape_controller()
	if ctrl != null and ctrl.has_method("skip_to_earth_orbit"):
		if not ctrl.has_method("is_complete") or not bool(ctrl.call("is_complete")):
			ctrl.call("skip_to_earth_orbit")
	_escape_was_active = false
	if stage == STAGE_6:
		return
	record_event("skip_intro")
	intro_skipped.emit()


func escape_controller() -> Object:
	if consoles == null or consoles.demo == null:
		return null
	var ec: Variant = consoles.demo.get("escape_controller")
	return ec as Object if ec is Object else null


func _escape_phase(ctrl: Object) -> String:
	if ctrl == null:
		return ""
	var p: Variant = ctrl.get("escape_phase")
	if p == null or str(p).is_empty():
		p = ctrl.get("phase")
	return str(p).strip_edges().to_lower() if p != null else ""


func _escape_leg_id(ctrl: Object) -> String:
	if ctrl == null:
		return ""
	for m: String in ["current_leg_id", "leg_name"]:
		if ctrl.has_method(m):
			var v: Variant = ctrl.call(m)
			if v != null and not str(v).strip_edges().is_empty():
				return str(v).strip_edges().to_lower()
	for prop: String in ["current_leg", "leg_id", "current_body", "active_leg"]:
		var pv: Variant = ctrl.get(prop)
		if pv != null and not str(pv).strip_edges().is_empty():
			return str(pv).strip_edges().to_lower()
	return ""


func is_escape_flight_active(ctrl: Object = null) -> bool:
	var ec := ctrl if ctrl != null else escape_controller()
	if ec == null:
		return false
	if ec.has_method("is_complete") and bool(ec.call("is_complete")):
		return false
	var ph := _escape_phase(ec)
	if ph in ["complete", "earth_arrival", "done"]:
		return false
	var act: Variant = ec.get("active")
	if act is bool:
		return bool(act)
	if ec.has_method("is_complete"):
		return true
	return not ph.is_empty() and ph != "idle"


func _is_kerr_orbit_phase(ph: String) -> bool:
	return ph in ["kerr_orbit", "kerr_escape", "orbit"]


func _escape_hold_orbit(ctrl: Object) -> bool:
	if ctrl == null:
		return false
	var ho: Variant = ctrl.get("hold_orbit")
	if ho is bool:
		return bool(ho)
	if ctrl.has_method("is_holding_orbit"):
		return bool(ctrl.call("is_holding_orbit"))
	return false


func _is_escape_paused(ctrl: Object = null) -> bool:
	var ec := ctrl if ctrl != null else escape_controller()
	if ec == null:
		return false
	var pv: Variant = ec.get("paused")
	return bool(pv) if pv is bool else false


func is_body_streaming() -> bool:
	return _body_stream_total > 0 and card_body.visible_characters >= 0 and card_body.visible_characters < _body_stream_total


func complete_body_stream() -> void:
	_body_stream_chars = float(_body_stream_total)
	card_body.visible_characters = -1


func _escape_orbit_counts(ctrl: Object) -> Vector2i:
	if ctrl == null:
		return Vector2i(0, 0)
	var cur := 0
	var tot := 0
	if ctrl.has_method("current_orbit_number"):
		cur = int(ctrl.call("current_orbit_number"))
	else:
		var c_prop: Variant = ctrl.get("current_orbit")
		if c_prop is int or c_prop is float:
			cur = int(c_prop)
	if ctrl.has_method("total_orbits"):
		tot = int(ctrl.call("total_orbits"))
	else:
		var t_prop: Variant = ctrl.get("total_orbits")
		if t_prop is int or t_prop is float:
			tot = int(t_prop)
	return Vector2i(cur, tot)


func _escape_status_line(ctrl: Object) -> String:
	if ctrl == null:
		return ""
	if ctrl.has_method("status_line"):
		var sl: Variant = ctrl.call("status_line")
		if sl != null:
			var s := str(sl).strip_edges()
			if not s.is_empty():
				return s
	return ""


func _is_flyby_spectacle_pass(ctrl: Object = null) -> bool:
	if stage != STAGE_1:
		return false
	var ec := ctrl if ctrl != null else escape_controller()
	if not is_escape_flight_active(ec):
		return false
	var ph := _escape_phase(ec)
	if not (ph in ["solar_flyby", "flyby"]):
		return false
	var leg := _escape_leg_id(ec)
	if leg.contains("earth") or leg.contains("quiet"):
		return false
	if leg.contains("saturn") or leg.contains("jupiter") or leg.contains("mars"):
		return true
	var sl := _escape_status_line(ec).to_lower()
	return (sl.contains("saturn") or sl.contains("jupiter") or sl.contains("mars")) and not sl.contains("quiet")


func _is_saturn_spectacle_pass(ctrl: Object = null) -> bool:
	return _is_flyby_spectacle_pass(ctrl)


func _escape_flight_view() -> Dictionary:
	var ec := escape_controller()
	if not is_escape_flight_active(ec):
		return {}
	var ph := _escape_phase(ec)
	var leg := _escape_leg_id(ec)
	var holding := _escape_hold_orbit(ec)
	var epaused := _is_escape_paused(ec)
	var orbits := _escape_orbit_counts(ec)
	var ctrl_status := _escape_status_line(ec)
	var sig := "%s:%s:%d:%d:%d/%d:%s" % [ph, leg, 1 if holding else 0, 1 if epaused else 0, orbits.x, orbits.y, ctrl_status]

	if _is_kerr_orbit_phase(ph) or ph == "emergence":
		var fallback_status := ""
		var dir_line := ""
		var dir_short := ""
		if holding:
			fallback_status = "Holding Kerr Orbit · 10 M_sun Spinning Black Hole (~4.4 ly)"
			dir_line = "Directive 1/5 · Holding Kerr Orbit → Slingshot"
			dir_short = "Directive 1/5 · Holding Kerr Orbit"
		elif orbits.x > 0 and orbits.y > 0:
			fallback_status = "Kerr Orbit %d/%d (~4.4 ly) · Lining up Periapsis Slingshot" % [orbits.x, orbits.y]
			dir_line = "Directive 1/5 · Kerr Orbit %d/%d → Slingshot" % [orbits.x, orbits.y]
			dir_short = "Directive 1/5 · Kerr Orbit %d/%d" % [orbits.x, orbits.y]
		else:
			fallback_status = "Kerr Orbit (~4.4 ly) · Lining up Periapsis Slingshot to Sol"
			dir_line = "Directive 1/5 · Kerr Orbit → Slingshot to Sol"
			dir_short = "Directive 1/5 · Kerr Orbit → Sol"
		return {
			"sig": sig,
			"phase": ph,
			"can_hold": _is_kerr_orbit_phase(ph),
			"holding": holding,
			"paused": epaused,
			"status_line": ctrl_status if not ctrl_status.is_empty() else fallback_status,
			"directive": dir_line,
			"directive_short": dir_short,
			"next_label": "Fire Slingshot →",
			"compass_next_label": "Slingshot →",
			"next_tooltip": "Fire the periapsis frame-dragging slingshot burn toward Sol immediately",
		}
	if ph in ["kerr_slingshot", "slingshot"]:
		return {
			"sig": sig,
			"phase": ph,
			"can_hold": false,
			"holding": false,
			"paused": epaused,
			"status_line": ctrl_status if not ctrl_status.is_empty() else "Periapsis Frame-Dragging Slingshot → Accelerating to Sol",
			"directive": "Directive 1/5 · Kerr Slingshot → Starbow Cruise",
			"directive_short": "Directive 1/5 · Kerr Slingshot → Sol",
			"next_label": "Skip to Starbow →",
			"compass_next_label": "Next Flyby →",
			"next_tooltip": "Skip ahead to relativistic Starbow cruise toward Sol",
		}
	if ph in ["relativistic_return", "starbow_cruise", "cruise"]:
		return {
			"sig": sig,
			"phase": ph,
			"can_hold": false,
			"holding": false,
			"paused": epaused,
			"status_line": ctrl_status if not ctrl_status.is_empty() else "Relativistic Starbow Cruise (~4.4 ly) → Outer Sol",
			"directive": "Directive 1/5 · Starbow Cruise → Saturn Flyby",
			"directive_short": "Directive 1/5 · Starbow Cruise → Sol",
			"card_title": "Starbow Cruise · Quiet Four-Light-Year Crossing",
			"card_body": "The Kerr shadow shrinks astern as the forward sky bends into the relativistic Starbow. In this quiet four-light-year crossing before Sol, inspect the thousand citizens in Commons Town [G], meet bridge watch on Crew [C], or question the Spire on Archive [Y] — flight holds cleanly while you read so you never miss Saturn.",
			"card_situation": "Quiet stretch · Crew [C] · Town [G] · Archive [Y] · Flight holds while reading",
			"next_label": "Skip to Saturn Flyby →",
			"compass_next_label": "Next Flyby →",
			"next_tooltip": "Skip ahead to the non-stop Saturn ring flyby into Sol",
		}
	if ph in ["solar_flyby", "flyby"] or (ph.is_empty() and leg in ["neptune", "saturn", "jupiter", "mars", "earth", "quiet_outer", "quiet_inner"]):
		var status := "Non-Stop Saturn Ring Flyby (240,000 km) → Jupiter · Mars · Earth"
		var dir_line := "Directive 1/5 · Saturn Ring Flyby → Inner Sol"
		var dir_short := "Directive 1/5 · Saturn Flyby → Earth"
		var c_title := ""
		var c_body := ""
		var c_situation := ""
		var next_lbl := "Arrive at Earth →"
		var compass_next_lbl := "Arrive Earth →"
		var next_tip := "Complete the Solar System glide and settle into Earth 50,000 km orbit"
		if leg.contains("earth"):
			status = "Inner Solar System Glide → Braking for Earth (50,000 km)"
			dir_line = "Directive 1/5 · Braking into Earth Orbit"
			dir_short = "Directive 1/5 · Braking for Earth"
			c_title = "Inner Sol Coast · Braking Toward Earth"
			c_body = "Saturn, Jupiter, and Mars recede astern as we coast across the inner Solar System toward Earth. Bow optics locks onto Earth's optical beacon while emergence parallax confirms the dark ten-solar-mass intruder closing on Sol at 12 km/s — sweep the sky in Telescope [T] while flight holds, or continue braking into Earth orbit."
			c_situation = "Quiet inner-system coast · Telescope [T] · Flight holds while reading"
		elif leg.contains("quiet_outer"):
			status = "Quiet Outer Sol Coast · Saturn → Giant Jupiter"
			dir_line = "Directive 1/5 · Outer Sol Coast → Jupiter Flyby"
			dir_short = "Directive 1/5 · Coasting to Jupiter"
			c_title = "Outer Sol Coast · Sealed Biodome & Reaction Mass"
			c_body = "Saturn's rings recede astern along our curved photon-drive arc toward Jupiter. Inside the 100-metre Higgs bubble, every ton of free reaction mass spent on speed or fabrication draws from the same finite hull budget — inspect Commons Town [G] or Crew [C] while flight holds."
			c_situation = "Quiet outer-system coast · Biodome & mass budget · Flight holds while reading"
			next_lbl = "Skip to Jupiter →"
			compass_next_lbl = "Next Flyby →"
			next_tip = "Advance to the non-stop Jupiter flyby along our curved Sol trajectory"
		elif leg.contains("quiet_inner"):
			status = "Quiet Inner Sol Arc · Jupiter → Red Mars"
			dir_line = "Directive 1/5 · Inner Sol Arc → Mars Flyby"
			dir_short = "Directive 1/5 · Arcing to Mars"
			c_title = "Inner Sol Arc · Banking Toward Mars"
			c_body = "Jupiter and its Galilean moons fall astern as our photon drive banks smoothly inward toward Mars. Every instrument aboard stays open while flight holds cleanly."
			c_situation = "Quiet inner-system arc · Mars → Earth ahead · Flight holds while reading"
			next_lbl = "Skip to Mars →"
			compass_next_lbl = "Next Flyby →"
			next_tip = "Advance to the non-stop Mars flyby along our curved Sol trajectory"
		elif leg.contains("jupiter"):
			status = "Non-Stop Giant Jupiter & Moons Flyby → Mars & Earth"
			dir_line = "Directive 1/5 · Jupiter Flyby → Mars"
			dir_short = "Directive 1/5 · Jupiter Flyby → Mars"
			next_lbl = "Skip to Mars →"
			compass_next_lbl = "Next Flyby →"
			next_tip = "Advance to the non-stop Mars flyby along our curved Sol trajectory"
		elif leg.contains("mars"):
			status = "Non-Stop Red Mars Pass → Braking into Earth Orbit"
			dir_line = "Directive 1/5 · Mars Flyby → Earth"
			dir_short = "Directive 1/5 · Mars Flyby → Earth"
		elif leg.contains("saturn") or ctrl_status.to_lower().contains("saturn"):
			status = "Non-Stop Saturn Ring Flyby (240,000 km) → Jupiter · Mars · Earth"
			dir_line = "Directive 1/5 · Saturn Ring Flyby → Inner Sol"
			dir_short = "Directive 1/5 · Saturn Flyby → Earth"
			next_lbl = "Skip to Jupiter →"
			compass_next_lbl = "Next Flyby →"
			next_tip = "Advance to the non-stop Jupiter flyby along our curved Sol trajectory"
		elif leg.contains("neptune"):
			status = "Solar System Approach · Neptune Flyby → Saturn & Earth"
			dir_line = "Directive 1/5 · Solar Flyby · Neptune → Earth"
			dir_short = "Directive 1/5 · Solar Flyby → Earth"
			compass_next_lbl = "Next Flyby →"
		return {
			"sig": sig,
			"phase": ph,
			"can_hold": false,
			"holding": false,
			"paused": epaused,
			"status_line": ctrl_status if not ctrl_status.is_empty() else status,
			"directive": dir_line,
			"directive_short": dir_short,
			"card_title": c_title,
			"card_body": c_body,
			"card_situation": c_situation,
			"next_label": next_lbl,
			"compass_next_label": compass_next_lbl,
			"next_tooltip": next_tip,
		}
	return {
		"sig": sig,
		"phase": ph,
		"can_hold": false,
		"holding": false,
		"paused": epaused,
		"status_line": ctrl_status if not ctrl_status.is_empty() else "Kerr Orbit (~4.4 ly) · Lining up Periapsis Slingshot to Sol",
		"directive": "Directive 1/5 · Kerr Orbit → Slingshot to Sol",
		"directive_short": "Directive 1/5 · Kerr Orbit → Sol",
		"next_label": "Fire Slingshot →",
		"compass_next_label": "Slingshot →",
		"next_tooltip": "Advance to the next phase of the return trajectory to Sol",
	}


func live_flight_status_line() -> String:
	return str(_escape_flight_view().get("status_line", ""))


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
	elif tag == "ack_emergence" or tag == "open_archive" or tag == "archive_opened" or tag == "earth_arrival" or tag == "escape_completed":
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
		if prev_stage == STAGE_1 and is_escape_flight_active():
			var ctrl := escape_controller()
			if ctrl != null and ctrl.has_method("skip_to_earth_orbit"):
				ctrl.call("skip_to_earth_orbit")
			_escape_was_active = false
			_last_escape_sig = ""
		card_minimized = (stage == STAGE_6)
		_flight_briefing_open = false
		_sync_default_compass_collapse()
		_refresh_view()
		_refresh_visibility()
		stage_changed.emit(stage, current_stage_number())
	elif in_transit != prev_transit or just_arrived != prev_arrived or has_unfabricated_blueprint != prev_bp:
		_sync_default_compass_collapse()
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
	_sync_default_compass_collapse()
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
				"title": "Ergosphere Orbit · Slingshot to Sol",
				"directive": "Directive 1/5 · Kerr Orbit → Slingshot to Sol",
				"directive_short": "Directive 1/5 · Kerr Orbit → Sol",
				"body": "Basalt hum rising through the deck. Four blank years after leaving for Alpha Centauri, we wake riding prograde equatorial orbits just outside the dark ten-solar-mass Kerr ergosphere four light-years from Sol — sealed behind a 100-metre Higgs wall where only light crosses. Speak with the Spire on Archive [Y], or harvest rotational frame-dragging in a periapsis slingshot throw: thrown clear, towards Earth at relativistic cruise to coast in non-stop past Saturn's rings, Jupiter, and Mars and brake into Earth orbit.",
				"situation_note": "~4.5 ly from Sol · Kerr orbit → slingshot → non-stop Saturn · Jupiter · Mars → Earth",
				"target_station": "archive",
				"target_action_label": "Open Archive [Y] →",
				"target_hotkey": "Y",
				"secondary_speaker": "",
				"secondary_quote": "",
				"can_skip": true,
				"can_acknowledge": true,
				"ack_label": "Acknowledge & Continue Return →",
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
				"directive": "Directive 2/5 · Hail Earth on Comms [2]",
				"directive_short": "Directive 2/5 · Hail Earth [2]",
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
				"secondary_speaker": "",
				"secondary_quote": "",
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
				"secondary_speaker": "",
				"secondary_quote": "",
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
				"secondary_speaker": "",
				"secondary_quote": "",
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
			"directive": "Arrived in orbit · Open Contact [X] for the survey or Chart [M] to choose a course",
			"directive_short": "Arrived in orbit · Open Contact [X]",
			"body": "Braking complete. Check the crew’s observations in Contact [X]. A possible sign of life and a signal we can answer are different discoveries.",
			"situation_note": "Orbital arrival · Survey available",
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
		"directive_short": "Ready at orbital stand-off",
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


static func _directive_parts(authored: String, step: int, steps: int, orbit: int, orbits: int) -> Array:
	var parts: Array = []
	var rest := authored
	var has_bound := false
	var step_prefix := "Directive %d/%d" % [step, steps]
	if rest.begins_with(step_prefix):
		parts.append("Directive ")
		parts.append(["client.prologue.step", "%d"])
		parts.append("/")
		parts.append(["client.prologue.steps", "%d"])
		rest = rest.substr(step_prefix.length())
		has_bound = true
	if orbit > 0 and orbits > 0:
		var orbit_tok := "Kerr Orbit %d/%d" % [orbit, orbits]
		var idx := rest.find(orbit_tok)
		if idx >= 0:
			parts.append(rest.substr(0, idx) + "Kerr Orbit ")
			parts.append(["client.prologue.orbit", "%d"])
			parts.append("/")
			parts.append(["client.prologue.orbits", "%d"])
			rest = rest.substr(idx + orbit_tok.length())
			has_bound = true
	if not rest.is_empty():
		parts.append(rest)
	if not has_bound:
		parts.append(["client.prologue.empty", "text"])
	return parts


func _refresh_view() -> void:
	_layout_dirty = true
	var v := project_view()
	var spire_state := str(v.get("spire_state", "listening"))
	var band := str(v.get("resonance_band", "calm"))
	var intro_active := bool(v.get("is_prologue_active", false))
	var escape_view := _escape_flight_view() if stage == STAGE_1 else {}
	var live_escape := not escape_view.is_empty()
	var can_hold := live_escape and bool(escape_view.get("can_hold", false))
	var holding := bool(escape_view.get("holding", false))
	var epaused := live_escape and bool(escape_view.get("paused", false))

	var band_label := "Echo" if band == "echo" else ("Attentive" if band == "attentive" else "Calm")
	spire_badge.text = "[Spire · %s]" % band_label
	spire_badge.theme_type_variation = ArchivePresenceView.state_variation(spire_state)

	var authored_directive := ""
	if compass_collapsed:
		authored_directive = str(escape_view.get("directive_short", v.get("directive_short", v.get("directive", ""))))
		compass_pause_button.visible = false
		compass_hold_button.visible = false
		compass_next_button.visible = false
		compass_action_button.visible = false
		briefing_toggle_button.visible = intro_active and not card_panel.visible
		briefing_toggle_button.text = "Briefing"
		briefing_toggle_button.theme_type_variation = "HUDButton"
		compass_skip_button.visible = false
	else:
		var dir_text := str(escape_view.get("directive", v.get("directive", ""))).strip_edges()
		if dir_text.to_lower().begins_with("directive"):
			authored_directive = dir_text
		elif dir_text.is_empty():
			authored_directive = ""
		else:
			authored_directive = "Directive · " + dir_text
		compass_pause_button.visible = live_escape
		if live_escape:
			compass_pause_button.text = "Resume [P]" if epaused else "Pause [P]"
			compass_pause_button.theme_type_variation = "HUDSelected" if epaused else "HUDButton"
		compass_hold_button.visible = can_hold
		if can_hold:
			compass_hold_button.text = "Resume Count" if holding else "Hold Orbit"
			compass_hold_button.theme_type_variation = "HUDSelected" if holding else "HUDButton"
		compass_next_button.visible = live_escape
		if live_escape:
			compass_next_button.text = str(escape_view.get("compass_next_label", "Slingshot →"))
			compass_next_button.tooltip_text = str(escape_view.get("next_tooltip", "Advance to the next phase of the return trajectory"))
		compass_action_button.text = str(v.get("target_action_label", "Open →"))
		compass_action_button.visible = (not live_escape) and not str(v.get("target_station", "")).is_empty()
		briefing_toggle_button.text = "Briefing"
		briefing_toggle_button.visible = intro_active and (live_escape or card_minimized or _is_flyby_spectacle_pass() or _is_event_card_open() or _is_station_or_window_open() or (card_window != null and card_window.is_minimized))
		compass_skip_button.visible = bool(v.get("can_skip", false))

	var step_num := current_stage_number()
	var total_steps := int(v.get("prologue_total_steps", 5))
	var orbits := _escape_orbit_counts(escape_controller())
	var dir_view := {"client": {"prologue": {
		"step": step_num,
		"steps": total_steps,
		"orbit": orbits.x,
		"orbits": orbits.y,
		"empty": "",
	}}}
	directive_label.record_context = true
	directive_label.compose(_directive_parts(authored_directive, step_num, total_steps, orbits.x, orbits.y))
	directive_label.update_from(dir_view)

	if presence_view != null:
		presence_view.set_presence_state(spire_state, 86.0 if spire_state != "unsure" else 68.0, 52.0 if spire_state == "unsure" else 84.0, _phase)

	var card_fields := {
		"step": int(v.get("stage_number", 1)),
		"steps": total_steps,
		"body": str(v.get("body", "")),
		"situation": str(v.get("situation_note", "")),
		"empty": "",
	}
	_bind_card(card_eyebrow, ["SPIRE GUIDANCE · STEP ", ["client.prologue.step", "%d"], " OF ", ["client.prologue.steps", "%d"]], card_fields)
	var ev_title := str(escape_view.get("card_title", ""))
	var ev_body := str(escape_view.get("card_body", ""))
	var ev_sit := str(escape_view.get("card_situation", ""))
	card_title.text = ev_title if not ev_title.is_empty() else str(v.get("title", ""))
	card_speaker.text = str(v.get("speaker", ""))
	flight_status_label.visible = live_escape
	if live_escape:
		var sl := str(escape_view.get("status_line", ""))
		flight_status_label.text = sl if sl.begins_with("Live Flight") else ("Live Flight · " + sl)
	else:
		flight_status_label.text = ""
	var q := str(v.get("secondary_quote", ""))
	quote_panel.visible = not q.is_empty()
	quote_speaker.text = str(v.get("secondary_speaker", ""))
	quote_body.text = q
	# The stage's authored words are one field each; a live escape view's own words are copy, so the
	# display audit refuses any digit in them.
	_bind_card(card_body, [["client.prologue.body", "text"]] if ev_body.is_empty() else [ev_body, ["client.prologue.empty", "text"]], card_fields)
	var next_body := card_body.text
	if next_body != _last_card_body_text:
		_last_card_body_text = next_body
		_body_stream_total = next_body.length()
		_body_stream_chars = 0.0
		card_body.visible_characters = 0 if _body_stream_total > 0 else -1
	_bind_card(card_situation, [["client.prologue.situation", "text"]] if ev_sit.is_empty() else [ev_sit, ["client.prologue.empty", "text"]], card_fields)

	hold_orbit_button.visible = can_hold
	if can_hold:
		if holding:
			hold_orbit_button.text = "Resume Slingshot Count"
			hold_orbit_button.tooltip_text = "Resume final spiral to periapsis and fire the slingshot burn toward Sol"
			hold_orbit_button.theme_type_variation = "HUDSelected"
		else:
			hold_orbit_button.text = "Hold Kerr Orbit"
			hold_orbit_button.tooltip_text = "Linger in prograde orbit around the spinning black hole until you fire the slingshot burn"
			hold_orbit_button.theme_type_variation = "HUDButton"

	next_flyby_button.visible = live_escape
	if live_escape:
		next_flyby_button.text = str(escape_view.get("next_label", "Fire Slingshot →"))
		next_flyby_button.tooltip_text = str(escape_view.get("next_tooltip", "Advance to the next phase of the return trajectory"))
	var can_ack := bool(v.get("can_acknowledge", false))
	ack_button.visible = can_ack
	if can_ack:
		ack_button.text = str(v.get("ack_label", "Continue →"))
		ack_button.theme_type_variation = "HUDButton" if live_escape else "HUDSelected"

	primary_action_button.text = str(v.get("target_action_label", "Open →"))
	primary_action_button.theme_type_variation = "HUDButton" if (can_ack or live_escape) else "HUDSelected"
	secondary_action_button.visible = (stage == STAGE_3)
	card_skip_button.visible = bool(v.get("can_skip", false))


func should_show() -> bool:
	if not enabled:
		return false
	if consoles == null:
		return true
	if consoles.has_method("reading_survey") and consoles.reading_survey() and not is_intro_active():
		return false
	if not consoles.strategy_mode:
		return false
	var d: Node = consoles.demo
	if d == null or not d.is_inside_tree():
		return false
	if not is_intro_active() and (consoles.get("focused") == "navigation" or (d.has_method("body_closeup_open") and d.body_closeup_open())):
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


func _is_event_card_open() -> bool:
	if consoles == null:
		return false
	var deck: Variant = consoles.get("voyage_event_deck")
	if deck is Object and (deck as Object).has_method("is_card_open"):
		return bool((deck as Object).call("is_card_open"))
	return false


func _refresh_visibility() -> void:
	var prev_vis := visible
	var prev_card_vis := card_panel.visible
	var prev_brief_vis := briefing_toggle_button.visible
	visible = should_show()
	if not visible:
		if compass_window != null:
			compass_window.sync_host_closed()
		if card_window != null:
			card_window.sync_host_closed()
		return
	compass_panel.visible = compass_window == null or not compass_window.is_minimized
	var intro_active := is_intro_active()
	var live_escape := stage == STAGE_1 and is_escape_flight_active()
	var blocked := _is_station_or_window_open() or _is_flyby_spectacle_pass() or _is_event_card_open()
	var want_card := false
	if intro_active and not blocked:
		if live_escape:
			want_card = _flight_briefing_open and not card_minimized
		else:
			want_card = not card_minimized
	if not want_card and card_window != null:
		card_window.sync_host_closed()
	card_panel.visible = want_card and (card_window == null or not card_window.is_minimized)
	if live_escape:
		briefing_toggle_button.visible = intro_active and (not compass_collapsed or not card_panel.visible)
		briefing_toggle_button.text = "Briefing"
		briefing_toggle_button.theme_type_variation = "HUDSelected" if card_panel.visible else "HUDButton"
	else:
		briefing_toggle_button.visible = intro_active and not card_panel.visible
		briefing_toggle_button.text = "Briefing"
		briefing_toggle_button.theme_type_variation = "HUDButton"
	if visible != prev_vis or card_panel.visible != prev_card_vis or briefing_toggle_button.visible != prev_brief_vis:
		_layout_dirty = true


func _measure_directive_text_width() -> float:
	var txt := directive_label.text
	if txt.is_empty():
		return DIRECTIVE_MIN_W
	var font := directive_label.get_theme_font("font")
	if font != null:
		return font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
	return float(txt.length()) * 7.5 + 18.0


func layout_for(view: Vector2, strip_bottom := 56.0) -> void:
	_last_view_size = view
	_last_strip_bottom = strip_bottom
	_layout_dirty = false
	position = Vector2.ZERO
	size = view

	var max_w := minf(COMPASS_MAX_W, maxf(320.0, view.x - 32.0))
	var chrome_w := 28.0
	var vis_children := 0
	for ch in compass_row.get_children():
		if ch == directive_label or not (ch is Control):
			continue
		var ctrl := ch as Control
		if not ctrl.visible:
			continue
		chrome_w += ctrl.get_combined_minimum_size().x
		vis_children += 1
	chrome_w += float(vis_children) * 6.0
	var avail_dir_w := maxf(180.0, max_w - chrome_w)
	var text_w := _measure_directive_text_width()
	var dir_min_floor := 160.0 if compass_collapsed else minf(DIRECTIVE_MIN_W, avail_dir_w)
	var want_dir_w := clampf(maxf(dir_min_floor, text_w), 160.0, avail_dir_w)
	directive_label.custom_minimum_size = Vector2(want_dir_w, 0.0)

	var has_ai_badge := false
	if consoles != null:
		if consoles.has_method("has_ai_badge"):
			has_ai_badge = bool(consoles.call("has_ai_badge"))
		elif consoles.demo != null:
			var ind: Variant = consoles.demo.get("ai_indicator")
			if ind == null:
				var ai_sess: Variant = consoles.demo.get("ai_session")
				if ai_sess != null:
					ind = ai_sess.get("indicator")
			has_ai_badge = ind != null
	var top_y := maxf(strip_bottom + TOP_GAP, 60.0 if has_ai_badge else 0.0)

	var min_w := minf(max_w, chrome_w + want_dir_w)
	if compass_window == null or not compass_window.has_custom_position:
		compass_panel.custom_minimum_size = Vector2(min_w, 0.0)
		compass_panel.reset_size()
		var cw := minf(maxf(compass_panel.size.x, min_w), max_w)
		compass_panel.size.x = cw
		compass_panel.position = Vector2(maxf(12.0, (view.x - cw) * 0.5), top_y)

	var card_w := minf(CARD_WIDTH, maxf(280.0, view.x * 0.44))
	var head_text_w := maxf(140.0, card_w - 84.0)
	var body_text_w := maxf(180.0, card_w - 28.0)
	var quote_text_w := maxf(160.0, card_w - 44.0)
	if card_title != null:
		card_title.custom_minimum_size = Vector2(head_text_w, 0.0)
	if card_speaker != null:
		card_speaker.custom_minimum_size = Vector2(head_text_w, 0.0)
	if flight_status_label != null:
		flight_status_label.custom_minimum_size = Vector2(body_text_w, 0.0)
	if quote_speaker != null:
		quote_speaker.custom_minimum_size = Vector2(quote_text_w, 0.0)
	if quote_body != null:
		quote_body.custom_minimum_size = Vector2(quote_text_w, 0.0)
	if card_body != null:
		card_body.custom_minimum_size = Vector2(body_text_w, 0.0)
	if card_situation != null:
		card_situation.custom_minimum_size = Vector2(body_text_w, 0.0)
	card_panel.custom_minimum_size = Vector2(card_w, 0.0)
	card_panel.reset_size()
	var card_min := card_panel.get_combined_minimum_size()
	card_panel.size = Vector2(card_w, card_min.y)
	if card_window == null or not card_window.has_custom_position:
		var card_top := top_y + maxf(34.0, compass_panel.size.y) + 8.0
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
	var step_dt := maxf(dt, 0.0)
	_phase += step_dt
	var escape_now := is_escape_flight_active()
	if escape_now:
		_escape_was_active = true
		var sig := str(_escape_flight_view().get("sig", ""))
		if sig != _last_escape_sig:
			_last_escape_sig = sig
			_refresh_view()
	elif _escape_was_active:
		_escape_was_active = false
		_last_escape_sig = ""
		if stage == STAGE_1:
			record_event("earth_arrival")
		else:
			_refresh_view()
	_refresh_visibility()
	if not visible:
		return
	if card_panel.visible:
		if presence_view != null:
			presence_view.set_phase(_phase)
		if _body_stream_total > 0 and card_body.visible_characters >= 0 and card_body.visible_characters < _body_stream_total:
			_body_stream_chars = minf(float(_body_stream_total), _body_stream_chars + step_dt * STREAM_CHARS_PER_SEC)
			var show_n := int(floor(_body_stream_chars))
			card_body.visible_characters = -1 if show_n >= _body_stream_total else show_n
	var view := Vector2(1280, 720)
	var strip_bottom := 56.0
	if consoles != null and consoles.demo != null and consoles.demo.ship_hud != null:
		var hud: ShipHud = consoles.demo.ship_hud
		if hud.size.x > 0.0:
			view = hud.size
		strip_bottom = consoles.top_chrome_bottom() if consoles.has_method("top_chrome_bottom") else hud.strip_bottom()
	var card_height_stale := card_panel.visible and absf(card_panel.size.y - card_panel.get_combined_minimum_size().y) > 2.0
	if _layout_dirty or card_height_stale or view != _last_view_size or absf(strip_bottom - _last_strip_bottom) > 0.5 or compass_panel.size.x <= 0.0:
		layout_for(view, strip_bottom)


func _on_compass_pause_pressed() -> void:
	var ctrl := escape_controller()
	if ctrl != null:
		if ctrl.has_method("toggle_pause"):
			ctrl.call("toggle_pause")
		else:
			var cur: Variant = ctrl.get("paused")
			if cur is bool:
				ctrl.set("paused", not bool(cur))
	elif consoles != null and consoles.demo != null and consoles.demo.has_method("toggle_tour_pause"):
		consoles.demo.call("toggle_tour_pause")
	if consoles != null and consoles.strategy_dock != null:
		consoles.strategy_dock.refresh()
	_last_escape_sig = str(_escape_flight_view().get("sig", ""))
	_refresh_view()
	_layout_current()


func _on_toggle_briefing() -> void:
	var live_escape := stage == STAGE_1 and is_escape_flight_active()
	if live_escape:
		if card_window != null and card_window.is_minimized:
			_flight_briefing_open = true
			card_minimized = false
			card_window.restore()
		else:
			_flight_briefing_open = not _flight_briefing_open
			card_minimized = false
	else:
		if card_window != null and card_window.is_minimized:
			card_minimized = false
			card_window.restore()
		else:
			card_minimized = not card_minimized
	_refresh_view()
	_refresh_visibility()
	_layout_current()


func _on_hold_orbit_pressed() -> void:
	var ctrl := escape_controller()
	if ctrl == null:
		return
	if ctrl.has_method("toggle_hold_orbit"):
		ctrl.call("toggle_hold_orbit")
	elif ctrl.has_method("set_hold_orbit"):
		ctrl.call("set_hold_orbit", not _escape_hold_orbit(ctrl))
	else:
		var cur: Variant = ctrl.get("hold_orbit")
		if cur is bool:
			ctrl.set("hold_orbit", not bool(cur))
	_last_escape_sig = str(_escape_flight_view().get("sig", ""))
	_refresh_view()
	_layout_current()


func _on_next_flyby_pressed() -> void:
	var ctrl := escape_controller()
	if ctrl != null:
		var ph := _escape_phase(ctrl)
		if _is_kerr_orbit_phase(ph) and ctrl.has_method("trigger_slingshot"):
			ctrl.call("trigger_slingshot")
		elif ctrl.has_method("skip_next_leg"):
			ctrl.call("skip_next_leg")
	if not is_escape_flight_active(ctrl) and stage == STAGE_1:
		_escape_was_active = false
		_last_escape_sig = ""
		record_event("earth_arrival")
	else:
		_last_escape_sig = str(_escape_flight_view().get("sig", ""))
		_refresh_view()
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
	else:
		record_event("open_" + station_id)
