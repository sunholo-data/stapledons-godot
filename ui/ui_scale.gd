class_name UiScale
extends RefCounted
## HiDPI window setup and the runtime UI zoom (review-build polish after
## v0.3.1-m2-journey: "very small for my screen" on a Retina MacBook).
##
## project.godot stretches canvas items (aspect expand) from the 960x540 base,
## so the panel and HUD scale with the window while the 3D view renders at the
## window's full pixel size. On a HiDPI screen the window opens at
## base x DisplayServer.screen_get_scale() (fitted to the screen), so the UI
## comes up at the screen's scale. Cmd/Ctrl + / - / 0 then multiplies the
## window's content_scale_factor within [MIN, MAX].
##
## Captures and goldens (--capture, --map-capture, --golden) keep the old
## unstretched 1:1 window with factor 1.0, so their PNGs and pixel maths do
## not change.

const MIN := 0.50
const MAX := 3.0
const STEP := 0.25
const PRESETS: Array[Dictionary] = [
	{"id": "auto", "factor": 0.0, "label": "Auto Laptop Fit (75% on HiDPI)"},
	{"id": "compact", "factor": 0.60, "label": "Compact Laptop (60% · Smallest text)"},
	{"id": "laptop", "factor": 0.75, "label": "Laptop Default (75% · Crisp 720p)"},
	{"id": "balanced", "factor": 0.88, "label": "Balanced (88%)"},
	{"id": "standard", "factor": 1.00, "label": "Large (100% · 540p)"},
	{"id": "xlarge", "factor": 1.25, "label": "Extra Large (125%)"},
]

static var settings_dir: String = ""


## Default UI scale factor for interactive windows: 0.75 on HiDPI screens (gives a crisp 720p
## logical canvas on Retina laptops), 1.0 on standard displays and headless runs.
static func default_factor_for_window(win: Window) -> float:
	if DisplayServer.get_name() != "headless" and win != null and DisplayServer.screen_get_scale(win.current_screen) > 1.0:
		return 0.75
	return 1.0


## Resolve, clamp, apply to `win`, and optionally persist to `<settings_dir>/settings.cfg`.
## Passing factor <= 0.0 resolves via default_factor_for_window(win) and saves 0.0 (Auto).
static func apply_factor(win: Window, factor: float, persist: bool = false) -> float:
	var resolved := default_factor_for_window(win) if factor <= 0.0 else factor
	resolved = clampf(resolved, MIN, MAX)
	if win != null:
		win.content_scale_factor = resolved
	if persist and not settings_dir.is_empty():
		var gs := GameSettings.new()
		gs.dir = settings_dir
		gs.load_settings()
		gs.set_ui_scale(0.0 if factor <= 0.0 else resolved)
		gs.save_settings()
	return resolved


## The factor after a UI-zoom key: + / = grows by STEP, - shrinks, 0 resets
## to 1.0; clamped to [MIN, MAX]. Any other key leaves it unchanged.
static func step(factor: float, keycode: Key) -> float:
	match keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			return clampf(factor + STEP, MIN, MAX)
		KEY_MINUS, KEY_KP_SUBTRACT:
			return clampf(factor - STEP, MIN, MAX)
		KEY_0, KEY_KP_0:
			return 1.0
	return factor


## A pressed Cmd/Ctrl + / = / - / 0 (keypad too).
static func is_zoom_event(event: InputEvent) -> bool:
	var k := event as InputEventKey
	if k == null or not k.pressed or not (k.is_command_or_control_pressed() or k.ctrl_pressed or k.meta_pressed):
		return false
	return k.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT, KEY_0, KEY_KP_0]


## Apply a UI-zoom key to the window and persist when settings_dir is configured;
## true if the event was a zoom key.
static func handle(win: Window, event: InputEvent) -> bool:
	if not is_zoom_event(event):
		return false
	var next := step(win.content_scale_factor, (event as InputEventKey).keycode)
	apply_factor(win, next, not settings_dir.is_empty())
	return true


## The window size for a HiDPI screen: base x scale, shrunk (aspect kept) to
## 90% of the usable screen area.
static func fitted_size(base: Vector2i, scale: float, usable: Vector2i) -> Vector2i:
	var want := Vector2(base) * maxf(scale, 1.0)
	var fit := minf(1.0, minf(usable.x * 0.9 / want.x, usable.y * 0.9 / want.y))
	return Vector2i((want * fit).round())


## Startup: `fixed` (captures, goldens) pins the old 1:1 unstretched window;
## headless runs keep 1.0 so test viewports stay unchanged; interactive desktop
## runs grow HiDPI windows and apply saved_scale (or default_factor_for_window).
static func configure(win: Window, fixed: bool, saved_scale: float = 0.0) -> void:
	if win == null:
		return
	win.content_scale_factor = 1.0
	if fixed:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		return
	if DisplayServer.get_name() == "headless":
		return
	var screen := win.current_screen
	var scale := DisplayServer.screen_get_scale(screen)
	if scale > 1.0 and win.mode == Window.MODE_WINDOWED:
		var want := fitted_size(win.content_scale_size, scale, DisplayServer.screen_get_usable_rect(screen).size)
		if win.size.x < want.x and win.size.y < want.y:
			win.size = want
			win.move_to_center()
	win.content_scale_factor = clampf(saved_scale, MIN, MAX) if saved_scale >= MIN else default_factor_for_window(win)
