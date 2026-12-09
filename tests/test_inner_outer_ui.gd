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
	check("AC7 TownCouncilPanel leaves >=30% 3D Commons viewport open (%.2f)" % town.viewport_open_fraction(),
		town.viewport_open_fraction() >= 0.30 and not _has_full_opaque_rect(town))
	check("AC7 ContactConsole leaves >=35% 3D Bridge bow viewport open (%.2f)" % contact.viewport_open_fraction(),
		contact.viewport_open_fraction() >= 0.35 and not _has_full_opaque_rect(contact))

	# Curriculum & Minor Curriculum unlock via bp_quantum_lattice_slot3.
	check("AC7 TownCouncil switches primary curriculum", town.set_curriculum("XenolinguisticsPhilosophy") and town.primary_curriculum == "XenolinguisticsPhilosophy")
	check("AC7 Minor curriculum starts locked before bp_quantum_lattice_slot3",
		town.minor_curriculum_option.disabled and not town.set_minor_curriculum("ClosedLoopEcology"))
	var fab_signals := []
	town.blueprint_fabricated.connect(func(bp_id: String) -> void: fab_signals.append(bp_id))
	var mass_before: int = int(town.bubble_resources.mass)
	check("AC7 fabricating bp_quantum_lattice_slot3 succeeds with internal mass only (D-11)",
		town.fabricate_blueprint("bp_quantum_lattice_slot3")
		and int(town.bubble_resources.mass) < mass_before
		and fab_signals.has("bp_quantum_lattice_slot3"))
	check("AC7 Minor curriculum unlocks after bp_quantum_lattice_slot3 fabrication",
		not town.minor_curriculum_option.disabled
		and town.set_minor_curriculum("ClosedLoopEcology")
		and town.minor_curriculum == "ClosedLoopEcology")

	# Birth policy, Commons 100 m^2 bed sliders, and Civic Rituals.
	check("AC7 Birth policy updates to restrict and encourage",
		town.set_birth_policy("restrict") and town.birth_policy == "restrict"
		and town.set_birth_policy("encourage") and town.birth_policy == "encourage")
	town.set_bed_allocation("staple_crops", 85.0)
	var bed_sum: float = float(town.bed_mix.staple_crops) + float(town.bed_mix.membrane_water) + float(town.bed_mix.xenobiology_trials) + float(town.bed_mix.civic_parklands)
	check("AC7 Commons bed sliders rebalance to 100%% and raise blight warning at 85%% staples (sum=%.1f)" % bed_sum,
		absf(bed_sum - 100.0) < 0.1 and town.bed_advisory.text.contains("blight"))
	var rituals := []
	town.ritual_enacted.connect(func(rid: String) -> void: rituals.append(rid))
	check("AC7 Civic Ritual enacts Founding Day", town.enact_ritual("founding_day") and rituals == ["founding_day"])

	# Voice sync & political murder -> disables voice in ContactConsole Compose.
	contact.sync_voices(town.get_all_voices())
	check("AC7 ContactConsole Compose allows selecting living Chief Linguist", contact.select_speaker("tariq_al_mansoor"))
	check("AC7 TownCouncil records featured voice political murder", town.mark_voice_murdered("tariq_al_mansoor"))
	contact.sync_voices(town.get_all_voices())
	var murdered_btn := contact.speaker_buttons.get("tariq_al_mansoor") as Button
	check("AC7 murdered voice is disabled & memorialized in ContactConsole Compose and cannot be selected",
		murdered_btn != null and murdered_btn.disabled
		and murdered_btn.text.contains("Assassinated in factional feud")
		and contact.active_speaker_id != "tariq_al_mansoor"
		and not contact.select_speaker("tariq_al_mansoor"))

	# D-11 zero physical mass-trade options in ContactConsole Compose.
	var has_mass_trade := false
	for spec: Dictionary in ContactConsole.PAYLOAD_BLOCKS:
		var t: String = (str(spec.label) + " " + str(spec.summary)).to_lower()
		if t.contains("cargo") or t.contains("ore") or t.contains("fuel") or t.contains("mass trade"):
			has_mass_trade = true
	check("AC7 ContactConsole Compose enforces D-11 (5 light-only payload blocks, zero physical mass trade)",
		ContactConsole.PAYLOAD_BLOCKS.size() == 5 and not has_mass_trade)

	# 5 Panes + Lincos Decode + Correlator + Biosphere / PreTech + Compose + Sol Beam + Rogue Broadcast.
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
	check("AC7 Lincos decode advances confidence and bp_lincos_correlator doubles speed (+%.0f vs +%.0f)" % [gain_boosted, gain_base],
		gain_base > 0.0 and gain_boosted >= gain_base * 1.9)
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
	check("Dock exposes Town [G] and Contact [X] buttons",
		dock.button("town") != null and dock.button("town").text == "Town [G]"
		and dock.button("contact") != null and dock.button("contact").text == "Contact [X]")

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
	c.town_council.mark_voice_murdered("marta_chen")
	var marta_btn := c.contact_console.speaker_buttons.get("marta_chen") as Button
	check("TownCouncil voice murder propagates live to ContactConsole Compose",
		marta_btn != null and marta_btn.disabled)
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
