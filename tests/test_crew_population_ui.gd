extends SceneTree
## R2-CREW-POP UI verification (tests/test_crew_population_ui.gd):
## Headless checks for CrewPopulationPanel and the CrewConsole Society tab:
##   - Exact integer cohort math parity with sunholo/crew_core/cohorts.ail (mean, division, pressure)
##   - Calm vs polarized bimodal split discrimination (same mean, distinct division & band bars)
##   - Generational (Founders / Ship-born / Children) and department headcount invariants (~1,000 -> ~1,500)
##   - D-73 OQ5 Archive trust guard: qualitative bands only unless archive_trusted == true
##   - Featured crew voice attribution (`cohort_voice`) with accepted portraits & names
##   - Captain's birth_policy selector (encourage / hold / restrict) two-press confirm & resource draw
##   - CrewConsole Society tab navigation without emitting intents or breaking roster view
## Run: make crew-population-ui-test

var passes := 0
var failures := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s %s" % ["ok" if ok else "FAIL", label])


func texts(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "", true, false):
		if c is Label:
			out.append((c as Label).text)
		elif c is Button:
			out.append((c as Button).text)
	return out


func fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/crew/console_v2/%s.json" % name))


func _initialize() -> void:
	cohort_math()
	preset_invariants()
	calm_vs_polarized_and_archive_guard()
	birth_policy_and_resources()
	console_tab_integration()
	print("crew-population-ui: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)


func cohort_math() -> void:
	# Same mean band (150), completely different society: uniform middle vs polarized extremes.
	var uniform := [0, 50, 50, 0]
	var split := [50, 0, 0, 50]
	var all_uneasy := [0, 100, 0, 0]
	var doc_split := [40, 5, 5, 50] # R2-CREW-POP design doc example
	check("same mean band (150) for uniform [0,50,50,0] and polarized [50,0,0,50]",
		CrewPopulationPanel.mean_band(uniform) == 150 and CrewPopulationPanel.mean_band(split) == 150)
	check("division separates polarized extremes (100) from uniform middle (33) and single band (0)",
		CrewPopulationPanel.division_of(split) == 100 and CrewPopulationPanel.division_of(uniform) == 33 and CrewPopulationPanel.division_of(all_uneasy) == 0)
	check("design doc bimodal split [40,5,5,50] has high division (%d >= 70)" % CrewPopulationPanel.division_of(doc_split),
		CrewPopulationPanel.division_of(doc_split) >= 70)
	var p_high_trust := CrewPopulationPanel.pressure_of(doc_split, [80, 20, 0, 0])
	var p_low_trust := CrewPopulationPanel.pressure_of(doc_split, [0, 0, 50, 50])
	check("pressure scales with low trust (high trust %d < low trust %d)" % [p_high_trust, p_low_trust],
		p_high_trust == 26 and p_low_trust == 52 and p_low_trust > p_high_trust)
	check("unrest_band classifies calm, uneasy, polarized, strained, breaking",
		CrewPopulationPanel.unrest_band(15, 6) == "calm"
		and CrewPopulationPanel.unrest_band(28, 10) == "uneasy"
		and CrewPopulationPanel.unrest_band(70, 35) == "polarized"
		and CrewPopulationPanel.unrest_band(20, 35) == "strained"
		and CrewPopulationPanel.unrest_band(60, 60) == "breaking")


func preset_invariants() -> void:
	for preset in ["calm_y0", "calm_y40", "polarized_restrict_y40"]:
		var pop := CrewPopulationPanel.sample_population(preset)
		var cohorts: Array = pop.get("cohorts", [])
		var sum_h := 0
		var buckets_ok := true
		for c in cohorts:
			var h := int(c["headcount"])
			sum_h += h
			if CrewPopulationPanel.sum_ints(c["mood"]) != h or CrewPopulationPanel.sum_ints(c["trust"]) != h:
				buckets_ok = false
		check("%s: every cohort mood and trust bucket sums to headcount, total %d matches" % [preset, sum_h],
			buckets_ok and sum_h == int(pop["total"]) and cohorts.size() >= 8)
	var g0 := CrewPopulationPanel.generation_totals(CrewPopulationPanel.sample_population("calm_y0"))
	var g40 := CrewPopulationPanel.generation_totals(CrewPopulationPanel.sample_population("calm_y40"))
	var gp40 := CrewPopulationPanel.generation_totals(CrewPopulationPanel.sample_population("polarized_restrict_y40"))
	check("D-75/D-73 generations: Y0 starts at 1000 founders+children (0 shipborn); Y40 hold grows to %d with %d shipborn; Y40 restrict shrinks to %d" % [g40.total, g40.shipborn, gp40.total],
		g0.total == 1000 and g0.shipborn == 0 and g40.total > g0.total and g40.shipborn > 0 and gp40.total < g0.total and gp40.shipborn > 0)


func calm_vs_polarized_and_archive_guard() -> void:
	var board := fixture("board")
	var panel := CrewPopulationPanel.new()
	root.add_child(panel)

	# 1. Calm Y0 ship, untrusted Archive (default): qualitative bands ONLY.
	panel.show_population(board, CrewPopulationPanel.sample_population("calm_y0"))
	var calm_texts := texts(panel)
	check("calm Y0 headline shows 1000 aboard at Year 0 and Ship mood: Calm",
		(panel.find_child("SocietyHeadline", true, false) as Label).text.contains("1000 Aboard")
		and (panel.find_child("ShipUnrestBand", true, false) as Label).text == "Ship mood: Calm")
	check("D-73 OQ5 untrusted Archive hides numeric division/pressure metrics on calm view",
		panel.find_child("TrustedArchiveSummary", true, false) == null
		and panel.find_children("ArchiveMetric_*", "", true, false).is_empty()
		and not calm_texts.any(func(t): return t.contains("Div ") or t.contains("Pres ")))
	var eng_face := panel.find_child("VoiceFace_engineering", true, false) as TextureRect
	var eng_voice := panel.find_child("CohortVoice_engineering", true, false) as Label
	check("featured crew voice attribution resolves name (Elena Horvat) and accepted portrait",
		eng_face != null and eng_face.texture != null and eng_voice != null and eng_voice.text.contains("Elena Horvat"))
	check("cohort voice quotes render attributed to featured crew",
		panel.find_children("VoiceQuote_*", "", true, false).size() >= 2)

	# 2. Polarized restrict Y40 ship, untrusted Archive: bimodal split visible, still no numeric unrest.
	panel.show_population(board, CrewPopulationPanel.sample_population("polarized_restrict_y40"))
	var pol_texts := texts(panel)
	var eng_bar := panel.find_child("MoodBar_engineering", true, false) as CrewPopulationPanel.BandBar
	var eng_band := panel.find_child("UnrestBand_engineering", true, false) as Label
	check("polarized Y40 restrict distinguishes bimodal split (engineering division %d, band '%s')" % [eng_bar.division_val, eng_band.text],
		eng_bar != null and eng_bar.division_val >= 45 and eng_band.text == "Polarized split")
	check("D-73 OQ5 untrusted Archive still hides numeric division/pressure on polarized ship",
		panel.find_child("TrustedArchiveSummary", true, false) == null
		and panel.find_children("ArchiveMetric_*", "", true, false).is_empty()
		and not pol_texts.any(func(t): return t.contains("Div ") or t.contains("Pres ")))

	# 3. Trusted Archive mode reveals exact numeric metrics clearly attributed to the Archive.
	panel.set_archive_trusted(true)
	var arch_sum := panel.find_child("TrustedArchiveSummary", true, false) as Label
	var arch_eng := panel.find_child("ArchiveMetric_engineering", true, false) as Label
	var eng_div := CrewPopulationPanel.division_of([44, 6, 8, 52])
	var eng_pres := CrewPopulationPanel.pressure_of([44, 6, 8, 52], [36, 10, 18, 46])
	check("D-73 OQ5 trusted Archive reveals exact numeric division & pressure (%s)" % [arch_eng.text if arch_eng else "none"],
		arch_sum != null and arch_sum.text.contains("Trusted Archive")
		and arch_eng != null and arch_eng.text == "Div %d · Pres %d" % [eng_div, eng_pres])
	check("D-67 in-world wording: no out-of-world tokens (game/player/simulation/score) in society UI",
		texts(panel).all(func(t): return not RegEx.create_from_string("(?i)\\b(game|player|simulation|score)\\b").search(t)))
	panel.queue_free()


func birth_policy_and_resources() -> void:
	var board := fixture("board")
	board["used"] = [{"id": "mass", "units": 2, "amount": 20, "physical": "20 kg"}]
	var panel := CrewPopulationPanel.new()
	root.add_child(panel)
	panel.show_population(board, CrewPopulationPanel.sample_population("calm_y0"))
	var emitted := []
	var selected := []
	panel.intents.connect(func(l): emitted.append(l))
	panel.birth_policy_selected.connect(func(p): selected.append(p))

	var b_hold := panel.find_child("BirthPolicy_hold", true, false) as Button
	var b_restrict := panel.find_child("BirthPolicy_restrict", true, false) as Button
	var b_encourage := panel.find_child("BirthPolicy_encourage", true, false) as Button
	check("birth_policy selector exposes encourage, hold (HUDSelected), restrict",
		b_hold != null and b_restrict != null and b_encourage != null
		and b_hold.theme_type_variation == "HUDSelected" and b_restrict.theme_type_variation == "HUDButton")

	# NT1 two-press confirm.
	var first := panel.press_policy("restrict")
	check("birth_policy first press arms without emitting intent",
		first.is_empty() and panel.armed_policy == "restrict" and emitted.is_empty()
		and (panel.find_child("BirthPolicy_restrict", true, false) as Button).text == "Confirm: Restrict")
	var second := panel.press_policy("restrict")
	var line: Dictionary = JSON.parse_string(str(second[0].get("line", ""))) if not second.is_empty() else {}
	check("birth_policy second press confirms, updates policy and emits crew_birth_policy intent",
		second.size() == 1 and second[0].get("k") == "crew_birth_policy"
		and line == {"command": "birth_policy", "policy": "restrict"}
		and selected == ["restrict"] and emitted.size() == 1 and str(panel.population.get("birth_policy")) == "restrict")
	check("resource-draw context shows habitat/food/water/power readouts and crew.used",
		texts(panel).any(func(t): return t.contains("Hydroponic rations"))
		and texts(panel).any(func(t): return t.contains("Living berths"))
		and texts(panel).any(func(t): return t.contains("20 kg")))
	panel.queue_free()


func console_tab_integration() -> void:
	var c := CrewConsole.new()
	root.add_child(c)
	c.show_crew(fixture("board"))
	var sent := []
	c.intents.connect(func(l): sent.append(l))
	check("CrewConsole default view is roster with Tab_Society button and no population panel",
		c.active_view == "roster" and c.population_panel == null
		and c.find_child("Tab_Society", true, false) is Button and c.title() == CrewConsole.TITLE_BOARD)
	var nav := c.press("view:population")
	check("pressing Society tab switches to population view with CrewPopulationPanel and emits no intents",
		nav.is_empty() and sent.is_empty() and c.active_view == "population"
		and c.population_panel is CrewPopulationPanel and c.title() == CrewConsole.TITLE_POPULATION)
	c.set_archive_trusted(true)
	check("CrewConsole.set_archive_trusted forwards to mounted CrewPopulationPanel",
		c.population_panel.archive_trusted and c.population_panel.find_child("TrustedArchiveSummary", true, false) != null)
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.physical_keycode = KEY_ESCAPE
	check("Esc returns from Ship society view back to Featured crew roster",
		c.key(esc) and c.active_view == "roster" and c.population_panel == null and c.title() == CrewConsole.TITLE_BOARD)
	c.queue_free()
