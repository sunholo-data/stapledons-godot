extends SceneTree
## R0 E. Replay from a verified comparison file. No subprocess, network or
## prediction. Full playback uses the ordinary map, bridge, sky and ship view.
const Compare := preload("res://tools/voyage_compare.gd")
const Summary := preload("res://demos/ship_demo_benchmark.gd")
const SIZE := Vector2i(1920, 1080)

class SnapshotBridge extends SimBridge:
	var source := PackedStringArray()
	var states: Array[Dictionary] = []
	var expected_seed := -1
	var raw := false

	func read_snapshots(rows: PackedStringArray, report: Dictionary, use_raw: bool) -> bool:
		if rows.size() < 3 or rows.size() != report.get("ticks", -1) + 2:
			return false
		if Compare.digest(rows.slice(0, 2)) != report.get("initial") or Compare.digest(rows.slice(2)) != report.get("replies"):
			return false
		source = rows
		raw = use_raw
		expected_seed = int(report.seed)
		states.clear()
		for i in (2 if raw else source.size()):
			var parsed = JSON.parse_string(source[i])
			if not parsed is Dictionary:
				return false
			states.append(parsed)
		return true

	func start() -> bool:
		if states.size() < 2:
			return false
		hello_reply = states[0]
		return hello_reply.get("type") == "hello" and hello_reply.proto.major == 2 and hello_reply.proto.minor == SimBridge.SESSION_MINOR

	func new_game(seed: int, scenario: String = "sol", _diag: bool = false, _params: Dictionary = {}, _ai_core: String = "", _crew_captaincy: String = "") -> bool:
		if seed != expected_seed or scenario != "free_nav" or hello_reply.is_empty():
			return false
		state = states[1]
		return _accept_initial(seed)

	func _send(_intents: Array, _dtau: float, _pipelined_ok: bool) -> bool:
		var tick := int(world["tick"]) + 1
		if tick + 1 >= source.size():
			return false
		if raw:
			_line_bytes = (source[tick + 1] + "\n").to_utf8_buffer()
			if _parse_reply_line(_line_bytes.size() - 1) != REPLY_READY:
				return false
		else:
			state = states[tick + 1]
		return _finish(tick)

var sim := SnapshotBridge.new()
var demo: Node
var sky: InteriorSky
var mode: String

func _initialize() -> void:
	run.call_deferred()

func fail(reason: String) -> void:
	printerr("voyage-playback: " + reason)
	quit(1)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 5 or args[2] not in ["decoded", "raw", "minimal", "empty"] or args[3] not in ["1", "4"]:
		fail("expected SNAPSHOT.ndjson REFERENCE.json decoded|raw|minimal|empty 1|4 OUTPUT.json")
		return
	mode = args[2]
	var pace := int(args[3])
	var ref = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	if not ref is Dictionary or ref.get("ticks") != Compare.N or ref.get("arrivals") != 2 or ref.get("seed") != 424242:
		fail("missing or incomplete reference")
		return
	if mode != "empty":
		var rows := FileAccess.get_file_as_string(args[0]).split("\n", false)
		if not sim.read_snapshots(rows, ref, mode == "raw"):
			fail("snapshot digest mismatch")
			return
	var started := Time.get_ticks_usec()
	root.size = SIZE
	Engine.max_fps = 60
	await process_frame
	if not setup():
		fail("scene setup failed")
		return
	for i in 60:
		await process_frame
	var frame_times := []
	var step_cost := []
	var timings := {}
	var tick := 0
	var last := Time.get_ticks_usec()
	var begin := last
	var due := begin + 50000 / pace
	while tick < Compare.N:
		await process_frame
		var now := Time.get_ticks_usec()
		var delta := (now - last) / 1000.
		last = now
		frame_times.append(delta)
		var phase := str(sim.world.ship.phase) if mode != "empty" else "empty"
		if not timings.has(phase):
			timings[phase] = []
		timings[phase].append(delta)
		# Bound catch-up to the host's maximum accumulated 200 ms. Always
		# display every numbered update. Never combine or discard ship time.
		due = maxi(due, now - 200000 + 50000 / pace)
		while due <= now and tick < Compare.N:
			var start := Time.get_ticks_usec()
			if not display_tick(tick + 1):
				fail("failed at tick %d" % (tick + 1))
				return
			step_cost.append((Time.get_ticks_usec() - start) / 1000.)
			tick += 1
			due += 50000 / pace
	await process_frame
	var end := Time.get_ticks_usec()
	frame_times.append((end - last) / 1000.)
	if mode != "empty" and (sim._pid != -1 or Compare.world_digest(sim) != ref.world):
		fail("live child or final state divergence")
		return
	var phases := {}
	for phase in timings:
		phases[phase] = Compare.stats(timings[phase])
	var report := {"mode":mode, "pace":pace, "headless":DisplayServer.get_name() == "headless",
		"size":[root.size.x,root.size.y], "renderer":RenderingServer.get_current_rendering_method(),
		"seed":ref.seed, "world":null if mode == "empty" else ref.world, "ticks":tick,
		"setup_and_warm_ms":(begin-started)/1000., "wall_s":(end-begin)/1e6,
		"phases":phases, "step":Compare.stats(step_cost), "frames":Compare.stats(frame_times)}
	if not Summary.write_report(report, args[4]):
		fail("could not write report")
		return
	for item in root.get_children():
		if item == demo or item == sky or item is TextureRect:
			item.queue_free()
	await process_frame
	await process_frame
	print("voyage-playback: %d scheduled ticks, %d intervals, 0 failures" % [tick, frame_times.size()])
	quit(0)

func setup() -> bool:
	var opts := {"size":SIZE, "sky_state":"rest", "seed":424242, "ai":false, "tier":"medium"}
	sim.want_minor = SimBridge.SESSION_MINOR
	match mode:
		"decoded", "raw":
			demo = load("res://demos/ship_geometry_demo.tscn").instantiate()
			demo.setup_options = opts
			demo.journey_auto_tick = false
			root.add_child(demo)
			if not demo.ready_ok:
				return false
			demo.auto = false
			demo._create_navigation("free_nav", false, sim)
			if demo.journey_map == null or demo.journey_sim != sim:
				return false
			demo.sky_state = "live"
			demo._apply_journey_world()
			demo.look_direction("forward")
			sky = demo.sky
		"minimal":
			if not sim.start() or not sim.new_game(424242, "free_nav"):
				return false
			sky = InteriorSky.new()
			sky.setup({"position_m":[8,4.8,83.7], "forward":[1,0,0], "up":[0,0,1]}, 78., SIZE, opts)
			root.add_child(sky)
			var panel := TextureRect.new()
			panel.texture = sky.get_texture()
			panel.size = SIZE
			root.add_child(panel)
			apply_sky()
		"empty":
			return true
	return sky.has_background and sky.starfield.count >= 60000

func apply_sky() -> void:
	var h: Dictionary = sim.world.ship.heading
	sky.orient(PackedFloat64Array([h.x, h.y, h.z]))
	sky.apply(sim.world)

func display_tick(tick: int) -> bool:
	if mode == "empty":
		return true
	if mode == "minimal":
		if not sim.send([], 0.):
			return false
		apply_sky()
	elif not demo.journey_tick():
		return false
	return sim.world.tick == tick
