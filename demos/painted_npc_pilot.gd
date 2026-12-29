extends Node3D
## D-139 painted residents, with explicit portrait-derived crew slots. They stand or sit where they are placed;
## a walker whose painting has a rigged walk strolls across the deck (resident_stroll.gd, D-242 V1).
## The real game does not install this helper until the appearance review is accepted.
const CATALOG := "res://assets/characters/npcs/manifest.json"
const LIFE := preload("res://interior/resident_life.gdshader")
const POSES := ["front", "back", "profile", "seated_front", "seated_back"]
var host: Node
var people: Array[Dictionary] = []
var catalog: Dictionary = {}
var _shadows: MultiMeshInstance3D
var clock := 0.0 ## seconds of life shown; stands still under reduced motion
static func _png(path: String) -> Image:
	if not FileAccess.file_exists(_raw_file(path)): return null
	var image := Image.new()
	return image if image.load_png_from_buffer(FileAccess.get_file_as_bytes(_raw_file(path))) == OK else null

static func read_catalog(path: String = CATALOG) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not value is Dictionary or value.get("schema") != "stapledons.npc.painted/1": return {}
	if value.get("canvas_px") != [192., 288.] or value.get("foot_anchor_px") != [96., 272.] or value.get("px_per_m") != 144: return {}
	if not value.get("characters") is Array or value.characters.is_empty(): return {}
	var ids := {}; var crew := {}
	for row: Variant in value.characters:
		if not row is Dictionary or not row.get("id") is String or str(row.id).is_empty() or ids.has(row.id): return {}
		if not row.get("height_m") is float or not is_finite(row.height_m) or row.height_m < 1. or row.height_m > 2.2: return {}
		if not row.get("entity_id") is String or not row.get("poses") is Dictionary: return {}
		if not str(row.entity_id).is_empty():
			if crew.has(row.entity_id) or row.entity_id != row.id or not str(row.get("portrait", "")).begins_with("res://data/crew/portraits/"): return {}
			if FileAccess.get_sha256(_raw_file(row.portrait)) != str(row.get("portrait_sha256", "")): return {}
			crew[row.entity_id] = true
		for pose: String in POSES:
			var frame: Variant = row.poses.get(pose)
			if not frame is Dictionary or not frame.get("file") is String or str(frame.file).get_file() != frame.file: return {}
			var file := path.get_base_dir().path_join(frame.file)
			if not FileAccess.file_exists(_raw_file(file)) or FileAccess.get_sha256(_raw_file(file)) != str(frame.get("sha256", "")): return {}
		if row.has("walk"):
			var walk: Variant = row.walk
			if not walk is Dictionary or not walk.get("file") is String or str(walk.file).get_file() != walk.file or not float(walk.get("cycle_m", 0)) > 0.5 or int(walk.get("frames", 0)) < 8 or int(walk.get("columns", 0)) < 1: return {}
			var sheet := path.get_base_dir().path_join(walk.file)
			if not FileAccess.file_exists(_raw_file(sheet)) or FileAccess.get_sha256(_raw_file(sheet)) != str(walk.get("sha256", "")): return {}
		ids[row.id] = true
	return value

static func install(demo: Node, rows: Array, crew_entities: Array = ["medic", "engineer"], path: String = CATALOG, bridge: Array = []) -> Dictionary:
	var result := {"ok": false, "node": null, "errors": [], "residents": {}, "crew": {}}
	var source := read_catalog(path)
	if source.is_empty(): result.errors.append("painted NPC catalog or identity/hash closure invalid"); return result
	var row_errors: PackedStringArray = preload("res://demos/commons_life_pilot.gd").validate(rows)
	if not row_errors.is_empty(): result.errors.append_array(row_errors); return result
	if demo == null or not demo.get("geometry") is Node3D or not demo.get("camera") is Camera3D: result.errors.append("world geometry and camera required"); return result
	var backgrounds: Array[Dictionary] = []; var named := {}; var requested := {}
	for character: Dictionary in source.characters:
		if str(character.entity_id).is_empty(): backgrounds.append(character)
		else: named[character.entity_id] = character
	if backgrounds.is_empty(): result.errors.append("civilian identities required"); return result
	for id: Variant in crew_entities:
		if not id is String or not named.has(id) or requested.has(id): result.errors.append("unknown or duplicate crew identity"); return result
		requested[id] = true
	var slots: Array[String] = []
	for preferred: String in ["court_conversation_a", "court_conversation_b"]:
		if rows.any(func(r: Dictionary) -> bool: return r.name == preferred and not r.has("seat_height_m") and r.activity == "conversation"): slots.append(preferred)
	for row: Dictionary in rows:
		if slots.size() >= crew_entities.size(): break
		if row.activity == "conversation" and not row.has("seat_height_m") and not row.name in slots: slots.append(row.name)
	if slots.size() < crew_entities.size() and bridge.is_empty(): result.errors.append("not enough standing conversation slots for crew"); return result
	# D-242 VF2: with a bridge watch, the named crew stand their stations and civilians fill the Commons slots.
	if not bridge.is_empty():
		var bridge_errors: PackedStringArray = preload("res://demos/commons_life_pilot.gd").validate(bridge)
		var posted := bridge.map(func(r: Variant) -> String: return str(r.get("crew", "")) if r is Dictionary else "")
		if posted.size() != crew_entities.size() or not crew_entities.all(func(id: Variant) -> bool: return id in posted): bridge_errors.append("each crew identity needs one bridge station")
		if not bridge_errors.is_empty(): result.errors.append_array(bridge_errors); return result
	var space: PhysicsDirectSpaceState3D = demo.camera.get_world_3d().direct_space_state
	for row: Dictionary in rows + bridge:
		var foot := ShipFrame.gltf_from_structure(row.ship_m)
		var ray := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * .1, foot - Vector3.UP * .15); ray.hit_back_faces = true
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf((hit.position as Vector3).y - foot.y) > .035 or (hit.normal as Vector3).dot(Vector3.UP) < .9: result.errors.append("resident lacks floor: " + str(row.name)); return result
	var pilot = load("res://demos/painted_npc_pilot.gd").new()
	pilot.name = "PaintedNPCPilot"; pilot.host = demo; pilot.catalog = source
	pilot.set_meta("preview_only", true)
	var textures := {}; var tops := {}
	for character: Dictionary in source.characters:
		textures[character.id] = {}; tops[character.id] = {}
		for pose: String in POSES:
			var image := _png(path.get_base_dir().path_join(character.poses[pose].file))
			if image == null or image.get_size() != Vector2i(192, 288):
				pilot.free(); result.errors.append("invalid painted pose image"); return result
			tops[character.id][pose] = float(image.get_used_rect().position.y)
			image.generate_mipmaps(); textures[character.id][pose] = ImageTexture.create_from_image(image)
		if character.has("walk"):
			var sheet := _png(path.get_base_dir().path_join(character.walk.file)); var steps := []
			if sheet == null or sheet.get_size() != Vector2i(192 * int(character.walk.columns), 288 * ceili(float(character.walk.frames) / float(character.walk.columns))):
				pilot.free(); result.errors.append("invalid painted walk sheet"); return result
			for i in int(character.walk.frames):
				var cell := sheet.get_region(Rect2i(Vector2i(i % int(character.walk.columns), i / int(character.walk.columns)) * Vector2i(192, 288), Vector2i(192, 288)))
				cell.generate_mipmaps(); steps.append(ImageTexture.create_from_image(cell))
			textures[character.id]["walk"] = steps
	for row: Dictionary in rows + bridge:
		var character: Dictionary = backgrounds[_stable_seed(row.name) % backgrounds.size()]
		var slot := slots.find(row.name)
		if row.has("crew"): character = named[row.crew]
		elif bridge.is_empty() and slot >= 0 and slot < crew_entities.size(): character = named[crew_entities[slot]]
		var sprite := Sprite3D.new(); sprite.name = row.name
		sprite.position = ShipFrame.gltf_from_structure(row.ship_m)
		sprite.centered = false; sprite.offset = Vector2(-96, -16); sprite.pixel_size = 1. / 144.
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var life := ShaderMaterial.new(); life.shader = LIFE; sprite.material_override = life
		sprite.set_meta("character_id", character.id); sprite.set_meta("entity_id", character.entity_id)
		sprite.set_meta("portrait", character.portrait); sprite.set_meta("activity", row.activity)
		pilot.add_child(sprite)
		pilot.people.append({"sprite": sprite, "row": row.duplicate(true), "character": character, "textures": textures[character.id], "tops": tops[character.id], "life": life, "seed": _stable_seed(row.name)})
		if row.activity == "walk" and character.has("walk"):
			var others := (rows + bridge).filter(func(r: Dictionary) -> bool: return r.name != row.name).map(func(r: Dictionary) -> AABB: return AABB(ShipFrame.gltf_from_structure(r.ship_m), Vector3.ZERO))
			for before: Dictionary in pilot.people:
				if before.has("stroll"): others.append(AABB(before.home + Vector3(before.stroll.from, 0, 0), Vector3(before.stroll.length, 0, 0)))
			var stroll := ResidentStroll.plan(ResidentStroll.clear_span(space, sprite.position, others), float(character.walk.cycle_m), _stable_seed(row.name))
			if not stroll.is_empty(): pilot.people[-1].merge({"stroll": stroll, "home": sprite.position, "walked": 0.0, "now": ResidentStroll.at(stroll, 0.0), "index": pilot.people.size() - 1})
		if not row.has("crew"): result.residents[row.name] = sprite
		if not str(character.entity_id).is_empty(): result.crew[character.entity_id] = sprite
	pilot._cast_shadows()
	demo.geometry.add_child(pilot); pilot.update_view()
	result.ok = true; result.node = pilot
	return result

## Everyone's shadow, from one unseen body shape each (as the captain's GroundedShadow), all in one draw.
func _cast_shadows() -> void:
	var body := CapsuleMesh.new(); body.radius = .2; body.height = 1.; body.radial_segments = 10; body.rings = 3
	var bodies := MultiMesh.new(); bodies.transform_format = MultiMesh.TRANSFORM_3D; bodies.mesh = body; bodies.instance_count = people.size()
	var placed: Array[Transform3D] = []
	for i in people.size():
		var row: Dictionary = people[i].row
		var tall := 1.25 if row.activity == "dining" or row.has("seat_height_m") else float(people[i].character.height_m)
		placed.append(Transform3D(Basis.from_scale(Vector3(1., tall, 1.)), (people[i].sprite as Sprite3D).position + Vector3.UP * tall * .5))
		bodies.set_instance_transform(i, placed[i])
	var node := MultiMeshInstance3D.new(); node.name = "ResidentShadows"; node.multimesh = bodies; node.set_meta("placed", placed) # the headless renderer keeps no instance data
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(node)
	_shadows = node

static func _stable_seed(value: String) -> int:
	var seed := 17
	for byte: int in value.to_utf8_buffer(): seed = (seed * 131 + byte) % 2147483647
	return seed

func _process(delta: float) -> void:
	if is_instance_valid(host) and host.get("camera_motion") != "reduced":
		clock += delta
		for person: Dictionary in people:
			if not person.has("stroll"): continue
			var left := minf(delta, 1.0) # a long hitch neither jumps them ahead nor carries them through the captain
			while left > 0.0 and not waits(person):
				person.walked += minf(left, 0.1); left -= 0.1
				person.now = ResidentStroll.at(person.stroll, person.walked)
	update_view()

## Where one person is in their breath and their weight shift at time t. Everyone keeps their own slow
## rhythm (from their name), so a crowd never moves in step.
static func life_at(seed: int, t: float) -> Dictionary:
	var breath_s := 3.8 + float(seed % 97) / 97.0 * 1.4
	var sway_s := 9.0 + float(seed % 89) / 89.0 * 6.0
	var b := fposmod(t / breath_s + float(seed % 83) / 83.0, 1.0)
	var s := TAU * (t / sway_s + float(seed % 79) / 79.0)
	return {"breath": smoothstep(0.0, 0.40, b) * (1.0 - smoothstep(0.46, 1.0, b)),
		"sway": sin(s + 0.6 * sin(s)), "nod": sin(s * 1.7 + 1.0)}

const NEAR_M := 3.5 ## the captain this close gets their attention
## A crew member on watch faces the station, looks up at the captain now and then, and turns when she comes near.
func facing_at(person: Dictionary, t: float) -> float:
	var row: Dictionary = person.row
	var at: Variant = host.get("avatar_pos")
	if not row.has("crew") or not at is Vector3: return float(row.facing)
	var to: Vector3 = (at as Vector3) - (person.sprite as Sprite3D).position
	if absf(to.y) > 2.0 or Vector2(to.x, to.z).length() < 0.3: return float(row.facing)
	var every := 20.0 + float(int(person.seed) % 71) / 71.0 * 12.0
	var glancing := fposmod(t + float(int(person.seed) % 61), every) < 4.0
	return rad_to_deg(atan2(-to.x, -to.z)) if glancing or Vector2(to.x, to.z).length() < NEAR_M else float(row.facing)

const GIVE_WAY_M := 1.1
## A stroller stops for the captain rather than walk through her.
func waits(person: Dictionary) -> bool:
	var captain: Variant = host.get("avatar_pos")
	if not captain is Vector3 or absf(captain.y - person.home.y) > 1.0: return false
	var now: Dictionary = person.now
	var to: Vector3 = captain - (person.home + Vector3(now.x, 0, 0))
	return now.way != 0 and absf(to.z) < 0.5 and to.x * now.way > -0.2 and to.x * now.way < GIVE_WAY_M

## Move a stroller and say how they stand: their facing, and the walk's picture while they are under way.
func _stroll(person: Dictionary) -> Dictionary:
	var now: Dictionary = person.now
	var sprite: Sprite3D = person.sprite
	sprite.position = person.home + Vector3(now.x, 0, 0)
	var held: bool = waits(person) or host.get("camera_motion") == "reduced"
	var placed: Array = _shadows.get_meta("placed") # the same array each time, changed in place
	if placed[person.index].origin.x != sprite.position.x:
		placed[person.index].origin.x = sprite.position.x
		_shadows.multimesh.set_instance_transform(person.index, placed[person.index])
	if now.way == 0: return {"facing": ResidentStroll.standing_facing(now, float(person.row.facing)), "pace": 0.0}
	return {"facing": -90.0 * now.way, "pace": 0.0 if held else now.pace, "step": -1 if held else int(now.cycle * person.textures.walk.size()) % person.textures.walk.size()}

func update_view() -> void:
	if not is_instance_valid(host): return
	for person: Dictionary in people:
		var sprite: Sprite3D = person.sprite
		var going := _stroll(person) if person.has("stroll") else {}
		var facing: float = going.facing if going.has("facing") else facing_at(person, clock)
		var step: int = going.get("step", -1)
		var toward: Vector3 = host.camera.global_position - sprite.global_position; toward.y = 0.
		if person.has("stroll"): toward = host.camera.global_basis.z; toward.y = 0. # side-on all the way across the picture, not only at its middle
		var forward := Basis(Vector3.UP, deg_to_rad(facing)) * Vector3.FORWARD
		var front := forward.dot(toward.normalized())
		var seated: bool = person.row.activity == "dining" or person.row.has("seat_height_m")
		var pose := ("seated_front" if front >= 0. else "seated_back") if seated else ("front" if front > .35 else ("back" if front < -.35 else "profile"))
		if step >= 0: pose = "profile"
		sprite.texture = person.textures.walk[step] if step >= 0 else person.textures[pose]
		var life: ShaderMaterial = person.life
		if life.get_shader_parameter("painting") != sprite.texture:
			life.set_shader_parameter("painting", sprite.texture)
			life.set_shader_parameter("head_top", person.tops[pose])
			life.set_shader_parameter("still_from", person.tops[pose] + (135.0 if seated else 205.0))
		var now := life_at(person.seed, clock)
		for key: String in now: life.set_shader_parameter(key, now[key] * (0.5 if seated and key == "sway" else 1.0) * (1.0 - float(going.get("pace", 0.0))))
		var desired_x := forward.dot(host.camera.global_basis.x)
		var painted_x: int = int(person.character.front_x) if pose in ["front", "seated_front"] else (1 if pose in ["back", "seated_back"] or step >= 0 else -1)
		sprite.flip_h = (desired_x < 0.) != (painted_x < 0.) if absf(desired_x) > .1 else false
		FigureLight.apply(life, FigureLight.on_ship(host, sprite.position), sprite.flip_h)
		sprite.set_meta("pose", pose)

## Raw image hashes and PNG buffers survive export through explicit .bin siblings.
static func _raw_file(path: String) -> String:
	return path+".bin" if FileAccess.file_exists(path+".bin") else path
