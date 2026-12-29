extends SceneTree
## G-CAP-1 (GPU window): the deck never hides the captain's forward foot, and a wall in front still hides her.
## Each walking view is drawn over a deck, then with the deck gone and the same colour behind: the figure must
## keep its pixels. Control: the same frame on an ordinary billboard, which the deck does cut.
const DECK := Color(0.0, 1.0, 0.0)
const PX := 320
var failures := 0
var passed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(PX, PX)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = DECK
	world.add_child(env)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.6, 4.2), Vector3(0, 0.7, 0))
	cam.fov = 34
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = DECK
	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	deck.mesh = plane
	deck.material_override = flat
	world.add_child(deck)
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(6, 6, 0.1)
	wall.mesh = box
	wall.position = Vector3(0, 1, 1.6)
	wall.material_override = flat
	wall.visible = false
	world.add_child(wall)
	var av := CaptainAvatar.new()
	world.add_child(av)
	av.load_dir("res://assets/characters/captain")
	av.load_anim("res://assets/characters/captain")
	av.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var cut_most := 0.0
	for facing: String in ["back", "back_34", "profile", "front_34", "front"]:
		var worst := 1.0
		for i in range(0, 24, 4):
			av.show_anim({"clip": "walk", "facing": facing, "flip": false, "sector": 0, "phase": (i + 0.5) / 24.0, "speed": 0.0, "screen_dir": Vector2(0, 1)})
			var drawn := av.material_override
			deck.visible = false
			var whole := await _figure()
			deck.visible = true
			worst = minf(worst, float(await _figure()) / maxf(1.0, whole))
			av.material_override = null # the control
			cut_most = maxf(cut_most, 1.0 - float(await _figure()) / maxf(1.0, whole))
			av.material_override = drawn
		_check("%s: the deck leaves the figure whole (%.2f%% kept at worst)" % [facing, worst * 100.0], worst > 0.985)
	_check("control: an ordinary billboard is cut by the deck (%.1f%% lost)" % (cut_most * 100.0), cut_most > 0.02)
	wall.visible = true
	_check("a wall in front hides her", await _figure() == 0)
	print("captain-feet-golden: %d passed, %d failures" % [passed, failures])
	quit(1 if failures else 0)


## Pixels that are not the flat deck colour.
func _figure() -> int:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var data := img.get_data()
	var n := 0
	for k in range(0, data.size(), 3):
		n += int(data[k] > 30 or data[k + 2] > 30)
	return n


func _check(label: String, ok: bool) -> void:
	passed += int(ok)
	print("%s %s" % ["ok" if ok else "FAIL", label])
	failures += int(not ok)
