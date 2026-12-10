class_name ArrivalKerrBackdrop
extends Node3D
## Wave 11 Slice 2 (W11-2): Real GPU `sky/kerr_sky.gdshader` Spinning Kerr Black-Hole Lensing.
##
## Replaces the legacy billboard mesh with continuous full-sky GPU ray-tracing through
## `res://sky/kerr_sky.gdshader` and `KerrTableLoader` over float64 physics (`physics/kerr.gd`,
## mirror of sunholo/relativity@0.14.1):
##   - Zero fake 3D meshes, zero billboards, zero quantized polar grid blocks.
##   - Swaps `InteriorSky.background.material.shader` to `res://sky/kerr_sky.gdshader` while
##     active, preserving calibrated Milky Way panorama & photometric uniforms so the real
##     background sky is continuously lensed by the asymmetric D-shaped spinning Kerr metric.
##   - Enforces R2-KERR K1.5 starfield guard (`starfield.visible = false` when spinning Kerr
##     sky is active) and deep-space separation guard (`system_view.visible = false` when
##     `r_rs < 500.0`) so Earth or Sol planets never appear beside a black hole.
##   - Restores `SkyBackground.SHADER`, standard uniforms, `starfield`, and `system_view`
##     cleanly on `deactivate()` / `clear()` or once `r_rs > 180.0` during escape handoff.

const N_BOUNDARY_SAMPLES := 96
const MAX_RENDER_SPIN := 0.998
const KERR_SKY_SHADER_PATH := "res://sky/kerr_sky.gdshader"
const KERR_TABLE_N_CHI := 24
const KERR_TABLE_N_COLS := 48
const KERR_TABLE_STEP := 0.02
const MIN_TABLE_R_RS := 2.2
const MAX_TABLE_R_RS := 120.0
const HANDOFF_R_RS := 180.0
const SYSTEM_HIDE_R_RS := 500.0
## 8-rung escape table ladder (2.45 -> 120 r_s) covering close periapsis through far escape.
## Nearest cached rung supplies 24x48 lens_tex & (a_bend, a_twist) while _live_boundary_tex
## and metric uniforms update continuously at exact r_rs every frame with zero discrete stepping.
const ESCAPE_TABLE_RUNGS := [2.45, 3.0, 4.2, 6.5, 11.0, 22.0, 55.0, 120.0]
## Default Bridge bow window anchor in glTF ship axes: ~14 deg starboard, +9 deg above
## deck horizon so the asymmetric Kerr shadow sits squarely above the bow rail.
const DEFAULT_BOW_DIR := Vector3(0.240118, 0.160079, -0.957472)

const _BG_UNIFORM_KEYS := [
	"photo",
	"model",
	"bb_lut",
	"t_lo",
	"t_hi",
	"lut_log_tmin",
	"lut_log_tmax",
	"pano_px_per_screen_px",
	"y_dark",
	"stretch",
	"exposure",
	"screen_px_rad",
	"grid_on",
]

var active := false
var receding := false
var mass_msun := 10.0
var spin := 0.9
var r_rs := 18.0
var label := "10 M_sun Kerr Ergosphere"
var hole_dir_world := Vector3(0.0, 0.0, -1.0)
var spin_axis_world := Vector3.UP
var v_zamo := PackedFloat64Array([0.0, 0.0, 0.0])
var opacity := 1.0
var recede_progress := 0.0
var recede_duration := 1.8
var recede_start_r_rs := 18.0
var elapsed_s := 0.0

var prograde_psi_rad := 0.0
var retrograde_psi_rad := 0.0
var boundary_angles := PackedFloat64Array()
var critical_curve: Array[Vector2] = []

var table_r_rs := 0.0
var current_table: Dictionary = {}
var current_bundle: Dictionary = {}
var current_uniforms: Dictionary = {}

var _interior_sky: InteriorSky = null
var _shader_swapped := false
var _saved_bg_params: Dictionary = {}
var _saved_starfield_visible := true
var _saved_system_view_visible := true
var _saved_resolved_bodies_supported := true
var _last_bundle_key := ""
var _live_boundary_img: Image = null
var _live_boundary_tex: ImageTexture = null
var _use_continuous_boundary := false
var _live_boundary_r_rs := -1.0
var _live_boundary_spin := -1.0
var _live_boundary_bundle_key := ""

static var _kerr_shader: Shader = null
static var _bundle_cache := {}


func _init() -> void:
	name = "ArrivalKerrBackdrop"
	visible = false


static func _load_kerr_shader() -> Shader:
	if _kerr_shader == null:
		_kerr_shader = load(KERR_SKY_SHADER_PATH)
	return _kerr_shader


static func clear_bundle_cache() -> void:
	_bundle_cache.clear()


## Snap a continuous escape radius to the nearest cached preset rung in [2.2, 120.0] r_s.
static func quantize_escape_radius(r_rs_val: float) -> float:
	var clamped := clampf(r_rs_val, MIN_TABLE_R_RS, MAX_TABLE_R_RS)
	var best: float = ESCAPE_TABLE_RUNGS[0]
	var best_err := absf(log(clamped) - log(best))
	for rung: float in ESCAPE_TABLE_RUNGS:
		var err := absf(log(clamped) - log(rung))
		if err < best_err:
			best = rung
			best_err = err
	return best


## Attach to the Bridge's InteriorSky so activating Kerr mode swaps its sky shader directly.
func attach_sky(interior_sky: InteriorSky) -> void:
	if _interior_sky == interior_sky:
		return
	if _shader_swapped:
		_restore_sky()
	_interior_sky = interior_sky
	if active:
		_apply_kerr_to_sky()


## Compute Bardeen 1973 critical curve impact coordinates (alpha, beta) in units of M = GM/c^2
## using physics/kerr.gd (sunholo/relativity@0.14.1 kerr_shadow).
static func compute_critical_curve(s_val: float, cos_theta: float = 0.0, n_half: int = 48) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var s := clampf(s_val, 0.0, MAX_RENDER_SPIN)
	if s < 1.0e-5:
		var total := maxi(n_half * 2, 16)
		for i in total:
			var ang := TAU * float(i) / float(total)
			var sc := Kerr.shadow_circle(ang)
			var beta_mag := sqrt(maxf(float(sc["beta2"]), 0.0))
			var sign_y := 1.0 if sin(ang) >= 0.0 else -1.0
			pts.append(Vector2(float(sc["alpha"]), sign_y * beta_mag))
		return pts
	var lo := 2.0 * Kerr.photon_orbit_pro(s)
	var hi := 2.0 * Kerr.photon_orbit_ret(s)
	var upper: Array[Vector2] = []
	var count := maxi(n_half, 8)
	for i in count:
		var t := float(i) / float(count - 1)
		var u_orb := lo + (hi - lo) * t
		var ab := Kerr.shadow_alpha_beta(u_orb, s, cos_theta)
		var beta2 := maxf(float(ab["beta2"]), 0.0)
		upper.append(Vector2(float(ab["alpha"]), sqrt(beta2)))
	for p: Vector2 in upper:
		pts.append(p)
	for i in range(upper.size() - 2, 0, -1):
		var p := upper[i]
		pts.append(Vector2(p.x, -p.y))
	return pts


## Exact finite-distance equatorial shadow boundary profile psi_b(chi) via Kerr.boundary_angle.
## Exploits exact equatorial reflection symmetry psi_b(chi) == psi_b(2*pi - chi).
static func compute_boundary_profile(r_rs_val: float, s_val: float, n_samples: int = N_BOUNDARY_SAMPLES) -> Dictionary:
	var s := clampf(s_val, 0.0, MAX_RENDER_SPIN)
	var r_use := maxf(r_rs_val, 2.05)
	var u := 2.0 * r_use
	var n := maxi(n_samples, 16)
	if n % 2 != 0:
		n += 1
	var half := n / 2
	var angles := PackedFloat64Array()
	angles.resize(n)
	for k in (half + 1):
		var chi := TAU * float(k) / float(n)
		var psi_b := Kerr.boundary_angle(u, s, chi)
		angles[k] = psi_b
		if k > 0 and k < half:
			angles[n - k] = psi_b
	# chi = 0 => n_z.z > 0 => lambda < 0 (retrograde, bulged);
	# chi = PI => n_z.z < 0 => lambda > 0 (prograde, pinched flat D side).
	var retrograde := angles[0]
	var prograde := angles[half]
	var max_psi := 0.0
	for v in angles:
		if v > max_psi:
			max_psi = v
	return {
		"angles": angles,
		"prograde_psi_rad": prograde,
		"retrograde_psi_rad": retrograde,
		"max_psi_rad": max_psi,
		"u": u,
		"spin": s,
		"r_rs": r_use,
	}


func configure(mass_val: float = 10.0, spin_val: float = 0.9, r_rs_val: float = 18.0, bh_label: String = "") -> Dictionary:
	mass_msun = maxf(mass_val, 1.0)
	spin = clampf(spin_val, 0.0, MAX_RENDER_SPIN)
	r_rs = maxf(r_rs_val, 2.05)
	if not bh_label.is_empty():
		label = bh_label
	else:
		label = "%.0f M_sun Kerr Ergosphere" % mass_msun if is_equal_approx(mass_msun, round(mass_msun)) else "%.1f M_sun Kerr Black Hole" % mass_msun

	_recompute_exact_profile()
	if active or receding:
		if r_rs > HANDOFF_R_RS:
			deactivate()
		else:
			_ensure_table_and_uniforms(false)
			_apply_kerr_to_sky()
	return metrics()


func _recompute_exact_profile() -> void:
	var prof := compute_boundary_profile(r_rs, spin, N_BOUNDARY_SAMPLES)
	boundary_angles = prof["angles"]
	prograde_psi_rad = float(prof["prograde_psi_rad"])
	retrograde_psi_rad = float(prof["retrograde_psi_rad"])
	critical_curve = compute_critical_curve(spin, 0.0, 48)


func set_sky_direction(dir_world: Vector3, spin_axis: Vector3 = Vector3.UP) -> void:
	if dir_world.length_squared() > 1.0e-8:
		hole_dir_world = dir_world.normalized()
	if spin_axis.length_squared() > 1.0e-8:
		spin_axis_world = spin_axis.normalized()
	if active or receding:
		_rebuild_uniforms_only()
		_apply_kerr_to_sky()


func set_v_zamo(v: PackedFloat64Array) -> void:
	if v.size() == 3:
		v_zamo = PackedFloat64Array([float(v[0]), float(v[1]), float(v[2])])
	else:
		v_zamo = PackedFloat64Array([0.0, 0.0, 0.0])
	if active or receding:
		_rebuild_uniforms_only()
		_apply_kerr_to_sky()


## Update radius & outward/prograde ZAMO velocity smoothly during Act I orbit & slingshot.
## Automatically hands off to flat SR sky once r_rs exceeds HANDOFF_R_RS (180 r_s).
func set_escape_state(r_rs_val: float, v_zamo_val: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0]), quantize_table: bool = true) -> void:
	r_rs = maxf(r_rs_val, 2.05)
	if v_zamo_val.size() == 3:
		v_zamo = PackedFloat64Array([float(v_zamo_val[0]), float(v_zamo_val[1]), float(v_zamo_val[2])])
	if r_rs > HANDOFF_R_RS:
		deactivate()
		return
	if active or receding:
		_ensure_table_and_uniforms(quantize_table)
		_apply_kerr_to_sky()


func set_active(on: bool) -> void:
	if not on:
		deactivate()
		return
	if r_rs > HANDOFF_R_RS:
		deactivate()
		return
	active = true
	receding = false
	recede_progress = 0.0
	opacity = 1.0
	visible = true
	if boundary_angles.is_empty():
		_recompute_exact_profile()
	_ensure_table_and_uniforms(false)
	_apply_kerr_to_sky()


func deactivate() -> void:
	active = false
	receding = false
	recede_progress = 1.0
	opacity = 0.0
	visible = false
	_restore_sky()


func clear() -> void:
	deactivate()


func is_active() -> bool:
	return active


func is_shader_swapped() -> bool:
	return _shader_swapped


## Smoothly recede the Kerr black hole outward past HANDOFF_R_RS (180 r_s) and restore flat SR sky.
func dismiss_receding(duration_s: float = 1.8) -> void:
	if not active and not visible:
		return
	active = false
	if duration_s <= 0.0:
		deactivate()
		return
	receding = true
	recede_duration = duration_s
	recede_progress = 0.0
	recede_start_r_rs = clampf(r_rs, MIN_TABLE_R_RS, MAX_TABLE_R_RS)
	visible = true
	_ensure_table_and_uniforms(true)
	_apply_kerr_to_sky()


func advance(delta: float) -> void:
	if not active and not receding:
		return
	var dt := maxf(delta, 0.0)
	elapsed_s += dt
	if receding:
		recede_progress = minf(1.0, recede_progress + dt / maxf(recede_duration, 0.05))
		var smooth := recede_progress * recede_progress * (3.0 - 2.0 * recede_progress)
		opacity = clampf(1.0 - smooth, 0.0, 1.0)
		var target_r := recede_start_r_rs * pow((HANDOFF_R_RS + 4.0) / maxf(recede_start_r_rs, 2.2), smooth)
		if recede_progress >= 1.0 or opacity <= 0.002 or target_r > HANDOFF_R_RS:
			deactivate()
			return
		r_rs = target_r
		_ensure_table_and_uniforms(true)
		_apply_kerr_to_sky()
		return
	if r_rs > HANDOFF_R_RS:
		deactivate()
		return
	apply_sky_guards()


## Re-enforce R2-KERR K1.5 starfield & deep-space planet visibility guards after
## InteriorSky.apply() / finish_exposure_frame() refreshes scene visibility.
func apply_sky_guards() -> void:
	if _interior_sky == null or not (active or receding):
		return
	if spin > 0.0 and _interior_sky.starfield != null:
		_interior_sky.starfield.visible = false
	if r_rs < SYSTEM_HIDE_R_RS:
		_interior_sky.resolved_bodies_supported = false
		if _interior_sky.system_view != null:
			_interior_sky.system_view.visible = false


func _ensure_table_and_uniforms(quantize_table: bool) -> void:
	_use_continuous_boundary = quantize_table
	var target_r := quantize_escape_radius(r_rs) if quantize_table else clampf(r_rs, MIN_TABLE_R_RS, MAX_TABLE_R_RS)
	var create_tex := _interior_sky != null and _interior_sky.has_background
	var key := "%s|tex=%d" % [KerrTableLoader.preset_key(target_r, spin, KERR_TABLE_N_CHI, KERR_TABLE_N_COLS), 1 if create_tex else 0]
	if key != _last_bundle_key or current_bundle.is_empty():
		var tbl := KerrTableLoader.get_or_bake_preset(target_r, spin, KERR_TABLE_N_CHI, KERR_TABLE_N_COLS, KERR_TABLE_STEP)
		if tbl.get("ok", false):
			current_table = tbl
			table_r_rs = float(tbl.get("r_rs", target_r))
			if _bundle_cache.has(key):
				current_bundle = _bundle_cache[key]
			else:
				var bnd := KerrTableLoader.build_gpu_bundle(tbl, create_tex)
				if bnd.get("ok", false):
					current_bundle = bnd
					_bundle_cache[key] = bnd
			_last_bundle_key = key
	_rebuild_uniforms_only()


func _update_continuous_boundary_and_metric() -> void:
	if current_bundle.is_empty() or current_uniforms.is_empty():
		return
	var r_exact := clampf(r_rs, 2.05, HANDOFF_R_RS)
	var u_exact := 2.0 * r_exact
	var n_chi: int = int(current_bundle.get("n_chi", KERR_TABLE_N_CHI))
	var half := n_chi / 2
	var needs_rebuild := _live_boundary_img == null \
		or _live_boundary_img.get_width() != n_chi \
		or _live_boundary_r_rs != r_exact \
		or _live_boundary_spin != spin \
		or _live_boundary_bundle_key != _last_bundle_key
	if needs_rebuild:
		var src_boundary: PackedFloat32Array = current_table.get("boundary_f32", PackedFloat32Array())
		var src_img: Image = current_bundle.get("boundary_image", null)
		var buf := PackedFloat32Array()
		buf.resize(n_chi * 4)
		var psi_pro := 0.0
		var psi_ret := 0.0
		for k in (half + 1):
			var chi := TAU * float(k) / float(n_chi)
			var psi_b := Kerr.boundary_angle(u_exact, spin, chi)
			var hi := Kerr.round_f32(psi_b)
			var lo := float(psi_b - hi)
			if k == 0:
				psi_ret = psi_b
			elif k == half:
				psi_pro = psi_b
			var ab := 0.0
			var at := 0.0
			if src_boundary.size() >= (k + 1) * 4:
				ab = float(src_boundary[k * 4 + 2])
				at = float(src_boundary[k * 4 + 3])
			elif src_img != null:
				var px := src_img.get_pixel(k, 0)
				ab = px.b
				at = px.a
			buf[k * 4 + 0] = hi
			buf[k * 4 + 1] = lo
			buf[k * 4 + 2] = ab
			buf[k * 4 + 3] = at
			if k > 0 and k < half:
				var mk := n_chi - k
				var mab := ab
				var mat_v := at
				if src_boundary.size() >= (mk + 1) * 4:
					mab = float(src_boundary[mk * 4 + 2])
					mat_v = float(src_boundary[mk * 4 + 3])
				elif src_img != null:
					var mpx := src_img.get_pixel(mk, 0)
					mab = mpx.b
					mat_v = mpx.a
				buf[mk * 4 + 0] = hi
				buf[mk * 4 + 1] = lo
				buf[mk * 4 + 2] = mab
				buf[mk * 4 + 3] = mat_v
		if _live_boundary_img == null or _live_boundary_img.get_width() != n_chi:
			_live_boundary_img = Image.create_from_data(n_chi, 1, false, Image.FORMAT_RGBAF, buf.to_byte_array())
		else:
			_live_boundary_img.set_data(n_chi, 1, false, Image.FORMAT_RGBAF, buf.to_byte_array())
		if _live_boundary_tex == null or _live_boundary_tex.get_width() != n_chi:
			_live_boundary_tex = ImageTexture.create_from_image(_live_boundary_img)
		else:
			_live_boundary_tex.update(_live_boundary_img)
		prograde_psi_rad = psi_pro
		retrograde_psi_rad = psi_ret
		_live_boundary_r_rs = r_exact
		_live_boundary_spin = spin
		_live_boundary_bundle_key = _last_bundle_key

	var frame := Kerr.metric_frame(u_exact, spin)
	current_uniforms["kerr_boundary_tex"] = _live_boundary_tex
	current_uniforms["kerr_u"] = u_exact
	current_uniforms["kerr_lapse"] = float(frame["lapse"])
	current_uniforms["kerr_omega"] = float(frame["omega"])
	current_uniforms["kerr_h"] = float(frame["h"])


func _rebuild_uniforms_only() -> void:
	if current_bundle.is_empty():
		return
	var use_pano := false
	var exp_val := 1.0
	var px_rad := 0.0016
	if _interior_sky != null and _interior_sky.has_background:
		_capture_bg_params()
		use_pano = _saved_bg_params.get("photo") != null and _saved_bg_params.get("model") != null
		exp_val = _interior_sky.exposure.k() * _interior_sky.background.cdm2_per_unit
		if exp_val <= 0.0 or not is_finite(exp_val):
			var saved_exp: Variant = _saved_bg_params.get("exposure", 1.0)
			exp_val = float(saved_exp) if saved_exp != null else 1.0
		var saved_px: Variant = _saved_bg_params.get("screen_px_rad", _interior_sky.exposure.pixel_rad)
		px_rad = float(saved_px) if saved_px != null and float(saved_px) > 0.0 else 0.0016
	# Fade photon ring gain smoothly between 100 r_s and 180 r_s for a seamless SR handoff.
	var handoff_fade := 1.0
	if r_rs > 100.0:
		handoff_fade = clampf((HANDOFF_R_RS - r_rs) / (HANDOFF_R_RS - 100.0), 0.0, 1.0)
	var ring_gain := 0.35 * opacity * handoff_fade
	var opts := {
		"use_panorama": use_pano,
		"starfield_on": true,
		"grid_on": false,
		"exposure": exp_val,
		"screen_px_rad": px_rad,
		"photon_ring_gain": ring_gain,
	}
	current_uniforms = KerrTableLoader.uniforms_for_state(current_bundle, hole_dir_world, spin_axis_world, v_zamo, opts)
	if _use_continuous_boundary:
		_update_continuous_boundary_and_metric()


func _capture_bg_params() -> void:
	if _interior_sky == null or not _interior_sky.has_background or _shader_swapped:
		return
	var mat: ShaderMaterial = _interior_sky.background.material
	if mat == null:
		return
	_saved_bg_params.clear()
	for k: String in _BG_UNIFORM_KEYS:
		var v: Variant = mat.get_shader_parameter(k)
		if v != null:
			_saved_bg_params[k] = v


func _apply_kerr_to_sky() -> void:
	if _interior_sky == null:
		return
	if not _shader_swapped:
		_saved_starfield_visible = _interior_sky.starfield.visible if _interior_sky.starfield != null else true
		_saved_system_view_visible = _interior_sky.system_view.visible if _interior_sky.system_view != null else true
		_saved_resolved_bodies_supported = _interior_sky.resolved_bodies_supported
	if _interior_sky.has_background and _interior_sky.background != null and _interior_sky.background.material != null:
		_capture_bg_params()
		var mat: ShaderMaterial = _interior_sky.background.material
		var sh := _load_kerr_shader()
		if sh != null:
			if mat.shader != sh:
				mat.shader = sh
			_shader_swapped = true
			for k: String in _saved_bg_params:
				mat.set_shader_parameter(k, _saved_bg_params[k])
			if not current_uniforms.is_empty():
				KerrTableLoader.apply_to_material(mat, current_uniforms)
	apply_sky_guards()


func _restore_sky() -> void:
	if _interior_sky == null:
		_shader_swapped = false
		return
	if _shader_swapped and _interior_sky.has_background and _interior_sky.background != null and _interior_sky.background.material != null:
		var mat: ShaderMaterial = _interior_sky.background.material
		mat.shader = SkyBackground.SHADER
		for k: String in _saved_bg_params:
			mat.set_shader_parameter(k, _saved_bg_params[k])
		_interior_sky.background.set_velocity(_interior_sky.heading_world, _interior_sky.beta, _interior_sky.gamma)
		_interior_sky.background.set_scene_exposure(_interior_sky.exposure.k())
	_shader_swapped = false
	if _interior_sky.starfield != null:
		_interior_sky.starfield.visible = true
	_interior_sky.resolved_bodies_supported = _interior_sky.beta == 0.0 or (_interior_sky.system_view != null and _interior_sky.system_view.relativistic_enabled)
	if _interior_sky.system_view != null:
		_interior_sky.system_view.visible = _interior_sky.resolved_bodies_supported


func metrics() -> Dictionary:
	var rs_km := Kerr.rs_metres(mass_msun) / 1000.0
	var u := 2.0 * r_rs
	return {
		"active": active,
		"receding": receding,
		"visible": visible,
		"label": label,
		"mass_msun": mass_msun,
		"spin": spin,
		"r_rs": r_rs,
		"table_r_rs": table_r_rs,
		"table_n_chi": KERR_TABLE_N_CHI,
		"table_n_cols": KERR_TABLE_N_COLS,
		"shader_active": _shader_swapped,
		"shader_path": KERR_SKY_SHADER_PATH if _shader_swapped else "",
		"rs_km": rs_km,
		"horizon_r_rs": Kerr.horizon_r(spin),
		"ergosphere_eq_r_rs": Kerr.static_limit_r(spin, 0.0),
		"photon_orbit_pro_rs": Kerr.photon_orbit_pro(spin),
		"photon_orbit_ret_rs": Kerr.photon_orbit_ret(spin),
		"prograde_psi_rad": prograde_psi_rad,
		"retrograde_psi_rad": retrograde_psi_rad,
		"asymmetry_ratio": retrograde_psi_rad / maxf(prograde_psi_rad, 1.0e-9),
		"frame_drag_rad_s": Kerr.frame_drag_rad_s(r_rs, mass_msun, spin),
		"zamo_lapse": Kerr.zamo_clock_rate(u, 0.0, spin),
		"boundary_samples": boundary_angles.size(),
		"critical_curve_points": critical_curve.size(),
	}
