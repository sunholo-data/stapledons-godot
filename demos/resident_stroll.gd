class_name ResidentStroll
extends RefCounted
## D-242 V1: a resident who strolls across the deck, stops, turns and comes back. The Commons' cameras look along
## the ship, so someone crossing it is always seen side-on and one rigged side view is enough. Where they are is a
## pure function of their own clock, and the walk's picture follows the distance covered, so planted feet stay put.
const SPEED := 1.1 ## m/s: an unhurried 119 steps a minute with a 1.11 m cycle
const EASE_S := 0.7 ## getting going, and stopping
const REACH := 9.0 ## the furthest a stroll goes either side of the resident's own spot
const LEAST := 3.0 ## anything shorter is not worth walking
const STEP := 0.25
const ROOM := 0.45 ## kept clear at every stop
const LEGS_TOGETHER := 0.29 ## the part of the cycle nearest to standing: strolls start and end there


## How far across the deck there is clear, level floor: [least x, greatest x] either side of `foot`, in metres.
## `others` are the spots people stand on and the lines they walk, as flat boxes.
static func clear_span(space: PhysicsDirectSpaceState3D, foot: Vector3, others: Array) -> Vector2:
	var out := [0.0, 0.0]
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0 * ROOM, 1.35, 0.5)
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = shape
	for side in 2:
		var way := Vector3(-1.0 if side == 0 else 1.0, 0, 0)
		var last := 0.0
		while last + STEP <= REACH:
			var next := foot + way * (last + STEP)
			var down := PhysicsRayQueryParameters3D.create(next + Vector3.UP * 0.1, next + Vector3.DOWN * 0.15)
			down.hit_back_faces = true
			var floor_hit := space.intersect_ray(down)
			if floor_hit.is_empty() or absf(floor_hit.position.y - foot.y) > 0.035 or floor_hit.normal.y < 0.9:
				break
			var blocked := others.any(func(o: AABB) -> bool: # a stander's spot, or the whole line another stroller walks
				return absf(o.position.z - next.z) < 0.8 and next.x > o.position.x - 0.8 and next.x < o.end.x + 0.8)
			body.transform = Transform3D(Basis.IDENTITY, next + Vector3.UP * 0.875) # a rail, a bench, a planter, a canopy's post
			blocked = blocked or not space.intersect_shape(body, 1).is_empty()
			if blocked:
				break
			last += STEP
		out[side] = last
	return Vector2(-out[0], out[1])


## The stroll that fits a clear span: whole cycles only, so it starts and ends with the legs together.
static func plan(span: Vector2, cycle_m: float, seed: int) -> Dictionary:
	var cycles := floori((span.y - span.x) / cycle_m)
	var length := cycles * cycle_m
	if length < LEAST:
		return {}
	var walk_s := length / SPEED + EASE_S
	return {"from": (span.x + span.y - length) / 2.0, "length": length, "cycle_m": cycle_m, "walk_s": walk_s,
		"pause": [4.0 + float(seed % 53) / 53.0 * 5.0, 4.0 + float(seed % 59) / 59.0 * 5.0], "phase": float(seed % 101) / 101.0}


## Where they are at time t: x (from their own spot), way (-1, 1, or 0 while standing), pace 0 to 1, cycle 0 to 1.
static func at(p: Dictionary, t: float) -> Dictionary:
	var whole: float = 2.0 * p.walk_s + p.pause[0] + p.pause[1]
	var u := fposmod(t + p.phase * whole, whole)
	for leg in 2:
		var way := 1 if leg == 0 else -1
		var start: float = p.from if leg == 0 else p.from + p.length
		if u < p.walk_s:
			var d := _covered(u, p.walk_s, p.length)
			var pace := minf(1.0, minf(u, p.walk_s - u) / EASE_S)
			return {"x": start + way * d, "way": way, "pace": pace, "cycle": fposmod(LEGS_TOGETHER + d / p.cycle_m, 1.0), "left": 0.0, "into": 0.0}
		u -= p.walk_s
		if u < p.pause[leg]:
			return {"x": start + way * p.length, "way": 0, "pace": 0.0, "cycle": LEGS_TOGETHER, "came": way, "into": u, "left": p.pause[leg] - u}
		u -= p.pause[leg]
	return {"x": p.from, "way": 0, "pace": 0.0, "cycle": LEGS_TOGETHER, "came": -1, "into": 0.0, "left": 0.0}


static func _covered(u: float, whole: float, length: float) -> float:
	if u < EASE_S:
		return SPEED * u * u / (2.0 * EASE_S)
	if u > whole - EASE_S:
		return length - SPEED * (whole - u) * (whole - u) / (2.0 * EASE_S)
	return SPEED * (u - EASE_S / 2.0)


## Which way a standing stroller faces (degrees about ship up): the way they came, then out along the ship for a look, then back.
static func standing_facing(now: Dictionary, own: float) -> float:
	const TURN_S := 0.9
	if now.into < TURN_S:
		return -90.0 * now.came
	return 90.0 * now.came if now.left < TURN_S else own
