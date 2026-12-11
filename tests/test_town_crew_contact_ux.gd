extends SceneTree
## Wave 9 Slice 4 (W9-4) Headless Godot UX Gate:
##   1. TownCouncilPanel: visual-first 3-step Town Cards (default "1. Town School" with 4 concise cards,
##      sliders & locked blueprints collapsed by default, >= 35% 3D Commons viewport open, clean step switches).
##   2. CrewDecisionCards + CrewConsole: plain-English Situation Cards with real Crew Portraits & 1-click
##      "Assign <First Name>" buttons when enable_decisions_default() is called, emitting legal crew intents
##      while keeping CrewConsole.new() defaulting to "roster" untouched.
##   3. ContactConsole: context-aware Earth-Orbit Standby Card by default (has_active_alien_target == false,
##      "Sweep Sky" / "Star Chart" next-step buttons, 5-pane console collapsed), transitioning cleanly into
##      guided 1-step-at-a-time orbital contact (Biosphere -> PreTech -> Step 1 Decode -> Step 2 Compose).
##   4. D-67 / D-68 clean in-world voice across all visible labels and buttons.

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


func _collect_visible_text(node: Node) -> Array[String]:
	var out: Array[String] = []
	if node is CanvasItem and not (node as CanvasItem).visible:
		return out
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for child in node.get_children():
		out.append_array(_collect_visible_text(child))
	return out


func _has_forbidden_words(texts: Array[String]) -> Array[String]:
	var forbidden := ["game", "gameplay", "player", "tutorial", "simulation", "placeholder", "anthropic", "selection", "multiverse", "luck"]
	var rx_map := {}
	for w: String in forbidden:
		rx_map[w] = RegEx.create_from_string("\\b" + w + "\\b")
	var hits: Array[String] = []
	for t: String in texts:
		var low := t.to_lower()
		for w: String in forbidden:
			if (rx_map[w] as RegEx).search(low) != null:
				hits.append("%s in '%s'" % [w, t])
	return hits


func _max_visible_label_len(node: Node) -> int:
	var best := 0
	if node is CanvasItem and not (node as CanvasItem).visible:
		return 0
	if node is Label:
		var t := (node as Label).text
		best = maxi(best, t.length())
	for child in node.get_children():
		best = maxi(best, _max_visible_label_len(child))
	return best


func _has_multiline_visible_label(node: Node) -> bool:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return false
	if node is Label and (node as Label).text.contains("\n"):
		return true
	for child in node.get_children():
		if _has_multiline_visible_label(child):
			return true
	return false


func _run() -> void:
	await test_town_3_step_visual_cards()
	await test_crew_situation_assignment_cards()
	await test_contact_context_aware_steps()
	print("town-crew-contact-ux: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_town_3_step_visual_cards() -> void:
	var town := TownCouncilPanel.new()
	root.add_child(town)
	await process_frame
	town.open_panel()
	await process_frame

	check("Town opens cleanly on Step 1 (Town School) with >= 50%% 3D Commons viewport open (%.2f)" % town.viewport_open_fraction(),
		town.active_mode == "school"
		and (town.mode_containers["school"] as Control).visible
		and not (town.mode_containers["families"] as Control).visible
		and not (town.mode_containers["upgrades"] as Control).visible
		and town.viewport_open_fraction() >= 0.50)

	check("Town header displays compact citizen count, calm mood badge, Earth link, and 4 resource ProgressBars",
		town.pop_label.text.contains("1,000 Citizens")
		and town.mood_badge.text.contains("Town Mood: Calm")
		and town.earth_link_label.text.contains("Earth Link")
		and town.resource_bars.size() == 4)

	check("Step 1 Town School shows 4 concise choice cards with Select Focus / Active buttons",
		town.curriculum_cards.size() == 4
		and (town.curriculum_buttons["earth_heritage"] as Button).text.contains("Active")
		and (town.curriculum_buttons["closed_loop_ecology"] as Button).text == "Select Focus")

	# W14 Slice E: Visuals-over-text tooltips, concise labels, and 720 px laptop height fit.
	var all_school_tips_rich := true
	var all_school_labels_concise := true
	for cid: String in town.curriculum_cards:
		var card := town.curriculum_cards[cid] as Control
		var btn := town.curriculum_buttons[cid] as Button
		if card.tooltip_text.length() < 60 or btn.tooltip_text.length() < 60:
			all_school_tips_rich = false
		if _has_multiline_visible_label(card) or _max_visible_label_len(card) > 64:
			all_school_labels_concise = false
	var school_step := town.mode_containers["school"] as Control
	var school_fit_ok := (town.workspace_panel.anchor_bottom * 720.0) <= 720.0 and school_step.get_combined_minimum_size().y <= 540.0
	check("School cards move detailed internal/external/risk prose into rich tooltips while visible labels stay concise",
		all_school_tips_rich and all_school_labels_concise and town.curriculum_note.tooltip_text.length() >= 30)
	check("TownCouncilPanel Step 1 fits cleanly within 720 px laptop viewport height (step min_y=%.0f)" % school_step.get_combined_minimum_size().y,
		school_fit_ok)

	# Sliders and locked blueprints are collapsed by default (zero text walls).
	check("Town hides advanced bed sliders, civic voice tables, and locked schematics by default",
		not town.advanced_beds_box.visible
		and not town.civic_details_box.visible
		and not town.locked_blueprints_box.visible)

	# Clicking curriculum switches active badge immediately.
	(town.curriculum_buttons["xenolinguistics_philosophy"] as Button).pressed.emit()
	check("Clicking Alien Languages & Thought card switches active focus immediately",
		town.primary_curriculum == "xenolinguistics_philosophy"
		and (town.curriculum_buttons["xenolinguistics_philosophy"] as Button).text.contains("Active"))

	# Step 2: Families & Gardens.
	(town.mode_buttons["families"] as Button).pressed.emit()
	check("Step 2 Families & Gardens shows 3 clear presets + Hold Commons Festival while keeping sliders collapsed",
		town.active_mode == "families"
		and (town.mode_containers["families"] as Control).visible
		and not (town.mode_containers["school"] as Control).visible
		and (town.birth_buttons["encourage"] as Button).text == "Grow Families"
		and (town.birth_buttons["hold"] as Button).text == "Steady Balance"
		and (town.birth_buttons["restrict"] as Button).text == "Conserve Reserves"
		and (town.ritual_buttons["founding_day"] as Button).text == "Hold Commons Festival"
		and not town.advanced_beds_box.visible)
	check("Step 2 growth buttons expose rich tooltips and visual town cohesion ProgressBar",
		(town.birth_buttons["encourage"] as Button).tooltip_text.length() >= 50
		and (town.birth_buttons["hold"] as Button).tooltip_text.length() >= 50
		and (town.birth_buttons["restrict"] as Button).tooltip_text.length() >= 50
		and town.cohesion_bar is ProgressBar
		and town.cohesion_bar.value > 0.0
		and town.escalation_banner.tooltip_text.length() >= 30)

	town.advanced_beds_toggle.pressed.emit()
	check("Expanding Advanced bed ratios reveals the 4 biodome sliders on demand",
		town.advanced_beds_box.visible and town.bed_sliders.size() == 4)

	# Step 3: Build Upgrades.
	(town.mode_buttons["upgrades"] as Button).pressed.emit()
	check("Step 3 Build Upgrades shows ready-to-build upgrade cards first and collapses locked schematics",
		town.active_mode == "upgrades"
		and (town.mode_containers["upgrades"] as Control).visible
		and town.ready_blueprint_count() > 0
		and town.ready_blueprints_box.get_child_count() == town.ready_blueprint_count()
		and not town.locked_blueprints_box.visible
		and town.locked_blueprints_box.get_child_count() > 0)
	var first_bp_card := town.ready_blueprints_box.get_child(0) as Control
	var bp_bars := first_bp_card.find_children("*", "ProgressBar", true, false)
	check("Upgrade blueprint cards use concise visual tags + readiness ProgressBar + rich 0.0 kg tooltips",
		first_bp_card.tooltip_text.contains("0.0 kg")
		and first_bp_card.tooltip_text.length() >= 60
		and not _has_multiline_visible_label(first_bp_card)
		and _max_visible_label_len(first_bp_card) <= 64
		and bp_bars.size() >= 1)

	var town_hits := _has_forbidden_words(_collect_visible_text(town))
	check("TownCouncilPanel visible copy has zero forbidden D-67/D-68 words %s" % [town_hits], town_hits.is_empty())

	town.queue_free()
	await process_frame


func test_crew_situation_assignment_cards() -> void:
	var board_crew: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/crew/console_v2/board.json"))
	var mixed_crew: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/crew/console_v2/mixed.json"))

	# 1. Default CrewConsole.new() MUST stay on "roster" so legacy tests pass untouched.
	var default_cc := CrewConsole.new()
	root.add_child(default_cc)
	default_cc.show_crew(board_crew)
	check("CrewConsole.new() keeps active_view == 'roster' by default and exposes Situations & Assignments tab",
		default_cc.active_view == "roster"
		and default_cc.decision_cards == null
		and default_cc.find_child("Tab_Decisions", true, false) != null)
	default_cc.queue_free()

	# 2. enable_decisions_default() displays plain-English Situation Cards with Crew Portrait Assignment buttons.
	var cc := CrewConsole.new()
	root.add_child(cc)
	cc.enable_decisions_default()
	cc.show_crew(board_crew)
	await process_frame

	check("enable_decisions_default() opens Situations & Assignments view with 1-3 Situation Cards",
		cc.active_view == "decisions"
		and cc.decision_cards != null
		and cc.decision_cards.situation_cards.size() >= 1
		and cc.decision_cards.situation_cards.size() <= 3)

	var first_sit: Dictionary = cc.decision_cards.get_situations()[0]
	var sid: String = str(first_sit.id)
	var first_cand_id: String = str(first_sit.candidates[0].id)
	var assign_btn: Button = cc.decision_cards.assign_buttons.get("%s:%s" % [sid, first_cand_id]) as Button
	var portrait := cc.decision_cards.find_child("Portrait_%s_%s" % [sid, first_cand_id], true, false) as TextureRect
	var morale_bar := cc.decision_cards.find_child("MoraleBar_%s_%s" % [sid, first_cand_id], true, false) as ProgressBar
	var fatigue_bar := cc.decision_cards.find_child("FatigueBar_%s_%s" % [sid, first_cand_id], true, false) as ProgressBar
	var first_sit_card := cc.decision_cards.situation_cards[0] as Control
	var first_cand_card := cc.decision_cards.find_child("Candidate_%s_%s" % [sid, first_cand_id], true, false) as Control
	check("Situation Card shows real Crew Portrait texture and plain-English 'Assign <First Name>' button",
		assign_btn != null
		and assign_btn.text.begins_with("Assign ")
		and portrait != null
		and portrait.texture != null)
	check("Crew Situation & Candidate cards show visual Morale/Fatigue meters, rich tooltips, and concise labels fitting 720 px",
		morale_bar != null and fatigue_bar != null
		and first_sit_card.tooltip_text.length() >= 40
		and first_cand_card != null and first_cand_card.tooltip_text.length() >= 60
		and assign_btn.tooltip_text.length() >= 60
		and not _has_multiline_visible_label(cc.decision_cards)
		and _max_visible_label_len(cc.decision_cards) <= 64
		and cc.decision_cards.get_combined_minimum_size().y <= 700.0)

	var all_texts := _collect_visible_text(cc.decision_cards)
	var has_raw_protocol := all_texts.any(func(t: String) -> bool: return t.contains("work_state") or t.contains("work_medic") or t.contains("tc0-"))
	check("Situation Cards show plain English with zero raw internal protocol strings", not has_raw_protocol)

	# Clicking Assign emits legal crew_core intent and immediately marks officer as Assigned — In Progress.
	var emitted_intents := []
	cc.intents.connect(func(list: Array) -> void: emitted_intents.append(list))
	var emitted_deltas := []
	cc.resource_impact_changed.connect(func(d: Dictionary) -> void: emitted_deltas.append(d))

	# Wave 15 Slice C: Live ShipResourceSummaryBar, UnresolvedRisk, Hold button, explicit Gain/Cost & personal scope.
	var summary_bar := cc.decision_cards.find_child("ShipResourceSummaryBar", true, false) as PanelContainer
	var summary_morale := cc.decision_cards.find_child("SummaryMoraleLabel", true, false) as Label
	var summary_morale_bar := cc.decision_cards.find_child("ShipMoraleBar", true, false) as ProgressBar
	var summary_biodome := cc.decision_cards.find_child("SummaryBiodomeLabel", true, false) as Label
	var summary_power := cc.decision_cards.find_child("SummaryPowerLabel", true, false) as Label
	var summary_trust := cc.decision_cards.find_child("SummaryTrustLabel", true, false) as Label
	var summary_compute := cc.decision_cards.find_child("SummaryComputeLabel", true, false) as Label
	var summary_officers := cc.decision_cards.find_child("SummaryOfficersLabel", true, false) as Label
	check("ShipResourceSummaryBar renders live ship-wide Morale, Biodome, Power, Trust, Compute, and Assigned baselines",
		summary_bar != null
		and summary_morale != null and summary_morale.text.contains("Ship-Wide Crew Morale: 58%")
		and summary_morale_bar != null and is_equal_approx(summary_morale_bar.value, 58.0)
		and summary_biodome != null and summary_biodome.text.contains("Biodome: 81%")
		and summary_power != null and summary_power.text.contains("Reactor Power: 88%")
		and summary_trust != null and summary_trust.text.contains("Town Trust: 60%")
		and summary_compute != null and summary_compute.text.contains("Free Compute: 2")
		and summary_officers != null and summary_officers.text.contains("0 / 5"))

	var all_cands_quantified := true
	for sit_d: Dictionary in cc.decision_cards.get_situations():
		var s_id := str(sit_d.get("id", ""))
		var risk_l := cc.decision_cards.find_child("UnresolvedRisk_" + s_id, true, false) as Label
		var hold_b := cc.decision_cards.find_child("Hold_" + s_id, true, false) as Button
		if risk_l == null or not risk_l.text.contains("If unassigned:") or hold_b == null:
			all_cands_quantified = false
		for c_raw in sit_d.get("candidates", []):
			var c_id := str((c_raw as Dictionary).get("id", ""))
			var g_l := cc.decision_cards.find_child("Gain_%s_%s" % [s_id, c_id], true, false) as Label
			var c_l := cc.decision_cards.find_child("Cost_%s_%s" % [s_id, c_id], true, false) as Label
			var m_l := cc.decision_cards.find_child("MoraleLabel_%s_%s" % [s_id, c_id], true, false) as Label
			var f_l := cc.decision_cards.find_child("FatigueLabel_%s_%s" % [s_id, c_id], true, false) as Label
			if g_l == null or not g_l.text.begins_with("▲ ") or c_l == null or not c_l.text.begins_with("▼ ") or m_l == null or not m_l.text.contains("Personal Morale") or f_l == null or not f_l.text.contains("Personal Fatigue"):
				all_cands_quantified = false
	var has_abbreviated_mor_fat := _collect_visible_text(cc.decision_cards).any(func(t: String) -> bool:
		return t == "Mor" or t == "Fat" or t.contains(" Mor ") or t.contains(" Fat ") or t.begins_with("Mor ") or t.begins_with("Fat "))
	check("Every situation exposes UnresolvedRisk + Hold button and every candidate shows ▲ Gain, ▼ Cost, and full Personal Morale/Fatigue (zero Mor/Fat abbreviations)",
		all_cands_quantified and not has_abbreviated_mor_fat)

	assign_btn.pressed.emit()
	await process_frame

	var status_lbl := cc.decision_cards.status_labels.get(sid) as Label
	var summary_morale_after := cc.decision_cards.find_child("SummaryMoraleLabel", true, false) as Label
	var summary_biodome_after := cc.decision_cards.find_child("SummaryBiodomeLabel", true, false) as Label
	var summary_officers_after := cc.decision_cards.find_child("SummaryOfficersLabel", true, false) as Label
	var proj_fat_lbl := cc.decision_cards.find_child("FatigueLabel_%s_%s" % [sid, first_cand_id], true, false) as Label
	check("Clicking Assign emits legal crew_core offer/ask intent and updates card to Assigned — In Progress",
		emitted_intents.size() == 1
		and (emitted_intents[0] as Array).size() >= 1
		and status_lbl != null
		and status_lbl.text.contains("Assigned — In Progress"))
	check("Assigning an officer updates ShipResourceSummaryBar deltas, officer projected fatigue, and emits resource_impact_changed",
		emitted_deltas.size() == 1
		and is_equal_approx(float((emitted_deltas[0] as Dictionary).get("biodome_pct", 0.0)), 6.0)
		and is_equal_approx(float((emitted_deltas[0] as Dictionary).get("ship_morale_pct", 0.0)), 4.0)
		and summary_morale_after != null and summary_morale_after.text.contains("62% (+4%)")
		and summary_biodome_after != null and summary_biodome_after.text.contains("87% (+6%)")
		and summary_officers_after != null and summary_officers_after.text.contains("1 / 5")
		and proj_fat_lbl != null and proj_fat_lbl.text.contains("→"))

	# 1-situation-per-officer exclusivity: medic also appears on founder_homesickness (sit[2]); reassigning pulls her off hydroponic_drift!
	var third_sit: Dictionary = cc.decision_cards.get_situations()[2]
	var sid3 := str(third_sit.id)
	var reassign_btn := cc.decision_cards.assign_buttons.get("%s:%s" % [sid3, first_cand_id]) as Button
	var busy_notice := cc.decision_cards.find_child("BusyNotice_%s_%s" % [sid3, first_cand_id], true, false) as Label
	check("Assigned officer shows Reassign warning notice and 'Reassign <First>' button on other situations",
		reassign_btn != null and reassign_btn.text.begins_with("Reassign ")
		and busy_notice != null and busy_notice.text.contains("reassigning pulls"))

	reassign_btn.pressed.emit()
	await process_frame
	var old_status := cc.decision_cards.status_labels.get(sid) as Label
	var new_status := cc.decision_cards.status_labels.get(sid3) as Label
	var summary_biodome_reassigned := cc.decision_cards.find_child("SummaryBiodomeLabel", true, false) as Label
	var summary_morale_reassigned := cc.decision_cards.find_child("SummaryMoraleLabel", true, false) as Label
	var summary_officers_reassigned := cc.decision_cards.find_child("SummaryOfficersLabel", true, false) as Label
	check("Reassigning the same officer to a second situation frees the previous situation and updates net resource deltas",
		old_status != null and old_status.text == "Awaiting Assignment"
		and new_status != null and new_status.text.contains("Assigned — In Progress")
		and summary_biodome_reassigned != null and summary_biodome_reassigned.text.contains("84% (+3%)")
		and summary_morale_reassigned != null and summary_morale_reassigned.text.contains("63% (+5%)")
		and summary_officers_reassigned != null and summary_officers_reassigned.text.contains("1 / 5")
		and cc.decision_cards.assignments.size() == 1
		and not cc.decision_cards.assignments.has(sid))

	# Clicking Hold (Save Power) on the active situation reclaims the officer and refunds deltas to baseline.
	var hold_btn3 := cc.decision_cards.find_child("Hold_" + sid3, true, false) as Button
	check("Hold (Save Power) button exists on active situation", hold_btn3 != null)
	if hold_btn3 != null:
		hold_btn3.pressed.emit()
		await process_frame
	var held_status3 := cc.decision_cards.status_labels.get(sid3) as Label
	var summary_officers_held := cc.decision_cards.find_child("SummaryOfficersLabel", true, false) as Label
	var summary_biodome_held := cc.decision_cards.find_child("SummaryBiodomeLabel", true, false) as Label
	check("Clicking Hold (Save Power) reclaims officer, marks situation Held, and restores resource baselines",
		held_status3 != null and held_status3.text.contains("Held")
		and cc.decision_cards.assignments.is_empty()
		and summary_officers_held != null and summary_officers_held.text.contains("0 / 5")
		and summary_biodome_held != null and summary_biodome_held.text == "🌱 Biodome: 81%")

	# Custom set_ship_baselines hydrates cleanly through CrewConsole.
	cc.set_ship_baselines({"biodome": 72.0, "power": 64.0, "trust": 77.0, "free_compute": 4})
	var custom_bio := cc.decision_cards.find_child("SummaryBiodomeLabel", true, false) as Label
	var custom_pow := cc.decision_cards.find_child("SummaryPowerLabel", true, false) as Label
	var custom_tr := cc.decision_cards.find_child("SummaryTrustLabel", true, false) as Label
	var custom_comp := cc.decision_cards.find_child("SummaryComputeLabel", true, false) as Label
	check("CrewConsole.set_ship_baselines updates ShipResourceSummaryBar live",
		custom_bio != null and custom_bio.text.contains("72%")
		and custom_pow != null and custom_pow.text.contains("64%")
		and custom_tr != null and custom_tr.text.contains("77%")
		and custom_comp != null and custom_comp.text.contains("4"))

	# Mixed crew with active concerns surfaces urgent Crew Priority situation at the top.
	cc.show_crew(mixed_crew)
	await process_frame
	var top_mixed: Dictionary = cc.decision_cards.get_situations()[0]
	check("Active crew concerns surface first as urgent plain-English Crew Priority situation",
		str(top_mixed.get("badge", "")) == "CREW PRIORITY" and str(top_mixed.get("title", "")).contains("Needs a Decision"))

	var crew_hits := _has_forbidden_words(_collect_visible_text(cc.decision_cards))
	check("CrewDecisionCards copy has zero forbidden D-67/D-68 words %s" % [crew_hits], crew_hits.is_empty())

	cc.queue_free()
	await process_frame


func test_contact_context_aware_steps() -> void:
	var contact := ContactConsole.new()
	root.add_child(contact)
	await process_frame
	contact.open_panel()
	await process_frame

	# 1. Default in Earth Orbit (has_active_alien_target == false): Standby Guide, 5-pane console collapsed.
	check("ContactConsole defaults to Earth-Orbit Standby (has_active_alien_target == false) with 5-pane console collapsed",
		not contact.has_active_alien_target
		and contact.standby_card.visible
		and not contact.guided_card.visible
		and not contact.details_container.visible
		and contact.viewport_open_fraction() >= 0.45)

	check("Earth-Orbit Standby displays clear title, Sol Laser Link pill, and Sweep Sky / Star Chart buttons",
		contact.standby_title_label.text.contains("Standing By in Earth Orbit")
		and contact.standby_earth_pill.text.contains("Sol Laser Link")
		and contact.sweep_sky_button.text.contains("Sweep Sky")
		and contact.star_chart_button.text.contains("Star Chart"))
	check("ContactConsole exposes visual Link/Lincos/Risk ProgressBars, 0.0 kg chip, rich standby tooltips, and concise labels",
		contact.signal_link_bar is ProgressBar
		and contact.lincos_meter_bar is ProgressBar
		and contact.perturbation_risk_bar is ProgressBar
		and contact.light_only_chip.text.contains("0.0 kg")
		and contact.light_only_chip.tooltip_text.contains("0.0 kg")
		and contact.standby_card.tooltip_text.length() >= 60
		and contact.standby_summary_label.tooltip_text.length() >= 60
		and not _has_multiline_visible_label(contact.standby_card)
		and _max_visible_label_len(contact.standby_card) <= 64
		and (contact.deck_panel.anchor_bottom * 720.0) <= 720.0)

	var nav_signals := []
	contact.sky_survey_requested.connect(func() -> void: nav_signals.append("sky"))
	contact.star_chart_requested.connect(func() -> void: nav_signals.append("chart"))
	contact.sweep_sky_button.pressed.emit()
	contact.star_chart_button.pressed.emit()
	check("Standby next-step buttons emit sky_survey_requested and star_chart_requested",
		nav_signals == ["sky", "chart"])

	# 2. Biosphere orbital target -> Step 1: Living Biosphere Below.
	contact.set_orbital_target({
		"star_id": "syn1:4,2,-1:bio01",
		"name": "Tau Ceti e",
		"distance_ly": 11.9,
		"orbital_regime": "biosphere",
	})
	check("Biosphere target opens Step 1 Living Biosphere card with Sequence Biochemistry CTA",
		contact.has_active_alien_target
		and not contact.standby_card.visible
		and contact.guided_card.visible
		and contact.guided_step_banner.text.contains("Living Biosphere Below")
		and contact.guided_biosphere_button.is_inside_tree()
		and contact.guided_biosphere_button.get_parent() != contact._guided_pool)

	# 3. PreTech orbital target -> Step 1: Pre-Industrial Culture Below.
	contact.set_orbital_target({
		"star_id": "syn1:9,12,-1:pre01",
		"name": "Cygni-Ridge Basin",
		"distance_ly": 84.2,
		"orbital_regime": "pretech",
	})
	check("PreTech target opens Step 1 Pre-Industrial Culture card with Observe Quietly vs Illuminate Primer",
		contact.guided_step_banner.text.contains("Pre-Industrial Culture Below")
		and contact.guided_witness_button.get_parent() != contact._guided_pool
		and contact.guided_reveal_button.get_parent() != contact._guided_pool)

	# 4. Technological target (< 65% confidence) -> Step 1 of 2 Decode -> advances to Step 2 of 2 Compose.
	contact.set_orbital_target({
		"star_id": "syn1:18,-4,2:7f9a31c2e4",
		"name": "Kepler-Field Relay 18",
		"distance_ly": 742.6,
		"orbital_regime": "technological",
		"translation_confidence": 45.0,
	})
	check("Technological target (< 65%%) opens Step 1 of 2 Decode Alien Mathematical Primer",
		contact.guided_step_banner.text.contains("Step 1 of 2: Decode Alien Mathematical Primer")
		and contact.guided_decode_button.get_parent() != contact._guided_pool)

	# Assign linguists twice (45 -> 57 -> 69 >= 65%) -> automatically transitions to Step 2 of 2!
	contact.guided_decode_button.pressed.emit()
	contact.guided_decode_button.pressed.emit()
	check("Decoding past 65%% advances automatically to Step 2 of 2: Channel Open — Choose Message & Speaker",
		contact.translation_confidence >= 65.0
		and contact.guided_step_banner.text.contains("Step 2 of 2: Channel Open")
		and contact.guided_transmit_button.get_parent() != contact._guided_pool
		and contact.guided_beam_sol_button.get_parent() != contact._guided_pool)

	# W14 Slice E: Guided & Compose payload cards use concise labels + rich tooltips.
	var payload_tips_ok := contact.payload_buttons.size() == 5
	for pid: String in contact.payload_buttons:
		var cb := contact.payload_buttons[pid] as CheckButton
		if cb.tooltip_text.length() < 40 or not cb.tooltip_text.contains("0.0 kg") or cb.text.length() > 48:
			payload_tips_ok = false
	check("Contact guided card & 5 light-only payload controls keep visible copy concise with rich 0.0 kg tooltips",
		payload_tips_ok
		and contact.guided_card.tooltip_text.length() >= 60
		and contact.guided_summary_label.tooltip_text.length() >= 60
		and not _has_multiline_visible_label(contact.guided_card)
		and _max_visible_label_len(contact.guided_card) <= 72)

	# Disclosure toggle expands/collapses Detailed 5-Pane Signal Console on demand.
	contact.details_toggle_button.pressed.emit()
	check("Detailed 5-Pane Signal Console toggle expands full 5-pane inspector on demand",
		contact.details_expanded and contact.details_container.visible)
	contact.details_toggle_button.pressed.emit()
	check("Detailed 5-Pane Signal Console toggle collapses cleanly again",
		not contact.details_expanded and not contact.details_container.visible)

	var contact_hits := _has_forbidden_words(_collect_visible_text(contact))
	check("ContactConsole visible copy has zero forbidden D-67/D-68 words %s" % [contact_hits], contact_hits.is_empty())

	contact.queue_free()
	await process_frame
