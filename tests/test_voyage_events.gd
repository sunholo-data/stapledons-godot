extends SceneTree
## Wave 9 Slice 5 (W9-5) Headless Godot Test Suite (tests/test_voyage_events.gd):
##   - Shipped data/ai/event_library.json validation & provenance badge
##   - announce_biosignature / announce_technosignature / Earth beam / blueprint / arrival
##   - CK3/Civ Event Card: discovery badges, 2..3 living crew portrait reactions, D-21 stakesTag buttons
##   - Console Dispatch Ticker history, unread badge, non-modal click-to-open, pause_requested & choice_selected signals
##   - Deterministic beat-coupled advance_pacing + living-only voice filtering (murdered voices excluded)
##   - Addendum #188: Valid AI event ingestion + user:// persistence/reload + negative controls (malformed, spoiler, missing stakes, out-of-bounds delta)
## Run: make voyage-events-test

var passes := 0
var failures := 0
var _temp_user_dir := "user://event_library_test_w9_5"


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func _cleanup_temp_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(_temp_user_dir)
	var d := DirAccess.open(_temp_user_dir)
	if d != null:
		for fn in d.get_files():
			d.remove(fn)
	DirAccess.remove_absolute(abs_dir)


func _initialize() -> void:
	_cleanup_temp_dir()
	test_shipped_library_and_layout()
	test_biosignature_modal_portraits_and_choice()
	test_technosignature_and_console_ticker_flow()
	test_living_only_voices_and_deterministic_pacing()
	test_sim_json_ingestion()
	test_ai_library_ingestion_persistence_and_guardrails()
	test_w13_alert_beacon_and_spectacle_suppression()
	test_w13_live_typewriter_streaming()
	test_w13_collapsible_dispatch_pill()
	test_d181_dispatch_bindings()
	test_w16_policy_charter_dilemmas()
	_cleanup_temp_dir()
	print("voyage-events: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_shipped_library_and_layout() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	check("W9-5 shipped data/ai/event_library.json loads >= 16 validated events",
		deck.get_library_count() >= 18)
	check("W9-5 provenance badge displays Ship Dispatch Library count",
		deck.get_library_badge_text() == "Ship Dispatch Library · %d archived dispatches" % deck.get_library_count())
	check("W9-5 root overlay keeps MOUSE_FILTER_IGNORE so 3D Bridge and StrategyDock stay clickable",
		deck.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	var ticker := deck.find_child("ConsoleDispatchTicker", true, false) as PanelContainer
	var card := deck.find_child("VoyageEventCard", true, false) as PanelContainer
	var prov := deck.find_child("LibraryProvenanceBadge", true, false) as Label
	check("W9-5 ConsoleDispatchTicker (HUDPanel) and hidden VoyageEventCard (HUDCard, ~440px) mount cleanly",
		ticker != null and ticker.theme_type_variation == "HUDPanel"
		and card != null and card.theme_type_variation == "HUDCard" and not card.visible
		and absf(card.custom_minimum_size.x - VoyageEventDeck.CARD_WIDTH) < 1.0
		and prov != null and prov.text.contains("Ship Dispatch Library"))

	deck.queue_free()


func test_biosignature_modal_portraits_and_choice() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	var pause_events: Array[bool] = []
	var chosen_events: Array[Dictionary] = []
	deck.pause_requested.connect(func(want: bool) -> void: pause_events.append(want))
	deck.choice_selected.connect(func(eid: String, cid: String, act: String) -> void:
		chosen_events.append({"event_id": eid, "choice_id": cid, "follow_up": act})
	)

	var ev := deck.announce_biosignature("tau_ceti", "Tau Ceti", 11.9, 9.4, false)
	check("W9-5 announce_biosignature opens modal CK3/Civ card and emits pause_requested(true)",
		not ev.is_empty() and deck.is_card_open()
		and pause_events.size() == 1 and pause_events[0] == true)

	var dup := deck.announce_biosignature("tau_ceti", "Tau Ceti", 11.9, 9.4, false)
	check("W9-5 duplicate announce_biosignature for same star is deduplicated",
		dup.is_empty() and deck.get_event_log().size() == 1)

	var badge := deck.find_child("DiscoveryHighlightBadge", true, false)
	var title_l := deck.find_child("EventTitle", true, false) as Label
	var r_list := deck.find_child("CrewReactionsList", true, false) as VBoxContainer
	var c_list := deck.find_child("EventChoicesList", true, false) as VBoxContainer
	var p0 := deck.find_child("Portrait_0", true, false) as TextureRect
	var p1 := deck.find_child("Portrait_1", true, false) as TextureRect
	var p2 := deck.find_child("Portrait_2", true, false) as TextureRect

	check("W9-5 Biosignature card renders high-prominence badge and Potential Second Genesis title",
		badge != null and title_l != null and title_l.text.contains("Potential Second Genesis"))
	check("W9-5 Biosignature card renders 3 crew reactions with real portrait Texture2D textures",
		r_list != null and r_list.get_child_count() == 3
		and p0 != null and p0.texture != null
		and p1 != null and p1.texture != null
		and p2 != null and p2.texture != null)

	var all_choices_have_stakes := c_list != null and c_list.get_child_count() == 3
	if c_list != null:
		for child in c_list.get_children():
			if child is Button:
				var st := str(child.get_meta("stakes_tag", ""))
				if st.is_empty() or not (child as Button).text.contains(st):
					all_choices_have_stakes = false
	check("W9-5 all 3 choice buttons expose visible D-21 stakes_tag subtitles",
		all_choices_have_stakes)

	var res := deck.select_choice("verify_spectrum")
	check("W9-5 select_choice emits choice_selected + pause_requested(false) and closes modal card",
		not res.is_empty() and not deck.is_card_open()
		and chosen_events.size() == 1
		and chosen_events[0]["choice_id"] == "verify_spectrum"
		and chosen_events[0]["follow_up"] == "focus_star:tau_ceti"
		and pause_events.size() == 2 and pause_events[1] == false)

	var row0 := deck.find_child("TickerRow_0", true, false) as Button
	check("W9-5 resolved dispatch stays inspectable in Console Dispatch Ticker with checkmark",
		row0 != null and row0.text.begins_with("✓ "))

	deck.queue_free()


func test_technosignature_and_console_ticker_flow() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	var pause_events: Array[bool] = []
	deck.pause_requested.connect(func(want: bool) -> void: pause_events.append(want))

	# Non-modal blueprint completion logs directly to ticker without interrupting flow
	var bp := deck.announce_blueprint_completed("bp_phased_array_1km2", "Virtual Phased-Array Feed")
	check("W9-5 ambient blueprint dispatch logs to ticker without popping modal or pausing",
		not bp.is_empty() and not deck.is_card_open()
		and pause_events.is_empty()
		and deck.get_unread_count() == 1)

	# Clicking/opening the ambient dispatch from ticker opens card cleanly with reactions
	var opened := deck.open_dispatch(str(bp["id"]))
	check("W9-5 opening ambient dispatch from ticker displays card and clears unread count",
		opened and deck.is_card_open() and deck.get_unread_count() == 0)
	deck.dismiss_card()

	# Technosignature modal discovery
	var tech := deck.announce_technosignature("epsilon_eridani", "Epsilon Eridani", 10.5, "1420mhz_narrowband", 11.2)
	check("W9-5 announce_technosignature pops modal with Artificial Carrier title and 3 crew reactions",
		not tech.is_empty() and deck.is_card_open()
		and str(tech["title"]).contains("Artificial Carrier in the Dark")
		and (tech["reactions"] as Array).size() == 3
		and pause_events.size() == 1 and pause_events[0] == true)
	deck.select_choice("open_contact_protocol")

	# Earth beam + orbital arrival
	var beam := deck.announce_earth_beam_shift(true, 2248)
	deck.select_choice("ingest_rd_first")
	var arr := deck.announce_orbital_arrival("epsilon_eridani", "Epsilon Eridani", "radio beacon survey")
	deck.select_choice("begin_orbital_survey")

	check("W9-5 Console Dispatch Ticker logs all 4 milestone events in history",
		not beam.is_empty() and not arr.is_empty() and deck.get_event_log().size() == 4)

	deck.queue_free()


func test_living_only_voices_and_deterministic_pacing() -> void:
	var deck_a := VoyageEventDeck.new(_temp_user_dir)
	var deck_b := VoyageEventDeck.new(_temp_user_dir)
	deck_a.rng_seed = 4242
	deck_b.rng_seed = 4242
	root.add_child(deck_a)
	root.add_child(deck_b)

	var voices_with_murder := []
	for v: Dictionary in VoyageEventDeck.CANONICAL_VOICES:
		var copy := v.duplicate(true)
		if copy["id"] == "voice_marta_okonkwo":
			copy["alive"] = false
			copy["status"] = "murdered"
		elif copy["id"] == "voice_tomas_lindholm":
			copy["alive"] = false
			copy["status"] = "dead_natural"
		voices_with_murder.append(copy)

	var ctx := {"beat": "crisis", "voices": voices_with_murder, "active_star_id": "ross_128"}
	var ev_a := deck_a.advance_pacing(2.5, ctx)
	var ev_b := deck_b.advance_pacing(2.5, ctx)

	var murdered_absent := not ev_a.is_empty() and (ev_a["reactions"] as Array).size() >= 2
	for r_var in ev_a.get("reactions", []):
		var vid := str((r_var as Dictionary).get("voice_id", ""))
		if vid == "voice_marta_okonkwo" or vid == "voice_tomas_lindholm":
			murdered_absent = false

	check("W9-5 living-only filter excludes murdered and deceased voices from crew reactions",
		murdered_absent)
	check("W9-5 seeded advance_pacing selects identical template deterministically across decks",
		not ev_a.is_empty() and str(ev_a["template_id"]) == str(ev_b["template_id"]))

	# Respect minimum spacing: immediate 0.2 yr tick must not spam another event
	if deck_a.is_card_open():
		var first_choice_id := str(((ev_a["choices"] as Array)[0] as Dictionary)["id"])
		deck_a.select_choice(first_choice_id)
	var too_soon := deck_a.advance_pacing(0.2, ctx)
	check("W9-5 advance_pacing enforces beat minimum spacing to prevent event spam",
		too_soon.is_empty())

	deck_a.queue_free()
	deck_b.queue_free()


func test_sim_json_ingestion() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	var sim_json := '{"id":"ev_sim_99","template_id":"commons_red_edge_harvest","stream":"pacing","category":"commons_town","eyebrow":"COMMONS · HARVEST","title":"Bumper Red-Edge Harvest","summary":"Terrace beds produced a rich surplus across the sunward ring.","ticker_line":"❖ Bumper harvest · surplus ready","badge_kind":"society","is_modal":true,"ship_year":4.2,"star_id":"tau_ceti","resolved_choice_id":"","origin":"authored","model":"authored-canon","reactions":[{"voice_id":"voice_marta_okonkwo","speaker_name":"Marta Okonkwo","guild_label":"Gardeners","portrait_role":"medic","emotion":"happy","line":"A full harvest steadies every table aboard."},{"voice_id":"voice_tomas_lindholm","speaker_name":"Tomas Lindholm","guild_label":"Engineers","portrait_role":"engineer","emotion":"neutral","line":"Surplus biomass eases scrubber draw."}],"choices":[{"id":"feast","label":"Host Commons Supper","stakes_tag":"+Morale · Spends surplus","mood_delta":10,"trust_delta":6,"follow_up_action":"open_town"},{"id":"bank","label":"Bank Emergency Larder","stakes_tag":"+Food Margin · Buffers blight","mood_delta":-2,"trust_delta":4,"follow_up_action":"open_town"}]}'
	var pushed := deck.push_event_json(sim_json)
	check("W9-5 push_event_json ingests sim/voyage_events.ail JSON and renders modal card with reactions",
		not pushed.is_empty() and deck.is_card_open()
		and str(pushed["id"]) == "ev_sim_99"
		and (pushed["reactions"] as Array).size() == 2)

	deck.queue_free()


func test_ai_library_ingestion_persistence_and_guardrails() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)
	var base_count := deck.get_library_count()

	var valid_ai := JSON.stringify({
		"id": "ai_acoustic_glass_chimes",
		"category": "commons_town",
		"origin": "ai",
		"model": "gemini-chronicle",
		"prompt_version": "v1",
		"eyebrow": "COMMONS · CRAFT",
		"title": "Reclaimed Glass Wind Chimes in the Parklands",
		"summary": "Glassblowers hung tuned silica chimes beneath the main circulation vents to mark watch changes softly. Residents are divided over whether the gentle resonance calms or distracts night sleepers.",
		"ticker_line": "❖ Silica wind chimes hung along parkland vents",
		"badge_kind": "society",
		"is_modal": true,
		"reactions": [
			{"guild": "ecology", "stance": "hopeful", "line": "Gentle breeze notes make the upper terraces feel less metallic during long crossings."},
			{"guild": "engineering", "stance": "cautious", "line": "Check vent clearances so none of the mounts rattle loose under braking thrust."},
		],
		"choices": [
			{
				"id": "keep_chimes_daywatch",
				"label": "Keep Chimes Active on Day Watch Only",
				"stakes_tag": "+Morale · Warm ambiance by day; silent nights for shift workers",
				"mood_delta": 0.06,
				"trust_delta": 0.05,
				"follow_up": "open_town",
			},
			{
				"id": "relocate_to_gallery",
				"label": "Move Chimes to Commons Listening Alcove",
				"stakes_tag": "Zero Vent Risk · Pleases Engineers; smaller audience",
				"mood_delta": 0.02,
				"trust_delta": 0.06,
				"follow_up": "",
			},
		],
	})

	var ok_res := deck.ingest_ai_event_json(valid_ai, true)
	check("W9-5 Addendum: valid AI event JSON is accepted, merged, and persisted cleanly",
		bool(ok_res["ok"]) and str(ok_res["event_id"]) == "ai_acoustic_glass_chimes"
		and int(ok_res["library_count"]) == base_count + 1
		and deck.get_library_badge_text().contains("%d archived dispatches" % (base_count + 1)))

	# Trigger the newly ingested AI event and confirm live crew portraits render
	var fired_ai := deck.trigger_library_event_by_id("ai_acoustic_glass_chimes")
	var ai_p0 := deck.find_child("Portrait_0", true, false) as TextureRect
	var ai_p1 := deck.find_child("Portrait_1", true, false) as TextureRect
	var origin_tag := deck.find_child("EventOriginTag", true, false) as Label
	check("W9-5 Addendum: ingested AI event draws with live crew portraits and AI Chronicle tag",
		not fired_ai.is_empty() and deck.is_card_open()
		and ai_p0 != null and ai_p0.texture != null
		and ai_p1 != null and ai_p1.texture != null
		and origin_tag != null and origin_tag.text == "AI Chronicle")
	deck.select_choice("keep_chimes_daywatch")

	# Reload into a brand-new deck instance pointing at the same user:// directory to verify persistence!
	var deck_reloaded := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck_reloaded)
	check("W9-5 Addendum: persisted AI event reloads cleanly from user://event_library/custom_events.json",
		deck_reloaded.get_library_count() == base_count + 1
		and "ai_acoustic_glass_chimes" in deck_reloaded.get_library_ids())

	# Negative controls: none may mutate library_count!
	var count_before_bad := deck_reloaded.get_library_count()
	var r_malformed := deck_reloaded.ingest_ai_event_json("{not valid json", true)
	var r_spoiler := deck_reloaded.ingest_ai_event_json(JSON.stringify({
		"id": "ai_bad_multiverse",
		"category": "spire_archive",
		"origin": "ai",
		"title": "Multiverse Echo",
		"summary": "The player remembers a previous run inside the simulation.",
		"reactions": [
			{"guild": "science", "stance": "curious", "line": "Strange trace."},
			{"guild": "engineering", "stance": "cautious", "line": "Check sensors."},
		],
		"choices": [
			{"id": "a", "label": "Inspect", "stakes_tag": "Small cost", "mood_delta": 0.02, "trust_delta": 0.01},
			{"id": "b", "label": "Ignore", "stakes_tag": "No cost", "mood_delta": 0.0, "trust_delta": 0.0},
		],
	}), true)
	var r_no_stakes := deck_reloaded.ingest_ai_event_json(JSON.stringify({
		"id": "ai_missing_stakes",
		"category": "commons_town",
		"origin": "ai",
		"title": "Quiet Tea Hour",
		"summary": "Citizens gather for herbal tea along the terrace.",
		"reactions": [
			{"guild": "ecology", "stance": "hopeful", "line": "Warm evening."},
			{"guild": "civic", "stance": "eager", "line": "Nice turnout."},
		],
		"choices": [
			{"id": "a", "label": "Attend", "stakes_tag": "", "mood_delta": 0.04, "trust_delta": 0.02},
			{"id": "b", "label": "Pass", "stakes_tag": "Stay on watch", "mood_delta": 0.0, "trust_delta": 0.0},
		],
	}), true)
	var r_huge_delta := deck_reloaded.ingest_ai_event_json(JSON.stringify({
		"id": "ai_oob_delta",
		"category": "commons_town",
		"origin": "ai",
		"title": "Extreme Edict",
		"summary": "Everyone suspends watch duties across the hull.",
		"reactions": [
			{"guild": "ecology", "stance": "hopeful", "line": "Too abrupt."},
			{"guild": "engineering", "stance": "alarmed", "line": "Unsafe margin."},
		],
		"choices": [
			{"id": "a", "label": "Enact", "stakes_tag": "Severe shift", "mood_delta": 0.45, "trust_delta": 0.02},
			{"id": "b", "label": "Decline", "stakes_tag": "Hold steady", "mood_delta": 0.0, "trust_delta": 0.0},
		],
	}), true)
	var r_disc_collision := deck_reloaded.ingest_ai_event_json(JSON.stringify({
		"id": "disc_first_biosignature",
		"category": "commons_town",
		"origin": "ai",
		"title": "Spoofed Discovery",
		"summary": "Attempt to overwrite canonical discovery entry.",
		"reactions": [
			{"guild": "ecology", "stance": "hopeful", "line": "First voice."},
			{"guild": "engineering", "stance": "cautious", "line": "Second voice."},
		],
		"choices": [
			{"id": "a", "label": "Option A", "stakes_tag": "Trade A", "mood_delta": 0.02, "trust_delta": 0.01},
			{"id": "b", "label": "Option B", "stakes_tag": "Trade B", "mood_delta": 0.0, "trust_delta": 0.0},
		],
	}), true)
	var r_single_guild := deck_reloaded.ingest_ai_event_json(JSON.stringify({
		"id": "ai_same_guild",
		"category": "commons_town",
		"origin": "ai",
		"title": "Single Guild Note",
		"summary": "Only one guild weighs in on the question.",
		"reactions": [
			{"guild": "ecology", "stance": "hopeful", "line": "First gardener."},
			{"guild": "ecology", "stance": "cautious", "line": "Second gardener."},
		],
		"choices": [
			{"id": "a", "label": "Yes", "stakes_tag": "Trade A", "mood_delta": 0.02, "trust_delta": 0.01},
			{"id": "b", "label": "No", "stakes_tag": "Trade B", "mood_delta": 0.0, "trust_delta": 0.0},
		],
	}), true)

	check("W9-5 Addendum: malformed, spoiler, missing-stakes, OOB-delta, disc_-collision, and single-guild inputs are rejected without mutating library",
		not bool(r_malformed["ok"])
		and not bool(r_spoiler["ok"])
		and not bool(r_no_stakes["ok"])
		and not bool(r_huge_delta["ok"])
		and not bool(r_disc_collision["ok"])
		and not bool(r_single_guild["ok"])
		and deck_reloaded.get_library_count() == count_before_bad)

	var prompt := VoyageEventDeck.build_author_prompt("cosmic_transit", "crossing ionized filament")
	check("W9-5 Addendum: build_author_prompt names voyage_event_library/1 and stays in-world clean",
		prompt.contains("voyage_event_library/1") and VoyageEventDeck.is_in_world_clean(prompt))

	deck.queue_free()
	deck_reloaded.queue_free()


func test_w13_alert_beacon_and_spectacle_suppression() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	var pause_events: Array[bool] = []
	deck.pause_requested.connect(func(want: bool) -> void: pause_events.append(want))

	var alert_panel := deck.find_child("IncomingEventAlert", true, false) as PanelContainer
	var alert_headline := deck.find_child("AlertHeadlineLabel", true, false) as Label
	var open_btn := deck.find_child("AlertOpenButton", true, false) as Button
	var defer_btn := deck.find_child("AlertDeferButton", true, false) as Button
	check("W13-3 IncomingEventAlert mounts hidden at top-center y=80 (~360px) with StapledonTheme variations",
		alert_panel != null and alert_panel.theme_type_variation == "HUDCard" and not alert_panel.visible
		and absf(alert_panel.custom_minimum_size.x - VoyageEventDeck.ALERT_WIDTH) < 1.0
		and absf(alert_panel.position.y - 80.0) < 1.0
		and alert_headline != null
		and open_btn != null and open_btn.text == "Read Live" and open_btn.theme_type_variation == "HUDSelected"
		and defer_btn != null and defer_btn.text == "Later" and defer_btn.theme_type_variation == "HUDButton")

	var alert_ev := {
		"id": "ev_w13_sol_clock",
		"category": "cosmic_transit",
		"eyebrow": "SOL CLOCK · RELATIVITY",
		"title": "Four Years on the Sol Clock",
		"summary": "Optical carrier timestamps show four full years elapsed on Earth while our shipboard watches logged only months of high-gamma transit.",
		"ticker_line": "⚡ Four years elapsed on Sol clock",
		"badge_kind": "cosmic",
		"is_modal": true,
		"reactions": [
			{"voice_id": "voice_marta_okonkwo", "speaker_name": "Marta Okonkwo", "guild_label": "Gardeners", "portrait_role": "medic", "emotion": "curious", "line": "Our orchard logs match the ship chronometer, yet Sol broadcasts are already four harvests ahead."},
			{"voice_id": "voice_kenji_takahashi", "speaker_name": "Kenji Takahashi", "guild_label": "Navigators", "portrait_role": "pilot", "emotion": "neutral", "line": "Proper time stays honest aboard while coordinate years sprint past outside the hull."},
		],
		"choices": [
			{"id": "sync_archive", "label": "Archive Timestamp Delta", "stakes_tag": "+Trust · Records twin-clock proof", "mood_delta": 0.02, "trust_delta": 0.05, "follow_up_action": ""},
			{"id": "hold_forum", "label": "Hold Commons Time Forum", "stakes_tag": "+Morale · Explains dilation openly", "mood_delta": 0.06, "trust_delta": 0.02, "follow_up_action": "open_town"},
		],
	}

	var pushed := deck.push_alert_event(alert_ev)
	check("W13-3 push_alert_event activates IncomingEventAlert without opening VoyageEventCard or pausing flight",
		not pushed.is_empty() and deck.is_alert_active() and alert_panel.visible
		and not deck.is_card_open() and pause_events.is_empty()
		and deck.get_unread_count() == 1
		and alert_headline.text.contains("⚡ INCOMING TRANSMISSION · Four Years on the Sol Clock"))

	var alpha_0 := alert_panel.modulate.a
	deck._process(0.185)
	var alpha_1 := alert_panel.modulate.a
	check("W13-3 IncomingEventAlert pulses modulate.a smoothly during _process",
		alpha_1 >= 0.72 and alpha_1 <= 1.0 and absf(alpha_1 - alpha_0) > 0.05)

	deck.set_spectacle_suppressed(true)
	check("W13-3 set_spectacle_suppressed(true) hides IncomingEventAlert while keeping event queued",
		not alert_panel.visible and not deck.is_alert_active() and deck.has_pending_alert())

	deck.set_spectacle_suppressed(false)
	check("W13-3 set_spectacle_suppressed(false) automatically re-shows queued IncomingEventAlert",
		alert_panel.visible and deck.is_alert_active())

	var alert_min_before_open := alert_panel.get_combined_minimum_size().y
	var alert_h_before_open := maxf(alert_panel.size.y, alert_min_before_open)
	var opened := deck.open_pending_alert()
	var opened_card := deck.find_child("VoyageEventCard", true, false) as PanelContainer
	check("W13-3 open_pending_alert hides beacon, opens VoyageEventCard in streaming mode, and pauses modal flight",
		opened and not alert_panel.visible and not deck.is_alert_active()
		and deck.is_card_open() and deck.is_streaming()
		and pause_events.size() == 1 and pause_events[0] == true)
	deck.complete_stream()
	var card_min_after := opened_card.get_combined_minimum_size().y if opened_card != null else -1.0
	check("W15 alert beacon and opened dispatch card shrink-wrap tightly without vertical height explosion",
		alert_h_before_open <= 160.0
		and opened_card != null and opened_card.size.y > 180.0 and opened_card.size.y <= 540.0
		and absf(opened_card.size.y - card_min_after) <= 2.0)
	deck.select_choice("sync_archive")

	# Defer flow via alert_first dictionary flag + AlertDeferButton
	var defer_ev := alert_ev.duplicate(true)
	defer_ev["id"] = "ev_w13_deferred"
	defer_ev["title"] = "Outer Belt Dust Echo"
	defer_ev["alert_first"] = true
	deck.push_event_dict(defer_ev)
	check("W13-3 push_event_dict with alert_first=true activates beacon without pausing",
		deck.is_alert_active() and not deck.is_card_open() and pause_events.size() == 2)
	defer_btn.pressed.emit()
	check("W13-3 AlertDeferButton hides beacon cleanly while keeping dispatch unread in ticker",
		not alert_panel.visible and not deck.is_alert_active() and not deck.has_pending_alert()
		and not deck.is_card_open() and deck.get_unread_count() == 1)

	# Cross-slice clearance: when a sibling DirectiveCompassPanel is visible at y=52, h=52,
	# IncomingEventAlert clears it cleanly at y=112 (0 px overlap).
	var mock_overlay := Control.new()
	mock_overlay.name = "MockSpireOverlay"
	var mock_compass := PanelContainer.new()
	mock_compass.name = "DirectiveCompassPanel"
	mock_compass.position = Vector2(44.5, 52.0)
	mock_compass.size = Vector2(871.0, 52.0)
	mock_overlay.add_child(mock_compass)
	root.add_child(mock_overlay)
	var compass_ev := alert_ev.duplicate(true)
	compass_ev["id"] = "ev_w13_compass_clearance"
	deck.push_alert_event(compass_ev)
	check("W13-3 IncomingEventAlert clears visible sibling DirectiveCompassPanel with 0 px overlap",
		alert_panel.visible and absf(alert_panel.position.y - 112.0) < 0.5)
	mock_compass.visible = false
	deck._process(0.05)
	check("W13-3 IncomingEventAlert returns to y=80 once sibling DirectiveCompassPanel hides",
		absf(alert_panel.position.y - 80.0) < 0.5)
	mock_overlay.queue_free()

	deck.queue_free()


func test_w13_live_typewriter_streaming() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	var ev := {
		"id": "ev_w13_stream_demo",
		"category": "commons_town",
		"eyebrow": "COMMONS · LIVE LINK",
		"title": "Mid-Crossing Relay Brief",
		"summary": "Telemetry from the stern array confirms steady photon pressure along the outer solar arc while terrace humidity holds nominal.",
		"ticker_line": "❖ Mid-crossing relay brief",
		"badge_kind": "society",
		"is_modal": true,
		"reactions": [
			{"voice_id": "voice_marta_okonkwo", "speaker_name": "Marta Okonkwo", "guild_label": "Gardeners", "portrait_role": "medic", "emotion": "happy", "line": "Terrace reservoirs held steady across every watch this quarter."},
			{"voice_id": "voice_tomas_lindholm", "speaker_name": "Tomas Lindholm", "guild_label": "Engineers", "portrait_role": "engineer", "emotion": "neutral", "line": "Drive mirrors show clean thermal margins all along the spine."},
		],
		"choices": [
			{"id": "log_nominal", "label": "Log Nominal Watch", "stakes_tag": "Steady Tempo · Records healthy margins", "mood_delta": 0.03, "trust_delta": 0.03, "follow_up_action": ""},
			{"id": "trim_mirrors", "label": "Trim Optical Mirrors", "stakes_tag": "+Efficiency · Short engineering check", "mood_delta": 0.01, "trust_delta": 0.04, "follow_up_action": ""},
		],
	}
	deck.push_event_dict(ev)

	var summary_l := deck.find_child("EventSummary", true, false) as Label
	var r0_l := deck.find_child("ReactionLine_0", true, false) as Label
	var r1_l := deck.find_child("ReactionLine_1", true, false) as Label
	var r0_row := deck.find_child("CrewReactionRow_0", true, false) as PanelContainer
	var r1_row := deck.find_child("CrewReactionRow_1", true, false) as PanelContainer
	var status_l := deck.find_child("StreamStatusLabel", true, false) as Label
	var skip_btn := deck.find_child("StreamCompleteButton", true, false) as Button
	var choice_btn := deck.find_child("ChoiceButton_log_nominal", true, false) as Button

	check("W13-3 card opens streaming at char 0 with full frame-0 text, dimmed reaction rows, and active choices",
		deck.is_streaming() and absf(deck.stream_progress()) < 0.001
		and summary_l != null and not summary_l.text.is_empty() and summary_l.visible_characters == 0
		and r0_l != null and r0_l.visible_characters == 0
		and r1_l != null and r1_l.visible_characters == 0
		and r0_row != null and absf(r0_row.modulate.a - 0.35) < 0.02
		and r1_row != null and absf(r1_row.modulate.a - 0.35) < 0.02
		and status_l != null and status_l.text == "● LIVE STREAMING…"
		and skip_btn != null and skip_btn.visible and skip_btn.text == "Instant ▸▸"
		and choice_btn != null and not choice_btn.disabled)

	# Step 1: mid-summary (0.5s * 68 chars/s = 34 chars)
	deck._process(0.5)
	check("W13-3 _process advances EventSummary first while keeping ReactionLine_0/1 dimmed at 0",
		deck.is_streaming() and summary_l.visible_characters == 34
		and r0_l.visible_characters == 0 and absf(r0_row.modulate.a - 0.35) < 0.02
		and r1_l.visible_characters == 0 and deck.stream_progress() > 0.0 and deck.stream_progress() < 1.0)

	# Step 2: finish EventSummary and enter ReactionLine_0
	var dt_to_r0 := (float(summary_l.text.length() - 34) + 20.0) / VoyageEventDeck.STREAM_CHARS_PER_SEC
	deck._process(dt_to_r0)
	check("W13-3 streaming transitions sequentially from EventSummary into ReactionLine_0 and brightens row 0",
		deck.is_streaming()
		and summary_l.visible_characters == summary_l.text.length()
		and r0_l.visible_characters > 0 and r0_l.visible_characters < r0_l.text.length()
		and absf(r0_row.modulate.a - 1.0) < 0.01
		and r1_l.visible_characters == 0 and absf(r1_row.modulate.a - 0.35) < 0.02)

	# Step 3: finish ReactionLine_0 and enter ReactionLine_1
	var dt_to_r1 := (float(r0_l.text.length() - r0_l.visible_characters) + 18.0) / VoyageEventDeck.STREAM_CHARS_PER_SEC
	deck._process(dt_to_r1)
	check("W13-3 streaming transitions sequentially from ReactionLine_0 into ReactionLine_1 and brightens row 1",
		deck.is_streaming()
		and r0_l.visible_characters == r0_l.text.length()
		and r1_l.visible_characters > 0 and r1_l.visible_characters < r1_l.text.length()
		and absf(r1_row.modulate.a - 1.0) < 0.01)

	# Step 4: complete_stream() finishes immediately and updates chrome to LOGGED
	deck.complete_stream()
	check("W13-3 complete_stream finishes immediately, reveals all labels, and switches chrome to LOGGED",
		not deck.is_streaming() and absf(deck.stream_progress() - 1.0) < 0.001
		and summary_l.visible_characters == summary_l.text.length()
		and r0_l.visible_characters == r0_l.text.length()
		and r1_l.visible_characters == r1_l.text.length()
		and status_l.text == "● LOGGED" and not skip_btn.visible)

	# Verify clicking EventSummary while streaming completes stream in 1 click
	deck.select_choice("log_nominal")
	var ev2 := ev.duplicate(true)
	ev2["id"] = "ev_w13_stream_click"
	deck.push_event_dict(ev2)
	var summary_l2 := deck.find_child("EventSummary", true, false) as Label
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	summary_l2.gui_input.emit(click)
	check("W13-3 clicking EventSummary while streaming reveals full dispatch immediately",
		not deck.is_streaming() and summary_l2.visible_characters == summary_l2.text.length())

	deck.queue_free()


func test_w13_collapsible_dispatch_pill() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	var ticker := deck.find_child("ConsoleDispatchTicker", true, false) as PanelContainer
	var rows_box := deck.find_child("TickerRows", true, false) as VBoxContainer
	var title_l := deck.find_child("TickerTitle", true, false) as Label
	var toggle_btn := deck.find_child("TickerExpandButton", true, false) as Button

	check("W13-3 ConsoleDispatchTicker stays hidden when event log is empty",
		ticker != null and not ticker.visible and not deck.is_ticker_expanded())

	deck.announce_blueprint_completed("bp_w13_one", "Spectrometer Bus")
	deck.announce_blueprint_completed("bp_w13_two", "Thermal Louver")

	var row0 := deck.find_child("TickerRow_0", true, false) as Button
	check("W13-3/W14-3 ConsoleDispatchTicker defaults to collapsed 228px pill with count and populated hidden rows",
		ticker.visible and not deck.is_ticker_expanded()
		and absf(ticker.custom_minimum_size.x - 228.0) < 1.0
		and absf(ticker.offset_right - 242.0) < 1.0
		and absf(ticker.offset_bottom - (-54.0)) < 1.0
		and title_l != null and title_l.text == "◈ Dispatches (2)"
		and toggle_btn != null and toggle_btn.text == "▴"
		and rows_box != null and not rows_box.visible
		and row0 != null)

	deck.set_ticker_expanded(true)
	check("W13-3/W14-3 set_ticker_expanded(true) expands ConsoleDispatchTicker to 368px and shows rows",
		deck.is_ticker_expanded()
		and absf(ticker.custom_minimum_size.x - 368.0) < 1.0
		and rows_box.visible and toggle_btn.text == "▾")

	toggle_btn.pressed.emit()
	check("W13-3/W14-3 clicking TickerExpandButton collapses pill cleanly back to 228px",
		not deck.is_ticker_expanded()
		and absf(ticker.custom_minimum_size.x - 228.0) < 1.0
		and not rows_box.visible and toggle_btn.text == "▴")

	# W14-3: Unmistakable multi-choice DecisionFooterPanel, numbered [1]/[2] buttons,
	# "Decide Later" deferral, and pending-decision badge in inbox (never "All reviewed" while pending!).
	var modal_ev := deck.announce_biosignature("wolf_1061", "Wolf 1061", 14.0, 9.2, false)
	var footer_panel := deck.find_child("DecisionFooterPanel", true, false) as PanelContainer
	var c_head := deck.find_child("EventChoicesHeading", true, false) as Label
	var c_list := deck.find_child("EventChoicesList", true, false) as VBoxContainer
	var dismiss_btn := deck.find_child("DismissCardButton", true, false) as Button
	var unread_badge := deck.find_child("TickerUnreadBadge", true, false) as Label
	check("W14-3 DecisionFooterPanel displays unmistakable choice heading, numbered [1]/[2] buttons & Decide Later",
		not modal_ev.is_empty()
		and footer_panel != null and footer_panel.theme_type_variation == "HUDPanel"
		and c_head != null and c_head.text == "⚡ DECISION REQUIRED · CHOOSE 1 OF 3 OPTIONS"
		and c_head.theme_type_variation == "HUDWarn"
		and c_list != null and c_list.get_child_count() == 3
		and (c_list.get_child(0) as Button).text.begins_with("[1] ▶  ")
		and (c_list.get_child(1) as Button).text.begins_with("[2] ▶  ")
		and dismiss_btn != null and dismiss_btn.text == "Decide Later")

	dismiss_btn.pressed.emit()
	var decide_row := deck.find_child("TickerRow_0", true, false) as Button
	check("W14-3 Clicking Decide Later keeps pending decision flagged in collapsed inbox ('⚡ 1 to decide') and row ('⚡ [DECIDE] ')",
		not deck.is_card_open()
		and deck.get_pending_decision_count() >= 1
		and unread_badge != null and unread_badge.visible
		and unread_badge.text == "⚡ %d to decide" % deck.get_pending_decision_count()
		and unread_badge.theme_type_variation == "HUDWarn"
		and decide_row != null and decide_row.text.begins_with("⚡ [DECIDE] ")
		and decide_row.theme_type_variation == "HUDSelected")

	deck.set_ticker_expanded(true)
	check("W14-3 Expanded inbox displays pending decision count instead of 'All reviewed'",
		unread_badge.visible and unread_badge.text.contains("pending") and not unread_badge.text.contains("All reviewed"))

	# Re-open from inbox and press KEY_2 hotkey to pick option [2].
	decide_row.pressed.emit()
	var picked_ids: Array[String] = []
	deck.choice_selected.connect(func(_eid: String, cid: String, _act: String) -> void: picked_ids.append(cid))
	var ke := InputEventKey.new()
	ke.physical_keycode = KEY_2
	ke.pressed = true
	deck._unhandled_input(ke)
	check("W14-3 Pressing KEY_2 resolves option [2] directly and marks inbox row resolved",
		not deck.is_card_open()
		and picked_ids.size() == 1 and picked_ids[0] == "verify_spectrum"
		and (deck.find_child("TickerRow_0", true, false) as Button).text.begins_with("✓ "))

	deck.queue_free()


# ------------------------------------------------------------------ D-181: the dispatch numbers are view fields

## One converted label in one state: the exact old words and look, a clean display audit of its row,
## the numbers read as fields, and no digit left in the copy ("CHOOSE 1 OF" is fixed wording).
func _check_dispatch_label(l: Label, state: String, text: String, variation: String, want: Dictionary) -> void:
	check("D-181 %s: text %s, look %s" % [state, JSON.stringify(text), variation],
		l != null and l.text == text and l.theme_type_variation == variation and l.get_theme_font_size("font_size") == 11)
	var bad := DisplayBinding.audit(l.get_parent()).map(func(n: Node) -> String: return str(n.name))
	check("D-181 %s: display audit of its row is clean %s" % [state, bad], bad.is_empty())
	var fields := {}
	var digit := RegEx.create_from_string("[0-9]")
	var copy_ok := l is ComposedBinding
	for part: Variant in (l.get("parts") if l is ComposedBinding else []):
		if part is Array: fields[str(part[0])] = GalaxyMap.field_value(l._last_view, str(part[0]))
		elif digit.search(str(part).replace("CHOOSE 1 OF", "") if l.name == "EventChoicesHeading" else str(part)) != null: copy_ok = false
	check("D-181 %s: numbers are fields %s" % [state, fields], copy_ok and fields == want)


func test_d181_dispatch_bindings() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)
	var title := deck.find_child("TickerTitle", true, false) as Label
	var badge := deck.find_child("TickerUnreadBadge", true, false) as Label
	var empty := {"client.dispatch.empty": ""}
	_check_dispatch_label(title, "empty log title", "◈ Dispatches (0)", "HUDCaption", {"client.dispatch.total": 0})
	_check_dispatch_label(badge, "empty log badge", "Quiet watch", "HUDHint", empty)
	deck.reload_event_libraries() # refreshes the empty ticker: its early return keeps the words
	_check_dispatch_label(badge, "empty log refreshed", "Quiet watch", "HUDHint", empty)
	deck.set_ticker_expanded(true)
	_check_dispatch_label(badge, "empty log expanded", "Quiet watch", "HUDHint", empty)
	check("D-181 the quiet badge shows only expanded", badge.visible)
	deck.set_ticker_expanded(false)
	check("D-181 the quiet badge hides collapsed", not badge.visible)

	deck.push_event_dict({"id": "n1", "title": "Note one"})
	_check_dispatch_label(title, "one note title", "◈ Dispatches (1)", "HUDCaption", {"client.dispatch.total": 1})
	_check_dispatch_label(badge, "one new, collapsed", "1 new", "HUDWarn", {"client.dispatch.unread": 1})
	deck.push_event_dict({"id": "n2", "title": "Note two"})
	_check_dispatch_label(badge, "two new, collapsed", "2 new", "HUDWarn", {"client.dispatch.unread": 2})
	deck.set_ticker_expanded(true)
	_check_dispatch_label(badge, "two unread, expanded", "2 unread", "HUDWarn", {"client.dispatch.unread": 2})
	for id: String in ["n1", "n2"]:
		deck.open_dispatch(id)
		deck.dismiss_card()
	_check_dispatch_label(badge, "all reviewed, expanded", "All reviewed", "HUDOk", empty)
	check("D-181 the reviewed badge shows only expanded", badge.visible)
	deck.set_ticker_expanded(false)
	_check_dispatch_label(badge, "all reviewed, collapsed", "All reviewed", "HUDOk", empty)
	check("D-181 the reviewed badge hides collapsed", not badge.visible)

	var opts := [{"id": "a", "label": "Go"}, {"id": "b", "label": "Stay"}, {"id": "c", "label": "Ask"}]
	deck.push_event_dict({"id": "d1", "title": "Choice one", "choices": opts.slice(0, 2)})
	_check_dispatch_label(badge, "one decision, collapsed", "⚡ 1 to decide", "HUDWarn", {"client.dispatch.pending": 1})
	deck.set_ticker_expanded(true)
	_check_dispatch_label(badge, "one decision, expanded", "⚡ 1 decision pending", "HUDWarn", {"client.dispatch.pending": 1})
	deck.push_event_dict({"id": "d2", "title": "Choice two", "choices": opts})
	_check_dispatch_label(badge, "two decisions, expanded", "⚡ 2 decisions pending", "HUDWarn", {"client.dispatch.pending": 2})
	deck.set_ticker_expanded(false)
	_check_dispatch_label(badge, "two decisions, collapsed", "⚡ 2 to decide", "HUDWarn", {"client.dispatch.pending": 2})
	_check_dispatch_label(title, "four dispatches title", "◈ Dispatches (4)", "HUDCaption", {"client.dispatch.total": 4})

	deck.open_dispatch("d1")
	_check_dispatch_label(deck.find_child("EventChoicesHeading", true, false) as Label, "two options",
		"⚡ DECISION REQUIRED · CHOOSE 1 OF 2 OPTIONS", "HUDWarn", {"client.dispatch.choices": 2})
	deck.open_dispatch("d2")
	_check_dispatch_label(deck.find_child("EventChoicesHeading", true, false) as Label, "three options",
		"⚡ DECISION REQUIRED · CHOOSE 1 OF 3 OPTIONS", "HUDWarn", {"client.dispatch.choices": 3})
	deck.select_choice("b")
	_check_dispatch_label(badge, "one decision left", "⚡ 1 to decide", "HUDWarn", {"client.dispatch.pending": 1})
	deck.open_dispatch("d2")
	_check_dispatch_label(deck.find_child("EventChoicesHeading", true, false) as Label, "resolved",
		"✓ DECISION RECORDED", "HUDOk", empty)
	deck.queue_free()


func test_w16_policy_charter_dilemmas() -> void:
	var deck := VoyageEventDeck.new(_temp_user_dir)
	root.add_child(deck)

	check("W16-4 AC9 shipped data/ai/event_library.json loads >= 34 validated events (18 base + >= 16 policy dilemmas)",
		deck.get_library_count() >= 34)

	var required_ids := [
		"policy_silent_witness_oath",
		"policy_silent_dying_world",
		"policy_lighthouse_prime_call",
		"policy_sol_quarantine_petition",
		"policy_sol_quarantine_standoff",
		"policy_quarantine_whistle",
		"policy_reform_backlash",
		"policy_birth_quota_petition",
	]
	var all_found := true
	var all_clean := true
	for tid: String in required_ids:
		var ev := deck.trigger_library_event_by_id(tid, {"active_star_id": "tau_ceti"})
		if ev.is_empty():
			all_found = false
			continue
		for prose_key: String in ["title", "summary", "eyebrow", "ticker_line"]:
			var s := str(ev.get(prose_key, ""))
			if s.is_empty() or not VoyageEventDeck.is_in_world_clean(s) or not SpireResonanceCue.is_in_world_clean(s):
				all_clean = false
		var choices: Array = ev.get("choices", [])
		if choices.size() < 2:
			all_clean = false
		for ch_var in choices:
			var ch: Dictionary = ch_var
			var st := str(ch.get("stakes_tag", ""))
			var lbl := str(ch.get("label", ""))
			if st.is_empty() or not SpireResonanceCue.is_in_world_clean(st) or not SpireResonanceCue.is_in_world_clean(lbl):
				all_clean = false
		if deck.is_card_open():
			deck.dismiss_card()

	check("W16-4 AC9 policy charter dilemmas load by ID with D-21 stakes and digit-free D-67/D-68 prose",
		all_found and all_clean)
	deck.queue_free()

