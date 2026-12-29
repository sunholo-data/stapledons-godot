extends SceneTree
## G-FIG-1 (GPU window): light from the right edges the right of the picture, mirrored or not, for a resident
## and for the captain; the tint reaches both shaders. Control: a mirrored resident given the unmirrored light.
const FigureLight := preload("res://interior/figure_light.gd")
const FROM_RIGHT := {"light_tint": Vector3.ONE, "rim_colour": Vector3.ONE, "rim_dir": Vector2(1, 0)}
const NO_RIM := {"light_tint": Vector3.ONE, "rim_colour": Vector3.ZERO, "rim_dir": Vector2(1, 0)}
const DIMMED := {"light_tint": Vector3.ONE * 0.7, "rim_colour": Vector3.ZERO, "rim_dir": Vector2(1, 0)}
var failures := 0
var passed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(320, 320)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	world.add_child(env)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 1, 4)
	cam.fov = 32
	var texture := ImageTexture.create_from_image(Image.load_from_file("res://assets/characters/npcs/medic_front.png"))
	var person := Sprite3D.new()
	person.texture = texture
	person.centered = false
	person.offset = Vector2(-96, -16)
	person.pixel_size = 1.0 / 144.0
	var life := ShaderMaterial.new()
	life.shader = preload("res://interior/resident_life.gdshader")
	life.set_shader_parameter("painting", texture)
	person.material_override = life
	world.add_child(person)
	for mirrored: bool in [false, true]:
		person.flip_h = mirrored
		var side := await _lit_side(func(l: Dictionary) -> void: FigureLight.apply(life, l, mirrored))
		_check("resident, mirrored %s: the light's side is edged (%.1f px right of centre)" % [mirrored, side], side > 2.0)
	var wrong := await _lit_side(func(l: Dictionary) -> void: FigureLight.apply(life, l, false))
	_check("control: without the mirror correction the wrong side is edged (%.1f px)" % wrong, wrong < -2.0)
	_check("the tint reaches a resident", await _dims(func(l: Dictionary) -> void: FigureLight.apply(life, l, true)))
	person.free()
	var av := CaptainAvatar.new()
	world.add_child(av)
	av.load_dir("res://assets/characters/captain")
	av.load_anim("res://assets/characters/captain")
	for mirrored: bool in [false, true]:
		av.show_anim({"clip": "idle", "facing": "profile", "flip": mirrored, "sector": 2, "clip_t": 0.0, "speed": 0.0, "screen_dir": Vector2(1, 0)})
		var side := await _lit_side(av.set_light)
		_check("captain, mirrored %s: the light's side is edged (%.1f px right of centre)" % [mirrored, side], side > 2.0)
	_check("the tint reaches the captain", await _dims(av.set_light))
	print("figure-light-golden: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)


func _shot(light: Dictionary, apply: Callable) -> Image:
	apply.call(light)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


## Mean x of the light the edge adds, from the mean x of the figure (screen px, + right).
func _lit_side(apply: Callable) -> float:
	var plain := await _shot(NO_RIM, apply)
	var lit := await _shot(FROM_RIGHT, apply)
	var added := Vector2.ZERO
	var body := Vector2.ZERO
	for y in plain.get_height():
		for x in plain.get_width():
			var p := plain.get_pixel(x, y).get_luminance()
			var d := lit.get_pixel(x, y).get_luminance() - p
			if p > 0.02: body += Vector2(x, 1)
			if d > 0.02: added += Vector2(x * d, d)
	return added.x / added.y - body.x / body.y if added.y > 0.0 and body.y > 0.0 else 0.0


func _dims(apply: Callable) -> bool:
	var full := _sum(await _shot(NO_RIM, apply))
	var dim := _sum(await _shot(DIMMED, apply))
	return full > 0.0 and dim < full * 0.92 and dim > full * 0.6


func _sum(img: Image) -> float:
	var s := 0.0
	for v: int in img.get_data(): s += v
	return s


func _check(label: String, ok: bool) -> void:
	passed += int(ok)
	print("%s %s" % ["ok" if ok else "FAIL", label])
	failures += int(not ok)
