extends SceneTree
## Live ship, normal game input, no remote services. Run separate processes for
## each seed to give each flight an independent sidecar and a clean title screen.
class Launcher extends "res://main.gd":
	func _ready() -> void: pass

const ALPHA := "CNS5:3627"
const PROXIMA := "Gaia DR3 5853498713190525696"
var demo: Node
var helm: GalaxyMap
var sim: SimBridge
var deck: VoyageEventDeck
var checks := 0
var failures := 0
var output := ""
var flight := "quiet"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL "+flight+" "+label)
	return ok

func finish() -> void:
	if sim != null:
		print("End of ",flight," · ", sim.last_error," ",sim.last_refused," · ",sim.world.get("clock",{}))
		sim.stop()
	print("arrival-flight: %d passed, %d failures" % [checks-failures, failures])
	quit(1 if failures else 0)

func settle(n := 4) -> void:
	for i in n:
		await process_frame

func capture(stage: String) -> void:
	await settle()
	if output.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(output.path_join(flight+"-"+stage+".png")) == OK, "capture "+stage)

func acknowledgement() -> bool:
	var start := Time.get_ticks_msec()
	var frames := 0
	while sim.contact_order_pending and Time.get_ticks_msec()-start < 32000:
		frames += 1
		await process_frame
	var elapsed := Time.get_ticks_msec()-start
	print("Acknowledgement ",elapsed," ms · ",frames," frames")
	return check(not sim.contact_order_pending and sim.last_error.is_empty() and (elapsed<250 or frames>1),"responsive during contact order")

func key(code: Key, down: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.keycode = code
	k.pressed = down
	if demo.navigation_window.visible:
		demo.navigation_window.window_input.emit(k)
		helm._input(k)
	else:
		root.push_input(k,true)

func tap(code: Key) -> void:
	key(code,true)
	await process_frame
	key(code,false)
	await settle()

func click(button: Button) -> bool:
	if not check(button != null and button.is_visible_in_tree() and not button.disabled, "action visible and enabled"):
		return false
	var win := button.get_window()
	var rect := button.get_global_rect()
	if not check(win.get_visible_rect().encloses(rect),"%s %s inside %s" % [button.name,rect,win.get_visible_rect()]):
		return false
	var p := button.get_global_transform_with_canvas()*(button.size/2)
	if win != root:
		p = Vector2(win.position) + p*win.content_scale_factor
	var at := root.get_stretch_transform()*p
	var down_count := button.get_meta("flight_test_clicks",0) as int
	button.pressed.connect(func(): button.set_meta("flight_test_clicks",down_count+1),CONNECT_ONE_SHOT)
	var hovered := ""
	for down in [null,true,false]:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		Input.parse_input_event(move)
		if down != null:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			mouse.position = at
			mouse.global_position = at
			mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			Input.parse_input_event(mouse)
		await settle(2)
		if down == null and win.gui_get_hovered_control() != null:
			hovered = str(win.gui_get_hovered_control().get_path())
	await settle()
	if is_instance_valid(button) and button.get_meta("flight_test_clicks",0) == down_count:
		return check(false,"missed %s at %s, hover %s" % [button.name,p,hovered])
	return true

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--arrival-case="): flight = arg.get_slice("=",1)
	output = OS.get_environment("ARRIVAL_CAPTURE_DIR")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
	Engine.max_fps = 60
	root.size = Vector2i(1401,757)
	var launcher := Launcher.new()
	launcher.set_process(false)
	root.add_child(launcher)
	var seed := 1170324 if flight == "radio" else (424242 if flight == "bio" else 424246)
	var rehearsal := OS.get_cmdline_user_args().has("--from-orbit")
	if rehearsal:
		var problem: String = await preload("res://demos/orbit_review.gd").new().start(launcher,flight)
		if not check(problem.is_empty(),"live rehearsal start " + problem): finish(); return
	else:
		launcher._start_current_ship(true, {"from_menu":true,"opening_mode":"direct","seed":seed,"ai":false,"size":root.size,"sound":false})
	demo = current_scene
	demo.frame_check.upload_enabled = false
	var ready: Dictionary = await ShipReviewReadiness.wait(demo,70000)
	if not check(ready.ok and demo.ready_ok and demo.journey_sim != null,"normal live installation"): finish(); return
	helm = demo.journey_map
	sim = demo.journey_sim
	deck = demo.consoles.voyage_event_deck
	sim.record_sent = true
	if not check(sim.last_seed == seed and sim.hello_reply.proto.minor == 23 and demo.ai_session == null and demo.consoles._event_deck_enabled,"session identity"): finish(); return
	print("Flight ",flight," · seed ",seed," · reach ",sim.reach.get("meta",{}).get("registry_loaded",false))
	await settle(30)
	var destination := ALPHA if flight == "quiet" else PROXIMA
	if rehearsal:
		if not check(helm.journey_state()=="arrived" and sim.civic.contact.exchanges.is_empty(),"review starts at a fresh decision"): finish(); return
		await at_orbit(destination)
		return
	await tap(KEY_M)
	if not check(demo.navigation_window.visible and helm.mode == "helm","chart open"): finish(); return
	if destination != ALPHA:
		if not check(helm.select_by_id(destination),"select Proxima"): finish(); return
		var limit := Time.get_ticks_msec()+10000
		while helm.field_value(sim.world,"journey.plan.target.id") != destination and Time.get_ticks_msec() < limit: await process_frame
	await settle(25)
	await tap(KEY_ENTER)
	if not check(helm.dialog.visible and helm.field_value(sim.world,"journey.plan.target.id") == destination,"right review"): finish(); return
	key(KEY_SPACE,true)
	var deadline := Time.get_ticks_msec()+12000
	while not demo.live_journey and Time.get_ticks_msec() < deadline: await process_frame
	key(KEY_SPACE,false)
	if not check(demo.live_journey and helm.journey_state() == "committed","depart on hold only"): finish(); return
	if demo.navigation_window.visible: demo.consoles.leave()
	demo.set_strategy_pace(4.0)
	print("Depart ",sim.world.journey.plan.target.id)
	var quick := OS.get_cmdline_user_args().has("--short-crossing")
	var approach: String = {"quiet":"crew","bio":"contact","radio":"navigation"}[flight]
	var station_checked := false
	deadline = Time.get_ticks_msec()+320000
	while demo.live_journey and sim.last_error.is_empty() and Time.get_ticks_msec() < deadline:
		if not sim.crew.get("holds",[]).is_empty():
			if not await answer_crew(sim.crew.holds[0]): finish(); return
		if demo.is_time_paused():
			printerr("Unexpected stop ",deck.get_active_event().get("template_id","")," crew holds ",sim.crew.get("holds",[]))
			break
		if not station_checked and float(sim.world.clock.tau) > 0.53:
			await tap({"contact":KEY_X,"crew":KEY_C,"navigation":KEY_M}[approach])
			station_checked = check(demo.consoles.focused == approach,"station open on approach " + approach)
			if not station_checked: finish(); return
		# Fast diagnostic only. Acceptance still flies every paced heartbeat.
		if quick and helm.journey_state() == "committed" and sim.drain():
			if not check(sim.send([],0.035),"advance part of this crossing"): finish(); return
			demo.journey_tick()
		await process_frame
	if not check(station_checked,"approached with " + approach + " open"): finish(); return
	await at_orbit(destination)

func at_orbit(destination: String) -> void:
	await settle(20)
	await capture("arrival")
	var arrival := deck.get_active_event()
	print("Orbit ",helm.journey_state()," / ",arrival.get("title","")," / ",arrival.get("summary","")," / ",sim.civic.get("contact",{}).get("orbital_survey",[]))
	if not check(helm.journey_state() == "arrived" and not demo.live_journey and sim.last_error.is_empty(),"arrive at rest"): finish(); return
	if not check(deck.is_card_open() and demo.is_time_paused() and arrival.get("template_id") == "disc_orbital_arrival" and arrival.get("star_id") == destination,"arrival decision pauses once"): finish(); return
	if not check(brief_accessible() and demo.consoles.focused.is_empty() and not demo.navigation_window.visible,"both arrival orders unobstructed"): finish(); return
	if flight == "quiet" and not await station_inboxes(destination): finish(); return
	if flight == "bio":
		if not await click(deck.find_child("ChoiceButton_rest_and_harvest_first",true,false)): finish(); return
		if not check(demo.consoles.focused == "town" and not demo.is_time_paused(),"rest opens the Commons"): finish(); return
		await tap(KEY_X)
	elif not await click(deck.find_child("ChoiceButton_begin_orbital_survey",true,false)): finish(); return
	await capture("survey")
	var cc: ContactConsole = demo.consoles.contact_console
	if not check(cc != null and cc.is_visible_in_tree() and cc.flight != null and not demo.is_time_paused(),"survey from dispatch"): finish(); return
	var panel = cc.flight
	print("Survey ",panel.headline.text," / ",panel.kicker.text," / ",panel.get_global_rect()," / ",panel.detail.text)
	check(cc.target_star_id == destination and not cc.deck_panel.visible and not cc.hindsight_panel.visible,"only live survey")
	check(root.get_visible_rect().encloses(panel.get_global_rect()),"compact panel")
	if flight == "radio":
		await contact(panel)
	else:
		check(not panel.send_button.visible and not panel.decode_button.visible,"no invented transmission")
		if flight == "quiet":
			check(panel.place.get("regime") == "gas_giant" and panel.place.get("planet_id") == "acen-a-b","correct giant")
		else:
			check(panel.place.get("evidence_kind") == "bio" and panel.headline.text == "Possible biosignature" and panel.detail.text.contains("possible biosignature"),"biology is a clue")
		if not await click(panel.inspect_button): finish(); return
		await capture("inspector")
		if not check(demo.body_closeup_open() and demo.body_closeup_inspector.current_spec.id == panel.place.planet_id,"same inspection"): finish(); return
		check(root.get_visible_rect().encloses(demo.body_closeup_inspector.get_global_rect()) and not cc.visible,"full inspector with no survey underneath")
		if flight == "quiet" and DisplayServer.get_name() != "headless":
			var disc := demo.body_closeup_inspector.closeup_viewport.get_texture().get_image() as Image
			var bright := 0
			for y in range(0,disc.get_height(),2):
				for x in range(0,disc.get_width(),2):
					if absi(x-disc.get_width()/2)>disc.get_height()*0.32 and disc.get_pixel(x,y).r > 0.15:
						bright += 1
			check(bright>30,"ring pixels outside the globe")
		await click(demo.body_closeup_inspector.day_side_button)
		await capture("day")
		await tap(KEY_ESCAPE)
		check(not demo.body_closeup_open() and cc.visible,"return to survey")
	if failures == 0 and not OS.get_cmdline_user_args().has("--leave-before-reply"):
		await next_course(panel,destination)
	finish()

func station_inboxes(destination: String) -> bool:
	for station in ["crew","navigation","comms","town","archive","contact"]:
		await tap(KEY_ESCAPE)
		if not check(not deck.is_card_open(),"defer before " + station): return false
		if not check(demo.consoles.open_strategy_station(station),"open " + station): return false
		await settle()
		await tap(KEY_F6)
		await settle()
		if not check(demo.consoles.focused.is_empty() and not demo.navigation_window.visible and brief_accessible() and demo.is_time_paused()
				and deck.get_active_event().get("star_id") == destination,"F6 reopens the deferred order from " + station): return false
	return check(deck.get_event_log().filter(func(ev):return ev.get("template_id")=="disc_orbital_arrival").size()==1,"reopening cannot duplicate the arrival")

func brief_accessible() -> bool:
	var c: ShipConsoles = demo.consoles
	if not c.orbital_brief_open() or c.mini_star_map.visible or c.resource_top_bar.visible or c.strategy_dock.visible or demo.ship_hud.column.visible:
		return false
	for node in deck.find_children("ChoiceButton_*","Button",true,false):
		if not node.is_visible_in_tree() or not root.get_visible_rect().encloses(node.get_global_rect()): return false
	return root.get_visible_rect().encloses(deck._card_panel.get_global_rect())

func answer_crew(hold: Dictionary) -> bool:
	var stations: ShipConsoles = demo.consoles
	var from_survey := stations.focused == "contact"
	if from_survey:
		if not await click(stations.contact_console.flight.hold_button): return false
	else:
		stations.open_strategy_station("crew")
	await settle()
	var crew: CrewConsole = stations.crew_console
	if not check(crew != null and stations.focused == "crew","crew station"): return false
	if from_survey:
		if not check(crew.call_id == hold.actor,"survey points at the right person"): return false
	else:
		crew.press("call:"+str(hold.actor))
	print("Crew hold ",hold.name," · ",hold.line)
	await capture("watch")
	if hold.rule == "stand_down":
		var member := CrewConsoleModel.member(sim.crew, str(hold.actor))
		var order := "standdown:" + str(member.get("stand_down", hold.detail)) + ":true"
		crew.press(order)
		crew.press(order)
		await settle(12)
	var resume := "resume:"+str(hold.id)
	crew.press(resume)
	crew.press(resume)
	await settle(12)
	stations.leave()
	var limit := Time.get_ticks_msec()+6000
	while sim.crew.get("holds",[]).any(func(h):return h.id == hold.id) and Time.get_ticks_msec() < limit: await process_frame
	if from_survey:
		await tap(KEY_X)
		if not check(stations.focused == "contact","return to Contact via X"):return false
	return check(not sim.crew.get("holds",[]).any(func(h):return h.id == hold.id),"resolve "+str(hold.id))

func leave_before_reply(panel: Control) -> bool:
	if not await click(panel.chart_button):return false
	if not check(helm.select_by_id(ALPHA),"plot Alpha before receiving the reply"):return false
	var deadline := Time.get_ticks_msec()+12000
	while helm.field_value(sim.world,"journey.plan.target.id") != ALPHA and Time.get_ticks_msec() < deadline:
		await process_frame
	await settle(20)
	await tap(KEY_ENTER)
	if not check(helm.dialog.visible and helm.field_value(sim.world,"journey.plan.target.id") == ALPHA,"right onward route"):return false
	key(KEY_SPACE,true)
	deadline = Time.get_ticks_msec()+12000
	while not demo.live_journey and Time.get_ticks_msec()<deadline:await process_frame
	key(KEY_SPACE,false)
	if demo.navigation_window.visible: demo.consoles.leave()
	deadline = Time.get_ticks_msec()+90000
	while demo.live_journey and not demo.is_time_paused() and Time.get_ticks_msec()<deadline:
		await process_frame
	await settle(20)
	return check(demo.live_journey and demo.is_time_paused() and sim.civic.contact.exchanges[0].status=="received","reply catches the ship before Alpha")

func contact(panel: Control) -> void:
	while panel.hold_button.visible and not sim.crew.get("holds",[]).is_empty():
		if not await answer_crew(sim.crew.holds[0]): return
	if not check(panel.decode_button.visible and not panel.send_button.visible,"carrier arrives undecoded"): return
	var before := float(sim.world.clock.tau)
	if not await click(panel.decode_button): return
	if not await acknowledgement(): return
	await capture("compose")
	print("Decode ",before," -> ",sim.world.clock.tau," / ",panel.headline.text," / ",panel.feedback.text," / ",sim.crew.get("holds",[]))
	if not check(panel.send_button.visible and float(sim.world.clock.tau)>before+0.16,"real decode shift opens the channel"): return
	if not await click(panel.send_button): return
	panel.send_button.pressed.emit()
	if not await acknowledgement(): return
	await capture("receipt")
	var receipts: Array = sim.civic.contact.exchanges
	if not check(receipts.size()==1 and receipts[0].status=="pending" and receipts[0].speaker_id=="voice_nadia_voronova" and receipts[0].payload_ids==["efficiency_blueprint"],"one pending order for the actual speaker"): return
	var sent := 0
	for tick: Dictionary in sim.sent_log:
		for intent: Dictionary in tick.intents:
			if intent.get("action") == "compose_send": sent += 1
	check(sent == 1 and not panel.send_button.visible,"no extra wire send")
	while panel.hold_button.visible and not sim.crew.get("holds",[]).is_empty():
		if not await answer_crew(sim.crew.holds[0]): return
	var moving := OS.get_cmdline_user_args().has("--leave-before-reply")
	if moving:
		if not await leave_before_reply(panel): return
	else:
		# Visit Crew while the previous station is still waiting for its order.
		panel.wait_button.pressed.connect(func():demo.consoles.open_strategy_station("crew"),CONNECT_ONE_SHOT)
		if not await click(panel.wait_button):return
		if not await acknowledgement(): return
	await capture("reply")
	var reaction := deck.get_active_event()
	print("First response ",reaction.get("title","")," / ",reaction.get("summary",""))
	if not check(deck.is_card_open() and demo.is_time_paused() and reaction.get("template_id") == "first_contact_reply" and deck.get_event_log().filter(func(r): return r.get("template_id") == "first_contact_reply").size()==1,"one paused response"):return
	if not check(brief_accessible(),"reply actions unobstructed"): return
	if not await click(deck.find_child("ChoiceButton_read_exchange",true,false)):return
	await capture("review")
	if not check(panel.is_visible_in_tree() and not demo.is_time_paused() and panel.headline.text.contains("First contact") and panel.detail.text.contains("Deflector"),"reopen the actual receipt"):return
	if moving:
		check(panel.headline.text.contains("Proxima Centauri b") and not panel.send_button.visible and not panel.write_button.visible,"the reply is from Proxima with no new local channel")
	check(demo.consoles.spire_prologue.has_unfabricated_blueprint and demo.consoles.town_council.blueprints.any(func(bp): return bp.id == "bp_magnetic_dust_deflector" and bp.discovered),"reply in Town fabrication bay")
	var count := int(sim.civic.contact.sol_beams_sent)
	if not await click(panel.beam_button):return
	panel.beam_button.pressed.emit()
	if not await acknowledgement():return
	await capture("earth")
	check(not panel.beam_button.visible and panel.detail.text.contains("Arrival at Earth") and sim.civic.contact.sol_beams_sent == count+1,"beam the actual plan once with arrival year")

func next_course(panel: Control,previous: String) -> void:
	if not await click(panel.chart_button):return
	var candidates: Array = FinderOverlay.section_of(helm._last_view).get("candidates",[])
	if not check(demo.navigation_window.visible and not candidates.is_empty(),"chart after survey"):return
	for idx in candidates.size():
		var c: Dictionary = candidates[idx]
		if c.get("host") == previous or helm.index_of(str(c.get("host",""))) < 0: continue
		helm._on_finder_candidate_picked(idx,c)
		await settle(24)
		await capture("reason")
		if not await click(helm.reason_plot_button):return
		await settle(24)
		await capture("course")
		check(helm.dialog.visible and not demo.live_journey and helm.field_value(sim.world,"journey.plan.target.id")==c.host,"new review, exact host, no auto-departure")
		return
	check(false,"no routable local catalogue candidate")
