class_name StrategyDecisionCard
extends PanelContainer
## Wave 5 Track 3: Crisp StapledonTheme strategic dilemma modal card.
## Presents a multi-way Dilemma (Stopover Triage, 2-Slot Archive Compute Allocation, or
## Mid-Voyage Generational Crisis) with current Archive slots, resource chips, and 3 clickable
## or 1/2/3 hotkey choice buttons with explicit upfront delta badges.

signal choice_committed(dilemma_id: String, option_id: String)

var dilemma: Dictionary = {}
var ledger: Dictionary = {}
var committed_option_id: String = ""
var option_buttons: Array[Button] = []
var option_cards: Array = []

var _category_label: Label
var _title_label: Label
var _brief_label: Label
var _slot_a_label: Label
var _slot_b_label: Label
var _dispute_label: Label
var _chips_row: HFlowContainer
var _options_row: HBoxContainer
var _footer_hint: Label
var _resource_chips: Dictionary = {}


func _init() -> void:
	name = "StrategyDecisionCard"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDDialog"
	custom_minimum_size = Vector2(820, 380)
	_build_shell()


func _build_shell() -> void:
	var root_box := VBoxContainer.new()
	root_box.name = "RootBox"
	root_box.add_theme_constant_override("separation", 10)
	add_child(root_box)

	var header := VBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", 2)
	root_box.add_child(header)

	_category_label = Label.new()
	_category_label.name = "CategoryLabel"
	_category_label.theme_type_variation = "HUDCaption"
	_category_label.add_theme_font_size_override("font_size", 12)
	header.add_child(_category_label)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.theme_type_variation = "HUDTitle"
	_title_label.add_theme_font_size_override("font_size", 20)
	header.add_child(_title_label)

	_brief_label = Label.new()
	_brief_label.name = "BriefLabel"
	_brief_label.theme_type_variation = "HUDLabel"
	_brief_label.add_theme_font_size_override("font_size", 14)
	_brief_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_brief_label)

	var status_panel := PanelContainer.new()
	status_panel.name = "LedgerStatusBar"
	status_panel.theme_type_variation = "HUDPanel"
	root_box.add_child(status_panel)

	var status_vb := VBoxContainer.new()
	status_vb.add_theme_constant_override("separation", 6)
	status_panel.add_child(status_vb)

	var slots_row := HBoxContainer.new()
	slots_row.name = "ArchiveSlotsRow"
	slots_row.add_theme_constant_override("separation", 16)
	status_vb.add_child(slots_row)

	_slot_a_label = Label.new()
	_slot_a_label.name = "ArchiveSlotA"
	_slot_a_label.theme_type_variation = "HUDAccent"
	_slot_a_label.add_theme_font_size_override("font_size", 12)
	slots_row.add_child(_slot_a_label)

	_slot_b_label = Label.new()
	_slot_b_label.name = "ArchiveSlotB"
	_slot_b_label.theme_type_variation = "HUDAccent"
	_slot_b_label.add_theme_font_size_override("font_size", 12)
	slots_row.add_child(_slot_b_label)

	var slot_spacer := Control.new()
	slot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_row.add_child(slot_spacer)

	_dispute_label = Label.new()
	_dispute_label.name = "ArchiveDisputeStatus"
	_dispute_label.theme_type_variation = "HUDOk"
	_dispute_label.add_theme_font_size_override("font_size", 12)
	slots_row.add_child(_dispute_label)

	_chips_row = HFlowContainer.new()
	_chips_row.name = "ResourceChips"
	_chips_row.add_theme_constant_override("h_separation", 14)
	_chips_row.add_theme_constant_override("v_separation", 4)
	status_vb.add_child(_chips_row)

	for key: String in ["mass", "water", "garden", "trust", "cohesion", "intel", "calib"]:
		var chip := Label.new()
		chip.name = "Chip_" + key
		chip.theme_type_variation = "HUDValue"
		chip.add_theme_font_size_override("font_size", 12)
		_chips_row.add_child(chip)
		_resource_chips[key] = chip

	_options_row = HBoxContainer.new()
	_options_row.name = "OptionsRow"
	_options_row.add_theme_constant_override("separation", 10)
	_options_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(_options_row)

	_footer_hint = Label.new()
	_footer_hint.name = "FooterHint"
	_footer_hint.text = "Commit a directive with click or keys [1 / 2 / 3]"
	_footer_hint.theme_type_variation = "HUDHint"
	_footer_hint.add_theme_font_size_override("font_size", 12)
	root_box.add_child(_footer_hint)


func present_from_json(dilemma_json: String, ledger_json := "") -> bool:
	var d_parsed: Variant = JSON.parse_string(dilemma_json)
	if not d_parsed is Dictionary:
		return false
	var l_dict: Dictionary = {}
	if not ledger_json.is_empty():
		var l_parsed: Variant = JSON.parse_string(ledger_json)
		if l_parsed is Dictionary:
			l_dict = l_parsed
	present(d_parsed, l_dict)
	return true


func present(dilemma_data: Dictionary, ledger_data: Dictionary = {}) -> void:
	dilemma = dilemma_data.duplicate(true)
	committed_option_id = ""
	_category_label.text = _category_heading(str(dilemma.get("category", "")))
	_title_label.text = str(dilemma.get("title", "Strategic Directive"))
	_brief_label.text = str(dilemma.get("brief", ""))
	if not ledger_data.is_empty():
		update_ledger(ledger_data)
	elif ledger.is_empty():
		update_ledger({})
	_rebuild_options()
	_footer_hint.text = "Commit a directive with click or keys [1 / 2 / 3]"


func update_ledger(ledger_data: Dictionary) -> void:
	ledger = ledger_data.duplicate(true)
	var slot_a := str(ledger.get("archive_slot_a_label", _program_label(str(ledger.get("archive_slot_a", "signal_decryption")))))
	var slot_b := str(ledger.get("archive_slot_b_label", _program_label(str(ledger.get("archive_slot_b", "biosphere_optimization")))))
	var dispute := bool(ledger.get("archive_dispute_active", false))
	_slot_a_label.text = "Archive Slot A: %s" % slot_a
	_slot_b_label.text = "Archive Slot B: %s" % slot_b
	_dispute_label.text = "ARCHIVE DISPUTE HOLD" if dispute else "Archive Consensus"
	_dispute_label.theme_type_variation = "HUDWarn" if dispute else "HUDOk"

	var mass_kg := int(round(float(ledger.get("free_mass_kg", 20000.0))))
	var water_pct := int(round(clampf(float(ledger.get("water_reserve", 0.85)), 0.0, 1.0) * 100.0))
	var garden_pct := int(round(clampf(float(ledger.get("garden_yield", 0.80)), 0.0, 1.0) * 100.0))
	var trust_pct := int(round(clampf(float(ledger.get("archive_trust", 0.75)), 0.0, 1.0) * 100.0))
	var cohesion_pct := int(round(clampf(float(ledger.get("cohort_cohesion", 0.78)), 0.0, 1.0) * 100.0))
	var intel_pct := int(round(clampf(float(ledger.get("signal_intel", 0.25)), 0.0, 1.0) * 100.0))
	var calib_pct := int(round(clampf(float(ledger.get("calibration_bonus", 0.10)), 0.0, 1.0) * 100.0))

	_set_chip("mass", "Mass %s kg" % _thousands(mass_kg), "HUDWarn" if mass_kg < 4000 else "HUDValue")
	_set_chip("water", "Water %d%%" % water_pct, "HUDWarn" if water_pct < 35 else "HUDValue")
	_set_chip("garden", "Garden %d%%" % garden_pct, "HUDValue")
	_set_chip("trust", "Archive Trust %d%%" % trust_pct, "HUDWarn" if trust_pct < 50 else "HUDOk")
	_set_chip("cohesion", "Cohesion %d%%" % cohesion_pct, "HUDWarn" if cohesion_pct < 55 else "HUDValue")
	_set_chip("intel", "Intel %d%%" % intel_pct, "HUDAccent")
	_set_chip("calib", "Calib %d%%" % calib_pct, "HUDAccent")


func _set_chip(key: String, text_val: String, variation: String) -> void:
	if _resource_chips.has(key):
		var lbl: Label = _resource_chips[key]
		lbl.text = text_val
		lbl.theme_type_variation = variation


func _rebuild_options() -> void:
	for child in _options_row.get_children():
		_options_row.remove_child(child)
		child.queue_free()
	option_buttons.clear()
	option_cards.clear()

	var opts: Array = dilemma.get("options", []) if dilemma.get("options") is Array else []
	for i in opts.size():
		var opt: Variant = opts[i]
		if not opt is Dictionary:
			continue
		var opt_dict: Dictionary = opt
		var opt_id := str(opt_dict.get("id", "opt_%d" % i))
		var opt_label := str(opt_dict.get("label", opt_id))
		var opt_summary := str(opt_dict.get("summary", ""))
		var badges: Array = opt_dict.get("badges", []) if opt_dict.get("badges") is Array else []
		if badges.is_empty() and opt_dict.get("effect") is Dictionary:
			badges = _badges_from_effect(opt_dict.effect)

		var card := PanelContainer.new()
		card.name = "OptionCard_%d" % i
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_options_row.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var title := Label.new()
		title.name = "OptionTitle"
		title.text = "[%d] %s" % [i + 1, opt_label]
		title.theme_type_variation = "HUDCardTitle"
		title.add_theme_font_size_override("font_size", 14)
		vb.add_child(title)

		var summary := Label.new()
		summary.name = "OptionSummary"
		summary.text = opt_summary
		summary.theme_type_variation = "HUDLabel"
		summary.add_theme_font_size_override("font_size", 12)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(summary)

		var badge_flow := HFlowContainer.new()
		badge_flow.name = "DeltaBadges"
		badge_flow.add_theme_constant_override("h_separation", 8)
		badge_flow.add_theme_constant_override("v_separation", 4)
		vb.add_child(badge_flow)

		var badge_texts: Array[String] = []
		for b_raw: Variant in badges:
			var b_str := str(b_raw)
			badge_texts.append(b_str)
			var b_lbl := Label.new()
			b_lbl.text = b_str
			b_lbl.theme_type_variation = _badge_variation(b_str)
			b_lbl.add_theme_font_size_override("font_size", 11)
			badge_flow.add_child(b_lbl)

		var btn := Button.new()
		btn.name = "OptionButton_%d" % i
		btn.text = "[%d] %s" % [i + 1, opt_label]
		btn.theme_type_variation = "HUDButton"
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		btn.pressed.connect(func() -> void: commit_option_index(idx))
		vb.add_child(btn)

		option_buttons.append(btn)
		option_cards.append({
			"panel": card,
			"button": btn,
			"id": opt_id,
			"label": opt_label,
			"badges": badge_texts,
		})


func commit_option_index(idx: int) -> bool:
	if idx < 0 or idx >= option_cards.size():
		return false
	var entry: Dictionary = option_cards[idx]
	committed_option_id = str(entry.id)
	for i in option_buttons.size():
		option_buttons[i].theme_type_variation = "HUDSelected" if i == idx else "HUDButton"
	_footer_hint.text = "Directive committed: %s" % str(entry.label)
	choice_committed.emit(str(dilemma.get("id", "")), committed_option_id)
	return true


func commit_option_id(option_id: String) -> bool:
	for i in option_cards.size():
		if str(option_cards[i].id) == option_id:
			return commit_option_index(i)
	return false


func get_option_button(idx: int) -> Button:
	if idx < 0 or idx >= option_buttons.size():
		return null
	return option_buttons[idx]


func handle_key_event(event: InputEventKey) -> bool:
	if not visible or event == null or not event.pressed or event.echo:
		return false
	var idx := -1
	match event.keycode:
		KEY_1, KEY_KP_1: idx = 0
		KEY_2, KEY_KP_2: idx = 1
		KEY_3, KEY_KP_3: idx = 2
	if idx < 0:
		return false
	return commit_option_index(idx)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and handle_key_event(event as InputEventKey):
		get_viewport().set_input_as_handled()


static func _badge_variation(text_val: String) -> String:
	var low := text_val.to_lower()
	if low.contains("dispute") or text_val.begins_with("-"):
		return "HUDWarn"
	if low.begins_with("slot "):
		return "HUDAccent"
	if text_val.begins_with("+0") or text_val.begins_with("0 "):
		return "HUDHint"
	if low.contains("ship") and text_val.begins_with("+"):
		return "HUDCaption"
	if text_val.begins_with("+"):
		return "HUDOk"
	return "HUDHint"


static func _badges_from_effect(eff: Dictionary) -> Array:
	var out: Array = []
	var ship_yr := float(eff.get("ship_years_delta", 0.0))
	if absf(ship_yr) > 0.0001:
		out.append("+%d d Ship" % int(round(ship_yr * 365.25)))
	var mass_kg := float(eff.get("mass_kg_delta", 0.0))
	if absf(mass_kg) > 0.1:
		out.append("%s%s kg Mass" % ["+" if mass_kg > 0.0 else "-", _thousands(int(round(absf(mass_kg))))])
	var pairs := [
		["water_delta", "Water"],
		["garden_delta", "Garden"],
		["archive_trust_delta", "Trust"],
		["cohesion_delta", "Cohesion"],
		["signal_intel_delta", "Intel"],
		["calibration_delta", "Calib"],
	]
	for pair: Array in pairs:
		var v := float(eff.get(pair[0], 0.0))
		if absf(v) > 0.0001:
			var pct := int(round(v * 100.0))
			out.append("%s%d%% %s" % ["+" if pct > 0 else "", pct, pair[1]])
	if bool(eff.get("trigger_dispute", false)):
		out.append("Dispute Flag")
	return out


static func _category_heading(cat: String) -> String:
	match cat:
		"stopover_stance": return "STOPOVER STANCE"
		"archive_compute_slots": return "ARCHIVE COMPUTE SLOTS"
		"generational_crisis": return "GENERATIONAL CRISIS"
	return "STRATEGIC DILEMMA"


static func _program_label(prog: String) -> String:
	match prog:
		"signal_decryption": return "Signal Decryption"
		"biosphere_optimization": return "Biosphere Stewardship"
		"cohort_mediation": return "Cohort Mediation"
		"deep_sky_astrometry": return "Deep-Sky Astrometry"
	return prog


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
