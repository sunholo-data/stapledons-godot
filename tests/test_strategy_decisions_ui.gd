extends SceneTree
## Wave 5 Track 3 headless UI test: BurnProfilePicker, StrategyDecisionCard, and ReasonCard
## non-breaking attach_burn_profiles hook. Runs via $(SCRIPT_GATE) in `make strategy-decisions-test`.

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


static func _key_event(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	ev.echo = false
	return ev


static func _all_label_text(node: Node) -> String:
	var parts: Array[String] = []
	for child in node.find_children("*", "Label", true, false):
		if child is Label and child.visible:
			parts.append(child.text)
	for child in node.find_children("*", "Button", true, false):
		if child is Button and child.visible:
			parts.append(child.text)
	return " ".join(parts)


static func _has_judging_word(text: String) -> bool:
	var low := text.to_lower()
	for bad: String in ["best", "recommend", "should", "ideal", "optimal"]:
		if low.contains(bad):
			return true
	return false


static func _sample_profiles(push_affordable: bool) -> Array:
	return [
		{
			"kind": "conserve_mass",
			"label": "Conserve Mass",
			"cruise_phi": 1.588,
			"cruise_beta": 0.9199,
			"cruise_one_minus_beta": 0.0801,
			"cruise_gamma": 2.55,
			"cost": {"earth_years": 43.48, "ship_years": 17.06, "mass_kg": 18.4},
			"mass_reserve_fraction": 0.99,
			"affordable": true,
			"living_prob_at_last_light": 0.80,
			"living_prob_at_arrival": 0.78,
			"tech_prob_at_arrival": 0.24,
			"earth_centuries_lost": 0.4348,
		},
		{
			"kind": "standard_cruise",
			"label": "Standard Cruise",
			"cruise_phi": 2.646652,
			"cruise_beta": 0.99,
			"cruise_one_minus_beta": 0.01,
			"cruise_gamma": 7.0888,
			"cost": {"earth_years": 40.40, "ship_years": 5.70, "mass_kg": 92.6},
			"mass_reserve_fraction": 0.95,
			"affordable": true,
			"living_prob_at_last_light": 0.80,
			"living_prob_at_arrival": 0.79,
			"tech_prob_at_arrival": 0.25,
			"earth_centuries_lost": 0.404,
		},
		{
			"kind": "relativistic_push",
			"label": "Relativistic Push",
			"cruise_phi": 3.837646,
			"cruise_beta": 0.99907,
			"cruise_one_minus_beta": 0.00093,
			"cruise_gamma": 23.22,
			"cost": {"earth_years": 40.04, "ship_years": 1.72, "mass_kg": 1150.0},
			"mass_reserve_fraction": 0.42 if push_affordable else 0.0,
			"affordable": push_affordable,
			"living_prob_at_last_light": 0.80,
			"living_prob_at_arrival": 0.79,
			"tech_prob_at_arrival": 0.25,
			"earth_centuries_lost": 0.4004,
		},
	]


static func _sample_stopover_dilemma() -> Dictionary:
	return {
		"id": "stopover_triage",
		"category": "stopover_stance",
		"title": "Stopover Triage",
		"brief": "The drive cools in orbit near Proxima b. Commit proper time to harvest mass or preserve momentum.",
		"options": [
			{
				"id": "flyby_scan",
				"label": "Flyby Scan",
				"summary": "Sweep wide-band telemetry and depart immediately.",
				"badges": ["+0 d Ship", "+8% Intel", "0 kg Mass"],
				"effect": {"ship_years_delta": 0.0, "signal_intel_delta": 0.08},
			},
			{
				"id": "orbital_survey_30d",
				"label": "Orbital Survey (30d)",
				"summary": "Hold station for thirty ship-days to calibrate instruments.",
				"badges": ["+30 d Ship", "+20% Calib", "+20% Intel", "+4% Trust"],
				"effect": {"ship_years_delta": 0.082, "calibration_delta": 0.20, "signal_intel_delta": 0.20, "archive_trust_delta": 0.04},
			},
			{
				"id": "deep_harvest_90d",
				"label": "Deep Harvest (90d)",
				"summary": "Skim icy bodies for mass, water, and crew shore-rest.",
				"badges": ["+90 d Ship", "+1,200 kg Mass", "+18% Water", "+6% Cohesion"],
				"effect": {"ship_years_delta": 0.246, "mass_kg_delta": 1200.0, "water_delta": 0.18, "cohesion_delta": 0.06},
			},
		],
	}


static func _sample_archive_dilemma() -> Dictionary:
	return {
		"id": "archive_compute_slots",
		"category": "archive_compute_slots",
		"title": "Archive Compute Allocation",
		"brief": "Assign both Spire compute partitions or override the Archive dispute hold.",
		"options": [
			{
				"id": "slots_signal_biosphere",
				"label": "Signal + Biosphere",
				"summary": "Pair Signal Decryption with Biosphere Stewardship.",
				"badges": [],
				"effect": {"signal_intel_delta": 0.10, "garden_delta": 0.08, "archive_trust_delta": 0.03},
			},
			{
				"id": "slots_mediation_astrometry",
				"label": "Mediation + Astrometry",
				"summary": "Pair Cohort Mediation with Deep-Sky Astrometry.",
				"badges": ["Slot A: Mediation", "Slot B: Astrometry", "+10% Cohesion", "+12% Calib"],
				"effect": {"cohesion_delta": 0.10, "calibration_delta": 0.12, "archive_trust_delta": 0.04},
			},
			{
				"id": "override_archive_dispute",
				"label": "Override Archive Hold",
				"summary": "Force Signal Decryption and Deep-Sky Astrometry immediately.",
				"badges": ["Slot A: Signal", "Slot B: Astrometry", "-18% Trust", "Dispute Flag"],
				"effect": {"signal_intel_delta": 0.22, "calibration_delta": 0.18, "archive_trust_delta": -0.18, "trigger_dispute": true},
			},
		],
	}


static func _sample_ledger(dispute: bool) -> Dictionary:
	return {
		"free_mass_kg": 18500.0,
		"water_reserve": 0.85,
		"garden_yield": 0.80,
		"archive_slot_a": "signal_decryption",
		"archive_slot_a_label": "Signal Decryption",
		"archive_slot_b": "deep_sky_astrometry" if dispute else "biosphere_optimization",
		"archive_slot_b_label": "Deep-Sky Astrometry" if dispute else "Biosphere Stewardship",
		"archive_trust": 0.57 if dispute else 0.75,
		"archive_dispute_active": dispute,
		"cohort_cohesion": 0.78,
		"signal_intel": 0.47 if dispute else 0.25,
		"calibration_bonus": 0.28 if dispute else 0.10,
	}


func _run() -> void:
	# --- 1. BurnProfilePicker ---
	var picker := BurnProfilePicker.new()
	picker.size = Vector2(960, 220)
	root.add_child(picker)
	var picked_events: Array = []
	picker.profile_selected.connect(func(kind: String, phi: float) -> void:
		picked_events.append({"kind": kind, "phi": phi}))

	var parsed_ok := picker.set_profiles_from_json(JSON.stringify({"profiles": _sample_profiles(true)}))
	await process_frame
	check("BurnProfilePicker parses AILANG JSON and builds 3 side-by-side cards", parsed_ok and picker.card_nodes.size() == 3)

	var picker_text := _all_label_text(picker)
	check("BurnProfilePicker displays Ship Years, Earth Years, Mass Burn, and Arrival Odds",
		picker_text.contains("17.06 ship-yr") and picker_text.contains("40.4 yr")
		and picker_text.contains("1,150 kg") and picker_text.contains("Tech: 25%"))
	check("BurnProfilePicker uses no judging words", not _has_judging_word(picker_text))

	# Mouse button click on card 0
	var btn0 := picker.get_card_button(0)
	btn0.emit_signal("pressed")
	await process_frame
	check("Mouse click on card 0 emits profile_selected for conserve_mass",
		picked_events.size() == 1 and picked_events[0].kind == "conserve_mass"
		and is_equal_approx(float(picked_events[0].phi), 1.588)
		and btn0.theme_type_variation == "HUDSelected")

	# Keyboard 2 and 3 selection
	var k2_ok := picker.handle_key_event(_key_event(KEY_2))
	var k3_ok := picker.handle_key_event(_key_event(KEY_3))
	check("Keyboard 2/3 hotkeys switch active profile and emit exact cruise_phi",
		k2_ok and k3_ok and picked_events.size() == 3
		and picked_events[1].kind == "standard_cruise"
		and picked_events[2].kind == "relativistic_push"
		and picker.selected_index == 2)

	# Unaffordable profile disabling + badge + hotkey rejection
	picked_events.clear()
	picker.set_profiles(_sample_profiles(false), true)
	await process_frame
	var push_entry: Dictionary = picker.card_nodes[2]
	var push_btn: Button = push_entry.select_btn
	var push_badge: Label = push_entry.badge_label
	check("Auto-select picks Standard Cruise when affordable",
		picker.selected_index == 1 and picker.selected_kind == "standard_cruise" and picked_events.size() == 1)
	check("Unaffordable Relativistic Push shows HUDWarn UNAFFORDABLE badge and disables button",
		push_btn.disabled and push_badge.text == "UNAFFORDABLE" and push_badge.theme_type_variation == "HUDWarn")
	var k3_blocked := picker.handle_key_event(_key_event(KEY_3))
	check("Unaffordable profile rejects KEY_3 hotkey without changing selection or emitting signal",
		not k3_blocked and picker.selected_index == 1 and picked_events.size() == 1)

	# --- 2. StrategyDecisionCard ---
	var dcard := StrategyDecisionCard.new()
	dcard.size = Vector2(920, 420)
	root.add_child(dcard)
	var committed_events: Array = []
	dcard.choice_committed.connect(func(d_id: String, o_id: String) -> void:
		committed_events.append({"dilemma_id": d_id, "option_id": o_id}))

	var present_ok := dcard.present_from_json(JSON.stringify(_sample_stopover_dilemma()), JSON.stringify(_sample_ledger(false)))
	await process_frame
	var dcard_text := _all_label_text(dcard)
	check("StrategyDecisionCard parses dilemma + ledger JSON and renders 3 choice buttons",
		present_ok and dcard.option_buttons.size() == 3
		and dcard_text.contains("Stopover Triage")
		and dcard_text.contains("Archive Slot A: Signal Decryption")
		and dcard_text.contains("Archive Slot B: Biosphere Stewardship")
		and dcard_text.contains("Archive Consensus"))
	check("StrategyDecisionCard renders resource chips and explicit upfront delta badges",
		dcard_text.contains("Mass 18,500 kg") and dcard_text.contains("+1,200 kg Mass")
		and dcard_text.contains("+90 d Ship") and dcard_text.contains("+20% Calib"))
	check("StrategyDecisionCard uses no judging words", not _has_judging_word(dcard_text))

	# Mouse press on option 1 (Orbital Survey 30d)
	dcard.get_option_button(1).emit_signal("pressed")
	await process_frame
	check("Mouse click on option 1 commits orbital_survey_30d and highlights HUDSelected",
		committed_events.size() == 1 and committed_events[0].dilemma_id == "stopover_triage"
		and committed_events[0].option_id == "orbital_survey_30d"
		and dcard.get_option_button(1).theme_type_variation == "HUDSelected")

	# Switch to Archive Compute Allocation + test derived badges + KEY_3 override + dispute ledger update
	dcard.present(_sample_archive_dilemma(), _sample_ledger(false))
	await process_frame
	var arch_text := _all_label_text(dcard)
	check("StrategyDecisionCard derives upfront badges from effect when badges array is empty",
		arch_text.contains("+10% Intel") and arch_text.contains("+8% Garden") and arch_text.contains("+3% Trust"))
	var k3_commit := dcard.handle_key_event(_key_event(KEY_3))
	check("Keyboard KEY_3 commits override_archive_dispute",
		k3_commit and committed_events.size() == 2
		and committed_events[1].dilemma_id == "archive_compute_slots"
		and committed_events[1].option_id == "override_archive_dispute")

	dcard.update_ledger(_sample_ledger(true))
	await process_frame
	var dispute_text := _all_label_text(dcard)
	check("Ledger update displays ARCHIVE DISPUTE HOLD and updated Slot B program",
		dispute_text.contains("ARCHIVE DISPUTE HOLD")
		and dispute_text.contains("Archive Slot B: Deep-Sky Astrometry")
		and dispute_text.contains("Archive Trust 57%"))

	# --- 3. ReasonCard backward compatibility + optional attach_burn_profiles hook ---
	var raw_finder: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	var rcard := ReasonCard.new()
	rcard.size = Vector2(1100, 560)
	root.add_child(rcard)
	rcard.refresh(raw_finder, 0)
	await process_frame
	check("ReasonCard without burn profiles keeps burn_picker null and DisplayBinding audit clean",
		rcard.burn_picker == null and DisplayBinding.audit(rcard).is_empty() and rcard.custom_minimum_size == ReasonCard.MIN_SIZE)

	var forwarded: Array = []
	rcard.burn_profile_selected.connect(func(kind: String, phi: float) -> void:
		forwarded.append({"kind": kind, "phi": phi}))
	rcard.attach_burn_profiles(_sample_profiles(true))
	await process_frame
	var rc_key_ok := rcard.burn_picker.handle_key_event(_key_event(KEY_1))
	check("ReasonCard.attach_burn_profiles mounts picker and forwards burn_profile_selected signal",
		rcard.burn_picker != null and rcard.burn_picker.visible and rc_key_ok
		and forwarded.size() == 1 and forwarded[0].kind == "conserve_mass")

	rcard.attach_burn_profiles([])
	await process_frame
	check("ReasonCard.attach_burn_profiles([]) hides picker, restores MIN_SIZE, and keeps audit clean",
		not rcard.burn_picker.visible and rcard.custom_minimum_size == ReasonCard.MIN_SIZE
		and DisplayBinding.audit(rcard).is_empty())

	print("strategy-decisions-ui: %d passed, %d failures" % [passes, failures])
	quit(1 if failures > 0 else 0)
