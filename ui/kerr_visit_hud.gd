class_name KerrVisitHud
extends Control
## R2-KERR K1.6 Spinning Black-Hole Visit HUD (100% StapledonTheme compliant).
##
## Displays spin & radius preset controls (a/M = 0.0, 0.5, 0.9, 0.998 across r = 10, 5, 3 r_s),
## ZAMO / static / prograde / retrograde clock-rate comparisons, frame-dragging twist & omega,
## honest prograde ISCO readout below 2 r_s without orbiting below 3 r_s, hover thrust/power,
## and full equatorial Weyl tidal tensor across the 100 m Higgs bubble.
## Every panel and label uses StapledonTheme variations only (no StyleBoxFlat or color overrides).

signal spin_selected(spin: float)
signal radius_selected(r_rs: float)
signal mode_selected(mode: String)

const Visit := preload("res://demos/black_hole_visit.gd")

const MODE_LABELS := {
	"hover": "Hover",
	"orbit_pro": "Prograde Orbit",
	"orbit_ret": "Retrograde Orbit",
	"zamo": "ZAMO"
}

var _built := false
var _visit: Variant = null
var last_telemetry := {}

var header_panel := PanelContainer.new()
var title_label := Label.new()
var subtitle_label := Label.new()

var controls_panel := PanelContainer.new()
var spin_buttons := {}   # float -> Button
var radius_buttons := {} # float -> Button
var mode_buttons := {}   # String -> Button

var telemetry_column := VBoxContainer.new()
var clocks_card := PanelContainer.new()
var clocks_rows := {}    # String -> Label
var metric_card := PanelContainer.new()
var metric_rows := {}    # String -> Label
var drive_card := PanelContainer.new()
var drive_rows := {}     # String -> Label
var caption_label := Label.new()


func _ready() -> void:
	build()


func build() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = StapledonTheme.theme()

	_build_header()
	_build_controls()
	_build_telemetry_column()


func _make_label(txt: String, variation: String, font_size: int = 12) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.theme_type_variation = variation
	lbl.add_theme_font_size_override("font_size", font_size)
	return lbl


func _make_kv_row(parent: VBoxContainer, key_text: String, value_var: String = "HUDValue") -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var k_lbl := _make_label(key_text, "HUDCaption", 11)
	k_lbl.custom_minimum_size = Vector2(142, 0)
	row.add_child(k_lbl)
	var v_lbl := _make_label("--", value_var, 12)
	v_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v_lbl)
	return v_lbl


func _build_header() -> void:
	header_panel.name = "KerrHeaderPanel"
	header_panel.theme_type_variation = "HUDPanel"
	header_panel.position = Vector2(16, 14)
	header_panel.custom_minimum_size = Vector2(680, 0)
	add_child(header_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	header_panel.add_child(box)
	title_label = _make_label("KERR BLACK-HOLE VISIT", "HUDTitle", 18)
	box.add_child(title_label)
	subtitle_label = _make_label("Equatorial ZAMO frame · sunholo/relativity 0.14.0", "HUDHint", 11)
	box.add_child(subtitle_label)


func _build_controls() -> void:
	controls_panel.name = "KerrControlsPanel"
	controls_panel.theme_type_variation = "HUDPanel"
	controls_panel.position = Vector2(16, 86)
	controls_panel.custom_minimum_size = Vector2(360, 0)
	add_child(controls_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	controls_panel.add_child(box)

	box.add_child(_make_label("SPIN PRESET (a/M)", "HUDCardTitle", 12))
	var spin_row := HBoxContainer.new()
	spin_row.add_theme_constant_override("separation", 6)
	box.add_child(spin_row)
	for sp: float in Visit.KERR_SPINS:
		var btn := Button.new()
		btn.name = "SpinBtn_%.3f" % sp
		btn.text = "%.3f" % sp
		btn.theme_type_variation = "HUDButton"
		btn.pressed.connect(func() -> void: _on_spin_pressed(sp))
		spin_row.add_child(btn)
		spin_buttons[sp] = btn

	box.add_child(_make_label("OBSERVER RADIUS (r_s, floor 3 r_s)", "HUDCardTitle", 12))
	var rad_row := HBoxContainer.new()
	rad_row.add_theme_constant_override("separation", 6)
	box.add_child(rad_row)
	for r_val: float in Visit.KERR_RADII_RS:
		var btn := Button.new()
		btn.name = "RadiusBtn_%.0f" % r_val
		btn.text = "%.0f r_s" % r_val
		btn.theme_type_variation = "HUDButton"
		btn.pressed.connect(func() -> void: _on_radius_pressed(r_val))
		rad_row.add_child(btn)
		radius_buttons[r_val] = btn

	box.add_child(_make_label("FLIGHT MODE", "HUDCardTitle", 12))
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	box.add_child(mode_row)
	for m: String in Visit.KERR_MODES:
		var btn := Button.new()
		btn.name = "ModeBtn_" + m
		btn.text = str(MODE_LABELS.get(m, m))
		btn.theme_type_variation = "HUDButton"
		btn.pressed.connect(func() -> void: _on_mode_pressed(m))
		mode_row.add_child(btn)
		mode_buttons[m] = btn


func _build_telemetry_column() -> void:
	telemetry_column.name = "KerrTelemetryColumn"
	telemetry_column.position = Vector2(880, 14)
	telemetry_column.custom_minimum_size = Vector2(384, 0)
	telemetry_column.add_theme_constant_override("separation", 8)
	add_child(telemetry_column)

	# Card 1: Clocks & Frame Dragging
	clocks_card.name = "ClocksCard"
	clocks_card.theme_type_variation = "HUDCard"
	telemetry_column.add_child(clocks_card)
	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 2)
	clocks_card.add_child(cbox)
	cbox.add_child(_make_label("CLOCKS & FRAME DRAGGING", "HUDCardTitle", 12))
	clocks_rows["zamo_lapse"] = _make_kv_row(cbox, "ZAMO lapse N", "HUDOk")
	clocks_rows["static_clock"] = _make_kv_row(cbox, "Static hover dτ/dt", "HUDClock")
	clocks_rows["orbit_pro"] = _make_kv_row(cbox, "Prograde orbit dτ/dt", "HUDAccent")
	clocks_rows["orbit_ret"] = _make_kv_row(cbox, "Retrograde orbit dτ/dt", "HUDValue")
	clocks_rows["home_ratio"] = _make_kv_row(cbox, "1 ship-hour", "HUDClock")
	clocks_rows["frame_drag"] = _make_kv_row(cbox, "Frame drag ω", "HUDAccent")
	clocks_rows["twist"] = _make_kv_row(cbox, "Edge twist pro / ret", "HUDValue")
	clocks_rows["doppler"] = _make_kv_row(cbox, "Doppler pro / ret", "HUDAccent")

	# Card 2: Kerr Metric & ISCO Readouts
	metric_card.name = "MetricCard"
	metric_card.theme_type_variation = "HUDCard"
	telemetry_column.add_child(metric_card)
	var mbox := VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 2)
	metric_card.add_child(mbox)
	mbox.add_child(_make_label("HORIZON, ERGOSPHERE & ISCO", "HUDCardTitle", 12))
	metric_rows["horizon"] = _make_kv_row(mbox, "Horizon r+ / r-", "HUDValue")
	metric_rows["ergosphere"] = _make_kv_row(mbox, "Ergosphere (eq)", "HUDValue")
	metric_rows["photons"] = _make_kv_row(mbox, "Photon orb pro / ret", "HUDValue")
	metric_rows["isco_pro"] = _make_kv_row(mbox, "Prograde ISCO", "HUDAccent")
	metric_rows["isco_ret"] = _make_kv_row(mbox, "Retrograde ISCO", "HUDValue")
	metric_rows["shadow"] = _make_kv_row(mbox, "Shadow pro/ret · pinch", "HUDAccent")

	# Card 3: Hover Thrust & 100 m Higgs Bubble Weyl Tides
	drive_card.name = "DriveTidesCard"
	drive_card.theme_type_variation = "HUDCard"
	telemetry_column.add_child(drive_card)
	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 2)
	drive_card.add_child(dbox)
	dbox.add_child(_make_label("DRIVE & 100 M HIGGS BUBBLE WEYL TIDE", "HUDCardTitle", 12))
	drive_rows["hover_thrust"] = _make_kv_row(dbox, "Hover thrust", "HUDValue")
	drive_rows["hover_power"] = _make_kv_row(dbox, "Hover power", "HUDValue")
	drive_rows["tide_stretch"] = _make_kv_row(dbox, "Radial stretch", "HUDAccent")
	drive_rows["tide_squeeze"] = _make_kv_row(dbox, "Trans / polar squeeze", "HUDValue")
	drive_rows["weyl_diag"] = _make_kv_row(dbox, "Weyl E (rr, tt, pp)", "HUDHint")
	caption_label = _make_label(Visit.KERR_SKY_CAPTION, "HUDHint", 10)
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dbox.add_child(caption_label)


## Bind a BlackHoleVisit instance so button clicks update it and refresh the HUD automatically.
func bind_visit(visit: Variant) -> void:
	build()
	_visit = visit
	if _visit != null and _visit.kerr_active:
		update_telemetry(_visit.kerr_telemetry())


func _on_spin_pressed(sp: float) -> void:
	if _visit != null and _visit.set_kerr_spin(sp):
		update_telemetry(_visit.kerr_telemetry())
	spin_selected.emit(sp)


func _on_radius_pressed(r_val: float) -> void:
	if _visit != null and _visit.set_kerr_radius(r_val):
		update_telemetry(_visit.kerr_telemetry())
	radius_selected.emit(r_val)


func _on_mode_pressed(m: String) -> void:
	if _visit != null and _visit.set_kerr_mode(m):
		update_telemetry(_visit.kerr_telemetry())
	mode_selected.emit(m)


## Populate all cards and active preset buttons from a BlackHoleVisit.build_kerr_telemetry() dict.
func update_telemetry(t: Dictionary) -> void:
	build()
	if t.is_empty():
		return
	last_telemetry = t.duplicate(true)
	var sp := float(t.get("spin", 0.0))
	var r_rs := float(t.get("r_rs", 5.0))
	var mode := str(t.get("mode", "hover"))

	title_label.text = "%s · a/M = %.3f · r = %s r_s" % [str(t.get("hole_id", "Kerr Black Hole")), sp, Visit.r_text(r_rs)]
	subtitle_label.text = "M = %s M☉ · r_s = %s m · mode: %s (u = %.1f M)" % [
		Visit.sci(float(t.get("mass_msun", 0.0)), 3),
		Visit.sci(float(t.get("rs_m", 0.0)), 2),
		str(MODE_LABELS.get(mode, mode)),
		float(t.get("u", 2.0 * r_rs))
	]

	for s_key: float in spin_buttons:
		(spin_buttons[s_key] as Button).theme_type_variation = "HUDSelected" if absf(s_key - sp) < 1.0e-6 else "HUDButton"
	for r_key: float in radius_buttons:
		(radius_buttons[r_key] as Button).theme_type_variation = "HUDSelected" if absf(r_key - r_rs) < 1.0e-6 else "HUDButton"
	for m_key: String in mode_buttons:
		(mode_buttons[m_key] as Button).theme_type_variation = "HUDSelected" if m_key == mode else "HUDButton"

	(clocks_rows["zamo_lapse"] as Label).text = Visit.ratio_text(float(t.get("zamo_lapse", 1.0)), 6)
	(clocks_rows["static_clock"] as Label).text = Visit.ratio_text(float(t.get("static_clock", 1.0)), 6)
	(clocks_rows["orbit_pro"] as Label).text = "%s (v=%.3fc)" % [
		Visit.ratio_text(float(t.get("orbit_clock_pro", 1.0)), 5), float(t.get("orbit_v_zamo_pro", 0.0))]
	(clocks_rows["orbit_ret"] as Label).text = "%s (%s)" % [
		Visit.ratio_text(float(t.get("orbit_clock_ret", 1.0)), 5),
		"stable" if bool(t.get("orbit_ret_stable", true)) else "UNSTABLE"]
	(clocks_rows["home_ratio"] as Label).text = "%s home hours" % Visit.ratio_text(float(t.get("home_per_ship", 1.0)), 4)
	(clocks_rows["frame_drag"] as Label).text = "%.6f c³/GM (%s rad/s)" % [
		float(t.get("frame_drag_omega", 0.0)), Visit.sci(float(t.get("frame_drag_rad_s", 0.0)), 2)]
	(clocks_rows["twist"] as Label).text = "%+.2f° / %+.2f°" % [
		float(t.get("twist_pro_near_deg", 0.0)), float(t.get("twist_ret_near_deg", 0.0))]
	(clocks_rows["doppler"] as Label).text = "×%.3f / ×%.3f" % [
		float(t.get("doppler_pro_edge", 1.0)), float(t.get("doppler_ret_edge", 1.0))]

	(metric_rows["horizon"] as Label).text = "%.4f / %.4f r_s" % [
		float(t.get("horizon_r_rs", 1.0)), float(t.get("horizon_inner_r_rs", 0.0))]
	(metric_rows["ergosphere"] as Label).text = "%.4f r_s (static limit)" % float(t.get("ergosphere_eq_r_rs", 1.0))
	(metric_rows["photons"] as Label).text = "%.4f / %.4f r_s" % [
		float(t.get("photon_pro_r_rs", 1.5)), float(t.get("photon_ret_r_rs", 1.5))]
	var isco_pro_lbl := metric_rows["isco_pro"] as Label
	isco_pro_lbl.text = str(t.get("isco_pro_readout_note", "--"))
	isco_pro_lbl.theme_type_variation = "HUDWarn" if bool(t.get("isco_pro_below_2rs", false)) else "HUDAccent"
	(metric_rows["isco_ret"] as Label).text = "%.4f r_s (%s)" % [
		float(t.get("isco_ret_r_rs", 3.0)), "stable" if bool(t.get("orbit_ret_stable", true)) else "UNSTABLE at r"]
	(metric_rows["shadow"] as Label).text = "%.1f° / %.1f° · %.1f%% D-pinch" % [
		float(t.get("shadow_psi_pro_deg", 0.0)), float(t.get("shadow_psi_ret_deg", 0.0)), float(t.get("pinch_asymmetry_pct", 0.0))]

	if mode == "hover":
		(drive_rows["hover_thrust"] as Label).text = "%s g · %s" % [Visit.sci(float(t.get("hover_accel_g", 0.0)), 2), str(t.get("hover_note", ""))]
		(drive_rows["hover_power"] as Label).text = "%s W/kg m_eff" % Visit.sci(float(t.get("hover_power_w_per_kg", 0.0)), 2)
	else:
		(drive_rows["hover_thrust"] as Label).text = "0 g · %s" % str(t.get("hover_note", ""))
		(drive_rows["hover_power"] as Label).text = "0 W/kg"
	(drive_rows["tide_stretch"] as Label).text = "%s g (%.0f m bubble)" % [
		Visit.sci(float(t.get("tidal_stretch_g", 0.0)), 2), float(t.get("bubble_radius_m", 100.0))]
	(drive_rows["tide_squeeze"] as Label).text = "%s g / %s g" % [
		Visit.sci(float(t.get("tidal_transverse_g", 0.0)), 2), Visit.sci(float(t.get("tidal_polar_g", 0.0)), 2)]
	var wt: Dictionary = t.get("weyl_tensor_rs", {})
	(drive_rows["weyl_diag"] as Label).text = "%.4f, %.4f, %.4f c²/r_s²" % [
		float(wt.get("rr", 0.0)), float(wt.get("tt", 0.0)), float(wt.get("pp", 0.0))]
	caption_label.text = str(t.get("sky_caption", Visit.KERR_SKY_CAPTION))


## Concatenate all visible HUD text for headless assertions.
func all_text() -> String:
	var parts := PackedStringArray()
	_collect_text(self, parts)
	return "\n".join(parts)


static func _collect_text(node: Node, out: PackedStringArray) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for child in node.get_children():
		_collect_text(child, out)
