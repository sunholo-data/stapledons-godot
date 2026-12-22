extends PanelContainer
## Contact aboard the live ship. Every screen is reconstructed from the last
## acknowledged frame. Only unsent draft selections and submission locks are local.
signal request(action: Dictionary)
signal inspect
signal chart
signal telescope
signal inbox
signal resolve_hold
signal closed

const Survey := preload("res://planets/arrival_survey.gd")
const RISKS := {
	"efficiency_blueprint": "Share a recycling design. They learn how the ship sustains life.",
	"star_map": "Reveal the locations of stars we know. A map could connect other societies we have contacted.",
	"town_philosophy": "Share the Commons’ values. A poor translation could misrepresent the crew.",
	"earth_threat_warning": "Describe Earth’s crisis. A warning could spread alarm.",
	"relay_sol_aid": "Ask for a relay to Earth. This discloses where to send the signal.",
}

var place: Dictionary = {}
var state: Dictionary = {}
var blocks: Array = []
var submitted := false
var writing := false
var viewing_log := false
var selected_voice := "voice_nadia_voronova"
var selected_payload := "efficiency_blueprint"
var _last_tx := ""
var _reply: Dictionary = {}
var _review_event: Dictionary = {}
var _carrier := false
var _signable := false
var hold_reason := ""
var window_ctrl: MovableHudWindow

var kicker := Label.new()
var headline := Label.new()
var detail := Label.new()
var order_summary := Label.new()
var feedback := Label.new()
var composer := HBoxContainer.new()
var payload := OptionButton.new()
var speaker := OptionButton.new()
var decode_button := Button.new()
var send_button := Button.new()
var wait_button := Button.new()
var hold_button := Button.new()
var write_button := Button.new()
var inspect_button := Button.new()
var history_button := Button.new()
var log_text := RichTextLabel.new()
var beam_button := Button.new()
var chart_button := Button.new()
var inbox_button := Button.new()
var survey_button := Button.new()
var close_button := Button.new()

func _init() -> void:
	name = "FlightContact"
	theme = StapledonTheme.theme()
	theme_type_variation = "HUDCard"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_" + side, 7)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	margin.add_child(box)
	var header := _row(box)
	_label(header,kicker,"HUDAccent",14,false)
	_button(header,history_button,"Exchange log",_toggle_log)
	_button(header,inbox_button,"Dispatches [F6]",func(): inbox.emit())
	_button(header,close_button,"Close [Esc]",func(): closed.emit())
	window_ctrl = MovableHudWindow.attach(self, "Orbital survey", header)
	_label(box,headline,"HUDTitle",23)
	_label(box,detail,"HUDLabel",16)
	box.add_child(composer)
	composer.add_theme_constant_override("separation",10)
	for pair: Array in [["Message",payload],["Speaker",speaker]]:
		var field: OptionButton = pair[1]
		var label := Label.new()
		label.text = pair[0]
		label.theme_type_variation = "HUDHint"
		composer.add_child(label)
		field.name = pair[0]
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.add_theme_font_size_override("font_size",15)
		field.fit_to_longest_item = false
		composer.add_child(field)
	payload.item_selected.connect(func(i: int):
		selected_payload = str(payload.get_item_metadata(i))
		_describe_order())
	speaker.item_selected.connect(func(i: int):
		selected_voice = str(speaker.get_item_metadata(i))
		_describe_order())
	_label(box,order_summary,"HUDWarn",14)
	log_text.custom_minimum_size.y = 115
	log_text.add_theme_font_size_override("normal_font_size",15)
	log_text.selection_enabled = true
	box.add_child(log_text)
	_label(box,feedback,"HUDOk",15)
	var actions := _row(box)
	_button(actions,hold_button,"Answer crew [C]",func(): resolve_hold.emit(),true)
	_button(actions,wait_button,"Wait here for reply",_wait,true)
	_button(actions,inspect_button,"Examine world",func(): inspect.emit())
	_button(actions,survey_button,"Sky survey [T]",func(): telescope.emit())
	_button(actions,chart_button,"Plan next course [M]",func(): chart.emit())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(gap)
	_button(actions,beam_button,"Beam plans to Earth",_beam)
	beam_button.tooltip_text = "Share the returned research by light. Earth can use it only after the report arrives."
	_button(actions,write_button,"New message",_write)
	_button(actions,decode_button,"Decode",_decode,true)
	_button(actions,send_button,"Transmit",_send,true)
	for b: Button in [wait_button,inspect_button,decode_button,send_button,chart_button]:
		b.name = b.text.to_pascal_case()
	minimum_size_changed.connect(_layout)
	resized.connect(_layout)


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	parent.add_child(row)
	return row


func _label(parent: Control, label: Label, style: String, points: int, wrap := true) -> void:
	label.theme_type_variation = style
	label.add_theme_font_size_override("font_size", points)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)


func _button(parent: Control, button: Button, caption: String, action: Callable, primary := false) -> void:
	button.text = caption
	button.theme_type_variation = "HUDSelected" if primary else "HUDButton"
	button.add_theme_font_size_override("font_size",15 if primary else 14)
	button.custom_minimum_size.y = 36
	button.pressed.connect(action)
	parent.add_child(button)


func _layout() -> void:
	if not is_inside_tree():
		return
	var screen := get_viewport_rect().size
	var width := minf(1110,screen.x - 36)
	var height := get_combined_minimum_size().y
	size = Vector2(width,height)
	if window_ctrl != null and window_ctrl.has_custom_position:
		position = position.clamp(Vector2.ZERO, (screen-size).max(Vector2.ZERO))
	else:
		position = Vector2(floorf((screen.x-size.x)*0.5),maxf(8,screen.y-size.y-68))


static func model_name(orb: Dictionary) -> String:
	if orb.get("is_black_hole",false):
		return "Black hole"
	if orb.get("unresolved",false):
		return "System survey"
	match str(orb.get("regime","")):
		"gas_giant": return "Banded gas giant"
		"eyeball_mdwarf": return "Tidally locked planet model"
		"rocky_barren": return "Rocky planet model"
	return "Planet model"


static func quiet_summary(orb: Dictionary) -> String:
	if orb.get("unresolved",false):
		return "No planet resolved here. Sweep the sky or choose a destination on the chart."
	if orb.get("evidence_kind") == "bio":
		return Survey.finding(orb) + ". These clues alone cannot establish life. No signal to decode."
	if orb.get("evidence_kind") == "radio":
		return "A signal was reported in earlier light. The local receiver cannot lock onto it now."
	var why := "The planet’s orbit still needs confirmation. " if orb.get("prov") == "candidate" else ""
	if orb.get("regime") == "gas_giant":
		return why + "The bands are clouds. We have no sign of life or a local transmitter on this world."
	return why + "No evidence of life or a local transmitter. Examine the world or plan another crossing."


func present(orb: Dictionary, contact: Dictionary, people: Array, options: Array) -> void:
	var moved: bool = place.get("star_id") != orb.get("star_id") or place.get("planet_id") != orb.get("planet_id")
	place = orb.duplicate(true)
	state = contact
	blocks = options
	var host := str(place.get("star_id",""))
	_carrier = not host.is_empty() and host == state.get("carrier_host_id") and host == state.get("survey_host_id") and not str(state.get("carrier_body_id","")).is_empty()
	_reply = {}
	for receipt: Dictionary in state.get("exchanges",[]):
		if receipt.get("host_id") == host and receipt.get("body_id") == state.get("carrier_body_id"):
			_reply = receipt
			break
	var id := str(_reply.get("tx_id",""))
	if moved or id != _last_tx:
		selected_payload = "efficiency_blueprint"
		selected_voice = "voice_nadia_voronova"
		writing = false
		viewing_log = false
		_review_event = {}
		feedback.text = ""
	_last_tx = id
	submitted = false
	_update_options(people)
	_render()


func _update_options(people: Array) -> void:
	payload.clear()
	for block: Dictionary in blocks:
		payload.add_item(str(block.label))
		payload.set_item_metadata(payload.item_count-1,block.id)
		if block.id == selected_payload:
			payload.select(payload.item_count-1)
	speaker.clear()
	for person: Dictionary in people:
		if person.get("status") != "alive":
			continue
		speaker.add_item("%s · %s" % [person.name, str(person.guild).capitalize()])
		speaker.set_item_metadata(speaker.item_count-1, person.id)
		if person.id == selected_voice:
			speaker.select(speaker.item_count-1)
	selected_voice = str(speaker.get_item_metadata(speaker.selected)) if speaker.selected >= 0 else ""


func _block_label(id: String) -> String:
	for block: Dictionary in blocks:
		if block.id == id:
			return str(block.label)
	return "Unknown message"


func _describe_order() -> void:
	if not _signable:
		return
	if selected_voice.is_empty():
		order_summary.text = "No living speaker available. The channel remains open."
		return
	var risk := str(blocks[payload.selected].risk_tag).capitalize()
	order_summary.text = "%s risk · %s  Light only, 0 kg." % [risk,RISKS.get(selected_payload,"")]


func _receipt_text(r: Dictionary) -> String:
	var info := "%s sent %s" % [r.speaker_name, _block_label(r.payload_ids[0])]
	if r.status == "pending":
		var minutes := ceili(float(r.reply_delay_seconds)/60.0)
		return "%s. Listening window opens about %d h %02d min after sending if we stay here." % [info,minutes/60,minutes%60]
	var event: Variant = JSON.parse_string(r.event_json)
	var description := str(event.get("summary",info)) if event is Dictionary else info
	for sent: Dictionary in state.get("research_reports",[]):
		if sent.blueprint_id == r.get("blueprint_id"):
			description += "\nPlans beamed to Earth   ·   Arrival at Earth +%.3f years." % float(sent.arrive_sol_yr)
	return description


func arrival_summary() -> String:
	var label := str(place.get("planet_name", place.get("name","")))
	if _carrier:
		var source := str(state.carrier_body_id)
		for row: Dictionary in state.get("orbital_survey",[]):
			if row.get("body_id") == state.carrier_body_id:
				source = str(row.get("body_name",source))
		if not _reply.is_empty():
			return "Carrier reacquired at %s. %s" % [source,_receipt_text(_reply)]
		return "We picked up a radio carrier at %s. The crew can try to decode it. A signal alone doesn’t establish contact." % source
	if place.get("is_black_hole",false):
		return "The ship has reached stand-off. Examine the object or plot the next crossing."
	return "%s · %s. %s" % [label,model_name(place),quiet_summary(place)]


## The ship can move between sending a message and hearing the answer.
## A historical receipt can support a report to Sol but cannot open a channel.
func review_exchange(event: Dictionary) -> void:
	writing = false
	feedback.text = ""
	viewing_log = not (_carrier and event.get("id") == "contact_"+_last_tx and event.get("star_id") == place.get("star_id"))
	_review_event = event.duplicate(true) if viewing_log else {}
	_render()


func _selected_receipt() -> Dictionary:
	if not viewing_log:
		return _reply
	if not _review_event.is_empty():
		for r: Dictionary in state.get("exchanges",[]):
			if _review_event.get("id") == "contact_"+str(r.tx_id) and _review_event.get("star_id") == r.host_id:
				return r
	return {}


func _render() -> void:
	var anchored := not str(place.get("star_id","")).is_empty()
	var planet := str(place.get("planet_name", place.get("name","")))
	var body := str(state.get("carrier_body_id",""))
	var source := body
	for obs: Dictionary in state.get("orbital_survey",[]):
		if obs.get("body_id") == body and obs.get("host_id") == place.get("star_id"):
			source = str(obs.get("body_name",body))
	var confidence := float(state.get("active_target_decoding",{}).get("translation_confidence",0)) if _carrier else 0.0
	var pending: bool = _reply.get("status") == "pending"
	var received: bool = _reply.get("status") == "received"
	var signed := not _reply.is_empty() and not writing
	var other_pending := false
	for receipt: Dictionary in state.get("exchanges",[]):
		if receipt.status == "pending" and receipt.tx_id != _last_tx:
			other_pending = true
	var held := _carrier and not hold_reason.is_empty() and not viewing_log and (pending or confidence < 65.0)
	_signable = _carrier and confidence >= 65.0 and not signed and not other_pending and not viewing_log
	kicker.text = "ORBITAL SURVEY   /   %s   ·   %s" % [planet, model_name(place)] if anchored else "CONTACT   /   LISTENING LOG"
	if anchored and not place.get("unresolved",false):
		kicker.text += "   ·   " + ("Planet candidate" if place.get("prov") == "candidate" else Survey.provenance(str(place.get("prov",""))))
	kicker.tooltip_text = kicker.text
	headline.text = "Possible biosignature" if place.get("evidence_kind") == "bio" else "No carrier detected"
	detail.text = quiet_summary(place)
	if not anchored:
		headline.text = "No local channel"
		detail.text = "Use Sky survey to look for signals. The star chart shows where you can travel."
		if other_pending:
			headline.text = "Listening in flight"
			detail.text = "The reply must catch up with the ship. Check the exchange log for the original transmission."
	elif _carrier:
		var lock := "%.0f%%" % confidence
		var qualifier := "The source is %s. " % source if body != place.get("planet_id") else ""
		if signed:
			headline.text = "Message sent   ·   Awaiting reply" if pending else ("First contact   ·   " + source if _reply.first_contact else ("Reply received" if received else "No reply received"))
			detail.text = qualifier + _receipt_text(_reply)
		elif confidence < 65.0:
			headline.text = "Radio carrier detected   ·   %s decoded" % lock
			detail.text = qualifier + "The crew picked up structured radio emissions. Decode the mathematical primer to 65% before deciding whether to reply."
		elif other_pending:
			headline.text = "Receiver occupied"
			detail.text = "A previous message is still awaiting a reply. Open the exchange log to see it."
		else:
			headline.text = "Choose what to disclose   ·   %s decoded" % lock
			detail.text = qualifier + "We can send a message. Only an answer will establish contact."
			for known: Dictionary in state.get("known_hosts",[]):
				if known.get("host_id") == place.get("star_id"):
					detail.text = qualifier + "Existing channel   ·   Trust %.0f%%. Choose what else to share." % (100.0*float(known.trust))
					break
	if held:
		detail.text += "\n" + hold_reason + " Answer the crew before advancing time, then return with X."
	var receipt := _selected_receipt()
	var reviewing := viewing_log and not _review_event.is_empty()
	if reviewing:
		kicker.text = "EXCHANGE LOG   /   " + str(_review_event.get("eyebrow",""))
		kicker.tooltip_text = kicker.text
		headline.text = str(_review_event.get("title","Received message"))
		detail.text = _receipt_text(receipt) if not receipt.is_empty() else str(_review_event.get("summary",""))
	elif viewing_log:
		headline.text = "Exchange log"
		log_text.text = ""
		for r: Dictionary in state.get("exchanges",[]):
			log_text.add_text("%s   ·   %s   ·   %s\n%s\n\n" % [r.body_name, r.speaker_name, _block_label(r.payload_ids[0]), _receipt_text(r)])
	detail.visible = not viewing_log or reviewing
	log_text.visible = viewing_log and not reviewing
	history_button.visible = reviewing or not state.get("exchanges",[]).is_empty()
	history_button.text = ("Back to survey" if anchored else "Back to receiver") if viewing_log else "Exchange log"
	inspect_button.visible = anchored and not reviewing and not place.get("unresolved",false)
	chart_button.theme_type_variation = "HUDSelected" if not _carrier else "HUDButton"
	composer.visible = _signable
	order_summary.visible = _signable
	_describe_order()
	send_button.visible = _signable
	send_button.disabled = submitted or selected_voice.is_empty()
	hold_button.visible = held
	decode_button.visible = _carrier and not signed and confidence < 65 and not viewing_log and not held
	decode_button.text = "Decode primer · %d ship days" % int(state.get("decode_days",0))
	wait_button.visible = pending and _carrier and not viewing_log and not held
	write_button.visible = signed and not pending and _carrier and not viewing_log
	var research := str(receipt.get("blueprint_id",""))
	beam_button.visible = receipt.get("status") == "received" and not writing and not research.is_empty() and not state.get("research_reports",[]).any(func(r):return r.blueprint_id == research)
	feedback.visible = not feedback.text.is_empty()
	for button: Button in [decode_button,wait_button,write_button,beam_button,payload,speaker]:
		button.disabled = submitted
	_layout()


func _toggle_log() -> void:
	_review_event = {}
	viewing_log = not viewing_log
	_render()


func _write() -> void:
	if write_button.visible and not submitted and _reply.get("status") != "pending":
		writing = true
		feedback.text = ""
		_render()


func _submit(action: Dictionary) -> void:
	var report_order: bool = action.kind == "beam_earth"
	if submitted or not is_visible_in_tree() or (viewing_log and not report_order):
		return
	submitted = true
	action["target"] = _selected_receipt().get("host_id","") if report_order else place.get("star_id","")
	action["body_id"] = _selected_receipt().get("body_id","") if report_order else state.get("carrier_body_id","")
	feedback.text = {
		"decode_assign":"Linguists are working through the primer…",
		"compose_send":"Transmitting the signed message…",
		"wait_for_reply":"Listening for a return signal…",
	}.get(action.kind, "Waiting for acknowledgement…")
	feedback.theme_type_variation = "HUDAccent"
	_render()
	request.emit(action)


func _decode() -> void:
	if _carrier and decode_button.visible:
		_submit({"kind":"decode_assign"})


func _send() -> void:
	if _signable and not selected_voice.is_empty():
		_submit({"kind":"compose_send","tx_id":"tx"+str(int(state.transmission_seq)),
			"payload_ids":[selected_payload],"speaker_id":selected_voice,"hedged":false})


func _wait() -> void:
	if wait_button.visible and _carrier and _reply.get("status") == "pending":
		_submit({"kind":"wait_for_reply","tx_id":_last_tx})


func _beam() -> void:
	var receipt := _selected_receipt()
	if beam_button.visible and receipt.get("status") == "received":
		_submit({"kind":"beam_earth","tx_id":receipt.tx_id})


func report(message: String, refused := false) -> void:
	submitted = false
	feedback.text = message
	feedback.theme_type_variation = "HUDWarn" if refused else "HUDOk"
	_render()


func refusal(reason: String) -> void:
	match reason.trim_prefix("civic:"):
		"transmission_missing_tx_id","transmission_stale_tx_id","transmission_already_resolved":
			report("This order is out of date. Check the exchange log before sending again.",true)
		"transmission_invalid_speaker": report("Choose a living crew member as speaker.",true)
		"transmission_missing_payload": report("Select one message to send.",true)
		"transmission_pending","transmission_not_pending": report("Listening status has changed. Check the exchange log.",true)
		"research_unavailable","research_already_sent": report("No new plans to beam. Check the exchange log.",true)
		"contact_crew_hold": report("A crew decision needs your attention before time can advance.",true)
		"no_active_carrier","wrong_contact_host","wrong_contact_body": report("No local carrier for this target. Return to the survey.",true)
		"transmission_primer_required": report("Decode the primer before sending.",true)
		_: report("Order unconfirmed · " + reason.replace("_"," "),true)
