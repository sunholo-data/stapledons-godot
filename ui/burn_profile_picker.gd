class_name BurnProfilePicker
extends PanelContainer
## Wave 5 Track 3: 3-column Relativistic Burn-Profile selector (Conserve Mass, Standard Cruise,
## Relativistic Push). Displays exact AILANG sim outputs (ship years, Earth years/centuries,
## mass cost & affordability, arrival living/tech odds) with zero GDScript physics math.
## Supports mouse click and 1/2/3 keyboard hotkeys, styled strictly with StapledonTheme.

signal profile_selected(kind: String, cruise_phi: float)

var profiles: Array = []
var selected_index: int = -1
var selected_kind: String = ""
var selected_phi: float = 0.0
var card_nodes: Array = []

var _cards_row: HBoxContainer
var _status_hint: Label


func _init() -> void:
	name = "BurnProfilePicker"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDPanel"
	custom_minimum_size = Vector2(720, 210)
	_build_shell()


func _build_shell() -> void:
	var root_box := VBoxContainer.new()
	root_box.name = "RootBox"
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)

	var header := HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", 12)
	root_box.add_child(header)

	var title := Label.new()
	title.name = "Title"
	title.text = "RELATIVISTIC BURN PROFILES"
	title.theme_type_variation = "HUDCardTitle"
	title.add_theme_font_size_override("font_size", 14)
	header.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_status_hint = Label.new()
	_status_hint.name = "StatusHint"
	_status_hint.text = "Select profile [1 / 2 / 3] or click"
	_status_hint.theme_type_variation = "HUDHint"
	_status_hint.add_theme_font_size_override("font_size", 12)
	header.add_child(_status_hint)

	_cards_row = HBoxContainer.new()
	_cards_row.name = "CardsRow"
	_cards_row.add_theme_constant_override("separation", 10)
	_cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(_cards_row)


func set_profiles_from_json(raw_json: String, auto_select_standard := false) -> bool:
	var parsed: Variant = JSON.parse_string(raw_json)
	if parsed is Dictionary and parsed.get("profiles") is Array:
		set_profiles(parsed.profiles, auto_select_standard)
		return true
	if parsed is Array:
		set_profiles(parsed, auto_select_standard)
		return true
	return false


func set_profiles(list: Array, auto_select_standard := false) -> void:
	profiles = []
	for item: Variant in list:
		if item is Dictionary:
			profiles.append(item.duplicate(true))
	selected_index = -1
	selected_kind = ""
	selected_phi = 0.0
	_rebuild_cards()
	if auto_select_standard:
		if not select_index(1):
			for i in profiles.size():
				if select_index(i):
					break


func _rebuild_cards() -> void:
	for child in _cards_row.get_children():
		_cards_row.remove_child(child)
		child.queue_free()
	card_nodes.clear()

	for i in profiles.size():
		var p: Dictionary = profiles[i]
		var affordable: bool = bool(p.get("affordable", true))
		var cost: Dictionary = p.get("cost", {}) if p.get("cost") is Dictionary else {}
		var ship_yr: float = float(cost.get("ship_years", 0.0))
		var earth_yr: float = float(cost.get("earth_years", 0.0))
		var mass_kg: float = float(cost.get("mass_kg", 0.0))
		var earth_cty: float = float(p.get("earth_centuries_lost", 0.0))
		var reserve_pct: int = int(round(clampf(float(p.get("mass_reserve_fraction", 0.0)), 0.0, 1.0) * 100.0))
		var living_now_pct: int = int(round(clampf(float(p.get("living_prob_at_last_light", 0.0)), 0.0, 1.0) * 100.0))
		var living_arr_pct: int = int(round(clampf(float(p.get("living_prob_at_arrival", 0.0)), 0.0, 1.0) * 100.0))
		var tech_arr_pct: int = int(round(clampf(float(p.get("tech_prob_at_arrival", 0.0)), 0.0, 1.0) * 100.0))
		var label_str: String = str(p.get("label", str(p.get("kind", "Profile"))))

		var card := PanelContainer.new()
		card.name = "ProfileCard_%d" % i
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_cards_row.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		vb.add_child(top_row)

		var title := Label.new()
		title.name = "CardTitle"
		title.text = "[%d] %s" % [i + 1, label_str]
		title.theme_type_variation = "HUDCardTitle" if affordable else "HUDDisabled"
		title.add_theme_font_size_override("font_size", 14)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(title)

		var badge := Label.new()
		badge.name = "AffordabilityBadge"
		badge.text = "READY" if affordable else "UNAFFORDABLE"
		badge.theme_type_variation = "HUDOk" if affordable else "HUDWarn"
		badge.add_theme_font_size_override("font_size", 11)
		top_row.add_child(badge)

		var ship_lbl := Label.new()
		ship_lbl.name = "ShipYears"
		ship_lbl.text = "Crew Aging: %.2f ship-yr" % ship_yr
		ship_lbl.theme_type_variation = "HUDAccent"
		ship_lbl.add_theme_font_size_override("font_size", 13)
		vb.add_child(ship_lbl)

		var earth_lbl := Label.new()
		earth_lbl.name = "EarthYears"
		earth_lbl.text = "Earth Clock: %.1f yr (%.2f cty)" % [earth_yr, earth_cty]
		earth_lbl.theme_type_variation = "HUDWarn" if earth_cty >= 1.0 else "HUDValue"
		earth_lbl.add_theme_font_size_override("font_size", 13)
		vb.add_child(earth_lbl)

		var mass_lbl := Label.new()
		mass_lbl.name = "MassCost"
		mass_lbl.text = "Mass Burn: %s kg (%d%% reserve)" % [_thousands(int(round(mass_kg))), reserve_pct]
		mass_lbl.theme_type_variation = "HUDCaption" if affordable else "HUDWarn"
		mass_lbl.add_theme_font_size_override("font_size", 12)
		vb.add_child(mass_lbl)

		var odds_lbl := Label.new()
		odds_lbl.name = "ArrivalOdds"
		odds_lbl.text = "Living: %d%% -> %d%%  ·  Tech: %d%%" % [living_now_pct, living_arr_pct, tech_arr_pct]
		odds_lbl.theme_type_variation = "HUDHint"
		odds_lbl.add_theme_font_size_override("font_size", 11)
		vb.add_child(odds_lbl)

		var btn := Button.new()
		btn.name = "SelectButton_%d" % i
		btn.text = "Select [%d]" % [i + 1] if affordable else "Insufficient Mass"
		btn.theme_type_variation = "HUDButton"
		btn.disabled = not affordable
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		btn.pressed.connect(func() -> void: select_index(idx))
		vb.add_child(btn)

		card_nodes.append({
			"panel": card,
			"select_btn": btn,
			"badge_label": badge,
			"title_label": title,
			"ship_label": ship_lbl,
			"earth_label": earth_lbl,
			"mass_label": mass_lbl,
			"odds_label": odds_lbl,
			"profile": p,
		})


func select_index(idx: int) -> bool:
	if idx < 0 or idx >= profiles.size():
		return false
	var p: Dictionary = profiles[idx]
	if not bool(p.get("affordable", true)):
		return false
	selected_index = idx
	selected_kind = str(p.get("kind", ""))
	selected_phi = float(p.get("cruise_phi", 0.0))
	for i in card_nodes.size():
		var entry: Dictionary = card_nodes[i]
		var btn: Button = entry.select_btn
		var is_sel := (i == idx)
		var aff: bool = bool(entry.profile.get("affordable", true))
		btn.theme_type_variation = "HUDSelected" if is_sel else "HUDButton"
		if aff:
			btn.text = "Selected [%d]" % [i + 1] if is_sel else "Select [%d]" % [i + 1]
	_status_hint.text = "Active profile: %s" % str(p.get("label", selected_kind))
	profile_selected.emit(selected_kind, selected_phi)
	return true


func select_by_kind(kind: String) -> bool:
	for i in profiles.size():
		if str(profiles[i].get("kind", "")) == kind:
			return select_index(i)
	return false


func get_card_button(idx: int) -> Button:
	if idx < 0 or idx >= card_nodes.size():
		return null
	return card_nodes[idx].select_btn as Button


func handle_key_event(event: InputEventKey) -> bool:
	if not visible or event == null or not event.pressed or event.echo:
		return false
	var idx := -1
	match event.keycode:
		KEY_1, KEY_KP_1: idx = 0
		KEY_2, KEY_KP_2: idx = 1
		KEY_3, KEY_KP_3: idx = 2
	if idx < 0:
		return false
	return select_index(idx)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and handle_key_event(event as InputEventKey):
		get_viewport().set_input_as_handled()


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
