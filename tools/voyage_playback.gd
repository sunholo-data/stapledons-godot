extends SceneTree
## R0 E. Replay from a verified comparison file. No subprocess, network or
## prediction. Full playback uses the ordinary map, bridge, sky and ship view.
const Compare := preload("res://tools/voyage_compare.gd")
const Summary := preload("res://demos/ship_demo_benchmark.gd")
const SIZE := Vector2i(1920, 1080)
const BRIDGE_SPAWN := Vector3(0., 82., -13.)

class Launcher extends "res://main.gd":
	func _ready() -> void: pass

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
		var proto: Dictionary = hello_reply.get("proto",{})
		if hello_reply.get("type") != "hello" or proto.get("major") != 2 or (proto.get("minor") != SimBridge.CIVIC_MINOR and proto.get("minor") != SimBridge.SESSION_MINOR):
			return false
		want_minor = int(proto.minor)
		return true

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
var painted := {}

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
	if not await setup():
		fail("scene setup failed")
		return
	if demo != null:demo.set_strategy_pace(pace)
	for i in 60:
		await process_frame
		if mode == "minimal":sky.finish_exposure_frame(1. / 60.)
	var initial_view := view_identity()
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
		if mode == "minimal":sky.finish_exposure_frame(delta / 1000.)
	await process_frame
	var end := Time.get_ticks_usec()
	frame_times.append((end - last) / 1000.)
	if mode != "empty" and (sim._pid != -1 or Compare.world_digest(sim) != ref.world):
		fail("live child or final state divergence")
		return
	if not initial_view.recursive_equal(view_identity(), 4):
		fail("presentation settings changed during playback")
		return
	var phases := {}
	for phase in timings:
		phases[phase] = Compare.stats(timings[phase])
	var report := {"mode":mode, "pace":pace, "headless":DisplayServer.get_name() == "headless",
		"size":[root.size.x,root.size.y], "renderer":RenderingServer.get_current_rendering_method(),
		"view":initial_view, "painted":painted, "ticks_per_second":tick * 1e6 / (end - begin),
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

func view_identity() -> Dictionary:
	if mode == "empty":return {}
	return {"tiers":sky.starfield.tiers, "stars":sky.starfield.count, "size":[sky.size.x,sky.size.y],
		"fixed":sky.exposure.fixed, "bias":sky.exposure.bias, "fixed_ev":sky.exposure.fixed_ev,
		"body_fader":sky.system_view.body_fader, "fov":sky.camera.fov, "camera":sky.cam.duplicate(true)}

func setup() -> bool:
	var opts := {"size":SIZE, "sky_state":"rest", "seed":424242, "ai":false, "tier":Starfield.default_tier()}
	sim.want_minor = SimBridge.SESSION_MINOR
	match mode:
		"decoded", "raw":
			# The app's own startup coroutine installs the civic and painted
			# levels. Only the simulation is replaced by the recorded stream.
			var launcher := Launcher.new()
			launcher.set_process(false)
			root.add_child(launcher)
			launcher._start_current_ship(false, opts)
			demo = current_scene
			demo.journey_auto_tick = false
			var result: Dictionary = await ShipReviewReadiness.wait(demo)
			if not result.ok or not demo.ready_ok or demo.bridge_spawn() != BRIDGE_SPAWN:
				return false
			painted = result.identity.counts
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
			prepare_minimal(sky)
			var panel := TextureRect.new()
			panel.texture = sky.get_texture()
			panel.size = SIZE
			root.add_child(panel)
			sky.apply(sim.world)
		"empty":
			return true
	return sky.has_background and sky.starfield.count >= 60000 and sky.size == SIZE \
		and sky.exposure.fixed and is_equal_approx(sky.exposure.fixed_ev, sky.exposure.ev_dark() - 2.) \
		and not sky.system_view.body_fader and is_equal_approx(float(sky.cam.forward[2]), 1.)

static func prepare_minimal(view: InteriorSky) -> void:
	# Match ShipGeometryDemo's fixed realistic view, two-stop display aid
	# and look_direction("forward"). InteriorSky.apply orients each tick.
	var camera := ShipCamera.new()
	camera.follow(BRIDGE_SPAWN, 0., deg_to_rad(270.), 0.)
	camera.sync_sky(view, SIZE)
	camera.free()
	view.exposure.bias = -2.
	view.set_temporal_exposure(false)
	view.exposure.fixed = true
	view.exposure.fixed_ev = view.exposure.ev_dark() - 2.
	view.system_view.body_fader = false
	view.update_exposure()

func display_tick(tick: int) -> bool:
	if mode == "empty":
		return true
	if mode == "minimal":
		if not sim.send([], 0.):
			return false
		sky.apply(sim.world)
	elif not demo.journey_tick():
		return false
	return sim.world.tick == tick
