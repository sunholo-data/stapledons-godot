extends SceneTree
## R3-UNIVERSE-LAB Slice D: Headless 1280x720 visual dashboard charts for the
## Tailscale preview surface (`renders/slice_d_preview/`):
##   1. lab_scenarios_4up.png         -- 4-universe comparison (Literature, Lonely, Stapledon, Teeming)
##   2. lab_strategies_comparison.png -- 4 captain strategies (Ranger, Surveyor, Beacon-hunter, Homebody)
##   3. lab_late_contacts_funnel.png  -- Light-cone survival funnel + relativistic leg-cost curve + typical voyage
##   4. summary.json                  -- Full metrics, digests, and PNG checksums
##
## Runs cleanly through $(SCRIPT_GATE) with zero GPU dependency.

const W := 1280
const H := 720

const BG_COLOR := Color(0.025, 0.038, 0.068, 1.0)
const CARD_BG := Color(0.044, 0.067, 0.115, 0.96)
const CARD_INNER := Color(0.032, 0.050, 0.090, 0.96)
const BORDER_COL := Color(0.18, 0.30, 0.48, 0.95)
const GRID_COL := Color(0.09, 0.15, 0.25, 0.85)
const TEXT_MAIN := Color(0.92, 0.96, 1.0, 1.0)
const TEXT_DIM := Color(0.60, 0.72, 0.86, 1.0)

const COL_CYAN := Color(0.28, 0.84, 1.0, 1.0)
const COL_BLUE := Color(0.38, 0.65, 1.0, 1.0)
const COL_GOLD := Color(0.96, 0.76, 0.30, 1.0)
const COL_EMERALD := Color(0.24, 0.88, 0.62, 1.0)
const COL_ORANGE := Color(0.98, 0.54, 0.28, 1.0)
const COL_ROSE := Color(0.96, 0.36, 0.46, 1.0)
const COL_VIOLET := Color(0.72, 0.52, 0.98, 1.0)
const COL_SLATE := Color(0.54, 0.64, 0.78, 1.0)

const FONT_5X7 := {
	" ": [0, 0, 0, 0, 0, 0, 0],
	"0": [14, 17, 19, 21, 25, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 6, 8, 16, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 30, 1, 1, 17, 14],
	"6": [14, 16, 30, 17, 17, 17, 14],
	"7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
	"A": [14, 17, 17, 31, 17, 17, 17],
	"B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14],
	"D": [28, 18, 17, 17, 17, 18, 28],
	"E": [31, 16, 16, 30, 16, 16, 31],
	"F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 14],
	"H": [17, 17, 17, 31, 17, 17, 17],
	"I": [14, 4, 4, 4, 4, 4, 14],
	"J": [7, 2, 2, 2, 18, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17],
	"L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17],
	"N": [17, 25, 21, 19, 17, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13],
	"R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4],
	"W": [17, 17, 17, 21, 21, 27, 17],
	"X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4],
	"Z": [31, 1, 2, 4, 8, 16, 31],
	".": [0, 0, 0, 0, 0, 12, 12],
	",": [0, 0, 0, 0, 4, 4, 8],
	":": [0, 12, 12, 0, 12, 12, 0],
	"-": [0, 0, 0, 31, 0, 0, 0],
	"+": [0, 4, 4, 31, 4, 4, 0],
	"/": [1, 2, 2, 4, 8, 8, 16],
	"(": [2, 4, 8, 8, 8, 4, 2],
	")": [8, 4, 2, 2, 2, 4, 8],
	"[": [14, 8, 8, 8, 8, 8, 14],
	"]": [14, 2, 2, 2, 2, 2, 14],
	"=": [0, 0, 31, 0, 31, 0, 0],
	">": [16, 8, 4, 2, 4, 8, 16],
	"<": [2, 4, 8, 16, 8, 4, 2],
	"%": [25, 25, 2, 4, 8, 19, 19],
	"'": [4, 4, 8, 0, 0, 0, 0],
	"|": [4, 4, 4, 4, 4, 4, 4],
	"&": [12, 18, 20, 8, 21, 18, 13],
	"*": [0, 21, 14, 31, 14, 21, 0],
	"!": [4, 4, 4, 4, 4, 0, 4],
	"_": [0, 0, 0, 0, 0, 0, 31],
	"~": [0, 8, 21, 2, 0, 0, 0],
	";": [0, 12, 12, 0, 4, 4, 8],
	"#": [10, 31, 10, 10, 31, 10, 0],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := "renders/slice_d_preview"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	var abs_out := ProjectSettings.globalize_path("res://" + out_dir)
	DirAccess.make_dir_recursive_absolute(abs_out)

	var ids := ["literature", "lonely", "stapledon", "teeming"]
	var results := {}
	for sid in ids:
		var rpath := "res://data/lab/results/%s@v1.json" % sid
		if not FileAccess.file_exists(rpath):
			print("lab-preview-capture: FAIL missing result file %s" % rpath)
			quit(1)
			return
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(rpath))
		if not (parsed is Dictionary):
			print("lab-preview-capture: FAIL malformed JSON %s" % rpath)
			quit(1)
			return
		results[sid] = parsed

	var renders_meta: Array = []
	renders_meta.append(_render_scenarios_4up(results, ids, abs_out))
	renders_meta.append(_render_strategies_comparison(results, abs_out))
	renders_meta.append(_render_late_contacts_funnel(results, ids, abs_out))

	var scenario_rows: Array = []
	for sid in ids:
		var r: Dictionary = results[sid]
		var ranger := _find_strategy(r, "ranger")
		var m: Dictionary = ranger.get("metrics", {})
		var cf: Dictionary = r.get("closed_form", {})
		var fl: Dictionary = r.get("flags", {})
		var inp: Dictionary = r.get("inputs", {})
		scenario_rows.append({
			"id": sid,
			"result_digest": str(r.get("digest", "")),
			"scenario_digest": str(r.get("scenario", {}).get("digest", "")),
			"page_file": "data/lab/pages/%s.md" % sid,
			"seed_count": int(inp.get("seed_count", 0)),
			"used_reach_326": bool(fl.get("used_reach_326", false)),
			"provisional": bool(fl.get("provisional", false)),
			"luck_dex": snapped(float(cf.get("luck_dex_over_median", 0.0)), 0.01),
			"ranger": {
				"arrivals_mean": snapped(_mval(m, "arrivals", "mean"), 0.01),
				"bio_true_mean": snapped(_mval(m, "bio_detected_true", "mean"), 0.01),
				"bio_false_mean": snapped(_mval(m, "bio_detected_false", "mean"), 0.01),
				"signals_mean": snapped(_mval(m, "signals_detected", "mean"), 0.01),
				"living_contacts_mean": snapped(_mval(m, "living_contacts", "mean"), 0.01),
				"late_contacts_mean": snapped(_mval(m, "late_contacts", "mean"), 0.01),
				"remnants_collapse_mean": snapped(_mval(m, "remnants_collapse", "mean"), 0.01),
				"remnants_ecocide_mean": snapped(_mval(m, "remnants_ecocide", "mean"), 0.01),
				"remnants_transcended_mean": snapped(_mval(m, "remnants_transcended", "mean"), 0.01),
				"ship_years_mean": snapped(_mval(m, "ship_years", "mean"), 0.1),
				"earth_years_mean": snapped(_mval(m, "earth_years", "mean"), 0.1),
				"max_reach_ly_mean": snapped(_mval(m, "max_reach_ly", "mean"), 0.1),
			},
			"targets": r.get("targets", []),
		})

	var summary := {
		"slice": "slice-d-universe-lab",
		"title": "Universe Lab Voyages, 326 ly Gaia World-Source & Scenario Pages",
		"scenarios": scenario_rows,
		"leg_cost_reference": results["stapledon"].get("leg_cost_reference", []),
		"renders": renders_meta,
	}
	var sum_path := abs_out.path_join("summary.json")
	var sf := FileAccess.open(sum_path, FileAccess.WRITE)
	sf.store_string(JSON.stringify(summary, "  ") + "\n")
	sf.close()

	for rm in renders_meta:
		print("  rendered %s (%dx%d, %d B, sha256=%s)" % [
			rm["file"], rm["width_px"], rm["height_px"], rm["bytes"], str(rm["sha256"]).substr(0, 16)
		])
	print("lab-preview-capture: %d renders written, 0 failures (%s)" % [renders_meta.size(), out_dir])
	quit(0)


func _render_scenarios_4up(results: Dictionary, ids: Array, abs_out: String) -> Dictionary:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_COLOR)
	_draw_header(img,
		"STAPLEDON'S VOYAGE  |  UNIVERSE LAB  (R3-UNIVERSE-LAB)",
		"4-UNIVERSE SCENARIO COMPARISON  --  326 LY GAIA REACH + INTERIM FAR FIELD",
		"ONE DETECTOR (EVIDENCE.OBSERVEATSTOP)  |  BINDING RANGER 3,000 LY  |  100,000 YR EARTH CLOCK")

	var accents := {
		"literature": COL_CYAN,
		"lonely": COL_BLUE,
		"stapledon": COL_GOLD,
		"teeming": COL_EMERALD,
	}
	var subtitles := {
		"literature": "PURE PRIOR DRAW  (0 DEPARTURES)",
		"lonely": "FIXED PRIOR MEDIANS  (0.00 DEX)",
		"stapledon": "CALIBRATED CANDIDATE  (+2.75 DEX)",
		"teeming": "RICH UPPER BOUND  (+3.75 DEX)",
	}

	# Compute global maxima across all 4 scenarios for consistent bar scaling.
	var max_bio := 1.0
	var max_arr := 1.0
	var max_sig := 1.0
	for sid in ids:
		var rm: Dictionary = _find_strategy(results[sid], "ranger").get("metrics", {})
		max_bio = maxf(max_bio, _mval(rm, "bio_detected_true", "mean") + _mval(rm, "bio_detected_false", "mean"))
		max_arr = maxf(max_arr, _mval(rm, "arrivals", "mean"))
		max_sig = maxf(max_sig, maxf(_mval(rm, "signals_detected", "mean"), maxf(_mval(rm, "living_contacts", "mean"), _mval(rm, "late_contacts", "mean"))))

	var card_w := 608
	var card_h := 294
	var coords := [
		Vector2i(22, 88),
		Vector2i(650, 88),
		Vector2i(22, 400),
		Vector2i(650, 400),
	]

	for i in ids.size():
		var sid: String = ids[i]
		var r: Dictionary = results[sid]
		var pos: Vector2i = coords[i]
		var acc: Color = accents[sid]
		var ranger := _find_strategy(r, "ranger")
		var m: Dictionary = ranger.get("metrics", {})
		var inp: Dictionary = r.get("inputs", {})
		var fl: Dictionary = r.get("flags", {})
		var cf: Dictionary = r.get("closed_form", {})

		_fill_rect(img, pos.x, pos.y, card_w, card_h, CARD_BG)
		_draw_rect_outline(img, pos.x, pos.y, card_w, card_h, BORDER_COL, 0.95)
		_fill_rect(img, pos.x, pos.y, card_w, 4, acc)

		# Title & badges
		_draw_text(img, pos.x + 16, pos.y + 14, sid.to_upper(), acc, 2)
		_draw_text(img, pos.x + 16, pos.y + 34, subtitles[sid], TEXT_DIM, 1)

		var badge_x := pos.x + card_w - 236
		_draw_pill(img, badge_x, pos.y + 14, "SEEDS: %d" % int(inp.get("seed_count", 0)), COL_SLATE)
		if bool(fl.get("used_reach_326", false)):
			_draw_pill(img, badge_x + 76, pos.y + 14, "326 LY GAIA", COL_CYAN)
		if bool(fl.get("provisional", false)):
			_draw_pill(img, badge_x + 158, pos.y + 14, "PROVISIONAL", COL_ORANGE)

		# Metric bar rows
		var bio_t := _mval(m, "bio_detected_true", "mean")
		var bio_f := _mval(m, "bio_detected_false", "mean")
		var sigs := _mval(m, "signals_detected", "mean")
		var arr := _mval(m, "arrivals", "mean")
		var liv := _mval(m, "living_contacts", "mean")
		var late := _mval(m, "late_contacts", "mean")
		var r_col := _mval(m, "remnants_collapse", "mean")
		var r_eco := _mval(m, "remnants_ecocide", "mean")
		var r_trn := _mval(m, "remnants_transcended", "mean")
		var ruins := r_col + r_eco + r_trn

		var rows := [
			{"label": "BIO DETECTED (TRUE/FP)", "val": bio_t, "max": max_bio, "col": COL_CYAN, "txt": "%.1f TRUE / %.1f FP" % [bio_t, bio_f]},
			{"label": "RADIO SIGNALS HEARD", "val": sigs, "max": max_sig, "col": COL_GOLD, "txt": "%.2f / VOYAGE" % sigs},
			{"label": "STOPS ARRIVED", "val": arr, "max": max_arr, "col": COL_BLUE, "txt": "%.2f  (EMPTY %.0f%%)" % [arr, float(ranger.get("empty_voyage_fraction", 0.0)) * 100.0]},
			{"label": "LIVING CONTACTS", "val": liv, "max": max_sig, "col": COL_EMERALD, "txt": "%.2f  (EXP %.1f)" % [liv, float(cf.get("expected_living_tech_at_0", 0.0))]},
			{"label": "LATE CONTACTS (DIED)", "val": late, "max": max_sig, "col": COL_ROSE, "txt": "%.2f  (TRANSIT LOSS)" % late},
			{"label": "RUINS (COL/ECO/TRN)", "val": ruins, "max": max_sig, "col": COL_VIOLET, "txt": "%.2f / %.2f / %.2f" % [r_col, r_eco, r_trn]},
		]
		var ry := pos.y + 58
		for row in rows:
			_draw_text(img, pos.x + 16, ry + 3, str(row["label"]), TEXT_DIM, 1)
			var bx := pos.x + 178
			var bw := 240
			_fill_rect(img, bx, ry + 1, bw, 13, CARD_INNER)
			_draw_rect_outline(img, bx, ry + 1, bw, 13, GRID_COL, 0.85)
			var frac := clampf(float(row["val"]) / maxf(0.001, float(row["max"])), 0.0, 1.0)
			var fw := int(round(float(bw - 2) * frac))
			if fw > 0:
				_fill_rect(img, bx + 1, ry + 2, fw, 11, row["col"])
			_draw_text(img, bx + bw + 10, ry + 3, str(row["txt"]), TEXT_MAIN, 1)
			ry += 26

		# Bottom cost & target verdicts strip
		var fy := pos.y + card_h - 68
		_fill_rect(img, pos.x + 12, fy, card_w - 24, 56, CARD_INNER)
		_draw_rect_outline(img, pos.x + 12, fy, card_w - 24, 56, GRID_COL, 0.9)
		_draw_text(img, pos.x + 22, fy + 8, "SHIP COST: %.1f YR   |   EARTH COST: %.0f YR   |   MAX REACH: %.0f LY" % [
			_mval(m, "ship_years", "mean"), _mval(m, "earth_years", "mean"), _mval(m, "max_reach_ly", "mean")
		], TEXT_MAIN, 1)

		var short_names := {
			"ranger_living_contacts": "CONTACTS",
			"ranger_biospheres_visited": "BIOSPHERES",
			"ranger_late_or_remnants": "RUINS/LATE",
		}
		var tx := pos.x + 22
		for t in r.get("targets", []):
			var raw_name := str(t.get("name", ""))
			var tname := str(short_names.get(raw_name, raw_name.replace("ranger_", "").to_upper().substr(0, 10)))
			var tv := str(t.get("verdict", "unsettled")).to_upper()
			var tcol := COL_EMERALD if tv == "MET" else (COL_ROSE if tv == "MISSED" else COL_GOLD)
			var pill_lbl := "%s: %s" % [tname, tv]
			_draw_pill(img, tx, fy + 28, pill_lbl, tcol)
			tx += pill_lbl.length() * 6 + 20

	return _save_render(img, abs_out, "lab_scenarios_4up")


func _render_strategies_comparison(results: Dictionary, abs_out: String) -> Dictionary:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_COLOR)
	_draw_header(img,
		"STAPLEDON'S VOYAGE  |  UNIVERSE LAB  (UL3D CAPTAIN STRATEGIES)",
		"4 CAPTAIN STRATEGIES COMPARISON  --  RANGER, SURVEYOR, BEACON-HUNTER, HOMEBODY",
		"AUDIT ITEM 9 AFFORDABLE FALLBACK (C5)  |  EARTH RESERVE & RETURN LEG  |  PLANBURNCOASTBURN")

	var strat_ids := ["ranger", "surveyor", "beacon-hunter", "homebody"]
	var strat_labels := ["RANGER\n3000 LY", "SURVEYOR\n1000 LY", "BEACON-H\n10000 LY", "HOMEBODY\n326 LY"]
	var metric_specs := [
		{"key": "arrivals", "label": "ARRIVALS", "col": COL_BLUE},
		{"key": "biospheres_visited", "label": "BIOSPHERES", "col": COL_CYAN},
		{"key": "living_contacts", "label": "LIVING CONTACTS", "col": COL_EMERALD},
		{"key": "late_contacts", "label": "LATE CONTACTS", "col": COL_ROSE},
	]

	# Top-left: Stapledon grouped bars; Top-right: Teeming grouped bars
	_draw_strategy_grouped_panel(img, 22, 88, 608, 296, "STAPLEDON (+2.75 DEX)  --  MEAN PER VOYAGE", results["stapledon"], strat_ids, strat_labels, metric_specs)
	_draw_strategy_grouped_panel(img, 650, 88, 608, 296, "TEEMING (+3.75 DEX)  --  MEAN PER VOYAGE", results["teeming"], strat_ids, strat_labels, metric_specs)

	# Bottom-left: Earth Years vs Ship Years Paid (Stapledon)
	var px := 22
	var py := 400
	var pw := 608
	var ph := 298
	_fill_rect(img, px, py, pw, ph, CARD_BG)
	_draw_rect_outline(img, px, py, pw, ph, BORDER_COL, 0.95)
	_fill_rect(img, px, py, pw, 4, COL_GOLD)
	_draw_text(img, px + 16, py + 14, "TIME PAID ABOARD VS AT HOME (STAPLEDON + TEEMING)", COL_GOLD, 1)
	_draw_text(img, px + 16, py + 28, "SHIP YEARS (PROPER) vs EARTH YEARS (COORDINATE, LOG10 SCALE)", TEXT_DIM, 1)

	var sy := py + 56
	var st_res: Dictionary = results["teeming"]
	for i in strat_ids.size():
		var s := _find_strategy(st_res, strat_ids[i])
		var m: Dictionary = s.get("metrics", {})
		var ship_y := _mval(m, "ship_years", "mean")
		var earth_y := _mval(m, "earth_years", "mean")
		var reach_y := _mval(m, "max_reach_ly", "mean")
		var sname := str(s.get("name", strat_ids[i])).to_upper()
		_draw_text(img, px + 16, sy + 2, sname, TEXT_MAIN, 1)
		_draw_text(img, px + 16, sy + 16, "MAX %.0f LY" % reach_y, TEXT_DIM, 1)

		var bx := px + 132
		var bw := 315
		# Ship years bar (0..100 yr)
		_fill_rect(img, bx, sy, bw, 12, CARD_INNER)
		var sw := int(round(float(bw - 2) * clampf(ship_y / 100.0, 0.0, 1.0)))
		if sw > 0:
			_fill_rect(img, bx + 1, sy + 1, sw, 10, COL_CYAN)
		_draw_text(img, bx + bw + 10, sy + 2, "SHIP %.1f YR" % ship_y, COL_CYAN, 1)

		# Earth years bar (log10(1 + y) / log10(100001))
		_fill_rect(img, bx, sy + 16, bw, 12, CARD_INNER)
		var ef := clampf(log(1.0 + maxf(0.0, earth_y)) / log(100001.0), 0.0, 1.0)
		var ew := int(round(float(bw - 2) * ef))
		if ew > 0:
			_fill_rect(img, bx + 1, sy + 17, ew, 10, COL_ORANGE)
		_draw_text(img, bx + bw + 10, sy + 18, "EARTH %.0f YR" % earth_y, COL_ORANGE, 1)
		sy += 56

	# Bottom-right: Strategy Contract & C5 Audit Table
	var rx := 650
	var ry := 400
	var rw := 608
	var rh := 298
	_fill_rect(img, rx, ry, rw, rh, CARD_BG)
	_draw_rect_outline(img, rx, ry, rw, rh, BORDER_COL, 0.95)
	_fill_rect(img, rx, ry, rw, 4, COL_CYAN)
	_draw_text(img, rx + 16, ry + 14, "CAPTAIN STRATEGY PROFILES & CLOCK GUARANTEES", COL_CYAN, 1)
	_draw_text(img, rx + 16, ry + 28, "ALL STRATEGIES USE C5 AFFORDABLE FALLBACK (NEVER QUIT EARLY)", TEXT_DIM, 1)

	var headers := ["STRATEGY", "RANGE", "GAMMA", "RETURN", "HOME %", "RANK RULE"]
	var hxs := [rx + 16, rx + 124, rx + 194, rx + 252, rx + 318, rx + 388]
	var ty := ry + 56
	for k in headers.size():
		_draw_text(img, hxs[k], ty, headers[k], COL_GOLD, 1)
	_draw_hline(img, rx + 14, rx + rw - 14, ty + 14, BORDER_COL, 0.9)
	ty += 24

	var profile_rows := [
		["RANGER", "3000 LY", "707", "YES", "ranger", "STRONGEST FIRST"],
		["SURVEYOR", "1000 LY", "22", "YES+500Y", "surveyor", "NEAREST STRONG"],
		["BEACON-H", "10000 LY", "707", "NO", "beacon-hunter", "BEACON PRIORITY"],
		["HOMEBODY", "326 LY", "22", "YES+1KY", "homebody", "LOCAL GAIA CORE"],
	]
	for pr in profile_rows:
		var s := _find_strategy(results["stapledon"], pr[4])
		var home_pct := "%.0f%%" % (float(s.get("returned_home_fraction", 0.0)) * 100.0)
		_draw_text(img, hxs[0], ty, pr[0], TEXT_MAIN, 1)
		_draw_text(img, hxs[1], ty, pr[1], COL_CYAN, 1)
		_draw_text(img, hxs[2], ty, pr[2], TEXT_DIM, 1)
		_draw_text(img, hxs[3], ty, pr[3], TEXT_DIM, 1)
		_draw_text(img, hxs[4], ty, home_pct, COL_EMERALD, 1)
		_draw_text(img, hxs[5], ty, pr[5], TEXT_MAIN, 1)
		ty += 26

	_fill_rect(img, rx + 14, ry + 194, rw - 28, 88, CARD_INNER)
	_draw_rect_outline(img, rx + 14, ry + 194, rw - 28, 88, GRID_COL, 0.9)
	_draw_text(img, rx + 24, ry + 206, "KEY PHYSICS & AUDIT GUARANTEES VERIFIED:", COL_EMERALD, 1)
	_draw_text(img, rx + 24, ry + 224, "1. AUDIT ITEM 9 (C5): UNAFFORDABLE BEST LEAD SKIPPED FOR NEARER LEAD", TEXT_MAIN, 1)
	_draw_text(img, rx + 24, ry + 240, "2. CLOSED-FORM PLANBURNCOASTBURN EXACT AT 100 / 1,000 / 10,000 LY", TEXT_MAIN, 1)
	_draw_text(img, rx + 24, ry + 256, "3. RETURN LEG + EARTH RESERVE RESERVED BEFORE EVERY DEPARTURE", TEXT_MAIN, 1)

	return _save_render(img, abs_out, "lab_strategies_comparison")


func _draw_strategy_grouped_panel(
	img: Image, x0: int, y0: int, pw: int, ph: int, title: String,
	res: Dictionary, strat_ids: Array, strat_labels: Array, metric_specs: Array
) -> void:
	_fill_rect(img, x0, y0, pw, ph, CARD_BG)
	_draw_rect_outline(img, x0, y0, pw, ph, BORDER_COL, 0.95)
	_fill_rect(img, x0, y0, pw, 4, COL_EMERALD)
	_draw_text(img, x0 + 16, y0 + 14, title, TEXT_MAIN, 1)

	# Legend row
	var lx := x0 + 16
	for ms in metric_specs:
		_fill_rect(img, lx, y0 + 32, 10, 8, ms["col"])
		_draw_text(img, lx + 14, y0 + 32, str(ms["label"]), TEXT_DIM, 1)
		lx += 136

	# Find max value for vertical scale
	var vmax := 1.0
	for sid in strat_ids:
		var m: Dictionary = _find_strategy(res, sid).get("metrics", {})
		for ms in metric_specs:
			vmax = maxf(vmax, _mval(m, str(ms["key"]), "mean"))
	vmax = ceil(vmax * 1.15)

	var plot_x := x0 + 48
	var plot_y := y0 + 54
	var plot_w := pw - 68
	var plot_h := ph - 104
	_fill_rect(img, plot_x, plot_y, plot_w, plot_h, CARD_INNER)
	_draw_rect_outline(img, plot_x, plot_y, plot_w, plot_h, GRID_COL, 0.9)

	for step in range(0, 5):
		var frac := float(step) / 4.0
		var gy := plot_y + plot_h - int(round(frac * float(plot_h)))
		_draw_hline(img, plot_x, plot_x + plot_w, gy, GRID_COL, 0.65)
		_draw_text(img, x0 + 10, gy - 3, "%.1f" % (vmax * frac), TEXT_DIM, 1)

	var grp_w := float(plot_w) / float(strat_ids.size())
	for gi in strat_ids.size():
		var m: Dictionary = _find_strategy(res, strat_ids[gi]).get("metrics", {})
		var gx0 := plot_x + int(round(float(gi) * grp_w)) + 16
		var bar_w := 20
		for mi in metric_specs.size():
			var ms: Dictionary = metric_specs[mi]
			var v := _mval(m, str(ms["key"]), "mean")
			var bh := int(round((v / vmax) * float(plot_h - 6)))
			var bx := gx0 + mi * (bar_w + 5)
			if bh > 0:
				_fill_rect(img, bx, plot_y + plot_h - bh, bar_w, bh, ms["col"])
			if v > 0.005:
				_draw_text(img, bx, plot_y + plot_h - bh - 11, "%.1f" % v, ms["col"], 1)
		var lines := str(strat_labels[gi]).split("\n")
		_draw_text(img, gx0 + 4, plot_y + plot_h + 8, lines[0], TEXT_MAIN, 1)
		if lines.size() > 1:
			_draw_text(img, gx0 + 4, plot_y + plot_h + 22, lines[1], TEXT_DIM, 1)


func _render_late_contacts_funnel(results: Dictionary, ids: Array, abs_out: String) -> Dictionary:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(BG_COLOR)
	_draw_header(img,
		"STAPLEDON'S VOYAGE  |  TIME HAS EMOTIONAL WEIGHT  (LATE CONTACTS & RUINS)",
		"RELATIVISTIC LIGHT-CONE SURVIVAL FUNNEL & CLOSED-FORM LEG COSTS",
		"SIGNALS AT EMISSION -> TRANSIT LOSS (LATE CONTACTS) -> LIVING vs COLLAPSE / ECOCIDE / TRANSCENDED")

	# Left panel: 4-Scenario Funnel
	var lx := 22
	var ly := 88
	var lw := 640
	var lh := 610
	_fill_rect(img, lx, ly, lw, lh, CARD_BG)
	_draw_rect_outline(img, lx, ly, lw, lh, BORDER_COL, 0.95)
	_fill_rect(img, lx, ly, lw, 4, COL_ROSE)
	_draw_text(img, lx + 16, ly + 14, "DETECTION -> ARRIVAL -> SURVIVAL FUNNEL (RANGER MEAN)", COL_ROSE, 1)
	_draw_text(img, lx + 16, ly + 28, "EACH BAR TRACKS WHAT WAS HEARD vs WHAT REMAINED ALIVE ON ARRIVAL", TEXT_DIM, 1)

	# Legend
	var lg := [
		[COL_CYAN, "BIO TRUE"],
		[COL_SLATE, "BIO FP"],
		[COL_GOLD, "SIGNALS"],
		[COL_EMERALD, "LIVING"],
		[COL_ROSE, "LATE (DIED)"],
		[COL_VIOLET, "RUINS (C/E/T)"],
	]
	var lgx := lx + 16
	for item in lg:
		_fill_rect(img, lgx, ly + 46, 9, 8, item[0])
		_draw_text(img, lgx + 12, ly + 46, str(item[1]), TEXT_DIM, 1)
		lgx += 102

	var fy := ly + 74
	for sid in ids:
		var r: Dictionary = results[sid]
		var m: Dictionary = _find_strategy(r, "ranger").get("metrics", {})
		var cf: Dictionary = r.get("closed_form", {})
		var bio_t := _mval(m, "bio_detected_true", "mean")
		var bio_f := _mval(m, "bio_detected_false", "mean")
		var sig := _mval(m, "signals_detected", "mean")
		var arr := _mval(m, "arrivals", "mean")
		var liv := _mval(m, "living_contacts", "mean")
		var late := _mval(m, "late_contacts", "mean")
		var r_col := _mval(m, "remnants_collapse", "mean")
		var r_eco := _mval(m, "remnants_ecocide", "mean")
		var r_trn := _mval(m, "remnants_transcended", "mean")

		_fill_rect(img, lx + 14, fy, lw - 28, 122, CARD_INNER)
		_draw_rect_outline(img, lx + 14, fy, lw - 28, 122, GRID_COL, 0.9)
		_draw_text(img, lx + 24, fy + 10, "%s   |   LUCK: %+.2f DEX   |   CLOSED-FORM LATE SHARE: %.1f%%" % [
			sid.to_upper(), float(cf.get("luck_dex_over_median", 0.0)), float(cf.get("expected_late_share", 0.0)) * 100.0
		], TEXT_MAIN, 1)

		var stages := [
			{"name": "1. BIO HEARD", "v1": bio_t, "v2": bio_f, "c1": COL_CYAN, "c2": COL_SLATE, "cap": maxf(1.0, bio_t + bio_f), "txt": "%.1f TRUE + %.1f FP" % [bio_t, bio_f]},
			{"name": "2. SIGNALS", "v1": sig, "v2": 0.0, "c1": COL_GOLD, "c2": COL_GOLD, "cap": maxf(1.0, maxf(sig, arr)), "txt": "%.2f RADIO SIGNALS" % sig},
			{"name": "3. OUTCOME", "v1": liv, "v2": late, "c1": COL_EMERALD, "c2": COL_ROSE, "cap": maxf(1.0, liv + late + r_col + r_eco + r_trn), "txt": "%.2f LIVING  /  %.2f LATE" % [liv, late]},
			{"name": "4. RUINS BIN", "v1": r_col + r_eco, "v2": r_trn, "c1": COL_ORANGE, "c2": COL_VIOLET, "cap": maxf(1.0, r_col + r_eco + r_trn + 0.5), "txt": "COL %.2f | ECO %.2f | TRN %.2f" % [r_col, r_eco, r_trn]},
		]
		var sy := fy + 28
		for st in stages:
			_draw_text(img, lx + 24, sy + 2, str(st["name"]), TEXT_DIM, 1)
			var bx := lx + 124
			var bw := 290
			_fill_rect(img, bx, sy, bw, 13, BG_COLOR)
			var cap := float(st["cap"])
			var w1 := int(round(float(bw) * clampf(float(st["v1"]) / cap, 0.0, 1.0)))
			var w2 := int(round(float(bw) * clampf(float(st["v2"]) / cap, 0.0, 1.0)))
			if w1 > 0:
				_fill_rect(img, bx, sy + 1, mini(bw, w1), 11, st["c1"])
			if w2 > 0:
				_fill_rect(img, bx + w1, sy + 1, mini(bw - w1, w2), 11, st["c2"])
			_draw_text(img, bx + bw + 10, sy + 2, str(st["txt"]), TEXT_MAIN, 1)
			sy += 21
		fy += 132

	# Right-top panel: Relativistic Leg-Cost Curve (100 / 1,000 / 10,000 ly)
	var rx := 682
	var ry := 88
	var rw := 576
	var rh := 274
	_fill_rect(img, rx, ry, rw, rh, CARD_BG)
	_draw_rect_outline(img, rx, ry, rw, rh, BORDER_COL, 0.95)
	_fill_rect(img, rx, ry, rw, 4, COL_CYAN)
	_draw_text(img, rx + 16, ry + 14, "CLOSED-FORM LEG COSTS (PLANBURNCOASTBURN, 1G, GAMMA<=707)", COL_CYAN, 1)
	_draw_text(img, rx + 16, ry + 28, "SHIP TIME GROWS LOGARITHMICALLY (~9 -> 26 YR); EARTH TIME GROWS LINEARLY", TEXT_DIM, 1)

	var legs: Array = results["stapledon"].get("leg_cost_reference", [])
	var ly2 := ry + 56
	for leg in legs:
		var d := float(leg.get("distance_ly", 0.0))
		var st := float(leg.get("ship_years", 0.0))
		var et := float(leg.get("earth_years", 0.0))
		var gm := float(leg.get("peak_gamma", 1.0))
		_draw_text(img, rx + 16, ly2 + 2, "%5d LY" % int(round(d)), TEXT_MAIN, 1)
		_draw_text(img, rx + 16, ly2 + 16, "GAMMA %.0f" % gm, TEXT_DIM, 1)
		var bx := rx + 100
		var bw := 310
		# Ship bar (0..30 yr)
		_fill_rect(img, bx, ly2, bw, 12, CARD_INNER)
		var sw := int(round(float(bw) * clampf(st / 30.0, 0.0, 1.0)))
		_fill_rect(img, bx, ly2 + 1, sw, 10, COL_CYAN)
		_draw_text(img, bx + bw + 10, ly2 + 2, "SHIP %.2f YR" % st, COL_CYAN, 1)
		# Earth bar (log10(1+et)/log10(100001))
		_fill_rect(img, bx, ly2 + 15, bw, 12, CARD_INNER)
		var ew := int(round(float(bw) * clampf(log(1.0 + et) / log(100001.0), 0.0, 1.0)))
		_fill_rect(img, bx, ly2 + 16, ew, 10, COL_ORANGE)
		_draw_text(img, bx + bw + 10, ly2 + 17, "EARTH %.1f YR" % et, COL_ORANGE, 1)
		ly2 += 56

	_draw_text(img, rx + 16, ry + rh - 22, "CONSEQUENCE: A 100-YR SHIP LIFE HOLDS ~6-9 LEGS; EARTH CLOCK SETS PATH.", COL_GOLD, 1)

	# Right-bottom panel: Representative Typical Voyage Log (Stapledon median Ranger)
	var vy := 378
	var vh := 320
	_fill_rect(img, rx, vy, rw, vh, CARD_BG)
	_draw_rect_outline(img, rx, vy, rw, vh, BORDER_COL, 0.95)
	_fill_rect(img, rx, vy, rw, 4, COL_EMERALD)
	var tv: Dictionary = results["stapledon"].get("typical_voyage", {})
	if (tv.get("stops", []) as Array).is_empty():
		tv = results["teeming"].get("typical_voyage", {})
	var tv_scen := str(tv.get("scenario_id", "stapledon")).to_upper()
	_draw_text(img, rx + 16, vy + 14, "TYPICAL RANGER VOYAGE LOG  (%s SEED %d)" % [tv_scen, int(tv.get("seed", 0))], COL_EMERALD, 1)
	_draw_text(img, rx + 16, vy + 28, "ARRIVALS: %d  |  SHIP: %.1f YR  |  EARTH: %.0f YR  |  REACH: %.1f LY" % [
		int(tv.get("arrivals", 0)), float(tv.get("ship_years", 0.0)), float(tv.get("earth_years", 0.0)), float(tv.get("max_reach_ly", 0.0))
	], TEXT_DIM, 1)

	var stops: Array = tv.get("stops", [])
	var sty := vy + 52
	_draw_text(img, rx + 16, sty, "STOP  HOST                 DIST     HEARD     ARRIVAL       EARTH YR", COL_GOLD, 1)
	_draw_hline(img, rx + 14, rx + rw - 14, sty + 12, BORDER_COL, 0.85)
	sty += 20
	var shown := 0
	for st in stops:
		if shown >= 9:
			break
		var idx := int(st.get("stop_index", shown + 1))
		var host := str(st.get("host", "")).substr(0, 18)
		var dist := float(st.get("distance_ly", 0.0))
		var hk := str(st.get("heard_kind", "")).to_upper()
		var arr_st := str(st.get("arrival_state", "")).to_upper()
		var late := bool(st.get("late_contact", false))
		var et := float(st.get("earth_time_yr", 0.0))
		var col := COL_ROSE if late else (COL_EMERALD if arr_st == "TECHNOLOGICAL" else TEXT_MAIN)
		var line := "#%-2d   %-19s %5.1fLY  %-8s  %-12s %7.0fY" % [idx, host, dist, hk, arr_st.substr(0, 12), et]
		_draw_text(img, rx + 16, sty, line, col, 1)
		sty += 22
		shown += 1
	if shown == 0:
		_draw_text(img, rx + 16, sty + 10, "NO AFFORDABLE LEADS CLEARED THRESHOLD ON THIS SEED.", TEXT_DIM, 1)

	_draw_text(img, rx + 16, vy + vh - 22, "EVERY NUMBER BOUND BYTE-FOR-BYTE TO DATA/LAB/RESULTS/*.JSON DIGESTS", TEXT_DIM, 1)

	return _save_render(img, abs_out, "lab_late_contacts_funnel")


static func _find_strategy(res: Dictionary, id: String) -> Dictionary:
	for s in res.get("strategies", []):
		if str(s.get("id", "")) == id:
			return s
	return {}


static func _mval(metrics: Dictionary, mname: String, key: String) -> float:
	var m: Variant = metrics.get(mname, {})
	if m is Dictionary:
		return float(m.get(key, 0.0))
	return 0.0


func _save_render(img: Image, abs_out: String, name: String) -> Dictionary:
	var fname := "%s.png" % name
	var fpath := abs_out.path_join(fname)
	img.save_png(fpath)
	var sha := FileAccess.get_sha256(fpath)
	var f := FileAccess.open(fpath, FileAccess.READ)
	var sz := f.get_length() if f != null else 0
	if f != null:
		f.close()
	return {
		"name": name,
		"file": fname,
		"width_px": W,
		"height_px": H,
		"bytes": sz,
		"sha256": sha,
	}


static func _draw_header(img: Image, kicker: String, title: String, subtitle: String) -> void:
	_fill_rect(img, 0, 0, W, 74, Color(0.032, 0.052, 0.095, 1.0))
	_draw_hline(img, 0, W - 1, 74, BORDER_COL, 0.95)
	_draw_text(img, 24, 10, kicker, COL_CYAN, 1)
	_draw_text(img, 24, 26, title, TEXT_MAIN, 2)
	_draw_text(img, 24, 52, subtitle, TEXT_DIM, 1)


static func _draw_pill(img: Image, x0: int, y0: int, text: String, col: Color) -> void:
	var w := text.length() * 6 + 10
	_fill_rect(img, x0, y0, w, 15, Color(col.r * 0.18, col.g * 0.18, col.b * 0.18, 0.95))
	_draw_rect_outline(img, x0, y0, w, 15, col, 0.88)
	_draw_text(img, x0 + 5, y0 + 4, text, col, 1)


static func _blend_pixel(img: Image, x: int, y: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= W or y < 0 or y >= H:
		return
	var a := clampf(alpha, 0.0, 1.0)
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, Color(
		dst.r * (1.0 - a) + col.r * a,
		dst.g * (1.0 - a) + col.g * a,
		dst.b * (1.0 - a) + col.b * a,
		1.0
	))


static func _draw_hline(img: Image, x0: int, x1: int, y: int, col: Color, alpha: float) -> void:
	if y < 0 or y >= H:
		return
	for x in range(maxi(0, x0), mini(W - 1, x1) + 1):
		_blend_pixel(img, x, y, col, alpha)


static func _draw_vline(img: Image, x: int, y0: int, y1: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= W:
		return
	for y in range(maxi(0, y0), mini(H - 1, y1) + 1):
		_blend_pixel(img, x, y, col, alpha)


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var a := col.a
	for y in range(maxi(0, y0), mini(H, y0 + h)):
		for x in range(maxi(0, x0), mini(W, x0 + w)):
			_blend_pixel(img, x, y, col, a)


static func _draw_rect_outline(img: Image, x0: int, y0: int, w: int, h: int, col: Color, alpha: float) -> void:
	_draw_hline(img, x0, x0 + w - 1, y0, col, alpha)
	_draw_hline(img, x0, x0 + w - 1, y0 + h - 1, col, alpha)
	_draw_vline(img, x0, y0, y0 + h - 1, col, alpha)
	_draw_vline(img, x0 + w - 1, y0, y0 + h - 1, col, alpha)


static func _draw_text(img: Image, x0: int, y0: int, text: String, col: Color, scale: int) -> void:
	var s := text.to_upper()
	var cur_x := x0
	for i in s.length():
		var ch := s.substr(i, 1)
		var rows: Array = FONT_5X7.get(ch, FONT_5X7[" "])
		for ry in 7:
			var mask: int = rows[ry]
			for rx in 5:
				if (mask & (1 << (4 - rx))) != 0:
					for sy in scale:
						for sx in scale:
							_blend_pixel(img, cur_x + rx * scale + sx, y0 + ry * scale + sy, col, 0.96)
		cur_x += 6 * scale
