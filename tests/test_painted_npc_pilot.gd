extends SceneTree
## D-139: actual asset alpha/scale/anchors and identity-preserving crowd substitution.
var passed := 0
var failed := 0
class ReviewDemo extends Node:
	var geometry := Node3D.new()
	var camera := Camera3D.new()
class Captain extends Node:
	var camera: Camera3D
	var avatar_pos := Vector3.ZERO
class MotionOff extends Node:
	var camera: Camera3D
	var camera_motion := "reduced"
func _initialize() -> void: _run.call_deferred()
func check(label: String, ok: bool) -> void:
	if ok: passed += 1
	else: failed += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])
func _run() -> void:
	check("painted NPC catalog exists", FileAccess.file_exists("res://assets/characters/npcs/manifest.json"))
	check("painted crowd pilot exists", FileAccess.file_exists("res://demos/painted_npc_pilot.gd"))
	if failed: _finish(); return
	var painter = load("res://demos/painted_npc_pilot.gd")
	if painter == null: check("pilot script loads", false); _finish(); return
	var catalog: Dictionary = painter.read_catalog()
	check("complete catalog and original crew portrait hashes validate", not catalog.is_empty())
	if catalog.is_empty(): _finish(); return
	var fixture := "res://.godot/tmp/painted_npc_test"
	DirAccess.make_dir_recursive_absolute(fixture)
	for character: Dictionary in catalog.characters:
		for pose: String in character.poses:
			var file: String = character.poses[pose].file
			DirAccess.copy_absolute("res://assets/characters/npcs/" + file, fixture.path_join(file))
	var file := fixture.path_join("manifest.json")
	_write(file, catalog)
	check("catalog fixture is a positive control", not painter.read_catalog(file).is_empty())
	for fault: String in ["pose_hash", "missing_pose", "duplicate_identity", "portrait_identity", "path_escape"]:
		var bad := catalog.duplicate(true)
		match fault:
			"pose_hash": bad.characters[0].poses.front.sha256 = "wrong"
			"missing_pose": bad.characters[0].poses.erase("back")
			"duplicate_identity": bad.characters.append(bad.characters[0].duplicate(true))
			"portrait_identity": bad.characters[3].portrait = bad.characters[4].portrait
			"path_escape": bad.characters[0].poses.front.file = "../grove_front.png"
		_write(file, bad)
		check(fault + " catalog is refused", painter.read_catalog(file).is_empty())
	var demo := ReviewDemo.new(); root.add_child(demo); demo.add_child(demo.geometry); demo.geometry.add_child(demo.camera)
	var floor_mesh := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(150, .1, 150)
	floor_mesh.mesh = box; floor_mesh.position.y = 56.95; demo.geometry.add_child(floor_mesh); floor_mesh.create_trimesh_collision()
	await physics_frame; await physics_frame
	var rows: Array = [
		{"name": "court_conversation_a", "ship_m": [20, 4, 57.025], "activity": "conversation", "facing": 90},
		{"name": "court_conversation_b", "ship_m": [22, 4, 57.025], "activity": "conversation", "facing": 270},
		{"name": "reader", "ship_m": [24, 4, 57.025], "activity": "reading", "facing": 90},
		{"name": "diner", "ship_m": [26, 4, 57.025], "activity": "dining", "facing": 90, "seat_height_m": .48}
	]
	demo.camera.position = Vector3(-20, 60, -4)
	var result: Dictionary = painter.install(demo, rows)
	check("painted residents install over real floor", result.ok)
	if result.ok:
		var pilot: Node3D = result.node; pilot.set_process(false)
		check("crowd count is preserved and both crew appear exactly once", result.residents.size() == rows.size() and result.crew.size() == 2 and result.crew.has("medic") and result.crew.has("engineer"))
		check("crew figures keep console portrait identity", result.crew.medic.get_meta("portrait") == "res://data/crew/portraits/medic_neutral.png" and result.crew.engineer.get_meta("entity_id") == "engineer")
		check("ordinary resident never gets a crew identity", result.residents.reader.get_meta("entity_id") == "" and result.residents.diner.get_meta("entity_id") == "")
		check("all characters are painted sprites with no new colliders or 3D model parts", pilot.get_children().all(func(n: Node) -> bool: return (n is Sprite3D or n.name == "ResidentShadows") and n.get_child_count() == 0))
		var cast: MultiMeshInstance3D = pilot.get_node("ResidentShadows")
		check("everyone casts a shadow from where they stand, unseen themselves", cast.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and cast.multimesh.instance_count == rows.size() and cast.get_meta("placed")[0].origin.is_equal_approx(result.residents.values()[0].position + Vector3.UP * float(pilot.people[0].character.height_m) * .5))
		check("standing and seated figures choose appropriate front poses", result.crew.medic.get_meta("pose") == "front" and result.residents.diner.get_meta("pose") == "seated_front")
		demo.camera.position.x = 100.; pilot.update_view()
		check("opposite camera selects painted backs including seated rear", result.crew.medic.get_meta("pose") == "back" and result.residents.diner.get_meta("pose") == "seated_back")
		var foot: Vector3 = result.crew.medic.position
		pilot._process(100.)
		check("unanimated figures never slide and retain existing floor anchors", result.crew.medic.position == foot and foot.is_equal_approx(Vector3(20, 57.025, -4)))
		var life: ShaderMaterial = result.crew.medic.material_override
		var breaths := {}; var least := 9.0; var most := -9.0
		for k in 60:
			pilot._process(0.1)
			var b: float = life.get_shader_parameter("breath")
			least = minf(least, b); most = maxf(most, b)
		for person: Dictionary in pilot.people: breaths[person.life.get_shader_parameter("breath")] = true
		check("a resident breathes right in and out within 6 s", least < 0.05 and most > 0.95)
		check("no two residents breathe in step", breaths.size() == rows.size())
		check("the moving picture is the pose on show", life.get_shader_parameter("painting") == result.crew.medic.texture)
		check("the same moment always looks the same", painter.life_at(77, 12.5) == painter.life_at(77, 12.5))
		pilot.host = MotionOff.new(); pilot.host.camera = demo.camera
		var held: float = pilot.clock; pilot._process(1.0)
		check("reduced motion holds them still", pilot.clock == held)
		pilot.host.free(); pilot.host = demo
		check("preview status is explicit", pilot.get_meta("preview_only") == true)
		var other: Dictionary = painter.install(demo, rows)
		check("civilian identity assignment is reproducible", other.ok and other.residents.reader.get_meta("character_id") == result.residents.reader.get_meta("character_id"))
		if other.ok: other.node.free()
		var watch := [{"name": "w1", "crew": "engineer", "ship_m": [30, 4, 57.025], "activity": "conversation", "facing": 0}, {"name": "w2", "crew": "medic", "ship_m": [34, 4, 57.025], "activity": "conversation", "facing": 0}]
		var kept: Dictionary = painter.install(demo, rows, ["medic", "engineer"], painter.CATALOG, watch)
		check("a bridge watch moves the crew to their stations and keeps the Commons full", kept.ok and kept.residents.size() == rows.size() and kept.crew.size() == 2 and kept.crew.medic.position.is_equal_approx(Vector3(34, 57.025, -4)) and kept.residents.court_conversation_a.get_meta("entity_id") == "")
		if kept.ok:
			var aboard := Captain.new(); aboard.camera = demo.camera; kept.node.host = aboard
			var medic: Dictionary = kept.node.people.filter(func(p: Dictionary) -> bool: return p.row.name == "w2")[0]
			var up := 0
			aboard.avatar_pos = Vector3(44, 57.025, -4) # 10 m to starboard
			for k in 640: up += int(not is_zero_approx(kept.node.facing_at(medic, k * 0.1)))
			check("on watch they mostly work and glance up now and then (%d%% of the time)" % (up / 6.4), up > 30 and up < 190)
			aboard.avatar_pos = Vector3(36, 57.025, -4)
			check("they turn to the captain when she comes near", is_equal_approx(kept.node.facing_at(medic, 0.0), -90.0) and is_equal_approx(kept.node.facing_at(medic, 9.0), -90.0))
			aboard.free(); kept.node.free()
		var short_watch: Dictionary = painter.install(demo, rows, ["medic", "engineer"], painter.CATALOG, watch.slice(0, 1))
		check("a watch missing one of the crew is refused", not short_watch.ok)
		pilot.free()
	for fault: String in ["unknown_crew", "duplicate_crew", "floating", "no_crew_slots"]:
		var invalid: Array = rows.duplicate(true); var crew: Array = ["medic", "engineer"]
		match fault:
			"unknown_crew": crew = ["not-a-person"]
			"duplicate_crew": crew = ["medic", "medic"]
			"floating": invalid[0].ship_m[2] = 60.
			"no_crew_slots": invalid = [invalid[2]]
		var before := demo.geometry.get_child_count()
		var refused: Dictionary = painter.install(demo, invalid, crew)
		check(fault + " installation refuses atomically", not refused.ok and demo.geometry.get_child_count() == before)
	demo.queue_free(); await process_frame
	_finish()
func _write(path: String, value: Dictionary) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(value))
func _finish() -> void:
	print("painted-npc-pilot: %d passed, %d failures" % [passed, failed])
	quit(1 if failed else 0)
