class_name ConsoleIcons
extends RefCounted
## Wave 10 Slice 6 (W10-UX): Diegetic vector-stroke icon system & instant hover popup card.
## Drawn directly in theme colours via CanvasItem primitives (zero external textures,
## zero StyleBoxFlat.new(), zero add_theme_color_override — 100% StapledonTheme compliant).

const NAMES := [
	# Bottom 4-bay command bar
	"telescope", "navigation", "town", "crew", "comms", "contact", "archive", "voyage",
	"deck", "pace_play", "pace_pause", "fast_pace",
	# Top CK3/Civ resource strip
	"mass", "citizens", "biodome", "power", "compute", "earth_link",
	# Window chrome, Spire speak & map toolbar
	"spire_speak", "minimize", "restore", "info", "help",
	"centre", "fit", "zoom_in", "zoom_out", "inspect", "reason", "sky_context", "home", "launch",
]


static func draw(ci: CanvasItem, icon_name: String, rect: Rect2, color: Color, accent: Color = StapledonTheme.OCHRE_LIGHT, width: float = 1.9) -> void:
	var s := minf(rect.size.x, rect.size.y) / 24.0
	if s <= 0.0:
		return
	var o := rect.position + (rect.size - Vector2(24.0, 24.0) * s) * 0.5
	var pt := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var line := func(pts: Array, col: Color = color, w: float = width) -> void:
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(pt.call(float(p[0]), float(p[1])))
		if pv.size() >= 2:
			ci.draw_polyline(pv, col, w, true)
	var poly := func(pts: Array, col: Color) -> void:
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(pt.call(float(p[0]), float(p[1])))
		if pv.size() >= 3:
			ci.draw_colored_polygon(pv, col)
	var soft_fill := Color(accent, 0.22)
	var primary_fill := Color(color, 0.16)

	match icon_name:
		"telescope":
			# Observatory aperture tube + tripod + starlight ray
			poly.call([[4, 13], [15, 6], [17.5, 10], [6.5, 17]], primary_fill)
			line.call([[4, 13], [15, 6], [17.5, 10], [6.5, 17], [4, 13]])
			line.call([[14.5, 5.5], [18.5, 10.5]], accent, width * 1.1)
			line.call([[11, 14.5], [8, 21]])
			line.call([[11, 14.5], [14.5, 21]])
			line.call([[11, 14.5], [11, 21]], Color(color, 0.7), width * 0.85)
			# Star sparkle at upper right
			ci.draw_circle(pt.call(19.5, 4.5), 1.4 * s, accent)
			line.call([[19.5, 1.8], [19.5, 7.2]], accent, width * 0.75)
			line.call([[16.8, 4.5], [22.2, 4.5]], accent, width * 0.75)

		"navigation":
			# 3D astrolabe rings + 4-point compass star
			ci.draw_arc(pt.call(12, 12), 8.8 * s, 0.0, TAU, 36, color, width * 0.9, true)
			ci.draw_arc(pt.call(12, 12), 5.2 * s, 0.3, PI * 1.65, 24, Color(color, 0.6), width * 0.75, true)
			poly.call([[12, 3.5], [14, 10], [20.5, 12], [14, 14], [12, 20.5], [10, 14], [3.5, 12], [10, 10]], soft_fill)
			line.call([[12, 3.5], [13.8, 10.2], [20.5, 12], [13.8, 13.8], [12, 20.5], [10.2, 13.8], [3.5, 12], [10.2, 10.2], [12, 3.5]], accent, width * 0.85)
			ci.draw_circle(pt.call(12, 12), 1.6 * s, color)

		"town":
			# Biodome arch + terraced ground + sprouting leaf
			ci.draw_arc(pt.call(12, 17), 8.8 * s, PI, TAU, 28, color, width, true)
			line.call([[3.2, 17], [20.8, 17]])
			line.call([[5.5, 20], [18.5, 20]], Color(color, 0.7), width * 0.85)
			# Leaf inside biodome
			poly.call([[12, 16.5], [8.5, 13], [12, 9.5], [15.5, 13]], soft_fill)
			line.call([[12, 16.8], [12, 10.0]], accent, width * 0.9)
			line.call([[12, 14.5], [8.8, 12.2]], accent, width * 0.85)
			line.call([[12, 13.0], [15.2, 10.8]], accent, width * 0.85)

		"crew":
			# Twin officer silhouettes
			ci.draw_arc(pt.call(8.5, 8), 3.0 * s, 0.0, TAU, 20, color, width, true)
			ci.draw_arc(pt.call(8.5, 19.5), 5.6 * s, PI * 1.12, PI * 1.88, 18, color, width, true)
			ci.draw_arc(pt.call(16, 9), 2.6 * s, 0.0, TAU, 20, accent, width * 0.9, true)
			ci.draw_arc(pt.call(16, 19.5), 4.8 * s, PI * 1.15, PI * 1.88, 16, accent, width * 0.9, true)

		"comms":
			# Parabolic dish + Sol optical beam waves
			ci.draw_arc(pt.call(9.5, 13.5), 6.2 * s, PI * 0.15, PI * 0.95, 20, color, width, true)
			line.call([[5.2, 11.2], [14.0, 17.6]])
			line.call([[10.5, 13.0], [13.5, 9.2]], accent, width * 0.95)
			ci.draw_circle(pt.call(13.8, 8.8), 1.3 * s, accent)
			line.call([[7.5, 17.8], [5.5, 21.0], [12.5, 21.0], [10.0, 17.8]])
			ci.draw_arc(pt.call(14.5, 8.5), 3.6 * s, -PI * 0.45, PI * 0.08, 14, accent, width * 0.85, true)
			ci.draw_arc(pt.call(14.5, 8.5), 6.5 * s, -PI * 0.45, PI * 0.08, 16, Color(accent, 0.75), width * 0.8, true)

		"contact":
			# Concentric Lincos signal waves + central alien diamond
			poly.call([[12, 8.2], [15.8, 12], [12, 15.8], [8.2, 12]], soft_fill)
			line.call([[12, 8.2], [15.8, 12], [12, 15.8], [8.2, 12], [12, 8.2]], accent, width)
			ci.draw_arc(pt.call(12, 12), 7.4 * s, -PI * 0.35, PI * 0.35, 16, color, width * 0.9, true)
			ci.draw_arc(pt.call(12, 12), 7.4 * s, PI * 0.65, PI * 1.35, 16, color, width * 0.9, true)
			ci.draw_arc(pt.call(12, 12), 10.0 * s, -PI * 0.25, PI * 0.25, 14, Color(color, 0.65), width * 0.8, true)
			ci.draw_arc(pt.call(12, 12), 10.0 * s, PI * 0.75, PI * 1.25, 14, Color(color, 0.65), width * 0.8, true)

		"archive":
			# Spire obelisk + lattice resonance rings
			poly.call([[12, 3.0], [15.2, 19.5], [8.8, 19.5]], primary_fill)
			line.call([[12, 3.0], [15.2, 19.5], [8.8, 19.5], [12, 3.0]])
			line.call([[6.5, 20.5], [17.5, 20.5]])
			ci.draw_arc(pt.call(12, 10.0), 5.6 * s, PI * 0.12, PI * 0.88, 16, accent, width * 0.85, true)
			ci.draw_arc(pt.call(12, 14.5), 7.2 * s, PI * 0.12, PI * 0.88, 18, Color(accent, 0.8), width * 0.85, true)
			ci.draw_circle(pt.call(12, 7.2), 1.2 * s, accent)

		"voyage":
			# Relativistic starbow arc + forward vector arrow
			ci.draw_arc(pt.call(12, 12), 8.8 * s, PI * 0.75, PI * 1.65, 22, accent, width * 0.9, true)
			poly.call([[19.5, 5.5], [11.5, 10.0], [14.0, 12.5], [15.0, 14.5]], soft_fill)
			line.call([[5.5, 18.5], [19.0, 5.5]], color, width * 1.05)
			line.call([[12.2, 5.8], [19.0, 5.5], [18.5, 12.2]], color, width * 1.05)

		"deck":
			# Two-deck ship cross-section lift (Bridge upper + Commons lower)
			line.call([[4, 6], [20, 6], [20, 11], [4, 11], [4, 6]])
			line.call([[4, 14], [20, 14], [20, 19], [4, 19], [4, 14]], Color(color, 0.8))
			line.call([[12, 8.5], [12, 16.5]], accent, width)
			line.call([[9.6, 10.4], [12, 8.0], [14.4, 10.4]], accent, width * 0.9)
			line.call([[9.6, 14.6], [12, 17.0], [14.4, 14.6]], accent, width * 0.9)

		"pace_play":
			# Clean play transport triangle
			poly.call([[7.5, 5.0], [19.0, 12.0], [7.5, 19.0]], soft_fill)
			line.call([[7.5, 5.0], [19.0, 12.0], [7.5, 19.0], [7.5, 5.0]], color, width)

		"pace_pause":
			# Clean pause double bars
			poly.call([[6.5, 5.5], [10.0, 5.5], [10.0, 18.5], [6.5, 18.5]], soft_fill)
			poly.call([[14.0, 5.5], [17.5, 5.5], [17.5, 18.5], [14.0, 18.5]], soft_fill)
			line.call([[6.5, 5.5], [10.0, 5.5], [10.0, 18.5], [6.5, 18.5], [6.5, 5.5]], accent, width)
			line.call([[14.0, 5.5], [17.5, 5.5], [17.5, 18.5], [14.0, 18.5], [14.0, 5.5]], accent, width)

		"fast_pace":
			# Double-chevron chrono forward
			line.call([[4.5, 6.0], [11.5, 12.0], [4.5, 18.0]], color, width * 1.05)
			line.call([[12.0, 6.0], [19.0, 12.0], [12.0, 18.0]], accent, width * 1.05)

		"mass":
			# Reaction-mass hexagonal ingot / containment sphere
			poly.call([[12, 3.8], [19, 7.8], [19, 16.2], [12, 20.2], [5, 16.2], [5, 7.8]], primary_fill)
			line.call([[12, 3.8], [19, 7.8], [19, 16.2], [12, 20.2], [5, 16.2], [5, 7.8], [12, 3.8]], color, width)
			line.call([[5, 7.8], [12, 12.0], [19, 7.8]], accent, width * 0.85)
			line.call([[12, 12.0], [12, 20.2]], accent, width * 0.85)

		"citizens":
			# Civic crowd + mood dot
			ci.draw_arc(pt.call(11, 8.5), 3.0 * s, 0.0, TAU, 20, color, width, true)
			ci.draw_arc(pt.call(11, 19.5), 5.6 * s, PI * 1.12, PI * 1.88, 18, color, width, true)
			ci.draw_arc(pt.call(5.2, 10.5), 2.1 * s, 0.0, TAU, 16, Color(color, 0.72), width * 0.8, true)
			ci.draw_circle(pt.call(18.5, 7.0), 2.6 * s, accent)

		"biodome":
			# Water drop + leaf reserve
			poly.call([[12, 3.8], [17.5, 12.5], [16.5, 17.2], [12, 20.0], [7.5, 17.2], [6.5, 12.5]], primary_fill)
			line.call([[12, 3.8], [17.2, 12.2], [16.8, 16.5], [14.5, 19.2], [12, 20.0], [9.5, 19.2], [7.2, 16.5], [6.8, 12.2], [12, 3.8]], color, width)
			line.call([[12, 18.2], [12, 10.5]], accent, width * 0.9)
			line.call([[12, 14.5], [15.0, 12.5]], accent, width * 0.85)

		"power":
			# Lightning bolt / field coil
			poly.call([[13.5, 3.2], [6.5, 13.0], [11.8, 13.0], [10.5, 20.8], [17.5, 11.0], [12.2, 11.0]], soft_fill)
			line.call([[13.5, 3.2], [6.5, 13.0], [11.8, 13.0], [10.5, 20.8], [17.5, 11.0], [12.2, 11.0], [13.5, 3.2]], accent, width)

		"compute":
			# 3-node quantum lattice triangle
			line.call([[12, 5.2], [5.8, 17.5], [18.2, 17.5], [12, 5.2]], color, width * 0.9)
			ci.draw_circle(pt.call(12, 5.2), 2.4 * s, accent)
			ci.draw_circle(pt.call(5.8, 17.5), 2.2 * s, color)
			ci.draw_circle(pt.call(18.2, 17.5), 2.2 * s, color)
			ci.draw_circle(pt.call(12, 13.4), 1.4 * s, accent)

		"earth_link":
			# Sol globe + laser optical beam
			ci.draw_arc(pt.call(9.5, 13.0), 5.6 * s, 0.0, TAU, 24, color, width, true)
			line.call([[4.2, 13.0], [14.8, 13.0]], Color(color, 0.7), width * 0.75)
			ci.draw_arc(pt.call(9.5, 13.0), 3.0 * s, -PI * 0.48, PI * 0.48, 14, Color(color, 0.7), width * 0.75, true)
			line.call([[14.2, 9.2], [20.5, 4.5]], accent, width * 1.05)
			ci.draw_circle(pt.call(20.5, 4.5), 1.4 * s, accent)

		"spire_speak":
			# Spire aurora diamond + inner glow
			poly.call([[12, 3.0], [19.5, 12.0], [12, 21.0], [4.5, 12.0]], soft_fill)
			line.call([[12, 3.0], [19.5, 12.0], [12, 21.0], [4.5, 12.0], [12, 3.0]], accent, width)
			line.call([[12, 6.8], [15.8, 12.0], [12, 17.2], [8.2, 12.0], [12, 6.8]], color, width * 0.85)
			ci.draw_circle(pt.call(12, 12), 1.5 * s, accent)

		"minimize":
			# Clean horizontal bar (-)
			line.call([[5.5, 12.5], [18.5, 12.5]], color, width * 1.15)

		"restore":
			# Clean framed window square
			poly.call([[5.5, 6.5], [18.5, 6.5], [18.5, 18.0], [5.5, 18.0]], primary_fill)
			line.call([[5.5, 6.5], [18.5, 6.5], [18.5, 18.0], [5.5, 18.0], [5.5, 6.5]], color, width)
			line.call([[5.5, 9.8], [18.5, 9.8]], accent, width * 0.9)

		"info":
			# Diegetic circle + 'i'
			ci.draw_arc(pt.call(12, 12), 8.6 * s, 0.0, TAU, 28, color, width * 0.95, true)
			ci.draw_circle(pt.call(12, 7.6), 1.35 * s, accent)
			line.call([[12, 10.6], [12, 16.8]], accent, width * 1.05)

		"help":
			# Diegetic circle + '?'
			ci.draw_arc(pt.call(12, 12), 8.6 * s, 0.0, TAU, 28, color, width * 0.95, true)
			ci.draw_arc(pt.call(12, 9.2), 2.7 * s, PI * 0.95, PI * 2.18, 16, accent, width, true)
			line.call([[14.1, 10.8], [12, 12.8], [12, 14.3]], accent, width)
			ci.draw_circle(pt.call(12, 17.0), 1.2 * s, accent)

		"centre":
			# Crosshair reticle on ship
			ci.draw_arc(pt.call(12, 12), 5.6 * s, 0.0, TAU, 24, color, width * 0.95, true)
			line.call([[12, 3.0], [12, 7.2]], accent, width)
			line.call([[12, 16.8], [12, 21.0]], accent, width)
			line.call([[3.0, 12], [7.2, 12]], accent, width)
			line.call([[16.8, 12], [21.0, 12]], accent, width)
			ci.draw_circle(pt.call(12, 12), 1.5 * s, accent)

		"fit":
			# 4 corner framing brackets around route
			line.call([[4.5, 8.5], [4.5, 4.5], [8.5, 4.5]], color, width)
			line.call([[15.5, 4.5], [19.5, 4.5], [19.5, 8.5]], color, width)
			line.call([[4.5, 15.5], [4.5, 19.5], [8.5, 19.5]], color, width)
			line.call([[15.5, 19.5], [19.5, 19.5], [19.5, 15.5]], color, width)
			line.call([[8.5, 15.5], [15.5, 8.5]], accent, width)

		"zoom_in":
			ci.draw_arc(pt.call(10.5, 10.5), 6.0 * s, 0.0, TAU, 24, color, width, true)
			line.call([[15.0, 15.0], [20.0, 20.0]], color, width * 1.1)
			line.call([[10.5, 7.5], [10.5, 13.5]], accent, width)
			line.call([[7.5, 10.5], [13.5, 10.5]], accent, width)

		"zoom_out":
			ci.draw_arc(pt.call(10.5, 10.5), 6.0 * s, 0.0, TAU, 24, color, width, true)
			line.call([[15.0, 15.0], [20.0, 20.0]], color, width * 1.1)
			line.call([[7.5, 10.5], [13.5, 10.5]], accent, width)

		"inspect":
			# Eye / spectral aperture
			ci.draw_arc(pt.call(12, 15.5), 9.2 * s, PI * 1.2, PI * 1.8, 20, color, width, true)
			ci.draw_arc(pt.call(12, 8.5), 9.2 * s, PI * 0.2, PI * 0.8, 20, color, width, true)
			ci.draw_arc(pt.call(12, 12), 2.8 * s, 0.0, TAU, 18, accent, width, true)
			ci.draw_circle(pt.call(12, 12), 1.1 * s, accent)

		"reason":
			# Reason card dossier with star seal
			line.call([[5.5, 4.0], [18.5, 4.0], [18.5, 20.0], [5.5, 20.0], [5.5, 4.0]], color, width * 0.95)
			line.call([[8.5, 9.0], [15.5, 9.0]], accent, width * 0.9)
			line.call([[8.5, 13.0], [15.5, 13.0]], color, width * 0.85)
			line.call([[8.5, 16.5], [13.0, 16.5]], color, width * 0.85)

		"sky_context":
			# Celestial grid / Euclid survey frame
			ci.draw_arc(pt.call(12, 12), 8.2 * s, 0.0, TAU, 28, color, width * 0.9, true)
			line.call([[3.8, 12.0], [20.2, 12.0]], Color(color, 0.65), width * 0.75)
			line.call([[12.0, 3.8], [12.0, 20.2]], Color(color, 0.65), width * 0.75)
			ci.draw_circle(pt.call(15.5, 8.5), 1.6 * s, accent)
			ci.draw_circle(pt.call(8.2, 15.0), 1.2 * s, accent)

		"home":
			# Sol emblem (sun circle + rays)
			ci.draw_circle(pt.call(12, 12), 3.2 * s, accent)
			ci.draw_arc(pt.call(12, 12), 6.2 * s, 0.0, TAU, 24, color, width * 0.9, true)
			for i in 4:
				var a := i * PI * 0.5
				line.call([[12.0 + cos(a) * 7.2, 12.0 + sin(a) * 7.2], [12.0 + cos(a) * 10.0, 12.0 + sin(a) * 10.0]], accent, width * 0.85)

		"launch":
			# Bold starbow launch chevron
			poly.call([[5.0, 5.0], [19.5, 12.0], [5.0, 19.0], [8.8, 12.0]], soft_fill)
			line.call([[5.0, 5.0], [19.5, 12.0], [5.0, 19.0], [8.8, 12.0], [5.0, 5.0]], accent, width * 1.1)

		_:
			ci.draw_arc(pt.call(12, 12), 7.0 * s, 0.0, TAU, 24, color, width, true)
			ci.draw_circle(pt.call(12, 12), 2.0 * s, accent)


## Drawn vector glyph control that never steals mouse events from its host button.
class Glyph extends Control:
	var icon := "telescope"
	var color := StapledonTheme.CREAM
	var accent := StapledonTheme.OCHRE_LIGHT
	var line_width := 1.9

	func _init(p_icon := "telescope", min_size := Vector2(24, 24), p_color := StapledonTheme.CREAM, p_accent := StapledonTheme.OCHRE_LIGHT) -> void:
		name = "Icon_" + p_icon
		icon = p_icon
		color = p_color
		accent = p_accent
		custom_minimum_size = min_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_icon(p_icon: String) -> void:
		if icon != p_icon:
			icon = p_icon
			queue_redraw()

	func set_colors(p_color: Color, p_accent: Color) -> void:
		if color != p_color or accent != p_accent:
			color = p_color
			accent = p_accent
			queue_redraw()

	func _draw() -> void:
		ConsoleIcons.draw(self, icon, Rect2(Vector2.ZERO, size), color, accent, line_width)


## Lightweight diegetic hover popup card (HUDCard on a high CanvasLayer, MOUSE_FILTER_IGNORE).
## Appears immediately on mouse_entered over any bound icon button or resource pill.
class ConsoleHoverPopup extends PanelContainer:
	var title_label := Label.new()
	var hotkey_label := Label.new()
	var desc_label := Label.new()
	var active_owner: Control = null

	func _init() -> void:
		name = "ConsoleHoverPopup"
		theme = StapledonTheme.theme()
		theme_type_variation = "HUDCard"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		z_index = 100

		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 3)
		add_child(box)

		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 8)
		box.add_child(head)

		title_label.name = "PopupTitle"
		title_label.theme_type_variation = "HUDCardTitle"
		title_label.add_theme_font_size_override("font_size", 13)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(title_label)

		hotkey_label.name = "PopupHotkey"
		hotkey_label.theme_type_variation = "HUDAccent"
		hotkey_label.add_theme_font_size_override("font_size", 12)
		hotkey_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(hotkey_label)

		desc_label.name = "PopupDesc"
		desc_label.theme_type_variation = "HUDLabel"
		desc_label.add_theme_font_size_override("font_size", 12)
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.custom_minimum_size = Vector2(260.0, 0.0)
		desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(desc_label)

	func show_for(target: Control, title: String, hotkey := "", desc := "") -> void:
		if target == null or not is_instance_valid(target):
			return
		active_owner = target
		title_label.text = title
		var hk := hotkey.strip_edges()
		hotkey_label.text = ("[%s]" % hk) if not hk.is_empty() and not hk.begins_with("[") else hk
		hotkey_label.visible = not hk.is_empty()
		desc_label.text = desc
		desc_label.visible = not desc.is_empty()
		custom_minimum_size = Vector2(220.0 if desc.is_empty() else 284.0, 0.0)
		reset_size()
		var vp_size := Vector2(1280.0, 720.0)
		var vp := target.get_viewport()
		if vp != null:
			var vr := vp.get_visible_rect().size
			if vr.x > 0.0 and vr.y > 0.0:
				vp_size = vr
		var tr := target.get_global_rect()
		var psz := size
		if psz.x < 40.0:
			psz = get_combined_minimum_size()
		var px := clampf(tr.position.x + (tr.size.x - psz.x) * 0.5, 8.0, maxf(8.0, vp_size.x - psz.x - 8.0))
		# Prefer placing above controls near the bottom edge, below controls near the top edge.
		var py := tr.position.y - psz.y - 8.0
		if py < 8.0:
			py = tr.end.y + 8.0
		py = clampf(py, 8.0, maxf(8.0, vp_size.y - psz.y - 8.0))
		position = Vector2(px, py)
		visible = true
		move_to_front()

	func hide_for(target: Control = null) -> void:
		if target == null or active_owner == target:
			visible = false
			active_owner = null


const _POPUP_LAYER_NAME := "ConsoleHoverPopupLayer"


static func hover_popup_for(node: Node, create := true) -> ConsoleHoverPopup:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return null
	var host: Node = node.get_window()
	if host == null:
		host = node.get_tree().root if node.get_tree() != null else null
	if host == null:
		return null
	var layer := host.get_node_or_null(_POPUP_LAYER_NAME) as CanvasLayer
	if layer == null:
		if not create:
			return null
		layer = CanvasLayer.new()
		layer.name = _POPUP_LAYER_NAME
		layer.layer = 95
		host.add_child(layer)
	var pop := layer.get_node_or_null("ConsoleHoverPopup") as ConsoleHoverPopup
	if pop == null:
		if not create:
			return null
		pop = ConsoleHoverPopup.new()
		layer.add_child(pop)
	return pop


static func bind_hover(target: Control, title_or_fn: Variant, hotkey := "", desc_or_fn: Variant = "") -> void:
	if target == null:
		return
	var resolve := func() -> Dictionary:
		var t := str(title_or_fn.call()) if title_or_fn is Callable else str(title_or_fn)
		var d := str(desc_or_fn.call()) if desc_or_fn is Callable else str(desc_or_fn)
		return {"title": t, "hotkey": hotkey, "desc": d}
	var init_info: Dictionary = resolve.call()
	var tip_head := str(init_info.title)
	if not hotkey.is_empty():
		tip_head += " [%s]" % hotkey.trim_prefix("[").trim_suffix("]")
	if not str(init_info.desc).is_empty():
		target.tooltip_text = "%s — %s" % [tip_head, str(init_info.desc)]
	else:
		target.tooltip_text = tip_head
	target.set_meta("_hover_resolver", resolve)
	if not target.has_meta("_hover_bound"):
		target.set_meta("_hover_bound", true)
		target.mouse_entered.connect(func() -> void:
			if not is_instance_valid(target) or not target.is_inside_tree():
				return
			var res_fn: Variant = target.get_meta("_hover_resolver", null)
			if not (res_fn is Callable):
				return
			var info: Dictionary = (res_fn as Callable).call()
			var pop := ConsoleIcons.hover_popup_for(target)
			if pop != null:
				pop.show_for(target, str(info.title), str(info.hotkey), str(info.desc)))
		target.mouse_exited.connect(func() -> void:
			if not is_instance_valid(target):
				return
			var pop := ConsoleIcons.hover_popup_for(target, false)
			if pop != null:
				pop.hide_for(target))
		target.hidden.connect(func() -> void:
			if not is_instance_valid(target):
				return
			var pop := ConsoleIcons.hover_popup_for(target, false)
			if pop != null:
				pop.hide_for(target))
		target.tree_exiting.connect(func() -> void:
			if not is_instance_valid(target):
				return
			var pop := ConsoleIcons.hover_popup_for(target, false)
			if pop != null:
				pop.hide_for(target))
