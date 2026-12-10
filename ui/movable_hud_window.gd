class_name MovableHudWindow
extends Node
## Wave 10 Slice 6 (W10-UX): Universal draggable, viewport-clamped, click-to-raise,
## minimizable HUD window controller using strictly StapledonTheme variations
## (zero StyleBoxFlat.new(), zero add_theme_color_override).

signal moved(new_position: Vector2)
signal minimized_changed(minimized: bool)
signal raised

const MIN_VISIBLE_PX := 48.0
const PILL_MIN_SIZE := Vector2(180.0, 32.0)

var target: Control = null
var title_text := "Window"
var drag_handle: Control = null
var minimize_button: Button = null
var minimized_pill: PanelContainer = null
var restore_button: Button = null
var pill_title_label: Label = null
var companion_controls: Array[Control] = []

var is_minimized := false
var has_custom_position := false
var saved_position := Vector2.ZERO
var min_visible_px := MIN_VISIBLE_PX

var _dragging := false
var _drag_mouse_start := Vector2.ZERO
var _drag_panel_start := Vector2.ZERO
var _drag_companion_starts: Array[Vector2] = []
var _pill_dragging := false
var _pill_drag_start := Vector2.ZERO
var _pill_pos_start := Vector2.ZERO
var _pill_was_dragged := false
var _pill_parent: Node = null
var _keep_on_top: Variant = null
var _on_dragged: Variant = null
var _on_minimized_changed: Variant = null
var _pill_offset := Vector2.ZERO
var _companion_was_visible: Array[bool] = []


static func attach(target_panel: Control, title: String, header_drag_control: Control = null, options: Dictionary = {}) -> MovableHudWindow:
	if target_panel == null:
		return null
	var existing := target_panel.get_node_or_null("MovableHudWindow") as MovableHudWindow
	if existing != null:
		existing.set_title(title)
		return existing
	var ctrl := MovableHudWindow.new()
	ctrl.name = "MovableHudWindow"
	ctrl._setup(target_panel, title, header_drag_control, options)
	target_panel.add_child(ctrl)
	return ctrl


static func of(target_panel: Control) -> MovableHudWindow:
	if target_panel == null:
		return null
	return target_panel.get_node_or_null("MovableHudWindow") as MovableHudWindow


func _setup(target_panel: Control, title: String, header_drag_control: Control, options: Dictionary) -> void:
	target = target_panel
	title_text = title
	min_visible_px = float(options.get("min_visible_px", MIN_VISIBLE_PX))
	_pill_parent = options.get("pill_parent", null)
	_keep_on_top = options.get("keep_on_top", null)
	_on_dragged = options.get("on_dragged", null)
	_on_minimized_changed = options.get("on_minimized_changed", null)
	_pill_offset = options.get("pill_offset", Vector2.ZERO)
	for c in options.get("companion_controls", []):
		if c is Control and c != target_panel:
			companion_controls.append(c as Control)

	var add_min_btn: bool = bool(options.get("add_minimize_button", true))
	if header_drag_control != null:
		drag_handle = header_drag_control
	else:
		drag_handle = _create_default_header(target_panel, title)

	if add_min_btn and drag_handle != null:
		minimize_button = _make_minimize_button()
		var insert_idx: int = int(options.get("minimize_insert_index", -1))
		if drag_handle is BoxContainer:
			drag_handle.add_child(minimize_button)
			if insert_idx >= 0 and insert_idx < drag_handle.get_child_count():
				drag_handle.move_child(minimize_button, insert_idx)
		else:
			drag_handle.add_child(minimize_button)

	_wire_drag_control(drag_handle)
	# Also clicking anywhere on the panel raises its Z-order within its parent layer.
	target.gui_input.connect(_on_target_gui_input)
	for comp: Control in companion_controls:
		comp.gui_input.connect(_on_target_gui_input)

	_build_minimized_pill()
	target.tree_entered.connect(_queue_pill_mount)
	target.tree_exiting.connect(_cleanup_pill)
	if target.is_inside_tree():
		_queue_pill_mount()


func _create_default_header(target_panel: Control, title: String) -> HBoxContainer:
	var header := HBoxContainer.new()
	header.name = "WindowChromeHeader"
	header.add_theme_constant_override("separation", 6)
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE

	var grip := Label.new()
	grip.name = "WindowDragGrip"
	grip.text = "⋮⋮"
	grip.theme_type_variation = "HUDHint"
	grip.add_theme_font_size_override("font_size", 11)
	grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(grip)

	var title_lbl := Label.new()
	title_lbl.name = "WindowChromeTitle"
	title_lbl.text = title
	title_lbl.theme_type_variation = "HUDCaption"
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_lbl)

	if target_panel.get_child_count() > 0 and target_panel.get_child(0) is VBoxContainer:
		var vbox := target_panel.get_child(0) as VBoxContainer
		vbox.add_child(header)
		vbox.move_child(header, 0)
	else:
		target_panel.add_child(header)
	return header


func _make_minimize_button() -> Button:
	var btn := Button.new()
	btn.name = "WindowMinimizeButton"
	btn.text = ""
	btn.theme_type_variation = "HUDButton"
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(28.0, 26.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph := ConsoleIcons.Glyph.new("minimize", Vector2(16, 16), StapledonTheme.CREAM, StapledonTheme.OCHRE_LIGHT)
	center.add_child(glyph)
	btn.add_child(center)
	ConsoleIcons.bind_hover(btn, "Minimize " + title_text, "", "Collapse window to a movable pill so the view behind stays clear")
	btn.pressed.connect(minimize)
	return btn


func _build_minimized_pill() -> void:
	minimized_pill = PanelContainer.new()
	minimized_pill.name = "MinimizedPill_" + target.name
	minimized_pill.theme = StapledonTheme.theme()
	minimized_pill.theme_type_variation = "HUDPanel"
	minimized_pill.custom_minimum_size = PILL_MIN_SIZE
	minimized_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	minimized_pill.mouse_default_cursor_shape = Control.CURSOR_MOVE
	minimized_pill.visible = false

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	minimized_pill.add_child(row)

	restore_button = Button.new()
	restore_button.name = "WindowRestoreButton"
	restore_button.text = ""
	restore_button.theme_type_variation = "HUDSelected"
	restore_button.focus_mode = Control.FOCUS_NONE
	restore_button.custom_minimum_size = Vector2(26.0, 24.0)
	restore_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r_center := CenterContainer.new()
	r_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r_glyph := ConsoleIcons.Glyph.new("restore", Vector2(15, 15), StapledonTheme.TEAL_LIGHT, StapledonTheme.OCHRE_LIGHT)
	r_center.add_child(r_glyph)
	restore_button.add_child(r_center)
	ConsoleIcons.bind_hover(restore_button, "Restore " + title_text, "", "Reopen window at its saved position")
	restore_button.pressed.connect(restore)
	row.add_child(restore_button)

	pill_title_label = Label.new()
	pill_title_label.name = "MinimizedPillTitle"
	pill_title_label.text = title_text
	pill_title_label.theme_type_variation = "HUDCardTitle"
	pill_title_label.add_theme_font_size_override("font_size", 12)
	pill_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_title_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(pill_title_label)

	minimized_pill.gui_input.connect(_on_pill_gui_input)


func _queue_pill_mount() -> void:
	_ensure_pill_mounted.call_deferred()


func _ensure_pill_mounted() -> void:
	if minimized_pill == null or not is_instance_valid(minimized_pill):
		return
	if target == null or not is_instance_valid(target):
		return
	var want_parent: Node = _pill_parent if (_pill_parent != null and is_instance_valid(_pill_parent)) else target.get_parent()
	if want_parent == null:
		return
	if minimized_pill.get_parent() != want_parent:
		if minimized_pill.get_parent() != null:
			minimized_pill.get_parent().remove_child(minimized_pill)
		want_parent.add_child(minimized_pill)


func _cleanup_pill() -> void:
	if minimized_pill != null and is_instance_valid(minimized_pill):
		if minimized_pill.get_parent() == null:
			minimized_pill.free()
		else:
			minimized_pill.queue_free()
	minimized_pill = null


func _exit_tree() -> void:
	_cleanup_pill()


func _wire_drag_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	ctrl.mouse_default_cursor_shape = Control.CURSOR_MOVE
	ctrl.gui_input.connect(_on_header_gui_input)
	# Ensure non-button labels/containers inside the drag header pass clicks to the drag handle.
	for ch in ctrl.get_children():
		if ch is Label:
			(ch as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_title(title: String) -> void:
	title_text = title
	if pill_title_label != null:
		pill_title_label.text = title
	if minimize_button != null:
		ConsoleIcons.bind_hover(minimize_button, "Minimize " + title_text, "", "Collapse window to a movable pill so the view behind stays clear")
	if restore_button != null:
		ConsoleIcons.bind_hover(restore_button, "Restore " + title_text, "", "Reopen window at its saved position")


func _viewport_size() -> Vector2:
	if target != null and target.is_inside_tree():
		var vp := target.get_viewport()
		if vp != null:
			var vr := vp.get_visible_rect().size
			if vr.x > 0.0 and vr.y > 0.0:
				return vr
	return Vector2(1280.0, 720.0)


func _panel_size(ctrl: Control) -> Vector2:
	var sz := ctrl.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		sz = ctrl.get_combined_minimum_size()
	return Vector2(maxf(sz.x, 120.0), maxf(sz.y, 32.0))


static func clamp_to_viewport(pos: Vector2, panel_size: Vector2, viewport_size: Vector2, keep_px := MIN_VISIBLE_PX) -> Vector2:
	var vw := maxf(viewport_size.x, keep_px * 2.0)
	var vh := maxf(viewport_size.y, keep_px * 2.0)
	var pw := maxf(panel_size.x, keep_px)
	var min_x := -(pw - keep_px)
	var max_x := maxf(min_x, vw - keep_px)
	var max_y := maxf(0.0, vh - keep_px)
	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, 0.0, max_y))


func _convert_to_free_position(ctrl: Control) -> void:
	if ctrl == null:
		return
	var cur_pos := ctrl.position
	var cur_sz := _panel_size(ctrl)
	if ctrl.anchor_left != 0.0 or ctrl.anchor_top != 0.0 or ctrl.anchor_right != 0.0 or ctrl.anchor_bottom != 0.0:
		ctrl.anchor_left = 0.0
		ctrl.anchor_top = 0.0
		ctrl.anchor_right = 0.0
		ctrl.anchor_bottom = 0.0
		ctrl.offset_left = cur_pos.x
		ctrl.offset_top = cur_pos.y
		ctrl.offset_right = cur_pos.x + cur_sz.x
		ctrl.offset_bottom = cur_pos.y + cur_sz.y
		ctrl.position = cur_pos
		ctrl.size = cur_sz


func raise_window() -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.get_parent() != null:
		target.move_to_front()
		for comp: Control in companion_controls:
			if is_instance_valid(comp) and comp.get_parent() == target.get_parent():
				comp.move_to_front()
	if minimized_pill != null and is_instance_valid(minimized_pill) and minimized_pill.visible:
		minimized_pill.move_to_front()
	if _keep_on_top is Callable:
		(_keep_on_top as Callable).call()
	elif _keep_on_top is CanvasItem and is_instance_valid(_keep_on_top) and (_keep_on_top as Node).get_parent() != null:
		(_keep_on_top as CanvasItem).move_to_front()
	raised.emit()


## Move the target panel (and any companion controls) to `pos`, clamped so at least
## `min_visible_px` of the header stays reachable inside the viewport.
func drag_to(pos: Vector2) -> Vector2:
	if target == null:
		return Vector2.ZERO
	_convert_to_free_position(target)
	for comp: Control in companion_controls:
		_convert_to_free_position(comp)
	var old_pos := target.position
	var clamped := clamp_to_viewport(pos, _panel_size(target), _viewport_size(), min_visible_px)
	var delta := clamped - old_pos
	target.position = clamped
	for comp: Control in companion_controls:
		comp.position += delta
	has_custom_position = true
	saved_position = clamped
	if _on_dragged is Callable:
		(_on_dragged as Callable).call()
	moved.emit(clamped)
	return clamped


## Translate the window by `delta` pixels, clamped to viewport bounds.
func drag_by(delta: Vector2) -> Vector2:
	if target == null:
		return Vector2.ZERO
	return drag_to(target.position + delta)


func minimize() -> void:
	if target == null or is_minimized:
		return
	_ensure_pill_mounted()
	saved_position = target.position
	_pill_was_dragged = false
	_companion_was_visible.clear()
	for comp: Control in companion_controls:
		_companion_was_visible.append(comp.visible)
		comp.visible = false
	target.visible = false
	is_minimized = true
	if minimized_pill != null and is_instance_valid(minimized_pill):
		minimized_pill.reset_size()
		var psz := _panel_size(minimized_pill)
		minimized_pill.position = clamp_to_viewport(saved_position + _pill_offset, psz, _viewport_size(), min_visible_px)
		minimized_pill.visible = true
		minimized_pill.move_to_front()
	if _on_minimized_changed is Callable:
		(_on_minimized_changed as Callable).call(true)
	minimized_changed.emit(true)


func restore() -> void:
	if target == null or not is_minimized:
		return
	is_minimized = false
	if minimized_pill != null and is_instance_valid(minimized_pill):
		minimized_pill.visible = false
	target.visible = true
	for i in companion_controls.size():
		var was_v: bool = _companion_was_visible[i] if i < _companion_was_visible.size() else true
		companion_controls[i].visible = was_v
	var restore_pos := clamp_to_viewport(saved_position, _panel_size(target), _viewport_size(), min_visible_px)
	if has_custom_position or _pill_was_dragged:
		var delta := restore_pos - target.position
		_convert_to_free_position(target)
		target.position = restore_pos
		for comp: Control in companion_controls:
			_convert_to_free_position(comp)
			comp.position += delta
		has_custom_position = true
	else:
		target.position = restore_pos
	raise_window()
	if _on_dragged is Callable:
		(_on_dragged as Callable).call()
	if _on_minimized_changed is Callable:
		(_on_minimized_changed as Callable).call(false)
	minimized_changed.emit(false)


## Called when the host explicitly closes/hides the window (e.g., Esc / Close button)
## so a minimized pill never stays behind after closing.
func sync_host_closed() -> void:
	if is_minimized:
		is_minimized = false
		if minimized_pill != null and is_instance_valid(minimized_pill):
			minimized_pill.visible = false
		if _on_minimized_changed is Callable:
			(_on_minimized_changed as Callable).call(false)
	elif minimized_pill != null and is_instance_valid(minimized_pill):
		minimized_pill.visible = false


func _on_target_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			raise_window()


func _on_header_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				raise_window()
				_convert_to_free_position(target)
				for comp: Control in companion_controls:
					_convert_to_free_position(comp)
				_dragging = true
				_drag_mouse_start = mb.global_position
				_drag_panel_start = target.position
				_drag_companion_starts.clear()
				for comp: Control in companion_controls:
					_drag_companion_starts.append(comp.position)
				if drag_handle != null:
					drag_handle.accept_event()
			else:
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var raw_delta := mm.global_position - _drag_mouse_start
		var clamped := clamp_to_viewport(_drag_panel_start + raw_delta, _panel_size(target), _viewport_size(), min_visible_px)
		var applied_delta := clamped - _drag_panel_start
		target.position = clamped
		for i in companion_controls.size():
			if i < _drag_companion_starts.size():
				companion_controls[i].position = _drag_companion_starts[i] + applied_delta
		has_custom_position = true
		saved_position = clamped
		if _on_dragged is Callable:
			(_on_dragged as Callable).call()
		moved.emit(clamped)
		if drag_handle != null:
			drag_handle.accept_event()


func _on_pill_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if mb.double_click:
					restore()
					minimized_pill.accept_event()
					return
				_pill_dragging = true
				_pill_drag_start = mb.global_position
				_pill_pos_start = minimized_pill.position
				minimized_pill.move_to_front()
				minimized_pill.accept_event()
			else:
				_pill_dragging = false
	elif event is InputEventMouseMotion and _pill_dragging:
		var mm := event as InputEventMouseMotion
		var delta := mm.global_position - _pill_drag_start
		if delta.length() > 3.0:
			_pill_was_dragged = true
		var clamped := clamp_to_viewport(_pill_pos_start + delta, _panel_size(minimized_pill), _viewport_size(), min_visible_px)
		minimized_pill.position = clamped
		if _pill_was_dragged:
			saved_position = clamped
		minimized_pill.accept_event()
