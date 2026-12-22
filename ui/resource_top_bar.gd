class_name ResourceTopBar
extends PanelContainer
## Wave 10 Slice 6 (W10-UX): Crusader Kings / Civ-style top resource strip showing
## compact icon + number pills (Reaction Mass, Citizens, Biodome Reserves, Power/Hold,
## Upgrades & Compute, and Sol Earth Link) with live hover breakdown cards and 1-click
## drill-down into the owning console.
## Styled strictly via StapledonTheme (zero StyleBoxFlat.new(), zero add_theme_color_override).

signal pill_activated(resource_id: String, target_station: String)

const PILLS := [
	{"id": "mass", "icon": "mass", "title": "Reaction Mass", "hotkey": "M", "station": "navigation"},
	{"id": "citizens", "icon": "citizens", "title": "Citizens & Mood", "hotkey": "G", "station": "town"},
	{"id": "biodome", "icon": "biodome", "title": "Biodome Reserves", "hotkey": "G", "station": "town"},
	{"id": "power", "icon": "power", "title": "Reactor & Drive Hold", "hotkey": "U", "station": "voyage"},
	{"id": "compute", "icon": "compute", "title": "Upgrades & Compute", "hotkey": "G", "station": "town"},
	{"id": "earth_link", "icon": "earth_link", "title": "Sol Optical Link", "hotkey": "2", "station": "comms"},
]

const TOP_GAP := 4.0
const INLINE_GAP := 8.0
const CORNER_GAP := 12.0
const AI_BADGE_GUTTER := 204.0
const RIGHT_GUTTER := AI_BADGE_GUTTER

var consoles: Node = null
var row := HBoxContainer.new()
var pills := {} # id -> Button
var glyphs := {} # id -> ConsoleIcons.Glyph
var value_labels := {} # id -> Label
var is_inline := false
var _breakdowns := {} # id -> String
var _last_view := Vector2.ZERO
var _last_strip_bottom := -1.0
var _last_visible := false
var _last_strip_rect := Rect2()
var _last_strip_visible := false
var _last_corner_width := -1.0
var _last_pill_sig := ""
var session_deltas := {
	"power_pct": 0.0,
	"biodome_pct": 0.0,
	"sol_rd_pct": 0.0,
	"morale_pct": 0.0,
	"compute_used": 0,
}
var crew_assignment_deltas := {
	"power_pct": 0.0,
	"biodome_pct": 0.0,
	"sol_rd_pct": 0.0,
	"morale_pct": 0.0,
	"compute_used": 0,
}
var _last_world: Dictionary = {}
var _last_town: TownCouncilPanel = null


func _init(host: Node = null) -> void:
	consoles = host
	name = "ResourceTopBar"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	row.name = "ResourceTopBarRow"
	row.add_theme_constant_override("separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)

	for i in PILLS.size():
		var spec: Dictionary = PILLS[i]
		var rid := str(spec.id)
		var btn := Button.new()
		btn.name = "ResourcePill_" + rid
		btn.text = ""
		btn.theme_type_variation = "HUDFlat"
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(54.0, 24.0)
		btn.pressed.connect(_on_pill_pressed.bind(rid, str(spec.station)))

		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 3)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(inner)

		var glyph := ConsoleIcons.Glyph.new(str(spec.icon), Vector2(15, 15), StapledonTheme.CREAM, StapledonTheme.OCHRE_LIGHT)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(glyph)
		glyphs[rid] = glyph

		var lbl := Label.new()
		lbl.name = "Value_" + rid
		lbl.text = "--"
		lbl.theme_type_variation = "HUDValue"
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(lbl)
		value_labels[rid] = lbl

		_breakdowns[rid] = ""
		var title_s := str(spec.title)
		var hk_s := str(spec.hotkey)
		ConsoleIcons.bind_hover(btn, title_s, hk_s, func() -> String: return str(_breakdowns.get(rid, "")))

		row.add_child(btn)
		pills[rid] = btn

	refresh_from_sources({}, null)


func pill_button(id: String) -> Button:
	return pills.get(id) as Button


func value_text(id: String) -> String:
	var l := value_labels.get(id) as Label
	return l.text if l != null else ""


func should_show() -> bool:
	if consoles == null:
		return true
	if consoles.has_method("orbital_brief_open") and consoles.orbital_brief_open():
		return false
	if not consoles.strategy_mode:
		return false
	var d: Node = consoles.demo
	if d == null or not d.is_inside_tree():
		return false
	if d.has_method("body_closeup_open") and d.body_closeup_open():
		return false
	if d.get("setup_options") is Dictionary and not str((d.setup_options as Dictionary).get("record", "")).is_empty():
		return false
	if d.benchmark != null and d.benchmark.running:
		return false
	if d.sky_only:
		return false
	if consoles.command != null and consoles.command.visible:
		return false
	if d.crossing_review != null and d.crossing_review.visible:
		return false
	if consoles.has_method("_is_escape_flight_active") and bool(consoles.call("_is_escape_flight_active")):
		var focused_id := str(consoles.get("focused")) if consoles.get("focused") != null else ""
		if focused_id.is_empty():
			return false
	return true


func apply_action_deltas(d: Dictionary) -> void:
	if d.is_empty():
		return
	session_deltas["power_pct"] = float(session_deltas.get("power_pct", 0.0)) + float(d.get("power_pct", d.get("power", 0.0)))
	session_deltas["biodome_pct"] = float(session_deltas.get("biodome_pct", 0.0)) + float(d.get("biodome_pct", d.get("biodome", 0.0)))
	session_deltas["sol_rd_pct"] = float(session_deltas.get("sol_rd_pct", 0.0)) + float(d.get("sol_rd_pct", d.get("sol_rd", 0.0)))
	session_deltas["morale_pct"] = float(session_deltas.get("morale_pct", 0.0)) + float(d.get("morale_pct", d.get("morale", 0.0)))
	session_deltas["compute_used"] = int(session_deltas.get("compute_used", 0)) + int(d.get("compute_used", d.get("compute", 0)))
	_refresh_live_sources()


func set_crew_assignment_deltas(d: Dictionary) -> void:
	crew_assignment_deltas = {
		"power_pct": float(d.get("power_pct", d.get("power", 0.0))),
		"biodome_pct": float(d.get("biodome_pct", d.get("biodome", 0.0))),
		"sol_rd_pct": float(d.get("sol_rd_pct", d.get("sol_rd", 0.0))),
		"morale_pct": float(d.get("morale_pct", d.get("morale", 0.0))),
		"compute_used": int(d.get("compute_used", d.get("compute", 0))),
	}
	_refresh_live_sources()


func _total_delta_f(key: String) -> float:
	return float(session_deltas.get(key, 0.0)) + float(crew_assignment_deltas.get(key, 0.0))


func _total_delta_i(key: String) -> int:
	return int(session_deltas.get(key, 0)) + int(crew_assignment_deltas.get(key, 0))


func _refresh_live_sources() -> void:
	var world: Dictionary = _last_world
	var town: TownCouncilPanel = _last_town
	if consoles != null:
		var d: Node = consoles.demo
		if d != null:
			if d.journey_sim != null and d.journey_sim.world is Dictionary and not (d.journey_sim.world as Dictionary).is_empty():
				world = d.journey_sim.world
			elif d.sky_world is Dictionary:
				world = d.sky_world
		if consoles.town_council != null:
			town = consoles.town_council
	refresh_from_sources(world, town)
	if visible and consoles != null and consoles.demo != null and consoles.demo.ship_hud != null:
		layout_for(consoles.demo.ship_hud)


func bar_bottom() -> float:
	if not visible:
		return 0.0
	return position.y + maxf(size.y, get_combined_minimum_size().y)


func _has_ai_badge(hud: Control) -> bool:
	if consoles != null and consoles.has_method("has_ai_badge") and bool(consoles.call("has_ai_badge")):
		return true
	if hud != null and float(hud.get("top_right_gutter_x")) > 100.0:
		return true
	return false


func layout_for(hud: Control) -> void:
	if hud == null:
		return
	var vp := hud.size if hud.size.x > 0.0 else Vector2(1280.0, 720.0)
	var view_changed := vp != _last_view
	_last_view = vp
	custom_minimum_size = Vector2.ZERO
	reset_size()
	var bar_w := maxf(size.x, get_combined_minimum_size().x)
	var bar_h := maxf(size.y, get_combined_minimum_size().y)

	var strip_ctrl: Control = hud.get("strip") as Control
	var corner_ctrl: Control = hud.get("corner") as Control
	var corner_end := 10.0
	var corner_bottom := 0.0
	if corner_ctrl != null and corner_ctrl.visible:
		var cw := maxf(corner_ctrl.size.x, corner_ctrl.get_combined_minimum_size().x)
		var ch := maxf(corner_ctrl.size.y, corner_ctrl.get_combined_minimum_size().y)
		corner_end = corner_ctrl.position.x + cw
		corner_bottom = corner_ctrl.position.y + ch

	var strip_w := 0.0
	var strip_b := 40.0
	if strip_ctrl != null and strip_ctrl.visible:
		strip_w = strip_ctrl.get_combined_minimum_size().x
		strip_b = hud.strip_bottom() if hud.has_method("strip_bottom") else (strip_ctrl.position.y + maxf(strip_ctrl.size.y, strip_ctrl.get_combined_minimum_size().y))

	var has_ai := _has_ai_badge(hud)
	var gutter := maxf(AI_BADGE_GUTTER, float(hud.get("top_right_gutter_x")))
	var can_inline := (
		strip_ctrl != null and strip_ctrl.visible
		and hud.has_method("set_inline_partner_width")
		and (corner_end + CORNER_GAP + strip_w + INLINE_GAP + bar_w + gutter <= vp.x)
	)
	if can_inline:
		is_inline = true
		var prev_partner: float = float(hud.get("inline_partner_width"))
		hud.call("set_inline_partner_width", bar_w)
		if (view_changed or absf(strip_ctrl.size.x - strip_w) > 1.0) and absf(prev_partner - bar_w) <= 0.5 and hud.has_method("_layout"):
			hud.call("_layout")
		var strip_actual_w := maxf(strip_ctrl.size.x, strip_ctrl.get_combined_minimum_size().x)
		var strip_actual_h := maxf(strip_ctrl.size.y, strip_ctrl.get_combined_minimum_size().y)
		size = Vector2(bar_w, bar_h)
		var bar_x := strip_ctrl.position.x + strip_actual_w + INLINE_GAP
		if bar_x + bar_w > vp.x - gutter:
			# Guard against any caller invoking layout_for before top_right_gutter_x was pushed to ShipHud.
			strip_ctrl.position.x = maxf(corner_end + CORNER_GAP, vp.x - gutter - bar_w - INLINE_GAP - strip_actual_w)
			bar_x = strip_ctrl.position.x + strip_actual_w + INLINE_GAP
		var bar_y := strip_ctrl.position.y + maxf(0.0, (strip_actual_h - bar_h) * 0.5)
		position = Vector2(bar_x, bar_y)
		_last_strip_bottom = hud.strip_bottom() if hud.has_method("strip_bottom") else strip_b
	else:
		is_inline = false
		if hud.has_method("set_inline_partner_width"):
			var prev_partner: float = float(hud.get("inline_partner_width"))
			hud.call("set_inline_partner_width", 0.0)
			if view_changed and absf(prev_partner) <= 0.5 and hud.has_method("_layout"):
				hud.call("_layout")
		var w := minf(bar_w, maxf(320.0, vp.x - 24.0))
		size = Vector2(w, bar_h)
		var sb_now: float = hud.strip_bottom() if hud.has_method("strip_bottom") else strip_b
		var y_below := maxf(maxf(sb_now, corner_bottom) + TOP_GAP, 60.0 if has_ai else 0.0)
		position = Vector2(maxf(12.0, (vp.x - w) * 0.5), y_below)
		_last_strip_bottom = y_below - TOP_GAP


func advance() -> void:
	var want_show := should_show()
	var vis_changed := want_show != _last_visible or visible != want_show
	visible = want_show
	_last_visible = want_show
	var d: Node = consoles.demo if consoles != null else null
	if not visible:
		is_inline = false
		if d != null and d.ship_hud != null and d.ship_hud.has_method("set_inline_partner_width"):
			d.ship_hud.call("set_inline_partner_width", 0.0)
		return
	var world: Dictionary = {}
	if d.journey_sim != null and d.journey_sim.world is Dictionary and not (d.journey_sim.world as Dictionary).is_empty():
		world = d.journey_sim.world
	elif d.sky_world is Dictionary:
		world = d.sky_world
	var town: TownCouncilPanel = consoles.town_council if consoles != null else null
	refresh_from_sources(world, town)
	if d.ship_hud != null:
		var hud: Control = d.ship_hud
		var vp := hud.size if hud.size.x > 0.0 else Vector2(1280.0, 720.0)
		var strip_ctrl: Control = hud.get("strip") as Control
		var strip_vis := strip_ctrl != null and strip_ctrl.visible
		var strip_rect := Rect2(strip_ctrl.position, strip_ctrl.size) if strip_vis else Rect2()
		var corner_ctrl: Control = hud.get("corner") as Control
		var corner_w := maxf(corner_ctrl.size.x, corner_ctrl.get_combined_minimum_size().x) if (corner_ctrl != null and corner_ctrl.visible) else 0.0
		var pill_sig := "%s|%s|%s|%s|%s|%s" % [
			value_text("mass"), value_text("citizens"), value_text("biodome"),
			value_text("power"), value_text("compute"), value_text("earth_link")
		]
		var needs_layout := (
			vis_changed
			or vp != _last_view
			or strip_vis != _last_strip_visible
			or strip_rect != _last_strip_rect
			or absf(corner_w - _last_corner_width) > 0.5
			or pill_sig != _last_pill_sig
			or size.x <= 0.0
		)
		if needs_layout:
			layout_for(hud)
			_last_strip_visible = strip_ctrl != null and strip_ctrl.visible
			_last_strip_rect = Rect2(strip_ctrl.position, strip_ctrl.size) if _last_strip_visible else Rect2()
			_last_corner_width = corner_w
			_last_pill_sig = pill_sig


func refresh_from_sources(world: Dictionary, town: TownCouncilPanel = null) -> void:
	_last_world = world
	_last_town = town
	# 1. Reaction Mass (kg) from sim world.ledger.available_kg
	var avail_kg := 20000.0
	var radiated_j := 0.0
	var has_mass := false
	var ledger: Variant = world.get("ledger", null)
	if ledger is Dictionary:
		var ld := ledger as Dictionary
		if ld.has("available_kg"):
			avail_kg = float(ld.get("available_kg", 20000.0))
			has_mass = true
		elif ld.has("free_mass_kg"):
			avail_kg = float(ld.get("free_mass_kg", 20000.0))
			has_mass = true
		radiated_j = float(ld.get("radiated_j", 0.0))
	var mass_str := _format_mass_kg(avail_kg)
	var mass_lbl := value_labels["mass"] as Label
	mass_lbl.text = mass_str
	mass_lbl.theme_type_variation = "HUDWarn" if avail_kg < 250.0 else "HUDValue"
	_set_breakdown("mass", "Reaction Mass [M] — %s available inside the sealed Higgs bubble%s. Click to open Star Chart." % [
		mass_str,
		"" if not has_mass else (" · %s J radiated" % GalaxyMap.sci(radiated_j) if radiated_j > 0.0 else " · closed mass budget"),
	])
	_fit_pill("mass", mass_str)

	var civic_sec: Dictionary = world.get("civic", {}) if world.get("civic") is Dictionary else {}
	var civic_town: Dictionary = civic_sec.get("town", {}) if civic_sec.get("town") is Dictionary else {}
	var civic_contact: Dictionary = civic_sec.get("contact", {}) if civic_sec.get("contact") is Dictionary else {}

	# 2. Citizens & Mood (prefer Protocol 2.21 world["civic"].town when live, fallback to TownCouncilPanel)
	var pop := town.population_total if town != null else 1000
	if int(civic_town.get("total_headcount", 0)) > 0:
		pop = int(civic_town.get("total_headcount", pop))
	var pop_cap := town.population_cap if town != null else 1500
	var mood_word := "Calm"
	var mood_var := "HUDOk"
	if bool(civic_town.get("mutiny_deposed", false)) or bool(civic_town.get("confrontation_hold_pending", false)):
		mood_word = "Strained"
		mood_var = "HUDWarn"
	elif bool(civic_town.get("dissent_warning_active", false)):
		mood_word = "Restless"
		mood_var = "HUDWarn"
	elif town != null:
		if town.mood_badge != null and not town.mood_badge.text.is_empty():
			mood_word = town.mood_badge.text.replace("Town Mood:", "").strip_edges()
			mood_var = town.mood_badge.theme_type_variation
	var pop_str := _format_int_commas(pop)
	var morale_delta := _total_delta_f("morale_pct")
	if absf(morale_delta) >= 0.5:
		if morale_delta <= -5.0:
			mood_word = "Strained"
			mood_var = "HUDWarn"
		elif morale_delta >= 5.0 and mood_var != "HUDWarn":
			mood_word = "Uplifted"
			mood_var = "HUDOk"
	var morale_note := (" · Active morale %+d%%" % int(round(morale_delta))) if absf(morale_delta) >= 0.5 else ""
	var cit_lbl := value_labels["citizens"] as Label
	cit_lbl.text = pop_str
	cit_lbl.theme_type_variation = mood_var if mood_var in ["HUDOk", "HUDWarn", "HUDAccent"] else "HUDValue"
	(glyphs["citizens"] as ConsoleIcons.Glyph).set_colors(StapledonTheme.CREAM, StapledonTheme.CORAL if mood_var == "HUDWarn" else StapledonTheme.MINT)
	_set_breakdown("citizens", "Citizens & Mood [G] — %s / %s sealed aboard · Mood: %s%s. Click to open Commons Town." % [
		pop_str, _format_int_commas(pop_cap), mood_word, morale_note,
	])
	_fit_pill("citizens", pop_str)

	# 3. Biodome Reserves (Food & Water %)
	var garden_pct := int(town.bubble_resources.get("garden", 80)) if town != null else 80
	var water_pct := int(town.bubble_resources.get("water", 82)) if town != null else 82
	var beds_note := ""
	if civic_town.get("commons_beds") is Dictionary:
		var cb: Dictionary = civic_town["commons_beds"]
		beds_note = " · Beds %d%% staple / %d%% water" % [int(cb.get("staple_pct", 45)), int(cb.get("water_membrane_pct", 20))]
	var bio_delta := _total_delta_f("biodome_pct")
	var bio_avg := clampi(int(round((garden_pct + water_pct) * 0.5 + bio_delta)), 0, 100)
	var bio_note := (" · Active delta %+d%%" % int(round(bio_delta))) if absf(bio_delta) >= 0.5 else ""
	var bio_str := "%d%%" % bio_avg
	var bio_lbl := value_labels["biodome"] as Label
	bio_lbl.text = bio_str
	bio_lbl.theme_type_variation = "HUDWarn" if bio_avg < 45 else ("HUDOk" if bio_avg >= 75 else "HUDValue")
	(glyphs["biodome"] as ConsoleIcons.Glyph).set_colors(StapledonTheme.CREAM, StapledonTheme.MINT if bio_avg >= 75 else StapledonTheme.CORAL)
	_set_breakdown("biodome", "Biodome Reserves [G] — Food & Gardens %d%% · Water Loop %d%% · %d lit beds%s%s. Click to govern Commons." % [
		garden_pct, water_pct, town.total_lit_beds if town != null else 20, beds_note, bio_note,
	])
	_fit_pill("biodome", bio_str)

	# 4. Power / Drive Hold status
	var base_power_pct := int(town.bubble_resources.get("power", 88)) if town != null else 88
	var pwr_delta := _total_delta_f("power_pct")
	var power_pct := clampi(int(round(float(base_power_pct) + pwr_delta)), 0, 100)
	var heat_pct := int(town.bubble_resources.get("heat", 74)) if town != null else 74
	var hold_ok := true
	var ship_d: Variant = world.get("ship", null)
	if ship_d is Dictionary and (ship_d as Dictionary).get("ism") is Dictionary:
		var ism: Dictionary = (ship_d as Dictionary).get("ism")
		if float(ism.get("load_suns", 0.0)) > 8.0:
			hold_ok = false
	var pwr_note := (" · Active delta %+d%%" % int(round(pwr_delta))) if absf(pwr_delta) >= 0.5 else ""
	var pwr_str := ("%d%%" % power_pct) if hold_ok else "Hold!"
	var pwr_lbl := value_labels["power"] as Label
	pwr_lbl.text = pwr_str
	pwr_lbl.theme_type_variation = "HUDWarn" if (not hold_ok or power_pct < 45) else "HUDValue"
	_set_breakdown("power", "Reactor & Drive Hold [U] — Power %d%%%s · Thermal headroom %d%% · Drive Hold %s. Click to open Voyage console." % [
		power_pct, pwr_note, heat_pct, "OK" if hold_ok else "Strained",
	])
	_fit_pill("power", pwr_str)

	# 5. Upgrades & Compute Slots (prefer Protocol 2.21 world["civic"].town.blueprints when live)
	var fab_count := 0
	var total_bp := 12
	var ready_bp := 0
	var slots := 2
	if town != null and not town.blueprints.is_empty():
		total_bp = town.blueprints.size()
		for bp_v in town.blueprints:
			if bp_v is Dictionary:
				var bp := bp_v as Dictionary
				if bool(bp.get("fabricated", false)):
					fab_count += 1
					if str(bp.get("id", "")) == "bp_quantum_lattice_slot3":
						slots = maxi(slots, 3)
					elif str(bp.get("id", "")) == "bp_quantum_lattice_slot4":
						slots = maxi(slots, 4)
				elif bool(bp.get("discovered", false)):
					ready_bp += 1
	if civic_town.get("blueprints") is Dictionary:
		var cbp: Dictionary = civic_town["blueprints"]
		var c_fab: Array = cbp.get("fabricated", []) if cbp.get("fabricated") is Array else []
		var c_disc: Array = cbp.get("discovered", []) if cbp.get("discovered") is Array else []
		fab_count = maxi(fab_count, c_fab.size())
		if not c_disc.is_empty():
			ready_bp = maxi(0, c_disc.size() - c_fab.size())
		if cbp.get("unlocks") is Dictionary:
			var unl: Dictionary = cbp["unlocks"]
			if bool(unl.get("compute_slot_4", false)):
				slots = maxi(slots, 4)
			elif bool(unl.get("compute_slot_3", false)):
				slots = maxi(slots, 3)
	var comp_used := _total_delta_i("compute_used")
	var free_slots := clampi(slots - comp_used, 0, slots)
	var comp_str := ("%d/%d" % [free_slots, slots]) if comp_used != 0 else ("%d/%d" % [fab_count, total_bp])
	var comp_lbl := value_labels["compute"] as Label
	comp_lbl.text = comp_str
	if comp_used != 0:
		comp_lbl.theme_type_variation = "HUDWarn" if free_slots == 0 else "HUDAccent"
	else:
		comp_lbl.theme_type_variation = "HUDAccent" if ready_bp > 0 else "HUDValue"
	var comp_note := ("%d/%d free Archive compute slots (%d allocated)" % [free_slots, slots, comp_used]) if comp_used != 0 else ("%d Archive compute slots" % slots)
	_set_breakdown("compute", "Upgrades & Compute [G] — %d of %d upgrades built · %d ready schematics · %s. Click to build." % [
		fab_count, total_bp, ready_bp, comp_note,
	])
	_fit_pill("compute", comp_str)

	# 6. Sol Optical Link / Earth Readiness (prefer Protocol 2.21 world["civic"].contact when live)
	var earth_in_beam := bool(civic_contact.get("earth_in_beam", town.earth_in_beam if town != null else true))
	var has_readiness := civic_contact.has("earth_salvation_readiness")
	var sol_rd_delta := _total_delta_f("sol_rd_pct")
	var raw_readiness := clampf(float(civic_contact.get("earth_salvation_readiness", 0.0)), 0.0, 1.0) * 100.0
	var base_readiness := raw_readiness if (has_readiness and raw_readiness > 0.0) else (13.0 if absf(sol_rd_delta) >= 0.5 else raw_readiness)
	var readiness_pct := clampi(int(round(base_readiness + sol_rd_delta)), 0, 100)
	var rd_delta_note := (" (%+d%% active uplink)" % int(round(sol_rd_delta))) if absf(sol_rd_delta) >= 0.5 else ""
	var earth_text := "Sol Live"
	var earth_var := "HUDOk"
	var earth_detail := "Receiving terrestrial optical R&D stream"
	var earth_d: Variant = world.get("earth", null)
	if earth_d is Dictionary:
		var ed := earth_d as Dictionary
		var at_home := bool(ed.get("at_home", false))
		var in_beam := bool(ed.get("in_beam", earth_in_beam))
		earth_in_beam = at_home or in_beam
		if at_home:
			earth_text = ("Sol %d%%" % readiness_pct) if ((has_readiness and readiness_pct > 0) or absf(sol_rd_delta) >= 0.5) else "Sol 1.00×"
			earth_var = "HUDOk"
			earth_detail = "In Earth orbit · real-time optical link" + (" · Earth readiness %d%%%s" % [readiness_pct, rd_delta_note] if (has_readiness or absf(sol_rd_delta) >= 0.5) else "")
		elif in_beam:
			var ny := float(ed.get("newest_light_year", 0.0))
			earth_text = ("Sol %d%%" % readiness_pct) if absf(sol_rd_delta) >= 0.5 else ("Sol +%d y" % int(round(ny)))
			earth_var = "HUDAccent"
			earth_detail = "Inside Earth's Beam · newest light Earth +%0.1f yr" % ny + (" · Readiness %d%%%s" % [readiness_pct, rd_delta_note] if (has_readiness or absf(sol_rd_delta) >= 0.5) else "")
		else:
			earth_text = "Off-Beam"
			earth_var = "HUDWarn"
			earth_detail = "Outside Earth's optical beam · workshops self-reliant" + (" · Sol R&D %d%%%s" % [readiness_pct, rd_delta_note] if absf(sol_rd_delta) >= 0.5 else "")
	elif not earth_in_beam:
		earth_text = "Off-Beam"
		earth_var = "HUDWarn"
		earth_detail = "Outside Earth's optical beam"
	elif has_readiness or absf(sol_rd_delta) >= 0.5:
		earth_text = "Sol %d%%" % readiness_pct
		earth_detail = "Sol optical corridor active · Earth readiness %d%%%s" % [readiness_pct, rd_delta_note]
	var e_lbl := value_labels["earth_link"] as Label
	e_lbl.text = earth_text
	e_lbl.theme_type_variation = earth_var
	(glyphs["earth_link"] as ConsoleIcons.Glyph).set_colors(StapledonTheme.CREAM, StapledonTheme.MINT if earth_in_beam else StapledonTheme.CORAL)
	_set_breakdown("earth_link", "Sol Optical Link [2] — %s. Click to open Comms & Earth Feed." % earth_detail)
	_fit_pill("earth_link", earth_text)


func _set_breakdown(rid: String, text: String) -> void:
	_breakdowns[rid] = text
	var btn := pills.get(rid) as Button
	if btn != null:
		btn.tooltip_text = text


func _fit_pill(rid: String, val: String) -> void:
	var btn := pills.get(rid) as Button
	if btn != null:
		btn.custom_minimum_size = Vector2(maxf(50.0, 22.0 + val.length() * 5.8), 24.0)


func _on_pill_pressed(rid: String, station: String) -> void:
	pill_activated.emit(rid, station)
	if consoles == null:
		return
	if consoles.has_method("open_strategy_station"):
		consoles.open_strategy_station(station)
		if station == "town" and consoles.town_council != null:
			if rid == "compute":
				consoles.town_council.select_mode("upgrades")
			elif rid == "biodome":
				consoles.town_council.select_mode("families")


static func _format_mass_kg(kg: float) -> String:
	if kg >= 1000.0:
		return "%s kg" % _format_int_commas(int(round(kg)))
	return "%.1f kg" % kg


static func _format_int_commas(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	var rem := s.length()
	for i in s.length():
		if i > 0 and (rem - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" if neg else "") + out
