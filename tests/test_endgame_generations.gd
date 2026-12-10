extends SceneTree
## Wave 10 Slice 5 (W10-4): Headless Godot gate for SpireEndgamePanel, Generational
## Succession (0 -> 40 -> 75 -> 105 ship yr), Curriculum Imprint, Earth 100k-yr Fate,
## D-68 Sealing vs Unsealing, Chronicle Persistence, and TitleScreen Archived Chronicles.
## Run: make endgame-generations-test

var passes := 0
var failures := 0
var scratch := ProjectSettings.globalize_path("res://.godot/tmp/endgame_generations_ui")


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _initialize() -> void:
	_run.call_deferred()


func frames(n := 2) -> void:
	for _i in n:
		await process_frame


func fresh(name: String) -> String:
	var d := scratch.path_join(name)
	OS.execute("/bin/rm", PackedStringArray(["-rf", d]))
	DirAccess.make_dir_recursive_absolute(d)
	return d


func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


func _collect_visible_copy(node: Node) -> String:
	var chunks: Array[String] = []
	for l in node.find_children("*", "Label", true, false):
		var lbl := l as Label
		if lbl != null and lbl.is_visible_in_tree() and not lbl.text.is_empty():
			chunks.append(lbl.text)
	for b in node.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn != null and btn.is_visible_in_tree() and not btn.text.is_empty():
			chunks.append(btn.text)
	return "\n".join(chunks)


func _sample_chronicle(
	seed_val: int,
	tau_yr: float,
	era_id: String,
	era_label: String,
	curriculum_label: String,
	trait_str: String,
	earth_outcome_id: String,
	earth_outcome_label: String,
	earth_readiness: float,
	include_murdered_founder: bool
) -> Dictionary:
	var memorials: Array = []
	if include_murdered_founder:
		memorials.append({
			"voice_id": "voice_tomas_lindholm",
			"name": "Tomas Lindholm",
			"guild": "engineers",
			"cohort_rank": "founder",
			"year_tau": 18,
			"was_murdered": true,
			"epitaph": "Recorded in the Commons Memorial Ledger (Ship Yr 18): lost in civic violence. Never erased.",
		})
	if tau_yr >= 58.0:
		memorials.append({
			"voice_id": "voice_marta_okonkwo",
			"name": "Marta Okonkwo",
			"guild": "gardeners",
			"cohort_rank": "founder",
			"year_tau": 59,
			"was_murdered": false,
			"epitaph": "Departure Founder who passed peacefully into the Commons Memorial Grove in Ship Yr 59.",
		})
	var roster: Array = []
	if tau_yr < 28.0:
		roster.append({
			"id": "voice_marta_okonkwo",
			"name": "Marta Okonkwo",
			"guild": "gardeners",
			"cohort_rank": "founder",
			"standing": "active_lead",
			"age_ship_yr": 36 + int(tau_yr),
			"specialty_trait": "Departure Agronomist (steward)",
			"philosophical_leaning": "Departure Charter & Earth-Born Witness",
			"curriculum_imprint": "Pre-Departure Sol Training",
			"lineage_note": "Departure Founder holding active guild chair.",
		})
		roster.append({
			"id": "voice_ines_carvalho",
			"name": "Ines Carvalho",
			"guild": "gardeners",
			"cohort_rank": "ship_born",
			"standing": "apprentice",
			"age_ship_yr": 15,
			"specialty_trait": trait_str,
			"philosophical_leaning": "Town School Apprentice",
			"curriculum_imprint": curriculum_label,
			"lineage_note": "First Ship-Born apprentice studying under Departure Founders.",
		})
	elif tau_yr < 58.0:
		roster.append({
			"id": "voice_marta_okonkwo",
			"name": "Marta Okonkwo",
			"guild": "gardeners",
			"cohort_rank": "founder",
			"standing": "elder_mentor",
			"age_ship_yr": 76,
			"specialty_trait": "Departure Agronomist (steward)",
			"philosophical_leaning": "Elder Mentor · Passing the Departure Charter",
			"curriculum_imprint": "Pre-Departure Sol Training",
			"lineage_note": "Founding Elder mentoring Ship-Born guild successors.",
		})
		roster.append({
			"id": "voice_ines_carvalho",
			"name": "Ines Carvalho",
			"guild": "gardeners",
			"cohort_rank": "ship_born",
			"standing": "active_lead",
			"age_ship_yr": 46,
			"specialty_trait": trait_str,
			"philosophical_leaning": "Shaped by %s" % curriculum_label,
			"curriculum_imprint": curriculum_label,
			"lineage_note": "First Ship-Born cohort leading guild operations.",
		})
	elif tau_yr < 88.0:
		roster.append({
			"id": "voice_ines_carvalho",
			"name": "Ines Carvalho",
			"guild": "gardeners",
			"cohort_rank": "ship_born",
			"standing": "elder_mentor",
			"age_ship_yr": 81,
			"specialty_trait": trait_str,
			"philosophical_leaning": "Ship-Born Elder",
			"curriculum_imprint": curriculum_label,
			"lineage_note": "Ship-Born Elder guiding Ship-Native officers.",
		})
		roster.append({
			"id": "voice_nadia_voronova",
			"name": "Nadia Voronova",
			"guild": "linguists",
			"cohort_rank": "ship_native",
			"standing": "active_lead",
			"age_ship_yr": 45,
			"specialty_trait": trait_str,
			"philosophical_leaning": "Shaped by %s" % curriculum_label,
			"curriculum_imprint": curriculum_label,
			"lineage_note": "Ship-Native lead officer who has known only the Bubble and the stars.",
		})
	else:
		roster.append({
			"id": "voice_nadia_voronova",
			"name": "Nadia Voronova",
			"guild": "linguists",
			"cohort_rank": "ship_native",
			"standing": "elder_mentor",
			"age_ship_yr": 79,
			"specialty_trait": trait_str,
			"philosophical_leaning": "Ship-Native Elder",
			"curriculum_imprint": curriculum_label,
			"lineage_note": "Ship-Native Elder mentoring the centennial Deep-Time custodians.",
		})
		roster.append({
			"id": "dt_nav_3",
			"name": "Linnea Osei",
			"guild": "navigators",
			"cohort_rank": "deep_time",
			"standing": "active_lead",
			"age_ship_yr": 45,
			"specialty_trait": trait_str,
			"philosophical_leaning": "Centennial Watch · %s" % curriculum_label,
			"curriculum_imprint": curriculum_label,
			"lineage_note": "Third-generation Deep-Time custodian of the centennial star chart.",
		})
	return {
		"schema": "voyage_chronicle/1",
		"seed": seed_val,
		"mode_tag": "select",
		"tau_yr": tau_yr,
		"earth_yr": 100000.0,
		"eligibility": {
			"eligible": true,
			"trigger_reason": "spire_resonance_convergence",
			"spire_convergence_pct": 100.0,
			"has_third_compute_slot": true,
			"contacts_completed": 3,
		},
		"spire_convergence": {
			"headline": "Spire Convergence · The Basalt Spine Opens Its Ledger",
			"summary": "Counter-rotating aurorae lock along the dark spine as the Archive reconciles its local 3,000 ly census.",
			"draw_index_n": 19,
			"expected_one_in_n": 26.73,
			"acceptance_prob": 0.0374,
			"luck_over_median_dex": 0.24,
			"luck_over_mean_dex": -0.11,
			"expected_found_3000ly": 14.2,
			"expected_ended_3000ly": 48.5,
			"expected_late_3000ly": 1.12,
		},
		"generational_lineage": {
			"era_id": era_id,
			"era_label": era_label,
			"era_summary": "Generational continuity across ship proper time.",
			"primary_curriculum": curriculum_label.to_lower().replace(" ", "_"),
			"primary_curriculum_label": curriculum_label,
			"minor_curriculum": "closed_loop_ecology",
			"minor_curriculum_label": "Closed-Loop Ecology",
			"founder_active_count": 1 if tau_yr < 58.0 else 0,
			"ship_born_active_count": 1 if tau_yr < 88.0 else 0,
			"ship_native_active_count": 1 if tau_yr >= 58.0 else 0,
			"deep_time_active_count": 1 if tau_yr >= 88.0 else 0,
			"memorial_count": memorials.size(),
			"murdered_memorial_count": 1 if include_murdered_founder else 0,
			"active_roster": roster,
			"memorial_grove": memorials,
		},
		"earth_fate": {
			"outcome_id": earth_outcome_id,
			"outcome_label": earth_outcome_label,
			"earth_yr": 100000.0,
			"approach_progress": 1.0,
			"remaining_distance_ly": 0.0,
			"encounter_phase": "perihelion_passage",
			"finalized": true,
			"raw_readiness": earth_readiness,
			"effective_readiness": earth_readiness,
			"beamed_blueprints_count": 2,
			"rogue_leak_count": 0,
			"summary": "Sol's encounter with the 10 M_sun rogue black hole resolves cleanly along the beamed physics record.",
		},
		"galaxy_epilogue": {
			"posture_tag": "relay_league_network",
			"headline": "Interstellar Relay Leagues Active",
			"summary": "Measured correspondence linked neighbouring worlds into cooperative optical relays.",
			"contacts_completed": 3,
			"league_count": 2,
			"relay_beams_to_sol": 3,
			"wars_triggered": 0,
			"induced_ecocides": 0,
			"silent_worlds_count": 1,
		},
		"archived_dispatches_count": 5,
	}


func _run() -> void:
	await test_d68_sealing_and_unsealing()
	await test_generational_succession_and_curriculum()
	await test_chronicle_persistence_and_ailang_json()
	await test_title_screen_archived_chronicles()
	print("endgame-generations: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_d68_sealing_and_unsealing() -> void:
	var cdir := fresh("d68_chronicles")
	var edir := fresh("d68_events")
	var panel := SpireEndgamePanel.new({"chronicles_dir": cdir, "event_library_dir": edir})
	root.add_child(panel)
	await frames()

	var ch := _sample_chronicle(
		424242, 75.0, "era_ship_native", "Ship-Native Ascendancy (58-88 Ship Yr)",
		"Xenolinguistics & Philosophy", "Lincos Bridge Envoy",
		"earth_orbital_deflection", "Sol Orbital Deflection & Shepherded Habitats", 0.48, true
	)

	# D-68 Sealed before climax: must refuse unseal, hide cosmic draw numbers, and refuse sealing.
	var ok_before := panel.set_climax_state(ch, false)
	await frames()
	var sealed_copy := _collect_visible_copy(panel)
	check("D-68 sealed before climax refuses unsealing and shows sealed banner",
		not ok_before and not panel.is_unsealed() and panel.sealed_banner.visible and not panel.tab_bar.visible)
	check("D-68 sealed before climax leaks zero cosmic draw numbers (#19 / 26.73 / +0.24 dex)",
		not sealed_copy.contains("#19") and not sealed_copy.contains("26.73") and not sealed_copy.contains("+0.24"))
	check("D-68 sealed before climax refuses chronicle writing",
		panel.seal_voyage_chronicle() == "")
	check("ArchivePresenceView starts in the_spire aurora state",
		panel.presence_view != null and panel.presence_view.presence_state == "the_spire")

	# Unseal at climax.
	var ok_after := panel.set_climax_state(ch, true)
	await frames()
	check("Spire climax unseals panel and exposes all 4 tabs",
		ok_after and panel.is_unsealed() and not panel.sealed_banner.visible and panel.tab_bar.visible and panel.tab_buttons.size() == 4)
	check("Tab 1 displays unsealed Spire cosmic draw (#19, 1 in 26.73, +0.24 dex)",
		panel.conv_draw_value.text == "#19"
		and panel.conv_one_in_n_value.text == "1 in 26.73"
		and panel.conv_dex_value.text == "+0.24 dex")

	# Check voice cleanliness across all 4 tabs.
	var clean_all := true
	for tid in ["convergence", "generations", "epilogue", "seal"]:
		panel.select_tab(tid)
		await frames(1)
		if not SpireEndgamePanel.is_in_world_clean(_collect_visible_copy(panel)):
			clean_all = false
	check("All 4 SpireEndgamePanel tabs pass D-67/D-68 in-world voice check", clean_all)

	panel.queue_free()
	await frames()


func test_generational_succession_and_curriculum() -> void:
	var cdir := fresh("gen_chronicles")
	var panel := SpireEndgamePanel.new({"chronicles_dir": cdir})
	root.add_child(panel)
	await frames()

	var eras := [
		[0.0, "era_founders", "Founders' Watch (0-28 Ship Yr)", "Earth Heritage", "Terran Biome Steward"],
		[40.0, "era_first_handoff", "First Hand-Off (28-58 Ship Yr)", "Closed-Loop Ecology", "Mycelial Loop Architect"],
		[75.0, "era_ship_native", "Ship-Native Ascendancy (58-88 Ship Yr)", "Xenolinguistics & Philosophy", "Lincos Bridge Envoy"],
		[105.0, "era_centennial", "Centennial Custodians (88-120+ Ship Yr)", "Relativistic & Spire Science", "Spire Lattice Resonance Engineer"],
	]
	for spec: Array in eras:
		var ch := _sample_chronicle(
			500 + int(spec[0]), float(spec[0]), str(spec[1]), str(spec[2]), str(spec[3]), str(spec[4]),
			"earth_scattered_arks", "Scattered Outer-Belt Arks", 0.31, true
		)
		panel.set_climax_state(ch, true)
		panel.select_tab("generations")
		await frames()
		var copy := _collect_visible_copy(panel)
		check("Generational era tau=%.0f renders %s with trait %s and retains murdered founder in Memorial Grove" % [float(spec[0]), str(spec[2]), str(spec[4])],
			panel.gen_era_title.text == str(spec[2])
			and copy.contains(str(spec[4]))
			and copy.contains("Tomas Lindholm")
			and copy.contains("Never erased"))

	# Verify Earth Long Silence renders plainly on Tab 3.
	var silent_ch := _sample_chronicle(
		601, 102.0, "era_centennial", "Centennial Custodians (88-120+ Ship Yr)",
		"Earth Heritage", "Terran Biome Steward",
		"earth_long_silence", "The Long Silence Across Sol", 0.12, false
	)
	panel.set_climax_state(silent_ch, true)
	panel.select_tab("epilogue")
	await frames()
	check("Tab 3 renders Earth 100,000-yr outcome and Galaxy Epilogue cleanly",
		panel.earth_outcome_title.text == "The Long Silence Across Sol"
		and panel.galaxy_outcome_title.text == "Interstellar Relay Leagues Active"
		and SpireEndgamePanel.is_in_world_clean(_collect_visible_copy(panel)))

	panel.queue_free()
	await frames()


func test_chronicle_persistence_and_ailang_json() -> void:
	var cdir := fresh("persist_chronicles")
	var edir := fresh("persist_events")
	# Populate mock user://event_library/custom_events.json with 3 archived dispatches.
	var ef := FileAccess.open(edir.path_join("custom_events.json"), FileAccess.WRITE)
	ef.store_string('{"schema":"voyage_event_library/1","events":[{"id":"e1"},{"id":"e2"},{"id":"e3"}]}')
	ef.close()
	check("count_archived_dispatches reads event_library custom_events.json (3)",
		SpireEndgamePanel.count_archived_dispatches(edir) == 3)

	var panel := SpireEndgamePanel.new({"chronicles_dir": cdir, "event_library_dir": edir})
	root.add_child(panel)
	await frames()

	# If mk/endgame-generations.mk emitted a live AILANG sample JSON, ingest it directly!
	var ailang_sample := ProjectSettings.globalize_path("res://.godot/tmp/endgame-generations/sample-chronicle.json")
	var loaded_from_ailang := false
	if FileAccess.file_exists(ailang_sample):
		var raw := FileAccess.get_file_as_string(ailang_sample)
		loaded_from_ailang = panel.apply_chronicle_json(raw, true)
		check("apply_chronicle_json ingests live AILANG voyage_chronicle/1 JSON cleanly",
			loaded_from_ailang
			and panel.is_unsealed()
			and int(panel.get_chronicle().get("seed", 0)) == 424242
			and panel.conv_one_in_n_value.text.begins_with("1 in 2"))
	if not loaded_from_ailang:
		var fallback := _sample_chronicle(
			424242, 105.0, "era_centennial", "Centennial Custodians (88-120+ Ship Yr)",
			"Relativistic & Spire Science", "Spire Lattice Resonance Engineer",
			"earth_orbital_deflection", "Sol Orbital Deflection & Shepherded Habitats", 0.48, true
		)
		panel.set_climax_state(fallback, true)

	var sealed_events := []
	var continued := []
	var returned := []
	panel.chronicle_sealed.connect(func(p: String, _d: Dictionary) -> void: sealed_events.append(p))
	panel.continue_voyage_requested.connect(func() -> void: continued.append(true))
	panel.return_to_title_requested.connect(func() -> void: returned.append(true))

	panel.select_tab("seal")
	await frames()
	panel.seal_button.pressed.emit()
	await frames()
	var expected_path := cdir.path_join("chronicle_424242.json")
	check("Seal Voyage Chronicle persists chronicle_424242.json and emits chronicle_sealed",
		FileAccess.file_exists(expected_path)
		and sealed_events.size() == 1
		and panel.last_sealed_path == expected_path
		and panel.seal_status_label.visible)

	var listed := SpireEndgamePanel.list_archived_chronicles(cdir)
	check("list_archived_chronicles reloads sealed voyage_chronicle/1 JSON",
		listed.size() == 1
		and str(listed[0].get("schema", "")) == "voyage_chronicle/1"
		and int(listed[0].get("seed", 0)) == 424242)

	panel.continue_button.pressed.emit()
	check("Continue Open Voyage emits continue_voyage_requested and hides panel",
		continued.size() == 1 and not panel.visible)
	panel.visible = true
	panel.seal_and_return_button.pressed.emit()
	check("Seal Chronicle & Return to Title emits return_to_title_requested",
		returned.size() == 1)

	panel.queue_free()
	await frames()


func test_title_screen_archived_chronicles() -> void:
	var sdir := fresh("title_settings")
	var empty_cdir := fresh("title_chronicles_empty")
	var filled_cdir := fresh("title_chronicles_filled")

	# 1. Empty chronicles_dir: badge stays hidden and all 6 buttons + Wave 9 selectors stay intact.
	var t_empty := TitleScreen.new({"sky": false, "settings_dir": sdir, "chronicles_dir": empty_cdir})
	root.add_child(t_empty)
	await frames()
	check("TitleScreen preserves all 6 original button keys with empty chronicles_dir",
		t_empty.buttons.keys() == ["ship", "guided", "map", "settings", "credits", "quit"])
	check("TitleScreen preserves Wave 9 cosmos & opening selectors",
		t_empty.cosmos_buttons.has("select") and t_empty.cosmos_buttons.has("pure")
		and t_empty.opening_buttons.has("emergence") and t_empty.opening_buttons.has("direct"))
	check("TitleScreen hides Archived Chronicles badge when 0 chronicles exist",
		not t_empty.chronicles_badge.visible and t_empty.archived_chronicles.is_empty())
	t_empty.queue_free()
	await frames()

	# 2. Seal a chronicle into filled_cdir, then boot TitleScreen.
	var sealer := SpireEndgamePanel.new({"chronicles_dir": filled_cdir})
	root.add_child(sealer)
	sealer.set_climax_state(_sample_chronicle(
		9001, 105.0, "era_centennial", "Centennial Custodians (88-120+ Ship Yr)",
		"Closed-Loop Ecology", "Mycelial Loop Architect",
		"earth_orbital_deflection", "Sol Orbital Deflection & Shepherded Habitats", 0.51, true
	), true)
	var sealed_p := sealer.seal_voyage_chronicle()
	sealer.queue_free()
	await frames()
	check("Pre-test chronicle sealed for TitleScreen drawer check", not sealed_p.is_empty())

	var t := TitleScreen.new({"sky": false, "settings_dir": sdir, "chronicles_dir": filled_cdir})
	root.add_child(t)
	await frames()
	check("TitleScreen preserves all 6 original button keys when chronicles exist",
		t.buttons.keys() == ["ship", "guided", "map", "settings", "credits", "quit"])
	check("TitleScreen displays Archived Chronicles (1) badge when sealed chronicle exists",
		t.chronicles_badge.visible
		and t.archived_chronicles.size() == 1
		and t.chronicles_pill_button.text == "Archived Chronicles (1)")

	# Clicking Archived Chronicles pill opens the drawer with chronicle details.
	t.chronicles_pill_button.pressed.emit()
	await frames()
	var drawer_copy := _collect_visible_copy(t.chronicles_panel)
	check("Archived Chronicles pill opens HUDSheet drawer showing Seed 9001, Earth fate, and Spire draw",
		t.chronicles_panel.visible
		and t.panel_open()
		and not t.menu.visible
		and drawer_copy.contains("Voyage Seed 9001")
		and drawer_copy.contains("Sol Orbital Deflection")
		and drawer_copy.contains("Spire Draw #19"))

	# Esc closes the drawer and restores menu + badge.
	root.push_input(key(KEY_ESCAPE))
	await frames()
	check("Esc closes Archived Chronicles drawer and restores menu & badge",
		not t.chronicles_panel.visible and not t.panel_open() and t.menu.visible and t.chronicles_badge.visible)

	# Opening Settings hides badge, closing Settings restores badge.
	t.buttons["settings"].pressed.emit()
	await frames()
	check("Opening Settings hides Archived Chronicles badge cleanly", not t.chronicles_badge.visible)
	t.close_panels()
	await frames()
	check("Closing Settings restores Archived Chronicles badge cleanly", t.chronicles_badge.visible)

	t.queue_free()
	await frames()
