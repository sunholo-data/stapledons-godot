extends SceneTree
## Slice A Integration Test:
##   1. RE1c Protocol 2.20 live SimBridge (reach.meta, 100 pc hosts, star plan-by-id & echo,
##      beyond_surveyed_medium, probable_binary, unknown_star / not_a_destination refusals)
##   2. RE1d4 GalaxyMap 326 ly LOD & 300k-star leaf-grouped MultiMesh, cell pick <= 2 ms,
##      probable-binary badge, beyond_surveyed_medium notice, clean D-21 bindings
##   3. RT6 Arrival Hindsight Card (living confirmed, M-dwarf O2 false positive, late contact
##      remnant, AC12 predicted column byte-identical to commit, clean D-21 bindings)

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


func _find_reach_star(reg: ReachRegistry, want_pbin: bool, want_not_dest: bool, min_dist_ly: float) -> int:
	for i in reg.count:
		var d := reg.distance_ly(i)
		if d < min_dist_ly:
			continue
		if want_not_dest:
			if not reg.is_destination(i) and reg.is_parallax_fail(i):
				return i
		elif want_pbin:
			if reg.is_probable_binary(i) and reg.vmag(i) < 10.0:
				return i
		else:
			if reg.is_destination(i) and not reg.is_probable_binary(i) and reg.vmag(i) < 11.0:
				return i
	return -1


func _run() -> void:
	root.size = Vector2i(1280, 720)
	check("RE1c: SimBridge.SESSION_MINOR is 20 and >= REACH_MINOR",
		SimBridge.SESSION_MINOR == 20 and SimBridge.SESSION_MINOR >= SimBridge.REACH_MINOR and SimBridge.SESSION_MINOR >= SimBridge.EVIDENCE_MINOR)

	# 1. Load real 100 pc ReachRegistry and verify load <= 1 s.
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	var reg_ok := map.load_reach_registry("res://data/starmap")
	await process_frame
	check("RE1d4: GalaxyMap loads 300k-star ReachRegistry in <= 1 s",
		reg_ok and map.reach_registry != null and map.reach_registry.count > 290000 and map.reach_registry.load_ms <= 1000.0)

	var reg := map.reach_registry
	var pbin_idx := _find_reach_star(reg, true, false, 120.0)
	var clean_far_idx := _find_reach_star(reg, false, false, 150.0)
	var not_dest_idx := _find_reach_star(reg, false, true, 90.0)
	check("RE1d4: located real 100 pc probable binary, clean far star, and parallax-fail host",
		pbin_idx >= 0 and clean_far_idx >= 0 and not_dest_idx >= 0)

	# 2. Live Protocol 2.20 SimBridge session (reach.meta, 100 pc hosts, plan-by-id, echo, refusals).
	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	var started := sim.start()
	check("RE1c: SimBridge starts and negotiates protocol 2.20",
		started and int(sim.hello_reply.get("proto", {}).get("minor", 0)) == SimBridge.SESSION_MINOR)
	var ng_ok := started and sim.new_game(42, "sol", true)
	var meta: Dictionary = sim.reach.get("meta", {})
	var hosts: Array = sim.world.get("worlds", {}).get("hosts", [])
	check("RE1c: new_game emits reach.meta with 100 pc registry sha and >241 measured hosts",
		ng_ok and str(meta.get("model", "")) == "cells-1" and int(meta.get("leaf_size_ly", 0)) == 40
		and bool(meta.get("registry_loaded", false)) and int(meta.get("registry_count", 0)) == reg.count
		and str(meta.get("registry_sha256", "")).length() == 64 and hosts.size() > 241)

	if ng_ok and pbin_idx >= 0 and not_dest_idx >= 0:
		map.attach(sim)
		var pbin_id := reg.id_of(pbin_idx)
		var pbin_pos := reg.truth_position_ly(pbin_idx)
		var phi := float(sim.world["params"]["cruise_phi_default"])

		# Plan-by-id for a real probable binary beyond 15 pc (OQ3 + OQ6).
		var sel_ok := map.select_reach_star(pbin_idx)
		var tick_ok := map.tick()
		var plan: Variant = GalaxyMap.field_value(sim.world, "journey.plan")
		var pos_err := 999.0
		if plan is Dictionary and plan.has("target") and plan["target"].has("pos"):
			var tp: Dictionary = plan["target"]["pos"]
			pos_err = sqrt(pow(float(tp.x) - pbin_pos[0], 2.0) + pow(float(tp.y) - pbin_pos[1], 2.0) + pow(float(tp.z) - pbin_pos[2], 2.0))
		check("RE1c: plan-by-id resolves exact float64 truth pos (<=1e-9 ly), probable_binary=true, beyond_surveyed_medium=true",
			sel_ok and tick_ok and sim.last_refused.is_empty() and plan is Dictionary
			and str(plan.target.id) == pbin_id and pos_err <= 1e-9
			and bool(plan.get("probable_binary", false)) and bool(plan.get("beyond_surveyed_medium", false)))
		check("RE1d4: GalaxyMap displays probable binary badge and beyond_surveyed_medium notice",
			map._probable_binary_badge.visible and map._unsurveyed_medium_notice.visible)

		# Echo with star plan-by-id.
		var echo_ok := sim.send([{"k": "echo", "target": {"kind": "star", "id": pbin_id}, "cruise_phi": phi}], 0.0)
		var saw_echo := sim.last_events.any(func(e: Variant) -> bool: return e is Dictionary and str(e.get("k", "")) == "echo" and str(e.get("target", {}).get("id", "")) == pbin_id)
		check("RE1c: echo intent with star plan-by-id echoes resolved target", echo_ok and saw_echo)

		# Refusals: unknown_star and not_a_destination.
		var ref_ok := sim.send([
			SimBridge.star_plan_by_id("Gaia DR3 42", phi),
			SimBridge.star_plan_by_id(reg.id_of(not_dest_idx), phi),
		], 0.0)
		var reasons := sim.last_refused.map(func(r: Variant) -> String: return str(r.get("reason", "")))
		check("RE1c: unknown_star and not_a_destination refused with exact indices",
			ref_ok and reasons.size() == 2 and reasons[0] == "unknown_star" and reasons[1] == "not_a_destination")

		# 326 ly zoom, leaf-grouped LOD points, and <= 2 ms cell picking.
		map.dist = 310.0
		map.yaw = 0.45
		map.pitch = -0.58
		map._overlay.size = Vector2(1280, 720)
		map._update_camera()
		map._overlay.queue_redraw()
		await process_frame
		await process_frame
		check("RE1d4: 326 ly zoom builds leaf-grouped MultiMesh points and widens view past 326 ly (width=%.1f, drawn=%d, leaves=%d)" % [map.view_width_ly(), map.reach_drawn_count, map.reach_leaves_active],
			map.view_width_ly() > 326.0 and map.reach_drawn_count > 1000 and map.reach_leaves_active > 10)

		var target_sp := map.camera.unproject_position(reg.world_position(pbin_idx))
		var pick_res := map.pick_reach(target_sp)
		check("RE1d4: cell-accelerated pick_reach hits 326 ly star in <= 2 ms (%.3f ms)" % map.last_pick_ms,
			pick_res.source == "reach" and map.last_pick_ms <= 2.0)

		# Clean D-21 audit on the newly added GalaxyMap reach badges and bound header labels.
		var badge_audit := DisplayBinding.audit(map._probable_binary_badge) + DisplayBinding.audit(map._unsurveyed_medium_notice) + DisplayBinding.audit(map._title) + DisplayBinding.audit(map._subtitle) + DisplayBinding.audit(map._clock) + DisplayBinding.audit(map._speed)
		check("RE1d4: GalaxyMap reach badges and bound labels have zero unbound digits under D-21 audit (%s)" % [badge_audit], badge_audit.is_empty())

	sim.stop()

	# 3. RT6 Arrival Hindsight Card: 3 scenarios + AC12 byte-identical commit prediction + D-21 audit.
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	var cands: Array = fixture.finder.candidates
	var living_commit: Dictionary = cands[2].duplicate(true) # O2+CH4 / bio candidate
	living_commit["signals"] = ["o2_ch4", "red_edge"]
	var commit_pred_sig := JSON.stringify(living_commit.get("arrival", {}), "", true, true)
	var living_rep := HindsightCard.from_commit_and_arrival(living_commit, "complex", 2024.0, 2052.5)

	var mdwarf_commit: Dictionary = cands[1].duplicate(true)
	mdwarf_commit["host_class_code"] = "HostM"
	mdwarf_commit["signals"] = ["o2"]
	mdwarf_commit["records"] = [{"detected": true, "false_positive_notes": ["abiotic O2: water photolysis on a desiccated world around an active M dwarf"]}]
	var mdwarf_rep := HindsightCard.from_commit_and_arrival(mdwarf_commit, "sterile", 2024.0, 2046.0)

	var late_commit: Dictionary = cands[3].duplicate(true)
	late_commit["signals"] = ["leakage"]
	var late_rep := HindsightCard.from_commit_and_arrival(late_commit, "remnant", 2024.0, 2189.0)

	var hcard := HindsightCard.new()
	hcard.size = Vector2(1140, 600)
	root.add_child(hcard)
	hcard.refresh(living_rep)
	await process_frame
	check("RT6/AC12: HindsightCard predicted column equals commit snapshot byte-for-byte",
		hcard.predicted_signature() == commit_pred_sig and hcard.outcome_key == "living_confirmed"
		and hcard.bars_light.size() > 0 and hcard.bars_predicted.size() > 0 and hcard.bars_actual.size() == 1)
	check("RT6: HindsightCard has zero unbound digits under D-21 audit", DisplayBinding.audit(hcard).is_empty())

	hcard.refresh(mdwarf_rep)
	await process_frame
	check("RT6: desiccated M-dwarf O2 false positive renders cleanly with sterile outcome",
		hcard.outcome_key == "o2_false_positive" and float(mdwarf_rep.offer_resolved.garden) == 0.0 and DisplayBinding.audit(hcard).is_empty())

	hcard.refresh(late_rep)
	await process_frame
	check("RT6: late contact remnant renders cleanly with remnant outcome and D-11 resolved offers",
		hcard.outcome_key == "late_contact_remnant" and float(late_rep.offer_resolved.power) == 0.30 and DisplayBinding.audit(hcard).is_empty())

	map.open_hindsight_card(late_rep)
	await process_frame
	check("RT6: GalaxyMap opens Arrival Hindsight Card sheet cleanly", map.hindsight_card_sheet.visible and map.hindsight_button.visible)

	print("slice-a-test: %d passed, %d failures" % [passes, failures])
	quit(1 if failures > 0 else 0)
