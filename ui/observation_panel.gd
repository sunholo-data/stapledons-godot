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
var live_controls := HFlowContainer.new()
var live_target_picker := OptionButton.new()
var live_whole_button := Button.new()
var live_close_button := Button.new()
var live_zoom_out_button := Button.new()
var live_zoom_in_button := Button.new()
var live_pan_left_button := Button.new()
var live_pan_up_button := Button.new()
var live_pan_down_button := Button.new()
var live_pan_right_button := Button.new()
var live_reset_button := Button.new()
var live_to_survey_button := Button.new()
var live_zoom := 1.0
var live_pan := Vector2.ZERO
var live_target_id := ""
var _live_targets: Array = []
var activity_banner := PanelContainer.new()
var activity_label := Label.new()
var activity_bar := ProgressBar.new()
var _activity_base_text := ""
var _activity_timer := 0.0
var _activity_duration := 0.45
var discovery_spotlight := PanelContainer.new()
var discovery_spotlight_label := Label.new()
var discovery_spotlight_button := Button.new()
var _spotlight_star_id := ""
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
			if mode == "live":
				if float(spec[1]) == 0.0: reset_live_view()
				else: zoom_live(float(spec[1]))
			elif float(spec[1]) == 0.0: zoom = 1.0; pan = Vector2.ZERO; _update_tiles()
			else: zoom_at(float(spec[1]), image_area.size * 0.5))
		controls.add_child(button)
	map_button.text = "Open in map"
	map_button.pressed.connect(func():
		if mode == "sky_survey": examine_selected_on_chart()
		elif not reference.is_empty(): open_map.emit(reference.duplicate(true))
		elif not plate.is_empty() and plate.get("registered", false): open_field_map.emit(str(plate.id)))
	controls.add_child(map_button)
	_build_live_controls(column)
	_build_activity_banner(column)
	_build_discovery_spotlight(column)
	source_line.theme_type_variation = "HUDHint"
	source_line.clip_text = true
	column.add_child(source_line)
	var row := _content_row
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	image_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	image_area.custom_minimum_size = Vector2(160, 100)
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
	_set_mouse_ignore_recursive(live_view)
	var disc: Control = live_view.find_child("StellarDisc", true, false)
	if disc != null:
		disc.custom_minimum_size = Vector2(120, 80)
		disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		disc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		disc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		disc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_area.resized.connect(_apply_live_transform)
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
	live_zoom = 1.0; live_pan = Vector2.ZERO
	live_target_id = str(ref.get("id", "")) if not ref.is_empty() else ""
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
	live_controls.visible = mode == "live"
	field_picker.visible = mode == "archive"
	discovery_spotlight.visible = is_survey and not _spotlight_star_id.is_empty()
	live_view.visible = mode == "live"
	live_view.set_active(visible and mode == "live")
	live_button.theme_type_variation = "HUDSelected" if mode == "live" else "HUDButton"
	archive_button.theme_type_variation = "HUDSelected" if mode == "archive" else "HUDButton"
	survey_button.theme_type_variation = "HUDSelected" if is_survey else "HUDButton"
	if mode == "live":
		heading.text = "Live optical telescope · slew, pan & magnify"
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
	_refresh_live_targets()
	var body: Dictionary = Facts.live_body(reference, world, catalogue)
	var want_id := str(body.get("id", "unavailable:" + str(reference.get("id", "")))) if not reference.is_empty() else live_target_id
	live_view.set_target(want_id)
	var has_star_disc := false
	if system_view != null:
		has_star_disc = live_view.refresh(world)
	else:
		live_view._label.text = "No live resolved view of this object"
	var show_live_disc := has_star_disc or (reference.is_empty() and (live_target_id.is_empty() or live_target_id == "sun")) or (not body.is_empty() and str(body.get("kind", "")) == "star")
	live_view.visible = mode == "live" and show_live_disc
	live_view.set_active(visible and live_view.visible)
	_apply_live_transform()
	_update_live_buttons()
	var target_entry := _current_live_target_entry()
	var target_name := str(target_entry.get("name", "Local Star")) if not target_entry.is_empty() else "Local Star"
	source_line.text = "Live optical telescope · target: %s · magnification %.1f× · pan (%d, %d) px" % [target_name, live_zoom, roundi(live_pan.x), roundi(live_pan.y)]
	state_line.text = "Drag or ◀▲▼▶ to pan · wheel / + / − to zoom · Whole disc / Close limb / Reset view · or open Sky survey for exoplanet leads"
	if live_view.visible and live_view.field_cropped:
		state_line.text = "Native field crop · star extends beyond the 14° telescope field · Drag/arrows pan · T: close / off"
	image_area.queue_redraw()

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
	if mode == "live":
		if not live_view.visible:
			_draw_live_optical_preview()
		return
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
	if mode == "live":
		if event is InputEventMagnifyGesture:
			zoom_live(event.factor); image_area.accept_event()
		elif event is InputEventPanGesture:
			pan_live(-event.delta * 20.0); image_area.accept_event()
		elif event is InputEventMouseButton:
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
				zoom_live(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				_drag = event.pressed
				if event.pressed: _dragged = false; _drag_start = event.position; image_area.grab_focus()
			image_area.accept_event()
		elif event is InputEventMouseMotion and _drag:
			_dragged = _dragged or event.position.distance_to(_drag_start) > 3.0
			pan_live(event.relative); image_area.accept_event()
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]: zoom_live(1.25)
			elif event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]: zoom_live(0.8)
			elif event.keycode == KEY_LEFT: pan_live(Vector2(28.0, 0.0))
			elif event.keycode == KEY_RIGHT: pan_live(Vector2(-28.0, 0.0))
			elif event.keycode == KEY_UP: pan_live(Vector2(0.0, 28.0))
			elif event.keycode == KEY_DOWN: pan_live(Vector2(0.0, -28.0))
			image_area.accept_event()
		return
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
			else: set_live_magnification_level(2)
		elif mode == "sky_survey":
			close_panel()
		get_viewport().set_input_as_handled()
func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if _activity_timer > 0.0:
		_activity_timer = maxf(0.0, _activity_timer - maxf(delta, 0.0))
		var frac := 1.0 - (_activity_timer / maxf(_activity_duration, 0.01))
		activity_bar.value = clampf(frac * 100.0, 5.0, 100.0)
		var dots := int(floor(frac * 6.0)) % 3
		activity_label.text = _activity_base_text + ("." if dots == 0 else (".." if dots == 1 else "…"))
		if _activity_timer <= 0.0:
			clear_activity()
	if mode == "archive":
		cache.pump(1)
		for meta: Dictionary in _requested():
			var tile_state := cache.state(str(meta.key))
			if tile_state in ["missing", "corrupt", "invalid", "over_budget"]:
				state_line.text = "Image detail unavailable · %s image data" % tile_state
				break
		image_area.queue_redraw()
	elif mode == "live" and system_view != null and live_view.visible: live_view.refresh(world)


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
	show_activity("Integrating 100 m dish 1-hr sky sweep" if dwell_mode == "sweep_1hr" else "Integrating 30-day deep array & 10 um mid-IR listen", 0.55)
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


static func classify_sky_detection(det: Dictionary) -> String:
	var kind := str(det.get("kind", "")).to_lower()
	var ch := str(det.get("channel", "")).to_lower()
	if kind in ["bio", "biosignature"] or ch.contains("o2") or ch.contains("ch4") or ch.contains("red edge") or ch.contains("red_edge"):
		return "bio"
	if kind in ["tech", "techno", "technosignature"] or ch.contains("beacon") or ch.contains("carrier") or ch.contains("leakage") or ch.contains("10 um") or ch.contains("mid-ir"):
		return "techno"
	return "census"


static func sky_detection_badge(det: Dictionary) -> String:
	match classify_sky_detection(det):
		"bio": return "[★ BIO · LIVING AIR]"
		"techno": return "[◈ TECH · ARTIFICIAL]"
		_: return "[◇ CENSUS]"


func visible_sky_detections() -> Array:
	var bio_out: Array = []
	var tech_out: Array = []
	var census_out: Array = []
	for det: Dictionary in sky_detections:
		var min_d := str(det.get("min_dwell", "sweep_1hr"))
		if min_d == "deep_30d" and dwell_mode != "deep_30d":
			continue
		match classify_sky_detection(det):
			"bio": bio_out.append(det)
			"techno": tech_out.append(det)
			_: census_out.append(det)
	return bio_out + tech_out + census_out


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
	var added_major_hdr := false
	var added_census_hdr := false
	for i in vis.size():
		var row: Dictionary = vis[i]
		var cls := classify_sky_detection(row)
		var is_major := cls in ["bio", "techno"]
		if is_major and not added_major_hdr:
			added_major_hdr = true
			var mhdr := Label.new()
			mhdr.name = "SkyMajorDiscoveriesHeader"
			mhdr.text = "★ LIFE & SIGNAL DISCOVERIES"
			mhdr.theme_type_variation = "HUDCardTitle"
			mhdr.add_theme_font_size_override("font_size", 11)
			_survey_detections_box.add_child(mhdr)
		elif not is_major and not added_census_hdr:
			added_census_hdr = true
			if added_major_hdr:
				_survey_detections_box.add_child(HSeparator.new())
			var chdr := Label.new()
			chdr.name = "SkyCensusHeader"
			chdr.text = "HABITABLE-ZONE CENSUS"
			chdr.theme_type_variation = "HUDCaption"
			chdr.add_theme_font_size_override("font_size", 10)
			_survey_detections_box.add_child(chdr)
		var b := Button.new()
		b.name = "SkyDetection_" + str(i)
		b.text = "%s %s · %s · %.1f ly · SNR %.1f" % [
			sky_detection_badge(row),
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
	_refresh_discovery_spotlight(vis)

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


# ------------------------------------------------------------------ Live optical controls, activity & spotlight

func _set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_mouse_ignore_recursive(child)


func _build_live_controls(parent: VBoxContainer) -> void:
	live_controls.name = "LiveControls"
	live_controls.visible = false
	live_controls.add_theme_constant_override("h_separation", 6)
	live_controls.add_theme_constant_override("v_separation", 4)
	parent.add_child(live_controls)

	var tgt_lbl := Label.new()
	tgt_lbl.text = "Target:"
	tgt_lbl.theme_type_variation = "HUDCaption"
	tgt_lbl.add_theme_font_size_override("font_size", 12)
	live_controls.add_child(tgt_lbl)

	live_target_picker.name = "LiveTargetPicker"
	live_target_picker.custom_minimum_size.x = 160
	live_target_picker.add_theme_font_size_override("font_size", 11)
	live_target_picker.focus_mode = Control.FOCUS_NONE
	live_target_picker.item_selected.connect(_on_live_target_picked)
	live_controls.add_child(live_target_picker)

	live_whole_button.name = "LiveWholeDiscButton"
	live_whole_button.text = "Whole disc"
	live_whole_button.theme_type_variation = "HUDSelected"
	live_whole_button.add_theme_font_size_override("font_size", 11)
	live_whole_button.focus_mode = Control.FOCUS_NONE
	live_whole_button.pressed.connect(func() -> void: set_live_magnification_level(1))
	live_controls.add_child(live_whole_button)

	live_close_button.name = "LiveCloseLimbButton"
	live_close_button.text = "Close limb"
	live_close_button.theme_type_variation = "HUDButton"
	live_close_button.add_theme_font_size_override("font_size", 11)
	live_close_button.focus_mode = Control.FOCUS_NONE
	live_close_button.pressed.connect(func() -> void: set_live_magnification_level(2))
	live_controls.add_child(live_close_button)

	live_zoom_out_button.name = "LiveZoomOutButton"
	live_zoom_out_button.text = "−"
	live_zoom_out_button.tooltip_text = "Decrease live magnification"
	live_zoom_out_button.add_theme_font_size_override("font_size", 11)
	live_zoom_out_button.focus_mode = Control.FOCUS_NONE
	live_zoom_out_button.pressed.connect(func() -> void: zoom_live(1.0 / 1.35))
	live_controls.add_child(live_zoom_out_button)

	live_zoom_in_button.name = "LiveZoomInButton"
	live_zoom_in_button.text = "+"
	live_zoom_in_button.tooltip_text = "Increase live magnification"
	live_zoom_in_button.add_theme_font_size_override("font_size", 11)
	live_zoom_in_button.focus_mode = Control.FOCUS_NONE
	live_zoom_in_button.pressed.connect(func() -> void: zoom_live(1.35))
	live_controls.add_child(live_zoom_in_button)

	for spec in [
		[live_pan_left_button, "LivePanLeftButton", "◀", Vector2(36.0, 0.0)],
		[live_pan_up_button, "LivePanUpButton", "▲", Vector2(0.0, 36.0)],
		[live_pan_down_button, "LivePanDownButton", "▼", Vector2(0.0, -36.0)],
		[live_pan_right_button, "LivePanRightButton", "▶", Vector2(-36.0, 0.0)],
	]:
		var btn: Button = spec[0]
		btn.name = str(spec[1])
		btn.text = str(spec[2])
		btn.tooltip_text = "Pan optical telescope view"
		btn.add_theme_font_size_override("font_size", 11)
		btn.focus_mode = Control.FOCUS_NONE
		var delta_v: Vector2 = spec[3]
		btn.pressed.connect(func() -> void: pan_live(delta_v))
		live_controls.add_child(btn)

	live_reset_button.name = "LiveResetViewButton"
	live_reset_button.text = "Reset"
	live_reset_button.tooltip_text = "Reset live optical pan and magnification"
	live_reset_button.add_theme_font_size_override("font_size", 11)
	live_reset_button.focus_mode = Control.FOCUS_NONE
	live_reset_button.pressed.connect(reset_live_view)
	live_controls.add_child(live_reset_button)

	live_to_survey_button.name = "LiveToSkySurveyButton"
	live_to_survey_button.text = "Sky survey →"
	live_to_survey_button.tooltip_text = "Switch to the Bridge Bow Sky Survey for exoplanets and light-cone leads beyond Earth orbit"
	live_to_survey_button.theme_type_variation = "HUDSelected"
	live_to_survey_button.add_theme_font_size_override("font_size", 11)
	live_to_survey_button.focus_mode = Control.FOCUS_NONE
	live_to_survey_button.pressed.connect(func() -> void: set_mode("sky_survey"))
	live_controls.add_child(live_to_survey_button)


func _build_activity_banner(parent: VBoxContainer) -> void:
	activity_banner.name = "ObservationActivityBanner"
	activity_banner.theme_type_variation = "HUDPanel"
	activity_banner.visible = false
	parent.add_child(activity_banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	activity_banner.add_child(row)
	activity_label.name = "ObservationActivityLabel"
	activity_label.theme_type_variation = "HUDAccent"
	activity_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	activity_label.add_theme_font_size_override("font_size", 12)
	row.add_child(activity_label)
	activity_bar.name = "ObservationActivityBar"
	activity_bar.theme_type_variation = "HUDProgress"
	activity_bar.show_percentage = false
	activity_bar.min_value = 0.0
	activity_bar.max_value = 100.0
	activity_bar.value = 35.0
	activity_bar.custom_minimum_size = Vector2(140, 10)
	row.add_child(activity_bar)


func _build_discovery_spotlight(parent: VBoxContainer) -> void:
	discovery_spotlight.name = "SkySurveyDiscoverySpotlight"
	discovery_spotlight.theme_type_variation = "HUDCard"
	discovery_spotlight.visible = false
	parent.add_child(discovery_spotlight)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	discovery_spotlight.add_child(row)
	discovery_spotlight_label.name = "SkySurveySpotlightLabel"
	discovery_spotlight_label.theme_type_variation = "HUDAccent"
	discovery_spotlight_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	discovery_spotlight_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	discovery_spotlight_label.add_theme_font_size_override("font_size", 12)
	row.add_child(discovery_spotlight_label)
	discovery_spotlight_button.name = "SkySurveySpotlightPlotButton"
	discovery_spotlight_button.text = "Focus & Plot Course →"
	discovery_spotlight_button.theme_type_variation = "HUDSelected"
	discovery_spotlight_button.focus_mode = Control.FOCUS_NONE
	discovery_spotlight_button.pressed.connect(focus_spotlight_on_chart)
	row.add_child(discovery_spotlight_button)


func show_activity(message: String, duration_s := 0.45) -> void:
	_activity_base_text = message
	_activity_duration = maxf(0.1, duration_s)
	_activity_timer = _activity_duration
	activity_label.text = message + "…"
	activity_bar.value = 20.0
	activity_banner.visible = true


func clear_activity() -> void:
	_activity_timer = 0.0
	activity_banner.visible = false


func is_activity_visible() -> bool:
	return activity_banner.visible


func _refresh_discovery_spotlight(vis: Array) -> void:
	_spotlight_star_id = ""
	var best: Dictionary = {}
	var best_rank := -1
	var best_snr := -1.0
	for det: Dictionary in vis:
		var cls := classify_sky_detection(det)
		if cls == "census":
			continue
		var snr := float(det.get("snr", 0.0))
		if bool(active_instruments.get("bp_phased_array_1km2", false)):
			snr *= 1.85
		if str(det.get("channel", "")).contains("10 um") and bool(active_instruments.get("bp_mir_nuller_10um", false)):
			snr *= 2.4
		if snr < 5.0:
			continue
		var rank := 2 if cls == "bio" else 1
		if rank > best_rank or (rank == best_rank and snr > best_snr):
			best_rank = rank
			best_snr = snr
			best = det
	if best.is_empty():
		discovery_spotlight.visible = false
		return
	_spotlight_star_id = str(best.get("star_id", ""))
	var cls := classify_sky_detection(best)
	var lbl := str(best.get("label", _spotlight_star_id))
	var dist_ly := float(best.get("distance_ly", 0.0))
	var sure := str(best.get("sure", ""))
	var caution := " · caution: photochemical false-positive possible" if (cls == "bio" and (sure == "hint" or str(best.get("ambiguity", "")).to_lower().contains("abiotic"))) else ""
	if cls == "bio":
		discovery_spotlight_label.text = "★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at %s (%.1f ly · SNR %.1f)%s" % [lbl, dist_ly, best_snr, caution]
	else:
		discovery_spotlight_label.text = "◈ ARTIFICIAL SIGNAL DETECTED — %s (%.1f ly · SNR %.1f · %s)" % [lbl, dist_ly, best_snr, str(best.get("channel", ""))]
	discovery_spotlight.visible = mode == "sky_survey"


func focus_spotlight_on_chart() -> Dictionary:
	if not _spotlight_star_id.is_empty():
		select_sky_detection(_spotlight_star_id)
	return examine_selected_on_chart()


func _refresh_live_targets() -> void:
	var targets: Array = []
	var seen := {}
	var star_rows: Array = []
	var body_rows: Array = []
	for b: Variant in world.get("system", {}).get("bodies", []):
		if not (b is Dictionary):
			continue
		var bid := str(b.get("id", ""))
		if bid.is_empty() or seen.has(bid):
			continue
		seen[bid] = true
		var bkind := str(b.get("kind", "body"))
		var bname := str(b.get("name", bid.capitalize()))
		var entry := {"kind": "body", "id": bid, "name": bname, "body_kind": bkind, "label": "%s (%s)" % [bname, bkind.capitalize()]}
		if bkind == "star":
			star_rows.append(entry)
		else:
			body_rows.append(entry)
	targets.append_array(star_rows)
	targets.append_array(body_rows)
	if targets.is_empty():
		for fallback in [
			{"kind": "body", "id": "sun", "name": "Sun", "body_kind": "star", "label": "Sun (Star)"},
			{"kind": "body", "id": "earth", "name": "Earth", "body_kind": "planet", "label": "Earth (Planet)"},
			{"kind": "body", "id": "jupiter", "name": "Jupiter", "body_kind": "planet", "label": "Jupiter (Planet)"},
			{"kind": "body", "id": "saturn", "name": "Saturn", "body_kind": "planet", "label": "Saturn (Planet)"},
		]:
			seen[str(fallback.id)] = true
			targets.append(fallback)
	var bright_ids := ["CNS5:3627", "HIP 71681", "HIP 32349", "CNS5:2497", "HIP 8102", "HIP 16537"]
	var added_stars := 0
	if catalogue != null and catalogue.get("names") is Dictionary:
		for sid: String in bright_ids:
			if seen.has(sid):
				continue
			if catalogue.names.has(sid):
				seen[sid] = true
				var sname: String = str(catalogue.names[sid])
				targets.append({"kind": "catalogue", "id": sid, "name": sname, "body_kind": "star", "label": "%s (Nearby star)" % sname})
				added_stars += 1
	if added_stars == 0 and not seen.has("CNS5:3627"):
		targets.append({"kind": "catalogue", "id": "CNS5:3627", "name": "Alpha Cen A", "body_kind": "star", "label": "Alpha Cen A (Nearby star)"})
	_live_targets = targets
	if live_target_id.is_empty():
		live_target_id = str(reference.get("id", "")) if not reference.is_empty() else str(_live_targets[0].id)
	live_target_picker.clear()
	var pick_idx := 0
	for i in _live_targets.size():
		var item: Dictionary = _live_targets[i]
		live_target_picker.add_item(str(item.label))
		live_target_picker.set_item_metadata(i, str(item.id))
		if str(item.id) == live_target_id:
			pick_idx = i
	if live_target_picker.item_count > 0:
		live_target_picker.select(pick_idx)


func _on_live_target_picked(idx: int) -> void:
	if idx < 0 or idx >= _live_targets.size():
		return
	select_live_target(str(_live_targets[idx].id))


func select_live_target(target_id: String) -> bool:
	if _live_targets.is_empty():
		_refresh_live_targets()
	for i in _live_targets.size():
		var item: Dictionary = _live_targets[i]
		if str(item.id) == target_id:
			live_target_id = target_id
			reference = {"kind": str(item.kind), "id": str(item.id)}
			live_pan = Vector2.ZERO
			live_zoom = 1.0
			live_view.level = 1
			if i < live_target_picker.item_count:
				live_target_picker.select(i)
			_refresh_live()
			_refresh_details()
			return true
	return false


func _current_live_target_entry() -> Dictionary:
	for item: Dictionary in _live_targets:
		if str(item.id) == live_target_id:
			return item
	return _live_targets[0] if not _live_targets.is_empty() else {}


func pan_live(delta_px: Vector2) -> void:
	if mode != "live":
		return
	var lim_x := maxf(image_area.size.x, 320.0) * maxf(0.45, live_zoom * 0.45)
	var lim_y := maxf(image_area.size.y, 240.0) * maxf(0.45, live_zoom * 0.45)
	live_pan = Vector2(clampf(live_pan.x + delta_px.x, -lim_x, lim_x), clampf(live_pan.y + delta_px.y, -lim_y, lim_y))
	_apply_live_transform()
	var target_entry := _current_live_target_entry()
	var target_name := str(target_entry.get("name", "Local Star")) if not target_entry.is_empty() else "Local Star"
	source_line.text = "Live optical telescope · target: %s · magnification %.1f× · pan (%d, %d) px" % [target_name, live_zoom, roundi(live_pan.x), roundi(live_pan.y)]
	image_area.queue_redraw()


func zoom_live(factor: float) -> void:
	if mode != "live" or not is_finite(factor) or factor <= 0.0:
		return
	live_zoom = clampf(live_zoom * factor, 0.5, 8.0)
	live_view.level = 2 if live_zoom >= 2.0 else 1
	_apply_live_transform()
	_update_live_buttons()
	var target_entry := _current_live_target_entry()
	var target_name := str(target_entry.get("name", "Local Star")) if not target_entry.is_empty() else "Local Star"
	source_line.text = "Live optical telescope · target: %s · magnification %.1f× · pan (%d, %d) px" % [target_name, live_zoom, roundi(live_pan.x), roundi(live_pan.y)]
	image_area.queue_redraw()


func set_live_magnification_level(lvl: int) -> void:
	live_view.level = 2 if lvl >= 2 else 1
	live_zoom = maxf(live_zoom, 2.0) if live_view.level == 2 else 1.0
	if live_view.level == 1:
		live_pan = Vector2.ZERO
	_refresh_live()


func reset_live_view() -> void:
	live_view.level = 1
	live_zoom = 1.0
	live_pan = Vector2.ZERO
	_refresh_live()


func _apply_live_transform() -> void:
	if is_equal_approx(live_zoom, 1.0) and live_pan.is_equal_approx(Vector2.ZERO):
		live_view.pivot_offset = Vector2.ZERO
		live_view.scale = Vector2.ONE
		live_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		live_view.pivot_offset = live_view.size * 0.5
		live_view.scale = Vector2(live_zoom, live_zoom)
		live_view.position = live_pan


func _update_live_buttons() -> void:
	live_whole_button.theme_type_variation = "HUDSelected" if live_view.level == 1 else "HUDButton"
	live_close_button.theme_type_variation = "HUDSelected" if live_view.level == 2 else "HUDButton"


func _draw_live_optical_preview() -> void:
	var sz := image_area.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var center := sz * 0.5 + live_pan
	var entry := _current_live_target_entry()
	var tid := str(entry.get("id", live_target_id)).to_lower()
	var tname := str(entry.get("name", "Optical Target"))
	var bkind := str(entry.get("body_kind", "body"))
	var base_r := minf(sz.x, sz.y) * 0.16 * live_zoom
	# Reticle crosshairs & field-of-view ring anchored to the optical viewport.
	var mid := sz * 0.5
	var grid_col := Color(StapledonTheme.DIM, 0.35)
	image_area.draw_line(Vector2(mid.x - 18.0, mid.y), Vector2(mid.x + 18.0, mid.y), grid_col, 1.0)
	image_area.draw_line(Vector2(mid.x, mid.y - 18.0), Vector2(mid.x, mid.y + 18.0), grid_col, 1.0)
	image_area.draw_arc(mid, minf(sz.x, sz.y) * 0.42, 0.0, TAU, 48, Color(StapledonTheme.TEAL, 0.35), 1.0, true)
	if tid == "earth":
		image_area.draw_circle(center, base_r, StapledonTheme.TEAL)
		image_area.draw_arc(center, base_r * 1.04, 0.0, TAU, 48, StapledonTheme.TEAL_LIGHT, 2.0, true)
	elif tid == "saturn":
		image_area.draw_arc(center, base_r * 1.7, 0.0, TAU, 48, Color(StapledonTheme.OCHRE_LIGHT, 0.7), 3.0, true)
		image_area.draw_circle(center, base_r * 0.85, StapledonTheme.OCHRE)
	elif tid == "jupiter":
		image_area.draw_circle(center, base_r * 1.05, StapledonTheme.OCHRE)
		image_area.draw_line(center + Vector2(-base_r * 0.9, -base_r * 0.25), center + Vector2(base_r * 0.9, -base_r * 0.25), StapledonTheme.OCHRE_LIGHT, 3.0)
		image_area.draw_line(center + Vector2(-base_r * 0.85, base_r * 0.25), center + Vector2(base_r * 0.85, base_r * 0.25), StapledonTheme.CORAL, 2.5)
	elif bkind == "star":
		var star_r := maxf(6.0, base_r * 0.35)
		image_area.draw_circle(center, star_r, StapledonTheme.CREAM)
		image_area.draw_arc(center, star_r * 1.8, 0.0, TAU, 32, Color(StapledonTheme.OCHRE_LIGHT, 0.55), 1.5, true)
		image_area.draw_line(center + Vector2(-star_r * 2.8, 0.0), center + Vector2(star_r * 2.8, 0.0), Color(StapledonTheme.CREAM, 0.65), 1.2)
		image_area.draw_line(center + Vector2(0.0, -star_r * 2.8), center + Vector2(0.0, star_r * 2.8), Color(StapledonTheme.CREAM, 0.65), 1.2)
	else:
		image_area.draw_circle(center, base_r * 0.8, StapledonTheme.DIM)
		image_area.draw_arc(center, base_r * 0.82, 0.0, TAU, 36, StapledonTheme.CREAM, 1.5, true)
	var font := ThemeDB.fallback_font
	image_area.draw_string(font, Vector2(14.0, 24.0), "%s · %.1f× · offset (%d, %d) px" % [tname, live_zoom, roundi(live_pan.x), roundi(live_pan.y)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, StapledonTheme.CREAM)

