extends SceneTree
## Wave 10 Slice 3 (W10-2): Spinning 10 M_sun Kerr Black Hole Emergence & Dormant-BH Backdrop,
## Procedural Photometric Exoplanet Globes (~30 deg off Bridge bow), and Live TelescopeView
## resolution of stars, Sol planets, and arrived exoplanets.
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


func _run() -> void:
	await test_kerr_backdrop_physics_and_lifecycle()
	await test_exoplanet_regimes_and_textures()
	await test_non_sol_arrival_and_course_commit_lifecycle()
	await test_telescope_resolves_sol_planets_and_exoplanets()
	print("kerr-exoplanet-arrival: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_kerr_backdrop_physics_and_lifecycle() -> void:
	# 1. Exact Kerr physics from physics/kerr.gd (sunholo/relativity@0.14.1 mirror).
	var kerr_node := ArrivalKerrBackdrop.new()
	root.add_child(kerr_node)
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

	# Zero spin reduces to symmetric Schwarzschild shadow boundary.
	var m0 := kerr_node.configure(10.0, 0.0, 18.0)
	check("Spin s=0 yields symmetric critical boundary (prograde == retrograde)",
		absf(float(m0["prograde_psi_rad"]) - float(m0["retrograde_psi_rad"])) < 1.0e-9)

	# Smooth recede/dismiss animation.
	kerr_node.configure(10.0, 0.9, 18.0)
	kerr_node.set_active(true)
	check("set_active(true) makes Kerr backdrop active and visible", kerr_node.is_active() and kerr_node.visible)
	kerr_node.dismiss_receding(1.0)
	check("dismiss_receding marks active=false and begins smooth recession", not kerr_node.is_active() and kerr_node.receding and kerr_node.visible)
	kerr_node.advance(0.5)
	check("Halfway through recession opacity drops smoothly", kerr_node.opacity < 0.8 and kerr_node.opacity > 0.1)
	kerr_node.advance(0.6)
	check("After full recession Kerr backdrop hides cleanly", not kerr_node.receding and not kerr_node.visible and kerr_node.opacity <= 0.002)
	kerr_node.queue_free()
	await process_frame

	# 2. Automatic activation on prologue launch, OFF on plain smoke / CLI launch.
	var smoke_demo: Node = await _new_demo({"from_menu": false})
	check("Plain CLI/smoke launch keeps ArrivalKerrBackdrop inactive and hidden",
		smoke_demo.arrival_kerr_backdrop != null
		and not smoke_demo.arrival_kerr_backdrop.is_active()
		and not smoke_demo.arrival_kerr_backdrop.visible)
	smoke_demo.queue_free()
	await process_frame

	var disabled_demo: Node = await _new_demo({"from_menu": true, "prologue": false})
	check("from_menu with prologue=false keeps ArrivalKerrBackdrop off",
		disabled_demo.arrival_kerr_backdrop != null
		and not disabled_demo.arrival_kerr_backdrop.is_active())
	disabled_demo.queue_free()
	await process_frame

	var prologue_demo: Node = await _new_demo({"from_menu": true, "prologue": true})
	check("Ergosphere Emergence prologue launch auto-activates 10 M_sun s=0.9 ArrivalKerrBackdrop",
		prologue_demo.arrival_kerr_backdrop != null
		and prologue_demo.arrival_kerr_backdrop.is_active()
		and prologue_demo.arrival_kerr_backdrop.visible
		and is_equal_approx(prologue_demo.arrival_kerr_backdrop.mass_msun, 10.0)
		and is_equal_approx(prologue_demo.arrival_kerr_backdrop.spin, 0.9)
		and prologue_demo.arrival_kerr_backdrop.prograde_psi_rad < prologue_demo.arrival_kerr_backdrop.retrograde_psi_rad)

	# Dormant Gaia BH visual helper.
	check("show_dormant_black_hole activates Gaia BH1 Kerr backdrop",
		prologue_demo.show_dormant_black_hole(9.62, 0.72, "Gaia BH1")
		and prologue_demo.arrival_kerr_backdrop.is_active()
		and is_equal_approx(prologue_demo.arrival_kerr_backdrop.mass_msun, 9.62)
		and prologue_demo.arrival_kerr_backdrop.label == "Gaia BH1")
	check("set_emergence_kerr_active(false) disables Kerr backdrop cleanly",
		not prologue_demo.set_emergence_kerr_active(false)
		and not prologue_demo.arrival_kerr_backdrop.is_active()
		and not prologue_demo.arrival_kerr_backdrop.visible)

	prologue_demo.queue_free()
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

	# Pairwise visual distinctness across all 5 featured regimes.
	var all_distinct := true
	for i in featured.size():
		for j in range(i + 1, featured.size()):
			var ra: String = featured[i]
			var rb: String = featured[j]
			if not _images_differ(packs[ra].albedo, packs[rb].albedo):
				all_distinct = false
	check("All 5 featured exoplanet regimes produce measurably distinct procedural surface textures", all_distinct)

	# Regime-specific physical & photometric signatures.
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

	# Determinism check: identical regime + seed gives identical pixel bytes.
	var p1 := ExoplanetArrivalView.generate_regime_textures("biosphere", 9911, 64, 32)
	var p2 := ExoplanetArrivalView.generate_regime_textures("biosphere", 9911, 64, 32)
	check("Procedural exoplanet texture generation is byte-deterministic for a given seed",
		(p1["albedo_image"] as Image).get_data() == (p2["albedo_image"] as Image).get_data())

	# Regime derivation checks (Sol vs biosphere vs eyeball M-dwarf vs technosignature vs Gaia BH).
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
	check("Prologue launch starts with Kerr backdrop active before first commit",
		demo.arrival_kerr_backdrop.is_active())

	# Open helm navigation (preselects Alpha Cen A = CNS5:3627), commit, and step to arrival.
	demo.consoles.go_to("navigation")
	var nav_ok: bool = demo.consoles.use("navigation", "open") and demo.journey_map != null
	check("Navigation console opens for live interstellar leg", nav_ok)
	if nav_ok:
		var committed: bool = demo.consoles.use("navigation", "commit") and demo.journey_tick()
		check("Committing interstellar course clears Emergence Kerr backdrop",
			committed and demo.live_journey
			and not demo.arrival_kerr_backdrop.is_active()
			and not demo.arrival_kerr_backdrop.visible)

		# Step until braking finishes into non-Sol arrival (Alpha Cen A).
		for _i in 1250:
			if not demo.live_journey:
				break
			demo.journey_tick()

		check("Non-Sol arrival automatically spawns ExoplanetArrivalView outside the Bridge bow",
			not demo.live_journey
			and demo.exoplanet_arrival_view != null
			and demo.exoplanet_arrival_view.is_active()
			and demo.exoplanet_arrival_view.albedo_image != null)

		# Verify ~30 deg angular offset from Bridge bow (camera-forward.md D-93).
		var bow_world: Vector3 = demo._sky_dir_from_gltf(ShipCamera.BOW)
		var off_deg: float = demo.exoplanet_arrival_view.angular_offset_from_bow_deg(bow_world)
		check("Arrived exoplanet sits ~30 deg off Bridge bow (measured %.1f deg)" % off_deg,
			off_deg >= 25.0 and off_deg <= 36.0)

		# Verify TelescopeView resolves the arrived exoplanet through ShipGeometryDemo.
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

		# Commit a second leg -> arrived exoplanet clears cleanly!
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
	sv.use_textures = false # force procedural fallback in headless test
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

	# Arrived exoplanet via pick_target / refresh (explicit and fallback).
	tv.level = 1
	tv.set_target("exo:vela29b")
	var picked_exo := tv.pick_target(sample_world, exo)
	var ok_exo := tv.refresh(sample_world, exo)
	check("TelescopeView resolves explicit arrived exoplanet globe",
		str(picked_exo.get("kind", "")) == "exoplanet"
		and ok_exo and tv.has_visible_disc()
		and tv._label.text.contains("Vela-Rim Beacon 29 b"))

	# ObservationPanel live mode integration with SystemView + Earth/Jupiter/Saturn!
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
