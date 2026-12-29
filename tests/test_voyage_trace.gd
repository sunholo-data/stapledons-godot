extends SceneTree
## The 85 ms delay comes from a real child pipe. Dummy/headless samples
## validate trace behaviour and are never native frame-rate evidence.
const Trace := preload("res://demos/voyage_trace.gd")
const Main := preload("res://main.gd")
const Fake := "res://tests/fixtures/fake_sim.py"
var passed := 0
var failures := 0

func check(label: String, ok: bool) -> void:
	if ok: passed += 1
	else:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check("trace alone keeps the title route", Main.launch_route(Main.launch_args()) == "title")
	var times := [33.3, 50.0, 100.0, 100.1, 21.0, 51.0]
	var hitches := Trace.hitches(times)
	check("strict 33.3 ms cutoff", hitches["33.3"].count == 4 and hitches["33.3"].runs == 2 and hitches["33.3"].longest == 3)
	check("strict 50 ms cutoff", hitches["50"].count == 3 and hitches["50"].runs == 2 and hitches["50"].longest == 2)
	check("strict 100 ms cutoff", hitches["100"].count == 1 and hitches["100"].runs == 1 and hitches["100"].longest == 1)
	var sim := SimBridge.new()
	sim.launch_override = {"bin":"python3", "args":[ProjectSettings.globalize_path(Fake), "slow_step", "", "85"]}
	check("trace off by default", not sim.trace_reply.is_valid())
	if not sim.start() or not sim.new_game(7):
		printerr("FAIL fixture startup ", sim.last_error)
		sim.stop()
		quit(1)
		return
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	demo.setup_options = {"stars":false, "background":false, "sound":false, "ai":false, "sky_state":"rest", "settings_dir":"res://.godot/tmp/voyage-trace-test"}
	root.add_child(demo)
	var trace: Node = demo.get_node_or_null("VoyageTrace")
	check("ship automatically attaches on explicit flag", trace != null)
	check("B frame checks stay local", not demo.frame_check.upload_enabled)
	check("public benchmark unavailable", not demo.ship_hud.dev_box.get_children().any(
		func(child): return child is Button and child.text.contains("uploads public summary") and not child.disabled))
	if trace == null:
		demo.free()
		sim.stop()
		quit(1)
		return
	var chart := Window.new()
	chart.hide()
	demo.navigation_window = chart
	chart.window_input.connect(demo._navigation_input)
	demo.add_child(chart)
	sim.reach = {"meta":{"registry_loaded":false, "registry_sha256":"", "registry_count":0}}
	demo.journey_sim = sim
	for i in 3: await process_frame
	check("tracks new bridge", sim.trace_reply.is_valid())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var field := LineEdit.new()
	demo.add_child(field)
	field.grab_focus()
	trace._input(click)
	field.free()
	trace._input(click)
	# Exercise the exact same signal callback used by native builds.
	demo.toggle_tour_pause()
	trace._submitted()
	demo.toggle_tour_pause()
	chart.window_input.emit(click)
	trace._submitted()
	sim.queue([{"k":"crew_order_probe", "note":"PRIVATE_SENTINEL"}])
	await process_frame
	check("intent accepted", sim.send([], 0.0))
	await process_frame
	await process_frame
	check("refusal is unchanged", sim.last_refused.size() == 1 and sim.world.tick == 1)
	var first_bytes := sim.last_line.to_utf8_buffer().size() + 1
	demo.set_strategy_pace(4.0)
	sim.world.ship.phase = "cruising"
	sim.pipelined = true
	check("pipeline send", sim.send([], 0.0, true))
	await process_frame
	await process_frame
	check("pipeline lands", sim.drain() and sim.world.tick == 2)
	for i in 3: await process_frame
	var summary: Dictionary = trace.report()
	check("headless explicitly marked", summary.local_only and not summary.native)
	check("chart timing starts before shortcuts", summary.get("chart_input_before_shortcuts", false) == true)
	check("no fabricated display dimensions", summary.get("display_changes", -1) == 0 and summary.presentation == null)
	# A native viewport can still have boot dimensions at _ready. The first
	# actual submission establishes the baseline and only resizes count.
	for i in 2:
		trace._presented({"window_size_api_px":[1920,1080], "root_render_target_px":[3840,2160]})
	var display: Dictionary = trace.report().presentation
	check("window separate from stretched texture size", display.get("root_texture_size_api_px", []) == [3840,2160] and not display.has("root_render_target_px"))
	check("first presented size", trace.report().display_changes == 0 and display.window_size_api_px == [1920,1080])
	trace._presented({"window_size_api_px":[1280,720], "root_render_target_px":[1707,960]})
	check("resolution changes are flagged", trace.report().display_changes == 1 and trace.report().presentation.window_size_api_px == [1280,720])
	trace._meta.presentation = null
	trace._meta.display_changes = 0
	check("reach metadata without a registry", summary.get("has_reach_section", false) and not summary.get("has_reach", true))
	check("observed state age and per-phase host cost", summary.phases["rest@1x"].get("state_age", {}).get("samples", 0) > 0 and summary.phases["rest@1x"].get("bridge_busy", {}).get("maximum_ms", 0) >= 80)
	check("headless GPU data is absent", summary.phases["rest@1x"].get("sky_gpu", {}).get("samples", -1) == 0)
	check("hitch context identifies the 85 ms delay", summary.get("slow_frames", []).any(func(f):return f.bridge_ms >= 80.0 and f.phase == "rest"))
	check("startup separate", summary.has("first_process_ms"))
	check("one and four pace", summary.phases.has("rest@1x") and summary.phases.has("cruising@4x"))
	check("per-phase hitches", summary.phases["rest@1x"].get("hitches_over_ms", {}).get("50", {}).get("count", 0) >= 1)
	check("bridge split", summary.bridge.receipt.samples == 2 and summary.bridge.intent_receipt.samples == 1)
	var wait_ms: float = summary.bridge.get("oldest_queue", {}).get("p50_ms", -1)
	check("oldest queued intent through application", wait_ms > 0.0 and is_equal_approx(summary.bridge.queued_receipt.p50_ms, wait_ms + summary.bridge.intent_receipt.p50_ms))
	check("85 ms appears on both receipts", summary.bridge.receipt.p50_ms >= 84.0)
	# Two frames elapsed while the second reply was in flight. They count
	# towards receipt time above, but only the actual drain blocks the host.
	check("frame hitch and exact bridge time", summary.frame_times.maximum_ms >= 84.0 and summary.sim_ms_total >= 84.0 and is_equal_approx(summary.sim_ms_total, sim.send_ms_total))
	check("100% of rows described", trace.frames[0].size() == Trace.FRAME_COLUMNS.size() and trace.replies[0].size() == Trace.REPLY_COLUMNS.size())
	check("presses include chart, exclude text fields", summary.input_to_submit_ms.samples == 2)
	check("observed visual change submission", summary.get("changed_submit_ms", {}).get("samples", 0) == 1)
	check("wire length", summary.bridge.reply_bytes.maximum == maxi(first_bytes, sim.last_line.to_utf8_buffer().size() + 1))
	check("applied both", summary.bridge.apply.samples == 2 and summary.bridge.parse.samples == 2)
	var file: String = trace.base_path
	var deadline := Time.get_ticks_msec() + 2500
	while FileAccess.get_file_as_string(file+".ndjson").count("\n") < 2 and Time.get_ticks_msec() < deadline:
		await process_frame
	check("journal includes frames before closing", FileAccess.get_file_as_string(file+".ndjson").count("\n") >= 2)
	trace.queue_free()
	await process_frame
	check("unsubscribe on exit", not sim.trace_reply.is_valid())
	var journal := FileAccess.get_file_as_string(file+".ndjson")
	var raw := FileAccess.get_file_as_string(file+".json")
	check("no input contents", not (journal + raw).contains("PRIVATE_SENTINEL"))
	var report: Dictionary = JSON.parse_string(raw)
	var n := 0
	var r := 0
	var submissions := 0
	for line in journal.split("\n", false):
		var block: Dictionary = JSON.parse_string(line)
		if block.has("frames"):
			n += block.frames.size()
			r += block.replies.size()
			submissions += block.press_and_submit_ms.size()
	check("checkpoint + exit journals all rows once", report.frames == n and r == 2 and submissions == 2)
	sim.reach = {"meta":{"registry_loaded":true, "registry_sha256":"abc", "registry_count":5}}
	var dry := Trace.new(false)
	demo.add_child(dry)
	check("registry hash and count recorded", dry.report().get("has_reach", false) and dry.report().get("registry_sha256") == "abc" and dry.report().get("registry_count") == 5)
	check("queue heartbeat before command", sim.send([], 0.0, true))
	var before := sim.send_ms_total
	var t0 := Time.get_ticks_usec()
	check("command drains previous reply", sim.send([{"k":"probe"}], 0.0))
	var elapsed_ms := (Time.get_ticks_usec() - t0) / 1000.0
	check("nested drain counted once", sim.send_ms_total - before <= elapsed_ms + 0.01)
	await process_frame
	await process_frame
	check("in-memory use needs no file", dry.base_path.is_empty() and dry.report().frames > 0)
	_check_chart_dispatch(demo, dry)
	sim.crew["holds"] = [{}]
	check("crew hold has separate phase", dry._phase() == "crew_hold")
	sim.crew.erase("holds")
	var bridge: Array = dry.frames[-1].duplicate()
	bridge[1] = 62.0
	bridge[2] = "rest"
	bridge[4] = "bridge"
	var chart_view := bridge.duplicate()
	chart_view[2] = "cruising"
	chart_view[4] = "chart"
	dry.frames = [bridge, chart_view, bridge]
	var split := dry.report()
	check("station summary", split.get("stations", {}).get("chart@4x", {}).get("frame_times", {}).get("samples") == 1)
	check("new run after station and phase switch", split.phases["rest@4x"].hitches_over_ms["50"].runs == 2 and split.hitches_over_ms["50"].runs == 1)
	dry.frames.resize(Trace.FRAME_CAP - 1)
	dry._process(0.0)
	check("frame limit unsubscribes", not dry.is_processing() and not sim.trace_reply.is_valid())
	check("frame limit stops chart input capture", not demo.navigation_input_started.is_connected(dry._press))
	_measure_overhead(demo)
	demo.queue_free()
	await process_frame
	print("voyage-trace: %d passed, %d failures" % [passed, failures])
	quit(0 if failures == 0 else 1)

func _check_chart_dispatch(demo: Node, observer: Node) -> void:
	var chart: Window = demo.navigation_window
	var atlas: GalaxyMap = load("res://ui/galaxy_map.tscn").instantiate()
	atlas.auto_tick = false
	chart.add_child(atlas)
	atlas.set_mode("chart")
	demo.journey_map = atlas
	chart.show()
	# Include work done within the close handler. A separate observer attached
	# to window_input after the handler would miss this delay and all three changes.
	chart.visibility_changed.connect(func(): OS.delay_msec(30), CONNECT_ONE_SHOT)
	var first: int = observer._submit.size()
	for code in [KEY_P, KEY_P, KEY_ESCAPE]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = true
		chart.window_input.emit(key)
		observer._submitted()
		if code == KEY_P and observer._submit.size() == first + 1:
			check("real chart key paused the ship", demo.is_time_paused())
	check("resumed and left the chart", not demo.is_time_paused() and not chart.visible)
	var samples: Array = observer._submit.slice(first)
	check("one submission per chart key", samples.size() == 3)
	check("pause, resume and close each change the view", samples.size() == 3 and samples.all(func(s): return s[2]))
	check("close includes work inside the handler", samples.size() == 3 and samples[2][1] >= 29.0)
	demo.journey_map = null
	atlas.free()

## Alternate identical idle ship updates with/without this observer. Measure its
## callback separately, as host load can outweigh it. No render, I/O or live ticks.
func _measure_overhead(demo: Node) -> void:
	const COUNT := 120
	var samples := []
	for enabled: bool in [false, true, true, false]:
		var observer := Trace.new(false) if enabled else null
		if observer: demo.add_child(observer)
		var observer_us := 0
		var start := Time.get_ticks_usec()
		for i in COUNT:
			demo._process(1.0 / 60.0)
			var t0 := Time.get_ticks_usec()
			if observer: observer._process(1.0 / 60.0)
			observer_us += Time.get_ticks_usec() - t0
		samples.append({"enabled":enabled, "updates":COUNT, "total_us":Time.get_ticks_usec() - start, "observer_us":observer_us})
		if observer: observer.free()
	check("overhead control leaves listener off", not demo.journey_sim.trace_reply.is_valid())
	check("no chart observer remains after teardown", demo.navigation_input_started.get_connections().is_empty())
	print("voyage-trace-overhead: headless idle update, no rendering or disk ", JSON.stringify(samples))
