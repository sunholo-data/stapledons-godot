extends SceneTree
## R3-REACH RE2 (1,000 ly) & RE3 (3,000 ly): headless test gate for
## ui/far_field_map_lod.gd and ui/galaxy_map.gd far-field zoom & provenance wiring.

var passed := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 1. Far-field scale constants & ring definitions.
	check("FarFieldMapLod.EPIC_DIST_MAX >= 3400.0", FarFieldMapLod.EPIC_DIST_MAX >= 3400.0)
	check("GalaxyMap.DIST_MAX >= 3000.0 (exact %.1f)" % GalaxyMap.DIST_MAX, GalaxyMap.DIST_MAX >= 3000.0 and GalaxyMap.DIST_MAX == FarFieldMapLod.EPIC_DIST_MAX)
	var rings: Array = FarFieldMapLod.EPIC_RINGS_LY
	check("EPIC_RINGS_LY has 4 rings [100, 326.1564, 1000, 3000]",
		rings.size() == 4
		and absf(float(rings[0]) - 100.0) < 1e-6
		and absf(float(rings[1]) - 326.1564) < 1e-4
		and absf(float(rings[2]) - 1000.0) < 1e-6
		and absf(float(rings[3]) - 3000.0) < 1e-6)
	check("GalaxyMap.EPIC_RINGS_LY matches FarFieldMapLod.EPIC_RINGS_LY", GalaxyMap.EPIC_RINGS_LY == FarFieldMapLod.EPIC_RINGS_LY)

	# 2. Synthesised ID detection & honest in-world provenance labels (D-68).
	var syn_id := "syn1:12,-3,0:4a9c0e71b2"
	var gaia_id := "Gaia DR3 5853498713190525696"
	var cns_id := "CNS5:3627"
	check("is_synthesised_star_id true for syn1: id", FarFieldMapLod.is_synthesised_star_id(syn_id))
	check("is_synthesised_star_id false for Gaia DR3 / CNS5 ids",
		not FarFieldMapLod.is_synthesised_star_id(gaia_id)
		and not FarFieldMapLod.is_synthesised_star_id(cns_id)
		and not FarFieldMapLod.is_synthesised_star_id(""))
	var syn_badge := FarFieldMapLod.provenance_badge(syn_id)
	var meas_badge := FarFieldMapLod.provenance_badge(gaia_id)
	check("provenance_badge distinguishes synthesised vs measured",
		syn_badge == "synthesised · thin-disc model"
		and meas_badge == "measured · catalogue")
	var sub_syn := FarFieldMapLod.subtitle_with_provenance(syn_id, 1420.5)
	check("subtitle_with_provenance formats synthesised star honestly",
		sub_syn.contains(syn_id) and sub_syn.contains("1420.50 ly") and sub_syn.contains("synthesised"))

	# 3. Visual tint differentiation (measured crisp vs synthesised cool-mist).
	var base := Color(1.0, 0.85, 0.6, 1.0)
	var meas_tint := FarFieldMapLod.star_tint_for(gaia_id, base)
	var syn_tint := FarFieldMapLod.star_tint_for(syn_id, base)
	check("measured star keeps exact base tint", meas_tint == base)
	check("synthesised star gets subtle cool-mist tint and softer alpha",
		syn_tint != base and syn_tint.a < base.a and syn_tint.a > 0.5 and syn_tint.b > base.b)
	check("GalaxyMap.star_display_tint delegates to FarFieldMapLod",
		GalaxyMap.star_display_tint(syn_id, base) == syn_tint
		and GalaxyMap.star_display_tint(gaia_id, base) == base)

	# 4. LOD tiers across camera distances 18..3400 ly.
	check("lod_tier_for_camera spans all 4 bands",
		FarFieldMapLod.lod_tier_for_camera(18.0) == "local_core"
		and FarFieldMapLod.lod_tier_for_camera(120.0) == "local_core"
		and FarFieldMapLod.lod_tier_for_camera(326.0) == "measured_reach"
		and FarFieldMapLod.lod_tier_for_camera(450.0) == "measured_reach"
		and FarFieldMapLod.lod_tier_for_camera(900.0) == "re2_kilolightyear"
		and FarFieldMapLod.lod_tier_for_camera(1350.0) == "re2_kilolightyear"
		and FarFieldMapLod.lod_tier_for_camera(2800.0) == "re3_sector"
		and FarFieldMapLod.lod_tier_for_camera(3400.0) == "re3_sector")

	# 5. Doom-horizon causal radius indicator.
	check("doom_horizon_ly clamps negative to 0 and respects causal limit",
		FarFieldMapLod.doom_horizon_ly(-50.0) == 0.0
		and FarFieldMapLod.doom_horizon_ly(0.0) == 0.0
		and absf(FarFieldMapLod.doom_horizon_ly(1250.0) - 1250.0) < 1e-6
		and absf(FarFieldMapLod.doom_horizon_ly(100000.0) - 3000.0) < 1e-6)
	check("doom_horizon_ly round-trip mode halves remaining years",
		absf(FarFieldMapLod.doom_horizon_ly(1800.0, true) - 900.0) < 1e-6
		and absf(FarFieldMapLod.doom_round_trip_horizon_ly(6000.0) - 3000.0) < 1e-6)

	# 6. Soft galactic star-cloud density haze alpha ramp.
	var h0 := FarFieldMapLod.density_haze_alpha(80.0)
	var h326 := FarFieldMapLod.density_haze_alpha(326.1564)
	var h800 := FarFieldMapLod.density_haze_alpha(800.0)
	var h1600 := FarFieldMapLod.density_haze_alpha(1600.0)
	var h3000 := FarFieldMapLod.density_haze_alpha(3000.0)
	var h3400 := FarFieldMapLod.density_haze_alpha(3400.0)
	check("density_haze_alpha is 0 inside 326 ly and ramps smoothly to 0.35 at 3,000 ly",
		h0 == 0.0 and h326 == 0.0
		and h800 > 0.0 and h800 < h1600
		and h1600 < h3000
		and absf(h3000 - 0.35) < 1e-6
		and absf(h3400 - 0.35) < 1e-6)

	# 7. Ring labels are non-empty and in-world.
	check("ring_label formats 100 / 326 / 1000 / 3000 ly cleanly",
		FarFieldMapLod.ring_label(100.0).contains("100")
		and FarFieldMapLod.ring_label(326.1564).contains("326")
		and FarFieldMapLod.ring_label(1000.0).contains("1,000")
		and FarFieldMapLod.ring_label(3000.0).contains("3,000"))

	print("reach-cells-test: %d passed, %d failures" % [passed, failures])
	quit(1 if failures > 0 else 0)
