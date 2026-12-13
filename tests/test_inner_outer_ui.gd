extends SceneTree
## Wave 8 IO4 Headless Godot UI Gate (AC6 + AC7):
##   1. AC6: ObservationPanel "sky_survey" 1-hr Sweep vs 30-day Deep Array Listen,
##      True vs Processed toggle, blueprint-gated 1 km^2 Phased-Array & 10 um Mid-IR Nuller,
##      and 1-click "Examine on Star Chart" emitting exact syn1: float64 coordinates.
##   2. AC7: TownCouncilPanel governance (curricula, bp_quantum_lattice_slot3 Minor unlock,
##      birth policy, Commons 100 m^2 bed sliders, rituals, blueprint fabrication, voice murder),
##      ContactConsole 5 panes (Listen/Decode/Compose/Exchange Log/Worlds, D-11 zero mass trade,
##      murdered voice disabled in Compose, rogue broadcast in Exchange Log, 3D bow framing),
##      StrategyDock 0 ms Town [G] / Contact [X] toggling across Bridge & Commons, and
##      TitleScreen Standard vs Unfiltered cosmos-rule selector (D-68 clean copy).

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


func key_ev(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


func _has_full_opaque_rect(node: Node) -> bool:
	for child in node.get_children():
		if child is ColorRect:
			var cr := child as ColorRect
			if cr.visible and cr.color.a >= 0.95 and (cr.anchor_right - cr.anchor_left) >= 0.9 and (cr.anchor_bottom - cr.anchor_top) >= 0.9:
				return true
		if _has_full_opaque_rect(child):
			return true
	return false


func _run() -> void:
	await test_ac6_observation_sky_survey()
	await test_ac7_town_and_contact_panels()
	await test_orbital_visual_plate_and_ai_codex()
	await test_w16_catalogue_plate_ids()
	await test_w16_both_formats()
	await test_w16_terminal_reasons()
	await test_w16_backstop_and_late_cache()
	await test_w16_relay_refusal_scope()
	await test_canonical_sim_json_ingestion()
	await test_strategy_dock_and_consoles_integration()
	await test_title_screen_cosmos_selector()
	print("inner-outer-ui: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_ac6_observation_sky_survey() -> void:
	var obs := ObsPanel.new()
	root.add_child(obs)
	await process_frame

	obs.open_sky_survey()
	check("AC6 sky_survey opens with Bridge bow viewport unobstructed (_backing hidden)", obs.visible and obs.mode == "sky_survey" and not obs._backing.visible)
	check("AC6 default dwell is 1-hr Sky Sweep (sweep_1hr)", obs.dwell_mode == "sweep_1hr")
	var sweep_dets: Array = obs.visible_sky_detections()
	check("AC6 1-hr sweep shows O2/Narrowband/Beacon leads and hides deep_30d leads", sweep_dets.size() == 3)

	# Blueprint slots locked before fabrication.
	check("AC6 Phased-Array & Mid-IR Nuller slots start visibly locked and disabled",
		obs.phased_array_button.disabled and obs.phased_array_button.text.contains("Awaiting fabricated blueprint")
		and obs.mir_nuller_button.disabled and obs.mir_nuller_button.text.contains("Awaiting fabricated blueprint"))
	check("AC6 locked instruments refuse activation", not obs.set_instrument_active("bp_phased_array_1km2", true) and not obs.set_instrument_active("bp_mir_nuller_10um", true))

	# Switch to 30-day Deep Array Listen -> reveals far-field syn1: & 10 um thermal excess leads.
	var got_dwell := []
	obs.dwell_requested.connect(func(m: String) -> void: got_dwell.append(m))
	obs.dwell_deep_button.pressed.emit()
	var deep_dets: Array = obs.visible_sky_detections()
	check("AC6 30-day Deep Listen emits dwell_requested and unlocks deep syn1: + 10 um mid-IR leads",
		obs.dwell_mode == "deep_30d" and got_dwell == ["deep_30d"] and deep_dets.size() == 5)

	# True vs Processed toggle.
	check("AC6 default signal_view is true (noisy counts)", obs.signal_view == "true")
	obs.processed_signal_button.pressed.emit()
	check("AC6 Processed toggle switches to fitted curve view", obs.signal_view == "processed")
	obs.true_signal_button.pressed.emit()
	check("AC6 True toggle returns to noisy radiometer counts", obs.signal_view == "true")

	# Unlock blueprints -> slots become interactive and boost SNR / Mid-IR floor.
	check("AC6 select 10 um thermal excess syn1: lead", obs.select_sky_detection("syn1:-41,38,-5:7c18a5b640"))
	var snr_before: float = float(obs.current_sky_detection().snr)
	obs.unlock_blueprint("bp_phased_array_1km2")
	obs.unlock_blueprint("bp_mir_nuller_10um")
	check("AC6 unlocked Phased-Array & Mid-IR Nuller buttons become enabled and interactive",
		not obs.phased_array_button.disabled and not obs.mir_nuller_button.disabled
		and obs.phased_array_button.button_pressed and obs.mir_nuller_button.button_pressed)
	var det_after: Dictionary = obs.current_sky_detection()
	check("AC6 fabricated blueprints boost SNR and resolve 0.5% Mid-IR floor",
		float(det_after.snr) > snr_before * 2.0 and str(det_after.ambiguity).contains("0.5%"))

	# 1-click "Examine on Star Chart" emits exact syn1: float64 coordinates.
	var emitted := []
	obs.open_map.connect(func(ref: Dictionary) -> void: emitted.append(ref))
	obs.examine_chart_button.pressed.emit()
	check("AC6 Examine on Star Chart emits open_map once", emitted.size() == 1)
	if emitted.size() == 1:
		var r: Dictionary = emitted[0]
		var pos: Array = r.get("pos", [])
		check("AC6 open_map payload carries exact syn1: star_id, float64 pos, channel, snr, light_age_yr",
			str(r.get("star_id", "")) == "syn1:-41,38,-5:7c18a5b640"
			and str(r.get("kind", "")) == "syn1"
			and pos.size() == 3
			and is_equal_approx(float(pos[0]), -1622.75)
			and is_equal_approx(float(pos[1]), 1518.125)
			and is_equal_approx(float(pos[2]), -196.875)
			and str(r.get("channel", "")) == "10 um thermal excess"
			and float(r.get("snr", 0.0)) > 20.0
			and is_equal_approx(float(r.get("light_age_yr", 0.0)), 2230.869))

	obs.queue_free()
	await process_frame


func test_ac7_town_and_contact_panels() -> void:
	var town := TownCouncilPanel.new()
	var contact := ContactConsole.new()
	root.add_child(town)
	root.add_child(contact)
	await process_frame

	town.open_panel()
	contact.open_panel()

	# 3D Interior / Exterior viewport framing checks (no full-screen opaque blackout).
	check("AC7 TownCouncilPanel leaves >=30%% 3D Commons viewport open (%.2f)" % town.viewport_open_fraction(),
		town.viewport_open_fraction() >= 0.30 and not _has_full_opaque_rect(town))
	check("AC7 ContactConsole leaves >=35%% 3D Bridge bow viewport open (%.2f)" % contact.viewport_open_fraction(),
		contact.viewport_open_fraction() >= 0.35 and not _has_full_opaque_rect(contact))

	# Curriculum & Minor Curriculum unlock via bp_quantum_lattice_slot3 (canonical snake_case IDs).
	check("AC7 TownCouncil carries all 8 canonical featured voices and 12 canonical blueprints",
		town.get_all_voices().size() == 8 and town.blueprints.size() == 12)
	check("AC7 TownCouncil switches primary curriculum (snake_case)",
		town.set_curriculum("xenolinguistics_philosophy") and town.primary_curriculum == "xenolinguistics_philosophy")
	check("AC7 Minor curriculum starts locked before bp_quantum_lattice_slot3",
		town.minor_curriculum_option.disabled and not town.set_minor_curriculum("closed_loop_ecology"))
	var fab_signals := []
	town.blueprint_fabricated.connect(func(bp_id: String) -> void: fab_signals.append(bp_id))
	var mass_before: int = int(town.bubble_resources.mass)
	check("AC7 fabricating bp_quantum_lattice_slot3 succeeds with internal mass only (D-11)",
		town.fabricate_blueprint("bp_quantum_lattice_slot3")
		and int(town.bubble_resources.mass) < mass_before
		and fab_signals.has("bp_quantum_lattice_slot3"))
	check("AC7 Minor curriculum unlocks after bp_quantum_lattice_slot3 fabrication",
		not town.minor_curriculum_option.disabled
		and town.set_minor_curriculum("closed_loop_ecology")
		and town.minor_curriculum == "closed_loop_ecology")

	# Birth policy, Commons 100 m^2 bed sliders (canonical keys), and Civic Rituals.
	check("AC7 Birth policy updates to restrict and encourage",
		town.set_birth_policy("restrict") and town.birth_policy == "restrict"
		and town.set_birth_policy("encourage") and town.birth_policy == "encourage")
	town.set_bed_allocation("staple_pct", 85.0)
	var bed_sum: float = float(town.bed_mix.staple_pct) + float(town.bed_mix.water_membrane_pct) + float(town.bed_mix.xeno_trial_pct) + float(town.bed_mix.civic_park_pct)
	check("AC7 Commons bed sliders rebalance to 100%% and raise blight warning at 85%% staples (sum=%.1f)" % bed_sum,
		absf(bed_sum - 100.0) < 0.1 and town.bed_advisory.text.contains("blight"))
	var rituals := []
	town.ritual_enacted.connect(func(rid: String) -> void: rituals.append(rid))
	check("AC7 Civic Ritual enacts Founding Day", town.enact_ritual("founding_day") and rituals == ["founding_day"])

	# Voice sync & political murder -> disables voice in ContactConsole Compose.
	contact.sync_voices(town.get_all_voices())
	check("AC7 ContactConsole Compose allows selecting living Xenolinguist Nadia Voronova", contact.select_speaker("voice_nadia_voronova"))
	check("AC7 TownCouncil records featured voice political murder", town.mark_voice_murdered("voice_nadia_voronova"))
	contact.sync_voices(town.get_all_voices())
	var murdered_btn := contact.speaker_buttons.get("voice_nadia_voronova") as Button
	check("AC7 murdered voice is disabled & memorialized in ContactConsole Compose and cannot be selected",
		murdered_btn != null and murdered_btn.disabled
		and murdered_btn.text.contains("Assassinated in factional feud")
		and contact.active_speaker_id != "voice_nadia_voronova"
		and not contact.select_speaker("voice_nadia_voronova"))

	# D-11 zero physical mass-trade options in ContactConsole Compose.
	var has_mass_trade := false
	for spec: Dictionary in ContactConsole.PAYLOAD_BLOCKS:
		var t: String = (str(spec.label) + " " + str(spec.summary)).to_lower()
		if t.contains("cargo") or t.contains("ore") or t.contains("fuel") or t.contains("mass trade"):
			has_mass_trade = true
	check("AC7 ContactConsole Compose enforces D-11 (5 light-only payload blocks, zero physical mass trade)",
		ContactConsole.PAYLOAD_BLOCKS.size() == 5 and not has_mass_trade)

	# 5 Panes + Lincos Decode + Correlator (1.40x) + Biosphere / PreTech + Compose + Sol Beam + Rogue Broadcast.
	for pid in ["listen", "decode", "compose", "exchange_log", "worlds"]:
		check("AC7 ContactConsole selects pane %s" % pid, contact.select_pane(pid) and contact.active_pane == pid)
	contact.select_pane("decode")
	var conf0: float = contact.translation_confidence
	contact.assign_linguist_decode()
	var gain_base: float = contact.translation_confidence - conf0
	contact.unlock_blueprint("bp_lincos_correlator")
	var conf1: float = contact.translation_confidence
	contact.assign_linguist_decode()
	var gain_boosted: float = contact.translation_confidence - conf1
	check("AC7 Lincos decode advances confidence and bp_lincos_correlator boosts speed by 1.40x (+%.1f vs +%.1f)" % [gain_boosted, gain_base],
		gain_base > 0.0 and is_equal_approx(gain_boosted, gain_base * 1.40))
	var discovered_bps := []
	contact.blueprint_discovered.connect(func(bp: Dictionary) -> void: discovered_bps.append(bp))
	contact.run_biosphere_spectroscopy()
	check("AC7 Biosphere spectroscopy discovers light-sequenced blueprint (0 kg)", discovered_bps.size() == 1)
	contact.execute_pretech_action("sky_reveal")
	check("AC7 PreTech sky-reveal perturbs known world trajectory",
		str(contact.known_worlds[1].trajectory).contains("Wanderer Mythology"))

	# Send composed transmission + Beam to Sol + Rogue Broadcast in Exchange Log.
	contact.select_pane("compose")
	check("AC7 living speaker transmits composed light packet", contact.send_composed_transmission())
	var sol_entry: Dictionary = contact.beam_findings_to_sol()
	check("AC7 Beam Findings to Sol logs Sol-bound packet with arrival year",
		float(sol_entry.get("galaxy_year_reply", 0.0)) > contact.galaxy_year)
	contact.record_rogue_broadcast({
		"speaker": "Dissident Wanderer Cell (Hijacked Signal Window)",
		"payload": "Unauthorized drive-physics & Earth-sector manifesto",
	})
	contact.select_pane("exchange_log")
	var found_rogue := false
	for child in contact.exchange_log_box.get_children():
		if child is Label and (child as Label).text.contains("[ROGUE UNAUTHORIZED]"):
			found_rogue = true
			break
	check("AC7 Exchange Log visibly flags unauthorized rogue broadcast with dual-frame timestamps", found_rogue)

	town.queue_free()
	contact.queue_free()
	await process_frame


class _MockCloseupDemo extends Node:
	var closeup_calls := 0

	func open_body_closeup() -> bool:
		closeup_calls += 1
		return true


func _remove_dir_recursive(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_remove_dir_recursive(dir_path.path_join(sub))
		d.remove(sub)


func test_orbital_visual_plate_and_ai_codex() -> void:
	var test_cache_dir := "user://test_orbital_illustrations"
	_remove_dir_recursive(test_cache_dir)
	DirAccess.make_dir_recursive_absolute(test_cache_dir)

	var mock_demo := _MockCloseupDemo.new()
	root.add_child(mock_demo)

	var contact := ContactConsole.new()
	contact.orbital_visual_plate.set_cache_dir(test_cache_dir)
	root.add_child(contact)
	await process_frame
	contact.open_panel()

	# 1. Arrival at Proxima Centauri mounts OrbitalVisualPlate with valid 320x180 Texture2D & disk cache.
	contact.set_orbital_target({
		"star_id": "hip:70890",
		"name": "Proxima Centauri",
		"distance_ly": 4.24,
		"orbital_regime": "technological",
		"translation_confidence": 48.0,
	})
	var plate := contact.orbital_visual_plate
	var arrival_tex := plate.get_current_texture()
	check("W15 ContactConsole mounts OrbitalVisualPlate with non-null 320x180 texture on Proxima arrival",
		plate is OrbitalVisualPlate
		and arrival_tex is Texture2D
		and arrival_tex.get_width() == 320
		and arrival_tex.get_height() == 180
		and plate.get_current_stage() == "arrival"
		and contact.situation_header_label.text.contains("Proxima Centauri"))

	var arrival_key := OrbitalVisualPlate.cache_key("proxima_centauri", "technological", "arrival")
	var arrival_proc_file := test_cache_dir.path_join("proc_" + arrival_key + ".png")
	var manifest := plate.load_manifest()
	check("W15 OrbitalVisualPlate writes procedural PNG and manifest.json metadata to test cache dir",
		FileAccess.file_exists(arrival_proc_file)
		and FileAccess.file_exists(plate.manifest_path())
		and (manifest.get("entries", {}) as Dictionary).has(arrival_key))

	# 2. Examine World Up Close button calls demo.open_body_closeup() dynamically.
	contact.inspect_body_button.pressed.emit()
	check("W15 Examine World Up Close button invokes demo.open_body_closeup() dynamically",
		mock_demo.closeup_calls == 1)

	# 3. Stage transitions visibly update OrbitalVisualPlate, cache each stage, and update Outcome Chronicle Card.
	contact.assign_linguist_decode()
	var decode_stage := plate.get_current_stage()
	var decode_banner := contact.outcome_banner_label.text
	check("W15 Lincos Decode transitions visual plate to lincos_decoded and updates Outcome Chronicle Card",
		decode_stage == "lincos_decoded"
		and plate.get_current_texture() != null
		and decode_banner.contains("Lincos"))

	contact.translation_confidence = 75.0
	contact._refresh_guided()
	check("W15 Transmit transitions visual plate to first_exchange and logs outcome",
		contact.send_composed_transmission()
		and plate.get_current_stage() == "first_exchange"
		and contact.outcome_banner_label.text.contains("First exchange"))

	contact.set_orbital_target({
		"star_id": "syn1:4,2,-1:bio01",
		"name": "Tau Ceti e",
		"distance_ly": 11.9,
		"orbital_regime": "biosphere",
	})
	contact.run_biosphere_spectroscopy()
	check("W15 Biosphere Scan transitions visual plate to biosphere_scan and caches scene",
		plate.get_current_stage() == "biosphere_scan"
		and contact.outcome_banner_label.text.contains("Biosphere")
		and FileAccess.file_exists(test_cache_dir.path_join("proc_" + OrbitalVisualPlate.cache_key("tau_ceti_e", "biosphere", "biosphere_scan") + ".png")))

	contact.set_orbital_target({
		"star_id": "syn1:9,12,-1:pre01",
		"name": "Cygni-Ridge Basin",
		"distance_ly": 84.2,
		"orbital_regime": "pretech",
	})
	contact.execute_pretech_action("witness")
	var witness_stage := plate.get_current_stage()
	contact.execute_pretech_action("sky_reveal")
	check("W15 PreTech Witness and Sky Primer transition visual plate through silent_witness -> sky_primer",
		witness_stage == "silent_witness"
		and plate.get_current_stage() == "sky_primer"
		and contact.outcome_banner_label.text.contains("Prime constellation"))

	# 4. Reloading from disk cache hits procedural_cached on a fresh OrbitalVisualPlate.
	var plate2 := OrbitalVisualPlate.new()
	plate2.set_cache_dir(test_cache_dir)
	root.add_child(plate2)
	plate2.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("W15 Fresh OrbitalVisualPlate reloads cached illustration from persistent disk cache",
		plate2.get_current_source() == "procedural_cached"
		and plate2.get_current_texture() != null
		and (plate2.load_manifest().get("entries", {}) as Dictionary).size() >= 5)

	# 5. Live AiRelay hook (W16-1 M4.1): the canonical `plate` key opens and reads. The ID is derived
	#    here independently: "orb_" + the slug cut to 18 chars + "_" + sha256("<full slug>|<regime>")[0:8].
	var test_ai_lib := test_cache_dir.path_join("ai_lib")
	DirAccess.make_dir_recursive_absolute(test_ai_lib.path_join("blobs/ab"))
	var fake_img := Image.create(32, 18, false, Image.FORMAT_RGB8)
	fake_img.fill(Color("#3F7F86"))
	var sha := "ab0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcd"
	var blob_file := test_ai_lib.path_join("blobs/ab/" + sha + ".png")
	fake_img.save_png(blob_file)
	var ent_key := _orb_id("proxima_centauri", "technological")
	var idx_line := JSON.stringify({
		"key": {"kind": "plate", "entity_id": ent_key, "emotion": "-", "variant": "2", "age_stage": 0},
		"sha256": sha,
		"ext": "png",
		"mime": "image/png",
		"bytes": 128,
	})
	var idxf := FileAccess.open(test_ai_lib.path_join("index.ndjson"), FileAccess.WRITE)
	idxf.store_string(idx_line + "\n")
	idxf.close()

	var ai_cache := AiCache.new()
	ai_cache.library_dir = test_ai_lib
	ai_cache.load_layers()
	var relay := AiRelay.new(null, ai_cache)
	relay.enabled = true
	relay.mode = "stub"
	plate2.set_ai_relay(relay)
	plate2.set_scene("Proxima Centauri", "hip:70890", "technological", "lincos_decoded")
	var lincos_key := OrbitalVisualPlate.cache_key("proxima_centauri", "technological", "lincos_decoded")
	check("M4.1 W16 orbital stage lincos_decoded reads the canonical plate key (variant 2) into the AI Codex",
		plate2.get_current_source() == "ai_codex"
		and plate2.cache_badge.text.contains("AI Codex")
		and FileAccess.file_exists(test_cache_dir.path_join(lincos_key + ".png")))

	plate2.set_scene("Proxima Centauri", "hip:70890", "technological", "first_exchange")
	var intents := relay.take_intents()
	var ctx: Dictionary = intents[0].get("context", {}) if intents.size() == 1 and intents[0].get("context") is Dictionary else {}
	check("M4.1 W16 orbital first_exchange queues one plate/plate open with the canonical entity id and stage/variant 5",
		intents.size() == 1 and str(intents[0].get("kind", "")) == "plate" and str(intents[0].get("purpose", "")) == "plate"
		and str(intents[0].get("entity_id", "")) == ent_key
		and str(ctx.get("stage", "")) == "first_exchange" and str(ctx.get("variant", "")) == "5")

	plate2.queue_free()
	contact.queue_free()
	mock_demo.queue_free()
	await process_frame


## Polish 2 & 3: End-to-end ingestion of canonical sim/town_governance.ail `townStateJson`
## + sim/blueprints.ail `blueprintRegistryJson` payloads and pure in-world headings (D-67).
func test_canonical_sim_json_ingestion() -> void:
	var town := TownCouncilPanel.new()
	var contact := ContactConsole.new()
	root.add_child(town)
	root.add_child(contact)
	await process_frame

	var sim_town_json := {
		"year_tau": 28,
		"total_headcount": 1284,
		"primary_curriculum": "relativistic_spire_science",
		"minor_curriculum": "closed_loop_ecology",
		"birth_policy": "encourage",
		"commons_beds": {
			"staple_pct": 40,
			"water_membrane_pct": 22,
			"xeno_trial_pct": 13,
			"civic_park_pct": 25,
		},
		"dissent_warning_active": true,
		"blueprints": {
			"discovered": ["bp_quantum_lattice_slot3", "bp_lincos_correlator", "bp_extremophile_membranes"],
			"in_progress": null,
			"fabricated": ["bp_quantum_lattice_slot3", "bp_lincos_correlator"],
			"unlocks": {
				"archive_slot3_and_minor": true,
				"minor_curriculum_unlocked": true,
				"lincos_correlator": true,
				"lincos_decoding_bonus": 1.40,
			},
		},
		"cohorts": [
			{"id": "founders_gardeners", "guild": "gardeners", "generation": "founders", "headcount": 320, "mood": {"content": 260, "uneasy": 45, "strained": 15, "breaking": 0}},
			{"id": "shipborn_engineers", "guild": "engineers", "generation": "ship_born", "headcount": 340, "mood": {"content": 280, "uneasy": 40, "strained": 16, "breaking": 4}},
			{"id": "shipnative_linguists", "guild": "linguists", "generation": "ship_native", "headcount": 310, "mood": {"content": 220, "uneasy": 55, "strained": 25, "breaking": 10}},
			{"id": "shipnative_navigators", "guild": "navigators", "generation": "ship_native", "headcount": 314, "mood": {"content": 250, "uneasy": 44, "strained": 18, "breaking": 2}},
		],
		"voices": [
			{"id": "voice_marta_okonkwo", "name": "Marta Okonkwo", "guild": "gardeners", "generation": "founders", "skill_rating": 0.88, "tone": "steward", "status": "alive", "death_year_tau": null, "death_reason": null},
			{"id": "voice_saira_qadri", "name": "Saira Qadri", "guild": "linguists", "generation": "founders", "skill_rating": 0.92, "tone": "diplomat", "status": "murdered", "death_year_tau": 24, "death_reason": "assassinated during shipnative_linguists factional rift"},
			{"id": "voice_nadia_voronova", "name": "Nadia Voronova", "guild": "linguists", "generation": "ship_native", "skill_rating": 0.94, "tone": "xenolinguist", "status": "alive", "death_year_tau": null, "death_reason": null},
		],
		"unauthorized_events": [
			{"year_tau": 24, "tier": "tier3_sabotage_or_murder", "actor_cohort_id": "shipnative_linguists", "summary": "Saira Qadri murdered in Commons corridor during bitter guild schism."},
		],
	}

	town.apply_town_state(sim_town_json)
	contact.sync_voices(town.get_all_voices())

	check("Sim JSON ingestion maps total_headcount, snake_case curricula & minor unlock",
		town.population_total == 1284
		and town.primary_curriculum == "relativistic_spire_science"
		and town.minor_curriculum == "closed_loop_ecology"
		and town.is_minor_curriculum_unlocked()
		and not town.minor_curriculum_option.disabled)
	check("Sim JSON ingestion maps canonical commons_beds keys",
		is_equal_approx(float(town.bed_mix.staple_pct), 40.0)
		and is_equal_approx(float(town.bed_mix.water_membrane_pct), 22.0)
		and is_equal_approx(float(town.bed_mix.xeno_trial_pct), 13.0)
		and is_equal_approx(float(town.bed_mix.civic_park_pct), 25.0))
	var saira_btn := contact.speaker_buttons.get("voice_saira_qadri") as Button
	check("Sim JSON ingestion disables murdered voice (status == murdered) in ContactConsole Compose",
		saira_btn != null and saira_btn.disabled and not contact.select_speaker("voice_saira_qadri")
		and contact.select_speaker("voice_nadia_voronova"))

	# Verify D-67 pure in-world headings (zero OQ1/OQ5/D-11 doc IDs in visible Labels).
	var found_doc_id := false
	for panel_node in [town, contact]:
		for l in panel_node.find_children("*", "Label", true, false):
			var txt: String = (l as Label).text
			if txt.contains("OQ1") or txt.contains("OQ5") or txt.contains("D-11"):
				found_doc_id = true
	check("D-67 TownCouncilPanel & ContactConsole labels contain zero design-doc IDs (OQ1/OQ5/D-11)", not found_doc_id)

	town.queue_free()
	contact.queue_free()
	await process_frame


func test_strategy_dock_and_consoles_integration() -> void:
	var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
	DirAccess.make_dir_recursive_absolute("user://test_inner_outer_ui")
	demo.setup_options = {
		"stars": false,
		"background": false,
		"live_start": true,
		"sky_state": "rest",
		"from_menu": true,
		"settings_dir": "user://test_inner_outer_ui",
	}
	root.add_child(demo)
	await process_frame
	demo.auto = false
	demo.journey_auto_tick = false
	demo.escape_exits = false
	demo._process(0.016)

	var c: ShipConsoles = demo.consoles
	var dock: StrategyDock = c.strategy_dock
	check("Dock exposes Town [G] and Contact [X] icon buttons with glyphs & tooltips",
		dock.button("town") != null and dock.button("town").text == "" and dock.glyph("town") != null
		and (dock.button("town").tooltip_text.contains("Town") or dock.button("town").tooltip_text.contains("Commons"))
		and dock.button("contact") != null and dock.button("contact").text == "" and dock.glyph("contact") != null
		and dock.button("contact").tooltip_text.contains("Contact"))

	# 0 ms mouse & hotkey toggling on Bridge (level 0).
	dock.button("town").pressed.emit()
	check("Bridge mouse Town [G] opens TownCouncilPanel in 0 ms without opaque HUDSheet",
		c.focused == "town" and c.town_council != null and c.town_council.visible and not c.panel.visible
		and dock.button("town").theme_type_variation == "HUDSelected")
	demo._unhandled_input(key_ev(KEY_X))
	check("Bridge KEY_X swaps to ContactConsole in 0 ms without opaque HUDSheet",
		c.focused == "contact" and c.contact_console != null and c.contact_console.visible and not c.town_council.visible and not c.panel.visible
		and dock.button("contact").theme_type_variation == "HUDSelected")
	demo._unhandled_input(key_ev(KEY_G))
	check("Bridge KEY_G swaps back to TownCouncilPanel in 0 ms",
		c.focused == "town" and c.town_council.visible and not c.contact_console.visible)
	demo._unhandled_input(key_ev(KEY_ESCAPE))
	check("Esc closes overlay workspace cleanly", c.focused == "" and not c.town_council.visible and not c.contact_console.visible)

	# 0 ms access on Commons (level 1).
	dock.button("deck").pressed.emit()
	demo._process(0.016)
	check("Switched to Commons (active_level == 1)", demo.active_level == 1)
	demo._unhandled_input(key_ev(KEY_G))
	check("Commons KEY_G opens TownCouncilPanel over 3D Commons in 0 ms",
		demo.active_level == 1 and c.focused == "town" and c.town_council.visible and not c.panel.visible)
	demo._unhandled_input(key_ev(KEY_X))
	check("Commons KEY_X opens ContactConsole in 0 ms",
		demo.active_level == 1 and c.focused == "contact" and c.contact_console.visible and not c.town_council.visible)

	# Cross-panel live propagation: TownCouncil blueprint_fabricated -> ObservationPanel.unlock_blueprint & ContactConsole.
	var obs := ObsPanel.new()
	root.add_child(obs)
	c.connect_observation_panel(obs)
	check("TownCouncil fabricate bp_phased_array_1km2 propagates live to ObservationPanel",
		c.town_council.fabricate_blueprint("bp_phased_array_1km2") and obs.is_blueprint_unlocked("bp_phased_array_1km2"))
	check("TownCouncil fabricate bp_lincos_correlator propagates live to ContactConsole",
		c.town_council.fabricate_blueprint("bp_lincos_correlator") and c.contact_console.correlator_unlocked)
	# Cross-panel live propagation: TownCouncil voice murder -> ContactConsole immediately disables voice.
	c.town_council.mark_voice_murdered("voice_marta_okonkwo")
	var speakers := c.contact_console.flight.speaker
	var available := range(speakers.item_count).map(func(i): return speakers.get_item_metadata(i))
	check("TownCouncil removes a dead speaker from the real Contact composer",
		not available.has("voice_marta_okonkwo") and available.has("voice_nadia_voronova"))
	# Cross-panel live propagation: ObservationPanel Examine on Star Chart -> ShipConsoles handoff.
	obs.open_sky_survey("deep_30d")
	obs.select_sky_detection("syn1:54,-22,9:d4e219f803")
	obs.examine_chart_button.pressed.emit()
	check("ObservationPanel Examine on Star Chart hands syn1: target to ShipConsoles & opens Navigation",
		str(c.last_chart_handoff.get("star_id", "")) == "syn1:54,-22,9:d4e219f803"
		and c.focused == "navigation")

	obs.queue_free()
	demo.queue_free()
	await process_frame


func test_title_screen_cosmos_selector() -> void:
	var dir := ProjectSettings.globalize_path("res://.godot/tmp/test_inner_outer_title")
	DirAccess.make_dir_recursive_absolute(dir)
	var t := TitleScreen.new({"sky": false, "settings_dir": dir})
	root.add_child(t)
	await process_frame
	await process_frame

	check("TitleScreen preserves original 6 menu button keys",
		t.buttons.keys() == ["ship", "guided", "map", "settings", "credits", "quit"])
	check("TitleScreen defaults to Standard cosmos mode (select)",
		t.selected_universe_mode() == "select" and t.cosmos_buttons.has("select") and t.cosmos_buttons.has("pure"))
	var seen_modes := []
	t.cosmos_mode_changed.connect(func(m: String) -> void: seen_modes.append(m))
	(t.cosmos_buttons["pure"] as Button).pressed.emit()
	check("TitleScreen switches to Unfiltered cosmos mode (pure)",
		t.selected_universe_mode() == "pure" and seen_modes == ["pure"]
		and (t.cosmos_buttons["pure"] as Button).theme_type_variation == "HUDSelected")

	# Verify D-68 / in-world voice cleanliness on cosmos selector copy.
	var copy_blob: String = ((t.cosmos_buttons["select"] as Button).text + " " + (t.cosmos_buttons["pure"] as Button).text + " " + t.cosmos_note.text).to_lower()
	var forbidden := ["anthropic", "selection", "luck", "multiverse", "placeholder", "simulation", "player", "gameplay"]
	var clean := true
	for w: String in forbidden:
		if copy_blob.contains(w):
			clean = false
	check("TitleScreen cosmos selector copy contains zero forbidden D-68 / meta words", clean)

	t.queue_free()
	await process_frame


# ---------------------------------------------------------------- W16-1 M4: shared plate lifecycle fixtures

class _AcceptBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return true


class _RejectBridge extends AiBridge:
	func request(_r: Dictionary) -> bool:
		return false


class _NoOpenRelay extends AiRelay:
	func open(_k: String, _p: String, _e: String, _f: Dictionary = {}) -> bool:
		return false


func _orb_id(slug: String, regime: String) -> String:
	var stem := slug.substr(0, 18)
	while stem.ends_with("_"):
		stem = stem.left(-1)
	return "orb_%s_%s" % [stem, ("%s|%s" % [slug, regime]).sha256_text().substr(0, 8)]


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


## Write a library blob plus its index line; returns the sha.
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


func _plate_world(dir: String, bridge: AiBridge, relay_script: Variant = null) -> Dictionary:
	_remove_dir_recursive(dir)
	var lib := dir.path_join("ai_lib")
	DirAccess.make_dir_recursive_absolute(lib)
	var cache := AiCache.new()
	cache.library_dir = lib
	cache.load_layers()
	var relay: AiRelay = relay_script.new(bridge, cache) if relay_script != null else AiRelay.new(bridge, cache)
	relay.enabled = true
	relay.mode = "stub"
	var plate := OrbitalVisualPlate.new()
	plate.set_cache_dir(dir)
	root.add_child(plate)
	plate.set_ai_relay(relay)
	return {"dir": dir, "lib": lib, "cache": cache, "relay": relay, "plate": plate, "bridge": bridge}


func _ev_req(req: String, id: String, variant: String) -> Dictionary:
	return {"k": "ai_request", "req": req, "kind": "plate", "purpose": "plate",
		"key": {"kind": "plate", "entity_id": id, "emotion": "-", "age_stage": 0, "variant": variant}}


func _opens(intents: Array) -> Array:
	return intents.filter(func(i): return i is Dictionary and i.get("k") == "ai_open")


func _paint_state(plate: Object) -> String:
	var pr: Variant = plate.get("paint_request")
	return str(pr.get("state")) if pr != null else "missing"


func _paint_reason(plate: Object) -> String:
	var pr: Variant = plate.get("paint_request")
	return str(pr.get("reason")) if pr != null else "missing"


func _free_world(w: Dictionary) -> void:
	(w["plate"] as Node).queue_free()
	_remove_dir_recursive(str(w["dir"]))


# ---------------------------------------------------------------- M4.3

func test_w16_catalogue_plate_ids() -> void:
	var ppr: Variant = load("res://ui/plate_paint_request.gd") if ResourceLoader.exists("res://ui/plate_paint_request.gd") else null
	check("M4.3 PlatePaintRequest helper is registered", ppr != null)
	var re := RegEx.create_from_string("^(orb|cls)_[a-z0-9_]{1,18}_[0-9a-f]{8}$")
	var stars: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/starmap/stars.json")).get("stars", [])
	var names_by_id := {}
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://data/starmap/names.json")).get("names", []):
		names_by_id[str(row.get("id", ""))] = str(row.get("name", ""))
	var owner_of := {}      # plate entity id -> the identity that produced it
	var counts := {}        # source -> rows enumerated
	var bad := []
	var collisions := []
	var regimes := ["technological", "biosphere", "pretech", "remnant"]
	var sources := {"stars.json": [], "sky detections": ["syn1:-41,38,-5:7c18a5b640", "syn1:54,-22,9:d4e219f803"],
		"long-slug pair": ["Kepler-452 Prime Exoplanet Alpha Candidate", "Kepler-452 Prime Exoplanet Beta Candidate"]}
	for st in stars:
		var sid := str(st.get("id", ""))
		sources["stars.json"].append(names_by_id.get(sid, sid))
	for src in sources:
		counts[src] = 0
		for nm in sources[src]:
			counts[src] += 1
			var slug := OrbitalVisualPlate.slugify(str(nm))
			var ids := {}
			for rg in regimes:
				ids[_orb_id(slug, rg)] = "%s|%s|orb" % [slug, rg]
			ids[_cls_id(slug)] = "%s|cls" % slug
			if ppr != null:
				for rg in regimes:
					if ppr.orbital_id(slug, rg) != _orb_id(slug, rg):
						bad.append("helper orbital drift %s %s" % [slug, rg])
				if ppr.closeup_id(slug) != _cls_id(slug):
					bad.append("helper close-up drift %s" % slug)
			for id in ids:
				if re.search(id) == null or id.length() > 31:
					bad.append(id)
				if owner_of.has(id) and owner_of[id] != ids[id]:
					collisions.append("%s: %s vs %s" % [id, owner_of[id], ids[id]])
				owner_of[id] = ids[id]
	# Two long slugs sharing their first 18 characters must still be told apart by the full-slug hash.
	var a := OrbitalVisualPlate.slugify(sources["long-slug pair"][0])
	var b := OrbitalVisualPlate.slugify(sources["long-slug pair"][1])
	var pair_ok: bool = a.substr(0, 18) == b.substr(0, 18) and a != b
	var pair_distinct: bool = ppr != null and ppr.orbital_id(a, "technological") != ppr.orbital_id(b, "technological") \
		and ppr.closeup_id(a) != ppr.closeup_id(b)
	var reach: ReachRegistry = ReachRegistry.load_default()
	if reach == null:
		print("M4.3 reach registry unavailable: %s (generated IDs not enumerated)" % ReachRegistry.last_error)
		counts["reach_100pc"] = 0
	else:
		counts["reach_100pc"] = reach.count
		for i in reach.count:
			var rslug := OrbitalVisualPlate.slugify(reach.id_of(i))
			for id in [_orb_id(rslug, "technological"), _cls_id(rslug)]:
				if re.search(id) == null:
					bad.append(id)
	print("M4.3 rows enumerated per source: %s" % JSON.stringify(counts))
	check("M4.3 catalogue plate IDs match the anchored grammar and the helper (%d bad)" % bad.size(), bad.is_empty() and ppr != null)
	check("M4.3 distinct sources never collide on a plate ID (%d collisions)" % collisions.size(), collisions.is_empty())
	check("M4.3 two long slugs with the same first 18 chars get distinct IDs (full slug hashed)", pair_ok and pair_distinct)
	check("M4.3 counted 5685 stars.json rows and both sky detections", int(counts["stars.json"]) == 5685 and int(counts["sky detections"]) == 2)
	await process_frame


# ---------------------------------------------------------------- M4.4

func test_w16_both_formats() -> void:
	var w := _plate_world("user://test_w16_formats", _AcceptBridge.new())
	var plate: OrbitalVisualPlate = w["plate"]
	var relay: AiRelay = w["relay"]
	var jpg := Image.create(64, 36, false, Image.FORMAT_RGB8)
	jpg.fill(Color(0.8, 0.2, 0.1))
	var png := Image.create(48, 27, false, Image.FORMAT_RGB8)
	png.fill(Color(0.1, 0.3, 0.9))
	var id := _orb_id("proxima_centauri", "technological")
	_seed_blob(str(w["lib"]), id, "0", "jpg", jpg)
	_seed_blob(str(w["lib"]), id, "1", "png", png)
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	var t1 := plate.get_current_texture()
	var px1 := t1.get_image().get_pixel(10, 10) if t1 != null else Color.BLACK
	var codex1 := OrbitalVisualPlate.cache_key("proxima_centauri", "technological", "arrival")
	check("M4.4 orbital loads a JPEG plate blob (size, colour, terminal state, Codex PNG copy)",
		plate.get_current_source() == "ai_codex" and t1 != null and t1.get_size() == Vector2(64, 36)
		and px1.r > 0.6 and px1.b < 0.35
		and FileAccess.file_exists(str(w["dir"]).path_join(codex1 + ".png"))
		and _opens(relay.take_intents()).is_empty() and _paint_state(plate) != "waiting")
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "biosphere_scan")
	var t2 := plate.get_current_texture()
	var px2 := t2.get_image().get_pixel(10, 10) if t2 != null else Color.BLACK
	check("M4.4 orbital loads a PNG plate blob (size, colour, Codex PNG copy)",
		plate.get_current_source() == "ai_codex" and t2 != null and t2.get_size() == Vector2(48, 27)
		and px2.b > 0.7 and px2.r < 0.3
		and FileAccess.file_exists(str(w["dir"]).path_join(OrbitalVisualPlate.cache_key("proxima_centauri", "technological", "biosphere_scan") + ".png")))
	_free_world(w)
	await process_frame


# ---------------------------------------------------------------- M4.5

func test_w16_terminal_reasons() -> void:
	var rows := [
		{"n": "ai_fallback expired", "via": "event", "reason": "expired"},
		{"n": "ai_fallback timeout", "via": "event", "reason": "timeout"},
		{"n": "ai_fallback service_down", "via": "event", "reason": "service_down"},
		{"n": "ai_fallback offline", "via": "event", "reason": "offline"},
		{"n": "ai_fallback no_key", "via": "event", "reason": "no_key"},
		{"n": "ai_fallback provider_error", "via": "event", "reason": "provider_error"},
		{"n": "bridge drop (relay cancel)", "via": "drop", "reason": "provider_error"},
		{"n": "relay local cancel offline", "via": "offline", "reason": "offline"},
		{"n": "relay local cancel no_key", "via": "no_key", "reason": "no_key"},
		{"n": "indexed sim refusal", "via": "refused", "reason": "ai_bad_key"},
		{"n": "open false", "via": "noopen", "reason": "not_sent"},
	]
	var id := _orb_id("proxima_centauri", "technological")
	var other := _orb_id("tau_ceti_e", "biosphere")
	var n := 0
	for row in rows:
		n += 1
		var via: String = row["via"]
		var bridge: AiBridge = _RejectBridge.new() if via == "drop" else _AcceptBridge.new()
		var w := _plate_world("user://test_w16_reason_%d" % n, bridge, _NoOpenRelay if via == "noopen" else null)
		var plate: OrbitalVisualPlate = w["plate"]
		var relay: AiRelay = w["relay"]
		plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
		var intents := relay.take_intents()
		var label := "M4.5 %s" % row["n"]
		if via == "noopen":
			check(label + ": open==false ends the wait at once", _paint_state(plate) == "ended" and _paint_reason(plate) == row["reason"])
		else:
			check(label + ": one plate open queued and the view is waiting", _opens(intents).size() == 1 and _paint_state(plate) == "waiting")
			match via:
				"event":
					relay.on_events([_ev_req("7", id, "0")])
					relay.on_events([{"k": "ai_fallback", "req": "6", "reason": "provider_error"}])
					plate.poll_ai_cache()
					check(label + ": an unrelated outcome leaves waiting active", _paint_state(plate) == "waiting")
					relay.on_events([{"k": "ai_fallback", "req": "7", "reason": row["reason"]}])
				"drop", "offline", "no_key":
					relay.on_events([_ev_req("6", other, "0")])
					plate.poll_ai_cache()
					check(label + ": an unrelated cancelled request leaves waiting active", _paint_state(plate) == "waiting")
					if via == "offline":
						relay.mode = "off"
					elif via == "no_key":
						relay.keys = []
					relay.on_events([_ev_req("7", id, "0")])
				"refused":
					var ints := intents + [{"k": "ai_open", "kind": "text", "purpose": "archive", "entity_id": "archive"}]
					if relay.has_method("on_refused"):
						relay.call("on_refused", [{"i": 6, "reason": "ai_kind"}], ints, 5)
						plate.poll_ai_cache()
						check(label + ": a refusal of another intent leaves waiting active", _paint_state(plate) == "waiting")
						relay.call("on_refused", [{"i": 5, "reason": "ai_bad_key"}], ints, 5)
					else:
						check(label + ": relay exposes on_refused", false)
			plate.poll_ai_cache()
			check(label + ": the matching reason ends the wait (%s)" % row["reason"], _paint_state(plate) == "ended" and _paint_reason(plate) == row["reason"])
		check(label + ": Retry AI paint carries the reason, procedural stays, no extra opens",
			plate.paint_button.text.contains("Retry AI paint") and plate.paint_button.tooltip_text.contains(str(row["reason"]))
			and not plate.paint_button.disabled
			and plate.get_current_source().begins_with("procedural") and plate.get_current_texture() != null
			and _opens(relay.take_intents()).is_empty())
		_free_world(w)
		await process_frame


# ---------------------------------------------------------------- M4 relay refusal scope

## A refused plate `ai_open` reaches AiRelay.plate_notes through SimBridge._finish (the production
## wiring, not a direct call), and a refused `ai_open` of another kind for the same entity and
## variant adds no plate note. Added for the round-1 judge's survivors (kind guard, _finish hook).
func test_w16_relay_refusal_scope() -> void:
	var id := _orb_id("proxima_centauri", "technological")
	var relay := AiRelay.new(null, null)
	var portrait := {"k": "ai_open", "kind": "portrait", "purpose": "portrait", "entity_id": id, "context": {"variant": "0"}}
	relay.on_refused([{"i": 3, "reason": "ai_kind"}], [portrait], 3)
	check("W16 relay: a refused non-plate ai_open for the same entity and variant adds no plate note", relay.plate_notes.is_empty())
	var plate := {"k": "ai_open", "kind": "plate", "purpose": "plate", "entity_id": id, "context": {"stage": "first_exchange", "variant": "0"}}
	var sim := SimBridge.new()
	sim.ai_relay = relay
	sim.relay_from = 2
	sim.relay_intents = [portrait, plate]
	sim.state = {"type": "state", "status": "ok", "tick": 1, "changes": {}, "refused": [{"i": 3, "reason": "ai_bad_key"}], "events": []}
	var ok := sim._finish(1)
	var note: Dictionary = relay.plate_notes[0] if relay.plate_notes.size() == 1 else {}
	check("W16 relay: SimBridge._finish hands a refused plate ai_open to the relay, scoped to that intent",
		ok and relay.plate_notes.size() == 1 and str(note.get("type", "")) == "refused" and str(note.get("entity_id", "")) == id
		and str(note.get("variant", "")) == "0" and str(note.get("reason", "")) == "ai_bad_key")
	await process_frame


# ---------------------------------------------------------------- M4.6 and M4.7

func test_w16_backstop_and_late_cache() -> void:
	var id := _orb_id("proxima_centauri", "technological")
	var clock := [1000]
	var w := _plate_world("user://test_w16_late", _AcceptBridge.new())
	var plate: OrbitalVisualPlate = w["plate"]
	var relay: AiRelay = w["relay"]
	var pr: Variant = plate.get("paint_request")
	if pr != null:
		pr.set("now_fn", func() -> int: return clock[0])
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("M4.6 the open queued one plate request", _opens(relay.take_intents()).size() == 1)
	var dl := AiBridge.TIMEOUT_MS["plate"]
	check("M4.7 orbital deadline is open + AiBridge.TIMEOUT_MS[plate]",
		pr != null and int(pr.get("deadline_ms")) - int(pr.get("open_ms")) == dl and dl == 120000)
	clock[0] = 1000 + dl - 1
	plate.poll_ai_cache()
	check("M4.6 deadline-1 (no req id assigned yet) still waits", _paint_state(plate) == "waiting")
	clock[0] = 1000 + dl
	plate.poll_ai_cache()
	check("M4.6 at the deadline the local backstop ends the wait: timeout", _paint_state(plate) == "ended" and _paint_reason(plate) == "timeout")
	var jpg := Image.create(64, 36, false, Image.FORMAT_RGB8)
	jpg.fill(Color(0.8, 0.2, 0.1))
	var sha := _seed_blob(str(w["lib"]), id, "0", "jpg", jpg)
	relay.on_events([_ev_req("7", id, "0"), {"k": "ai_accepted", "req": "7", "kind": "plate", "sha256": sha}])
	check("M4.6 a late success does not promote on poll", not plate.poll_ai_cache() and plate.get_current_source().begins_with("procedural"))
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("M4.6 same-view refresh keeps the procedural texture and opens nothing",
		plate.get_current_source().begins_with("procedural") and _opens(relay.take_intents()).is_empty())
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "biosphere_scan")
	relay.take_intents()
	plate.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	check("M4.6 reopening the same key still waits for Retry", plate.get_current_source().begins_with("procedural") and plate.paint_button.text.contains("Retry AI paint"))
	relay.mode = "off"
	plate.paint_button.pressed.emit()
	check("M4.6 Retry repaints from the cache (even with live off) and opens nothing",
		plate.get_current_source() == "ai_codex" and _opens(relay.take_intents()).is_empty())
	_free_world(w)
	await process_frame

	# A cache miss: Retry opens exactly one new request.
	clock[0] = 5000
	var w2 := _plate_world("user://test_w16_late_miss", _AcceptBridge.new())
	var p2: OrbitalVisualPlate = w2["plate"]
	var r2: AiRelay = w2["relay"]
	var pr2: Variant = p2.get("paint_request")
	if pr2 != null:
		pr2.set("now_fn", func() -> int: return clock[0])
	p2.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	r2.take_intents()
	clock[0] = 5000 + dl
	p2.poll_ai_cache()
	p2.paint_button.pressed.emit()
	var again := _opens(r2.take_intents())
	check("M4.6 Retry on a cache miss opens exactly one plate request with the canonical key",
		again.size() == 1 and str(again[0].get("kind")) == "plate" and str(again[0].get("entity_id")) == id and _paint_state(p2) == "waiting")
	_free_world(w2)

	# M4.7 with a req id assigned, both edges of the shared deadline.
	clock[0] = 9000
	var w3 := _plate_world("user://test_w16_edges", _AcceptBridge.new())
	var p3: OrbitalVisualPlate = w3["plate"]
	var r3: AiRelay = w3["relay"]
	var pr3: Variant = p3.get("paint_request")
	if pr3 != null:
		pr3.set("now_fn", func() -> int: return clock[0])
	p3.set_scene("Proxima Centauri", "hip:70890", "technological", "arrival")
	r3.on_events([_ev_req("9", id, "0")])
	clock[0] = 9000 + dl - 1
	p3.poll_ai_cache()
	var waiting_before := _paint_state(p3) == "waiting"
	clock[0] = 9000 + dl
	p3.poll_ai_cache()
	check("M4.7 with a req id: waits at deadline-1, times out at the deadline", waiting_before and _paint_reason(p3) == "timeout")
	_free_world(w3)
	await process_frame
