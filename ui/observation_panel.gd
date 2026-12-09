extends PanelContainer
## One information-only panel, shared by Navigation, chair screens and the chart.
const Cache = preload("res://ui/observation_tiles.gd")
const ProjectionMath = preload("res://physics/observation_projection.gd")
const Facts = preload("res://ui/object_info.gd")
const Live = preload("res://ui/telescope_view.gd")
signal closed
signal open_map(reference: Dictionary)
signal open_field_map(plate_id: String)
signal dwell_requested(dwell_mode: String)
signal blueprint_state_changed(bp_id: String, unlocked: bool)
const SURVEY_SWEEP_RADAR_LY := 1303.0
const SURVEY_SWEEP_BEACON_LY := 3665.0
const SURVEY_DEEP_RADAR_LY := 6752.0
const DEFAULT_SKY_DETECTIONS := [
	{
		"star_id": "CNS5:3627",
		"label": "Alpha Cen A",
		"pos": [-1.594720, -1.351180, 3.829410],
		"distance_ly": 4.344,
		"channel": "O2 A-band",
		"snr": 9.4,
		"light_age_yr": 4.344,
		"min_dwell": "sweep_1hr",
		"requires_bp": "",
		"ambiguity": "760 nm absorption trough; photochemical abiotic O2 remains possible.",
	},
	{
		"star_id": "syn1:11,-7,3:4b8e21a90c",
		"label": "Cygnus-Arm Field 11",
		"pos": [448.250000, -271.500000, 128.750000],
		"distance_ly": 539.612,
		"channel": "Narrowband carrier",
		"snr": 7.8,
		"light_age_yr": 539.612,
		"min_dwell": "sweep_1hr",
		"requires_bp": "",
		"ambiguity": "0.1 Hz drifting narrowband carrier; single-epoch radiometer detection.",
	},
	{
		"star_id": "syn1:29,-14,6:9a31f0c412",
		"label": "Vela-Rim Beacon 29",
		"pos": [1174.125000, -548.625000, 241.375000],
		"distance_ly": 1318.264,
		"channel": "Targeted beacon",
		"snr": 12.6,
		"light_age_yr": 1318.264,
		"min_dwell": "sweep_1hr",
		"requires_bp": "",
		"ambiguity": "Repeating geometric pulse train; origin epoch precedes ship departure by 1.3 kyr.",
	},
	{
		"star_id": "syn1:54,-22,9:d4e219f803",
		"label": "Far-Disc Deep Lead 54",
		"pos": [2178.400000, -864.250000, 362.500000],
		"distance_ly": 2371.448,
		"channel": "Narrowband carrier",
		"snr": 8.9,
		"light_age_yr": 2371.448,
		"min_dwell": "deep_30d",
		"requires_bp": "",
		"ambiguity": "30-day integrated narrowband excess across thin-disc star field.",
	},
	{
		"star_id": "syn1:-41,38,-5:7c18a5b640",
		"label": "Perseus-Rim Thermal 41",
		"pos": [-1622.750000, 1518.125000, -196.875000],
		"distance_ly": 2230.869,
		"channel": "10 um thermal excess",
		"snr": 10.5,
		"light_age_yr": 2230.869,
		"min_dwell": "deep_30d",
		"requires_bp": "",
		"ambiguity": "10 um mid-IR excess above photosphere; warm debris disc vs collector swarm unresolved at 5% floor.",
	},
]
var reference: Dictionary = {}
var plate: Dictionary = {}
var index
var catalogue
var world: Dictionary = {}
var system_view
var cache := Cache.new()
var tile_index: Dictionary = {}
var zoom := 1.0
var pan := Vector2.ZERO
var mode := "archive"
var heading := Label.new()
var source_line := Label.new()
var state_line := Label.new()
var detail := RichTextLabel.new()
var image_area := Control.new()
var field_picker := OptionButton.new()
var live_button := Button.new()
var archive_button := Button.new()
var survey_button := Button.new()
var map_button := Button.new()
var live_view := Live.new()
var source_picker := PopupMenu.new()
var _backing := ColorRect.new()
var _content_row := HBoxContainer.new()
var _survey_workspace := Control.new()
var _survey_left_card := PanelContainer.new()
var _survey_right_card := PanelContainer.new()
var _survey_trace_card := PanelContainer.new()
var _survey_trace_canvas := Control.new()
var dwell_sweep_button := Button.new()
var dwell_deep_button := Button.new()
var true_signal_button := Button.new()
var processed_signal_button := Button.new()
var phased_array_button := CheckButton.new()
var mir_nuller_button := CheckButton.new()
var examine_chart_button := Button.new()
var _survey_reach_label := Label.new()
var _survey_detections_box := VBoxContainer.new()
var _survey_detail_label := Label.new()
var dwell_mode := "sweep_1hr"
var signal_view := "true"
var unlocked_blueprints := {
	"bp_phased_array_1km2": false,
	"bp_mir_nuller_10um": false,
}
var active_instruments := {
	"bp_phased_array_1km2": false,
	"bp_mir_nuller_10um": false,
}
var sky_detections: Array = []
var active_detection_index := 0
var _detection_buttons: Array = []
var _hits: Array = []
var _drag := false
var _dragged := false
var _drag_start := Vector2.ZERO
var session_pack_id := ""
var session_pin: Dictionary = {}
var archive_mismatch := false
var last_error := ""
var show_details := false
var show_sources := false

func _init() -> void:
	name = "Telescope"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDSheet"
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Keep the established ink border, with opaque backing so route labels never
	# show through the observation image/facts sheet (hidden in sky_survey mode so
	# the Bridge bow exterior starfield stays visible).
	_backing.color = StapledonTheme.NIGHT
	_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backing.show_behind_parent = true
	add_child(_backing)
	for det: Dictionary in DEFAULT_SKY_DETECTIONS:
		sky_detections.append(det.duplicate(true))
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	heading.text = "Telescope"
	heading.theme_type_variation = "HUDTitle"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.clip_text = true
	top.add_child(heading)
	var close := Button.new()
	close.text = "Back [Esc]"
	close.pressed.connect(close_panel)
	top.add_child(close)
	var controls := HFlowContainer.new()
	column.add_child(controls)
	live_button.text = "Live star"
	live_button.pressed.connect(func(): set_mode("live"))
	archive_button.text = "Survey archive"
	archive_button.pressed.connect(func(): set_mode("archive"))
	survey_button.name = "SkySurveyModeButton"
	survey_button.text = "Sky survey"
	survey_button.pressed.connect(func(): set_mode("sky_survey"))
	controls.add_child(live_button); controls.add_child(archive_button); controls.add_child(survey_button)
	field_picker.custom_minimum_size.x = 180
	field_picker.item_selected.connect(func(i): select_plate(str(field_picker.get_item_metadata(i))))
	controls.add_child(field_picker)
	for spec in [["−", 1.0 / 1.5], ["+", 1.5], ["Fit field", 0.0]]:
		var button := Button.new()
		button.text = spec[0]
		button.pressed.connect(func():
			if float(spec[1]) == 0.0: zoom = 1.0; pan = Vector2.ZERO; _update_tiles()
			else: zoom_at(float(spec[1]), image_area.size * 0.5))
		controls.add_child(button)
	map_button.text = "Open in map"
	map_button.pressed.connect(func():
		if mode == "sky_survey": examine_selected_on_chart()
		elif not reference.is_empty(): open_map.emit(reference.duplicate(true))
		elif not plate.is_empty() and plate.get("registered", false): open_field_map.emit(str(plate.id)))
	controls.add_child(map_button)
	source_line.theme_type_variation = "HUDHint"
	source_line.clip_text = true
	column.add_child(source_line)
	var row := _content_row
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	image_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	image_area.custom_minimum_size = Vector2(180, 150)
	image_area.clip_contents = true
	image_area.mouse_filter = Control.MOUSE_FILTER_STOP
	image_area.focus_mode = Control.FOCUS_ALL
	image_area.draw.connect(_draw_image)
	image_area.gui_input.connect(_image_input)
	image_area.resized.connect(_update_tiles)
	row.add_child(image_area)
	var aside := VBoxContainer.new()
	aside.custom_minimum_size.x = 220
	row.add_child(aside)
	var disclosures := HBoxContainer.new()
	aside.add_child(disclosures)
	for spec in [["Details", "details"], ["Sources", "sources"]]:
		var toggle := CheckButton.new()
		toggle.text = spec[0]
		toggle.name = str(spec[0]) + "Toggle"
		toggle.toggled.connect(func(on):
			if spec[1] == "details": show_details = on
			else: show_sources = on
			_refresh_details())
		disclosures.add_child(toggle)
	detail.custom_minimum_size.x = 220
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.bbcode_enabled = false
	detail.selection_enabled = true
	aside.add_child(detail)
	_build_sky_survey_ui(column)
	state_line.theme_type_variation = "HUDHint"
	state_line.clip_text = true
	column.add_child(state_line)
	image_area.add_child(live_view)
	live_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	live_view.hide()
	var disc: Control = live_view.find_child("StellarDisc", true, false)
	if disc != null:
		disc.custom_minimum_size = Vector2(180, 150)
		disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		disc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		disc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		disc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(source_picker)
	source_picker.id_pressed.connect(func(i):
		if i >= 0 and i < _hits.size(): select_object(_hits[i].id))
	visibility_changed.connect(func():
		if not is_visible_in_tree(): cache.close(); live_view.set_active(false))

func configure(source_index, star_info = null, snapshot := {}, sv = null, expected_pin: Dictionary = {}) -> bool:
	var candidate: Dictionary = source_index.pin()
	var expected := expected_pin if not expected_pin.is_empty() else (session_pin if not session_pin.is_empty() else candidate)
	var matches := not candidate.is_empty() and candidate == expected and (session_pin.is_empty() or session_pin == candidate)
	if session_pin.is_empty(): session_pin = expected.duplicate(true)
	session_pack_id = str(session_pin.get("id", ""))
	archive_mismatch = not matches
	last_error = "" if matches else "Observation data missing or changed for this session"
	if archive_mismatch: cache.close(); tile_index = {}
	if matches or index == null:
		var isolated: RefCounted = source_index.snapshot()
		index = isolated if isolated != null else source_index
	catalogue = star_info
	update_world(snapshot, sv)
	field_picker.clear()
	field_picker.add_item("Choose survey field…")
	field_picker.set_item_metadata(0, "")
	for id in index.plates:
		field_picker.add_item(str(index.plate(id).get("name", id)))
		field_picker.set_item_metadata(field_picker.item_count - 1, id)
	field_picker.disabled = archive_mismatch
	return matches

func update_world(snapshot: Dictionary, sv = null) -> void:
	world = snapshot
	system_view = sv
	live_view.sv = sv
	if visible:
		if mode == "live": _refresh_live()
		if reference.get("kind") in ["catalogue", "body"]: _refresh_details()

func open_reference(ref: Dictionary, preferred := "") -> bool:
	if index == null: return false
	if not ref.is_empty() and (not ref.get("kind") in ["catalogue","body","survey"] or not ref.get("id") is String or str(ref.id).is_empty()): return false
	reference = ref.duplicate(true)
	plate = {}; tile_index = {}; zoom = 1.0; pan = Vector2.ZERO
	field_picker.select(0)
	cache.close()
	if ref.get("kind") == "survey":
		var object: Dictionary = index.object(str(ref.get("id", "")))
		if not object.is_empty(): _load_plate(str(object.plate_id))
	elif ref.is_empty():
		_load_plate("m81-outreach")
	visible = true
	live_view.level = 1
	var body: Dictionary = Facts.live_body(reference, world, catalogue)
	set_mode(preferred if preferred in ["archive", "live", "sky_survey"] else ("live" if not body.is_empty() and body.get("kind") == "star" else "archive"))
	_refresh_details()
	detail.scroll_to_line(0)
	image_area.grab_focus()
	return true

func set_mode(value: String) -> void:
	if value == "live":
		mode = "live"
	elif value == "sky_survey":
		mode = "sky_survey"
	else:
		mode = "archive"
	var is_survey := mode == "sky_survey"
	_backing.visible = not is_survey
	theme_type_variation = "HUDPanel" if is_survey else "HUDSheet"
	_content_row.visible = not is_survey
	_survey_workspace.visible = is_survey
	live_view.visible = mode == "live"
	live_view.set_active(visible and mode == "live")
	live_button.theme_type_variation = "HUDSelected" if mode == "live" else "HUDButton"
	archive_button.theme_type_variation = "HUDSelected" if mode == "archive" else "HUDButton"
	survey_button.theme_type_variation = "HUDSelected" if is_survey else "HUDButton"
	if mode == "live":
		heading.text = "Live stellar telescope"
		cache.close()
		_refresh_live()
	elif is_survey:
		heading.text = "Bridge bow sky survey · light-cone radiometer & mid-IR"
		cache.close()
		_refresh_sky_survey()
	else:
		heading.text = "Survey archive · observed near Earth"
		_archive_source_line()
		if index != null:
			cache.activate(str(index.version) + ":" + str(plate.get("id", "none")))
			_update_tiles()

func _refresh_live() -> void:
	var body: Dictionary = Facts.live_body(reference, world, catalogue)
	live_view.set_target(str(body.get("id", "unavailable:" + str(reference.get("id", "")))) if not reference.is_empty() else "")
	if system_view != null: live_view.refresh(world)
	else: live_view._label.text = "No live resolved view of this object"
	source_line.text = "Live ship-frame stellar model · true angular magnification · surface appearance modelled"
	state_line.text = "T: whole disc / close · recorded survey images are in Survey archive"
	if live_view.field_cropped: state_line.text = "Native field crop · star extends beyond the 14° telescope field · T: close / off"

func select_plate(id: String) -> void:
	if id.is_empty(): return
	reference = {}
	_load_plate(id)
	set_mode("archive")
	_refresh_details()
	detail.scroll_to_line(0)

static func _read_pinned(meta: Dictionary) -> Dictionary:
	var path := str(meta.get("path", ""))
	if not FileAccess.file_exists(path): path = path.replace("res://data/raw/observations/tiles/", "res://observation_bundle/") + ".bin"
	if not FileAccess.file_exists(path): return {}
	var bytes := FileAccess.get_file_as_bytes(path)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256); hash.update(bytes)
	if hash.finish().hex_encode() != str(meta.get("sha256", "")): return {}
	var data: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	return data if data is Dictionary else {}

func _load_plate(id: String) -> void:
	if archive_mismatch:
		plate = {}; tile_index = {}; cache.close()
		_archive_source_line()
		return
	plate = index.plate(id)
	tile_index = _read_pinned(plate.get("tiles", {}))
	zoom = 1.0; pan = Vector2.ZERO
	for i in field_picker.item_count:
		if field_picker.get_item_metadata(i) == id: field_picker.select(i)
	_archive_source_line()
	cache.activate(str(index.version) + ":" + id)
	_update_tiles()

func _archive_source_line() -> void:
	if archive_mismatch:
		source_line.text = last_error
		return
	source_line.text = "%s · %s · %s" % [plate.get("name", "No survey image"), plate.get("band", ""), (str(plate.get("observation_start")) if plate.get("observation_start") != null else "Observation date unavailable")]

func _refresh_details() -> void:
	if archive_mismatch and reference.get("kind") == "survey":
		map_button.disabled = true
		detail.text = "Survey information unavailable\n\n" + last_error + "\n\n" + str(reference.get("id", ""))
		return
	if reference.is_empty():
		map_button.disabled = not plate.get("registered", false)
		var lines: Array[String] = [str(plate.get("name", "Choose an object or a survey field")), "Registered source coordinates" if plate.get("registered", false) else "Unregistered image · depth not shown", str(plate.get("credit", ""))]
		if show_details: lines.append(str(plate.get("processing", "No associated survey image for this object")))
		if show_sources and not plate.is_empty():
			var licence := str(plate.get("licence", "unavailable"))
			lines.append("Source\n" + str(plate.get("source_url", "unavailable")))
			lines.append("Licence\n" + licence)
			if licence == "CC BY-NC 3.0 IGO": lines.append("https://creativecommons.org/licenses/by-nc/3.0/igo/")
			elif licence == "CC BY-SA 3.0 IGO": lines.append("https://creativecommons.org/licenses/by-sa/3.0/igo/")
		detail.text = "\n\n".join(lines)
	else:
		var facts: Dictionary = Facts.facts(reference, index, catalogue, world)
		if not facts.get("available", false):
			map_button.disabled = true
			detail.text = "Information unavailable\n\n" + str(reference.get("id", ""))
			return
		map_button.disabled = false
		var lines: Array[String] = [str(facts.title)]
		for row: Dictionary in facts.get("primary", []): lines.append("%s\n%s" % [row.label, row.value])
		if show_details:
			for section: Dictionary in facts.get("sections", []): lines.append("%s\n%s" % [section.title, section.text])
		if show_sources:
			lines.append(str(facts.id))
			for source: Dictionary in facts.get("sources", []): lines.append("%s\n%s" % [source.label, source.url])
		detail.text = "\n\n".join(lines)

func _source_size() -> Vector2:
	return Vector2(float(tile_index.get("source_width", 1)), float(tile_index.get("source_height", 1)))
func _scale() -> float:
	var size := _source_size()
	return maxf(0.000001, minf(maxf(1.0, image_area.size.x) / size.x, maxf(1.0, image_area.size.y) / size.y) * zoom)
func _origin() -> Vector2:
	return (image_area.size - _source_size() * _scale()) * 0.5 + pan
func source_point(at: Vector2) -> Vector2:
	return (at - _origin()) / _scale()
func zoom_at(factor: float, at: Vector2) -> void:
	if mode != "archive" or not is_finite(factor) or factor <= 0.0: return
	var source := source_point(at)
	zoom = clampf(zoom * factor, 0.25, 64.0)
	pan = at - source * _scale() - (image_area.size - _source_size() * _scale()) * 0.5
	_update_tiles()

func _chosen_level() -> Dictionary:
	var levels: Array = tile_index.get("levels", [])
	for i in range(levels.size() - 1, -1, -1):
		if _source_size().x / float(levels[i].width) * _scale() <= 1.25: return levels[i]
	return levels[0] if not levels.is_empty() else {}
func _tile_rect(meta: Dictionary, level: Dictionary) -> Rect2:
	var ratio := _source_size() / Vector2(float(level.width), float(level.height))
	var r: Array = meta.source_rect
	return Rect2(_origin() + Vector2(r[0], r[1]) * ratio * _scale(), Vector2(r[2], r[3]) * ratio * _scale())
func _requested() -> Array:
	var levels: Array = tile_index.get("levels", [])
	if levels.is_empty(): return []
	var chosen := _chosen_level()
	var out: Array = []
	for level: Dictionary in [levels.back(), chosen]:
		for meta: Dictionary in level.get("tiles", []):
			if _tile_rect(meta, level).intersects(Rect2(Vector2.ZERO, image_area.size)) and not out.any(func(row): return row.key == meta.key): out.append(meta)
	return out
func _update_tiles() -> void:
	if not visible or mode != "archive": return
	if archive_mismatch:
		cache.close()
		state_line.text = "Archive unavailable · " + last_error
		image_area.queue_redraw()
		return
	var requested := _requested()
	cache.set_visible(requested.map(func(meta): return meta.key))
	for meta: Dictionary in requested: cache.request_tile(meta)
	var registration: Dictionary = plate.get("registration", {})
	state_line.text = "No survey image for this object · choose a field" if plate.is_empty() else ("Source file missing · fetch observation assets" if tile_index.is_empty() else ("Resolution limit · enlarged pixels" if _scale() > 1.0 else "Drag to pan · wheel/pinch/+/- to zoom"))
	if plate.get("registered", false): state_line.text += " · %.1f arcsec / source pixel" % float(registration.get("arcsec_per_source_pixel", 0.0))
	image_area.queue_redraw()

func _draw_image() -> void:
	image_area.draw_rect(Rect2(Vector2.ZERO, image_area.size), Color(0.006, 0.009, 0.015))
	if mode != "archive": return
	var levels: Array = tile_index.get("levels", [])
	if levels.is_empty(): return
	for level: Dictionary in [levels.back(), _chosen_level()]:
		for meta: Dictionary in level.get("tiles", []):
			var entry: Dictionary = cache.get_tile(meta.key)
			if entry.is_empty(): continue
			var c: Array = meta.content_rect
			image_area.draw_texture_rect_region(entry.texture, _tile_rect(meta, level), Rect2(c[0], c[1], c[2], c[3]))
	if reference.get("kind") == "survey" and plate.get("registered", false):
		var row: Dictionary = index.object(reference.id)
		var point: Vector2 = _source_centre(row)
		if point.is_finite(): image_area.draw_arc(_origin() + point * _scale(), 10.0, 0.0, TAU, 32, Color(0.95, 0.82, 0.45), 1.5, true)

func point_candidates(at: Vector2) -> Array:
	if archive_mismatch or not plate.get("registered", false) or index == null: return []
	var hits: Array = []
	for id in index.objects:
		var row: Dictionary = index.object(id)
		if row.get("plate_id") != plate.id: continue
		var point: Vector2 = _source_centre(row)
		if point.is_finite() and Rect2(Vector2.ZERO, _source_size()).has_point(point) and (_origin() + point * _scale()).distance_to(at) <= 12.0: hits.append(row)
	return hits

func _source_centre(row: Dictionary) -> Vector2:
	# The projection adapter returns zero-based pixel-centre indices. Canvas
	# rectangles use pixel edges, so the first rendered texel is centred at .5.
	return ProjectionMath.display_point(plate, row) + Vector2(.5,.5)
func select_object(id: String) -> void:
	if archive_mismatch: return
	var source: Dictionary = index.object(id)
	if source.is_empty(): return
	if source.get("plate_id") != plate.get("id"): _load_plate(str(source.plate_id))
	reference = {"kind": "survey", "id": id}
	_refresh_details(); detail.scroll_to_line(0); image_area.queue_redraw()
func _image_input(event: InputEvent) -> void:
	if mode != "archive": return
	if event is InputEventMagnifyGesture:
		zoom_at(event.factor, event.position); image_area.accept_event()
	elif event is InputEventPanGesture:
		pan -= event.delta * 20.0; _update_tiles(); image_area.accept_event()
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			zoom_at(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
			if event.pressed: _dragged = false; _drag_start = event.position; image_area.grab_focus()
			elif not _dragged:
				_hits = point_candidates(event.position)
				if _hits.size() == 1: select_object(_hits[0].id)
				elif _hits.size() > 1:
					source_picker.clear()
					for i in _hits.size(): source_picker.add_item(str(_hits[i].get("source_id", _hits[i].id)), i)
					source_picker.popup(Rect2i(Vector2i(image_area.global_position + event.position), Vector2i(300, 0)))
		image_area.accept_event()
	elif event is InputEventMouseMotion and _drag:
		_dragged = _dragged or event.position.distance_to(_drag_start) > 3.0
		pan += event.relative; _update_tiles(); image_area.accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]: zoom_at(1.25, image_area.size * 0.5)
		elif event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]: zoom_at(0.8, image_area.size * 0.5)
		image_area.accept_event()

func close_panel() -> void:
	_drag = false; _dragged = false
	source_picker.hide()
	image_area.release_focus()
	cache.close(); live_view.set_active(false)
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	if event.is_command_or_control_pressed(): return
	if event.keycode == KEY_ESCAPE:
		close_panel(); get_viewport().set_input_as_handled()
	elif event.keycode == KEY_T:
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit: return
		if mode == "live":
			if live_view.level == 2: close_panel()
			else: live_view.level = 2; _refresh_live()
		get_viewport().set_input_as_handled()
func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	if mode == "archive":
		cache.pump(1)
		for meta: Dictionary in _requested():
			var tile_state := cache.state(str(meta.key))
			if tile_state in ["missing", "corrupt", "invalid", "over_budget"]:
				state_line.text = "Image detail unavailable · %s image data" % tile_state
				break
		image_area.queue_redraw()
	elif mode == "live" and system_view != null: live_view.refresh(world)


# ------------------------------------------------------------------ OQ3 Sky Survey mode

func _build_sky_survey_ui(parent: VBoxContainer) -> void:
	_survey_workspace.name = "SkySurveyWorkspace"
	_survey_workspace.visible = false
	_survey_workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_survey_workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_survey_workspace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_survey_workspace)

	# Left card: Dwell mode, True/Processed view, Blueprint-gated instrument slots.
	_survey_left_card.name = "SkySurveyInstruments"
	_survey_left_card.theme_type_variation = "HUDCard"
	_survey_left_card.anchor_left = 0.0
	_survey_left_card.anchor_right = 0.34
	_survey_left_card.anchor_top = 0.0
	_survey_left_card.anchor_bottom = 0.68
	_survey_workspace.add_child(_survey_left_card)
	var lscroll := ScrollContainer.new()
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_survey_left_card.add_child(lscroll)
	var lbox := VBoxContainer.new()
	lbox.add_theme_constant_override("separation", 6)
	lbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lscroll.add_child(lbox)

	var dtitle := Label.new()
	dtitle.text = "ACTIVE SKY DWELL (SI REACH)"
	dtitle.theme_type_variation = "HUDCardTitle"
	dtitle.add_theme_font_size_override("font_size", 13)
	lbox.add_child(dtitle)

	dwell_sweep_button.name = "DwellSweep1Hr"
	dwell_sweep_button.text = "1-hr Sky Sweep (1,303 ly radar / 3,665 ly beacon)"
	dwell_sweep_button.theme_type_variation = "HUDSelected"
	dwell_sweep_button.focus_mode = Control.FOCUS_NONE
	dwell_sweep_button.add_theme_font_size_override("font_size", 12)
	dwell_sweep_button.pressed.connect(func() -> void: set_dwell_mode("sweep_1hr"))
	lbox.add_child(dwell_sweep_button)

	dwell_deep_button.name = "DwellDeep30d"
	dwell_deep_button.text = "30-day Deep Array Listen (6,752 ly radar + 10 um mid-IR)"
	dwell_deep_button.theme_type_variation = "HUDButton"
	dwell_deep_button.focus_mode = Control.FOCUS_NONE
	dwell_deep_button.add_theme_font_size_override("font_size", 12)
	dwell_deep_button.pressed.connect(func() -> void: set_dwell_mode("deep_30d"))
	lbox.add_child(dwell_deep_button)

	_survey_reach_label.theme_type_variation = "HUDHint"
	_survey_reach_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_survey_reach_label.add_theme_font_size_override("font_size", 11)
	lbox.add_child(_survey_reach_label)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	lbox.add_child(srow)
	true_signal_button.name = "SignalViewTrue"
	true_signal_button.text = "True (noisy counts)"
	true_signal_button.theme_type_variation = "HUDSelected"
	true_signal_button.focus_mode = Control.FOCUS_NONE
	true_signal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	true_signal_button.add_theme_font_size_override("font_size", 11)
	true_signal_button.pressed.connect(func() -> void: set_signal_view("true"))
	srow.add_child(true_signal_button)

	processed_signal_button.name = "SignalViewProcessed"
	processed_signal_button.text = "Processed (fitted curve)"
	processed_signal_button.theme_type_variation = "HUDButton"
	processed_signal_button.focus_mode = Control.FOCUS_NONE
	processed_signal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	processed_signal_button.add_theme_font_size_override("font_size", 11)
	processed_signal_button.pressed.connect(func() -> void: set_signal_view("processed"))
	srow.add_child(processed_signal_button)

	var btitle := Label.new()
	btitle.text = "BLUEPRINT INSTRUMENT SLOTS"
	btitle.theme_type_variation = "HUDCardTitle"
	btitle.add_theme_font_size_override("font_size", 13)
	lbox.add_child(btitle)

	phased_array_button.name = "SlotPhasedArray1km2"
	phased_array_button.focus_mode = Control.FOCUS_NONE
	phased_array_button.add_theme_font_size_override("font_size", 11)
	phased_array_button.toggled.connect(func(on: bool) -> void: set_instrument_active("bp_phased_array_1km2", on))
	lbox.add_child(phased_array_button)

	mir_nuller_button.name = "SlotMirNuller10um"
	mir_nuller_button.focus_mode = Control.FOCUS_NONE
	mir_nuller_button.add_theme_font_size_override("font_size", 11)
	mir_nuller_button.toggled.connect(func(on: bool) -> void: set_instrument_active("bp_mir_nuller_10um", on))
	lbox.add_child(mir_nuller_button)

	# Right card: Sky Detection list & 1-click "Examine on Star Chart" handoff.
	_survey_right_card.name = "SkySurveyDetections"
	_survey_right_card.theme_type_variation = "HUDCard"
	_survey_right_card.anchor_left = 0.64
	_survey_right_card.anchor_right = 1.0
	_survey_right_card.anchor_top = 0.0
	_survey_right_card.anchor_bottom = 0.68
	_survey_workspace.add_child(_survey_right_card)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 6)
	_survey_right_card.add_child(rcol)

	var rtitle := Label.new()
	rtitle.text = "SKY DETECTIONS (LIGHT-CONE LEADS)"
	rtitle.theme_type_variation = "HUDCardTitle"
	rtitle.add_theme_font_size_override("font_size", 13)
	rcol.add_child(rtitle)

	var rscroll := ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rcol.add_child(rscroll)
	_survey_detections_box.add_theme_constant_override("separation", 4)
	_survey_detections_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.add_child(_survey_detections_box)

	examine_chart_button.name = "ExamineOnStarChart"
	examine_chart_button.text = "Examine on Star Chart"
	examine_chart_button.theme_type_variation = "HUDSelected"
	examine_chart_button.focus_mode = Control.FOCUS_NONE
	examine_chart_button.pressed.connect(examine_selected_on_chart)
	rcol.add_child(examine_chart_button)

	# Bottom compact spectral/radiometer trace card (center bow sky 0.34..0.64 x 0.0..0.68 stays open!).
	_survey_trace_card.name = "SkySurveyTrace"
	_survey_trace_card.theme_type_variation = "HUDCard"
	_survey_trace_card.anchor_left = 0.0
	_survey_trace_card.anchor_right = 1.0
	_survey_trace_card.anchor_top = 0.70
	_survey_trace_card.anchor_bottom = 1.0
	_survey_workspace.add_child(_survey_trace_card)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 4)
	_survey_trace_card.add_child(tcol)
	_survey_detail_label.theme_type_variation = "HUDLabel"
	_survey_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_survey_detail_label.add_theme_font_size_override("font_size", 11)
	tcol.add_child(_survey_detail_label)
	_survey_trace_canvas.custom_minimum_size = Vector2(200, 72)
	_survey_trace_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_survey_trace_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_survey_trace_canvas.draw.connect(_draw_sky_trace)
	tcol.add_child(_survey_trace_canvas)


func open_sky_survey(initial_dwell := "") -> void:
	visible = true
	if initial_dwell in ["sweep_1hr", "deep_30d"]:
		dwell_mode = initial_dwell
	set_mode("sky_survey")


func set_dwell_mode(new_mode: String) -> void:
	if new_mode not in ["sweep_1hr", "deep_30d"]:
		return
	dwell_mode = new_mode
	_refresh_sky_survey()
	dwell_requested.emit(dwell_mode)


func set_signal_view(v: String) -> void:
	signal_view = "processed" if v == "processed" else "true"
	_refresh_sky_survey()


func unlock_blueprint(bp_id: String) -> void:
	unlocked_blueprints[bp_id] = true
	if bp_id in ["bp_phased_array_1km2", "bp_mir_nuller_10um"]:
		active_instruments[bp_id] = true
	_refresh_sky_survey()
	blueprint_state_changed.emit(bp_id, true)


func is_blueprint_unlocked(bp_id: String) -> bool:
	return bool(unlocked_blueprints.get(bp_id, false))


func set_instrument_active(bp_id: String, on: bool) -> bool:
	if not is_blueprint_unlocked(bp_id):
		active_instruments[bp_id] = false
		_refresh_sky_survey()
		return false
	active_instruments[bp_id] = on
	_refresh_sky_survey()
	return true


func set_sky_detections(rows: Array) -> void:
	sky_detections = rows.duplicate(true)
	active_detection_index = 0
	_refresh_sky_survey()


func visible_sky_detections() -> Array:
	var out: Array = []
	for det: Dictionary in sky_detections:
		var min_d := str(det.get("min_dwell", "sweep_1hr"))
		if min_d == "deep_30d" and dwell_mode != "deep_30d":
			continue
		out.append(det)
	return out


func select_sky_detection(index_or_id: Variant) -> bool:
	var vis := visible_sky_detections()
	if vis.is_empty():
		return false
	if index_or_id is int:
		var idx := int(index_or_id)
		if idx < 0 or idx >= vis.size():
			return false
		active_detection_index = idx
		_refresh_sky_survey()
		return true
	var want := str(index_or_id)
	for i in vis.size():
		if str(vis[i].get("star_id", "")) == want:
			active_detection_index = i
			_refresh_sky_survey()
			return true
	return false


func current_sky_detection() -> Dictionary:
	var vis := visible_sky_detections()
	if vis.is_empty():
		return {}
	var idx := clampi(active_detection_index, 0, vis.size() - 1)
	var base: Dictionary = vis[idx].duplicate(true)
	var snr := float(base.get("snr", 0.0))
	if bool(active_instruments.get("bp_phased_array_1km2", false)):
		snr *= 1.85
	if str(base.get("channel", "")).contains("10 um") and bool(active_instruments.get("bp_mir_nuller_10um", false)):
		snr *= 2.4
		base["ambiguity"] = "10 um Mid-IR Nuller (0.5% SED floor): thermal excess cleanly separated from warm dust."
	base["snr"] = snr
	return base


func examine_selected_on_chart() -> Dictionary:
	var det := current_sky_detection()
	if det.is_empty():
		return {}
	var sid := str(det.get("star_id", ""))
	var p: Array = det.get("pos", [0.0, 0.0, 0.0])
	var pos64: Array[float] = [
		float(p[0]) if p.size() > 0 else 0.0,
		float(p[1]) if p.size() > 1 else 0.0,
		float(p[2]) if p.size() > 2 else 0.0,
	]
	var ref := {
		"kind": "syn1" if sid.begins_with("syn1:") else "catalogue",
		"id": sid,
		"star_id": sid,
		"pos": pos64,
		"distance_ly": float(det.get("distance_ly", 0.0)),
		"channel": str(det.get("channel", "")),
		"snr": float(det.get("snr", 0.0)),
		"light_age_yr": float(det.get("light_age_yr", det.get("distance_ly", 0.0))),
		"dwell_mode": dwell_mode,
	}
	open_map.emit(ref)
	return ref


func _refresh_sky_survey() -> void:
	var is_deep := dwell_mode == "deep_30d"
	dwell_sweep_button.theme_type_variation = "HUDButton" if is_deep else "HUDSelected"
	dwell_deep_button.theme_type_variation = "HUDSelected" if is_deep else "HUDButton"
	true_signal_button.theme_type_variation = "HUDSelected" if signal_view == "true" else "HUDButton"
	processed_signal_button.theme_type_variation = "HUDSelected" if signal_view == "processed" else "HUDButton"

	var arr_ok := is_blueprint_unlocked("bp_phased_array_1km2")
	var mir_ok := is_blueprint_unlocked("bp_mir_nuller_10um")
	phased_array_button.disabled = not arr_ok
	phased_array_button.set_pressed_no_signal(arr_ok and bool(active_instruments.get("bp_phased_array_1km2", false)))
	phased_array_button.text = "1 km^2 Phased-Array Feed · Active" if (arr_ok and phased_array_button.button_pressed) else ("1 km^2 Phased-Array Feed · Ready" if arr_ok else "1 km^2 Phased-Array Feed · Awaiting fabricated blueprint")
	mir_nuller_button.disabled = not mir_ok
	mir_nuller_button.set_pressed_no_signal(mir_ok and bool(active_instruments.get("bp_mir_nuller_10um", false)))
	mir_nuller_button.text = "10 um Mid-IR Nuller · 0.5% SED floor active" if (mir_ok and mir_nuller_button.button_pressed) else ("10 um Mid-IR Nuller · Ready (0.5% floor)" if mir_ok else "10 um Mid-IR Nuller · Awaiting fabricated blueprint")

	var radar_ly := SURVEY_DEEP_RADAR_LY if is_deep else SURVEY_SWEEP_RADAR_LY
	if arr_ok and bool(active_instruments.get("bp_phased_array_1km2", false)):
		radar_ly *= 1.5
	_survey_reach_label.text = "SI Reach: %.0f ly radar · %.0f ly targeted beacon · Mid-IR floor %s" % [
		radar_ly,
		SURVEY_SWEEP_BEACON_LY,
		"0.5% (Nuller)" if (mir_ok and bool(active_instruments.get("bp_mir_nuller_10um", false))) else "5.0% (baseline)",
	]

	var vis := visible_sky_detections()
	if vis.is_empty():
		active_detection_index = 0
	else:
		active_detection_index = clampi(active_detection_index, 0, vis.size() - 1)

	_detection_buttons.clear()
	for c in _survey_detections_box.get_children():
		_survey_detections_box.remove_child(c)
		c.queue_free()
	for i in vis.size():
		var row: Dictionary = vis[i]
		var b := Button.new()
		b.name = "SkyDetection_" + str(i)
		b.text = "%s · %s · %.1f ly · SNR %.1f" % [
			str(row.get("label", row.get("star_id", ""))),
			str(row.get("channel", "")),
			float(row.get("distance_ly", 0.0)),
			float(row.get("snr", 0.0)),
		]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = "HUDSelected" if i == active_detection_index else "HUDButton"
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func() -> void: select_sky_detection(i))
		_survey_detections_box.add_child(b)
		_detection_buttons.append(b)

	var det := current_sky_detection()
	examine_chart_button.disabled = det.is_empty()
	if det.is_empty():
		_survey_detail_label.text = "No sky detections in current dwell window."
	else:
		var pos: Array = det.get("pos", [0.0, 0.0, 0.0])
		_survey_detail_label.text = "%s (%s) · %s · SNR %.1f · %.1f ly (light age %.1f yr) · [%.1f, %.1f, %.1f] ly · %s" % [
			str(det.get("label", "")),
			str(det.get("star_id", "")),
			str(det.get("channel", "")),
			float(det.get("snr", 0.0)),
			float(det.get("distance_ly", 0.0)),
			float(det.get("light_age_yr", 0.0)),
			float(pos[0]) if pos.size() > 0 else 0.0,
			float(pos[1]) if pos.size() > 1 else 0.0,
			float(pos[2]) if pos.size() > 2 else 0.0,
			str(det.get("ambiguity", "")),
		]
	if mode == "sky_survey":
		source_line.text = "Bow sky survey · %s · %s" % [
			"30-day Deep Array Listen" if is_deep else "1-hr Sky Sweep",
			"Processed fitted curve" if signal_view == "processed" else "True noisy radiometer/photon counts",
		]
		state_line.text = "Spot light-cone anomalies over the Bridge bow, then Examine on Star Chart to measure physical distance."
	_survey_trace_canvas.queue_redraw()


func _draw_sky_trace() -> void:
	var sz := _survey_trace_canvas.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var det := current_sky_detection()
	var snr := clampf(float(det.get("snr", 6.0)), 1.0, 40.0)
	var n := 48
	var dx := sz.x / float(n)
	var base_y := sz.y * 0.82
	var amp := sz.y * 0.65 * clampf(snr / 16.0, 0.25, 1.0)
	_survey_trace_canvas.draw_line(Vector2(0.0, base_y), Vector2(sz.x, base_y), Color(StapledonTheme.DIM, 0.45), 1.0)
	var pts := PackedVector2Array()
	for i in n:
		var u := (float(i) + 0.5) / float(n)
		var g := exp(-pow((u - 0.5) / 0.09, 2.0))
		var noise := 0.0
		if signal_view == "true":
			var seed_v := float((i * 37 + active_detection_index * 13) % 19) / 19.0 - 0.5
			noise = seed_v * sz.y * 0.22
		var y := clampf(base_y - g * amp + noise, 6.0, sz.y - 4.0)
		var x := (float(i) + 0.5) * dx
		if signal_view == "true":
			_survey_trace_canvas.draw_line(Vector2(x, base_y), Vector2(x, y), StapledonTheme.OCHRE_LIGHT, maxf(1.5, dx * 0.45))
		else:
			pts.append(Vector2(x, y))
	if signal_view == "processed" and pts.size() >= 2:
		_survey_trace_canvas.draw_polyline(pts, StapledonTheme.TEAL_LIGHT, 2.0, true)

