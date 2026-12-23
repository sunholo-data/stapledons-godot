extends SceneTree
## Wave 9 Slice 3 (W9-3): Headless Godot gate for SpirePrologueOverlay, TitleScreen
## Opening toggle, and live ShipConsoles 6-stage Ergosphere Emergence -> Campaign Compass flow.
## Run: make spire-prologue-test

const ObsPanel := preload("res://ui/observation_panel.gd")

var passes := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func new_demo(opts := {}) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	var o := {"stars": false, "background": false, "live_start": true, "sky_state": "rest", "settings_dir": "user://test_spire_prologue"}
	o.merge(opts, true)
	DirAccess.make_dir_recursive_absolute("user://test_spire_prologue")
	demo.setup_options = o
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)
	return demo


func _collect_visible_copy(node: Node) -> String:
	var chunks: Array[String] = []
	for l in node.find_children("*", "Label", true, false):
		var txt: String = (l as Label).text
		if not txt.is_empty():
			chunks.append(txt)
	for b in node.find_children("*", "Button", true, false):
		var txt: String = (b as Button).text
		if not txt.is_empty():
			chunks.append(txt)
	return "\n".join(chunks)


class MockEscapeController extends RefCounted:
	signal escape_completed
	var active := true
	var paused := false
	var escape_phase := "kerr_orbit"
	var current_leg := "saturn"
	var hold_orbit := false
	var orbit_num := 1
	var orbit_total := 3
	var toggle_hold_calls := 0
	var toggle_pause_calls := 0
	var trigger_slingshot_calls := 0
	var skip_next_calls := 0
	var skip_to_earth_calls := 0
	var custom_status_enabled := true

	func is_complete() -> bool:
		return not active or escape_phase in ["complete", "earth_arrival"]

	func toggle_pause() -> bool:
		toggle_pause_calls += 1
		paused = not paused
		return paused

	func current_leg_id() -> String:
		return current_leg

	func current_orbit_number() -> int:
		return orbit_num

	func total_orbits() -> int:
		return orbit_total

	func set_hold_orbit(on: bool) -> void:
		hold_orbit = on

	func toggle_hold_orbit() -> bool:
		toggle_hold_calls += 1
		hold_orbit = not hold_orbit
		return hold_orbit

	func status_line() -> String:
		if not custom_status_enabled:
			return ""
		match escape_phase:
			"kerr_orbit":
				if hold_orbit:
					return "Holding Kerr Orbit %d/%d · 10 M_sun Black Hole (~4.4 ly)" % [orbit_num, orbit_total]
				return "Kerr Orbit %d/%d (~4.4 ly) · Lining up Periapsis Slingshot" % [orbit_num, orbit_total]
			"kerr_slingshot":
				return "Periapsis Slingshot Throw · Frame-Dragging Acceleration to Sol"
			"relativistic_return":
				return "Relativistic Starbow Cruise (~4.4 ly) → Outer Sol"
			"solar_flyby":
				if current_leg == "earth":
					return "Inner Solar System Glide → Braking for Earth (50,000 km)"
				return "Saturn Ring Flyby (Non-Stop, 240,000 km) → Earth"
		return ""

	func trigger_slingshot() -> bool:
		trigger_slingshot_calls += 1
		if escape_phase in ["kerr_orbit", "kerr_escape"]:
			hold_orbit = false
			escape_phase = "kerr_slingshot"
			return true
		return false

	func skip_next_leg() -> void:
		skip_next_calls += 1
		if escape_phase in ["kerr_orbit", "kerr_escape"]:
			trigger_slingshot()
		elif escape_phase == "kerr_slingshot":
			escape_phase = "relativistic_return"
		elif escape_phase == "relativistic_return":
			escape_phase = "solar_flyby"
			current_leg = "saturn"
		else:
			escape_phase = "complete"
			active = false
			escape_completed.emit()

	func skip_to_earth_orbit() -> void:
		skip_to_earth_calls += 1
		escape_phase = "complete"
		active = false
		escape_completed.emit()


class LegacyMockEscapeController extends RefCounted:
	var active := true
	var escape_phase := "kerr_escape"
	var hold_orbit := false
	var skip_next_calls := 0

	func is_complete() -> bool:
		return not active or escape_phase == "complete"

	func set_hold_orbit(on: bool) -> void:
		hold_orbit = on

	func skip_next_leg() -> void:
		skip_next_calls += 1
		if escape_phase == "kerr_escape":
			escape_phase = "relativistic_return"
		else:
			escape_phase = "complete"
			active = false


class MockShipEscapeController extends ErgosphereEscapeController:
	var mock_leg := "saturn"
	var _mock_hold_orbit := false

	func _init() -> void:
		active = true
		complete = false
		paused = false
		escape_phase = "kerr_orbit"

	func step(_dt: float = 0.05) -> bool:
		return true

	func current_leg_id() -> String:
		return mock_leg

	func current_orbit_number() -> int:
		return 1

	func total_orbits() -> int:
		return 3

	func set_hold_orbit(on: bool) -> void:
		_mock_hold_orbit = on
		if "hold_orbit" in self:
			set("hold_orbit", on)

	func toggle_hold_orbit() -> bool:
		set_hold_orbit(not _mock_hold_orbit)
		return _mock_hold_orbit

	func status_line() -> String:
		match escape_phase:
			"kerr_orbit":
				return "Kerr Orbit 1/3 (~4.4 ly) · Lining up Periapsis Slingshot"
			"kerr_slingshot":
				return "Periapsis Slingshot Throw · Frame-Dragging Acceleration to Sol"
			"relativistic_return":
				return "Relativistic Starbow Cruise (~4.4 ly) → Outer Sol"
			"solar_flyby":
				if mock_leg == "earth":
					return "Inner Solar System Glide → Braking for Earth (50,000 km)"
				return "Saturn Ring Flyby (Non-Stop, 240,000 km) → Earth"
		return ""


class MockDemoHost extends Node:
	var escape_controller: Object = null
	var live_journey := false
	var sky_only := false
	var benchmark: Variant = null
	var crossing_review: Variant = null
	var solar_tour: Variant = null
	var black_hole: Variant = null
	var navigation_window: Variant = null
	var journey_map: Variant = null
	var ship_hud: Variant = null


class MockConsolesHost extends Node:
	var strategy_mode := true
	var focused := ""
	var demo: Node = null
	var command: Variant = null
	var strategy_dock: Variant = null


func _count_minimize_buttons(container: Node) -> int:
	var count := 0
	for b in container.find_children("*", "Button", true, false):
		var btn := b as Button
		var nm := btn.name.to_lower()
		var txt := btn.text.strip_edges()
		if nm.contains("minimize") or nm.contains("collapse") or txt in ["-", "−", "–", "▬"]:
			count += 1
	return count


func _run() -> void:
	await test_directive_label_binding_contract()
	await test_emergence_card_binding_contract()
	await test_overlay_standalone_and_voice_cleanliness()
	await test_live_escape_flight_sync_and_skip()
	await test_quiet_stretch_backstory_and_auto_hold()
	await test_title_screen_opening_toggle()
	await test_ship_consoles_six_stage_walkthrough()
	await test_cross_slice_integration_hooks()
	print("spire-prologue: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func _check_directive_parts(lbl: ComposedBinding, label: String, mode: String) -> void:
	var fields: Array[String] = []
	var copy_digits: Array[String] = []
	var digit_re := RegEx.create_from_string("[0-9]+")
	var key_re := RegEx.create_from_string("\\[[0-9]\\]")
	for part: Variant in lbl.parts:
		if part is Array and part.size() >= 1:
			fields.append(str(part[0]))
		elif part is String:
			# The stage 4 directive's two listens are fixed wording, not values.
			var words: String = part
			if lbl.text.begins_with("Directive 4/"): words = words.replace("1-hr or 30-day listen", "")
			if digit_re.search(key_re.sub(words, "", true)) != null:
				copy_digits.append(part)
	var step_re := RegEx.create_from_string("^Directive [0-9]+/[0-9]+")
	var orbit_re := RegEx.create_from_string("Kerr Orbit [0-9]+/[0-9]+")
	var want_step := step_re.search(lbl.text) != null
	var want_orbit := orbit_re.search(lbl.text) != null
	var step_ok := (("client.prologue.step" in fields) and ("client.prologue.steps" in fields)) if want_step else (not ("client.prologue.step" in fields) and not ("client.prologue.steps" in fields))
	var orbit_ok := (("client.prologue.orbit" in fields) and ("client.prologue.orbits" in fields)) if want_orbit else (not ("client.prologue.orbit" in fields) and not ("client.prologue.orbits" in fields))
	var copy_ok := copy_digits.is_empty()
	check("Directive fields (%s, %s): step=%s orbit=%s no_copy_digits=%s (fields=%s copy_digits=%s)" % [
		label, mode, str(step_ok), str(orbit_ok), str(copy_ok), JSON.stringify(fields), JSON.stringify(copy_digits)],
		step_ok and orbit_ok and copy_ok)


func _check_directive_state(ov: SpirePrologueOverlay, label: String, expected_expanded: String, expected_collapsed: String) -> void:
	ov.set_compass_collapsed(false)
	var exp_bad := DisplayBinding.audit(ov.directive_label.get_parent())
	check("Directive binding (%s, expanded): text matches authored and audit is empty (got=%s bad=%d)" % [label, JSON.stringify(ov.directive_label.text), exp_bad.size()],
		ov.directive_label.text == expected_expanded and exp_bad.is_empty())
	_check_directive_parts(ov.directive_label, label, "expanded")
	ov.set_compass_collapsed(true)
	var col_bad := DisplayBinding.audit(ov.directive_label.get_parent())
	check("Directive binding (%s, collapsed): text matches authored and audit is empty (got=%s bad=%d)" % [label, JSON.stringify(ov.directive_label.text), col_bad.size()],
		ov.directive_label.text == expected_collapsed and col_bad.is_empty())
	_check_directive_parts(ov.directive_label, label, "collapsed")
	ov.set_compass_collapsed(false)


func _expanded_from_view(v: Dictionary) -> String:
	var dir_text := str(v.get("directive", "")).strip_edges()
	if dir_text.to_lower().begins_with("directive") or dir_text.is_empty():
		return dir_text
	return "Directive · " + dir_text


func test_directive_label_binding_contract() -> void:
	var ov := SpirePrologueOverlay.new()
	root.add_child(ov)
	await process_frame
	ov.set_enabled(true, false)
	check("Directive label styling: font_size override is 12 and theme variation is HUDLabel (has=%s size=%d var=%s)" % [
		str(ov.directive_label.has_theme_font_size_override("font_size")),
		ov.directive_label.get_theme_font_size("font_size"),
		ov.directive_label.theme_type_variation],
		ov.directive_label.has_theme_font_size_override("font_size")
		and ov.directive_label.get_theme_font_size("font_size") == 12
		and ov.directive_label.theme_type_variation == "HUDLabel")

	# Stages 1..5 and all Stage 6 branches (collapsed & expanded).
	var stage_steps := [
		["stage1", null],
		["stage2", "ack_emergence"],
		["stage3", "open_comms"],
		["stage4", "open_town"],
		["stage5", "open_telescope"],
		["stage6_in_transit", "journey_committed"],
		["stage6_just_arrived", "journey_arrived"],
		["stage6_blueprint", "blueprint_discovered"],
		["stage6_idle", "blueprint_fabricated"],
	]
	for item: Array in stage_steps:
		if item[1] != null:
			ov.record_event(str(item[1]))
		if str(item[0]) == "stage6_blueprint":
			ov.record_event("open_contact")
			ov.record_event("blueprint_discovered")
		var pv := ov.project_view()
		_check_directive_state(ov, str(item[0]), _expanded_from_view(pv), str(pv.get("directive_short", pv.get("directive", ""))))

	# Setting text by hand must be reported by DisplayBinding.audit(directive_label.get_parent()).
	ov.directive_label.text = "Hand edited directive"
	var hand_bad := DisplayBinding.audit(ov.directive_label.get_parent())
	check("Directive binding reports manual text tampering in DisplayBinding.audit",
		ov.directive_label in hand_bad)
	ov._refresh_view()
	check("Directive binding returns to clean audit after _refresh_view()",
		DisplayBinding.audit(ov.directive_label.get_parent()).is_empty())

	ov.queue_free()
	await process_frame

	# Escape phases driven by this file: orbit n/m, holding, slingshot, cruise, each flyby.
	var mock_demo := MockDemoHost.new()
	var mock_ec := MockEscapeController.new()
	mock_demo.escape_controller = mock_ec
	var mock_consoles := MockConsolesHost.new()
	mock_consoles.demo = mock_demo
	root.add_child(mock_demo)
	root.add_child(mock_consoles)
	var eov := SpirePrologueOverlay.new(mock_consoles)
	root.add_child(eov)
	await process_frame
	eov.set_enabled(true, false)

	mock_ec.escape_phase = "kerr_orbit"
	mock_ec.hold_orbit = false
	mock_ec.orbit_num = 1
	mock_ec.orbit_total = 3
	eov._refresh_view()
	_check_directive_state(eov, "escape_orbit_1_3", "Directive 1/5 · Kerr Orbit 1/3 → Slingshot", "Directive 1/5 · Kerr Orbit 1/3")

	mock_ec.orbit_num = 2
	eov._refresh_view()
	_check_directive_state(eov, "escape_orbit_2_3", "Directive 1/5 · Kerr Orbit 2/3 → Slingshot", "Directive 1/5 · Kerr Orbit 2/3")

	mock_ec.hold_orbit = true
	eov._refresh_view()
	_check_directive_state(eov, "escape_holding", "Directive 1/5 · Holding Kerr Orbit → Slingshot", "Directive 1/5 · Holding Kerr Orbit")

	mock_ec.hold_orbit = false
	mock_ec.escape_phase = "kerr_slingshot"
	eov._refresh_view()
	_check_directive_state(eov, "escape_slingshot", "Directive 1/5 · Kerr Slingshot → Starbow Cruise", "Directive 1/5 · Kerr Slingshot → Sol")

	mock_ec.escape_phase = "relativistic_return"
	eov._refresh_view()
	_check_directive_state(eov, "escape_cruise", "Directive 1/5 · Starbow Cruise → Saturn Flyby", "Directive 1/5 · Starbow Cruise → Sol")

	mock_ec.escape_phase = "solar_flyby"
	for leg_spec: Array in [
		["saturn", "Directive 1/5 · Saturn Ring Flyby → Inner Sol", "Directive 1/5 · Saturn Flyby → Earth"],
		["quiet_outer", "Directive 1/5 · Outer Sol Coast → Jupiter Flyby", "Directive 1/5 · Coasting to Jupiter"],
		["jupiter", "Directive 1/5 · Jupiter Flyby → Mars", "Directive 1/5 · Jupiter Flyby → Mars"],
		["quiet_inner", "Directive 1/5 · Inner Sol Arc → Mars Flyby", "Directive 1/5 · Arcing to Mars"],
		["mars", "Directive 1/5 · Mars Flyby → Earth", "Directive 1/5 · Mars Flyby → Earth"],
		["earth", "Directive 1/5 · Braking into Earth Orbit", "Directive 1/5 · Braking for Earth"],
	]:
		mock_ec.current_leg = str(leg_spec[0])
		eov._refresh_view()
		_check_directive_state(eov, "escape_flyby_" + str(leg_spec[0]), str(leg_spec[1]), str(leg_spec[2]))

	eov.queue_free()
	mock_consoles.queue_free()
	mock_demo.queue_free()
	await process_frame


## D-181: one Emergence card label: the exact words and look, and whether they are a field or live copy.
func _check_card_label(l: Label, state: String, text: String, variation: String, size_px: int, want: Array, copy_digits := false) -> void:
	check("Emergence %s %s: text and look unchanged (got %s)" % [l.name, state, JSON.stringify(l.text)],
		l.text == text and l.theme_type_variation == variation and l.get_theme_font_size("font_size") == size_px)
	var fields: Array = []
	var digits := false
	for part: Variant in (l.get("parts") if l is ComposedBinding else []):
		if part is Array: fields.append(str(part[0]))
		elif RegEx.create_from_string("[0-9]").search(str(part)) != null: digits = true
	check("Emergence %s %s: is a clean binding of %s, copy digits %s (got %s, %s)" % [l.name, state, want, copy_digits, fields, digits],
		l is ComposedBinding and not DisplayBinding.audit(l.get_parent()).has(l) and fields == want and digits == copy_digits)


func test_emergence_card_binding_contract() -> void:
	var ov := SpirePrologueOverlay.new()
	root.add_child(ov)
	await process_frame
	ov.set_enabled(true, false)
	var step := ["client.prologue.step", "client.prologue.steps"]
	for item: Array in [[1, ""], [2, "ack_emergence"], [3, "open_comms"], [4, "open_town"], [5, "open_telescope"],
			[6, "journey_committed"], [6, "journey_arrived"], [6, "blueprint_discovered"], [6, "blueprint_fabricated"]]:
		if item[1] != "": ov.record_event(item[1])
		if item[1] == "blueprint_discovered": ov.record_event("open_contact")
		var state := "stage %d %s" % item
		var v := ov.project_view()
		_check_card_label(ov.card_eyebrow, state, "SPIRE GUIDANCE · STEP %d OF 5" % item[0], "HUDCaption", 10, step)
		_check_card_label(ov.card_body, state, str(v.body), "HUDLabel", 12, ["client.prologue.body"])
		_check_card_label(ov.card_situation, state, str(v.situation_note), "HUDHint", 11, ["client.prologue.situation"])
		var bad := DisplayBinding.audit(ov.card_body.get_parent()).map(func(n: Node) -> String: return str(n.name))
		check("Emergence card %s: the whole card's display audit is clean %s" % [state, bad], bad.is_empty())
		if item[0] == 3:
			check("Emergence stage 3 words are the authored literals",
				ov.card_body.text.begins_with("One thousand citizens live sealed inside this 100-metre Higgs bubble—only light crosses the wall.")
				and ov.card_situation.text == "1,000 citizens sealed inside · Education & Commons gardens guide the ship's voice")
	# The words still stream in: the text is whole, the reveal is visible_characters.
	ov.set_enabled(true, false)
	check("Emergence narrative still streams through visible_characters",
		ov.card_body.visible_characters == 0 and ov.card_body.text == str(ov.project_view().body) and ov.is_body_streaming())
	ov.complete_body_stream()
	ov._refresh_view()
	check("Emergence narrative stays revealed when refreshed with the same words", ov.card_body.visible_characters == -1)
	ov.queue_free()
	await process_frame

	# A live escape view covers the words with its own copy: no field, so the audit refuses a digit in it.
	var demo := MockDemoHost.new()
	var ec := MockEscapeController.new()
	demo.escape_controller = ec
	var host := MockConsolesHost.new()
	host.demo = demo
	root.add_child(demo)
	root.add_child(host)
	var eov := SpirePrologueOverlay.new(host)
	root.add_child(eov)
	await process_frame
	eov.set_enabled(true, false)
	for spec: Array in [["kerr_orbit", "saturn", false, false], ["kerr_slingshot", "saturn", false, false], ["relativistic_return", "saturn", true, false],
			["solar_flyby", "saturn", false, false], ["solar_flyby", "jupiter", false, false], ["solar_flyby", "mars", false, false],
			["solar_flyby", "quiet_outer", true, true], ["solar_flyby", "quiet_inner", true, false], ["solar_flyby", "earth", true, true]]:
		ec.escape_phase = spec[0]
		ec.current_leg = spec[1]
		eov._refresh_view()
		var live := eov._escape_flight_view()
		var v := eov.project_view()
		var state := "live %s/%s" % [spec[0], spec[1]]
		check("Emergence %s: live words cover the card: %s" % [state, spec[2]], (str(live.get("card_body", "")) != "") == spec[2])
		_check_card_label(eov.card_eyebrow, state, "SPIRE GUIDANCE · STEP 1 OF 5", "HUDCaption", 10, step)
		_check_card_label(eov.card_body, state, str(live.card_body if spec[2] else v.body), "HUDLabel", 12,
			["client.prologue.empty" if spec[2] else "client.prologue.body"], spec[3])
		_check_card_label(eov.card_situation, state, str(live.card_situation if spec[2] else v.situation_note), "HUDHint", 11,
			["client.prologue.empty" if spec[2] else "client.prologue.situation"])
	for n: Node in [eov, host, demo]: n.queue_free()
	await process_frame


func test_overlay_standalone_and_voice_cleanliness() -> void:
	var ov := SpirePrologueOverlay.new()
	root.add_child(ov)
	await process_frame
	ov.set_enabled(true, false)
	ov.layout_for(Vector2(1280, 720), 56.0)

	check("standalone overlay starts at Stage 1 Ergosphere Orbit with the_spire presence and canonical slingshot/Saturn copy",
		ov.current_stage_id() == SpirePrologueOverlay.STAGE_1
		and ov.current_stage_number() == 1
		and ov.is_intro_active()
		and ov.presence_view.presence_state == "the_spire"
		and ov.compass_panel.visible
		and ov.card_panel.visible
		and ov.card_title.text == "Ergosphere Orbit · Slingshot to Sol"
		and ov.card_body.text.contains("four light-years from Sol")
		and ov.card_body.text.contains("Kerr ergosphere")
		and ov.card_body.text.contains("prograde equatorial orbits")
		and ov.card_body.text.contains("slingshot")
		and ov.card_body.text.contains("Saturn")
		and ov.card_body.text.contains("Earth orbit")
		and ov.directive_label.text.contains("Kerr Orbit")
		and ov.directive_label.text.contains("Slingshot"))
	check("Stage 1 copy is 100%% D-67/D-68 in-world clean",
		SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)))
	check("Top Directive Compass bar has exactly 1 minimize button, hides Briefing toggle while card is visible, and uses slim 340 px card with hidden redundant quote",
		_count_minimize_buttons(ov.compass_panel) == 1
		and _count_minimize_buttons(ov.card_panel) == 1
		and ov.compass_panel.find_child("CompassCollapseButton", true, false) == null
		and SpirePrologueOverlay.CARD_WIDTH == 340.0
		and not ov.quote_panel.visible
		and not ov.briefing_toggle_button.visible)

	# Live card_body character streaming via Label.visible_characters at 68 chars/sec.
	check("Stage 1 card_body starts streaming from 0 visible_characters while preserving full .text",
		ov.is_body_streaming() and ov.card_body.visible_characters == 0 and ov.card_body.text.length() > 60)
	ov.advance(0.5)
	check("Advancing 0.5 s streams ~34 characters onto card_body live",
		ov.card_body.visible_characters >= 30 and ov.card_body.visible_characters <= 40 and ov.is_body_streaming())
	ov.complete_body_stream()
	check("complete_body_stream() immediately reveals full card_body",
		not ov.is_body_streaming() and ov.card_body.visible_characters == -1)

	# Minimizing card shows "Briefing" toggle button; restoring hides it again.
	ov.card_minimized = true
	ov._refresh_view()
	ov._refresh_visibility()
	check("Minimizing Stage 1 card reveals 'Briefing' toggle button in compass bar",
		not ov.card_panel.visible and ov.briefing_toggle_button.visible and ov.briefing_toggle_button.text == "Briefing")
	ov.card_minimized = false
	ov._refresh_view()
	ov._refresh_visibility()
	check("Restoring Stage 1 card hides redundant Briefing toggle button",
		ov.card_panel.visible and not ov.briefing_toggle_button.visible)

	# Unclipped Directive Pill width across 1280x720 and 1440x900 viewports.
	for vp: Vector2 in [Vector2(1280, 720), Vector2(1440, 900)]:
		ov.layout_for(vp, 56.0)
		await process_frame
		var font: Font = ov.directive_label.get_theme_font("font")
		var text_w: float = font.get_string_size(ov.directive_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x if font != null else 180.0
		check("Directive pill unclipped at %dx%d (dir_w=%.0f >= text_w=%.0f and min>=340)" % [int(vp.x), int(vp.y), ov.directive_label.size.x, text_w],
			ov.directive_label.custom_minimum_size.x >= 340.0
			and ov.directive_label.size.x >= text_w
			and not ov.directive_label.text.contains("Acknowl"))

	# Collapse and expand compass bar pill programmatically.
	ov.set_compass_collapsed(true)
	check("compass collapses to compact 1-line pill",
		ov.compass_collapsed and not ov.compass_action_button.visible)
	ov.set_compass_collapsed(false)
	check("compass expands back to full directive bar",
		not ov.compass_collapsed and ov.compass_action_button.visible)

	# Walk through Stages 1 -> 6 and check D-67/D-68 voice cleanliness at every stage & compass branch.
	var voice_clean_all := true
	var seq := [
		["ack_emergence", SpirePrologueOverlay.STAGE_2],
		["open_comms", SpirePrologueOverlay.STAGE_3],
		["open_town", SpirePrologueOverlay.STAGE_4],
		["open_telescope", SpirePrologueOverlay.STAGE_5],
		["journey_committed", SpirePrologueOverlay.STAGE_6],
		["journey_arrived", SpirePrologueOverlay.STAGE_6],
		["open_contact", SpirePrologueOverlay.STAGE_6],
		["blueprint_discovered", SpirePrologueOverlay.STAGE_6],
		["blueprint_fabricated", SpirePrologueOverlay.STAGE_6],
	]
	for step: Array in seq:
		var got := ov.record_event(str(step[0]))
		if got != str(step[1]):
			check("standalone event %s -> %s (got %s)" % [step[0], step[1], got], false)
		if not SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)):
			voice_clean_all = false
	check("all 6 stages and Stage 6 compass branches pass D-67/D-68 voice cleanliness", voice_clean_all)

	# Canonical JSON ingestion from sim/prologue_tutorial.ail schema.
	var sample_json := '{"stage_id":"stage2_earth_hail_comms","stage_number":2,"prologue_total_steps":5,"is_prologue_active":true,"spire_state":"unsure","resonance_band":"attentive","speaker":"Earth Control · Sol Optical Link","title":"Earth\'s Hail in Orbit","directive":"Directive 2/5 · Answer Earth\'s hail on Comms [2]","directive_short":"Directive 2/5 · Answer Earth on Comms [2]","body":"Transmit emergence astrometry.","situation_note":"100 subjective years aboard · 100,000 years on Earth","target_station":"comms","target_action_label":"Open Comms [2] →","target_hotkey":"2","secondary_speaker":"Earth Orbital Control","secondary_quote":"\\"Welcome back. We lost contact four years ago. Did the Alpha Centauri mission succeed?\\"","can_skip":true,"can_acknowledge":false,"ack_label":"","skipped":false,"in_transit":false,"just_arrived":false,"has_unfabricated_blueprint":false,"crossings_completed":0}'
	check("apply_prologue_view_json ingests canonical AILANG view payload",
		ov.apply_prologue_view_json(sample_json)
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_2
		and ov.presence_view.presence_state == "unsure"
		and ov.quote_body.text.contains("Alpha Centauri"))

	# Skip intro fast-forward.
	var skipped_sig := []
	ov.intro_skipped.connect(func() -> void: skipped_sig.append(true))
	ov.compass_skip_button.pressed.emit()
	check("Skip intro fast-forwards directly to Stage 6 Campaign Compass",
		ov.current_stage_id() == SpirePrologueOverlay.STAGE_6 and not ov.is_intro_active() and skipped_sig.size() == 1)

	ov.queue_free()
	await process_frame


func test_live_escape_flight_sync_and_skip() -> void:
	var mock_demo := MockDemoHost.new()
	var mock_ec := MockEscapeController.new()
	mock_demo.escape_controller = mock_ec
	var mock_consoles := MockConsolesHost.new()
	mock_consoles.demo = mock_demo
	root.add_child(mock_demo)
	root.add_child(mock_consoles)

	var ov := SpirePrologueOverlay.new(mock_consoles)
	root.add_child(ov)
	await process_frame
	ov.set_enabled(true, false)
	ov.advance(0.016)
	ov.layout_for(Vector2(1280, 720), 56.0)
	await process_frame

	check("Live Kerr orbit phase tucks SpireEmergenceCard by default and exposes unified flight controls in DirectiveCompassPanel",
		not ov.card_panel.visible
		and ov.compass_panel.visible
		and ov.flight_status_label.text.contains("Kerr Orbit 1/3")
		and ov.directive_label.text == "Directive 1/5 · Kerr Orbit 1/3 → Slingshot"
		and ov.compass_pause_button.visible
		and ov.compass_pause_button.text == "Pause [P]"
		and ov.compass_pause_button.theme_type_variation == "HUDButton"
		and ov.compass_hold_button.visible
		and ov.compass_hold_button.text == "Hold Orbit"
		and ov.compass_hold_button.theme_type_variation == "HUDButton"
		and ov.compass_next_button.visible
		and ov.compass_next_button.text == "Slingshot →"
		and ov.briefing_toggle_button.visible
		and ov.briefing_toggle_button.text == "Briefing"
		and ov.compass_skip_button.visible
		and not ov.compass_action_button.visible
		and SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)))

	# Unclipped Directive Pill width with all 5 unified flight buttons visible at 1280x720 and 1440x900!
	for vp_k: Vector2 in [Vector2(1280, 720), Vector2(1440, 900)]:
		ov.layout_for(vp_k, 56.0)
		await process_frame
		var kfnt: Font = ov.directive_label.get_theme_font("font")
		var ktw: float = kfnt.get_string_size(ov.directive_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x if kfnt != null else 180.0
		check("Unified Kerr orbit compass bar unclipped at %dx%d (w=%.0f >= tw=%.0f)" % [int(vp_k.x), int(vp_k.y), ov.directive_label.size.x, ktw],
			ov.directive_label.custom_minimum_size.x >= 340.0 and ov.directive_label.size.x >= ktw)

	# Clicking CompassPauseButton toggles escape_controller.toggle_pause() & highlights HUDSelected!
	ov.compass_pause_button.pressed.emit()
	await process_frame
	check("Clicking CompassPauseButton pauses escape_controller and switches to HUDSelected Resume [P]",
		mock_ec.toggle_pause_calls == 1
		and mock_ec.paused
		and ov.compass_pause_button.text == "Resume [P]"
		and ov.compass_pause_button.theme_type_variation == "HUDSelected")
	ov.compass_pause_button.pressed.emit()
	await process_frame
	check("Clicking Resume [P] unpauses escape_controller and restores HUDButton Pause [P]",
		mock_ec.toggle_pause_calls == 2
		and not mock_ec.paused
		and ov.compass_pause_button.text == "Pause [P]"
		and ov.compass_pause_button.theme_type_variation == "HUDButton")

	# Clicking Briefing opens Stage 1 card on demand and clicking again tucks it back!
	ov.briefing_toggle_button.pressed.emit()
	await process_frame
	check("Clicking Briefing opens SpireEmergenceCard on demand during Stage-1 flight",
		ov.card_panel.visible and ov.briefing_toggle_button.theme_type_variation == "HUDSelected")
	ov.briefing_toggle_button.pressed.emit()
	await process_frame
	check("Clicking Briefing again tucks SpireEmergenceCard cleanly back away",
		not ov.card_panel.visible and ov.briefing_toggle_button.theme_type_variation == "HUDButton")

	# Clicking Hold Orbit on DirectiveCompassPanel toggles hold_orbit, switches to HUDSelected "Resume Count", and refreshes immediately.
	ov.compass_hold_button.pressed.emit()
	await process_frame
	check("Clicking CompassHoldButton enables hold_orbit and updates button to HUDSelected Resume Count",
		mock_ec.toggle_hold_calls == 1
		and mock_ec.hold_orbit
		and ov.compass_hold_button.visible
		and ov.compass_hold_button.text == "Resume Count"
		and ov.compass_hold_button.theme_type_variation == "HUDSelected"
		and ov.hold_orbit_button.text == "Resume Slingshot Count"
		and ov.flight_status_label.text.contains("Holding Kerr Orbit")
		and ov.directive_label.text.contains("Holding Kerr Orbit")
		and SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)))

	# Clicking again resumes slingshot countdown.
	ov.compass_hold_button.pressed.emit()
	await process_frame
	check("Clicking Resume Count clears hold_orbit and restores HUDButton Hold Orbit",
		mock_ec.toggle_hold_calls == 2
		and not mock_ec.hold_orbit
		and ov.compass_hold_button.text == "Hold Orbit"
		and ov.compass_hold_button.theme_type_variation == "HUDButton")

	# Advancing orbit count updates directive live.
	mock_ec.orbit_num = 2
	ov.advance(0.016)
	check("Advancing orbit counter updates live directive to Kerr Orbit 2/3",
		ov.directive_label.text == "Directive 1/5 · Kerr Orbit 2/3 → Slingshot"
		and ov.flight_status_label.text.contains("Kerr Orbit 2/3"))

	# Clicking "Slingshot ->" on DirectiveCompassPanel invokes trigger_slingshot(), hides Hold Orbit, and transitions to kerr_slingshot.
	ov.compass_next_button.pressed.emit()
	ov.advance(0.016)
	check("Slingshot -> invokes trigger_slingshot(), hides Hold Orbit, and shows Next Flyby ->",
		mock_ec.trigger_slingshot_calls == 1
		and mock_ec.escape_phase == "kerr_slingshot"
		and not ov.compass_hold_button.visible
		and not ov.hold_orbit_button.visible
		and ov.compass_next_button.visible
		and ov.compass_next_button.text == "Next Flyby →"
		and ov.flight_status_label.text.contains("Periapsis Slingshot")
		and ov.directive_label.text == "Directive 1/5 · Kerr Slingshot → Starbow Cruise"
		and SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)))

	# Clicking "Next Flyby ->" calls skip_next_leg() -> relativistic_return (card stays tucked by default!).
	ov.compass_next_button.pressed.emit()
	ov.advance(0.016)
	check("Next Flyby -> advances to relativistic_return keeping left card tucked by default",
		mock_ec.skip_next_calls == 1
		and mock_ec.escape_phase == "relativistic_return"
		and not ov.compass_hold_button.visible
		and not ov.card_panel.visible
		and ov.compass_next_button.text == "Next Flyby →"
		and ov.flight_status_label.text.contains("Relativistic Starbow Cruise")
		and ov.directive_label.text == "Directive 1/5 · Starbow Cruise → Saturn Flyby")

	# Opening Briefing manually during Starbow, then advancing to Saturn still auto-tucks the card for close planet flyby!
	ov.briefing_toggle_button.pressed.emit()
	await process_frame
	check("Manual Briefing opens card during Starbow cruise", ov.card_panel.visible)
	ov.compass_next_button.pressed.emit()
	ov.advance(0.016)
	check("Advancing to Saturn ring flyby auto-tucks even manually opened Briefing card and keeps top directive",
		mock_ec.skip_next_calls == 2
		and mock_ec.escape_phase == "solar_flyby"
		and not ov.compass_hold_button.visible
		and not ov.card_panel.visible
		and ov.compass_panel.visible
		and ov.compass_next_button.text == "Next Flyby →"
		and ov.flight_status_label.text.contains("Saturn Ring Flyby")
		and ov.directive_label.text == "Directive 1/5 · Saturn Ring Flyby → Inner Sol"
		and SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)))

	# Unclipped directive check during live solar_flyby at 1280x720 and 1440x900.
	for vp: Vector2 in [Vector2(1280, 720), Vector2(1440, 900)]:
		ov.layout_for(vp, 56.0)
		await process_frame
		var fnt: Font = ov.directive_label.get_theme_font("font")
		var tw: float = fnt.get_string_size(ov.directive_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x if fnt != null else 180.0
		check("Live Saturn flyby directive unclipped at %dx%d (w=%.0f >= tw=%.0f)" % [int(vp.x), int(vp.y), ov.directive_label.size.x, tw],
			ov.directive_label.custom_minimum_size.x >= 340.0 and ov.directive_label.size.x >= tw)

	# Non-stop glide past Saturn toward Earth updates status/directive dynamically and exposes Arrive Earth ->.
	mock_ec.current_leg = "earth"
	ov.advance(0.016)
	check("Inner Solar System glide toward Earth updates directive to Braking into Earth Orbit with Arrive Earth ->",
		ov.flight_status_label.text.contains("Braking for Earth")
		and ov.directive_label.text == "Directive 1/5 · Braking into Earth Orbit"
		and ov.compass_next_button.text == "Arrive Earth →")

	# Clicking "Arrive Earth ->" completes escape flight, opens Stage 2 slim card (with streaming & Earth hail quote), and hides flight buttons!
	ov.compass_next_button.pressed.emit()
	ov.advance(0.016)
	check("Arrive Earth -> completes flight, opens Stage 2 card streaming cleanly, and hides flight buttons",
		mock_ec.is_complete()
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_2
		and ov.card_panel.visible
		and ov.quote_panel.visible
		and ov.is_body_streaming()
		and not ov.flight_status_label.visible
		and not ov.compass_pause_button.visible
		and not ov.compass_hold_button.visible
		and not ov.compass_next_button.visible
		and ov.directive_label.text.contains("Hail Earth on Comms [2]"))

	# Legacy controller fallback (no status_line / no toggle_hold_orbit / no trigger_slingshot).
	var legacy_ec := LegacyMockEscapeController.new()
	mock_demo.escape_controller = legacy_ec
	ov.set_enabled(true, false)
	ov.advance(0.016)
	check("Legacy kerr_escape controller uses fallback status_line, set_hold_orbit, and skip_next_leg",
		ov.hold_orbit_button.visible
		and ov.next_flyby_button.text == "Fire Slingshot →"
		and ov.flight_status_label.text.contains("Kerr Orbit"))
	ov.hold_orbit_button.pressed.emit()
	check("Legacy controller Hold Kerr Orbit falls back cleanly to set_hold_orbit",
		legacy_ec.hold_orbit and ov.hold_orbit_button.text == "Resume Slingshot Count")
	ov.next_flyby_button.pressed.emit()
	check("Legacy controller Fire Slingshot -> falls back cleanly to skip_next_leg",
		legacy_ec.skip_next_calls == 1 and legacy_ec.escape_phase == "relativistic_return")

	# Leaving Stage 1 via Acknowledge while escape_controller is active settles in Earth orbit cleanly.
	var ack_ec := MockEscapeController.new()
	mock_demo.escape_controller = ack_ec
	ov.set_enabled(true, false)
	ov.advance(0.016)
	ov.ack_button.pressed.emit()
	check("Stage 1 Acknowledge while escape_controller is active calls skip_to_earth_orbit() for Stage 2 Earth orbit",
		ack_ec.skip_to_earth_calls == 1
		and ack_ec.is_complete()
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_2)

	# Leaving Stage 1 via Open Archive [Y] settles escape_controller cleanly in Earth orbit.
	var arch_ec := MockEscapeController.new()
	mock_demo.escape_controller = arch_ec
	ov.set_enabled(true, false)
	ov.advance(0.016)
	ov.primary_action_button.pressed.emit()
	check("Stage 1 Open Archive [Y] settles escape_controller via skip_to_earth_orbit() into Stage 2",
		arch_ec.skip_to_earth_calls == 1
		and arch_ec.is_complete()
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_2)

	# Leaving Stage 1 via Open Comms [2] settles escape_controller cleanly in Earth orbit.
	var comms_ec := MockEscapeController.new()
	mock_demo.escape_controller = comms_ec
	ov.set_enabled(true, false)
	ov.advance(0.016)
	ov.record_event("open_comms")
	check("Stage 1 Open Comms [2] settles escape_controller via skip_to_earth_orbit() into Stage 3",
		comms_ec.skip_to_earth_calls == 1
		and comms_ec.is_complete()
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_3)

	# Skip intro calls escape_controller.skip_to_earth_orbit() when escape_controller is active!
	var skip_ec := MockEscapeController.new()
	mock_demo.escape_controller = skip_ec
	ov.set_enabled(true, false)
	ov.advance(0.016)
	ov.compass_skip_button.pressed.emit()
	check("Skip intro invokes escape_controller.skip_to_earth_orbit() and jumps to Stage 6 Compass",
		skip_ec.skip_to_earth_calls == 1
		and skip_ec.is_complete()
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_6)

	ov.queue_free()
	mock_consoles.queue_free()
	mock_demo.queue_free()
	await process_frame


func _word_count(s: String) -> int:
	var words := 0
	for tok in s.strip_edges().split(" ", false):
		if not tok.strip_edges().is_empty():
			words += 1
	return words


func _open_quiet_event(deck: VoyageEventDeck, demo: Node) -> Dictionary:
	if deck.has_method("is_alert_active") and bool(deck.call("is_alert_active")):
		deck.call("open_pending_alert")
		demo._process(0.05)
	return deck.get_active_event()


func _advance_demo(demo: Node, seconds: float, step_dt := 0.5) -> void:
	var rem := seconds
	while rem > 0.0:
		var dt := minf(step_dt, rem)
		demo._process(dt)
		rem -= dt


func test_quiet_stretch_backstory_and_auto_hold() -> void:
	TitleScreen.chosen_opening_mode = "emergence"
	var demo: Node = await new_demo({"from_menu": true, "opening_mode": "emergence"})
	var c: ShipConsoles = demo.consoles
	var ov: SpirePrologueOverlay = c.spire_prologue
	var deck: VoyageEventDeck = c.voyage_event_deck
	var ec := MockShipEscapeController.new()
	demo.escape_controller = ec
	demo._process(0.05)
	await process_frame

	check("Active Stage-1 escape flight hides ResourceTopBar, switches StrategyDock to 5-icon flight mode, tucks left card, and delays quiet alerts (< 14 s)",
		not c.resource_top_bar.visible
		and demo.ship_hud.inline_partner_width == 0.0
		and c.strategy_dock.intro_flight_mode
		and c.strategy_dock.visible_button_count() == 5
		and not ov.card_panel.visible
		and deck.get_event_log().is_empty()
		and not ec.paused)

	# (a) Quiet Stretch 0: dwelling >= 14.0 s in kerr_orbit dispatches concise alert_first "Ergosphere Horizon Lock".
	_advance_demo(demo, 14.5)
	await process_frame
	var log0: Array = deck.get_event_log()
	var ev0_raw: Dictionary = log0[0] if not log0.is_empty() else {}
	var ev0_alert_ok := (not deck.has_method("is_alert_active")) or (bool(deck.call("is_alert_active")) and not deck.is_card_open() and not ec.paused)
	var ev0: Dictionary = _open_quiet_event(deck, demo)
	await process_frame
	var ev0_text := str(ev0.get("title", "")) + "\n" + str(ev0.get("summary", ""))
	for r_var in ev0.get("reactions", []):
		if r_var is Dictionary:
			ev0_text += "\n" + str((r_var as Dictionary).get("line", ""))
	check("Kerr orbit dwell >= 14 s dispatches concise alert_first 'Ergosphere Horizon Lock' (D-67/D-68 clean) and pauses when opened",
		ev0_alert_ok
		and bool(ev0_raw.get("alert_first", false))
		and str(ev0.get("title", "")) == "Ergosphere Horizon Lock"
		and _word_count(str(ev0.get("summary", ""))) < 45
		and (ev0.get("reactions", []) as Array).size() == 2
		and (ev0.get("choices", []) as Array).size() == 2
		and SpirePrologueOverlay.is_in_world_clean(ev0_text)
		and deck.is_card_open()
		and ec.paused)
	deck.select_choice("hold_course_slingshot")
	demo._process(0.05)
	await process_frame
	check("Choosing Hold Course for Slingshot closes card and resumes flight",
		not deck.is_card_open() and not ec.paused)

	# (b) Quiet Stretch 1: relativistic_return waits >= 14.0 s before dispatching "Four Years on the Sol Clock".
	ec.escape_phase = "relativistic_return"
	_advance_demo(demo, 4.0)
	await process_frame
	check("Starbow cruise stays quiet before 14 s dwell", deck.get_event_log().size() == 1 and not deck.is_card_open())
	_advance_demo(demo, 11.0)
	await process_frame
	var ev1_raw: Dictionary = deck.get_event_log()[0] if not deck.get_event_log().is_empty() else {}
	var ev1: Dictionary = _open_quiet_event(deck, demo)
	await process_frame
	var ev1_text := str(ev1.get("title", "")) + "\n" + str(ev1.get("summary", ""))
	for r_var in ev1.get("reactions", []):
		if r_var is Dictionary:
			ev1_text += "\n" + str((r_var as Dictionary).get("line", ""))
	check("Quiet Stretch 1 (relativistic_return >= 14 s) dispatches concise alert_first 'Four Years on the Sol Clock' (D-67/D-68 clean)",
		deck.visible and deck.is_card_open()
		and bool(ev1_raw.get("alert_first", false))
		and not ov.card_panel.visible
		and str(ev1.get("title", "")) == "Four Years on the Sol Clock"
		and _word_count(str(ev1.get("summary", ""))) < 45
		and (ev1.get("reactions", []) as Array).size() == 2
		and (ev1.get("choices", []) as Array).size() == 2
		and SpirePrologueOverlay.is_in_world_clean(ev1_text)
		and ec.paused)

	# Selecting "Inspect Crew Watch [C] ->" opens Crew and keeps flight paused; leaving resumes!
	deck.select_choice("inspect_crew_watch")
	demo._process(0.05)
	await process_frame
	check("Choosing Inspect Crew Watch [C] opens Crew and keeps escape_controller paused while reading",
		not deck.is_card_open()
		and c.focused == "crew"
		and ec.paused
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_1)
	c.leave()
	demo._process(0.05)
	await process_frame
	check("Closing Crew unpauses escape_controller cleanly",
		c.focused == "" and not ec.paused and not ov.card_panel.visible)

	# (c) Spectacle 2a: "solar_flyby" at "saturn" NEVER fires dispatches even after 20 s!
	ec.escape_phase = "solar_flyby"
	ec.mock_leg = "saturn"
	var log_before_saturn := deck.get_event_log().size()
	_advance_demo(demo, 20.0)
	await process_frame
	check("Saturn close flyby dispatches 0 events, keeps card tucked, and keeps flight unpaused",
		deck.get_event_log().size() == log_before_saturn
		and not ov.card_panel.visible
		and ov.compass_panel.visible
		and ov.directive_label.text == "Directive 1/5 · Saturn Ring Flyby → Inner Sol"
		and not deck.is_card_open()
		and not ec.paused)

	# (d) Quiet outer-system stretch (Saturn -> Jupiter): waits >= 10 s then dispatches "The Town Behind the Wall".
	ec.mock_leg = "quiet_outer"
	_advance_demo(demo, 3.0)
	await process_frame
	check("Outer Sol coast stays quiet before 10 s dwell", deck.get_event_log().size() == log_before_saturn)
	_advance_demo(demo, 8.0)
	await process_frame
	var ev_mid_raw: Dictionary = deck.get_event_log()[0] if not deck.get_event_log().is_empty() else {}
	var ev_mid: Dictionary = _open_quiet_event(deck, demo)
	await process_frame
	check("Quiet stretch between Saturn & Jupiter (>= 10 s) dispatches concise alert_first 'The Town Behind the Wall'",
		not ov.card_panel.visible
		and deck.is_card_open()
		and bool(ev_mid_raw.get("alert_first", false))
		and str(ev_mid.get("title", "")) == "The Town Behind the Wall"
		and _word_count(str(ev_mid.get("summary", ""))) < 45
		and (ev_mid.get("reactions", []) as Array).size() == 2
		and SpirePrologueOverlay.is_in_world_clean(str(ev_mid.get("title", "")) + "\n" + str(ev_mid.get("summary", "")))
		and ec.paused)
	deck.select_choice("inspect_commons_town")
	demo._process(0.05)
	await process_frame
	check("Choosing Inspect Commons Town [G] opens TownCouncilPanel and holds flight",
		c.focused == "town" and c.town_council != null and c.town_council.visible and ec.paused)
	c.leave()
	demo._process(0.05)
	await process_frame
	check("Closing Commons Town unpauses flight cleanly", c.focused == "" and not ec.paused)

	# (e) Spectacles 2b & 2c: Jupiter and Mars close passes dispatch 0 events even after 15 s!
	var log_before_jm := deck.get_event_log().size()
	ec.mock_leg = "jupiter"
	_advance_demo(demo, 15.0)
	await process_frame
	check("Jupiter close flyby dispatches 0 events and keeps Jupiter directive",
		deck.get_event_log().size() == log_before_jm and not ov.card_panel.visible and ov.directive_label.text.contains("Jupiter Flyby") and not ec.paused)
	ec.mock_leg = "mars"
	_advance_demo(demo, 15.0)
	await process_frame
	check("Mars close flyby dispatches 0 events and keeps Mars directive",
		deck.get_event_log().size() == log_before_jm and not ov.card_panel.visible and ov.directive_label.text.contains("Mars Flyby") and not ec.paused)

	# (f) Quiet Stretch 4: inner Sol ("earth") waits >= 8 s then dispatches "Sol Carrier Locked".
	ec.mock_leg = "earth"
	_advance_demo(demo, 2.0)
	await process_frame
	check("Inner Sol coast stays quiet before 8 s dwell", deck.get_event_log().size() == log_before_jm)
	_advance_demo(demo, 7.0)
	await process_frame
	var ev2_raw: Dictionary = deck.get_event_log()[0] if not deck.get_event_log().is_empty() else {}
	var ev2: Dictionary = _open_quiet_event(deck, demo)
	await process_frame
	var ev2_text := str(ev2.get("title", "")) + "\n" + str(ev2.get("summary", ""))
	for r_var in ev2.get("reactions", []):
		if r_var is Dictionary:
			ev2_text += "\n" + str((r_var as Dictionary).get("line", ""))
	check("Quiet Stretch 4 (inner Sol >= 8 s) dispatches concise alert_first 'Sol Carrier Locked' (D-67/D-68 clean)",
		not ov.card_panel.visible
		and deck.visible and deck.is_card_open()
		and bool(ev2_raw.get("alert_first", false))
		and str(ev2.get("title", "")) == "Sol Carrier Locked"
		and _word_count(str(ev2.get("summary", ""))) < 45
		and (ev2.get("reactions", []) as Array).size() == 2
		and SpirePrologueOverlay.is_in_world_clean(ev2_text)
		and ec.paused)
	deck.select_choice("brake_earth_orbit")
	demo._process(0.05)
	await process_frame
	check("Dismissing Sol Carrier Locked resumes braking into Earth orbit",
		not deck.is_card_open() and not ec.paused)

	# Completing escape unveils full 11-icon StrategyDock, ResourceTopBar, and Stage 2 card!
	ec.active = false
	ec.complete = true
	ec.escape_phase = "complete"
	demo._process(0.05)
	await process_frame
	check("Earth arrival unveils ResourceTopBar, full 11-icon StrategyDock, and Stage 2 card",
		c.resource_top_bar.visible
		and not c.strategy_dock.intro_flight_mode
		and c.strategy_dock.visible_button_count() == 11
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_2
		and ov.card_panel.visible)

	demo.queue_free()
	await process_frame


func test_title_screen_opening_toggle() -> void:
	var dir := ProjectSettings.globalize_path("res://.godot/tmp/test_spire_prologue_title")
	DirAccess.make_dir_recursive_absolute(dir)
	var t := TitleScreen.new({"sky": false, "settings_dir": dir})
	root.add_child(t)
	await process_frame
	await process_frame

	check("TitleScreen preserves all 6 original menu button keys",
		t.buttons.keys() == ["ship", "guided", "map", "settings", "credits", "quit"])
	check("TitleScreen defaults to Opening: Ergosphere emergence",
		t.selected_opening_mode() == "emergence"
		and TitleScreen.chosen_opening_mode == "emergence"
		and t.opening_buttons.has("emergence")
		and t.opening_buttons.has("direct")
		and (t.opening_buttons["emergence"] as Button).text == "Opening: Ergosphere emergence"
		and (t.opening_buttons["direct"] as Button).text == "Opening: Direct bridge readiness")

	var seen := []
	t.opening_mode_changed.connect(func(m: String) -> void: seen.append(m))
	(t.opening_buttons["direct"] as Button).pressed.emit()
	check("TitleScreen toggles to Opening: Direct bridge readiness",
		t.selected_opening_mode() == "direct"
		and TitleScreen.chosen_opening_mode == "direct"
		and seen == ["direct"]
		and (t.opening_buttons["direct"] as Button).theme_type_variation == "HUDSelected")

	# Reset back to emergence for subsequent tests.
	(t.opening_buttons["emergence"] as Button).pressed.emit()
	check("TitleScreen toggles back to Opening: Ergosphere emergence",
		t.selected_opening_mode() == "emergence" and TitleScreen.chosen_opening_mode == "emergence")

	var opening_copy: String = (t.opening_buttons["emergence"] as Button).text + " " + (t.opening_buttons["direct"] as Button).text + " " + t.opening_note.text
	check("TitleScreen opening toggle copy is 100%% D-67/D-68 clean",
		SpirePrologueOverlay.is_in_world_clean(opening_copy))

	# Opening Settings hides opening_box and closing restores it.
	t.buttons["settings"].pressed.emit()
	await process_frame
	check("TitleScreen Settings panel hides opening selector cleanly", not t.opening_box.visible)
	t.close_panels()
	await process_frame
	check("TitleScreen closing Settings restores opening selector cleanly", t.opening_box.visible)

	t.queue_free()
	await process_frame


func test_ship_consoles_six_stage_walkthrough() -> void:
	# 1. Regression safety: automated CLI launch (no from_menu / prologue) stays quiet & hidden.
	var cli_demo: Node = await new_demo({"from_menu": false})
	check("CLI headless launch keeps SpirePrologueOverlay quiet/hidden for smoke & audit harnesses",
		cli_demo.consoles.spire_prologue != null
		and not cli_demo.consoles.spire_prologue.enabled
		and not cli_demo.consoles.spire_prologue.visible)
	cli_demo.queue_free()
	await process_frame

	# 2. Direct bridge readiness launch starts straight in Stage 6 compact compass (no card).
	var direct_demo: Node = await new_demo({"from_menu": true, "opening_mode": "direct"})
	var d_ov: SpirePrologueOverlay = direct_demo.consoles.spire_prologue
	check("Direct bridge readiness starts in Stage 6 collapsed idle chip with emergence card hidden",
		d_ov.enabled and d_ov.visible
		and d_ov.current_stage_id() == SpirePrologueOverlay.STAGE_6
		and d_ov.compass_panel.visible and d_ov.compass_collapsed and not d_ov.card_panel.visible)
	direct_demo.queue_free()
	await process_frame

	# 3. Full interactive New game Ergosphere Emergence 6-stage walkthrough!
	TitleScreen.chosen_opening_mode = "emergence"
	var demo: Node = await new_demo({"from_menu": true, "opening_mode": "emergence"})
	var c: ShipConsoles = demo.consoles
	var dock: StrategyDock = c.strategy_dock
	var ov: SpirePrologueOverlay = c.spire_prologue

	check("New game launches at Stage 1 Ergosphere Emergence with unified flight compass, tucked card, hidden ResourceTopBar, and 5-icon flight dock",
		ov.enabled and ov.visible
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_1
		and ov.compass_panel.visible and not ov.card_panel.visible
		and ov.compass_pause_button.visible and ov.briefing_toggle_button.visible
		and not c.resource_top_bar.visible
		and dock.intro_flight_mode and dock.visible_button_count() == 5
		and ov.presence_view.presence_state == "the_spire")
	# Opening Briefing on demand lays out the slim 340 px Emergence Card cleanly above bottom StrategyDock.
	ov.briefing_toggle_button.pressed.emit()
	demo._process(0.05)
	await process_frame
	ov._layout_current()
	await process_frame
	var card_bottom: float = ov.card_panel.position.y + ov.card_panel.size.y
	var dock_top: float = dock.frame.position.y
	check("On-demand Briefing card stays clear of StrategyDock (card_bottom=%.0f <= dock_top=%.0f)" % [card_bottom, dock_top],
		ov.card_panel.visible and dock_top > 0.0 and card_bottom <= dock_top + 2.0)

	# Bottom hint toast suppressed during opening AND never overlaps StrategyDock when shown!
	check("Redundant ShipConsoles.HINT toast suppressed while SpirePrologueOverlay guides opening",
		not demo.ship_hud.hint.visible)
	demo.ship_hud.show_hint("Bridge tactical notice: solar optical corridor aligned.")
	demo._process(0.016)
	await process_frame
	var hint_rect: Rect2 = demo.ship_hud.hint.get_global_rect()
	var dock_rect: Rect2 = dock.frame.get_global_rect()
	check("Visible ShipHud hint toast sits cleanly above StrategyDock with zero intersection",
		demo.ship_hud.hint.visible and not hint_rect.intersects(dock_rect) and hint_rect.end.y <= dock_rect.position.y + 0.5)
	demo.ship_hud.hint.visible = false

	# Stage 1 -> Stage 2 via Acknowledge button on Emergence Card.
	ov.ack_button.pressed.emit()
	demo._process(0.05)
	check("Stage 1 Acknowledge advances to Stage 2 Earth Hail Comms [2] with canonical hail quote",
		ov.current_stage_id() == SpirePrologueOverlay.STAGE_2
		and ov.quote_body.text.contains("Welcome back. We lost contact four years ago.")
		and ov.card_body.text.contains("100,000"))

	# Stage 2 -> Stage 3 via 1-click "Open Comms [2] ->" button right on the Emergence Card!
	ov.primary_action_button.pressed.emit()
	demo._process(0.05)
	check("Stage 2 1-click button opens Comms [2] in 0 ms, tucks card while console open, and advances to Stage 3",
		c.focused == "comms" and c.panel.visible
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_3
		and ov.compass_panel.visible and not ov.card_panel.visible)

	# Leaving Comms brings Stage 3 Emergence Card back smoothly.
	c.leave()
	demo._process(0.05)
	check("Leaving Comms restores Stage 3 Meet Crew & Town card over 3D Bridge",
		c.focused == "" and ov.card_panel.visible and ov.current_stage_id() == SpirePrologueOverlay.STAGE_3)

	# Stage 3 -> Stage 4 via 1-click "Open Town [G] ->" button on the Emergence Card!
	ov.primary_action_button.pressed.emit()
	demo._process(0.05)
	check("Stage 3 1-click button opens TownCouncilPanel in 0 ms and advances to Stage 4 Telescope [T]",
		c.focused == "town" and c.town_council != null and c.town_council.visible
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_4)
	c.leave()
	demo._process(0.05)

	# Stage 4 -> Stage 5 via Telescope [T] / ObservationPanel sky survey & Examine on Star Chart!
	var obs := ObsPanel.new()
	root.add_child(obs)
	c.connect_observation_panel(obs)
	obs.open_sky_survey("sweep_1hr")
	obs.dwell_deep_button.pressed.emit()
	demo._process(0.05)
	check("Stage 4 Telescope Sky Survey dwell advances to Stage 5 Navigation [M] Commit",
		ov.current_stage_id() == SpirePrologueOverlay.STAGE_5
		and ov.directive_label.text.contains("Navigation [M]"))
	obs.queue_free()
	await process_frame

	# Stage 5 -> Stage 6 In-Transit via opening Navigation & committing a journey!
	ov.primary_action_button.pressed.emit()
	demo._process(0.05)
	check("Stage 5 1-click button opens Navigation [M] in 0 ms", c.focused == "navigation")
	check("Select Barnard's Star on Navigation", c.use("navigation", "select", "Gaia DR3 4472832130942575872"))
	c.leave()
	demo.live_journey = true
	demo._process(0.05)
	check("Journey commit transitions to Stage 6 Campaign Compass (Crossing under way)",
		ov.current_stage_id() == SpirePrologueOverlay.STAGE_6
		and not ov.is_intro_active()
		and ov.in_transit
		and ov.directive_label.text.contains("Crossing under way")
		and not ov.card_panel.visible)

	# Stage 6 Arrival -> highlights Contact [X]!
	demo.live_journey = false
	demo._process(0.05)
	check("Arrival at destination updates Stage 6 Compass to highlight Contact [X]",
		ov.just_arrived and ov.directive_label.text.contains("Contact [X]")
		and ov.compass_action_button.text.contains("Contact [X]"))

	# Opening Contact [X] & discovering a blueprint -> highlights Town [G] Fabrication Bay!
	ov.compass_action_button.pressed.emit()
	demo._process(0.05)
	check("Compass 1-click opens ContactConsole [X] and clears just_arrived",
		c.focused == "contact" and c.contact_console != null and c.contact_console.visible and not ov.just_arrived)
	# Clicking a retired mock action at a planned target cannot grant science.
	c.contact_console.run_biosphere_spectroscopy()
	check("No discovery from merely planning a route", not ov.has_unfabricated_blueprint)
	# Isolate the compass handler here. The real reply and registry are checked
	# end to end in test_arrival_flight.gd.
	c.contact_console.blueprint_discovered.emit({"id":"bp_phased_array_1km2"})
	c.leave()
	demo._process(0.05)
	check("Blueprint discovered in ContactConsole updates Stage 6 Compass to Town [G] Fabrication Bay",
		ov.has_unfabricated_blueprint and ov.directive_label.text.contains("Fabrication Bay"))

	# Fabricating blueprint in Town [G] -> returns Compass to Ready at orbital stand-off!
	ov.compass_action_button.pressed.emit()
	demo._process(0.05)
	check("Compass 1-click opens Town [G] Fabrication Bay", c.focused == "town" and c.town_council.visible)
	check("Fabricating blueprint clears schematic alert, sets Compass to Ready at orbital stand-off, and collapses idle chip",
		c.town_council.fabricate_blueprint("bp_phased_array_1km2")
		and not ov.has_unfabricated_blueprint
		and ov.compass_collapsed
		and ov.directive_label.text.contains("Ready at orbital stand-off"))

	# Skip intro test from a fresh emergence ship.
	demo.queue_free()
	await process_frame
	var skip_demo: Node = await new_demo({"from_menu": true, "opening_mode": "emergence"})
	var s_ov: SpirePrologueOverlay = skip_demo.consoles.spire_prologue
	s_ov.card_skip_button.pressed.emit()
	skip_demo._process(0.05)
	check("Skip intro button on Emergence Card jumps straight to Stage 6 Compass",
		s_ov.current_stage_id() == SpirePrologueOverlay.STAGE_6 and not s_ov.card_panel.visible and s_ov.compass_panel.visible)
	skip_demo.queue_free()
	await process_frame


func test_cross_slice_integration_hooks() -> void:
	var demo: Node = await new_demo({"from_menu": true, "opening_mode": "direct"})
	var c: ShipConsoles = demo.consoles
	var deck: VoyageEventDeck = c.voyage_event_deck

	# Hook A: Opening Crew in strategy mode defaults CrewConsole to "decisions" (Situation -> Portrait Assignment).
	var initial_orders: Array = demo.journey_sim.civic.get("events",{}).get("pending",[])
	check("The deck starts with only actual ship orders and no invented pop-ups",
		deck != null and deck.get_parent() == c.panel_layer and not deck.is_card_open()
		and deck.get_event_log().size() == initial_orders.size()
		and deck.get_event_log().all(func(e):return e.has("order_id"))
		and deck.visible == (not initial_orders.is_empty()))
	check("Opening Crew via strategy dock opens CrewConsole on 'decisions' view",
		c.open_strategy_station("crew")
		and c.crew_console != null
		and c.crew_console.active_view == "decisions")
	c.leave()
	demo._process(0.05)

	# Hook B: ObservationPanel sky survey dwell announces Biosignature discovery on VoyageEventDeck with crew reactions,
	# pauses ship time, and routes choice_selected follow-up cleanly.
	var obs := ObsPanel.new()
	root.add_child(obs)
	c.connect_observation_panel(obs)
	obs.open_sky_survey("sweep_1hr")
	obs.dwell_deep_button.pressed.emit()
	demo._process(0.05)
	var active_ev: Dictionary = deck.get_active_event()
	check("Hook B: Sky survey dwell triggers Biosignature discovery card with >=2 crew reactions & pauses time",
		deck.visible and deck.is_card_open()
		and str(active_ev.get("badge_kind", "")) == "biosignature"
		and (active_ev.get("reactions", []) as Array).size() >= 2
		and demo.is_time_paused())
	# Pick the focus_star follow-up choice to verify routing -> Navigation & time resume.
	var focus_choice_id := ""
	for ch_var in active_ev.get("choices", []):
		if ch_var is Dictionary and str((ch_var as Dictionary).get("follow_up_action", "")).begins_with("focus_star:"):
			focus_choice_id = str((ch_var as Dictionary).get("id", ""))
			break
	if focus_choice_id.is_empty() and not (active_ev.get("choices", []) as Array).is_empty():
		focus_choice_id = str(((active_ev.get("choices", []) as Array)[0] as Dictionary).get("id", ""))
	deck.select_choice(focus_choice_id)
	demo._process(0.05)
	check("Hook B: Selecting focus_star choice closes event card, resumes time, and opens Navigation",
		not deck.is_card_open() and not demo.is_time_paused() and c.focused == "navigation")
	obs.queue_free()
	await process_frame

	# Hook C: A renderer transition alone must never invent a local carrier or
	# issue an orbital order for a merely planned star.
	var cc := c._ensure_contact_console()
	check("Hook C: ContactConsole starts in Earth-Orbit Standby before non-Sol arrival",
		not cc.has_active_alien_target)
	check("Hook C: Select Barnard's Star for interstellar leg",
		c.use("navigation", "select", "Gaia DR3 4472832130942575872") and demo.journey_map.tick())
	c.leave()
	demo.live_journey = true
	demo._process(0.05)
	demo.live_journey = false
	demo._process(0.05)
	var saw_arrival_event := false
	for ev: Dictionary in deck.get_event_log():
		if str(ev.get("template_id", "")) == "disc_orbital_arrival":
			saw_arrival_event = true
			break
	check("Hook C: planning Barnard without travelling gives no carrier and no arrival",
		not cc.has_active_alien_target and not saw_arrival_event
		and not cc.flight.send_button.visible and not cc.flight.decode_button.visible)

	demo.queue_free()
	await process_frame
