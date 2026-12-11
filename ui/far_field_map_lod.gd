class_name FarFieldMapLod
extends RefCounted
## R3-REACH RE2 (1,000 ly) & RE3 (3,000 ly): pure headless-testable far-field
## galaxy-map LOD tiers, scale rings, causal doom-horizon radius, soft thin-disc
## density haze ramp, and honest measured vs synthesised provenance formatting.
##
## All distance maths stay in float64 scalars; zero theme overrides or fourth-wall copy.

const EPIC_DIST_MAX := 3400.0
const REACH_BOUNDARY_LY := 326.1564
const RE2_RADIUS_LY := 1000.0
const RE3_RADIUS_LY := 3000.0
const EPIC_RINGS_LY := [100.0, 326.1564, 1000.0, 3000.0]
const MAX_HAZE_ALPHA := 0.35
const THIN_DISC_STRIDE := 6
const THIN_DISC_MIN_LY := 330.0
const THIN_DISC_MAX_LY := 3250.0
const THIN_DISC_SCALE_HEIGHT_LY := 180.0


## True for opaque thin-disc cell stars (`syn1:<cx>,<cy>,<cz>:<10-hex>`).
static func is_synthesised_star_id(star_id: String) -> bool:
	return star_id.begins_with("syn1:")


## In-world honest astronomy provenance label (D-68 / galaxy-beyond-measurement).
static func provenance_badge(star_id: String) -> String:
	if is_synthesised_star_id(star_id):
		return "synthesised · thin-disc model"
	return "measured · catalogue"


## Format subtitle text for a star with its provenance tag.
static func subtitle_with_provenance(star_id: String, distance_ly: float = -1.0) -> String:
	var badge := provenance_badge(star_id)
	if distance_ly >= 0.0:
		return "%s  ·  %.2f ly  ·  %s" % [star_id, distance_ly, badge]
	return "%s  ·  %s" % [star_id, badge]


## Visual tint differentiating measured stars (crisp full opacity) from
## thin-disc synthesised completions (subtle cool-mist desaturation & alpha).
static func star_tint_for(star_id: String, base_color: Color) -> Color:
	if not is_synthesised_star_id(star_id):
		return base_color
	var lum := 0.299 * base_color.r + 0.587 * base_color.g + 0.114 * base_color.b
	var mist := Color(0.68, 0.78, 0.90, base_color.a)
	var r := lerpf(lerpf(base_color.r, lum, 0.45), mist.r, 0.35)
	var g := lerpf(lerpf(base_color.g, lum, 0.45), mist.g, 0.35)
	var b := lerpf(lerpf(base_color.b, lum, 0.45), mist.b, 0.35)
	return Color(r, g, b, clampf(base_color.a * 0.78, 0.0, 1.0))


## Far-field camera LOD tier from camera orbit distance (ly).
static func lod_tier_for_camera(cam_dist_ly: float) -> String:
	if cam_dist_ly <= 120.0:
		return "local_core"
	if cam_dist_ly <= 450.0:
		return "measured_reach"
	if cam_dist_ly <= 1350.0:
		return "re2_kilolightyear"
	return "re3_sector"


## Light-speed causal horizon (ly) clamped to the 3,000 ly mission sphere.
## Pass `round_trip = true` for the two-way return horizon (`years * 0.5`).
static func doom_horizon_ly(years_remaining_earth: float, round_trip: bool = false) -> float:
	var scale := 0.5 if round_trip else 1.0
	var raw := maxf(0.0, years_remaining_earth) * scale
	return minf(raw, RE3_RADIUS_LY)


## Convenience two-way return causal horizon (ly) clamped to 3,000 ly.
static func doom_round_trip_horizon_ly(years_remaining_earth: float) -> float:
	return doom_horizon_ly(years_remaining_earth, true)


## Soft galactic star-cloud haze alpha: 0.0 inside 326.1564 ly, smoothly
## ramping 0.0 -> 0.35 across 326.1564..3,000 ly so unexpanded 40 ly cells
## read as thin-disc star-cloud density rather than a hard cliff at 100 pc.
static func density_haze_alpha(cam_dist_ly: float) -> float:
	if cam_dist_ly <= REACH_BOUNDARY_LY:
		return 0.0
	var t := clampf((cam_dist_ly - REACH_BOUNDARY_LY) / (RE3_RADIUS_LY - REACH_BOUNDARY_LY), 0.0, 1.0)
	var smooth := t * t * (3.0 - 2.0 * t)
	return MAX_HAZE_ALPHA * smooth


## In-world scale-ring label for far-field rings.
static func ring_label(radius_ly: float) -> String:
	if radius_ly >= 2900.0:
		return "3,000 ly (mission sphere)"
	if radius_ly >= 950.0:
		return "1,000 ly (thin-disc field)"
	if radius_ly >= 300.0:
		return "326 ly (100 pc Gaia reach)"
	if radius_ly >= 95.0 and radius_ly <= 105.0:
		return "100 ly"
	return "%d ly" % int(round(radius_ly))


## Deterministic Milky Way thin-disc starfield beyond the 326 ly Gaia sphere.
## Returns a PackedFloat32Array of stride THIN_DISC_STRIDE (6):
##   (x_ly, y_ly, z_ly, teff_k, size_px, alpha)
## in galactic light-years across r = 330..3250 ly with exponential scale height
## |z| ~ 180 ly and subtle Carina-Sagittarius (+x) / Local Orion-Cygnus (0) /
## Perseus (-x) spiral-arm density waves.
static func generate_thin_disc_sample(count := 4800, seed_val := 104729) -> PackedFloat32Array:
	var n := maxi(0, count)
	var out := PackedFloat32Array()
	out.resize(n * THIN_DISC_STRIDE)
	if n == 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var r_span := THIN_DISC_MAX_LY - THIN_DISC_MIN_LY
	for i in n:
		var x := 0.0
		var y := 0.0
		var r := THIN_DISC_MIN_LY
		var arm_crest := 0.5
		# Acceptance-rejection sample with subtle Carina-Sagittarius / Orion-Cygnus / Perseus spiral waves.
		for _attempt in 12:
			var u := rng.randf()
			r = THIN_DISC_MIN_LY + r_span * pow(u, 0.72)
			var theta := rng.randf() * TAU
			x = cos(theta) * r
			y = sin(theta) * r
			# Spiral pitch ~18 deg relative to Galactocentric circle; arm spacing ~2,100 ly.
			var arm_phase := (x * 0.95 + y * 0.31) / 2100.0 * TAU
			arm_crest = 0.5 + 0.5 * cos(arm_phase)
			var centre_bias := clampf(1.0 + 0.14 * (x / THIN_DISC_MAX_LY), 0.82, 1.16)
			var accept_p := clampf((0.46 + 0.48 * arm_crest) * centre_bias, 0.25, 1.0)
			if rng.randf() <= accept_p:
				break
		# Exponential thin-disc vertical profile (|z| ~ 180 ly; tighter ~95 ly for young OB/A arm tracers).
		var is_young_arm := arm_crest > 0.68 and rng.randf() < 0.28
		var scale_h := 95.0 if is_young_arm else THIN_DISC_SCALE_HEIGHT_LY
		var u_z := maxf(rng.randf(), 1.0e-5)
		var z_sign := 1.0 if rng.randf() >= 0.5 else -1.0
		var z := clampf(-scale_h * log(u_z), 0.0, 900.0) * z_sign
		# Effective temperature (K): warm thin-disc G/K/F field stars + blue-white OB/A spiral tracers.
		var teff := 5400.0
		if is_young_arm:
			teff = lerpf(7800.0, 15500.0, pow(rng.randf(), 1.4))
		else:
			var pop := rng.randf()
			if pop < 0.42:
				teff = lerpf(3600.0, 4900.0, rng.randf())
			elif pop < 0.82:
				teff = lerpf(4900.0, 6400.0, rng.randf())
			else:
				teff = lerpf(6400.0, 8600.0, rng.randf())
		# Smooth inner edge ramp across 330..460 ly so the thin disc blends continuously with Gaia 326 ly.
		var inner_blend := clampf((r - THIN_DISC_MIN_LY) / 130.0, 0.0, 1.0)
		var inner_smooth := 0.55 + 0.45 * (inner_blend * inner_blend * (3.0 - 2.0 * inner_blend))
		var outer_fade := 1.0 - 0.28 * clampf((r - 2200.0) / (THIN_DISC_MAX_LY - 2200.0), 0.0, 1.0)
		var lum_roll := pow(rng.randf(), 1.8)
		var size_px := clampf(lerpf(1.25, 3.25 if is_young_arm else 2.65, lum_roll), 1.15, 3.5)
		var alpha := clampf(lerpf(0.24, 0.72 if is_young_arm else 0.58, lum_roll) * inner_smooth * outer_fade, 0.16, 0.76)
		var base := i * THIN_DISC_STRIDE
		out[base] = x
		out[base + 1] = y
		out[base + 2] = z
		out[base + 3] = teff
		out[base + 4] = size_px
		out[base + 5] = alpha
	return out


## Smooth attenuation factor for the inner 25 pc / 100 pc Gaia point clouds when zoomed out
## past 320 ly, preventing additive blend_add saturation into a white snowball around Sol.
static func gaia_core_attenuation(cam_dist_ly: float) -> float:
	if cam_dist_ly <= 320.0:
		return 1.0
	var t := clampf((cam_dist_ly - 320.0) / 1480.0, 0.0, 1.0)
	var smooth := t * t * (3.0 - 2.0 * t)
	return lerpf(1.0, 0.18, smooth)


## Point-size scale factor for the inner Gaia core when zoomed out past 320 ly.
static func gaia_core_size_scale(cam_dist_ly: float) -> float:
	if cam_dist_ly <= 320.0:
		return 1.0
	var t := clampf((cam_dist_ly - 320.0) / 1480.0, 0.0, 1.0)
	var smooth := t * t * (3.0 - 2.0 * t)
	return lerpf(1.0, 0.58, smooth)


## Deterministic LOD stride for inner Gaia reach stars at far-field camera distances.
static func gaia_far_stride(cam_dist_ly: float) -> int:
	if cam_dist_ly <= 450.0:
		return 1
	if cam_dist_ly <= 900.0:
		return 6
	if cam_dist_ly <= 1600.0:
		return 16
	return 32
