extends SceneTree
## R3-REASONS RT5b/RT5c (design r3/reasons-to-travel.md §RT5, AC10, AC11):
## Headless UI verification for FinderOverlay (pure filters, Earth-time-first sorts,
## no judging sort labels, time-prominent reach rings, map marks) and ReasonCard
## (bound numbers D-21, True vs Processed toggle, ship-need rings, GalaxyMap commit
## dialog & Navigation selection integration, live protocol 2.19 evidence shape).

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


func _run() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/finder/candidates.json"))
	check("fixture loads cleanly", raw is Dictionary and raw.has("finder"))
	var view: Dictionary = raw
	var cands: Array = view.finder.candidates

	# 1. AC10: No sort option is named or flagged as best / recommended.
	var no_judge_sorts := true
	for opt: Dictionary in FinderOverlay.SORT_OPTIONS:
		var s := (str(opt.id) + " " + str(opt.label)).to_lower()
		for bad: String in ["best", "recommend", "ideal", "optimal", "score", "fit"]:
			if s.contains(bad):
				no_judge_sorts = false
	check("AC10: no sort option is named or flagged as best or recommended", no_judge_sorts)
	check("AC10: Earth-time cost is the first (default) sort order",
		FinderOverlay.SORT_OPTIONS[0].id == "earth_years")

	# 2. AC10: Pure deterministic sorting on all four keys.
	var by_earth := FinderOverlay.sort_candidates(cands, "earth_years")
	var by_earth_again := FinderOverlay.sort_candidates(cands, "earth_years")
	var earth_mono := true
	for i in range(1, by_earth.size()):
		if float(by_earth[i - 1].cost.earth_years) > float(by_earth[i].cost.earth_years):
			earth_mono = false
	check("AC10: earth_years sort is pure, deterministic, and ascending",
		earth_mono and JSON.stringify(by_earth) == JSON.stringify(by_earth_again) and by_earth.size() == cands.size())

	var by_ship := FinderOverlay.sort_candidates(cands, "ship_years")
	var ship_mono := true
	for i in range(1, by_ship.size()):
		if float(by_ship[i - 1].cost.ship_years) > float(by_ship[i].cost.ship_years):
			ship_mono = false
	check("AC10: ship_years sort is ascending", ship_mono)

	var by_age := FinderOverlay.sort_candidates(cands, "light_age_years")
	var age_mono := true
	for i in range(1, by_age.size()):
		if float(by_age[i - 1].belief.light_age_years) > float(by_age[i].belief.light_age_years):
			age_mono = false
	check("AC10: light_age_years sort is ascending", age_mono)

	var by_dist := FinderOverlay.sort_candidates(cands, "distance_ly")
	var dist_mono := true
	for i in range(1, by_dist.size()):
		if float(by_dist[i - 1].distance_ly) > float(by_dist[i].distance_ly):
			dist_mono = false
	check("AC10: distance_ly sort is ascending", dist_mono)

	# 3. AC10: Pure signal/picture and resource filters.
	var only_bio := FinderOverlay.filter_candidates(cands, "bio", "")
	var only_o2 := FinderOverlay.filter_candidates(cands, "o2_edge", "")
	var only_radio := FinderOverlay.filter_candidates(cands, "leakage", "")
	var only_transit := FinderOverlay.filter_candidates(cands, "transit", "")
	var only_power := FinderOverlay.filter_candidates(cands, "all", "power")
	var only_water := FinderOverlay.filter_candidates(cands, "all", "water")
	check("AC10: signal filters separate bio, O2/edge, radio leakage, and transit/hz cleanly",
		only_bio.size() >= 1 and only_o2.size() >= 1 and only_radio.size() >= 1 and only_transit.size() >= 1
		and only_bio.size() < cands.size() and only_radio.size() < cands.size())
	check("AC10: resource offer filters keep only candidates offering > 0.05 in that resource",
		only_power.size() >= 1 and only_power.size() < cands.size() and only_water.size() >= 1
		and only_power.all(func(c: Dictionary) -> bool: return float(c.offer.get("power", 0.0)) > FinderOverlay.OFFER_THRESHOLD))

	# 4. Time-prominent reach rings: Earth-time and ship-time prominent; mass fainter.
	var rings := FinderOverlay.reach_rings_ly(view, 0.99)
	check("RT5b: reach rings have earth_time and ship_time prominent and mass fainter",
		rings.size() == 3 and rings[0].kind == "earth_time" and rings[0].prominent == true
		and rings[1].kind == "ship_time" and rings[1].prominent == true
		and rings[2].kind == "mass" and rings[2].prominent == false)

	# 5. Overlay UI interaction (defaults, filter toggles, sort toggles, candidate_picked signal).
	var overlay := FinderOverlay.new()
	root.add_child(overlay)
	overlay.refresh(view)
	await process_frame
	check("RT5b: FinderOverlay defaults to earth_years sort and shows all fixture candidates",
		overlay.sort_key == "earth_years" and overlay.filtered_entries().size() == cands.size())
	overlay.set_signal_filter("bio")
	check("RT5b: set_signal_filter('bio') narrows displayed entries",
		overlay.filtered_entries().size() == only_bio.size())
	overlay.set_signal_filter("all")
	overlay.toggle_resource_filter("power")
	check("RT5b: toggle_resource_filter('power') filters by resource offer",
		overlay.filtered_entries().size() == only_power.size())
	overlay.toggle_resource_filter("power")
	overlay.set_sort_key("ship_years")
	check("RT5b: set_sort_key('ship_years') updates sort order cleanly",
		overlay.sort_key == "ship_years" and overlay.filtered_entries().size() == cands.size())

	# 5b. D-181 A: FinderOverlay summary label is a DisplayBinding with byte-identical text in every state.
	var bound_overlay := FinderOverlay.new()
	root.add_child(bound_overlay)
	check("D-181: summary label is a DisplayBinding", bound_overlay._summary_label is DisplayBinding)
	check("D-181: initial summary label text and clean audit before refresh",
		bound_overlay._summary_label.text == "No survey candidates yet"
		and bound_overlay._summary_label is DisplayBinding
		and DisplayBinding.audit(bound_overlay).is_empty())

	bound_overlay.refresh(view)
	await process_frame
	check("D-181: summary label after refresh has exact literal text and clean audit",
		bound_overlay._summary_label.text == "4 of 4 targets (3 major signals)"
		and DisplayBinding.audit(bound_overlay).is_empty())

	bound_overlay.set_signal_filter("bio")
	check("D-181: summary label with signal filter has exact literal text and clean audit",
		bound_overlay._summary_label.text == "2 of 4 targets (2 major signals)"
		and DisplayBinding.audit(bound_overlay).is_empty())

	bound_overlay.set_signal_filter("all")
	bound_overlay.toggle_resource_filter("power")
	check("D-181: summary label with resource filter has exact literal text and clean audit",
		bound_overlay._summary_label.text == "1 of 4 targets (1 major signal)"
		and DisplayBinding.audit(bound_overlay).is_empty())

	bound_overlay.toggle_resource_filter("power")
	bound_overlay.set_signal_filter("dormant_bh")
	check("D-181: summary label with empty filter match has exact literal text and clean audit",
		bound_overlay._summary_label.text == "0 of 4 candidates"
		and DisplayBinding.audit(bound_overlay).is_empty())

	bound_overlay.set_signal_filter("all")
	var plain_view := {"evidence": {"candidates": [
		{"id": "hz-a", "name": "Census A", "kind": "hz"},
		{"id": "hz-b", "name": "Census B", "kind": "hz"},
	]}}
	bound_overlay.refresh(plain_view)
	check("D-181: plain candidates summary uses exact literal text and clean audit",
		bound_overlay._summary_label.text == "2 of 2 candidates"
		and DisplayBinding.audit(bound_overlay).is_empty())

	var single_major_view := {"evidence": {"candidates": [
		{"id": "hz-a", "name": "Census A", "kind": "hz"},
		{"id": "bio-a", "name": "Bio A", "kind": "bio"},
	]}}
	bound_overlay.refresh(single_major_view)
	check("D-181: singular major summary uses exact literal text and clean audit",
		bound_overlay._summary_label.text == "2 of 2 targets (1 major signal)"
		and DisplayBinding.audit(bound_overlay).is_empty())

	var plural_major_view := {"evidence": {"candidates": [
		{"id": "hz-a", "name": "Census A", "kind": "hz"},
		{"id": "bio-a", "name": "Bio A", "kind": "bio"},
		{"id": "tech-a", "name": "Tech A", "kind": "tech"},
	]}}
	bound_overlay.refresh(plural_major_view)
	check("D-181: plural major summary uses exact literal text and clean audit",
		bound_overlay._summary_label.text == "3 of 3 targets (2 major signals)"
		and DisplayBinding.audit(bound_overlay).is_empty())

	bound_overlay._summary_label.text = "hand edited summary"
	var hand_no_digits_caught := DisplayBinding.audit(bound_overlay).has(bound_overlay._summary_label)
	bound_overlay._summary_label.text = "99 of 99 candidates"
	var hand_digits_caught := DisplayBinding.audit(bound_overlay).has(bound_overlay._summary_label)
	check("D-181: setting summary label text by hand is reported by DisplayBinding.audit",
		hand_no_digits_caught and hand_digits_caught)

	# 6. AC11 (D-21): ReasonCard works identically on protocol 2.19 `evidence` key as well as `finder` key.
	var ev_view := {"evidence": view.finder.duplicate(true)}
	var card := ReasonCard.new()
	card.size = Vector2(1100, 560)
	root.add_child(card)
	card.refresh(ev_view, 1)
	await process_frame
	check("AC11: ReasonCard binds cleanly on protocol 2.19 evidence key (zero unbound digits)",
		DisplayBinding.audit(card).is_empty() and card.glyphs.size() == 8)
	card.set_processed(true)
	await process_frame
	await process_frame
	check("RT5c: ReasonCard True/Processed toggle draws fitted model in Processed mode only",
		card.processed and card.drawn.model == true)
	card.set_processed(false)
	await process_frame
	await process_frame
	check("RT5c: ReasonCard True mode suppresses fitted model and preserves ship-need rings",
		not card.processed and card.drawn.model == false and card.drawn.rings.size() == view.finder.needs.size())

	# 7. GalaxyMap integration: FinderOverlay, map marks, reach rings, Navigation ReasonCard & commit dialog card.
	var map := GalaxyMap.new()
	map.auto_tick = false
	map.show_hint = false
	root.add_child(map)
	map.load_catalogue("res://data/starmap/stars.json")
	map.load_names("res://data/starmap/names.json")
	await process_frame
	# Attach a synthetic 2.19 evidence section mapped to real catalogue stars for deterministic headless check.
	var star0: Dictionary = map.catalogue[0]
	var star1: Dictionary = map.catalogue[1]
	var mapped_cands: Array = []
	for k in mini(2, cands.size()):
		var dup: Dictionary = cands[k].duplicate(true)
		dup["host"] = str(star0.id) if k == 0 else str(star1.id)
		mapped_cands.append(dup)
	var live_ev: Dictionary = view.finder.duplicate(true)
	live_ev["candidates"] = mapped_cands
	map._last_view = {
		"tick": 0,
		"ship": {"pos": {"x": 0.0, "y": 0.0, "z": 0.0}, "phase": "at_rest"},
		"evidence": live_ev,
	}
	map.finder_overlay.refresh(map._last_view)
	map.finder_overlay.visible = true
	map.select(0)
	var active_idx := map._active_candidate_index()
	check("RT5c: GalaxyMap resolves active evidence candidate for selected catalogue star", active_idx == 0)
	map.toggle_reason_card()
	await process_frame
	check("RT5c: GalaxyMap ReasonCard sheet opens on Navigation selection with clean bindings",
		map.reason_card_sheet.visible and DisplayBinding.audit(map.reason_card).is_empty())
	map.dist = 160.0
	map.pitch = -0.7
	map._update_camera()
	map._overlay.size = Vector2(1280, 720)
	map._overlay.queue_redraw()
	await process_frame
	await process_frame
	check("RT5b: FinderOverlay draws reach rings with time prominent and marks for surveyed hosts",
		map.finder_overlay.drawn_rings.size() >= 1 and map.finder_overlay.drawn_marks.size() >= 1)

	# Verify unsurveyed stars carry no mark.
	var surveyed_hosts := [str(star0.id), str(star1.id)]
	var only_surveyed := map.finder_overlay.drawn_marks.all(func(m: Dictionary) -> bool: return surveyed_hosts.has(str(m.host)))
	check("RT5b: unsurveyed stars carry no map mark", only_surveyed)

	# 8. D-181: the discovery banner's name, distance and SNR are view fields; the words are unchanged.
	var banner := map.discovery_spotlight_label
	check("D-181: banner label look and hidden start are unchanged",
		banner.name == "DiscoverySpotlightLabel" and banner.theme_type_variation == "HUDAccent" and banner.get_theme_font_size("font_size") == 12)
	for spec: Array in [
		["bio, caution by hint", {"id": "p", "name": "Proxima Centauri b", "kind": "bio", "distance_ly": 0.24, "snr": 8775.04, "belief": {"sure": "hint"}},
			"★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at Proxima Centauri b (0.2 ly · SNR 8775.0) · caution: red-dwarf abiotic O2 ambiguity"],
		["bio, caution by host class", {"id": "p", "name": "Wolf 1061 c", "kind": "bio", "distance_ly": 14.05, "snr_66mo": 9.25, "host_class": "Red dwarf"},
			"★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at Wolf 1061 c (%s ly · SNR %s) · caution: red-dwarf abiotic O2 ambiguity" % ["%.1f" % 14.05, "%.1f" % 9.25]],
		["bio, no caution", {"id": "p", "host": "CNS5:1", "signals": ["o2"], "distance_ly": 12, "belief": {"snr": 5.0, "sure": "firm"}},
			"★ BIOSIGNATURE EVIDENCE DETECTED — Potential Living Atmosphere at CNS5:1 (12.0 ly · SNR 5.0)"],
		["artificial", {"id": "GJ 9", "kind": "tech", "distance_ly": 101.55, "snr": 6.0},
			"◈ ARTIFICIAL SIGNAL DETECTED — GJ 9 (%s ly · SNR 6.0)" % ["%.1f" % 101.55]],
		["nameless, no distance", {"kind": "tech", "snr": 7.0}, "◈ ARTIFICIAL SIGNAL DETECTED — Unknown (0.0 ly · SNR 7.0)"],
		["dark mass (today's words)", {"name": "Gaia BH3", "kind": "dormant_bh", "snr": 40.0, "distance_ly": 1926.0},
			"◈ ARTIFICIAL SIGNAL DETECTED — Gaia BH3 (1926.0 ly · SNR 40.0)"],
	]:
		map._last_view = {"evidence": {"candidates": [{"id": "faint", "kind": "bio", "snr": 4.99}, spec[1]]}}
		map._refresh_discovery_spotlight()
		check("D-181: banner %s: exact literal text (got %s)" % [spec[0], JSON.stringify(banner.text)],
			map.discovery_spotlight.visible and banner.text == spec[2])
		var fields: Array = []
		var copy_digit := false
		for part: Variant in (banner.get("parts") if banner is ComposedBinding else []):
			if part is Array: fields.append(part[0])
			elif RegEx.create_from_string("[0-9]").search(str(part).replace("O2", "")) != null: copy_digit = true
		check("D-181: banner %s: numbers are fields and its row audits clean %s" % [spec[0], fields],
			DisplayBinding.audit(banner.get_parent()).is_empty() and not copy_digit
			and fields == ["client.map.spotlight.name", "client.map.spotlight.distance_ly", "client.map.spotlight.snr"])
	map._last_view = {"evidence": {"candidates": [{"id": "faint", "kind": "bio", "snr": 4.99}]}}
	map._refresh_discovery_spotlight()
	check("D-181: banner hides below SNR 5", not map.discovery_spotlight.visible)

	print("finder-ui: %d passed, %d failures" % [passes, failures])
	quit(1 if failures > 0 else 0)
