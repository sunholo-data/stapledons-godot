class_name HindsightCard
extends PanelContainer
## R3-REASONS RT6 (design r3/reasons-to-travel.md §RT6, AC12): Arrival Hindsight Card.
##
## Displays three columns on arrival:
##   1. What the light said at commit (t_emit, light age, observed signals, posterior belief)
##   2. What was predicted for arrival (frozen verbatim at commit, byte-identical: AC12)
##   3. What is actually here at t_arrive (confirmed planet state, outcome, resolved D-11 offers)
##
## Styled strictly with StapledonTheme (no StyleBoxFlat.new() or add_theme_color_override).
## Every displayed number binds through ComposedBinding (D-21).

const RESOURCES := ReasonCard.RESOURCES
const STATES := ReasonCard.STATES
const STATE_COLOR := ReasonCard.STATE_COLOR
const GLYPH := ReasonCard.GLYPH

const RESOURCE_SHORT := {
	"mass": "Mass",
	"water": "Water",
	"power": "Power",
	"heat": "Heat",
	"garden": "Garden",
	"fabrication": "Fab",
	"compute": "Comp",
	"signal": "Signal",
}

const STATE_LABELS := {
	"sterile": "Sterile",
	"microbial": "Microbes",
	"complex": "Complex life",
	"pretech": "Minds (pre-tech)",
	"technological": "Technological",
	"remnant": "Remnant",
	"transcended": "Transcended",
	"ecocide": "Ecocide",
}

var view: Dictionary = {}
var report: Dictionary = {}
var outcome_key := ""

var _title_bind := ComposedBinding.new()
var _epoch_bind := ComposedBinding.new()
var _outcome_badge := Label.new()
var _seen_meta_bind := ComposedBinding.new()
var _seen_caption := Label.new()
var _fp_label := Label.new()
var _pred_meta := Label.new()
var _actual_state_label := Label.new()
var _summary_label := Label.new()
var _canon_note := Label.new()
var _chart: _HindsightCanvas

## Exposed layout/data mirrors for headless verification (AC12 & D-21).
var bars_light: Array = []
var bars_predicted: Array = []
var bars_actual: Array = []
var glyphs_expected: Array = []
var glyphs_resolved: Array = []


func _init() -> void:
	name = "HindsightCard"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDCard"
	custom_minimum_size = Vector2(1080, 560)
	_build_ui()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	# Header: destination name, outcome badge, and light-cone timeline.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root.add_child(head)

	var head_left := VBoxContainer.new()
	head_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_left.add_theme_constant_override("separation", 2)
	head.add_child(head_left)

	var kicker := Label.new()
	kicker.text = "ARRIVAL HINDSIGHT  ·  LIGHT CONE VS REALITY"
	kicker.theme_type_variation = "HUDCaption"
	kicker.add_theme_font_size_override("font_size", 12)
	head_left.add_child(kicker)

	_title_bind.theme_type_variation = "HUDTitle"
	_title_bind.add_theme_font_size_override("font_size", 22)
	_title_bind.visible = false
	head_left.add_child(_title_bind)

	_epoch_bind.theme_type_variation = "HUDHint"
	_epoch_bind.add_theme_font_size_override("font_size", 13)
	_epoch_bind.visible = false
	head_left.add_child(_epoch_bind)

	_outcome_badge.theme_type_variation = "HUDOk"
	_outcome_badge.add_theme_font_size_override("font_size", 16)
	_outcome_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_outcome_badge)

	root.add_child(HSeparator.new())

	# Three columns header + text summaries.
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(cols)

	# Column 1: What the light said (t_emit)
	var col1 := PanelContainer.new()
	col1.theme_type_variation = "HUDPanel"
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col1)
	var b1 := VBoxContainer.new()
	b1.add_theme_constant_override("separation", 4)
	col1.add_child(b1)
	var h1 := Label.new()
	h1.text = "WHAT THE LIGHT SAID (t_emit)"
	h1.theme_type_variation = "HUDCaption"
	h1.add_theme_font_size_override("font_size", 12)
	b1.add_child(h1)
	_seen_meta_bind.theme_type_variation = "HUDValue"
	_seen_meta_bind.add_theme_font_size_override("font_size", 13)
	_seen_meta_bind.visible = false
	b1.add_child(_seen_meta_bind)
	_seen_caption.theme_type_variation = "HUDLabel"
	_seen_caption.add_theme_font_size_override("font_size", 12)
	_seen_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b1.add_child(_seen_caption)
	_fp_label.theme_type_variation = "HUDWarn"
	_fp_label.add_theme_font_size_override("font_size", 11)
	_fp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b1.add_child(_fp_label)

	# Column 2: What was predicted (frozen at commit)
	var col2 := PanelContainer.new()
	col2.theme_type_variation = "HUDPanel"
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col2)
	var b2 := VBoxContainer.new()
	b2.add_theme_constant_override("separation", 4)
	col2.add_child(b2)
	var h2 := Label.new()
	h2.text = "PREDICTED AT COMMIT"
	h2.theme_type_variation = "HUDCaption"
	h2.add_theme_font_size_override("font_size", 12)
	b2.add_child(h2)
	_pred_meta.theme_type_variation = "HUDHint"
	_pred_meta.add_theme_font_size_override("font_size", 12)
	_pred_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b2.add_child(_pred_meta)

	# Column 3: What is actually here (t_arrive)
	var col3 := PanelContainer.new()
	col3.theme_type_variation = "HUDPanel"
	col3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col3)
	var b3 := VBoxContainer.new()
	b3.add_theme_constant_override("separation", 4)
	col3.add_child(b3)
	var h3 := Label.new()
	h3.text = "WHAT IS ACTUALLY HERE (t_arrive)"
	h3.theme_type_variation = "HUDCaption"
	h3.add_theme_font_size_override("font_size", 12)
	b3.add_child(h3)
	_actual_state_label.theme_type_variation = "HUDTitle"
	_actual_state_label.add_theme_font_size_override("font_size", 18)
	b3.add_child(_actual_state_label)
	var h3_sub := Label.new()
	h3_sub.text = "Confirmed on arrival · offers resolved to what this world can teach"
	h3_sub.theme_type_variation = "HUDHint"
	h3_sub.add_theme_font_size_override("font_size", 11)
	h3_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b3.add_child(h3_sub)

	# Custom visual canvas: 3-column state distribution bars + expected vs resolved D-11 offer glyphs.
	_chart = _HindsightCanvas.new()
	_chart.owner_card = self
	_chart.custom_minimum_size = Vector2(960, 250)
	_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_chart)

	# Footer narrative + D-11 note.
	root.add_child(HSeparator.new())
	_summary_label.theme_type_variation = "HUDLabel"
	_summary_label.add_theme_font_size_override("font_size", 13)
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_summary_label)

	_canon_note.text = "Only light crosses the hull: worlds offer efficiencies and minds, never atoms."
	_canon_note.theme_type_variation = "HUDHint"
	_canon_note.add_theme_font_size_override("font_size", 11)
	root.add_child(_canon_note)


func refresh(data: Dictionary) -> void:
	if data.has("hindsight") and data["hindsight"] is Dictionary:
		view = data
		report = data["hindsight"]
	else:
		report = data
		view = {"hindsight": report}
	var has := not report.is_empty()
	outcome_key = str(report.get("outcome", ""))

	_title_bind.compose([["hindsight.name", "text"], "  ·  ", ["hindsight.host_class", "text"]])
	_epoch_bind.compose([
		"Light left Earth +", ["hindsight.t_emit", "%.1f"], " yr  ·  Committed Earth +",
		["hindsight.t_commit", "%.1f"], " yr  ·  Arrived Earth +", ["hindsight.t_arrive", "%.1f"],
		" yr  ·  Picture stale by ", ["hindsight.total_staleness_years", "%.1f"], " yr"
	])
	_seen_meta_bind.compose([
		"Age at commit: ", ["hindsight.light_age_at_commit", "%.1f"], " yr  ·  SNR ",
		["hindsight.light_said.snr", "%.1f"], " (", ["hindsight.light_said.sure", "text"], ")"
	])
	for b: ComposedBinding in [_title_bind, _epoch_bind, _seen_meta_bind]:
		b.record_context = true
		b.visible = has
		if has:
			b.update_from(view)

	_outcome_badge.text = _format_chem(str(report.get("outcome_title", "")))
	match outcome_key:
		"living_confirmed", "minds_confirmed":
			_outcome_badge.theme_type_variation = "HUDOk"
		"o2_false_positive", "late_contact_remnant":
			_outcome_badge.theme_type_variation = "HUDWarn"
		"unexpected_life":
			_outcome_badge.theme_type_variation = "HUDAccent"
		_:
			_outcome_badge.theme_type_variation = "HUDCaption"

	var ls: Dictionary = report.get("light_said", {})
	var sigs: Array = ls.get("signals", [])
	var nice_sigs := sigs.map(func(s: Variant) -> String: return _signal_label(str(s)))
	var sig_text := ", ".join(nice_sigs) if not nice_sigs.is_empty() else "census only"
	_seen_caption.text = "%s\nSignals: %s" % [_format_chem(str(ls.get("seen", ""))), sig_text]
	var fps: Array = ls.get("false_positive_notes", [])
	_fp_label.visible = not fps.is_empty()
	var nice_fps := fps.map(func(n: Variant) -> String: return _format_chem(str(n)))
	_fp_label.text = ("Caveat: " + "; ".join(nice_fps)) if not nice_fps.is_empty() else ""

	var pred: Dictionary = report.get("predicted", {})
	var law := str(pred.get("law", "none"))
	_pred_meta.text = "Exact conditional law frozen at commit (byte-identical to pre-departure distribution)." if law == "exact" else "No arrival prediction was computed at commit."

	var act: Dictionary = report.get("actual", {})
	_actual_state_label.text = str(act.get("state_label", STATE_LABELS.get(str(act.get("state", "")), "Unknown")))
	_summary_label.text = _format_chem(str(report.get("outcome_summary", "")))

	_chart.rebuild()
	_chart.queue_redraw()


static func _format_chem(s: String) -> String:
	return s.replace("O2", "O₂").replace("CH4", "CH₄").replace("CO2", "CO₂").replace("H2O", "H₂O")


static func _signal_label(sig: String) -> String:
	match sig:
		"o2": return "O₂"
		"o2_ch4": return "O₂ + CH₄"
		"red_edge": return "Red edge"
		"leakage": return "Radio leakage"
		"planet": return "Planet census"
	return _format_chem(sig)


## Canonical JSON witness of the predicted column for AC12 byte-identity checks.
func predicted_signature() -> String:
	var pred: Variant = report.get("predicted", {})
	return JSON.stringify(pred, "", true, true)


## Build a client hindsight report from a commit-time candidate snapshot and actual arrival state.
## AC12: `predicted` is deep-copied verbatim from `commit_candidate.arrival` without recomputation.
static func from_commit_and_arrival(commit_candidate: Dictionary, actual_state: String, t_commit: float, t_arrive: float) -> Dictionary:
	var belief: Dictionary = commit_candidate.get("belief", {})
	var light_age := float(belief.get("light_age_years", 0.0))
	var t_emit := float(belief.get("last_light_year", t_commit - light_age))
	var pred_copy: Dictionary = (commit_candidate.get("arrival", {}) as Dictionary).duplicate(true)
	var host_code := str(commit_candidate.get("host_class_code", "HostFGK"))
	var sigs: Array = (commit_candidate.get("signals", []) as Array).duplicate()
	var seen := str(commit_candidate.get("seen", ""))
	var p_actual := {}
	for s: String in STATES:
		p_actual[s] = 1.0 if s == actual_state else 0.0
	var outcome := _classify(host_code, sigs, belief.get("p", {}), actual_state)
	var resolved := _offer_for_state(actual_state)
	var expected_offer: Dictionary = (commit_candidate.get("offer", {}) as Dictionary).duplicate(true)
	return {
		"world_id": str(commit_candidate.get("id", "")),
		"host_id": str(commit_candidate.get("host", "")),
		"name": str(commit_candidate.get("name", commit_candidate.get("id", "Unknown"))),
		"host_class": str(commit_candidate.get("host_class", host_code)),
		"t_emit": t_emit,
		"t_commit": t_commit,
		"t_arrive": t_arrive,
		"light_age_at_commit": light_age,
		"total_staleness_years": maxf(0.0, t_arrive - t_emit),
		"outcome": outcome.key,
		"outcome_title": outcome.title,
		"outcome_summary": outcome.summary,
		"light_said": {
			"snr": float(belief.get("snr", 0.0)),
			"sure": str(belief.get("sure", "none")),
			"seen": seen,
			"signals": sigs,
			"false_positive_notes": _fp_notes(commit_candidate),
			"p": (belief.get("p", {}) as Dictionary).duplicate(true),
		},
		"predicted": pred_copy,
		"actual": {
			"state": actual_state,
			"state_label": str(STATE_LABELS.get(actual_state, actual_state)),
			"p": p_actual,
		},
		"offer_expected": expected_offer,
		"mind_expected": float(commit_candidate.get("mind", 0.0)),
		"offer_resolved": resolved.offer,
		"mind_resolved": float(resolved.mind),
	}


static func _fp_notes(c: Dictionary) -> Array:
	var out: Array = []
	for r: Variant in c.get("records", []):
		if r is Dictionary and bool(r.get("detected", false)):
			for note: Variant in r.get("false_positive_notes", []):
				var s := str(note)
				if not out.has(s):
					out.append(s)
	return out


static func _classify(host_code: String, sigs: Array, p_commit: Dictionary, actual: String) -> Dictionary:
	var saw_o2_only := sigs.has("o2") and not sigs.has("o2_ch4") and not sigs.has("red_edge")
	var saw_bio := sigs.has("o2") or sigs.has("o2_ch4") or sigs.has("red_edge")
	var saw_radio := sigs.has("leakage")
	var exp_tech := saw_radio or float(p_commit.get("technological", 0.0)) >= 0.20
	if actual == "sterile":
		if host_code == "HostM" and saw_o2_only:
			return {
				"key": "o2_false_positive",
				"title": "Desiccated M-dwarf O2 false positive",
				"summary": "No life is here. Ultraviolet flares from the active red dwarf split atmospheric water and left abiotic oxygen over a desiccated rock.",
			}
		return {"key": "sterile_confirmed", "title": "Sterile world, as the noise allowed", "summary": "A barren world, consistent with the unresolved remote readings."}
	if actual in ["microbial", "complex"]:
		if saw_bio or float(p_commit.get("microbial", 0.0)) + float(p_commit.get("complex", 0.0)) >= 0.20:
			return {"key": "living_confirmed", "title": "Living biosphere confirmed", "summary": "The remote biosignature held up on arrival. Studying its biology can steadily improve garden and water recovery aboard."}
		return {"key": "unexpected_life", "title": "Quiet world hosting unexpected life", "summary": "No biosignature cleared the instruments from afar, yet arrival uncovered living systems."}
	if actual in ["pretech", "technological"]:
		return {"key": "minds_confirmed", "title": "Active minds confirmed" if actual == "technological" else "Pre-technological minds discovered", "summary": "Minds inhabit this world on arrival."}
	if exp_tech:
		return {"key": "late_contact_remnant", "title": "Late contact: civilisation fell silent in flight", "summary": "The radio signal was already old when it reached the dish, and the flight added centuries more. Their civilisation fell silent before arrival; only ruins remain."}
	return {"key": "silent_ruins", "title": "Silent ruins without prior broadcast", "summary": "Ancient remnants sit under a quiet sky without prior radio leakage."}


static func _offer_for_state(state: String) -> Dictionary:
	match state:
		"microbial":
			return {"offer": {"mass": 0.0, "water": 0.25, "power": 0.0, "heat": 0.0, "garden": 0.35, "fabrication": 0.0, "compute": 0.0, "signal": 0.0}, "mind": 0.15}
		"complex":
			return {"offer": {"mass": 0.0, "water": 0.45, "power": 0.0, "heat": 0.0, "garden": 0.65, "fabrication": 0.0, "compute": 0.0, "signal": 0.0}, "mind": 0.30}
		"pretech":
			return {"offer": {"mass": 0.0, "water": 0.15, "power": 0.0, "heat": 0.0, "garden": 0.25, "fabrication": 0.0, "compute": 0.0, "signal": 0.0}, "mind": 0.70}
		"technological":
			return {"offer": {"mass": 0.60, "water": 0.15, "power": 0.75, "heat": 0.70, "garden": 0.15, "fabrication": 0.75, "compute": 0.80, "signal": 0.85}, "mind": 0.95}
		"remnant":
			return {"offer": {"mass": 0.20, "water": 0.10, "power": 0.30, "heat": 0.25, "garden": 0.10, "fabrication": 0.35, "compute": 0.35, "signal": 0.30}, "mind": 0.45}
		"transcended":
			return {"offer": {"mass": 0.15, "water": 0.0, "power": 0.25, "heat": 0.20, "garden": 0.0, "fabrication": 0.0, "compute": 0.40, "signal": 0.45}, "mind": 0.60}
		"ecocide":
			return {"offer": {"mass": 0.0, "water": 0.0, "power": 0.0, "heat": 0.15, "garden": 0.0, "fabrication": 0.15, "compute": 0.0, "signal": 0.0}, "mind": 0.35}
	return {"offer": {"mass": 0.0, "water": 0.0, "power": 0.0, "heat": 0.0, "garden": 0.0, "fabrication": 0.0, "compute": 0.0, "signal": 0.0}, "mind": 0.0}


class _HindsightCanvas extends Control:
	var owner_card: HindsightCard

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(rebuild)

	func rebuild() -> void:
		if owner_card == null:
			return
		var w := maxf(size.x, 960.0)
		var h := maxf(size.y, 240.0)
		var gap := 14.0
		var cw := (w - gap * 2.0) / 3.0
		var r: Dictionary = owner_card.report
		var bar_y := 24.0
		var bar_h := 24.0
		owner_card.bars_light = ReasonCard._states(r.get("light_said", {}).get("p", {}), Rect2(0.0, bar_y, cw, bar_h))
		owner_card.bars_predicted = ReasonCard._states(r.get("predicted", {}).get("p", {}), Rect2(cw + gap, bar_y, cw, bar_h))
		owner_card.bars_actual = ReasonCard._states(r.get("actual", {}).get("p", {}), Rect2((cw + gap) * 2.0, bar_y, cw, bar_h))
		owner_card.glyphs_expected = _layout_glyphs(r.get("offer_expected", {}), float(r.get("mind_expected", 0.0)), Rect2(cw + gap, 92.0, cw, h - 100.0))
		owner_card.glyphs_resolved = _layout_glyphs(r.get("offer_resolved", {}), float(r.get("mind_resolved", 0.0)), Rect2((cw + gap) * 2.0, 92.0, cw, h - 100.0))

	func _layout_glyphs(offer: Variant, mind_val: float, box: Rect2) -> Array:
		var out: Array = []
		var off: Dictionary = offer if offer is Dictionary else {}
		var cell_w := box.size.x / 4.0
		var cell_h := 56.0
		for i in RESOURCES.size():
			var id: String = RESOURCES[i]
			var gx := box.position.x + (i % 4) * cell_w + (cell_w - 34.0) * 0.5
			var gy := box.position.y + 18.0 + (i / 4) * cell_h
			out.append({"id": id, "strength": clampf(float(off.get(id, 0.0)), 0.0, 1.0), "rect": Rect2(gx, gy, 34.0, 34.0)})
		out.append({"id": "mind", "strength": clampf(mind_val, 0.0, 1.0), "rect": Rect2(box.position.x + 8.0, box.position.y + 18.0 + cell_h * 2.0, 34.0, 34.0)})
		return out

	func _draw() -> void:
		if owner_card == null or owner_card.report.is_empty():
			return
		rebuild()
		var font := ThemeDB.fallback_font
		var w := maxf(size.x, 960.0)
		var gap := 14.0
		var cw := (w - gap * 2.0) / 3.0

		var headers := [
			{"x": 0.0, "title": "State belief at t_emit", "bars": owner_card.bars_light},
			{"x": cw + gap, "title": "Predicted state at arrival (frozen)", "bars": owner_card.bars_predicted},
			{"x": (cw + gap) * 2.0, "title": "Confirmed state on arrival", "bars": owner_card.bars_actual},
		]
		for h_item: Dictionary in headers:
			var x0 := float(h_item.x)
			draw_string(font, Vector2(x0, 14.0), str(h_item.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, StapledonTheme.OCHRE_LIGHT)
			draw_rect(Rect2(x0, 24.0, cw, 24.0), Color(StapledonTheme.NIGHT, 0.85), true)
			for seg: Dictionary in h_item.bars:
				var col: Color = STATE_COLOR.get(str(seg.state), StapledonTheme.DIM)
				draw_rect(seg.rect, col, true)
				if seg.rect.size.x >= 44.0:
					var lbl := "%s %.0f%%" % [str(STATE_LABELS.get(str(seg.state), str(seg.state))).left(8), float(seg.p) * 100.0]
					var txt_col := StapledonTheme.CREAM if str(seg.state) in ["sterile", "microbial", "remnant"] else StapledonTheme.INK
					draw_string(font, seg.rect.position + Vector2(4.0, 16.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, seg.rect.size.x - 6.0, 10, txt_col)
			draw_rect(Rect2(x0, 24.0, cw, 24.0), Color(StapledonTheme.DIM, 0.35), false, 1.0)

		# Legend strip under the 3 probability bars.
		var lx := 0.0
		var ly := 68.0
		for st: String in STATES:
			var col: Color = STATE_COLOR.get(st, StapledonTheme.DIM)
			draw_rect(Rect2(lx, ly - 9.0, 10.0, 10.0), col, true)
			var txt := str(STATE_LABELS.get(st, st))
			draw_string(font, Vector2(lx + 14.0, ly), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, StapledonTheme.DIM)
			lx += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 26.0

		# Column 1 lower half: timeline bar t_emit -> t_commit -> t_arrive.
		_draw_timeline(font, Rect2(0.0, 92.0, cw, 140.0))

		# Column 2 lower half: expected offers at commit.
		draw_string(font, Vector2(cw + gap, 102.0), "Expected offers (chances at commit)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, StapledonTheme.DIM)
		_draw_glyph_grid(font, owner_card.glyphs_expected, false)

		# Column 3 lower half: resolved offers on arrival.
		draw_string(font, Vector2((cw + gap) * 2.0, 102.0), "Resolved offers (what this world can teach)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, StapledonTheme.MINT)
		_draw_glyph_grid(font, owner_card.glyphs_resolved, true)

	func _draw_timeline(font: Font, box: Rect2) -> void:
		var r: Dictionary = owner_card.report
		var t_emit := float(r.get("t_emit", 0.0))
		var t_commit := float(r.get("t_commit", 0.0))
		var t_arrive := float(r.get("t_arrive", 0.0))
		var span := maxf(t_arrive - t_emit, 1.0)
		var f_commit := clampf((t_commit - t_emit) / span, 0.08, 0.92)
		draw_string(font, Vector2(box.position.x, box.position.y + 10.0), "Light-cone & flight staleness", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, StapledonTheme.DIM)
		var y := box.position.y + 52.0
		var x0 := box.position.x + 12.0
		var x2 := box.end.x - 12.0
		var x1 := lerpf(x0, x2, f_commit)
		draw_line(Vector2(x0, y), Vector2(x1, y), StapledonTheme.TEAL_LIGHT, 3.0, true)
		draw_line(Vector2(x1, y), Vector2(x2, y), StapledonTheme.CORAL, 3.0, true)
		draw_circle(Vector2(x0, y), 5.0, StapledonTheme.TEAL_LIGHT)
		draw_circle(Vector2(x1, y), 5.0, StapledonTheme.OCHRE_LIGHT)
		draw_circle(Vector2(x2, y), 5.0, StapledonTheme.CREAM)
		draw_string(font, Vector2(x0 - 4.0, y - 12.0), "t_emit", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, StapledonTheme.TEAL_LIGHT)
		draw_string(font, Vector2(x1 - 18.0, y - 12.0), "t_commit", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, StapledonTheme.OCHRE_LIGHT)
		draw_string(font, Vector2(x2 - 36.0, y - 12.0), "t_arrive", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, StapledonTheme.CREAM)
		draw_string(font, Vector2(x0, y + 20.0), "Light travel: %.1f yr" % maxf(0.0, t_commit - t_emit), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, StapledonTheme.TEAL_LIGHT)
		draw_string(font, Vector2(x0, y + 38.0), "Flight leg: %.1f yr" % maxf(0.0, t_arrive - t_commit), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, StapledonTheme.CORAL)
		draw_string(font, Vector2(x0, y + 56.0), "Total picture age: %.1f yr" % maxf(0.0, t_arrive - t_emit), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, StapledonTheme.CREAM)

	func _draw_glyph_grid(font: Font, items: Array, resolved: bool) -> void:
		for g: Dictionary in items:
			var rect: Rect2 = g.rect
			var strength := float(g.strength)
			var gid := str(g.id)
			var lit := strength >= 0.05
			var active_col := StapledonTheme.MINT if (resolved and gid != "mind") else (StapledonTheme.OCHRE_LIGHT if gid == "mind" else StapledonTheme.TEAL_LIGHT)
			var col := Color(active_col, clampf(0.35 + 0.65 * strength, 0.35, 1.0)) if lit else Color(StapledonTheme.DIM, 0.25)
			var fill := Color(active_col, 0.16 * strength) if lit else Color(StapledonTheme.NIGHT, 0.4)
			draw_rect(rect, fill, true)
			draw_rect(rect, col, false, 1.4 if lit else 0.8)
			var strokes: Array = GLYPH.get(gid, [])
			for s: Array in strokes:
				var pts := PackedVector2Array()
				for k in range(0, s.size(), 2):
					pts.append(rect.position + Vector2(float(s[k]), float(s[k + 1])) * (rect.size.x / 44.0))
				if pts.size() >= 2:
					draw_polyline(pts, col, 1.6 if lit else 1.0, true)
			if gid == "mind":
				var mlabel := "Minds / culture: %.0f%%" % (strength * 100.0) if lit else "Minds / culture: none"
				draw_string(font, Vector2(rect.end.x + 8.0, rect.position.y + 22.0), mlabel, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
			else:
				var rlabel := str(RESOURCE_SHORT.get(gid, gid))
				draw_string(font, Vector2(rect.position.x - 2.0, rect.end.y + 12.0), rlabel, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
