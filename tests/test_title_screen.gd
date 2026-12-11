extends SceneTree
## Title screen (design_docs/implemented/r1/title-screen.md): a plain launch shows the
## menu; every command-line mode bypasses it; each button routes to its mode and
## Esc comes back; the settings round-trip; the credits are the repo's own.
## Run: AILANG_BIN=$(command -v ailang) godot --headless --path . --script tests/test_title_screen.gd
var failed := 0
var passed := 0
var scratch := ProjectSettings.globalize_path("res://.godot/tmp/title_screen")
const Main := preload("res://main.gd")


func check(ok: bool, message: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("%s %s" % ["ok" if ok else "FAIL", message])


func _initialize() -> void:
	_run.call_deferred()


func frames(n := 3) -> void:
	for i in n:
		await process_frame


func fresh(name: String) -> String:
	var d := scratch.path_join(name)
	OS.execute("/bin/rm", PackedStringArray(["-rf", d]))
	DirAccess.make_dir_recursive_absolute(d)
	return d


func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


func _run() -> void:
	test_launch_routes()
	test_settings()
	test_ui_scale_settings()
	test_audio_settings()
	test_credits()
	await test_menu_alone()
	await test_routes()
	print("title-screen: %d passed, %d failures" % [passed, failed])
	quit(1 if failed else 0)


## Every command-line mode keeps its entry; only the plain launch shows the menu.
func test_launch_routes() -> void:
	check(Main.launch_route({}) == "title", "plain launch (no user args) opens the title screen")
	for f in ["ship-demo", "ship-demo-smoke", "ship-identification-smoke", "solar-departure-smoke"]:
		check(Main.launch_route({f: ""}) == "ship", "--%s still opens the current ship directly" % f)
	for f in ["voyage", "interior", "interior-capture", "m4-smoke", "capture", "golden", "bench", "movie", "map", "map-capture",
			"transit", "starmap-smoke", "planet-smoke", "golden-m5", "capture-m5", "glow-eps-sheet", "record", "text-only", "ai-hello", "tier"]:
		check(Main.launch_route({f: "x"}) == "reference", "--%s bypasses the menu (reference/smoke mode unchanged)" % f)
	check(Main.current_ship_entry({}) and Main.current_ship_entry({"ship-demo": ""}), "current-ship entry contract unchanged")


func test_settings() -> void:
	var d := fresh("settings")
	var s := GameSettings.new()
	s.dir = d
	s.load_settings()
	check(s.auto_view and not s.text_only and s.camera_motion == "full", "defaults: Auto view (D-55), text-only off, full camera motion (R2-CAMERA D6)")
	var ai := AiSettings.new() # an AI tick and ceiling saved elsewhere must survive
	ai.dir = d
	ai.opt_in = true
	ai.set_ceiling(2.5)
	ai.save_settings()
	s.auto_view = true
	s.text_only = true
	s.camera_motion = "reduced"
	check(s.save_settings(), "settings save")
	var t := GameSettings.new()
	t.dir = d
	t.load_settings()
	check(t.auto_view and t.text_only and t.camera_motion == "reduced", "settings round-trip (view Auto, text-only on, reduced camera motion)")
	var cf := ConfigFile.new()
	cf.load(d.path_join(GameSettings.FILE))
	cf.set_value("display", "camera_motion", "wobbly")
	cf.save(d.path_join(GameSettings.FILE))
	t.load_settings()
	check(t.camera_motion == "full", "an unknown camera_motion reads full")
	var ai2 := AiSettings.new()
	ai2.dir = d
	ai2.load_settings()
	check(ai2.text_only and ai2.opt_in and is_equal_approx(ai2.ceiling_usd, 2.5), "text-only is AiSettings' own field; the AI tick and ceiling are kept")
	var f := FileAccess.open(d.path_join(GameSettings.FILE), FileAccess.WRITE)
	f.store_string("[display]\nauto_view=\"yes\"\n{{{ not a config")
	f.close()
	var u := GameSettings.new()
	u.dir = d
	u.load_settings()
	check(u.auto_view, "a corrupt settings.cfg falls back to the defaults (Auto)")
	var bad := GameSettings.new()
	bad.dir = d.path_join("missing/dir")
	bad.load_settings()
	check(not bad.save_settings() and bad.auto_view == GameSettings.DEFAULT_AUTO_VIEW, "an unwritable settings dir reports failure, never throws")


## Persisted laptop-friendly UI & text scale options (UiScale + GameSettings).
func test_ui_scale_settings() -> void:
	check(is_equal_approx(UiScale.MIN, 0.50) and is_equal_approx(UiScale.MAX, 3.0) and is_equal_approx(UiScale.STEP, 0.25), "UiScale bounds allow compact 50% laptop density while preserving STEP/MAX")
	check(is_equal_approx(UiScale.step(1.0, KEY_MINUS), 0.75) and is_equal_approx(UiScale.step(0.75, KEY_MINUS), 0.50) and is_equal_approx(UiScale.step(0.50, KEY_MINUS), 0.50), "UiScale.step zooms down to 0.50 and clamps")
	check(is_equal_approx(UiScale.default_factor_for_window(null), 1.0), "headless default_factor_for_window stays 1.0")
	var d := fresh("ui_scale_settings")
	var s := GameSettings.new()
	s.dir = d
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 0.0) and s.ui_scale_label().begins_with("Auto Laptop Fit"), "ui_scale defaults to 0.0 (Auto Laptop Fit)")
	for target: float in [0.0, 0.60, 0.75]:
		s.set_ui_scale(target)
		check(s.save_settings(), "ui_scale %.2f saves cleanly" % target)
		var r := GameSettings.new()
		r.dir = d
		r.load_settings()
		check(is_equal_approx(r.ui_scale, target), "ui_scale %.2f round-trips through settings.cfg" % target)
	# Out-of-range values clamp into [0.50, 3.0], while 0.0 stays Auto and mistyped reads default.
	s.set_ui_scale(0.10)
	check(is_equal_approx(s.ui_scale, 0.50), "low explicit ui_scale clamps to UiScale.MIN (0.50)")
	s.set_ui_scale(8.5)
	check(is_equal_approx(s.ui_scale, 3.0), "high explicit ui_scale clamps to UiScale.MAX (3.0)")
	var cf := ConfigFile.new()
	cf.load(d.path_join(GameSettings.FILE))
	cf.set_value("display", "ui_scale", 0.20)
	cf.save(d.path_join(GameSettings.FILE))
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 0.50), "saved out-of-range low ui_scale clamps to 0.50 on load")
	cf.set_value("display", "ui_scale", 9.0)
	cf.save(d.path_join(GameSettings.FILE))
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 3.0), "saved out-of-range high ui_scale clamps to 3.0 on load")
	cf.set_value("display", "ui_scale", "tiny")
	cf.save(d.path_join(GameSettings.FILE))
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 0.0), "mistyped ui_scale falls back to Auto (0.0)")
	# Keyboard zoom via UiScale.handle persists when UiScale.settings_dir is configured.
	var prev_dir := UiScale.settings_dir
	UiScale.settings_dir = d
	var w := Window.new()
	w.content_scale_factor = 1.0
	var zoom_out := key(KEY_MINUS)
	zoom_out.ctrl_pressed = true
	check(UiScale.handle(w, zoom_out) and is_equal_approx(w.content_scale_factor, 0.75), "UiScale.handle zooms window to 0.75")
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 0.75), "UiScale.handle persists new scale to settings.cfg")
	w.free()
	UiScale.settings_dir = prev_dir


## R2-SOUND AC9 (§D2): per-bus volumes persist and drive the buses; 0% mutes; Mute when unfocused;
## Reduced audio switches the Master compressor.
func test_audio_settings() -> void:
	var d := fresh("audio_settings")
	var s := GameSettings.new()
	s.dir = d
	s.load_settings()
	var all_full := SoundMix.SETTABLE.all(func(b: String) -> bool: return s.volume(b) == 100)
	check(all_full and s.mute_unfocused and not s.reduced_audio, "audio defaults: every bus 100%, Mute when unfocused on, Reduced audio off")
	s.set_volume("Ambience", 40)
	s.set_volume("UI", 0)
	s.set_volume("Effects", 250)
	s.mute_unfocused = false
	s.reduced_audio = true
	check(s.save_settings(), "audio settings save")
	var t := GameSettings.new()
	t.dir = d
	t.load_settings()
	check(t.volume("Ambience") == 40 and t.volume("UI") == 0 and t.volume("Effects") == 100 and not t.mute_unfocused and t.reduced_audio, "audio settings round-trip (Ambience 40, UI 0, an out-of-range value clamps to 100, both toggles)")
	SoundMix.apply(t)
	var amb := AudioServer.get_bus_index("Ambience")
	var ui := AudioServer.get_bus_index("UI")
	check(absf(AudioServer.get_bus_volume_db(amb) - SoundMix.percent_to_db(40)) < 0.001 and not AudioServer.is_bus_mute(amb), "apply: Ambience 40% sets its bus volume")
	check(AudioServer.is_bus_mute(ui), "apply: 0% mutes the UI bus")
	check(AudioServer.is_bus_effect_enabled(0, 0), "apply: Reduced audio enables the Master compressor")
	t.mute_unfocused = true
	SoundMix.focus_changed(false, t)
	var muted := AudioServer.is_bus_mute(0)
	SoundMix.focus_changed(true, t)
	check(muted and not AudioServer.is_bus_mute(0), "Mute when unfocused: Master mutes in the background and returns on focus")
	var cf := ConfigFile.new()
	cf.load(d.path_join(GameSettings.FILE))
	cf.set_value("audio", "volume_music", "loud")
	cf.set_value("audio", "reduced_audio", 3)
	cf.save(d.path_join(GameSettings.FILE))
	t.load_settings()
	check(t.volume("Music") == 100 and not t.reduced_audio, "mistyped audio values read the defaults")
	t.reduced_audio = false
	SoundMix.apply(t)


func test_credits() -> void:
	var txt := TitleScreen.credits_text()
	for need in ["NOIRLab", "E. Slawik", "CC BY 4.0", "Solar System Scope", "CNS5", "Gaia", "DPAC", "Hipparcos", "NASA Exoplanet Archive", "Godot", "AILANG", "Apache"]:
		check(txt.contains(need), "credits name %s" % need)
	check(txt.contains(Credits.PLANET_LINE), "planet credit line matches data/planets/CREDITS (via Credits.PLANET_LINE)")
	var papers := TitleScreen.cited_papers()
	check(papers.size() >= 25, "credits read the sim's cited papers from sim/data/*.ail (%d)" % papers.size())
	for need in ["Agol et al. 2021", "Ducrot et al. 2020", "Kervella et al. 2017", "Akeson et al. 2021", "Mallama", "Archinal et al. 2018", "Park et al. 2021", "Richichi"]:
		check(papers.any(func(p: String) -> bool: return p.begins_with(need)), "cited: %s" % need)
	check(not papers.any(func(p: String) -> bool: return p.begins_with("assumed")), "assumptions are not listed as references")


## A standalone menu: buttons, focus, keyboard, panels, route signals.
func test_menu_alone() -> void:
	var d := fresh("menu")
	var t := TitleScreen.new({"sky": false, "settings_dir": d})
	root.add_child(t)
	await frames()
	check(t.buttons.keys() == ["ship", "guided", "map", "settings", "credits", "quit"], "six buttons in order")
	check(t.buttons["ship"].text == "New game" and t.buttons["guided"].text == "Guided voyage", "button labels")
	check(t.buttons["ship"].has_focus(), "New game has keyboard focus at start")
	check(t.version_label.text.begins_with("dev build · "), "build label shown: %s" % t.version_label.text)
	var ship_path: NodePath = t.buttons["ship"].get_path()
	check(t.buttons["quit"].get_node(t.buttons["quit"].focus_neighbor_bottom) == t.buttons["ship"] and t.buttons["ship"].get_node(t.buttons["ship"].focus_neighbor_top) == t.buttons["quit"], "Up / Down wrap round the list")
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	root.push_input(down)
	await frames()
	check(t.buttons["guided"].has_focus(), "Down moves focus to Guided voyage (keyboard navigable)")
	check(t.hint.text == TitleScreen.ENTRIES[1][2], "the hint describes the focused button")
	var got := []
	t.chosen.connect(func(r: String) -> void: got.append(r))
	for r in ["ship", "guided", "map", "settings", "credits", "quit"]:
		t.buttons[r].pressed.emit()
		if t.panel_open():
			t.close_panels()
	check(got == ["ship", "guided", "map", "quit"], "buttons emit their routes; settings/credits stay on the menu (%s)" % [got])
	t.buttons["credits"].pressed.emit()
	await frames()
	check(t.credits_panel.visible and not t.menu.visible and t.credits_body.text.contains("NOIRLab"), "Credits opens the credits panel")
	t.credits_scroll.size = Vector2(400, 200) # headless: give the scroll a real viewport
	await frames()
	root.push_input(key(KEY_PAGEDOWN))
	await frames()
	check(t.credits_scroll.scroll_vertical > 0, "PageDown scrolls the credits (keyboard)")
	root.push_input(key(KEY_ESCAPE))
	await frames()
	check(not t.credits_panel.visible and t.menu.visible and t.buttons["credits"].has_focus(), "Esc closes credits and refocuses its button")
	t.buttons["settings"].pressed.emit()
	await frames()
	check(t.settings_panel.visible and t.view_option.has_focus(), "Settings opens with the view option focused")
	check(t.ui_scale_option != null and t.ui_scale_option.item_count == UiScale.PRESETS.size(), "Settings builds ui_scale_option with all %d presets" % UiScale.PRESETS.size())
	t.view_option.select(1)
	t.view_option.item_selected.emit(1)
	t.ui_scale_option.select(1) # Compact Laptop (60%)
	t.ui_scale_option.item_selected.emit(1)
	t.text_only_box.button_pressed = true
	t.motion_option.select(1)
	t.motion_option.item_selected.emit(1)
	var s := GameSettings.new()
	s.dir = d
	s.load_settings()
	check(s.auto_view and s.text_only and s.camera_motion == "reduced" and is_equal_approx(s.ui_scale, 0.60) and t.settings_status.text.begins_with("Saved"), "settings panel saves on change (camera motion and 60% UI scale included)")
	check(t.ui_scale_readout != null and t.ui_scale_readout.text.contains("60%"), "UI scale readout reflects active 60% preset")
	t.ui_scale_plus.pressed.emit()
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 0.65), "UI scale [+] button steps up and persists to settings.cfg")
	t.ui_scale_minus.pressed.emit()
	s.load_settings()
	check(is_equal_approx(s.ui_scale, 0.60), "UI scale [-] button steps down and persists 0.60 to settings.cfg")
	# AI.9 from the title (Mark 2026-10-30: "can we get the ai keys being able to be set in the main menu settings?")
	check(t.ai_button.is_visible_in_tree() and t.ai_button.text.begins_with("Live AI keys"), "Settings has a Live AI keys button")
	t.ai_button.pressed.emit()
	await frames()
	check(t.ai_panel != null and t.ai_panel.visible and t.ai_panel.settings.dir == d, "it opens the live AI panel over the title's settings dir")
	var row: Dictionary = t.ai_panel.key_rows["gemini"]
	(row.edit as LineEdit).text = "test-key-not-real"
	(row.save as Button).pressed.emit()
	var kp := d.path_join("ai_key_gemini")
	check(FileAccess.file_exists(kp) and FileAccess.get_file_as_string(kp).strip_edges() == "test-key-not-real" and (row.edit as LineEdit).text == "", "a pasted key is saved in the settings dir (0600) and the field cleared")
	t.ai_panel.opt_in.button_pressed = true
	var ai := AiSettings.new()
	ai.dir = d
	ai.load_settings()
	check(ai.opt_in, "the live AI tick is saved for the next voyage")
	root.push_input(key(KEY_ESCAPE))
	await frames()
	check(not t.ai_panel.visible and t.settings_panel.visible, "Esc closes the AI panel first, Settings stays open")
	root.push_input(key(KEY_ESCAPE))
	await frames()
	check(not t.settings_panel.visible and t.menu.visible, "a second Esc closes Settings")
	t.queue_free()
	await frames()
	var t2 := TitleScreen.new({"sky": false, "settings_dir": d})
	root.add_child(t2)
	await frames()
	check(t2.view_option.selected == 1 and t2.ui_scale_option.selected == 1 and t2.text_only_box.button_pressed and t2.motion_option.selected == 1, "a new title screen shows the saved settings")
	t2.queue_free()
	await frames()


func current_main() -> Node:
	return current_scene if current_scene != null and current_scene.get_script() == Main else null


## Through main.tscn: plain launch -> each route -> Esc back to the menu.
func test_routes() -> void:
	var d := fresh("routes")
	Main.title_overrides = {"sky": false, "settings_dir": d}
	Main.demo_overrides = {"stars": false, "background": false}
	var s := GameSettings.new()
	s.dir = d
	s.auto_view = true
	s.camera_motion = "reduced"
	s.save_settings()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await frames()
	check(main.title != null and main.title.is_inside_tree(), "plain launch of main.tscn shows the title screen")
	# New game (D-68)
	main.title.buttons["ship"].pressed.emit()
	await frames(4)
	var demo: Node = current_scene
	check(demo != null and demo.get_script() == preload("res://demos/ship_geometry_demo.gd"), "New game opens the current 3D ship")
	check(demo != null and int(demo.setup_options.get("seed", 424242)) != 424242, "D-68 New game is a new voyage: a fresh seed, not the fixed test seed")
	if demo != null and demo.has_method("return_to_menu"):
		demo.auto = false
		demo.journey_auto_tick = false
		check(demo.ready_ok and demo.sky_state == "live" and demo.sky.beta == 0. and demo.director.level == 2 and not demo.director.overridden, "it is today's default: live rest, the Z2 Deck view (R2-CAMERA)")
		check(demo.journey_sim != null and demo.journey_sim.last_seed == int(demo.setup_options["seed"]), "D-68 the fresh seed reaches the sim's new_game")
		check(demo.menu_return and demo.menu_button.visible, "launched from the menu: a Main menu button in the HUD")
		check(demo.ai_keys_button.visible and demo.ai_keys_button.get_parent() == demo.menu_button.get_parent(), "AI.9 aboard: an AI keys button beside Main menu")
		demo.ai_keys_button.pressed.emit()
		await frames()
		check(demo.ai_keys_open() and demo.pointer_required(), "it opens the live AI panel, and the panel takes the pointer")
		demo.escape()
		await frames()
		check(not demo.ai_keys_open() and current_scene == demo, "Esc closes the AI panel and stays aboard")
		check(demo.sky.system_view.body_fader, "the saved view (Auto) reaches the ship")
		check(demo.director.motion == "reduced", "the saved camera motion (reduced) reaches the ship's camera")
		demo.toggle_camera_motion()
		var saved := GameSettings.new(); saved.dir = demo.settings_dir; saved.load_settings()
		check(demo.director.motion == "full" and saved.camera_motion == "full", "the Tab camera-motion toggle aboard saves in the title's settings dir")
		# V aboard is remembered (D-55): toggled to Realistic and saved where the title keeps
		# settings (the test's own dir, never the real user://), then back to Auto.
		demo.toggle_auto_view()
		var after := GameSettings.new(); after.dir = demo.settings_dir; after.load_settings()
		check(not demo.sky.system_view.body_fader and not after.auto_view and demo.settings_dir != "user://", "V aboard saves the view choice in the title's settings dir")
		demo.toggle_auto_view()
		after.load_settings()
		check(demo.sky.system_view.body_fader and after.auto_view, "V again restores and saves Auto")
		demo._unhandled_input(key(KEY_ESCAPE))
		await frames(4)
	var m2 := current_main()
	check(m2 != null and m2.title != null and m2.title.is_inside_tree(), "Esc aboard returns to the title screen")
	# Guided voyage
	if m2 != null:
		m2.title.buttons["guided"].pressed.emit()
		await frames(4)
	demo = current_scene
	if demo != null and demo.has_method("return_to_menu"):
		demo.auto = false
		demo.journey_auto_tick = false
		check(demo.ready_ok and demo.solar_tour != null and demo.journey_map != null and demo.journey_map.guided_read_only, "Guided voyage starts the solar-departure tour aboard")
		demo.menu_button.pressed.emit()
		await frames(4)
	else:
		check(false, "Guided voyage opens the ship")
	var m3 := current_main()
	check(m3 != null and m3.title != null, "the HUD's Main menu button returns to the title screen")
	# Galaxy map
	if m3 != null:
		m3.title.buttons["map"].pressed.emit()
		await frames(6)
	var maps := m3.find_children("*", "GalaxyMap", true, false) if m3 != null else []
	check(m3 != null and maps.size() == 1 and m3._map_mode and m3.title == null, "Galaxy map opens the standalone map")
	if m3!=null and maps.size()==1:
		check(m3.sim.world.ship.beta==0. and m3.sim.world.ship.phase=="at_rest", "standalone manual map starts at rest, like Board the ship")
		var manual_map:GalaxyMap=maps[0]
		manual_map.auto_tick=false
		manual_map.plan_body("mars")
		check(manual_map.tick() and m3.sim.last_refused.is_empty() and manual_map.journey_state()=="planned", "standalone manual map accepts an actual Mars journey")
		check(manual_map.special_destinations.get_child_count()==1 and manual_map.special_destinations.get_child(0).text.contains("separate"), "manual map exposes the separate black-hole demo")
	check(m3 != null and m3.menu_button != null and m3.menu_button.is_visible_in_tree() and m3.menu_button.text.contains("Main menu"), "the map (opened from the menu) shows a visible Main menu button")
	if m3 != null:
		# A real key event through the input pipeline (not a direct handler call), after a
		# star is selected and a map button holds focus, as a player would have it.
		var gm = m3.find_children("*", "GalaxyMap", true, false)[0]
		gm.select(3)
		for b in gm.find_children("*", "Button", true, false):
			if b.is_visible_in_tree(): b.grab_focus(); break
		await frames(3)
		var ev := key(KEY_ESCAPE)
		Input.parse_input_event(ev)
		await frames(6)
	var m4 := current_main()
	check(m4 != null and m4 != m3 and m4.title != null, "Esc on the map (a real key event, star selected, a button focused) returns to the title screen")
	if m4 != null:
		m4.title.buttons["map"].pressed.emit()
		await frames(6)
	var m5 := current_main()
	if m5 != null and m5.menu_button != null:
		m5.menu_button.pressed.emit()
		await frames(6)
	var m6 := current_main()
	check(m6 != null and m6 != m5 and m6.title != null, "the map's Main menu button returns to the title screen")
	if m6!=null:
		m6.title.buttons["map"].pressed.emit();await frames(6)
		var bh_map:GalaxyMap=m6.find_children("*","GalaxyMap",true,false)[0]
		bh_map.special_destinations.get_child(0).pressed.emit();await frames(12)
		demo=current_scene
		check(demo!=null and demo.has_method("return_to_menu") and demo.menu_return and demo.menu_button.visible,"map black-hole entry preserves Main menu access")
		if demo!=null and demo.has_method("return_to_menu"):
			check(demo.setup_options.scenario=="sgr_a" and demo.ready_ok,"map black-hole entry opens the actual separate Sgr A demo")
			if demo.menu_return:
				demo.menu_button.pressed.emit();await frames(4)
				check(current_main()!=null,"black-hole demo returns to title through its menu button")
	Main.title_overrides = {}
	Main.demo_overrides = {}
	if current_scene != null:
		current_scene.queue_free()
	await frames()
