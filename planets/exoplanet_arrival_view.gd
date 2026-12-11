class_name ExoplanetArrivalView
extends Node3D
## Wave 10 (W10-2): Procedural Photometric Exoplanet Globes Outside the 3D Bridge Bow
## & in Live TelescopeView.
##
## Renders a resolved 3D world globe ~30 deg off the Bridge bow (per camera-forward.md D-93)
## using physical phase illumination from the host star, Rayleigh/haze atmosphere limb,
## specular oceans, cyclonic/terminator clouds, dark-side technosignature lattices, and
## optional orbital rings (intact collector arc, broken remnant ring, or icy giant ring).
## All equirectangular textures are generated deterministically in memory (0 external binaries).

const REGIMES := [
	"biosphere",
	"eyeball_mdwarf",
	"technosignature",
	"remnant",
	"rocky_barren",
	"gas_giant",
]

const REGIME_LABELS := {
	"biosphere": "Living Biosphere",
	"eyeball_mdwarf": "Tidally Locked Ocean-Eye World",
	"technosignature": "Engineered World · Night Lattice",
	"remnant": "Weathered Remnant World",
	"rocky_barren": "Arid Rocky World",
	"gas_giant": "Banded Gas Giant",
}

const SOL_IDS := [
	"sol", "sun", "mercury", "venus", "earth", "moon", "mars",
	"jupiter", "saturn", "uranus", "neptune", "pluto", "titan", "europa", "ganymede", "callisto", "io",
]

const BOW_OFFSET_DEG := 30.0
const BOW_ELEVATION_DEG := 6.5
const PLACE_DIST := 10.0
const DEFAULT_ANGULAR_RADIUS_DEG := 4.8
const DEFAULT_TEX_W := 256
const DEFAULT_TEX_H := 128

var active := false
var planet_id := ""
var planet_name := ""
var target_id := ""
var regime := "biosphere"
var world_seed := 1
var host_teff_k := 5772.0
var radius_earth := 1.1
var angular_radius_rad := deg_to_rad(DEFAULT_ANGULAR_RADIUS_DEG)
var direction_world := Vector3(0.0, 0.0, -1.0)
var sun_dir_world := Vector3(0.75, 0.25, 0.6).normalized()
var pole_world := Vector3.UP
var rotation_angle := 0.0
var rotation_rate := 0.015

var has_ring := false
var ring_broken := false
var ring_metallic := false
var ring_inner := 1.42
var ring_outer := 2.15
var ring_color := Color(0.78, 0.72, 0.62)
var atmosphere_color := Color(0.28, 0.58, 0.98)
var atmosphere_strength := 0.85
var ocean_specular := 0.65

var albedo_image: Image
var cloud_image: Image
var night_image: Image
var albedo_tex: ImageTexture
var cloud_tex: ImageTexture
var night_tex: ImageTexture

var _mesh_node: MeshInstance3D
var _material: ShaderMaterial

static var _cached_shader: Shader = null
static var _tex_cache := {}


func _init() -> void:
	name = "ExoplanetArrivalView"
	visible = false
	_build_visual()


func _build_visual() -> void:
	_mesh_node = MeshInstance3D.new()
	_mesh_node.name = "ExoplanetGlobeQuad"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_mesh_node.mesh = quad
	_mesh_node.extra_cull_margin = 16384.0
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = get_shader()
	_material.render_priority = 6
	_mesh_node.material_override = _material
	add_child(_mesh_node)


static func get_shader() -> Shader:
	if _cached_shader != null:
		return _cached_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

const float EXO_PI = 3.141592653589793;
const float EXO_TAU = 6.283185307179586;

uniform vec3 centre_w = vec3(0.0, 0.0, -10.0);
uniform float radius = 1.1;
uniform vec3 sun_dir_w = vec3(0.7, 0.25, 0.65);
uniform vec3 star_tint = vec3(1.0, 0.96, 0.90);
uniform mat3 body_basis = mat3(1.0);
uniform float rot_angle = 0.0;
uniform float exposure_gain = 1.15;

uniform sampler2D albedo_tex : source_color, filter_linear, repeat_enable;
uniform sampler2D cloud_tex : source_color, filter_linear, repeat_enable;
uniform sampler2D night_tex : source_color, filter_linear, repeat_enable;

uniform vec3 atm_color = vec3(0.28, 0.58, 0.98);
uniform float atm_strength = 0.85;
uniform float ocean_spec = 0.65;
uniform float night_gain = 1.0;

uniform bool has_ring = false;
uniform bool ring_broken = false;
uniform bool ring_metallic = false;
uniform float ring_inner = 1.42;
uniform float ring_outer = 2.15;
uniform vec3 ring_color = vec3(0.78, 0.72, 0.62);
uniform int inspect_mode = 0;

vec3 view_ray(vec2 frag, vec2 vp, mat4 inv_proj) {
	vec2 ndc = frag / vp * 2.0 - 1.0;
	vec4 v = inv_proj * vec4(ndc, 0.5, 1.0);
	return normalize(v.xyz / v.w);
}

void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(centre_w, 1.0)).xyz;
	float dist = max(length(c), 0.1);
	float extent = radius * (has_ring ? max(ring_outer * 1.08, 1.25) : 1.18);
	float s = clamp(extent / dist, 0.005, 0.97);
	if (abs(c.z) <= dist * s) {
		POSITION = vec4(VERTEX.xy, 0.0, 1.0);
	} else {
		vec3 ax = c / dist;
		vec3 up = abs(ax.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
		vec3 e1 = normalize(cross(up, ax));
		vec3 e2 = cross(ax, e1);
		float pix = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * max(VIEWPORT_SIZE.y, 1.0));
		float half_w = dist * (s / sqrt(max(1.0 - s * s, 0.01)) + 3.0 * pix);
		vec3 p = c + (VERTEX.x * e1 + VERTEX.y * e2) * half_w;
		POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	}
}

vec2 sphere_uv(vec3 n_body, float lon_shift) {
	float lon = atan(n_body.y, n_body.x) + lon_shift;
	float lat = asin(clamp(n_body.z, -1.0, 1.0));
	return vec2(fract(0.5 + lon / EXO_TAU), clamp(0.5 - lat / EXO_PI, 0.001, 0.999));
}

vec4 shade_ring(vec3 p_rel, vec3 sun_w, vec3 ray_w, vec3 pole_w, float rad) {
	float rr = length(p_rel) / max(rad, 1.0e-5);
	if (rr < ring_inner || rr > ring_outer) {
		return vec4(0.0);
	}
	float t_r = (rr - ring_inner) / max(ring_outer - ring_inner, 1.0e-4);
	// Radial bands & Cassini-style resonance gaps.
	float bands = 0.55 + 0.30 * sin(t_r * 28.0) + 0.15 * cos(t_r * 67.0 + 1.2);
	float gap = smoothstep(0.02, 0.06, abs(t_r - 0.58));
	float edge_fade = smoothstep(0.0, 0.07, t_r) * (1.0 - smoothstep(0.90, 1.0, t_r));

	// Azimuth in body equatorial plane for broken remnant debris or collector arcs.
	vec3 pb = transpose(body_basis) * normalize(p_rel);
	float az = atan(pb.y, pb.x);
	float az_mask = 1.0;
	if (ring_broken) {
		// Silent broken remnant orbital ring: fragmented debris arcs with dark voids.
		float seg1 = smoothstep(-0.15, 0.25, sin(az * 2.0 + 0.6) + 0.35 * sin(az * 5.0 - 0.4));
		float seg2 = smoothstep(0.05, 0.38, cos(az * 3.0 - 1.1));
		az_mask = clamp(max(seg1 * 0.85, seg2 * 0.65), 0.0, 1.0);
		if (az_mask < 0.05) {
			return vec4(0.0);
		}
	} else if (ring_metallic) {
		// Engineered orbital collector arc: segmented metallic lattice glint.
		float arc_seg = smoothstep(-0.25, 0.10, cos(az * 3.0 + 0.4));
		float ribs = 0.72 + 0.28 * abs(sin(az * 36.0));
		az_mask = arc_seg * ribs;
		if (az_mask < 0.04) {
			return vec4(0.0);
		}
	}

	// Planetary shadow cast onto the ring.
	float along_sun = dot(p_rel, sun_w);
	vec3 perp_sun = p_rel - along_sun * sun_w;
	float shadow_d = length(perp_sun) / max(rad, 1.0e-5);
	float sunlit = along_sun < 0.0 ? smoothstep(0.985, 1.025, shadow_d) : 1.0;

	float mu_sun = abs(dot(sun_w, pole_w));
	float fwd = pow(max(dot(-ray_w, sun_w), 0.0), 4.0) * 0.45;
	float glint = ring_metallic ? (0.45 + 1.15 * pow(max(dot(normalize(p_rel), normalize(sun_w - ray_w)), 0.0), 12.0)) : 0.0;
	float alpha_r = clamp(bands * gap * edge_fade * az_mask * (ring_metallic ? 0.78 : 0.64), 0.0, 0.92);
	vec3 col_r = ring_color * star_tint * (0.28 + 0.82 * mu_sun + fwd + glint) * (0.06 + 0.94 * sunlit);
	if (ring_metallic) {
		col_r += vec3(0.20, 0.72, 0.85) * 0.14 * az_mask * (1.0 - sunlit * 0.5);
	}
	return vec4(col_r * exposure_gain, alpha_r);
}

void fragment() {
	vec3 c_v = (VIEW_MATRIX * vec4(centre_w, 1.0)).xyz;
	mat3 inv_view = mat3(INV_VIEW_MATRIX);
	vec3 ray_v = view_ray(FRAGCOORD.xy, VIEWPORT_SIZE, INV_PROJECTION_MATRIX);
	vec3 ray_w = normalize(inv_view * ray_v);
	vec3 sun_w = normalize(sun_dir_w);

	float along = dot(ray_v, c_v);
	vec3 perp = c_v - along * ray_v;
	float perp_len = length(perp);
	float h2 = radius * radius - dot(perp, perp);

	vec3 globe_col = vec3(0.0);
	float globe_alpha = 0.0;
	float globe_dist = 1.0e30;

	if (along > 0.0 && h2 >= 0.0) {
		globe_dist = along - sqrt(h2);
		vec3 hit_v = ray_v * globe_dist;
		vec3 n_v = normalize(hit_v - c_v);
		vec3 n_w = normalize(inv_view * n_v);
		vec3 n_body = transpose(body_basis) * n_w;

		float cos_i = dot(n_w, sun_w);
		float cos_e = clamp(dot(n_v, -ray_v), 0.0, 1.0);

		vec2 uv_surf = sphere_uv(n_body, rot_angle);
		vec2 uv_cloud = sphere_uv(n_body, rot_angle * 1.18);
		vec4 alb = texture(albedo_tex, uv_surf);
		vec4 cld = texture(cloud_tex, uv_cloud);
		vec3 night_em = texture(night_tex, uv_surf).rgb * night_gain;

		// Physical day-side Lambert + soft twilight terminator scattering.
		float day_diffuse = max(cos_i, 0.0);
		float twilight = smoothstep(-0.14, 0.12, cos_i);
		float limb_soft = pow(max(cos_e, 0.02), 0.12);
		vec3 surf_rgb = alb.rgb * star_tint * (day_diffuse * 1.12 * limb_soft + twilight * 0.045);

		// Deep ocean specular glint on sunlit liquid water (alb.a holds ocean mask).
		vec3 half_vec = normalize(sun_w - ray_w);
		float spec_pow = pow(max(dot(n_w, half_vec), 0.0), 42.0);
		surf_rgb += star_tint * spec_pow * alb.a * ocean_spec * smoothstep(0.02, 0.28, cos_i) * (1.0 - cld.a * 0.85);

		// Cloud layer composited over surface with slightly softer terminator rolloff.
		float cloud_lit = max(cos_i + 0.06, 0.0) / 1.06;
		vec3 cloud_rgb = cld.rgb * star_tint * (cloud_lit * 1.18 + twilight * 0.05);
		vec3 combined = mix(surf_rgb, cloud_rgb, cld.a);

		// Rayleigh / atmospheric haze limb Fresnel glow.
		float fresnel = pow(clamp(1.0 - cos_e, 0.0, 1.0), 3.0);
		float day_limb = smoothstep(-0.22, 0.25, cos_i);
		vec3 twilight_tint = mix(vec3(0.95, 0.42, 0.22), atm_color, smoothstep(-0.10, 0.25, cos_i));
		combined += twilight_tint * fresnel * atm_strength * (0.14 + 0.92 * day_limb);

		// Dark-hemisphere night-side emission (technosignature geometric lattice along terminator).
		float night_mask = 1.0 - smoothstep(-0.14, 0.14, cos_i);
		combined += night_em * night_mask * 1.45;

		// Subtle planetshine floor so the silhouette reads cleanly against deep space.
		combined += atm_color * 0.008 * (1.0 - day_diffuse);

		if (inspect_mode == 1) {
			// Thermal / Night-Side IR false-colour instrument band.
			float surf_lum = dot(alb.rgb, vec3(0.299, 0.587, 0.114));
			float therm = clamp(0.18 + 0.62 * day_diffuse + 0.14 * twilight + (1.0 - alb.a) * 0.16 * surf_lum, 0.0, 1.0);
			vec3 ir_cold = vec3(0.08, 0.04, 0.22);
			vec3 ir_mid = vec3(0.68, 0.16, 0.28);
			vec3 ir_hot = vec3(1.00, 0.74, 0.24);
			vec3 ir_base = therm < 0.5 ? mix(ir_cold, ir_mid, therm * 2.0) : mix(ir_mid, ir_hot, (therm - 0.5) * 2.0);
			float term_band = exp(-pow(cos_i / 0.16, 2.0));
			vec3 ir_night = night_em * (2.6 + 1.8 * night_mask) + vec3(1.0, 0.65, 0.20) * dot(night_em, vec3(0.4, 0.4, 0.4)) * 1.4;
			combined = ir_base * (0.85 - 0.25 * cld.a) + vec3(0.95, 0.45, 0.15) * term_band * 0.28 + ir_night;
		} else if (inspect_mode == 2) {
			// Atmosphere & Biosignatures spectral highlight (Rayleigh column + O2/H2O/vegetation bands).
			float bio_idx = clamp((alb.g - alb.r) * 2.4 + alb.a * 0.55, 0.0, 1.0);
			vec3 bio_glow = mix(vec3(0.10, 0.55, 0.72), vec3(0.24, 0.94, 0.56), bio_idx);
			float limb_col = pow(clamp(1.0 - cos_e, 0.0, 1.0), 1.8);
			combined = mix(combined * 0.65, bio_glow * (0.35 + 0.75 * day_diffuse), 0.52);
			combined += mix(atm_color, vec3(0.32, 0.88, 0.96), 0.5) * limb_col * (0.45 + atm_strength * 1.35);
			combined += vec3(0.75, 0.92, 1.0) * cld.a * 0.22;
		} else if (inspect_mode == 3) {
			// Rings & Magnetosphere overlay (auroral ovals + magnetic meridian grid + tidal axis).
			float abs_lat_z = abs(n_body.z);
			float aurora_ring = exp(-pow((abs_lat_z - 0.88) / 0.048, 2.0));
			float aurora_wave = 0.65 + 0.35 * sin(atan(n_body.y, n_body.x) * 7.0 + rot_angle * 4.0);
			vec3 aurora_col = mix(vec3(0.18, 0.92, 0.72), vec3(0.62, 0.36, 0.96), smoothstep(0.84, 0.93, abs_lat_z));
			float lon_line = 1.0 - smoothstep(0.0, 0.04, abs(sin(atan(n_body.y, n_body.x) * 6.0)));
			float eq_line = exp(-pow(abs_lat_z / 0.018, 2.0));
			float tidal_spot = smoothstep(0.97, 0.996, abs(n_body.x));
			combined = combined * 0.62 + vec3(0.10, 0.28, 0.38) * (lon_line * 0.22 + eq_line * 0.35);
			combined += aurora_col * aurora_ring * aurora_wave * 1.35;
			combined += vec3(0.95, 0.72, 0.34) * tidal_spot * 0.75;
		}

		globe_col = combined * exposure_gain;
		// Crisp antialiased limb edge.
		float edge_px = max(sqrt(max(h2, 0.0)) / max(radius * 0.018, 1.0e-4), 0.0);
		globe_alpha = clamp(edge_px, 0.0, 1.0);
	} else if (along > 0.0 && (atm_strength > 0.05 || inspect_mode >= 2)) {
		// Thin outer Rayleigh atmospheric halo extending ~6% past the solid limb.
		float rr_limb = perp_len / max(radius, 1.0e-5);
		float halo_max = inspect_mode == 2 ? 1.24 : (inspect_mode == 3 ? 1.28 : 1.12);
		if (rr_limb < halo_max) {
			vec3 rim_w = normalize(inv_view * normalize(-perp));
			float rim_sun = smoothstep(-0.25, 0.35, dot(rim_w, sun_w));
			float decay = inspect_mode >= 2 ? 0.055 : 0.026;
			float boost = inspect_mode == 2 ? 1.15 : (inspect_mode == 3 ? 0.85 : 0.58);
			float halo_str = max(atm_strength, inspect_mode >= 2 ? 0.45 : 0.0);
			float halo = exp(-max(rr_limb - 1.0, 0.0) / decay) * halo_str * boost * (0.18 + 0.82 * rim_sun);
			vec3 halo_col = inspect_mode == 3 ? vec3(0.30, 0.84, 0.88) : (inspect_mode == 2 ? mix(atm_color, vec3(0.30, 0.90, 0.86), 0.45) : atm_color);
			globe_col = halo_col * halo * exposure_gain;
			globe_alpha = clamp(halo, 0.0, 0.88);
		}
	}

	// Optional equatorial ring (back and front of the globe).
	vec3 out_col = globe_col;
	float out_alpha = globe_alpha;
	if (has_ring) {
		vec3 pole_w = normalize(body_basis[2]);
		float dn = dot(ray_w, pole_w);
		if (abs(dn) > 1.0e-5) {
			float ring_dist = dot(centre_w, pole_w) / dn;
			if (ring_dist > 0.0) {
				vec3 p_rel = ray_w * ring_dist - centre_w;
				vec4 ring_rgba = shade_ring(p_rel, sun_w, ray_w, pole_w, radius);
				if (inspect_mode == 3 && ring_rgba.a > 0.002) {
					ring_rgba.rgb = mix(ring_rgba.rgb, vec3(0.45, 0.88, 0.95), 0.35) * 1.35;
					ring_rgba.a = clamp(ring_rgba.a * 1.25, 0.0, 0.96);
				}
				if (ring_rgba.a > 0.002) {
					if (ring_dist < globe_dist) {
						// Ring passes IN FRONT of the globe.
						out_col = ring_rgba.rgb * ring_rgba.a + out_col * (1.0 - ring_rgba.a);
						out_alpha = ring_rgba.a + out_alpha * (1.0 - ring_rgba.a);
					} else {
						// Ring passes BEHIND the globe.
						out_col = out_col * out_alpha + ring_rgba.rgb * ring_rgba.a * (1.0 - out_alpha);
						out_alpha = out_alpha + ring_rgba.a * (1.0 - out_alpha);
					}
				}
			}
		}
	}

	if (out_alpha <= 0.002) {
		discard;
	}
	ALBEDO = min(out_col / max(out_alpha, 0.05), vec3(12.0));
	ALPHA = clamp(out_alpha, 0.0, 1.0);
}
"""
	_cached_shader = sh
	return _cached_shader


## Deterministic 32-bit FNV-1a string hash (platform-independent across runs).
static func stable_seed(text: String, salt: int = 0) -> int:
	var h := 2166136261 ^ (salt & 0x7fffffff)
	for i in text.length():
		h = ((h ^ text.unicode_at(i)) * 16777619) & 0x7fffffff
	return maxi(h, 1)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge1 <= edge0:
		return 1.0 if x >= edge1 else 0.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Seamless spherical 3D procedural fBM on unit normal (nx, ny, nz) using deterministic
## trigonometric harmonics — fast in GDScript and completely free of polar pinching!
static func _fbm3(nx: float, ny: float, nz: float, seed_f: float, octaves: int = 4) -> float:
	var sum := 0.0
	var amp := 0.5
	var freq := 1.7
	var norm := 0.0
	var px := nx
	var py := ny
	var pz := nz
	for oct in octaves:
		var ph := seed_f * (1.37 + float(oct) * 0.71) + float(oct) * 2.13
		var v1 := sin(px * freq * 2.1 + py * freq * 1.7 + ph)
		var v2 := cos(py * freq * 2.3 - pz * freq * 1.9 + ph * 1.3)
		var v3 := sin(pz * freq * 2.5 + px * freq * 1.3 - ph * 0.7)
		var wave := (v1 * v2 + v2 * v3 + v3 * v1) * 0.3333333
		sum += (0.5 + 0.5 * wave) * amp
		norm += amp
		# Mild domain warp across octaves for organic continents and clouds.
		var wx := px + 0.28 * v2
		var wy := py + 0.28 * v3
		var wz := pz + 0.28 * v1
		px = wx
		py = wy
		pz = wz
		freq *= 2.03
		amp *= 0.52
	return clampf(sum / maxf(norm, 1.0e-5), 0.0, 1.0)


## Generate deterministic equirectangular procedural textures (albedo, clouds, night)
## in memory for any of the 6 regimes. Cached by (regime, seed, width, height).
static func generate_regime_textures(regime_name: String, seed_val: int, tex_w: int = DEFAULT_TEX_W, tex_h: int = DEFAULT_TEX_H) -> Dictionary:
	var reg := regime_name if regime_name in REGIMES else "rocky_barren"
	var w := maxi(tex_w, 32)
	var h := maxi(tex_h, 16)
	var key := "%s:%d:%dx%d" % [reg, seed_val, w, h]
	if _tex_cache.has(key):
		return _tex_cache[key]

	var alb_bytes := PackedByteArray()
	var cld_bytes := PackedByteArray()
	var ngt_bytes := PackedByteArray()
	alb_bytes.resize(w * h * 4)
	cld_bytes.resize(w * h * 4)
	ngt_bytes.resize(w * h * 4)

	var seed_f := float((seed_val % 9973) + 13) * 0.193
	# Deterministic crater centres for rocky_barren and remnant worlds.
	var craters: Array = []
	if reg == "rocky_barren" or reg == "remnant":
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val ^ 0x51a7c3
		var count := 16 if reg == "rocky_barren" else 11
		for _i in count:
			var cz := rng.randf_range(-0.92, 0.92)
			var c_ang := rng.randf_range(0.0, TAU)
			var cr := sqrt(maxf(1.0 - cz * cz, 0.0))
			craters.append([cr * cos(c_ang), cr * sin(c_ang), cz, rng.randf_range(0.11, 0.28)])

	# Precompute sin/cos along longitude to keep pixel generation fast.
	var cos_lons := PackedFloat32Array()
	var sin_lons := PackedFloat32Array()
	cos_lons.resize(w)
	sin_lons.resize(w)
	for x in w:
		var lon := ((float(x) + 0.5) / float(w) - 0.5) * TAU
		cos_lons[x] = cos(lon)
		sin_lons[x] = sin(lon)

	var idx := 0
	for y in h:
		var v := (float(y) + 0.5) / float(h)
		var lat := (0.5 - v) * PI
		var cos_lat := cos(lat)
		var sin_lat := sin(lat)
		var abs_lat := absf(lat)

		for x in w:
			var nx := cos_lat * cos_lons[x]
			var ny := cos_lat * sin_lons[x]
			var nz := sin_lat

			var red_v := 0.4
			var grn_v := 0.4
			var blu_v := 0.4
			var ocean_a := 0.0
			var cld_r := 0.96
			var cld_g := 0.97
			var cld_b := 1.0
			var cld_a := 0.0
			var ngt_r := 0.0
			var ngt_g := 0.0
			var ngt_b := 0.0

			if reg == "biosphere":
				var elev := _fbm3(nx, ny, nz, seed_f, 4)
				var detail := _fbm3(nx * 2.4, ny * 2.4, nz * 2.4, seed_f + 7.1, 3)
				var ice := _smoothstep(1.08, 1.28, abs_lat + (elev - 0.5) * 0.25)
				if elev < 0.50:
					# Deep ocean with turquoise continental shelves.
					var depth := clampf((0.50 - elev) / 0.35, 0.0, 1.0)
					red_v = lerpf(0.08, 0.02, depth)
					grn_v = lerpf(0.28, 0.11, depth)
					blu_v = lerpf(0.46, 0.30, depth)
					ocean_a = 1.0 - ice * 0.9
				else:
					# Photosynthetic biosphere landmass (emerald-olive / red-edge vegetation + arid subtropics).
					var land_h := clampf((elev - 0.50) / 0.45, 0.0, 1.0)
					var moist := clampf(detail * 1.15 - absf(abs_lat - 0.42) * 0.35, 0.0, 1.0)
					var arid_r := 0.58 + 0.12 * land_h
					var arid_g := 0.46 + 0.08 * land_h
					var arid_b := 0.29 + 0.05 * land_h
					var bio_r := 0.16 + 0.14 * detail
					var bio_g := 0.38 + 0.18 * moist
					var bio_b := 0.14 + 0.08 * detail
					red_v = lerpf(arid_r, bio_r, moist)
					grn_v = lerpf(arid_g, bio_g, moist)
					blu_v = lerpf(arid_b, bio_b, moist)
					if land_h > 0.65:
						var peak := _smoothstep(0.65, 0.92, land_h)
						red_v = lerpf(red_v, 0.72, peak)
						grn_v = lerpf(grn_v, 0.71, peak)
						blu_v = lerpf(blu_v, 0.70, peak)
					ocean_a = 0.0
				if ice > 0.01:
					red_v = lerpf(red_v, 0.88, ice)
					grn_v = lerpf(grn_v, 0.92, ice)
					blu_v = lerpf(blu_v, 0.96, ice)
				# Swirling Coriolis cyclone cloud bands.
				var swirl_ang := sin_lat * 2.6 + (elev - 0.5) * 1.2
				var cs := cos(swirl_ang)
				var ss := sin(swirl_ang)
				var cx := nx * cs - ny * ss
				var cy := nx * ss + ny * cs
				var cloud_n := _fbm3(cx * 1.5, cy * 1.5, nz * 2.6, seed_f + 19.3, 4)
				var band_boost := 0.14 * cos(lat * 4.5)
				cld_a = _smoothstep(0.49, 0.74, cloud_n + band_boost) * 0.84

			elif reg == "eyeball_mdwarf":
				# Substellar point sits along +X in body frame (nx = +1, ny = 0, nz = 0).
				var sub_dot := clampf(nx, -1.0, 1.0)
				var sub_ang := acos(sub_dot) # 0 at substellar eye, PI/2 at terminator, PI at antistellar ice
				var rough := _fbm3(nx * 1.8, ny * 1.8, nz * 1.8, seed_f + 3.4, 4)
				var coast_ang := 0.60 + (rough - 0.5) * 0.16 # ~34 deg substellar ocean eye
				var glacier_outer := 1.18 + (rough - 0.5) * 0.14
				if sub_ang < coast_ang:
					# Warm sunlit open substellar ocean eye.
					var eye_t := clampf(sub_ang / maxf(coast_ang, 0.1), 0.0, 1.0)
					red_v = lerpf(0.03, 0.14, eye_t)
					grn_v = lerpf(0.22, 0.36, eye_t)
					blu_v = lerpf(0.42, 0.44, eye_t)
					ocean_a = 1.0
				elif sub_ang < glacier_outer:
					# Bright striated terminator glacier & snowpack ring.
					var gl_t := clampf((sub_ang - coast_ang) / maxf(glacier_outer - coast_ang, 0.1), 0.0, 1.0)
					var stria := 0.86 + 0.14 * sin(atan2(nz, ny) * 12.0 + rough * 6.0)
					red_v = lerpf(0.82, 0.66, gl_t) * stria
					grn_v = lerpf(0.88, 0.76, gl_t) * stria
					blu_v = lerpf(0.95, 0.88, gl_t) * stria
					ocean_a = 0.08
				else:
					# Dark frozen antistellar night-side ice cap.
					var night_t := clampf((sub_ang - glacier_outer) / (PI - glacier_outer), 0.0, 1.0)
					red_v = lerpf(0.32, 0.14, night_t) + rough * 0.08
					grn_v = lerpf(0.38, 0.19, night_t) + rough * 0.09
					blu_v = lerpf(0.48, 0.28, night_t) + rough * 0.11
					ocean_a = 0.0
				# Towering convective substellar cloud spiral + dense terminator storm wall.
				var wall := exp(-pow((sub_ang - 0.72) / 0.24, 2.0))
				var eye_storm := exp(-pow(sub_ang / 0.36, 2.0)) * 0.45
				var cn := _fbm3(nx * 2.2, ny * 2.2, nz * 2.2, seed_f + 29.7, 3)
				cld_r = 0.98
				cld_g = 0.90
				cld_b = 0.86
				cld_a = clampf(wall * (0.55 + 0.45 * cn) + eye_storm * cn, 0.0, 0.92)

			elif reg == "technosignature":
				var elev := _fbm3(nx, ny, nz, seed_f + 5.2, 4)
				var is_land := elev >= 0.46
				if not is_land:
					red_v = 0.04
					grn_v = 0.13
					blu_v = 0.24
					ocean_a = 0.95
				else:
					var metal := _fbm3(nx * 3.1, ny * 3.1, nz * 3.1, seed_f + 11.4, 3)
					red_v = 0.26 + 0.18 * metal
					grn_v = 0.30 + 0.16 * metal
					blu_v = 0.28 + 0.14 * metal
					ocean_a = 0.15
				var cn := _fbm3(nx * 1.9, ny * 1.9, nz * 2.5, seed_f + 41.0, 3)
				cld_a = _smoothstep(0.58, 0.82, cn) * 0.48
				# Dark-hemisphere geometric artificial lattice & luminous transit corridors.
				var lon_ang := atan2(ny, nx)
				var grid_lon := absf(sin(lon_ang * 12.0))
				var grid_lat := absf(sin(lat * 10.0))
				var diag_a := absf(sin((lon_ang + lat) * 9.0))
				var line_lon := 1.0 - _smoothstep(0.0, 0.085, grid_lon)
				var line_lat := 1.0 - _smoothstep(0.0, 0.085, grid_lat)
				var line_diag := 1.0 - _smoothstep(0.0, 0.070, diag_a)
				var node_hub := line_lon * line_lat
				var cluster := _smoothstep(0.36, 0.68, elev) * (1.0 - _smoothstep(1.05, 1.38, abs_lat))
				var lattice := clampf(maxf(maxf(line_lon, line_lat) * 0.72, line_diag * 0.55) + node_hub * 1.2, 0.0, 1.4) * cluster
				ngt_r = clampf(lattice * 1.05 + node_hub * cluster * 0.45, 0.0, 1.0)
				ngt_g = clampf(lattice * 0.72 + line_diag * cluster * 0.35, 0.0, 1.0)
				ngt_b = clampf(lattice * 0.22 + line_diag * cluster * 0.62, 0.0, 1.0)

			elif reg == "remnant":
				# Fractured grey-ochre weathered crust with dark tectonic scars and old craters.
				var elev := _fbm3(nx * 1.4, ny * 1.4, nz * 1.4, seed_f + 9.1, 4)
				var scar := absf(_fbm3(nx * 3.4, ny * 3.4, nz * 3.4, seed_f + 22.8, 3) - 0.5)
				var crack := 1.0 - _smoothstep(0.0, 0.045, scar)
				var crater_shade := 0.0
				for cr_row: Array in craters:
					var d_dot := clampf(nx * float(cr_row[0]) + ny * float(cr_row[1]) + nz * float(cr_row[2]), -1.0, 1.0)
					var ang_c := acos(d_dot)
					var r_c := float(cr_row[3])
					if ang_c < r_c * 1.25:
						var rim := exp(-pow((ang_c - r_c) / (r_c * 0.18), 2.0)) * 0.18
						var bowl := -0.22 * (1.0 - _smoothstep(0.0, r_c * 0.92, ang_c))
						crater_shade += rim + bowl
				var base := clampf(0.34 + 0.30 * elev + crater_shade - crack * 0.24, 0.08, 0.86)
				var ochre_mix := _smoothstep(0.42, 0.72, elev)
				red_v = clampf(lerpf(base * 0.92, base * 1.18, ochre_mix), 0.0, 1.0)
				grn_v = clampf(lerpf(base * 0.88, base * 0.96, ochre_mix), 0.0, 1.0)
				blu_v = clampf(lerpf(base * 0.82, base * 0.66, ochre_mix), 0.0, 1.0)
				ocean_a = 0.0
				var dust_n := _fbm3(nx * 2.1, ny * 2.1, nz * 2.1, seed_f + 51.0, 3)
				cld_r = 0.78
				cld_g = 0.68
				cld_b = 0.54
				cld_a = _smoothstep(0.66, 0.88, dust_n) * 0.22

			elif reg == "gas_giant":
				# Banded atmospheric belts & zones with Kelvin-Helmholtz wave shear & oval storm.
				var turb := _fbm3(nx * 2.6, ny * 2.6, nz * 4.2, seed_f + 13.7, 4)
				var band_lat := lat + (turb - 0.5) * 0.16
				var zone1 := 0.5 + 0.5 * sin(band_lat * 11.0 + seed_f)
				var zone2 := 0.5 + 0.5 * cos(band_lat * 21.0 - seed_f * 0.6)
				var belt := clampf(zone1 * 0.65 + zone2 * 0.35, 0.0, 1.0)
				# Palette shifts deterministically with seed (warm Jovian ochre vs cool Saturnian/Neptunian).
				var cool_variant := (seed_val % 3) == 2
				if cool_variant:
					red_v = lerpf(0.24, 0.66, belt) + (turb - 0.5) * 0.08
					grn_v = lerpf(0.36, 0.74, belt) + (turb - 0.5) * 0.07
					blu_v = lerpf(0.54, 0.84, belt) + (turb - 0.5) * 0.06
				else:
					red_v = lerpf(0.46, 0.90, belt) + (turb - 0.5) * 0.09
					grn_v = lerpf(0.30, 0.79, belt) + (turb - 0.5) * 0.08
					blu_v = lerpf(0.20, 0.62, belt) + (turb - 0.5) * 0.06
				# Anticyclonic oval storm at southern mid-latitude.
				var storm_lon := atan2(ny, nx) - 0.55
				var d_lon := fposmod(storm_lon + PI, TAU) - PI
				var d_lat := lat + 0.36
				var oval := (d_lon * d_lon) / (0.28 * 0.28) + (d_lat * d_lat) / (0.14 * 0.14)
				if oval < 1.2:
					var st := 1.0 - _smoothstep(0.25, 1.15, oval)
					red_v = lerpf(red_v, 0.84 if not cool_variant else 0.78, st)
					grn_v = lerpf(grn_v, 0.34 if not cool_variant else 0.84, st)
					blu_v = lerpf(blu_v, 0.22 if not cool_variant else 0.95, st)
				cld_r = 0.94
				cld_g = 0.90
				cld_b = 0.84
				cld_a = _smoothstep(0.55, 0.85, turb) * 0.28

			else:
				# "rocky_barren": cratered basaltic desert & dusty regolith.
				var elev := _fbm3(nx * 1.7, ny * 1.7, nz * 1.7, seed_f + 4.3, 4)
				var crater_shade := 0.0
				for cr_row: Array in craters:
					var d_dot := clampf(nx * float(cr_row[0]) + ny * float(cr_row[1]) + nz * float(cr_row[2]), -1.0, 1.0)
					var ang_c := acos(d_dot)
					var r_c := float(cr_row[3])
					if ang_c < r_c * 1.3:
						var rim := exp(-pow((ang_c - r_c) / (r_c * 0.16), 2.0)) * 0.22
						var bowl := -0.26 * (1.0 - _smoothstep(0.0, r_c * 0.90, ang_c))
						crater_shade += rim + bowl
				var lum := clampf(0.28 + 0.36 * elev + crater_shade, 0.08, 0.92)
				var rust := clampf(0.35 + 0.45 * elev, 0.0, 1.0)
				red_v = clampf(lum * (0.94 + 0.24 * rust), 0.0, 1.0)
				grn_v = clampf(lum * (0.78 + 0.10 * rust), 0.0, 1.0)
				blu_v = clampf(lum * (0.64 - 0.10 * rust), 0.0, 1.0)
				cld_a = 0.0

			alb_bytes[idx + 0] = clampi(int(round(clampf(red_v, 0.0, 1.0) * 255.0)), 0, 255)
			alb_bytes[idx + 1] = clampi(int(round(clampf(grn_v, 0.0, 1.0) * 255.0)), 0, 255)
			alb_bytes[idx + 2] = clampi(int(round(clampf(blu_v, 0.0, 1.0) * 255.0)), 0, 255)
			alb_bytes[idx + 3] = clampi(int(round(clampf(ocean_a, 0.0, 1.0) * 255.0)), 0, 255)

			cld_bytes[idx + 0] = clampi(int(round(clampf(cld_r, 0.0, 1.0) * 255.0)), 0, 255)
			cld_bytes[idx + 1] = clampi(int(round(clampf(cld_g, 0.0, 1.0) * 255.0)), 0, 255)
			cld_bytes[idx + 2] = clampi(int(round(clampf(cld_b, 0.0, 1.0) * 255.0)), 0, 255)
			cld_bytes[idx + 3] = clampi(int(round(clampf(cld_a, 0.0, 1.0) * 255.0)), 0, 255)

			ngt_bytes[idx + 0] = clampi(int(round(clampf(ngt_r, 0.0, 1.0) * 255.0)), 0, 255)
			ngt_bytes[idx + 1] = clampi(int(round(clampf(ngt_g, 0.0, 1.0) * 255.0)), 0, 255)
			ngt_bytes[idx + 2] = clampi(int(round(clampf(ngt_b, 0.0, 1.0) * 255.0)), 0, 255)
			ngt_bytes[idx + 3] = 255
			idx += 4

	var alb_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, alb_bytes)
	var cld_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, cld_bytes)
	var ngt_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, ngt_bytes)
	var pack := {
		"regime": reg,
		"seed": seed_val,
		"width": w,
		"height": h,
		"albedo_image": alb_img,
		"cloud_image": cld_img,
		"night_image": ngt_img,
		"albedo_tex": ImageTexture.create_from_image(alb_img),
		"cloud_tex": ImageTexture.create_from_image(cld_img),
		"night_tex": ImageTexture.create_from_image(ngt_img),
	}
	_tex_cache[key] = pack
	return pack


## Compute ~30 deg off-bow world-space direction in InteriorSky (camera-forward.md D-93).
static func bow_offset_sky_direction(heading_gal: PackedFloat64Array, attitude_basis: PackedFloat64Array = PackedFloat64Array(), az_deg: float = -BOW_OFFSET_DEG, el_deg: float = BOW_ELEVATION_DEG) -> Vector3:
	var az := deg_to_rad(az_deg)
	var el := deg_to_rad(el_deg)
	# glTF bow is (0, 0, -1); port is -X (kinematic +X), up is +Y.
	var gltf_dir := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()
	var ship_v := PackedFloat64Array(ShipCamera.ship_vector(gltf_dir))
	var basis := attitude_basis if attitude_basis.size() == 9 else ShipFrame.ship_basis(heading_gal)
	var gal := ShipFrame.to_galactic(basis, ship_v)
	return SkyFrame.to_world(Vector3(gal[0], gal[1], gal[2])).normalized()


## Derive deterministic arrival visual spec from sim world (`evidence`, `worlds`, `system`, `journey`).
static func derive_arrival_spec(world: Dictionary, target_id_hint: String = "", target_name_hint: String = "", seed_hint: int = 424242) -> Dictionary:
	var journey: Dictionary = world.get("journey", {}) if world.get("journey") is Dictionary else {}
	var plan: Dictionary = journey.get("plan", {}) if journey.get("plan") is Dictionary else {}
	var target: Dictionary = plan.get("target", {}) if plan.get("target") is Dictionary else {}
	var tid := target_id_hint if not target_id_hint.is_empty() else str(target.get("id", ""))
	var tname := target_name_hint if not target_name_hint.is_empty() else str(target.get("name", tid))

	var ship_pos: Dictionary = world.get("ship", {}).get("pos", {}) if world.get("ship") is Dictionary else {}
	var dist_from_sol := 0.0
	if not ship_pos.is_empty():
		var px := float(ship_pos.get("x", 0.0))
		var py := float(ship_pos.get("y", 0.0))
		var pz := float(ship_pos.get("z", 0.0))
		dist_from_sol = sqrt(px * px + py * py + pz * pz)

	var tid_lower := tid.to_lower()
	var tname_lower := tname.to_lower()

	# Detect dormant Gaia BH black-hole destinations.
	var bh_hit := tid_lower.contains("gaia bh") or tid_lower.contains("gaia_bh") or tid_lower.contains("gaia-bh") or tname_lower.contains("gaia bh") or tid_lower.begins_with("bh")
	if bh_hit:
		var mass_v := 9.62 if (tid_lower.contains("bh1") or tname_lower.contains("bh1")) else (8.94 if (tid_lower.contains("bh2") or tname_lower.contains("bh2")) else (32.7 if (tid_lower.contains("bh3") or tname_lower.contains("bh3")) else 10.0))
		var spin_v := 0.72 if mass_v < 20.0 else 0.85
		return {
			"is_sol": false,
			"is_black_hole": true,
			"target_id": tid,
			"label": tname if not tname.is_empty() else "Gaia BH",
			"mass_msun": mass_v,
			"spin": spin_v,
		}

	# Sol system check: keep Sol's physical SystemView planets untouched.
	var is_sol_id := tid_lower.is_empty() or (tid_lower in SOL_IDS) or tname_lower in ["sol", "sun", "earth"]
	if is_sol_id and dist_from_sol < 0.05:
		return {"is_sol": true, "is_black_hole": false, "target_id": tid}

	# Extract host star effective temperature from world.system.bodies if available.
	var host_teff := 5772.0
	for b_row: Variant in world.get("system", {}).get("bodies", []):
		if b_row is Dictionary and str(b_row.get("kind", "")) == "star":
			host_teff = float(b_row.get("teff_k", host_teff))
			if tname.is_empty():
				tname = str(b_row.get("name", tid))
			break

	var key_id := tid if not tid.is_empty() else ("system_%d" % roundi(dist_from_sol * 100.0))
	var world_s := stable_seed(key_id, seed_hint)

	# 1. Inspect world.evidence candidates for matching host/star/target biosignature or technosignature.
	var matched_cand: Dictionary = {}
	var ev_dict: Variant = world.get("evidence", {})
	if ev_dict is Dictionary:
		var cands: Variant = ev_dict.get("candidates", [])
		if cands is Array:
			for c: Variant in cands:
				if not (c is Dictionary):
					continue
				var chost := str(c.get("host", c.get("star_id", "")))
				var cid := str(c.get("id", ""))
				if (not tid.is_empty() and (chost == tid or cid == tid)) or (not tname.is_empty() and str(c.get("name", "")).to_lower().contains(tname_lower)):
					matched_cand = c
					break

	# 2. Inspect protocol 2.17 world.worlds (system / target) for physical planet rows.
	var matched_planet: Dictionary = {}
	var worlds_dict: Variant = world.get("worlds", {})
	if worlds_dict is Dictionary:
		var p_list: Array = []
		var sys_list: Variant = worlds_dict.get("system", [])
		if sys_list is Array and not sys_list.is_empty():
			p_list = sys_list
		else:
			var tgt_list: Variant = worlds_dict.get("target", [])
			if tgt_list is Array:
				p_list = tgt_list
		var best_rank := -1
		for p_row: Variant in p_list:
			if not (p_row is Dictionary):
				continue
			var hab := str(p_row.get("hab", "not_habitable"))
			var rank := 3 if hab == "habitable" else (2 if hab == "habitability_debated" else 1)
			if rank > best_rank:
				best_rank = rank
				matched_planet = p_row

	# Determine regime deterministically.
	var chosen_regime := ""
	var is_mdwarf := host_teff < 3900.0 or tid_lower.contains("trappist") or tname_lower.contains("trappist") or tid_lower.contains("proxima") or tname_lower.contains("proxima") or str(matched_cand.get("host_class", "")).to_lower().contains("m-dwarf")

	if not matched_cand.is_empty():
		var ckind := str(matched_cand.get("kind", "")).to_lower()
		var cchan := str(matched_cand.get("channel", "")).to_lower()
		var cstate := str(matched_cand.get("state", matched_cand.get("regime", ""))).to_lower()
		var ctags := str(matched_cand.get("tags", "")).to_lower()
		var blob := "%s %s %s %s" % [ckind, cchan, cstate, ctags]
		if blob.contains("techno") or blob.contains("narrowband") or blob.contains("beacon") or blob.contains("mir_excess") or blob.contains("10 um") or blob.contains("collector"):
			chosen_regime = "technosignature"
		elif blob.contains("remnant") or blob.contains("ruin") or blob.contains("ecocide"):
			chosen_regime = "remnant"
		elif blob.contains("bio") or blob.contains("o2") or blob.contains("ch4") or blob.contains("red_edge") or blob.contains("living"):
			chosen_regime = "eyeball_mdwarf" if is_mdwarf else "biosphere"

	var rad_earth := float(matched_planet.get("radius_earth", 1.15)) if not matched_planet.is_empty() and matched_planet.get("radius_earth") != null else 1.15
	if chosen_regime.is_empty() and not matched_planet.is_empty():
		var hab := str(matched_planet.get("hab", "not_habitable"))
		if rad_earth >= 3.5:
			chosen_regime = "gas_giant"
		elif hab == "habitable" or hab == "habitability_debated":
			chosen_regime = "eyeball_mdwarf" if is_mdwarf else "biosphere"
		else:
			chosen_regime = "rocky_barren" if (world_s % 3) != 0 else "remnant"

	if chosen_regime.is_empty():
		if is_mdwarf:
			chosen_regime = "eyeball_mdwarf"
		else:
			var fallback_pool := ["biosphere", "gas_giant", "rocky_barren", "remnant", "technosignature"]
			chosen_regime = fallback_pool[world_s % fallback_pool.size()]

	var p_id := str(matched_planet.get("id", "")) if not matched_planet.is_empty() else ""
	if p_id.is_empty():
		p_id = str(matched_cand.get("id", "")) if not matched_cand.is_empty() else ("exo:" + key_id)
	var p_name := str(matched_planet.get("name", "")) if not matched_planet.is_empty() else ""
	if p_name.is_empty():
		p_name = str(matched_cand.get("name", "")) if not matched_cand.is_empty() else ((tname if not tname.is_empty() else key_id) + " b")

	return {
		"is_sol": false,
		"is_black_hole": false,
		"target_id": key_id,
		"target_name": tname if not tname.is_empty() else key_id,
		"planet_id": p_id,
		"planet_name": p_name,
		"regime": chosen_regime,
		"seed": world_s,
		"host_teff_k": host_teff,
		"radius_earth": rad_earth,
	}


func configure_regime(regime_name: String, seed_val: int, p_name: String = "", p_id: String = "",
		dir_world: Vector3 = Vector3(-0.5, 0.11, -0.858).normalized(),
		star_dir_world: Vector3 = Vector3(0.65, 0.22, -0.72).normalized(),
		up_world: Vector3 = Vector3.UP,
		teff_k: float = 5772.0,
		t_id: String = "") -> Dictionary:
	regime = regime_name if regime_name in REGIMES else "rocky_barren"
	world_seed = maxi(absi(seed_val), 1)
	planet_name = p_name if not p_name.is_empty() else String(REGIME_LABELS.get(regime, "Exoplanet"))
	planet_id = p_id if not p_id.is_empty() else ("exo:%s:%d" % [regime, world_seed])
	target_id = t_id if not t_id.is_empty() else planet_id
	host_teff_k = clampf(teff_k, 2300.0, 28000.0)
	if dir_world.length_squared() > 1.0e-8:
		direction_world = dir_world.normalized()
	if up_world.length_squared() > 1.0e-8:
		pole_world = up_world.normalized()

	# Ensure dramatic phase illumination (avoid near-collinear full/new washout).
	var s_dir := star_dir_world.normalized() if star_dir_world.length_squared() > 1.0e-8 else Vector3.ZERO
	if s_dir.length_squared() < 0.5 or absf(s_dir.dot(direction_world)) > 0.94:
		var side := direction_world.cross(pole_world)
		if side.length_squared() < 1.0e-6:
			side = direction_world.cross(Vector3.RIGHT)
		side = side.normalized()
		var up_o := side.cross(direction_world).normalized()
		# ~68 deg phase angle: shows day hemisphere, atmospheric limb, terminator & night features.
		s_dir = (side * 0.88 + up_o * 0.24 - direction_world * 0.41).normalized()
	sun_dir_world = s_dir

	_configure_regime_optics()
	var pack := generate_regime_textures(regime, world_seed, DEFAULT_TEX_W, DEFAULT_TEX_H)
	albedo_image = pack["albedo_image"]
	cloud_image = pack["cloud_image"]
	night_image = pack["night_image"]
	albedo_tex = pack["albedo_tex"]
	cloud_tex = pack["cloud_tex"]
	night_tex = pack["night_tex"]

	active = true
	visible = true
	_upload_uniforms()
	return target_descriptor()


func configure_from_spec(spec: Dictionary, dir_world: Vector3, star_dir_world: Vector3, up_world: Vector3 = Vector3.UP) -> Dictionary:
	radius_earth = float(spec.get("radius_earth", 1.15))
	return configure_regime(
		str(spec.get("regime", "biosphere")),
		int(spec.get("seed", 424242)),
		str(spec.get("planet_name", "Exoplanet")),
		str(spec.get("planet_id", "")),
		dir_world,
		star_dir_world,
		up_world,
		float(spec.get("host_teff_k", 5772.0)),
		str(spec.get("target_id", ""))
	)


func _configure_regime_optics() -> void:
	has_ring = false
	ring_broken = false
	ring_metallic = false
	ring_inner = 1.42
	ring_outer = 2.15
	ring_color = Color(0.78, 0.72, 0.62)
	angular_radius_rad = deg_to_rad(DEFAULT_ANGULAR_RADIUS_DEG)
	rotation_rate = 0.015

	match regime:
		"biosphere":
			atmosphere_color = Color(0.28, 0.58, 0.98)
			atmosphere_strength = 0.92
			ocean_specular = 0.72
		"eyeball_mdwarf":
			atmosphere_color = Color(0.84, 0.46, 0.34)
			atmosphere_strength = 0.78
			ocean_specular = 0.68
			rotation_rate = 0.0 # tidally locked to host M-dwarf!
		"technosignature":
			atmosphere_color = Color(0.32, 0.74, 0.90)
			atmosphere_strength = 0.85
			ocean_specular = 0.55
			has_ring = true
			ring_metallic = true
			ring_inner = 1.36
			ring_outer = 1.88
			ring_color = Color(0.84, 0.76, 0.58)
		"remnant":
			atmosphere_color = Color(0.68, 0.54, 0.40)
			atmosphere_strength = 0.34
			ocean_specular = 0.05
			has_ring = true
			ring_broken = true
			ring_inner = 1.40
			ring_outer = 2.18
			ring_color = Color(0.66, 0.58, 0.48)
		"gas_giant":
			atmosphere_color = Color(0.56, 0.68, 0.86)
			atmosphere_strength = 0.65
			ocean_specular = 0.08
			angular_radius_rad = deg_to_rad(DEFAULT_ANGULAR_RADIUS_DEG * 1.18)
			has_ring = (world_seed % 3) != 0
			ring_inner = 1.38
			ring_outer = 2.25
			ring_color = Color(0.84, 0.78, 0.66)
		_:
			# rocky_barren
			atmosphere_color = Color(0.52, 0.45, 0.38)
			atmosphere_strength = 0.14
			ocean_specular = 0.02


func clear() -> void:
	active = false
	visible = false


func is_active() -> bool:
	return active and visible


func regime_label() -> String:
	return str(REGIME_LABELS.get(regime, regime.capitalize()))


func angular_offset_from_bow_deg(bow_world: Vector3) -> float:
	if bow_world.length_squared() < 1.0e-8:
		return 0.0
	var d := clampf(direction_world.normalized().dot(bow_world.normalized()), -1.0, 1.0)
	return rad_to_deg(acos(d))


func advance(delta: float) -> void:
	if not is_active() or rotation_rate == 0.0:
		return
	rotation_angle = fposmod(rotation_angle + maxf(delta, 0.0) * rotation_rate, TAU)
	if _material != null:
		_material.set_shader_parameter("rot_angle", rotation_angle)


func _body_basis() -> Basis:
	if regime == "eyeball_mdwarf":
		# Tidally locked: body +X points directly toward sun_dir_world (substellar ocean eye!).
		var bx := sun_dir_world.normalized()
		var up_ref := pole_world if absf(bx.dot(pole_world)) < 0.92 else Vector3.RIGHT
		var by := up_ref.cross(bx).normalized()
		var bz := bx.cross(by).normalized()
		return Basis(bx, by, bz)
	# Tilted axial obliquity (~18 deg) so equatorial rings & cloud bands read with rich 3D depth.
	var tilt_axis := direction_world.cross(pole_world)
	if tilt_axis.length_squared() < 1.0e-6:
		tilt_axis = Vector3.RIGHT
	var bz := pole_world.rotated(tilt_axis.normalized(), deg_to_rad(18.0)).normalized()
	var bx := sun_dir_world - bz * sun_dir_world.dot(bz)
	if bx.length_squared() < 1.0e-6:
		bx = Vector3.RIGHT - bz * Vector3.RIGHT.dot(bz)
	bx = bx.normalized()
	var by := bz.cross(bx).normalized()
	return Basis(bx, by, bz)


func _star_tint() -> Vector3:
	return Blackbody.rgb_unit_luminance(host_teff_k)


func _upload_uniforms() -> void:
	if _material == null:
		return
	var centre := direction_world * PLACE_DIST
	var drawn_r := PLACE_DIST * sin(angular_radius_rad)
	apply_to_material(_material, centre, drawn_r, 1.15)


## Upload this exoplanet's full procedural photometric uniforms onto any ShaderMaterial
## (used both by the Bridge window quad and by TelescopeView's live magnification viewport!).
func apply_to_material(mat: ShaderMaterial, centre_w: Vector3, drawn_radius: float, gain: float = 1.15) -> void:
	if mat == null:
		return
	if mat.shader != get_shader():
		mat.shader = get_shader()
	mat.set_shader_parameter("centre_w", centre_w)
	mat.set_shader_parameter("radius", drawn_radius)
	mat.set_shader_parameter("sun_dir_w", sun_dir_world)
	mat.set_shader_parameter("star_tint", _star_tint())
	mat.set_shader_parameter("body_basis", _body_basis())
	mat.set_shader_parameter("rot_angle", rotation_angle)
	mat.set_shader_parameter("exposure_gain", gain)
	if albedo_tex != null:
		mat.set_shader_parameter("albedo_tex", albedo_tex)
	if cloud_tex != null:
		mat.set_shader_parameter("cloud_tex", cloud_tex)
	if night_tex != null:
		mat.set_shader_parameter("night_tex", night_tex)
	mat.set_shader_parameter("atm_color", Vector3(atmosphere_color.r, atmosphere_color.g, atmosphere_color.b))
	mat.set_shader_parameter("atm_strength", atmosphere_strength)
	mat.set_shader_parameter("ocean_spec", ocean_specular)
	mat.set_shader_parameter("night_gain", 1.25 if regime == "technosignature" else 0.0)
	mat.set_shader_parameter("has_ring", has_ring)
	mat.set_shader_parameter("ring_broken", ring_broken)
	mat.set_shader_parameter("ring_metallic", ring_metallic)
	mat.set_shader_parameter("ring_inner", ring_inner)
	mat.set_shader_parameter("ring_outer", ring_outer)
	mat.set_shader_parameter("ring_color", Vector3(ring_color.r, ring_color.g, ring_color.b))
	mat.set_shader_parameter("inspect_mode", 0)


## Procedural Sol planet fallback for Live TelescopeView when assets/planets textures
## are unavailable or a Sol planet is an unresolved naked-eye point in SystemView.
static func apply_sol_planet_to_material(mat: ShaderMaterial, body: Dictionary, centre_w: Vector3, drawn_radius: float, sun_dir_w: Vector3) -> void:
	if mat == null:
		return
	if mat.shader != get_shader():
		mat.shader = get_shader()
	var bid := str(body.get("id", "earth")).to_lower()
	var reg := "rocky_barren"
	var seed_v := stable_seed("sol_" + bid, 101)
	var atm_col := Color(0.45, 0.44, 0.42)
	var atm_str := 0.15
	var ocean_sp := 0.0
	var ringed := false
	var r_in := 1.45
	var r_out := 2.30
	var r_col := Color(0.84, 0.78, 0.65)
	if bid == "earth":
		reg = "biosphere"
		atm_col = Color(0.26, 0.56, 0.98)
		atm_str = 0.92
		ocean_sp = 0.75
	elif bid == "jupiter":
		reg = "gas_giant"
		seed_v = 104
		atm_col = Color(0.76, 0.66, 0.52)
		atm_str = 0.55
	elif bid == "saturn":
		reg = "gas_giant"
		seed_v = 107
		atm_col = Color(0.82, 0.76, 0.58)
		atm_str = 0.52
		ringed = true
		r_in = 1.24
		r_out = 2.27
	elif bid == "uranus" or bid == "neptune":
		reg = "gas_giant"
		seed_v = 105 if bid == "neptune" else 102 # cool_variant (seed % 3 == 2)
		atm_col = Color(0.32, 0.62, 0.95)
		atm_str = 0.72
	elif bid == "venus" or bid == "titan":
		reg = "remnant"
		atm_col = Color(0.86, 0.72, 0.44)
		atm_str = 0.80
	elif bid == "mars":
		reg = "rocky_barren"
		atm_col = Color(0.78, 0.48, 0.34)
		atm_str = 0.28

	var pack := generate_regime_textures(reg, seed_v, DEFAULT_TEX_W, DEFAULT_TEX_H)
	var s_dir := sun_dir_w.normalized() if sun_dir_w.length_squared() > 1.0e-8 else Vector3(0.7, 0.2, 0.65).normalized()
	var pole := Vector3.UP
	var basis := Basis.IDENTITY
	if body.has("pole") and body.has("w_deg"):
		basis = Planets.body_basis(body["pole"], float(body["w_deg"]))
	else:
		var bx := Vector3.RIGHT
		var bz := pole.rotated(Vector3.RIGHT, deg_to_rad(23.0)).normalized()
		var by := bz.cross(bx).normalized()
		bx = by.cross(bz).normalized()
		basis = Basis(bx, by, bz)
	mat.set_shader_parameter("centre_w", centre_w)
	mat.set_shader_parameter("radius", drawn_radius)
	mat.set_shader_parameter("sun_dir_w", s_dir)
	mat.set_shader_parameter("star_tint", Blackbody.rgb_unit_luminance(Planets.T_SUN))
	mat.set_shader_parameter("body_basis", basis)
	mat.set_shader_parameter("rot_angle", 0.0)
	mat.set_shader_parameter("exposure_gain", 1.15)
	mat.set_shader_parameter("albedo_tex", pack["albedo_tex"])
	mat.set_shader_parameter("cloud_tex", pack["cloud_tex"])
	mat.set_shader_parameter("night_tex", pack["night_tex"])
	mat.set_shader_parameter("atm_color", Vector3(atm_col.r, atm_col.g, atm_col.b))
	mat.set_shader_parameter("atm_strength", atm_str)
	mat.set_shader_parameter("ocean_spec", ocean_sp)
	mat.set_shader_parameter("night_gain", 0.0)
	mat.set_shader_parameter("has_ring", ringed)
	mat.set_shader_parameter("ring_broken", false)
	mat.set_shader_parameter("ring_metallic", false)
	mat.set_shader_parameter("ring_inner", r_in)
	mat.set_shader_parameter("ring_outer", r_out)
	mat.set_shader_parameter("ring_color", Vector3(r_col.r, r_col.g, r_col.b))
	mat.set_shader_parameter("inspect_mode", 0)


## Generate higher-detail equirectangular procedural textures (default 512x256)
## for interactive close-up surface & atmospheric examination.
func generate_textures_hires(tex_w: int = 512, tex_h: int = 256) -> Dictionary:
	return generate_regime_textures(regime, world_seed, maxi(tex_w, 64), maxi(tex_h, 32))


## Project the active 3D arrival exoplanet globe into screen pixel coordinates for
## direct hover targeting & 1-click close-up inspection through the Bridge window.
func screen_pick_info(sky_cam: Camera3D, viewport_px: Vector2) -> Dictionary:
	if not is_active() or sky_cam == null or viewport_px.x <= 0.0 or viewport_px.y <= 0.0:
		return {"active": false}
	var view := sky_cam.global_basis.transposed()
	var local := view * direction_world.normalized()
	if not local.is_finite() or local.z >= 0.0:
		return {"active": false}
	var focal := 0.5 * viewport_px.y / tan(deg_to_rad(sky_cam.fov) * 0.5)
	if not is_finite(focal) or focal <= 0.0:
		return {"active": false}
	var center_px := Vector2(
		viewport_px.x * 0.5 - focal * local.x / local.z,
		viewport_px.y * 0.5 + focal * local.y / local.z
	)
	var radius_px := focal * tan(clampf(angular_radius_rad, 1.0e-5, 1.2))
	if not center_px.is_finite() or not is_finite(radius_px) or radius_px <= 0.0:
		return {"active": false}
	var pad := radius_px * (ring_outer if has_ring else 1.15)
	if not Rect2(-Vector2.ONE * pad, viewport_px + Vector2.ONE * 2.0 * pad).has_point(center_px):
		return {"active": false}
	return {
		"active": true,
		"id": planet_id,
		"name": planet_name,
		"regime": regime,
		"regime_label": regime_label(),
		"center_px": center_px,
		"radius_px": radius_px,
		"spec": target_descriptor(),
	}


func target_descriptor() -> Dictionary:
	return {
		"id": planet_id,
		"name": planet_name,
		"target_id": target_id,
		"kind": "exoplanet",
		"regime": regime,
		"regime_label": regime_label(),
		"seed": world_seed,
		"host_teff_k": host_teff_k,
		"radius_earth": radius_earth,
		"angular_radius_rad": angular_radius_rad,
		"has_ring": has_ring,
		"ring_broken": ring_broken,
		"ring_metallic": ring_metallic,
		"direction_world": direction_world,
		"sun_dir_world": sun_dir_world,
	}
