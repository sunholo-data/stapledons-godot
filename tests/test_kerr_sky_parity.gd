extends SceneTree
## R2-KERR K1.5 GPU Sky Shader vs Float64 CPU Reference Sub-Pixel Parity Suite.
## Run via $(SCRIPT_GATE) in mk/kerr.mk (`make kerr-sky-parity-test`).
##
## Proves:
##   1. sky/kerr_sky.gdshader parses cleanly as a Godot 4 sky shader and exposes every uniform
##      built by KerrTableLoader.uniforms_for_state().
##   2. Compact KRTL v1 binary table serialization, SHA-256 verification, finiteness audit,
##      equatorial symmetry, and DI-09 exact-match rejection (unsupported_spin / missing_assets /
##      asset_mismatch).
##   3. Float32 GPU texel lookup + double-float (hi+lo) split boundary + hybrid u(t) = ln(t) + 40t
##      4-point cubic Lagrange shader math matches float64 physics/kerr.gd to < 0.05 px with
##      0 false captures across a/M in {0.0, 0.5, 0.9, 0.998} and r in {10, 5, 3} r_s.
##   4. Zero-spin a/M = 0.0 matches Schwarzschild.shadow_angle & Schwarzschild.deflection_exact
##      to < 0.05 px with zero frame-dragging twist.
##   5. Moving ship frames (ZAMO, static hover, prograde/retrograde circular orbit, radial approach)
##      match float64 inverse aberration and ray-dependent Doppler transport g_total = g_Z * D_SR.

const VIEW_W := 1280
const VIEW_H := 720
const FOV_DEG := 66.0
const MAX_PX_ERR := 0.05

var passed := 0
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("  ok    %-64s %s" % [label, detail])
	else:
		failures += 1
		print("  FAIL  %-64s %s" % [label, detail])


func _px_rad() -> float:
	return deg_to_rad(FOV_DEG) / float(VIEW_H)


func _angle_between(a: Vector3, b: PackedFloat64Array) -> float:
	# Exact float64 atan2(|a x b|, a . b): avoids acos(1 - eps) ~ sqrt(2 eps) float32 precision loss.
	var ax := float(a.x)
	var ay := float(a.y)
	var az := float(a.z)
	var am := sqrt(ax * ax + ay * ay + az * az)
	if am > 0.0:
		ax /= am; ay /= am; az /= am
	var bx := b[0]
	var by := b[1]
	var bz := b[2]
	var cx := ay * bz - az * by
	var cy := az * bx - ax * bz
	var cz := ax * by - ay * bx
	var dot_v := ax * bx + ay * by + az * bz
	return atan2(sqrt(cx * cx + cy * cy + cz * cz), dot_v)


func test_shader_load_and_uniforms() -> void:
	print("1. sky/kerr_sky.gdshader compilation & uniform contract")
	var shader: Shader = load(KerrTableLoader.SHADER_PATH)
	check("kerr_sky.gdshader loads cleanly", shader != null and shader is Shader)
	if shader == null:
		return
	var code := shader.code
	check("shader_type sky declared", code.contains("shader_type sky;"))
	check("includes sky_frame.gdshaderinc", code.contains("#include \"res://sky/sky_frame.gdshaderinc\""))
	for fn_name in ["df_periodic_cubic", "kerr_boost_to_zamo", "kerr_eval_lens", "kerr_sky_from_angles", "kerr_frequency_ratio", "sky_world_to_galactic"]:
		check("shader defines/calls %s" % fn_name, code.contains(fn_name))
	var tbl := KerrTableLoader.get_or_bake_preset(5.0, 0.9, 64, 128)
	var bundle := KerrTableLoader.build_gpu_bundle(tbl, false)
	var uni := KerrTableLoader.uniforms_for_state(bundle, Vector3(0.0, 0.0, -1.0), Vector3.UP)
	var missing := []
	for k: String in uni:
		if not code.contains("uniform ") or not code.contains(" " + k):
			missing.append(k)
	check("all KerrTableLoader uniforms declared in kerr_sky.gdshader", missing.is_empty(),
		"count=%d missing=%s" % [uni.size(), str(missing)])
	var mat := ShaderMaterial.new()
	mat.shader = shader
	KerrTableLoader.apply_to_material(mat, uni)
	check("ShaderMaterial accepts all Kerr uniforms", absf(float(mat.get_shader_parameter("kerr_spin")) - 0.9) < 1.0e-6)


func test_binary_roundtrip_and_di09() -> void:
	print("2. KRTL v1 binary round-trip, SHA-256 & DI-09 exact-match guards")
	var tbl := KerrTableLoader.get_or_bake_preset(5.0, 0.9, 64, 128)
	check("bake_table r=5 s=0.9 ok", tbl.get("ok", false))
	var val := KerrTableLoader.validate_table(tbl)
	check("validate_table all finite + symmetric", val.get("ok", false), "texels=%d" % int(val.get("texels_checked", 0)))

	var tmp_dir := "/tmp/kerr_table_parity_test"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var bin_path := tmp_dir.path_join("kerr_r5_s0.9.bin")
	var json_path := tmp_dir.path_join("kerr_r5_s0.9.json")
	var saved := KerrTableLoader.save_table_bin(tbl, bin_path, json_path)
	check("save_table_bin writes KRTL v1 + manifest", saved.get("ok", false) and int(saved.get("bytes", 0)) > 1000,
		"bytes=%d sha256=%s" % [int(saved.get("bytes", 0)), str(saved.get("sha256", "")).substr(0, 12)])

	var loaded := KerrTableLoader.load_table_bin(bin_path, 0.9, 5.0, str(saved.get("sha256", "")))
	check("load_table_bin exact match passes", loaded.get("ok", false))
	if loaded.get("ok", false):
		var b_orig: PackedFloat32Array = tbl["boundary_f32"]
		var b_load: PackedFloat32Array = loaded["boundary_f32"]
		var l_orig: PackedFloat32Array = tbl["lens_f32"]
		var l_load: PackedFloat32Array = loaded["lens_f32"]
		check("binary round-trip boundary bit-identical", b_orig == b_load)
		check("binary round-trip lens bit-identical", l_orig == l_load)

	# DI-09 refusal cases: unsupported_spin, missing_assets, asset_mismatch (spin + sha256)
	var r_unsup := KerrTableLoader.load_table_bin(bin_path, 0.999, 5.0)
	check("DI-09 unsupported_spin (>0.998) refused", not r_unsup.get("ok", true) and r_unsup.get("reason", "") == "unsupported_spin")
	var r_miss := KerrTableLoader.load_table_bin(tmp_dir.path_join("does_not_exist.bin"), 0.9, 5.0)
	check("DI-09 missing_assets refused", not r_miss.get("ok", true) and r_miss.get("reason", "") == "missing_assets")
	var r_spin := KerrTableLoader.load_table_bin(bin_path, 0.900001, 5.0)
	check("DI-09 exact binary64 spin mismatch refused (no nearest spin)", not r_spin.get("ok", true) and r_spin.get("reason", "") == "asset_mismatch")
	var r_sha := KerrTableLoader.load_table_bin(bin_path, 0.9, 5.0, "0000000000000000000000000000000000000000000000000000000000000000")
	check("DI-09 sha256 mismatch refused", not r_sha.get("ok", true) and r_sha.get("reason", "") == "asset_mismatch")

	DirAccess.remove_absolute(bin_path)
	DirAccess.remove_absolute(json_path)


func _audit_viewport_parity(label: String, r_rs: float, spin: float, v_zamo: PackedFloat64Array,
		n_chi: int = 96, n_cols: int = 256) -> Dictionary:
	var tbl := KerrTableLoader.get_or_bake_preset(r_rs, spin, n_chi, n_cols)
	var bundle := KerrTableLoader.build_gpu_bundle(tbl, false)
	var hole_dir := Vector3(0.0, 0.0, -1.0)
	var uni := KerrTableLoader.uniforms_for_state(bundle, hole_dir, Vector3.UP, v_zamo)
	var er: Vector3 = uni["kerr_basis_r"]
	var eth: Vector3 = uni["kerr_basis_theta"]
	var eph: Vector3 = uni["kerr_basis_phi"]
	var grid: Dictionary = tbl["grid"]
	var u := 2.0 * r_rs
	var g_z64 := Kerr.gamma_velocity(v_zamo)
	var neg_v64 := PackedFloat64Array([-v_zamo[0], -v_zamo[1], -v_zamo[2]])
	var px_rad := _px_rad()

	var f_px := 0.5 * float(VIEW_H) / tan(deg_to_rad(FOV_DEG) * 0.5)
	var cx := float(VIEW_W) * 0.5
	var cy := float(VIEW_H) * 0.5
	var max_px_err := 0.0
	var max_g_rel := 0.0
	var false_captures := 0
	var escaped_rays := 0
	var captured_rays := 0

	# Dense 25 x 15 grid across 1280x720 viewport + targeted prograde/retrograde/polar rays.
	for gy in range(15):
		var py := float(gy + 0.5) / 15.0 * float(VIEW_H)
		var dy := (cy - py) / f_px
		for gx in range(25):
			var px := float(gx + 0.5) / 25.0 * float(VIEW_W)
			var dx := (px - cx) / f_px
			var n_ship_world := Vector3(dx, dy, -1.0).normalized()
			var sh := KerrTableLoader.eval_shader_f32(bundle, uni, n_ship_world)

			# Float64 CPU reference on the exact same ship ray
			var n_ship_local64 := PackedFloat64Array([
				float(n_ship_world.x) * float(er.x) + float(n_ship_world.y) * float(er.y) + float(n_ship_world.z) * float(er.z),
				float(n_ship_world.x) * float(eth.x) + float(n_ship_world.y) * float(eth.y) + float(n_ship_world.z) * float(eth.z),
				float(n_ship_world.x) * float(eph.x) + float(n_ship_world.y) * float(eph.y) + float(n_ship_world.z) * float(eph.z)
			])
			var n_z64 := Kerr.boost_source(n_ship_local64, neg_v64, g_z64)
			var psi64 := atan2(sqrt(n_z64[1] * n_z64[1] + n_z64[2] * n_z64[2]), -n_z64[0])
			var chi64 := fposmod(atan2(n_z64[1], n_z64[2]), TAU)
			var cpu := Kerr.eval_equatorial_grid(grid, psi64, chi64)

			if cpu["captured"] != sh["captured"]:
				false_captures += 1
				continue
			if cpu["captured"]:
				captured_rays += 1
				continue
			escaped_rays += 1
			var ang_err := _angle_between(sh["sky_local"], cpu["sky"])
			var px_err := ang_err / px_rad
			max_px_err = maxf(max_px_err, px_err)
			var g64 := Kerr.frequency_ratio(u, spin, n_z64, v_zamo)
			var g_rel := absf(float(sh["g_shift"]) - g64) / maxf(absf(g64), 1.0e-12)
			max_g_rel = maxf(max_g_rel, g_rel)

	check("%s: 0 false captures (%d cap / %d esc)" % [label, captured_rays, escaped_rays], false_captures == 0,
		"false=%d" % false_captures)
	check("%s: max_px_err < 0.05 px" % label, max_px_err < MAX_PX_ERR and escaped_rays > 100,
		"max_px=%.5f px (%s rad)" % [max_px_err, String.num_scientific(max_px_err * px_rad)])
	check("%s: Doppler g_total parity < 1e-4 rel" % label, max_g_rel < 1.0e-4,
		"max_g_rel=%s" % String.num_scientific(max_g_rel))
	return {"max_px_err": max_px_err, "max_g_rel": max_g_rel, "false_captures": false_captures, "escaped": escaped_rays, "captured": captured_rays}


func test_preset_spin_and_radius_parity() -> void:
	print("3. GPU shader vs CPU float64 parity across spins (0, 0.5, 0.9, 0.998) & radii (10, 5, 3 r_s)")
	var zamo0 := PackedFloat64Array([0.0, 0.0, 0.0])
	# Bake once per preset (reused by moving-frame tests via KerrTableLoader cache).
	_audit_viewport_parity("r=5 s=0.000 ZAMO", 5.0, 0.0, zamo0, 48, 128)
	_audit_viewport_parity("r=5 s=0.500 ZAMO", 5.0, 0.5, zamo0, 48, 128)
	_audit_viewport_parity("r=5 s=0.900 ZAMO", 5.0, 0.9, zamo0, 64, 128)
	_audit_viewport_parity("r=5 s=0.998 ZAMO", 5.0, 0.998, zamo0, 48, 128)
	_audit_viewport_parity("r=10 s=0.998 ZAMO", 10.0, 0.998, zamo0, 48, 128)
	_audit_viewport_parity("r=3 s=0.998 ZAMO", 3.0, 0.998, zamo0, 48, 128)


func test_zero_spin_schwarzschild_match() -> void:
	print("4. Zero-spin a/M = 0.0 shader matches Schwarzschild exact (< 0.05 px, 0 twist)")
	var r_rs := 3.0
	var tbl := KerrTableLoader.get_or_bake_preset(r_rs, 0.0, 48, 128)
	var bundle := KerrTableLoader.build_gpu_bundle(tbl, false)
	var uni := KerrTableLoader.uniforms_for_state(bundle, Vector3(0.0, 0.0, -1.0), Vector3.UP)
	var er: Vector3 = uni["kerr_basis_r"]
	var eth: Vector3 = uni["kerr_basis_theta"]
	var eph: Vector3 = uni["kerr_basis_phi"]
	var synge := Schwarzschild.shadow_angle(r_rs)
	var px_rad := _px_rad()
	var max_bend_px := 0.0
	var max_twist := 0.0
	var false_caps := 0

	for k_i in 12:
		var chi := TAU * float(k_i) / 12.0 + 0.13
		for j in 20:
			var psi := synge + 0.002 + (PI - synge - 0.02) * float(j) / 19.0
			var n_world := (-er * cos(psi) + eth * (sin(psi) * sin(chi)) + eph * (sin(psi) * cos(chi))).normalized()
			var sh := KerrTableLoader.eval_shader_f32(bundle, uni, n_world)
			if sh["captured"]:
				false_caps += 1
			else:
				var darwin := Schwarzschild.deflection_exact(r_rs, psi)
				max_bend_px = maxf(max_bend_px, absf(float(sh["bend"]) - darwin) / px_rad)
				max_twist = maxf(max_twist, absf(float(sh["twist"])))
	check("a=0 r=3: 0 false captures outside Synge", false_caps == 0, "false=%d" % false_caps)
	check("a=0 r=3: bend vs Schwarzschild.deflection_exact < 0.05 px", max_bend_px < MAX_PX_ERR,
		"max_bend_px=%.5f px" % max_bend_px)
	check("a=0 r=3: zero frame-dragging twist (< 1e-6 rad)", max_twist < 1.0e-6,
		"max_twist=%s" % String.num_scientific(max_twist))


func test_moving_ship_frames_and_doppler() -> void:
	print("5. Ship-frame boosts (hover, prograde/retrograde orbit, radial approach) & Doppler")
	var r_rs := 5.0
	var u := 2.0 * r_rs
	var spin := 0.9
	_audit_viewport_parity("r=5 s=0.9 STATIC HOVER", r_rs, spin, Kerr.static_velocity(u, spin), 64, 128)
	_audit_viewport_parity("r=5 s=0.9 PROGRADE ORBIT", r_rs, spin, Kerr.circular_velocity(u, spin, 1.0), 64, 128)
	_audit_viewport_parity("r=5 s=0.9 RETROGRADE ORBIT", r_rs, spin, Kerr.circular_velocity(u, spin, -1.0), 64, 128)
	_audit_viewport_parity("r=5 s=0.9 RADIAL APPROACH b=-0.5", r_rs, spin, Kerr.radial_velocity(u, spin, -0.5), 64, 128)

	# Verify static hover blueshift is ray-independent == 1 / static_clock_rate_kerr
	var tbl := KerrTableLoader.get_or_bake_preset(r_rs, spin, 64, 128)
	var bundle := KerrTableLoader.build_gpu_bundle(tbl, false)
	var uni := KerrTableLoader.uniforms_for_state(bundle, Vector3(0.0, 0.0, -1.0), Vector3.UP, Kerr.static_velocity(u, spin))
	var want_hover_g := 1.0 / Kerr.static_clock_rate_kerr(u, 0.0, spin)
	var max_hover_g_err := 0.0
	for dx in [-0.7, -0.45, 0.45, 0.7]:
		for dy in [-0.4, 0.0, 0.4]:
			var sh := KerrTableLoader.eval_shader_f32(bundle, uni, Vector3(dx, dy, -1.0).normalized())
			if not sh["captured"]:
				max_hover_g_err = maxf(max_hover_g_err, absf(float(sh["g_shift"]) - want_hover_g))
	check("static hover g_total is ray-independent == 1/static_clock", max_hover_g_err < 1.0e-5,
		"want=%.6f max_err=%s" % [want_hover_g, String.num_scientific(max_hover_g_err)])

	# Direct Carter ground-truth spot check vs shader output (proving end-to-end shader -> Carter!)
	var max_carter_px := 0.0
	var px_rad := _px_rad()
	var uni_z := KerrTableLoader.uniforms_for_state(bundle, Vector3(0.0, 0.0, -1.0), Vector3.UP)
	for ray_v: Vector3 in [Vector3(-0.42, 0.12, -1.0), Vector3(0.55, 0.25, -1.0), Vector3(0.05, 0.60, -1.0), Vector3(-0.75, -0.35, -1.0)]:
		var n_w := ray_v.normalized()
		var sh := KerrTableLoader.eval_shader_f32(bundle, uni_z, n_w)
		var n_z := Kerr.screen_dir(float(sh["psi"]), float(sh["chi"]))
		var tr := Kerr.trace_lens(u, spin, n_z, 0.005)
		if tr.get("ok", false) and not sh["captured"]:
			max_carter_px = maxf(max_carter_px, _angle_between(sh["sky_local"], tr["sky"]) / px_rad)
	check("GPU shader vs direct Carter trace_lens < 0.05 px", max_carter_px < MAX_PX_ERR,
		"max_carter_px=%.5f px" % max_carter_px)


func _init() -> void:
	test_shader_load_and_uniforms()
	test_binary_roundtrip_and_di09()
	test_preset_spin_and_radius_parity()
	test_zero_spin_schwarzschild_match()
	test_moving_ship_frames_and_doppler()
	print("kerr-sky-parity: %d passed, %d failures" % [passed, failures])
	quit(0 if failures == 0 else 1)
