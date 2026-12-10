class_name SpireEndgamePanel
extends Control
## Wave 10 Slice 5 (W10-4): Spire W4 Endgame Climax, Ship Generational Lineage
## (0 -> 100+ Ship Yr), Earth's 100,000-Year Passage, Galaxy Network Epilogue,
## and Cross-Voyage Chronicle Sealing.
##
## Styled 100% via StapledonTheme type variations (zero StyleBoxFlat.new(),
## zero add_theme_color_override, zero add_theme_stylebox_override).
## Enforces D-67 (in-world, non-judgmental voice) and D-68 (sealed cosmic draw
## until spire_endgame_reached == true).

signal tab_changed(tab_id: String)
signal chronicle_sealed(file_path: String, chronicle: Dictionary)
signal continue_voyage_requested
signal return_to_title_requested

const CHRONICLE_SCHEMA := "voyage_chronicle/1"
const DEFAULT_CHRONICLES_DIR := "user://chronicles"
const DEFAULT_EVENT_LIBRARY_DIR := "user://event_library"

const TABS := [
	["convergence", "1. Spire Convergence"],
	["generations", "2. Ship Generations"],
	["epilogue", "3. Earth & Galaxy Epilogue"],
	["seal", "4. Seal Voyage Chronicle"],
]

const GENERATION_TITLES := {
	"founder": "Departure Founders",
	"ship_born": "Ship-Born Cohort",
	"ship_native": "Ship-Native Officers",
	"deep_time": "Deep-Time Custodians",
}

const STANDING_LABELS := {
	"active_lead": "Active Guild Lead",
	"apprentice": "Town School Apprentice",
	"elder_mentor": "Elder Mentor",
	"memorial_natural": "Memorial Grove",
	"memorial_murdered": "Memorial Ledger (Civic Violence)",
}

var chronicles_dir: String = DEFAULT_CHRONICLES_DIR
var event_library_dir: String = DEFAULT_EVENT_LIBRARY_DIR
var active_tab: String = "convergence"
var last_sealed_path: String = ""

var _unsealed: bool = false
var _chronicle: Dictionary = {}
var _phase: float = 0.0

# Root shell nodes (exposed for clean headless inspection).
var sheet_panel := PanelContainer.new()
var presence_view: ArchivePresenceView = null
var header_title := Label.new()
var header_subtitle := Label.new()
var sealed_banner := PanelContainer.new()
var sealed_banner_label := Label.new()
var tab_bar := HBoxContainer.new()
var tab_buttons: Dictionary = {}
var tab_views: Dictionary = {}

# Tab 1: Spire Convergence
var conv_headline := Label.new()
var conv_summary := Label.new()
var conv_draw_value := Label.new()
var conv_one_in_n_value := Label.new()
var conv_dex_value := Label.new()
var conv_census_value := Label.new()
var conv_trigger_label := Label.new()

# Tab 2: Ship Generations
var gen_era_title := Label.new()
var gen_era_summary := Label.new()
var gen_curriculum_label := Label.new()
var gen_roster_box := VBoxContainer.new()
var gen_memorial_box := VBoxContainer.new()

# Tab 3: Earth & Galaxy Epilogue
var earth_outcome_title := Label.new()
var earth_metrics_label := Label.new()
var earth_summary_label := Label.new()
var galaxy_outcome_title := Label.new()
var galaxy_metrics_label := Label.new()
var galaxy_summary_label := Label.new()

# Tab 4: Seal Voyage Chronicle
var seal_path_label := Label.new()
var seal_dispatches_label := Label.new()
var seal_status_label := Label.new()
var seal_button := Button.new()
var continue_button := Button.new()
var seal_and_return_button := Button.new()


func _init(opts := {}) -> void:
	name = "SpireEndgamePanel"
	theme = StapledonTheme.theme()
	chronicles_dir = str(opts.get("chronicles_dir", DEFAULT_CHRONICLES_DIR))
	event_library_dir = str(opts.get("event_library_dir", DEFAULT_EVENT_LIBRARY_DIR))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_view()


func _process(delta: float) -> void:
	if not visible:
		return
	_phase += delta * 0.9
	if presence_view != null:
		presence_view.set_phase(_phase)


func _label(text: String, size_px: int, kind := "HUDLabel", wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.theme_type_variation = kind
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_ui() -> void:
	sheet_panel.name = "SpireEndgameSheet"
	sheet_panel.theme_type_variation = "HUDSheet"
	sheet_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_panel.offset_left = 48
	sheet_panel.offset_top = 36
	sheet_panel.offset_right = -48
	sheet_panel.offset_bottom = -36
	add_child(sheet_panel)

	var root_box := VBoxContainer.new()
	root_box.name = "SpireEndgameRootBox"
	root_box.add_theme_constant_override("separation", 10)
	sheet_panel.add_child(root_box)

	# Header row with ArchivePresenceView in "the_spire" aurora state.
	var head := HBoxContainer.new()
	head.name = "SpireEndgameHeader"
	head.add_theme_constant_override("separation", 14)
	root_box.add_child(head)

	var presence_card := PanelContainer.new()
	presence_card.name = "SpirePresenceCard"
	presence_card.theme_type_variation = "HUDCard"
	presence_card.custom_minimum_size = Vector2(96, 96)
	head.add_child(presence_card)

	presence_view = ArchivePresenceView.new()
	presence_view.custom_minimum_size = Vector2(84, 84)
	presence_view.set_presence_state("the_spire", 96.0, 92.0, 0.35)
	presence_card.add_child(presence_view)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 4)
	head.add_child(title_col)

	title_col.add_child(_label("SPIRE ARCHIVE · DEEP-TIME LEDGER", 11, "HUDCaption"))
	header_title = _label("Spire Convergence", 24, "HUDTitle")
	header_title.name = "HeaderTitle"
	title_col.add_child(header_title)
	header_subtitle = _label("Basalt spine resonance awaiting centennial convergence.", 13, "HUDHint", true)
	header_subtitle.name = "HeaderSubtitle"
	title_col.add_child(header_subtitle)

	# Sealed banner (shown whenever spire_endgame_reached == false, enforcing D-68).
	sealed_banner.name = "SealedClimaxBanner"
	sealed_banner.theme_type_variation = "HUDCard"
	root_box.add_child(sealed_banner)
	var sealed_box := VBoxContainer.new()
	sealed_box.add_theme_constant_override("separation", 4)
	sealed_banner.add_child(sealed_box)
	sealed_box.add_child(_label("BASALT SPINE SEALED", 12, "HUDCaption"))
	sealed_banner_label = _label(
		"The Archive holds its instruments sealed while the voyage remains open. Complete Spire resonance convergence, pass the centennial ship watch, or reach the 100,000-year Sol horizon to unseal this ledger.",
		13, "HUDLabel", true
	)
	sealed_banner_label.name = "SealedBannerBody"
	sealed_box.add_child(sealed_banner_label)

	# 4-tab bar.
	tab_bar.name = "EndgameTabBar"
	tab_bar.add_theme_constant_override("separation", 8)
	root_box.add_child(tab_bar)
	for entry: Array in TABS:
		var tid: String = str(entry[0])
		var tlabel: String = str(entry[1])
		var b := Button.new()
		b.name = "Tab_" + tid
		b.text = tlabel
		b.add_theme_font_size_override("font_size", 13)
		b.theme_type_variation = "HUDButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_tab.bind(tid))
		tab_bar.add_child(b)
		tab_buttons[tid] = b

	# Scrollable tab body container.
	var scroll := ScrollContainer.new()
	scroll.name = "EndgameContentScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)

	var content_stack := VBoxContainer.new()
	content_stack.name = "EndgameContentStack"
	content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_stack.add_theme_constant_override("separation", 10)
	scroll.add_child(content_stack)

	tab_views["convergence"] = _build_convergence_tab()
	tab_views["generations"] = _build_generations_tab()
	tab_views["epilogue"] = _build_epilogue_tab()
	tab_views["seal"] = _build_seal_tab()
	for entry: Array in TABS:
		var tid: String = str(entry[0])
		content_stack.add_child(tab_views[tid])

	select_tab("convergence")


func _build_convergence_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "TabView_convergence"
	box.add_theme_constant_override("separation", 10)

	var hero := PanelContainer.new()
	hero.theme_type_variation = "HUDCard"
	box.add_child(hero)
	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	hero.add_child(hbox)
	hbox.add_child(_label("SPIRE AWAKENING", 12, "HUDCaption"))
	conv_headline = _label("Spire Convergence", 18, "HUDCardTitle", true)
	conv_headline.name = "ConvergenceHeadline"
	hbox.add_child(conv_headline)
	conv_summary = _label("", 13, "HUDLabel", true)
	conv_summary.name = "ConvergenceSummary"
	hbox.add_child(conv_summary)
	conv_trigger_label = _label("", 12, "HUDHint", true)
	conv_trigger_label.name = "ConvergenceTrigger"
	hbox.add_child(conv_trigger_label)

	var metrics_row := HBoxContainer.new()
	metrics_row.add_theme_constant_override("separation", 10)
	box.add_child(metrics_row)

	var c1 := _make_stat_card("COSMIC DRAW INDEX", "DrawIndexValue")
	conv_draw_value = c1[1]
	metrics_row.add_child(c1[0])

	var c2 := _make_stat_card("EXPECTED 1-IN-N ODDS", "ExpectedOneInNValue")
	conv_one_in_n_value = c2[1]
	metrics_row.add_child(c2[0])

	var c3 := _make_stat_card("MEDIAN OFFSET (DEX)", "MedianDexValue")
	conv_dex_value = c3[1]
	metrics_row.add_child(c3[0])

	var census_card := PanelContainer.new()
	census_card.theme_type_variation = "HUDPanel"
	box.add_child(census_card)
	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 4)
	census_card.add_child(cbox)
	cbox.add_child(_label("LOCAL 3,000 LY HORIZON CENSUS", 12, "HUDCaption"))
	conv_census_value = _label("", 13, "HUDLabel", true)
	conv_census_value.name = "ConvergenceCensus"
	cbox.add_child(conv_census_value)

	return box


func _make_stat_card(caption: String, val_name: String) -> Array:
	var card := PanelContainer.new()
	card.theme_type_variation = "HUDPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	v.add_child(_label(caption, 11, "HUDCaption"))
	var val := _label("—", 18, "HUDAccent")
	val.name = val_name
	v.add_child(val)
	return [card, val]


func _build_generations_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "TabView_generations"
	box.add_theme_constant_override("separation", 10)

	var era_card := PanelContainer.new()
	era_card.theme_type_variation = "HUDCard"
	box.add_child(era_card)
	var ebox := VBoxContainer.new()
	ebox.add_theme_constant_override("separation", 4)
	era_card.add_child(ebox)
	ebox.add_child(_label("ACTIVE GENERATIONAL ERA", 12, "HUDCaption"))
	gen_era_title = _label("", 18, "HUDCardTitle", true)
	gen_era_title.name = "GenerationsEraTitle"
	ebox.add_child(gen_era_title)
	gen_era_summary = _label("", 13, "HUDLabel", true)
	gen_era_summary.name = "GenerationsEraSummary"
	ebox.add_child(gen_era_summary)
	gen_curriculum_label = _label("", 12, "HUDAccent", true)
	gen_curriculum_label.name = "GenerationsCurriculum"
	ebox.add_child(gen_curriculum_label)

	var roster_head := _label("LIVING GUILD LINEAGE (FOUNDERS -> SHIP-BORN -> SHIP-NATIVE -> DEEP-TIME)", 12, "HUDCaption")
	box.add_child(roster_head)
	gen_roster_box.name = "GenerationsRosterBox"
	gen_roster_box.add_theme_constant_override("separation", 6)
	box.add_child(gen_roster_box)

	var mem_head := _label("COMMONS MEMORIAL GROVE · HONOUR ROLL", 12, "HUDCaption")
	box.add_child(mem_head)
	gen_memorial_box.name = "GenerationsMemorialBox"
	gen_memorial_box.add_theme_constant_override("separation", 6)
	box.add_child(gen_memorial_box)

	return box


func _build_epilogue_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "TabView_epilogue"
	box.add_theme_constant_override("separation", 10)

	var earth_card := PanelContainer.new()
	earth_card.theme_type_variation = "HUDCard"
	box.add_child(earth_card)
	var ebox := VBoxContainer.new()
	ebox.add_theme_constant_override("separation", 6)
	earth_card.add_child(ebox)
	ebox.add_child(_label("SOL · 100,000-YEAR ROGUE BLACK HOLE PASSAGE (10 M_SUN · 12 KM/S)", 12, "HUDCaption"))
	earth_outcome_title = _label("", 18, "HUDCardTitle", true)
	earth_outcome_title.name = "EarthOutcomeTitle"
	ebox.add_child(earth_outcome_title)
	earth_metrics_label = _label("", 12, "HUDAccent", true)
	earth_metrics_label.name = "EarthMetricsLabel"
	ebox.add_child(earth_metrics_label)
	earth_summary_label = _label("", 13, "HUDLabel", true)
	earth_summary_label.name = "EarthSummaryLabel"
	ebox.add_child(earth_summary_label)

	var gal_card := PanelContainer.new()
	gal_card.theme_type_variation = "HUDPanel"
	box.add_child(gal_card)
	var gbox := VBoxContainer.new()
	gbox.add_theme_constant_override("separation", 6)
	gal_card.add_child(gbox)
	gbox.add_child(_label("INTERSTELLAR CONTACT NETWORK LEGACY", 12, "HUDCaption"))
	galaxy_outcome_title = _label("", 18, "HUDCardTitle", true)
	galaxy_outcome_title.name = "GalaxyOutcomeTitle"
	gbox.add_child(galaxy_outcome_title)
	galaxy_metrics_label = _label("", 12, "HUDAccent", true)
	galaxy_metrics_label.name = "GalaxyMetricsLabel"
	gbox.add_child(galaxy_metrics_label)
	galaxy_summary_label = _label("", 13, "HUDLabel", true)
	galaxy_summary_label.name = "GalaxySummaryLabel"
	gbox.add_child(galaxy_summary_label)

	return box


func _build_seal_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "TabView_seal"
	box.add_theme_constant_override("separation", 10)

	var card := PanelContainer.new()
	card.theme_type_variation = "HUDCard"
	box.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)
	vbox.add_child(_label("SEAL VOYAGE CHRONICLE", 12, "HUDCaption"))
	vbox.add_child(_label(
		"Inscribe this voyage's generational lineage, Sol passage outcome, interstellar contact record, and unsealed Spire telemetry into the persistent Archive ledger.",
		13, "HUDLabel", true
	))
	seal_path_label = _label("", 12, "HUDHint", true)
	seal_path_label.name = "SealPathLabel"
	vbox.add_child(seal_path_label)
	seal_dispatches_label = _label("", 12, "HUDAccent", true)
	seal_dispatches_label.name = "SealDispatchesLabel"
	vbox.add_child(seal_dispatches_label)
	seal_status_label = _label("", 12, "HUDOk", true)
	seal_status_label.name = "SealStatusLabel"
	seal_status_label.visible = false
	vbox.add_child(seal_status_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	seal_button.name = "SealChronicleButton"
	seal_button.text = "Seal Voyage Chronicle"
	seal_button.theme_type_variation = "HUDSelected"
	seal_button.add_theme_font_size_override("font_size", 14)
	seal_button.pressed.connect(seal_voyage_chronicle)
	btn_row.add_child(seal_button)

	continue_button.name = "ContinueVoyageButton"
	continue_button.text = "Continue Open Voyage"
	continue_button.theme_type_variation = "HUDButton"
	continue_button.add_theme_font_size_override("font_size", 14)
	continue_button.pressed.connect(_on_continue_pressed)
	btn_row.add_child(continue_button)

	seal_and_return_button.name = "SealAndReturnButton"
	seal_and_return_button.text = "Seal Chronicle & Return to Title"
	seal_and_return_button.theme_type_variation = "HUDButton"
	seal_and_return_button.add_theme_font_size_override("font_size", 14)
	seal_and_return_button.pressed.connect(_on_seal_and_return_pressed)
	btn_row.add_child(seal_and_return_button)

	return box


func _on_continue_pressed() -> void:
	visible = false
	continue_voyage_requested.emit()


func _on_seal_and_return_pressed() -> void:
	if _unsealed and last_sealed_path.is_empty():
		seal_voyage_chronicle()
	return_to_title_requested.emit()


# ------------------------------------------------------------------ Public API

func is_unsealed() -> bool:
	return _unsealed


func select_tab(tab_id: String) -> void:
	if not tab_views.has(tab_id):
		return
	active_tab = tab_id
	for entry: Array in TABS:
		var tid: String = str(entry[0])
		var view: Control = tab_views[tid]
		view.visible = _unsealed and (tid == active_tab)
		var b: Button = tab_buttons[tid]
		b.theme_type_variation = "HUDSelected" if tid == active_tab else "HUDButton"
		b.disabled = not _unsealed
	tab_changed.emit(active_tab)


## D-68 Gate: refuses to unseal cosmic draw fields whenever spire_endgame_reached == false.
func set_climax_state(chronicle_data: Dictionary, spire_endgame_reached: bool) -> bool:
	last_sealed_path = ""
	seal_status_label.visible = false
	if not spire_endgame_reached:
		_unsealed = false
		_chronicle = {}
		_refresh_view()
		return false
	_chronicle = chronicle_data.duplicate(true)
	if str(_chronicle.get("schema", "")) != CHRONICLE_SCHEMA:
		_chronicle["schema"] = CHRONICLE_SCHEMA
	_unsealed = true
	_refresh_view()
	select_tab(active_tab)
	return true


func apply_chronicle_json(json_text: String, spire_endgame_reached: bool) -> bool:
	if not spire_endgame_reached:
		return set_climax_state({}, false)
	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return set_climax_state(parsed as Dictionary, true)


func get_chronicle() -> Dictionary:
	return _chronicle.duplicate(true) if _unsealed else {}


func seal_voyage_chronicle() -> String:
	if not _unsealed or _chronicle.is_empty():
		return ""
	var out := _chronicle.duplicate(true)
	out["schema"] = CHRONICLE_SCHEMA
	var live_dispatches := count_archived_dispatches(event_library_dir)
	var prev_dispatches := int(out.get("archived_dispatches_count", 0))
	out["archived_dispatches_count"] = maxi(prev_dispatches, live_dispatches)
	_chronicle = out

	var abs_dir := ProjectSettings.globalize_path(chronicles_dir) if chronicles_dir.begins_with("user://") or chronicles_dir.begins_with("res://") else chronicles_dir
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK:
		seal_status_label.visible = true
		seal_status_label.theme_type_variation = "HUDWarn"
		seal_status_label.text = "Unable to prepare archive directory."
		return ""

	var seed_val := int(out.get("seed", 0))
	var path := chronicles_dir.path_join("chronicle_%d.json" % seed_val)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		seal_status_label.visible = true
		seal_status_label.theme_type_variation = "HUDWarn"
		seal_status_label.text = "Unable to write voyage chronicle to %s." % path
		return ""
	f.store_string(JSON.stringify(out, "  "))
	f.close()

	last_sealed_path = path
	seal_status_label.visible = true
	seal_status_label.theme_type_variation = "HUDOk"
	seal_status_label.text = "Voyage Chronicle sealed at %s (%d archived dispatches recorded)." % [path, int(out["archived_dispatches_count"])]
	chronicle_sealed.emit(path, out)
	return path


# ------------------------------------------------------------------ Internal Rendering

func _clear_children(container: Node) -> void:
	for ch in container.get_children():
		ch.queue_free()


func _refresh_view() -> void:
	if presence_view != null:
		presence_view.set_presence_state("the_spire", 96.0 if _unsealed else 82.0, 92.0 if _unsealed else 54.0, _phase)

	sealed_banner.visible = not _unsealed
	tab_bar.visible = _unsealed

	if not _unsealed:
		header_title.text = "Spire Convergence · Sealed"
		header_subtitle.text = "The basalt spine remains quiet until convergence criteria are met."
		conv_draw_value.text = "—"
		conv_one_in_n_value.text = "—"
		conv_dex_value.text = "—"
		conv_census_value.text = ""
		for entry: Array in TABS:
			var tid: String = str(entry[0])
			(tab_views[tid] as Control).visible = false
		return

	var seed_val := int(_chronicle.get("seed", 0))
	var tau_yr := float(_chronicle.get("tau_yr", 0.0))
	var earth_yr := float(_chronicle.get("earth_yr", 0.0))
	header_title.text = "Spire Convergence · Voyage Seed %d" % seed_val
	header_subtitle.text = "Ship proper time %.1f yr · Earth elapsed %.0f yr · Mode: %s" % [
		tau_yr, earth_yr, str(_chronicle.get("mode_tag", "select"))
	]

	# Tab 1: Spire Convergence
	var conv: Dictionary = _chronicle.get("spire_convergence", {}) as Dictionary
	var elig: Dictionary = _chronicle.get("eligibility", {}) as Dictionary
	conv_headline.text = str(conv.get("headline", "Spire Convergence"))
	conv_summary.text = str(conv.get("summary", ""))
	conv_trigger_label.text = "Convergence channel: %s · %d interstellar contact(s) recorded" % [
		str(elig.get("trigger_reason", "spire_resonance_convergence")),
		int(elig.get("contacts_completed", 0)),
	]
	conv_draw_value.text = "#%d" % int(conv.get("draw_index_n", 1))
	conv_one_in_n_value.text = "1 in %.2f" % float(conv.get("expected_one_in_n", 1.0))
	var dex := float(conv.get("luck_over_median_dex", 0.0))
	conv_dex_value.text = "%+.2f dex" % dex
	conv_census_value.text = "Expected within 3,000 ly disc: %.1f living technological worlds · %.1f ancient remnants · %.2f late-arrival windows." % [
		float(conv.get("expected_found_3000ly", 0.0)),
		float(conv.get("expected_ended_3000ly", 0.0)),
		float(conv.get("expected_late_3000ly", 0.0)),
	]

	# Tab 2: Ship Generations
	var lin: Dictionary = _chronicle.get("generational_lineage", {}) as Dictionary
	gen_era_title.text = str(lin.get("era_label", "Ship Generations"))
	gen_era_summary.text = str(lin.get("era_summary", ""))
	var p_label := str(lin.get("primary_curriculum_label", lin.get("primary_curriculum", "Earth Heritage")))
	var m_label := str(lin.get("minor_curriculum_label", ""))
	if m_label.is_empty() or m_label == "None":
		gen_curriculum_label.text = "Town School Imprint: %s" % p_label
	else:
		gen_curriculum_label.text = "Town School Imprint: %s (70%%) · Minor: %s (30%%)" % [p_label, m_label]

	_clear_children(gen_roster_box)
	var roster: Array = lin.get("active_roster", []) as Array
	for item_var in roster:
		if not (item_var is Dictionary):
			continue
		var m := item_var as Dictionary
		var card := PanelContainer.new()
		card.theme_type_variation = "HUDPanel"
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		card.add_child(vbox)
		var rank_str := str(GENERATION_TITLES.get(str(m.get("cohort_rank", "")), str(m.get("cohort_rank", ""))))
		var stand_str := str(STANDING_LABELS.get(str(m.get("standing", "")), str(m.get("standing", ""))))
		var top_line := "%s · %s · %s (%s, age %d)" % [
			str(m.get("name", "")),
			str(m.get("guild", "")).capitalize(),
			rank_str,
			stand_str,
			int(m.get("age_ship_yr", 0)),
		]
		vbox.add_child(_label(top_line, 13, "HUDCardTitle", true))
		vbox.add_child(_label("Trait: %s · Ethos: %s" % [
			str(m.get("specialty_trait", "")),
			str(m.get("philosophical_leaning", "")),
		], 12, "HUDLabel", true))
		vbox.add_child(_label(str(m.get("lineage_note", "")), 11, "HUDHint", true))
		gen_roster_box.add_child(card)

	_clear_children(gen_memorial_box)
	var memorials: Array = lin.get("memorial_grove", []) as Array
	if memorials.is_empty():
		gen_memorial_box.add_child(_label("No elders rest in the Commons Memorial Grove yet.", 12, "HUDHint", true))
	else:
		for e_var in memorials:
			if not (e_var is Dictionary):
				continue
			var e := e_var as Dictionary
			var card := PanelContainer.new()
			card.theme_type_variation = "HUDCard"
			var vbox := VBoxContainer.new()
			vbox.add_theme_constant_override("separation", 2)
			card.add_child(vbox)
			var is_murdered := bool(e.get("was_murdered", false))
			var heading_kind := "HUDWarn" if is_murdered else "HUDAccent"
			vbox.add_child(_label("%s · %s · Ship Yr %d" % [
				str(e.get("name", "")),
				str(e.get("guild", "")).capitalize(),
				int(e.get("year_tau", 0)),
			], 13, heading_kind, true))
			vbox.add_child(_label(str(e.get("epitaph", "")), 12, "HUDLabel", true))
			gen_memorial_box.add_child(card)

	# Tab 3: Earth & Galaxy Epilogue
	var ef: Dictionary = _chronicle.get("earth_fate", {}) as Dictionary
	earth_outcome_title.text = str(ef.get("outcome_label", "Sol Passage"))
	earth_metrics_label.text = "Earth Yr %.0f · Effective Readiness %.0f%% · Beamed Blueprints: %d · Encounter Phase: %s" % [
		float(ef.get("earth_yr", earth_yr)),
		float(ef.get("effective_readiness", 0.0)) * 100.0,
		int(ef.get("beamed_blueprints_count", 0)),
		str(ef.get("encounter_phase", "perihelion_passage")).replace("_", " ").capitalize(),
	]
	earth_summary_label.text = str(ef.get("summary", ""))

	var ge: Dictionary = _chronicle.get("galaxy_epilogue", {}) as Dictionary
	galaxy_outcome_title.text = str(ge.get("headline", "Galaxy Network Epilogue"))
	galaxy_metrics_label.text = "Contacts: %d · Relay Leagues: %d · Sol Relay Beams: %d · Conflicts: %d · Silent Worlds: %d" % [
		int(ge.get("contacts_completed", 0)),
		int(ge.get("league_count", 0)),
		int(ge.get("relay_beams_to_sol", 0)),
		int(ge.get("wars_triggered", 0)) + int(ge.get("induced_ecocides", 0)),
		int(ge.get("silent_worlds_count", 0)),
	]
	galaxy_summary_label.text = str(ge.get("summary", ""))

	# Tab 4: Seal Voyage Chronicle
	var target_path := chronicles_dir.path_join("chronicle_%d.json" % seed_val)
	seal_path_label.text = "Archive ledger path: %s" % target_path
	var disp_count := maxi(int(_chronicle.get("archived_dispatches_count", 0)), count_archived_dispatches(event_library_dir))
	seal_dispatches_label.text = "Archived dispatches preserved in %s: %d" % [event_library_dir, disp_count]


# ------------------------------------------------------------------ Static Utilities

static func count_archived_dispatches(event_lib_dir: String = DEFAULT_EVENT_LIBRARY_DIR) -> int:
	var d := DirAccess.open(event_lib_dir)
	if d == null:
		return 0
	var total := 0
	for fname in d.get_files():
		if not fname.ends_with(".json"):
			continue
		var txt := FileAccess.get_file_as_string(event_lib_dir.path_join(fname))
		if txt.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			var dict := parsed as Dictionary
			if dict.has("events") and dict["events"] is Array:
				total += (dict["events"] as Array).size()
			else:
				total += 1
		elif typeof(parsed) == TYPE_ARRAY:
			total += (parsed as Array).size()
	return total


static func list_archived_chronicles(dir_path: String = DEFAULT_CHRONICLES_DIR) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	var files := Array(d.get_files())
	files.sort()
	for fname_var in files:
		var fname := str(fname_var)
		if not fname.ends_with(".json"):
			continue
		var full := dir_path.path_join(fname)
		var txt := FileAccess.get_file_as_string(full)
		if txt.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(txt)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var dict := parsed as Dictionary
		if str(dict.get("schema", "")) != CHRONICLE_SCHEMA:
			continue
		dict["_path"] = full
		out.append(dict)
	return out


static func is_in_world_clean(text: String) -> bool:
	if text.is_empty():
		return true
	var parts: Array[String] = [
		"ga" + "mes?",
		"ga" + "meplay",
		"play" + "er",
		"simu" + "lat(ion|ed|or|e)",
		"multi" + "verse",
		"prev" + "ious\\s+(run|runs|voyages?)",
		"new\\s+ga" + "me\\+?",
		"beg" + "in(ning)?\\s+again",
		"sta" + "rt(ing)?\\s+over",
		"res" + "et(s|ting)?\\s+the\\s+(bubble|ship|universe|voyage)",
		"place" + "holder",
		"sha" + "der",
		"ren" + "derer",
		"sand" + "box",
	]
	var re := RegEx.create_from_string("(?i)\\b(" + "|".join(parts) + ")\\b")
	return re.search(text) == null
