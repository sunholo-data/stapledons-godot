extends SceneTree
## R2-KERR K1.3 CPU physics reference tests for physics/kerr.gd (relativity-spec §3b).
## Run: godot --headless --path . --script tests/test_kerr_physics.gd
## Verified via $(SCRIPT_GATE) in mk/kerr.mk (make kerr-physics-test).

var failures := 0
var passes := 0


func check_rel(label: String, got: float, want: float, rel_tol: float) -> void:
	var tol := rel_tol * maxf(absf(want), 1.0)
	if not is_nan(got) and absf(got - want) <= tol:
		passes += 1
		print("  ok    %-64s %s" % [label, String.num_scientific(got)])
	else:
		failures += 1
		print("  FAIL  %-64s got %s want %s (rel_tol %s)" % [label, String.num_scientific(got), String.num_scientific(want), String.num_scientific(rel_tol)])


func check_abs(label: String, got: float, want: float, abs_tol: float) -> void:
	if not is_nan(got) and absf(got - want) <= abs_tol:
		passes += 1
		print("  ok    %-64s %s" % [label, String.num_scientific(got)])
	else:
		failures += 1
		print("  FAIL  %-64s got %s want %s (abs_tol %s)" % [label, String.num_scientific(got), String.num_scientific(want), String.num_scientific(abs_tol)])


func check_true(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		passes += 1
		print("  ok    %-64s %s" % [label, detail])
	else:
		failures += 1
		print("  FAIL  %-64s %s" % [label, detail])


func test_rk_fixture_json() -> void:
	print("1. RK-1..RK-18 & RK-Q1 against tests/fixtures/kerr/rk.json (1e-12 rel)")
	var text := FileAccess.get_file_as_string("res://tests/fixtures/kerr/rk.json")
	var parsed: Variant = JSON.parse_string(text)
	check_true("rk.json parsed", parsed is Dictionary and parsed.has("records"))
	if not (parsed is Dictionary):
		return
	var records: Array = parsed["records"]
	var gm10 := 10.0 * Kerr.GM_SUN_SI
	var km_per_m := gm10 / (Kerr.C_SI * Kerr.C_SI) / 1000.0
	for rec in records:
		var rid: String = str(rec["id"])
		var s: float = float(rec["spin"])
		var q: String = str(rec["quantity"])
		var want: float = float(rec["precise"])
		var tag := "%s s=%s %s" % [rid, str(rec["spin"]), q]
		if rid == "RK-1":
			check_rel(tag, 2.0 * Kerr.horizon_r(s), want, 1.0e-12)
		elif rid == "RK-2":
			check_abs(tag, 2.0 * Kerr.horizon_inner_r(s), want, 1.0e-12)
		elif rid == "RK-3":
			check_rel(tag, 2.0 * Kerr.static_limit_r(s, 0.0), want, 1.0e-12)
		elif rid == "RK-4" or rid == "RK-5":
			var got := 2.0 * (Kerr.photon_orbit_pro(s) if q == "photon-pro" else Kerr.photon_orbit_ret(s))
			check_rel(tag, got, want, 1.0e-12)
		elif rid == "RK-6" or rid == "RK-7":
			var got := 2.0 * (Kerr.isco_pro(s) if q == "isco-pro" else Kerr.isco_ret(s))
			check_rel(tag, got, want, 1.0e-12)
		elif rid == "RK-8" or rid == "RK-8b":
			var k := 1.0 if q == "clock-pro" else -1.0
			var u := 2.0 * (Kerr.isco_pro(s) if k > 0.0 else Kerr.isco_ret(s))
			check_rel(tag, Kerr.orbit_clock_rate_kerr(u, s, k), want, 1.0e-12)
		elif rid == "RK-9":
			check_rel(tag, Kerr.horizon_omega(s), want, 1.0e-12)
		elif rid == "RK-10":
			check_rel(tag, Kerr.frame_drag_omega(2.0, 0.0, s), want, 1.0e-12)
		elif rid == "RK-11":
			check_rel(tag, Kerr.zamo_clock_rate(2.0, 0.0, s), want, 1.0e-12)
		elif rid == "RK-12":
			var u := 2.0 * Kerr.isco_pro(s)
			check_rel(tag, Kerr.orbit_local_speed_kerr(u, s, 1.0), want, 1.0e-12)
		elif rid == "RK-13":
			check_abs(tag, Kerr.static_clock_rate_kerr(2.0, 0.0, s), want, 1.0e-12)
		elif rid == "RK-18":
			if q == "rs-km":
				check_rel(tag, 2.0 * km_per_m, want, 1.0e-12)
			elif q == "static-limit-km":
				check_rel(tag, 2.0 * Kerr.static_limit_r(s, 0.0) * km_per_m, want, 1.0e-12)
			elif q == "horizon-km":
				check_rel(tag, 2.0 * Kerr.horizon_r(s) * km_per_m, want, 1.0e-12)
			elif q == "isco-pro-km":
				check_rel(tag, 2.0 * Kerr.isco_pro(s) * km_per_m, want, 1.0e-12)
			elif q == "period-ms":
				var u := 2.0 * Kerr.isco_pro(s)
				var omega := Kerr.orbit_omega_kerr(u, s, 1.0)
				var period_ms := (TAU / omega) * gm10 / (Kerr.C_SI * Kerr.C_SI * Kerr.C_SI) * 1000.0
				check_rel(tag, period_ms, want, 1.0e-12)
			elif q == "omega-h-rad-s":
				var om_si := Kerr.horizon_omega(s) * (Kerr.C_SI * Kerr.C_SI * Kerr.C_SI) / gm10
				check_rel(tag, om_si, want, 1.0e-12)
		elif rid == "RK-Q1":
			if q == "photon-pro":
				check_abs(tag, 2.0 * Kerr.photon_orbit_pro(0.0), want, 1.0e-15)
			elif q == "photon-retro":
				check_abs(tag, 2.0 * Kerr.photon_orbit_ret(0.0), want, 1.0e-15)
			elif q == "isco-pro":
				check_abs(tag, 2.0 * Kerr.isco_pro(0.0), want, 1.0e-15)
			elif q == "isco-retro":
				check_abs(tag, 2.0 * Kerr.isco_ret(0.0), want, 1.0e-15)
			elif q == "shadow":
				var sc := Kerr.shadow_circle(0.0)
				check_rel(tag, sqrt(sc["alpha"] * sc["alpha"] + sc["beta2"]), want, 1.0e-12)
			elif q == "frame-drag":
				check_abs(tag, Kerr.frame_drag_omega(3.0, 0.0, 0.0), want, 1.0e-15)


func test_shadow_critical_curve() -> void:
	print("2. RK-14..RK-17 Bardeen infinity shadow critical curve")
	var l := Kerr.shadow_alpha_beta(2.0 * Kerr.photon_orbit_pro(0.9), 0.9, 0.0)
	var r := Kerr.shadow_alpha_beta(2.0 * Kerr.photon_orbit_ret(0.9), 0.9, 0.0)
	check_rel("RK-14 alpha_min s=0.9", l["alpha"], -2.8444214034761693, 1.0e-12)
	check_rel("RK-14 alpha_max s=0.9", r["alpha"], 6.8323192304466666, 1.0e-12)
	check_abs("RK-14 beta2 prograde endpoint", l["beta2"], 0.0, 1.0e-10)
	check_abs("RK-14 beta2 retrograde endpoint", r["beta2"], 0.0, 1.0e-10)

	var top := Kerr.shadow_lambda_eta(3.0, 0.9)
	check_rel("RK-15 lambda(3) = -2s", top["lambda"], -1.8, 1.0e-12)
	check_rel("RK-15 eta(3) = 27", top["eta"], 27.0, 1.0e-12)
	check_rel("RK-15 beta_max = 3 sqrt(3)", sqrt(top["eta"]), 5.1961524227066319, 1.0e-12)

	check_abs("RK-16 shadow_mean s=0.9 N=200000", Kerr.shadow_mean(0.9, 200000), 5.0437368945142949, 1.0e-9)
	check_abs("RK-16 shadow_mean s=0.998 N=200000", Kerr.shadow_mean(0.998, 200000), 4.8770013845209779, 1.0e-9)

	var c45 := sqrt(0.5)
	var l45 := Kerr.shadow_alpha_beta(1.7314008858689569, 0.9, c45)
	var r45 := Kerr.shadow_alpha_beta(3.5194963858229091, 0.9, c45)
	var t45 := Kerr.shadow_alpha_beta(2.8040576874557806, 0.9, c45)
	check_rel("RK-17 45deg alpha_min", l45["alpha"], -3.4170599872799702, 1.0e-12)
	check_rel("RK-17 45deg alpha_max", r45["alpha"], 6.2964531467076725, 1.0e-12)
	check_rel("RK-17 45deg beta_max", sqrt(t45["beta2"]), 5.0696345295581239, 1.0e-12)


func test_frame_and_tides() -> void:
	print("3. V33 ZAMO/ship single-boost frame & DI-10 full equatorial Weyl tides")
	var ns := PackedFloat64Array([0.8, 0.0, 0.6])
	var f := Kerr.metric_frame(4.0, 0.9)
	var sc := Kerr.source_constants(4.0, 0.9, ns)
	check_rel("V33 lapse u=4 s=0.9", f["lapse"], 0.71537612301921329, 1.0e-12)
	check_rel("V33 omega u=4 s=0.9", f["omega"], 0.026139994191112402, 1.0e-12)
	check_rel("V33 h u=4 s=0.9", f["h"], 4.1490962871449489, 1.0e-12)
	check_rel("V33 lambda u=4 s=0.9", sc["lambda"], -3.8281581133503123, 1.0e-12)
	check_abs("V33 eta u=4 s=0.9", sc["eta"], 0.0, 1.0e-15)

	check_rel("V33 hover frequency_ratio", Kerr.frequency_ratio(4.0, 0.9, ns, Kerr.static_velocity(4.0, 0.9)), 1.4142135623730950, 1.0e-12)
	check_rel("V33 prograde frequency_ratio", Kerr.frequency_ratio(4.0, 0.9, ns, Kerr.circular_velocity(4.0, 0.9, 1.0)), 2.3084941047201764, 1.0e-12)
	check_rel("V33 retrograde frequency_ratio", Kerr.frequency_ratio(4.0, 0.9, ns, Kerr.circular_velocity(4.0, 0.9, -1.0)), 2.5866181264388675, 1.0e-12)

	var v := Kerr.radial_velocity(4.0, 0.9, -0.5)
	var g := Kerr.gamma_velocity(v)
	var n := PackedFloat64Array([0.6, 0.0, 0.8])
	var nz := Kerr.boost_source(n, PackedFloat64Array([-v[0], 0.0, -v[2]]), g)
	var back := Kerr.boost_source(nz, v, g)
	check_rel("V33 radial-approach gamma", g, 1.1682043170450399, 1.0e-12)
	check_rel("V33 radial-approach nz.x", nz[0], 0.78930098917940921, 1.0e-12)
	check_rel("V33 radial-approach nz.z", nz[2], 0.61400647266979697, 1.0e-12)
	check_abs("V33 boost roundtrip x", back[0], n[0], 1.0e-12)
	check_abs("V33 boost roundtrip z", back[2], n[2], 1.0e-12)

	var th := Kerr.tidal_readout(4.0, 0.9, Kerr.TIDE_HOVER)
	var tp := Kerr.tidal_readout(4.0, 0.9, Kerr.TIDE_ORBIT, 1.0)
	var tr := Kerr.tidal_readout(4.0, 0.9, Kerr.TIDE_ORBIT, -1.0)
	var trad := Kerr.tidal_readout(4.0, 0.9, Kerr.TIDE_RADIAL, -0.5)
	var tt := Kerr.tidal_tensor(4.0, 0.9, v)
	check_rel("DI-10 hover stretch u=4 s=0.9", th["stretch"], 4.0 * 0.03599609375, 1.0e-12)
	check_rel("DI-10 hover transverse u=4 s=0.9", th["transverse"], 0.0625, 1.0e-12)
	check_rel("DI-10 prograde orbit stretch", tp["stretch"], 4.0 * 0.038712993421052631579, 1.0e-12)
	check_rel("DI-10 retrograde orbit stretch", tr["stretch"], 4.0 * 1.016796875, 1.0e-12)
	check_rel("DI-10 radial motion stretch", trad["stretch"], 4.0 * 0.037578125, 1.0e-12)
	check_abs("DI-10 Weyl tensor traceless", tt["rr"] + tt["tt"] + tt["pp"], 0.0, 1.0e-13)
	check_true("DI-10 radial motion has off-diagonal rp", absf(tt["rp"]) > 0.0, "rp=%s" % String.num_scientific(tt["rp"]))


func test_nearcritical_and_lens_table() -> void:
	print("4. Near-critical Carter probes & K1.2 boundary-fixed lens table (<1.2e-4 rad, 0 false captures)")
	# Package kerr_nearcritical_test.ail check rays
	var nc0 := Kerr.trace_lens(6.0, 0.9, PackedFloat64Array([-0.9203516142673466, 0.0, -0.3910919407447428]), 0.005)
	check_true("near-critical s=0.9 prograde eps=1e-8 ok", nc0.get("ok", false))
	if nc0.get("ok", false):
		var sky: PackedFloat64Array = nc0["sky"]
		check_abs("near-critical s=0.9 sky.x", sky[0], -0.09011173613679652, 1.2e-4)
		check_abs("near-critical s=0.9 sky.y", sky[1], 0.9959316618174223, 1.2e-4)

	var nc1 := Kerr.trace_lens(6.0, 0.998, PackedFloat64Array([-0.9575863029166325, 0.0, -0.288146616267579]), 0.005)
	check_true("near-critical s=0.998 prograde eps=1e-8 ok", nc1.get("ok", false))
	if nc1.get("ok", false):
		var sky: PackedFloat64Array = nc1["sky"]
		check_abs("near-critical s=0.998 sky.x", sky[0], -0.060900935461991684, 1.2e-4)
		check_abs("near-critical s=0.998 sky.y", sky[1], -0.9981438153191424, 1.2e-4)

	# Full midpoint audit at u=6, s=0.9, chi=0.7 (the exact closed draft #380 failure case!)
	var cases := [
		{"label": "u6_s0.9_chi0.7", "u": 6.0, "s": 0.9, "chi": 0.7, "cols": 256, "stride": 1},
		{"label": "u6_s0.0_chi0.7", "u": 6.0, "s": 0.0, "chi": 0.7, "cols": 256, "stride": 2},
		{"label": "u6_s0.5_chi0.7", "u": 6.0, "s": 0.5, "chi": 0.7, "cols": 256, "stride": 2},
		{"label": "u6_s0.998_chi0.7", "u": 6.0, "s": 0.998, "chi": 0.7, "cols": 256, "stride": 2},
		{"label": "u10_s0.9_chi0.7", "u": 10.0, "s": 0.9, "chi": 0.7, "cols": 256, "stride": 2}
	]
	for cfg in cases:
		var u: float = cfg["u"]
		var s: float = cfg["s"]
		var chi: float = cfg["chi"]
		var n_cols: int = cfg["cols"]
		var stride: int = cfg["stride"]
		var row := Kerr.bake_row(u, s, chi, n_cols, 0.005)
		check_true("bake_row %s ok" % cfg["label"], row.get("ok", false))
		if not row.get("ok", false):
			continue
		var psi_b: float = float(row["psi_b_hi"]) + float(row["psi_b_lo"])
		var alpha: float = float(row["alpha"])
		var u_min: float = Kerr.u_min_for(psi_b, alpha)
		var span: float = PI - psi_b
		var max_bend := 0.0
		var max_twist := 0.0
		var max_sky := 0.0
		var false_caps := 0
		var legacy_false_caps := 0
		var legacy_max_bend := 0.0
		var i := 0
		while i < n_cols - 1:
			var u_mid := u_min + (alpha - u_min) * (float(i) + 0.5) / float(n_cols - 1)
			var psi := psi_b + span * Kerr.solve_t(u_mid, alpha)
			var ev := Kerr.eval_row(row, psi)
			var tr := Kerr.trace_lens(u, s, Kerr.screen_dir(psi, chi), 0.005)
			if ev["captured"]:
				false_caps += 1
			elif tr.get("ok", false):
				var truth := Kerr.lens_angles(tr, psi)
				max_bend = maxf(max_bend, absf(float(ev["bend"]) - float(truth["bend"])))
				max_twist = maxf(max_twist, absf(float(ev["twist"]) - float(truth["twist"])))
				max_sky = maxf(max_sky, Kerr.vec_dist(ev["sky"], tr["sky"]))
			if cfg["label"] == "u6_s0.9_chi0.7":
				var leg := Kerr.eval_row_legacy_f32(row, psi)
				if leg["captured"]:
					legacy_false_caps += 1
				elif tr.get("ok", false):
					var truth2 := Kerr.lens_angles(tr, psi)
					legacy_max_bend = maxf(legacy_max_bend, absf(float(leg["bend"]) - float(truth2["bend"])))
			if i + stride >= n_cols - 1 and i < n_cols - 2:
				i = n_cols - 2
			else:
				i += stride
		check_true("K1.2 %s 0 false captures" % cfg["label"], false_caps == 0, "false_caps=%d" % false_caps)
		check_true("K1.2 %s max_bend < 1.2e-4 rad" % cfg["label"], max_bend < 1.2e-4, "max_bend=%s" % String.num_scientific(max_bend))
		check_true("K1.2 %s max_twist < 1.2e-4 rad" % cfg["label"], max_twist < 1.2e-4, "max_twist=%s" % String.num_scientific(max_twist))
		check_true("K1.2 %s max_sky < 1.2e-4 rad" % cfg["label"], max_sky < 1.2e-4, "max_sky=%s" % String.num_scientific(max_sky))
		if cfg["label"] == "u6_s0.9_chi0.7":
			check_true("K1.2 legacy #380 fails while fixed passes",
				legacy_false_caps > 0 or legacy_max_bend > 1.2e-4,
				"legacy_false_caps=%d legacy_max_bend=%s" % [legacy_false_caps, String.num_scientific(legacy_max_bend)])

	# Zero-spin Schwarzschild reduction check against Schwarzschild.shadow_angle & deflection_exact
	var synge := Schwarzschild.shadow_angle(3.0)
	check_abs("s=0 boundary == Schwarzschild.shadow_angle(3)", Kerr.boundary_angle(6.0, 0.0, 0.7), synge, 1.0e-12)
	var s0_row := Kerr.bake_row(6.0, 0.0, 0.7, 256, 0.005)
	var s0_ev := Kerr.eval_row(s0_row, 1.2)
	check_abs("s=0 eval_row == Schwarzschild.deflection_exact(3, 1.2)", s0_ev["bend"], Schwarzschild.deflection_exact(3.0, 1.2), 1.2e-4)
	check_abs("s=0 twist == 0", s0_ev["twist"], 0.0, 1.0e-12)


func _init() -> void:
	test_rk_fixture_json()
	test_shadow_critical_curve()
	test_frame_and_tides()
	test_nearcritical_and_lens_table()
	print("kerr-physics: %d passed, %d failures" % [passes, failures])
	quit(0 if failures == 0 else 1)
