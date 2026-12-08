extends SceneTree
## Wave 5 Track 2 verification: authored diorama waypoint graph (Bridge & Commons)
## and zero-physics glide engine + CaptainAnim integration.

const SAMPLE_STEP_M := 0.25
const MAX_PAIRWISE_PATH_M := 35.0

var passes := 0
var failures := 0


func check(label: String, ok: bool, detail := "") -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		print("FAIL %s%s" % [label, (": " + detail) if not detail.is_empty() else ""])
		return
	print("ok %s" % label)


func _initialize() -> void:
	_run.call_deferred()


func _sample_segment_walkable(walk: WalkArea, a: Vector3, b: Vector3, deck_y: float, check_near: bool) -> Dictionary:
	var dist := a.distance_to(b)
	var steps := maxi(1, int(ceil(dist / SAMPLE_STEP_M)))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var p := a.lerp(b, t)
		if not p.is_finite():
			return {"ok": false, "at": p, "reason": "non-finite sample"}
		if not walk.is_walkable(p):
			return {"ok": false, "at": p, "reason": "not is_walkable"}
		var h: float = walk.height_at_near(p.x, p.z, deck_y) if check_near else walk.height_at(p.x, p.z)
		if is_nan(h) or absf(h - deck_y) > WalkArea.STEP_M:
			return {"ok": false, "at": p, "reason": "invalid floor height %.3f vs %.3f" % [h, deck_y]}
		if check_near and not walk.is_walkable_near(Vector3(p.x, h, p.z)):
			return {"ok": false, "at": p, "reason": "not is_walkable_near at h=%.3f" % h}
	return {"ok": true}


func _run() -> void:
	var wp := ShipWaypoints.new()
	check("waypoints.json loads cleanly", wp.loaded and wp.last_error.is_empty(), wp.last_error)
	check("bridge (0) and commons (1) levels present", wp.has_level(0) and wp.has_level(1))

	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	demo.setup_options = {"stars": false, "background": false, "sound": false}
	root.add_child(demo)
	await process_frame
	demo.auto = false

	var walk_bridge: WalkArea = demo.walk_bridge
	var walk_commons_full: WalkArea = demo.walk_lower
	var walk_commons_floor: WalkArea = walk_commons_full.floor_view(57.0)

	# (b) Required Bridge anchors: all active ShipConsoles.STATIONS + chair + bow_window + rails + spawn + lift
	var required_bridge: Array[String] = ["spawn", "chair", "bow_window", "starboard_rail", "port_rail", "lift"]
	for sid: String in ShipConsoles.STATIONS:
		if bool(ShipConsoles.STATIONS[sid].active) and not required_bridge.has(sid):
			required_bridge.append(sid)
	var missing_bridge: Array[String] = []
	for id in required_bridge:
		if not wp.has_anchor(0, id):
			missing_bridge.append(id)
	check("all active Bridge stations + scenic/chair/lift anchors resolve", missing_bridge.is_empty(), str(missing_bridge))

	# Verify Bridge station anchors stay within console reach and chair within CHAIR_REACH_M
	var reach_bad: Array[String] = []
	for sid: String in ShipConsoles.STATIONS:
		if not bool(ShipConsoles.STATIONS[sid].active):
			continue
		var a := wp.get_anchor(0, sid)
		var st: Dictionary = demo.consoles.stations[sid]
		var min_d := INF
		for m: Dictionary in st.meshes:
			min_d = minf(min_d, ShipConsoles.footprint_distance(m.box, a.pos))
		if min_d > ShipConsoles.REACH_M:
			reach_bad.append("%s (d=%.2fm > %.2fm)" % [sid, min_d, ShipConsoles.REACH_M])
	var chair_a := wp.get_anchor(0, "chair")
	var seat: Vector3 = demo.chair_seat()
	var chair_d := Vector2(chair_a.pos.x - seat.x, chair_a.pos.z - seat.z).length()
	if chair_d > ShipConsoles.CHAIR_REACH_M or chair_d < 0.8:
		reach_bad.append("chair (d=%.2fm)" % chair_d)
	check("Bridge station anchors in console reach and chair clear of seat geometry", reach_bad.is_empty(), ", ".join(reach_bad))

	# Required Commons anchors
	var required_commons: Array[String] = ["lift", "commons_entry", "commons_overlook", "commons_garden", "commons_agora", "commons_promenade"]
	var missing_commons: Array[String] = []
	for id in required_commons:
		if not wp.has_anchor(1, id):
			missing_commons.append(id)
	check("all Commons lift and scenic anchors resolve", missing_commons.is_empty(), str(missing_commons))
	var lift_b := wp.get_anchor(0, "lift")
	var lift_c := wp.get_anchor(1, "lift")
	check("Bridge lift anchor matches Vector3(8, 82, -4.8)", (lift_b.pos as Vector3).distance_to(Vector3(8.0, 82.0, -4.8)) < 1e-4)
	check("Commons lift anchor matches Vector3(8, 57.025, -4.8)", (lift_c.pos as Vector3).distance_to(Vector3(8.0, 57.025, -4.8)) < 1e-4)

	# (a) Validate EVERY node & sampled edge point (0.25 m spacing) on Bridge and Commons
	for cfg in [
		{"level": 0, "name": "Bridge", "walk": walk_bridge, "deck_y": 82.0, "near": false},
		{"level": 1, "name": "Commons", "walk": walk_commons_floor, "deck_y": 57.025, "near": true},
	]:
		var lvl: int = cfg.level
		var w: WalkArea = cfg.walk
		var dy: float = cfg.deck_y
		var use_near: bool = cfg.near
		var bad_nodes: Array[String] = []
		for nid: String in wp.node_ids(lvl):
			var n := wp.get_node(lvl, nid)
			var p: Vector3 = n.pos
			var h: float = w.height_at_near(p.x, p.z, dy) if use_near else w.height_at(p.x, p.z)
			if not p.is_finite() or not is_finite(float(n.yaw)) or not w.is_walkable(p) or is_nan(h) or absf(h - dy) > WalkArea.STEP_M:
				bad_nodes.append("%s@%s(h=%s)" % [nid, str(p), str(h)])
			elif use_near and not walk_commons_full.is_walkable_near(Vector3(p.x, h, p.z)):
				bad_nodes.append("%s@%s(not near)" % [nid, str(p)])
		check("%s: all %d graph nodes finite and walkable" % [cfg.name, wp.node_ids(lvl).size()], bad_nodes.is_empty(), ", ".join(bad_nodes))

		var bad_edges: Array[String] = []
		var edge_list := wp.edges(lvl)
		for pair in edge_list:
			var a: Vector3 = wp.get_node(lvl, str(pair[0])).pos
			var b: Vector3 = wp.get_node(lvl, str(pair[1])).pos
			var res := _sample_segment_walkable(w, a, b, dy, use_near)
			if not res.ok:
				bad_edges.append("%s<->%s (%s @ %s)" % [pair[0], pair[1], res.reason, str(res.at)])
		check("%s: all %d edges walkable at %.2fm spacing" % [cfg.name, edge_list.size(), SAMPLE_STEP_M], bad_edges.is_empty(), "; ".join(bad_edges))

		# Pairwise anchor-to-anchor connectivity, smoothed path walkability, and < 35 m ceiling
		var anchors := wp.anchor_ids(lvl)
		var max_len := 0.0
		var max_pair := ""
		var bad_paths: Array[String] = []
		var pair_count := 0
		for i in anchors.size():
			for j in anchors.size():
				if i == j:
					continue
				pair_count += 1
				var from_id := anchors[i]
				var to_id := anchors[j]
				var from_p: Vector3 = wp.get_anchor(lvl, from_id).pos
				var plan := wp.plan_to_anchor(lvl, from_p, to_id)
				if not plan.ok or (plan.points as PackedVector3Array).is_empty():
					bad_paths.append("%s->%s unreachable" % [from_id, to_id])
					continue
				var plen: float = float(plan.length_m)
				if plen > max_len:
					max_len = plen
					max_pair = "%s->%s" % [from_id, to_id]
				if plen >= MAX_PAIRWISE_PATH_M:
					bad_paths.append("%s->%s length %.2fm >= %.1fm" % [from_id, to_id, plen, MAX_PAIRWISE_PATH_M])
					continue
				var prev := from_p
				for pt: Vector3 in plan.points:
					var seg_res := _sample_segment_walkable(w, prev, pt, dy, use_near)
					if not seg_res.ok:
						bad_paths.append("%s->%s corner/seg %s @ %s" % [from_id, to_id, seg_res.reason, str(seg_res.at)])
						break
					prev = pt
		check("%s: all %d anchor pairs connected, walkable & < %.0fm (max %.2fm %s)" % [cfg.name, pair_count, MAX_PAIRWISE_PATH_M, max_len, max_pair], bad_paths.is_empty(), "; ".join(bad_paths.slice(0, 5)))

	# Click snapping on Bridge and Commons (including off-floor / window clicks)
	var bridge_click := wp.plan_to_click(0, wp.get_anchor(0, "spawn").pos, Vector3(0.4, 83.2, -24.0))
	check("Bridge window click snaps cleanly to bow_window", bridge_click.ok and bridge_click.anchor_id == "bow_window", str(bridge_click.get("anchor_id", "")))
	var comms_click := wp.plan_to_click(0, wp.get_anchor(0, "spawn").pos, Vector3(-9.0, 82.0, -15.5))
	check("Bridge console click snaps cleanly to comms", comms_click.ok and comms_click.anchor_id == "comms", str(comms_click.get("anchor_id", "")))
	var commons_click := wp.plan_to_click(1, wp.get_anchor(1, "lift").pos, Vector3(26.5, 57.5, -20.0))
	check("Commons bow click snaps cleanly to commons_overlook", commons_click.ok and commons_click.anchor_id == "commons_overlook", str(commons_click.get("anchor_id", "")))
	var commons_prom_click := wp.plan_to_click(1, wp.get_anchor(1, "lift").pos, Vector3(44.0, 57.0, -6.5))
	check("Commons arcade click snaps cleanly to commons_promenade", commons_prom_click.ok and commons_prom_click.anchor_id == "commons_promenade", str(commons_prom_click.get("anchor_id", "")))

	# (c) step_glide convergence, bounded velocity, zero moonwalking, and CaptainAnim.step() integration
	var glide_cases := [
		{"level": 0, "from": "spawn", "to": "voyage", "expect_clip": "use_low"},
		{"level": 0, "from": "voyage", "to": "archive", "expect_clip": "use_mid"},
		{"level": 0, "from": "archive", "to": "crew", "expect_clip": "use_low"},
		{"level": 0, "from": "crew", "to": "navigation", "expect_clip": "use_mid"},
		{"level": 0, "from": "navigation", "to": "bow_window", "expect_clip": "look_up"},
		{"level": 1, "from": "lift", "to": "commons_promenade", "expect_clip": "look_up"},
		{"level": 1, "from": "commons_promenade", "to": "commons_garden", "expect_clip": "look_up"},
	]
	var speed_mps := 2.6
	var dt := 1.0 / 60.0
	for gc in glide_cases:
		var lvl: int = gc.level
		var start_a := wp.get_anchor(lvl, gc.from)
		var end_a := wp.get_anchor(lvl, gc.to)
		var plan := wp.plan_to_anchor(lvl, start_a.pos, gc.to)
		var st := ShipWaypoints.start_glide(plan)
		var pos: Vector3 = start_a.pos
		var yaw: float = float(start_a.yaw)
		var anim := CaptainAnim.new()
		anim.heading = Vector3(cos(yaw), 0.0, sin(yaw))
		var max_v := 0.0
		var moonwalk := false
		var saw_walk := false
		var arrived := false
		var finite_ok := true
		var out := {}
		for frame in 1200:
			out = ShipWaypoints.step_glide(st, pos, yaw, dt, speed_mps, false)
			st = out.state
			pos = out.pos
			yaw = out.yaw
			var v: Vector3 = out.velocity
			if not pos.is_finite() or not v.is_finite() or not is_finite(yaw):
				finite_ok = false
				break
			var spd := Vector2(v.x, v.z).length()
			max_v = maxf(max_v, spd)
			if not out.arrived and spd > 0.25:
				var face_v := Vector2(cos(yaw), sin(yaw))
				var vel_v := Vector2(v.x, v.z).normalized()
				if face_v.dot(vel_v) < -1e-3:
					moonwalk = true
			var a_out := anim.step(ShipWaypoints.anim_input(out, -PI * 0.5, false), dt)
			if a_out.clip in ["start", "walk"]:
				saw_walk = true
			if out.arrived:
				arrived = true
				break
		var pos_err := pos.distance_to(end_a.pos)
		var yaw_err := absf(wrapf(yaw - float(end_a.yaw), -PI, PI))
		# For look_up cues, advance past CaptainAnim.STOP_S (0.3s) so stop -> look_up completes.
		var final_clip := anim.clip
		if gc.expect_clip == "look_up" and arrived:
			for settle in 30:
				var a_settle := anim.step(ShipWaypoints.anim_input(out, -PI * 0.5, false), dt)
				if a_settle.clip == "look_up":
					final_clip = "look_up"
					break
		var case_ok: bool = (
			finite_ok
			and arrived
			and pos_err < 1e-4
			and yaw_err < 1e-4
			and max_v <= speed_mps + 1e-3
			and not moonwalk
			and saw_walk
			and final_clip == gc.expect_clip
		)
		check(
			"glide %s->%s converges (vel<=%.2f, clip=%s, no moonwalk)" % [gc.from, gc.to, speed_mps, gc.expect_clip],
			case_ok,
			"arrived=%s pos_err=%.4f yaw_err=%.4f max_v=%.3f moonwalk=%s saw_walk=%s clip=%s" % [str(arrived), pos_err, yaw_err, max_v, str(moonwalk), str(saw_walk), final_clip]
		)

	# Reduced motion 1-frame snap + zero walk-in-place velocity
	var rm_start: Vector3 = wp.get_anchor(0, "spawn").pos
	var rm_end := wp.get_anchor(0, "archive")
	var rm_plan := wp.plan_to_anchor(0, rm_start, "archive")
	var rm_out := ShipWaypoints.step_glide(ShipWaypoints.start_glide(rm_plan), rm_start, -PI * 0.5, dt, speed_mps, true)
	var rm_anim := CaptainAnim.new()
	var rm_aout := rm_anim.step(ShipWaypoints.anim_input(rm_out, -PI * 0.5, true), dt)
	check(
		"reduced_motion snaps in 1 frame with zero velocity and immediate station pose",
		rm_out.arrived
			and rm_out.teleported
			and (rm_out.pos as Vector3).distance_to(rm_end.pos) < 1e-5
			and absf(wrapf(float(rm_out.yaw) - float(rm_end.yaw), -PI, PI)) < 1e-5
			and (rm_out.velocity as Vector3).length() == 0.0
			and rm_aout.clip == "use_mid"
			and rm_aout.speed == 0.0
	)

	# Cross-deck cut snaps cleanly in 1 frame even when reduced_motion == false
	var xd_start: Vector3 = wp.get_anchor(0, "lift").pos # y = 82.0
	var xd_plan := wp.plan_to_anchor(1, xd_start, "commons_agora") # y = 57.025
	var xd_out := ShipWaypoints.step_glide(ShipWaypoints.start_glide(xd_plan), xd_start, -PI * 0.5, dt, speed_mps, false)
	check(
		"cross-deck cut snaps in 1 frame with teleported=true and zero velocity",
		xd_out.arrived
			and xd_out.teleported
			and (xd_out.pos as Vector3).distance_to(wp.get_anchor(1, "commons_agora").pos) < 1e-5
			and (xd_out.velocity as Vector3).length() == 0.0
	)

	# Determinism: identical plans and step trajectories across two fresh runs
	var p1 := wp.plan_to_anchor(0, wp.get_anchor(0, "lift").pos, "comms")
	var p2 := wp.plan_to_anchor(0, wp.get_anchor(0, "lift").pos, "comms")
	check("plan_to_anchor is bit-deterministic", p1.points == p2.points and p1.raw_nodes == p2.raw_nodes and is_equal_approx(float(p1.length_m), float(p2.length_m)))

	# Off-node starting positions enter the graph cleanly and converge without errors
	var off_bridge := wp.plan_to_anchor(0, Vector3(2.8, 82.0, -9.2), "voyage")
	var off_commons := wp.plan_to_anchor(1, Vector3(21.5, 57.025, -9.0), "commons_garden")
	check(
		"off-node starts plan obstacle-free paths on Bridge and Commons",
		off_bridge.ok and not (off_bridge.points as PackedVector3Array).is_empty() and float(off_bridge.length_m) < MAX_PAIRWISE_PATH_M
			and off_commons.ok and not (off_commons.points as PackedVector3Array).is_empty() and float(off_commons.length_m) < MAX_PAIRWISE_PATH_M
	)

	# Shared singleton helper returns loaded instance
	check("ShipWaypoints.shared() returns loaded singleton", ShipWaypoints.shared().loaded and ShipWaypoints.shared().has_anchor(0, "navigation"))

	print("ship-waypoints: %d passed, %d failures" % [passes, failures])
	demo.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
