extends SceneTree
## R2-CREW-WORK W2 + W4 & R2-ARCHIVE-NPC A2 + A3 verification (tests/test_crew_work_and_archive_npc.gd):
##   - W2 "Stay a while" controls: one_day, one_week, until_done; two-press confirm (NT1);
##     immediate halt on crew holds or Archive dispute holds; hidden in transit; zero digits (D-21)
##   - W4 Ship-system consequences across all 4 systems: navigation_prep (leg plot readiness),
##     drive_seal (thermal headroom / GR heat multiplier), comms_calibration (link window margin),
##     and archive_integrity_pass (raising Archive memory integrity)
##   - A2 Special Archive Crew Card pinned at top of CrewConsole: integrity & confidence bars
##     (no fatigue/stress), named crew trust/doubt readout ("Ligaya Reyes trusts it · Andrei Shevchenko doubts it"),
##     no Offer button, "Ask the Archive at the terminal" navigation action, Archive dispute hold
##     ("Back the Archive" vs "Back the crew") with two-press confirm and trust-coupling preview
##   - A3 Spire Presence visual (ArchivePresenceView + interior/archive_presence.gdshader) & ArchiveAsk:
##     all 5 canonical states (listening, answering, unsure, failing, the_spire), StapledonTheme
##     compliance, and D-67/D-68 in-world wording
## Run: make archive-npc-ui-test

var passes := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/crew/console_v2/%s.json" % name))


func texts(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "", true, false):
		if c is Label:
			out.append((c as Label).text)
		elif c is Button:
			out.append((c as Button).text)
	return out


func _initialize() -> void:
	test_w2_stay_a_while()
	test_w4_ship_system_consequences()
	test_a2_special_archive_card_and_dispute()
	test_a3_spire_presence_and_archive_ask()
	print("archive-npc-ui: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func test_w2_stay_a_while() -> void:
	var c := CrewConsole.new()
	root.add_child(c)
	c.show_crew(fixture("working"))
	var stays := []
	var emitted := []
	c.stay_requested.connect(func(mode: String, days: int) -> void: stays.append({"mode": mode, "days": days}))
	c.intents.connect(func(l: Array) -> void: emitted.append(l))

	var b_day := c.find_child("Stay_one_day", true, false) as Button
	var b_week := c.find_child("Stay_one_week", true, false) as Button
	var b_done := c.find_child("Stay_until_done", true, false) as Button
	check("W2 Stay a while controls appear on CrewConsole at a stop (one_day, one_week, until_done)",
		b_day != null and b_week != null and b_done != null and not b_day.disabled and not b_week.disabled and not b_done.disabled)
	check("W2 stay_span_days computes 1 day, 7 days, and working task remaining days (%d)" % c.stay_span_days("until_done"),
		c.stay_span_days("one_day") == 1 and c.stay_span_days("one_week") == 7 and c.stay_span_days("until_done") > 0)

	# NT1 two-press confirm on one_week
	var first := c.press("stay:one_week")
	check("W2 Stay one week arms on first press with zero intents emitted",
		first.is_empty() and c.armed == "stay:one_week" and stays.is_empty() and emitted.is_empty()
		and (c.find_child("Stay_one_week", true, false) as Button).text == "Confirm: Stay one week")
	var second := c.press("stay:one_week")
	check("W2 Stay one week confirms on second press, emits stay_requested & stay_a_while intent",
		second.size() == 1 and second[0].get("k") == "stay_a_while" and int(second[0].get("days", 0)) == 7
		and stays.size() == 1 and stays[0]["mode"] == "one_week" and int(stays[0]["days"]) == 7
		and emitted.size() == 1)

	# Confirm until_done completes active work span
	var rem := c.stay_span_days("until_done")
	c.press("stay:until_done")
	var done_sent := c.press("stay:until_done")
	check("W2 Stay until current work finishes emits exact remaining working days (%d)" % rem,
		done_sent.size() == 1 and str(done_sent[0].get("mode")) == "until_done" and int(done_sent[0].get("days")) == rem)

	# Crew hold immediately halts & disables Stay a while
	var held_fx := fixture("hold")
	c.show_crew(held_fx)
	c.end_call()
	var held_day := c.find_child("Stay_one_day", true, false) as Button
	var held_try := c.press("stay:one_day") + c.press("stay:one_day")
	check("W2 Stay a while halts immediately and disables when any crew hold is active",
		c.has_open_hold() and held_day != null and held_day.disabled and held_try.is_empty())

	# In transit (not at stop): StayWhileBar is hidden
	c.show_crew(fixture("board"))
	c.set_at_stop(false)
	check("W2 Stay a while controls hide when ship is in transit (not parked at a stop)",
		c.find_child("StayWhileBar", true, false) == null and c.press("stay:one_day").is_empty())
	c.queue_free()


func test_w4_ship_system_consequences() -> void:
	var board := fixture("board")
	var base := CrewConsole.compute_work_effects(board, [], 0)
	var full := CrewConsole.compute_work_effects(board, ["navigation_prep", "drive_seal", "comms_calibration", "archive_integrity_pass"], 0)
	var unworked := CrewConsole.compute_work_effects(board, [], 600)

	check("W4 navigation_prep removes leg correction days (plotted 0%% vs unplotted %.2f%%)" % float(unworked["leg_correction_pct"]),
		int(base["course"]) == 50 and int(full["course"]) == 80 and str(full["course_word"]) == "plotted"
		and float(full["leg_correction_pct"]) == 0.0 and float(unworked["leg_correction_pct"]) > 4.0)
	check("W4 drive_seal improves GR thermal headroom (+20%%, 0.80x heat vs strained %.2fx)" % float(unworked["gr_heat_multiplier"]),
		int(full["drive"]) == 80 and str(full["drive_word"]) == "sealed"
		and int(full["drive_headroom_pct"]) == 20 and absf(float(full["gr_heat_multiplier"]) - 0.80) < 0.001
		and bool(full["top_speed_allowed"]) and not bool(unworked["top_speed_allowed"]))
	check("W4 comms_calibration raises antenna link window margin (+25%%) and queues Earth reply",
		int(full["comms"]) == 80 and str(full["comms_word"]) == "calibrated"
		and int(full["link_margin_pct"]) == 25 and int(full["messages_queued"]) == 1 and int(unworked["link_margin_pct"]) < 0)
	check("W4 archive_integrity_pass yields +12 Archive memory integrity repair",
		int(full["archive_score"]) == 80 and int(full["archive_integrity_gain"]) == 12)

	# Live CrewConsole integration: applying completed work updates visible readouts & Archive integrity bar
	var c := CrewConsole.new()
	root.add_child(c)
	c.set_archive_state({
		"integrity": 68,
		"confidence": 74,
		"crew_trust": [
			{"id": "medic", "name": "Ligaya Reyes", "trust": 76},
			{"id": "engineer", "name": "Andrei Shevchenko", "trust": 28},
		],
	})
	c.show_crew(board)
	c.apply_completed_work("navigation_prep")
	c.apply_completed_work("drive_seal")
	c.apply_completed_work("comms_calibration")
	c.apply_completed_work("archive_integrity_pass")

	var int_bar := c.find_child("Bar_integrity", true, false) as ProgressBar
	var ts := texts(c)
	check("W4 completed work updates all 4 ship-system readouts on CrewConsole and raises Archive integrity (68 -> %d)" % int(int_bar.value),
		ts.has("Course: plotted") and ts.has("Drive: sealed") and ts.has("Link: calibrated") and ts.has("Archive: intact")
		and int_bar != null and int(int_bar.value) == 80)
	check("D-21 CrewConsole board keeps zero digits with Archive Card, Stay a while, and W4 readouts active",
		ts.all(func(t: String) -> bool: return not RegEx.create_from_string("[0-9]").search(t)))
	c.queue_free()


func test_a2_special_archive_card_and_dispute() -> void:
	var c := CrewConsole.new()
	root.add_child(c)
	var arch_state := {
		"integrity": 82,
		"confidence": 74,
		"coupling_enabled": true,
		"crew_trust": [
			{"id": "medic", "name": "Ligaya Reyes", "trust": 76},
			{"id": "engineer", "name": "Andrei Shevchenko", "trust": 28},
			{"id": "pilot", "name": "Hassan Hamdan", "trust": 52},
		],
		"dispute": {
			"id": "hold-archive-01",
			"challenger_id": "engineer",
			"challenger_name": "Andrei Shevchenko",
			"topic": "radiator_log",
			"detail": "Andrei says the Archive dropped three watch entries from the radiator log.",
		},
	}
	c.set_archive_state(arch_state)
	c.show_crew(fixture("board"))

	var card := c.find_child("ArchiveCrewCard", true, false) as ArchiveCrewCard
	var roster := c.find_child("Roster", true, false)
	check("A2 Special Archive Card is pinned above the Roster (not inside Roster as a human row)",
		card != null and roster != null and card.get_index() < roster.get_index()
		and roster.get_child_count() == 5 and card.find_child("Bar_integrity", true, false) is ProgressBar
		and card.find_child("Bar_confidence", true, false) is ProgressBar
		and card.find_child("Bar_stress", true, false) == null
		and card.find_child("Bar_fatigue", true, false) == null)

	var trust_lbl := card.find_child("ArchiveTrustReadout", true, false) as Label
	var ask_btn := card.find_child("AskArchiveTerminal", true, false) as Button
	check("A2 Archive Card shows named crew trust/doubt readout and 'Ask the Archive at the terminal' (no Offer)",
		trust_lbl != null and trust_lbl.text == "Ligaya Reyes trusts it · Andrei Shevchenko doubts it"
		and ask_btn != null and ask_btn.text == "Ask the Archive at the terminal"
		and card.find_child("Offer_archive", true, false) == null)

	var asked_terminal := [false]
	c.archive_terminal_requested.connect(func() -> void: asked_terminal[0] = true)
	var nav_res := c.press("archive:ask")
	check("A2 'Ask the Archive at the terminal' emits navigation signal and zero sim intents",
		asked_terminal[0] and nav_res.is_empty())

	# Archive dispute hold: Back the Archive vs Back the crew with trust coupling preview & two-press confirm
	var preview_lbl := card.find_child("ArchiveCouplingPreview", true, false) as Label
	var back_arch := card.find_child("BackArchiveButton", true, false) as Button
	var back_crew := card.find_child("BackCrewButton", true, false) as Button
	check("A2 Archive dispute hold displays Back the Archive, Back the crew, and trust-coupling preview",
		preview_lbl != null and preview_lbl.text.contains("Trust coupling active")
		and back_arch != null and back_arch.text == "Back the Archive"
		and back_crew != null and back_crew.text == "Back the crew")

	var resolved := []
	c.archive_dispute_resolved.connect(func(ch: String, out: Dictionary) -> void: resolved.append({"choice": ch, "outcome": out}))
	var arm_r := c.press("archive:dispute:back_archive")
	check("A2 Back the Archive arms on first press (NT1) without resolving",
		arm_r.is_empty() and resolved.is_empty() and c.archive_card.armed_choice == "back_archive"
		and (c.archive_card.find_child("BackArchiveButton", true, false) as Button).text == "Confirm: Back the Archive")

	var confirm_r := c.press("archive:dispute:back_archive")
	check("A2 Back the Archive confirms on second press, clears dispute hold, and applies trust coupling deltas",
		confirm_r.size() == 1 and resolved.size() == 1 and resolved[0]["choice"] == "back_archive"
		and int(resolved[0]["outcome"]["loyalist_captain_delta"]) > 0
		and int(resolved[0]["outcome"]["skeptic_captain_delta"]) < 0
		and not c.archive_card.has_dispute())

	# Also verify Back the crew path on standalone card
	var scard := ArchiveCrewCard.new()
	root.add_child(scard)
	scard.show_archive(arch_state)
	var out_list := []
	scard.dispute_resolved.connect(func(ch: String, out: Dictionary) -> void: out_list.append({"choice": ch, "outcome": out}))
	scard.press_dispute("back_crew")
	scard.press_dispute("back_crew")
	check("A2 Back the crew raises skeptic trust and cools Archive confidence",
		out_list.size() == 1 and out_list[0]["choice"] == "back_crew"
		and int(out_list[0]["outcome"]["skeptic_captain_delta"]) > 0
		and int(out_list[0]["outcome"]["confidence_delta"]) < 0)

	c.queue_free()
	scard.queue_free()


func test_a3_spire_presence_and_archive_ask() -> void:
	var pv := ArchivePresenceView.new()
	root.add_child(pv)
	var all_five_ok := true
	var labels_seen := []
	for st in ArchivePresenceView.STATES:
		pv.set_presence_state(st, 28.0 if st == "failing" else 86.0, 40.0 if st == "unsure" else 82.0, 0.8)
		if pv.presence_state != st or ArchivePresenceView.state_label(st) == "" or ArchivePresenceView.state_caption(st) == "":
			all_five_ok = false
		labels_seen.append(ArchivePresenceView.state_label(st) + " " + ArchivePresenceView.state_caption(st))
	check("A3 ArchivePresenceView renders all 5 canonical states (listening, answering, unsure, failing, the_spire)",
		ArchivePresenceView.STATES == ["listening", "answering", "unsure", "failing", "the_spire"]
		and all_five_ok and pv._mat != null and pv._mat.shader != null)

	check("A3 ArchivePresenceView.derive_state maps ask/integrity/confidence/spire-mystery states accurately",
		ArchivePresenceView.derive_state(88, 82, "waiting", "How is the drive?") == "listening"
		and ArchivePresenceView.derive_state(88, 82, "answered", "The drive is steady.") == "answering"
		and ArchivePresenceView.derive_state(88, 42, "answered", "I infer a cold dust lane ahead.") == "unsure"
		and ArchivePresenceView.derive_state(28, 82, "answered", "The log is torn.") == "failing"
		and ArchivePresenceView.derive_state(88, 82, "answered", "What are the patterns in the spire?") == "the_spire")

	# ArchiveAsk state tracking
	var ask := ArchiveAsk.new()
	ask.ask("What are those aurora patterns along the spire?", null, {})
	check("A3 ArchiveAsk transitions presence_state to the_spire when asked about spire mysteries",
		ask.state == "offline" and ask.presence_state == "the_spire")
	var ask_low := ArchiveAsk.new()
	ask_low.update_presence(24, 80)
	ask_low.ask("How is the hull?", null, {})
	check("A3 ArchiveAsk transitions presence_state to failing when integrity is low",
		ask_low.presence_state == "failing")

	# In-world voice guard (D-67 + D-68 + sandboxed Archive)
	var voice_re := RegEx.create_from_string("(?i)\\b(game|games|gameplay|simulation|shader|placeholder|player|loop|reset|multiverse|iteration)\\b")
	check("A3/D-67 Spire Presence labels and captions stay strictly in-world (zero meta/spoiler words)",
		labels_seen.all(func(s: String) -> bool: return voice_re.search(s) == null))
	pv.queue_free()
