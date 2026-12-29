class_name BodyCloseUpInspector
extends PanelContainer
## Wave-15 Slice F: Interactive Fine-Detail Close-Up Inspector for Nearby 3D Planets,
## Moons, Exoplanets, Stars, and Spinning Kerr Black Holes.
##
## Mounted on its own CanvasLayer (layer = 16), draggable & minimizable via MovableHudWindow,
## 100% StapledonTheme compliant (zero StyleBoxFlat.new(), zero add_theme_color_override,
## zero add_theme_stylebox_override), and disabled during display-audit recordings.

signal closed
signal mode_changed(mode_id: String)
signal open_contact_requested(spec: Dictionary)
signal open_telescope_requested(spec: Dictionary)

const BodyInfo := preload("res://ui/body_info.gd")
const VIEWPORT_SIZE := Vector2i(400, 330)
const BASE_FOV_DEG := 26.0
const ORBIT_DIST := 10.0
const BODY_RADIUS := 1.48
const RINGED_BODY_RADIUS := 1.02
const MIN_ZOOM := 1.0
const MAX_ZOOM := 8.0
const MAX_PITCH_RAD := 1.3962634 # +-80 deg
const VISTA_CACHE_DIR := "user://orbital_illustrations"
const HIRES_W := 512
const HIRES_H := 256
## The close-up's plate context: stage `arrival`, decimal variant "0" (the sim's `plateStageIndex`).
const STAGE := "arrival"
const VARIANT := "0"

const SPECTRAL_MODES := [
	{"id": "optical", "index": 0, "label": "Optical (True Colour)"},
	{"id": "thermal_ir", "index": 1, "label": "Thermal / Night-Side IR"},
	{"id": "atmosphere", "index": 2, "label": "Atmosphere & Biosignatures"},
	{"id": "magnetosphere", "index": 3, "label": "Rings & Magnetosphere"},
]

var window_ctrl: MovableHudWindow = null
var demo_host: Node = null
var current_spec: Dictionary = {}
var current_kind := "exoplanet" # "exoplanet" | "planet" | "moon" | "star" | "black_hole"
var current_slug := ""

var orbit_yaw := 0.0
var orbit_pitch := 0.14
var default_yaw := 0.0
var default_pitch := 0.14
var zoom := 1.0
var inspect_mode := "optical"

var _dragging_orbit := false
var _drag_last_pos := Vector2.ZERO
var _spin_angle := 0.0
var _spin_rate := 0.025
var _bridge_basis := Basis.IDENTITY
var _live_body: ExoplanetArrivalView
var day_side_button := Button.new()
var _sun_dir_world := Vector3(0.72, 0.24, 0.65).normalized()
var _base_body_radius := BODY_RADIUS
var _ai_requested_slugs := {}
var _vista_cache_path := ""
var _ai_poll_accum := 0.0
## W16-1 M4: the shared plate lifecycle (key, pending request, `AiBridge.TIMEOUT_MS["plate"]` backstop).
var paint_request := PlatePaintRequest.new()
## "procedural" while the drawn vista shows; "ai" once a painted plate (JPG or PNG blob) replaced it.
var vista_source := "procedural"

# UI chrome & controls (accessible for wiring & tests).
var header_row := HBoxContainer.new()
var title_label := Label.new()
var subtitle_chip := Label.new()
var close_button := Button.new()

var viewport_frame := PanelContainer.new()
var viewport_rect := TextureRect.new()
var closeup_viewport := SubViewport.new()
var closeup_camera := Camera3D.new()
var _exo_disc := MeshInstance3D.new()
var _exo_mat := ShaderMaterial.new()
var _star_disc := MeshInstance3D.new()
var _star_mat := ShaderMaterial.new()
var _bh_disc := MeshInstance3D.new()
var _bh_mat := ShaderMaterial.new()

var zoom_out_button := Button.new()
var zoom_label := Label.new()
var zoom_in_button := Button.new()
var reset_view_button := Button.new()
var orbit_readout_label := Label.new()

var mode_buttons := {} # mode_id -> Button
var instrument_note_label := Label.new()

var vista_texture_rect := TextureRect.new()
var _map_material := ShaderMaterial.new()
var vista_caption_label := Label.new()
var retry_button := Button.new()
var telemetry_values := {} # key -> Label
var contact_button := Button.new()
var telescope_button := Button.new()

static var _star_shader: Shader = null
static var _bh_shader: Shader = null
static var _vista_mem_cache := {}


func _init() -> void:
	name = "BodyCloseUpInspector"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDSheet"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	_build_viewport_scene()
	visibility_changed.connect(_on_visibility_changed)


func _build_ui() -> void:
	var root_box := VBoxContainer.new()
	root_box.name = "InspectorRoot"
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)

	# Draggable window header.
	header_row.name = "HeaderRow"
	header_row.add_theme_constant_override("separation", 8)
	header_row.mouse_filter = Control.MOUSE_FILTER_STOP
	root_box.add_child(header_row)

	var grip := Label.new()
	grip.text = "⋮⋮"
	grip.theme_type_variation = "HUDHint"
	grip.add_theme_font_size_override("font_size", 12)
	grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(grip)

	title_label.name = "BodyTitle"
	title_label.text = "Orbital Close-Up"
	title_label.theme_type_variation = "HUDCardTitle"
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(title_label)

	subtitle_chip.name = "BodySubtitle"
	subtitle_chip.text = ""
	subtitle_chip.theme_type_variation = "HUDAccent"
	subtitle_chip.add_theme_font_size_override("font_size", 12)
	subtitle_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle_chip.clip_text = true
	subtitle_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(subtitle_chip)

	close_button.name = "CloseButton"
	close_button.text = "Close [Esc]"
	close_button.theme_type_variation = "HUDButton"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 12)
	close_button.pressed.connect(close)
	header_row.add_child(close_button)

	# Split body: Left 3D interactive globe + instrument deck | Right vista + physical telemetry.
	var split := HBoxContainer.new()
	split.name = "InspectorSplit"
	split.add_theme_constant_override("separation", 12)
	root_box.add_child(split)

	var left_col := VBoxContainer.new()
	left_col.name = "ViewportColumn"
	left_col.add_theme_constant_override("separation", 6)
	split.add_child(left_col)

	viewport_frame.name = "CloseUpViewportFrame"
	viewport_frame.theme_type_variation = "HUDCard"
	left_col.add_child(viewport_frame)

	viewport_rect.name = "CloseUpViewportRect"
	viewport_rect.custom_minimum_size = Vector2(VIEWPORT_SIZE)
	viewport_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewport_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	viewport_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_rect.mouse_default_cursor_shape = Control.CURSOR_DRAG
	viewport_rect.gui_input.connect(_on_viewport_gui_input)
	viewport_frame.add_child(viewport_rect)

	# Zoom & orbit control bar.
	var zoom_row := HBoxContainer.new()
	zoom_row.name = "ZoomBar"
	zoom_row.add_theme_constant_override("separation", 6)
	left_col.add_child(zoom_row)

	zoom_out_button.name = "ZoomOutButton"
	zoom_out_button.text = "−"
	zoom_out_button.theme_type_variation = "HUDButton"
	zoom_out_button.focus_mode = Control.FOCUS_NONE
	zoom_out_button.custom_minimum_size = Vector2(30, 26)
	zoom_out_button.pressed.connect(zoom_out)
	zoom_row.add_child(zoom_out_button)

	zoom_label.name = "ZoomLabel"
	zoom_label.text = "1.0×"
	zoom_label.theme_type_variation = "HUDClock"
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_label.custom_minimum_size = Vector2(48, 0)
	zoom_label.add_theme_font_size_override("font_size", 12)
	zoom_row.add_child(zoom_label)

	zoom_in_button.name = "ZoomInButton"
	zoom_in_button.text = "+"
	zoom_in_button.theme_type_variation = "HUDButton"
	zoom_in_button.focus_mode = Control.FOCUS_NONE
	zoom_in_button.custom_minimum_size = Vector2(30, 26)
	zoom_in_button.pressed.connect(zoom_in)
	zoom_row.add_child(zoom_in_button)

	reset_view_button.name = "ResetViewButton"
	reset_view_button.text = "Reset View"
	reset_view_button.theme_type_variation = "HUDButton"
	reset_view_button.focus_mode = Control.FOCUS_NONE
	reset_view_button.add_theme_font_size_override("font_size", 12)
	reset_view_button.pressed.connect(reset_view)
	zoom_row.add_child(reset_view_button)
	day_side_button.name = "DaySideButton"
	day_side_button.text = "Day side"
	day_side_button.tooltip_text = "Orbit the model to face the lit side. Reset returns to the ship’s view."
	day_side_button.theme_type_variation = "HUDButton"
	day_side_button.add_theme_font_size_override("font_size", 12)
	day_side_button.pressed.connect(show_day_side)
	zoom_row.add_child(day_side_button)

	orbit_readout_label.name = "OrbitReadout"
	orbit_readout_label.text = "Drag to orbit · Wheel to zoom"
	orbit_readout_label.theme_type_variation = "HUDHint"
	orbit_readout_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orbit_readout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	orbit_readout_label.add_theme_font_size_override("font_size", 11)
	zoom_row.add_child(orbit_readout_label)

	# 4 Spectral / Instrument Examination Filter buttons.
	var mode_caption := Label.new()
	mode_caption.text = "Spectral & Instrument Band"
	mode_caption.theme_type_variation = "HUDCaption"
	mode_caption.add_theme_font_size_override("font_size", 11)
	left_col.add_child(mode_caption)

	var mode_grid := GridContainer.new()
	mode_grid.name = "ModeButtons"
	mode_grid.columns = 2
	mode_grid.add_theme_constant_override("h_separation", 6)
	mode_grid.add_theme_constant_override("v_separation", 6)
	left_col.add_child(mode_grid)

	for m: Dictionary in SPECTRAL_MODES:
		var mid := str(m["id"])
		var btn := Button.new()
		btn.name = "Mode_" + mid
		btn.text = str(m["label"])
		btn.theme_type_variation = "HUDSelected" if mid == inspect_mode else "HUDButton"
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(set_inspect_mode.bind(mid))
		mode_grid.add_child(btn)
		mode_buttons[mid] = btn

	instrument_note_label.name = "InstrumentNote"
	instrument_note_label.text = ""
	instrument_note_label.theme_type_variation = "HUDHint"
	instrument_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instrument_note_label.custom_minimum_size = Vector2(float(VIEWPORT_SIZE.x), 0.0)
	instrument_note_label.add_theme_font_size_override("font_size", 11)
	left_col.add_child(instrument_note_label)

	# Right column: Orbital / Surface Vista Badge + 6 Telemetry Cards + Action Buttons.
	var right_col := VBoxContainer.new()
	right_col.name = "TelemetryColumn"
	right_col.custom_minimum_size = Vector2(336.0, 0.0)
	right_col.add_theme_constant_override("separation", 6)
	split.add_child(right_col)

	var vista_card := PanelContainer.new()
	vista_card.name = "OrbitalVistaCard"
	vista_card.theme_type_variation = "HUDCard"
	right_col.add_child(vista_card)

	var vista_vb := VBoxContainer.new()
	vista_vb.add_theme_constant_override("separation", 4)
	vista_card.add_child(vista_vb)

	vista_texture_rect.name = "OrbitalVistaTexture"
	vista_texture_rect.custom_minimum_size = Vector2(312.0, 96.0)
	vista_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vista_vb.add_child(vista_texture_rect)

	vista_caption_label.name = "OrbitalVistaCaption"
	vista_caption_label.text = "Orbital vista plate"
	vista_caption_label.theme_type_variation = "HUDHint"
	vista_caption_label.add_theme_font_size_override("font_size", 11)
	vista_caption_label.clip_text = true
	vista_vb.add_child(vista_caption_label)

	retry_button.name = "RetryAiPaintButton"
	retry_button.text = "Retry AI paint"
	retry_button.theme_type_variation = "HUDButton"
	retry_button.focus_mode = Control.FOCUS_NONE
	retry_button.add_theme_font_size_override("font_size", 11)
	retry_button.visible = false
	retry_button.pressed.connect(func() -> void: retry_ai_paint())
	vista_vb.add_child(retry_button)

	var cards_grid := GridContainer.new()
	cards_grid.name = "TelemetryCards"
	cards_grid.columns = 2
	cards_grid.add_theme_constant_override("h_separation", 6)
	cards_grid.add_theme_constant_override("v_separation", 6)
	right_col.add_child(cards_grid)

	var card_defs := [
		["classification", "Classification"],
		["radius_gravity", "Radius & Gravity"],
		["temperature", "Equilibrium / Temp"],
		["atmosphere", "Atmosphere & Ocean"],
		["flux", "Host Star Flux"],
		["anomalies", "Signals & Anomalies"],
	]
	for cd: Array in card_defs:
		var card := PanelContainer.new()
		card.name = "Card_" + str(cd[0])
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)
		var cap := Label.new()
		cap.text = str(cd[1])
		cap.theme_type_variation = "HUDCaption"
		cap.add_theme_font_size_override("font_size", 10)
		vb.add_child(cap)
		var val := Label.new()
		val.name = "Value_" + str(cd[0])
		val.text = "—"
		val.theme_type_variation = "HUDValue"
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.custom_minimum_size = Vector2(146.0, 0.0)
		val.add_theme_font_size_override("font_size", 11)
		vb.add_child(val)
		cards_grid.add_child(card)
		telemetry_values[str(cd[0])] = val

	var action_row := HBoxContainer.new()
	action_row.name = "ActionRow"
	action_row.add_theme_constant_override("separation", 6)
	right_col.add_child(action_row)

	contact_button.name = "OpenContactButton"
	contact_button.text = "Orbital survey"
	contact_button.theme_type_variation = "HUDSelected"
	contact_button.focus_mode = Control.FOCUS_NONE
	contact_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contact_button.add_theme_font_size_override("font_size", 12)
	contact_button.pressed.connect(func() -> void: open_contact_requested.emit(current_spec.duplicate(true)))
	action_row.add_child(contact_button)

	telescope_button.name = "OpenTelescopeButton"
	telescope_button.text = "Live Telescope [T]"
	telescope_button.theme_type_variation = "HUDButton"
	telescope_button.focus_mode = Control.FOCUS_NONE
	telescope_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	telescope_button.add_theme_font_size_override("font_size", 12)
	telescope_button.pressed.connect(func() -> void: open_telescope_requested.emit(current_spec.duplicate(true)))
	action_row.add_child(telescope_button)

	window_ctrl = MovableHudWindow.attach(self, "Orbital Close-Up", header_row, {
		"add_minimize_button": true,
		"minimize_insert_index": header_row.get_child_count() - 1,
	})


func _build_viewport_scene() -> void:
	closeup_viewport.name = "CloseUpSubViewport"
	closeup_viewport.size = VIEWPORT_SIZE
	closeup_viewport.own_world_3d = true
	closeup_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(closeup_viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.016, 0.032, 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	closeup_viewport.add_child(we)

	closeup_camera.name = "CloseUpCamera"
	closeup_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	closeup_camera.fov = BASE_FOV_DEG
	closeup_camera.near = 0.05
	closeup_camera.far = 4000.0
	closeup_viewport.add_child(closeup_camera)
	closeup_camera.current = true

	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)

	_exo_disc.name = "CloseUpExoplanetDisc"
	_exo_disc.mesh = quad
	_exo_disc.extra_cull_margin = 16384.0
	_exo_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_exo_mat.shader = ExoplanetArrivalView.get_shader()
	_exo_disc.material_override = _exo_mat
	_exo_disc.visible = false
	closeup_viewport.add_child(_exo_disc)

	_star_disc.name = "CloseUpStarDisc"
	_star_disc.mesh = quad
	_star_disc.extra_cull_margin = 16384.0
	_star_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star_mat.shader = _get_star_shader()
	_star_disc.material_override = _star_mat
	_star_disc.visible = false
	closeup_viewport.add_child(_star_disc)

	_bh_disc.name = "CloseUpBlackHoleDisc"
	_bh_disc.mesh = quad
	_bh_disc.extra_cull_margin = 16384.0
	_bh_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bh_mat.shader = _get_bh_shader()
	_bh_disc.material_override = _bh_mat
	_bh_disc.visible = false
	closeup_viewport.add_child(_bh_disc)

	viewport_rect.texture = closeup_viewport.get_texture()


func _on_visibility_changed() -> void:
	var on := visible and is_inside_tree()
	closeup_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _ready() -> void:
	get_viewport().size_changed.connect(_place_default)
	minimum_size_changed.connect(_place_default)


## Open the interactive fine-detail close-up view for any nearby 3D body spec.
func open_body(spec: Dictionary, host: Node = null) -> bool:
	if spec.is_empty():
		return false
	demo_host = host
	current_spec = spec.duplicate(true)
	var bname := str(spec.get("name", spec.get("planet_name", spec.get("id", "Body"))))
	current_kind = str(spec.get("kind", "exoplanet")).to_lower()
	if current_kind.is_empty():
		current_kind = "exoplanet"
	current_slug = _slugify(str(spec.get("id", bname)))

	title_label.text = bname
	if window_ctrl != null:
		window_ctrl.set_title("Close-Up · " + bname)
		if window_ctrl.is_minimized:
			window_ctrl.restore()

	_spin_angle = 0.0
	zoom = 1.0
	inspect_mode = "optical"
	_exo_mat.set_shader_parameter("inspect_mode",0)
	vista_texture_rect.material = null
	_configure_3d_body(spec)
	day_side_button.visible = _live_body != null
	if _live_body != null:
		current_spec = _live_body.target_descriptor()
		current_slug = _slugify(_live_body.target_id + "_" + _live_body.planet_id + "_" + str(_live_body.world_seed))
		title_label.text = _live_body.planet_name
	_populate_telemetry(current_spec)
	_refresh_mode_buttons()
	_update_orbit_camera()
	if _live_body == null:
		_load_or_paint_vista(spec)
	else:
		_show_model_map()

	visible = true
	closeup_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_place_default()
	if window_ctrl != null:
		window_ctrl.raise_window()
	return true


func close() -> void:
	_dragging_orbit = false
	if window_ctrl != null:
		window_ctrl.sync_host_closed()
	visible = false
	closeup_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit()


func is_open() -> bool:
	return visible


func has_active_body_disc() -> bool:
	return _exo_disc.visible or _star_disc.visible or _bh_disc.visible


func active_subviewport() -> SubViewport:
	return closeup_viewport


func advance(delta: float) -> void:
	if not visible:
		return
	var dt := maxf(delta, 0.0)
	if is_instance_valid(_live_body) and _live_body.planet_id == str(current_spec.get("id","")):
		_spin_angle = _live_body.rotation_angle
		_exo_mat.set_shader_parameter("rot_angle", _spin_angle)
	elif _spin_rate > 0.0:
		_spin_angle = fposmod(_spin_angle + dt * _spin_rate, TAU)
		if _exo_disc.visible:
			_exo_mat.set_shader_parameter("rot_angle", _spin_angle)
		elif _star_disc.visible:
			_star_mat.set_shader_parameter("time_s", _spin_angle * 4.0)
		elif _bh_disc.visible:
			_bh_mat.set_shader_parameter("time_s", _spin_angle * 6.0)
	_ai_poll_accum += dt
	if _ai_poll_accum >= 0.75:
		_ai_poll_accum = 0.0
		_check_ai_vista_arrival()


func orbit_by(delta_yaw: float, delta_pitch: float) -> void:
	orbit_yaw = wrapf(orbit_yaw + delta_yaw, -PI, PI)
	orbit_pitch = clampf(orbit_pitch + delta_pitch, -MAX_PITCH_RAD, MAX_PITCH_RAD)
	_update_orbit_camera()


func set_zoom(value: float) -> float:
	zoom = clampf(value, MIN_ZOOM, MAX_ZOOM)
	_update_orbit_camera()
	return zoom


func zoom_in() -> float:
	var step := 0.5 if zoom < 2.0 else (1.0 if zoom < 4.0 else 1.5)
	return set_zoom(zoom + step)


func zoom_out() -> float:
	var step := 0.5 if zoom <= 2.5 else (1.0 if zoom <= 4.5 else 1.5)
	return set_zoom(zoom - step)


func show_day_side() -> void:
	if not is_instance_valid(_live_body):
		return
	var sun := _bridge_basis.inverse() * _sun_dir_world
	orbit_yaw = atan2(sun.x, sun.z)
	orbit_pitch = clampf(asin(clampf(sun.y, -1.0, 1.0)), -MAX_PITCH_RAD, MAX_PITCH_RAD)
	_update_orbit_camera()


func reset_view() -> void:
	orbit_yaw = default_yaw
	orbit_pitch = default_pitch
	zoom = 1.0
	_update_orbit_camera()


func set_inspect_mode(mode_id: String) -> bool:
	var mode_idx := -1
	for m: Dictionary in SPECTRAL_MODES:
		if str(m["id"]) == mode_id:
			mode_idx = int(m["index"])
			break
	if mode_idx < 0:
		return false
	inspect_mode = mode_id
	_exo_mat.set_shader_parameter("inspect_mode", mode_idx)
	_star_mat.set_shader_parameter("inspect_mode", mode_idx)
	_bh_mat.set_shader_parameter("inspect_mode", mode_idx)
	_refresh_mode_buttons()
	_update_instrument_note()
	mode_changed.emit(mode_id)
	return true


func current_mode_index() -> int:
	for m: Dictionary in SPECTRAL_MODES:
		if str(m["id"]) == inspect_mode:
			return int(m["index"])
	return 0


func _refresh_mode_buttons() -> void:
	for mid: String in mode_buttons:
		var btn: Button = mode_buttons[mid]
		btn.theme_type_variation = "HUDSelected" if mid == inspect_mode else "HUDButton"


func _update_orbit_camera() -> void:
	var cos_p := cos(orbit_pitch)
	var cam_pos := Vector3(
		ORBIT_DIST * cos_p * sin(orbit_yaw),
		ORBIT_DIST * sin(orbit_pitch),
		ORBIT_DIST * cos_p * cos(orbit_yaw)
	)
	closeup_camera.fov = clampf(BASE_FOV_DEG / maxf(zoom, 1.0), 3.0, BASE_FOV_DEG)
	var up_vec := Vector3.UP if absf(cam_pos.normalized().y) < 0.98 else Vector3.RIGHT
	closeup_camera.look_at_from_position(_bridge_basis * cam_pos, Vector3.ZERO, _bridge_basis * up_vec)
	zoom_label.text = "%.1f×" % zoom
	var from_ship := is_equal_approx(orbit_yaw, default_yaw) and is_equal_approx(orbit_pitch, default_pitch)
	orbit_readout_label.text = "Ship view" if _live_body != null and from_ship else "Model · %+d° / %+d°" % [roundi(rad_to_deg(orbit_yaw)), roundi(rad_to_deg(orbit_pitch))]
	if _bh_disc.visible:
		_bh_mat.set_shader_parameter("inclination", orbit_pitch)
		_bh_mat.set_shader_parameter("azimuth", orbit_yaw)


func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_orbit = mb.pressed
			_drag_last_pos = mb.position
			viewport_rect.accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_in()
			viewport_rect.accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_out()
			viewport_rect.accept_event()
	elif event is InputEventMouseMotion and _dragging_orbit:
		var mm := event as InputEventMouseMotion
		var rel := mm.relative
		if rel.length_squared() <= 1.0e-8:
			rel = mm.position - _drag_last_pos
		_drag_last_pos = mm.position
		orbit_by(-rel.x * 0.011, rel.y * 0.009)
		viewport_rect.accept_event()
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		set_zoom(zoom * clampf(mg.factor, 0.85, 1.25))
		viewport_rect.accept_event()


func _place_default() -> void:
	if not visible or not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	# Godot scales even a wide Retina window to 540 logical units. Reserve
	# room for the four instrument controls and the caption below the globe.
	var height := clampi(int(vp.y)-320,176,VIEWPORT_SIZE.y)
	viewport_rect.custom_minimum_size = Vector2(VIEWPORT_SIZE.x,height)
	closeup_viewport.size = Vector2i(VIEWPORT_SIZE.x,height) * 2
	reset_size()
	var sz := get_combined_minimum_size()
	if window_ctrl != null and window_ctrl.has_custom_position:
		position = MovableHudWindow.clamp_to_viewport(window_ctrl.saved_position, sz, vp)
	else:
		var px := clampf((vp.x - sz.x) * 0.5, 16.0, maxf(16.0, vp.x - sz.x - 16.0))
		var py := maxf(6.0,(vp.y-sz.y)*0.5)
		position = Vector2(px, py)


func _configure_3d_body(spec: Dictionary) -> void:
	_bridge_basis = Basis.IDENTITY
	_live_body = null
	_exo_disc.visible = false
	_star_disc.visible = false
	_bh_disc.visible = false

	if current_kind == "star":
		_configure_star_3d(spec)
	elif current_kind == "black_hole":
		_configure_black_hole_3d(spec)
	else:
		_configure_planet_3d(spec)


func _configure_planet_3d(spec: Dictionary) -> void:
	var regime := str(spec.get("regime", ""))
	var bid := str(spec.get("body_id", spec.get("id", "world"))).to_lower()
	bid = bid.trim_prefix("body:").trim_prefix("exoplanet:")
	var seed_val := int(spec.get("seed", ExoplanetArrivalView.stable_seed(bid, 424242)))
	var teff_k := float(spec.get("host_teff_k", 5772.0))
	var has_ring := bool(spec.get("has_ring", false))
	var ring_broken := bool(spec.get("ring_broken", false))
	var ring_metallic := bool(spec.get("ring_metallic", false))
	var ring_inner := 1.40
	var ring_outer := 2.15
	var ring_col := Color(0.78, 0.72, 0.62)
	var atm_col := Color(0.28, 0.58, 0.98)
	var atm_str := 0.85
	var ocean_sp := 0.65
	var night_gain := 0.0

	if current_kind == "exoplanet" and demo_host != null and demo_host.get("exoplanet_arrival_view") is ExoplanetArrivalView:
		var cand: ExoplanetArrivalView = demo_host.get("exoplanet_arrival_view")
		var same_host := str(spec.get("target_id", cand.target_id)) == cand.target_id
		if cand.is_active() and same_host and bid == cand.planet_id.to_lower():
			_live_body = cand
			_base_body_radius = RINGED_BODY_RADIUS if cand.has_ring else BODY_RADIUS
			_sun_dir_world = cand.sun_dir_world
			var up := Vector3.UP
			var sky: Variant = demo_host.get("sky")
			if sky != null and sky.get("camera") is Camera3D:
				up = sky.camera.global_basis.y
			if absf(up.dot(cand.direction_world)) > 0.999:
				up = Vector3.RIGHT if absf(cand.direction_world.x) < 0.99 else Vector3.BACK
			_bridge_basis = Basis.looking_at(cand.direction_world, up)
			default_pitch = 0.0
			default_yaw = 0.0
			orbit_pitch = default_pitch
			orbit_yaw = default_yaw
			_spin_angle = cand.rotation_angle
			_spin_rate = cand.rotation_rate
			cand.apply_to_material(_exo_mat, Vector3.ZERO, _base_body_radius)
			_exo_disc.visible = true
			return

	var pack: Dictionary = {}
	if _live_body == null:
		if regime.is_empty():
			regime = _sol_regime_for(bid)
		match bid:
			"earth":
				atm_col = Color(0.26, 0.56, 0.98); atm_str = 0.92; ocean_sp = 0.78
			"saturn":
				seed_val = 107; atm_col = Color(0.84, 0.76, 0.58); atm_str = 0.55; ocean_sp = 0.05
				has_ring = true; ring_inner = 1.24; ring_outer = 2.27; ring_col = Color(0.85, 0.78, 0.64)
			"jupiter":
				seed_val = 104; atm_col = Color(0.76, 0.66, 0.52); atm_str = 0.56; ocean_sp = 0.05
			"uranus", "neptune":
				seed_val = 105 if bid == "neptune" else 102
				atm_col = Color(0.32, 0.64, 0.96); atm_str = 0.74; ocean_sp = 0.12
			"mars":
				atm_col = Color(0.78, 0.48, 0.34); atm_str = 0.28; ocean_sp = 0.02
			"venus", "titan":
				atm_col = Color(0.88, 0.72, 0.44); atm_str = 0.82; ocean_sp = 0.05
			"moon", "mercury", "callisto", "ganymede", "europa", "io":
				atm_col = Color(0.46, 0.44, 0.42); atm_str = 0.06; ocean_sp = 0.02
			_:
				if regime == "eyeball_mdwarf":
					atm_col = Color(0.84, 0.46, 0.34); atm_str = 0.78; ocean_sp = 0.68
				elif regime == "technosignature":
					atm_col = Color(0.32, 0.74, 0.90); atm_str = 0.85; ocean_sp = 0.55
					has_ring = true; ring_metallic = true; ring_inner = 1.36; ring_outer = 1.88
					night_gain = 1.35
				elif regime == "remnant":
					atm_col = Color(0.68, 0.54, 0.40); atm_str = 0.34; ocean_sp = 0.05
					has_ring = true; ring_broken = true; ring_inner = 1.40; ring_outer = 2.18
				elif regime == "gas_giant":
					atm_col = Color(0.56, 0.68, 0.86); atm_str = 0.65; ocean_sp = 0.08
					has_ring = (seed_val % 3) != 0
				elif regime == "rocky_barren":
					atm_col = Color(0.52, 0.45, 0.38); atm_str = 0.16; ocean_sp = 0.02
		_spin_rate = 0.0 if regime == "eyeball_mdwarf" else 0.028
		pack = ExoplanetArrivalView.generate_regime_textures(regime, seed_val, HIRES_W, HIRES_H)

	# Prefer real loaded SystemView planetary textures when present for Sol bodies.
	var alb_tex: Texture2D = pack["albedo_tex"]
	var cld_tex: Texture2D = pack["cloud_tex"]
	var ngt_tex: Texture2D = pack["night_tex"]
	if demo_host != null and demo_host.get("sky") != null:
		var sv: SystemView = demo_host.sky.system_view
		if sv != null and sv.use_textures and sv.albedo_table.has(bid):
			var sv_tex := sv._textures(bid)
			if not sv_tex.is_empty():
				alb_tex = sv_tex[0]
				if sv_tex.size() > 1:
					cld_tex = sv_tex[1]

	_base_body_radius = RINGED_BODY_RADIUS if has_ring else BODY_RADIUS
	# Place the sun direction at ~58 deg off the initial viewing axis so the first glance
	# shows both sunlit continents/ocean glint AND the dramatic terminator — dragging right
	# swings full onto the sunlit dayside, dragging left sweeps onto the night hemisphere!
	_sun_dir_world = Vector3(0.80, 0.22, 0.56).normalized()
	default_yaw = 0.0
	default_pitch = 0.16 if has_ring else 0.10
	orbit_yaw = default_yaw
	orbit_pitch = default_pitch

	var basis := Basis.IDENTITY
	if regime == "eyeball_mdwarf":
		var bx := _sun_dir_world
		var by := Vector3.UP.cross(bx).normalized()
		var bz := bx.cross(by).normalized()
		basis = Basis(bx, by, bz)
	else:
		var bz := Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(18.0)).normalized()
		var bx := (_sun_dir_world - bz * _sun_dir_world.dot(bz)).normalized()
		var by := bz.cross(bx).normalized()
		basis = Basis(bx, by, bz)

	_exo_mat.set_shader_parameter("centre_w", Vector3.ZERO)
	_exo_mat.set_shader_parameter("radius", _base_body_radius)
	_exo_mat.set_shader_parameter("sun_dir_w", _sun_dir_world)
	_exo_mat.set_shader_parameter("star_tint", Blackbody.rgb_unit_luminance(clampf(teff_k, 2300.0, 28000.0)))
	_exo_mat.set_shader_parameter("body_basis", basis)
	_exo_mat.set_shader_parameter("rot_angle", _spin_angle)
	_exo_mat.set_shader_parameter("exposure_gain", 1.22)
	_exo_mat.set_shader_parameter("albedo_tex", alb_tex)
	_exo_mat.set_shader_parameter("cloud_tex", cld_tex)
	_exo_mat.set_shader_parameter("night_tex", ngt_tex)
	_exo_mat.set_shader_parameter("atm_color", Vector3(atm_col.r, atm_col.g, atm_col.b))
	_exo_mat.set_shader_parameter("atm_strength", atm_str)
	_exo_mat.set_shader_parameter("ocean_spec", ocean_sp)
	_exo_mat.set_shader_parameter("night_gain", night_gain)
	_exo_mat.set_shader_parameter("has_ring", has_ring)
	_exo_mat.set_shader_parameter("ring_broken", ring_broken)
	_exo_mat.set_shader_parameter("ring_metallic", ring_metallic)
	_exo_mat.set_shader_parameter("ring_inner", ring_inner)
	_exo_mat.set_shader_parameter("ring_outer", ring_outer)
	_exo_mat.set_shader_parameter("ring_color", Vector3(ring_col.r, ring_col.g, ring_col.b))
	_exo_mat.set_shader_parameter("inspect_mode", 0)
	_exo_disc.visible = true
	current_spec["regime"] = regime
	current_spec["has_ring"] = has_ring
	current_spec["ring_broken"] = ring_broken
	current_spec["ring_metallic"] = ring_metallic


func _configure_star_3d(spec: Dictionary) -> void:
	var teff := clampf(float(spec.get("teff_k", spec.get("host_teff_k", 5772.0))), 2300.0, 32000.0)
	var seed_val := float(ExoplanetArrivalView.stable_seed(current_slug, 919) % 997) * 0.13
	_base_body_radius = 1.38
	_spin_rate = 0.035
	default_yaw = 0.0
	default_pitch = 0.08
	orbit_yaw = default_yaw
	orbit_pitch = default_pitch

	var tint := Blackbody.rgb_unit_luminance(teff)
	_star_mat.set_shader_parameter("centre_w", Vector3.ZERO)
	_star_mat.set_shader_parameter("radius", _base_body_radius)
	_star_mat.set_shader_parameter("star_tint", tint)
	_star_mat.set_shader_parameter("teff_k", teff)
	_star_mat.set_shader_parameter("seed_f", seed_val)
	_star_mat.set_shader_parameter("time_s", 0.0)
	_star_mat.set_shader_parameter("inspect_mode", 0)
	_star_disc.visible = true


func _configure_black_hole_3d(spec: Dictionary) -> void:
	var spin_v := clampf(float(spec.get("spin", 0.9)), 0.0, 0.998)
	var r_rs_v := maxf(float(spec.get("r_rs", 16.0)), 2.2)
	_base_body_radius = 1.55
	_spin_rate = 0.05
	default_yaw = 0.0
	default_pitch = 0.14
	orbit_yaw = default_yaw
	orbit_pitch = default_pitch

	_bh_mat.set_shader_parameter("centre_w", Vector3.ZERO)
	_bh_mat.set_shader_parameter("radius", _base_body_radius)
	_bh_mat.set_shader_parameter("spin", spin_v)
	_bh_mat.set_shader_parameter("r_rs", r_rs_v)
	_bh_mat.set_shader_parameter("inclination", orbit_pitch)
	_bh_mat.set_shader_parameter("azimuth", orbit_yaw)
	_bh_mat.set_shader_parameter("time_s", 0.0)
	_bh_mat.set_shader_parameter("inspect_mode", 0)
	_bh_disc.visible = true


func _populate_telemetry(spec: Dictionary) -> void:
	var bid := str(spec.get("body_id", spec.get("id", ""))).to_lower().trim_prefix("body:").trim_prefix("exoplanet:")
	var world: Dictionary = _host_world()

	if current_kind == "black_hole":
		var mass_v := float(spec.get("mass_msun", 10.0))
		var spin_v := float(spec.get("spin", 0.9))
		var r_rs_v := float(spec.get("r_rs", 16.0))
		var rs_km := Kerr.rs_metres(mass_v) / 1000.0
		subtitle_chip.text = "Spinning Kerr Metric · s = %.2f" % spin_v
		_set_card("classification", "Kerr Black Hole (a/M = %.2f)" % spin_v)
		_set_card("radius_gravity", "r_s %.1f km · %.2f M☉" % [rs_km, mass_v])
		_set_card("temperature", "ISCO plasma · Hawking %.2f nK" % (61.7 / maxf(mass_v, 0.1)))
		_set_card("atmosphere", "Event horizon · ergosphere at r = %.1f r_s" % r_rs_v)
		_set_card("flux", "Doppler-beamed photon ring & lensed Milky Way")
		_set_card("anomalies", "Prograde-pinched D-shadow · frame-dragging asymmetry")
		contact_button.visible = false
		telescope_button.visible = false
	elif current_kind == "star":
		var teff := float(spec.get("teff_k", 5772.0))
		var rad_km := float(spec.get("radius_km", 695700.0))
		var rad_sun := rad_km / 695700.0
		var spectral := _spectral_class(teff)
		var dist_km := float(spec.get("distance_km", 0.0))
		var dist_s := BodyInfo.distance_text(dist_km) if dist_km > 0.0 else "Nearby host"
		var lum_sun := pow(maxf(rad_sun, 0.05), 2.0) * pow(teff / 5772.0, 4.0)
		subtitle_chip.text = "%s Star · %s" % [spectral, dist_s]
		_set_card("classification", "%s Main-Sequence Star" % spectral)
		_set_card("radius_gravity", "%.2f R☉ (%s km)" % [rad_sun, BodyInfo._grouped(rad_km)])
		_set_card("temperature", "%.0f K photosphere" % teff)
		_set_card("atmosphere", "H / He convective photosphere · active chromosphere")
		_set_card("flux", "L = %.4f L☉ · distance %s" % [lum_sun, dist_s])
		_set_card("anomalies", "Magnetic starspot clusters · convective granulation cells")
		contact_button.visible = false
		telescope_button.visible = true
	else:
		var regime := str(spec.get("regime", _sol_regime_for(bid)))
		var reg_lbl := str(spec.get("regime_label", ExoplanetArrivalView.REGIME_LABELS.get(regime, "Planetary Body")))
		if _live_body != null:
			_populate_survey(spec, reg_lbl)
			_update_instrument_note()
			return
		var rad_e := float(spec.get("radius_earth", 0.0))
		if rad_e <= 0.0:
			var rad_km := float(spec.get("radius_km", 6371.0))
			rad_e = rad_km / 6371.0
		var rad_km_disp := rad_e * 6371.0
		var surf_g := _estimate_surface_g(bid, regime, rad_e)
		var teff := float(spec.get("host_teff_k", 5772.0))
		var temp_txt := _temperature_summary(bid, regime, teff)
		var atm_txt := _atmosphere_summary(bid, regime)
		var flux_txt := _flux_summary(bid, regime, teff)
		var anom_txt := _anomaly_summary(spec, world, bid, regime)
		subtitle_chip.text = reg_lbl
		_set_card("classification", reg_lbl)
		_set_card("radius_gravity", "%.2f R⊕ (%s km) · %.2f g" % [rad_e, BodyInfo._grouped(rad_km_disp), surf_g])
		_set_card("temperature", temp_txt)
		_set_card("atmosphere", atm_txt)
		_set_card("flux", flux_txt)
		_set_card("anomalies", anom_txt)
		contact_button.visible = (current_kind == "exoplanet")
		telescope_button.visible = true

	_update_instrument_note()


func _populate_survey(spec: Dictionary, model: String) -> void:
	var reading: Dictionary = spec.get("survey", {})
	var p: Dictionary = reading.get("planet", {})
	subtitle_chip.text = model + " · model"
	_set_card("classification", ExoplanetArrivalView.Survey.provenance(str(reading.get("prov", ""))))
	_set_card("radius_gravity", "%.2f R⊕" % float(p.radius_earth) if p.get("radius_earth") != null else "Radius unknown")
	_set_card("temperature", "%.0f K · estimated" % float(p.teq_k) if p.get("teq_k") != null else "Unknown")
	_set_card("atmosphere", "Gas giant model" if spec.regime == "gas_giant" else "Composition uncertain")
	_set_card("flux", "%.2f × Earth" % float(p.insolation) if p.get("insolation") != null else "Unknown")
	_set_card("anomalies", ExoplanetArrivalView.Survey.finding(reading))
	contact_button.visible = true
	telescope_button.visible = true


func _set_card(key: String, value: String) -> void:
	if telemetry_values.has(key):
		(telemetry_values[key] as Label).text = value


func _update_instrument_note() -> void:
	if _live_body != null:
		instrument_note_label.text = "Drag to orbit the model. Scroll to zoom. Reset returns to the view from the ship." if inspect_mode == "optical" else "Simulated filter. Actual detections appear in the survey."
		return
	var note := ""
	match inspect_mode:
		"optical":
			if current_kind == "star":
				note = "Optical photosphere: limb-darkened blackbody continuum, granulation cells, and sunspot umbrae."
			elif current_kind == "black_hole":
				note = "Optical lensed view: Bardeen asymmetric Kerr shadow with Doppler-beamed accretion arcs."
			else:
				note = "Optical true colour: sunlit albedo, specular ocean glint, terminator cloud shear, and Rayleigh limb."
		"thermal_ir":
			if current_kind == "star":
				note = "Thermal IR band: isolates cooler magnetic starspots and hot intergranular convective lanes."
			elif current_kind == "black_hole":
				note = "Thermal synchrotron IR: reveals innermost stable circular orbit plasma temperature gradients."
			else:
				note = "Thermal / Night-Side IR: amplifies dark-hemisphere urban lattices, geothermal rifts, and terminator heat flow."
		"atmosphere":
			if current_kind == "star":
				note = "Chromospheric H-alpha band: maps plage filaments, spicules, and coronal limb prominences."
			elif current_kind == "black_hole":
				note = "Gravitational redshift contour map: traces photon-ring caustic magnification and frequency shift."
			else:
				note = "Atmosphere & biosignature spectroscopy: enhances Rayleigh column depth and O₂ / CH₄ / H₂O absorption bands."
		"magnetosphere":
			if current_kind == "star":
				note = "Coronal magnetogram: traces dipolar flux loops, polar coronal holes, and active flare belts."
			elif current_kind == "black_hole":
				note = "Ergosphere & frame-dragging map: highlights co-rotating spacetime shear and polar jet axis."
			else:
				note = "Rings & magnetosphere: overlays polar auroral ovals, tidal locking axis, and orbital ring resonance gaps."
	instrument_note_label.text = note


func _show_model_map() -> void:
	# The real body stays available even if a separate illustration fails.
	_vista_cache_path = "%s/closeup_%s.png" % [VISTA_CACHE_DIR, current_slug]
	vista_texture_rect.texture = _live_body.albedo_tex
	# The surface texture stores ocean specularity in alpha. Showing it as
	# transparency made the gas giant's entire map vanish.
	if _map_material.shader == null:
		_map_material.shader = Shader.new()
		_map_material.shader.code = "shader_type canvas_item; void fragment() { COLOR = vec4(texture(TEXTURE, UV).rgb, 1.0); }"
	vista_texture_rect.material = _map_material
	vista_caption_label.text = "Model · surface colours without shadows"
	vista_source = "model"
	var relay := _active_ai_relay()
	var ent := PlatePaintRequest.closeup_id(current_slug)
	retry_button.visible = _can_paint(relay)
	retry_button.disabled = false
	retry_button.text = "Request artist’s impression"
	retry_button.tooltip_text = "Optional AI illustration. Survey results come from the instruments."
	if paint_request.is_waiting_for(ent, VARIANT):
		vista_caption_label.text = "Model · waiting for optional illustration…"
		retry_button.visible = false
	elif paint_request.has_ended(ent, VARIANT):
		_show_ended()


func _load_or_paint_vista(spec: Dictionary) -> void:
	var cache_path := "%s/closeup_%s.png" % [VISTA_CACHE_DIR, current_slug]
	_vista_cache_path = cache_path
	var ent_id := PlatePaintRequest.closeup_id(current_slug)
	vista_source = "procedural"
	retry_button.visible = false

	# 1. Check live AI relay cache first if available (a timed-out key waits for Retry).
	var relay: AiRelay = _active_ai_relay()
	if relay != null and relay.cache != null and not paint_request.late_blocked(ent_id, VARIANT):
		var hit := paint_request.lookup(relay, ent_id, VARIANT)
		if not hit.is_empty() and _show_ai_hit(relay, hit):
			if paint_request.entity_id == ent_id:
				paint_request.finish()
			return

	# 2. Persistent disk cache (`user://orbital_illustrations/closeup_<slug>.png`).
	if _vista_mem_cache.has(cache_path):
		vista_texture_rect.texture = _vista_mem_cache[cache_path]
		vista_caption_label.text = "Orbital vista · cached"
	elif FileAccess.file_exists(cache_path):
		var disk_img := Image.load_from_file(cache_path)
		if disk_img != null and not disk_img.is_empty():
			var disk_tex := ImageTexture.create_from_image(disk_img)
			_vista_mem_cache[cache_path] = disk_tex
			vista_texture_rect.texture = disk_tex
			vista_caption_label.text = "Orbital vista · cached"
		else:
			_paint_procedural_vista(spec, cache_path)
	else:
		_paint_procedural_vista(spec, cache_path)

	# 3. If live AI is active, request a painted surface/orbital vista asynchronously.
	if paint_request.has_ended(ent_id, VARIANT):
		_show_ended()
	elif _can_paint(relay) and not _ai_requested_slugs.has(current_slug):
		_open_paint(relay, spec, ent_id)


func _can_paint(relay: AiRelay) -> bool:
	return relay != null and relay.enabled and relay.mode == "live" and not relay.text_only and relay.route_for("plate") != ""


func _open_paint(relay: AiRelay, spec: Dictionary, ent_id: String) -> bool:
	var bname := str(spec.get("name", spec.get("planet_name", current_slug)))
	var reg := str(spec.get("regime_label", current_kind.capitalize()))
	var extra := {
		"star": bname,
		"regime": reg,
		"scene": "Orbital close-up horizon vista of %s (%s), astronomical spacecraft perspective" % [bname, reg],
	}
	_ai_requested_slugs[current_slug] = true
	if paint_request.open(relay, ent_id, STAGE, VARIANT, extra):
		retry_button.visible = false
		vista_caption_label.text = "Waiting for optional illustration…"
		return true
	_show_ended()
	return false


## The wait ended without a picture: the drawn vista stays, Retry AI paint says why.
func _show_ended() -> void:
	var ent_id := PlatePaintRequest.closeup_id(current_slug)
	var why := paint_request.ended_reason(ent_id, VARIANT)
	retry_button.visible = true
	retry_button.disabled = false
	retry_button.text = "Retry AI paint"
	retry_button.tooltip_text = "Retry AI paint (reason: %s). The drawn vista stays until a painting arrives." % why
	vista_caption_label.text = "Illustration unavailable · %s" % why.replace("_", " ")


## Load the entry's blob (JPG or PNG by its own extension) as the vista and keep a PNG copy.
func _show_ai_hit(relay: AiRelay, hit: Dictionary) -> bool:
	var blob := relay.cache.blob_path(hit)
	if not FileAccess.file_exists(blob):
		return false
	var ai_img := Image.load_from_file(blob)
	if ai_img == null or ai_img.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(VISTA_CACHE_DIR)
	ai_img.save_png(_vista_cache_path)
	var ai_tex := ImageTexture.create_from_image(ai_img)
	_vista_mem_cache[_vista_cache_path] = ai_tex
	vista_texture_rect.material = null
	vista_texture_rect.texture = ai_tex
	vista_caption_label.text = "Artist’s impression · AI illustration"
	vista_source = "ai"
	retry_button.visible = false
	_ai_requested_slugs.erase(current_slug)
	return true


## Retry AI paint: the cache first (even with live AI since off), else one new request when eligible.
func retry_ai_paint() -> bool:
	if current_slug.is_empty():
		return false
	var relay: AiRelay = _active_ai_relay()
	var ent_id := PlatePaintRequest.closeup_id(current_slug)
	paint_request.clear(ent_id, VARIANT)
	var hit := paint_request.lookup(relay, ent_id, VARIANT)
	if not hit.is_empty() and _show_ai_hit(relay, hit):
		return true
	if not _can_paint(relay):
		paint_request.fail("offline")
		_show_ended()
		return false
	return _open_paint(relay, current_spec, ent_id)


## Poll the plate request (and the cache) for an arriving painted vista.
func poll_ai_vista() -> bool:
	if current_slug.is_empty():
		return false
	var relay: AiRelay = _active_ai_relay()
	if relay == null or relay.cache == null:
		return false
	var st := paint_request.poll(relay)
	if st == PlatePaintRequest.STATE_IDLE:
		return false
	var here := paint_request.entity_id == PlatePaintRequest.closeup_id(current_slug)
	if st == PlatePaintRequest.STATE_ENDED:
		if here:
			_show_ended()
		return false
	var hit := paint_request.lookup(relay, paint_request.entity_id, paint_request.variant)
	if st == PlatePaintRequest.STATE_WAITING and hit.is_empty():
		return false
	if not here:
		paint_request.finish() # another body's result: its cache entry paints it when it is opened
		return false
	if hit.is_empty() or not _show_ai_hit(relay, hit):
		paint_request.fail("bad_image")
		_show_ended()
		return false
	paint_request.finish()
	return true


func _check_ai_vista_arrival() -> void:
	poll_ai_vista()


func _paint_procedural_vista(spec: Dictionary, cache_path: String) -> void:
	var w := 240
	var h := 84
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	var seed_val := ExoplanetArrivalView.stable_seed(current_slug, 709)
	var regime := str(spec.get("regime", current_kind))
	var teff := float(spec.get("host_teff_k", spec.get("teff_k", 5772.0)))
	var st := Blackbody.rgb_unit_luminance(clampf(teff, 2300.0, 28000.0))

	var sky_top := Color(0.03, 0.05, 0.11)
	var horizon_col := Color(0.28, 0.54, 0.86)
	var ground_col := Color(0.10, 0.22, 0.34)
	if current_kind == "star":
		sky_top = Color(0.06, 0.03, 0.02)
		horizon_col = Color(clampf(st.x * 1.15, 0.0, 1.0), clampf(st.y * 0.95, 0.0, 1.0), clampf(st.z * 0.72, 0.0, 1.0))
		ground_col = Color(clampf(st.x, 0.0, 1.0), clampf(st.y * 0.72, 0.0, 1.0), clampf(st.z * 0.35, 0.0, 1.0))
	elif current_kind == "black_hole":
		sky_top = Color(0.02, 0.02, 0.05)
		horizon_col = Color(0.95, 0.56, 0.24)
		ground_col = Color(0.01, 0.01, 0.02)
	elif regime == "eyeball_mdwarf":
		sky_top = Color(0.10, 0.04, 0.05)
		horizon_col = Color(0.86, 0.44, 0.28)
		ground_col = Color(0.10, 0.28, 0.38)
	elif regime == "technosignature":
		sky_top = Color(0.03, 0.06, 0.12)
		horizon_col = Color(0.28, 0.78, 0.86)
		ground_col = Color(0.14, 0.18, 0.24)
	elif regime == "remnant" or regime == "rocky_barren":
		sky_top = Color(0.07, 0.05, 0.04)
		horizon_col = Color(0.72, 0.52, 0.36)
		ground_col = Color(0.32, 0.24, 0.18)
	elif regime == "gas_giant":
		sky_top = Color(0.06, 0.07, 0.12)
		horizon_col = Color(0.82, 0.68, 0.46)
		ground_col = Color(0.46, 0.34, 0.22)

	var idx := 0
	var seed_f := float(seed_val % 991) * 0.031
	for y in h:
		var fy := float(y) / float(h - 1)
		for x in w:
			var fx := float(x) / float(w - 1)
			var curv := 0.58 + 0.14 * pow(fx - 0.5, 2.0) * 4.0
			var ridge := 0.022 * sin(fx * 19.0 + seed_f) + 0.014 * cos(fx * 41.0 - seed_f * 1.7)
			var limb_y := curv + ridge
			var col := sky_top
			if current_kind == "black_hole":
				var dx := (fx - 0.5) * 2.4
				var dy := (fy - 0.52) * 1.4
				var rr := sqrt(dx * dx + dy * dy)
				var ring := exp(-pow((rr - 0.42) / 0.07, 2.0)) * (1.25 - 0.45 * dx)
				col = sky_top + horizon_col * ring
				if rr < 0.34:
					col = Color(0.005, 0.005, 0.01)
			elif fy < limb_y:
				var at := exp(-maxf(limb_y - fy, 0.0) * 9.5)
				col = sky_top.lerp(horizon_col, clampf(at, 0.0, 1.0))
				# Host star glow above the limb.
				var sdx := (fx - 0.72) * 2.8
				var sdy := (fy - 0.28) * 1.6
				var sd := sqrt(sdx * sdx + sdy * sdy)
				var sg := exp(-sd * 5.2) * 0.85
				col = Color(clampf(col.r + st.x * sg, 0.0, 1.0), clampf(col.g + st.y * sg, 0.0, 1.0), clampf(col.b + st.z * sg, 0.0, 1.0))
			else:
				var depth := clampf((fy - limb_y) / maxf(1.0 - limb_y, 0.1), 0.0, 1.0)
				var tex_n := 0.5 + 0.5 * sin(fx * 28.0 + depth * 12.0 + seed_f)
				col = horizon_col.lerp(ground_col, clampf(depth * 1.4, 0.0, 1.0)) * (0.82 + 0.24 * tex_n)
				if regime == "technosignature" and tex_n > 0.78 and depth > 0.25:
					col = col.lerp(Color(0.95, 0.76, 0.35), 0.65)
			bytes[idx + 0] = clampi(int(round(clampf(col.r, 0.0, 1.0) * 255.0)), 0, 255)
			bytes[idx + 1] = clampi(int(round(clampf(col.g, 0.0, 1.0) * 255.0)), 0, 255)
			bytes[idx + 2] = clampi(int(round(clampf(col.b, 0.0, 1.0) * 255.0)), 0, 255)
			bytes[idx + 3] = 255
			idx += 4

	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	DirAccess.make_dir_recursive_absolute(VISTA_CACHE_DIR)
	img.save_png(cache_path)
	var tex := ImageTexture.create_from_image(img)
	_vista_mem_cache[cache_path] = tex
	vista_texture_rect.texture = tex
	vista_caption_label.text = "Orbital horizon vista · %s" % str(spec.get("name", spec.get("planet_name", "Body")))


func _active_ai_relay() -> AiRelay:
	if demo_host == null:
		return null
	var sim: Variant = demo_host.get("journey_sim")
	if sim != null and sim.get("ai_relay") is AiRelay:
		return sim.get("ai_relay") as AiRelay
	var sess: Variant = demo_host.get("ai_session")
	if sess != null and sess.get("relay") is AiRelay:
		return sess.get("relay") as AiRelay
	return null


func _host_world() -> Dictionary:
	if demo_host == null:
		return {}
	var sw: Variant = demo_host.get("sky_world")
	if sw is Dictionary and not (sw as Dictionary).is_empty():
		return sw as Dictionary
	var sim: Variant = demo_host.get("journey_sim")
	if sim != null and sim.get("world") is Dictionary:
		return sim.get("world") as Dictionary
	return {}


static func _slugify(raw: String) -> String:
	var s := raw.to_lower().strip_edges()
	var out := ""
	for i in s.length():
		var c := s.unicode_at(i)
		if (c >= 97 and c <= 122) or (c >= 48 and c <= 57):
			out += char(c)
		elif not out.ends_with("_"):
			out += "_"
	out = out.trim_prefix("_").trim_suffix("_")
	return out if not out.is_empty() else "world"


static func _sol_regime_for(bid: String) -> String:
	match bid:
		"earth": return "biosphere"
		"jupiter", "saturn", "uranus", "neptune": return "gas_giant"
		"venus", "titan": return "remnant"
		_: return "rocky_barren"


static func _spectral_class(teff: float) -> String:
	if teff >= 28000.0: return "O-type"
	if teff >= 10000.0: return "B-type"
	if teff >= 7500.0: return "A-type"
	if teff >= 6000.0: return "F-type"
	if teff >= 5200.0: return "G-type"
	if teff >= 3700.0: return "K-type"
	return "M-dwarf"


static func _estimate_surface_g(bid: String, regime: String, rad_e: float) -> float:
	match bid:
		"earth": return 1.00
		"mars": return 0.38
		"moon": return 0.165
		"venus": return 0.90
		"mercury": return 0.38
		"jupiter": return 2.53
		"saturn": return 1.07
		"uranus": return 0.89
		"neptune": return 1.14
	if regime == "gas_giant":
		return clampf(0.85 + 0.15 * rad_e, 0.9, 3.2)
	return clampf(pow(maxf(rad_e, 0.25), 1.08), 0.12, 2.8)


static func _temperature_summary(bid: String, regime: String, teff: float) -> String:
	match bid:
		"earth": return "288 K surface (255 K eq.)"
		"mars": return "210 K mean (140–295 K)"
		"moon": return "220 K mean (100–390 K)"
		"venus": return "737 K greenhouse surface"
		"jupiter": return "165 K cloud tops"
		"saturn": return "134 K cloud tops"
		"uranus": return "76 K tropopause"
		"neptune": return "72 K tropopause"
	match regime:
		"eyeball_mdwarf": return "238 K eq. (292 K substellar / 135 K night)"
		"biosphere": return "286 K temperate surface"
		"technosignature": return "294 K regulated · IR night hotspots"
		"remnant": return "246 K arid crust"
		"gas_giant": return "185 K banded upper deck"
		_: return "%d K equilibrium" % roundi(clampf(teff * 0.045, 110.0, 620.0))


static func _atmosphere_summary(bid: String, regime: String) -> String:
	match bid:
		"earth": return "N₂/O₂ (1.0 bar) · 71% liquid ocean"
		"mars": return "Thin CO₂ (0.006 bar) · polar ice"
		"moon": return "Exosphere vacuum · regolith"
		"venus": return "Dense CO₂/H₂SO₄ (92 bar) · 0% ocean"
		"jupiter", "saturn": return "Deep H₂/He · ammonia cloud belts"
		"uranus", "neptune": return "H₂/He/CH₄ ice-giant envelope"
	match regime:
		"eyeball_mdwarf": return "N₂/CO₂/H₂O · 34% substellar ocean eye"
		"biosphere": return "N₂/O₂/H₂O · ~64% ocean coverage"
		"technosignature": return "Managed N₂/O₂ · 52% ocean · low haze"
		"remnant": return "Thin dusty N₂/CO₂ · desiccated basins"
		"gas_giant": return "Deep H₂/He · high-altitude storms"
		_: return "Trace volatile veil · 0% surface ocean"


static func _flux_summary(bid: String, regime: String, teff: float) -> String:
	match bid:
		"earth", "moon": return "1.00 S⊕ · Sol (G2V · 5,772 K)"
		"mars": return "0.43 S⊕ · Sol (G2V · 5,772 K)"
		"venus": return "1.91 S⊕ · Sol (G2V · 5,772 K)"
		"jupiter": return "0.037 S⊕ · Sol (G2V · 5,772 K)"
		"saturn": return "0.011 S⊕ · Sol (G2V · 5,772 K)"
		"uranus": return "0.0027 S⊕ · Sol (G2V · 5,772 K)"
		"neptune": return "0.0011 S⊕ · Sol (G2V · 5,772 K)"
	var sp := _spectral_class(teff)
	var flux_e := 0.68 if regime == "eyeball_mdwarf" else (0.96 if regime in ["biosphere", "technosignature"] else 0.42)
	return "%.2f S⊕ · %s (%.0f K)" % [flux_e, sp, teff]


static func _anomaly_summary(spec: Dictionary, world: Dictionary, bid: String, regime: String) -> String:
	var ev_v: Variant = world.get("evidence", {})
	if ev_v is Dictionary:
		var cands: Variant = (ev_v as Dictionary).get("candidates", [])
		if cands is Array:
			var target_id := str(spec.get("target_id", spec.get("id", "")))
			for c: Variant in cands:
				if c is Dictionary:
					var chost := str((c as Dictionary).get("host", (c as Dictionary).get("star_id", "")))
					var cid := str((c as Dictionary).get("id", ""))
					if (not target_id.is_empty() and (chost == target_id or cid == target_id)) or cid == bid:
						var chan := str((c as Dictionary).get("channel", (c as Dictionary).get("kind", "signal")))
						return "Active survey detection: %s" % chan
	match bid:
		"earth": return "Active home-link beacon · deep biosphere"
		"saturn": return "Resonant icy ring system · Cassini division"
		"jupiter": return "Intense magnetosphere · cyclonic storm belts"
	match regime:
		"eyeball_mdwarf": return "Terminator storm wall · O₂/H₂O spectral dip"
		"biosphere": return "Photosynthetic red-edge · O₂/CH₄ disequilibrium"
		"technosignature": return "Dark-side city lattice · metallic collector arc"
		"remnant": return "Fractured orbital ring · weathered surface scars"
		"gas_giant": return "Anticyclonic super-storm · decametric radio"
		_: return "No artificial emission · cratered regolith"


static func _get_star_shader() -> Shader:
	if _star_shader != null:
		return _star_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 centre_w = vec3(0.0);
uniform float radius = 1.38;
uniform vec3 star_tint = vec3(1.0, 0.85, 0.65);
uniform float teff_k = 5772.0;
uniform float seed_f = 1.0;
uniform float time_s = 0.0;
uniform int inspect_mode = 0;

vec3 view_ray(vec2 frag, vec2 vp, mat4 inv_proj) {
	vec2 ndc = frag / vp * 2.0 - 1.0;
	vec4 v = inv_proj * vec4(ndc, 0.5, 1.0);
	return normalize(v.xyz / v.w);
}

float snoise(vec3 p) {
	float a = sin(p.x * 2.3 + p.y * 1.9 + seed_f) * cos(p.z * 2.1 - p.x * 1.5);
	float b = sin(p.y * 4.7 - p.z * 4.3 + seed_f * 1.7) * cos(p.x * 4.9 + p.y * 3.1);
	float c = sin(p.z * 9.3 + p.x * 8.7 - seed_f * 2.3) * cos(p.y * 9.1 - p.z * 7.7);
	return 0.5 + 0.5 * (a * 0.50 + b * 0.32 + c * 0.18);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec3 c_v = (VIEW_MATRIX * vec4(centre_w, 1.0)).xyz;
	mat3 inv_view = mat3(INV_VIEW_MATRIX);
	vec3 ray_v = view_ray(FRAGCOORD.xy, VIEWPORT_SIZE, INV_PROJECTION_MATRIX);
	float along = dot(ray_v, c_v);
	vec3 perp = c_v - along * ray_v;
	float perp_len = length(perp);
	float h2 = radius * radius - dot(perp, perp);

	vec3 col = vec3(0.0);
	float alpha = 0.0;
	if (along > 0.0 && h2 >= 0.0) {
		float hit_d = along - sqrt(h2);
		vec3 hit_v = ray_v * hit_d;
		vec3 n_v = normalize(hit_v - c_v);
		vec3 n_w = normalize(inv_view * n_v);
		float mu = clamp(dot(n_v, -ray_v), 0.0, 1.0);
		float limb = 0.36 + 0.64 * pow(mu, 0.52);

		float gran = snoise(n_w * 4.5 + vec3(time_s * 0.08, 0.0, -time_s * 0.05));
		float fine = snoise(n_w * 11.0 - vec3(0.0, time_s * 0.12, time_s * 0.07));
		float spot_n = snoise(n_w * 2.1 + vec3(2.3, -1.1, 0.7));
		float spot = smoothstep(0.76, 0.87, spot_n) * (1.0 - smoothstep(0.55, 0.88, abs(n_w.y)));

		float cell = 0.78 + 0.34 * gran + 0.16 * fine - 0.58 * spot;
		vec3 base = star_tint * limb * cell * 1.45;
		if (inspect_mode == 1) {
			vec3 cool = vec3(0.22, 0.06, 0.28);
			vec3 hot = vec3(1.0, 0.86, 0.28);
			base = mix(cool, hot, clamp(cell * limb, 0.0, 1.0)) * 1.4;
		} else if (inspect_mode == 2) {
			vec3 ha = mix(vec3(0.55, 0.08, 0.16), vec3(1.0, 0.56, 0.32), clamp(fine * 0.7 + gran * 0.5, 0.0, 1.0));
			base = ha * (0.65 + 0.85 * pow(1.0 - mu, 1.4)) + vec3(1.0, 0.72, 0.55) * spot * 0.6;
		} else if (inspect_mode == 3) {
			float lat_band = exp(-pow((abs(n_w.y) - 0.32) / 0.16, 2.0));
			float loop_m = 0.5 + 0.5 * sin(atan(n_w.z, n_w.x) * 10.0 + n_w.y * 8.0);
			base = base * 0.45 + vec3(0.18, 0.78, 0.96) * (lat_band * loop_m * 0.95 + pow(1.0 - mu, 2.2) * 0.9);
		}
		col = base;
		alpha = clamp(sqrt(max(h2, 0.0)) / max(radius * 0.02, 1.0e-4), 0.0, 1.0);
	} else if (along > 0.0) {
		float rr = perp_len / max(radius, 1.0e-5);
		if (rr < 1.95) {
			vec3 rim_w = normalize(inv_view * normalize(-perp));
			float ang = atan(rim_w.y, rim_w.x);
			float rays = 0.72 + 0.28 * sin(ang * 8.0 + seed_f + time_s * 0.2) * cos(ang * 5.0 - seed_f);
			float corona = exp(-max(rr - 1.0, 0.0) / (inspect_mode >= 2 ? 0.26 : 0.18)) * rays;
			vec3 c_col = inspect_mode == 3 ? vec3(0.24, 0.82, 0.96) : (inspect_mode == 2 ? vec3(0.98, 0.32, 0.22) : star_tint);
			col = c_col * corona * 0.95;
			alpha = clamp(corona * 0.85, 0.0, 0.92);
		}
	}
	if (alpha <= 0.002) {
		discard;
	}
	ALBEDO = min(col / max(alpha, 0.08), vec3(10.0));
	ALPHA = clamp(alpha, 0.0, 1.0);
}
"""
	_star_shader = sh
	return _star_shader


static func _get_bh_shader() -> Shader:
	if _bh_shader != null:
		return _bh_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 centre_w = vec3(0.0);
uniform float radius = 1.55;
uniform float spin = 0.9;
uniform float r_rs = 16.0;
uniform float inclination = 0.14;
uniform float azimuth = 0.0;
uniform float time_s = 0.0;
uniform int inspect_mode = 0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec2 uv = (FRAGCOORD.xy / VIEWPORT_SIZE) * 2.0 - 1.0;
	uv.x *= VIEWPORT_SIZE.x / max(VIEWPORT_SIZE.y, 1.0);
	float fov_scale = tan(radians(13.0)) / max(abs(1.0 / PROJECTION_MATRIX[1][1]), 0.05);
	vec2 p = uv * (1.75 / max(fov_scale, 0.25));

	// Prograde spin shifts the asymmetric D-shaped shadow centroid and flattens the prograde edge.
	float inc_cos = cos(inclination);
	float asym = spin * 0.24 * inc_cos;
	vec2 ps = vec2(p.x - asym, p.y);
	float ang = atan(ps.y, ps.x);
	float d_pinch = 1.0 - spin * 0.14 * inc_cos * smoothstep(0.0, 1.0, -cos(ang));
	float r_sh = 0.62 * d_pinch;
	float rr = length(ps);

	// Lensed photon ring + Doppler-beamed accretion arcs.
	float photon_ring = exp(-pow((rr - r_sh * 1.04) / 0.045, 2.0));
	float doppler = clamp(1.0 - 0.58 * spin * inc_cos * (ps.x / max(rr, 0.05)), 0.35, 1.85);
	float disk_y = p.y / max(0.18 + 0.68 * abs(sin(inclination)), 0.16);
	float disk_r = length(vec2(p.x, disk_y));
	float swirl = 0.65 + 0.35 * sin(atan(disk_y, p.x) * 6.0 - disk_r * 9.0 + time_s * 1.8 + azimuth);
	float disk = exp(-pow((disk_r - 1.15) / 0.42, 2.0)) * swirl * smoothstep(r_sh * 0.92, r_sh * 1.18, rr);
	float halo = exp(-max(rr - r_sh, 0.0) * 2.1) * 0.38;

	vec3 ring_col = vec3(1.0, 0.72, 0.42) * doppler;
	vec3 disk_col = vec3(0.95, 0.46, 0.20) * doppler;
	if (inspect_mode == 1) {
		ring_col = vec3(1.0, 0.88, 0.32) * doppler;
		disk_col = vec3(0.96, 0.28, 0.34) * doppler;
	} else if (inspect_mode == 2) {
		float contour = 0.5 + 0.5 * sin(rr * 24.0);
		ring_col = mix(vec3(0.28, 0.88, 0.96), vec3(1.0, 0.45, 0.35), clamp(doppler * 0.55, 0.0, 1.0));
		disk_col = ring_col * (0.55 + 0.45 * contour);
	} else if (inspect_mode == 3) {
		float ergo = exp(-pow((rr - r_sh * 1.32) / 0.07, 2.0)) * inc_cos;
		ring_col = vec3(0.32, 0.88, 0.92) + vec3(0.55, 0.35, 0.98) * ergo * 1.8;
		disk_col = vec3(0.22, 0.62, 0.86) * doppler;
	}

	vec3 col = ring_col * photon_ring * 1.75 + disk_col * disk * 1.15 + ring_col * halo * 0.45;
	float inside = 1.0 - smoothstep(r_sh * 0.96, r_sh * 1.02, rr);
	col = mix(col, vec3(0.004, 0.004, 0.008), inside);
	float alpha = clamp(max(inside, max(photon_ring, max(disk, halo))), 0.0, 1.0);
	if (alpha <= 0.004) {
		discard;
	}
	ALBEDO = min(col, vec3(10.0));
	ALPHA = alpha;
}
"""
	_bh_shader = sh
	return _bh_shader
