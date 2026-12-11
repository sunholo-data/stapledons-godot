extends SceneTree
## Wave 15 Slice G: Standalone SceneTree unit test for ui/mini_star_map.gd.
## Verifies:
##   1. StapledonTheme HUDPanel styling, zero DisplayBinding.audit violations;
##   2. Bottom-right corner positioning with 0.0 px overlap against centered 460 px
##      StrategyDock and bottom-left ConsoleDispatchTicker at 1280x720 and 960x540;
##   3. World hydration (ship.pos, float64 origin + (x - x0) * heading, escape_controller,
##      journey.plan target route, earth.in_beam Sol cone);
##   4. RangeButton cycle (15 ly -> 60 ly -> 326 ly -> Auto, including 1,300 ly Auto framing)
##      and mouse-wheel zoom over RadarCanvas;
##   5. CollapseButton collapse/expand toggle into slim bottom-right pill;
##   6. Hover tooltip formatting and RadarCanvas click emitting star_chart_requested(star_id);
##   7. Visibility gating (should_show) for recording, sky_only, benchmark, command,
##      crossing_review, navigation_window, focused consoles, and strategy_mode.

const MiniStarMapScript := preload("res://ui/mini_star_map.gd")

var passes := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


class MockBenchmark extends RefCounted:
	var running := false


class MockEscapeController extends RefCounted:
	var active := true
	var emergence_ly := 3.995
	var escape_phase := "relativistic_return"
	var act2_elapsed_s := 30.0
	var _e1 := PackedFloat64Array([0.0, -0.6, -0.8])

	func is_active() -> bool:
		return active


class MockJourneyMap extends Node:
	var selected_id := ""
	var framed_idx := -1

	func select_by_id(sid: String) -> bool:
		selected_id = sid
		return true

	func index_of(sid: String) -> int:
		return 7 if not sid.is_empty() else -1

	func frame_star(idx: int) -> void:
		framed_idx = idx


class MockStrategyDock extends RefCounted:
	var triggered: Array[String] = []

	func trigger(id: String) -> bool:
		triggered.append(id)
		return true


class MockDemo extends Node:
	var setup_options: Dictionary = {}
	var sky_only := false
	var benchmark := MockBenchmark.new()
	var crossing_review: Control = Control.new()
	var navigation_window: Control = Control.new()
	var ship_hud: Control = Control.new()
	var journey_map := MockJourneyMap.new()
	var sky_world: Dictionary = {}
	var escape_controller: Object = null

	func _init() -> void:
		crossing_review.visible = false
		navigation_window.visible = false
		ship_hud.size = Vector2(1280.0, 720.0)
		add_child(crossing_review)
		add_child(navigation_window)
		add_child(ship_hud)
		add_child(journey_map)


class MockConsoles extends Node:
	var strategy_mode := true
	var focused := ""
	var command: Control = Control.new()
	var demo: Node = null
	var strategy_dock := MockStrategyDock.new()

	func _init() -> void:
		command.visible = false
		add_child(command)


func _overlap_area(a: Rect2, b: Rect2) -> float:
	if not a.intersects(b):
		return 0.0
	var inter := a.intersection(b)
	return inter.size.x * inter.size.y


func _run() -> void:
	await test_mount_theme_audit_and_layout()
	await test_hydration_and_range_cycle()
	await test_collapse_and_canvas_interaction()
	await test_visibility_rules()
	print("mini-star-map: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_mount_theme_audit_and_layout() -> void:
	StapledonTheme.install(root)
	var mini: MiniStarMap = MiniStarMapScript.new(null)
	root.add_child(mini)
	mini.visible = true
	await process_frame

	check("MiniStarMap mounts cleanly as PanelContainer with HUDPanel theme_type_variation",
		mini.name == "MiniStarMap" and mini is PanelContainer and mini.theme_type_variation == "HUDPanel")
	check("MiniStarMap loads canonical nearby stars catalog (>= 14 stars)",
		mini.named_stars().size() >= 14)

	var audit_bad := DisplayBinding.audit(mini)
	check("DisplayBinding.audit(mini) has zero violations (got %d)" % audit_bad.size(),
		audit_bad.is_empty())

	for vp: Vector2 in [Vector2(1280.0, 720.0), Vector2(960.0, 540.0)]:
		mini.set_collapsed(false)
		mini.layout_for(vp)
		await process_frame
		var mini_rect := Rect2(mini.position, mini.size)
		var dock_rect := Rect2(Vector2((vp.x - 460.0) * 0.5, vp.y - 54.0 - 6.0), Vector2(460.0, 54.0))
		var ticker_rect := Rect2(Vector2(14.0, vp.y - 54.0 - 34.0), Vector2(220.0, 34.0))
		var ov_dock := _overlap_area(mini_rect, dock_rect)
		var ov_ticker := _overlap_area(mini_rect, ticker_rect)
		var in_bounds := mini_rect.position.x >= 0.0 and mini_rect.position.y >= 0.0 \
			and mini_rect.end.x <= vp.x + 0.5 and mini_rect.end.y <= vp.y + 0.5
		var near_bottom_right := absf(mini_rect.end.x - (vp.x - MiniStarMap.EDGE_MARGIN)) <= 1.0 \
			and absf(mini_rect.end.y - (vp.y - MiniStarMap.EDGE_MARGIN)) <= 1.0
		check("Bottom-right layout at %dx%d has 0.0 px overlap with 460px StrategyDock & bottom-left ticker (rect=%s)" % [int(vp.x), int(vp.y), str(mini_rect)],
			ov_dock == 0.0 and ov_ticker == 0.0 and in_bounds and near_bottom_right)

	mini.queue_free()
	await process_frame


func test_hydration_and_range_cycle() -> void:
	var mini: MiniStarMap = MiniStarMapScript.new(null)
	root.add_child(mini)
	mini.visible = true
	await process_frame

	# 1. Hydrate from world with explicit ship.pos, journey.plan target, and earth.in_beam.
	var mock_world := {
		"ship": {
			"pos": {"x": 1.5, "y": -2.0, "z": 0.25},
			"heading": {"x": 0.6, "y": -0.8, "z": 0.0},
			"phase": "cruising",
		},
		"journey": {
			"state": "committed",
			"plan": {
				"departure": {"x": 0.0, "y": 0.0, "z": 0.0},
				"target": {
					"id": "Gaia DR3 5853498713190525696",
					"name": "Proxima Centauri",
					"pos": {"x": 2.944214, "y": -3.056768, "z": -0.142107},
				},
			},
		},
		"earth": {
			"in_beam": true,
			"beam": {"port": {"x": 2.944214, "y": -3.056768, "z": -0.142107}},
		},
	}
	mini.hydrate_from_world(mock_world)
	check("hydrate_from_world updates ship galactic coords, route target, committed flag, and Sol optical beam",
		absf(mini.ship_gal_x - 1.5) < 1e-6 and absf(mini.ship_gal_y - (-2.0)) < 1e-6 and absf(mini.ship_gal_z - 0.25) < 1e-6
		and mini.has_route and mini.route_committed and mini.route_target_name == "Proxima Centauri"
		and mini.sol_beam_active)

	# 2. Hydrate from float64 origin + (x - x0) * heading formula (no ship.pos).
	var origin_world := {
		"ship": {
			"origin": {"x": 10.0, "y": 5.0, "z": -2.0},
			"x0": 1.0,
			"x": 5.0,
			"heading": {"x": 1.0, "y": 0.0, "z": 0.0},
			"phase": "boosting",
		},
	}
	mini.hydrate_from_world(origin_world)
	check("hydrate_from_world supports float64 origin + (x - x0) * heading",
		absf(mini.ship_gal_x - 14.0) < 1e-6 and absf(mini.ship_gal_y - 5.0) < 1e-6 and absf(mini.ship_gal_z - (-2.0)) < 1e-6)

	# 3. Hydrate from Stage-1 Kerr -> Sol escape_controller.
	var ec := MockEscapeController.new()
	mini.hydrate_from_world({}, ec)
	check("hydrate_from_world tracks Stage-1 Kerr->Sol escape return toward Sol",
		mini.escape_active and mini.ship_dist_from_sol_ly() > 1.0 and mini.ship_dist_from_sol_ly() < 4.0
		and mini.has_route and mini.route_target_id == "sol")

	# 4. Cycle RangeButton: 15 ly -> 60 ly -> 326 ly -> Auto -> 15 ly.
	var labels_seen: Array[String] = [mini.range_button.text]
	for _i in 4:
		mini.range_button.pressed.emit()
		labels_seen.append(mini.range_button.text)
	check("RangeButton cycles cleanly through 15 ly / 60 ly / 326 ly / Auto / 15 ly",
		labels_seen == ["15 ly", "60 ly", "326 ly", "Auto", "15 ly"])

	# 5. Auto range framing: local Proxima hop (4.25 ly -> 15 ly floor) and epic 1,300 ly route (-> 1,755 ly).
	mini.set_range_index(3) # Auto
	mini.hydrate_from_world(mock_world)
	check("Auto range keeps 15 ly floor on local Proxima hop (got %.2f ly)" % mini.effective_radius_ly(),
		absf(mini.effective_radius_ly() - 15.0) < 1e-3)

	var epic_world := {
		"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}},
		"journey": {
			"state": "planned",
			"plan": {
				"target": {
					"id": "syn1:epic",
					"name": "Far Sector",
					"pos": {"x": 1300.0, "y": 0.0, "z": 0.0},
				},
			},
		},
	}
	mini.hydrate_from_world(epic_world)
	check("Auto range frames 1,300 ly epic route at 1.35x = 1,755 ly (got %.1f ly)" % mini.effective_radius_ly(),
		absf(mini.effective_radius_ly() - 1755.0) < 1.0)

	# 6. Mouse wheel over RadarCanvas steps range.
	mini.set_range_index(0) # 15 ly
	var wheel_down := InputEventMouseButton.new()
	wheel_down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_down.pressed = true
	mini.radar_canvas._gui_input(wheel_down)
	check("Mouse wheel down steps range from 15 ly to 60 ly", mini.range_button.text == "60 ly")
	var wheel_up := InputEventMouseButton.new()
	wheel_up.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_up.pressed = true
	mini.radar_canvas._gui_input(wheel_up)
	check("Mouse wheel up steps range back to 15 ly", mini.range_button.text == "15 ly")

	# Re-verify DisplayBinding.audit after dynamic updates.
	check("DisplayBinding.audit remains 0 violations after hydration & range cycling",
		DisplayBinding.audit(mini).is_empty())

	mini.queue_free()
	await process_frame


func test_collapse_and_canvas_interaction() -> void:
	var consoles := MockConsoles.new()
	var demo := MockDemo.new()
	consoles.demo = demo
	root.add_child(demo)
	root.add_child(consoles)

	var mini: MiniStarMap = MiniStarMapScript.new(consoles)
	root.add_child(mini)
	mini.advance(0.016)
	await process_frame

	# 1. Collapse & expand toggle.
	var expanded_h := mini.size.y
	mini.collapse_button.pressed.emit()
	await process_frame
	check("CollapseButton collapses to slim bottom-right pill with RadarCanvas hidden",
		mini.collapsed and not mini.radar_canvas.visible and not mini.range_button.visible
		and mini.collapse_button.text == "▴" and mini.size.y < expanded_h)

	mini.collapse_button.pressed.emit()
	await process_frame
	check("CollapseButton expands back to full Star Radar",
		not mini.collapsed and mini.radar_canvas.visible and mini.range_button.visible
		and mini.collapse_button.text == "▾" and mini.size.y >= MiniStarMap.EXPANDED_SIZE.y - 1.0)

	# 2. Hovering & clicking a projected star on RadarCanvas.
	mini.set_range_index(0) # 15 ly: Proxima Centauri (4.25 ly) is right inside the dial
	mini.hydrate_from_world({"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}}})
	mini.radar_canvas.queue_redraw()
	await process_frame

	var prox_hit := {}
	for h: Dictionary in mini.radar_canvas._projected_hits:
		if str(h.get("id", "")) == "Gaia DR3 5853498713190525696":
			prox_hit = h
			break
	check("Proxima Centauri is projected on RadarCanvas at 15 ly zoom", not prox_hit.is_empty())

	var emitted_ids: Array[String] = []
	mini.star_chart_requested.connect(func(sid: String) -> void: emitted_ids.append(sid))

	if not prox_hit.is_empty():
		var pt := prox_hit["pt"] as Vector2
		var motion := InputEventMouseMotion.new()
		motion.position = pt
		mini.radar_canvas._gui_input(motion)
		check("Hovering star dot updates tooltip_text with name, ly distance & [M] hint (got: %s)" % mini.radar_canvas.tooltip_text,
			mini.radar_canvas.tooltip_text.contains("Proxima Centauri")
			and mini.radar_canvas.tooltip_text.contains("ly")
			and mini.radar_canvas.tooltip_text.contains("[M]"))

		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = pt
		mini.radar_canvas._gui_input(click)
		check("Left-clicking star dot emits star_chart_requested(star_id) and triggers Star Chart + selection",
			emitted_ids.size() == 1 and emitted_ids[0] == "Gaia DR3 5853498713190525696"
			and consoles.strategy_dock.triggered.has("navigation")
			and demo.journey_map.selected_id == "Gaia DR3 5853498713190525696"
			and demo.journey_map.framed_idx == 7)

	# Clicking empty corner of RadarCanvas emits star_chart_requested("").
	var empty_click := InputEventMouseButton.new()
	empty_click.button_index = MOUSE_BUTTON_LEFT
	empty_click.pressed = true
	empty_click.position = Vector2(2.0, 2.0)
	mini.radar_canvas._gui_input(empty_click)
	check("Left-clicking empty radar area emits star_chart_requested(\"\")",
		emitted_ids.size() == 2 and emitted_ids[1] == "")

	mini.queue_free()
	consoles.queue_free()
	demo.queue_free()
	await process_frame


func test_visibility_rules() -> void:
	var consoles := MockConsoles.new()
	var demo := MockDemo.new()
	consoles.demo = demo
	root.add_child(demo)
	root.add_child(consoles)

	var mini: MiniStarMap = MiniStarMapScript.new(consoles)
	root.add_child(mini)
	await process_frame

	check("should_show() is true in clean strategy mode on Bridge", mini.should_show())

	consoles.strategy_mode = false
	check("should_show() is false when strategy_mode is false", not mini.should_show())
	consoles.strategy_mode = true

	demo.setup_options = {"record": "renders/audit.json"}
	check("should_show() is false during setup_options.record capture (display-audit safety)", not mini.should_show())
	demo.setup_options = {}

	demo.sky_only = true
	check("should_show() is false when sky_only is true", not mini.should_show())
	demo.sky_only = false

	demo.benchmark.running = true
	check("should_show() is false when benchmark.running is true", not mini.should_show())
	demo.benchmark.running = false

	consoles.command.visible = true
	check("should_show() is false when CaptainCommand is visible", not mini.should_show())
	consoles.command.visible = false

	demo.crossing_review.visible = true
	check("should_show() is false when crossing_review is visible", not mini.should_show())
	demo.crossing_review.visible = false

	demo.navigation_window.visible = true
	check("should_show() is false when full 3D Star Chart (navigation_window) is open", not mini.should_show())
	demo.navigation_window.visible = false

	consoles.focused = "crew"
	check("should_show() is false when a full-width console panel is focused", not mini.should_show())
	consoles.focused = ""

	check("should_show() returns true once all blocking overlays close", mini.should_show())

	mini.queue_free()
	consoles.queue_free()
	demo.queue_free()
	await process_frame
