class_name MiniStarMap
extends PanelContainer
## Wave 15 Slice G: Bottom-right Galactic-Plane Mini Star Map / Star Radar.
## Collapsible HUDPanel anchored in the bottom-right corner of ShipConsoles.panel_layer.
## Projects nearby canonical stars, Sol + Sol optical beam cone, live ship position/heading
## (including Stage-1 Kerr-to-Sol return), and active planned/committed routes onto the
## Galactic (x, y) plane with vertical z-stalk ticks.
##
## Styled strictly via StapledonTheme (HUDPanel / HUDFlat): zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override.
## All numeric readouts are rendered via Control._draw() or Button.text / tooltip_text
## (zero unbound numeric Label children, keeping DisplayBinding.audit 100% clean).

signal star_chart_requested(star_id: String)
signal range_changed(mode_id: String, radius_ly: float)
signal collapsed_changed(is_collapsed: bool)

const STARS_PATH := "res://data/starmap/stars.json"
const NAMES_PATH := "res://data/starmap/names.json"

const EXPANDED_SIZE := Vector2(168.0, 162.0)
const COLLAPSED_SIZE := Vector2(132.0, 28.0)
const EDGE_MARGIN := 14.0
const CANVAS_MIN_SIZE := Vector2(144.0, 118.0)

const RANGE_MODES := [
	{"id": "15", "label": "15 ly", "radius_ly": 15.0},
	{"id": "60", "label": "60 ly", "radius_ly": 60.0},
	{"id": "326", "label": "326 ly", "radius_ly": 326.1564},
	{"id": "auto", "label": "Auto", "radius_ly": -1.0},
]

const EXTRA_CANONICAL_NAMES := {
	"Gaia DR3 2635476908753563008": "TRAPPIST-1",
	"CNS5:1142": "Aldebaran",
}

const FALLBACK_STARS := [
	{"id": "Gaia DR3 5853498713190525696", "name": "Proxima Centauri", "x": 2.9442, "y": -3.0568, "z": -0.1421, "dist_ly": 4.25, "vmag": 11.02, "teff": 2905.0},
	{"id": "CNS5:3627", "name": "Alpha Centauri A", "x": 3.091, "y": -3.018, "z": -0.052, "dist_ly": 4.32, "vmag": -0.01, "teff": 5550.0},
	{"id": "Gaia DR3 4472832130942575872", "name": "Barnard's Star", "x": 4.95, "y": 2.98, "z": 1.45, "dist_ly": 5.96, "vmag": 9.51, "teff": 3250.0},
	{"id": "CNS5:1676", "name": "Sirius A", "x": -5.77, "y": -6.24, "z": -1.33, "dist_ly": 8.60, "vmag": -1.44, "teff": 9597.0},
	{"id": "Gaia DR3 5164707970261890560", "name": "Epsilon Eridani", "x": -6.75, "y": -1.92, "z": -7.81, "dist_ly": 10.50, "vmag": 3.75, "teff": 5001.0},
	{"id": "Gaia DR3 1872046609345556480", "name": "61 Cygni A", "x": 1.51, "y": 11.24, "z": -1.16, "dist_ly": 11.40, "vmag": 5.23, "teff": 4394.0},
	{"id": "CNS5:1895", "name": "Procyon", "x": -9.29, "y": -6.20, "z": 2.58, "dist_ly": 11.46, "vmag": 0.40, "teff": 6582.0},
	{"id": "Gaia DR3 6412595290592307840", "name": "Epsilon Indi", "x": 7.26, "y": -3.21, "z": -8.83, "dist_ly": 11.87, "vmag": 4.71, "teff": 4675.0},
	{"id": "Gaia DR3 2452378776434477184", "name": "Tau Ceti", "x": -3.37, "y": 0.41, "z": -11.41, "dist_ly": 11.91, "vmag": 3.56, "teff": 5138.0},
	{"id": "CNS5:4912", "name": "Altair", "x": 11.11, "y": 12.23, "z": -2.59, "dist_ly": 16.73, "vmag": 0.77, "teff": 7550.0},
	{"id": "CNS5:4607", "name": "Vega", "x": 9.07, "y": 21.84, "z": 8.25, "dist_ly": 25.04, "vmag": 0.03, "teff": 9600.0},
	{"id": "CNS5:5665", "name": "Fomalhaut", "x": 9.98, "y": 3.73, "z": -22.75, "dist_ly": 25.13, "vmag": 1.16, "teff": 8590.0},
	{"id": "Gaia DR3 2635476908753563008", "name": "TRAPPIST-1", "x": 7.742, "y": 20.9465, "z": -33.9306, "dist_ly": 40.62, "vmag": 18.73, "teff": 2544.0},
	{"id": "CNS5:1142", "name": "Aldebaran", "x": -62.5167, "y": -1.0600, "z": -23.0646, "dist_ly": 66.64, "vmag": 0.87, "teff": 3910.0},
]

static var _cached_named_stars: Array = []
static var _cached_field_stars: Array = []
static var _cache_loaded := false

var consoles: Node = null
var collapsed := false
var range_index := 0

var vbox := VBoxContainer.new()
var header_row := HBoxContainer.new()
var title_button := Button.new()
var range_button := Button.new()
var collapse_button := Button.new()
var radar_canvas: RadarCanvas = null

# Float64 galactic coordinates (ly, Sol at origin).
var ship_gal_x := 0.0
var ship_gal_y := 0.0
var ship_gal_z := 0.0
var ship_heading_x := 0.0
var ship_heading_y := 1.0
var ship_heading_z := 0.0
var has_heading := false
var ship_in_transit := false

var has_route := false
var route_committed := false
var route_from_x := 0.0
var route_from_y := 0.0
var route_from_z := 0.0
var route_target_x := 0.0
var route_target_y := 0.0
var route_target_z := 0.0
var route_target_id := ""
var route_target_name := ""

var escape_active := false
var escape_origin_x := 0.0
var escape_origin_y := 0.0
var escape_origin_z := 0.0

var sol_beam_active := false
var sol_beam_dir_x := 1.0
var sol_beam_dir_y := 0.0

var anim_phase := 0.0
var _last_view := Vector2.ZERO
var _last_collapsed := false


func _init(host: Node = null) -> void:
	consoles = host
	name = "MiniStarMap"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_ensure_catalog_loaded()

	vbox.name = "MiniStarMapVBox"
	vbox.add_theme_constant_override("separation", 2)
	add_child(vbox)

	header_row.name = "HeaderRow"
	header_row.add_theme_constant_override("separation", 4)
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header_row)

	title_button.name = "TitleButton"
	title_button.text = "✦ Star Radar"
	title_button.theme_type_variation = "HUDFlat"
	title_button.focus_mode = Control.FOCUS_NONE
	title_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_button.add_theme_font_size_override("font_size", 10)
	title_button.tooltip_text = "Star Radar — Click to open Star Chart [M]"
	title_button.pressed.connect(_on_title_pressed)
	header_row.add_child(title_button)

	range_button.name = "RangeButton"
	range_button.text = str(RANGE_MODES[range_index]["label"])
	range_button.theme_type_variation = "HUDFlat"
	range_button.focus_mode = Control.FOCUS_NONE
	range_button.add_theme_font_size_override("font_size", 10)
	range_button.tooltip_text = "Cycle radar range (15 ly / 60 ly / 326 ly / Auto)"
	range_button.pressed.connect(cycle_range)
	header_row.add_child(range_button)

	collapse_button.name = "CollapseButton"
	collapse_button.text = "▾"
	collapse_button.theme_type_variation = "HUDFlat"
	collapse_button.focus_mode = Control.FOCUS_NONE
	collapse_button.add_theme_font_size_override("font_size", 11)
	collapse_button.tooltip_text = "Collapse Star Radar"
	collapse_button.pressed.connect(toggle_collapsed)
	header_row.add_child(collapse_button)

	radar_canvas = RadarCanvas.new(self)
	radar_canvas.name = "RadarCanvas"
	radar_canvas.custom_minimum_size = CANVAS_MIN_SIZE
	radar_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radar_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(radar_canvas)

	_apply_collapsed_state()
	layout_for(Vector2(1280.0, 720.0))


static func _ensure_catalog_loaded() -> void:
	if _cache_loaded:
		return
	_cache_loaded = true
	_cached_named_stars = []
	_cached_field_stars = []

	var name_by_id: Dictionary = EXTRA_CANONICAL_NAMES.duplicate()
	if FileAccess.file_exists(NAMES_PATH):
		var parsed_names: Variant = JSON.parse_string(FileAccess.get_file_as_string(NAMES_PATH))
		if parsed_names is Dictionary:
			var rows: Variant = (parsed_names as Dictionary).get("names", [])
			if rows is Array:
				for row_v: Variant in (rows as Array):
					if row_v is Dictionary:
						var rd := row_v as Dictionary
						var sid := str(rd.get("id", ""))
						var nm := str(rd.get("name", ""))
						if not sid.is_empty() and not nm.is_empty():
							name_by_id[sid] = nm

	if FileAccess.file_exists(STARS_PATH):
		var parsed_stars: Variant = JSON.parse_string(FileAccess.get_file_as_string(STARS_PATH))
		if parsed_stars is Dictionary:
			var stars_v: Variant = (parsed_stars as Dictionary).get("stars", [])
			if stars_v is Array:
				var named_raw: Array = []
				var bright_raw: Array = []
				for s_v: Variant in (stars_v as Array):
					if not (s_v is Dictionary):
						continue
					var s := s_v as Dictionary
					var sid := str(s.get("id", ""))
					var sx := float(s.get("x", 0.0))
					var sy := float(s.get("y", 0.0))
					var sz := float(s.get("z", 0.0))
					var dist_ly := float(s.get("dist_ly", sqrt(sx * sx + sy * sy + sz * sz)))
					var vmag := float(s.get("vmag", 99.0))
					var teff := float(s.get("teff", 5500.0))
					if name_by_id.has(sid):
						named_raw.append({
							"id": sid,
							"name": str(name_by_id[sid]),
							"x": sx,
							"y": sy,
							"z": sz,
							"dist_ly": dist_ly,
							"vmag": vmag,
							"teff": teff,
						})
					elif vmag < 5.6 and dist_ly > 0.1:
						bright_raw.append({
							"id": sid,
							"name": "",
							"x": sx,
							"y": sy,
							"z": sz,
							"dist_ly": dist_ly,
							"vmag": vmag,
							"teff": teff,
						})

				# Deduplicate binary companions sitting at the same position (keep brighter vmag).
				named_raw.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return float(a["vmag"]) < float(b["vmag"])
				)
				for cand: Dictionary in named_raw:
					var dup := false
					var cx := float(cand["x"])
					var cy := float(cand["y"])
					var cz := float(cand["z"])
					for kept: Dictionary in _cached_named_stars:
						var dx := cx - float(kept["x"])
						var dy := cy - float(kept["y"])
						var dz := cz - float(kept["z"])
						if dx * dx + dy * dy + dz * dz < 0.01:
							dup = true
							break
					if not dup:
						_cached_named_stars.append(cand)
				_cached_named_stars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return float(a["dist_ly"]) < float(b["dist_ly"])
				)

				bright_raw.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return float(a["vmag"]) < float(b["vmag"])
				)
				var max_field := mini(bright_raw.size(), 90)
				for i in max_field:
					_cached_field_stars.append(bright_raw[i])

	if _cached_named_stars.is_empty():
		for row: Dictionary in FALLBACK_STARS:
			_cached_named_stars.append(row.duplicate())


func named_stars() -> Array:
	_ensure_catalog_loaded()
	return _cached_named_stars


func field_stars() -> Array:
	_ensure_catalog_loaded()
	return _cached_field_stars


func should_show() -> bool:
	if consoles == null:
		return true
	if consoles.has_method("orbital_brief_open") and consoles.orbital_brief_open():
		return false
	if not bool(consoles.get("strategy_mode")):
		return false
	var focused_str := str(consoles.get("focused"))
	if not focused_str.is_empty():
		return false
	var cmd: Variant = consoles.get("command")
	if cmd != null and cmd is CanvasItem and (cmd as CanvasItem).visible:
		return false
	var d: Variant = consoles.get("demo")
	if d == null:
		return true
	if d is Node and not (d as Node).is_inside_tree():
		return false
	var opts: Variant = d.get("setup_options")
	if opts is Dictionary and not str((opts as Dictionary).get("record", "")).is_empty():
		return false
	if bool(d.get("sky_only")):
		return false
	var bench: Variant = d.get("benchmark")
	if bench != null and bool(bench.get("running")):
		return false
	var cr: Variant = d.get("crossing_review")
	if cr != null and cr is CanvasItem and (cr as CanvasItem).visible:
		return false
	var nav_win: Variant = d.get("navigation_window")
	if nav_win != null and nav_win is Window and (nav_win as Window).visible:
		return false
	if nav_win != null and nav_win is CanvasItem and (nav_win as CanvasItem).visible:
		return false
	return true


func range_mode_id() -> String:
	return str(RANGE_MODES[range_index]["id"])


func range_mode_label() -> String:
	return str(RANGE_MODES[range_index]["label"])


func set_range_index(idx: int) -> void:
	var n := RANGE_MODES.size()
	if n <= 0:
		return
	var next_idx := ((idx % n) + n) % n
	range_index = next_idx
	range_button.text = range_mode_label()
	if radar_canvas != null:
		radar_canvas.queue_redraw()
	range_changed.emit(range_mode_id(), effective_radius_ly())


func cycle_range() -> void:
	set_range_index(range_index + 1)


func step_range(delta: int) -> void:
	set_range_index(range_index + delta)


func set_collapsed(is_collapsed: bool) -> void:
	if collapsed == is_collapsed:
		return
	collapsed = is_collapsed
	_apply_collapsed_state()
	if _last_view.x > 0.0:
		layout_for(_last_view)
	collapsed_changed.emit(collapsed)


func toggle_collapsed() -> void:
	set_collapsed(not collapsed)


func _apply_collapsed_state() -> void:
	if radar_canvas != null:
		radar_canvas.visible = not collapsed
	range_button.visible = not collapsed
	collapse_button.text = "▴" if collapsed else "▾"
	collapse_button.tooltip_text = "Expand Star Radar" if collapsed else "Collapse Star Radar"
	title_button.tooltip_text = "Expand Star Radar" if collapsed else "Star Radar — Click to open Star Chart [M]"
	custom_minimum_size = COLLAPSED_SIZE if collapsed else EXPANDED_SIZE
	reset_size()


func _on_title_pressed() -> void:
	if collapsed:
		set_collapsed(false)
		return
	request_star_chart("")


func ship_dist_from_sol_ly() -> float:
	return sqrt(ship_gal_x * ship_gal_x + ship_gal_y * ship_gal_y + ship_gal_z * ship_gal_z)


func route_target_dist_from_sol_ly() -> float:
	if not has_route:
		return 0.0
	return sqrt(route_target_x * route_target_x + route_target_y * route_target_y + route_target_z * route_target_z)


func effective_radius_ly() -> float:
	var mode: Dictionary = RANGE_MODES[range_index]
	var fixed_r := float(mode["radius_ly"])
	if fixed_r > 0.0:
		return fixed_r
	var max_dist := maxf(ship_dist_from_sol_ly(), route_target_dist_from_sol_ly())
	if escape_active:
		var esc_d := sqrt(escape_origin_x * escape_origin_x + escape_origin_y * escape_origin_y + escape_origin_z * escape_origin_z)
		max_dist = maxf(max_dist, esc_d)
	return maxf(15.0, 1.35 * max_dist)


func radar_center_gal() -> Vector2:
	var r := effective_radius_ly()
	if range_mode_id() == "auto":
		return Vector2.ZERO
	var ship_d := sqrt(ship_gal_x * ship_gal_x + ship_gal_y * ship_gal_y)
	if ship_d <= r * 0.72:
		return Vector2.ZERO
	return Vector2(ship_gal_x, ship_gal_y)


func layout_for(vp: Vector2) -> void:
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	_last_view = vp
	_last_collapsed = collapsed
	var target_min := COLLAPSED_SIZE if collapsed else EXPANDED_SIZE
	custom_minimum_size = target_min
	reset_size()
	var w := maxf(size.x, target_min.x)
	var h := maxf(size.y, target_min.y)
	size = Vector2(w, h)
	var x := maxf(EDGE_MARGIN, vp.x - w - EDGE_MARGIN)
	var y := maxf(EDGE_MARGIN, vp.y - h - EDGE_MARGIN)
	position = Vector2(x, y)


func _viewport_size_from_host() -> Vector2:
	if consoles != null:
		var d: Variant = consoles.get("demo")
		if d != null:
			var hud: Variant = d.get("ship_hud")
			if hud is Control and (hud as Control).size.x > 0.0:
				return (hud as Control).size
	var vp := get_viewport()
	if vp != null:
		var r := vp.get_visible_rect().size
		if r.x > 0.0 and r.y > 0.0:
			return r
	return Vector2(1280.0, 720.0)


func hydrate_from_world(world: Dictionary, escape_ctrl: Object = null) -> void:
	var pos_found := false
	has_heading = false
	ship_in_transit = false
	has_route = false
	route_committed = false
	route_target_id = ""
	route_target_name = ""
	sol_beam_active = false
	escape_active = false

	var ship_v: Variant = world.get("ship")
	if ship_v is Dictionary:
		var sd := ship_v as Dictionary
		var h_v: Variant = sd.get("heading")
		if h_v is Dictionary:
			var hd := h_v as Dictionary
			var hx := float(hd.get("x", 0.0))
			var hy := float(hd.get("y", 0.0))
			var hz := float(hd.get("z", 0.0))
			var hm := sqrt(hx * hx + hy * hy + hz * hz)
			if hm > 1.0e-9 and is_finite(hm):
				ship_heading_x = hx / hm
				ship_heading_y = hy / hm
				ship_heading_z = hz / hm
				has_heading = true

		var pos_v: Variant = sd.get("pos")
		if pos_v is Dictionary:
			var pd := pos_v as Dictionary
			ship_gal_x = float(pd.get("x", 0.0))
			ship_gal_y = float(pd.get("y", 0.0))
			ship_gal_z = float(pd.get("z", 0.0))
			pos_found = true
		elif sd.get("origin") is Dictionary:
			var od := sd.get("origin") as Dictionary
			var ox := float(od.get("x", 0.0))
			var oy := float(od.get("y", 0.0))
			var oz := float(od.get("z", 0.0))
			var dx_scalar := float(sd.get("x", 0.0)) - float(sd.get("x0", 0.0))
			if has_heading:
				ship_gal_x = ox + dx_scalar * ship_heading_x
				ship_gal_y = oy + dx_scalar * ship_heading_y
				ship_gal_z = oz + dx_scalar * ship_heading_z
			else:
				ship_gal_x = ox
				ship_gal_y = oy
				ship_gal_z = oz
			pos_found = true

		var phase := str(sd.get("phase", ""))
		if phase == "boosting" or phase == "cruising" or phase == "braking":
			ship_in_transit = true

	if not pos_found:
		ship_gal_x = 0.0
		ship_gal_y = 0.0
		ship_gal_z = 0.0

	# Active Stage-1 Kerr Ergosphere -> Sol return enrichment.
	if escape_ctrl != null and escape_ctrl.has_method("is_active") and bool(escape_ctrl.call("is_active")):
		escape_active = true
		var em_ly := float(escape_ctrl.get("emergence_ly"))
		if not is_finite(em_ly) or em_ly <= 0.0:
			em_ly = 3.995
		var dir_x := ship_heading_x if has_heading else 0.0
		var dir_y := ship_heading_y if has_heading else -0.6
		var dir_z := ship_heading_z if has_heading else -0.8
		var e1_v: Variant = escape_ctrl.get("_e1")
		if e1_v is PackedFloat64Array and (e1_v as PackedFloat64Array).size() == 3:
			var e1 := e1_v as PackedFloat64Array
			var em := sqrt(e1[0] * e1[0] + e1[1] * e1[1] + e1[2] * e1[2])
			if em > 1.0e-9 and is_finite(em):
				dir_x = e1[0] / em
				dir_y = e1[1] / em
				dir_z = e1[2] / em
		escape_origin_x = -dir_x * em_ly
		escape_origin_y = -dir_y * em_ly
		escape_origin_z = -dir_z * em_ly
		if not pos_found or ship_dist_from_sol_ly() < 1.0e-6:
			var ep := str(escape_ctrl.get("escape_phase"))
			var frac := 0.0
			if ep == "relativistic_return":
				var act2_s := float(escape_ctrl.get("act2_elapsed_s"))
				frac = clampf(act2_s / 60.0, 0.0, 0.96)
			elif ep == "solar_flyby" or ep == "earth_arrival":
				frac = 0.99
			var rem := em_ly * (1.0 - frac)
			ship_gal_x = -dir_x * rem
			ship_gal_y = -dir_y * rem
			ship_gal_z = -dir_z * rem
		if not has_heading:
			ship_heading_x = dir_x
			ship_heading_y = dir_y
			ship_heading_z = dir_z
			has_heading = true

	# Journey plan / committed route.
	var j_v: Variant = world.get("journey")
	if j_v is Dictionary:
		var jd := j_v as Dictionary
		var j_state := str(jd.get("state", ""))
		var plan_v: Variant = jd.get("plan")
		if plan_v is Dictionary and not (plan_v as Dictionary).is_empty():
			var pd := plan_v as Dictionary
			var tgt_v: Variant = pd.get("target")
			if tgt_v is Dictionary:
				var td := tgt_v as Dictionary
				var tp_v: Variant = td.get("pos")
				if tp_v is Dictionary:
					var tp := tp_v as Dictionary
					route_target_x = float(tp.get("x", 0.0))
					route_target_y = float(tp.get("y", 0.0))
					route_target_z = float(tp.get("z", 0.0))
					route_target_id = str(td.get("id", ""))
					route_target_name = _resolve_star_name(route_target_id, str(td.get("name", "")))
					has_route = true
					route_committed = ship_in_transit or j_state == "committed" or j_state == "in_transit"
					var dep_v: Variant = pd.get("departure")
					if dep_v is Dictionary:
						var dd := dep_v as Dictionary
						route_from_x = float(dd.get("x", ship_gal_x))
						route_from_y = float(dd.get("y", ship_gal_y))
						route_from_z = float(dd.get("z", ship_gal_z))
					else:
						route_from_x = ship_gal_x
						route_from_y = ship_gal_y
						route_from_z = ship_gal_z
					if not has_heading:
						var rx := route_target_x - ship_gal_x
						var ry := route_target_y - ship_gal_y
						var rz := route_target_z - ship_gal_z
						var rm := sqrt(rx * rx + ry * ry + rz * rz)
						if rm > 1.0e-9:
							ship_heading_x = rx / rm
							ship_heading_y = ry / rm
							ship_heading_z = rz / rm
							has_heading = true

	# Fallback route to Sol while Stage-1 Kerr return is active and no explicit plan target exists.
	if escape_active and not has_route:
		has_route = true
		route_committed = true
		route_from_x = escape_origin_x
		route_from_y = escape_origin_y
		route_from_z = escape_origin_z
		route_target_x = 0.0
		route_target_y = 0.0
		route_target_z = 0.0
		route_target_id = "sol"
		route_target_name = "Sol"

	# Sol optical beam / light-cone arc when earth.in_beam is live.
	var e_v: Variant = world.get("earth")
	if e_v is Dictionary:
		var ed := e_v as Dictionary
		var in_beam := bool(ed.get("in_beam", false))
		var beam_v: Variant = ed.get("beam")
		if in_beam:
			sol_beam_active = true
			if beam_v is Dictionary and (beam_v as Dictionary).get("port") is Dictionary:
				var bp := (beam_v as Dictionary).get("port") as Dictionary
				var bx := float(bp.get("x", ship_gal_x))
				var by := float(bp.get("y", ship_gal_y))
				var bm := sqrt(bx * bx + by * by)
				if bm > 1.0e-6:
					sol_beam_dir_x = bx / bm
					sol_beam_dir_y = by / bm
				else:
					sol_beam_dir_x = 1.0
					sol_beam_dir_y = 0.0
			else:
				var sm := sqrt(ship_gal_x * ship_gal_x + ship_gal_y * ship_gal_y)
				if sm > 1.0e-6:
					sol_beam_dir_x = ship_gal_x / sm
					sol_beam_dir_y = ship_gal_y / sm
				else:
					sol_beam_dir_x = 1.0
					sol_beam_dir_y = 0.0

	if radar_canvas != null:
		radar_canvas.queue_redraw()


func _resolve_star_name(star_id: String, fallback_name: String) -> String:
	if star_id == "sol":
		return "Sol"
	if not fallback_name.is_empty():
		return fallback_name
	for s: Dictionary in named_stars():
		if str(s["id"]) == star_id:
			return str(s["name"])
	return star_id


func advance(dt: float = 0.016) -> void:
	var want_show := should_show()
	visible = want_show
	if not visible:
		return
	anim_phase = fmod(anim_phase + maxf(dt, 0.0), TAU * 100.0)

	var world: Dictionary = {}
	var ec: Object = null
	if consoles != null:
		var d: Variant = consoles.get("demo")
		if d != null:
			var jsim: Variant = d.get("journey_sim")
			if jsim != null and jsim.get("world") is Dictionary and not (jsim.get("world") as Dictionary).is_empty():
				world = jsim.get("world") as Dictionary
			elif d.get("sky_world") is Dictionary:
				world = d.get("sky_world") as Dictionary
			var ec_v: Variant = d.get("escape_controller")
			if ec_v is Object:
				ec = ec_v as Object

	if not world.is_empty() or ec != null:
		hydrate_from_world(world, ec)

	var vp := _viewport_size_from_host()
	if vp != _last_view or collapsed != _last_collapsed or size.x <= 0.0:
		layout_for(vp)
	elif radar_canvas != null and not collapsed:
		radar_canvas.queue_redraw()


func request_star_chart(star_id: String = "") -> void:
	star_chart_requested.emit(star_id)
	if consoles == null:
		return
	var d: Variant = consoles.get("demo")
	var nav_already_open := false
	if d != null:
		var nw: Variant = d.get("navigation_window")
		if nw is Window and (nw as Window).visible:
			nav_already_open = true
		elif nw is CanvasItem and (nw as CanvasItem).visible:
			nav_already_open = true
	if not nav_already_open:
		var dock: Variant = consoles.get("strategy_dock")
		if dock != null and dock.has_method("trigger"):
			dock.call("trigger", "navigation")
		elif consoles.has_method("open_strategy_station"):
			consoles.call("open_strategy_station", "navigation")
	if d != null and not star_id.is_empty():
		var jm: Variant = d.get("journey_map")
		if jm != null:
			if star_id == "sol":
				if jm.has_method("centre_on_ship"):
					jm.call("centre_on_ship")
			else:
				if jm.has_method("select_by_id"):
					jm.call("select_by_id", star_id)
				if jm.has_method("index_of") and jm.has_method("frame_star"):
					var idx := int(jm.call("index_of", star_id))
					if idx >= 0:
						jm.call("frame_star", idx)


static func spectral_color(teff: float) -> Color:
	if teff >= 9000.0:
		return Color("#C6E4FF")
	if teff >= 6500.0:
		return Color("#EEF4FF")
	if teff >= 5000.0:
		return StapledonTheme.CREAM
	if teff >= 3700.0:
		return StapledonTheme.OCHRE_LIGHT
	return StapledonTheme.CORAL


class RadarCanvas extends Control:
	const Z_STALK_SCALE := 0.24
	const MAX_Z_STALK_PX := 12.0
	const PICK_RADIUS_PX := 11.0

	var owner_map: MiniStarMap = null
	var hovered_star: Dictionary = {}
	var _projected_hits: Array = []

	func _init(parent_map: MiniStarMap = null) -> void:
		owner_map = parent_map
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		tooltip_text = "Star Radar — Click to open Star Chart [M] · Scroll to zoom"

	func _dial_center() -> Vector2:
		return Vector2(size.x * 0.5, size.y * 0.5)

	func _dial_radius() -> float:
		return maxf(24.0, minf(size.x, size.y) * 0.44)

	func _project_gal(gx: float, gy: float, gz: float, center_gal: Vector2, px_per_ly: float) -> Dictionary:
		var dial_c := _dial_center()
		var dx := gx - center_gal.x
		var dy := gy - center_gal.y
		var base := Vector2(dial_c.x + dx * px_per_ly, dial_c.y - dy * px_per_ly)
		var z_px := clampf(gz * px_per_ly * Z_STALK_SCALE, -MAX_Z_STALK_PX, MAX_Z_STALK_PX)
		var pt := Vector2(base.x, base.y - z_px)
		return {"base": base, "pt": pt, "z_px": z_px}

	func _gui_input(event: InputEvent) -> void:
		if owner_map == null:
			return
		if event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			_update_hover(mm.position)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if not mb.pressed:
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				owner_map.step_range(-1)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				owner_map.step_range(1)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				_update_hover(mb.position)
				var clicked_id := str(hovered_star.get("id", ""))
				owner_map.request_star_chart(clicked_id)
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT:
			if not hovered_star.is_empty():
				hovered_star = {}
				_refresh_default_tooltip()
				queue_redraw()

	func _refresh_default_tooltip() -> void:
		if owner_map == null:
			return
		var r := owner_map.effective_radius_ly()
		tooltip_text = "Star Radar · %.0f ly range — Click to open Star Chart [M] · Scroll to zoom" % r

	func _pick_hit_at(pos: Vector2) -> Dictionary:
		var best: Dictionary = {}
		var best_d2 := PICK_RADIUS_PX * PICK_RADIUS_PX
		for h: Dictionary in _projected_hits:
			var pt := h["pt"] as Vector2
			var d2 := pt.distance_squared_to(pos)
			if d2 <= best_d2:
				best_d2 = d2
				best = h
		return best

	func _update_hover(pos: Vector2) -> void:
		var hit := _pick_hit_at(pos)
		var prev_id := str(hovered_star.get("id", ""))
		var next_id := str(hit.get("id", ""))
		hovered_star = hit
		if hit.is_empty():
			_refresh_default_tooltip()
		else:
			var nm := str(hit.get("name", ""))
			var dist_ly := float(hit.get("dist_ly", 0.0))
			if next_id == "sol" and dist_ly < 0.05:
				tooltip_text = "Sol · Home system — Click to open Star Chart [M]"
			else:
				tooltip_text = "%s · %.1f ly — Click to open Star Chart [M]" % [nm, dist_ly]
		if prev_id != next_id:
			queue_redraw()

	func _octagon_points(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 8:
			var a := (float(i) + 0.5) * TAU / 8.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts

	func _draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float, dash_len: float = 4.0, gap_len: float = 3.0) -> void:
		var total := a.distance_to(b)
		if total <= 0.5:
			return
		var dir := (b - a) / total
		var pos := 0.0
		while pos < total:
			var seg_end := minf(pos + dash_len, total)
			draw_line(a + dir * pos, a + dir * seg_end, col, width, true)
			pos += dash_len + gap_len

	func _draw() -> void:
		if owner_map == null or size.x < 8.0 or size.y < 8.0:
			return
		_projected_hits.clear()

		var dial_c := _dial_center()
		var dial_r := _dial_radius()
		var range_ly := maxf(1.0, owner_map.effective_radius_ly())
		var px_per_ly := dial_r / range_ly
		var center_gal := owner_map.radar_center_gal()
		var font: Font = get_theme_default_font()

		# 1. Octagonal dark-ink & brass radar plate.
		var oct := _octagon_points(dial_c, dial_r + 3.0)
		draw_colored_polygon(oct, Color(StapledonTheme.NIGHT, 0.78))
		var oct_closed := oct.duplicate()
		oct_closed.append(oct[0])
		draw_polyline(oct_closed, Color(StapledonTheme.OCHRE, 0.52), 1.2, true)

		# 2. Concentric range rings at 0.5 R and 1.0 R + galactic crosshair axes.
		draw_arc(dial_c, dial_r * 0.5, 0.0, TAU, 48, Color(StapledonTheme.OCHRE, 0.24), 1.0, true)
		draw_arc(dial_c, dial_r, 0.0, TAU, 64, Color(StapledonTheme.OCHRE, 0.42), 1.0, true)
		draw_line(Vector2(dial_c.x - dial_r, dial_c.y), Vector2(dial_c.x + dial_r, dial_c.y), Color(StapledonTheme.CREAM, 0.12), 1.0, true)
		draw_line(Vector2(dial_c.x, dial_c.y - dial_r), Vector2(dial_c.x, dial_c.y + dial_r), Color(StapledonTheme.CREAM, 0.12), 1.0, true)

		# Subtle Galactic Centre directional marker on +x edge.
		if font != null:
			draw_string(font, Vector2(dial_c.x + dial_r - 12.0, dial_c.y - 3.0), "GC", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(StapledonTheme.OCHRE_LIGHT, 0.55))

		# 3. Sol Optical Beam / Light-Cone arc (when earth.in_beam is true).
		var sol_proj := _project_gal(0.0, 0.0, 0.0, center_gal, px_per_ly)
		var sol_pt := sol_proj["pt"] as Vector2
		if owner_map.sol_beam_active and sol_pt.distance_to(dial_c) <= dial_r + 12.0:
			var beam_angle := atan2(-owner_map.sol_beam_dir_y, owner_map.sol_beam_dir_x)
			var half_spread := 0.28
			var cone_len := dial_r * 0.82
			var cone_pts := PackedVector2Array([sol_pt])
			for step in 9:
				var a := lerpf(beam_angle - half_spread, beam_angle + half_spread, float(step) / 8.0)
				cone_pts.append(sol_pt + Vector2(cos(a), sin(a)) * cone_len)
			draw_colored_polygon(cone_pts, Color(StapledonTheme.TEAL_LIGHT, 0.14))
			var pulse_u := fposmod(owner_map.anim_phase * 0.45, 1.0)
			var wave_r := maxf(6.0, cone_len * pulse_u)
			draw_arc(sol_pt, wave_r, beam_angle - half_spread, beam_angle + half_spread, 16, Color(StapledonTheme.TEAL_LIGHT, 0.55 * (1.0 - pulse_u)), 1.3, true)
			draw_arc(sol_pt, cone_len * 0.55, beam_angle - half_spread, beam_angle + half_spread, 16, Color(StapledonTheme.OCHRE_LIGHT, 0.30), 1.0, true)

		# 4. Background bright catalogue stars (subtle dim field dots).
		for fs: Dictionary in owner_map.field_stars():
			var fp := _project_gal(float(fs["x"]), float(fs["y"]), float(fs["z"]), center_gal, px_per_ly)
			var fbase := fp["base"] as Vector2
			if fbase.distance_to(dial_c) > dial_r - 2.0:
				continue
			var fpt := fp["pt"] as Vector2
			draw_circle(fpt, 1.1, Color(StapledonTheme.CREAM, 0.28))

		# 5. Canonical named stars with vertical z-stalk ticks.
		var hov_id := str(hovered_star.get("id", ""))
		for ns: Dictionary in owner_map.named_stars():
			var sx := float(ns["x"])
			var sy := float(ns["y"])
			var sz := float(ns["z"])
			var sp := _project_gal(sx, sy, sz, center_gal, px_per_ly)
			var base_pt := sp["base"] as Vector2
			if base_pt.distance_to(dial_c) > dial_r - 1.0:
				continue
			var pt := sp["pt"] as Vector2
			var z_px := float(sp["z_px"])
			var col := MiniStarMap.spectral_color(float(ns.get("teff", 5500.0)))
			if absf(z_px) >= 1.5:
				draw_line(base_pt, pt, Color(col, 0.38), 1.0, true)
				draw_line(base_pt + Vector2(-1.6, 0.0), base_pt + Vector2(1.6, 0.0), Color(col, 0.34), 1.0, true)
			var vmag := float(ns.get("vmag", 8.0))
			var dot_r := 2.6 if vmag < 1.5 else (2.1 if vmag < 6.0 else 1.7)
			draw_circle(pt, dot_r, col)
			var sid := str(ns["id"])
			if sid == hov_id:
				draw_arc(pt, dot_r + 3.2, 0.0, TAU, 20, StapledonTheme.OCHRE_LIGHT, 1.2, true)
			var d_ship := sqrt(
				(sx - owner_map.ship_gal_x) * (sx - owner_map.ship_gal_x)
				+ (sy - owner_map.ship_gal_y) * (sy - owner_map.ship_gal_y)
				+ (sz - owner_map.ship_gal_z) * (sz - owner_map.ship_gal_z)
			)
			_projected_hits.append({
				"id": sid,
				"name": str(ns["name"]),
				"dist_ly": d_ship,
				"pt": pt,
			})

		# 6. Active planned / committed route line & pulsing destination ring.
		var ship_proj := _project_gal(owner_map.ship_gal_x, owner_map.ship_gal_y, owner_map.ship_gal_z, center_gal, px_per_ly)
		var ship_pt := ship_proj["pt"] as Vector2
		var ship_base := ship_proj["base"] as Vector2

		if owner_map.has_route:
			var from_proj := _project_gal(owner_map.route_from_x, owner_map.route_from_y, owner_map.route_from_z, center_gal, px_per_ly)
			var tgt_proj := _project_gal(owner_map.route_target_x, owner_map.route_target_y, owner_map.route_target_z, center_gal, px_per_ly)
			var from_pt := from_proj["pt"] as Vector2
			var tgt_pt := tgt_proj["pt"] as Vector2
			var tgt_base := tgt_proj["base"] as Vector2
			var tgt_z := float(tgt_proj["z_px"])
			if owner_map.route_committed:
				draw_line(from_pt, ship_pt, Color(StapledonTheme.TEAL_LIGHT, 0.35), 1.1, true)
				draw_line(ship_pt, tgt_pt, StapledonTheme.TEAL_LIGHT, 1.6, true)
			else:
				_draw_dashed_line(ship_pt, tgt_pt, StapledonTheme.OCHRE_LIGHT, 1.4, 4.0, 3.0)
			if absf(tgt_z) >= 1.5 and tgt_base.distance_to(dial_c) <= dial_r + 8.0:
				draw_line(tgt_base, tgt_pt, Color(StapledonTheme.OCHRE_LIGHT, 0.45), 1.0, true)
			var pulse := 0.5 + 0.5 * sin(owner_map.anim_phase * 3.2)
			var ring_col := StapledonTheme.TEAL_LIGHT if owner_map.route_committed else StapledonTheme.OCHRE_LIGHT
			draw_arc(tgt_pt, 4.2 + pulse * 2.4, 0.0, TAU, 24, Color(ring_col, 0.85 - pulse * 0.35), 1.3, true)
			draw_circle(tgt_pt, 2.2, ring_col)
			if not owner_map.route_target_id.is_empty() and owner_map.route_target_id != "sol":
				var already_hit := false
				for h: Dictionary in _projected_hits:
					if str(h["id"]) == owner_map.route_target_id:
						already_hit = true
						break
				if not already_hit:
					var d_tgt := sqrt(
						(owner_map.route_target_x - owner_map.ship_gal_x) * (owner_map.route_target_x - owner_map.ship_gal_x)
						+ (owner_map.route_target_y - owner_map.ship_gal_y) * (owner_map.route_target_y - owner_map.ship_gal_y)
						+ (owner_map.route_target_z - owner_map.ship_gal_z) * (owner_map.route_target_z - owner_map.ship_gal_z)
					)
					_projected_hits.append({
						"id": owner_map.route_target_id,
						"name": owner_map.route_target_name,
						"dist_ly": d_tgt,
						"pt": tgt_pt,
					})

		# 7. Sol golden marker.
		if sol_pt.distance_to(dial_c) <= dial_r + 2.0:
			draw_circle(sol_pt, 4.6, Color(StapledonTheme.OCHRE, 0.28))
			draw_circle(sol_pt, 2.8, StapledonTheme.OCHRE_LIGHT)
			draw_circle(sol_pt, 1.5, StapledonTheme.CREAM)
			if hov_id == "sol":
				draw_arc(sol_pt, 6.2, 0.0, TAU, 20, StapledonTheme.OCHRE_LIGHT, 1.2, true)
			_projected_hits.append({
				"id": "sol",
				"name": "Sol",
				"dist_ly": owner_map.ship_dist_from_sol_ly(),
				"pt": sol_pt,
			})

		# 8. Ship live position & heading chevron.
		if absf(float(ship_proj["z_px"])) >= 1.5:
			draw_line(ship_base, ship_pt, Color(StapledonTheme.TEAL_LIGHT, 0.55), 1.0, true)
		var ship_angle := -PI * 0.5
		if owner_map.has_heading:
			var h2 := Vector2(owner_map.ship_heading_x, -owner_map.ship_heading_y)
			if h2.length_squared() > 1.0e-6:
				ship_angle = h2.angle()
		var fwd := Vector2(cos(ship_angle), sin(ship_angle))
		var side := Vector2(-fwd.y, fwd.x)
		var chevron := PackedVector2Array([
			ship_pt + fwd * 5.2,
			ship_pt - fwd * 3.2 + side * 3.4,
			ship_pt - fwd * 1.4,
			ship_pt - fwd * 3.2 - side * 3.4,
		])
		draw_colored_polygon(chevron, StapledonTheme.TEAL_LIGHT)
		var chev_line := chevron.duplicate()
		chev_line.append(chevron[0])
		draw_polyline(chev_line, StapledonTheme.CREAM, 0.9, true)

		# 9. Numeric scale readout & hovered star micro-caption via draw_string (zero Label nodes!).
		if font != null:
			var scale_str := _format_range_caption(range_ly)
			draw_string(font, Vector2(4.0, size.y - 3.0), scale_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(StapledonTheme.OCHRE_LIGHT, 0.85))
			if not hovered_star.is_empty():
				var h_name := str(hovered_star.get("name", ""))
				if h_name.length() > 14:
					h_name = h_name.substr(0, 13) + "…"
				draw_string(font, Vector2(4.0, 11.0), h_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, StapledonTheme.CREAM)
			elif owner_map.has_route and not owner_map.route_target_name.is_empty():
				var r_name := owner_map.route_target_name
				if r_name.length() > 14:
					r_name = r_name.substr(0, 13) + "…"
				draw_string(font, Vector2(4.0, 11.0), "→ " + r_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(StapledonTheme.TEAL_LIGHT, 0.9))

	static func _format_range_caption(r_ly: float) -> String:
		if r_ly >= 100.0:
			return "%.0f ly" % r_ly
		if r_ly >= 10.0:
			return "%.0f ly" % r_ly
		return "%.1f ly" % r_ly
