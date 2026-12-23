extends SceneTree
## D-242 VF3: the light on painted figures: always readable, warm by the spire, lit on the star's side.
const L := preload("res://interior/figure_light.gd")
var passed := 0
var failed := 0
func check(label: String, ok: bool) -> void:
	if ok: passed += 1
	else: failed += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])
func _initialize() -> void:
	var cam := Basis.IDENTITY
	var spire := Vector3(0, 1, 0)
	var dark := L.solve(0.0, Vector3.ONE, Vector3.UP, spire, cam)
	check("with no star the spire warms them", dark.light_tint.x > dark.light_tint.z and dark.rim_dir.is_equal_approx(Vector2(0, -1)))
	var ahead := Vector3(0.6, 0.3, -0.74).normalized()
	var sun := L.solve(1.27e5, Vector3(1, 0.95, 0.9), ahead, spire, cam)
	check("sunlight brightens them and edges the star's side", sun.light_tint.x > dark.light_tint.x and sun.rim_dir.x > 0.5 and sun.rim_colour.length() > 4.0 * dark.rim_colour.length())
	var side := L.solve(1.27e5, Vector3(1, 0.95, 0.9), Vector3(0.6, 0.3, 0.74).normalized(), spire, cam)
	check("a star behind them edges more than one behind the camera", sun.rim_colour.length() > side.rim_colour.length())
	var under := L.solve(1.27e5, Vector3.ONE, Vector3(0, -0.8, -0.6), spire, cam)
	check("a star under the deck does not light them", under.light_tint.is_equal_approx(dark.light_tint))
	var m := ShaderMaterial.new()
	m.shader = preload("res://interior/resident_life.gdshader")
	L.apply(m, sun, false)
	var plain: Vector2 = m.get_shader_parameter("rim_dir")
	L.apply(m, sun, true)
	check("a mirrored figure is edged on the same side of the screen", plain == sun.rim_dir and m.get_shader_parameter("rim_dir") == sun.rim_dir * Vector2(-1, 1))
	var uniforms := m.shader.get_shader_uniform_list().map(func(u: Dictionary) -> String: return u.name)
	check("every light value has a uniform in the shader", sun.keys().all(func(k: String) -> bool: return k in uniforms))
	var lowest := 9.0
	var ok := true
	for lux: float in [0.0, 1.0, 30.0, 1e3, 1e5, 1e9]:
		for hue: Vector3 in [Vector3.ONE, Vector3(1, 0.1, 0.0), Vector3(0.2, 0.4, 1)]:
			for d: Vector3 in [Vector3.UP, Vector3(1, 0, 0), Vector3(0, 0.1, -1).normalized()]:
				var r := L.solve(lux, hue, d, spire, cam)
				lowest = minf(lowest, minf(r.light_tint.x, minf(r.light_tint.y, r.light_tint.z)))
				ok = ok and r.light_tint.is_finite() and r.rim_colour.is_finite() and is_equal_approx(r.rim_dir.length(), 1.0)
	check("under any star they stay readable (darkest tint %.2f)" % lowest, ok and lowest >= L.FLOOR)
	print("figure-light: %d passed, %d failures" % [passed, failed])
	quit(1 if failed else 0)
