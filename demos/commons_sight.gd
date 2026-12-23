class_name CommonsSight
extends RefCounted
## D-242 VF7: the Commons camera keeps the captain in sight. The view's direction never changes (D-242's fixed
## views); when a building stands between the eye and the captain, the eye takes the first clear place in STEPS:
## closer along the same line, or higher with the pitch lowered so the captain keeps their place in the frame.
## The check reads the drawn triangles, not the walk collision, and runs only when the captain has moved.
const STEPS := [Vector2(1, 0), Vector2(0.75, 0), Vector2(0.55, 0), Vector2(1, 4), Vector2(0.75, 4), Vector2(0.55, 3),
	Vector2(0.4, 0), Vector2(0.4, 2), Vector2(0.3, 0), Vector2(0.3, 1.5), Vector2(0.2, 0)] ## (share of the way out, extra metres up)
const HEAD := 1.6
const CHEST := 0.9
const MOVED_M := 0.4 ## how far the captain walks between checks
const RETURN_M := 1.2 ## a wider place must stay clear this far before the eye goes back out
const EASE := 2.2 ## 1/s: how fast the eye takes its new place
const HURRY := 9.0 ## 1/s: the same while a building hides the captain

var checks := 0
var chosen := Vector2(1, 0)
var now := Vector2(1, 0)
var hidden := false ## a building hides the captain from where the eye is now
var _items: Array[Dictionary] = []
var _at := Vector3.INF
var _view := ""
var _wide_from := Vector3.INF


func _init(meshes: Array) -> void:
	for n: MeshInstance3D in meshes:
		_items.append({"box": n.global_transform * n.get_aabb(), "inv": n.global_transform.affine_inverse(), "tri": n.mesh.generate_triangle_mesh()})


func sees(eye: Vector3, target: Vector3) -> bool:
	for it in _items:
		if (it.box as AABB).intersects_segment(eye, target) and not (it.tri as TriangleMesh).intersect_segment(it.inv * eye, it.inv * target).is_empty():
			return false
	return true


func clear(eye: Vector3, foot: Vector3) -> bool:
	return sees(eye, foot + Vector3.UP * HEAD) and sees(eye, foot + Vector3.UP * CHEST)


static func eye_at(eye: Vector3, foot: Vector3, step: Vector2) -> Vector3:
	var head := foot + Vector3.UP * HEAD
	return head + (eye - head) * step.x + Vector3.UP * step.y


## The first clear step for this pose; the plain view when none is (the captain is inside a building).
func best(eye: Vector3, foot: Vector3) -> Vector2:
	for s: Vector2 in STEPS:
		if clear(eye_at(eye, foot, s), foot):
			return s
	return STEPS[0]


## The stage view's pose, moved to keep the captain in sight. `cut`: take the place at once (reduced motion, a
## teleport, the first frame).
func adjust(pose: Transform3D, foot: Vector3, view: String, dt: float, cut: bool) -> Transform3D:
	if cut or view != _view or foot.distance_to(_at) >= MOVED_M:
		checks += 1
		_at = foot
		var to := best(pose.origin, foot)
		var wider := STEPS.find(to) < STEPS.find(chosen)
		if not wider or cut or view != _view or not clear(eye_at(pose.origin, foot, chosen), foot):
			chosen = to
			_wide_from = Vector3.INF
		elif _wide_from == Vector3.INF:
			_wide_from = foot
		elif foot.distance_to(_wide_from) >= RETURN_M:
			chosen = to
			_wide_from = Vector3.INF
		_view = view
	if cut:
		now = chosen
	elif not now.is_equal_approx(chosen): # on the way there, look every frame: hurry past whatever is in between
		hidden = not clear(eye_at(pose.origin, foot, now), foot)
		now = now.lerp(chosen, 1.0 - exp(-(HURRY if hidden else EASE) * dt))
		if now.distance_to(chosen) < 0.002:
			now = chosen
	return moved(pose, foot, now)


static func moved(pose: Transform3D, foot: Vector3, step: Vector2) -> Transform3D:
	if step.is_equal_approx(Vector2(1, 0)):
		return pose
	var head := foot + Vector3.UP * HEAD
	var eye := eye_at(pose.origin, foot, step)
	var forward := -pose.basis.z
	var pitch := asin(clampf(forward.y, -1.0, 1.0)) + _rise(head - eye) - _rise(head - pose.origin)
	var flat := Vector3(forward.x, 0, forward.z).normalized()
	return Transform3D(Basis.looking_at(flat * cos(pitch) + Vector3.UP * sin(pitch), Vector3.UP), eye)


static func _rise(v: Vector3) -> float:
	return atan2(v.y, Vector2(v.x, v.z).length())
