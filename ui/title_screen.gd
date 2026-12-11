class_name TitleScreen
extends Control
## The launch menu (design_docs/implemented/r1/title-screen.md; charter queue row 5b).
## Shown on a plain launch only (main.gd launch_route() == "title"); every
## command-line mode, capture, golden and smoke bypasses it.
##
## Behind it: the real sky (InteriorSky: the NOIRLab panorama and the catalogue
## stars, at rest, looking at the galactic centre with the NGP up) under one
## fixed physical exposure. No new art.
##
## It only chooses: `chosen(route)` with route in ROUTES; main.gd starts the mode.
## Settings and Credits are panels of this screen. Esc closes a panel.

signal chosen(route: String)
signal cosmos_mode_changed(mode: String)
signal opening_mode_changed(mode: String)

const OPENING_MODES := [
	{
		"id": "emergence",
		"label": "Opening: Ergosphere emergence",
		"note": "Begin at ergosphere emergence with the waking Spire guiding you back to Earth orbit and your first crossing.",
	},
	{
		"id": "direct",
		"label": "Opening: Direct bridge readiness",
		"note": "Begin straight on the ready bridge in Earth orbit with only the compact Directive Compass active.",
	},
]

static var chosen_opening_mode := "emergence"

const UNIVERSE_MODES := [
	{
		"id": "select",
		"label": "Standard cosmos · 100,000 Earth yr",
		"note": "Standard voyage horizon · 100,000 Earth yr across the local 3,000 ly disc.",
	},
	{
		"id": "pure",
		"label": "Unfiltered cosmos · 100,000 Earth yr",
		"note": "Unfiltered first-draw cosmos · raw stellar field with zero neighbourhood conditioning.",
	},
]

const TITLE := "STAPLEDON'S VOYAGE"
const TAGLINE := "Travel as fast as you like. Live with the consequences." # stapledons-design README
const FONT := "res://ui/splash/Montserrat-Bold.ttf" # SIL OFL 1.1, licence alongside
const BUILD_FILE := "res://runtime/build_version.txt" # make export-macos writes it (git describe)
## [route, button text, what it does]. "settings" / "credits" open panels; the rest go to main.gd.
const ENTRIES := [
	["ship", "New game", "A new voyage: the painted 3D ship at rest in the Solar System. Walk the decks, open navigation (M) and fly anywhere."], # D-68: starting over lives here, out of world, never at a ship console
	["guided", "Guided voyage", "Board and start the guided tour: Earth, the outer planets, alpha Centauri, TRAPPIST-1, Aldebaran, in real time."],
	["map", "Galaxy map", "The 3D map of the nearby catalogued stars; plan and commit a journey."],
	["settings", "Settings", "Ship view (Realistic / Auto), UI & text scale, how decisions confirm, camera motion, and live AI keys."],
	["credits", "Credits", "Data, imagery, papers and software behind the game."],
	["quit", "Quit", "Close the game."],
]
const SCROLL_KEYS := {KEY_DOWN: 40, KEY_UP: -40, KEY_PAGEDOWN: 300, KEY_PAGEUP: -300}
const ROUTES := ["ship", "guided", "map", "quit"]
## Fixed title exposure: 4 stops over the dark-sky reference (a display aid the ship also offers, J).
const SKY_STOPS := 4.0
## Look 20 degrees left of the galactic centre (yaw positive = left), so the bulge sits right of the menu.
const BASE_YAW := 0.35
const CITATION_FILES := ["res://sim/data/sol.ail", "res://sim/data/acen.ail", "res://sim/data/trappist1.ail", "res://sim/data/stars.ail"]

var options := {}
var settings := GameSettings.new()
var sky: InteriorSky = null
var sky_rect := TextureRect.new()
var buttons := {}
var universe_mode := "select"
var selector_row := HBoxContainer.new()
var cosmos_box := PanelContainer.new()
var cosmos_buttons := {}
var cosmos_note := Label.new()
var opening_mode := "emergence"
var opening_box := PanelContainer.new()
var opening_buttons := {}
var opening_note := Label.new()
var hint := Label.new()
var version_label := Label.new()
var menu := VBoxContainer.new()
var col := VBoxContainer.new() # title, tagline, menu, hint
var settings_panel := PanelContainer.new()
var credits_panel := PanelContainer.new()
var view_option := OptionButton.new()
var ui_scale_option: OptionButton = null
var ui_scale_minus: Button = null
var ui_scale_plus: Button = null
var ui_scale_readout: Label = null
var confirm_option := OptionButton.new() # R1-SHIP-UI §C4: hold or press twice
var motion_option := OptionButton.new() # R2-CAMERA D6: full or reduced camera motion
var text_only_box := CheckBox.new()
var settings_status := Label.new()
var ai_button := Button.new() # the live AI keys panel (AI.9), from Settings
var ai_panel: PanelContainer = null
var ai_settings := AiSettings.new()
var credits_body := Label.new()
var credits_scroll := ScrollContainer.new()
var chronicles_dir := "user://chronicles"
var archived_chronicles: Array[Dictionary] = []
var chronicles_badge := PanelContainer.new()
var chronicles_pill_button := Button.new()
var chronicles_panel := PanelContainer.new()
var chronicles_list_box := VBoxContainer.new()
var chronicles_scroll := ScrollContainer.new()
var _drift := 0.0


## opts: sky (bool, default true), settings_dir (String, default user://), chronicles_dir (String, optional).
func _init(opts := {}) -> void:
	options = opts
	set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.dir = opts.get("settings_dir", "user://")
	settings.load_settings()
	ai_settings.dir = settings.dir
	ai_settings.load_settings()
	if opts.has("chronicles_dir"):
		chronicles_dir = str(opts["chronicles_dir"])
	else:
		chronicles_dir = settings.dir.path_join("chronicles")


func _ready() -> void:
	theme = StapledonTheme.theme() # R2-BRIDGE-STYLE ST4: the title on the HUD theme
	if options.get("sky", true):
		_build_sky()
	var shade := TextureRect.new() # left-to-right darkening so the type reads over the Milky Way
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.78))
	g.set_color(1, Color(0, 0, 0, 0.0))
	g.add_point(0.45, Color(0, 0, 0, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_build_menu()
	_build_settings()
	_build_credits()
	_build_chronicles_drawer()
	_build_footer()
	refresh_archived_chronicles()
	buttons["ship"].grab_focus.call_deferred()
	print("title-screen: OK %d buttons, sky %s, build %s" % [buttons.size(), "on" if sky != null else "off", build_label()])


## The bundled build id, or a plain source-checkout label.
static func build_label() -> String:
	var f := FileAccess.open(BUILD_FILE, FileAccess.READ)
	if f == null:
		return "source checkout"
	var s := f.get_as_text().strip_edges()
	return s if s != "" else "source checkout"


func _build_sky() -> void:
	var px := Vector2i(get_viewport().get_visible_rect().size)
	if px.x < 64 or px.y < 64:
		px = Vector2i(1280, 720)
	sky = InteriorSky.new()
	sky.setup({"position_m": [0, 0, 0], "forward": [1, 0, 0], "up": [0, 0, 1]}, 62.0, get_window().size, {"planet_preload": false, "planet_textures": false})
	add_child(sky)
	sky.starfield.set_velocity(Vector3(0, 0, -1), 0.0, 1.0)
	sky.camera.look(BASE_YAW, 0.0, 0.0) # galactic centre right of the menu, NGP up (SkyFrame, D-28)
	sky.set_temporal_exposure(false)
	sky.exposure.bias = -SKY_STOPS
	sky.exposure.fixed = true
	sky.exposure.fixed_ev = sky.exposure.ev_dark() - SKY_STOPS
	sky.update_exposure()
	sky_rect.texture = sky.get_texture()
	sky_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky_rect)
	get_viewport().size_changed.connect(func() -> void:
		if sky != null: sky.resize(get_window().size))


## A slow pan along the Milky Way (0.6 degrees a second); `pan` false holds it (captures).
func _process(delta: float) -> void:
	if sky == null or not options.get("pan", true):
		return
	_drift += delta * deg_to_rad(0.6)
	sky.camera.look(BASE_YAW + _drift, 0.0, 0.0)


## R2-BRIDGE-STYLE ST4: `kind` is the text's meaning (a StapledonTheme label variation).
func _label(text: String, size: int, kind := "HUDLabel") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.theme_type_variation = kind
	return l


func _build_menu() -> void:
	col.position = Vector2(64, 48)
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var title := _label(TITLE, 36, "HUDTitle")
	var font := FontFile.new() # read as data (the .ttf is not an imported resource; export_presets include_filter ships it)
	if font.load_dynamic_font(FONT) == OK:
		var spaced := FontVariation.new()
		spaced.base_font = font
		spaced.spacing_glyph = 3
		title.add_theme_font_override("font", spaced)
	col.add_child(title)
	col.add_child(_label(TAGLINE, 15, "HUDHint"))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	col.add_child(gap)
	menu.add_theme_constant_override("separation", 6)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(menu)
	for e in ENTRIES:
		var b := Button.new()
		b.text = e[1]
		b.tooltip_text = e[2]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(260, 0)
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", 16)
		b.theme_type_variation = "HUDMenu" # R2-BRIDGE-STYLE ST4: the theme's menu button
		b.pressed.connect(press.bind(e[0]))
		b.focus_entered.connect(func() -> void: hint.text = e[2])
		b.mouse_entered.connect(func() -> void: b.grab_focus())
		menu.add_child(b)
		buttons[e[0]] = b
	# Up / Down wrap round the list.
	var keys := buttons.keys()
	for i in keys.size():
		var b: Button = buttons[keys[i]]
		b.focus_neighbor_top = buttons[keys[(i - 1 + keys.size()) % keys.size()]].get_path()
		b.focus_neighbor_bottom = buttons[keys[(i + 1) % keys.size()]].get_path()
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 10)
	col.add_child(gap2)
	selector_row.name = "VoyageSetupSelectors"
	selector_row.add_theme_constant_override("separation", 10)
	col.add_child(selector_row)
	_build_cosmos_selector()
	_build_opening_selector()
	var gap3 := Control.new()
	gap3.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap3)
	hint.custom_minimum_size = Vector2(380, 0)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	hint.theme_type_variation = "HUDHint"
	hint.text = ENTRIES[0][2]
	col.add_child(hint)


## A button's action: a route goes to main.gd; settings and credits open their panels.
func press(route: String) -> void:
	match route:
		"settings":
			open_panel(settings_panel)
		"credits":
			open_panel(credits_panel)
		_:
			chosen.emit(route)


func _build_cosmos_selector() -> void:
	cosmos_box.name = "CosmosRuleSelector"
	cosmos_box.theme_type_variation = "HUDCard"
	cosmos_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cosmos_box.custom_minimum_size = Vector2(360, 0)
	selector_row.add_child(cosmos_box)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	cosmos_box.add_child(box)
	box.add_child(_label("NEW VOYAGE COSMOS RULES", 12, "HUDCaption"))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	for spec: Dictionary in UNIVERSE_MODES:
		var mid: String = spec.id
		var b := Button.new()
		b.name = "CosmosMode_" + mid
		b.text = spec.label
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: set_universe_mode(mid))
		row.add_child(b)
		cosmos_buttons[mid] = b
	cosmos_note.custom_minimum_size = Vector2(330, 0)
	cosmos_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cosmos_note.add_theme_font_size_override("font_size", 11)
	cosmos_note.theme_type_variation = "HUDHint"
	box.add_child(cosmos_note)
	set_universe_mode(universe_mode)


func _build_opening_selector() -> void:
	opening_box.name = "OpeningModeSelector"
	opening_box.theme_type_variation = "HUDCard"
	opening_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	opening_box.custom_minimum_size = Vector2(360, 0)
	selector_row.add_child(opening_box)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	opening_box.add_child(box)
	box.add_child(_label("VOYAGE OPENING", 12, "HUDCaption"))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	for spec: Dictionary in OPENING_MODES:
		var mid: String = spec.id
		var b := Button.new()
		b.name = "OpeningMode_" + mid
		b.text = spec.label
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: set_opening_mode(mid))
		row.add_child(b)
		opening_buttons[mid] = b
	opening_note.custom_minimum_size = Vector2(330, 0)
	opening_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opening_note.add_theme_font_size_override("font_size", 11)
	opening_note.theme_type_variation = "HUDHint"
	box.add_child(opening_note)
	set_opening_mode(opening_mode)


func set_opening_mode(mode: String) -> void:
	opening_mode = "direct" if mode == "direct" else "emergence"
	chosen_opening_mode = opening_mode
	for spec: Dictionary in OPENING_MODES:
		var mid: String = spec.id
		var b := opening_buttons.get(mid) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if mid == opening_mode else "HUDButton"
		if mid == opening_mode:
			opening_note.text = spec.note
	opening_mode_changed.emit(opening_mode)


func selected_opening_mode() -> String:
	return opening_mode


func set_universe_mode(mode: String) -> void:
	universe_mode = "pure" if mode == "pure" else "select"
	for spec: Dictionary in UNIVERSE_MODES:
		var mid: String = spec.id
		var b := cosmos_buttons.get(mid) as Button
		if b != null:
			b.theme_type_variation = "HUDSelected" if mid == universe_mode else "HUDButton"
		if mid == universe_mode:
			cosmos_note.text = spec.note
	cosmos_mode_changed.emit(universe_mode)


func selected_universe_mode() -> String:
	return universe_mode


func open_panel(p: Control) -> void:
	if p == settings_panel:
		settings.load_settings()
		_sync_settings_controls()
	settings_panel.visible = p == settings_panel
	credits_panel.visible = p == credits_panel
	chronicles_panel.visible = p == chronicles_panel
	chronicles_badge.visible = false
	menu.visible = false
	selector_row.visible = false
	cosmos_box.visible = false
	opening_box.visible = false
	hint.visible = false
	col.visible = p != credits_panel and p != chronicles_panel # full-screen pages replace the title
	var first: Control = view_option if p == settings_panel else p.find_child("Back", true, false)
	if first != null:
		first.grab_focus.call_deferred()


## AI.9 from the title screen: the live AI panel (keys, opt-in, text-only, ceiling) over the saved
## AiSettings; the next voyage's AiSession starts from what is saved here.
func open_ai_keys() -> void:
	ai_settings.load_settings() # settings.cfg is shared (text-only lives there too): start from what is saved
	if ai_panel == null:
		ai_panel = load(AiIndicator.PANEL).instantiate()
		ai_panel.settings = ai_settings
		ai_panel.theme_type_variation = "HUDSheet"
		ai_panel.closed.connect(_ai_keys_closed)
		add_child(ai_panel)
	ai_panel.visible = true
	ai_panel.refresh()
	ai_panel.first_focus().grab_focus.call_deferred() # the switch, else the first Add key (R3-AI-PANEL-V2)


## The AI panel saved to the shared settings.cfg: Settings shows its text-only choice too.
func _ai_keys_closed() -> void:
	settings.load_settings()
	text_only_box.set_pressed_no_signal(settings.text_only)
	ai_button.grab_focus.call_deferred()


func close_panels() -> void:
	if ai_panel != null:
		ai_panel.visible = false
	var was := "settings" if settings_panel.visible else ("credits" if credits_panel.visible else "")
	settings_panel.visible = false
	credits_panel.visible = false
	chronicles_panel.visible = false
	chronicles_badge.visible = not archived_chronicles.is_empty()
	menu.visible = true
	selector_row.visible = true
	cosmos_box.visible = true
	opening_box.visible = true
	hint.visible = true
	col.visible = true
	if was != "":
		buttons[was].grab_focus.call_deferred()


func panel_open() -> bool:
	return settings_panel.visible or credits_panel.visible or chronicles_panel.visible


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed:
		return
	if not k.echo and k.keycode == KEY_ESCAPE and ai_panel != null and ai_panel.visible:
		ai_panel.close() # one level back: the AI panel, then Settings
		get_viewport().set_input_as_handled()
	elif not k.echo and k.keycode == KEY_ESCAPE and panel_open():
		close_panels()
		get_viewport().set_input_as_handled()
	elif credits_panel.visible and k.keycode in SCROLL_KEYS: # keyboard scrolling of the credits
		credits_scroll.scroll_vertical += SCROLL_KEYS[k.keycode]
		get_viewport().set_input_as_handled()
	elif chronicles_panel.visible and k.keycode in SCROLL_KEYS:
		chronicles_scroll.scroll_vertical += SCROLL_KEYS[k.keycode]
		get_viewport().set_input_as_handled()


func _back_button() -> Button:
	var back := Button.new()
	back.name = "Back"
	back.text = "Back  [Esc]"
	back.add_theme_font_size_override("font_size", 15)
	back.pressed.connect(close_panels)
	return back


func _build_settings() -> void:
	settings_panel.theme_type_variation = "HUDSheet"
	settings_panel.position = Vector2(64, 124)
	settings_panel.custom_minimum_size = Vector2(520, 0)
	settings_panel.visible = false
	add_child(settings_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	settings_panel.add_child(box)
	box.add_child(_label("Settings", 22, "HUDTitle"))
	var row := HBoxContainer.new()
	row.add_child(_label("Ship view", 15, "HUDLabel"))
	view_option.add_item("Realistic (one exposure)", 0)
	view_option.add_item("Auto (bodies faded to fit)", 1)
	view_option.select(1 if settings.auto_view else 0)
	view_option.item_selected.connect(func(i: int) -> void: set_auto_view(i == 1))
	view_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(view_option)
	box.add_child(row)
	var note := _label("Realistic: one physical exposure for sky and planets; sunlit planets clip so the stars show. Auto: the same sky, each planet faded on its own so planets and stars show together (V switches aboard).", 12, "HUDHint")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(460, 0)
	box.add_child(note)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	srow.add_child(_label("UI & Text Scale", 15, "HUDLabel"))
	ui_scale_option = OptionButton.new()
	ui_scale_option.name = "UiScaleOption"
	for i in UiScale.PRESETS.size():
		ui_scale_option.add_item(str(UiScale.PRESETS[i]["label"]), i)
	ui_scale_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui_scale_option.item_selected.connect(_on_ui_scale_preset_selected)
	srow.add_child(ui_scale_option)
	ui_scale_minus = Button.new()
	ui_scale_minus.name = "UiScaleMinus"
	ui_scale_minus.text = "-"
	ui_scale_minus.tooltip_text = "Smaller UI & text (Cmd/Ctrl -)"
	ui_scale_minus.custom_minimum_size = Vector2(30, 0)
	ui_scale_minus.add_theme_font_size_override("font_size", 15)
	ui_scale_minus.pressed.connect(func() -> void: step_ui_scale(-0.05))
	srow.add_child(ui_scale_minus)
	ui_scale_plus = Button.new()
	ui_scale_plus.name = "UiScalePlus"
	ui_scale_plus.text = "+"
	ui_scale_plus.tooltip_text = "Larger UI & text (Cmd/Ctrl +)"
	ui_scale_plus.custom_minimum_size = Vector2(30, 0)
	ui_scale_plus.add_theme_font_size_override("font_size", 15)
	ui_scale_plus.pressed.connect(func() -> void: step_ui_scale(0.05))
	srow.add_child(ui_scale_plus)
	box.add_child(srow)
	ui_scale_readout = _label("", 12, "HUDHint")
	ui_scale_readout.name = "UiScaleReadout"
	ui_scale_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui_scale_readout.custom_minimum_size = Vector2(460, 0)
	box.add_child(ui_scale_readout)
	var crow := HBoxContainer.new()
	crow.add_child(_label("Confirm decisions", 15, "HUDLabel"))
	confirm_option.add_item("Hold (1.5 s)", 0)
	confirm_option.add_item("Press twice", 1)
	confirm_option.select(1 if settings.confirm_mode == "twice" else 0)
	confirm_option.item_selected.connect(func(i: int) -> void: set_confirm_mode("twice" if i == 1 else "hold"))
	confirm_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(confirm_option)
	box.add_child(crow)
	var mrow := HBoxContainer.new()
	mrow.add_child(_label("Camera motion", 15, "HUDLabel"))
	motion_option.add_item("Full (eased)", 0)
	motion_option.add_item("Reduced (cuts, no camera travel)", 1)
	motion_option.select(1 if settings.camera_motion == "reduced" else 0)
	motion_option.item_selected.connect(func(i: int) -> void: set_camera_motion("reduced" if i == 1 else "full"))
	motion_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(motion_option)
	box.add_child(mrow)
	text_only_box.text = "Text-only AI"
	text_only_box.button_pressed = settings.text_only
	text_only_box.toggled.connect(set_text_only)
	var airow := HBoxContainer.new() # text-only and the live AI keys side by side (the panel fits a 720p screen)
	airow.add_theme_constant_override("separation", 12)
	airow.add_child(text_only_box)
	box.add_child(airow)
	ai_button.name = "AiKeys"
	ai_button.text = "Live AI keys…"
	ai_button.add_theme_font_size_override("font_size", 15)
	ai_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ai_button.pressed.connect(open_ai_keys)
	airow.add_child(ai_button)
	var ai_note := _label("Live AI is off until you add your own key (here, or AI keys aboard).", 12, "HUDHint")
	ai_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ai_note.custom_minimum_size = Vector2(460, 0)
	box.add_child(ai_note)
	settings_status.add_theme_font_size_override("font_size", 12)
	settings_status.visible = false # shown once there is something to say (keeps Back on a 720p screen)
	settings_status.theme_type_variation = "HUDOk"
	box.add_child(settings_status)
	box.add_child(_back_button())
	_sync_settings_controls()


func _sync_settings_controls() -> void:
	view_option.select(1 if settings.auto_view else 0)
	confirm_option.select(1 if settings.confirm_mode == "twice" else 0)
	motion_option.select(1 if settings.camera_motion == "reduced" else 0)
	text_only_box.set_pressed_no_signal(settings.text_only)
	if ui_scale_option != null:
		var best_idx := 0
		if settings.ui_scale > 0.0:
			var best_diff := INF
			for i in UiScale.PRESETS.size():
				var f := float(UiScale.PRESETS[i]["factor"])
				if f <= 0.0:
					continue
				var diff := absf(settings.ui_scale - f)
				if diff < best_diff:
					best_diff = diff
					best_idx = i
		ui_scale_option.select(best_idx)
	var eff := UiScale.default_factor_for_window(get_window() if is_inside_tree() else null) if settings.ui_scale <= 0.0 else settings.ui_scale
	if ui_scale_minus != null:
		ui_scale_minus.disabled = eff <= UiScale.MIN + 0.001
	if ui_scale_plus != null:
		ui_scale_plus.disabled = eff >= UiScale.MAX - 0.001
	if ui_scale_readout != null:
		ui_scale_readout.text = "Active: %s (%d%%) · Cmd/Ctrl - / + / 0 adjusts anytime and saves." % [settings.ui_scale_label(), roundi(eff * 100.0)]


func _on_ui_scale_preset_selected(index: int) -> void:
	if index < 0 or index >= UiScale.PRESETS.size():
		return
	set_ui_scale(float(UiScale.PRESETS[index]["factor"]))


func set_ui_scale(factor: float) -> void:
	settings.set_ui_scale(factor)
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		UiScale.apply_factor(get_window(), settings.ui_scale, false)
	_sync_settings_controls()
	_save()


func step_ui_scale(delta: float) -> void:
	var base := UiScale.default_factor_for_window(get_window() if is_inside_tree() else null) if settings.ui_scale <= 0.0 else settings.ui_scale
	var next := clampf(snappedf(base + delta, 0.01), UiScale.MIN, UiScale.MAX)
	set_ui_scale(next)


func set_auto_view(on: bool) -> void:
	settings.auto_view = on
	_save()


func set_confirm_mode(mode: String) -> void:
	settings.confirm_mode = mode if mode in GameSettings.CONFIRM_MODES else "hold"
	_save()


## R2-CAMERA D6: the camera's motion (full or reduced), read by the ship at launch.
func set_camera_motion(mode: String) -> void:
	settings.camera_motion = mode if mode in GameSettings.CAMERA_MOTIONS else "full"
	_save()


func set_text_only(on: bool) -> void:
	settings.text_only = on
	_save()


func _save() -> void:
	var ok := settings.save_settings()
	settings_status.visible = true
	settings_status.text = ("Saved: view %s, UI %s, text-only %s" % [settings.view_label(), settings.ui_scale_label(), "on" if settings.text_only else "off"]) if ok else "Could not save settings"
	settings_status.theme_type_variation = "HUDOk" if ok else "HUDWarn"


## Every reference the simulation's data cites: the ("key", "reference") rows of the
## *itations() lists in sim/data/*.ail, without the rows that mark an assumption.
static func cited_papers() -> Array:
	var out := []
	var rx := RegEx.new()
	rx.compile("^\\s*\\(\"[^\"]+\",\\s*\"(.*)\"\\),?\\s*$")
	for path in CITATION_FILES:
		var inside := false
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.contains("itations() -> [(string, string)] = ["):
				inside = true
				continue
			if inside and line.strip_edges().begins_with("]"):
				inside = false
			if not inside:
				continue
			var m := rx.search(line)
			if m == null:
				continue
			var ref := m.get_string(1)
			if ref.begins_with("assumed") or ref.begins_with("the navigation catalogue") or ref in out:
				continue
			out.append(ref)
	return out


static func credits_text() -> String:
	var lines := PackedStringArray([
		"Made by Sunholo. Code: Apache License 2.0. AI-generated art (the captain, the bridge and concept art): no copyright claimed.",
		"",
		"IMAGERY",
		"Milky Way panorama: NOIRLab noirlab2430b (E. Slawik / NOIRLab / NSF / AURA), CC BY 4.0; used with the catalogue stars removed and a fitted colour-temperature model.",
		Credits.PLANET_LINE + "; based on NASA imagery, brightness rescaled to each body's measured albedo.",
		Credits.MOON_LINE + "; global source mosaics, normalized to measured body albedo; some coverage gaps remain.",
		"",
		"STARS",
		"CNS5, the fifth Catalogue of Nearby Stars (Golovin et al. 2023), via CDS VizieR.",
		"Gaia: GCNS, the Gaia Catalogue of Nearby Stars (Gaia Collaboration, Smart et al. 2021), Gaia EDR3/DR3. This work uses data from the European Space Agency (ESA) mission Gaia, processed by the Gaia Data Processing and Analysis Consortium (DPAC).",
		"Hipparcos (ESA 1997; van Leeuwen 2007 new reduction) for the bright stars.",
		"NASA Exoplanet Archive (table ps) for the alpha Centauri and TRAPPIST-1 planets.",
		"",
		"PAPERS AND TABLES THE SIMULATION CITES",
	])
	for ref in cited_papers():
		lines.append("· " + ref)
	lines.append_array(PackedStringArray([
		"",
		"SOFTWARE",
		"Godot Engine 4 (MIT licence) · AILANG and the sunholo/relativity and sunholo/celestial packages (Sunholo).",
		"Montserrat Bold (SIL Open Font License 1.1) on the title and the boot splash.",
		"",
		"CC BY 4.0: https://creativecommons.org/licenses/by/4.0/",
	]))
	return "\n".join(lines)


func _build_credits() -> void:
	credits_panel.theme_type_variation = "HUDSheet"
	credits_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	credits_panel.offset_left = 48
	credits_panel.offset_top = 36
	credits_panel.offset_right = -48
	credits_panel.offset_bottom = -44
	credits_panel.visible = false
	add_child(credits_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	credits_panel.add_child(box)
	var head := HBoxContainer.new()
	var t := _label("Credits", 22, "HUDTitle")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_back_button())
	box.add_child(head)
	var scroll := credits_scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	credits_body.text = credits_text()
	credits_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_body.add_theme_font_size_override("font_size", 12)
	credits_body.theme_type_variation = "HUDLabel"
	scroll.add_child(credits_body)


## D-68: cross-voyage records live strictly on the out-of-world Title Screen, never aboard ship.
func _build_chronicles_drawer() -> void:
	chronicles_badge.name = "ArchivedChroniclesBadge"
	chronicles_badge.theme_type_variation = "HUDCard"
	chronicles_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 24)
	chronicles_badge.offset_top = 48
	chronicles_badge.offset_right = -48
	chronicles_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chronicles_badge.visible = false
	add_child(chronicles_badge)

	var badge_box := VBoxContainer.new()
	badge_box.add_theme_constant_override("separation", 4)
	chronicles_badge.add_child(badge_box)
	badge_box.add_child(_label("CROSS-VOYAGE ARCHIVE", 11, "HUDCaption"))
	chronicles_pill_button.name = "ArchivedChroniclesButton"
	chronicles_pill_button.text = "Archived Chronicles (0)"
	chronicles_pill_button.focus_mode = Control.FOCUS_NONE
	chronicles_pill_button.theme_type_variation = "HUDButton"
	chronicles_pill_button.add_theme_font_size_override("font_size", 13)
	chronicles_pill_button.pressed.connect(func() -> void: open_panel(chronicles_panel))
	badge_box.add_child(chronicles_pill_button)

	chronicles_panel.name = "ArchivedChroniclesPanel"
	chronicles_panel.theme_type_variation = "HUDSheet"
	chronicles_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chronicles_panel.offset_left = 48
	chronicles_panel.offset_top = 36
	chronicles_panel.offset_right = -48
	chronicles_panel.offset_bottom = -44
	chronicles_panel.visible = false
	add_child(chronicles_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	chronicles_panel.add_child(box)

	var head := HBoxContainer.new()
	var t := _label("Archived Chronicles", 22, "HUDTitle")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_back_button())
	box.add_child(head)

	box.add_child(_label("Completed voyage chronicles sealed at Spire convergence (stored outside the active bubble).", 12, "HUDHint"))

	chronicles_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chronicles_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(chronicles_scroll)

	chronicles_list_box.name = "ArchivedChroniclesList"
	chronicles_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chronicles_list_box.add_theme_constant_override("separation", 8)
	chronicles_scroll.add_child(chronicles_list_box)


func refresh_archived_chronicles() -> int:
	archived_chronicles = SpireEndgamePanel.list_archived_chronicles(chronicles_dir)
	var count := archived_chronicles.size()
	chronicles_pill_button.text = "Archived Chronicles (%d)" % count
	chronicles_badge.visible = count > 0 and not panel_open()
	for ch in chronicles_list_box.get_children():
		ch.queue_free()
	for entry: Dictionary in archived_chronicles:
		var card := PanelContainer.new()
		card.theme_type_variation = "HUDCard"
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)
		var seed_val := int(entry.get("seed", 0))
		var tau_yr := float(entry.get("tau_yr", 0.0))
		var earth_yr := float(entry.get("earth_yr", 0.0))
		var lin: Dictionary = entry.get("generational_lineage", {}) as Dictionary
		var ef: Dictionary = entry.get("earth_fate", {}) as Dictionary
		var ge: Dictionary = entry.get("galaxy_epilogue", {}) as Dictionary
		var conv: Dictionary = entry.get("spire_convergence", {}) as Dictionary
		vbox.add_child(_label("Voyage Seed %d · %.1f Ship Yr · %.0f Earth Yr" % [seed_val, tau_yr, earth_yr], 15, "HUDCardTitle"))
		vbox.add_child(_label("Generations: %s · Earth: %s" % [
			str(lin.get("era_label", "Ship Lineage")),
			str(ef.get("outcome_label", "Sol Passage")),
		], 13, "HUDLabel"))
		vbox.add_child(_label("Galaxy: %s · Spire Draw #%d (1 in %.2f · %+.2f dex) · %d archived dispatches" % [
			str(ge.get("headline", "Galaxy Epilogue")),
			int(conv.get("draw_index_n", 1)),
			float(conv.get("expected_one_in_n", 1.0)),
			float(conv.get("luck_over_median_dex", 0.0)),
			int(entry.get("archived_dispatches_count", 0)),
		], 12, "HUDHint"))
		chronicles_list_box.add_child(card)
	return count


func _build_footer() -> void:
	version_label.text = "dev build · %s" % build_label()
	version_label.add_theme_font_size_override("font_size", 12)
	version_label.theme_type_variation = "HUDHint"
	version_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 14)
	version_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(version_label)
	var credit := Label.new() # CC BY 4.0 attribution where the panorama is shown
	credit.text = "Sky: NOIRLab / E. Slawik, CC BY 4.0 · stars: CNS5, Gaia, Hipparcos"
	credit.add_theme_font_size_override("font_size", 11)
	credit.theme_type_variation = "HUDHint"
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 14)
	credit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	credit.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(credit)
