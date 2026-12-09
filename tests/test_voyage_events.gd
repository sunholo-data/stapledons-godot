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
	check("W9-5 ConsoleDispatchTicker (HUDPanel) and hidden VoyageEventCard (HUDCard, ~560px) mount cleanly",
		ticker != null and ticker.theme_type_variation == "HUDPanel"
		and card != null and card.theme_type_variation == "HUDCard" and not card.visible
		and absf(card.custom_minimum_size.x - 560.0) < 1.0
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
