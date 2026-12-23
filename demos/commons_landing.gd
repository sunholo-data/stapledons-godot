class_name CommonsLanding
extends RefCounted
## D-242 VF7: the first rough pieces round the Commons lift give way to finished ones. The lift's six slabs, the
## court's post fence and the bare edges of the walkway, balcony and terrace get an open railing of grown stems
## (one 4 m bay, drawn for every bay in one call). The rough canopy, benches, planters and desk are swapped for
## the Commons' own painted ones. The old pieces stay as collision, unseen.
const PAINT := "res://assets/levels/painted/commons/crafted_paint.res"
const SLABS := ["Landing perimeter", "Guardrail 57"]
const ROUGH := ["CommonsChunk_0_2_0", "CommonsChunk_0_2_-1", "CommonsChunk_0_1_0", "CommonsChunk_0_1_-1", "CommonsChunk_0_1_-2", "CommonsChunk_0_1_1", "CommonsChunk_0_0_-1"]
const FENCE := [AABB(Vector3(13.95, 57, -20), Vector3(0.1, 1.3, 13)), AABB(Vector3(13.95, 57, -3), Vector3(0.1, 1.3, 13))] ## either side of the way in
## [centre x, centre z, radius, from deg, to deg, height]: the edges people could fall from (level greybox arcs).
const EDGES := [[26.0, 140.0, 151.0, 84.5, 96.8, 66.0], [26.0, 140.0, 153.0, 84.5, 91.0, 66.0], [40.0, -14.0, 4.0, -90.0, 90.0, 66.0], [30.0, -8.0, 8.0, -60.0, 90.0, 61.0]]
## [painted prop, place, turn in degrees, size]
const SWAPS := [
	["rib_shade_canopy", Vector3(18.75, 57.0, 3.0), 90.0, Vector3(0.76, 0.76, 1.15)],
	["civic_bench", Vector3(19.9, 57.0, 2.7), -90.0, Vector3(0.62, 0.9, 0.62)],
	["civic_bench", Vector3(24.0, 57.0, 8.0), 0.0, Vector3(0.62, 0.9, 0.62)],
	["curved_garden_parapet", Vector3(18.0, 57.0, 7.1), 0.0, Vector3(0.6, 0.8, 0.6)],
	["notice_read_station", Vector3(5.0, 57.0, -5.0), 0.0, Vector3(0.8, 0.8, 0.8)]]
const BAY := 4.0
const TOP := 1.16
const CREAM := 0 ## cells of the painted sheet (4 x 2)
const TEAL := 1
const OCHRE := 2
const PLUM := 3


static func is_slab(n: Node) -> bool:
	return SLABS.any(func(s: String) -> bool: return str(n.name).begins_with(s))


static func install(meshes: Array, parent: Node3D) -> Dictionary:
	var slabs := meshes.filter(is_slab)
	var bays: Array[Transform3D] = []
	for n: MeshInstance3D in slabs:
		bays.append_array(bays_for(n.global_transform * n.get_aabb()))
	for box: AABB in FENCE:
		bays.append_array(bays_for(box))
	for e: Array in EDGES:
		bays.append_array(bays_round(e))
	var props: Array[Node3D] = []
	var missing := SWAPS.filter(func(s: Array) -> bool: return parent.find_child(s[0], true, false) == null)
	if missing.is_empty():
		slabs.append_array(meshes.filter(func(n: Node) -> bool: return str(n.name) in ROUGH))
	else: # never hide a rough piece with nothing to stand in its place
		push_error("commons landing: no painted %s; the rough pieces stay" % ", ".join(missing.map(func(s: Array) -> String: return s[0])))
	for s: Array in SWAPS if missing.is_empty() else []:
		var from := parent.find_child(s[0], true, false) as Node3D
		var copy := from.duplicate() as Node3D
		for body: Node in copy.find_children("*", "StaticBody3D", true, false):
			body.free()
		copy.name = "CommonsLanding_%s_%d" % [s[0], props.size()]
		parent.add_child(copy)
		copy.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(s[2])) * Basis.from_scale(s[3]), s[1])
		props.append(copy)
	for n: MeshInstance3D in slabs:
		n.visible = false
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bay_mesh()
	many.instance_count = bays.size()
	for i in bays.size():
		many.set_instance_transform(i, bays[i])
	var node := MultiMeshInstance3D.new()
	node.name = "CommonsLandingRail"
	node.multimesh = many
	node.material_override = load(PAINT)
	node.set_meta("bays", bays) # the headless renderer keeps no instance data
	parent.add_child(node)
	return {"node": node, "slabs": slabs, "props": props}


static func prop_meshes(result: Dictionary) -> Array:
	var out := []
	for p: Node in result.props:
		out.append_array(p.find_children("*", "MeshInstance3D", true, false).filter(func(n: MeshInstance3D) -> bool: return n.mesh != null and not "FOLIAGE" in str(p.get_path_to(n))))
	return out


static func remove(result: Dictionary) -> void:
	for n: MeshInstance3D in result.get("slabs", []):
		if is_instance_valid(n):
			n.visible = true
	for n: Node in result.get("props", []):
		if is_instance_valid(n):
			n.free()
	if is_instance_valid(result.get("node")):
		result.node.free()


## Whole bays along a slab's longer side, stretched a little to fill it.
static func bays_for(box: AABB) -> Array[Transform3D]:
	var along_x := box.size.x > box.size.z
	var length := maxf(box.size.x, box.size.z)
	var n := maxi(1, roundi(length / BAY))
	var dir := Vector3.RIGHT if along_x else Vector3.BACK
	var side := Vector3.BACK if along_x else Vector3.LEFT
	var start := box.position + Vector3(0, 0, box.size.z / 2.0) if along_x else box.position + Vector3(box.size.x / 2.0, 0, 0)
	var out: Array[Transform3D] = []
	for i in n:
		out.append(Transform3D(Basis(dir * (length / n / BAY), Vector3.UP, side), start + dir * (length / n) * i))
	return out


## Bays along an arc, each a straight chord of it.
static func bays_round(e: Array) -> Array[Transform3D]:
	var n := maxi(1, roundi(deg_to_rad(e[4] - e[3]) * e[2] / BAY))
	var out: Array[Transform3D] = []
	for i in n:
		var ends := [i, i + 1].map(func(k: int) -> Vector3:
			var a := deg_to_rad(lerpf(e[3], e[4], float(k) / n))
			return Vector3(e[0] + e[2] * cos(a), e[5], e[1] - e[2] * sin(a)))
		var along: Vector3 = ends[1] - ends[0]
		out.append(Transform3D(Basis(along / BAY, Vector3.UP, along.normalized().cross(Vector3.UP)), ends[0]))
	return out


static func bay_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [0.0, BAY]: # posts: stems that flare at the deck
		_tube(st, [Vector3(x, 0, 0), Vector3(x, 0.12, 0), Vector3(x, 0.7, 0), Vector3(x, TOP, 0)], [0.13, 0.062, 0.042, 0.055], TEAL, 6, 8)
	_tube(st, [Vector3(0, TOP, 0), Vector3(1.3, TOP + 0.05, 0), Vector3(2.7, TOP + 0.05, 0), Vector3(BAY, TOP, 0)], [0.05, 0.045, 0.045, 0.05], CREAM, 6, 10)
	_tube(st, [Vector3(0, 0.1, 0), Vector3(1.3, 0.07, 0), Vector3(2.7, 0.07, 0), Vector3(BAY, 0.1, 0)], [0.03, 0.028, 0.028, 0.03], PLUM, 5, 6)
	for m: float in [1.0, -1.0]: # two whiplash stems and their curls, mirrored about the middle
		var at := func(x: float, y: float, z := 0.0) -> Vector3: return Vector3(BAY / 2.0 + m * x, y, z)
		_tube(st, [at.call(-1.96, 0.1), at.call(-1.5, 0.2), at.call(-1.0, 0.72), at.call(-0.25, 1.0), at.call(0.12, TOP)], [0.034, 0.03, 0.024, 0.02, 0.024], OCHRE, 5, 14)
		_tube(st, [at.call(-1.3, 0.38), at.call(-0.8, 0.28), at.call(-0.42, 0.44), at.call(-0.52, 0.68), at.call(-0.78, 0.6), at.call(-0.72, 0.48)], [0.022, 0.02, 0.018, 0.016, 0.013, 0.008], OCHRE, 5, 14)
		_tube(st, [at.call(-1.96, 0.62), at.call(-1.6, 0.98), at.call(-1.2, 0.96), at.call(-1.14, 0.8)], [0.024, 0.018, 0.013, 0.008], TEAL, 5, 9)
		_leaf(st, at.call(-0.72, 0.48), Vector2(m * 0.5, 0.86), 0.17, OCHRE)
		_leaf(st, at.call(-1.14, 0.8), Vector2(m * 0.4, -0.9), 0.15, CREAM)
	_leaf(st, Vector3(BAY / 2.0, 0.14, 0), Vector2(0, 1), 0.26, CREAM)
	st.index()
	return st.commit()


static func _uv(cell: int, at: Vector2) -> Vector2:
	return (Vector2(cell % 4, cell / 4) + Vector2(0.06, 0.06) + at.clamp(Vector2.ZERO, Vector2.ONE) * 0.88) / Vector2(4, 2)


## A tube through the points (Catmull-Rom), its radius following `radii`.
static func _tube(st: SurfaceTool, pts: Array, radii: Array, cell: int, sides: int, steps: int) -> void:
	var rings := []
	for i in steps + 1:
		var f := float(i) / steps * (pts.size() - 1)
		var k := mini(int(f), pts.size() - 2)
		var t := f - k
		var a: Vector3 = pts[maxi(k - 1, 0)]
		var b: Vector3 = pts[k]
		var c: Vector3 = pts[k + 1]
		var d: Vector3 = pts[mini(k + 2, pts.size() - 1)]
		var p := b.cubic_interpolate(c, a, d, t)
		var ahead := (b.cubic_interpolate(c, a, d, minf(t + 0.02, 1.0)) - b.cubic_interpolate(c, a, d, maxf(t - 0.02, 0.0))).normalized()
		var across := Vector3.BACK # every stem lies in the railing's plane
		var up := ahead.cross(across).normalized()
		var r := lerpf(radii[k], radii[k + 1], t)
		var ring := []
		for s in sides:
			var ang := TAU * s / sides
			var n := up * cos(ang) + across * sin(ang)
			ring.append([p + n * r, n, _uv(cell, Vector2(p.x / BAY, 1.0 - p.y / 1.3))])
		rings.append(ring)
	for i in steps:
		for s in sides:
			var q := (s + 1) % sides
			for v: Array in [rings[i][s], rings[i][q], rings[i + 1][s], rings[i][q], rings[i + 1][q], rings[i + 1][s]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])


## A ginkgo leaf: a notched fan, slightly domed, seen from both sides.
static func _leaf(st: SurfaceTool, at: Vector3, dir: Vector2, size: float, cell: int) -> void:
	var base := dir.normalized()
	var edge := []
	for i in 7:
		var a := deg_to_rad(-62.0 + 124.0 * i / 6.0)
		var v := base.rotated(a) * size * (0.78 if i == 3 else 1.0)
		edge.append(at + Vector3(v.x, v.y, 0))
	for face: float in [1.0, -1.0]:
		var lift := Vector3(0, 0, 0.018 * face)
		for i in 6:
			var tri := [at + lift, edge[i] + lift * 0.4, edge[i + 1] + lift * 0.4]
			var n := (tri[2] - tri[0] as Vector3).cross(tri[1] - tri[0]).normalized()
			if n.z * face < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v: Vector3 in tri:
				st.set_normal(Vector3(0, 0, face))
				st.set_uv(_uv(cell, Vector2(v.x / BAY, 1.0 - v.y / 1.3)))
				st.add_vertex(v)
