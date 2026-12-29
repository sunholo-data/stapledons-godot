extends Node
## Opt-in observer of the actual ship. Keep timestamps and counts only.
## Raw NDJSON checkpoints survive a forced exit. The JSON summary is saved
## on a normal exit. Tools can attach new(false) for in-memory sampling.
const Benchmark := preload("res://demos/ship_demo_benchmark.gd")
const ShipReview := preload("res://demos/ship_finish_review.gd")
const OUTPUT := "user://voyage_traces"
const FRAME_CAP := 36000
const FRAME_COLUMNS := ["at_ms", "frame_ms", "phase", "pace", "station", "tick", "ticks", "sim_ms", "sends",
	"late_skips", "in_flight", "state_age_ms", "process_monitor_ms", "sky_gpu_ms", "ship_gpu_ms", "trace_write_ms",
	"flight_age_ms", "sky_cpu_ms", "ship_cpu_ms"]
const REPLY_COLUMNS := ["at_ms", "tick", "intents", "receipt_ms", "reply_bytes", "parse_ms", "apply_ms", "oldest_queue_ms"]
var frames := []
var replies := []
var base_path := ""
var _meta := {}
var _ship: Node
var _sim: SimBridge
var _tick := -1
var _age_from := 0
var _previous_us := 0
var _start_us := 0
var _last_busy := 0.0
var _last_sends := 0
var _last_skips := 0
var _presses := []
var _before_press := []
var _submit := []
var _journal: FileAccess
var _disk := false
var _last_flush := 0
var _written := [0, 0, 0]
var _write_ms := 0.0
var _closed := false
var _measure_display := false

func _init(save_local := true) -> void:
	name = "VoyageTrace"
	_disk = save_local

func _ready() -> void:
	_ship = get_parent()
	_ship.navigation_input_started.connect(_press)
	var native := DisplayServer.get_name() != "headless"
	var hardware := Benchmark.hardware() if native else {"os":OS.get_name(), "renderer":"headless"}
	if native:
		hardware["refresh_hz"] = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
		for vp: Viewport in [_ship.sky, _ship.geometry_view]:
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		_measure_display = true
		get_viewport().size_changed.connect(func(): _measure_display = true)
		RenderingServer.frame_post_draw.connect(_submitted)
	_meta = {"schema":"stapledons.voyage-trace/1", "local_only":true, "native":native,
		"build":Benchmark.build_label(), "hardware":hardware, "frames_limit":FRAME_CAP,
		"presentation":null, "display_changes":0, "session_started_ms":Time.get_ticks_msec(),
		"frame_columns":FRAME_COLUMNS, "reply_columns":REPLY_COLUMNS,
		"input_columns":["at_ms", "submit_ms", "view_changed"],
		"chart_input_before_shortcuts":true,
		"input_metric":"Press to next frame_post_draw, a submission proxy. Chart presses start before shortcut handling. View change means station, pause, pace or camera changed during a single-press frame. No physical input or display timestamps.",
		"late_metric":"Missed poll opportunities. Use frame and receipt timestamps for elapsed time.",
		"receipt_metric":"Write to application of a valid reply, including time between polls. Queue wait covers SimBridge.queue only."}
	_bind(_ship.journey_sim)
	if _disk:
		_open()
	_start_us = Time.get_ticks_usec()
	_age_from = _start_us
	_last_flush = _start_us

func _open() -> void:
	var dir := ProjectSettings.globalize_path(OUTPUT)
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		push_warning("voyage-trace: cannot create local trace directory")
		return
	var id := Time.get_datetime_string_from_system(true).replace(":", "") + "-" + Crypto.new().generate_random_bytes(4).hex_encode()
	base_path = dir.path_join(id)
	_journal = FileAccess.open(base_path + ".ndjson", FileAccess.WRITE)
	if not _journal:
		push_warning("voyage-trace: cannot open local journal")
		return
	_journal.store_line(JSON.stringify(_meta))
	_journal.flush()
	print("voyage-trace: local ", base_path, ".ndjson")

func _bind(sim: SimBridge) -> void:
	if _sim != null and _sim.trace_reply == _receipt:
		_sim.trace_reply = Callable()
	_sim = sim
	_tick = -1
	_last_busy = 0.0
	_last_sends = 0
	_last_skips = 0
	if _sim == null: return
	_sim.trace_reply = _receipt
	_tick = int(_sim.world.get("tick", -1))
	_age_from = Time.get_ticks_usec()
	_last_busy = sim.send_ms_total
	_last_sends = sim.send_count
	_last_skips = sim.late_skips
	_meta["blocking_control"] = sim.blocking_control
	_meta["seed"] = sim.last_seed
	var registry: Dictionary = sim.reach.get("meta", {})
	_meta["has_reach_section"] = not sim.reach.is_empty()
	_meta["has_reach"] = registry.get("registry_loaded", false) == true
	_meta["registry_count"] = int(registry.get("registry_count", 0))
	_meta["registry_sha256"] = str(registry.get("registry_sha256", ""))

func _receipt(tick: int, count: int, sent: int, applied: int, bytes: int, parse_us: int, apply_us: int, queue_us: int) -> void:
	replies.append([(applied - _start_us) / 1000.0, tick, count, (applied - sent) / 1000.0,
		bytes, parse_us / 1000.0, apply_us / 1000.0, queue_us / 1000.0 if queue_us >= 0 else null])
	_age_from = applied

func _input(event: InputEvent) -> void:
	_press(event, get_viewport())

func _press(event: InputEvent, viewport: Viewport) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return
	if not (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton): return
	var focus := viewport.gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	_presses.append(Time.get_ticks_usec())
	_before_press = _view()

func _view() -> Array:
	return [_station(), _ship.is_time_paused(), _ship.strategy_pace_mult, _ship.director.view_id]

func _presented(info: Dictionary) -> void:
	# Measure after a draw. With canvas_items stretch the root texture API
	# can report 3840x2160 for a 1920x1080 window and 1920x1080 readback.
	# Keep both API readings. A trace must never force an image readback.
	info["root_texture_size_api_px"] = info["root_render_target_px"]
	info.erase("root_render_target_px")
	if _meta.presentation != null and _meta.presentation != info:
		_meta.display_changes += 1
	_meta.presentation = info

func _submitted() -> void:
	if _measure_display:
		_presented(ShipReview.presentation(_ship))
		_measure_display = false
	if _presses.is_empty(): return
	var now := Time.get_ticks_usec()
	var changed := _presses.size() == 1 and _before_press != _view()
	for press: int in _presses:
		_submit.append([(press - _start_us) / 1000.0, (now - press) / 1000.0, changed])
	_presses.clear()

func _phase() -> String:
	if _ship.get_meta("painted_levels_pending", false): return "loading"
	if _sim != null and not _sim.crew.get("holds", []).is_empty(): return "crew_hold"
	if _ship.is_time_paused(): return "paused"
	if _ship.escape_controller != null and _ship.escape_controller.is_active(): return "opening"
	if _ship.crossing_review != null and _ship.crossing_review.visible: return "review"
	if _sim == null: return "no_sim"
	return str(_sim.world.get("ship", {}).get("phase", "unknown"))

func _station() -> String:
	if _ship.navigation_window != null and _ship.navigation_window.visible: return "chart"
	if _ship.telescope != null and _ship.telescope.visible: return "telescope"
	if _ship.consoles != null:
		var deck: VoyageEventDeck = _ship.consoles.voyage_event_deck
		if deck != null and deck.is_card_open(): return "dispatch"
		if _ship.consoles.focused != "": return _ship.consoles.focused
	return "bridge" if _ship.active_level == 0 else "commons"

func _render_ms(viewport: Viewport, gpu: bool) -> Variant:
	if not _meta.native: return null
	var rid := viewport.get_viewport_rid()
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(rid) if gpu else RenderingServer.viewport_get_measured_render_time_cpu(rid)
	return ms if ms > 0.0 and is_finite(ms) else null

func _process(_delta: float) -> void:
	if _sim != _ship.journey_sim: _bind(_ship.journey_sim)
	var now := Time.get_ticks_usec()
	var tick := int(_sim.world.get("tick", -1)) if _sim != null else -1
	var busy := _sim.send_ms_total if _sim != null else 0.0
	var sends := _sim.send_count if _sim != null else 0
	var skipped := _sim.late_skips if _sim != null else 0
	var advanced := maxi(0, tick - _tick) if _tick >= 0 else 0
	if _previous_us == 0:
		_meta["first_process_ms"] = now / 1000.0
	else:
		var flight := _sim != null and _sim.in_flight()
		frames.append([(now - _start_us) / 1000.0, (now - _previous_us) / 1000.0, _phase(), _ship.strategy_pace_mult, _station(),
			tick, advanced, busy - _last_busy, sends - _last_sends, skipped - _last_skips, flight,
			(now - _age_from) / 1000.0 if _sim != null else null, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			_render_ms(_ship.sky, true), _render_ms(_ship.geometry_view, true), _write_ms,
			now / 1000.0 - _sim._inflight_at if flight else null, _render_ms(_ship.sky, false), _render_ms(_ship.geometry_view, false)])
	_previous_us = now
	_tick = tick
	_last_busy = busy
	_last_sends = sends
	_last_skips = skipped
	_write_ms = 0.0
	if _journal and now - _last_flush >= 1000000:
		_flush()
		_last_flush = now
	if frames.size() >= FRAME_CAP: _close()

func _flush() -> void:
	var t0 := Time.get_ticks_usec()
	_journal.store_line(JSON.stringify({"frames":frames.slice(_written[0]), "replies":replies.slice(_written[1]),
		"press_and_submit_ms":_submit.slice(_written[2]), "static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),
		"video_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED), "window":[get_window().size.x, get_window().size.y],
		"presentation":_meta.presentation, "display_changes":_meta.display_changes}))
	_journal.flush()
	_written = [frames.size(), replies.size(), _submit.size()]
	_write_ms = (Time.get_ticks_usec() - t0) / 1000.0

static func hitches(times: Array, breaks := {}) -> Dictionary:
	var result := {}
	for cutoff in [33.3, 50, 100]:
		var count := 0
		var longest := 0
		var runs := 0
		var run := 0
		for i in times.size():
			if breaks.has(i): run = 0
			if times[i] > cutoff:
				count += 1
				run += 1
				if run == 1: runs += 1
				longest = maxi(longest, run)
			else: run = 0
		result[str(cutoff)] = {"count":count, "runs":runs, "longest":longest}
	return result

func _groups(column: int) -> Dictionary:
	var groups := {}
	var previous := ""
	for frame: Array in frames:
		var key := "%s@%dx" % [frame[column], frame[3]]
		if not groups.has(key):
			groups[key] = {"samples":[], "breaks":{}, "wall_ms":0.0, "ticks":0, "repeated":0, "sim_ms":0.0, "late_skips":0,
				"state_age":[], "bridge_busy":[], "sky_gpu":[], "ship_gpu":[]}
		var p: Dictionary = groups[key]
		if key != previous: p.breaks[p.samples.size()] = true
		previous = key
		p.samples.append(frame[1])
		p.wall_ms += frame[1]
		p.ticks += frame[6]
		p.repeated += int(frame[5] >= 0 and frame[6] == 0)
		p.sim_ms += frame[7]
		p.late_skips += frame[9]
		if frame[11] != null:p.state_age.append(frame[11])
		p.bridge_busy.append(frame[7])
		if frame[13] != null:p.sky_gpu.append(frame[13])
		if frame[14] != null:p.ship_gpu.append(frame[14])
	for p: Dictionary in groups.values():
		p["ticks_per_second"] = p.ticks * 1000.0 / maxf(p.wall_ms, 0.001)
		p["frame_times"] = Benchmark.summarize(p.samples)
		p["hitches_over_ms"] = hitches(p.samples, p.breaks)
		for metric in ["state_age", "bridge_busy", "sky_gpu", "ship_gpu"]:
			p[metric] = Benchmark.summarize(p[metric])
		p.erase("samples")
		p.erase("breaks")
	return groups

func report() -> Dictionary:
	var out := _meta.duplicate(true)
	var times := []
	var sim_ms := 0.0
	var slow := []
	for frame: Array in frames:
		times.append(frame[1])
		sim_ms += frame[7]
		if frame[1] > 50.0:slow.append(frame)
	slow.sort_custom(func(a, b):return a[1] > b[1])
	# All intervals stay in the local journal. Keep the summary small even
	# if the window was suspended or the entire session ran below 20 fps.
	out["slow_frames"] = slow.slice(0, 12).map(func(f):
		return {"at_ms":f[0], "frame_ms":f[1], "phase":f[2], "pace":f[3], "station":f[4],
			"tick":f[5], "bridge_ms":f[7], "state_age_ms":f[11], "sky_gpu_ms":f[13], "ship_gpu_ms":f[14], "write_ms":f[15]})
	var queued := replies.filter(func(x): return x[7] != null)
	out.merge({"frames":frames.size(), "capped":frames.size() >= FRAME_CAP, "phases":_groups(2), "stations":_groups(4), "sim_ms_total":sim_ms,
		"frame_times":Benchmark.summarize(times), "hitches_over_ms":hitches(times),
		"input_to_submit_ms":Benchmark.summarize(_submit.map(func(x): return x[1])),
		"changed_submit_ms":Benchmark.summarize(_submit.filter(func(x): return x[2]).map(func(x): return x[1])),
		"bridge":{"receipt":Benchmark.summarize(replies.map(func(x): return x[3])),
			"oldest_queue":Benchmark.summarize(queued.map(func(x): return x[7])),
			"queued_receipt":Benchmark.summarize(queued.map(func(x): return x[7] + x[3])),
			"intent_receipt":Benchmark.summarize(replies.filter(func(x): return x[2] > 0).map(func(x): return x[3])),
			"reply_bytes":Benchmark.summarize_counts(replies.map(func(x): return x[4])),
			"parse":Benchmark.summarize(replies.map(func(x): return x[5])),
			"apply":Benchmark.summarize(replies.map(func(x): return x[6]))}})
	return out

func _close() -> void:
	if _closed: return
	_closed = true
	set_process(false)
	set_process_input(false)
	if RenderingServer.frame_post_draw.is_connected(_submitted):
		RenderingServer.frame_post_draw.disconnect(_submitted)
	if is_instance_valid(_ship) and _ship.navigation_input_started.is_connected(_press):
		_ship.navigation_input_started.disconnect(_press)
	_bind(null)
	if _journal:
		_flush()
		_journal.close()
		if Benchmark.write_report(report(), base_path + ".json"):
			print("voyage-trace: summary ", base_path, ".json")
		else: push_warning("voyage-trace: summary write failed")

func _exit_tree() -> void:
	_close()
