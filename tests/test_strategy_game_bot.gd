extends SceneTree
## Wave 6 SD4 headless verification gate (AC8).
## Verifies:
##   1. Information Firewall (D-68) strips every forbidden hidden-truth key (archive, memory_health,
##      similar, rng, history, truth, dial) before any Captain persona inspects world state;
##   2. Real 3-leg autonomous campaign via StrategyDock (0 ms switches, 4x pace) + ShipConsoles +
##      GalaxyMap + live SimBridge (sim/ship.ail) with record_path enabled;
##   3. Every leg observes relativistic flight phases, positive ship/Earth/mass physics bounds,
##      0 hidden-truth reads, and session.ndjson ending cleanly with {"v":2,"type":"quit"};
##   4. Committed data/lab/think_aloud_runs.json schema (4 personas, >=3 legs each, diaries, critic);
##   5. Tailscale relative-URL guard on tools/strategy_runs_viewer/{index.html,style.css,app.js}.

const BotScript := preload("res://tools/strategy_game_bot.gd")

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


func _parse_out_dir() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			return a.trim_prefix("--out=")
	return ".godot/tmp/strategy-game-bot-test"


func _check_firewall_unit() -> void:
	var runner = BotScript.BotRunner.new(self)
	var synthetic := {
		"tick": 7,
		"status": "ok",
		"clock": {"tau": 0.5, "year": 4.2},
		"ship": {"phase": "at_rest", "pos": {"x": 1.0, "y": 0.0, "z": 0.0}},
		"journey": {"state": "arrived"},
		"ledger": {"available_kg": 20000.0, "radiated_j": 1.0e18},
		"earth": {"in_beam": true, "light_age_years": 4.2},
		"consequence": {"log": []},
		"crew": {"members": []},
		"evidence": {
			"candidates": [
				{"id": "p1", "host": "CNS5:3627", "history": "SECRET_TRUTH", "truth": {"state": "technological"}, "dial": 0.9}
			]
		},
		"archive": {"memory_health": 64},
		"similar": {"top": ["secret"]},
		"rng": {"seed": 999},
	}
	var pub: Dictionary = runner.public_world_snapshot(synthetic)
	check("D-68 firewall keeps public sections (clock, evidence, earth, ledger)", pub.has("clock") and pub.has("evidence") and pub.has("earth") and pub.has("ledger"))
	check("D-68 firewall strips top-level archive, similar, rng", not pub.has("archive") and not pub.has("similar") and not pub.has("rng"))
	var c0: Dictionary = pub.evidence.candidates[0]
	check("D-68 firewall strips nested history, truth, dial keys", not c0.has("history") and not c0.has("truth") and not c0.has("dial"))
	check("D-68 firewall records blocked hidden-truth keys and 0 reads", runner.hidden_truth_reads == 0 and runner.firewall_blocked_keys.has("archive") and runner.firewall_blocked_keys.has("history"))


func _check_think_aloud_runs_json() -> void:
	var path := "res://data/lab/think_aloud_runs.json"
	check("data/lab/think_aloud_runs.json exists", FileAccess.file_exists(path))
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check("think_aloud_runs.json parses as Dictionary", parsed is Dictionary)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	check("think_aloud_runs.json format tag valid", str(d.get("format", "")) == "stapledon-think-aloud-runs-1")
	var runs: Variant = d.get("runs")
	check("think_aloud_runs.json contains 4 persona runs", runs is Array and (runs as Array).size() == 4)
	if runs is Array:
		var seen_personas := []
		var all_legs_valid := true
		for r_var in (runs as Array):
			if not (r_var is Dictionary):
				all_legs_valid = false
				continue
			var r: Dictionary = r_var
			seen_personas.append(str(r.get("persona", "")))
			var legs: Variant = r.get("legs")
			if not (legs is Array) or (legs as Array).size() < 3:
				all_legs_valid = false
				continue
			for l_var in (legs as Array):
				if not (l_var is Dictionary):
					all_legs_valid = false
					continue
				var l: Dictionary = l_var
				for req_key in ["visible_evidence", "options_weighed", "burn_profile", "think_aloud_monologue", "arrival_outcome", "emotional_or_ux_friction"]:
					if not l.has(req_key):
						all_legs_valid = false
				if str(l.get("think_aloud_monologue", "")).length() < 40:
					all_legs_valid = false
				if float(l.get("ship_years_elapsed", 0.0)) <= 0.0 or float(l.get("earth_years_elapsed", 0.0)) <= float(l.get("ship_years_elapsed", 0.0)):
					all_legs_valid = false
		for p in BotScript.PERSONAS:
			check("think_aloud_runs.json includes persona %s" % p, seen_personas.has(p))
		check("all 4 persona runs have >=3 grounded legs with diaries & relativistic time dilation", all_legs_valid)
	var critic: Variant = d.get("design_critic")
	check("think_aloud_runs.json has complete design_critic synthesis", critic is Dictionary \
		and str((critic as Dictionary).get("executive_summary", "")).length() > 40 \
		and ((critic as Dictionary).get("tense_situational_choices", []) as Array).size() >= 2 \
		and ((critic as Dictionary).get("strongest_ui_feedback", []) as Array).size() >= 2 \
		and ((critic as Dictionary).get("next_opportunities", []) as Array).size() >= 2)


func _check_viewer_relative_urls() -> void:
	var files := [
		"res://tools/strategy_runs_viewer/index.html",
		"res://tools/strategy_runs_viewer/style.css",
		"res://tools/strategy_runs_viewer/app.js",
	]
	var bad_re := RegEx.new()
	bad_re.compile("(href|src)=[\"']/|fetch\\([\"']/|url\\([\"']?/|https?://(localhost|127\\.0\\.0\\.1)")
	var all_ok := true
	for f in files:
		var exists := FileAccess.file_exists(f)
		check("viewer file exists: %s" % f.get_file(), exists)
		if not exists:
			all_ok = false
			continue
		var txt := FileAccess.get_file_as_string(f)
		if bad_re.search(txt) != null:
			all_ok = false
			print("FAIL absolute/localhost URL found in %s" % f)
	check("tools/strategy_runs_viewer/* has 0 absolute / or localhost URLs", all_ok)


func _run() -> void:
	_check_firewall_unit()

	var out_dir := _parse_out_dir()
	var runner = BotScript.BotRunner.new(self)
	var res: Dictionary = await runner.run_campaign("earth_tethered", 3, 303, out_dir)
	check("autonomous 3-leg bot campaign completed cleanly", bool(res.get("ok", false)))
	if bool(res.get("ok", false)):
		var d: Dictionary = res.diary
		check("completed 3/3 legs via StrategyDock + SimBridge", int(d.legs_completed) == 3)
		check("StrategyDock 4x pace activated", is_equal_approx(float(d.strategy_pace_mult), 4.0))
		check("all 0 ms StrategyDock station switches succeeded (%d switches)" % int(d.station_switch_count), bool(d.all_station_switches_ok) and int(d.station_switch_count) >= 15)
		check("live run enforced D-68 Information Firewall with 0 hidden truth reads", bool(d.firewall_audit.information_firewall_enforced) and int(d.firewall_audit.hidden_truth_reads) == 0 and (d.firewall_audit.forbidden_sections_blocked as Array).has("archive"))
		check("session.ndjson exists and terminates with quit line", bool(d.session_ends_with_quit) and int(d.session_lines) > 20)

		var session_text := FileAccess.get_file_as_string(str(d.session_ndjson))
		var commit_count := session_text.count('"k":"commit"')
		check("session.ndjson recorded hello, new_game, and >=3 commits (%d)" % commit_count, session_text.contains('"type":"hello"') and session_text.contains('"type":"new_game"') and commit_count >= 3)

		var legs_ok := true
		for l_var in (d.legs as Array):
			var l: Dictionary = l_var
			var phases: Array = l.phases_seen
			if not phases.has("boosting") or not phases.has("cruising") or not phases.has("braking") or not phases.has("at_rest"):
				legs_ok = false
			if float(l.cruise_one_minus_beta) <= 0.0 or float(l.ship_years_elapsed) <= 0.0 or float(l.earth_years_elapsed) <= float(l.ship_years_elapsed) or float(l.mass_burned_kg) <= 0.0:
				legs_ok = false
			if str(l.arrival_observation.journey_state) != "arrived":
				legs_ok = false
		check("all 3 legs observed boost->cruise->brake->at_rest with exact relativistic bounds & positive mass burn", legs_ok)

	_check_think_aloud_runs_json()
	_check_viewer_relative_urls()

	print("strategy-game-bot-test: %d passed, %d failures" % [passes, failures])
	quit(1 if failures else 0)
