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
