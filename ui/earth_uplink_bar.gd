class_name EarthUplinkBar
extends PanelContainer
## Wave 15 Slice B: Interactive Two-Way Comms Bar mounted above CommsStation inside
## ShipConsoles._comms_panel() (keeping CommsStation 100% earth_bound clean).
##
## Row 1: DOWNLINK · RECEIVING FROM EARTH — status pill, live light-lag & Doppler summary,
##        visual Sol Defense R&D ProgressBar (13%..100%), and 1-click Receive controls wired
##        directly to CommsStation (Earlier Week / Live Feed / Next Week / Signal Status /
##        Plans & Exchange Log).
## Row 2: UPLINK · TRANSMIT TO EARTH (0.0 kg Optical Laser) — 3 quantified strategic send
##        cards (Kerr & Relativistic R&D, Sky Survey & Bio Ledger, Citizens' Family Laser
##        Window) with immediate light-speed dispatch feedback, ResourceTopBar delta updates,
##        and watch-window refresh when Earth's clock advances by >= 0.25 yr.
##
## Styled strictly via StapledonTheme variations (zero StyleBoxFlat.new(), zero
## add_theme_color_override, zero add_theme_stylebox_override). D-11 / D-67 / D-68 clean.

signal packet_beamed(packet_id: String, deltas: Dictionary)

const PACKETS := [
	{
		"id": "rd_telemetry",
		"title": "📡 Kerr & Relativistic R&D",
		"benefit": "▲ +8% Sol Defense R&D · +3% Town Trust",
		"cost": "▼ Costs −6% Reactor Power · 1 Compute",
		"cta": "Beam R&D Packet",
		"deltas": {
			"sol_rd_pct": 8.0,
			"trust_pct": 3.0,
			"power_pct": -6.0,
			"compute_used": 1,
			"biodome_pct": 0.0,
			"morale_pct": 0.0,
		},
	},
	{
		"id": "sky_survey",
		"title": "★ Sky Survey & Bio Ledger",
		"benefit": "▲ +5% Town Trust · +4% Sol Science Link",
		"cost": "▼ Costs −4% Reactor Power · 0.0 kg",
		"cta": "Beam Survey Ledger",
		"deltas": {
			"sol_rd_pct": 4.0,
			"trust_pct": 5.0,
			"power_pct": -4.0,
			"compute_used": 0,
			"biodome_pct": 0.0,
			"morale_pct": 0.0,
		},
	},
	{
		"id": "family_window",
		"title": "✉ Citizens' Family Laser Window",
		"benefit": "▲ +6% Ship Crew Morale · Eases Homesickness",
		"cost": "▼ Costs −5% Reactor Power · 0.0 kg",
		"cta": "Open Family Uplink",
		"deltas": {
			"morale_pct": 6.0,
			"power_pct": -5.0,
			"sol_rd_pct": 0.0,
			"compute_used": 0,
			"biodome_pct": 0.0,
			"trust_pct": 0.0,
		},
	},
]

const WINDOW_REFRESH_EARTH_YR := 0.25
const BASELINE_SOL_RD_PCT := 13.0

var comms_station: CommsStation = null

var status_pill := Label.new()
var lag_summary_label := Label.new()
var sol_rd_label := Label.new()
var sol_rd_bar := ProgressBar.new()

var prev_button := Button.new()
var live_button := Button.new()
var next_button := Button.new()
var listen_button := Button.new()
var log_button := Button.new()
var reset_window_button := Button.new()
var uplink_status_label := Label.new()

var cards := {} # packet_id -> PanelContainer
var transmit_buttons := {} # packet_id -> Button

var _beamed_packets := {} # packet_id -> {arrival_text: String}
var _beamed_sol_rd_bonus := 0.0
var _window_earth_year := 0.0
var _has_window_earth_year := false
var _last_view: Dictionary = {}
var _last_world: Dictionary = {}


func _init(station: CommsStation = null) -> void:
	comms_station = station
	name = "EarthUplinkBar"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var root_box := VBoxContainer.new()
	root_box.name = "EarthUplinkRoot"
	root_box.add_theme_constant_override("separation", 8)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(root_box)

	# ------------------------------------------------------------------ Row 1: DOWNLINK
	var dl_head := HBoxContainer.new()
	dl_head.name = "DownlinkHeaderRow"
	dl_head.add_theme_constant_override("separation", 10)
	dl_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(dl_head)

	var dl_title := _make_label("DOWNLINK · RECEIVING FROM EARTH", "HUDCaption", 12, false)
	dl_title.name = "DownlinkHeading"
	dl_head.add_child(dl_title)

	status_pill.name = "BeamStatusPill"
	status_pill.text = "● IN EARTH'S BEAM"
	status_pill.theme_type_variation = "HUDOk"
	status_pill.add_theme_font_size_override("font_size", 12)
	dl_head.add_child(status_pill)

	lag_summary_label.name = "LagDopplerSummary"
	lag_summary_label.text = "Local Sol Orbit · Light-lag: minutes · Doppler: 1.00×"
	lag_summary_label.theme_type_variation = "HUDHint"
	lag_summary_label.add_theme_font_size_override("font_size", 12)
	lag_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lag_summary_label.clip_text = true
	lag_summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dl_head.add_child(lag_summary_label)

	var rd_box := HBoxContainer.new()
	rd_box.name = "SolDefenseRdBox"
	rd_box.add_theme_constant_override("separation", 6)
	dl_head.add_child(rd_box)

	sol_rd_label.name = "SolDefenseRdLabel"
	sol_rd_label.text = "Sol Defense R&D 13%"
	sol_rd_label.theme_type_variation = "HUDAccent"
	sol_rd_label.add_theme_font_size_override("font_size", 12)
	rd_box.add_child(sol_rd_label)

	sol_rd_bar.name = "SolDefenseRdBar"
	sol_rd_bar.theme_type_variation = "HUDProgress"
	sol_rd_bar.min_value = 0.0
	sol_rd_bar.max_value = 100.0
	sol_rd_bar.value = BASELINE_SOL_RD_PCT
	sol_rd_bar.show_percentage = false
	sol_rd_bar.custom_minimum_size = Vector2(118.0, 14.0)
	sol_rd_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rd_box.add_child(sol_rd_bar)

	var dl_controls := HFlowContainer.new()
	dl_controls.name = "DownlinkControlsRow"
	dl_controls.add_theme_constant_override("h_separation", 6)
	dl_controls.add_theme_constant_override("v_separation", 4)
	dl_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(dl_controls)

	_setup_button(prev_button, "DownlinkPrevButton", "◀ Earlier Week", "HUDButton")
	prev_button.pressed.connect(_on_prev_week)
	dl_controls.add_child(prev_button)

	_setup_button(live_button, "DownlinkLiveButton", "● Live Feed", "HUDSelected")
	live_button.pressed.connect(_on_live_feed)
	dl_controls.add_child(live_button)

	_setup_button(next_button, "DownlinkNextButton", "Next Week ▶", "HUDButton")
	next_button.pressed.connect(_on_next_week)
	dl_controls.add_child(next_button)

	_setup_button(listen_button, "DownlinkListenButton", "Signal Status", "HUDButton")
	listen_button.pressed.connect(_on_show_listen)
	dl_controls.add_child(listen_button)

	_setup_button(log_button, "DownlinkLogButton", "Plans & Exchange Log", "HUDButton")
	log_button.pressed.connect(_on_show_log)
	dl_controls.add_child(log_button)

	# ------------------------------------------------------------------ Row 2: UPLINK
	var ul_head := HBoxContainer.new()
	ul_head.name = "UplinkHeaderRow"
	ul_head.add_theme_constant_override("separation", 10)
	ul_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(ul_head)

	var ul_title := _make_label("UPLINK · TRANSMIT TO EARTH (0.0 kg Optical Laser)", "HUDCaption", 12, false)
	ul_title.name = "UplinkHeading"
	ul_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ul_head.add_child(ul_title)

	_setup_button(reset_window_button, "ResetUplinkWindowButton", "Reset Uplink Window", "HUDButton")
	reset_window_button.visible = false
	reset_window_button.pressed.connect(func() -> void:
		reset_uplink_window("Optical uplink window refreshed · ready for next laser packet."))
	ul_head.add_child(reset_window_button)

	var cards_row := HBoxContainer.new()
	cards_row.name = "UplinkCardsRow"
	cards_row.add_theme_constant_override("separation", 8)
	cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(cards_row)

	for spec: Dictionary in PACKETS:
		var pid := str(spec["id"])
		var card := PanelContainer.new()
		card.name = "UplinkCard_" + pid
		card.theme_type_variation = "HUDCard"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards_row.add_child(card)
		cards[pid] = card

		var cbox := VBoxContainer.new()
		cbox.add_theme_constant_override("separation", 4)
		cbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(cbox)

		var c_title := _make_label(str(spec["title"]), "HUDCardTitle", 13, true)
		cbox.add_child(c_title)

		var c_ben := _make_label(str(spec["benefit"]), "HUDOk", 11, true)
		cbox.add_child(c_ben)

		var c_cost := _make_label(str(spec["cost"]), "HUDWarn", 11, true)
		cbox.add_child(c_cost)

		var btn := Button.new()
		_setup_button(btn, "Transmit_" + pid, str(spec["cta"]), "HUDSelected")
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_transmit_pressed.bind(pid))
		cbox.add_child(btn)
		transmit_buttons[pid] = btn

	uplink_status_label.name = "UplinkStatusLabel"
	uplink_status_label.text = "Optical laser emitter ready · 0.0 kg beam propagates home at c."
	uplink_status_label.theme_type_variation = "HUDHint"
	uplink_status_label.add_theme_font_size_override("font_size", 11)
	uplink_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(uplink_status_label)


func bind_station(station: CommsStation) -> void:
	comms_station = station
	_sync_downlink_buttons()


func transmit_button(packet_id: String) -> Button:
	return transmit_buttons.get(packet_id) as Button


func is_packet_beamed(packet_id: String) -> bool:
	return _beamed_packets.has(packet_id)


func reset_uplink_window(status_msg := "") -> void:
	_beamed_packets.clear()
	_window_earth_year = _current_earth_year(_last_view)
	_has_window_earth_year = false
	for spec: Dictionary in PACKETS:
		var pid := str(spec["id"])
		var btn := transmit_buttons.get(pid) as Button
		if btn != null:
			btn.disabled = false
			btn.text = str(spec["cta"])
			btn.theme_type_variation = "HUDSelected"
	reset_window_button.visible = false
	if not status_msg.is_empty():
		uplink_status_label.text = status_msg
		uplink_status_label.theme_type_variation = "HUDHint"


func refresh(view: Dictionary, world: Dictionary = {}) -> void:
	_last_view = view
	if not world.is_empty():
		_last_world = world

	var ed: Dictionary = view.get("earth", {}) if view.get("earth") is Dictionary else {}
	var at_home := bool(ed.get("at_home", false))
	var in_beam := at_home or bool(ed.get("in_beam", true))
	var newest_yr := float(ed.get("newest_light_year", 0.0))
	var light_age := float(ed.get("light_age_years", 0.0))
	var rate := float(ed.get("rate", 1.0))

	if in_beam:
		status_pill.text = "● IN EARTH'S BEAM"
		status_pill.theme_type_variation = "HUDOk"
	else:
		status_pill.text = "◌ OUT OF BEAM"
		status_pill.theme_type_variation = "HUDWarn"

	if ed.is_empty():
		lag_summary_label.text = "Sol optical link standby · awaiting carrier lock"
	elif at_home:
		lag_summary_label.text = "Local Sol Orbit · Light-lag: minutes · Doppler: %.2f× (real time)" % rate
	elif in_beam:
		lag_summary_label.text = "Earth +%0.2f yr · Light-lag %0.2f yr · Doppler %0.2f×" % [newest_yr, light_age, rate]
	else:
		lag_summary_label.text = "Off-Beam · Light age %0.2f yr · Doppler %0.2f×" % [light_age, rate]

	# Auto-refresh uplink window on later legs once Earth's received clock advances >= 0.25 yr.
	if not _beamed_packets.is_empty() and _has_window_earth_year and (newest_yr - _window_earth_year) >= WINDOW_REFRESH_EARTH_YR:
		reset_uplink_window("New watch window open at Earth +%0.2f yr · optical laser ready." % newest_yr)

	_refresh_sol_rd_bar()
	_sync_downlink_buttons()


func _refresh_sol_rd_bar() -> void:
	var base_pct := BASELINE_SOL_RD_PCT
	var src_world := _last_world if not _last_world.is_empty() else _last_view
	var civic_d: Variant = src_world.get("civic", null)
	if civic_d is Dictionary:
		var contact_d: Variant = (civic_d as Dictionary).get("contact", null)
		if contact_d is Dictionary and (contact_d as Dictionary).has("earth_salvation_readiness"):
			var raw := clampf(float((contact_d as Dictionary).get("earth_salvation_readiness", 0.0)), 0.0, 1.0) * 100.0
			base_pct = maxf(BASELINE_SOL_RD_PCT, raw)
	var total_pct := clampf(base_pct + _beamed_sol_rd_bonus, BASELINE_SOL_RD_PCT, 100.0)
	sol_rd_bar.value = total_pct
	sol_rd_label.text = "Sol Defense R&D %d%%" % int(round(total_pct))
	sol_rd_label.theme_type_variation = "HUDOk" if total_pct >= 50.0 else "HUDAccent"


func _sync_downlink_buttons() -> void:
	if comms_station == null:
		prev_button.disabled = true
		next_button.disabled = true
		live_button.theme_type_variation = "HUDSelected"
		listen_button.theme_type_variation = "HUDButton"
		log_button.theme_type_variation = "HUDButton"
		return
	var recs: Array = comms_station.history.records if comms_station.history != null else []
	var pinned: int = comms_station.feed.pinned if comms_station.feed != null else -1
	var is_live := pinned < 0
	prev_button.disabled = recs.is_empty() or pinned == 0
	next_button.disabled = recs.is_empty() or is_live
	live_button.theme_type_variation = "HUDSelected" if is_live else "HUDButton"
	var words_open := comms_station.words_box != null and comms_station.words_box.visible
	var active_pane := comms_station.words.pane if comms_station.words != null else ""
	listen_button.theme_type_variation = "HUDSelected" if (words_open and active_pane == "listen") else "HUDButton"
	log_button.theme_type_variation = "HUDSelected" if (words_open and active_pane == "log") else "HUDButton"


func _on_prev_week() -> void:
	if comms_station == null or comms_station.history == null:
		return
	var n := comms_station.history.records.size()
	if n == 0:
		return
	var cur := comms_station.feed.pinned
	var target := (n - 1) if cur < 0 else maxi(0, cur - 1)
	comms_station.history.selected = target
	comms_station._on_week(target)
	comms_station.history.queue_redraw()
	if not _last_view.is_empty():
		comms_station.refresh(_last_view)
	_sync_downlink_buttons()


func _on_live_feed() -> void:
	if comms_station == null:
		return
	if comms_station.history != null:
		comms_station.history.selected = -1
		comms_station.history.queue_redraw()
	comms_station._on_week(-1)
	if not _last_view.is_empty():
		comms_station.refresh(_last_view)
	_sync_downlink_buttons()


func _on_next_week() -> void:
	if comms_station == null or comms_station.history == null:
		return
	var n := comms_station.history.records.size()
	var cur := comms_station.feed.pinned
	if n == 0 or cur < 0:
		return
	var target := -1 if cur >= n - 1 else cur + 1
	comms_station.history.selected = target
	comms_station._on_week(target)
	comms_station.history.queue_redraw()
	if not _last_view.is_empty():
		comms_station.refresh(_last_view)
	_sync_downlink_buttons()


func _on_show_listen() -> void:
	if comms_station == null:
		return
	comms_station.show_words("listen")
	if not _last_view.is_empty():
		comms_station.refresh(_last_view)
	_sync_downlink_buttons()


func _on_show_log() -> void:
	if comms_station == null:
		return
	comms_station.show_words("log")
	if not _last_view.is_empty():
		comms_station.refresh(_last_view)
	_sync_downlink_buttons()


func _on_transmit_pressed(packet_id: String) -> void:
	if _beamed_packets.has(packet_id):
		return
	var spec := _packet_spec(packet_id)
	if spec.is_empty():
		return
	var deltas: Dictionary = (spec["deltas"] as Dictionary).duplicate(true)
	var ed: Dictionary = _last_view.get("earth", {}) if _last_view.get("earth") is Dictionary else {}
	if not _has_window_earth_year:
		_window_earth_year = float(ed.get("newest_light_year", 0.0))
		_has_window_earth_year = true
	var arrival_phrase := _arrival_phrase(ed)
	_beamed_packets[packet_id] = {"arrival_text": arrival_phrase}
	_beamed_sol_rd_bonus += float(deltas.get("sol_rd_pct", 0.0))

	var btn := transmit_buttons.get(packet_id) as Button
	if btn != null:
		btn.disabled = true
		btn.theme_type_variation = "HUDButton"
		btn.text = "✓ Beamed · Traveling at c (arrives Earth %s)" % arrival_phrase

	reset_window_button.visible = true
	uplink_status_label.text = "▲ Uplink in flight at c · %s · 0.0 kg optical laser (arrives Earth %s)" % [
		str(spec["title"]), arrival_phrase
	]
	uplink_status_label.theme_type_variation = "HUDAccent"
	_refresh_sol_rd_bar()
	packet_beamed.emit(packet_id, deltas)


static func _arrival_phrase(ed: Dictionary) -> String:
	if ed.is_empty() or bool(ed.get("at_home", false)):
		return "minutes away"
	var newest_yr := float(ed.get("newest_light_year", 0.0))
	var light_age := float(ed.get("light_age_years", 0.0))
	var arrives_yr := newest_yr + 2.0 * light_age
	return "+%0.2f yr" % arrives_yr


static func _current_earth_year(view: Dictionary) -> float:
	if view.get("earth") is Dictionary:
		return float((view["earth"] as Dictionary).get("newest_light_year", 0.0))
	return 0.0


static func _packet_spec(packet_id: String) -> Dictionary:
	for spec: Dictionary in PACKETS:
		if str(spec["id"]) == packet_id:
			return spec
	return {}


static func _make_label(text: String, variation := "HUDLabel", font_size := 12, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", font_size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _setup_button(btn: Button, node_name: String, label_text: String, variation := "HUDButton") -> void:
	btn.name = node_name
	btn.text = label_text
	btn.theme_type_variation = variation
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11)
