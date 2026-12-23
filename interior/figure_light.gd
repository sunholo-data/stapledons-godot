class_name FigureLight
extends RefCounted
## D-242 VF3, D-248 (Mark, 2026-12-23): light falls on the painted people. The figures stay display-referred
## (R3-TRUE-PROCESSED, eval B2): this is presentation, not photometry, and it is the same in True and
## Processed. The star's seen illuminance sets how much of its colour and edge light they take; with no
## star near they take the spire's warmth. The tint never falls below FLOOR, so they always read.
const StarLight := preload("res://demos/ship_star_light.gd")
const SPIRE := Color(1.0, 0.80, 0.58) # ship_lighting.gd SPIRE_COLOUR
const DIM := 0.86 # brightness with no star
const BRIGHT := 1.14 # in full sunlight
const FLOOR := 0.70
const RIM_STAR := 0.95
const RIM_SPIRE := 0.16


## seen_lux, the star's linear colour (unit max) and its direction in ship axes; the spire's direction from
## the figure; the camera's basis. Returns light_tint, rim_colour (Vector3, linear) and rim_dir (Vector2).
static func solve(seen_lux: float, star_colour: Vector3, star_dir: Vector3, spire_dir: Vector3, cam: Basis) -> Dictionary:
	var level := StarLight.level_of(seen_lux) * smoothstep(-0.15, 0.05, star_dir.y) # below the deck it lights nobody
	var spire_linear := SPIRE.srgb_to_linear()
	var warm := Vector3(spire_linear.r, spire_linear.g, spire_linear.b)
	var hue := Vector3.ONE.lerp(warm, 0.16 * (1.0 - level)).lerp(star_colour, 0.22 * level)
	var tint := (hue * lerpf(DIM, BRIGHT, level)).max(Vector3.ONE * FLOOR)
	var from := star_dir if level > 0.05 else spire_dir
	var behind := 0.5 + 0.5 * clampf(-from.dot(cam.z), 0.0, 1.0) # a light behind the figure rims it most
	var flat := Vector2(from.dot(cam.x), -from.dot(cam.y))
	var rim := star_colour * RIM_STAR * level + warm * RIM_SPIRE * (1.0 - level)
	return {"light_tint": tint, "rim_colour": rim * behind, "rim_dir": flat.normalized() if flat.length() > 0.05 else Vector2(0, -1)}


## The same from the running ship, for a figure standing at `at`. {} when the ship has no star light rig.
static func on_ship(demo: Node, at: Vector3) -> Dictionary:
	var star: Variant = demo.get("star_light")
	if star == null or not demo.get("camera") is Camera3D:
		return {}
	var spire := Vector3(-at.x, 6.0, -at.z).normalized()
	return solve(float(star.target.get("seen_lux", 0.0)) if star.energy > 0.0 else 0.0, star.colour, star.interior_dir, spire, demo.camera.global_basis)


## `mirrored`: the sprite is drawn with flip_h, so its picture's u runs right to left on screen.
static func apply(material: ShaderMaterial, light: Dictionary, mirrored := false) -> void:
	for key: String in light:
		material.set_shader_parameter(key, light[key] * Vector2(-1, 1) if key == "rim_dir" and mirrored else light[key])
