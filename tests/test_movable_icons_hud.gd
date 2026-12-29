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
	await test_wave10_cross_slice_integration()
	await test_w14_top_bar_no_jam_and_key_metrics()
	await test_w15_always_visible_resources_and_two_way_comms()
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
	check("W13-4 Active intro escape flight starts StrategyDock in 5-icon minimal flight mode",
		dock.intro_flight_mode and dock.visible_button_count() == 5)
	if demo.escape_controller != null:
		demo.escape_controller.skip_to_earth_orbit()
		demo._process(0.016)
		await process_frame
	check("W13-4 Arriving at Earth unveils all 11 StrategyDock campaign buttons",
		not dock.intro_flight_mode and dock.visible_button_count() == 11)
	var headers_hidden := dock.bay_headers.size() == 4
	for bay_id: String in dock.bay_headers:
		if (dock.bay_headers[bay_id] as Control).visible:
			headers_hidden = false
	check("W12-4 StrategyDock hides all 4 BayHeader labels for a sleek single-row icon dock",
		headers_hidden
		and dock.button("telescope").custom_minimum_size == Vector2(38.0, 34.0)
		and dock.button("fast_pace").custom_minimum_size == Vector2(50.0, 34.0)
		and dock.frame.size.y <= 58.0)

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

	# W13-4: Minimal 5-icon flight mode hides Town/Crew, Comms/Archive, and Voyage without dropping keys.
	dock.set_intro_flight_mode(true)
	check("W13-4 StrategyDock intro_flight_mode shrinks to 5 flight buttons while retaining 4 bays & 11 dictionary keys",
		dock.intro_flight_mode
		and dock.bays.size() == 4
		and dock.buttons.size() == 11
		and dock.visible_button_count() == 5
		and not (dock.bays["town_crew"] as Control).visible
		and not (dock.bays["comms_archive"] as Control).visible
		and not dock.button("voyage").visible
		and dock.button("telescope").visible
		and dock.button("navigation").visible
		and dock.button("deck").visible
		and dock.button("pace").visible
		and dock.button("fast_pace").visible)
	dock.set_intro_flight_mode(false)
	check("W13-4 Leaving intro_flight_mode unveils all 11 StrategyDock campaign buttons",
		not dock.intro_flight_mode and dock.visible_button_count() == 11)

	demo.queue_free()
	await process_frame


func test_resource_top_bar_live_and_routing() -> void:
	var demo: Node = await _new_demo()
	var c: ShipConsoles = demo.consoles
	var bar: ResourceTopBar = c.resource_top_bar
	check("W13-4 ResourceTopBar hides during active intro escape flight and clears inline_partner_width",
		bar != null and bar.get_parent() == c.panel_layer and not bar.visible and demo.ship_hud.inline_partner_width == 0.0)
	if demo.escape_controller != null:
		demo.escape_controller.skip_to_earth_orbit()
		demo._process(0.016)
		await process_frame
	check("ResourceTopBar mounted on consoles.panel_layer and visible upon Earth arrival",
		bar != null and bar.get_parent() == c.panel_layer and bar.visible and bar.pills.size() == 6)

	# Non-overlapping with top-left corner buttons, top-center StatusStrip, and top-right AiIndicator.
	check("W12-4/W14-3 ShipHud uses compact '?'/'≡'/'✦' top-left glyph chips (~96 px) and 2-deck instrument StatusStrip",
		demo.ship_hud.help_button.text == "?"
		and demo.menu_button.visible and demo.menu_button.text == "≡"
		and demo.ai_keys_button.visible and demo.ai_keys_button.text == "✦"
		and demo.ship_hud.corner.size.x <= 120.0
		and demo.ship_hud.strip.size.y <= 70.0)
	for vp_sz: Vector2 in [Vector2(1280.0, 720.0), Vector2(1440.0, 900.0), Vector2(1600.0, 900.0)]:
		demo.ship_hud.size = vp_sz
		demo.ship_hud._layout()
		bar.layout_for(demo.ship_hud)
		var b_rect := Rect2(bar.position, bar.size)
		var s_rect := Rect2(demo.ship_hud.strip.position, demo.ship_hud.strip.size)
		var c_rect := Rect2(demo.ship_hud.corner.position, demo.ship_hud.corner.size)
		var ai_rect := Rect2(vp_sz.x - 188.0, 12.0, 176.0, 44.0)
		var expected_y := s_rect.position.y + maxf(0.0, (s_rect.size.y - b_rect.size.y) * 0.5)
		check("W14-3 ResourceTopBar docks inline with 2-deck StatusStrip and clears 204px AI badge gutter at %s (bar=%s strip=%s)" % [vp_sz, b_rect, s_rect],
			bar.is_inline
			and absf(b_rect.position.y - expected_y) <= 1.0
			and b_rect.position.x >= s_rect.end.x + 7.5
			and b_rect.end.x <= vp_sz.x - ResourceTopBar.AI_BADGE_GUTTER + 0.5
			and not b_rect.intersects(s_rect)
			and not b_rect.intersects(c_rect)
			and not b_rect.intersects(ai_rect))
	# Narrow viewport fallback: resets inline partner width and stacks cleanly below without overlap.
	demo.ship_hud.size = Vector2(760.0, 540.0)
	demo.ship_hud._layout()
	bar.layout_for(demo.ship_hud)
	var nb_rect := Rect2(bar.position, bar.size)
	var ns_rect := Rect2(demo.ship_hud.strip.position, demo.ship_hud.strip.size)
	var nc_rect := Rect2(demo.ship_hud.corner.position, demo.ship_hud.corner.size)
	check("W12-4 Narrow viewport falls back cleanly below StatusStrip with zero overlap",
		not bar.is_inline
		and demo.ship_hud.inline_partner_width == 0.0
		and nb_rect.position.y >= maxf(ns_rect.end.y, nc_rect.end.y)
		and not nb_rect.intersects(ns_rect)
		and not nb_rect.intersects(nc_rect))
	demo.ship_hud.size = Vector2(1280.0, 720.0)
	demo.ship_hud._layout()
	bar.layout_for(demo.ship_hud)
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
	if demo.escape_controller != null:
		demo.escape_controller.skip_to_earth_orbit()
		demo._process(0.016)
		await process_frame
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
	var comp_min_btns := 0
	for b in ov.compass_panel.find_children("*", "Button", true, false):
		var bn := (b as Button).name.to_lower()
		var bt := (b as Button).text.strip_edges()
		if bn.contains("minimize") or bn.contains("collapse") or bt in ["-", "−", "–", "▬"]:
			comp_min_btns += 1
	var card_min_btns := 0
	for b in ov.card_panel.find_children("*", "Button", true, false):
		var bn := (b as Button).name.to_lower()
		var bt := (b as Button).text.strip_edges()
		if bn.contains("minimize") or bn.contains("collapse") or bt in ["-", "−", "–", "▬"]:
			card_min_btns += 1
	check("SpirePrologueOverlay attaches MovableHudWindow with exactly 1 minimize button on compass bar and 1 on emergence card",
		comp_win != null and card_win != null and comp_win.minimize_button != null and card_win.minimize_button != null
		and comp_min_btns == 1 and card_min_btns == 1)

	# Directive pill is unclipped at 1280x720 and 1440x900, and bottom hint toast never overlaps StrategyDock.
	ov.layout_for(Vector2(1280, 720), 56.0)
	await process_frame
	var d_font: Font = ov.directive_label.get_theme_font("font")
	var d_text_w: float = d_font.get_string_size(ov.directive_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x if d_font != null else 180.0
	check("Top Directive Compass bar renders Stage 1 directive unclipped (w=%.0f >= text_w=%.0f, min>=340)" % [ov.directive_label.size.x, d_text_w],
		ov.directive_label.custom_minimum_size.x >= 340.0 and ov.directive_label.size.x >= d_text_w and not ov.directive_label.text.contains("Acknowl"))
	demo.ship_hud.show_hint("Watch officer notice: verify optical corridor.")
	demo._process(0.016)
	await process_frame
	var h_rect: Rect2 = demo.ship_hud.hint.get_global_rect()
	var s_rect: Rect2 = c.strategy_dock.frame.get_global_rect()
	check("ShipHud hint toast and bottom StrategyDock have zero bounding-box intersection",
		demo.ship_hud.hint.visible and not h_rect.intersects(s_rect) and h_rect.end.y <= s_rect.position.y + 0.5)
	demo.ship_hud.hint.visible = false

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

	# 3. The live survey replaces both legacy strips. Drag the actual visible panel.
	c.open_strategy_station("contact")
	await process_frame
	var cc: ContactConsole = c.contact_console
	var cc_win: MovableHudWindow = cc.window_ctrl
	var ch0 := cc.flight.position
	cc_win.drag_by(Vector2(90.0, 50.0))
	check("ContactConsole dragging moves panel cleanly", cc.flight.position.y > ch0.y + 20.0 and cc.flight.visible)
	cc_win.minimize()
	check("ContactConsole [–] minimizes both strips into compact pill",
		cc_win.is_minimized and not cc.flight.visible and not cc.hindsight_panel.visible and not cc.deck_panel.visible and cc_win.minimized_pill.visible)
	cc_win.restore()
	check("ContactConsole [□] restores the same survey", not cc_win.is_minimized and cc.flight.visible and cc.flight.position.y > ch0.y + 20.0)
	c.leave()

	# 4. VoyageEventDeck event card movable & minimizable + auto-hiding empty ConsoleDispatchTicker.
	var deck := VoyageEventDeck.new("user://test_movable_icons_hud/events")
	root.add_child(deck)
	await process_frame
	check("W12-4 ConsoleDispatchTicker stays hidden when event log is empty",
		deck._ticker_panel != null and not deck._ticker_panel.visible
		and deck._ticker_library_label != null and not deck._ticker_library_label.visible)
	deck.announce_biosignature("CNS5:3627", "Alpha Centauri A", 4.37, 11.2, false)
	check("W12-4 ConsoleDispatchTicker reveals compactly once a dispatch arrives",
		deck._ticker_panel.visible
		and deck._ticker_panel.custom_minimum_size.x <= 300.0
		and not deck._ticker_library_label.visible)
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
	# A fresh plot requires the helm at rest. The intro commits its own escape.
	var demo: Node = await _new_demo({"opening_mode": "direct"})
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


func test_wave10_cross_slice_integration() -> void:
	# 1. Teardown silence: hover_popup_for(node, false) never creates a CanvasLayer.
	var probe := Button.new()
	root.add_child(probe)
	var existing_layer := root.get_node_or_null("ConsoleHoverPopupLayer")
	if existing_layer != null:
		existing_layer.queue_free()
		await process_frame
	check("ConsoleIcons.hover_popup_for(probe, false) returns null without creating layer",
		ConsoleIcons.hover_popup_for(probe, false) == null and root.get_node_or_null("ConsoleHoverPopupLayer") == null)
	probe.queue_free()
	await process_frame

	# 2. Live Protocol 2.21 sidecar forwarding via ShipConsoles + ResourceTopBar hydration.
	var demo: Node = await _new_demo({"opening_mode": "direct"})
	var c: ShipConsoles = demo.consoles
	c.open_strategy_station("navigation")
	await process_frame
	var sim: SimBridge = demo.journey_sim
	check("Wave-10 integrated ShipGeometryDemo negotiates Protocol 2.21 civic sidecar",
		sim != null and int(sim.hello_reply.get("proto", {}).get("minor", 0)) >= SimBridge.CIVIC_MINOR
		and sim.world.get("civic") is Dictionary)

	c.open_strategy_station("town")
	await process_frame
	c._event_deck_enabled = true
	c._sync_event_deck_visibility()
	check("Town station takes input priority over dispatch numbers", c.voyage_event_deck.station_open)
	c.town_council.set_curriculum("xenolinguistics_philosophy")
	c.town_council.set_birth_policy("encourage")
	c.town_council.fabricate_blueprint("bp_lincos_correlator")
	check("Queuing a blueprint does not announce a local completion",
		c.voyage_event_deck.get_event_log().all(func(e): return e.get("template_id", "") != "disc_blueprint_completed"))
	var civic_town: Dictionary = sim.world.get("civic", {}).get("town", {})
	check("TownCouncilPanel curriculum/birth/fabricate forward live to Protocol 2.21 SimBridge",
		str(civic_town.get("primary_curriculum", "")) == "xenolinguistics_philosophy"
		and str(civic_town.get("birth_policy", "")) == "encourage"
		and civic_town.get("blueprints", {}).get("in_progress") is Dictionary)

	c.open_strategy_station("contact")
	await process_frame
	var beams_before := int(sim.civic.contact.sol_beams_sent)
	c.contact_console.beam_findings_to_sol()
	check("No unearned Sol report from the standby screen",
		not c.contact_console.flight.beam_button.visible and c.contact_console._last_outcome_summary.is_empty())
	var civic_contact: Dictionary = sim.world.get("civic", {}).get("contact", {})
	check("The hidden shortcut cannot forward a made-up discovery to Earth",
		int(civic_contact.get("sol_beams_sent", -1)) == beams_before)
	c.leave()

	# ResourceTopBar hydrates from live world["civic"] preferentially.
	var civic_world := {
		"ledger": {"available_kg": 19840.0},
		"civic": {
			"town": {
				"total_headcount": 1234,
				"dissent_warning_active": false,
				"blueprints": {"fabricated": ["bp_lincos_correlator", "bp_phased_array_1km2"], "discovered": ["bp_lincos_correlator", "bp_phased_array_1km2", "bp_mir_nuller_10um"]},
			},
			"contact": {
				"earth_in_beam": true,
				"earth_salvation_readiness": 0.64,
			},
		},
	}
	c.resource_top_bar.refresh_from_sources(civic_world, null)
	check("ResourceTopBar hydrates live headcount (1,234), fabricated upgrades (2/12), and Sol readiness (64%) from world['civic']",
		c.resource_top_bar.value_text("citizens") == "1,234"
		and c.resource_top_bar.value_text("compute") == "2/12"
		and c.resource_top_bar.value_text("earth_link") == "Sol 64%")

	# 3. ObservationPanel <-> FinderOverlay bidirectional sync + Gaia DR4 dormant_bh announcement.
	var obs: Control = demo.journey_map.observation_panel
	c.connect_observation_panel(obs)
	check("ShipConsoles.connect_observation_panel attaches FinderOverlay onto ObservationPanel",
		obs._synced_finder_overlay == demo.journey_map.finder_overlay)
	obs.set_observatory_instrument("gaia_dr4")
	obs.open_sky_survey("sweep_1hr")
	c.announce_observation_discoveries(obs)
	var bh_logged := false
	for ev_v in c.voyage_event_deck.get_event_log():
		if ev_v is Dictionary and str((ev_v as Dictionary).get("template_id", "")) == "disc_dormant_bh":
			bh_logged = true
			break
	check("ShipConsoles announces Gaia DR4 dormant_bh discovery onto VoyageEventDeck", bh_logged)

	# 4. SpireEndgamePanel live mounting on ShipConsoles (sealed guard + unseal + MovableHudWindow).
	check("SpireEndgamePanel starts sealed before endgame eligibility (D-68)",
		c.open_spire_endgame(false) and c.spire_endgame_panel != null and c.spire_endgame_panel.visible
		and c.spire_endgame_panel.sealed_banner.visible and c.spire_endgame_window != null)
	check("SpireEndgamePanel unseals cleanly on convergence with live chronicle & movable window",
		c.open_spire_endgame(true) and not c.spire_endgame_panel.sealed_banner.visible
		and c.spire_endgame_panel.tab_bar.visible)
	c.spire_endgame_panel.continue_button.pressed.emit()
	check("SpireEndgamePanel Continue Voyage button hides overlay cleanly", not c.spire_endgame_panel.visible)

	demo.queue_free()
	await process_frame


func test_w14_top_bar_no_jam_and_key_metrics() -> void:
	# 1. Standalone 2-Deck Key-Metrics Cockpit Top Bar + DisplayBinding audit + suppress_toast_cards.
	var hud := ShipHud.new()
	root.add_child(hud)
	hud.setup(false)
	hud.set_top_right_gutter(204.0)
	hud.set_view_tag("AUTO · Whole level")
	var sample_view := {
		"tick": 10,
		"clock": {"tau": 0.0012, "year": 3.99},
		"ship": {
			"phase": "approaching",
			"beta": 0.25,
			"ism": {"model": "lism-1", "medium": "LIC", "n_h_cm3": 0.2474, "n_eff_m3": 347000.0, "dust": {"visible_rate": 1.0, "bright_rate": 0.1, "leg_grains": 10.0, "leg_drawn": 0, "leg_expected": 0.0, "largest_um": 1.0, "largest_j": 1.0}},
		},
		"consequence": {"progress": 0.45},
		"hud": {
			"where": "Saturn Flyby",
			"distance": "To Saturn 2.41M km · Earth 8.92 AU",
			"speed": "0.2500c",
			"eta": "Saturn in 42s",
			"progress": 0.45,
			"home_caption": "Earth",
			"suppress_toast_cards": true,
		},
	}
	hud.reset_medium(sample_view)
	for vp: Vector2 in [Vector2(1280.0, 720.0), Vector2(1440.0, 900.0)]:
		hud.size = vp
		hud.update(sample_view)
		await process_frame
		var row_bottom := hud.strip.find_child("StatusRowBottom", true, false) as Control
		var dist_font: Font = hud.distance.get_theme_font("font")
		var dist_nat_w: float = dist_font.get_string_size(hud.distance.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ShipHud.DISTANCE_SIZE).x if dist_font != null else 220.0
		var s_rect := Rect2(hud.strip.position, hud.strip.size)
		var ai_rect := Rect2(vp.x - 188.0, 12.0, 176.0, 44.0)
		check("W14-3 2-Deck StatusStrip displays full un-truncated destination distance, live ETA & progress bar at %s" % vp,
			row_bottom != null and row_bottom.is_ancestor_of(hud.distance)
			and hud.distance.text == "To Saturn 2.41M km · Earth 8.92 AU"
			and hud.distance.size.x >= dist_nat_w
			and hud.distance.tooltip_text.is_empty()
			and hud.eta.visible and hud.eta.text == "Saturn in 42s"
			and hud.route_progress.visible and absf(hud.route_progress.value - 0.45) < 0.001
			and hud.ship_clock.get_theme_font_size("font_size") == hud.home_clock.get_theme_font_size("font_size")
			and DisplayBinding.audit(hud).is_empty()
			and not s_rect.intersects(ai_rect))

	# Verify suppress_toast_cards silences Medium boundary card during intro flight.
	var crossed_view := sample_view.duplicate(true)
	crossed_view["tick"] = 11
	crossed_view["ship"]["ism"]["medium"] = "G"
	hud.update(crossed_view)
	check("W14-3 suppress_toast_cards silences Medium boundary toast card while updating seen medium",
		not hud.has_card("medium_notice"))
	hud.queue_free()
	await process_frame

	# 2. Full integrated top-right anti-jam geometry audit at 1280x720 and 1440x900
	#    (both active intro escape flight and post-arrival with ResourceTopBar + active right cards).
	var demo: Node = await _new_demo({"ai": true})
	var c: ShipConsoles = demo.consoles
	var ov: SpirePrologueOverlay = c.spire_prologue
	var bar: ResourceTopBar = c.resource_top_bar
	demo.ship_hud.show_card("notice", "Test Notice", 8.0)
	demo.ship_hud.card_text("notice", "notice", "Optical alignment nominal.")

	for phase_label: String in ["intro_flight", "earth_orbit"]:
		if phase_label == "earth_orbit" and demo.escape_controller != null:
			demo.escape_controller.skip_to_earth_orbit()
			demo._process(0.016)
			await process_frame
		for vp: Vector2 in [Vector2(1280.0, 720.0), Vector2(1440.0, 900.0)]:
			demo.ship_hud.size = vp
			demo._process(0.016)
			demo.ship_hud._layout()
			if bar.visible:
				bar.layout_for(demo.ship_hud)
			if ov.visible:
				ov.layout_for(vp, c.top_chrome_bottom())
			c._sync_top_right_chrome_layout()
			await process_frame

			var ai_rect := Rect2(vp.x - 188.0, 12.0, 176.0, 44.0)
			var strip_rect := Rect2(demo.ship_hud.strip.position, demo.ship_hud.strip.size)
			var col_h := maxf(48.0, demo.ship_hud.column.get_combined_minimum_size().y)
			var col_rect := Rect2(demo.ship_hud.column.position, Vector2(demo.ship_hud.card_width(), col_h))
			var rects := {"AiIndicator": ai_rect, "StatusStrip": strip_rect, "CardsColumn": col_rect}
			if bar.visible:
				rects["ResourceTopBar"] = Rect2(bar.position, bar.size)
			if ov.visible and ov.compass_panel.visible:
				rects["DirectiveCompass"] = Rect2(ov.compass_panel.position, ov.compass_panel.size)

			var overlaps := []
			var names := rects.keys()
			for i in names.size():
				for j in range(i + 1, names.size()):
					var ra: Rect2 = rects[names[i]]
					var rb: Rect2 = rects[names[j]]
					if ra.intersects(rb):
						overlaps.append("%s(%s) vs %s(%s)" % [names[i], ra, names[j], rb])
			check("W14-3 Zero top-right UI overlap (%s @ %s, overlaps=%s)" % [phase_label, vp, overlaps],
				overlaps.is_empty() and DisplayBinding.audit(demo.ship_hud).is_empty())

	# 3. ConsoleDispatchTicker expanded width (368 px), ellipsis overrun, and no duplicate minimize button.
	var deck := VoyageEventDeck.new("user://test_movable_icons_hud/w14_ticker")
	root.add_child(deck)
	await process_frame
	deck.announce_blueprint_completed("bp_w14_check", "Starbow Optical Correlator Long Dispatch Line")
	deck.set_ticker_expanded(true)
	await process_frame
	var row0 := deck.find_child("TickerRow_0", true, false) as Button
	check("W14-3 ConsoleDispatchTicker expands to 368px with ellipsis clipping and no duplicate minimize button",
		deck.ticker_window != null and deck.ticker_window.minimize_button == null
		and deck._ticker_panel.offset_right - deck._ticker_panel.offset_left >= 367.5
		and row0 != null and row0.clip_text and row0.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS)
	deck.queue_free()

	# 4. W14-3 civic:unknown_event guard: picking a choice on a client-authored prologue/discovery event
	#    never queues civic_event_choice into SimBridge (preventing civic:unknown_event refusal crashes!).
	var sb_check: SimBridge = demo.journey_sim
	if sb_check != null:
		var queued_before := sb_check.queued.size()
		c._on_event_deck_choice_selected("ev_prologue_kerr_horizon", "hold_course_slingshot", "")
		check("W14-3 Client-authored prologue event choice does not queue civic_event_choice into SimBridge",
			sb_check.queued.size() == queued_before)

	# 5. W14-3 Laptop UI Size quick-stepper inside ShipHud.display_box ([?] drawer), DisplayBinding audit clean.
	var win := demo.get_window()
	var orig_scale: float = win.content_scale_factor if win != null else 1.0
	demo.ship_hud.ui_scale_minus_btn.pressed.emit()
	var after_minus: float = win.content_scale_factor if win != null else 0.875
	demo.ship_hud.ui_scale_plus_btn.pressed.emit()
	var after_plus: float = win.content_scale_factor if win != null else 1.0
	check("W14-3 ShipHud.display_box UI Size stepper adjusts content_scale_factor in 0.125 steps and stays audit-clean",
		demo.ship_hud.ui_scale_minus_btn != null and demo.ship_hud.ui_scale_plus_btn != null
		and demo.ship_hud.ui_scale_label != null
		and absf(after_minus - clampf(orig_scale - 0.125, 0.50, 2.0)) < 0.005
		and absf(after_plus - orig_scale) < 0.005
		and DisplayBinding.audit(demo.ship_hud).is_empty())
	if win != null:
		win.content_scale_factor = orig_scale

	demo.queue_free()
	await process_frame


func test_w15_always_visible_resources_and_two_way_comms() -> void:
	# 1. During active intro escape flight: bare bridge hides ResourceTopBar,
	#    opening Crew or Comms shows ResourceTopBar with ConsolePanel strictly below bar_bottom() (0 px overlap).
	var demo: Node = await _new_demo()
	var c: ShipConsoles = demo.consoles
	var bar: ResourceTopBar = c.resource_top_bar
	check("W15-B Bare bridge during intro escape flight keeps ResourceTopBar hidden",
		c._is_escape_flight_active() and c.focused.is_empty() and not bar.visible)

	for st_id: String in ["crew", "comms"]:
		c.open_strategy_station(st_id)
		demo._process(0.016)
		await process_frame
		var bar_rect := Rect2(bar.position, bar.size)
		var panel_rect_now := Rect2(c.panel.position, c.panel.size)
		check("W15-B Opening %s during intro escape reveals ResourceTopBar above ConsolePanel with 0 overlap (panel_y=%.1f >= bar_bottom=%.1f)" % [st_id, c.panel.position.y, bar.bar_bottom()],
			bar.visible and c.panel.visible
			and c.panel.position.y >= bar.bar_bottom() - 0.5
			and not panel_rect_now.intersects(bar_rect))
		c.leave()
		demo._process(0.016)
		await process_frame
		if c._is_escape_flight_active():
			check("W15-B Leaving %s during intro escape re-hides ResourceTopBar on bare bridge" % st_id,
				c.focused.is_empty() and not bar.visible)
		else:
			check("W15-B Leaving %s after Earth-orbit handoff keeps ResourceTopBar visible" % st_id,
				c.focused.is_empty() and bar.visible)

	# 2. At Earth orbit (and narrow stacked viewport): opening Crew or Comms never covers ResourceTopBar.
	if demo.escape_controller != null:
		demo.escape_controller.skip_to_earth_orbit()
		demo._process(0.016)
		await process_frame
	for vp: Vector2 in [Vector2(1280.0, 720.0), Vector2(760.0, 540.0)]:
		demo.ship_hud.size = vp
		demo.ship_hud._layout()
		bar.layout_for(demo.ship_hud)
		for st_id: String in ["crew", "comms"]:
			c.open_strategy_station(st_id)
			demo._process(0.016)
			await process_frame
			var bar_rect := Rect2(bar.position, bar.size)
			var panel_rect_now := Rect2(c.panel.position, c.panel.size)
			check("W15-B At Earth (%s) opening %s keeps ConsolePanel strictly below ResourceTopBar (panel_y=%.1f >= bar_bottom=%.1f)" % [vp, st_id, c.panel.position.y, bar.bar_bottom()],
				bar.visible and c.panel.visible
				and c.panel.position.y >= bar.bar_bottom() - 0.5
				and not panel_rect_now.intersects(bar_rect))
			c.leave()
			await process_frame
	demo.ship_hud.size = Vector2(1280.0, 720.0)
	demo.ship_hud._layout()

	# 3. Comms Station in strategy mode mounts EarthUplinkBar above CommsStation with Receive + 3 Transmit cards.
	c.open_strategy_station("comms")
	demo._process(0.016)
	await process_frame
	var uplink: EarthUplinkBar = c.earth_uplink_bar
	check("W15-B Comms strategy panel mounts EarthUplinkBar above CommsStation with 5 Receive controls & 3 Transmit cards",
		uplink != null and uplink.get_parent() == c.panel_body
		and c.comms_station != null and c.comms_station.get_parent() == c.panel_body
		and uplink.get_index() < c.comms_station.get_index()
		and uplink.find_child("DownlinkPrevButton", true, false) != null
		and uplink.find_child("DownlinkLiveButton", true, false) != null
		and uplink.find_child("DownlinkNextButton", true, false) != null
		and uplink.find_child("DownlinkListenButton", true, false) != null
		and uplink.find_child("DownlinkLogButton", true, false) != null
		and uplink.find_child("UplinkCard_rd_telemetry", true, false) != null
		and uplink.find_child("UplinkCard_sky_survey", true, false) != null
		and uplink.find_child("UplinkCard_family_window", true, false) != null
		and DisplayBinding.audit(c.comms_station).is_empty())

	# Receive pane shortcuts wire directly to CommsStation.show_words().
	uplink.listen_button.pressed.emit()
	check("W15-B DownlinkListenButton opens CommsStation Signal Status pane",
		c.comms_station.words_box.visible and c.comms_station.words.pane == "listen")
	uplink.log_button.pressed.emit()
	check("W15-B DownlinkLogButton opens CommsStation Plans & Exchange Log pane",
		c.comms_station.words_box.visible and c.comms_station.words.pane == "log")

	# Clicking Transmit_rd_telemetry updates Sol X%, Power %, Compute, SolDefenseRdBar, and button state immediately!
	var power_before := int(bar.value_text("power").replace("%", ""))
	var rd_bar_before := uplink.sol_rd_bar.value
	var rd_btn := uplink.transmit_button("rd_telemetry")
	rd_btn.pressed.emit()
	var power_after := int(bar.value_text("power").replace("%", ""))
	check("W15-B Clicking Transmit_rd_telemetry immediately updates Sol X%, Power (-6%), Compute (1/2), and Sol Defense R&D bar",
		rd_btn.disabled
		and rd_btn.text.contains("✓ Beamed")
		and rd_btn.text.contains("Traveling at c")
		and uplink.uplink_status_label.text.contains("Uplink in flight at c")
		and uplink.sol_rd_bar.value >= rd_bar_before + 7.5
		and bar.value_text("earth_link").begins_with("Sol ")
		and bar.value_text("earth_link").ends_with("%")
		and power_after == clampi(power_before - 6, 0, 100)
		and bar.value_text("compute") == "1/2")

	# Advancing earth.newest_light_year by >= 0.25 yr refreshes the uplink window cleanly.
	var ny_now := float(demo.hud_view().get("earth", {}).get("newest_light_year", 0.0))
	uplink.refresh({"earth": {"at_home": false, "in_beam": true, "newest_light_year": ny_now + 0.30, "light_age_years": 1.25, "rate": 0.85}})
	check("W15-B Advancing earth.newest_light_year by >= 0.25 yr automatically refreshes uplink buttons",
		not rd_btn.disabled and not uplink.is_packet_beamed("rd_telemetry"))

	# Crew assignment live deltas adjust Biodome / Power / Morale hover breakdown immediately.
	bar.set_crew_assignment_deltas({"biodome_pct": 5.0, "power_pct": -4.0, "morale_pct": 6.0, "compute_used": 0})
	check("W15-B ResourceTopBar.set_crew_assignment_deltas updates Biodome %, Power %, and hover breakdown immediately",
		bar.value_text("biodome") == "86%"
		and bar.pill_button("biodome").tooltip_text.contains("+5%")
		and bar.pill_button("citizens").tooltip_text.contains("+6%"))
	c.leave()
	demo.queue_free()
	await process_frame

	# 4. Display-audit record != "" guard keeps ResourceTopBar hidden, EarthUplinkBar unmounted, and Crew on roster.
	var rec_demo: Node = await _new_demo({"record": "user://test_movable_icons_hud/audit_guard.ndjson"})
	if rec_demo.escape_controller != null:
		rec_demo.escape_controller.skip_to_earth_orbit()
		rec_demo._process(0.016)
		await process_frame
	var rc: ShipConsoles = rec_demo.consoles
	rc.open_strategy_station("comms")
	await process_frame
	var no_uplink := rc.earth_uplink_bar == null or rc.earth_uplink_bar.get_parent() != rc.panel_body
	var no_bar := not rc.resource_top_bar.should_show() and not rc.resource_top_bar.visible
	rc.open_strategy_station("crew")
	await process_frame
	var crew_is_roster := rc.crew_console == null or rc.crew_console.active_view == "roster"
	check("W15-B Display-audit record != '' guard hides ResourceTopBar, skips EarthUplinkBar, and keeps Crew on roster",
		no_bar and no_uplink and crew_is_roster)
	rc.leave()
	rec_demo.queue_free()
	await process_frame
