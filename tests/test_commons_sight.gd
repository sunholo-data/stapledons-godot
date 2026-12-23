extends SceneTree
## D-242 VF7: the Commons camera keeps the captain in sight, and the deck is light enough to read as a floor.
const Tone := preload("res://tools/commons_floor_tone.gd")
var passed := 0
var failed := 0


func check(label: String, ok: bool) -> void:
	passed += int(ok)
	failed += int(not ok)
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_wall()
	_floor()
	await _whole_deck()
	print("commons-sight: %d passed, %d failures" % [passed, failed])
	quit(1 if failed else 0)


func _wall() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(8, 8, 0.2)
	var wall := MeshInstance3D.new()
	wall.mesh = box
	wall.position = Vector3(0, 0, 6)
	root.add_child(wall)
	var sight := CommonsSight.new([wall])
	var pose := Transform3D(Basis.looking_at(Vector3(0, -0.14, -1), Vector3.UP), Vector3(0, 5.5, 9))
	var foot := Vector3.ZERO
	var out := sight.adjust(pose, foot, "bow", 0.1, true)
	check("a wall in the way: the eye moves to a place that sees the captain", not sight.clear(pose.origin, foot) and sight.clear(out.origin, foot))
	var from := pose.affine_inverse() * (Vector3.UP * CommonsSight.HEAD)
	var to := out.affine_inverse() * (Vector3.UP * CommonsSight.HEAD)
	check("the captain keeps their place in the frame and the view its direction", absf(from.y / from.z - to.y / to.z) < 0.02 and absf(from.x / from.z - to.x / to.z) < 1e-4)
	var far := Vector3(30, 0, 0)
	check("with nothing in the way the staged view is untouched", sight.adjust(Transform3D(pose.basis, pose.origin + far), far, "bow", 0.1, true) == Transform3D(pose.basis, pose.origin + far))
	sight.adjust(pose, foot, "bow", 0.1, true)
	var n := sight.checks
	var biggest := 0.0
	var last := sight.adjust(pose, foot, "bow", 1.0 / 60.0, false).origin
	for i in 240: # walk clear of the wall at 1.6 m/s
		var at := Vector3(1.6 * (i + 1) / 60.0, 0, 0)
		var eye := sight.adjust(Transform3D(pose.basis, pose.origin + at), at, "bow", 1.0 / 60.0, false).origin
		biggest = maxf(biggest, eye.distance_to(last))
		last = eye
	check("walking past it the eye eases, never jumps (%.0f mm in one frame at most)" % (biggest * 1000.0), biggest < 0.30)
	check("standing still costs nothing, walking a check every 0.4 m (%d in 6.4 m)" % (sight.checks - n), sight.checks - n <= 17 and sight.checks > n)
	sight.adjust(Transform3D(pose.basis, pose.origin + far), far, "bow", 0.1, true)
	var dark := 0
	for i in 600: # and in behind it from the open deck
		var at := Vector3(12.0 - 1.6 * (i + 1) / 60.0, 0, 0)
		var eye := sight.adjust(Transform3D(pose.basis, pose.origin + at), at, "bow", 1.0 / 60.0, false).origin
		dark += int(not sight.clear(eye, at))
	check("walking in behind it the captain is lost for under half a second (%.2f s)" % (dark / 60.0), dark < 30)
	wall.free()


func _floor() -> void:
	var src := Image.create(2, 1, false, Image.FORMAT_RGB8)
	src.set_pixel(0, 0, Color8(36, 82, 78))
	src.set_pixel(1, 0, Color8(214, 130, 46))
	var out := Tone.toned(src)
	check("the ground turns pale, the painted sprays stay", out.get_pixel(0, 0).get_luminance() > 2.0 * src.get_pixel(0, 0).get_luminance() and out.get_pixel(1, 0) == src.get_pixel(1, 0))
	var tex: Texture2D = load(Tone.LEVEL + "floor_atlas.res")
	var img := tex.get_image()
	img.clear_mipmaps()
	img.resize(64, 32, Image.INTERPOLATE_BILINEAR)
	var mean := 0.0
	for y in 32:
		for x in 64:
			mean += img.get_pixel(x, y).srgb_to_linear().get_luminance() / 2048.0
	check("the installed deck reflects a third of the light or more (%.2f; the petrol one 0.10)" % mean, mean >= 0.33)


func _whole_deck() -> void:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	demo.setup_options = {"size": Vector2i(1280, 720), "stars": false, "background": false, "sound": false, "sky_state": "rest", "civic_art": true, "mouse_look": false, "settings_dir": "res://.godot/tmp/commons-sight-test"}
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.set_process(false)
	await demo.await_civic_art()
	await physics_frame
	await physics_frame
	var levels := preload("res://demos/painted_levels_finish.gd")
	var painted: Dictionary = levels.install(demo)
	var sight: CommonsSight = demo.director.commons_sight
	var mem := OS.get_static_memory_usage()
	var t0 := Time.get_ticks_usec()
	var again := CommonsSight.new(painted.commons.changes.map(func(row: Dictionary) -> MeshInstance3D: return row.node))
	print("index: %.1f ms, %.1f MB static memory" % [(Time.get_ticks_usec() - t0) / 1000.0, (OS.get_static_memory_usage() - mem) / 1048576.0], " ", again.checks)
	var slowest := 0
	check("the painted finish gives the camera its sight lines", painted.ok and sight != null)
	var landing: Dictionary = painted.landing
	var bays: Array = landing.node.get_meta("bays")
	var lift_slabs: Array = landing.slabs.filter(CommonsLanding.is_slab)
	check("the lift's six slabs and seven rough pieces are unseen but still solid", lift_slabs.size() == 6 and landing.slabs.size() == 6 + CommonsLanding.ROUGH.size() and landing.slabs.all(func(n: MeshInstance3D) -> bool: return not n.visible and not n.find_children("*", "StaticBody3D", true, false).is_empty()))
	var fits: bool = lift_slabs.all(func(n: MeshInstance3D) -> bool:
		var box := (n.global_transform * n.get_aabb()).grow(0.02)
		var along := int(box.size.z > box.size.x) * 2
		var on := bays.filter(func(b: Transform3D) -> bool: return box.has_point(b * Vector3(CommonsLanding.BAY / 2.0, 0.1, 0)))
		var ends := on.map(func(b: Transform3D) -> Vector2: return Vector2(b.origin[along], (b * Vector3(CommonsLanding.BAY, 0, 0))[along]))
		ends.sort()
		var reach := box.position[along] + 0.02
		for e: Vector2 in ends:
			if absf(e.x - reach) > 0.01:
				return false
			reach = e.y
		return absf(reach - (box.end[along] - 0.02)) < 0.01)
	var rail: MultiMeshInstance3D = landing.node
	check("the railing is drawn: in the scene, visible, painted, one instance a bay", rail.is_inside_tree() and rail.visible and rail.get_parent() == demo.geometry and rail.material_override != null and rail.multimesh.instance_count == bays.size())
	check("a railing runs unbroken from end to end of every slab (%d bays in all)" % bays.size(), fits)
	var space: PhysicsDirectSpaceState3D = demo.camera.get_world_3d().direct_space_state
	var afloat := bays.filter(func(b: Transform3D) -> bool: # its middle, nudged to either side of the edge
		var mid: Vector3 = b * Vector3(CommonsLanding.BAY / 2.0, 0.3, 0)
		return [-0.4, 0.4].all(func(d: float) -> bool:
			var from := mid + b.basis.z.normalized() * d
			return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.7)).is_empty()))
	check("every bay stands on a deck, walkway, balcony or terrace (%d afloat)" % afloat.size(), afloat.is_empty())
	check("five painted pieces take the rough ones' places, without new collision", landing.props.size() == CommonsLanding.SWAPS.size() and landing.props.all(func(p: Node) -> bool: return p.find_children("*", "StaticBody3D", true, false).is_empty()))
	var bay: ArrayMesh = landing.node.multimesh.mesh
	check("a bay is light and no higher than its slab (%d triangles, %.2f m)" % [bay.get_faces().size() / 3, bay.get_aabb().end.y], bay.get_faces().size() / 3 < 1500 and bay.get_aabb().end.y <= 1.3)
	var court: Dictionary = demo.director.stage_at("commons", Vector3(25, 57, -5))
	var views := 0
	var blocked := 0
	var still := 0
	for x in range(-60, 61, 6):
		for z in range(-60, 61, 6):
			var at := Vector3(x, 57, z)
			var foot: Vector3 = demo.walk_lower.closest_walkable(at, 2.0)
			if foot.distance_to(at) > 2.0 or absf(foot.y - 57.0) > 1.0:
				continue
			for v: Dictionary in court.views:
				var pose: Transform3D = demo.director.stage_pose(demo.director._stage_defaults(v), foot)
				views += 1
				blocked += int(not sight.clear(pose.origin, foot))
				t0 = Time.get_ticks_usec()
				sight.best(pose.origin, foot)
				slowest = maxi(slowest, Time.get_ticks_usec() - t0)
				still += int(not sight.clear(sight.adjust(pose, foot, str(v.id), 0.1, true).origin, foot))
	check("across the deck: %d of %d views were blocked, %d are now" % [blocked, views, still], views > 800 and blocked > 60 and still <= 25) # 25: nearly all inside a building's own footprint
	print("slowest check %.1f ms" % (slowest / 1000.0))
	levels.remove(painted)
	check("removing the finish removes the sight lines and brings the slabs back", demo.director.commons_sight == null and landing.slabs.all(func(n: MeshInstance3D) -> bool: return n.visible))
	demo.free()
