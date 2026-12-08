class_name KerrTableLoader
extends RefCounted
## R2-KERR K1.5 GPU Table Loader, Binary Serializer, Uniform Builder & Float32 Shader Mirror.
##
## Loads or bakes compact hi+lo boundary-fixed equatorial Kerr lens tables matching
## tools/kerr_table/kerr_table.ail and physics/kerr.gd (sunholo/relativity 0.14.0),
## uploads them to RGBAF/RGF GPU textures for sky/kerr_sky.gdshader, enforces DI-09 exact
## binary64 spin/hash asset matching, and mirrors the shader's float32 texel path for
## headless sub-pixel parity verification (tests/test_kerr_sky_parity.gd).

const MAGIC := "KRTL"
const FORMAT_VERSION := 1
const SHADER_PATH := "res://sky/kerr_sky.gdshader"
const MAX_TABLE_SPIN := 0.998
const PRESET_SPINS := [0.0, 0.5, 0.9, 0.998]
const PRESET_RADII_RS := [10.0, 5.0, 3.0]
const DEFAULT_N_CHI := 96
const DEFAULT_N_COLS := 256
const DEFAULT_ALPHA := 40.0

static var _cache := {}


static func preset_key(r_rs: float, spin: float, n_chi: int = DEFAULT_N_CHI, n_cols: int = DEFAULT_N_COLS) -> String:
	return "r%.6f_s%.6f_%dx%d" % [r_rs, spin, n_chi, n_cols]


## Bake an equatorial Kerr table (split hi+lo F32 boundary + hybrid u(t) = ln(t) + 40t regularised channels).
static func bake_table(r_rs: float, spin: float, n_chi: int = DEFAULT_N_CHI,
		n_cols: int = DEFAULT_N_COLS, step: float = Kerr.DEFAULT_STEP,
		alpha: float = DEFAULT_ALPHA) -> Dictionary:
	if not Kerr.valid_spin(spin) or spin > MAX_TABLE_SPIN:
		return {"ok": false, "reason": "unsupported_spin", "error": "spin %.6f outside [0, %.3f]" % [spin, MAX_TABLE_SPIN]}
	if r_rs < 2.0 or r_rs > 1000000.0:
		return {"ok": false, "reason": "asset_mismatch", "error": "radius %.3f r_s outside [2, 1e6]" % r_rs}
	var u := 2.0 * r_rs
	var grid := Kerr.bake_equatorial_grid(u, spin, n_chi, n_cols, step, alpha)
	if not grid.get("ok", false):
		return {"ok": false, "reason": "asset_mismatch", "error": str(grid.get("error", "bake_failed"))}
	var boundary_f32 := PackedFloat32Array()
	boundary_f32.resize(n_chi * 4)
	var lens_f32 := PackedFloat32Array()
	lens_f32.resize(n_chi * n_cols * 2)
	var rows: Array = grid["rows"]
	for k in n_chi:
		var row: Dictionary = rows[k]
		boundary_f32[k * 4 + 0] = float(row["psi_b_hi"])
		boundary_f32[k * 4 + 1] = float(row["psi_b_lo"])
		boundary_f32[k * 4 + 2] = float(row["a_bend"])
		boundary_f32[k * 4 + 3] = float(row["a_twist"])
		var rb: PackedFloat32Array = row["r_bend"]
		var rt: PackedFloat32Array = row["r_twist"]
		var row_off := k * n_cols * 2
		for col in n_cols:
			lens_f32[row_off + col * 2 + 0] = rb[col]
			lens_f32[row_off + col * 2 + 1] = rt[col]
	var table := {
		"ok": true,
		"format_version": FORMAT_VERSION,
		"u": u,
		"r_rs": r_rs,
		"spin": spin,
		"alpha": alpha,
		"n_chi": n_chi,
		"n_cols": n_cols,
		"boundary_f32": boundary_f32,
		"lens_f32": lens_f32,
		"grid": grid
	}
	var check := validate_table(table)
	if not check.get("ok", false):
		return check
	return table


## Return a cached baked table for (r_rs, spin, n_chi, n_cols), baking on first access.
static func get_or_bake_preset(r_rs: float, spin: float, n_chi: int = DEFAULT_N_CHI,
		n_cols: int = DEFAULT_N_COLS, step: float = Kerr.DEFAULT_STEP) -> Dictionary:
	var key := preset_key(r_rs, spin, n_chi, n_cols)
	if _cache.has(key):
		return _cache[key]
	var tbl := bake_table(r_rs, spin, n_chi, n_cols, step, DEFAULT_ALPHA)
	if tbl.get("ok", false):
		_cache[key] = tbl
	return tbl


static func clear_cache() -> void:
	_cache.clear()


## Validate every boundary and lens texel for finiteness, boundary range (0, pi), and
## equatorial reflection symmetry psi_b(chi) == psi_b(-chi).
static func validate_table(table: Dictionary) -> Dictionary:
	if not table.get("ok", false):
		return {"ok": false, "reason": str(table.get("reason", "asset_mismatch")), "error": str(table.get("error", "invalid_table"))}
	var n_chi: int = int(table.get("n_chi", 0))
	var n_cols: int = int(table.get("n_cols", 0))
	var boundary: PackedFloat32Array = table.get("boundary_f32", PackedFloat32Array())
	var lens: PackedFloat32Array = table.get("lens_f32", PackedFloat32Array())
	if n_chi < 8 or n_cols < 8 or boundary.size() != n_chi * 4 or lens.size() != n_chi * n_cols * 2:
		return {"ok": false, "reason": "asset_mismatch", "error": "dimension_mismatch"}
	for k in n_chi:
		var hi := float(boundary[k * 4 + 0])
		var lo := float(boundary[k * 4 + 1])
		var ab := float(boundary[k * 4 + 2])
		var at := float(boundary[k * 4 + 3])
		if not (is_finite(hi) and is_finite(lo) and is_finite(ab) and is_finite(at)):
			return {"ok": false, "reason": "asset_mismatch", "error": "nonfinite_boundary_%d" % k}
		var psi_b := hi + lo
		if not (psi_b > 0.0 and psi_b < PI):
			return {"ok": false, "reason": "asset_mismatch", "error": "boundary_range_%d" % k}
	for k in range(1, n_chi / 2):
		var p_pos := float(boundary[k * 4 + 0]) + float(boundary[k * 4 + 1])
		var p_neg := float(boundary[(n_chi - k) * 4 + 0]) + float(boundary[(n_chi - k) * 4 + 1])
		if absf(p_pos - p_neg) > 1.0e-12:
			return {"ok": false, "reason": "asset_mismatch", "error": "equatorial_symmetry_%d" % k}
	for i in lens.size():
		if not is_finite(float(lens[i])):
			return {"ok": false, "reason": "asset_mismatch", "error": "nonfinite_lens_%d" % i}
	return {"ok": true, "reason": "ok", "texels_checked": boundary.size() + lens.size()}


## Serialize a baked equatorial table to compact binary KRTL v1 (+ optional JSON manifest)
## and return its SHA-256 hex digest.
static func save_table_bin(table: Dictionary, bin_path: String, manifest_path: String = "") -> Dictionary:
	var valid := validate_table(table)
	if not valid.get("ok", false):
		return valid
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.put_data(MAGIC.to_ascii_buffer())
	buf.put_u32(FORMAT_VERSION)
	buf.put_double(float(table["u"]))
	buf.put_double(float(table["spin"]))
	buf.put_double(float(table["alpha"]))
	buf.put_u32(int(table["n_chi"]))
	buf.put_u32(int(table["n_cols"]))
	var b_bytes := (table["boundary_f32"] as PackedFloat32Array).to_byte_array()
	var l_bytes := (table["lens_f32"] as PackedFloat32Array).to_byte_array()
	buf.put_data(b_bytes)
	buf.put_data(l_bytes)
	var raw := buf.data_array
	var fa := FileAccess.open(bin_path, FileAccess.WRITE)
	if fa == null:
		return {"ok": false, "reason": "missing_assets", "error": "cannot_write_%s" % bin_path}
	fa.store_buffer(raw)
	fa.close()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	var sha256 := ctx.finish().hex_encode()
	if manifest_path != "":
		var manifest := {
			"schema": "r2-kerr-table-v1",
			"relativity_package": "sunholo/relativity@0.14.0",
			"u": float(table["u"]),
			"r_rs": float(table["r_rs"]),
			"spin": float(table["spin"]),
			"alpha": float(table["alpha"]),
			"n_chi": int(table["n_chi"]),
			"n_cols": int(table["n_cols"]),
			"bytes": raw.size(),
			"sha256": sha256
		}
		var mf := FileAccess.open(manifest_path, FileAccess.WRITE)
		if mf != null:
			mf.store_string(JSON.stringify(manifest, "  ") + "\n")
			mf.close()
	return {"ok": true, "bytes": raw.size(), "sha256": sha256, "path": bin_path}


## Load a binary KRTL v1 table with strict DI-09 verification (exact binary64 spin, radius,
## optional sha256 pin, and full-table finiteness check).
static func load_table_bin(bin_path: String, expected_spin: float, expected_r_rs: float = -1.0,
		expected_sha256: String = "") -> Dictionary:
	if not Kerr.valid_spin(expected_spin) or expected_spin > MAX_TABLE_SPIN:
		return {"ok": false, "reason": "unsupported_spin", "error": "spin %.6f outside [0, %.3f]" % [expected_spin, MAX_TABLE_SPIN]}
	if not FileAccess.file_exists(bin_path):
		return {"ok": false, "reason": "missing_assets", "error": "missing_%s" % bin_path}
	var raw := FileAccess.get_file_as_bytes(bin_path)
	if raw.size() < 40:
		return {"ok": false, "reason": "asset_mismatch", "error": "truncated_header"}
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	var sha256 := ctx.finish().hex_encode()
	if expected_sha256 != "" and sha256 != expected_sha256:
		return {"ok": false, "reason": "asset_mismatch", "error": "sha256_mismatch"}
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.data_array = raw
	var magic_bytes := buf.get_data(4)[1] as PackedByteArray
	if magic_bytes.get_string_from_ascii() != MAGIC:
		return {"ok": false, "reason": "asset_mismatch", "error": "bad_magic"}
	var ver := buf.get_u32()
	if ver != FORMAT_VERSION:
		return {"ok": false, "reason": "asset_mismatch", "error": "bad_version_%d" % ver}
	var u := buf.get_double()
	var spin := buf.get_double()
	var alpha := buf.get_double()
	var n_chi := int(buf.get_u32())
	var n_cols := int(buf.get_u32())
	# Exact binary64 spin match (DI-09: never nearest spin or rounded lookup key).
	if spin != expected_spin:
		return {"ok": false, "reason": "asset_mismatch", "error": "spin_mismatch_%s_vs_%s" % [String.num_scientific(spin), String.num_scientific(expected_spin)]}
	if expected_r_rs > 0.0 and u != 2.0 * expected_r_rs:
		return {"ok": false, "reason": "asset_mismatch", "error": "radius_mismatch"}
	var b_len := n_chi * 4 * 4
	var l_len := n_chi * n_cols * 2 * 4
	if raw.size() != 40 + b_len + l_len:
		return {"ok": false, "reason": "asset_mismatch", "error": "payload_length_mismatch"}
	var boundary_f32 := raw.slice(40, 40 + b_len).to_float32_array()
	var lens_f32 := raw.slice(40 + b_len, 40 + b_len + l_len).to_float32_array()
	var table := {
		"ok": true,
		"format_version": ver,
		"u": u,
		"r_rs": u * 0.5,
		"spin": spin,
		"alpha": alpha,
		"n_chi": n_chi,
		"n_cols": n_cols,
		"boundary_f32": boundary_f32,
		"lens_f32": lens_f32,
		"sha256": sha256
	}
	var valid := validate_table(table)
	if not valid.get("ok", false):
		return valid
	return table


## Build GPU Image + ImageTexture pair (RGBAF boundary + RGF regularised lens channels).
static func build_gpu_bundle(table: Dictionary, create_textures: bool = true) -> Dictionary:
	var valid := validate_table(table)
	if not valid.get("ok", false):
		return valid
	var n_chi: int = int(table["n_chi"])
	var n_cols: int = int(table["n_cols"])
	var boundary_img := Image.create_from_data(n_chi, 1, false, Image.FORMAT_RGBAF, (table["boundary_f32"] as PackedFloat32Array).to_byte_array())
	var lens_img := Image.create_from_data(n_cols, n_chi, false, Image.FORMAT_RGF, (table["lens_f32"] as PackedFloat32Array).to_byte_array())
	var out := {
		"ok": true,
		"u": float(table["u"]),
		"r_rs": float(table["r_rs"]),
		"spin": float(table["spin"]),
		"alpha": float(table["alpha"]),
		"n_chi": n_chi,
		"n_cols": n_cols,
		"boundary_image": boundary_img,
		"lens_image": lens_img,
		"boundary_tex": ImageTexture.create_from_image(boundary_img) if create_textures else null,
		"lens_tex": ImageTexture.create_from_image(lens_img) if create_textures else null
	}
	return out


## Orthonormal equatorial ZAMO spatial basis (e_r, e_theta, e_phi) in Godot world space.
## hole_dir_world points TOWARD the hole (so e_r = -hole_dir_world).
## spin_axis_world points along black-hole angular momentum +J (so e_theta = -spin_axis).
static func zamo_basis(hole_dir_world: Vector3, spin_axis_world: Vector3 = Vector3.UP) -> Dictionary:
	var er := -hole_dir_world.normalized()
	var axis := spin_axis_world - er * spin_axis_world.dot(er)
	if axis.length() < 1.0e-6:
		axis = Vector3.RIGHT - er * Vector3.RIGHT.dot(er)
	var eth := -axis.normalized()
	var eph := er.cross(eth).normalized()
	return {"e_r": er, "e_theta": eth, "e_phi": eph}


## Build the full sky/kerr_sky.gdshader uniform dictionary from float64 physics quantities.
static func uniforms_for_state(bundle: Dictionary, hole_dir_world: Vector3,
		spin_axis_world: Vector3 = Vector3.UP, v_zamo: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0]),
		opts: Dictionary = {}) -> Dictionary:
	var u: float = float(bundle["u"])
	var s: float = float(bundle["spin"])
	var basis := zamo_basis(hole_dir_world, spin_axis_world)
	var frame := Kerr.metric_frame(u, s)
	var gamma_z := Kerr.gamma_velocity(v_zamo)
	var omb_z := Kerr.one_minus_beta_velocity(v_zamo)
	var out := {
		"kerr_on": true,
		"kerr_u": u,
		"kerr_spin": s,
		"kerr_alpha": float(bundle["alpha"]),
		"kerr_n_chi": int(bundle["n_chi"]),
		"kerr_n_cols": int(bundle["n_cols"]),
		"kerr_boundary_tex": bundle["boundary_tex"],
		"kerr_lens_tex": bundle["lens_tex"],
		"kerr_basis_r": basis["e_r"],
		"kerr_basis_theta": basis["e_theta"],
		"kerr_basis_phi": basis["e_phi"],
		"kerr_v_zamo": Vector3(v_zamo[0], v_zamo[1], v_zamo[2]),
		"kerr_gamma_zamo": gamma_z,
		"kerr_one_minus_beta_zamo": omb_z,
		"kerr_lapse": float(frame["lapse"]),
		"kerr_omega": float(frame["omega"]),
		"kerr_h": float(frame["h"]),
		"kerr_photon_ring_gain": float(opts.get("photon_ring_gain", 0.35)),
		"use_panorama": bool(opts.get("use_panorama", false)),
		"grid_on": bool(opts.get("grid_on", false)),
		"starfield_on": bool(opts.get("starfield_on", true)),
		"exposure": float(opts.get("exposure", 1.0)),
		"screen_px_rad": float(opts.get("screen_px_rad", 0.0016))
	}
	return out


static func apply_to_material(mat: ShaderMaterial, uniforms: Dictionary) -> void:
	for k: String in uniforms:
		mat.set_shader_parameter(k, uniforms[k])


# ---------------------------------------------------------------- Exact Float32 GPU Shader Mirror
# Executes the identical float32 texel reads and double-float (hi+lo) GLSL math of
# sky/kerr_sky.gdshader so headless tests verify GPU-vs-CPU parity to < 0.05 px.

static func _f32(x: float) -> float:
	return Kerr.round_f32(x)


static func _df_two_sum_f32(x: float, y: float) -> Vector2:
	var xf := _f32(x)
	var yf := _f32(y)
	var sf := _f32(xf + yf)
	var vf := _f32(sf - xf)
	var err := _f32(_f32(xf - _f32(sf - vf)) + _f32(yf - vf))
	return Vector2(sf, err)


static func _df_add_f32(a: Vector2, q: Vector2) -> Vector2:
	var s := _df_two_sum_f32(a.x, q.x)
	return _df_two_sum_f32(s.x, _f32(_f32(s.y + a.y) + q.y))


static func _df_two_prod_f32(x: float, y: float) -> Vector2:
	var xf := _f32(x)
	var yf := _f32(y)
	var p := _f32(xf * yf)
	var cx := _f32(4097.0 * xf)
	var cy := _f32(4097.0 * yf)
	var xh := _f32(cx - _f32(cx - xf))
	var xl := _f32(xf - xh)
	var yh := _f32(cy - _f32(cy - yf))
	var yl := _f32(yf - yh)
	var err := _f32(_f32(_f32(_f32(xh * yh) - p) + _f32(xh * yl) + _f32(xl * yh)) + _f32(xl * yl))
	return Vector2(p, err)


static func _df_scale_f32(a: Vector2, w: float) -> Vector2:
	var p := _df_two_prod_f32(a.x, w)
	return _df_two_sum_f32(p.x, _f32(p.y + _f32(a.y * _f32(w))))


static func _cubic_weights_f32(sf: float) -> PackedFloat32Array:
	var s := _f32(sf)
	var w0 := _f32(-s * _f32(s - 1.0) * _f32(s - 2.0) / 6.0)
	var w1 := _f32(_f32(s + 1.0) * _f32(s - 1.0) * _f32(s - 2.0) * 0.5)
	var w2 := _f32(-_f32(s + 1.0) * s * _f32(s - 2.0) * 0.5)
	var w3 := _f32(_f32(s + 1.0) * s * _f32(s - 1.0) / 6.0)
	return PackedFloat32Array([w0, w1, w2, w3])


static func _df_periodic_cubic_f32(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, sf: float) -> Vector2:
	var w := _cubic_weights_f32(sf)
	var acc := _df_scale_f32(p0, w[0])
	acc = _df_add_f32(acc, _df_scale_f32(p1, w[1]))
	acc = _df_add_f32(acc, _df_scale_f32(p2, w[2]))
	acc = _df_add_f32(acc, _df_scale_f32(p3, w[3]))
	return acc


static func _log_tanh_f32(t: float) -> float:
	var tf := _f32(t)
	if tf < 9.0:
		return _f32(log(tanh(maxf(tf, 1.0e-16))))
	return _f32(-2.0 * exp(_f32(-2.0 * tf)))


static func _cubic_col_f32(lens_img: Image, n_cols: int, row_k: int, col_f: float) -> Vector2:
	var cc := clampf(_f32(col_f), 0.0, float(n_cols - 1))
	var idx := int(floor(cc))
	var base := clampi(idx - 1, 0, n_cols - 4)
	var sf := _f32(cc - float(base + 1))
	var w := _cubic_weights_f32(sf)
	var c0 := lens_img.get_pixel(base, row_k)
	var c1 := lens_img.get_pixel(base + 1, row_k)
	var c2 := lens_img.get_pixel(base + 2, row_k)
	var c3 := lens_img.get_pixel(base + 3, row_k)
	var rx := _f32(w[0] * c0.r + w[1] * c1.r + w[2] * c2.r + w[3] * c3.r)
	var ry := _f32(w[0] * c0.g + w[1] * c1.g + w[2] * c2.g + w[3] * c3.g)
	return Vector2(rx, ry)


## Mirror of sky/kerr_sky.gdshader `kerr_boost_to_zamo` in float32.
static func boost_to_zamo_f32(n_ship: Vector3, v_zamo: Vector3, gamma_z: float, omb_z: float) -> Vector3:
	var v_mag := _f32(v_zamo.length())
	if v_mag <= 1.0e-12:
		return n_ship.normalized()
	var neg_v := -v_zamo
	var d := _f32(n_ship.dot(neg_v))
	var c := _f32(d / v_mag)
	var term := _f32(omb_z + _f32(v_mag * _f32(1.0 + c))) if c < 0.0 else _f32(1.0 + d)
	var den := _f32(gamma_z * term)
	var fac := _f32(_f32(gamma_z * _f32(gamma_z / _f32(gamma_z + 1.0))) * d + gamma_z)
	return ((n_ship + neg_v * fac) / maxf(den, 1.0e-12)).normalized()


## Mirror of sky/kerr_sky.gdshader `kerr_eval_lens` + `kerr_sky_from_angles` + `kerr_frequency_ratio`
## reading directly from the uploaded RGBAF/RGF GPU Image texels in float32 precision.
static func eval_shader_f32(bundle: Dictionary, uniforms: Dictionary, n_ship_world: Vector3) -> Dictionary:
	var boundary_img: Image = bundle["boundary_image"]
	var lens_img: Image = bundle["lens_image"]
	var n_chi: int = int(uniforms["kerr_n_chi"])
	var n_cols: int = int(uniforms["kerr_n_cols"])
	var u_f := _f32(float(uniforms["kerr_u"]))
	var s_f := _f32(float(uniforms["kerr_spin"]))
	var alpha_f := _f32(float(uniforms["kerr_alpha"]))
	var er: Vector3 = uniforms["kerr_basis_r"]
	var eth: Vector3 = uniforms["kerr_basis_theta"]
	var eph: Vector3 = uniforms["kerr_basis_phi"]
	var v_zamo: Vector3 = uniforms["kerr_v_zamo"]
	var gamma_z := _f32(float(uniforms["kerr_gamma_zamo"]))
	var omb_z := _f32(float(uniforms["kerr_one_minus_beta_zamo"]))
	var lapse_f := _f32(float(uniforms["kerr_lapse"]))
	var omega_f := _f32(float(uniforms["kerr_omega"]))
	var h_f := _f32(float(uniforms["kerr_h"]))
	var pi_f := _f32(PI)
	var tau_f := _f32(TAU)

	var np := n_ship_world.normalized()
	var n_ship_local := Vector3(np.dot(er), np.dot(eth), np.dot(eph)).normalized()
	var n_z := boost_to_zamo_f32(n_ship_local, v_zamo, gamma_z, omb_z)
	var psi := _f32(atan2(Vector2(n_z.y, n_z.z).length(), -n_z.x))
	var chi := _f32(atan2(n_z.y, n_z.z))
	var chi_w := _f32(fposmod(chi, tau_f))
	var fk := _f32(chi_w / tau_f * float(n_chi))
	var fl_k := int(floor(fk))
	var k1 := fl_k % n_chi
	var sf := _f32(fk - float(fl_k))
	var k0 := (k1 - 1 + n_chi) % n_chi
	var k2 := (k1 + 1) % n_chi
	var k3 := (k1 + 2) % n_chi

	var b0 := boundary_img.get_pixel(k0, 0)
	var b1 := boundary_img.get_pixel(k1, 0)
	var b2 := boundary_img.get_pixel(k2, 0)
	var b3 := boundary_img.get_pixel(k3, 0)

	var psi_b_df := _df_periodic_cubic_f32(
		Vector2(b0.r, b0.g), Vector2(b1.r, b1.g), Vector2(b2.r, b2.g), Vector2(b3.r, b3.g), sf)
	var psi_b_val := _f32(psi_b_df.x + psi_b_df.y)
	var dpsi := _f32(_f32(psi - psi_b_df.x) - psi_b_df.y)
	if not (dpsi > 0.0):
		return {"captured": true, "psi": psi, "chi": chi_w, "psi_b": psi_b_val, "bend": 0.0, "twist": 0.0,
			"sky_local": Vector3.ZERO, "world_sky": Vector3.ZERO, "g_shift": 0.0}

	var span := maxf(_f32(pi_f - psi_b_val), 1.0e-6)
	var t_span := clampf(_f32(dpsi / span), 1.0e-16, 1.0)
	var t_min := _f32(_f32(1.0e-8 * psi_b_val) / span)
	var u_min := _f32(_f32(log(t_min)) + _f32(alpha_f * t_min))
	var u_val := _f32(_f32(log(t_span)) + _f32(alpha_f * t_span))
	var col_f := _f32(_f32(u_val - u_min) / _f32(alpha_f - u_min) * float(n_cols - 1))

	var wc := _cubic_weights_f32(sf)
	var r0 := _cubic_col_f32(lens_img, n_cols, k0, col_f)
	var r1 := _cubic_col_f32(lens_img, n_cols, k1, col_f)
	var r2 := _cubic_col_f32(lens_img, n_cols, k2, col_f)
	var r3 := _cubic_col_f32(lens_img, n_cols, k3, col_f)
	var r_bend := _f32(wc[0] * r0.x + wc[1] * r1.x + wc[2] * r2.x + wc[3] * r3.x)
	var r_twist := _f32(wc[0] * r0.y + wc[1] * r1.y + wc[2] * r2.y + wc[3] * r3.y)
	var a_bend := _f32(wc[0] * b0.b + wc[1] * b1.b + wc[2] * b2.b + wc[3] * b3.b)
	var a_twist := _f32(wc[0] * b0.a + wc[1] * b1.a + wc[2] * b2.a + wc[3] * b3.a)

	var lg := _log_tanh_f32(_f32(dpsi / psi_b_val))
	var bend := _f32(r_bend - _f32(a_bend * lg))
	var twist := _f32(r_twist - _f32(a_twist * lg))

	# Action-angle sky reconstruction in float32 (identical to kerr_sky_from_angles).
	var sc := _f32(sin(chi_w))
	var s_chi := 0.0 if absf(sc) < 1.0e-7 else sc
	var nz_ang := Vector3(_f32(-cos(psi)), _f32(sin(psi) * s_chi), _f32(sin(psi) * cos(chi_w)))
	var energy := _f32(lapse_f - _f32(_f32(omega_f * h_f) * nz_ang.z))
	var lam := _f32(_f32(-h_f * nz_ang.z) / energy)
	var ny_e := _f32(_f32(u_f * nz_ang.y) / energy)
	var eta := _f32(ny_e * ny_e)
	var sb := _f32(s_f / u_f)
	var lb := _f32(lam / u_f)
	var eb := _f32(_f32(eta / u_f) / u_f)
	var aa := _f32(_f32(lb * lb + eb) - _f32(sb * sb))
	var disc := _f32(sqrt(_f32(aa * aa + _f32(4.0 * sb * sb * eb))))
	var b_const := 0.0
	if eta > 0.0:
		b_const = _f32((aa + disc) * 0.5) if aa >= 0.0 else _f32(_f32(2.0 * sb * sb * eb) / maxf(_f32(disc - aa), 1.0e-20))
	var ci := 0.0
	if eta == 0.0:
		ci = -1.0 if lb > 0.0 else (1.0 if lb < 0.0 else 0.0)
	else:
		ci = _f32(-lb / sqrt(_f32(b_const + sb * sb)))
	var amp := 0.0
	if eta > 0.0:
		amp = _f32(sqrt(_f32(eb / maxf(b_const, 1.0e-20))) * (-1.0 if nz_ang.y > 0.0 else 1.0))
	var nu := _f32(_f32(bend + pi_f) - psi)
	var cn := _f32(cos(twist))
	var sn := _f32(sin(twist))
	var cx := _f32(cos(nu))
	var yy := _f32(ci * sin(nu))
	var sky_local := Vector3(_f32(cn * cx - sn * yy), _f32(sn * cx + cn * yy), _f32(amp * sin(nu))).normalized()
	var world_sky := (er * sky_local.x + eph * sky_local.y - eth * sky_local.z).normalized()

	var energy_n := _f32(lapse_f - _f32(_f32(omega_f * h_f) * n_z.z))
	var lam_n := _f32(_f32(-h_f * n_z.z) / energy_n)
	var g_shift := _f32(_f32(gamma_z * _f32(1.0 + v_zamo.dot(n_z))) * _f32(1.0 - _f32(omega_f * lam_n)) / lapse_f)
	return {
		"captured": false,
		"psi": psi,
		"chi": chi_w,
		"psi_b": psi_b_val,
		"bend": bend,
		"twist": twist,
		"sky_local": sky_local,
		"world_sky": world_sky,
		"g_shift": g_shift
	}
