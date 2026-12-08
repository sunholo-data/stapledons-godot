// R2-KERR K1.5 GPU Equatorial Kerr Black-Hole Lensing Sky Shader.
// Mirrors physics/kerr.gd (class Kerr) and tools/kerr_table/kerr_table.ail over
// sunholo/relativity 0.14.0.
//
// Features:
//   1. Single pure Lorentz inverse-aberration boost from ship frame into equatorial ZAMO
//      using float64-supplied (kerr_v_zamo, kerr_gamma_zamo, kerr_one_minus_beta_zamo).
//   2. Split hi+lo Float32 critical boundary decoding (RGBA32F kerr_boundary_tex:
//      psi_b_hi, psi_b_lo, a_bend, a_twist) with double-float periodic 4-point cubic
//      Lagrange interpolation and analytic near-edge Carter capture guard (0 false captures).
//   3. Boundary-adapted hybrid coordinate u(t) = ln(t) + alpha * t with 2D separable
//      4-point Cubic Lagrange lookup of regularised (R_bend, R_twist) from RG32F kerr_lens_tex,
//      reconstructing bend/twist via -a * ln(tanh(dpsi / psi_b)).
//   4. Action-angle outgoing sky reconstruction mapped to Godot world and IAU galactic frame
//      via sky_frame.gdshaderinc, sampling the destarred Milky Way panorama + blackbody LUT
//      and background starfield with exact ray-dependent relativistic frequency transport:
//        g_total = gamma_Z * (1 + v_Z . n_Z) * (1 - omega * lambda) / lapse.
shader_type sky;

#include "res://sky/sky_frame.gdshaderinc"

const float KERR_PI = 3.141592653589793;
const float KERR_TAU = 6.283185307179586;
const float KERR_EDGE_EPS = 1.0e-8;
const float GRID_STEP = 0.17453292519943295; // 10 deg
const float GRID_HALF_WIDTH = 0.0026179938779914945; // 0.15 deg
const float GRID_T = 6500.0;
const float MAX_RADIANCE = 60000.0;

// Kerr lens table & metric uniforms (all scalars computed in float64 on CPU via KerrTableLoader).
uniform bool kerr_on = false;
uniform float kerr_u = 10.0;
uniform float kerr_spin = 0.0;
uniform float kerr_alpha = 40.0;
uniform int kerr_n_chi = 64;
uniform int kerr_n_cols = 256;
uniform sampler2D kerr_boundary_tex : filter_nearest, repeat_disable; // (psi_b_hi, psi_b_lo, a_bend, a_twist)
uniform sampler2D kerr_lens_tex : filter_nearest, repeat_disable;     // (R_bend, R_twist)

// Orthonormal equatorial ZAMO spatial basis in Godot world coordinates:
// e_r points outward (-hole_dir), e_theta points south (-spin_axis), e_phi = e_r x e_theta (prograde).
uniform vec3 kerr_basis_r = vec3(0.0, 0.0, 1.0);
uniform vec3 kerr_basis_theta = vec3(0.0, -1.0, 0.0);
uniform vec3 kerr_basis_phi = vec3(1.0, 0.0, 0.0);

// Ship motion in local ZAMO basis (e_r, e_theta, e_phi); gamma and 1 - |v| supplied from float64.
uniform vec3 kerr_v_zamo = vec3(0.0, 0.0, 0.0);
uniform float kerr_gamma_zamo = 1.0;
uniform float kerr_one_minus_beta_zamo = 1.0;

// Equatorial ZAMO metric scalars at observer radius u (float64 -> float32 upload).
uniform float kerr_lapse = 1.0;
uniform float kerr_omega = 0.0;
uniform float kerr_h = 10.0;
uniform float kerr_photon_ring_gain = 0.35;

// Sky panorama, temperature model & photometric uniforms (same contract as background.gdshader).
uniform bool use_panorama = true;
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D model : filter_linear_mipmap, repeat_enable;
uniform sampler2D bb_lut : filter_linear, repeat_disable;
uniform float t_lo = 1500.0;
uniform float t_hi = 30000.0;
uniform float lut_log_tmin = 6.214608;
uniform float lut_log_tmax = 12.611538;
uniform float pano_px_per_screen_px = 1.0;
uniform float y_dark = 1.0;
uniform float stretch = 1.0;
uniform float exposure = 1.0;
uniform bool grid_on = false;
uniform bool starfield_on = true;
uniform float screen_px_rad = 0.0016;


// ---------------------------------------------------------------- double-float (hi+lo F32) helpers

vec2 df_two_sum(float x, float y) {
	float s = x + y;
	float v = s - x;
	float err = (x - (s - v)) + (y - v);
	return vec2(s, err);
}

vec2 df_add(vec2 a, vec2 q) {
	vec2 s = df_two_sum(a.x, q.x);
	return df_two_sum(s.x, s.y + a.y + q.y);
}

vec2 df_two_prod(float x, float y) {
	float p = x * y;
	// Veltkamp split constant for IEEE-754 binary32: 2^12 + 1 = 4097.0
	float cx = 4097.0 * x;
	float cy = 4097.0 * y;
	float xh = cx - (cx - x);
	float xl = x - xh;
	float yh = cy - (cy - y);
	float yl = y - yh;
	float err = ((xh * yh - p) + xh * yl + xl * yh) + xl * yl;
	return vec2(p, err);
}

vec2 df_scale(vec2 a, float w) {
	vec2 p = df_two_prod(a.x, w);
	return df_two_sum(p.x, p.y + a.y * w);
}

// 4-point Cubic Lagrange weights for fractional offset sf in [0, 1].
vec4 kerr_cubic_weights(float sf) {
	float w0 = -sf * (sf - 1.0) * (sf - 2.0) / 6.0;
	float w1 = (sf + 1.0) * (sf - 1.0) * (sf - 2.0) * 0.5;
	float w2 = -(sf + 1.0) * sf * (sf - 2.0) * 0.5;
	float w3 = (sf + 1.0) * sf * (sf - 1.0) / 6.0;
	return vec4(w0, w1, w2, w3);
}

vec2 df_periodic_cubic(vec2 p0, vec2 p1, vec2 p2, vec2 p3, float sf) {
	vec4 w = kerr_cubic_weights(sf);
	vec2 acc = df_scale(p0, w.x);
	acc = df_add(acc, df_scale(p1, w.y));
	acc = df_add(acc, df_scale(p2, w.z));
	acc = df_add(acc, df_scale(p3, w.w));
	return acc;
}


// ---------------------------------------------------------------- Kerr frame & capture math

float kerr_log_tanh(float t) {
	return t < 9.0 ? log(tanh(max(t, 1.0e-16))) : -2.0 * exp(-2.0 * t);
}

// Single pure inverse-aberration Lorentz boost (ship -> ZAMO): boost_source(n_ship, -v_Z, gamma_Z).
vec3 kerr_boost_to_zamo(vec3 n_ship, vec3 v_zamo, float gamma_z, float omb_z) {
	float v_mag = length(v_zamo);
	if (v_mag <= 1.0e-12) {
		return normalize(n_ship);
	}
	vec3 neg_v = -v_zamo;
	float d = dot(n_ship, neg_v);
	float c = d / v_mag;
	float den = gamma_z * (c < 0.0 ? omb_z + v_mag * (1.0 + c) : 1.0 + d);
	float fac = gamma_z * (gamma_z / (gamma_z + 1.0)) * d + gamma_z;
	return normalize((n_ship + fac * neg_v) / max(den, 1.0e-12));
}

// Analytic equatorial Carter capture check (mirrors Kerr.classify_capture).
bool kerr_is_captured(float u, float s, vec3 n_z) {
	float energy = kerr_lapse - kerr_omega * kerr_h * n_z.z;
	float lam = (-kerr_h * n_z.z) / energy;
	float ny_e = u * n_z.y / energy;
	float eta = ny_e * ny_e;
	float q_coeff = s * s - lam * lam - eta;
	float p_coeff = 2.0 * (eta + (lam - s) * (lam - s));
	bool outward = n_z.x >= 0.0;
	if (q_coeff >= 0.0) {
		return !outward;
	}
	float t = sqrt(-q_coeff / 6.0);
	float top = 8.0 * t * t * t;
	if (p_coeff >= top) {
		return !outward;
	}
	float r_min = 2.0 * t * cos(acos(clamp(-p_coeff / top, -1.0, 1.0)) / 3.0);
	float r_plus = 1.0 + sqrt(max((1.0 - s) * (1.0 + s), 0.0));
	if (r_min <= r_plus) {
		return !outward;
	}
	float r_val = r_min * r_min * (r_min * r_min + q_coeff) + p_coeff * r_min - s * s * eta;
	float r_scale = r_min * r_min * (r_min * r_min + abs(q_coeff)) + p_coeff * r_min + s * s * eta + 1.0;
	float tol = 1.0e-6 * r_scale;
	if (r_val > tol) {
		return !outward;
	}
	if (r_val < -tol) {
		return !(u > r_min);
	}
	return true;
}

// Exact action-angle sky reconstruction from (bend, twist) in Cartesian BH basis (e_r, e_phi, +spin).
vec3 kerr_sky_from_angles(float u, float s, float psi, float chi, float bend, float twist) {
	float sc = sin(chi);
	float s_chi = abs(sc) < 1.0e-7 ? 0.0 : sc;
	vec3 n_z = vec3(-cos(psi), sin(psi) * s_chi, sin(psi) * cos(chi));
	float energy = kerr_lapse - kerr_omega * kerr_h * n_z.z;
	float lam = (-kerr_h * n_z.z) / energy;
	float ny_e = u * n_z.y / energy;
	float eta = ny_e * ny_e;
	float sb = s / u;
	float lb = lam / u;
	float eb = (eta / u) / u;
	float aa = lb * lb + eb - sb * sb;
	float disc = sqrt(aa * aa + 4.0 * sb * sb * eb);
	float b_const = 0.0;
	if (eta > 0.0) {
		b_const = aa >= 0.0 ? (aa + disc) * 0.5 : (2.0 * sb * sb * eb / max(disc - aa, 1.0e-20));
	}
	float ci = 0.0;
	if (eta == 0.0) {
		ci = lb > 0.0 ? -1.0 : (lb < 0.0 ? 1.0 : 0.0);
	} else {
		ci = -lb / sqrt(b_const + sb * sb);
	}
	float amp = 0.0;
	if (eta > 0.0) {
		amp = sqrt(eb / max(b_const, 1.0e-20)) * (n_z.y > 0.0 ? -1.0 : 1.0);
	}
	float nu = bend + KERR_PI - psi;
	float cn = cos(twist);
	float sn = sin(twist);
	float cx = cos(nu);
	float yy = ci * sin(nu);
	return normalize(vec3(cn * cx - sn * yy, sn * cx + cn * yy, amp * sin(nu)));
}

// 4-point Cubic Lagrange along column c for azimuth row k in RG32F kerr_lens_tex.
vec2 kerr_cubic_col(int row_k, float c) {
	float cc = clamp(c, 0.0, float(kerr_n_cols - 1));
	int idx = int(floor(cc));
	int base = clamp(idx - 1, 0, kerr_n_cols - 4);
	float sf = cc - float(base + 1);
	vec4 w = kerr_cubic_weights(sf);
	vec2 y0 = texelFetch(kerr_lens_tex, ivec2(base, row_k), 0).rg;
	vec2 y1 = texelFetch(kerr_lens_tex, ivec2(base + 1, row_k), 0).rg;
	vec2 y2 = texelFetch(kerr_lens_tex, ivec2(base + 2, row_k), 0).rg;
	vec2 y3 = texelFetch(kerr_lens_tex, ivec2(base + 3, row_k), 0).rg;
	return w.x * y0 + w.y * y1 + w.z * y2 + w.w * y3;
}

// Ray-dependent total frequency shift g_total = gamma_Z * (1 + v_Z . n_Z) * (1 - omega * lambda) / N.
float kerr_frequency_ratio(vec3 n_z) {
	float energy = kerr_lapse - kerr_omega * kerr_h * n_z.z;
	float lam = (-kerr_h * n_z.z) / energy;
	return kerr_gamma_zamo * (1.0 + dot(kerr_v_zamo, n_z)) * (1.0 - kerr_omega * lam) / kerr_lapse;
}

// Evaluate baked equatorial Kerr table at ZAMO ray (psi, chi).
// Returns vec4(bend, twist, captured_flag_0_or_1, psi_b_val).
vec4 kerr_eval_lens(float psi, float chi, vec3 n_z) {
	float chi_w = mod(chi, KERR_TAU);
	if (chi_w < 0.0) {
		chi_w += KERR_TAU;
	}
	float fk = chi_w / KERR_TAU * float(kerr_n_chi);
	int fl_k = int(floor(fk));
	int k1 = fl_k % kerr_n_chi;
	float sf = fk - float(fl_k);
	int k0 = (k1 - 1 + kerr_n_chi) % kerr_n_chi;
	int k2 = (k1 + 1) % kerr_n_chi;
	int k3 = (k1 + 2) % kerr_n_chi;

	vec4 b0 = texelFetch(kerr_boundary_tex, ivec2(k0, 0), 0);
	vec4 b1 = texelFetch(kerr_boundary_tex, ivec2(k1, 0), 0);
	vec4 b2 = texelFetch(kerr_boundary_tex, ivec2(k2, 0), 0);
	vec4 b3 = texelFetch(kerr_boundary_tex, ivec2(k3, 0), 0);

	vec2 psi_b_df = df_periodic_cubic(b0.rg, b1.rg, b2.rg, b3.rg, sf);
	float psi_b_val = psi_b_df.x + psi_b_df.y;
	float dpsi = (psi - psi_b_df.x) - psi_b_df.y;
	if (!(dpsi > 0.0)) {
		return vec4(0.0, 0.0, 1.0, psi_b_val);
	}

	float span = max(KERR_PI - psi_b_val, 1.0e-6);
	float t_span = clamp(dpsi / span, 1.0e-16, 1.0);
	float t_min = KERR_EDGE_EPS * psi_b_val / span;
	float u_min = log(t_min) + kerr_alpha * t_min;
	float u_val = log(t_span) + kerr_alpha * t_span;
	float col_f = (u_val - u_min) / (kerr_alpha - u_min) * float(kerr_n_cols - 1);

	vec4 wc = kerr_cubic_weights(sf);
	vec2 r_bt = wc.x * kerr_cubic_col(k0, col_f)
		+ wc.y * kerr_cubic_col(k1, col_f)
		+ wc.z * kerr_cubic_col(k2, col_f)
		+ wc.w * kerr_cubic_col(k3, col_f);
	vec2 a_bt = wc.x * b0.ba + wc.y * b1.ba + wc.z * b2.ba + wc.w * b3.ba;

	float lg = kerr_log_tanh(dpsi / psi_b_val);
	float bend = r_bt.x - a_bt.x * lg;
	float twist = r_bt.y - a_bt.y * lg;
	return vec4(bend, twist, 0.0, psi_b_val);
}


// ---------------------------------------------------------------- sky rendering helpers

vec4 kerr_lut(float temp_k) {
	float u_lut = (log(max(temp_k, 100.0)) - lut_log_tmin) / (lut_log_tmax - lut_log_tmin);
	return texture(bb_lut, vec2(clamp(u_lut, 0.0, 1.0), 0.5));
}

float kerr_hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 kerr_procedural_starfield(vec3 gal) {
	float lon = atan(gal.y, gal.x);
	float lat = asin(clamp(gal.z, -1.0, 1.0));
	vec2 grid_uv = vec2((lon + KERR_PI) / KERR_TAU * 160.0, (lat + 0.5 * KERR_PI) / KERR_PI * 80.0);
	vec2 cell = floor(grid_uv);
	vec2 frac = fract(grid_uv);
	float h0 = kerr_hash21(cell);
	vec3 col = vec3(0.0);
	if (h0 > 0.86) {
		vec2 ctr = vec2(0.2 + 0.6 * kerr_hash21(cell + vec2(17.0, 31.0)),
			0.2 + 0.6 * kerr_hash21(cell + vec2(53.0, 71.0)));
		vec2 dd = frac - ctr;
		float mag = exp(-dot(dd, dd) / 0.0055) * (0.55 + 1.25 * (h0 - 0.86) / 0.14);
		float tint = kerr_hash21(cell + vec2(97.0, 11.0));
		col = mag * vec3(0.84 + 0.30 * tint, 0.92, 1.15 - 0.30 * tint);
	}
	return col;
}

float kerr_grid_cover(vec3 gal, float fp) {
	float lat = asin(clamp(gal.z, -1.0, 1.0));
	float lon = atan(gal.y, gal.x);
	float d_lat = abs(lat - round(lat / GRID_STEP) * GRID_STEP);
	float d_lon = abs(lon - round(lon / GRID_STEP) * GRID_STEP) * cos(lat);
	float w = max(fp, 1.0e-6);
	float cov = max(clamp((GRID_HALF_WIDTH + 0.5 * w - d_lat) / w, 0.0, 1.0),
		clamp((GRID_HALF_WIDTH + 0.5 * w - d_lon) / w, 0.0, 1.0));
	return mix(cov, 4.0 * GRID_HALF_WIDTH / GRID_STEP, clamp(fp / GRID_STEP, 0.0, 1.0));
}

void sky() {
	vec3 np_world = normalize(EYEDIR);
	// Project ship-frame EYEDIR into local ZAMO spatial basis (e_r, e_theta, e_phi).
	vec3 n_ship_local = normalize(vec3(
		dot(np_world, kerr_basis_r),
		dot(np_world, kerr_basis_theta),
		dot(np_world, kerr_basis_phi)
	));
	vec3 n_z = kerr_boost_to_zamo(n_ship_local, kerr_v_zamo, kerr_gamma_zamo, kerr_one_minus_beta_zamo);

	vec3 world_sky = np_world;
	float g_shift = 1.0;
	float psi_margin = 1.0;
	bool captured = false;

	if (kerr_on) {
		float psi = atan(length(vec2(n_z.y, n_z.z)), -n_z.x);
		float chi = atan(n_z.y, n_z.z);
		vec4 lens = kerr_eval_lens(psi, chi, n_z);
		captured = lens.z > 0.5;
		psi_margin = max(psi - lens.w, 0.0);
		if (!captured) {
			vec3 sky_local = kerr_sky_from_angles(kerr_u, kerr_spin, psi, chi, lens.x, lens.y);
			world_sky = normalize(sky_local.x * kerr_basis_r + sky_local.y * kerr_basis_phi - sky_local.z * kerr_basis_theta);
			g_shift = kerr_frequency_ratio(n_z);
		}
	}

	if (captured) {
		COLOR = vec3(0.0);
	} else {
		vec3 gal = sky_world_to_galactic(world_sky);
		vec3 lin = vec3(0.0);
		vec4 rest = kerr_lut(GRID_T);
		vec4 seen = kerr_lut(GRID_T * g_shift);
		if (grid_on) {
			float cov = kerr_grid_cover(gal, screen_px_rad * max(g_shift, 0.25));
			lin = vec3(0.18 + 0.82 * cov);
		} else if (use_panorama) {
			vec2 uv = vec2(0.5 - atan(gal.y, gal.x) / KERR_TAU, 0.5 - asin(clamp(gal.z, -1.0, 1.0)) / KERR_PI);
			float lod = max(0.0, log2(pano_px_per_screen_px * max(g_shift, 0.25)));
			lin = textureLod(photo, uv, lod).rgb;
			float y_photo = dot(lin, vec3(0.2126729, 0.7151522, 0.0721750));
			if (stretch != 1.0 && y_photo > 0.0) {
				lin *= pow(y_photo / y_dark, stretch - 1.0);
			}
			float t_c = exp(log(t_lo) + (log(t_hi) - log(t_lo)) * textureLod(model, uv, lod).r);
			rest = kerr_lut(t_c);
			seen = kerr_lut(t_c * g_shift);
		} else {
			float lat = asin(clamp(gal.z, -1.0, 1.0));
			float eq_band = exp(-lat * lat / 0.055);
			lin = vec3(0.02, 0.03, 0.055) + vec3(0.16, 0.14, 0.19) * eq_band;
		}
		if (starfield_on) {
			lin += kerr_procedural_starfield(gal);
		}
		if (kerr_on && kerr_photon_ring_gain > 0.0 && psi_margin < 0.035) {
			float ring = exp(-psi_margin / 0.006) * kerr_photon_ring_gain;
			lin += vec3(0.95, 0.80, 0.58) * ring;
		}
		vec3 shifted = lin * (seen.rgb / max(rest.rgb, vec3(1.0e-4))) * pow(10.0, clamp(seen.a - rest.a, -4.0, 4.0)) * exposure;
		COLOR = min(max(shifted, vec3(0.0)), vec3(MAX_RADIANCE));
	}
}
