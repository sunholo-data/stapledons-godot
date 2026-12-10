extends SceneTree
## Wave 10 Slice 6 (W10-UX): Draggable & Minimizable Non-Obscuring Windows,
## Icon-First 4-Bay StrategyDock & Hover Popups, CK3/Civ ResourceTopBar,
## Choice-First GalaxyMap, and Top-Right "AI live" -> Speak to the Spire.
## Run: make movable-icons-hud-test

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


func _new_demo(opts := {}) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	var o := {
		"stars": false,
		"background": false,
		"live_start": true,
		"sky_state": "rest",
		"from_menu": true,
		"opening_mode": "emergence",
		"sound": false,
		"settings_dir": "user://test_movable_icons_hud",
	}
	o.merge(opts, true)
	DirAccess.make_dir_recursive_absolute("user://test_movable_icons_hud")
	demo.setup_options = o
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)
	return demo


func _run() -> void:
	await test_console_icons_and_strategy_dock()
	await test_resource_top_bar_live_and_routing()
	await test_ai_indicator_spire_speak()
	await test_movable_windows_and_spire_directive()
	await test_galaxy_map_choice_first_and_movable_subpanels()
	print("movable-icons-hud: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_console_icons_and_strategy_dock() -> void:
	var required_icons := [
		"telescope", "navigation", "town", "crew", "comms", "contact", "archive", "voyage",
		"deck", "pace_play", "pace_pause", "fast_pace",
		"mass", "citizens", "biodome", "power", "compute", "earth_link",
		"spire_speak", "minimize", "restore", "info", "help",
	]
	var all_present := true
	for icon_id: String in required_icons:
		if not ConsoleIcons.NAMES.has(icon_id):
			all_present = false
	check("ConsoleIcons.NAMES registers all 23 required command/resource/chrome glyphs", all_present)

	var demo: Node = await _new_demo()
	var dock: StrategyDock = demo.consoles.strategy_dock
	check("StrategyDock has 4 bays and 11 buttons", dock != null and dock.bays.size() == 4 and dock.buttons.size() == 11)

	var empty_text_count := 0
	var glyph_count := 0
	var tips_ok := true
	for id: String in dock.buttons:
		var b: Button = dock.button(id)
		var g: ConsoleIcons.Glyph = dock.glyph(id)
		if id != "fast_pace" and b.text == "":
			empty_text_count += 1
		if g != null and b.is_ancestor_of(g):
			glyph_count += 1
		if b.tooltip_text.is_empty():
			tips_ok = false
	check("StrategyDock uses 10 empty-text icon buttons + 1x/4x fast_pace with 11 ConsoleIcons.Glyph children",
		empty_text_count == 10 and glyph_count == 11 and dock.button("fast_pace").text == "1×" and tips_ok)

	# Hover popup appears on mouse_entered and hides on mouse_exited.
	var tele_btn := dock.button("telescope")
	tele_btn.mouse_entered.emit()
	var pop := ConsoleIcons.hover_popup_for(tele_btn)
	check("ConsoleHoverPopup appears on mouse_entered with title, [T] hotkey & description",
		pop != null and pop.visible
		and pop.title_label.text.contains("Sky Survey")
		and pop.hotkey_label.text == "[T]"
		and not pop.desc_label.text.is_empty())
	tele_btn.mouse_exited.emit()
	check("ConsoleHoverPopup hides cleanly on mouse_exited", not pop.visible)

	# Active selection brightens glyph color.
	dock.button("voyage").pressed.emit()
	demo._process(0.016)
	check("Active StrategyDock button highlights HUDSelected & tints glyph with OCHRE_LIGHT",
		dock.button("voyage").theme_type_variation == "HUDSelected"
		and dock.glyph("voyage").color == StapledonTheme.OCHRE_LIGHT)
	demo.consoles.leave()

	demo.queue_free()
	await process_frame


func test_resource_top_bar_live_and_routing() -> void:
	var demo: Node = await _new_demo()
	var c: ShipConsoles = demo.consoles
	var bar: ResourceTopBar = c.resource_top_bar
	check("ResourceTopBar mounted on consoles.panel_layer and visible",
		bar != null and bar.get_parent() == c.panel_layer and bar.visible and bar.pills.size() == 6)

	# Non-overlapping with top-left corner buttons, top-center StatusStrip, and top-right AiIndicator.
	var bar_rect := Rect2(bar.position, bar.size)
	var strip_rect := Rect2(demo.ship_hud.strip.position, demo.ship_hud.strip.size)
	var corner_rect := Rect2(demo.ship_hud.corner.position, demo.ship_hud.corner.size)
	check("ResourceTopBar does not overlap top StatusStrip or top-left corner buttons",
		not bar_rect.intersects(strip_rect) and not bar_rect.intersects(corner_rect))

	# Live updates from SimBridge + TownCouncilPanel.
	var tc := c._ensure_town_council()
	tc.population_total = 1142
	tc.bubble_resources["garden"] = 86
	tc.bubble_resources["water"] = 84
	tc.fabricate_blueprint("bp_phased_array_1km2")
	var sample_world := {
		"ledger": {"available_kg": 991.5, "radiated_j": 1.2e16},
		"earth": {"at_home": true, "in_beam": true, "newest_light_year": 0.0},
	}
	bar.refresh_from_sources(sample_world, tc)
	check("ResourceTopBar reflects live reaction mass (991.5 kg), citizens (1,142), biodome (85%), upgrades (1/12), Sol link",
		bar.value_text("mass") == "991.5 kg"
		and bar.value_text("citizens") == "1,142"
		and bar.value_text("biodome") == "85%"
		and bar.value_text("compute") == "1/12"
		and bar.value_text("earth_link").contains("Sol"))

	# Hovering a resource pill displays CK3/Civ breakdown card.
	var mass_pill := bar.pill_button("mass")
	mass_pill.mouse_entered.emit()
	var pop := ConsoleIcons.hover_popup_for(mass_pill)
	check("Hovering ResourceTopBar pill pops up live breakdown card",
		pop != null and pop.visible and pop.title_label.text.contains("Reaction Mass") and pop.desc_label.text.contains("991.5 kg"))
	mass_pill.mouse_exited.emit()

	# Clicking pills routes to owning strategic screens.
	bar.pill_button("citizens").pressed.emit()
	check("Clicking Citizens pill opens Commons Town [G]", c.focused == "town" and c.town_council.visible)
	bar.pill_button("earth_link").pressed.emit()
	check("Clicking Sol Optical Link pill opens Comms [2]", c.focused == "comms" and c.panel.visible)
	bar.pill_button("mass").pressed.emit()
	check("Clicking Reaction Mass pill opens Star Chart [M]", c.focused == "navigation" and demo.navigation_window != null and demo.navigation_window.visible)
	c.leave()

	demo.queue_free()
	await process_frame


func test_ai_indicator_spire_speak() -> void:
	var demo: Node = await _new_demo({"ai": true})
	var c: ShipConsoles = demo.consoles
	# Ensure ai_session is initialized (created on live_start / from_menu).
	if demo.ai_session == null:
		demo.open_chart()
		demo.close_navigation()
		demo._process(0.016)
	var ind: AiIndicator = demo.ai_session.indicator if demo.ai_session != null else null
	check("ShipGeometryDemo hosts AiIndicator bound to Speak to the Spire",
		ind != null and c.bind_ai_indicator_to_spire(ind)
		and ind.button.tooltip_text.contains("Speak to the Spire [4]")
		and ind.button.find_child("SpireSpeakGlyph", true, false) != null)
	check("AiIndicator button click opens Speak to the Spire directly (not AI settings panel)",
		not ind.button.pressed.is_connected(ind.toggle_panel))
	ind.button.pressed.emit()
	await process_frame
	check("Clicking top-right AI badge opens Archive/Spire dialogue immediately with ask_field ready",
		c.focused == "archive" and c.panel.visible and c.ask_field != null
		and c.ask_field.placeholder_text.contains("Spire")
		and (ind.panel == null or not ind.panel.visible))
	c.leave()

	# Top-left AI keys still opens AI settings panel.
	demo.open_ai_keys()
	check("Top-left AI keys button still opens AI settings panel", ind.panel != null and ind.panel.visible)
	ind.panel.visible = false

	# Public open_spire_dialogue() works in 0 ms directly.
	check("ShipConsoles.open_spire_dialogue() opens Spire dialogue in 0 ms",
		c.open_spire_dialogue() and c.focused == "archive" and c.panel.visible and c.ask_field != null)
	c.leave()

	demo.queue_free()
	await process_frame


func test_movable_windows_and_spire_directive() -> void:
	var demo: Node = await _new_demo()
	var c: ShipConsoles = demo.consoles

	# 1. SpirePrologueOverlay: zero "Directive: Directive" bug across all 6 stages + movable & minimizable.
	var ov: SpirePrologueOverlay = c.spire_prologue
	var dup_found := false
	for sid: String in SpirePrologueOverlay.STAGE_ORDER:
		ov.stage = sid
		ov._refresh_view()
		if ov.directive_label.text.to_lower().contains("directive: directive"):
			dup_found = true
	check("SpirePrologueOverlay never emits duplicated 'Directive: Directive' across all 6 stages", not dup_found)
	ov.stage = SpirePrologueOverlay.STAGE_1
	ov._refresh_view()
	ov._refresh_visibility()

	var comp_win: MovableHudWindow = ov.compass_window
	var card_win: MovableHudWindow = ov.card_window
	check("SpirePrologueOverlay attaches MovableHudWindow to both compass_panel and card_panel",
		comp_win != null and card_win != null and comp_win.minimize_button != null and card_win.minimize_button != null)

	var moved_card := card_win.drag_to(Vector2(340.0, 150.0))
	check("Dragging Spire Emergence Card moves it smoothly and marks custom position",
		card_win.has_custom_position and moved_card.distance_to(Vector2(340.0, 150.0)) < 1.0)
	# Viewport clamp check: trying to drag far off-screen keeps >= 48 px inside viewport.
	var clamped_card := card_win.drag_to(Vector2(9999.0, 9999.0))
	var vp_sz := demo.get_viewport().get_visible_rect().size
	check("Viewport clamping prevents dragging window off-screen (>= 48 px reachable)",
		clamped_card.x <= vp_sz.x - 48.0 + 0.5 and clamped_card.y <= vp_sz.y - 48.0 + 0.5)
	card_win.drag_to(Vector2(310.0, 140.0))
	var before_min := ov.card_panel.position
	card_win.minimize_button.pressed.emit()
	check("Clicking [–] minimizes Spire Emergence Card into compact movable pill",
		card_win.is_minimized and not ov.card_panel.visible and card_win.minimized_pill.visible)
	card_win.restore_button.pressed.emit()
	check("Clicking [□] restores Spire Emergence Card to its exact dragged position",
		not card_win.is_minimized and ov.card_panel.visible and not card_win.minimized_pill.visible
		and ov.card_panel.position.distance_to(before_min) < 1.0)

	# 2. TownCouncilPanel movable & minimizable (header_panel + workspace_panel move & minimize together).
	c.open_strategy_station("town")
	await process_frame
	var tc: TownCouncilPanel = c.town_council
	var tc_win: MovableHudWindow = tc.window_ctrl
	var h0 := tc.header_panel.position
	var w0 := tc.workspace_panel.position
	tc_win.drag_by(Vector2(180.0, 60.0))
	check("TownCouncilPanel dragging moves header_panel and workspace_panel together",
		tc.header_panel.position.x > h0.x + 100.0 and tc.workspace_panel.position.x > w0.x + 100.0)
	var tc_dragged := tc.header_panel.position
	tc_win.minimize()
	check("TownCouncilPanel [–] minimizes both panels into compact pill",
		tc_win.is_minimized and not tc.header_panel.visible and not tc.workspace_panel.visible and tc_win.minimized_pill.visible)
	tc_win.restore()
	check("TownCouncilPanel [□] restores both panels to dragged position",
		not tc_win.is_minimized and tc.header_panel.visible and tc.workspace_panel.visible
		and tc.header_panel.position.distance_to(tc_dragged) < 1.0)
	c.leave()

	# 3. ContactConsole movable & minimizable (hindsight_panel + deck_panel together).
	c.open_strategy_station("contact")
	await process_frame
	var cc: ContactConsole = c.contact_console
	var cc_win: MovableHudWindow = cc.window_ctrl
	var ch0 := cc.hindsight_panel.position
	cc_win.drag_by(Vector2(90.0, 50.0))
	check("ContactConsole dragging moves panel cleanly", cc.hindsight_panel.position.y > ch0.y + 20.0)
	cc_win.minimize()
	check("ContactConsole [–] minimizes both strips into compact pill",
		cc_win.is_minimized and not cc.hindsight_panel.visible and not cc.deck_panel.visible and cc_win.minimized_pill.visible)
	cc_win.restore()
	check("ContactConsole [□] restores cleanly", not cc_win.is_minimized and cc.hindsight_panel.visible and cc.deck_panel.visible)
	c.leave()

	# 4. VoyageEventDeck event card movable & minimizable (chrome persists across rebuilds).
	var deck := VoyageEventDeck.new("user://test_movable_icons_hud/events")
	root.add_child(deck)
	await process_frame
	deck.announce_biosignature("CNS5:3627", "Alpha Centauri A", 4.37, 11.2, false)
	var ev_win: MovableHudWindow = deck.card_window
	check("VoyageEventDeck event card is open and has MovableHudWindow attached",
		deck._card_panel.visible and ev_win != null and ev_win.minimize_button != null)
	ev_win.drag_to(Vector2(120.0, 110.0))
	var ev_pos := deck._card_panel.position
	ev_win.minimize()
	check("VoyageEventDeck [–] minimizes event card into compact pill",
		ev_win.is_minimized and not deck._card_panel.visible and ev_win.minimized_pill.visible)
	ev_win.restore()
	check("VoyageEventDeck [□] restores event card to exact dragged position",
		not ev_win.is_minimized and deck._card_panel.visible and deck._card_panel.position.distance_to(ev_pos) < 1.0)
	deck.queue_free()

	# 5. ShipConsoles.panel movable & minimizable.
	c.open_strategy_station("voyage")
	await process_frame
	var p_win: MovableHudWindow = c.panel_window
	p_win.drag_to(Vector2(240.0, 120.0))
	var p_pos := c.panel.position
	p_win.minimize()
	check("ShipConsoles.panel [–] minimizes into compact pill",
		p_win.is_minimized and not c.panel.visible and p_win.minimized_pill.visible)
	p_win.restore()
	check("ShipConsoles.panel [□] restores to exact dragged position",
		not p_win.is_minimized and c.panel.visible and c.panel.position.distance_to(p_pos) < 1.0)
	c.leave()

	demo.queue_free()
	await process_frame


func test_galaxy_map_choice_first_and_movable_subpanels() -> void:
	var demo: Node = await _new_demo()
	var c: ShipConsoles = demo.consoles
	c.open_strategy_station("navigation")
	await process_frame
	var map: GalaxyMap = demo.journey_map
	check("GalaxyMap choice-first hero stats row, prominent Launch CTA, icon toolbar & collapsed engineering drawer exist",
		map != null and map.hero_stats_row.visible
		and map.commit_button.text.contains("Launch Journey")
		and map.commit_button.custom_minimum_size.y >= 44.0
		and map.map_toolbar.visible
		and map.medium_info_button.tooltip_text.contains("Gas density")
		and map.controls_help_button.tooltip_text.contains("Drag chart")
		and not map.engineering_drawer.visible)

	# Select a star and verify Hero Stat Pills update + Launch Journey highlights HUDSelected.
	var a_idx := map.index_of("Gaia DR3 4472832130942575872")
	if a_idx < 0:
		a_idx = 0
	map.select(a_idx)
	map.tick()
	check("Selecting a destination populates Hero Stat Pills & highlights Launch Journey CTA",
		not map.hero_ship_time.text.is_empty() and map.hero_ship_time.text != "-"
		and not map.hero_earth_time.text.is_empty() and map.hero_earth_time.text != "-"
		and not map.hero_mass.text.is_empty() and map.hero_mass.text != "-"
		and not map.commit_button.disabled and map.commit_button.theme_type_variation == "HUDSelected")

	# DisplayBinding audit on Star Inspector panel stays clean!
	var audit_bad := DisplayBinding.audit(map.inspector_panel)
	var allowed_captions := ["Cruise 1 - beta", "  its 1 - beta", "Grains swept (>= 1 um)", "1 - beta"]
	var unexpected := audit_bad.filter(func(l: Label) -> bool: return not (l.text in allowed_captions))
	check("GalaxyMap choice-first Star Inspector passes DisplayBinding.audit with zero hand-set numeric labels",
		unexpected.is_empty())

	# MovableHudWindow on BOTH right Star Inspector AND left Destination Finder.
	var insp_win: MovableHudWindow = map.inspector_window
	var find_win: MovableHudWindow = map.finder_window
	check("GalaxyMap attaches MovableHudWindow to both Star Inspector and Destination Finder",
		insp_win != null and find_win != null)

	var dragged_insp := insp_win.drag_to(Vector2(180.0, 48.0))
	insp_win.minimize()
	check("Star Inspector [–] minimizes so 3D starfield is unobstructed",
		insp_win.is_minimized and not map.inspector_panel.visible and insp_win.minimized_pill.visible)
	insp_win.restore()
	check("Star Inspector [□] restores to exact dragged position",
		not insp_win.is_minimized and map.inspector_panel.visible
		and map.inspector_panel.position.distance_to(dragged_insp) < 1.0)

	map.finder_overlay.visible = true
	var dragged_find := find_win.drag_to(Vector2(260.0, 90.0))
	find_win.minimize()
	check("Destination Finder [–] minimizes into compact movable pill",
		find_win.is_minimized and not map.finder_overlay.visible and find_win.minimized_pill.visible)
	find_win.restore()
	check("Destination Finder [□] restores to exact dragged position",
		not find_win.is_minimized and map.finder_overlay.visible
		and map.finder_overlay.position.distance_to(dragged_find) < 1.0)

	# Engineering drawer toggles cleanly.
	map.engineering_toggle.pressed.emit()
	check("Engineering & ISM Telemetry drawer expands on toggle click", map.engineering_drawer.visible)
	map.engineering_toggle.pressed.emit()
	check("Engineering & ISM Telemetry drawer collapses cleanly", not map.engineering_drawer.visible)

	c.leave()
	demo.queue_free()
	await process_frame
