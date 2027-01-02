extends SceneTree
## Wave-10 Slice 4 (W10-3) Live Sidecar Integration Test:
## Drives a real SimBridge (SESSION_MINOR == 21, CIVIC_MINOR == 21) through:
##   - hello(2.21) + new_game emitting full `world["civic"]`
##   - zero-dtau non-civic tick omitting `"civic"` (delta memoization fast path)
##   - civic_curriculum, civic_birth_policy, civic_beds, civic_festival
##   - civic_fabricate + multi-year dtau ticks completing fabrication with 0.0 kg external mass
##   - civic_beam_earth + light-cone delivery raising earth_salvation_readiness
##   - civic_contact_action (decode + stance) staying strictly D-68 clean
##   - civic_event_choice resolving live triggered VoyageEvent
##   - mixed core + civic intents verifying exact original refusal index mapping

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


func _find_first_event(events_sec: Dictionary) -> Dictionary:
	var modal: Variant = events_sec.get("active_modal", null)
	if modal is Dictionary and not (modal as Dictionary).is_empty():
		return modal as Dictionary
	var recent: Variant = events_sec.get("recent", [])
	if recent is Array and not (recent as Array).is_empty():
		var first: Variant = (recent as Array)[0]
		if first is Dictionary:
			return first as Dictionary
	return {}


func _run() -> void:
	check("W10-3: SimBridge.CIVIC_MINOR == 21 and SESSION_MINOR >= CIVIC_MINOR",
		SimBridge.CIVIC_MINOR == 21 and SimBridge.SESSION_MINOR == 21 and SimBridge.SESSION_MINOR >= SimBridge.CIVIC_MINOR)

	var sim := SimBridge.new()
	sim.want_minor = SimBridge.SESSION_MINOR
	var started := sim.start()
	check("W10-3: SimBridge starts and negotiates protocol 2.21",
		started and int(sim.hello_reply.get("proto", {}).get("minor", 0)) == SimBridge.CIVIC_MINOR)
	if not started:
		print("protocol-221: %d passed, %d failures" % [passes, failures])
		quit(1)
		return

	var ng_ok := sim.new_game(42, "sol", false)
	var civic0: Variant = sim.world.get("civic", {})
	var town0: Dictionary = civic0.get("town", {}) if civic0 is Dictionary else {}
	var contact0: Dictionary = civic0.get("contact", {}) if civic0 is Dictionary else {}
	var events0: Dictionary = civic0.get("events", {}) if civic0 is Dictionary else {}
	var avail_kg_0 := float(sim.world.get("ledger", {}).get("available_kg", 0.0))
	check("W10-3: new_game at 2.21 emits full world['civic'] (town/contact/events, 1000 pop, 0 external mass)",
		ng_ok and civic0 is Dictionary and sim.civic == civic0
		and int(town0.get("total_headcount", 0)) == 1000
		and int(town0.get("alive_voices", 0)) == 8
		and bool(contact0.get("earth_in_beam", false))
		and is_equal_approx(float(contact0.get("external_mass_transferred_kg", 1.0)), 0.0)
		and int(events0.get("count", -1)) == 0)

	# Delta memoization: zero-dtau tick with zero civic intents omits `"civic"` from changes!
	var idle_ok := sim.send([], 0.0)
	check("W10-3: zero-dtau non-civic tick omits 'civic' from delta changes",
		idle_ok and not sim.state.get("changes", {}).has("civic") and sim.last_refused.is_empty())

	# 1. Curriculum change + minor-lock refusal check.
	var curr_ok := sim.civic_curriculum("xenolinguistics_philosophy")
	check("W10-3: civic_curriculum updates world['civic'].town.primary_curriculum live",
		curr_ok and sim.last_refused.is_empty()
		and str(sim.world["civic"]["town"]["primary_curriculum"]) == "xenolinguistics_philosophy")

	var locked_ok := sim.civic_curriculum("xenolinguistics_philosophy", "closed_loop_ecology")
	check("W10-3: civic_curriculum refuses minor before bp_quantum_lattice_slot3",
		locked_ok and sim.last_refused.size() == 1
		and int(sim.last_refused[0].get("i", -1)) == 0
		and str(sim.last_refused[0].get("reason", "")) == "civic:minor_curriculum_locked")

	# 2. Birth policy, beds, festival + invalid beds refusal check.
	var bp_ok := sim.civic_birth_policy("encourage")
	var beds_ok := sim.civic_beds(40, 25, 10, 25)
	var fest_ok := sim.civic_festival()
	check("W10-3: civic_birth_policy, civic_beds, and civic_festival update town state live",
		bp_ok and beds_ok and fest_ok and sim.last_refused.is_empty()
		and str(sim.world["civic"]["town"]["birth_policy"]) == "encourage"
		and int(sim.world["civic"]["town"]["commons_beds"]["staple_pct"]) == 40
		and int(sim.world["civic"]["town"]["commons_beds"]["water_membrane_pct"]) == 25)

	var bad_beds_ok := sim.civic_beds(50, 10, 10, 10)
	check("W10-3: civic_beds refuses percentages not summing to 100",
		bad_beds_ok and sim.last_refused.size() == 1
		and str(sim.last_refused[0].get("reason", "")) == "civic:invalid_beds_sum")

	# 3. Blueprint fabrication + multi-year dtau ticks.
	var fab_ok := sim.civic_fabricate("bp_lincos_correlator")
	var in_prog: Variant = sim.world["civic"]["town"]["blueprints"].get("in_progress", null)
	check("W10-3: civic_fabricate queues bp_lincos_correlator in blueprints.in_progress",
		fab_ok and sim.last_refused.is_empty() and in_prog is Dictionary
		and str((in_prog as Dictionary).get("id", "")) == "bp_lincos_correlator")

	var ticks_ok := true
	for _i in 3:
		ticks_ok = ticks_ok and sim.send([], 1.0)
	var town3: Dictionary = sim.world["civic"]["town"]
	var fabricated3: Array = town3["blueprints"]["fabricated"]
	var unlocks3: Dictionary = town3["blueprints"]["unlocks"]
	var avail_kg_3 := float(sim.world.get("ledger", {}).get("available_kg", 0.0))
	check("W10-3: multi-year dtau ticks advance year_tau, complete fabrication, grow pop, keep D-11 zero external mass",
		ticks_ok and int(town3.get("year_tau", 0)) == 3
		and int(town3.get("total_headcount", 0)) > 1000
		and fabricated3.has("bp_lincos_correlator")
		and bool(unlocks3.get("lincos_correlator", false))
		and is_equal_approx(avail_kg_3, avail_kg_0))

	# 4. Two-way Earth R&D beam + light-cone delivery.
	var readiness_before := float(sim.world["civic"]["contact"]["earth_salvation_readiness"])
	var beam_ok := sim.civic_beam_earth("alien_gr_science")
	var sent_after_beam := int(sim.world["civic"]["contact"]["sol_beams_sent"])
	var deliv_tick_ok := sim.send([], 1.0)
	var readiness_after := float(sim.world["civic"]["contact"]["earth_salvation_readiness"])
	var deliv_count := int(sim.world["civic"]["contact"]["sol_beams_delivered"])
	check("W10-3: civic_beam_earth queues and delivers Sol beam raising earth_salvation_readiness",
		beam_ok and deliv_tick_ok and sent_after_beam == 1 and deliv_count >= 1
		and readiness_after > readiness_before)

	# 5. Orbital contact decode + stance perturbation.
	var dec_ok := sim.civic_contact_action("tau_ceti", "decode", "deep")
	var conf_after_dec := float(sim.world["civic"]["contact"]["active_target_decoding"].get("translation_confidence", 0.0))
	var stance_ok := sim.civic_contact_action("tau_ceti", "stance", "share_map")
	var hosts_after: Array = sim.world["civic"]["contact"]["known_hosts"]
	check("W10-3: civic_contact_action decodes carrier and perturbs galactic contact network",
		dec_ok and stance_ok and sim.last_refused.is_empty()
		and conf_after_dec > 8.0 and hosts_after.size() >= 1
		and str(sim.world["civic"]["contact"]["active_host_id"]) == "tau_ceti")

	# 6. Resolve live triggered VoyageEvent via civic_event_choice.
	var ev := _find_first_event(sim.world["civic"]["events"])
	var ev_id := str(ev.get("id", ""))
	var ev_choices: Array = ev.get("choices", []) if ev.get("choices") is Array else []
	var ch_id := str((ev_choices[0] as Dictionary).get("id", "")) if not ev_choices.is_empty() and ev_choices[0] is Dictionary else ""
	var choice_ok := ev_id != "" and ch_id != "" and sim.civic_event_choice(ev_id, ch_id)
	var resolved_found := false
	for item in sim.world["civic"]["events"].get("recent", []):
		if item is Dictionary and str((item as Dictionary).get("id", "")) == ev_id and str((item as Dictionary).get("resolved_choice_id", "")) == ch_id:
			resolved_found = true
	check("W10-3: civic_event_choice resolves live triggered VoyageEvent cleanly",
		choice_ok and sim.last_refused.is_empty() and resolved_found)

	# 7. Mixed core + civic intents preserve exact original refusal indices!
	var mixed_ok := sim.send([
		SimBridge.civic_beds_intent(50, 10, 10, 10),
		{"k": "commit", "plan_id": 999},
		SimBridge.civic_curriculum_intent("earth_heritage")
	], 0.0)
	check("W10-3: mixed core + civic intents map refusal indices accurately (0=civic, 1=core, 2=applied)",
		mixed_ok and sim.last_refused.size() == 2
		and int(sim.last_refused[0].get("i", -1)) == 0
		and str(sim.last_refused[0].get("reason", "")) == "civic:invalid_beds_sum"
		and int(sim.last_refused[1].get("i", -1)) == 1
		and str(sim.last_refused[1].get("reason", "")) == "stale_plan"
		and str(sim.world["civic"]["town"]["primary_curriculum"]) == "earth_heritage")

	# 8. W16-4 Charter policies, D-21 reversal previews, unknown doctrine refusals, and Charter Breach/Kept tracking.
	var town_pre_pol: Dictionary = sim.world["civic"]["town"]
	var contact_pre_pol: Dictionary = sim.world["civic"]["contact"]
	check("W16-4: civic.town exposes first_contact_policy, info_transparency_policy, entrenchment, and D-21 reversal_previews",
		str(town_pre_pol.get("first_contact_policy", "")) == "silent_witness"
		and str(town_pre_pol.get("info_transparency_policy", "")) == "open_commons"
		and town_pre_pol.get("entrenchment") is Dictionary
		and town_pre_pol.get("reversal_previews") is Dictionary
		and str(contact_pre_pol.get("last_charter_verdict", "")) == "charter_breached"
		and int(contact_pre_pol.get("last_charter_trust_delta_pct", 0)) < 0)

	var pol_ok := sim.civic_policy("sol_quarantine", "bridge_quarantine")
	var town_post_pol: Dictionary = sim.world["civic"]["town"]
	var entr_post: Dictionary = town_post_pol.get("entrenchment", {})
	check("W16-4: civic_policy updates first_contact_policy and info_transparency_policy, resets entrenchment, sets friction",
		pol_ok and sim.last_refused.is_empty()
		and str(town_post_pol.get("first_contact_policy", "")) == "sol_quarantine"
		and str(town_post_pol.get("info_transparency_policy", "")) == "bridge_quarantine"
		and is_equal_approx(float(entr_post.get("first_contact", 1.0)), 0.0)
		and is_equal_approx(float(entr_post.get("transparency", 1.0)), 0.0)
		and int(entr_post.get("transition_friction_years", 0)) >= 1)

	var bad_pol_ok := sim.civic_contact_policy("bogus_doctrine")
	check("W16-4: civic_contact_policy refuses unknown doctrine with civic:unknown_contact_policy",
		bad_pol_ok and sim.last_refused.size() == 1
		and str(sim.last_refused[0].get("reason", "")) == "civic:unknown_contact_policy"
		and str(sim.world["civic"]["town"]["first_contact_policy"]) == "sol_quarantine")

	sim.stop()
	print("protocol-221: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)
