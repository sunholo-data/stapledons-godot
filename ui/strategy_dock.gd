class_name StrategyDock
extends Control
## Wave 5 Track 1: always-available Strategy Command Bar docked at the bottom-center of
## consoles.panel_layer across Bridge (level 0) and Commons (level 1). Provides 0 ms 1-click
## mouse and hotkey access to every strategic screen without walk-reach bottlenecks.
## Styled strictly via StapledonTheme (zero StyleBoxFlat.new / add_theme_color_override).

signal action_triggered(id: String)

const BUTTONS := [
	{"id": "telescope", "label": "Sky Survey", "tip": "Open Bridge Bow Sky Survey & Live Telescope [T]"},
	{"id": "navigation", "label": "Star Chart", "tip": "Open Helm Star Chart & Course Plotter [M]"},
	{"id": "town", "label": "Commons", "tip": "Open Commons Town Council & Biodome [G]"},
	{"id": "crew", "label": "Crew", "tip": "Open Crew & Society console [C]"},
	{"id": "comms", "label": "Earth Link", "tip": "Open Comms & Earth Feed [2]"},
	{"id": "contact", "label": "Contact", "tip": "Open Deep-Space Contact Console [X]"},
	{"id": "archive", "label": "Archive", "tip": "Open Archive & Spire [Y]"},
	{"id": "voyage", "label": "Voyage", "tip": "Open Voyage & Systems console [U]"},
	{"id": "deck", "label": "Bridge", "tip": "Switch between Bridge and Commons [L]"},
	{"id": "pace", "label": "Pace", "tip": "Pause or resume time [P]"},
	{"id": "fast_pace", "label": "1×", "tip": "Toggle pacing (1× / 4×)"},
]

const BAYS := [
	{"id": "helm_sky", "title": "HELM & SKY", "ids": ["telescope", "navigation"]},
	{"id": "town_crew", "title": "TOWN & CREW", "ids": ["town", "crew"]},
	{"id": "comms_archive", "title": "COMMS & ARCHIVE", "ids": ["comms", "contact", "archive"]},
	{"id": "chrono", "title": "CHRONO", "ids": ["voyage", "deck", "pace", "fast_pace"]},
]

const BOTTOM_MARGIN := 8.0

var consoles: Node
var frame := PanelContainer.new()
var row := HBoxContainer.new()
var buttons := {} # id -> Button
var bays := {} # bay_id -> VBoxContainer
var bay_headers := {} # bay_id -> Label
var _last_size := Vector2.ZERO


func _init(host: Node = null) -> void:
	consoles = host
	name = "StrategyDock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = StapledonTheme.theme()
	frame.name = "StrategyDockFrame"
	frame.theme_type_variation = "HUDPanel"
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(frame)
	row.name = "StrategyDockRow"
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(row)
	var specs_by_id := {}
	for spec: Dictionary in BUTTONS:
		specs_by_id[str(spec.id)] = spec
	for bay_idx in BAYS.size():
		if bay_idx > 0:
			var sep := VSeparator.new()
			sep.name = "BaySep_" + str(bay_idx)
			row.add_child(sep)
		var bay_spec: Dictionary = BAYS[bay_idx]
		var bay_id: String = str(bay_spec.id)
		var bay_box := VBoxContainer.new()
		bay_box.name = "Bay_" + bay_id
		bay_box.add_theme_constant_override("separation", 2)
		row.add_child(bay_box)
		bays[bay_id] = bay_box
		var hdr := Label.new()
		hdr.name = "BayHeader_" + bay_id
		hdr.text = str(bay_spec.title)
		hdr.theme_type_variation = "HUDCaption"
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 10)
		bay_box.add_child(hdr)
		bay_headers[bay_id] = hdr
		var btn_row := HBoxContainer.new()
		btn_row.name = "BayButtons_" + bay_id
		btn_row.add_theme_constant_override("separation", 4)
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		bay_box.add_child(btn_row)
		for id_v in bay_spec.ids:
			var id: String = str(id_v)
			var spec: Dictionary = specs_by_id.get(id, {"id": id, "label": id.capitalize(), "tip": ""})
			var b := Button.new()
			b.name = "Dock_" + id
			b.text = str(spec.label)
			b.tooltip_text = str(spec.tip)
			b.focus_mode = Control.FOCUS_NONE
			b.theme_type_variation = "HUDButton"
			b.add_theme_font_size_override("font_size", 12)
			b.pressed.connect(func() -> void: trigger(id))
			btn_row.add_child(b)
			buttons[id] = b


func button(id: String) -> Button:
	return buttons.get(id) as Button


func should_show() -> bool:
	if consoles == null or not consoles.strategy_mode:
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
	return true


func dock_height() -> float:
	if not visible:
		return 0.0
	return maxf(56.0, frame.size.y) + BOTTOM_MARGIN


func layout_for(view: Vector2) -> void:
	_last_size = view
	position = Vector2.ZERO
	size = view
	frame.custom_minimum_size = Vector2.ZERO
	frame.reset_size()
	var w := minf(frame.size.x, maxf(120.0, view.x - 16.0))
	frame.size.x = w
	frame.position = Vector2(maxf(8.0, (view.x - frame.size.x) * 0.5), maxf(8.0, view.y - frame.size.y - BOTTOM_MARGIN))


func advance() -> void:
	visible = should_show()
	if not visible:
		return
	var d: Node = consoles.demo
	var view: Vector2 = d.ship_hud.size if d.ship_hud != null and d.ship_hud.size.x > 0.0 else Vector2(1280, 720)
	refresh()
	if view != _last_size or frame.size.x <= 0.0:
		layout_for(view)
	else:
		frame.reset_size()
		frame.position = Vector2(maxf(8.0, (view.x - frame.size.x) * 0.5), maxf(8.0, view.y - frame.size.y - BOTTOM_MARGIN))


func refresh() -> void:
	if consoles == null or consoles.demo == null:
		return
	var d: Node = consoles.demo
	var jm: Variant = d.get("journey_map")
	var obs_panel: Variant = jm.get("observation_panel") if jm != null else null
	var obs_open: bool = obs_panel != null and obs_panel.visible
	var nav_open: bool = (consoles.focused == "navigation" or (d.navigation_window != null and d.navigation_window.visible)) and not obs_open
	var tele_open: bool = obs_open or (d.telescope != null and d.telescope.visible)
	var paused: bool = d.is_time_paused() if d.has_method("is_time_paused") else false
	var fast: bool = float(d.get("strategy_pace_mult")) >= 2.0
	var town_p: Variant = consoles.get("town_council")
	var contact_p: Variant = consoles.get("contact_console")
	var active := {
		"navigation": nav_open,
		"comms": consoles.focused == "comms",
		"crew": consoles.focused == "crew",
		"town": consoles.focused == "town" or (town_p != null and town_p.visible),
		"contact": consoles.focused == "contact" or (contact_p != null and contact_p.visible),
		"archive": consoles.focused == "archive",
		"telescope": tele_open,
		"voyage": consoles.focused == "voyage",
		"deck": d.active_level == 1,
		"pace": paused,
		"fast_pace": fast,
	}
	var deck_btn := buttons.get("deck") as Button
	if deck_btn != null:
		deck_btn.text = "Commons" if d.active_level == 1 else "Bridge"
	var pace_btn := buttons.get("pace") as Button
	if pace_btn != null:
		pace_btn.text = "Paused" if paused else "Pace"
	var fast_btn := buttons.get("fast_pace") as Button
	if fast_btn != null:
		fast_btn.text = "4×" if fast else "1×"
	for id: String in buttons:
		var b := buttons[id] as Button
		b.theme_type_variation = "HUDSelected" if active.get(id, false) else "HUDButton"


func trigger(id: String) -> bool:
	if consoles == null or consoles.demo == null or not consoles.strategy_mode:
		return false
	var d: Node = consoles.demo
	if d.benchmark != null and d.benchmark.running:
		return false
	var ok := false
	match id:
		"navigation":
			if d.solar_tour != null:
				if d.navigation_window != null and d.navigation_window.visible:
					d.close_navigation()
				else:
					if consoles.focused != "":
						consoles.leave()
					d.open_chart()
				ok = true
			elif consoles.focused == "navigation" and consoles.interaction_origin == "strategy":
				consoles.leave()
				ok = true
			else:
				ok = consoles.open_strategy_station("navigation")
		"comms", "crew", "town", "contact", "archive", "voyage":
			if consoles.focused == id and consoles.interaction_origin == "strategy":
				consoles.leave()
				ok = true
			else:
				ok = consoles.open_strategy_station(id)
		"telescope":
			if d.has_method("toggle_sky_survey_telescope"):
				d.toggle_sky_survey_telescope()
			else:
				d.toggle_telescope()
			ok = true
		"deck":
			ok = d.switch_deck() if d.has_method("switch_deck") else false
		"pace":
			d.toggle_tour_pause()
			ok = true
		"fast_pace":
			if d.has_method("toggle_strategy_pace"):
				d.toggle_strategy_pace()
				ok = true
	if ok:
		refresh()
		action_triggered.emit(id)
	return ok


func _typing() -> bool:
	var vp := get_viewport()
	if vp != null:
		var f := vp.gui_get_focus_owner()
		if f is LineEdit or f is TextEdit:
			return true
	if consoles != null and consoles.demo != null and consoles.demo.navigation_window != null:
		var nf: Control = consoles.demo.navigation_window.gui_get_focus_owner()
		if nf is LineEdit or nf is TextEdit:
			return true
	return false


## Handles strategy dock keyboard shortcuts cleanly without conflicting with text entry,
## chair command, crossing review, or developer camera keys.
func key(event: InputEvent, from_nav_window := false) -> bool:
	if not should_show() or not (event is InputEventKey):
		return false
	var k := event as InputEventKey
	if not k.pressed or k.echo or k.ctrl_pressed or k.meta_pressed or k.alt_pressed:
		return false
	var d: Node = consoles.demo
	if d.crossing_review != null and d.crossing_review.visible:
		return false
	if _typing():
		return false
	var code: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
	match code:
		KEY_C:
			return trigger("crew")
		KEY_G:
			# Preserve CLI developer orbit-guides shortcut [G] when no console is open.
			if d.dev_controls() and not from_nav_window and consoles.focused.is_empty():
				return false
			return trigger("town")
		KEY_X:
			return trigger("contact")
		KEY_Y:
			return trigger("archive")
		KEY_T:
			return trigger("telescope")
		KEY_U:
			return trigger("voyage")
		KEY_L:
			return trigger("deck")
		KEY_2:
			# Preserve Crew console answer hotkey [2] and CLI developer camera preset [2].
			if consoles.focused == "crew":
				return false
			if d.dev_controls() and not from_nav_window and consoles.focused.is_empty():
				return false
			return trigger("comms")
		KEY_M:
			if from_nav_window:
				return trigger("navigation")
	return false
