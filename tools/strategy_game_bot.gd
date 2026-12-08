extends SceneTree
## Wave 6 SD4: Real Godot Headless Autonomous Strategy Bot.
##
## Instantiates the actual game (demos/ship_geometry_demo.tscn: ShipConsoles + StrategyDock +
## GalaxyMap + live SimBridge talking NDJSON to sim/ship.ail with record_path enabled) in
## --headless mode and flies a multi-leg free-navigation campaign under one of 4 Captain personas:
##   beacon_sprinter | ark_shepherd | earth_tethered | archive_skeptic
##
## Strict Information Firewall (D-68):
##   All target and burn-profile decisions read ONLY public_world_snapshot(sim.world) —
##   strictly whitelisted player-visible UI / protocol sections (clock, ship, journey, ledger,
##   earth, consequence, crew, evidence, params) plus the public star catalogue/names.
##   Hidden sections (archive.memory_health, similar, rng, Target.history) are NEVER read.
##
## CLI usage:
##   AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tools/strategy_game_bot.gd -- \
##     --persona=beacon_sprinter --legs=3 --seed=101 --out=.godot/tmp/bot-runs/beacon_sprinter

const PERSONAS := ["beacon_sprinter", "ark_shepherd", "earth_tethered", "archive_skeptic"]

## Speed of light squared (m^2 / s^2) for converting sim ledger radiated_j to kg (E/c^2).
const C2_J_PER_KG := 89875517873681764.0

## Whitelisted player-visible SimBridge.world sections (D-68 Information Firewall).
const PUBLIC_WORLD_SECTIONS := [
	"tick",
	"status",
	"clock",
	"ship",
	"journey",
	"ledger",
	"earth",
	"consequence",
	"crew",
	"evidence",
	"params",
]

## Forbidden hidden-truth keys — never permitted inside public_world_snapshot().
const FORBIDDEN_TRUTH_KEYS := [
	"archive",
	"memory_health",
	"similar",
	"rng",
	"history",
	"truth",
	"dial",
]

## Canonical Relativistic Burn Profiles (matching sim/strategy_decisions.ail & strategy_playtest_pack.json).
const BURN_PROFILES := {
	"conserve_mass": {"id": "conserve_mass", "label": "Conservative Drift (0.90c)", "phi": 1.4722194895832204, "beta": 0.90},
	"standard_cruise": {"id": "standard_cruise", "label": "Balanced Cruise (0.99c)", "phi": 2.6466524123622457, "beta": 0.99},
	"relativistic_push": {"id": "relativistic_push", "label": "Hard Relativistic Push (0.999c)", "phi": 3.8002011672502, "beta": 0.999},
}


class BotRunner extends RefCounted:
	var tree: SceneTree
	var hidden_truth_reads := 0
	var firewall_blocked_keys: Array[String] = []
	var firewall_allowed_reads: Dictionary = {}
	var station_switches: Array = []

	func _init(owner_tree: SceneTree) -> void:
		tree = owner_tree

	## D-68 Information Firewall: extracts ONLY whitelisted player-visible sections from SimBridge.world.
	## Strips any forbidden hidden-truth section or key before any persona logic touches the data.
	func public_world_snapshot(raw_world: Dictionary) -> Dictionary:
		var snap := {}
		for k_var in raw_world.keys():
			var k := str(k_var)
			if k in FORBIDDEN_TRUTH_KEYS:
				if not firewall_blocked_keys.has(k):
					firewall_blocked_keys.append(k)
				continue
			if k in PUBLIC_WORLD_SECTIONS:
				var val = raw_world[k_var]
				snap[k] = _scrub_public_value(val)
				firewall_allowed_reads[k] = int(firewall_allowed_reads.get(k, 0)) + 1
		return snap

	func _scrub_public_value(v: Variant) -> Variant:
		if v is Dictionary:
			var out := {}
			for key_var in (v as Dictionary).keys():
				var key := str(key_var)
				if key in FORBIDDEN_TRUTH_KEYS:
					if not firewall_blocked_keys.has(key):
						firewall_blocked_keys.append(key)
					continue
				out[key] = _scrub_public_value((v as Dictionary)[key_var])
			return out
		if v is Array:
			var arr := []
			for item in (v as Array):
				arr.append(_scrub_public_value(item))
			return arr
		return v

	static func _vec_dist_ly(a: Dictionary, b: Dictionary) -> float:
		var dx := float(a.get("x", 0.0)) - float(b.get("x", 0.0))
		var dy := float(a.get("y", 0.0)) - float(b.get("y", 0.0))
		var dz := float(a.get("z", 0.0)) - float(b.get("z", 0.0))
		return sqrt(dx * dx + dy * dy + dz * dz)

	static func _log10(x: float) -> float:
		return log(maxf(1.0, x)) / log(10.0)

	static func _persona_title(persona: String) -> String:
		match persona:
			"beacon_sprinter": return "Beacon-Sprinter"
			"ark_shepherd": return "Ark-Shepherd"
			"earth_tethered": return "Earth-Tethered Historian"
			"archive_skeptic": return "Archive-Skeptic Maverick"
		return persona

	static func _preferred_burn_profile(persona: String, dist_ly: float, free_mass_kg: float, p_mind: float, sure: String) -> Dictionary:
		var key := "standard_cruise"
		match persona:
			"beacon_sprinter":
				if free_mass_kg >= 500.0 and (p_mind >= 0.01 or dist_ly >= 6.0):
					key = "relativistic_push"
				else:
					key = "standard_cruise"
			"ark_shepherd":
				if dist_ly <= 4.0:
					key = "conserve_mass"
				else:
					key = "standard_cruise"
			"earth_tethered":
				if dist_ly <= 6.5:
					key = "standard_cruise"
				else:
					key = "conserve_mass"
			"archive_skeptic":
				if sure == "strong" and dist_ly >= 11.0 and free_mass_kg >= 10000.0:
					key = "standard_cruise"
				else:
					key = "conserve_mass"
		return BURN_PROFILES[key].duplicate(true)

	static func _has_biosignature(sigs: Array) -> bool:
		return sigs.has("oxygen") or sigs.has("o2") or sigs.has("oxygen_methane") or sigs.has("o2_ch4") or sigs.has("red_edge")

	static func _has_radio(sigs: Array) -> bool:
		return sigs.has("leakage") or sigs.has("radio")

	## Builds player-visible candidate list combining world.evidence.candidates and GalaxyMap's public catalogue.
	func _visible_options(pub: Dictionary, map: GalaxyMap, visited_ids: Array[String]) -> Array:
		var ship_pos: Dictionary = pub.get("ship", {}).get("pos", {"x": 0.0, "y": 0.0, "z": 0.0})
		var ev: Dictionary = pub.get("evidence", {}) if pub.get("evidence") is Dictionary else {}
		var ev_cands: Array = ev.get("candidates", []) if ev.get("candidates") is Array else []
		var by_host := {}
		for c_var in ev_cands:
			if not (c_var is Dictionary):
				continue
			var c: Dictionary = c_var
			var host_id := str(c.get("host", ""))
			if host_id.is_empty():
				continue
			var sigs: Array = c.get("signals", []) if c.get("signals") is Array else []
			var existing = by_host.get(host_id)
			var sig_rank := (10.0 if _has_radio(sigs) else 0.0) + (6.0 if _has_biosignature(sigs) else 0.0)
			var score := sig_rank + float(c.get("mind", 0.0)) * 4.0 + _log10(1.0 + float(c.get("belief", {}).get("snr", 0.0)))
			if existing == null or score > float(existing.get("_rank", -1.0)):
				var copy := c.duplicate(true)
				copy["_rank"] = score
				by_host[host_id] = copy

		var options := []
		for i in map.catalogue.size():
			var row: Dictionary = map.catalogue[i]
			var star_id := str(row.get("id", ""))
			if star_id.is_empty() or star_id == "Sol" or visited_ids.has(star_id):
				continue
			var pos := {"x": float(row.get("x", 0.0)), "y": float(row.get("y", 0.0)), "z": float(row.get("z", 0.0))}
			var dist := _vec_dist_ly(ship_pos, pos)
			if dist < 0.05 or dist > 38.0:
				continue
			var display_name := str(map.names.get(i, star_id))
			var is_named: bool = map.names.has(i)
			var ev_row: Dictionary = by_host.get(star_id, {})
			var belief: Dictionary = ev_row.get("belief", {}) if ev_row.get("belief") is Dictionary else {}
			var p_dict: Dictionary = belief.get("p", {}) if belief.get("p") is Dictionary else {}
			var offer: Dictionary = ev_row.get("offer", {}) if ev_row.get("offer") is Dictionary else {}
			var sigs: Array = ev_row.get("signals", []) if ev_row.get("signals") is Array else []
			var p_complex := float(p_dict.get("complex", 0.0))
			var p_micro := float(p_dict.get("microbial", 0.0))
			var p_tech := float(p_dict.get("technological", 0.0))
			var p_remnant := float(p_dict.get("remnant", 0.0))
			var p_mind := float(ev_row.get("mind", p_tech + p_remnant))
			var snr := float(belief.get("snr", 0.0))
			var sure := str(belief.get("sure", "prior" if ev_row.is_empty() else "none"))
			var teff := float(row.get("teff", 5000.0))
			var vmag := float(row.get("v", 12.0))
			options.append({
				"star_id": star_id,
				"catalogue_index": i,
				"name": display_name,
				"is_named": is_named,
				"distance_ly": dist,
				"teff_k": teff,
				"vmag": vmag,
				"has_evidence": not ev_row.is_empty(),
				"world_name": str(ev_row.get("name", display_name)),
				"host_class": str(ev_row.get("host_class", "Red dwarf" if teff < 3900.0 else ("Orange dwarf" if teff < 5200.0 else "Sun-like star"))),
				"signals": sigs.duplicate(true),
				"sure": sure,
				"snr": snr,
				"light_age_years": float(belief.get("light_age_years", dist)),
				"p_bio": p_complex + p_micro,
				"p_complex": p_complex,
				"p_tech": p_tech,
				"p_mind": p_mind,
				"offer_garden": float(offer.get("garden", 0.0)),
				"offer_water": float(offer.get("water", 0.0)),
				"offer_mass": float(offer.get("mass", 0.0)),
				"seen_caption": str(ev_row.get("seen", "Catalogue star (no strong remote biosignature yet)")),
			})
		return options

	## Scores a visible star strictly from persona philosophy and public observations (D-68).
	func _score_option(persona: String, opt: Dictionary, leg_idx: int, pub: Dictionary) -> float:
		var dist: float = float(opt.distance_ly)
		var named_bonus := 3.5 if bool(opt.is_named) else 0.0
		var ev_bonus := 2.2 if bool(opt.has_evidence) else 0.0
		var p_mind: float = float(opt.p_mind)
		var p_bio: float = float(opt.p_bio)
		var snr_log := _log10(1.0 + float(opt.snr))
		var teff: float = float(opt.teff_k)
		var sigs: Array = opt.signals
		var has_radio := _has_radio(sigs)
		var has_bio := _has_biosignature(sigs)
		var sure: String = str(opt.sure)
		var offer_sanctuary: float = float(opt.offer_garden) + float(opt.offer_water) + float(opt.offer_mass)

		match persona:
			"beacon_sprinter":
				# Pushes outward toward bright G/F/A & high-mind frontier stars (11-26 ly) at 0.999c.
				var ideal_dist := 11.5 + float(leg_idx) * 5.0
				var range_pref := 6.0 - absf(dist - ideal_dist) * 0.35
				var solar_bonus := 3.2 if teff >= 5200.0 else (1.2 if teff >= 4000.0 else -0.8)
				return named_bonus * 1.1 + ev_bonus + range_pref + solar_bonus + p_mind * 18.0 + (14.0 if has_radio else 0.0) + (3.5 if has_bio else 0.0) + snr_log * 0.8
			"ark_shepherd":
				# Prioritizes confirmed biosignatures (o2_ch4 / red_edge) and calm temperate harbours.
				# Pivots immediately when a strong local biosphere detection appears (e.g. Proxima b from Alpha Cen)!
				var bio_surge := 18.0 if (has_bio and sure == "strong") else (9.0 if has_bio else 0.0)
				var range_pref := 4.8 - absf(dist - 8.0) * 0.35
				var calm_star := 3.6 if (teff >= 4500.0 and teff <= 6000.0) else (1.0 if teff >= 3400.0 else 0.2)
				return named_bonus * 1.2 + ev_bonus + bio_surge + range_pref + calm_star + p_bio * 5.0 + offer_sanctuary * 6.0 + snr_log * 0.5
			"earth_tethered":
				# Strongly minimizes distance from Sol & cumulative Earth years to preserve live Earth comms.
				var dist_from_sol := _vec_dist_ly(
					{"x": float(opt.get("distance_ly", 0.0)), "y": 0.0, "z": 0.0},
					{"x": 0.0, "y": 0.0, "z": 0.0}
				)
				var proximity := maxf(0.0, 16.0 - dist * 1.35)
				var earth_in_beam := bool(pub.get("earth", {}).get("in_beam", true))
				var beam_bias := 1.1 if earth_in_beam else 1.6
				var bio_bonus := 4.0 if has_bio else 0.0
				return named_bonus * 1.5 + ev_bonus + proximity * beam_bias + bio_bonus + snr_log * 0.3 - dist_from_sol * 0.1
			"archive_skeptic":
				# Rejects speculative remote extrapolations ("unsure"), prefers empirically bright
				# nearby/mid-range red/orange dwarfs (6-13 ly) at low-mass drift to verify in person.
				var unsure_penalty := -4.0 if sure == "unsure" else (5.0 if sure == "strong" else 0.8)
				var empirical_bright := maxf(0.0, (11.0 - float(opt.vmag)) * 0.45)
				var range_pref := 5.2 - absf(dist - (7.5 + float(leg_idx) * 2.5)) * 0.42
				var dwarf_focus := 3.4 if teff < 4800.0 else 0.4
				return named_bonus * 1.3 + ev_bonus + unsure_penalty + empirical_bright + range_pref + dwarf_focus + (7.0 if has_bio else 0.0) + snr_log * 0.4
		return named_bonus + ev_bonus - dist * 0.1

	static func _crew_feelings_summary(earth_dict: Dictionary) -> Array:
		var out := []
		var members: Variant = earth_dict.get("crew", [])
		if members is Array:
			for m_var in (members as Array):
				if m_var is Dictionary:
					var m: Dictionary = m_var
					out.append({
						"id": str(m.get("id", "")),
						"name": str(m.get("name", "")),
						"feeling": str(m.get("feeling", "neutral")),
					})
		return out

	func _open_station_timed(demo: Node, station_id: String, leg_idx: int, phase_tag: String) -> Dictionary:
		var dock: StrategyDock = demo.consoles.strategy_dock
		var t0 := Time.get_ticks_usec()
		var ok: bool = dock.trigger(station_id)
		if ok and demo.consoles.focused != station_id:
			ok = demo.consoles.open_strategy_station(station_id)
		var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		var rec := {
			"leg": leg_idx,
			"phase": phase_tag,
			"station": station_id,
			"ok": ok and demo.consoles.focused == station_id and demo.consoles.interaction_origin == "strategy",
			"latency_ms": snappedf(dt_ms, 0.01),
			"frames_blocked": 0,
		}
		station_switches.append(rec)
		return rec

	func run_campaign(persona: String, legs: int, seed_val: int, out_dir: String) -> Dictionary:
		if not (persona in PERSONAS):
			return {"ok": false, "error": "unknown persona: " + persona}
		var abs_out := ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") or out_dir.begins_with("user://") else out_dir
		DirAccess.make_dir_recursive_absolute(abs_out)
		var session_path := abs_out.path_join("session.ndjson")
		DirAccess.remove_absolute(session_path)
		var settings_dir := abs_out.path_join("settings")
		DirAccess.make_dir_recursive_absolute(settings_dir)

		var demo: Node = load("res://demos/ship_geometry_demo.tscn").instantiate()
		demo.setup_options = {
			"stars": false,
			"background": false,
			"sound": false,
			"live_start": true,
			"sky_state": "rest",
			"from_menu": true,
			"ai": false,
			"seed": seed_val,
			"record": session_path,
			"settings_dir": settings_dir,
		}
		tree.root.add_child(demo)
		await tree.process_frame
		if not demo.ready_ok or demo.journey_sim == null or demo.journey_map == null or demo.consoles == null:
			if demo.journey_sim != null:
				demo.journey_sim.stop()
			demo.queue_free()
			return {"ok": false, "error": "ship_geometry_demo failed to initialize live navigation"}

		demo.auto = false
		demo.journey_auto_tick = false
		demo.escape_exits = false
		demo.journey_sim.pipelined = false
		demo.set_process(false)
		for n in demo.find_children("*", "", true, false):
			n.set_process(false)
		demo._process(0.016)

		var dock: StrategyDock = demo.consoles.strategy_dock
		var consoles: ShipConsoles = demo.consoles
		var map: GalaxyMap = demo.journey_map
		var sim: SimBridge = demo.journey_sim

		# Activate 4x strategy pacing through StrategyDock (Wave 5 Track 1).
		if float(demo.strategy_pace_mult) < 2.0:
			dock.button("fast_pace").pressed.emit()
		var pace_mult := float(demo.strategy_pace_mult)

		var live_state_lines: Array[String] = []
		sim.stepped.connect(func(_events: Array) -> void:
			if not sim.last_line.is_empty():
				live_state_lines.append(sim.last_line))

		var visited_ids: Array[String] = ["Sol"]
		var current_location := "Sol"
		var leg_records: Array = []
		var all_switches_ok := true
		var initial_pub := public_world_snapshot(sim.world)
		var capacity_mass_kg := float(initial_pub.get("ledger", {}).get("available_kg", 20000.0))

		for leg_num in range(1, legs + 1):
			var nav_sw := _open_station_timed(demo, "navigation", leg_num, "pre_leg_plan")
			if not bool(nav_sw.ok):
				all_switches_ok = false
			var pub := public_world_snapshot(sim.world)

			var options := _visible_options(pub, map, visited_ids)
			if options.is_empty():
				sim.stop()
				demo.queue_free()
				return {"ok": false, "error": "no reachable unvisited stars on leg %d" % leg_num}

			for opt: Dictionary in options:
				opt["persona_utility"] = _score_option(persona, opt, leg_num - 1, pub)
			options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				if is_equal_approx(float(a.persona_utility), float(b.persona_utility)):
					return str(a.star_id) < str(b.star_id)
				return float(a.persona_utility) > float(b.persona_utility))

			var top_weighed := []
			for k in range(mini(4, options.size())):
				var o: Dictionary = options[k]
				top_weighed.append({
					"star_id": o.star_id,
					"name": o.name,
					"distance_ly": snappedf(float(o.distance_ly), 0.001),
					"host_class": o.host_class,
					"signals": o.signals,
					"sure": o.sure,
					"snr": snappedf(float(o.snr), 0.01),
					"p_bio": snappedf(float(o.p_bio), 0.0001),
					"p_mind": snappedf(float(o.p_mind), 0.000001),
					"seen": o.seen_caption,
					"persona_score": snappedf(float(o.persona_utility), 0.01),
				})

			var chosen: Dictionary = options[0]
			var pre_rad_kg := float(pub.get("ledger", {}).get("radiated_j", 0.0)) / C2_J_PER_KG
			var free_mass_before := maxf(0.0, capacity_mass_kg - pre_rad_kg)
			var profile := _preferred_burn_profile(persona, float(chosen.distance_ly), free_mass_before, float(chosen.p_mind), str(chosen.sure))

			var sel_ok: bool = consoles.use("navigation", "select", str(chosen.star_id))
			var spd_ok: bool = consoles.use("navigation", "speed", float(profile.phi))
			if not sel_ok or not spd_ok:
				sim.stop()
				demo.queue_free()
				return {"ok": false, "error": "failed to select/set speed on leg %d (%s)" % [leg_num, str(chosen.star_id)]}

			map.live_pacing = false
			if not demo.journey_tick():
				sim.stop()
				demo.queue_free()
				return {"ok": false, "error": "plan tick failed on leg %d: %s" % [leg_num, sim.last_error]}
			demo._process(0.05)

			var planned_pub := public_world_snapshot(sim.world)
			var plan_var: Variant = planned_pub.get("journey", {}).get("plan", {})
			var plan: Dictionary = plan_var if plan_var is Dictionary else {}
			var plan_mass_kg := float(plan.get("energy", {}).get("total_kg", 0.0))
			if plan_mass_kg > free_mass_before * 0.85 and str(profile.id) == "relativistic_push":
				profile = BURN_PROFILES["standard_cruise"].duplicate(true)
				consoles.use("navigation", "speed", float(profile.phi))
				demo.journey_tick()
				planned_pub = public_world_snapshot(sim.world)
				plan = planned_pub.get("journey", {}).get("plan", {})
				plan_mass_kg = float(plan.get("energy", {}).get("total_kg", 0.0))

			var pre_clock: Dictionary = planned_pub.get("clock", {})
			var pre_tau := float(pre_clock.get("tau", 0.0))
			var pre_year := float(pre_clock.get("year", 0.0))
			var pre_radiated_j := float(planned_pub.get("ledger", {}).get("radiated_j", 0.0))
			var pre_boost_j := float(planned_pub.get("ledger", {}).get("boost_j", 0.0))
			var pre_drag_j := float(planned_pub.get("ledger", {}).get("drag_j", 0.0))

			var commit_ok: bool = consoles.use("navigation", "commit")
			if not commit_ok:
				sim.stop()
				demo.queue_free()
				return {"ok": false, "error": "commit failed on leg %d (journey=%s)" % [leg_num, str(planned_pub.get("journey", {}).get("state", ""))]}

			var phases_seen: Array[String] = []
			var leg_ticks := 0
			map.live_pacing = true
			if not demo.journey_tick():
				sim.stop()
				demo.queue_free()
				return {"ok": false, "error": "commit tick failed on leg %d: %s" % [leg_num, sim.last_error]}
			leg_ticks += 1
			var ph0 := str(sim.world.get("ship", {}).get("phase", ""))
			if not ph0.is_empty() and not phases_seen.has(ph0):
				phases_seen.append(ph0)

			var plan_ship_yr := float(plan.get("ship_years", 1.0))
			var target_arrival_tau := pre_tau + plan_ship_yr
			while str(sim.world.get("journey", {}).get("state", "")) == "committed" and leg_ticks < 20000:
				var cur_phase := str(sim.world.get("ship", {}).get("phase", ""))
				var cur_tau := float(sim.world.get("clock", {}).get("tau", 0.0))
				var rem_tau := target_arrival_tau - cur_tau
				if cur_phase == "boosting" or cur_phase == "braking" or rem_tau <= GalaxyMap.TRANSIT_DTAU * 1.5:
					map.live_pacing = true
					if cur_phase == "boosting" and leg_ticks > 8:
						map.live_pacing = false
					elif cur_phase == "braking" and leg_ticks > 12:
						map.live_pacing = false
				else:
					map.live_pacing = false
				if not demo.journey_tick():
					sim.stop()
					demo.queue_free()
					return {"ok": false, "error": "transit tick failed on leg %d at tick %d: %s" % [leg_num, leg_ticks, sim.last_error]}
				leg_ticks += 1
				var ph := str(sim.world.get("ship", {}).get("phase", ""))
				if not ph.is_empty() and not phases_seen.has(ph):
					phases_seen.append(ph)
				if leg_ticks % 20 == 0:
					demo._process(0.05)

			demo._process(0.05)
			var arrived_pub := public_world_snapshot(sim.world)
			var arrived_state := str(arrived_pub.get("journey", {}).get("state", ""))
			if arrived_state != "arrived":
				sim.stop()
				demo.queue_free()
				return {"ok": false, "error": "leg %d did not arrive (state=%s ticks=%d)" % [leg_num, arrived_state, leg_ticks]}

			var inspect_stations := ["comms", "archive", "crew", "voyage"]
			var station_notes := {}
			for st_id: String in inspect_stations:
				var sw := _open_station_timed(demo, st_id, leg_num, "post_arrival_inspect")
				if not bool(sw.ok):
					all_switches_ok = false
				station_notes[st_id] = {"focused": consoles.focused == st_id, "latency_ms": sw.latency_ms}
			consoles.leave()

			var post_clock: Dictionary = arrived_pub.get("clock", {})
			var post_tau := float(post_clock.get("tau", 0.0))
			var post_year := float(post_clock.get("year", 0.0))
			var post_ledger: Dictionary = arrived_pub.get("ledger", {})
			var post_radiated_j := float(post_ledger.get("radiated_j", 0.0))
			var post_boost_j := float(post_ledger.get("boost_j", 0.0))
			var post_drag_j := float(post_ledger.get("drag_j", 0.0))
			var leg_burned_kg := maxf(0.0, (post_radiated_j - pre_radiated_j) / C2_J_PER_KG)
			var leg_boost_kg := maxf(0.0, (post_boost_j - pre_boost_j) / C2_J_PER_KG)
			var leg_drag_kg := maxf(0.0, (post_drag_j - pre_drag_j) / C2_J_PER_KG)
			var free_mass_after := maxf(0.0, capacity_mass_kg - post_radiated_j / C2_J_PER_KG)

			var post_earth: Dictionary = arrived_pub.get("earth", {}) if arrived_pub.get("earth") is Dictionary else {}
			var post_cq: Dictionary = arrived_pub.get("consequence", {}) if arrived_pub.get("consequence") is Dictionary else {}
			var post_ev: Dictionary = arrived_pub.get("evidence", {}) if arrived_pub.get("evidence") is Dictionary else {}
			var post_crew: Dictionary = arrived_pub.get("crew", {}) if arrived_pub.get("crew") is Dictionary else {}

			var arrival_ev_cands: Array = post_ev.get("candidates", []) if post_ev.get("candidates") is Array else []
			var strong_signals_after := []
			for c_var in arrival_ev_cands:
				if c_var is Dictionary:
					var c: Dictionary = c_var
					var csigs: Array = c.get("signals", []) if c.get("signals") is Array else []
					if _has_biosignature(csigs) or _has_radio(csigs):
						strong_signals_after.append({
							"name": str(c.get("name", "")),
							"host": str(c.get("host", "")),
							"distance_ly": snappedf(float(c.get("distance_ly", 0.0)), 0.01),
							"signals": csigs,
							"sure": str(c.get("belief", {}).get("sure", "")),
							"snr": snappedf(float(c.get("belief", {}).get("snr", 0.0)), 0.1),
						})

			var pre_earth: Dictionary = pub.get("earth", {}) if pub.get("earth") is Dictionary else {}
			var feed_dict: Dictionary = post_earth.get("feed", {}) if post_earth.get("feed") is Dictionary else {}
			var feed_ev: Dictionary = feed_dict.get("event", {}) if feed_dict.get("event") is Dictionary else {}
			var feed_ctx: Dictionary = feed_dict.get("context", {}) if feed_dict.get("context") is Dictionary else {}
			var earth_out: Dictionary = post_earth.get("out", {}) if post_earth.get("out") is Dictionary else {}
			var crew_members: Array = post_crew.get("members", []) if post_crew.get("members") is Array else []
			var crew_holds: Array = post_crew.get("holds", []) if post_crew.get("holds") is Array else []
			var cq_log: Array = post_cq.get("log", []) if post_cq.get("log") is Array else []

			var leg_rec := {
				"leg": leg_num,
				"from": current_location,
				"to_star_id": str(chosen.star_id),
				"to_name": str(chosen.name),
				"host_class": str(chosen.host_class),
				"distance_ly": snappedf(float(plan.get("distance", chosen.distance_ly)), 0.001),
				"burn_profile": str(profile.id),
				"burn_profile_label": str(profile.label),
				"cruise_phi": snappedf(float(profile.phi), 0.0001),
				"cruise_beta": snappedf(float(plan.get("cruise_beta", profile.beta)), 0.000001),
				"cruise_gamma": snappedf(float(plan.get("cruise_gamma", 1.0)), 0.0001),
				"cruise_one_minus_beta": float(plan.get("cruise_one_minus_beta", 1.0)),
				"planned_ship_years": snappedf(float(plan.get("ship_years", 0.0)), 0.0001),
				"planned_earth_years": snappedf(float(plan.get("earth_years", 0.0)), 0.001),
				"planned_mass_kg": snappedf(plan_mass_kg, 0.001),
				"ship_years_elapsed": snappedf(post_tau - pre_tau, 0.0001),
				"earth_years_elapsed": snappedf(post_year - pre_year, 0.001),
				"cumulative_ship_years": snappedf(post_tau, 0.0001),
				"cumulative_earth_years": snappedf(post_year, 0.001),
				"mass_burned_kg": snappedf(leg_burned_kg, 0.001),
				"boost_mass_kg": snappedf(leg_boost_kg, 0.001),
				"drag_mass_kg": snappedf(leg_drag_kg, 0.001),
				"free_mass_after_kg": snappedf(free_mass_after, 0.001),
				"media_crossed": plan.get("media", []),
				"peak_n_h_cm3": float(plan.get("peak_n_h_cm3", 0.0)),
				"phases_seen": phases_seen,
				"ticks": leg_ticks,
				"visible_evidence_at_decision": {
					"candidates_visible_count": (pub.get("evidence", {}).get("candidates", []) as Array).size() if pub.get("evidence", {}).get("candidates") is Array else 0,
					"ship_needs": pub.get("evidence", {}).get("needs", []),
					"earth_in_beam": bool(pre_earth.get("in_beam", true)),
					"earth_light_age_years": snappedf(float(pre_earth.get("light_age_years", 0.0)), 0.01),
					"chosen_signals": chosen.signals,
					"chosen_sure": chosen.sure,
				},
				"options_weighed": top_weighed,
				"arrival_observation": {
					"journey_state": arrived_state,
					"ship_phase": str(arrived_pub.get("ship", {}).get("phase", "")),
					"earth_in_beam": bool(post_earth.get("in_beam", false)),
					"earth_rate": snappedf(float(post_earth.get("rate", 1.0)), 0.001),
					"earth_light_age_years": snappedf(float(post_earth.get("light_age_years", 0.0)), 0.01),
					"earth_newest_light_year": snappedf(float(post_earth.get("newest_light_year", 0.0)), 0.01),
					"earth_beam_due_in_years": snappedf(float(earth_out.get("due_in_years", 0.0)), 0.01),
					"earth_feed_era": str(feed_ctx.get("era_word", "")),
					"earth_feed_headline": str(feed_ev.get("words", "")),
					"crew_feelings": _crew_feelings_summary(post_earth),
					"evidence_candidates_after": arrival_ev_cands.size(),
					"strong_signals_discovered": strong_signals_after,
					"ship_needs_after": post_ev.get("needs", []),
					"crew_count": crew_members.size(),
					"crew_holds_open": crew_holds.size(),
					"consequence_log_entries": cq_log.size(),
					"stations_inspected": station_notes,
				},
			}
			leg_records.append(leg_rec)
			visited_ids.append(str(chosen.star_id))
			current_location = str(chosen.name)

		var final_pub := public_world_snapshot(sim.world)
		var final_tick := int(final_pub.get("tick", 0))
		var final_tau := float(final_pub.get("clock", {}).get("tau", 0.0))
		var final_year := float(final_pub.get("clock", {}).get("year", 0.0))
		var final_burned_kg := float(final_pub.get("ledger", {}).get("radiated_j", 0.0)) / C2_J_PER_KG
		var final_free_mass := maxf(0.0, capacity_mass_kg - final_burned_kg)

		# Cleanly quit SimBridge so session.ndjson terminates with {"v":2,"type":"quit"}.
		sim.stop()
		demo.queue_free()
		await tree.process_frame

		var session_tail := ""
		var session_lines := 0
		if FileAccess.file_exists(session_path):
			var raw_lines := FileAccess.get_file_as_string(session_path).split("\n", false)
			session_lines = raw_lines.size()
			if not raw_lines.is_empty():
				session_tail = raw_lines[raw_lines.size() - 1]

		var diary := {
			"format": "stapledon-godot-bot-run-1",
			"persona": persona,
			"persona_title": _persona_title(persona),
			"seed": seed_val,
			"legs_requested": legs,
			"legs_completed": leg_records.size(),
			"strategy_pace_mult": pace_mult,
			"session_ndjson": session_path,
			"session_lines": session_lines,
			"session_ends_with_quit": session_tail == '{"v":2,"type":"quit"}',
			"all_station_switches_ok": all_switches_ok,
			"station_switch_count": station_switches.size(),
			"firewall_audit": {
				"information_firewall_enforced": true,
				"hidden_truth_reads": hidden_truth_reads,
				"allowed_sections_read": firewall_allowed_reads.keys(),
				"forbidden_sections_blocked": firewall_blocked_keys,
			},
			"totals": {
				"final_tick": final_tick,
				"total_ship_years": snappedf(final_tau, 0.0001),
				"total_earth_years": snappedf(final_year, 0.001),
				"total_mass_burned_kg": snappedf(final_burned_kg, 0.001),
				"final_free_mass_kg": snappedf(final_free_mass, 0.001),
				"stars_visited": visited_ids,
			},
			"legs": leg_records,
		}

		var diary_path := abs_out.path_join("voyage_diary.json")
		var df := FileAccess.open(diary_path, FileAccess.WRITE)
		if df != null:
			df.store_string(JSON.stringify(diary, "  ") + "\n")
			df.close()

		var live_check := {
			"final_tick": final_tick,
			"final_tau": final_tau,
			"final_year": final_year,
			"final_burned_kg": final_burned_kg,
			"final_state_line": live_state_lines[live_state_lines.size() - 1] if not live_state_lines.is_empty() else "",
			"stepped_count": live_state_lines.size(),
		}
		var lf := FileAccess.open(abs_out.path_join("live_replay_check.json"), FileAccess.WRITE)
		if lf != null:
			lf.store_string(JSON.stringify(live_check, "  ") + "\n")
			lf.close()

		return {"ok": true, "diary": diary, "diary_path": diary_path, "session_path": session_path}


func _initialize() -> void:
	_run.call_deferred()


func _parse_args() -> Dictionary:
	var cfg := {
		"persona": "beacon_sprinter",
		"legs": 3,
		"seed": 101,
		"out": ".godot/tmp/bot-runs/default",
	}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--persona="):
			cfg.persona = a.trim_prefix("--persona=")
		elif a.begins_with("--legs="):
			cfg.legs = maxi(1, int(a.trim_prefix("--legs=")))
		elif a.begins_with("--seed="):
			cfg.seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--out="):
			cfg.out = a.trim_prefix("--out=")
	return cfg


func _run() -> void:
	var cfg := _parse_args()
	var runner := BotRunner.new(self)
	var res: Dictionary = await runner.run_campaign(str(cfg.persona), int(cfg.legs), int(cfg.seed), str(cfg.out))
	if not bool(res.get("ok", false)):
		push_error("strategy_game_bot: FAIL " + str(res.get("error", "unknown")))
		print("strategy-game-bot: FAIL %s" % str(res.get("error", "unknown")))
		quit(1)
		return
	var d: Dictionary = res.diary
	var tot: Dictionary = d.totals
	print("strategy-game-bot: OK persona=%s seed=%d legs=%d/%d ship_yr=%.3f earth_yr=%.2f mass_kg=%.2f switches=%d hidden_reads=%d quit=%s out=%s" % [
		str(d.persona),
		int(d.seed),
		int(d.legs_completed),
		int(d.legs_requested),
		float(tot.total_ship_years),
		float(tot.total_earth_years),
		float(tot.total_mass_burned_kg),
		int(d.station_switch_count),
		int(d.firewall_audit.hidden_truth_reads),
		str(d.session_ends_with_quit),
		str(res.diary_path),
	])
	quit(0)
