class_name ArrivalKerrBackdrop
extends Node3D
## Wave 10 (W10-2): Spinning Kerr Black Hole Emergence & Dormant-BH 3D Window Backdrop.
##
## Renders the physically accurate asymmetric D-shaped Kerr black-hole shadow
## outside the 3D Bridge bow window using float64 Kerr physics from physics/kerr.gd
## (mirror of sunholo/relativity@0.14.1/kerr*):
##   - Exact equatorial observer shadow critical boundary psi_b(u, s, chi) via
##     Kerr.boundary_angle(2.0 * r_rs, spin, chi) and Bardeen 1973 critical curve
##     via Kerr.shadow_alpha_beta / Kerr.photon_orbit_pro / Kerr.photon_orbit_ret.
##   - Prograde-pinched & retrograde-bulged D-asymmetry at spin s = 0.9, 10 M_sun
##     (r_s = 29.54 km), relativistic Doppler-beamed photon-ring brightening, and
##     subtle frame-dragging starlight lensing arc.
##   - Self-contained inline spatial ShaderMaterial placed in InteriorSky's World3D
##     (never modifies exposure metering, star_light, or SystemView).

const N_BOUNDARY_SAMPLES := 96
const PLACE_DIST := 20.0
const MAX_RENDER_SPIN := 0.998
## Default Bridge bow window anchor in glTF ship axes: ~14 deg starboard, +9 deg above
## deck horizon so the asymmetric Kerr shadow sits squarely above the bow rail.
const DEFAULT_BOW_DIR := Vector3(0.240118, 0.160079, -0.957472)

var active := false
var receding := false
var mass_msun := 10.0
var spin := 0.9
var r_rs := 18.0
var label := "10 M_sun Kerr Ergosphere"
var hole_dir_world := Vector3(0.0, 0.0, -1.0)
var spin_axis_world := Vector3.UP
var opacity := 1.0
var recede_progress := 0.0
var recede_duration := 1.8
var elapsed_s := 0.0

var prograde_psi_rad := 0.0
var retrograde_psi_rad := 0.0
var boundary_angles := PackedFloat64Array()
var critical_curve: Array[Vector2] = []

var _mesh_node: MeshInstance3D
var _material: ShaderMaterial
var _boundary_image: Image
var _boundary_tex: ImageTexture

static var _cached_shader: Shader = null


func _init() -> void:
	name = "ArrivalKerrBackdrop"
	visible = false
	_build_visual()


func _build_visual() -> void:
	_mesh_node = MeshInstance3D.new()
	_mesh_node.name = "KerrShadowQuad"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_mesh_node.mesh = quad
	_mesh_node.extra_cull_margin = 16384.0
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = _get_shader()
	_material.render_priority = 4
	_mesh_node.material_override = _material
	add_child(_mesh_node)


static func _get_shader() -> Shader:
	if _cached_shader != null:
		return _cached_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

const float KERR_PI = 3.141592653589793;
const float KERR_TAU = 6.283185307179586;

uniform vec3 centre_w = vec3(0.0, 0.0, -20.0);
uniform float quad_radius = 6.0;
uniform vec3 basis_r = vec3(0.0, 0.0, 1.0);
uniform vec3 basis_theta = vec3(0.0, -1.0, 0.0);
uniform vec3 basis_phi = vec3(1.0, 0.0, 0.0);
uniform sampler2D boundary_tex : filter_linear, repeat_enable;
uniform float kerr_spin = 0.9;
uniform float max_psi_b = 0.16;
uniform float scale_factor = 1.0;
uniform float opacity = 1.0;
uniform float time_s = 0.0;
uniform float drag_rate = 0.15;

vec3 view_ray(vec2 frag, vec2 vp, mat4 inv_proj) {
	vec2 ndc = frag / vp * 2.0 - 1.0;
	vec4 v = inv_proj * vec4(ndc, 0.5, 1.0);
	return normalize(v.xyz / v.w);
}

void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(centre_w, 1.0)).xyz;
	float dist = max(length(c), 0.1);
	vec3 ax = c / dist;
	vec3 up = abs(ax.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 e1 = normalize(cross(up, ax));
	vec3 e2 = cross(ax, e1);
	float s = clamp(quad_radius / dist, 0.01, 0.96);
	float half_w = dist * (s / sqrt(max(1.0 - s * s, 0.01)));
	vec3 p = c + (VERTEX.x * e1 + VERTEX.y * e2) * half_w;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	if (opacity <= 0.001) {
		discard;
	}
	vec3 ray_v = view_ray(FRAGCOORD.xy, VIEWPORT_SIZE, INV_PROJECTION_MATRIX);
	vec3 ray_w = normalize(mat3(INV_VIEW_MATRIX) * ray_v);
	// Local equatorial ZAMO direction n_z = (n.e_r, n.e_theta, n.e_phi), matching physics/kerr.gd.
	vec3 n_z = normalize(vec3(
		dot(ray_w, basis_r),
		dot(ray_w, basis_theta),
		dot(ray_w, basis_phi)
	));
	float psi = atan(length(vec2(n_z.y, n_z.z)), -n_z.x);
	float chi = atan(n_z.y, n_z.z);
	float chi_u = fract((chi + KERR_TAU) / KERR_TAU);
	float psi_b = texture(boundary_tex, vec2(chi_u, 0.5)).r * scale_factor;
	float outer_lim = max_psi_b * scale_factor * 2.85;
	if (psi > outer_lim) {
		discard;
	}

	float dpsi = psi - psi_b;
	float edge_w = max(psi_b * 0.022, 0.0012);
	float shadow_mask = 1.0 - smoothstep(-edge_w, edge_w, dpsi);

	// Prograde approaching side is chi ~ PI (cos(chi) = -1, pinched flat D edge);
	// retrograde receding side is chi ~ 0 (cos(chi) = +1, bulged side).
	float prograde_side = clamp(0.5 - 0.5 * cos(chi), 0.0, 1.0);
	float beam = mix(0.42, 1.55, pow(prograde_side, 1.35) * (0.35 + 0.65 * kerr_spin));

	// Sharp photon-ring caustic right outside the critical boundary.
	float ring_norm = max(dpsi, 0.0) / max(psi_b, 0.005);
	float primary_ring = exp(-ring_norm / 0.055) * (1.0 - shadow_mask);
	float secondary_glow = exp(-ring_norm / 0.24) * (1.0 - shadow_mask);

	// Subtle frame-dragging starlight shear & lensed Einstein arc around the critical curve.
	float swirl_phase = chi + kerr_spin * 1.45 * exp(-ring_norm * 1.8) - time_s * drag_rate;
	float eq_focus = pow(abs(cos(chi)), 1.6);
	float arc_wave = 0.5 + 0.5 * sin(swirl_phase * 2.0 + 0.7);
	float micro_streaks = 0.5 + 0.5 * sin(swirl_phase * 9.0 + ring_norm * 14.0);
	float einstein_ring = exp(-pow((ring_norm - 0.36) / 0.16, 2.0)) * (0.28 + 0.45 * arc_wave);
	float drag_arc = exp(-ring_norm / 0.55) * (0.22 + 0.55 * eq_focus) * (0.65 + 0.35 * micro_streaks) * (1.0 - shadow_mask);

	// Lensed sheared background star knots in the Einstein envelope.
	vec2 star_cell = floor(vec2(fract(swirl_phase / KERR_TAU) * 42.0, clamp(ring_norm * 6.0, 0.0, 12.0)));
	float star_h = hash21(star_cell);
	float lensed_star = smoothstep(0.91, 0.99, star_h) * exp(-ring_norm * 1.45) * (1.0 - shadow_mask) * 0.85;

	// Relativistic Doppler colour shift: hotter blue-white on approaching prograde side,
	// warmer amber-ochre on receding retrograde side.
	vec3 pro_col = vec3(0.86, 0.93, 1.18);
	vec3 ret_col = vec3(1.06, 0.64, 0.34);
	vec3 ring_col = mix(ret_col, pro_col, prograde_side * (0.3 + 0.7 * kerr_spin));
	vec3 arc_col = mix(vec3(0.56, 0.42, 0.30), vec3(0.55, 0.72, 0.98), prograde_side);

	vec3 glow_rgb = ring_col * primary_ring * (1.15 * beam)
		+ ring_col * secondary_glow * (0.34 * beam)
		+ arc_col * (drag_arc * 0.28 + einstein_ring * 0.36) * (0.6 + 0.55 * beam)
		+ mix(vec3(0.95, 0.88, 0.75), vec3(0.82, 0.92, 1.15), prograde_side) * lensed_star;

	float radial_fade = 1.0 - smoothstep(outer_lim * 0.58, outer_lim, psi);
	glow_rgb *= radial_fade;

	float glow_alpha = clamp((primary_ring * 0.92 + secondary_glow * 0.52 + drag_arc * 0.35 + einstein_ring * 0.42 + lensed_star * 0.65) * radial_fade, 0.0, 0.96);
	float total_alpha = clamp(max(shadow_mask, glow_alpha), 0.0, 1.0) * opacity;
	if (total_alpha <= 0.002) {
		discard;
	}
	// Inside the event-horizon shadow: pitch black occluding background starfield.
	vec3 final_col = mix(glow_rgb / max(glow_alpha, 0.05), vec3(0.0), shadow_mask);
	ALBEDO = final_col * (1.0 - shadow_mask);
	ALPHA = total_alpha;
}
"""
	_cached_shader = sh
	return _cached_shader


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

	var prof := compute_boundary_profile(r_rs, spin, N_BOUNDARY_SAMPLES)
	boundary_angles = prof["angles"]
	prograde_psi_rad = float(prof["prograde_psi_rad"])
	retrograde_psi_rad = float(prof["retrograde_psi_rad"])
	critical_curve = compute_critical_curve(spin, 0.0, 48)

	var f32 := PackedFloat32Array()
	f32.resize(boundary_angles.size())
	for i in boundary_angles.size():
		f32[i] = float(boundary_angles[i])
	_boundary_image = Image.create_from_data(boundary_angles.size(), 1, false, Image.FORMAT_RF, f32.to_byte_array())
	_boundary_tex = ImageTexture.create_from_image(_boundary_image)

	_upload_uniforms()
	return metrics()


func set_sky_direction(dir_world: Vector3, spin_axis: Vector3 = Vector3.UP) -> void:
	if dir_world.length_squared() > 1.0e-8:
		hole_dir_world = dir_world.normalized()
	if spin_axis.length_squared() > 1.0e-8:
		spin_axis_world = spin_axis.normalized()
	_upload_uniforms()


func set_active(on: bool) -> void:
	active = on
	receding = false
	recede_progress = 0.0 if on else 1.0
	opacity = 1.0 if on else 0.0
	visible = on
	if on and boundary_angles.is_empty():
		configure(mass_msun, spin, r_rs, label)
	_upload_uniforms()


func is_active() -> bool:
	return active


## Smoothly recede and dismiss the Kerr backdrop when the ship commits a course.
func dismiss_receding(duration_s: float = 1.8) -> void:
	if not active and not visible:
		return
	active = false
	if duration_s <= 0.0:
		receding = false
		recede_progress = 1.0
		opacity = 0.0
		visible = false
		_upload_uniforms()
		return
	receding = true
	recede_duration = duration_s
	recede_progress = 0.0
	_upload_uniforms()


func advance(delta: float) -> void:
	if not visible:
		return
	var dt := maxf(delta, 0.0)
	elapsed_s += dt
	if receding:
		recede_progress = minf(1.0, recede_progress + dt / maxf(recede_duration, 0.05))
		var smooth := recede_progress * recede_progress * (3.0 - 2.0 * recede_progress)
		opacity = clampf(1.0 - smooth, 0.0, 1.0)
		if recede_progress >= 1.0 or opacity <= 0.002:
			receding = false
			opacity = 0.0
			visible = false
	_upload_uniforms()


func _upload_uniforms() -> void:
	if _material == null:
		return
	var basis := KerrTableLoader.zamo_basis(hole_dir_world, spin_axis_world)
	var max_psi := maxf(retrograde_psi_rad, prograde_psi_rad)
	if max_psi <= 0.0:
		max_psi = 0.16
	var scale_f := 1.0 / (1.0 + recede_progress * 2.6) if receding else 1.0
	var outer_ang := minf(max_psi * scale_f * 3.1, 1.25)
	var quad_r := PLACE_DIST * sin(outer_ang)
	_material.set_shader_parameter("centre_w", hole_dir_world * PLACE_DIST)
	_material.set_shader_parameter("quad_radius", maxf(quad_r, 0.25))
	_material.set_shader_parameter("basis_r", basis["e_r"])
	_material.set_shader_parameter("basis_theta", basis["e_theta"])
	_material.set_shader_parameter("basis_phi", basis["e_phi"])
	if _boundary_tex != null:
		_material.set_shader_parameter("boundary_tex", _boundary_tex)
	_material.set_shader_parameter("kerr_spin", spin)
	_material.set_shader_parameter("max_psi_b", max_psi)
	_material.set_shader_parameter("scale_factor", scale_f)
	_material.set_shader_parameter("opacity", opacity if visible else 0.0)
	_material.set_shader_parameter("time_s", elapsed_s)
	var omega_phys := Kerr.frame_drag_omega(2.0 * r_rs, 0.0, spin)
	_material.set_shader_parameter("drag_rate", clampf(omega_phys * 65.0, 0.04, 0.65))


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
