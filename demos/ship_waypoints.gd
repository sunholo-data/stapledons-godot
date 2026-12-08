class_name ShipWaypoints
extends RefCounted
## Authored Diorama Waypoint Graph & Zero-Physics Glide Engine (Wave 5 Track 2).
##
## Loads pre-validated obstacle-free station & scenic vantage graphs for Bridge (level 0,
## y = 82.0) and Commons (level 1, y = 57.025) from data/ship/waypoints.json.
## Provides shortest-path Dijkstra routing, gentle corner rounding, nearest-anchor click
## snapping, and deterministic zero-collision glide stepping that drives CaptainAnim.step()
## without runtime trimesh or capsule physics.
## Presentation only: nothing here touches simulation state (ADR 0001).

const DEFAULT_PATH := "res://data/ship/waypoints.json"
const SCHEMA := "stapledons.ship.waypoints/1"
const DEFAULT_SPEED_MPS := 2.6
const CORNER_FILLET_M := 0.40
const CORNER_MIN_ANGLE_RAD := 0.18
const TELEPORT_JUMP_M := 1.0
const ARRIVAL_EPS_M := 0.01
const YAW_TURN_RATE := 16.0

static var _shared: ShipWaypoints = null

var source_path := ""
var loaded := false
var last_error := ""
var _levels := {} # int -> {id, name, deck_y_m, nodes: Dictionary, anchors: Dictionary, adj: Dictionary, edges: Array}


func _init(json_path: String = DEFAULT_PATH) -> void:
	if not json_path.is_empty():
		load_file(json_path)


## Shared default instance loaded from res://data/ship/waypoints.json.
static func shared() -> ShipWaypoints:
	if _shared == null or not _shared.loaded:
		_shared = ShipWaypoints.new(DEFAULT_PATH)
	return _shared


## Convenience loader returning a fresh instance.
static func load_default(json_path: String = DEFAULT_PATH) -> ShipWaypoints:
	return ShipWaypoints.new(json_path)


func load_file(json_path: String = DEFAULT_PATH) -> bool:
	source_path = json_path
	loaded = false
	last_error = ""
	if not FileAccess.file_exists(json_path):
		last_error = "waypoint file missing: " + json_path
		return false
	var text := FileAccess.get_file_as_string(json_path)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		last_error = "waypoint JSON invalid: " + json_path
		return false
	return load_dict(parsed as Dictionary)


func load_dict(raw: Dictionary) -> bool:
	loaded = false
	last_error = ""
	_levels = {}
	if str(raw.get("schema", "")) != SCHEMA:
		last_error = "unexpected waypoint schema: " + str(raw.get("schema", ""))
		return false
	var raw_levels: Variant = raw.get("levels")
	if not (raw_levels is Dictionary) or (raw_levels as Dictionary).is_empty():
		last_error = "waypoint graph has no levels"
		return false
	for key in (raw_levels as Dictionary):
		var level_idx := int(str(key))
		var spec: Variant = (raw_levels as Dictionary)[key]
		if not (spec is Dictionary):
			last_error = "level %d spec is not a Dictionary" % level_idx
			return false
		var nodes := {}
		var anchors := {}
		var adj := {}
		var raw_nodes: Variant = (spec as Dictionary).get("nodes", [])
		if not (raw_nodes is Array):
			last_error = "level %d nodes missing" % level_idx
			return false
		for item in (raw_nodes as Array):
			if not (item is Dictionary):
				continue
			var d: Dictionary = item
			var id := str(d.get("id", ""))
			var p_arr: Variant = d.get("pos")
			if id.is_empty() or not (p_arr is Array) or (p_arr as Array).size() != 3:
				last_error = "invalid node in level %d: %s" % [level_idx, id]
				return false
			var pos := Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
			if not pos.is_finite():
				last_error = "non-finite pos for node %s" % id
				return false
			var yaw := float(d.get("yaw", -PI * 0.5))
			if not is_finite(yaw):
				last_error = "non-finite yaw for node %s" % id
				return false
			var kind := str(d.get("kind", "anchor"))
			var pose := str(d.get("pose", "idle"))
			var node_rec := {
				"id": id,
				"level": int(d.get("level", level_idx)),
				"kind": kind,
				"label": str(d.get("label", id)),
				"pos": pos,
				"yaw": yaw,
				"pose": pose,
			}
			nodes[id] = node_rec
			adj[id] = []
			if kind != "hub":
				anchors[id] = node_rec
		var edge_list: Array = []
		var raw_edges: Variant = (spec as Dictionary).get("edges", [])
		if raw_edges is Array:
			for pair in (raw_edges as Array):
				if not (pair is Array) or (pair as Array).size() != 2:
					continue
				var a := str(pair[0])
				var b := str(pair[1])
				if not nodes.has(a) or not nodes.has(b) or a == b:
					last_error = "invalid edge [%s, %s] on level %d" % [a, b, level_idx]
					return false
				var w: float = (nodes[a].pos as Vector3).distance_to(nodes[b].pos as Vector3)
				adj[a].append({"to": b, "w": w})
				adj[b].append({"to": a, "w": w})
				edge_list.append([a, b])
		_levels[level_idx] = {
			"id": str((spec as Dictionary).get("id", str(level_idx))),
			"name": str((spec as Dictionary).get("name", str(level_idx))),
			"deck_y_m": float((spec as Dictionary).get("deck_y_m", 0.0)),
			"nodes": nodes,
			"anchors": anchors,
			"adj": adj,
			"edges": edge_list,
		}
	loaded = not _levels.is_empty()
	return loaded


func has_level(level: int) -> bool:
	return _levels.has(level)


func has_anchor(level: int, anchor_id: String) -> bool:
	return _levels.has(level) and (_levels[level].anchors as Dictionary).has(anchor_id)


func has_node(level: int, node_id: String) -> bool:
	return _levels.has(level) and (_levels[level].nodes as Dictionary).has(node_id)


func get_anchor(level: int, anchor_id: String) -> Dictionary:
	if not has_anchor(level, anchor_id):
		return {}
	return (_levels[level].anchors[anchor_id] as Dictionary).duplicate()


func get_node(level: int, node_id: String) -> Dictionary:
	if not has_node(level, node_id):
		return {}
	return (_levels[level].nodes[node_id] as Dictionary).duplicate()


func anchor_ids(level: int) -> PackedStringArray:
	var out := PackedStringArray()
	if not _levels.has(level):
		return out
	var keys: Array = (_levels[level].anchors as Dictionary).keys()
	keys.sort()
	for k in keys:
		out.append(str(k))
	return out


func node_ids(level: int) -> PackedStringArray:
	var out := PackedStringArray()
	if not _levels.has(level):
		return out
	var keys: Array = (_levels[level].nodes as Dictionary).keys()
	keys.sort()
	for k in keys:
		out.append(str(k))
	return out


func edges(level: int) -> Array:
	if not _levels.has(level):
		return []
	return (_levels[level].edges as Array).duplicate(true)


## Nearest authored scenic/station/transit anchor on `level` to `world_point` (XZ distance).
func nearest_anchor(level: int, world_point: Vector3) -> Dictionary:
	if not _levels.has(level) or not world_point.is_finite():
		return {}
	var best_id := ""
	var best_d2 := INF
	var anchors: Dictionary = _levels[level].anchors
	for id: String in anchors:
		var p: Vector3 = anchors[id].pos
		var dx := p.x - world_point.x
		var dz := p.z - world_point.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2 or (is_equal_approx(d2, best_d2) and (best_id.is_empty() or id < best_id)):
			best_d2 = d2
			best_id = id
	return (anchors[best_id] as Dictionary).duplicate() if not best_id.is_empty() else {}


## Plan an obstacle-free shortest path on `level` from `from_pos` to `anchor_id`.
## Returns {ok, level, anchor_id, points, target_pos, target_yaw, pose, raw_nodes, length_m}.
func plan_to_anchor(level: int, from_pos: Vector3, anchor_id: String) -> Dictionary:
	if not _levels.has(level) or not from_pos.is_finite():
		return _empty_plan(level)
	var lvl: Dictionary = _levels[level]
	var nodes: Dictionary = lvl.nodes
	if not nodes.has(anchor_id):
		return _empty_plan(level)
	var target: Dictionary = nodes[anchor_id]
	var target_pos: Vector3 = target.pos
	var target_yaw: float = target.yaw
	var pose: String = target.pose
	var deck_y: float = lvl.deck_y_m
	var start_pos := Vector3(from_pos.x, deck_y, from_pos.z)
	var cross_deck := absf(from_pos.y - target_pos.y) > TELEPORT_JUMP_M

	# Already at target on same deck.
	if not cross_deck and _xz_dist(start_pos, target_pos) <= ARRIVAL_EPS_M:
		var pts := PackedVector3Array([target_pos])
		return {
			"ok": true,
			"level": level,
			"anchor_id": anchor_id,
			"label": str(target.label),
			"points": pts,
			"target_pos": target_pos,
			"target_yaw": target_yaw,
			"pose": pose,
			"raw_nodes": PackedStringArray([anchor_id]),
			"length_m": 0.0,
			"cross_deck": false,
			"index": 0,
			"arrived": false,
		}

	var entry_id := _nearest_node_id(level, start_pos)
	if entry_id.is_empty():
		return _empty_plan(level)
	var node_path := _dijkstra(level, entry_id, anchor_id)
	if node_path.is_empty():
		return _empty_plan(level)

	# Build raw polyline: start from start_pos, skipping entry_id only when start_pos
	# already lies closely along the first graph edge (avoids backtracking without cutting obstacles).
	var raw_pts := PackedVector3Array()
	raw_pts.append(start_pos)
	var first_idx := 0
	if node_path.size() >= 2:
		var p0: Vector3 = nodes[node_path[0]].pos
		var p1: Vector3 = nodes[node_path[1]].pos
		if _point_along_segment_xz(start_pos, p0, p1, 0.50):
			first_idx = 1
	for i in range(first_idx, node_path.size()):
		var np: Vector3 = nodes[node_path[i]].pos
		if raw_pts.is_empty() or _xz_dist(raw_pts[raw_pts.size() - 1], np) > ARRIVAL_EPS_M:
			raw_pts.append(np)
	if raw_pts.is_empty() or _xz_dist(raw_pts[raw_pts.size() - 1], target_pos) > 1e-4:
		raw_pts.append(target_pos)
	else:
		raw_pts[raw_pts.size() - 1] = target_pos

	var smoothed := _round_corners(raw_pts)
	# Strip the leading start_pos so points[0] is the first forward waypoint to glide toward.
	var waypoints := PackedVector3Array()
	for i in range(1, smoothed.size()):
		waypoints.append(smoothed[i])
	if waypoints.is_empty():
		waypoints.append(target_pos)
	waypoints[waypoints.size() - 1] = target_pos

	return {
		"ok": true,
		"level": level,
		"anchor_id": anchor_id,
		"label": str(target.label),
		"points": waypoints,
		"target_pos": target_pos,
		"target_yaw": target_yaw,
		"pose": pose,
		"raw_nodes": node_path,
		"length_m": polyline_length(start_pos, waypoints),
		"cross_deck": cross_deck,
		"index": 0,
		"arrived": false,
	}


## Snap any floor/window click to the nearest authored scenic vantage or station anchor on `level`
## and plan a smooth obstacle-free glide to it.
func plan_to_click(level: int, from_pos: Vector3, world_point: Vector3) -> Dictionary:
	var anchor := nearest_anchor(level, world_point)
	if anchor.is_empty():
		return _empty_plan(level)
	var plan := plan_to_anchor(level, from_pos, str(anchor.id))
	plan["snapped_from"] = world_point
	plan["snap_distance_m"] = _xz_dist(world_point, anchor.pos as Vector3)
	return plan


## Shortest path length along the authored graph between two nodes on `level` (-1.0 if unreachable).
func graph_distance(level: int, from_id: String, to_id: String) -> float:
	if not has_node(level, from_id) or not has_node(level, to_id):
		return -1.0
	var seq := _dijkstra(level, from_id, to_id)
	if seq.is_empty():
		return -1.0
	var nodes: Dictionary = _levels[level].nodes
	var total := 0.0
	for i in range(1, seq.size()):
		total += (nodes[seq[i - 1]].pos as Vector3).distance_to(nodes[seq[i]].pos as Vector3)
	return total


## Prepare a mutable glide state dictionary from a plan dictionary.
static func start_glide(plan: Dictionary) -> Dictionary:
	var pts: PackedVector3Array = plan.get("points", PackedVector3Array())
	return {
		"ok": bool(plan.get("ok", not pts.is_empty())),
		"level": int(plan.get("level", 0)),
		"anchor_id": str(plan.get("anchor_id", "")),
		"label": str(plan.get("label", "")),
		"points": pts.duplicate(),
		"target_pos": plan.get("target_pos", pts[pts.size() - 1] if not pts.is_empty() else Vector3.ZERO),
		"target_yaw": float(plan.get("target_yaw", -PI * 0.5)),
		"pose": str(plan.get("pose", "idle")),
		"cross_deck": bool(plan.get("cross_deck", false)),
		"index": 0,
		"arrived": pts.is_empty(),
	}


## Zero-physics diorama glide stepper.
## Advances position along `state.points`, emits bounded ground velocity for CaptainAnim.step(),
## aligns yaw smoothly without moonwalking, and snaps cleanly in 1 frame under reduced_motion
## or cross-deck camera cuts.
static func step_glide(
	state: Dictionary,
	current_pos: Vector3,
	current_yaw: float,
	dt: float,
	speed_mps: float = DEFAULT_SPEED_MPS,
	reduced_motion: bool = false
) -> Dictionary:
	var pts: PackedVector3Array = state.get("points", PackedVector3Array())
	var target_yaw: float = float(state.get("target_yaw", current_yaw))
	var pose: String = str(state.get("pose", "idle"))
	var anchor_id: String = str(state.get("anchor_id", ""))
	var idx: int = int(state.get("index", 0))

	if pts.is_empty() or bool(state.get("arrived", false)) or idx >= pts.size():
		var final_pos: Vector3 = pts[pts.size() - 1] if not pts.is_empty() else current_pos
		var done_state := state.duplicate()
		done_state["index"] = pts.size()
		done_state["arrived"] = true
		return _glide_out(final_pos, Vector3.ZERO, target_yaw, true, false, pose, anchor_id, done_state)

	var target_pos: Vector3 = pts[pts.size() - 1]
	var cross_deck: bool = bool(state.get("cross_deck", false)) or absf(current_pos.y - target_pos.y) > TELEPORT_JUMP_M

	# Reduced motion or cross-deck cut: snap cleanly in 1 frame with zero walk velocity.
	if reduced_motion or cross_deck:
		var snap_state := state.duplicate()
		snap_state["index"] = pts.size()
		snap_state["arrived"] = true
		snap_state["cross_deck"] = false
		return _glide_out(target_pos, Vector3.ZERO, target_yaw, true, true, pose, anchor_id, snap_state)

	var step_dt := maxf(dt, 0.0)
	var speed := maxf(speed_mps, 0.05)
	var budget := speed * step_dt
	var pos := current_pos
	var move_dir := Vector3.ZERO

	while budget > 1e-6 and idx < pts.size():
		var wp: Vector3 = pts[idx]
		var seg := wp - pos
		var dist := seg.length()
		if dist <= 1e-5:
			pos = wp
			idx += 1
			continue
		if dist <= budget:
			move_dir = seg / dist
			pos = wp
			budget -= dist
			idx += 1
		else:
			move_dir = seg / dist
			pos = pos + move_dir * budget
			budget = 0.0

	var arrived := idx >= pts.size()
	var next_state := state.duplicate()
	next_state["index"] = idx
	next_state["arrived"] = arrived

	if arrived:
		pos = target_pos
		return _glide_out(pos, Vector3.ZERO, target_yaw, true, false, pose, anchor_id, next_state)

	var disp := pos - current_pos
	var velocity := disp / step_dt if step_dt > 1e-6 else Vector3.ZERO
	# Guard against float rounding exceeding speed_mps.
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	if horiz.length() > speed:
		horiz = horiz.normalized() * speed
		velocity = Vector3(horiz.x, velocity.y, horiz.z)

	# 8-sector smooth facing aligned with forward velocity (zero moonwalking).
	var yaw := current_yaw
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() <= 1e-5 and move_dir.length() > 1e-5:
		flat = Vector2(move_dir.x, move_dir.z)
	if flat.length() > 1e-5:
		var desired_yaw := atan2(flat.y, flat.x)
		var ang_diff := absf(wrapf(desired_yaw - current_yaw, -PI, PI))
		if ang_diff > PI * 0.5:
			# Snap into forward hemisphere so captain never briefly faces opposite motion.
			yaw = desired_yaw
		else:
			yaw = lerp_angle(current_yaw, desired_yaw, minf(1.0, YAW_TURN_RATE * step_dt))

	return _glide_out(pos, velocity, yaw, false, false, pose, anchor_id, next_state)


## Build the input Dictionary expected by CaptainAnim.step(inp, dt) from a step_glide() result.
static func anim_input(glide_out: Dictionary, view_yaw: float, reduced_motion: bool = false) -> Dictionary:
	var arrived: bool = bool(glide_out.get("arrived", false))
	var pose: String = str(glide_out.get("pose", "idle"))
	var yaw: float = float(glide_out.get("yaw", -PI * 0.5))
	var vel: Vector3 = glide_out.get("velocity", Vector3.ZERO)
	if bool(glide_out.get("teleported", false)) or arrived:
		vel = Vector3.ZERO
	var station := pose if arrived and pose in CaptainAnim.STATION_CLIPS else ""
	var cue := "look_up" if arrived and pose == "look_up" and not reduced_motion else ""
	return {
		"velocity": vel,
		"view_yaw": view_yaw,
		"station": station,
		"face_dir": Vector3(cos(yaw), 0.0, sin(yaw)),
		"lift": false,
		"reduced": reduced_motion,
		"chair": "",
		"move_request": false,
		"cue": cue,
	}


static func polyline_length(start_pos: Vector3, pts: PackedVector3Array) -> float:
	if pts.is_empty():
		return 0.0
	var total := start_pos.distance_to(pts[0])
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return total


static func _glide_out(
	pos: Vector3,
	velocity: Vector3,
	yaw: float,
	arrived: bool,
	teleported: bool,
	pose: String,
	anchor_id: String,
	next_state: Dictionary
) -> Dictionary:
	return {
		"pos": pos,
		"velocity": velocity,
		"yaw": yaw,
		"arrived": arrived,
		"teleported": teleported,
		"pose": pose,
		"anchor_id": anchor_id,
		"face_dir": Vector3(cos(yaw), 0.0, sin(yaw)),
		"state": next_state,
	}


func _empty_plan(level: int) -> Dictionary:
	return {
		"ok": false,
		"level": level,
		"anchor_id": "",
		"label": "",
		"points": PackedVector3Array(),
		"target_pos": Vector3.ZERO,
		"target_yaw": 0.0,
		"pose": "idle",
		"raw_nodes": PackedStringArray(),
		"length_m": 0.0,
		"cross_deck": false,
		"index": 0,
		"arrived": true,
	}


func _nearest_node_id(level: int, p: Vector3) -> String:
	var best_id := ""
	var best_d2 := INF
	var nodes: Dictionary = _levels[level].nodes
	for id: String in nodes:
		var np: Vector3 = nodes[id].pos
		var dx := np.x - p.x
		var dz := np.z - p.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2 or (is_equal_approx(d2, best_d2) and (best_id.is_empty() or id < best_id)):
			best_d2 = d2
			best_id = id
	return best_id


func _dijkstra(level: int, start_id: String, goal_id: String) -> PackedStringArray:
	if start_id == goal_id:
		return PackedStringArray([start_id])
	var lvl: Dictionary = _levels[level]
	var nodes: Dictionary = lvl.nodes
	var adj: Dictionary = lvl.adj
	var dist := {}
	var prev := {}
	var visited := {}
	for id: String in nodes:
		dist[id] = INF
	dist[start_id] = 0.0

	while true:
		var u := ""
		var best := INF
		for id: String in nodes:
			if visited.has(id):
				continue
			var d: float = dist[id]
			if d < best or (d < INF and is_equal_approx(d, best) and (u.is_empty() or id < u)):
				best = d
				u = id
		if u.is_empty() or best == INF:
			break
		if u == goal_id:
			break
		visited[u] = true
		for edge: Dictionary in adj[u]:
			var v: String = edge.to
			if visited.has(v):
				continue
			var alt: float = best + float(edge.w)
			if alt < float(dist[v]):
				dist[v] = alt
				prev[v] = u

	if not prev.has(goal_id):
		return PackedStringArray()
	var rev: Array[String] = []
	var cur := goal_id
	while not cur.is_empty():
		rev.append(cur)
		if cur == start_id:
			break
		cur = str(prev.get(cur, ""))
	rev.reverse()
	var out := PackedStringArray()
	for id in rev:
		out.append(id)
	return out


## Gentle quadratic Bezier corner filleting that preserves exact endpoints and keeps corners
## within ~0.10 m of authored hub vertices so paths never clip obstacle clearance.
static func _round_corners(pts: PackedVector3Array) -> PackedVector3Array:
	if pts.size() <= 2:
		return pts.duplicate()
	var out := PackedVector3Array()
	out.append(pts[0])
	for i in range(1, pts.size() - 1):
		var a := pts[i - 1]
		var b := pts[i]
		var c := pts[i + 1]
		var in_v := b - a
		var out_v := c - b
		var len_in := in_v.length()
		var len_out := out_v.length()
		if len_in < 0.05 or len_out < 0.05:
			out.append(b)
			continue
		var d_in := in_v / len_in
		var d_out := out_v / len_out
		var cos_a := clampf(d_in.dot(d_out), -1.0, 1.0)
		var turn := acos(cos_a)
		if turn < CORNER_MIN_ANGLE_RAD:
			out.append(b)
			continue
		var r := minf(CORNER_FILLET_M, 0.22 * minf(len_in, len_out))
		var p_enter := b - d_in * r
		var p_exit := b + d_out * r
		var p_mid := p_enter * 0.25 + b * 0.5 + p_exit * 0.25
		out.append(p_enter)
		out.append(p_mid)
		out.append(p_exit)
	out.append(pts[pts.size() - 1])
	return out


static func _xz_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _point_along_segment_xz(p: Vector3, a: Vector3, b: Vector3, max_perp_m: float) -> bool:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var len2 := ab.length_squared()
	if len2 < 1e-6:
		return false
	var ap := Vector2(p.x - a.x, p.z - a.z)
	var t := ap.dot(ab) / len2
	if t <= 0.02 or t >= 0.98:
		return false
	var proj := Vector2(a.x, a.z) + ab * t
	return Vector2(p.x, p.z).distance_to(proj) <= max_perp_m
