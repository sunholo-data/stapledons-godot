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
signal observatory_changed(instrument_id: String)
signal survey_detections_synced(detections: Array)
const LOCAL_SPHERE_LY := 326.1564
const ROMAN_DR4_MANIFEST_PATH := "res://data/observations/roman_dr4/manifest.json"
const OBSERVATORY_INSTRUMENTS := [
	{
		"id": "euclid_vis",
		"label": "Euclid VIS (Optical)",
		"summary": "ESA Euclid DR1 optical baseline (0.1\"/px) + ship bow radiometer & 10 um mid-IR",
	},
	{
		"id": "roman_wfi_cgi",
		"label": "Roman WFI + CGI (NIR)",
		"summary": "NASA Roman 2.4 m L2: 300 MP WFI near-IR (A_H/A_V = 0.178 dust piercing) + CGI 10^-9 coronagraph",
	},
	{
		"id": "gaia_dr4",
		"label": "Gaia DR4 (Astrometry)",
		"summary": "ESA Gaia DR4 66-month micro-arcsecond astrometry: dormant stellar-mass black holes & exoplanet wobble hosts",
	},
]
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
var voyage_breadcrumb_row := HBoxContainer.new()
var breadcrumb_survey_button := Button.new()
var breadcrumb_plot_button := Button.new()
var breadcrumb_orbit_button := Button.new()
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
var _spotlight_detection_index := -1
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
var coronagraph_nuller_button := CheckButton.new()
var fabry_perot_button := CheckButton.new()
var observatory_bar := PanelContainer.new()
var observatory_summary_label := Label.new()
var observatory_info_chip := Button.new()
var observatory_buttons := {}
var instrument_euclid_button := Button.new()
var instrument_roman_button := Button.new()
var instrument_gaia_button := Button.new()
var examine_chart_button := Button.new()
var _survey_reach_label := Label.new()
var _survey_reach_bar := ProgressBar.new()
var _survey_detections_box := VBoxContainer.new()
var _survey_detail_label := Label.new()
var _survey_detail_snr_bar := ProgressBar.new()
var _survey_notes_chip := Button.new()
var dwell_mode := "sweep_1hr"
var signal_view := "true"
var observatory_instrument := "euclid_vis"
var unlocked_blueprints := {
	"bp_phased_array_1km2": false,
	"bp_mir_nuller_10um": false,
	"bp_coronagraph_nuller": false,
	"bp_fabry_perot_etalon": false,
}
var active_instruments := {
	"bp_phased_array_1km2": false,
	"bp_mir_nuller_10um": false,
	"bp_coronagraph_nuller": false,
	"bp_fabry_perot_etalon": false,
}
var sky_detections: Array = []
var _custom_sky_detections := false
var _synced_finder_overlay: FinderOverlay = null
var roman_dr4_manifest: Dictionary = {}
var roman_wfi_detections: Array = []
var gaia_dr4_detections: Array = []
var active_detection_index := 0
var _survey_rows_shown: Array = []
var _detection_buttons: Array = []
var _detection_cards: Array = []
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
	_load_roman_dr4_manifest()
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
	_build_voyage_breadcrumb(column)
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
	_build_observatory_bar(column)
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
	_sync_sky_detections_from_world(snapshot)
	if visible:
		if mode == "live": _refresh_live()
		elif mode == "sky_survey": _refresh_sky_survey()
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
	observatory_bar.visible = is_survey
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
	source_line.text = "Live optical · %s · %.1f× · pan (%d, %d) px" % [target_name, live_zoom, roundi(live_pan.x), roundi(live_pan.y)]
	state_line.text = "Drag/arrows: pan · wheel/+/−: zoom · Whole/Limb/Reset"
	state_line.tooltip_text = "Drag or ◀▲▼▶ to pan · wheel / + / − to zoom · Whole disc / Close limb / Reset view · switch to Sky survey for exoplanet and dark-mass leads"
	if live_view.visible and live_view.field_cropped:
		state_line.text = "Native field crop (14° FOV) · Drag/arrows: pan · T: close"
		state_line.tooltip_text = "Native field crop · star extends beyond the 14° telescope field · Drag or arrow keys pan · Press T to close"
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
	dtitle.text = "SKY DWELL & REACH"
	dtitle.theme_type_variation = "HUDCardTitle"
	dtitle.add_theme_font_size_override("font_size", 12)
	lbox.add_child(dtitle)

	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 6)
	lbox.add_child(drow)
	dwell_sweep_button.name = "DwellSweep1Hr"
	dwell_sweep_button.text = "1-hr Sweep"
	dwell_sweep_button.tooltip_text = "1-hr Sky Sweep: 1,303 ly radar · 3,665 ly targeted beacon reach."
	dwell_sweep_button.theme_type_variation = "HUDSelected"
	dwell_sweep_button.focus_mode = Control.FOCUS_NONE
	dwell_sweep_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dwell_sweep_button.add_theme_font_size_override("font_size", 11)
	dwell_sweep_button.pressed.connect(func() -> void: set_dwell_mode("sweep_1hr"))
	ConsoleIcons.bind_hover(dwell_sweep_button, "1-hr Sky Sweep", "", dwell_sweep_button.tooltip_text)
	drow.add_child(dwell_sweep_button)

	dwell_deep_button.name = "DwellDeep30d"
	dwell_deep_button.text = "30-day Deep"
	dwell_deep_button.tooltip_text = "30-day Deep Array Listen: 6,752 ly radar + 10 um mid-IR thermal excess integration."
	dwell_deep_button.theme_type_variation = "HUDButton"
	dwell_deep_button.focus_mode = Control.FOCUS_NONE
	dwell_deep_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dwell_deep_button.add_theme_font_size_override("font_size", 11)
	dwell_deep_button.pressed.connect(func() -> void: set_dwell_mode("deep_30d"))
	ConsoleIcons.bind_hover(dwell_deep_button, "30-day Deep Array", "", dwell_deep_button.tooltip_text)
	drow.add_child(dwell_deep_button)

	_survey_reach_bar.name = "SurveyReachBar"
	_survey_reach_bar.theme_type_variation = "HUDProgress"
	_survey_reach_bar.show_percentage = false
	_survey_reach_bar.min_value = 0.0
	_survey_reach_bar.max_value = 100.0
	_survey_reach_bar.value = 30.0
	_survey_reach_bar.custom_minimum_size = Vector2(0.0, 8.0)
	lbox.add_child(_survey_reach_bar)

	_survey_reach_label.theme_type_variation = "HUDHint"
	_survey_reach_label.clip_text = true
	_survey_reach_label.add_theme_font_size_override("font_size", 11)
	lbox.add_child(_survey_reach_label)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	lbox.add_child(srow)
	true_signal_button.name = "SignalViewTrue"
	true_signal_button.text = "Raw Counts"
	true_signal_button.tooltip_text = "True noisy photon/radiometer counts before model fitting"
	true_signal_button.theme_type_variation = "HUDSelected"
	true_signal_button.focus_mode = Control.FOCUS_NONE
	true_signal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	true_signal_button.add_theme_font_size_override("font_size", 11)
	true_signal_button.pressed.connect(func() -> void: set_signal_view("true"))
	srow.add_child(true_signal_button)

	processed_signal_button.name = "SignalViewProcessed"
	processed_signal_button.text = "Fitted Curve"
	processed_signal_button.tooltip_text = "Processed fitted spectral or astrometric reflex curve"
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

	coronagraph_nuller_button.name = "SlotCoronagraphNuller"
	coronagraph_nuller_button.focus_mode = Control.FOCUS_NONE
	coronagraph_nuller_button.add_theme_font_size_override("font_size", 11)
	coronagraph_nuller_button.toggled.connect(func(on: bool) -> void: set_instrument_active("bp_coronagraph_nuller", on))
	lbox.add_child(coronagraph_nuller_button)

	fabry_perot_button.name = "SlotFabryPerotEtalon"
	fabry_perot_button.focus_mode = Control.FOCUS_NONE
	fabry_perot_button.add_theme_font_size_override("font_size", 11)
	fabry_perot_button.toggled.connect(func(on: bool) -> void: set_instrument_active("bp_fabry_perot_etalon", on))
	lbox.add_child(fabry_perot_button)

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
	examine_chart_button.text = "Examine on 3D Star Chart →"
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
	var thdr := HBoxContainer.new()
	thdr.name = "TraceHeaderRow"
	thdr.add_theme_constant_override("separation", 8)
	tcol.add_child(thdr)
	_survey_detail_label.theme_type_variation = "HUDLabel"
	_survey_detail_label.clip_text = true
	_survey_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_survey_detail_label.add_theme_font_size_override("font_size", 11)
	thdr.add_child(_survey_detail_label)
	_survey_detail_snr_bar.name = "TraceSnrMeter"
	_survey_detail_snr_bar.theme_type_variation = "HUDProgress"
	_survey_detail_snr_bar.show_percentage = false
	_survey_detail_snr_bar.min_value = 0.0
	_survey_detail_snr_bar.max_value = 25.0
	_survey_detail_snr_bar.value = 0.0
	_survey_detail_snr_bar.custom_minimum_size = Vector2(76.0, 9.0)
	_survey_detail_snr_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thdr.add_child(_survey_detail_snr_bar)
	_survey_notes_chip.name = "SurveyNotesChip"
	_survey_notes_chip.text = "Notes [i]"
	_survey_notes_chip.theme_type_variation = "HUDFlat"
	_survey_notes_chip.focus_mode = Control.FOCUS_NONE
	_survey_notes_chip.add_theme_font_size_override("font_size", 11)
	thdr.add_child(_survey_notes_chip)
	_survey_trace_canvas.custom_minimum_size = Vector2(200, 72)
	_survey_trace_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_survey_trace_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_survey_trace_canvas.draw.connect(_draw_sky_trace)
	tcol.add_child(_survey_trace_canvas)


func _build_voyage_breadcrumb(parent: VBoxContainer) -> void:
	voyage_breadcrumb_row.name = "VoyageBreadcrumbRow"
	voyage_breadcrumb_row.add_theme_constant_override("separation", 4)
	parent.add_child(voyage_breadcrumb_row)

	breadcrumb_survey_button.name = "BreadcrumbStepSurvey"
	breadcrumb_survey_button.text = "1. Survey Sky [T]"
	breadcrumb_survey_button.tooltip_text = "Step 1: Sweep the bow sky for biosignatures, artificial beacons, and Gaia DR4 dark-mass leads"
	breadcrumb_survey_button.theme_type_variation = "HUDSelected"
	breadcrumb_survey_button.focus_mode = Control.FOCUS_NONE
	breadcrumb_survey_button.add_theme_font_size_override("font_size", 11)
	breadcrumb_survey_button.pressed.connect(func() -> void: set_mode("sky_survey"))
	voyage_breadcrumb_row.add_child(breadcrumb_survey_button)

	var sep1 := Label.new()
	sep1.text = "→"
	sep1.theme_type_variation = "HUDHint"
	sep1.add_theme_font_size_override("font_size", 11)
	voyage_breadcrumb_row.add_child(sep1)

	breadcrumb_plot_button.name = "BreadcrumbStepPlot"
	breadcrumb_plot_button.text = "2. Plot & Launch [M]"
	breadcrumb_plot_button.tooltip_text = "Step 2: Focus the selected sky lead on the 3D Star Chart, choose cruise speed, and launch"
	breadcrumb_plot_button.theme_type_variation = "HUDFlat"
	breadcrumb_plot_button.focus_mode = Control.FOCUS_NONE
	breadcrumb_plot_button.add_theme_font_size_override("font_size", 11)
	breadcrumb_plot_button.pressed.connect(func() -> void:
		if mode == "sky_survey":
			examine_selected_on_chart()
		elif not reference.is_empty():
			open_map.emit(reference.duplicate(true))
		else:
			set_mode("sky_survey")
			examine_selected_on_chart())
	voyage_breadcrumb_row.add_child(breadcrumb_plot_button)

	var sep2 := Label.new()
	sep2.text = "→"
	sep2.theme_type_variation = "HUDHint"
	sep2.add_theme_font_size_override("font_size", 11)
	voyage_breadcrumb_row.add_child(sep2)

	breadcrumb_orbit_button.name = "BreadcrumbStepOrbit"
	breadcrumb_orbit_button.text = "3. Orbit & Contact [O]"
	breadcrumb_orbit_button.tooltip_text = "Step 3: After arriving at your destination star, press [O] to open Orbital Contact"
	breadcrumb_orbit_button.theme_type_variation = "HUDFlat"
	breadcrumb_orbit_button.focus_mode = Control.FOCUS_NONE
	breadcrumb_orbit_button.add_theme_font_size_override("font_size", 11)
	ConsoleIcons.bind_hover(breadcrumb_orbit_button, "Orbit & Contact", "O", breadcrumb_orbit_button.tooltip_text)
	voyage_breadcrumb_row.add_child(breadcrumb_orbit_button)


func _build_observatory_bar(parent: VBoxContainer) -> void:
	observatory_bar.name = "ObservatoryInstrumentBar"
	observatory_bar.theme_type_variation = "HUDPanel"
	observatory_bar.visible = false
	parent.add_child(observatory_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	observatory_bar.add_child(col)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	col.add_child(row)
	var lbl := Label.new()
	lbl.text = "OBSERVATORY:"
	lbl.theme_type_variation = "HUDCaption"
	lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(lbl)
	var btn_map := {
		"euclid_vis": instrument_euclid_button,
		"roman_wfi_cgi": instrument_roman_button,
		"gaia_dr4": instrument_gaia_button,
	}
	var name_map := {
		"euclid_vis": "InstrumentEuclidVisButton",
		"roman_wfi_cgi": "InstrumentRomanWfiCgiButton",
		"gaia_dr4": "InstrumentGaiaDr4Button",
	}
	for spec: Dictionary in OBSERVATORY_INSTRUMENTS:
		var inst_id := str(spec.id)
		var btn: Button = btn_map[inst_id]
		btn.name = str(name_map[inst_id])
		btn.text = str(spec.label)
		btn.tooltip_text = str(spec.summary)
		btn.theme_type_variation = "HUDSelected" if inst_id == observatory_instrument else "HUDButton"
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func() -> void: set_observatory_instrument(inst_id))
		ConsoleIcons.bind_hover(btn, str(spec.label), "", str(spec.summary))
		row.add_child(btn)
		observatory_buttons[inst_id] = btn
	observatory_info_chip.name = "ObservatoryInfoChip"
	observatory_info_chip.text = "Spec [i]"
	observatory_info_chip.theme_type_variation = "HUDFlat"
	observatory_info_chip.focus_mode = Control.FOCUS_NONE
	observatory_info_chip.add_theme_font_size_override("font_size", 11)
	ConsoleIcons.bind_hover(observatory_info_chip, str(OBSERVATORY_INSTRUMENTS[0].label), "", str(OBSERVATORY_INSTRUMENTS[0].summary))
	row.add_child(observatory_info_chip)
	observatory_summary_label.name = "ObservatorySummaryLabel"
	observatory_summary_label.theme_type_variation = "HUDHint"
	observatory_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	observatory_summary_label.add_theme_font_size_override("font_size", 11)
	observatory_summary_label.text = str(OBSERVATORY_INSTRUMENTS[0].summary)
	observatory_summary_label.visible = false
	col.add_child(observatory_summary_label)


func _load_roman_dr4_manifest() -> void:
	roman_dr4_manifest = {}
	roman_wfi_detections.clear()
	gaia_dr4_detections.clear()
	if not FileAccess.file_exists(ROMAN_DR4_MANIFEST_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROMAN_DR4_MANIFEST_PATH))
	if not (parsed is Dictionary):
		return
	roman_dr4_manifest = parsed
	for bh_v: Variant in roman_dr4_manifest.get("dormant_black_holes", []):
		if not (bh_v is Dictionary):
			continue
		var bh: Dictionary = bh_v
		var dist_ly := float(bh.get("distance_ly", 0.0))
		var m_dark := float(bh.get("dark_mass_msun", 0.0))
		var wobble := float(bh.get("wobble_mas", 0.0))
		var spin := float(bh.get("kerr_spin", 0.0))
		var comp := str(bh.get("companion_type", "Star"))
		var snr := float(bh.get("snr_66mo", 0.0))
		gaia_dr4_detections.append({
			"star_id": str(bh.get("id", "")),
			"label": str(bh.get("name", "")),
			"pos": bh.get("pos", [0.0, 0.0, 0.0]),
			"distance_ly": dist_ly,
			"channel": "Gaia DR4 dark mass (%.2f M_sun · %.2f mas wobble · s=%.2f)" % [m_dark, wobble, spin],
			"kind": "dormant_bh",
			"snr": snr,
			"light_age_yr": dist_ly,
			"min_dwell": "sweep_1hr",
			"observatory": "gaia_dr4",
			"dark_mass_msun": m_dark,
			"mass_function_msun": float(bh.get("mass_function_msun", 0.0)),
			"kerr_spin": spin,
			"wobble_mas": wobble,
			"companion_type": comp,
			"companion_teff_k": float(bh.get("companion_teff_k", 0.0)),
			"companion_v_mag": float(bh.get("companion_v_mag", 0.0)),
			"av_mag": float(bh.get("av_mag", 0.0)),
			"ambiguity": "%s Companion: %s. Zero optical or radio accretion excess." % [str(bh.get("summary", "")), comp],
		})
	for h_v: Variant in roman_dr4_manifest.get("astrometric_hosts", []):
		if not (h_v is Dictionary):
			continue
		var h: Dictionary = h_v
		var dist_ly := float(h.get("distance_ly", 0.0))
		var av := float(h.get("av_mag", 0.0))
		var t_nir := float(h.get("nir_transmission", 1.0))
		var t_vis := float(h.get("vis_transmission", 1.0))
		var wobble := float(h.get("wobble_mas", 0.0))
		var snr_dr4 := float(h.get("snr_66mo", 0.0))
		var sep_mas := float(h.get("ang_sep_mas", 0.0))
		var cgi_base := float(h.get("roman_cgi_snr_baseline", 0.0))
		var cgi_null := float(h.get("roman_cgi_snr_nuller", 0.0))
		var is_bio := bool(h.get("biosignature_candidate", false))
		gaia_dr4_detections.append({
			"star_id": str(h.get("id", "")),
			"label": str(h.get("name", "")),
			"pos": h.get("pos", [0.0, 0.0, 0.0]),
			"distance_ly": dist_ly,
			"channel": "Gaia DR4 astrometric wobble (%.3f mas · %.2f M_Jup)" % [wobble, float(h.get("planet_mass_mjup", 0.0))],
			"kind": "bio" if (is_bio and av < 1.0) else "census",
			"snr": snr_dr4,
			"light_age_yr": dist_ly,
			"min_dwell": "sweep_1hr" if dist_ly < 300.0 else "deep_30d",
			"observatory": "gaia_dr4",
			"wobble_mas": wobble,
			"av_mag": av,
			"ambiguity": str(h.get("summary", "")),
		})
		if av >= 2.0:
			var wfi_snr := maxf(6.5, t_nir * 22.0)
			roman_wfi_detections.append({
				"star_id": str(h.get("id", "")),
				"label": str(h.get("name", "")),
				"pos": h.get("pos", [0.0, 0.0, 0.0]),
				"distance_ly": dist_ly,
				"channel": "Roman WFI Near-IR 0.8-2.0 um (T_H %.0f%% vs VIS %.1f%%)" % [t_nir * 100.0, t_vis * 100.0],
				"kind": "bio" if is_bio else "census",
				"snr": wfi_snr,
				"light_age_yr": dist_ly,
				"min_dwell": "sweep_1hr" if dist_ly < 500.0 else "deep_30d",
				"observatory": "roman_wfi_cgi",
				"roman_mode": "wfi_nir",
				"av_mag": av,
				"nir_transmission": t_nir,
				"vis_transmission": t_vis,
				"ang_sep_mas": sep_mas,
				"roman_cgi_snr_baseline": cgi_base,
				"roman_cgi_snr_nuller": cgi_null,
				"ambiguity": str(h.get("summary", "")),
			})
		else:
			roman_wfi_detections.append({
				"star_id": str(h.get("id", "")),
				"label": str(h.get("name", "")),
				"pos": h.get("pos", [0.0, 0.0, 0.0]),
				"distance_ly": dist_ly,
				"channel": "Roman CGI 10^-9 direct spectrum (%.0f mas · %s)" % [sep_mas, "O2/CH4 band" if is_bio else "reflected continuum"],
				"kind": "bio" if is_bio else "census",
				"snr": cgi_base,
				"light_age_yr": dist_ly,
				"min_dwell": "sweep_1hr",
				"observatory": "roman_wfi_cgi",
				"roman_mode": "cgi_coronagraph",
				"av_mag": av,
				"nir_transmission": t_nir,
				"vis_transmission": t_vis,
				"ang_sep_mas": sep_mas,
				"roman_cgi_snr_baseline": cgi_base,
				"roman_cgi_snr_nuller": cgi_null,
				"ambiguity": str(h.get("summary", "")),
			})


func attach_finder_overlay(overlay: FinderOverlay) -> void:
	_synced_finder_overlay = overlay


func _resolve_finder_overlay() -> FinderOverlay:
	if _synced_finder_overlay != null and is_instance_valid(_synced_finder_overlay):
		return _synced_finder_overlay
	var p: Node = get_parent()
	while p != null:
		var cand: Variant = p.get("finder_overlay")
		if cand is FinderOverlay:
			return cand as FinderOverlay
		p = p.get_parent()
	return null


static func _has_live_evidence(snapshot: Dictionary) -> bool:
	return not snapshot.is_empty() and (snapshot.get("evidence") is Dictionary or snapshot.get("finder") is Dictionary)


static func _evidence_channel_label(c: Dictionary, cls: String) -> String:
	var sigs: Array = c.get("signals", []) if c.get("signals") is Array else []
	var meths: Array = c.get("methods", []) if c.get("methods") is Array else []
	var recs: Array = c.get("records", []) if c.get("records") is Array else []
	var rec_qs: Array[String] = []
	for rv: Variant in recs:
		if rv is Dictionary and bool((rv as Dictionary).get("detected", true)):
			var q := str((rv as Dictionary).get("quantity", "")).to_lower()
			if not q.is_empty() and not rec_qs.has(q):
				rec_qs.append(q)
	if cls == "dormant_bh":
		return "Gaia DR4 dark mass"
	if cls == "bio":
		var parts: Array[String] = []
		if sigs.has("o2_ch4") or (sigs.has("o2") and sigs.has("ch4")) or (rec_qs.has("o2") and rec_qs.has("ch4")):
			parts.append("O2 + CH4")
		elif sigs.has("o2") or rec_qs.has("o2"):
			parts.append("O2 A-band")
		elif sigs.has("ch4") or rec_qs.has("ch4"):
			parts.append("CH4")
		if sigs.has("red_edge") or sigs.has("edge") or rec_qs.has("red_edge"):
			parts.append("Red edge")
		return " / ".join(parts) if not parts.is_empty() else "Possible biosignature"
	if cls == "techno":
		if sigs.has("beacon") or rec_qs.has("beacon"):
			return "Targeted beacon"
		if sigs.has("leakage") or rec_qs.has("leakage"):
			return "Radio leakage"
		return str(c.get("channel", "Possible technology"))
	if meths.has("transit") or sigs.has("transit") or rec_qs.has("transit"):
		return "Transit"
	return "Planet candidate"


## A measured range alone does not determine where to steer. Nearby catalogue
## entries can omit coordinates and let the chart resolve the host by ID.
static func survey_position(row: Dictionary) -> Array:
	var p: Variant = row.get("pos")
	if p is Dictionary and p.has_all(["x", "y", "z"]):
		p = [p.x, p.y, p.z]
	if not p is Array or p.size() < 3: return []
	for i in 3:
		if not (p[i] is float or p[i] is int) or not is_finite(float(p[i])): return []
	if p[0] == 0 and p[1] == 0 and p[2] == 0: return []
	return [float(p[0]), float(p[1]), float(p[2])]


func _sync_sky_detections_from_world(snapshot: Dictionary) -> void:
	if _custom_sky_detections:
		return
	if not _has_live_evidence(snapshot):
		sky_detections.clear()
		if snapshot.is_empty():
			for det: Dictionary in DEFAULT_SKY_DETECTIONS:
				sky_detections.append(det.duplicate(true))
		return
	var current := current_sky_detection() if observatory_instrument == "euclid_vis" else {}
	var sec: Dictionary = snapshot["evidence"] if snapshot.get("evidence") is Dictionary else snapshot["finder"]
	var derived: Array = []
	var seen_hosts := {}
	var raw_cands: Array = sec.get("candidates", []) if sec.get("candidates") is Array else []
	for cv: Variant in raw_cands:
		if not (cv is Dictionary):
			continue
		var c: Dictionary = cv
		var sid := str(c.get("host", c.get("id", "")))
		if sid.is_empty():
			continue
		var cls := FinderOverlay.classify_signal(c)
		var dist_ly := float(c.get("distance_ly", 0.0))
		var belief: Dictionary = c.get("belief", {}) if c.get("belief") is Dictionary else {}
		var snr := FinderOverlay.candidate_snr(c)
		var light_age := float(belief.get("light_age_years", dist_ly))
		var mapped_kind := "biosignature" if cls == "bio" else ("technosignature" if cls == "techno" else ("dormant_bh" if cls == "dormant_bh" else "census"))
		var det := {
			"star_id": sid,
			"world_id": str(c.get("id", c.get("world", sid))),
			"label": str(c.get("name", sid)),
			"pos": survey_position(c),
			"distance_ly": dist_ly,
			"channel": _evidence_channel_label(c, cls),
			"kind": mapped_kind,
			"snr": snr,
			"sure": str(belief.get("sure", "")),
			"light_age_yr": light_age,
			"min_dwell": "sweep_1hr",
			"observatory": "euclid_vis",
			"signals": (c.get("signals", []) as Array).duplicate(true) if c.get("signals") is Array else [],
			"methods": (c.get("methods", []) as Array).duplicate(true) if c.get("methods") is Array else [],
			"ambiguity": str(c.get("seen", "Planet candidate. Further observations needed.")),
		}
		if c.has("dark_mass_msun"):
			det["dark_mass_msun"] = float(c.get("dark_mass_msun", 0.0))
		derived.append(det)
		seen_hosts[sid] = true
	var top_records: Array = sec.get("records", []) if sec.get("records") is Array else []
	for rv: Variant in top_records:
		if not (rv is Dictionary):
			continue
		var r: Dictionary = rv
		var rsid := str(r.get("host", r.get("star_id", "")))
		if rsid.is_empty() or seen_hosts.has(rsid) or not bool(r.get("detected", true)):
			continue
		var rcls := FinderOverlay.classify_signal(r)
		var rdist := float(r.get("distance_ly", 0.0))
		var rkind := "biosignature" if rcls == "bio" else ("technosignature" if rcls == "techno" else ("dormant_bh" if rcls == "dormant_bh" else "hz"))
		derived.append({
			"star_id": rsid,
			"label": str(r.get("name", rsid)),
			"pos": survey_position(r),
			"distance_ly": rdist,
			"channel": _evidence_channel_label(r, rcls),
			"kind": rkind,
			"snr": FinderOverlay.candidate_snr(r),
			"light_age_yr": rdist,
			"min_dwell": "sweep_1hr",
			"observatory": "euclid_vis",
			"ambiguity": str(r.get("seen", "Observed record in local survey sphere.")),
		})
		seen_hosts[rsid] = true
	# All default rows are demonstration data, even the distant beacons.
	sky_detections = derived
	if observatory_instrument != "euclid_vis": return
	active_detection_index = 0
	if current.is_empty(): return
	var rows := visible_sky_detections()
	for i in rows.size():
		if rows[i].get("star_id") == current.get("star_id") and rows[i].get("world_id") == current.get("world_id"):
			active_detection_index = i
			return


func export_sync_detections() -> Array:
	var out: Array = []
	for det: Dictionary in visible_sky_detections():
		var dist_ly := float(det.get("distance_ly", 0.0))
		var is_far_or_ext := dist_ly > LOCAL_SPHERE_LY or observatory_instrument != "euclid_vis" or str(det.get("min_dwell", "")) == "deep_30d"
		if not is_far_or_ext:
			continue
		var cls := classify_sky_detection(det)
		var eff_snr := effective_detection_snr(det)
		var sid := str(det.get("star_id", ""))
		# A classification is not a measurement. A mid-IR excess, for
		# example, doesn't imply a radio beacon or a resource offer.
		var entry := {
			"id": sid,
			"host": sid,
			"star_id": sid,
			"world_id": str(det.get("world_id", "")),
			"name": str(det.get("label", sid)),
			"label": str(det.get("label", sid)),
			"kind": "dormant_bh" if cls == "dormant_bh" else ("bio" if cls == "bio" else ("technosignature" if cls == "techno" else "census")),
			"channel": str(det.get("channel", "")),
			"signals": det.get("signals", []),
			"methods": det.get("methods", []),
			"pos": survey_position(det),
			"distance_ly": dist_ly,
			"snr": eff_snr,
			"observatory": observatory_instrument,
			"belief": {"light_age_years": float(det.get("light_age_yr", dist_ly)), "snr": eff_snr},
			"offer": det.get("offer", {}),
		}
		if det.has("dark_mass_msun"):
			entry["dark_mass_msun"] = float(det.get("dark_mass_msun", 0.0))
			entry["kerr_spin"] = float(det.get("kerr_spin", 0.0))
			entry["wobble_mas"] = float(det.get("wobble_mas", 0.0))
			entry["companion_type"] = str(det.get("companion_type", ""))
		out.append(entry)
	return out


func sync_to_finder_overlay() -> Array:
	var synced := export_sync_detections()
	var overlay := _resolve_finder_overlay()
	if overlay != null:
		overlay.sync_survey_detections(synced)
	survey_detections_synced.emit(synced)
	return synced


func set_observatory_instrument(inst_id: String) -> bool:
	if inst_id not in ["euclid_vis", "roman_wfi_cgi", "gaia_dr4"]:
		return false
	observatory_instrument = inst_id
	active_detection_index = 0
	if inst_id == "roman_wfi_cgi":
		show_activity("Aligning Roman 2.4 m WFI near-IR mosaic & CGI coronagraph", 0.45)
	elif inst_id == "gaia_dr4":
		show_activity("Querying ESA Gaia DR4 66-month astrometric wobble & dark-mass archive", 0.45)
	else:
		show_activity("Switching to Euclid VIS optical 0.1\"/px & bow radiometer baseline", 0.40)
	_refresh_sky_survey()
	sync_to_finder_overlay()
	observatory_changed.emit(inst_id)
	return true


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
	if dwell_mode == "deep_30d" or observatory_instrument != "euclid_vis":
		sync_to_finder_overlay()
	dwell_requested.emit(dwell_mode)


func set_signal_view(v: String) -> void:
	signal_view = "processed" if v == "processed" else "true"
	_refresh_sky_survey()


func unlock_blueprint(bp_id: String) -> void:
	unlocked_blueprints[bp_id] = true
	if bp_id in ["bp_phased_array_1km2", "bp_mir_nuller_10um", "bp_coronagraph_nuller", "bp_fabry_perot_etalon"]:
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
	_custom_sky_detections = true
	sky_detections = rows.duplicate(true)
	active_detection_index = 0
	_refresh_sky_survey()


static func classify_sky_detection(det: Dictionary) -> String:
	var kind := str(det.get("kind", "")).to_lower()
	var ch := str(det.get("channel", "")).to_lower()
	if kind in ["dormant_bh", "black_hole", "bh"] or ch.contains("dark mass") or ch.contains("dormant bh") or float(det.get("dark_mass_msun", 0.0)) >= 3.0:
		return "dormant_bh"
	if kind in ["bio", "biosignature"] or ch.contains("o2") or ch.contains("ch4") or ch.contains("red edge") or ch.contains("red_edge"):
		return "bio"
	if kind in ["tech", "techno", "technosignature"] or ch.contains("beacon") or ch.contains("carrier") or ch.contains("leakage") or ch.contains("10 um") or ch.contains("mid-ir"):
		return "techno"
	return "census"


static func sky_detection_badge(det: Dictionary) -> String:
	match classify_sky_detection(det):
		"dormant_bh": return "[◉ DARK MASS · GAIA DR4]"
		"bio": return "[★ BIO · POSSIBLE]"
		"techno": return "[◈ TECH · POSSIBLE]"
		_: return "[" + compact_signal_badge(det) + "]"


static func compact_signal_badge(det: Dictionary) -> String:
	match classify_sky_detection(det):
		"dormant_bh": return "◉ DARK MASS"
		"bio": return "★ BIO"
		"techno": return "◈ TECH"
		_: return "◌ TRANSIT" if str(det.get("channel", "")).to_lower().contains("transit") else "◌ PLANET"


static func snr_confidence_label(snr: float) -> String:
	if snr >= 12.0:
		return "Strong"
	if snr >= 8.0:
		return "Clear"
	if snr >= 5.0:
		return "Moderate"
	return "Faint"


static func _detection_tooltip_text(det: Dictionary, eff_snr: float) -> String:
	var pos := survey_position(det)
	var lines: Array[String] = [
		"%s  (%s)" % [str(det.get("label", "")), str(det.get("star_id", ""))],
		"Signal: %s · %s" % [compact_signal_badge(det), str(det.get("channel", ""))],
		"Distance: %.1f ly · Light age: %.1f yr · SNR %.1f (%s)" % [
			float(det.get("distance_ly", 0.0)),
			float(det.get("light_age_yr", det.get("distance_ly", 0.0))),
			eff_snr,
			snr_confidence_label(eff_snr),
		],
	]
	if not pos.is_empty():
		lines.append("Coordinates [%.1f, %.1f, %.1f] ly" % pos)
	var amb := str(det.get("ambiguity", "")).strip_edges()
	if not amb.is_empty():
		lines.append("Spectroscopic / Observatory Notes:\n%s" % amb)
	return "\n".join(lines)


func _active_source_detections() -> Array:
	if observatory_instrument == "roman_wfi_cgi":
		return roman_wfi_detections
	if observatory_instrument == "gaia_dr4":
		return gaia_dr4_detections
	return sky_detections


func visible_sky_detections() -> Array:
	var bh_out: Array = []
	var bio_out: Array = []
	var tech_out: Array = []
	var census_out: Array = []
	for det: Dictionary in _active_source_detections():
		var min_d := str(det.get("min_dwell", "sweep_1hr"))
		if min_d == "deep_30d" and dwell_mode != "deep_30d":
			continue
		match classify_sky_detection(det):
			"dormant_bh": bh_out.append(det)
			"bio": bio_out.append(det)
			"techno": tech_out.append(det)
			_: census_out.append(det)
	if observatory_instrument == "gaia_dr4":
		return bh_out + bio_out + tech_out + census_out
	return bio_out + tech_out + bh_out + census_out


func effective_detection_snr(det: Dictionary) -> float:
	var snr := float(det.get("snr", 0.0))
	if str(det.get("observatory", "")) == "roman_wfi_cgi" or observatory_instrument == "roman_wfi_cgi":
		if bool(active_instruments.get("bp_coronagraph_nuller", false)):
			if str(det.get("roman_mode", "")) == "cgi_coronagraph" and det.has("roman_cgi_snr_nuller"):
				snr = float(det.get("roman_cgi_snr_nuller", snr))
			elif det.has("roman_cgi_snr_nuller"):
				snr = maxf(snr * 1.25, float(det.get("roman_cgi_snr_nuller", snr)))
		if bool(active_instruments.get("bp_fabry_perot_etalon", false)):
			snr *= 1.45
	if bool(active_instruments.get("bp_phased_array_1km2", false)):
		snr *= 1.85
	if str(det.get("channel", "")).contains("10 um") and bool(active_instruments.get("bp_mir_nuller_10um", false)):
		snr *= 2.4
	return snr


func select_sky_detection(index_or_id: Variant, world_id := "") -> bool:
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
		if str(vis[i].get("star_id", "")) == want and (world_id.is_empty() or str(vis[i].get("world_id", "")) == world_id):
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
	base["snr"] = effective_detection_snr(base)
	if str(base.get("channel", "")).contains("10 um") and bool(active_instruments.get("bp_mir_nuller_10um", false)):
		base["ambiguity"] = "10 um Mid-IR Nuller (0.5% SED floor): thermal excess cleanly separated from warm dust."
	elif str(base.get("roman_mode", "")) == "cgi_coronagraph" and bool(active_instruments.get("bp_coronagraph_nuller", false)):
		base["ambiguity"] = "%s [Coronagraph Adaptive Nuller active: IWA 2.25 lambda/D, 3.3x glare suppression]" % str(base.get("ambiguity", ""))
	elif str(base.get("observatory", "")) == "roman_wfi_cgi" and bool(active_instruments.get("bp_fabry_perot_etalon", false)):
		base["ambiguity"] = "%s [Fabry-Perot NIR Etalon active: high-R O2/CH4/H2O absorption resolved]" % str(base.get("ambiguity", ""))
	return base


func examine_selected_on_chart() -> Dictionary:
	var det := current_sky_detection()
	if det.is_empty():
		return {}
	var sid := str(det.get("star_id", ""))
	var pos64 := survey_position(det)
	var ref := {
		"kind": "syn1" if sid.begins_with("syn1:") else "catalogue",
		"id": sid,
		"star_id": sid,
		"label": str(det.get("label", sid)),
		"world_id": str(det.get("world_id", "")),
		"distance_ly": float(det.get("distance_ly", 0.0)),
		"channel": str(det.get("channel", "")),
		"snr": float(det.get("snr", 0.0)),
		"light_age_yr": float(det.get("light_age_yr", det.get("distance_ly", 0.0))),
		"dwell_mode": dwell_mode,
		"observatory": observatory_instrument,
		"signal_class": classify_sky_detection(det),
		"plot_course": true,
	}
	if not pos64.is_empty():
		ref["pos"] = pos64
	if det.has("dark_mass_msun"):
		ref["dark_mass_msun"] = float(det.get("dark_mass_msun", 0.0))
		ref["kerr_spin"] = float(det.get("kerr_spin", 0.0))
		ref["wobble_mas"] = float(det.get("wobble_mas", 0.0))
		ref["companion_type"] = str(det.get("companion_type", ""))
	sync_to_finder_overlay()
	open_map.emit(ref)
	return ref


func _refresh_sky_survey() -> void:
	var is_deep := dwell_mode == "deep_30d"
	dwell_sweep_button.theme_type_variation = "HUDButton" if is_deep else "HUDSelected"
	dwell_deep_button.theme_type_variation = "HUDSelected" if is_deep else "HUDButton"
	true_signal_button.theme_type_variation = "HUDSelected" if signal_view == "true" else "HUDButton"
	processed_signal_button.theme_type_variation = "HUDSelected" if signal_view == "processed" else "HUDButton"

	for spec: Dictionary in OBSERVATORY_INSTRUMENTS:
		var inst_id := str(spec.id)
		if observatory_buttons.has(inst_id):
			var ob: Button = observatory_buttons[inst_id]
			ob.theme_type_variation = "HUDSelected" if inst_id == observatory_instrument else "HUDButton"
		if inst_id == observatory_instrument:
			observatory_summary_label.text = str(spec.summary)
			ConsoleIcons.bind_hover(observatory_info_chip, str(spec.label), "", str(spec.summary))

	var arr_ok := is_blueprint_unlocked("bp_phased_array_1km2")
	var mir_ok := is_blueprint_unlocked("bp_mir_nuller_10um")
	var cgi_ok := is_blueprint_unlocked("bp_coronagraph_nuller")
	var fp_ok := is_blueprint_unlocked("bp_fabry_perot_etalon")
	phased_array_button.disabled = not arr_ok
	phased_array_button.set_pressed_no_signal(arr_ok and bool(active_instruments.get("bp_phased_array_1km2", false)))
	phased_array_button.text = "● Phased Array" if (arr_ok and phased_array_button.button_pressed) else ("○ Phased Array" if arr_ok else "Phased Array · Awaiting fabricated blueprint")
	phased_array_button.tooltip_text = "1 km^2 Phased-Array Feed · +85%% SNR & 1.5x radar reach (%s)" % ("Active" if (arr_ok and phased_array_button.button_pressed) else ("Ready" if arr_ok else "Fabricate blueprint in Town Council"))
	mir_nuller_button.disabled = not mir_ok
	mir_nuller_button.set_pressed_no_signal(mir_ok and bool(active_instruments.get("bp_mir_nuller_10um", false)))
	mir_nuller_button.text = "● 10 um Nuller" if (mir_ok and mir_nuller_button.button_pressed) else ("○ 10 um Nuller" if mir_ok else "10 um Nuller · Awaiting fabricated blueprint")
	mir_nuller_button.tooltip_text = "10 um Mid-IR Nuller · 0.5%% SED floor & 2.4x mid-IR SNR (%s)" % ("Active" if (mir_ok and mir_nuller_button.button_pressed) else ("Ready" if mir_ok else "Fabricate blueprint in Town Council"))
	coronagraph_nuller_button.disabled = not cgi_ok
	coronagraph_nuller_button.set_pressed_no_signal(cgi_ok and bool(active_instruments.get("bp_coronagraph_nuller", false)))
	coronagraph_nuller_button.text = "● CGI Nuller" if (cgi_ok and coronagraph_nuller_button.button_pressed) else ("○ CGI Nuller" if cgi_ok else "CGI Nuller · Awaiting fabricated blueprint")
	coronagraph_nuller_button.tooltip_text = "Roman CGI Adaptive Nuller · IWA 2.25 lambda/D, 3.3x glare suppression (%s)" % ("Active" if (cgi_ok and coronagraph_nuller_button.button_pressed) else ("Ready" if cgi_ok else "Fabricate blueprint in Town Council"))
	fabry_perot_button.disabled = not fp_ok
	fabry_perot_button.set_pressed_no_signal(fp_ok and bool(active_instruments.get("bp_fabry_perot_etalon", false)))
	fabry_perot_button.text = "● NIR Etalon" if (fp_ok and fabry_perot_button.button_pressed) else ("○ NIR Etalon" if fp_ok else "NIR Etalon · Awaiting fabricated blueprint")
	fabry_perot_button.tooltip_text = "Fabry-Perot NIR Etalon · High-R O2/CH4/H2O spectroscopy, 1.45x NIR SNR (%s)" % ("Active" if (fp_ok and fabry_perot_button.button_pressed) else ("Ready" if fp_ok else "Fabricate blueprint in Town Council"))

	var radar_ly := SURVEY_DEEP_RADAR_LY if is_deep else SURVEY_SWEEP_RADAR_LY
	if arr_ok and bool(active_instruments.get("bp_phased_array_1km2", false)):
		radar_ly *= 1.5
	var reach_full_tip := ""
	if observatory_instrument == "roman_wfi_cgi":
		var cgi_on := cgi_ok and coronagraph_nuller_button.button_pressed
		_survey_reach_label.text = "WFI NIR · CGI %s" % ("3e-10" if cgi_on else "1e-9")
		_survey_reach_bar.value = 92.0 if cgi_on else 65.0
		reach_full_tip = "Roman 2.4 m L2: WFI 0.8-2.0 um (A_H/A_V = 0.178 dust piercing) · CGI IWA %s · Contrast %s" % [
			"2.25 lambda/D" if cgi_on else "3.0 lambda/D",
			"3e-10 (Nuller)" if cgi_on else "1e-9 (baseline)",
		]
	elif observatory_instrument == "gaia_dr4":
		var bh_cnt: int = roman_dr4_manifest.get("dormant_black_holes", []).size()
		_survey_reach_label.text = "DR4 66-mo · %d BHs" % bh_cnt
		_survey_reach_bar.value = 88.0
		reach_full_tip = "Gaia DR4 (66-mo baseline · 2.8B sources): 15 uas bright floor · %d local <3,000 ly dormant BH binaries" % bh_cnt
	else:
		var mir_on := mir_ok and bool(active_instruments.get("bp_mir_nuller_10um", false))
		_survey_reach_label.text = "Radar %.0f ly · IR %s" % [radar_ly, "0.5%" if mir_on else "5.0%"]
		_survey_reach_bar.value = clampf(radar_ly / (SURVEY_DEEP_RADAR_LY * 1.5) * 100.0, 14.0, 100.0)
		reach_full_tip = "SI Reach: %.0f ly radar · %.0f ly targeted beacon · Mid-IR floor %s" % [
			radar_ly,
			SURVEY_SWEEP_BEACON_LY,
			"0.5% (Nuller)" if mir_on else "5.0% (baseline)",
		]
	_survey_reach_label.tooltip_text = reach_full_tip
	_survey_reach_bar.tooltip_text = reach_full_tip

	var vis := visible_sky_detections()
	if vis.is_empty():
		active_detection_index = 0
	else:
		active_detection_index = clampi(active_detection_index, 0, vis.size() - 1)

	_refresh_detection_cards(vis)
	_refresh_discovery_spotlight(vis)
	_refresh_active_detection(is_deep)


func _refresh_detection_cards(vis: Array) -> void:
	# Do not free a hovered or held button just because the sim delivered
	# another frame. Include the visible settings so genuine changes repaint.
	var shown := [observatory_instrument, active_detection_index, active_instruments.duplicate(), vis]
	if _survey_rows_shown == shown: return
	_survey_rows_shown = shown
	_detection_buttons.clear()
	_detection_cards.clear()
	for c in _survey_detections_box.get_children():
		_survey_detections_box.remove_child(c)
		c.queue_free()
	var added_bh_hdr := false
	var added_major_hdr := false
	var added_census_hdr := false
	for i in vis.size():
		var row: Dictionary = vis[i]
		var cls := classify_sky_detection(row)
		var eff_snr := effective_detection_snr(row)
		if cls == "dormant_bh" and not added_bh_hdr:
			added_bh_hdr = true
			if added_major_hdr:
				_survey_detections_box.add_child(HSeparator.new())
			var bhdr := Label.new()
			bhdr.name = "SkyDormantBhHeader"
			bhdr.text = "◉ DORMANT BLACK HOLES (GAIA DR4)"
			bhdr.theme_type_variation = "HUDCardTitle"
			bhdr.add_theme_font_size_override("font_size", 11)
			_survey_detections_box.add_child(bhdr)
		elif cls in ["bio", "techno"] and not added_major_hdr:
			added_major_hdr = true
			if added_bh_hdr:
				_survey_detections_box.add_child(HSeparator.new())
			var mhdr := Label.new()
			mhdr.name = "SkyMajorDiscoveriesHeader"
			mhdr.text = "★ LIFE & SIGNAL LEADS"
			mhdr.theme_type_variation = "HUDCardTitle"
			mhdr.add_theme_font_size_override("font_size", 11)
			_survey_detections_box.add_child(mhdr)
		elif cls == "census" and not added_census_hdr:
			added_census_hdr = true
			if added_major_hdr or added_bh_hdr:
				_survey_detections_box.add_child(HSeparator.new())
			var chdr := Label.new()
			chdr.name = "SkyCensusHeader"
			chdr.text = "◌ TRANSIT & CENSUS" if observatory_instrument != "gaia_dr4" else "◌ ASTROMETRIC WOBBLE HOSTS"
			chdr.theme_type_variation = "HUDCaption"
			chdr.add_theme_font_size_override("font_size", 10)
			_survey_detections_box.add_child(chdr)
		var det_tip := _detection_tooltip_text(row, eff_snr)
		var card := PanelContainer.new()
		card.name = "SkyDetectionCard_" + str(i)
		card.theme_type_variation = "HUDPanel"
		card.tooltip_text = det_tip
		var cbox := VBoxContainer.new()
		cbox.add_theme_constant_override("separation", 3)
		card.add_child(cbox)
		var b := Button.new()
		b.name = "SkyDetection_" + str(i)
		var badge_str := sky_detection_badge(row) if cls == "dormant_bh" else compact_signal_badge(row)
		b.text = "%s · %s" % [badge_str, str(row.get("label", row.get("star_id", "")))]
		b.tooltip_text = det_tip
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = "HUDSelected" if i == active_detection_index else "HUDButton"
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func() -> void: select_sky_detection(i))
		cbox.add_child(b)
		var mrow := HBoxContainer.new()
		mrow.name = "MetaRow"
		mrow.add_theme_constant_override("separation", 6)
		cbox.add_child(mrow)
		var dist_ly := float(row.get("distance_ly", 0.0))
		var light_age := float(row.get("light_age_yr", dist_ly))
		var tag := Label.new()
		tag.name = "DistanceAgeTag"
		tag.text = ("%.0f ly · %.0f yr" if dist_ly >= 100.0 else "%.1f ly · %.1f yr") % [dist_ly, light_age]
		tag.theme_type_variation = "HUDHint"
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag.clip_text = true
		tag.add_theme_font_size_override("font_size", 10)
		tag.tooltip_text = det_tip
		mrow.add_child(tag)
		var snr_bar := ProgressBar.new()
		snr_bar.name = "SnrMeter"
		if cls in ["bio", "techno", "dormant_bh"]:
			snr_bar.theme_type_variation = "HUDProgress"
		snr_bar.show_percentage = false
		snr_bar.min_value = 0.0
		snr_bar.max_value = 25.0
		snr_bar.value = clampf(eff_snr, 0.0, 25.0)
		snr_bar.custom_minimum_size = Vector2(54.0, 8.0)
		snr_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		snr_bar.tooltip_text = "SNR %.1f (%s)" % [eff_snr, snr_confidence_label(eff_snr)]
		mrow.add_child(snr_bar)
		var snr_lbl := Label.new()
		snr_lbl.name = "SnrValueLabel"
		snr_lbl.text = "SNR %.1f" % eff_snr
		snr_lbl.theme_type_variation = "HUDAccent" if eff_snr >= 8.0 else "HUDCaption"
		snr_lbl.add_theme_font_size_override("font_size", 10)
		snr_lbl.tooltip_text = det_tip
		mrow.add_child(snr_lbl)
		_survey_detections_box.add_child(card)
		_detection_buttons.append(b)
		_detection_cards.append(card)


func _refresh_active_detection(is_deep: bool) -> void:
	var det := current_sky_detection()
	examine_chart_button.disabled = det.is_empty()
	if det.is_empty():
		_survey_detail_label.text = "No sky detections in current dwell window."
		_survey_detail_label.tooltip_text = ""
		_survey_detail_snr_bar.value = 0.0
		_survey_notes_chip.tooltip_text = "No active detection."
		_survey_trace_card.tooltip_text = ""
	else:
		var det_snr := float(det.get("snr", 0.0))
		var full_tip := _detection_tooltip_text(det, det_snr)
		_survey_detail_label.text = "%s · %s · %.1f ly · age %.1f yr · SNR %.1f (%s)" % [
			compact_signal_badge(det),
			str(det.get("label", "")),
			float(det.get("distance_ly", 0.0)),
			float(det.get("light_age_yr", 0.0)),
			det_snr,
			snr_confidence_label(det_snr),
		]
		_survey_detail_label.tooltip_text = full_tip
		_survey_detail_snr_bar.value = clampf(det_snr, 0.0, 25.0)
		_survey_detail_snr_bar.tooltip_text = "SNR %.1f (%s)" % [det_snr, snr_confidence_label(det_snr)]
		ConsoleIcons.bind_hover(_survey_notes_chip, str(det.get("label", "Spectroscopic Notes")), "", full_tip)
		_survey_notes_chip.tooltip_text = full_tip
		_survey_trace_card.tooltip_text = full_tip
	if mode == "sky_survey":
		var inst_name := "Euclid VIS Optical 0.1\"/px"
		if observatory_instrument == "roman_wfi_cgi":
			inst_name = "Roman WFI Near-IR + CGI Coronagraph"
		elif observatory_instrument == "gaia_dr4":
			inst_name = "Gaia DR4 66-mo Astrometry"
		source_line.text = "Bow sky survey · %s · %s · %s" % [
			inst_name,
			"30-day Deep" if is_deep else "1-hr Sweep",
			"Fitted curve" if signal_view == "processed" else "Raw counts",
		]
		state_line.text = "Hover any lead or Notes [i] for spectroscopic ambiguity · Examine on 3D Star Chart to plot."
		state_line.tooltip_text = "Switch observatories (Euclid VIS / Roman WFI+CGI / Gaia DR4), hover detection cards for full spectroscopic notes, then Examine on 3D Star Chart to focus or plot."
	_survey_trace_canvas.queue_redraw()


func _draw_sky_trace() -> void:
	var sz := _survey_trace_canvas.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var det := current_sky_detection()
	var cls := classify_sky_detection(det)
	var snr := clampf(float(det.get("snr", 6.0)), 1.0, 40.0)
	if cls == "dormant_bh":
		# Astrometric reflex wobble orbit diagram (left) + 66-month sinusoidal reflex curve (right)
		var cx := minf(sz.x * 0.14, 52.0)
		var cy := sz.y * 0.5
		var rx := minf(cx * 0.65, sz.y * 0.34)
		var ry := rx * 0.68
		_survey_trace_canvas.draw_circle(Vector2(cx - rx * 0.25, cy), 4.0, StapledonTheme.NIGHT)
		_survey_trace_canvas.draw_arc(Vector2(cx - rx * 0.25, cy), 6.0, 0.0, TAU, 24, StapledonTheme.CORAL, 1.8, true)
		var orb := PackedVector2Array()
		for k in 33:
			var a := TAU * float(k) / 32.0
			orb.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
		_survey_trace_canvas.draw_polyline(orb, StapledonTheme.TEAL_LIGHT, 1.6, true)
		_survey_trace_canvas.draw_circle(Vector2(cx + rx, cy), 3.0, StapledonTheme.CREAM)
		var start_x := cx * 2.1 + 8.0
		var span_x := maxf(24.0, sz.x - start_x - 8.0)
		_survey_trace_canvas.draw_line(Vector2(start_x, cy), Vector2(start_x + span_x, cy), Color(StapledonTheme.DIM, 0.45), 1.0)
		var wave := PackedVector2Array()
		var amp_y := sz.y * 0.34 * clampf(snr / 30.0, 0.4, 1.0)
		for i in 48:
			var u := float(i) / 47.0
			var x := start_x + u * span_x
			var phase := u * TAU * 2.2
			var noise := 0.0
			if signal_view == "true":
				noise = (float((i * 29 + active_detection_index * 11) % 17) / 17.0 - 0.5) * sz.y * 0.14
			var y := clampf(cy - sin(phase) * amp_y + noise, 6.0, sz.y - 6.0)
			wave.append(Vector2(x, y))
		_survey_trace_canvas.draw_polyline(wave, StapledonTheme.CORAL if signal_view == "true" else StapledonTheme.TEAL_LIGHT, 2.0, true)
		return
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
			var bar_col := StapledonTheme.MINT if observatory_instrument == "roman_wfi_cgi" else StapledonTheme.OCHRE_LIGHT
			_survey_trace_canvas.draw_line(Vector2(x, base_y), Vector2(x, y), bar_col, maxf(1.5, dx * 0.45))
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
	_spotlight_detection_index = -1
	var best: Dictionary = {}
	var best_rank := -1
	var best_snr := -1.0
	for i in vis.size():
		var det: Dictionary = vis[i]
		var cls := classify_sky_detection(det)
		if cls == "census":
			continue
		var snr := effective_detection_snr(det)
		if snr < 5.0:
			continue
		var rank := 0
		if observatory_instrument == "gaia_dr4":
			rank = 3 if cls == "dormant_bh" else (2 if cls == "bio" else 1)
		else:
			rank = 3 if cls == "bio" else (2 if cls == "techno" else 1)
		if rank > best_rank or (rank == best_rank and snr > best_snr):
			best_rank = rank
			best_snr = snr
			best = det
			_spotlight_detection_index = i
	if best.is_empty():
		discovery_spotlight.visible = false
		return
	_spotlight_star_id = str(best.get("star_id", ""))
	var cls := classify_sky_detection(best)
	var lbl := str(best.get("label", _spotlight_star_id))
	var dist_ly := float(best.get("distance_ly", 0.0))
	var sure := str(best.get("sure", ""))
	var caution := " · caution: photochemical false-positive possible" if (cls == "bio" and (sure == "hint" or str(best.get("ambiguity", "")).to_lower().contains("abiotic"))) else ""
	if cls == "dormant_bh":
		discovery_spotlight_label.text = "◉ DORMANT BLACK HOLE DETECTED — %s (%.0f ly · %.2f M_sun dark mass · wobble %.2f mas · SNR %.1f · zero optical/radio excess)" % [
			lbl,
			dist_ly,
			float(best.get("dark_mass_msun", 0.0)),
			float(best.get("wobble_mas", 0.0)),
			best_snr,
		]
	elif cls == "bio":
		discovery_spotlight_label.text = "★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at %s (%.1f ly · SNR %.1f)%s" % [lbl, dist_ly, best_snr, caution]
	else:
		discovery_spotlight_label.text = "◈ POSSIBLE TECHNOLOGY — %s (%.1f ly · SNR %.1f · %s)" % [lbl, dist_ly, best_snr, str(best.get("channel", ""))]
	discovery_spotlight.visible = mode == "sky_survey"


func focus_spotlight_on_chart() -> Dictionary:
	if _spotlight_detection_index < 0 or not select_sky_detection(_spotlight_detection_index):
		return {}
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

