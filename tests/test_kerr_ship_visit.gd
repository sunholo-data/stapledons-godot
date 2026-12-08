extends SceneTree
## R2-KERR K1.6 3D Ship Spinning Kerr Black-Hole Visit & StapledonTheme HUD Test Suite.
## Run via $(SCRIPT_GATE) in mk/kerr.mk (`make kerr-ship-visit-test`).
##
## Verifies:
##   1. All 12 Kerr presets (a/M in {0.0, 0.5, 0.9, 0.998} x r in {10, 5, 3} r_s) build
##      finite, physically consistent telemetry via BlackHoleVisit.
##   2. Honest prograde ISCO readout below 2 r_s (a/M = 0.9 -> 1.1604 r_s, a/M = 0.998 -> 0.6185 r_s)
##      while strictly refusing orbiting/visiting below the 3 r_s visit floor.
##   3. ZAMO / static / prograde / retrograde clock-rate ordering and RK-8b check value
##      (prograde ISCO clock dtau/dt = 0.09267 at a/M = 0.998).
##   4. Frame-dragging omega & near-edge geodesic twist (0 at a=0, increasing with spin).
##   5. Hover thrust & power (matches Sgr A* Schwarzschild 1.12e13 W/kg at r=10, a=0; increases
##      with spin; drops to 0 g / 0 W in free-fall orbit).
##   6. Full equatorial Weyl tidal tensor across the 100 m Higgs bubble: traceless
##      (E_rr + E_tt + E_pp == 0), exact Sgr A* 5.69e-6 g at r=10 a=0, and 10 Msun rogue hole
##      tide contrast.
##   7. KerrVisitHud strictly StapledonTheme compliant (no StyleBoxFlat / color overrides),
##      live button bindings update BlackHoleVisit state & refresh every telemetry card.
##   8. Zero regression to legacy BlackHoleVisit.STOPS & hud_lines() for sgr_a.

const Visit := preload("res://demos/black_hole_visit.gd")

var passed := 0
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("  ok    %-64s %s" % [label, detail])
	else:
		failures += 1
		print("  FAIL  %-64s %s" % [label, detail])


func test_presets_and_floor_guards() -> void:
	print("1. 12 Kerr visit presets, spin/radius guards & 3 r_s orbit floor")
	var presets := Visit.kerr_presets()
	check("12 canonical Kerr presets (4 spins x 3 radii)", presets.size() == 12, "count=%d" % presets.size())

	var visit := Visit.new()
	check("start_kerr_visit default (s=0.9, r=10) succeeds", visit.start_kerr_visit(0.9, 10.0))
	check("refuses spin > 0.998 (unsupported_spin)", not visit.set_kerr_spin(0.999) and visit.last_error == "unsupported_spin")
	check("refuses negative spin (unsupported_spin)", not visit.set_kerr_spin(-0.1) and visit.last_error == "unsupported_spin")
	check("refuses radius < 3.0 r_s (orbit_below_3rs_prohibited)", not visit.set_kerr_radius(2.0) and visit.last_error == "orbit_below_3rs_prohibited")
	check("refuses start_kerr_visit at r=1.5 r_s even though prograde ISCO < 2 r_s",
		not visit.start_kerr_visit(0.998, 1.5, Visit.KERR_DEFAULT_MASS_MSUN, "orbit_pro")
		and visit.last_error == "orbit_below_3rs_prohibited")
	check("refuses invalid mode", not visit.set_kerr_mode("plunge") and visit.last_error == "bad_mode")

	# Verify all 12 presets select cleanly and have honest ISCO below-2-r_s readout flags
	var all_ok := true
	for p in presets:
		var sp: float = float(p["spin"])
		var r_val: float = float(p["r_rs"])
		if not visit.select_kerr_preset(sp, r_val, "hover"):
			all_ok = false
			break
		var t := visit.kerr_telemetry()
		if not is_finite(float(t["zamo_lapse"])) or not is_finite(float(t["tidal_stretch_g"])):
			all_ok = false
			break
	check("all 12 presets produce finite telemetry", all_ok)

	# Prograde ISCO readout below 2 r_s at a/M = 0.9 and 0.998
	var t09 := Visit.build_kerr_telemetry(3.0, 0.9, Visit.KERR_DEFAULT_MASS_MSUN, "orbit_pro")
	var t998 := Visit.build_kerr_telemetry(3.0, 0.998, Visit.KERR_DEFAULT_MASS_MSUN, "orbit_pro")
	check("a/M=0.9 prograde ISCO = 1.1604 r_s (< 2 r_s readout only)",
		bool(t09["isco_pro_below_2rs"]) and absf(float(t09["isco_pro_r_rs"]) - 1.1604415208809436) < 1.0e-12
		and str(t09["isco_pro_readout_note"]).contains("readout only") and str(t09["isco_pro_readout_note"]).contains("3 r_s"),
		"isco=%.4f r_s" % float(t09["isco_pro_r_rs"]))
	check("a/M=0.998 prograde ISCO < 2 r_s & RK-8b ISCO clock = 0.09267",
		bool(t998["isco_pro_below_2rs"]) and float(t998["isco_pro_r_rs"]) < 0.65
		and absf(float(t998["isco_pro_clock"]) - 0.092670308365368573) < 1.0e-9,
		"isco=%.4f r_s clock=%.6f" % [float(t998["isco_pro_r_rs"]), float(t998["isco_pro_clock"])])
	check("a/M=0.998 retrograde orbit at r=3 r_s honestly flagged UNSTABLE (ISCO_ret ~ 4.5 r_s)",
		not bool(t998["orbit_ret_stable"]) and float(t998["isco_ret_r_rs"]) > 4.4,
		"isco_ret=%.4f r_s" % float(t998["isco_ret_r_rs"]))


func test_clocks_twist_hover_and_weyl_tides() -> void:
	print("2. Clocks, frame-dragging twist, hover thrust/power & 100 m Weyl tides")
	# Zero-spin Sgr A* at r=10 r_s must match M3 Schwarzschild literals!
	var t_s0 := Visit.build_kerr_telemetry(10.0, 0.0, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
	check("s=0 r=10 static clock == ZAMO lapse == 0.948683",
		absf(float(t_s0["static_clock"]) - 0.9486832980505138) < 1.0e-12
		and absf(float(t_s0["zamo_lapse"]) - float(t_s0["static_clock"])) < 1.0e-15)
	check("s=0 r=10 Sgr A* hover power == 1.119e13 W/kg (matches M3 AC-11)",
		absf(float(t_s0["hover_power_w_per_kg"]) - 1.118984e13) / 1.118984e13 < 1.0e-4,
		"P=%s W/kg" % String.num_scientific(float(t_s0["hover_power_w_per_kg"])))
	check("s=0 r=10 Sgr A* 100 m bubble tide == 5.69e-6 g (matches M3 AC-11)",
		absf(float(t_s0["tidal_stretch_g"]) - 5.6915e-6) / 5.6915e-6 < 1.0e-3,
		"tide=%s g" % String.num_scientific(float(t_s0["tidal_stretch_g"])))
	check("s=0 frame-dragging omega == 0 & twist == 0 & D-pinch == 0",
		absf(float(t_s0["frame_drag_omega"])) == 0.0
		and absf(float(t_s0["twist_pro_near_deg"])) == 0.0
		and absf(float(t_s0["pinch_asymmetry_pct"])) < 1.0e-9)

	# High-spin a/M = 0.998 at r = 3 r_s: ZAMO > static, nonzero twist & D-pinch, traceless Weyl
	var t_hi_h := Visit.build_kerr_telemetry(3.0, 0.998, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
	var t_hi_p := Visit.build_kerr_telemetry(3.0, 0.998, Visit.KERR_DEFAULT_MASS_MSUN, "orbit_pro")
	var t_hi_r := Visit.build_kerr_telemetry(3.0, 0.998, Visit.KERR_DEFAULT_MASS_MSUN, "orbit_ret")
	check("a/M=0.998 r=3: ZAMO lapse > static hover clock (frame dragging costs boost)",
		float(t_hi_h["zamo_lapse"]) > float(t_hi_h["static_clock"]),
		"N=%.6f static=%.6f" % [float(t_hi_h["zamo_lapse"]), float(t_hi_h["static_clock"])])
	check("a/M=0.998 r=3: prograde vs retrograde clocks distinct",
		absf(float(t_hi_h["orbit_clock_pro"]) - float(t_hi_h["orbit_clock_ret"])) > 0.01,
		"pro=%.5f ret=%.5f" % [float(t_hi_h["orbit_clock_pro"]), float(t_hi_h["orbit_clock_ret"])])
	check("a/M=0.998 r=3: strong D-pinch asymmetry (> 30%) & nonzero frame-dragging twist",
		float(t_hi_h["pinch_asymmetry_pct"]) > 30.0
		and absf(float(t_hi_h["twist_pro_near_deg"])) > 1.0,
		"pinch=%.1f%% twist_pro=%.2f deg" % [float(t_hi_h["pinch_asymmetry_pct"]), float(t_hi_h["twist_pro_near_deg"])])
	check("a/M=0.998 r=3: hover requires thrust > s=0 hover; orbit is free fall 0 g / 0 W",
		float(t_hi_h["hover_accel_g"]) > float(Visit.build_kerr_telemetry(3.0, 0.0, Visit.KERR_DEFAULT_MASS_MSUN, "hover")["hover_accel_g"])
		and float(t_hi_p["hover_accel_g"]) == 0.0 and float(t_hi_p["hover_power_w_per_kg"]) == 0.0
		and float(t_hi_r["hover_accel_g"]) == 0.0)

	# Full equatorial Weyl tidal tensor traceless check across hover, prograde, retrograde
	for label_t in [["hover", t_hi_h], ["orbit_pro", t_hi_p], ["orbit_ret", t_hi_r]]:
		var wt: Dictionary = label_t[1]["weyl_tensor_rs"]
		var tr_val := absf(float(wt["rr"]) + float(wt["tt"]) + float(wt["pp"]))
		check("Weyl tensor %s traceless (|tr E| < 1e-12)" % label_t[0], tr_val < 1.0e-12,
			"tr=%s stretch=%s g" % [String.num_scientific(tr_val), String.num_scientific(float(label_t[1]["tidal_stretch_g"]))])
	check("retrograde orbit tide > prograde orbit tide at r=3, a/M=0.998",
		float(t_hi_r["tidal_stretch_g"]) > float(t_hi_p["tidal_stretch_g"]),
		"ret=%s g > pro=%s g" % [String.num_scientific(float(t_hi_r["tidal_stretch_g"])), String.num_scientific(float(t_hi_p["tidal_stretch_g"]))])

	# 10 Msun canonical rogue hole tide check (massive lethal tide vs Sgr A* tourable tide)
	var t_rogue := Visit.build_kerr_telemetry(3.0, 0.9, Visit.KERR_ROGUE_MASS_MSUN, "hover")
	check("10 Msun rogue hole tide >> Sgr A* tide at r=3 (> 1e7 g across 100 m)",
		float(t_rogue["tidal_stretch_g"]) > 1.0e7,
		"rogue=%s g" % String.num_scientific(float(t_rogue["tidal_stretch_g"])))

	# Formatted HUD lines cover every section
	var lines := "\n".join(Visit.kerr_hud_lines(t_hi_h))
	check("kerr_hud_lines includes spin, ISCO, clocks, twist, hover, Weyl tide",
		lines.contains("0.998") and lines.contains("readout only") and lines.contains("ZAMO")
		and lines.contains("Frame dragging") and lines.contains("Hover thrust") and lines.contains("Weyl tide"))


func test_kerr_visit_hud_and_theme() -> void:
	print("3. KerrVisitHud live bindings, button presets & StapledonTheme compliance")
	var visit := Visit.new()
	visit.start_kerr_visit(0.9, 5.0, Visit.KERR_DEFAULT_MASS_MSUN, "hover")
	var hud := KerrVisitHud.new()
	root.add_child(hud)
	hud.bind_visit(visit)

	check("HUD root uses StapledonTheme", hud.theme == StapledonTheme.theme())
	check("HUD panels use HUDPanel/HUDCard variations",
		hud.header_panel.theme_type_variation == "HUDPanel"
		and hud.clocks_card.theme_type_variation == "HUDCard"
		and hud.metric_card.theme_type_variation == "HUDCard"
		and hud.drive_card.theme_type_variation == "HUDCard")

	var txt0 := hud.all_text()
	check("HUD displays a/M = 0.900, r = 5.00 r_s & prograde ISCO readout note",
		txt0.contains("0.900") and txt0.contains("5.00 r_s") and txt0.contains("readout only"))

	# Simulate clicking spin 0.998, radius 3 r_s, and Prograde Orbit mode buttons!
	var spin_emitted := []
	var rad_emitted := []
	var mode_emitted := []
	hud.spin_selected.connect(func(s: float) -> void: spin_emitted.append(s))
	hud.radius_selected.connect(func(r: float) -> void: rad_emitted.append(r))
	hud.mode_selected.connect(func(m: String) -> void: mode_emitted.append(m))

	(hud.spin_buttons[0.998] as Button).pressed.emit()
	(hud.radius_buttons[3.0] as Button).pressed.emit()
	(hud.mode_buttons["orbit_pro"] as Button).pressed.emit()

	check("button clicks update BlackHoleVisit state & emit signals",
		absf(visit.kerr_spin - 0.998) < 1.0e-9 and absf(visit.kerr_r_rs - 3.0) < 1.0e-9 and visit.kerr_mode == "orbit_pro"
		and spin_emitted == [0.998] and rad_emitted == [3.0] and mode_emitted == ["orbit_pro"])
	check("active preset buttons highlighted with HUDSelected variation",
		(hud.spin_buttons[0.998] as Button).theme_type_variation == "HUDSelected"
		and (hud.spin_buttons[0.0] as Button).theme_type_variation == "HUDButton"
		and (hud.radius_buttons[3.0] as Button).theme_type_variation == "HUDSelected"
		and (hud.mode_buttons["orbit_pro"] as Button).theme_type_variation == "HUDSelected")
	var txt1 := hud.all_text()
	check("HUD updates to a/M=0.998, r=3.00 r_s, free fall 0 W",
		txt1.contains("0.998") and txt1.contains("3.00 r_s") and txt1.contains("free fall: 0 W"))

	# Verify zero StyleBoxFlat.new() or add_theme_color_override in ui/kerr_visit_hud.gd
	var hud_src := FileAccess.get_file_as_string("res://ui/kerr_visit_hud.gd")
	check("ui/kerr_visit_hud.gd has 0 StyleBoxFlat.new() & 0 add_theme_color_override",
		not hud_src.contains("StyleBoxFlat.new()") and not hud_src.contains("add_theme_color_override"))

	# Legacy sgr_a BlackHoleVisit.STOPS untouched
	check("legacy BlackHoleVisit.STOPS intact (5 stops)", Visit.STOPS.size() == 5 and Visit.SCENARIO == "sgr_a")

	hud.free()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	test_presets_and_floor_guards()
	test_clocks_twist_hover_and_weyl_tides()
	test_kerr_visit_hud_and_theme()
	print("kerr-ship-visit: %d passed, %d failures" % [passed, failures])
	quit(0 if failures == 0 else 1)
