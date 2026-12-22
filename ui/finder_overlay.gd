class_name FinderOverlay
extends PanelContainer
## R3-REASONS RT5b (design r3/reasons-to-travel.md §RT5, AC10): map marks, picture-first
## signal and resource filters, time-prominent reach rings, and Earth-time-first sorting
## (no sort named or flagged as "best" or "recommended").
##
## Strictly uses StapledonTheme (no StyleBoxFlat.new() or add_theme_color_override).
## Pure static helpers (filter_candidates, sort_candidates, reach_rings_ly) are tested
## directly in tests/test_finder_ui.gd.

signal candidate_picked(candidate_index: int, candidate: Dictionary)
signal filter_changed

const SIGNAL_FILTERS := [
	{"id": "all", "label": "All"},
	{"id": "bio", "label": "Bio"},
	{"id": "o2_edge", "label": "O₂ / Edge"},
	{"id": "leakage", "label": "Radio"},
	{"id": "transit", "label": "Transit"},
	{"id": "dormant_bh", "label": "◉ Dark Mass"},
]

const SORT_OPTIONS := [
	{"id": "earth_years", "label": "Earth time"},
	{"id": "ship_years", "label": "Ship time"},
	{"id": "light_age_years", "label": "Light age"},
	{"id": "distance_ly", "label": "Distance"},
]

const RESOURCE_LABELS := {
	"mass": "Mass",
	"water": "Water",
	"power": "Power",
	"heat": "Heat",
	"garden": "Garden",
	"fabrication": "Fab",
	"compute": "Comp",
	"signal": "Sig",
}

const QUICK_FILTERS := [
	{"id": "all", "label": "All"},
	{"id": "major", "label": "★ Life & Signals"},
	{"id": "dormant_bh", "label": "◉ Dark Mass"},
]

const OFFER_THRESHOLD := 0.05

var signal_filter := "all"
var resource_filter := "" # "" = any resource, else one of ReasonCard.RESOURCES
var sort_key := "earth_years" # Earth-time cost is the default order (Mark 2026-11-12)
var show_reach_rings := true
var show_marks := true

var _view: Dictionary = {}
var _filtered: Array = [] # Array of {"index": int, "candidate": Dictionary}
var _synced_survey_detections: Array = []
var quick_filter_buttons := {}
var filters_toggle_button: Button
var filters_drawer: VBoxContainer
var _signal_buttons := {}
var _resource_buttons := {}
var _sort_buttons := {}
var _rings_toggle: CheckButton
var _summary_label: ComposedBinding
var _list_scroll: ScrollContainer
var _list_box: VBoxContainer
var _row_layout: Array = []
var _row_buttons: Array[Button] = []

## Recorded marks and rings from the last draw_on() call, for headless verification.
var drawn_marks: Array = []
var drawn_rings: Array = []


func _init() -> void:
	name = "FinderOverlay"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDPanel"
	custom_minimum_size = Vector2(310, 0)
	_build_ui()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)

	var title := Label.new()
	title.text = "DESTINATION FINDER"
	title.theme_type_variation = "HUDCaption"
	title.add_theme_font_size_override("font_size", 13)
	header.add_child(title)

	_rings_toggle = CheckButton.new()
	_rings_toggle.name = "ReachRingsToggle"
	_rings_toggle.text = "Reach rings"
	_rings_toggle.button_pressed = show_reach_rings
	_rings_toggle.toggled.connect(func(on: bool) -> void:
		show_reach_rings = on
		filter_changed.emit())
	header.add_child(_rings_toggle)

	var quick_row := HBoxContainer.new()
	quick_row.name = "QuickFilterRow"
	quick_row.add_theme_constant_override("separation", 4)
	root.add_child(quick_row)
	for spec: Dictionary in QUICK_FILTERS:
		var qid := str(spec.id)
		var btn := Button.new()
		btn.name = "QuickFilter_" + qid
		btn.text = str(spec.label)
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.theme_type_variation = "HUDSelected" if qid == signal_filter else "HUDFlat"
		btn.add_theme_font_size_override("font_size", 11)
		btn.button_pressed = qid == signal_filter
		btn.pressed.connect(set_signal_filter.bind(qid))
		quick_row.add_child(btn)
		quick_filter_buttons[qid] = btn

	filters_toggle_button = Button.new()
	filters_toggle_button.name = "FiltersSortToggle"
	filters_toggle_button.text = "Filters & Sort ▾"
	filters_toggle_button.toggle_mode = true
	filters_toggle_button.button_pressed = false
	filters_toggle_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	filters_toggle_button.theme_type_variation = "HUDFlat"
	filters_toggle_button.add_theme_font_size_override("font_size", 11)
	filters_toggle_button.toggled.connect(set_filters_expanded)
	root.add_child(filters_toggle_button)

	filters_drawer = VBoxContainer.new()
	filters_drawer.name = "FiltersSortDrawer"
	filters_drawer.visible = false
	filters_drawer.add_theme_constant_override("separation", 5)
	root.add_child(filters_drawer)

	var sig_label := Label.new()
	sig_label.text = "Signals"
	sig_label.theme_type_variation = "HUDHint"
	sig_label.add_theme_font_size_override("font_size", 11)
	filters_drawer.add_child(sig_label)

	var sig_row := HFlowContainer.new()
	sig_row.add_theme_constant_override("h_separation", 4)
	sig_row.add_theme_constant_override("v_separation", 4)
	filters_drawer.add_child(sig_row)
	for spec: Dictionary in SIGNAL_FILTERS:
		var btn := Button.new()
		btn.text = str(spec.label)
		btn.toggle_mode = true
		btn.theme_type_variation = "HUDSelected" if spec.id == signal_filter else "HUDFlat"
		btn.add_theme_font_size_override("font_size", 11)
		btn.button_pressed = spec.id == signal_filter
		btn.pressed.connect(set_signal_filter.bind(str(spec.id)))
		sig_row.add_child(btn)
		_signal_buttons[str(spec.id)] = btn

	var res_label := Label.new()
	res_label.text = "Could improve aboard (ship needs ringed)"
	res_label.theme_type_variation = "HUDHint"
	res_label.add_theme_font_size_override("font_size", 11)
	filters_drawer.add_child(res_label)

	var res_row := HFlowContainer.new()
	res_row.add_theme_constant_override("h_separation", 4)
	res_row.add_theme_constant_override("v_separation", 4)
	filters_drawer.add_child(res_row)
	for res_id: String in ReasonCard.RESOURCES:
		var btn := Button.new()
		btn.text = str(RESOURCE_LABELS.get(res_id, res_id))
		btn.toggle_mode = true
		btn.theme_type_variation = "HUDFlat"
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(toggle_resource_filter.bind(res_id))
		res_row.add_child(btn)
		_resource_buttons[res_id] = btn

	var sort_label := Label.new()
	sort_label.text = "Order by"
	sort_label.theme_type_variation = "HUDHint"
	sort_label.add_theme_font_size_override("font_size", 11)
	filters_drawer.add_child(sort_label)

	var sort_row := HFlowContainer.new()
	sort_row.add_theme_constant_override("h_separation", 4)
	sort_row.add_theme_constant_override("v_separation", 4)
	filters_drawer.add_child(sort_row)
	for spec: Dictionary in SORT_OPTIONS:
		var btn := Button.new()
		btn.text = str(spec.label)
		btn.toggle_mode = true
		btn.theme_type_variation = "HUDSelected" if spec.id == sort_key else "HUDFlat"
		btn.add_theme_font_size_override("font_size", 11)
		btn.button_pressed = spec.id == sort_key
		btn.pressed.connect(set_sort_key.bind(str(spec.id)))
		sort_row.add_child(btn)
		_sort_buttons[str(spec.id)] = btn

	_summary_label = ComposedBinding.new()
	_summary_label.record_context = true
	_summary_label.theme_type_variation = "HUDHint"
	_summary_label.add_theme_font_size_override("font_size", 11)
	_summary_label.compose(["No survey candidates yet", ["client.finder.empty", "text"]])
	_summary_label.update_from({"client": {"finder": {"empty": ""}}})
	root.add_child(_summary_label)

	_list_scroll = ScrollContainer.new()
	_list_scroll.custom_minimum_size = Vector2(290, 260)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_list_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 3)
	_list_scroll.add_child(_list_box)


func set_filters_expanded(expanded: bool) -> void:
	filters_drawer.visible = expanded
	filters_toggle_button.set_pressed_no_signal(expanded)
	_update_filters_toggle_label()


func _update_filters_toggle_label() -> void:
	if filters_toggle_button == null:
		return
	var caret := "▴" if filters_drawer.visible else "▾"
	var tags: Array[String] = []
	if resource_filter != "":
		tags.append(str(RESOURCE_LABELS.get(resource_filter, resource_filter)))
	if sort_key != "earth_years":
		for s: Dictionary in SORT_OPTIONS:
			if str(s.id) == sort_key:
				tags.append(str(s.label))
				break
	filters_toggle_button.text = "Filters & Sort %s" % caret if tags.is_empty() else "Filters & Sort %s · %s" % [caret, ", ".join(tags)]


func set_signal_filter(f: String) -> void:
	signal_filter = f
	for k: String in quick_filter_buttons:
		var qb: Button = quick_filter_buttons[k]
		qb.set_pressed_no_signal(k == signal_filter)
		qb.theme_type_variation = "HUDSelected" if k == signal_filter else "HUDFlat"
	for k: String in _signal_buttons:
		var b: Button = _signal_buttons[k]
		b.set_pressed_no_signal(k == signal_filter)
		b.theme_type_variation = "HUDSelected" if k == signal_filter else "HUDFlat"
	_rebuild_list()
	filter_changed.emit()


func toggle_resource_filter(res_id: String) -> void:
	resource_filter = "" if resource_filter == res_id else res_id
	for k: String in _resource_buttons:
		var b: Button = _resource_buttons[k]
		b.set_pressed_no_signal(k == resource_filter)
		b.theme_type_variation = "HUDSelected" if k == resource_filter else "HUDFlat"
	_update_filters_toggle_label()
	_rebuild_list()
	filter_changed.emit()


func set_sort_key(k: String) -> void:
	if not SORT_OPTIONS.any(func(s: Dictionary) -> bool: return s.id == k):
		return
	sort_key = k
	for id: String in _sort_buttons:
		var b: Button = _sort_buttons[id]
		b.set_pressed_no_signal(id == sort_key)
		b.theme_type_variation = "HUDSelected" if id == sort_key else "HUDFlat"
	_update_filters_toggle_label()
	_rebuild_list()
	filter_changed.emit()


func refresh(view: Dictionary) -> void:
	_view = view
	var sec := section_of(view)
	var needs: Array = sec.get("needs", []) if sec is Dictionary else []
	for res_id: String in _resource_buttons:
		var b: Button = _resource_buttons[res_id]
		var base_label := str(RESOURCE_LABELS.get(res_id, res_id))
		b.text = ("○ " + base_label) if needs.has(res_id) else base_label
	_rebuild_list()


func filtered_entries() -> Array:
	return _filtered


func sync_survey_detections(detections: Array) -> void:
	var seen := {}
	_synced_survey_detections.clear()
	for d_v: Variant in detections:
		if not (d_v is Dictionary):
			continue
		var d: Dictionary = (d_v as Dictionary).duplicate(true)
		var sid := str(d.get("host", d.get("star_id", d.get("id", ""))))
		if sid.is_empty() or seen.has(sid):
			continue
		seen[sid] = true
		if not d.has("id"):
			d["id"] = sid
		if not d.has("host"):
			d["host"] = sid
		if not d.has("name"):
			d["name"] = str(d.get("label", sid))
		if not d.has("belief") or not (d.get("belief") is Dictionary):
			d["belief"] = {
				"light_age_years": float(d.get("light_age_yr", d.get("distance_ly", 0.0))),
				"snr": float(d.get("snr", 0.0)),
			}
		d["survey_synced"] = true
		_synced_survey_detections.append(d)
	_rebuild_list()
	filter_changed.emit()


func sync_external_detections(dets: Array) -> void:
	sync_survey_detections(dets)


func clear_synced_survey_detections() -> void:
	_synced_survey_detections.clear()
	_rebuild_list()
	filter_changed.emit()


func synced_survey_detections() -> Array:
	return _synced_survey_detections


func _rebuild_list() -> void:
	var sec := section_of(_view)
	var raw_cands: Array = sec.get("candidates", []) if sec is Dictionary else []
	var indexed: Array = []
	var seen_keys := {}
	for i in raw_cands.size():
		if raw_cands[i] is Dictionary:
			var rc: Dictionary = raw_cands[i]
			var k := str(rc.get("host", rc.get("id", "")))
			if not k.is_empty():
				seen_keys[k] = true
			indexed.append({"index": i, "candidate": rc})
	var next_idx := raw_cands.size()
	for sd: Dictionary in _synced_survey_detections:
		var sk := str(sd.get("host", sd.get("id", "")))
		if not sk.is_empty() and seen_keys.has(sk):
			continue
		if not sk.is_empty():
			seen_keys[sk] = true
		indexed.append({"index": next_idx, "candidate": sd})
		next_idx += 1
	var kept := filter_entries(indexed, signal_filter, resource_filter)
	_filtered = sort_entries(kept, sort_key)
	var major_entries: Array = []
	var census_entries: Array = []
	for entry: Dictionary in _filtered:
		if is_major_signal(entry.candidate):
			major_entries.append(entry)
		else:
			census_entries.append(entry)
	var total_cands := indexed.size()
	var major_count := major_entries.size()
	var summary_view := {
		"client": {
			"finder": {
				"shown": _filtered.size(),
				"total": total_cands,
				"major": major_count,
			}
		}
	}
	if major_count > 0:
		var suffix := " major signal)" if major_count == 1 else " major signals)"
		_summary_label.compose([
			["client.finder.shown", "%d"],
			" of ",
			["client.finder.total", "%d"],
			" targets (",
			["client.finder.major", "%d"],
			suffix,
		])
	else:
		_summary_label.compose([
			["client.finder.shown", "%d"],
			" of ",
			["client.finder.total", "%d"],
			" candidates",
		])
	_summary_label.update_from(summary_view)
	# Pointer down and up can straddle a simulation tick. Keep live buttons
	# for the same targets, and update the underlying readings in place.
	var max_rows := 14
	var rows: Array = (major_entries + census_entries).slice(0, max_rows)
	var layout := []
	for i in rows.size():
		var c: Dictionary = rows[i].candidate
		layout.append([i < major_count, rows[i].index, c.get("host"), c.get("id")])
	if _row_layout == layout:
		for i in rows.size():
			_bind_candidate(_row_buttons[i], rows[i], i < major_count)
		return
	_row_layout = layout
	_row_buttons.clear()
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	var added := 0
	if not major_entries.is_empty():
		var m_hdr := Label.new()
		m_hdr.name = "MajorDiscoveriesHeader"
		m_hdr.text = "★ LIFE & SIGNAL LEADS"
		m_hdr.theme_type_variation = "HUDCardTitle"
		m_hdr.add_theme_font_size_override("font_size", 11)
		_list_box.add_child(m_hdr)
		for entry: Dictionary in major_entries:
			if added >= max_rows:
				break
			_list_box.add_child(_make_candidate_button(entry, true))
			added += 1
	if not census_entries.is_empty() and added < max_rows:
		if not major_entries.is_empty():
			_list_box.add_child(HSeparator.new())
		var c_hdr := Label.new()
		c_hdr.name = "CensusCandidatesHeader"
		c_hdr.text = "PLANET CANDIDATES"
		c_hdr.theme_type_variation = "HUDCaption"
		c_hdr.add_theme_font_size_override("font_size", 10)
		_list_box.add_child(c_hdr)
		for entry: Dictionary in census_entries:
			if added >= max_rows:
				break
			_list_box.add_child(_make_candidate_button(entry, false))
			added += 1


func _make_candidate_button(entry: Dictionary, is_major: bool) -> Button:
	var btn := Button.new()
	btn.name = "CandidateRow_" + str(entry.index)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.theme_type_variation = "HUDButton" if is_major else "HUDFlat"
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(func() -> void: candidate_picked.emit(int(entry.index), btn.get_meta("candidate")))
	_row_buttons.append(btn)
	_bind_candidate(btn, entry, is_major)
	return btn


func _bind_candidate(btn: Button, entry: Dictionary, is_major: bool) -> void:
	var c: Dictionary = entry.candidate
	btn.set_meta("candidate", c)
	var badge := signal_badge(c)
	var times := "Review course for travel times"
	if c.get("cost") is Dictionary and c.cost.has_all(["earth_years", "ship_years"]):
		times = "E %s yr / S %s yr" % [ReasonCard.short_years(c.cost.earth_years), ReasonCard.short_years(c.cost.ship_years)]
	var snr := candidate_snr(c)
	if is_major:
		btn.text = "%s %s · %s%s" % [badge, str(c.get("name", c.get("id", "?"))), times, (" · SNR %.1f" % snr) if snr > 0.0 else ""]
	else:
		var kind_tag := _kind_glyph(str(c.get("kind", "hz")))
		btn.text = "%s %s  ·  %s" % [kind_tag, str(c.get("name", c.get("id", "?"))), times]


static func classify_signal(c: Dictionary) -> String:
	var kind := str(c.get("kind", "")).to_lower()
	var signals: Array = c.get("signals", []) if c.get("signals") is Array else []
	var methods: Array = c.get("methods", []) if c.get("methods") is Array else []
	var channel := str(c.get("channel", "")).to_lower()
	if kind in ["dormant_bh", "black_hole", "bh"] or signals.has("dormant_bh") or signals.has("dark_mass") or methods.has("astrometry_bh") or channel.contains("dark mass") or channel.contains("dormant bh") or float(c.get("dark_mass_msun", 0.0)) >= 3.0:
		return "dormant_bh"
	# A radio observation may be silent. Only a detection establishes a signal.
	if kind in ["tech", "techno", "technosignature"] or signals.has("leakage") or signals.has("beacon") or channel.contains("beacon") or channel.contains("carrier") or channel.contains("10 um") or channel.contains("mid-ir"):
		return "techno"
	if kind in ["bio", "biosignature"] or signals.has("o2") or signals.has("ch4") or signals.has("o2_ch4") or signals.has("edge") or signals.has("red_edge") or channel.contains("o2") or channel.contains("ch4") or channel.contains("red edge"):
		return "bio"
	var spec_lines: Array = c.get("spectrum", {}).get("lines", []) if c.get("spectrum") is Dictionary else []
	for ln: Variant in spec_lines:
		if ln is Dictionary and bool(ln.get("fired", false)) and str(ln.get("id", "")) in ["o2", "ch4", "edge"]:
			return "bio"
	return "census"


static func is_major_signal(c: Dictionary) -> bool:
	return classify_signal(c) in ["bio", "techno", "dormant_bh"]


static func candidate_snr(c: Dictionary) -> float:
	if c.has("snr"):
		return float(c.get("snr", 0.0))
	if c.has("snr_66mo"):
		return float(c.get("snr_66mo", 0.0))
	var belief: Variant = c.get("belief", {})
	if belief is Dictionary and belief.has("snr"):
		return float(belief.get("snr", 0.0))
	return 0.0


static func signal_badge(c: Dictionary) -> String:
	match classify_signal(c):
		"bio": return "[★ BIO · POSSIBLE]"
		"techno": return "[◈ TECH · POSSIBLE]"
		"dormant_bh": return "[◉ DARK MASS · GAIA DR4]"
		_: return "[◇ CENSUS]"


## Priority-grouped order putting Bio, Technosignature & Dormant-BH discoveries strictly above Census
## while preserving the caller's existing sort order within each group.
static func priority_group_entries(entries: Array) -> Array:
	var bio_list: Array = []
	var tech_list: Array = []
	var bh_list: Array = []
	var census_list: Array = []
	for e: Variant in entries:
		if not (e is Dictionary):
			continue
		var c: Dictionary = e.get("candidate", e)
		match classify_signal(c):
			"bio": bio_list.append(e)
			"techno": tech_list.append(e)
			"dormant_bh": bh_list.append(e)
			_: census_list.append(e)
	return bio_list + tech_list + bh_list + census_list


## Top major discovery (SNR >= 5.0, preferring bio evidence first then techno then dormant BH) for spotlight banners.
static func spotlight_candidate(view: Dictionary, min_snr := 5.0) -> Dictionary:
	var sec := section_of(view)
	var raw_cands: Array = sec.get("candidates", []) if sec is Dictionary else []
	var best := {}
	var best_rank := -1
	var best_snr := -1.0
	for i in raw_cands.size():
		if not (raw_cands[i] is Dictionary):
			continue
		var c: Dictionary = raw_cands[i]
		var cls := classify_signal(c)
		if cls == "census":
			continue
		var snr := candidate_snr(c)
		if snr < min_snr:
			continue
		var rank := 3 if cls == "bio" else (2 if cls == "techno" else 1)
		if rank > best_rank or (rank == best_rank and snr > best_snr):
			best_rank = rank
			best_snr = snr
			best = {"index": i, "candidate": c, "signal_class": cls, "snr": snr}
	return best


static func _kind_glyph(kind: String) -> String:
	match kind:
		"tech", "techno", "technosignature": return "◈"
		"bio", "biosignature": return "★"
		"dormant_bh", "black_hole", "bh": return "◉"
		_: return "◇"


static func section_of(view: Dictionary) -> Dictionary:
	if view.has("finder") and view["finder"] is Dictionary:
		return view["finder"]
	if view.has("evidence") and view["evidence"] is Dictionary:
		return view["evidence"]
	return {}


## Pure filter over candidate dictionaries (AC10).
static func filter_candidates(candidates: Array, sig_filter: String, res_filter: String) -> Array:
	var out: Array = []
	for c: Variant in candidates:
		if c is Dictionary and matches_filters(c, sig_filter, res_filter):
			out.append(c)
	return out


static func filter_entries(entries: Array, sig_filter: String, res_filter: String) -> Array:
	var out: Array = []
	for e: Variant in entries:
		if e is Dictionary and matches_filters(e.get("candidate", {}), sig_filter, res_filter):
			out.append(e)
	return out


static func matches_filters(c: Dictionary, sig_filter: String, res_filter: String) -> bool:
	if not _matches_signal(c, sig_filter):
		return false
	if res_filter != "":
		var offer: Variant = c.get("offer", {})
		if not (offer is Dictionary) or float(offer.get(res_filter, 0.0)) <= OFFER_THRESHOLD:
			return false
	return true


static func _matches_signal(c: Dictionary, sig_filter: String) -> bool:
	if sig_filter == "" or sig_filter == "all":
		return true
	var kind := str(c.get("kind", ""))
	var signals: Array = c.get("signals", []) if c.get("signals") is Array else []
	var methods: Array = c.get("methods", []) if c.get("methods") is Array else []
	var spec_lines: Array = c.get("spectrum", {}).get("lines", []) if c.get("spectrum") is Dictionary else []
	match sig_filter:
		"major":
			return classify_signal(c) in ["bio", "techno"]
		"bio":
			return classify_signal(c) == "bio"
		"o2_edge":
			if signals.has("o2") or signals.has("ch4") or signals.has("o2_ch4") or signals.has("edge") or signals.has("red_edge"):
				return true
			for ln: Variant in spec_lines:
				if ln is Dictionary and bool(ln.get("fired", false)) and str(ln.get("id", "")) in ["o2", "ch4", "edge"]:
					return true
			return false
		"leakage":
			return signals.has("leakage") or (kind in ["tech", "techno"] and not c.has("signals"))
		"transit":
			return signals.has("transit") or methods.has("transit") or (kind == "hz" and not c.has("methods") and not c.has("signals"))
		"dormant_bh":
			return classify_signal(c) == "dormant_bh"
	return true


## Pure deterministic sort (AC10): Earth-time cost first by default; no "best" or "recommended".
static func sort_candidates(candidates: Array, key: String = "earth_years") -> Array:
	var out := candidates.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va := sort_metric(a, key)
		var vb := sort_metric(b, key)
		if not is_equal_approx(va, vb):
			return va < vb
		return str(a.get("id", "")) < str(b.get("id", "")))
	return out


static func sort_entries(entries: Array, key: String = "earth_years") -> Array:
	var out := entries.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: Dictionary = a.get("candidate", {})
		var cb: Dictionary = b.get("candidate", {})
		var va := sort_metric(ca, key)
		var vb := sort_metric(cb, key)
		if not is_equal_approx(va, vb):
			return va < vb
		return str(ca.get("id", "")) < str(cb.get("id", "")))
	return out


static func sort_metric(c: Dictionary, key: String) -> float:
	match key:
		"earth_years":
			return float(c.get("cost", {}).get("earth_years", INF))
		"ship_years":
			return float(c.get("cost", {}).get("ship_years", INF))
		"light_age_years":
			return float(c.get("belief", {}).get("light_age_years", INF))
		"distance_ly":
			return float(c.get("distance_ly", INF))
	return float(c.get("cost", {}).get("earth_years", INF))


## Reach rings around the ship (time prominent, mass fainter — Mark 2026-11-12).
## Radii in light-years for visual framing on the galactic plane (scales up to 326 ly when reach is active).
static func reach_rings_ly(view: Dictionary, cruise_beta: float = 0.99, max_span_ly: float = 81.5) -> Array:
	var sec := section_of(view)
	var b := clampf(cruise_beta, 0.1, 0.9999)
	var span := maxf(max_span_ly, 65.0)
	var earth_cap := minf(float(sec.get("doom_years", 16000.0)) * b * (0.02 if span > 120.0 else 0.004), minf(span, 326.1564))
	var ship_cap := minf(float(sec.get("voyage_years", 100.0)) * (1.68 if span > 120.0 else 0.35), minf(span * 0.56, 168.0))
	var free_mass := float(sec.get("free_mass_kg", 20000.0))
	var mass_cap := clampf(free_mass / (100.0 if span > 120.0 else 500.0), 12.0, minf(span * 0.80, 260.0))
	return [
		{"kind": "earth_time", "label": "Earth-time reach (%.0f ly)" % earth_cap, "radius_ly": earth_cap, "prominent": true},
		{"kind": "ship_time", "label": "Ship-time reach (%.0f ly)" % ship_cap, "radius_ly": ship_cap, "prominent": true},
		{"kind": "mass", "label": "Mass reach (%.0f ly)" % mass_cap, "radius_ly": mass_cap, "prominent": false},
	]


## Draw reach rings and candidate map marks on GalaxyMap's _overlay canvas.
func draw_on(canvas: Control, camera: Camera3D, ship_world: Variant, pos_for_candidate: Callable, selected_host: String = "", max_span_ly: float = 81.5) -> void:
	drawn_marks.clear()
	drawn_rings.clear()
	if canvas == null or camera == null:
		return
	var font := ThemeDB.fallback_font
	if show_reach_rings and ship_world != null and ship_world is Vector3:
		_draw_reach_rings(canvas, camera, font, ship_world as Vector3, max_span_ly)
	if show_marks:
		_draw_candidate_marks(canvas, camera, font, pos_for_candidate, selected_host)


func _draw_reach_rings(canvas: Control, camera: Camera3D, font: Font, ship_world: Vector3, max_span_ly: float = 81.5) -> void:
	var ship_gal := Starfield.world_to_galactic(ship_world)
	var rings := reach_rings_ly(_view, 0.99, max_span_ly)
	for ring: Dictionary in rings:
		var r: float = float(ring.radius_ly)
		var pts := PackedVector2Array()
		var ok := true
		for k in 97:
			var a := TAU * k / 96.0
			var w := Starfield.galactic_to_world(ship_gal + Vector3(cos(a) * r, sin(a) * r, 0.0))
			if camera.is_position_behind(w):
				ok = false
				break
			pts.append(camera.unproject_position(w))
		if not ok:
			continue
		var prominent: bool = bool(ring.prominent)
		var col := StapledonTheme.CORAL if ring.kind == "earth_time" else (StapledonTheme.TEAL_LIGHT if ring.kind == "ship_time" else Color(StapledonTheme.DIM, 0.35))
		var width := 2.2 if prominent else 1.0
		if prominent:
			canvas.draw_polyline(pts, Color(col, 0.72), width, true)
		else:
			for i in range(0, pts.size() - 1, 2):
				canvas.draw_line(pts[i], pts[i + 1], col, width, true)
		var label_pt := pts[pts.size() / 4]
		canvas.draw_string(font, label_pt + Vector2(4, -4), str(ring.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 11 if prominent else 10, Color(col, 0.85 if prominent else 0.45))
		drawn_rings.append({"kind": str(ring.kind), "radius_ly": r, "prominent": prominent, "width": width})


func _draw_candidate_marks(canvas: Control, camera: Camera3D, font: Font, pos_for_candidate: Callable, selected_host: String) -> void:
	var seen_hosts := {}
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.0045)
	for entry: Dictionary in priority_group_entries(_filtered):
		var c: Dictionary = entry.candidate
		var host := str(c.get("host", c.get("id", "")))
		if seen_hosts.has(host):
			continue
		seen_hosts[host] = true
		var wpos: Variant = pos_for_candidate.call(c)
		if wpos == null or not (wpos is Vector3) or camera.is_position_behind(wpos as Vector3):
			continue
		var sp := camera.unproject_position(wpos as Vector3)
		var kind := str(c.get("kind", "hz"))
		var cls := classify_signal(c)
		var light_age := float(c.get("belief", {}).get("light_age_years", 0.0))
		var alpha := clampf(1.0 - light_age / 120.0, 0.30, 0.95)
		var is_sel := selected_host != "" and host == selected_host
		var star_name := str(c.get("name", host))
		_draw_mark(canvas, sp, cls if cls != "census" else kind, alpha, is_sel, pulse)
		var callout := ""
		if cls == "bio":
			callout = "★ BIO · %s" % star_name
			canvas.draw_string(font, sp + Vector2(18, -10), callout, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(StapledonTheme.MINT, maxf(alpha, 0.92)))
		elif cls == "techno":
			callout = "◈ SIGNAL · %s" % star_name
			canvas.draw_string(font, sp + Vector2(18, -10), callout, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(StapledonTheme.OCHRE_LIGHT, maxf(alpha, 0.92)))
		elif cls == "dormant_bh":
			callout = "◉ BH · %s" % star_name
			canvas.draw_string(font, sp + Vector2(18, -10), callout, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(StapledonTheme.CORAL, maxf(alpha, 0.94)))
		elif is_sel:
			callout = star_name
			canvas.draw_string(font, sp + Vector2(12, -8), callout, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(StapledonTheme.CREAM, alpha))
		drawn_marks.append({
			"id": str(c.get("id", "")),
			"host": host,
			"kind": kind,
			"signal_class": cls,
			"beacon": cls,
			"callout": callout,
			"pulsing": cls in ["bio", "techno", "dormant_bh"],
			"screen_pos": sp,
			"alpha": alpha,
		})


func _draw_mark(canvas: Control, center: Vector2, kind: String, alpha: float, selected: bool, pulse := 0.5) -> void:
	var r := 9.0 if selected else 7.5
	match kind:
		"dormant_bh", "black_hole", "bh":
			var ring_col := Color(StapledonTheme.CORAL, maxf(alpha, 0.92))
			var lens_col := Color(StapledonTheme.TEAL_LIGHT, 0.55 + 0.35 * pulse)
			var halo_col := Color(StapledonTheme.VIOLET, 0.45 + 0.35 * pulse)
			var lens_r := (14.5 + 3.5 * pulse) if selected else (13.0 + 3.0 * pulse)
			canvas.draw_arc(center, lens_r, -PI * 0.85, -PI * 0.15, 24, lens_col, 2.2, true)
			canvas.draw_arc(center, lens_r, PI * 0.15, PI * 0.85, 24, lens_col, 2.2, true)
			canvas.draw_arc(center, lens_r + 3.5, -PI * 0.65, -PI * 0.35, 16, halo_col, 1.5, true)
			canvas.draw_arc(center, lens_r + 3.5, PI * 0.35, PI * 0.65, 16, halo_col, 1.5, true)
			canvas.draw_circle(center, r * 0.95, Color(StapledonTheme.NIGHT, 0.96))
			canvas.draw_arc(center, r * 0.95, 0.0, TAU, 32, ring_col, 2.4 if selected else 2.0, true)
			canvas.draw_arc(center, r * 0.55, 0.0, TAU, 24, Color(StapledonTheme.OCHRE_LIGHT, 0.65), 1.2, true)
		"tech", "techno", "technosignature":
			var col := Color(StapledonTheme.OCHRE_LIGHT, maxf(alpha, 0.88))
			var outer_r := (13.0 + 4.0 * pulse) if selected else (11.5 + 3.5 * pulse)
			var diamond := PackedVector2Array([
				center + Vector2(0, -outer_r), center + Vector2(outer_r, 0),
				center + Vector2(0, outer_r), center + Vector2(-outer_r, 0), center + Vector2(0, -outer_r)
			])
			canvas.draw_polyline(diamond, Color(StapledonTheme.OCHRE_LIGHT, 0.45 + 0.45 * pulse), 2.0, true)
			var pts := PackedVector2Array()
			for i in 7:
				var a := -PI * 0.5 + TAU * i / 6.0
				pts.append(center + Vector2(cos(a), sin(a)) * r)
			canvas.draw_colored_polygon(pts, Color(StapledonTheme.OCHRE, alpha * 0.42))
			canvas.draw_polyline(pts, col, 2.2 if selected else 1.8, true)
		"bio", "biosignature":
			var col := Color(StapledonTheme.MINT, maxf(alpha, 0.9))
			var halo_a := 12.0 + 3.0 * pulse
			var halo_b := 17.0 + 4.5 * pulse
			canvas.draw_arc(center, halo_a, 0.0, TAU, 32, Color(StapledonTheme.MINT, 0.55 + 0.35 * pulse), 2.0, true)
			canvas.draw_arc(center, halo_b, 0.0, TAU, 32, Color(StapledonTheme.TEAL_LIGHT, 0.30 + 0.35 * pulse), 1.4, true)
			var pts := PackedVector2Array([
				center + Vector2(0, -r), center + Vector2(r, 0),
				center + Vector2(0, r), center + Vector2(-r, 0), center + Vector2(0, -r)
			])
			canvas.draw_colored_polygon(pts, Color(StapledonTheme.TEAL, alpha * 0.45))
			canvas.draw_polyline(pts, col, 2.2 if selected else 1.8, true)
			canvas.draw_circle(center, 3.0, col)
		_:
			var col := Color(StapledonTheme.TEAL_LIGHT, alpha)
			canvas.draw_circle(center, r * 0.65, Color(StapledonTheme.TEAL, alpha * 0.22))
			canvas.draw_arc(center, r * 0.75, 0.0, TAU, 20, col, 1.5 if selected else 1.1, true)
