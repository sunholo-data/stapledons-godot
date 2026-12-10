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


func _run() -> void:
	await test_overlay_standalone_and_voice_cleanliness()
	await test_title_screen_opening_toggle()
	await test_ship_consoles_six_stage_walkthrough()
	await test_cross_slice_integration_hooks()
	print("spire-prologue: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_overlay_standalone_and_voice_cleanliness() -> void:
	var ov := SpirePrologueOverlay.new()
	root.add_child(ov)
	await process_frame
	ov.set_enabled(true, false)
	ov.layout_for(Vector2(1280, 720), 56.0)

	check("standalone overlay starts at Stage 1 Ergosphere Emergence with the_spire presence",
		ov.current_stage_id() == SpirePrologueOverlay.STAGE_1
		and ov.current_stage_number() == 1
		and ov.is_intro_active()
		and ov.presence_view.presence_state == "the_spire"
		and ov.compass_panel.visible
		and ov.card_panel.visible)
	check("Stage 1 copy is 100%% D-67/D-68 in-world clean",
		SpirePrologueOverlay.is_in_world_clean(_collect_visible_copy(ov)))

	# Collapse and expand compass bar pill.
	ov.set_compass_collapsed(true)
	check("compass collapses to compact 1-line pill",
		ov.compass_collapsed and not ov.compass_action_button.visible and ov.collapse_button.text == "+")
	ov.set_compass_collapsed(false)
	check("compass expands back to full directive bar",
		not ov.compass_collapsed and ov.compass_action_button.visible and ov.collapse_button.text == "−")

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
	check("Direct bridge readiness starts in Stage 6 compass with emergence card hidden",
		d_ov.enabled and d_ov.visible
		and d_ov.current_stage_id() == SpirePrologueOverlay.STAGE_6
		and d_ov.compass_panel.visible and not d_ov.card_panel.visible)
	direct_demo.queue_free()
	await process_frame

	# 3. Full interactive New game Ergosphere Emergence 6-stage walkthrough!
	TitleScreen.chosen_opening_mode = "emergence"
	var demo: Node = await new_demo({"from_menu": true, "opening_mode": "emergence"})
	var c: ShipConsoles = demo.consoles
	var dock: StrategyDock = c.strategy_dock
	var ov: SpirePrologueOverlay = c.spire_prologue

	check("New game launches at Stage 1 Ergosphere Emergence with visible compass & card",
		ov.enabled and ov.visible
		and ov.current_stage_id() == SpirePrologueOverlay.STAGE_1
		and ov.compass_panel.visible and ov.card_panel.visible
		and ov.presence_view.presence_state == "the_spire")
	# Non-blocking layout: Emergence Card stays clear of bottom StrategyDock.
	var card_bottom: float = ov.card_panel.position.y + ov.card_panel.size.y
	var dock_top: float = dock.frame.position.y
	check("Emergence Card stays clear of StrategyDock (card_bottom=%.0f <= dock_top=%.0f)" % [card_bottom, dock_top],
		dock_top > 0.0 and card_bottom <= dock_top + 2.0)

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
	c.contact_console.run_biosphere_spectroscopy()
	demo._process(0.05)
	check("Blueprint discovered in ContactConsole updates Stage 6 Compass to Town [G] Fabrication Bay",
		ov.has_unfabricated_blueprint and ov.directive_label.text.contains("Fabrication Bay"))

	# Fabricating blueprint in Town [G] -> returns Compass to Ready at orbital stand-off!
	ov.compass_action_button.pressed.emit()
	demo._process(0.05)
	check("Compass 1-click opens Town [G] Fabrication Bay", c.focused == "town" and c.town_council.visible)
	check("Fabricating blueprint clears schematic alert and sets Compass to Ready at orbital stand-off",
		c.town_council.fabricate_blueprint("bp_phased_array_1km2")
		and not ov.has_unfabricated_blueprint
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
	check("VoyageEventDeck mounted on ShipConsoles and starts unobtrusively hidden with 0 dispatches",
		deck != null and deck.get_parent() == c.panel_layer and not deck.visible and deck.get_event_log().is_empty())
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

	# Hook C: Non-Sol orbital arrival automatically transitions ContactConsole out of Earth-Orbit Standby.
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
	check("Hook C: Non-Sol arrival flips ContactConsole to active orbital target & logs arrival dispatch",
		cc.has_active_alien_target
		and not cc.target_name.is_empty()
		and cc.target_name.to_lower() != "earth"
		and saw_arrival_event)

	demo.queue_free()
	await process_frame
