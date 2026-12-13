extends SceneTree
## Wave 10 Slice 3 (W10-2) + Wave 11 Slice 2 (W11-2):
##   - Real GPU `sky/kerr_sky.gdshader` spinning Kerr lensing via `KerrTableLoader`
##     (ZERO QuadMesh / KerrShadowQuad / star_cell artifacts, never co-visible with Earth)
##   - Live 3-Act `ErgosphereEscapeController` (4.0 ly Kerr Escape -> Relativistic Starbow
##     -> Neptune / Saturn / Jupiter / Mars Flybys -> Earth 50,000 km Orbit)
##   - Procedural Photometric Exoplanet Globes (~30 deg off Bridge bow) & Live TelescopeView
## Run: make kerr-exoplanet-arrival-test

const ObsPanel := preload("res://ui/observation_panel.gd")

var passes := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func _new_demo(opts := {}) -> Node:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	var o := {
		"stars": false,
		"background": false,
		"planet_textures": false,
		"planet_preload": false,
		"live_start": false,
		"sky_state": "rest",
		"sound": false,
		"settings_dir": "user://test_kerr_exoplanet_arrival",
	}
	o.merge(opts, true)
	DirAccess.make_dir_recursive_absolute("user://test_kerr_exoplanet_arrival")
	demo.setup_options = o
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)
	return demo


func _image_signature(img: Image) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var r_sum := 0.0
	var g_sum := 0.0
	var b_sum := 0.0
	var a_sum := 0.0
	var non_black := 0
	var count := 0
	var step_x := maxi(1, w / 32)
	var step_y := maxi(1, h / 16)
	for y in range(0, h, step_y):
		for x in range(0, w, step_x):
			var c := img.get_pixel(x, y)
			r_sum += c.r
			g_sum += c.g
			b_sum += c.b
			a_sum += c.a
			if c.r + c.g + c.b > 0.04:
				non_black += 1
			count += 1
	var inv := 1.0 / float(maxi(count, 1))
	return {
		"mean_r": r_sum * inv,
		"mean_g": g_sum * inv,
		"mean_b": b_sum * inv,
		"mean_a": a_sum * inv,
		"non_black": non_black,
		"count": count,
	}


func _images_differ(a: Image, b_img: Image) -> bool:
	var w := mini(a.get_width(), b_img.get_width())
	var h := mini(a.get_height(), b_img.get_height())
	var diff_acc := 0.0
	var count := 0
	for y in range(0, h, maxi(1, h / 16)):
		for x in range(0, w, maxi(1, w / 32)):
			var ca := a.get_pixel(x, y)
			var cb := b_img.get_pixel(x, y)
			diff_acc += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) + absf(ca.a - cb.a)
			count += 1
	return (diff_acc / float(maxi(count, 1))) > 0.04


func _synthetic_sky_pair() -> Array[Image]:
	var photo := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	photo.fill(Color(0.08, 0.10, 0.14, 1.0))
	for x in 64:
		photo.set_pixel(x, 16, Color(0.32, 0.30, 0.36, 1.0))
	var model := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	model.fill(Color(0.45, 0.0, 0.0, 1.0))
	return [photo, model]


func _run() -> void:
	await test_kerr_backdrop_gpu_shader_and_zero_quads()
	await test_ergosphere_escape_three_acts_and_skip()
	await test_w13_pipelined_interpolation_close_pass_and_pause_skip()
	await test_w14_waypoint_metrics_eta_and_refusal_guard()
	await test_exoplanet_regimes_and_textures()
	await test_non_sol_arrival_and_course_commit_lifecycle()
	await test_telescope_resolves_sol_planets_and_exoplanets()
	await test_w15_direct_body_click_and_closeup_inspector()
	await test_w16_closeup_plate_lifecycle()
	print("kerr-exoplanet-arrival: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_kerr_backdrop_gpu_shader_and_zero_quads() -> void:
	# 1. Source & scene-tree guard: ZERO QuadMesh / KerrShadowQuad / star_cell artifacts.
	var src := FileAccess.get_file_as_string("res://demos/arrival_kerr_backdrop.gd")
	check("ArrivalKerrBackdrop source contains ZERO QuadMesh / KerrShadowQuad / star_cell artifacts",
		not src.is_empty()
		and not src.contains("QuadMesh")
		and not src.contains("KerrShadowQuad")
		and not src.contains("star_cell"))

	var kerr_node := ArrivalKerrBackdrop.new()
	root.add_child(kerr_node)
	check("ArrivalKerrBackdrop spawns ZERO MeshInstance3D billboard children",
		kerr_node.find_children("*", "MeshInstance3D", true, false).is_empty())

	# 2. Exact Kerr physics from physics/kerr.gd (sunholo/relativity@0.14.1 mirror).
	var m := kerr_node.configure(10.0, 0.9, 18.0, "10 M_sun Kerr Ergosphere")
	var exact_pro := Kerr.boundary_angle(36.0, 0.9, PI)
	var exact_ret := Kerr.boundary_angle(36.0, 0.9, 0.0)
	check("ArrivalKerrBackdrop computes exact Kerr prograde/retrograde critical boundary (prograde < retrograde at s=0.9)",
		kerr_node.prograde_psi_rad < kerr_node.retrograde_psi_rad
		and absf(kerr_node.prograde_psi_rad - exact_pro) < 1.0e-12
		and absf(kerr_node.retrograde_psi_rad - exact_ret) < 1.0e-12
		and float(m["asymmetry_ratio"]) > 1.05)
	check("10 M_sun Kerr r_s matches Kerr.rs_metres (~29.53 km) and Bardeen critical curve is populated",
		absf(float(m["rs_km"]) - Kerr.rs_metres(10.0) / 1000.0) < 1.0e-9
		and float(m["rs_km"]) > 29.5 and float(m["rs_km"]) < 29.6
		and kerr_node.critical_curve.size() >= 64
		and is_finite(float(m["zamo_lapse"])) and float(m["zamo_lapse"]) > 0.9)

	var m0 := kerr_node.configure(10.0, 0.0, 18.0)
	check("Spin s=0 yields symmetric critical boundary (prograde == retrograde)",
		absf(float(m0["prograde_psi_rad"]) - float(m0["retrograde_psi_rad"])) < 1.0e-9)

	# 3. Real GPU kerr_sky.gdshader binding on InteriorSky with calibrated panorama + clean restore!
	var pair := _synthetic_sky_pair()
	var test_sky := InteriorSky.new()
	root.add_child(test_sky)
	test_sky.setup({"position_m": [8.0, 4.8, 83.7], "forward": [1.0, 0.0, 0.0], "up": [0.0, 0.0, 1.0]}, 78.0, Vector2i(320, 180), {
		"stars": false,
		"background": true,
		"photo": pair[0],
		"model": pair[1],
		"planet_textures": false,
		"planet_preload": false,
	})
	check("Test InteriorSky attaches synthetic panorama on SkyBackground.SHADER",
		test_sky.has_background
		and test_sky.background.material.shader == SkyBackground.SHADER
		and test_sky.starfield.visible
		and test_sky.system_view.visible)

	kerr_node.attach_sky(test_sky)
	kerr_node.configure(10.0, 0.9, 5.0, "10 M_sun Kerr Ergosphere")
	kerr_node.set_v_zamo(PackedFloat64Array([0.18, 0.0, 0.0]))
	kerr_node.set_active(true)
	var mat: ShaderMaterial = test_sky.background.material
	check("Activating ArrivalKerrBackdrop swaps sky.background.material to res://sky/kerr_sky.gdshader via KerrTableLoader",
		kerr_node.is_active()
		and kerr_node.is_shader_swapped()
		and mat.shader != null
		and mat.shader.resource_path == "res://sky/kerr_sky.gdshader"
		and bool(mat.get_shader_parameter("kerr_on"))
		and absf(float(mat.get_shader_parameter("kerr_spin")) - 0.9) < 1.0e-6
		and mat.get_shader_parameter("kerr_boundary_tex") != null
		and mat.get_shader_parameter("kerr_lens_tex") != null
		and int(kerr_node.current_table.get("n_chi", 0)) == ArrivalKerrBackdrop.KERR_TABLE_N_CHI
		and int(kerr_node.current_table.get("n_cols", 0)) == ArrivalKerrBackdrop.KERR_TABLE_N_COLS)
	check("Kerr sky preserves calibrated Milky Way panorama & photometric uniforms",
		bool(mat.get_shader_parameter("use_panorama"))
		and bool(mat.get_shader_parameter("starfield_on"))
		and mat.get_shader_parameter("photo") != null
		and mat.get_shader_parameter("model") != null
		and mat.get_shader_parameter("bb_lut") != null)
	check("Active spinning Kerr sky hides starfield (K1.5) and hides system_view (Earth never co-visible with BH)",
		not test_sky.starfield.visible and not test_sky.system_view.visible)

	# Guard survives InteriorSky.finish_exposure_frame().
	test_sky.finish_exposure_frame(0.016)
	kerr_node.apply_sky_guards()
	check("system_view and starfield stay hidden after exposure frame while Kerr sky is active",
		not test_sky.starfield.visible and not test_sky.system_view.visible)

	# 3b. Continuous 60-FPS smooth Kerr shadow boundary scaling across non-rung intermediate radii!
	check("ArrivalKerrBackdrop has 8 escape table rungs [2.45..120] and HANDOFF_R_RS == 180",
		ArrivalKerrBackdrop.ESCAPE_TABLE_RUNGS.size() == 8
		and is_equal_approx(float(ArrivalKerrBackdrop.ESCAPE_TABLE_RUNGS[0]), 2.45)
		and is_equal_approx(float(ArrivalKerrBackdrop.ESCAPE_TABLE_RUNGS[7]), 120.0)
		and is_equal_approx(ArrivalKerrBackdrop.HANDOFF_R_RS, 180.0))
	var test_radii := [2.6, 3.5, 5.2, 8.0, 16.0, 35.0, 80.0, 150.0]
	var prev_pro := 10.0
	var prev_ret := 10.0
	var prev_tex_pro := 10.0
	var prev_tex_ret := 10.0
	var mono_ok := true
	var tex_exact_ok := true
	var finite_ok := true
	for r_val: float in test_radii:
		kerr_node.set_escape_state(r_val, PackedFloat64Array([0.12, 0.0, 0.45]), true)
		var u_ex := 2.0 * r_val
		var ex_pro := Kerr.boundary_angle(u_ex, 0.9, PI)
		var ex_ret := Kerr.boundary_angle(u_ex, 0.9, 0.0)
		if not (is_finite(kerr_node.prograde_psi_rad) and is_finite(kerr_node.retrograde_psi_rad)):
			finite_ok = false
		if not (kerr_node.prograde_psi_rad < prev_pro and kerr_node.retrograde_psi_rad < prev_ret):
			mono_ok = false
		if absf(float(kerr_node.current_uniforms.get("kerr_u", 0.0)) - u_ex) > 1.0e-9:
			tex_exact_ok = false
		var live_img: Image = kerr_node._live_boundary_img
		var live_tex: ImageTexture = kerr_node._live_boundary_tex
		if live_img == null or live_tex == null or mat.get_shader_parameter("kerr_boundary_tex") != live_tex:
			tex_exact_ok = false
		else:
			var n_chi := live_img.get_width()
			var px_ret := live_img.get_pixel(0, 0)
			var px_pro := live_img.get_pixel(n_chi / 2, 0)
			var t_ret := px_ret.r + px_ret.g
			var t_pro := px_pro.r + px_pro.g
			if not (is_finite(t_ret) and is_finite(t_pro) and is_finite(px_ret.b) and is_finite(px_ret.a)):
				finite_ok = false
			if not (t_pro < prev_tex_pro and t_ret < prev_tex_ret):
				mono_ok = false
			if absf(t_pro - ex_pro) > 1.0e-6 or absf(t_ret - ex_ret) > 1.0e-6:
				tex_exact_ok = false
			prev_tex_pro = t_pro
			prev_tex_ret = t_ret
		var mf := Kerr.metric_frame(u_ex, 0.9)
		if absf(float(kerr_node.current_uniforms.get("kerr_lapse", 0.0)) - float(mf["lapse"])) > 1.0e-9:
			tex_exact_ok = false
		prev_pro = kerr_node.prograde_psi_rad
		prev_ret = kerr_node.retrograde_psi_rad
	check("Continuous boundary_tex & prograde/retrograde psi_b shrink strictly monotonically across non-rung radii with zero NaNs",
		mono_ok and tex_exact_ok and finite_ok)

	# Auto-handoff when r_rs > 180.0 restores SkyBackground.SHADER, starfield & system_view!
	kerr_node.set_escape_state(165.0, PackedFloat64Array([0.70, 0.0, 0.25]), true)
	check("At r_rs = 165.0 (< 180 handoff) Kerr sky remains active and continuously shrinking",
		kerr_node.is_active() and kerr_node.is_shader_swapped() and kerr_node.prograde_psi_rad < prev_pro)
	kerr_node.set_escape_state(185.0, PackedFloat64Array([0.78, 0.0, 0.22]), true)
	check("Climbing past r_rs > 180 auto-deactivates Kerr sky and restores SkyBackground.SHADER + starfield + system_view",
		not kerr_node.is_active()
		and not kerr_node.is_shader_swapped()
		and mat.shader == SkyBackground.SHADER
		and test_sky.starfield.visible
		and test_sky.system_view.visible)

	# Smooth recede/dismiss animation.
	kerr_node.configure(10.0, 0.9, 18.0)
	kerr_node.set_active(true)
	check("set_active(true) re-activates Kerr sky cleanly", kerr_node.is_active() and kerr_node.visible and mat.shader.resource_path == "res://sky/kerr_sky.gdshader")
	kerr_node.dismiss_receding(1.0)
	check("dismiss_receding marks active=false and begins smooth recession", not kerr_node.is_active() and kerr_node.receding and kerr_node.visible)
	kerr_node.advance(0.5)
	check("Halfway through recession opacity drops and r_rs grows smoothly", kerr_node.opacity < 0.8 and kerr_node.opacity > 0.1 and kerr_node.r_rs > 25.0)
	kerr_node.advance(0.6)
	check("After full recession Kerr backdrop restores SkyBackground.SHADER cleanly",
		not kerr_node.receding and not kerr_node.visible and kerr_node.opacity <= 0.002 and mat.shader == SkyBackground.SHADER and test_sky.system_view.visible)

	kerr_node.queue_free()
	test_sky.queue_free()
	await process_frame


func test_ergosphere_escape_three_acts_and_skip() -> void:
	# 1. Plain CLI/smoke launch and Direct bridge launch keep Kerr OFF and no escape controller.
	var smoke_demo: Node = await _new_demo({"from_menu": false, "live_start": true})
	check("Plain CLI/smoke launch at Earth keeps ArrivalKerrBackdrop inactive and escape_controller null",
		smoke_demo.arrival_kerr_backdrop != null
		and not smoke_demo.arrival_kerr_backdrop.is_active()
		and not smoke_demo.arrival_kerr_backdrop.visible
		and smoke_demo.escape_controller == null
		and smoke_demo.sky.system_view.visible)
	smoke_demo.queue_free()
	await process_frame

	var disabled_demo: Node = await _new_demo({"from_menu": true, "prologue": false})
	check("from_menu with prologue=false keeps ArrivalKerrBackdrop off",
		disabled_demo.arrival_kerr_backdrop != null
		and not disabled_demo.arrival_kerr_backdrop.is_active()
		and disabled_demo.escape_controller == null)
	disabled_demo.queue_free()
	await process_frame

	var direct_demo: Node = await _new_demo({"from_menu": true, "live_start": true, "opening_mode": "direct"})
	check("Opening: Direct bridge readiness launches Earth orbit with ArrivalKerrBackdrop off",
		direct_demo.arrival_kerr_backdrop != null
		and not direct_demo.arrival_kerr_backdrop.is_active()
		and direct_demo.escape_controller == null)
	direct_demo.queue_free()
	await process_frame

	# 2. Prologue launch starts ErgosphereEscapeController in Act I-A (kerr_orbit), NEVER showing Earth beside BH.
	var esc_demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var esc: ErgosphereEscapeController = esc_demo.escape_controller
	check("prologue=true launches ErgosphereEscapeController active in kerr_orbit (Orbit 1/3) with Kerr sky ON & system_view hidden",
		esc != null and esc.is_active() and not esc.is_complete()
		and esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_ORBIT
		and esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_ESCAPE
		and esc.current_orbit_number() == 1
		and esc.total_orbits() == 3
		and esc.has_custom_attitude()
		and esc_demo.arrival_kerr_backdrop.is_active()
		and is_equal_approx(esc_demo.arrival_kerr_backdrop.mass_msun, 10.0)
		and is_equal_approx(esc_demo.arrival_kerr_backdrop.spin, 0.9)
		and not esc_demo.sky.system_view.visible
		and not esc_demo.sky.starfield.visible
		and not esc_demo.where_text().contains("Near Earth")
		and esc.status_line().contains("Orbit 1/3")
		and esc.where_text().contains("Kerr Prograde Orbit 1/3"))

	# First 5 steps advance exact 5 sim ticks (preserving 1x/4x fast-pace ratio) while ship lingers at 4.0 ly!
	var tick_before: int = int(esc_demo.journey_sim.world.get("tick", 0))
	var r_start: float = esc.current_r_rs
	var hole_dir_0: Vector3 = esc.current_hole_dir_world()
	var basis_0: PackedFloat64Array = esc.current_attitude_basis()
	var sol_hd: Dictionary = esc_demo.journey_sim.world.get("ship", {}).get("heading", {})
	var sol_fwd := Vector3(float(sol_hd.get("x", 0.0)), float(sol_hd.get("y", -0.6)), float(sol_hd.get("z", -0.8))).normalized()
	for _i in 5:
		esc_demo.journey_tick()
	var tick_after_5: int = int(esc_demo.journey_sim.world.get("tick", 0))
	var beta_orbit_5: float = float(esc_demo.journey_sim.world.get("ship", {}).get("beta", 1.0))
	check("Act I kerr_orbit first 5 steps advance exact 5 sim ticks (%d) with sim beta < 1e-4 (%.8f)" % [tick_after_5 - tick_before, beta_orbit_5],
		tick_after_5 - tick_before == 5 and beta_orbit_5 < 1.0e-4)

	# Run through all 3 sweeping prograde orbits (90 s) into automatic slingshot!
	var seen_orbits := {1: true}
	var min_hole_dot := 1.0
	var min_fwd_dot := 1.0
	var min_v_phi := 1.0
	var max_v_phi := 0.0
	var max_angle_in_orbit := 0.0
	var min_r_in_orbit := r_start
	for _i in 125:
		if esc.escape_phase != ErgosphereEscapeController.PHASE_KERR_ORBIT:
			break
		esc.step(0.75)
		esc_demo._apply_journey_world()
		if esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_ORBIT:
			seen_orbits[esc.current_orbit_number()] = true
			max_angle_in_orbit = maxf(max_angle_in_orbit, esc.orbit_angle_rad)
			min_r_in_orbit = minf(min_r_in_orbit, esc.current_r_rs)
			var vp := float(esc.current_v_zamo_vec[2])
			min_v_phi = minf(min_v_phi, vp)
			max_v_phi = maxf(max_v_phi, vp)
			min_hole_dot = minf(min_hole_dot, hole_dir_0.dot(esc.current_hole_dir_world()))
			var b_now := esc.current_attitude_basis()
			var fwd_dot := basis_0[6] * b_now[6] + basis_0[7] * b_now[7] + basis_0[8] * b_now[8]
			min_fwd_dot = minf(min_fwd_dot, fwd_dot)
	check("kerr_orbit sweeps 3 full prograde orbits (orbits=%s, angle=%.2f rad, r=%.2f->%.2f r_s, v_phi=%.2f..%.2fc) rotating attitude & hole_dir" % [str(seen_orbits.keys()), max_angle_in_orbit, r_start, min_r_in_orbit, min_v_phi, max_v_phi],
		seen_orbits.has(1) and seen_orbits.has(2) and seen_orbits.has(3)
		and max_angle_in_orbit >= 2.5 * TAU
		and min_r_in_orbit < 2.6
		and min_v_phi > 0.34 and max_v_phi > 0.44
		and min_hole_dot < -0.5
		and min_fwd_dot < -0.9
		and esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_SLINGSHOT
		and esc.status_line().contains("Slingshot")
		and esc.where_text().contains("ACCELERATING TO SOL"))

	# Step through the 30 s periapsis slingshot burn into Act II (relativistic_return)!
	var last_slingshot_basis := esc.current_attitude_basis()
	var max_v_mag_slingshot := 0.0
	var max_r_slingshot := 0.0
	for _i in 65:
		if esc.escape_phase != ErgosphereEscapeController.PHASE_KERR_SLINGSHOT:
			break
		esc.step(0.5)
		esc_demo._apply_journey_world()
		var vv := esc.current_v_zamo_vec
		max_v_mag_slingshot = maxf(max_v_mag_slingshot, sqrt(vv[0] * vv[0] + vv[1] * vv[1] + vv[2] * vv[2]))
		if esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_SLINGSHOT:
			last_slingshot_basis = esc.current_attitude_basis()
			max_r_slingshot = maxf(max_r_slingshot, esc.current_r_rs)
	var exit_basis := esc.current_attitude_basis()
	var exit_fwd := Vector3(exit_basis[6], exit_basis[7], exit_basis[8]).normalized()
	var sol_align_dot := exit_fwd.dot(sol_fwd)
	var handoff_gamma := float(esc_demo.journey_sim.world.get("ship", {}).get("gamma", 1.0))
	check("kerr_slingshot aligns cleanly onto Sol (dot=%.6f > 0.999), climbs past 180 r_s (max_r=%.1f, max_v=%.2fc < 0.90), reaches gamma=%.1f > 50, and hands off to relativistic_return" % [sol_align_dot, max_r_slingshot, max_v_mag_slingshot, handoff_gamma],
		esc.escape_phase == ErgosphereEscapeController.PHASE_RELATIVISTIC_RETURN
		and sol_align_dot > 0.999
		and last_slingshot_basis.size() == 9
		and max_r_slingshot > 140.0
		and esc.current_r_rs > 180.0
		and max_v_mag_slingshot > 0.55 and max_v_mag_slingshot < 0.90
		and handoff_gamma > 50.0
		and not esc.has_custom_attitude()
		and not esc_demo.arrival_kerr_backdrop.is_active()
		and esc_demo.sky.starfield.visible
		and esc_demo.sky.system_view.visible)

	# Advance Act II -> Act III (supports BOTH Wave-12 1-leg non-stop Saturn flyby and legacy 5-leg itinerary)!
	var completed_sig := [false]
	esc.escape_completed.connect(func() -> void: completed_sig[0] = true)
	if esc.is_single_leg_flyby():
		check("Single-leg skip_next_leg advances Act II relativistic_return -> Act III non-stop Saturn flyby (in_flight=true, dwell=0)",
			esc.skip_next_leg()
			and esc.escape_phase == ErgosphereEscapeController.PHASE_SOLAR_FLYBY
			and esc.in_flight
			and esc.dwell_left <= 0.0
			and esc.current_leg_id() == "saturn"
			and esc.status_line().contains("Saturn Ring Flyby (Non-Stop)"))
		check("Single-leg Grand Tour skip_next_leg steps Saturn -> Jupiter -> Mars -> Earth cleanly",
			esc.skip_next_leg() and esc.current_leg_id() == "jupiter"
			and esc.skip_next_leg() and esc.current_leg_id() == "mars"
			and esc.skip_next_leg()
			and esc.is_complete()
			and esc.escape_phase == ErgosphereEscapeController.PHASE_COMPLETE
			and completed_sig[0]
			and esc.visited_legs.has("saturn")
			and esc.visited_legs.has("jupiter")
			and esc.visited_legs.has("mars")
			and esc.visited_legs.has("earth")
			and not esc_demo.arrival_kerr_backdrop.is_active()
			and esc_demo.sky.system_view.visible)
	else:
		check("skip_next_leg advances Act II relativistic_return -> Act III Neptune flyby",
			esc.skip_next_leg()
			and esc.escape_phase == ErgosphereEscapeController.PHASE_SOLAR_FLYBY
			and esc.current_leg_id() == "neptune")
		var expected_flybys := ["saturn", "jupiter", "mars"]
		var flyby_ok := true
		for planet_id: String in expected_flybys:
			if not esc.skip_next_leg() or esc.escape_phase != ErgosphereEscapeController.PHASE_SOLAR_FLYBY or esc.current_leg_id() != planet_id:
				flyby_ok = false
				break
		check("Act III sequences cleanly across Saturn -> Jupiter -> Mars flybys",
			flyby_ok and esc.visited_legs.has("neptune") and esc.visited_legs.has("saturn") and esc.visited_legs.has("jupiter") and esc.visited_legs.has("mars"))
		check("Final Act III leg completes Earth 50,000 km arrival cleanly",
			esc.skip_next_leg()
			and esc.is_complete()
			and esc.escape_phase == ErgosphereEscapeController.PHASE_COMPLETE
			and completed_sig[0]
			and not esc_demo.arrival_kerr_backdrop.is_active()
			and esc_demo.sky.system_view.visible)

	# Dormant Gaia BH visual helper (both scalar and Dictionary overload).
	check("show_dormant_black_hole activates Gaia BH1 Kerr backdrop",
		esc_demo.show_dormant_black_hole(9.62, 0.72, "Gaia BH1")
		and esc_demo.arrival_kerr_backdrop.is_active()
		and is_equal_approx(esc_demo.arrival_kerr_backdrop.mass_msun, 9.62)
		and esc_demo.arrival_kerr_backdrop.label == "Gaia BH1"
		and not esc_demo.sky.system_view.visible)
	check("show_dormant_black_hole accepts Dictionary spec from ShipConsoles",
		esc_demo.show_dormant_black_hole({"name": "Gaia BH3", "mass_msun": 32.7, "spin": 0.65})
		and esc_demo.arrival_kerr_backdrop.is_active()
		and esc_demo.arrival_kerr_backdrop.label == "Gaia BH3")
	check("set_emergence_kerr_active(false) disables Kerr backdrop and restores system_view",
		not esc_demo.set_emergence_kerr_active(false)
		and not esc_demo.arrival_kerr_backdrop.is_active()
		and not esc_demo.arrival_kerr_backdrop.visible
		and esc_demo.sky.system_view.visible)

	# Bonus 3D host-star lighting check: show_arrival_exoplanet picks NEAREST star, never index 0 ("sun")!
	var dual_star_world := {
		"ship": {"pos": {"x": 39.5, "y": 0.0, "z": 0.0}},
		"system": {
			"bodies": [
				{"id": "sun", "kind": "star", "teff_k": 5778.0, "name": "Sun", "rel_km": {"x": -3.7e14, "y": 0.0, "z": 0.0}},
				{"id": "trappist-1", "kind": "star", "teff_k": 2566.0, "name": "TRAPPIST-1", "rel_km": {"x": 0.0, "y": 4.0e6, "z": 0.0}},
			]
		},
		"worlds": {"system": [{"id": "trappist-1e", "name": "TRAPPIST-1 e", "hab": "habitable", "radius_earth": 0.92}]},
	}
	var exo_lit_ok: bool = esc_demo.show_arrival_exoplanet(dual_star_world, "trappist-1", "TRAPPIST-1")
	var expected_local_star := SkyFrame.to_world(Vector3(0.0, 1.0, 0.0)).normalized()
	check("show_arrival_exoplanet illuminates from nearest local host star instead of index-0 Sun",
		exo_lit_ok
		and esc_demo.exoplanet_arrival_view != null
		and esc_demo.exoplanet_arrival_view.sun_dir_world.dot(expected_local_star) > 0.999)
	esc_demo.exoplanet_arrival_view.clear()

	esc_demo.queue_free()
	await process_frame

	# 2b. Hold Orbit lingering (> 30 s indefinitely) + manual trigger_slingshot() & skip_next_leg() choreography!
	var hold_demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var hold_esc: ErgosphereEscapeController = hold_demo.escape_controller
	hold_esc.set_hold_orbit(true)
	check("set_hold_orbit(true) sets hold_orbit and updates status_line/where_text",
		hold_esc.hold_orbit
		and hold_esc.status_line().contains("Holding Orbit")
		and hold_esc.where_text().contains("Holding Orbit"))
	for _i in 64: # 96.0 seconds (> ORBIT_DURATION_S = 90 s and > 3 hold orbits at 28 s/orbit!)
		hold_esc.step(1.5)
	var hold_beta := float(hold_demo.journey_sim.world.get("ship", {}).get("beta", 1.0))
	check("Hold Orbit lingers past 90 s in kerr_orbit (orbit=%d, angle=%.1f rad, r=%.2f r_s, beta=%.8f)" % [hold_esc.current_orbit_number(), hold_esc.orbit_angle_rad, hold_esc.current_r_rs, hold_beta],
		hold_esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_ORBIT
		and hold_esc.orbit_angle_rad > 3.0 * TAU
		and hold_esc.current_orbit_number() >= 4
		and absf(hold_esc.current_r_rs - ErgosphereEscapeController.KERR_HOLD_R_RS) < 0.25
		and hold_beta < 1.0e-4
		and hold_demo.arrival_kerr_backdrop.is_active())
	check("skip_next_leg() in kerr_orbit fires trigger_slingshot() into kerr_slingshot instead of skipping past it",
		hold_esc.skip_next_leg()
		and hold_esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_SLINGSHOT
		and not hold_esc.hold_orbit
		and hold_demo.arrival_kerr_backdrop.is_active())
	check("Second skip_next_leg() in kerr_slingshot advances straight to relativistic_return",
		hold_esc.skip_next_leg()
		and hold_esc.escape_phase == ErgosphereEscapeController.PHASE_RELATIVISTIC_RETURN
		and not hold_demo.arrival_kerr_backdrop.is_active())
	hold_demo.queue_free()
	await process_frame

	# 2c. Standalone single-leg continuous non-stop Grand Tour (Saturn -> quiet -> Jupiter -> quiet -> Mars -> Earth)!
	var solo_esc := ErgosphereEscapeController.new()
	solo_esc.attach(null, null, null)
	check("DEFAULT_ITINERARY is single continuous Earth leg with Grand Tour non-stop flyby timing",
		solo_esc.is_single_leg_flyby()
		and solo_esc.itinerary.size() == 1
		and str(solo_esc.itinerary[0].get("id", "")) == "earth"
		and solo_esc.flyby_bodies == ["saturn", "jupiter", "mars", "earth"])
	solo_esc.skip_next_leg() # kerr_orbit -> kerr_slingshot
	solo_esc.skip_next_leg() # kerr_slingshot -> relativistic_return
	solo_esc.skip_next_leg() # relativistic_return -> solar_flyby (Saturn Ring Flyby Non-Stop!)
	check("Single-leg standalone enters solar_flyby in_flight=true with Saturn Ring Flyby copy and zero dwell",
		solo_esc.escape_phase == ErgosphereEscapeController.PHASE_SOLAR_FLYBY
		and solo_esc.in_flight
		and solo_esc.dwell_left <= 0.0
		and solo_esc.current_leg_id() == "saturn"
		and solo_esc.status_line().contains("Saturn Ring Flyby (Non-Stop)"))
	var seen_focus: Dictionary = {"saturn": true}
	var saw_spectacle := false
	var saw_quiet := false
	for _i in 80:
		if solo_esc.is_complete():
			break
		solo_esc.step(5.0)
		if solo_esc.escape_phase == ErgosphereEscapeController.PHASE_SOLAR_FLYBY:
			seen_focus[solo_esc.current_leg_id()] = true
			if solo_esc.is_close_flyby_spectacle():
				saw_spectacle = true
			elif solo_esc.current_leg_id() in ["quiet_outer", "quiet_inner"]:
				saw_quiet = true
	check("Single-leg Grand Tour glides non-stop across Saturn -> quiet_outer -> Jupiter -> quiet_inner -> Mars -> Earth",
		seen_focus.has("saturn") and seen_focus.has("quiet_outer") and seen_focus.has("jupiter")
		and seen_focus.has("quiet_inner") and seen_focus.has("mars") and seen_focus.has("earth")
		and saw_spectacle and saw_quiet
		and solo_esc.is_complete()
		and solo_esc.visited_legs.has("saturn") and solo_esc.visited_legs.has("jupiter")
		and solo_esc.visited_legs.has("mars") and solo_esc.visited_legs.has("earth"))

	# Verify step-by-step skip_next_leg() across Grand Tour stops: Saturn -> Jupiter -> Mars -> Earth!
	var skip_tour := ErgosphereEscapeController.new()
	skip_tour.attach(null, null, null)
	skip_tour.skip_next_leg() # -> kerr_slingshot
	skip_tour.skip_next_leg() # -> relativistic_return
	skip_tour.skip_next_leg() # -> solar_flyby (saturn)
	var s1 := skip_tour.current_leg_id()
	skip_tour.skip_next_leg() # -> jupiter
	var s2 := skip_tour.current_leg_id()
	skip_tour.skip_next_leg() # -> mars
	var s3 := skip_tour.current_leg_id()
	skip_tour.skip_next_leg() # -> complete (earth)
	check("Single-leg skip_next_leg steps one planet at a time (saturn -> jupiter -> mars -> earth complete)",
		s1 == "saturn" and s2 == "jupiter" and s3 == "mars"
		and skip_tour.is_complete()
		and skip_tour.visited_legs.has("saturn") and skip_tour.visited_legs.has("jupiter")
		and skip_tour.visited_legs.has("mars") and skip_tour.visited_legs.has("earth"))

	# 3. Skip intro (skip_to_earth_orbit) jumps cleanly from Act I straight to Earth orbit!
	var skip_demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var skip_esc: ErgosphereEscapeController = skip_demo.escape_controller
	check("Fresh prologue starts in Act I before Skip intro",
		skip_esc != null and skip_esc.is_active() and skip_demo.arrival_kerr_backdrop.is_active())
	check("skip_to_earth_orbit jumps cleanly to Earth orbit with ArrivalKerrBackdrop OFF & system_view ON",
		skip_esc.skip_to_earth_orbit()
		and skip_esc.is_complete()
		and skip_esc.escape_phase == ErgosphereEscapeController.PHASE_COMPLETE
		and not skip_demo.arrival_kerr_backdrop.is_active()
		and not skip_demo.arrival_kerr_backdrop.visible
		and skip_demo.sky.system_view.visible
		and skip_demo.sky.starfield.visible)
	skip_demo.queue_free()
	await process_frame


static func _body_rel_vec64(world: Dictionary, body_id: String) -> PackedFloat64Array:
	var bodies_v: Variant = world.get("system", {}).get("bodies", [])
	if bodies_v is Array:
		for row_v: Variant in (bodies_v as Array):
			if row_v is Dictionary and str((row_v as Dictionary).get("id", "")) == body_id:
				var rk_v: Variant = (row_v as Dictionary).get("rel_km", {})
				if rk_v is Dictionary:
					var rk: Dictionary = rk_v as Dictionary
					return PackedFloat64Array([float(rk.get("x", 0.0)), float(rk.get("y", 0.0)), float(rk.get("z", 0.0))])
	return PackedFloat64Array()


func test_w13_pipelined_interpolation_close_pass_and_pause_skip() -> void:
	# 1. Verify ~5-minute (300 s) smooth intro pacing constants (W14 update).
	var total_intro_s := ErgosphereEscapeController.ORBIT_DURATION_S \
		+ ErgosphereEscapeController.SLINGSHOT_DURATION_S \
		+ ErgosphereEscapeController.ACT2_SINGLE_LEG_DURATION_S \
		+ ErgosphereEscapeController.FLYBY_GRAND_TOUR_DURATION_S
	check("W14 smooth intro durations total 300 s (45 + 15 + 60 + 180) with EARTH_BRAKE_MIN_TICKS=120",
		is_equal_approx(ErgosphereEscapeController.ORBIT_DURATION_S, 45.0)
		and is_equal_approx(ErgosphereEscapeController.SLINGSHOT_DURATION_S, 15.0)
		and is_equal_approx(ErgosphereEscapeController.ACT2_SINGLE_LEG_DURATION_S, 60.0)
		and is_equal_approx(ErgosphereEscapeController.FLYBY_GRAND_TOUR_DURATION_S, 180.0)
		and is_equal_approx(total_intro_s, 300.0)
		and ErgosphereEscapeController.EARTH_BRAKE_MIN_TICKS == 120)

	# 2. Async pipelined 60/120-FPS interpolation in solar_flyby (Saturn).
	var demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var esc: ErgosphereEscapeController = demo.escape_controller
	demo.journey_sim.pipelined = true
	check("skip_next_leg advances cleanly into solar_flyby even with sim.pipelined=true",
		esc.skip_next_leg() and esc.escape_phase == ErgosphereEscapeController.PHASE_KERR_SLINGSHOT
		and esc.skip_next_leg() and esc.escape_phase == ErgosphereEscapeController.PHASE_RELATIVISTIC_RETURN
		and esc.skip_next_leg() and esc.escape_phase == ErgosphereEscapeController.PHASE_SOLAR_FLYBY)

	# Step 3 pipelined 20 Hz ticks so _prev_interp_state and _curr_interp_state hold consecutive ticks
	# and a live heartbeat tick stays in flight asynchronously off the render thread.
	for _i in 3:
		esc.step(0.05)
		demo._apply_journey_world()
	check("Zero-stall async pipelining leaves heartbeat tick in flight when sim.pipelined=true",
		demo.journey_sim.in_flight() and esc.can_interpolate_flight())

	var p_sat: PackedFloat64Array = esc._prev_interp_state["bodies"]["saturn"]["rel_km"]
	var c_sat: PackedFloat64Array = esc._curr_interp_state["bodies"]["saturn"]["rel_km"]
	var step_dist_km := sqrt(pow(c_sat[0] - p_sat[0], 2.0) + pow(c_sat[1] - p_sat[1], 2.0) + pow(c_sat[2] - p_sat[2], 2.0))
	var p_tau := float(esc._prev_interp_state["tau"])
	var c_tau := float(esc._curr_interp_state["tau"])

	var prep_before_substep: int = int(demo.sky.system_view.preparation_count)
	esc.apply_visual_substep(0.025) # alpha = 0.5
	var prep_after_substep: int = int(demo.sky.system_view.preparation_count)
	var mid_sat := _body_rel_vec64(demo.sky_world, "saturn")
	var sim_sat := _body_rel_vec64(demo.journey_sim.world, "saturn")
	var expect_x := (p_sat[0] + c_sat[0]) * 0.5
	var expect_y := (p_sat[1] + c_sat[1]) * 0.5
	var expect_z := (p_sat[2] + c_sat[2]) * 0.5
	var err_km := sqrt(pow(mid_sat[0] - expect_x, 2.0) + pow(mid_sat[1] - expect_y, 2.0) + pow(mid_sat[2] - expect_z, 2.0))
	var sim_err_km := sqrt(pow(sim_sat[0] - c_sat[0], 2.0) + pow(sim_sat[1] - c_sat[1], 2.0) + pow(sim_sat[2] - c_sat[2], 2.0))
	var mid_tau := float(demo.sky_world.get("clock", {}).get("tau", 0.0))
	var expect_tau := (p_tau + c_tau) * 0.5
	check("apply_visual_substep(0.025) interpolates sky_world Saturn rel_km & clock.tau halfway (step=%.0f km, err=%.4f km) with ZERO sky.apply() / preparation_count churn" % [step_dist_km, err_km],
		step_dist_km > 1.0
		and mid_sat.size() == 3
		and err_km < 1.0e-2
		and sim_err_km < 1.0e-2
		and prep_after_substep == prep_before_substep
		and absf(mid_tau - expect_tau) <= maxf(absf(c_tau - p_tau) * 1.0e-6, 1.0e-15))

	# 3. toggle_pause() holds flight, phase_focus_elapsed_s(), and visual substep cleanly.
	var focus_before_pause := esc.phase_focus_elapsed_s()
	var tau_before_pause := float(demo.journey_sim.world.get("clock", {}).get("tau", 0.0))
	check("toggle_pause() pauses cleanly and snaps sky_world to _curr_interp_state",
		esc.toggle_pause() and esc.paused and focus_before_pause > 0.0)
	var sat_when_paused := _body_rel_vec64(demo.sky_world, "saturn")
	esc.step(0.05)
	esc.apply_visual_substep(0.025)
	var sat_after_paused_substep := _body_rel_vec64(demo.sky_world, "saturn")
	var paused_move_km := sqrt(pow(sat_after_paused_substep[0] - sat_when_paused[0], 2.0) + pow(sat_after_paused_substep[1] - sat_when_paused[1], 2.0) + pow(sat_after_paused_substep[2] - sat_when_paused[2], 2.0))
	check("While paused, step() & apply_visual_substep() hold flight, phase_focus_elapsed_s(), and sky_world still",
		is_equal_approx(esc.phase_focus_elapsed_s(), focus_before_pause)
		and is_equal_approx(float(demo.journey_sim.world.get("clock", {}).get("tau", 0.0)), tau_before_pause)
		and paused_move_km < 1.0e-6)
	check("Second toggle_pause() resumes cleanly", not esc.toggle_pause() and not esc.paused)

	# 4. Constant-flow smooth Saturn pass (no stall/brake-slam) + sunlit post-pass planet focus tracking!
	demo.journey_sim.pipelined = false
	demo.journey_sim.drain()
	var rem_yr := float(demo.journey_sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
	if esc._flyby_approach_total_yr <= 0.0 and rem_yr > 0.0:
		esc._flyby_approach_total_yr = rem_yr
	var u_now := esc._grand_tour_u()
	var jump_u := maxf(0.178 - u_now, 0.0)
	if jump_u > 0.0 and esc._flyby_approach_total_yr > 0.0:
		var total_jump_yr := jump_u * esc._flyby_approach_total_yr
		for _j in 4:
			esc._send([], total_jump_yr * 0.25, false)
	esc._reset_interp_snapshots(true)
	var u_before_pass := esc._grand_tour_u()
	esc.step(1.0 / 20.0)
	var u_after_pass := esc._grand_tour_u()
	var du_pass := u_after_pass - u_before_pass
	check("Saturn close-pass flows steadily without stalling (du=%.6f per 1/20 s tick near u=0.18)" % du_pass,
		du_pass > 1.0 / (240.0 * 20.0) and du_pass < 0.01)

	# Advance cleanly to just after Saturn pass (u ~ 0.23) and verify automatic target-tracking
	# focus looks BACK at Saturn's sunlit hemisphere (dot > 0.96, sunlit dot > 0.3)!
	var u_cur2 := esc._grand_tour_u()
	var jump_post := maxf(0.23 - u_cur2, 0.0)
	if jump_post > 0.0 and esc._flyby_approach_total_yr > 0.0:
		var total_post_yr := jump_post * esc._flyby_approach_total_yr
		for _j in 4:
			esc._send([], total_post_yr * 0.25, false)
	demo._apply_journey_world()
	for _k in 25:
		esc.step(0.05)
		demo._apply_journey_world()
	var basis_post := esc.current_attitude_basis()
	var fwd_post := Vector3(basis_post[6], basis_post[7], basis_post[8]).normalized()
	var sat_rel := _body_rel_vec64(demo.sky_world, "saturn")
	var sat_dir := Vector3(sat_rel[0], sat_rel[1], sat_rel[2]).normalized()
	var track_dot := fwd_post.dot(sat_dir)
	var sat_sun_dot := -1.0
	for row_v: Variant in demo.sky_world.get("system", {}).get("bodies", []):
		if row_v is Dictionary and str((row_v as Dictionary).get("id", "")) == "saturn":
			var sd_d: Dictionary = (row_v as Dictionary).get("sun_dir", {})
			var sd_v := Vector3(float(sd_d.get("x", 0.0)), float(sd_d.get("y", 0.0)), float(sd_d.get("z", 0.0))).normalized()
			sat_sun_dot = sd_v.dot(-sat_dir)
			break
	check("Post-Saturn focus view (u=%.3f) tracks Saturn within <15 deg (dot=%.4f > 0.96) showing sunlit dayside (sun_dot=%.3f > 0.3)" % [esc._grand_tour_u(), track_dot, sat_sun_dot],
		esc.has_custom_attitude()
		and basis_post.size() == 9
		and track_dot > 0.96
		and sat_sun_dot > 0.3)

	# 5. phase_focus_elapsed_s() resets on skip_next_leg(), and skip_to_earth_orbit() completes cleanly.
	check("skip_next_leg() resets phase_focus_elapsed_s() and advances Saturn -> Jupiter",
		esc.skip_next_leg() and esc.current_leg_id() == "jupiter" and is_equal_approx(esc.phase_focus_elapsed_s(), 0.0))
	check("skip_to_earth_orbit() completes cleanly from mid-Grand-Tour",
		esc.skip_to_earth_orbit() and esc.is_complete() and esc.escape_phase == ErgosphereEscapeController.PHASE_COMPLETE)

	demo.queue_free()
	await process_frame


func test_w14_waypoint_metrics_eta_and_refusal_guard() -> void:
	# 1. Human-anticipation distance & wait formatters across every regime.
	check("format_span_km formats <1M km, 1M..25M km, AU, and ly accurately",
		ErgosphereEscapeController.format_span_km(50000.0) == "50,000 km"
		and ErgosphereEscapeController.format_span_km(240000.0) == "240,000 km"
		and ErgosphereEscapeController.format_span_km(2410000.0) == "2.41M km"
		and ErgosphereEscapeController.format_span_km(14800000.0) == "14.80M km"
		and ErgosphereEscapeController.format_span_km(3.42 * ErgosphereEscapeController.AU_KM) == "3.42 AU"
		and ErgosphereEscapeController.format_span_km(12.4 * ErgosphereEscapeController.AU_KM) == "12.4 AU"
		and ErgosphereEscapeController.format_span_km(2.84 * ErgosphereEscapeController.LY_KM) == "2.84 ly")
	check("format_wait_s formats <2s -> now, <60s -> %ds, >=60s -> %dm %02ds",
		ErgosphereEscapeController.format_wait_s(0.4) == "now"
		and ErgosphereEscapeController.format_wait_s(1.9) == "now"
		and ErgosphereEscapeController.format_wait_s(44.0) == "44s"
		and ErgosphereEscapeController.format_wait_s(78.0) == "1m 18s")

	# 2. Live prologue session: Kerr Orbit metrics, Hold/Pause/4x pace, and queued refusal guard.
	var demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	var esc: ErgosphereEscapeController = demo.escape_controller
	var v_orbit: Dictionary = demo.hud_view()
	var h_orbit: Dictionary = v_orbit.get("hud", {})
	check("W14-2 Kerr Orbit hud_view exposes concise short_where_text, r_s + To Sol ly, Slingshot ETA, and suppress_toast_cards",
		esc.short_where_text() == "Kerr Orbit 1/3"
		and str(h_orbit.get("where", "")) == "Kerr Orbit 1/3"
		and str(h_orbit.get("distance", "")).begins_with("r = ")
		and str(h_orbit.get("distance", "")).contains("To Sol ")
		and str(h_orbit.get("distance", "")).ends_with(" ly")
		and str(h_orbit.get("eta", "")) == "Slingshot in 45s"
		and esc.eta_hud_text(4.0) == "Slingshot in 11s"
		and bool(h_orbit.get("suppress_toast_cards", false)))

	esc.set_hold_orbit(true)
	check("W14-2 Hold Orbit updates short_where_text and eta_hud_text to HOLDING ORBIT",
		esc.short_where_text() == "Kerr Orbit · Hold"
		and esc.eta_hud_text(1.0) == "HOLDING ORBIT")
	esc.set_hold_orbit(false)

	esc.set_paused(true)
	check("W14-2 Pause switches eta_hud_text to PAUSED",
		esc.eta_hud_text(1.0) == "PAUSED" and esc.eta_hud_text(4.0) == "PAUSED")
	esc.set_paused(false)

	var prog0 := esc.progress_fraction()
	esc.step(4.5)
	var prog1 := esc.progress_fraction()
	check("W14-2 progress_fraction advances monotonically during Kerr Orbit (%.3f -> %.3f)" % [prog0, prog1],
		prog1 > prog0 and prog1 <= 1.0)

	# 3. Queued & pipelined civic:unknown_event refusal on heartbeat tick NEVER fails escape_controller.step()!
	demo.journey_sim.queue([SimBridge.civic_event_choice_intent("ev_prologue_unknown_w14", "opt_a")])
	var step_queued_ok := esc.step(0.05)
	var failed_after_queued := esc.failed
	demo.journey_sim.pipelined = true
	demo.journey_sim.civic_event_choice("ev_prologue_unknown_w14", "opt_a")
	var step_pipe_ok1 := esc.step(0.05)
	var step_pipe_ok2 := esc.step(0.05)
	var failed_after_pipe := esc.failed
	demo.journey_sim.pipelined = false
	demo.journey_sim.drain()
	check("W14-2 queued or pipelined civic:unknown_event refusal on heartbeat tick NEVER fails escape_controller.step()",
		step_queued_ok and failed_after_queued.is_empty()
		and step_pipe_ok1 and step_pipe_ok2 and failed_after_pipe.is_empty()
		and esc.is_active())

	# 4. Kerr Slingshot -> Starbow Cruise (monotonic decreasing To Saturn ... ly + rising progress).
	esc.skip_next_leg() # -> kerr_slingshot
	check("W14-2 Kerr Slingshot metrics show concise label and 1x/4x Starbow ETA",
		esc.short_where_text() == "Kerr Slingshot"
		and esc.eta_hud_text(1.0) == "Starbow in 15s"
		and esc.eta_hud_text(4.0) == "Starbow in 4s")

	esc.skip_next_leg() # -> relativistic_return (Starbow Cruise)
	demo._apply_journey_world()
	# Step a bit into Starbow and verify live Saturn distance decreases monotonically.
	var sat_d_before := ErgosphereEscapeController._body_dist_km_in_world(demo.sky_world, "saturn")
	var starbow_txt_0 := esc.distance_hud_text(demo.sky_world)
	var starbow_prog_0 := esc.progress_fraction()
	for _i in 20:
		esc.step(0.5)
		demo._apply_journey_world()
	var sat_d_after := ErgosphereEscapeController._body_dist_km_in_world(demo.sky_world, "saturn")
	var starbow_txt_1 := esc.distance_hud_text(demo.sky_world)
	var starbow_prog_1 := esc.progress_fraction()
	check("W14-2 Starbow Cruise tracks live decreasing Saturn distance (%s -> %s) and rising progress (%.3f -> %.3f)" % [starbow_txt_0, starbow_txt_1, starbow_prog_0, starbow_prog_1],
		esc.short_where_text() == "Starbow Cruise"
		and starbow_txt_0.begins_with("To Saturn ")
		and starbow_txt_1.begins_with("To Saturn ")
		and sat_d_after > 0.0 and sat_d_after < sat_d_before
		and starbow_prog_1 > starbow_prog_0
		and esc.eta_hud_text(1.0).begins_with("Saturn in ")
		and esc.eta_hud_text(4.0).begins_with("Saturn in "))

	# 5. Solar Flyby (Saturn -> Jupiter -> Mars -> Earth): live Saturn+Earth distances, ZERO 'To earth 4.00 ly',
	#    ZERO Braking/Final approach toast spam, and consequence.progress interpolation!
	esc.skip_next_leg() # -> solar_flyby (Saturn)
	demo._apply_journey_world()
	for _i in 4:
		esc.step(0.05)
		demo._apply_journey_world()
	demo._process(0.016)
	var v_sat: Dictionary = demo.hud_view()
	var h_sat: Dictionary = v_sat.get("hud", {})
	var sat_dist_text := str(h_sat.get("distance", ""))
	var sat_eta_1x := esc.eta_hud_text(1.0)
	var sat_eta_4x := esc.eta_hud_text(4.0)
	check("W14-2 Saturn Flyby shows live 'To Saturn ... · Earth ...' (NEVER 'To earth 4.00 ly') with Saturn ETA & 4x pace scaling",
		str(h_sat.get("where", "")) == "Saturn Flyby"
		and sat_dist_text.begins_with("To Saturn ")
		and sat_dist_text.contains(" · Earth ")
		and not sat_dist_text.contains("To earth")
		and not sat_dist_text.contains("4.00 ly")
		and sat_eta_1x.begins_with("Saturn in ")
		and sat_eta_4x.begins_with("Saturn in ")
		and sat_eta_4x != sat_eta_1x
		and float(h_sat.get("progress", -1.0)) >= 0.0 and float(h_sat.get("progress", 2.0)) <= 1.0)

	# Verify consequence.progress is captured and interpolated at 60 FPS!
	var has_prog_snap := bool(esc._prev_interp_state.get("has_progress", false)) and bool(esc._curr_interp_state.get("has_progress", false))
	var p_prog := float(esc._prev_interp_state.get("progress", 0.0))
	var c_prog := float(esc._curr_interp_state.get("progress", 0.0))
	esc.apply_visual_substep(0.025) # alpha = 0.5
	var mid_prog := float(demo.sky_world.get("consequence", {}).get("progress", -1.0))
	var exp_prog := (p_prog + c_prog) * 0.5
	check("W14-2 apply_visual_substep interpolates consequence.progress smoothly",
		has_prog_snap and absf(mid_prog - exp_prog) <= maxf(absf(c_prog - p_prog) * 1.0e-5, 1.0e-12))

	# Verify ZERO Braking / Final approach notice toast cards spawned during escape flight!
	check("W14-2 zero Braking / Final approach notice toast cards during escape flight",
		not demo.ship_hud.has_card("notice"))

	# Step across Jupiter -> Mars -> Earth completion and check every stage label & distance readout.
	esc.skip_next_leg() # -> Jupiter
	demo._apply_journey_world()
	var jup_dist := esc.distance_hud_text(demo.sky_world)
	var jup_where := esc.short_where_text()
	var jup_eta := esc.eta_hud_text(1.0)
	esc.skip_next_leg() # -> Mars
	demo._apply_journey_world()
	var mars_dist := esc.distance_hud_text(demo.sky_world)
	var mars_where := esc.short_where_text()
	var mars_eta := esc.eta_hud_text(1.0)
	esc.skip_next_leg() # -> Earth complete
	check("W14-2 Grand Tour transitions cleanly through Jupiter, Mars, and Earth arrival readouts",
		jup_where in ["To Jupiter", "Jupiter Flyby"]
		and jup_dist.begins_with("To Jupiter ") and jup_dist.contains(" · Earth ")
		and (jup_eta.begins_with("Jupiter in ") or jup_eta == "Closest pass")
		and mars_where in ["To Mars", "Mars Flyby"]
		and mars_dist.begins_with("To Mars ") and mars_dist.contains(" · Earth ")
		and (mars_eta.begins_with("Mars in ") or mars_eta == "Closest pass")
		and esc.is_complete()
		and esc.short_where_text() == "Near Earth · at rest"
		and esc.distance_hud_text(demo.sky_world) == "At Earth 50,000 km"
		and esc.eta_hud_text(1.0) == ""
		and is_equal_approx(esc.progress_fraction(), 1.0))

	demo.queue_free()
	await process_frame


func test_exoplanet_regimes_and_textures() -> void:
	var featured := ["biosphere", "eyeball_mdwarf", "technosignature", "remnant", "gas_giant"]
	var packs := {}
	var view := ExoplanetArrivalView.new()
	root.add_child(view)

	for reg: String in featured:
		view.configure_regime(reg, 777123, "Test " + reg, "exo:" + reg)
		packs[reg] = {
			"albedo": view.albedo_image,
			"cloud": view.cloud_image,
			"night": view.night_image,
			"has_ring": view.has_ring,
			"ring_broken": view.ring_broken,
			"ring_metallic": view.ring_metallic,
			"rot_rate": view.rotation_rate,
		}
		var sig := _image_signature(view.albedo_image)
		check("ExoplanetArrivalView regime '%s' generates non-empty procedural albedo texture (%dx%d)" % [reg, view.albedo_image.get_width(), view.albedo_image.get_height()],
			view.albedo_image != null and view.albedo_image.get_width() >= 128 and sig.non_black > sig.count / 2)

	var all_distinct := true
	for i in featured.size():
		for j in range(i + 1, featured.size()):
			var ra: String = featured[i]
			var rb: String = featured[j]
			if not _images_differ(packs[ra].albedo, packs[rb].albedo):
				all_distinct = false
	check("All 5 featured exoplanet regimes produce measurably distinct procedural surface textures", all_distinct)

	var bio_alb := _image_signature(packs["biosphere"].albedo)
	var bio_cld := _image_signature(packs["biosphere"].cloud)
	check("biosphere has ocean specular alpha and swirling cyclone cloud cover",
		bio_alb.mean_a > 0.15 and bio_cld.mean_a > 0.08)

	var eye_cld := _image_signature(packs["eyeball_mdwarf"].cloud)
	check("eyeball_mdwarf is tidally locked (rotation_rate == 0) with terminator cloud wall",
		is_equal_approx(float(packs["eyeball_mdwarf"].rot_rate), 0.0) and eye_cld.mean_a > 0.05)

	var tech_ngt := _image_signature(packs["technosignature"].night)
	check("technosignature has dark-hemisphere night lattice and metallic collector ring",
		tech_ngt.non_black > 5 and bool(packs["technosignature"].has_ring) and bool(packs["technosignature"].ring_metallic))

	check("remnant has silent broken orbital ring",
		bool(packs["remnant"].has_ring) and bool(packs["remnant"].ring_broken))

	var p1 := ExoplanetArrivalView.generate_regime_textures("biosphere", 9911, 64, 32)
	var p2 := ExoplanetArrivalView.generate_regime_textures("biosphere", 9911, 64, 32)
	check("Procedural exoplanet texture generation is byte-deterministic for a given seed",
		(p1["albedo_image"] as Image).get_data() == (p2["albedo_image"] as Image).get_data())

	var sol_spec := ExoplanetArrivalView.derive_arrival_spec({"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}}}, "sol", "Sol")
	check("derive_arrival_spec identifies Sol as is_sol=true", bool(sol_spec.get("is_sol", false)))

	var trappist_spec := ExoplanetArrivalView.derive_arrival_spec({
		"ship": {"pos": {"x": 39.5, "y": 0.0, "z": 0.0}},
		"system": {"bodies": [{"id": "trappist-1", "kind": "star", "teff_k": 2566.0, "name": "TRAPPIST-1"}]},
		"worlds": {"system": [{"id": "trappist-1e", "name": "TRAPPIST-1 e", "hab": "habitable", "radius_earth": 0.92}]},
	}, "trappist-1", "TRAPPIST-1")
	check("derive_arrival_spec classifies TRAPPIST-1 HZ world as eyeball_mdwarf",
		str(trappist_spec.get("regime", "")) == "eyeball_mdwarf" and str(trappist_spec.get("planet_name", "")) == "TRAPPIST-1 e")

	var techno_spec := ExoplanetArrivalView.derive_arrival_spec({
		"ship": {"pos": {"x": 1174.0, "y": -548.0, "z": 241.0}},
		"evidence": {"candidates": [{"id": "vela-b", "host": "syn1:29", "name": "Vela-Rim Beacon 29", "kind": "technosignature", "channel": "Targeted beacon"}]},
	}, "syn1:29", "Vela-Rim Beacon 29")
	check("derive_arrival_spec classifies beacon evidence as technosignature",
		str(techno_spec.get("regime", "")) == "technosignature")

	var bh_spec := ExoplanetArrivalView.derive_arrival_spec({
		"ship": {"pos": {"x": 1560.0, "y": 0.0, "z": 0.0}},
	}, "gaia-bh1", "Gaia BH1")
	check("derive_arrival_spec classifies Gaia BH1 as dormant black hole",
		bool(bh_spec.get("is_black_hole", false)) and float(bh_spec.get("mass_msun", 0.0)) > 9.0)

	view.queue_free()
	await process_frame


func test_non_sol_arrival_and_course_commit_lifecycle() -> void:
	var demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	check("Prologue launch starts with Kerr backdrop active before skip/commit",
		demo.arrival_kerr_backdrop.is_active())

	# Complete escape prologue into Earth orbit, then plot & commit Alpha Cen A!
	demo.escape_controller.skip_to_earth_orbit()
	demo.consoles.go_to("navigation")
	var nav_ok: bool = demo.consoles.use("navigation", "open") and demo.journey_map != null
	check("Navigation console opens for live interstellar leg after escape prologue", nav_ok)
	if nav_ok:
		var acen_idx: int = demo.journey_map.index_of("CNS5:3627")
		if acen_idx >= 0:
			demo.journey_map.select(acen_idx)
			demo.journey_tick()
		var committed: bool = demo.consoles.use("navigation", "commit") and demo.journey_tick()
		check("Committing interstellar course keeps Kerr backdrop clear and enters live_journey",
			committed and demo.live_journey
			and not demo.arrival_kerr_backdrop.is_active()
			and not demo.arrival_kerr_backdrop.visible)
		var v_camp: Dictionary = demo.hud_view()
		var h_camp: Dictionary = v_camp.get("hud", {})
		check("W14-2 committed campaign leg exposes real-time ETA and progress in hud_view while keeping distances_text intact",
			str(h_camp.get("eta", "")).begins_with("ETA ")
			and float(h_camp.get("progress", -1.0)) >= 0.0 and float(h_camp.get("progress", 2.0)) <= 1.0
			and str(h_camp.get("distance", "")).begins_with("To "))

		for _i in 1250:
			if not demo.live_journey:
				break
			demo.journey_tick()

		check("Non-Sol arrival automatically spawns ExoplanetArrivalView outside the Bridge bow",
			not demo.live_journey
			and demo.exoplanet_arrival_view != null
			and demo.exoplanet_arrival_view.is_active()
			and demo.exoplanet_arrival_view.albedo_image != null)

		var bow_world: Vector3 = demo._sky_dir_from_gltf(ShipCamera.BOW)
		var off_deg: float = demo.exoplanet_arrival_view.angular_offset_from_bow_deg(bow_world)
		check("Arrived exoplanet sits ~30 deg off Bridge bow (measured %.1f deg)" % off_deg,
			off_deg >= 25.0 and off_deg <= 36.0)

		demo.toggle_telescope(true)
		demo.telescope.set_target(demo.exoplanet_arrival_view.planet_id)
		var tele_ok: bool = demo.telescope.refresh(demo.sky_world)
		check("Helm TelescopeView resolves arrived exoplanet globe (whole disc)",
			tele_ok and demo.telescope.target_kind == "exoplanet"
			and demo.telescope.has_visible_disc()
			and demo.telescope._label.text.contains("whole disc"))
		demo.telescope.level = 2
		var tele_close: bool = demo.telescope.refresh(demo.sky_world)
		check("Helm TelescopeView resolves arrived exoplanet close limb",
			tele_close and demo.telescope._label.text.contains("close limb"))
		demo.toggle_telescope(false)

		demo.consoles.use("navigation", "open")
		var next_idx: int = demo.journey_map.index_of("HIP 71681")
		if next_idx < 0:
			next_idx = 0
		demo.journey_map.preselect(next_idx)
		demo.journey_tick()
		var committed2: bool = demo.consoles.use("navigation", "commit") and demo.journey_tick()
		check("Committing next journey clears arrived ExoplanetArrivalView cleanly",
			committed2 and demo.live_journey and not demo.exoplanet_arrival_view.is_active())

	demo.queue_free()
	await process_frame


func test_telescope_resolves_sol_planets_and_exoplanets() -> void:
	var sv := SystemView.new()
	sv.use_textures = false
	root.add_child(sv)
	var exo := ExoplanetArrivalView.new()
	root.add_child(exo)
	exo.configure_regime("technosignature", 4242, "Vela-Rim Beacon 29 b", "exo:vela29b")
	sv.set_meta("exoplanet_arrival_view", exo)

	var sample_world := {
		"system": {
			"bodies": [
				{"id": "sun", "name": "Sun", "kind": "star", "radius_km": 696340.0, "rel_km": {"x": 1.496e8, "y": 0.0, "z": 0.0}},
				{"id": "earth", "name": "Earth", "kind": "planet", "radius_km": 6371.0, "rel_km": {"x": 200000.0, "y": 0.0, "z": 0.0}, "sun_dir": {"x": 1.0, "y": 0.2, "z": 0.1}, "p_v": 0.367, "minnaert_k": 1.0, "r_au": 1.0},
				{"id": "jupiter", "name": "Jupiter", "kind": "planet", "radius_km": 69911.0, "rel_km": {"x": 7.5e8, "y": 1.0e8, "z": 0.0}, "sun_dir": {"x": 0.8, "y": 0.1, "z": 0.5}, "p_v": 0.52, "minnaert_k": 1.0, "r_au": 5.2},
				{"id": "saturn", "name": "Saturn", "kind": "planet", "radius_km": 58232.0, "rel_km": {"x": -1.4e9, "y": 2.0e8, "z": 0.0}, "sun_dir": {"x": 0.7, "y": 0.3, "z": 0.6}, "p_v": 0.47, "minnaert_k": 1.0, "r_au": 9.5},
			]
		}
	}

	var tv := TelescopeView.new()
	tv.sv = sv
	root.add_child(tv)

	for pid: String in ["earth", "jupiter", "saturn"]:
		tv.set_target(pid)
		tv.level = 1
		var picked := tv.pick_target(sample_world, exo)
		var ok_whole := tv.refresh(sample_world, exo)
		check("TelescopeView resolves Sol planet '%s' whole disc instead of 'no star in view'" % pid,
			str(picked.get("id", "")) == pid
			and ok_whole and tv.has_visible_disc()
			and not tv._label.text.contains("no star in view")
			and tv._label.text.contains("whole disc"))
		tv.level = 2
		var ok_close := tv.refresh(sample_world, exo)
		check("TelescopeView resolves Sol planet '%s' close limb magnification" % pid,
			ok_close and tv.has_visible_disc() and tv._label.text.contains("close limb"))

	tv.level = 1
	tv.set_target("exo:vela29b")
	var picked_exo := tv.pick_target(sample_world, exo)
	var ok_exo := tv.refresh(sample_world, exo)
	check("TelescopeView resolves explicit arrived exoplanet globe",
		str(picked_exo.get("kind", "")) == "exoplanet"
		and ok_exo and tv.has_visible_disc()
		and tv._label.text.contains("Vela-Rim Beacon 29 b"))

	var obs := ObsPanel.new()
	obs.size = Vector2(960, 560)
	root.add_child(obs)
	var idx := preload("res://ui/observation_index.gd").new()
	idx.load_files()
	var sinfo := preload("res://ui/star_info.gd").new()
	sinfo.load_files()
	obs.configure(idx, sinfo, sample_world, sv)
	obs.open_reference({"kind": "body", "id": "jupiter"}, "live")
	await process_frame
	check("ObservationPanel live mode displays resolved live Jupiter globe via TelescopeView",
		obs.mode == "live" and obs.live_view.visible
		and obs.live_view.target_id == "jupiter"
		and obs.live_view.has_visible_disc())

	check("ObservationPanel live mode switches to resolved live Saturn globe",
		obs.select_live_target("saturn")
		and obs.live_view.visible
		and obs.live_view.target_id == "saturn"
		and obs.live_view.has_visible_disc())

	obs.queue_free()
	tv.queue_free()
	exo.queue_free()
	sv.queue_free()
	await process_frame


func test_w15_direct_body_click_and_closeup_inspector() -> void:
	var demo: Node = await _new_demo({"from_menu": false, "live_start": false, "size": Vector2i(1280, 720)})
	demo.sky_only = true
	demo.look_direction("forward")
	demo._sync_observer()

	# Place Proxima Centauri host star directly ahead in SystemView + Proxima Centauri b in ExoplanetArrivalView.
	var fwd_world: Vector3 = demo._sky_dir_from_gltf(ShipCamera.BOW)
	var right_world: Vector3 = demo.sky.camera.screen_right()
	var star_dir_world: Vector3 = (fwd_world + right_world * 0.22 + Vector3.UP * 0.08).normalized()
	var star_gal: Vector3 = SkyFrame.to_galactic(star_dir_world * 4.5e6) # ~107,000 km radius -> ~10.6 px radius at 720p!
	var prox_world := {
		"ship": {"pos": {"x": 4.246, "y": 0.0, "z": 0.0}, "heading": {"x": demo.camera.heading[0], "y": demo.camera.heading[1], "z": demo.camera.heading[2]}},
		"system": {
			"bodies": [
				{
					"id": "proxima_centauri",
					"name": "Proxima Centauri",
					"kind": "star",
					"radius_km": 107280.0,
					"teff_k": 3042.0,
					"e_v_lux": 1200.0,
					"pole": {"x": 0.0, "y": 0.0, "z": 1.0},
					"w_deg": 0.0,
					"sun_dir": {"x": 1.0, "y": 0.0, "z": 0.0},
					"rel_km": {"x": star_gal.x, "y": star_gal.y, "z": star_gal.z},
				},
			]
		},
		"worlds": {
			"system": [
				{"id": "proxima_b", "name": "Proxima Centauri b", "hab": "habitable", "radius_earth": 1.07}
			]
		},
	}
	demo.sky_world = prox_world
	demo.sky.system_view.visible = true
	demo.sky.system_view.set_velocity(Vector3.UP, 0.0, 1.0, 1.0)
	demo.sky.system_view.update(prox_world["system"], demo.sky.exposure.k())
	var exo_ok: bool = demo.show_arrival_exoplanet(prox_world, "proxima", "Proxima Centauri")
	check("W15-F Proxima Centauri arrival exoplanet spawns cleanly",
		exo_ok and demo.exoplanet_arrival_view != null and demo.exoplanet_arrival_view.is_active())

	# 1. screen_pick_info & 512x256 hires procedural textures on ExoplanetArrivalView.
	var vp_px := Vector2(demo.geometry_view.size)
	var pick: Dictionary = demo.exoplanet_arrival_view.screen_pick_info(demo.sky.camera, vp_px)
	check("W15-F ExoplanetArrivalView.screen_pick_info projects active exoplanet onto screen",
		bool(pick.get("active", false))
		and str(pick.get("name", "")) == "Proxima Centauri b"
		and str(pick.get("regime", "")) == "eyeball_mdwarf"
		and float(pick.get("radius_px", 0.0)) >= 6.0
		and (pick.get("center_px", Vector2.ZERO) as Vector2).is_finite())
	var hires: Dictionary = demo.exoplanet_arrival_view.generate_textures_hires(512, 256)
	var hi_alb: Image = hires.get("albedo_image")
	check("W15-F ExoplanetArrivalView.generate_textures_hires builds 512x256 equirectangular pack",
		hi_alb != null and hi_alb.get_width() == 512 and hi_alb.get_height() == 256
		and hires.get("albedo_tex") is ImageTexture and hires.get("cloud_tex") is ImageTexture and hires.get("night_tex") is ImageTexture)

	# 2. ShipStarIdentification detects BOTH exoplanet globe AND nearby host star WITHOUT holding I!
	var identify: Control = demo.star_identification
	identify.set_held(false)
	var direct: Array = identify.update_direct_candidates()
	var exo_cand: Dictionary = {}
	var star_cand: Dictionary = {}
	for c: Dictionary in direct:
		if str(c.get("source", "")) == "exoplanet_arrival":
			exo_cand = c
		elif str(c.get("source", "")) == "system_view" and str(c.get("kind", "")) == "star":
			star_cand = c
	check("W15-F ShipStarIdentification detects BOTH arrived exoplanet AND nearby host star without holding I (while legacy candidates stays empty)",
		not identify.held
		and identify.candidates.is_empty()
		and not exo_cand.is_empty()
		and not star_cand.is_empty()
		and float(exo_cand.get("radius_px", 0.0)) >= 6.0
		and float(star_cand.get("radius_px", 0.0)) >= 6.0)

	# Direct left-click on exoplanet globe opens BodyCloseUpInspector!
	var exo_pt: Vector2 = exo_cand.get("point", Vector2.ZERO)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = exo_pt
	var click_handled: bool = identify.handle_input(click)
	await process_frame
	check("W15-F Left-clicking hovered 3D exoplanet opens BodyCloseUpInspector immediately",
		click_handled and demo.body_closeup_open() and demo.body_closeup_inspector != null)

	# Close via Esc key!
	var esc_ev := InputEventKey.new()
	esc_ev.physical_keycode = KEY_ESCAPE
	esc_ev.pressed = true
	demo._unhandled_input(esc_ev)
	check("W15-F Pressing Esc closes BodyCloseUpInspector cleanly",
		not demo.body_closeup_open() and not demo.body_closeup_inspector.visible)

	# 3. demo.open_body_closeup() with {} opens active arrival exoplanet, renders SubViewport, orbits, zooms, switches 4 modes!
	var opened_auto: bool = demo.open_body_closeup()
	await process_frame
	var insp: BodyCloseUpInspector = demo.body_closeup_inspector
	var layer_parent := insp.get_parent() as CanvasLayer
	check("W15-F demo.open_body_closeup() opens active arrival exoplanet on CanvasLayer 16 with MovableHudWindow & valid SubViewport",
		opened_auto
		and demo.body_closeup_open()
		and layer_parent != null and layer_parent.layer == 16
		and insp.window_ctrl != null
		and insp.closeup_viewport != null
		and insp.closeup_viewport.size.x >= 360 and insp.closeup_viewport.size.y >= 300
		and insp.has_active_body_disc()
		and insp.title_label.text == "Proxima Centauri b"
		and insp.vista_texture_rect.texture != null)

	# Drag-orbit rotation (yaw & pitch change via mouse drag events + reset_view).
	var yaw0: float = insp.orbit_yaw
	var pitch0: float = insp.orbit_pitch
	var drag_down := InputEventMouseButton.new()
	drag_down.button_index = MOUSE_BUTTON_LEFT
	drag_down.pressed = true
	drag_down.position = Vector2(200.0, 160.0)
	insp._on_viewport_gui_input(drag_down)
	var drag_move := InputEventMouseMotion.new()
	drag_move.position = Vector2(280.0, 120.0)
	drag_move.relative = Vector2(80.0, -40.0)
	insp._on_viewport_gui_input(drag_move)
	var drag_up := InputEventMouseButton.new()
	drag_up.button_index = MOUSE_BUTTON_LEFT
	drag_up.pressed = false
	drag_up.position = Vector2(280.0, 120.0)
	insp._on_viewport_gui_input(drag_up)
	check("W15-F Mouse drag inside close-up viewport orbits camera yaw & pitch smoothly",
		absf(insp.orbit_yaw - yaw0) > 0.3 and absf(insp.orbit_pitch - pitch0) > 0.1)

	# Magnification zoom 1.0x -> 4.0x (and FOV shrinks accordingly).
	var fov_1x: float = insp.closeup_camera.fov
	var z4: float = insp.set_zoom(4.0)
	var fov_4x: float = insp.closeup_camera.fov
	check("W15-F Magnification zoom 1.0x -> 4.0x narrows camera FOV cleanly and updates zoom readout",
		is_equal_approx(z4, 4.0) and fov_4x < fov_1x * 0.35 and insp.zoom_label.text == "4.0×")
	insp.reset_view()
	check("W15-F reset_view restores 1.0x zoom and default orbit angles",
		is_equal_approx(insp.zoom, 1.0) and is_equal_approx(insp.orbit_yaw, yaw0) and is_equal_approx(insp.orbit_pitch, pitch0))

	# Switch all 4 spectral examination modes (optical, thermal_ir, atmosphere, magnetosphere).
	var modes_ok := true
	var expected_modes := ["optical", "thermal_ir", "atmosphere", "magnetosphere"]
	for idx in expected_modes.size():
		var m_id: String = expected_modes[idx]
		if not insp.set_inspect_mode(m_id):
			modes_ok = false
		if insp.inspect_mode != m_id or insp.current_mode_index() != idx:
			modes_ok = false
		if int(insp._exo_mat.get_shader_parameter("inspect_mode")) != idx:
			modes_ok = false
		var btn: Button = insp.mode_buttons.get(m_id)
		if btn == null or btn.theme_type_variation != "HUDSelected":
			modes_ok = false
	check("W15-F All 4 spectral examination modes (optical, thermal_ir, atmosphere, magnetosphere) switch shader & active button state",
		modes_ok and not insp.instrument_note_label.text.is_empty())

	# Star & Black-Hole close-up rendering modes + close() cleanup.
	var star_spec: Dictionary = identify.build_closeup_spec(star_cand)
	check("W15-F BodyCloseUpInspector renders nearby Host Star photosphere & telemetry",
		demo.open_body_closeup(star_spec) and insp._star_disc.visible and not insp._exo_disc.visible and insp.title_label.text == "Proxima Centauri")
	check("W15-F BodyCloseUpInspector renders spinning Kerr Black Hole mode",
		demo.open_body_closeup({"id": "kerr:gaia_bh1", "name": "Gaia BH1", "kind": "black_hole", "mass_msun": 9.62, "spin": 0.72, "r_rs": 16.0})
		and insp._bh_disc.visible and not insp._exo_disc.visible and insp.title_label.text == "Gaia BH1")

	insp.close()
	check("W15-F close() hides BodyCloseUpInspector and disables SubViewport updates",
		not demo.body_closeup_open() and insp.closeup_viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	# Recording guard: disabled during display-audit recordings (`record != ""`).
	demo.setup_options["record"] = "/tmp/fake_record.ndjson"
	check("W15-F Direct body picking and open_body_closeup stay disabled during display-audit recordings",
		identify.update_direct_candidates().is_empty() and not demo.open_body_closeup())

	demo.queue_free()
	await process_frame


# ---------------------------------------------------------------- W16-1 M4: close-up plate lifecycle

class _AcceptBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return true


class _RejectBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return false


class _NoOpenRelay extends AiRelay:
	func open(_k: String, _p: String, _e: String, _f: Dictionary = {}) -> bool:
		return false


class _SimStub extends RefCounted:
	var ai_relay: Object = null


class _MockHost extends Node:
	var journey_sim: Object = null


var _cl_n := 0


func _cls_id(slug: String) -> String:
	var stem := slug.substr(0, 18)
	while stem.ends_with("_"):
		stem = stem.left(-1)
	return "cls_%s_%s" % [stem, slug.sha256_text().substr(0, 8)]


func _sha_hex(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()


func _seed_blob(lib: String, entity_id: String, variant: String, ext: String, img: Image) -> String:
	var bytes := img.save_jpg_to_buffer(0.95) if ext == "jpg" else img.save_png_to_buffer()
	var sha := _sha_hex(bytes)
	DirAccess.make_dir_recursive_absolute(lib.path_join("blobs/" + sha.substr(0, 2)))
	var bf := FileAccess.open(lib.path_join("blobs/%s/%s.%s" % [sha.substr(0, 2), sha, ext]), FileAccess.WRITE)
	bf.store_buffer(bytes)
	bf.close()
	var ip := lib.path_join("index.ndjson")
	var idx := FileAccess.open(ip, FileAccess.READ_WRITE if FileAccess.file_exists(ip) else FileAccess.WRITE)
	idx.seek_end()
	idx.store_string(JSON.stringify({
		"key": {"kind": "plate", "entity_id": entity_id, "emotion": "-", "variant": variant, "age_stage": 0},
		"sha256": sha, "ext": ext, "mime": "image/jpeg" if ext == "jpg" else "image/png", "bytes": bytes.size(),
	}) + "\n")
	idx.close()
	return sha


func _rm_dir(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_rm_dir(dir_path.path_join(sub))
		d.remove(sub)
	DirAccess.remove_absolute(dir_path)


## One inspector over a fresh library and a unique body, host-wired to a relay (mode live, no provider process).
func _closeup_world(bridge: AiBridge, relay_script: Variant = null) -> Dictionary:
	_cl_n += 1
	var dir := "user://test_w16_closeup_%d" % _cl_n
	_rm_dir(dir)
	var lib := dir.path_join("ai_lib")
	DirAccess.make_dir_recursive_absolute(lib)
	var cache := AiCache.new()
	cache.library_dir = lib
	cache.load_layers()
	var relay: AiRelay = relay_script.new(bridge, cache) if relay_script != null else AiRelay.new(bridge, cache)
	relay.enabled = true
	relay.mode = "live"
	var sim := _SimStub.new()
	sim.ai_relay = relay
	var host := _MockHost.new()
	host.journey_sim = sim
	root.add_child(host)
	var insp := BodyCloseUpInspector.new()
	root.add_child(insp)
	var spec := {"id": "exo:w16 closeup alpha %d" % _cl_n, "name": "W16 Alpha %d" % _cl_n, "kind": "exoplanet"}
	var slug := "exo_w16_closeup_alpha_%d" % _cl_n
	var vista := "user://orbital_illustrations/closeup_%s.png" % slug
	DirAccess.remove_absolute(vista)
	return {"dir": dir, "lib": lib, "relay": relay, "insp": insp, "host": host, "spec": spec, "slug": slug, "id": _cls_id(slug), "vista": vista, "sim": sim}


func _free_closeup(w: Dictionary) -> void:
	BodyCloseUpInspector._vista_mem_cache.erase(w["vista"])
	DirAccess.remove_absolute(w["vista"])
	(w["insp"] as Node).queue_free()
	(w["host"] as Node).queue_free()
	_rm_dir(str(w["dir"]))


func _ev_req(req: String, id: String, variant: String) -> Dictionary:
	return {"k": "ai_request", "req": req, "kind": "plate", "purpose": "plate",
		"key": {"kind": "plate", "entity_id": id, "emotion": "-", "age_stage": 0, "variant": variant}}


func _opens(intents: Array) -> Array:
	return intents.filter(func(i): return i is Dictionary and i.get("k") == "ai_open")


func _pstate(insp: Object) -> String:
	var pr: Variant = insp.get("paint_request")
	return str(pr.get("state")) if pr != null else "missing"


func _preason(insp: Object) -> String:
	var pr: Variant = insp.get("paint_request")
	return str(pr.get("reason")) if pr != null else "missing"


func _poll(insp: Object) -> bool:
	return bool(insp.call("poll_ai_vista")) if insp.has_method("poll_ai_vista") else false


func _retry_pressed(insp: Object) -> void:
	var b: Variant = insp.get("retry_button")
	if b is Button:
		(b as Button).pressed.emit()


func test_w16_closeup_plate_lifecycle() -> void:
	var dl := AiBridge.TIMEOUT_MS["plate"]

	# M4.2: the close-up opens the arrival plate key.
	var w := _closeup_world(_AcceptBridge.new())
	var insp: BodyCloseUpInspector = w["insp"]
	var relay: AiRelay = w["relay"]
	insp.open_body(w["spec"], w["host"])
	var intents := relay.take_intents()
	var ctx: Dictionary = intents[0].get("context", {}) if intents.size() == 1 and intents[0].get("context") is Dictionary else {}
	check("M4.2 close-up emits one plate/plate open with cls_ + truncated stem + full-slug hash, arrival, variant 0",
		intents.size() == 1 and str(intents[0].get("kind")) == "plate" and str(intents[0].get("purpose")) == "plate"
		and str(intents[0].get("entity_id")) == w["id"] and str(w["id"]).begins_with("cls_exo_w16_closeup_al_")
		and str(ctx.get("stage")) == "arrival" and str(ctx.get("variant")) == "0")
	check("M4.2 the close-up waits on the plate request while the procedural vista shows", _pstate(insp) == "waiting" and insp.vista_texture_rect.texture != null)
	var pr: Variant = insp.get("paint_request")
	check("M4.7 close-up deadline is open + AiBridge.TIMEOUT_MS[plate] (not a separate 45 s)",
		pr != null and int(pr.get("deadline_ms")) - int(pr.get("open_ms")) == dl and dl == 120000)
	_free_closeup(w)
	await process_frame

	# M4.4: JPEG and PNG cache blobs.
	for fmt in ["jpg", "png"]:
		var wf := _closeup_world(_AcceptBridge.new())
		var iw: BodyCloseUpInspector = wf["insp"]
		var img := Image.create(64, 36, false, Image.FORMAT_RGB8)
		img.fill(Color(0.8, 0.2, 0.1) if fmt == "jpg" else Color(0.1, 0.3, 0.9))
		_seed_blob(str(wf["lib"]), str(wf["id"]), "0", fmt, img)
		iw.open_body(wf["spec"], wf["host"])
		var tex := iw.vista_texture_rect.texture
		var px := tex.get_image().get_pixel(10, 10) if tex != null else Color.BLACK
		var colour_ok := (px.r > 0.6 and px.b < 0.35) if fmt == "jpg" else (px.b > 0.7 and px.r < 0.3)
		check("M4.4 close-up loads a %s plate blob (size, colour, terminal, no open)" % fmt.to_upper(),
			tex != null and tex.get_size() == Vector2(64, 36) and colour_ok and str(iw.get("vista_source")) == "ai"
			and _opens((wf["relay"] as AiRelay).take_intents()).is_empty() and _pstate(iw) != "waiting")
		_free_closeup(wf)
		await process_frame

	# M4.5: every terminal reason clears the wait for the matching request only.
	var rows := [
		{"n": "ai_fallback expired", "via": "event", "reason": "expired"},
		{"n": "ai_fallback timeout", "via": "event", "reason": "timeout"},
		{"n": "ai_fallback service_down", "via": "event", "reason": "service_down"},
		{"n": "ai_fallback offline", "via": "event", "reason": "offline"},
		{"n": "ai_fallback no_key", "via": "event", "reason": "no_key"},
		{"n": "bridge drop (relay cancel)", "via": "drop", "reason": "provider_error"},
		{"n": "relay local cancel offline", "via": "offline", "reason": "offline"},
		{"n": "relay local cancel no_key", "via": "no_key", "reason": "no_key"},
		{"n": "indexed sim refusal", "via": "refused", "reason": "ai_bad_key"},
		{"n": "open false", "via": "noopen", "reason": "not_sent"},
	]
	for row in rows:
		var via: String = row["via"]
		var wr := _closeup_world(_RejectBridge.new() if via == "drop" else _AcceptBridge.new(), _NoOpenRelay if via == "noopen" else null)
		var ri: BodyCloseUpInspector = wr["insp"]
		var rr: AiRelay = wr["relay"]
		var id: String = wr["id"]
		var other := _cls_id("some_other_world")
		ri.open_body(wr["spec"], wr["host"])
		var ints := rr.take_intents()
		var label := "M4.5 close-up %s" % row["n"]
		if via == "noopen":
			check(label + ": open==false ends the wait at once", _pstate(ri) == "ended" and _preason(ri) == row["reason"])
		else:
			check(label + ": one plate open queued and waiting", _opens(ints).size() == 1 and _pstate(ri) == "waiting")
			match via:
				"event":
					rr.on_events([_ev_req("7", id, "0")])
					rr.on_events([{"k": "ai_fallback", "req": "6", "reason": "provider_error"}])
					_poll(ri)
					check(label + ": an unrelated outcome leaves waiting active", _pstate(ri) == "waiting")
					rr.on_events([{"k": "ai_fallback", "req": "7", "reason": row["reason"]}])
				"drop", "offline", "no_key":
					rr.on_events([_ev_req("6", other, "0")])
					_poll(ri)
					check(label + ": an unrelated cancelled request leaves waiting active", _pstate(ri) == "waiting")
					if via == "offline":
						rr.mode = "off"
					elif via == "no_key":
						rr.keys = []
					rr.on_events([_ev_req("7", id, "0")])
				"refused":
					var both := ints + [{"k": "ai_open", "kind": "text", "purpose": "archive", "entity_id": "archive"}]
					if rr.has_method("on_refused"):
						rr.call("on_refused", [{"i": 6, "reason": "ai_kind"}], both, 5)
						_poll(ri)
						check(label + ": a refusal of another intent leaves waiting active", _pstate(ri) == "waiting")
						rr.call("on_refused", [{"i": 5, "reason": "ai_bad_key"}], both, 5)
					else:
						check(label + ": relay exposes on_refused", false)
			_poll(ri)
			check(label + ": the matching reason ends the wait (%s)" % row["reason"], _pstate(ri) == "ended" and _preason(ri) == row["reason"])
		var rb: Variant = ri.get("retry_button")
		check(label + ": Retry AI paint shows the reason, procedural stays, no extra opens",
			rb is Button and (rb as Button).visible and (rb as Button).text.contains("Retry AI paint")
			and (rb as Button).tooltip_text.contains(str(row["reason"]))
			and str(ri.get("vista_source")) == "procedural" and ri.vista_texture_rect.texture != null
			and _opens(rr.take_intents()).is_empty())
		_free_closeup(wr)
		await process_frame

	# M4.6 / M4.7: the shared backstop starts at open; a late cache entry waits for Retry.
	var clock := [1000]
	var wl := _closeup_world(_AcceptBridge.new())
	var li: BodyCloseUpInspector = wl["insp"]
	var lr: AiRelay = wl["relay"]
	var lpr: Variant = li.get("paint_request")
	if lpr != null:
		lpr.set("now_fn", func() -> int: return clock[0])
	li.open_body(wl["spec"], wl["host"])
	lr.take_intents()
	clock[0] = 1000 + dl - 1
	_poll(li)
	check("M4.6 close-up deadline-1 (no req id yet) still waits", _pstate(li) == "waiting")
	clock[0] = 1000 + dl
	_poll(li)
	check("M4.6 close-up at the deadline: timeout, Retry shown", _pstate(li) == "ended" and _preason(li) == "timeout")
	var jpg := Image.create(64, 36, false, Image.FORMAT_RGB8)
	jpg.fill(Color(0.8, 0.2, 0.1))
	var sha := _seed_blob(str(wl["lib"]), str(wl["id"]), "0", "jpg", jpg)
	lr.on_events([_ev_req("7", str(wl["id"]), "0"), {"k": "ai_accepted", "req": "7", "kind": "plate", "sha256": sha}])
	check("M4.6 close-up: a late success does not promote on poll", not _poll(li) and str(li.get("vista_source")) == "procedural")
	li.open_body(wl["spec"], wl["host"])
	check("M4.6 close-up: reopening the same body keeps the procedural vista, opens nothing",
		str(li.get("vista_source")) == "procedural" and _opens(lr.take_intents()).is_empty())
	lr.mode = "off"
	_retry_pressed(li)
	check("M4.6 close-up: Retry repaints from the cache (live off) and opens nothing",
		str(li.get("vista_source")) == "ai" and _opens(lr.take_intents()).is_empty())
	_free_closeup(wl)
	await process_frame

	clock[0] = 5000
	var wm := _closeup_world(_AcceptBridge.new())
	var mi: BodyCloseUpInspector = wm["insp"]
	var mr: AiRelay = wm["relay"]
	var mpr: Variant = mi.get("paint_request")
	if mpr != null:
		mpr.set("now_fn", func() -> int: return clock[0])
	mi.open_body(wm["spec"], wm["host"])
	mr.take_intents()
	clock[0] = 5000 + dl
	_poll(mi)
	_retry_pressed(mi)
	var again := _opens(mr.take_intents())
	check("M4.6 close-up: Retry on a cache miss opens exactly one plate request",
		again.size() == 1 and str(again[0].get("entity_id")) == str(wm["id"]) and _pstate(mi) == "waiting")
	_free_closeup(wm)
	await process_frame

	clock[0] = 9000
	var we := _closeup_world(_AcceptBridge.new())
	var ei: BodyCloseUpInspector = we["insp"]
	var er: AiRelay = we["relay"]
	var epr: Variant = ei.get("paint_request")
	if epr != null:
		epr.set("now_fn", func() -> int: return clock[0])
	ei.open_body(we["spec"], we["host"])
	er.on_events([_ev_req("9", str(we["id"]), "0")])
	clock[0] = 9000 + dl - 1
	_poll(ei)
	var waiting_before := _pstate(ei) == "waiting"
	clock[0] = 9000 + dl
	_poll(ei)
	check("M4.7 close-up with a req id: waits at deadline-1, times out at the deadline", waiting_before and _preason(ei) == "timeout")
	_free_closeup(we)
	await process_frame
