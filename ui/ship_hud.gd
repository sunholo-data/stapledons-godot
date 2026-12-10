class_name ShipHud
extends Control
## R1-SHIP-UI (D-56) §A: the 3D ship's HUD, information only. It never sends a decision.
##
## - The status strip (top centre) is always shown: ship clock and home clock at the same
##   size (D-12), distance, where / phase, speed while moving (from the sim's
##   ship.one_minus_beta, never computed here) and the view tag. Every value is a
##   DisplayBinding on a field of the view the demo builds (the sim's world plus a "hud"
##   section of sim-derived lines); every caption is digit-free.
## - Contextual cards (right column): at most two expanded by priority, the rest collapsed to
##   a one-line chip, never dropped. They fade in over 0.4 s and out over 0.6 s, and never
##   cover the centre third of the screen. A card's lifetime hides the card only; no card
##   changes game state on a timer (NT2).
## - The prompt line (bottom centre), the onboarding hint, the dwell label and the Tab panel
##   (details, full transit rows, grouped controls, Walk to).
##
## Time comes from advance(dt) only (the fake-clock seam): no wall-clock reads, so two runs
## of a test give identical logs (AC13).

signal view_tag_pressed
signal walk_to_requested(station: String)
signal hint_dismissed

const CARD_W := 280.0
const MARGIN := 12.0
const FADE_IN_S := 0.4
const FADE_OUT_S := 0.6
const MAX_EXPANDED := 2
const CLOCK_SIZE := 15
const SMALL_SIZE := 11
## §A2 priority, high to low (the I card is ShipStarIdentification's own panel and the
## cruise interlude keeps its crossing review (R2-INTERLUDE I3); both are listed so the order is complete).
## dev.31: the arrival card leads, so its Dismiss button is never folded into a chip.
const PRIORITY := ["arrival", "identify", "medium_here", "refusal", "gravity", "notice", "medium_notice", "transit", "tour", "interlude", "unlock"]
## The transit card's compact rows (M4.3a JourneyHud.ROWS by field); the full set is in Tab.
const TRANSIT_COMPACT := ["ship.phase", "consequence.gap_years", "consequence.distance_remaining", "consequence.earth_years_remaining", "consequence.load_suns", "ship.ism.glow_w_m2", "client.warp"]
const WALK_TO := [["navigation", "Navigation station"], ["voyage", "Voyage console"], ["archive", "Archive terminal"], ["comms", "Comms station"], ["chair", "Captain's chair · all systems"]]

var now_s := 0.0
var dev := false
var strip := PanelContainer.new()
var ship_cap := Label.new()
var home_cap := Label.new()
var ship_clock := DisplayBinding.new().bind("clock.tau", "dur_yr")
var home_clock := DisplayBinding.new().bind("clock.year", "dur_yr")
var distance := DisplayBinding.new().bind("hud.distance", "text")
var where := DisplayBinding.new().bind("hud.where", "text")
var speed := DisplayBinding.new().bind("hud.speed", "text")
var view_tag := Button.new()
var corner := HBoxContainer.new()
var help_button := Button.new()
var column := VBoxContainer.new()
var cards := {} # id -> {panel, title, body, priority, born, expires, leaving, left_at}
var card_values := {} # key -> text, shown through DisplayBindings on hud.cardtext.<key>
var prompt := Label.new()
var hint := PanelContainer.new()
var hint_label := Label.new()
var dwell := DisplayBinding.new().bind("hud.dwell", "text")
var dwell_value := ""
var tab_panel := PanelContainer.new()
var tab_box := VBoxContainer.new()
var details := RichTextLabel.new()
var transit_rows := VBoxContainer.new()
var ism_details := VBoxContainer.new()
var _medium_seen := ""
var _medium_tick := -1
var help := RichTextLabel.new()
var walk_box := VBoxContainer.new()
var walk_caption := Label.new()
var route_guide := Label.new()
var walk_buttons := {} # station -> Button
var display_box := VBoxContainer.new() # the demo's instant display controls
var dev_box := VBoxContainer.new() # developer launches only
var _bindings: Array = []
var _bindings_dirty := true
var _last_view: Dictionary = {}
var _level_context := {"id": "bridge", "name": "Bridge"}
var inline_partner_width: float = 0.0


func setup(developer: bool) -> void:
	dev = developer
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = StapledonTheme.theme() # R2-BRIDGE-STYLE ST4: the whole HUD on the one theme
	_build_strip()
	_build_column()
	_build_prompt()
	_build_tab()
	dwell.visible = false
	dwell.add_theme_font_size_override("font_size", 13)
	_shadow(dwell)
	add_child(dwell)
	resized.connect(_layout)
	_layout()


## R2-BRIDGE-STYLE ST4: the panel and text styles come from StapledonTheme (the theme's text shadow is the
## ink); these helpers only pick the meaning.
static func _shadow(l: Control) -> void:
	if l is Label: (l as Label).theme_type_variation = "HUDLabel"


func _caption(l: Label, text: String, _themed := true) -> Label:
	l.text = text
	l.add_theme_font_size_override("font_size", SMALL_SIZE)
	l.theme_type_variation = "HUDCaption"
	return l


func _build_strip() -> void:
	strip.name = "StatusStrip"
	# R2-BRIDGE-STYLE S4 (ST2): single-row slim top bezel on the HUD theme.
	strip.theme = StapledonTheme.theme()
	strip.theme_type_variation = "HUDPanel"
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(strip)
	var row := HBoxContainer.new()
	row.name = "StatusStripRow"
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_child(row)
	row.add_child(_caption(ship_cap, "Ship", true))
	row.add_child(ship_clock)
	row.add_child(_caption(home_cap, "Earth", true))
	row.add_child(home_clock)
	for c in [ship_clock, home_clock]:
		c.add_theme_font_size_override("font_size", CLOCK_SIZE)
		c.theme_type_variation = "HUDClock"
	speed.add_theme_font_size_override("font_size", SMALL_SIZE)
	speed.theme_type_variation = "HUDValue"
	row.add_child(speed)
	for b: DisplayBinding in [where, distance]:
		b.add_theme_font_size_override("font_size", SMALL_SIZE)
		b.theme_type_variation = "HUDValue"
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	view_tag.name = "ViewTag"
	view_tag.flat = true
	view_tag.clip_text = true
	view_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	view_tag.add_theme_font_size_override("font_size", SMALL_SIZE)
	view_tag.tooltip_text = "V: Auto (bodies faded to fit) or Realistic (one exposure)"
	view_tag.focus_mode = Control.FOCUS_NONE
	view_tag.theme_type_variation = "HUDFlat"
	view_tag.pressed.connect(func() -> void: view_tag_pressed.emit())
	row.add_child(view_tag)
	corner.add_theme_constant_override("separation", 3)
	corner.position = Vector2(10.0, 6.0)
	add_child(corner)
	help_button.text = "?"
	help_button.tooltip_text = "Tab · Controls & Ship Telemetry"
	help_button.custom_minimum_size = Vector2(26.0, 26.0)
	help_button.add_theme_font_size_override("font_size", 11)
	help_button.focus_mode = Control.FOCUS_NONE
	help_button.pressed.connect(toggle_tab)
	corner.add_child(help_button)


func _build_column() -> void:
	column.name = "Cards"
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)


func _build_prompt() -> void:
	prompt.name = "Prompt"
	prompt.add_theme_font_size_override("font_size", 15)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shadow(prompt)
	add_child(prompt)
	hint.theme_type_variation = "HUDCard"
	hint.visible = false
	add_child(hint)
	var row := HBoxContainer.new()
	hint.add_child(row)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size.x = 340
	hint_label.add_theme_font_size_override("font_size", 12)
	row.add_child(hint_label)
	var ok := Button.new()
	ok.text = "Got it"
	ok.pressed.connect(func() -> void: hint.visible = false; hint_dismissed.emit())
	row.add_child(ok)


func _build_tab() -> void:
	tab_panel.name = "TabPanel"
	tab_panel.visible = false
	tab_panel.theme_type_variation = "HUDCard"
	tab_panel.focus_mode = Control.FOCUS_ALL
	add_child(tab_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_panel.add_child(scroll)
	tab_box.add_theme_constant_override("separation", 6)
	tab_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(tab_box)
	tab_box.add_child(_caption(walk_caption, "Walk to (arrows and Enter)"))
	route_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_guide.theme_type_variation = "HUDHint"
	route_guide.visible = false
	tab_box.add_child(route_guide)
	tab_box.add_child(walk_box)
	for pair in WALK_TO:
		var b := Button.new()
		b.text = pair[1]
		b.name = "WalkTo_" + pair[0]
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func() -> void: walk_to_requested.emit(pair[0]))
		walk_box.add_child(b)
		walk_buttons[pair[0]] = b
	var keys: Array = walk_buttons.values()
	for i in keys.size():
		var b: Button = keys[i]
		b.focus_neighbor_top = b.get_path_to(keys[(i - 1 + keys.size()) % keys.size()])
		b.focus_neighbor_bottom = b.get_path_to(keys[(i + 1) % keys.size()])
	tab_box.add_child(_caption(Label.new(), "Display"))
	tab_box.add_child(display_box)
	tab_box.add_child(_caption(Label.new(), "Journey"))
	tab_box.add_child(transit_rows)
	for r in JourneyHud.ROWS:
		_binding_row(transit_rows, r[0], r[1], r[2])
	tab_box.add_child(ism_details)
	ism_details.add_child(_caption(Label.new(), "Medium here"))
	for r in [["Medium", "ship.ism.medium", "ism_medium"], ["Density", "ship.ism.n_h_cm3", "ism_density"], ["Mass-equivalent", "ship.ism.n_eff_m3", "sci m⁻³"], ["Visible flashes", "ship.ism.dust.visible_rate", "sci /ship-s"], ["Bright flashes", "ship.ism.dust.bright_rate", "sci /ship-s"], ["Grains swept", "ship.ism.dust.leg_grains", "sci (≥ 1 µm)"], ["Bright flashes this leg", "ship.ism.dust.leg_drawn", "%s"], ["Expected bright", "ship.ism.dust.leg_expected", "sci"], ["Largest displayed grain", "ship.ism.dust.largest_um", "%.2f µm"], ["Largest displayed impact", "ship.ism.dust.largest_j", "sci J"]]:
		_binding_row(ism_details, r[0], r[1], r[2])
	ism_details.add_child(_caption(Label.new(), "Planned route media"))
	var route := DisplayBinding.new().bind("hud.ism.route", "text")
	route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ism_details.add_child(route)
	ism_details.visible = false
	tab_box.add_child(_caption(Label.new(), "Details"))
	for rt: RichTextLabel in [details, help]:
		rt.fit_content = true
		rt.scroll_active = false
		rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rt.add_theme_font_size_override("normal_font_size", 12)
	tab_box.add_child(details)
	tab_box.add_child(_caption(Label.new(), "Controls"))
	help.text = ShipControls.help_text(dev, _level_context)
	tab_box.add_child(help)
	dev_box.visible = dev
	tab_box.add_child(dev_box)


## Runtime supplies presentation context only; no simulation fields or outcomes change here.
func set_level_context(context: Dictionary) -> void:
	if _level_context == context: return
	_level_context = context.duplicate(true)
	var bridge := str(context.get("id", "bridge")) == "bridge"
	help.text = ShipControls.help_text(dev, context)
	walk_caption.text = "Walk to (arrows and Enter)" if bridge else "Return to bridge"
	route_guide.text = ShipControls.route_hint(context)
	route_guide.visible = not bridge
	var focused := get_viewport().gui_get_focus_owner()
	for pair in WALK_TO:
		var b: Button = walk_buttons[pair[0]]
		b.visible = bridge or (pair[0] == "navigation" and context.get("can_walk_to_lift", true))
		b.text = pair[1] if bridge else "Walk to lift"
	var routes: Array = walk_buttons.values().filter(func(b: Button) -> bool: return b.visible)
	for i in routes.size():
		var b: Button = routes[i]
		b.focus_neighbor_top = b.get_path_to(routes[(i - 1 + routes.size()) % routes.size()])
		b.focus_neighbor_bottom = b.get_path_to(routes[(i + 1) % routes.size()])
	if tab_panel.visible and focused != null and tab_panel.is_ancestor_of(focused) and not focused.is_visible_in_tree():
		_focus_tab()
	_layout()


func _focus_tab() -> void:
	for b: BaseButton in tab_box.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return
	tab_panel.grab_focus()


func _binding_row(parent: Container, caption: String, field: String, fmt: String) -> DisplayBinding:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var themed: bool = parent.get_meta("themed", false)
	line.add_child(_caption(Label.new(), caption, themed))
	var b := DisplayBinding.new().bind(field, fmt)
	b.add_theme_font_size_override("font_size", 13)
	if themed: b.theme_type_variation = "HUDValue"
	line.add_child(b)
	_bindings_dirty = true
	return b


# ------------------------------------------------------------------ layout

func set_inline_partner_width(w: float) -> void:
	var clamped := maxf(0.0, w)
	if absf(inline_partner_width - clamped) <= 0.5:
		return
	inline_partner_width = clamped
	_layout()


func _fit_strip_slots(w: float) -> void:
	var wide := w >= 1440.0
	var where_cap := 240.0 if wide else 132.0
	var dist_cap := 210.0 if wide else 116.0
	var tag_cap := 110.0 if wide else 52.0
	for pair: Array in [[where, where_cap], [distance, dist_cap]]:
		var lbl: Label = pair[0]
		var cap: float = float(pair[1])
		if lbl.text.is_empty():
			lbl.custom_minimum_size.x = 0.0
			lbl.tooltip_text = ""
		else:
			var f: Font = lbl.get_theme_font("font")
			var nat_w: float = (f.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x + 2.0) if f != null else float(lbl.text.length()) * 6.5
			lbl.custom_minimum_size.x = ceilf(minf(nat_w, cap))
			lbl.tooltip_text = lbl.text if nat_w > cap else ""
	if view_tag.text.is_empty():
		view_tag.custom_minimum_size.x = 0.0
	else:
		var tf: Font = view_tag.get_theme_font("font")
		var tag_w: float = (tf.get_string_size(view_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x + 4.0) if tf != null else float(view_tag.text.length()) * 6.5
		view_tag.custom_minimum_size.x = ceilf(minf(tag_w, tag_cap))


func _layout() -> void:
	var w := size.x
	var h := size.y
	_fit_strip_slots(w)
	corner.reset_size()
	var corner_w := maxf(corner.size.x, corner.get_combined_minimum_size().x)
	var corner_end := corner.position.x + corner_w
	strip.reset_size()
	var natural_sw := strip.get_combined_minimum_size().x
	if inline_partner_width > 0.0:
		var max_sw := maxf(160.0, w - corner_end - 10.0 - 8.0 - inline_partner_width - 148.0)
		var sw := minf(natural_sw, max_sw)
		strip.size.x = sw
		var combined_w := sw + 8.0 + inline_partner_width
		var ideal_x := (w - combined_w) * 0.5
		var max_x := maxf(corner_end + 10.0, w - 148.0 - combined_w)
		strip.position = Vector2(clampf(ideal_x, corner_end + 10.0, max_x), 6.0)
	else:
		var sw := minf(natural_sw, maxf(160.0, w - 2.0 * (corner_w + 2.0 * MARGIN)))
		strip.size.x = sw
		strip.position = Vector2(maxf(0.0, (w - sw) * 0.5), 6.0)
	var cw := card_width()
	column.position = Vector2(w - cw - MARGIN, strip_bottom() + 8.0)
	column.size = Vector2(cw, 0.0)
	for id: String in cards:
		var c: Dictionary = cards[id]
		c.panel.custom_minimum_size.x = cw
		for b in c.body.find_children("*", "DisplayBinding", true, false):
			if (b as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
				(b as Label).custom_minimum_size.x = cw - 20.0
	prompt.size = Vector2(w - 2.0 * MARGIN, 24.0)
	prompt.position = Vector2(MARGIN, h - 24.0 - prompt.size.y)
	hint_label.custom_minimum_size.x = minf(340.0, maxf(100.0, w - 2.0 * MARGIN - 120.0))
	hint.reset_size()
	hint.position = Vector2((w - hint.size.x) * 0.5, prompt.position.y - 16.0 - hint.size.y)
	tab_panel.position = Vector2(MARGIN, strip_bottom() + 8.0)
	tab_panel.size = Vector2(minf(440.0, w * 0.45), maxf(120.0, h - tab_panel.position.y - 60.0))
	if tab_panel.visible: _fit_tab_controls(tab_box, tab_panel.size.x - 40.0)


## Keep the compact scrolling column readable at laptop UI zoom. Wrapping allows the
## container to shrink; a hard 400px text minimum used to widen the panel at 640/768px.
func _fit_tab_controls(n: Node, width: float) -> void:
	if n is Button:
		(n as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(n as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif n is Label:
		(n as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(n as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif n is GridContainer:
		(n as GridContainer).columns = 2 if width < 360.0 else 4
	for child in n.get_children(): _fit_tab_controls(child, width)


## A card is at most a third of the width less a gutter, so the column stays right of
## the centre third at any window size and UI scale.
func card_width() -> float:
	return minf(CARD_W, size.x / 3.0 - 2.0 * MARGIN)


func strip_bottom() -> float:
	return strip.position.y + strip.size.y


func toggle_tab() -> void:
	tab_panel.visible = not tab_panel.visible
	if tab_panel.visible:
		_layout()
		_focus_tab()
	else:
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and tab_panel.is_ancestor_of(focused): focused.release_focus()


# ------------------------------------------------------------------ cards

## Show (or refresh) a card; ttl > 0 hides it that many seconds later (display only).
## Returns its body for the caller to fill once.
func show_card(id: String, title: String, ttl := 0.0) -> VBoxContainer:
	if cards.has(id):
		var c: Dictionary = cards[id]
		if c.leaving:
			c.leaving = false
			c.born = now_s - FADE_IN_S * c.panel.modulate.a
		c.title.text = title
		c.expires = now_s + ttl if ttl > 0.0 else 0.0
		_order()
		return c.body
	var panel := PanelContainer.new()
	panel.name = "Card_" + id
	var themed := true # R2-BRIDGE-STYLE ST4: every card on the HUD theme
	panel.theme_type_variation = "HUDCard"
	panel.custom_minimum_size.x = card_width()
	panel.modulate.a = 0.0
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 13)
	t.theme_type_variation = "HUDCardTitle"
	box.add_child(t)
	var body := VBoxContainer.new()
	body.set_meta("themed", themed)
	body.add_theme_constant_override("separation", 2)
	box.add_child(body)
	column.add_child(panel)
	var pri := PRIORITY.find(id)
	cards[id] = {"panel": panel, "title": t, "body": body, "priority": pri if pri >= 0 else PRIORITY.size(), "born": now_s, "expires": now_s + ttl if ttl > 0.0 else 0.0, "leaving": false, "left_at": 0.0}
	_order()
	_bindings_dirty = true
	return body


func card_body(id: String) -> VBoxContainer:
	return cards[id].body if cards.has(id) else null


## A data line on a card: caption + a DisplayBinding on a view field.
func card_line(id: String, caption: String, field: String, fmt: String) -> DisplayBinding:
	return _binding_row(card_body(id), caption, field, fmt)


## A sim-derived text line (names may carry digits: TRAPPIST-1) shown through a binding on
## hud.cardtext.<key>; set_card_value() updates it.
func card_text(id: String, key: String, value: String) -> DisplayBinding:
	card_values[key] = value
	var b := DisplayBinding.new().bind("hud.cardtext." + key, "text")
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = card_width() - 20.0
	b.add_theme_font_size_override("font_size", 13)
	card_body(id).add_child(b)
	_bindings_dirty = true
	return b


func set_card_value(key: String, value: String) -> void:
	card_values[key] = value


func card_button(id: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 12)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	var body := card_body(id)
	var row: HFlowContainer = body.get_node_or_null("Buttons")
	if row == null:
		row = HFlowContainer.new()
		row.name = "Buttons"
		body.add_child(row)
	row.add_child(b)
	return b


## Start a card's fade-out; it is freed 0.6 s later.
func hide_card(id: String) -> void:
	if cards.has(id) and not cards[id].leaving:
		cards[id].leaving = true
		cards[id].left_at = now_s
		_order()


func has_card(id: String) -> bool:
	return cards.has(id) and not cards[id].leaving


## Cards by priority (leaving ones last); the first MAX_EXPANDED show their bodies.
func ordered() -> Array:
	var ids: Array = cards.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ca: Dictionary = cards[a]
		var cb: Dictionary = cards[b]
		if ca.leaving != cb.leaving:
			return cb.leaving
		return ca.priority < cb.priority if ca.priority != cb.priority else a < b)
	return ids


func expanded() -> Array:
	return ordered().filter(func(id: String) -> bool: return not cards[id].leaving and cards[id].body.visible)


func _order() -> void:
	var n := 0
	for id: String in ordered():
		var c: Dictionary = cards[id]
		column.move_child(c.panel, n)
		c.body.visible = not c.leaving and n < MAX_EXPANDED
		n += 1


## The fake-clock seam: every fade and card lifetime advances here, never on wall time.
func advance(dt: float) -> void:
	now_s += maxf(dt, 0.0)
	for id: String in cards.keys():
		var c: Dictionary = cards[id]
		if c.leaving:
			var a: float = 1.0 - (now_s - float(c.left_at)) / FADE_OUT_S
			if a <= 0.0:
				c.panel.queue_free()
				column.remove_child(c.panel)
				cards.erase(id)
				_bindings_dirty = true
				continue
			c.panel.modulate.a = minf(c.panel.modulate.a, a)
		else:
			c.panel.modulate.a = clampf((now_s - c.born) / FADE_IN_S, 0.0, 1.0)
			if c.expires > 0.0 and now_s >= c.expires:
				hide_card(id)
	_order()


# ------------------------------------------------------------------ data

## Show a view: the sim's world plus "hud" (where, distance, speed, home_caption, dwell)
## and "client" (warp) sections the demo builds from sim fields.
func update(view: Dictionary) -> void:
	_update_medium(view)
	var hud: Dictionary = view.get("hud", {})
	hud["cardtext"] = card_values
	hud["dwell"] = dwell_value
	view["hud"] = hud
	_last_view = view
	home_cap.text = str(hud.get("home_caption", "Earth"))
	if _bindings_dirty:
		_bindings = find_children("*", "DisplayBinding", true, false)
		_bindings_dirty = false
	for b: DisplayBinding in _bindings:
		if is_instance_valid(b):
			b.update_from(view)
	_place_dwell()
	speed.visible = not speed.text.is_empty()
	distance.visible = not distance.text.is_empty()
	_layout()


## New sessions are snapshots, not boundary events; never announce their initial medium.
func reset_medium(view: Dictionary) -> void:
	_medium_seen = str(GalaxyMap.field_value(view, "ship.ism.medium")) if IsmHud.supported(view) else ""
	_medium_tick = int(view.get("tick", -1))
	hide_card("medium_notice")
	hide_card("medium_here")


func _update_medium(view: Dictionary) -> void:
	var supported := IsmHud.supported(view)
	ism_details.visible = supported
	if not supported:
		reset_medium(view)
	else:
		var ism: Dictionary = view.ship.ism
		var current := str(ism.medium)
		var hud: Dictionary = view.get("hud", {})
		hud["ism"] = {"impacts": IsmHud.impact_text(ism), "route": IsmHud.route_text(view.get("journey", {}).get("plan", {}).get("media", []))}
		view["hud"] = hud
		var crossed: Array = ism.get("crossed_media", [])
		var tick := int(view.get("tick", -1))
		var notice := ""
		if crossed.size() > 1 and tick >= 0 and tick != _medium_tick:
			var lines := PackedStringArray()
			for i in range(1, crossed.size()):
				lines.append("Leaving %s\nEntering %s · n_H %s" % [IsmHud.medium_name(str(crossed[i - 1].name)), IsmHud.medium_name(str(crossed[i].name)), IsmHud.density_text(float(crossed[i].n_h_cm3))])
			notice = "\n".join(lines)
		elif not _medium_seen.is_empty() and current != _medium_seen:
			notice = "Leaving %s\nEntering %s · n_H %s" % [IsmHud.medium_name(_medium_seen), IsmHud.medium_name(current), IsmHud.density_text(float(ism.n_h_cm3))]
		if not notice.is_empty():
			show_card("medium_notice", "Medium boundary", 8.0)
			if card_body("medium_notice").get_child_count() == 0: card_text("medium_notice", "medium_notice", "")
			set_card_value("medium_notice", notice)
		_medium_seen = current
		_medium_tick = tick
		if has_card("medium_here"): set_card_value("medium_here", medium_here_text(view))
	if not cards.has("transit"): return
	var body := card_body("transit")
	var rows: VBoxContainer = body.get_node_or_null("IsmTransit")
	if rows == null and supported:
		rows = VBoxContainer.new()
		rows.name = "IsmTransit"
		body.add_child(rows)
		body.move_child(rows, mini(5, body.get_child_count() - 1)) # after ISM load
		for r in [["Medium", "ship.ism.medium", "ism_medium"], ["Density", "ship.ism.n_h_cm3", "ism_density"], ["Dust impacts", "hud.ism.impacts", "text"]]:
			# Long medium names/density/impact descriptions wrap within the right column.
			rows.add_child(_caption(Label.new(), r[0]))
			var b := DisplayBinding.new().bind(r[1], r[2])
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size.x = card_width() - 20.0
			b.add_theme_font_size_override("font_size", 12)
			rows.add_child(b)
		_bindings_dirty = true
	if rows != null: rows.visible = supported


func show_medium_here(view: Dictionary) -> bool:
	if not IsmHud.supported(view): return false
	show_card("medium_here", "Medium here")
	if card_body("medium_here").get_child_count() == 0:
		card_text("medium_here", "medium_here", "")
	set_card_value("medium_here", medium_here_text(view))
	update(view)
	return true


static func medium_here_text(view: Dictionary) -> String:
	return "%s\nn_H %s\n%s" % [IsmHud.medium_name(str(view.ship.ism.medium)), IsmHud.density_text(float(view.ship.ism.n_h_cm3)), IsmHud.impact_text(view.ship.ism)]


func set_view_tag(text: String) -> void:
	view_tag.text = text


func set_prompt(text: String) -> void:
	prompt.text = text


func show_hint(text: String) -> void:
	hint_label.text = text
	hint.visible = true
	_layout()


## The dwell label beside a point (canvas coordinates); "" hides it.
func set_dwell(text: String, at: Vector2) -> void:
	dwell_value = text
	dwell.visible = not text.is_empty()
	_dwell_at = at
	_place_dwell()


var _dwell_at := Vector2.ZERO


## Beside its point, but never into the card column (placed after the binding has its text).
func _place_dwell() -> void:
	if not dwell.visible:
		return
	dwell.reset_size()
	var x := minf(_dwell_at.x + 14.0, column.position.x - MARGIN - dwell.get_combined_minimum_size().x)
	dwell.position = Vector2(maxf(MARGIN, x), _dwell_at.y - 8.0)


## Everything the HUD shows as text (tests): strip, cards, prompt, and Tab details when open.
func all_text() -> String:
	var parts := PackedStringArray([ship_cap.text, ship_clock.text, home_cap.text, home_clock.text, where.text, distance.text, speed.text, view_tag.text])
	for id: String in ordered():
		var c: Dictionary = cards[id]
		if c.leaving:
			continue
		parts.append(c.title.text)
		for b in c.body.find_children("*", "Label", true, false):
			parts.append((b as Label).text)
	parts.append(prompt.text)
	if tab_panel.visible:
		parts.append(details.get_parsed_text())
	return "\n".join(parts)


## Years as a readable duration: seconds through years (display only).
static func duration_text(years: float) -> String:
	var s := years * 31557600.0
	if s < 120.0: return "%.0f s" % s
	if s < 7200.0: return "%.1f min" % (s / 60.0)
	if s < 172800.0: return "%.1f h" % (s / 3600.0)
	if years < 2.0: return "%.1f days" % (s / 86400.0)
	return "%.2f yr" % years
