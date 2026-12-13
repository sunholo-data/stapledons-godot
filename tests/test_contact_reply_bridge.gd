extends "res://tools/contact_reply_fixture.gd"
## Exercise hostile or stale UI states through the same bridge as the game.

func refuse(order: Dictionary, why: String) -> void:
	var before := [contact().exchanges.duplicate(true), contact().known_hosts.duplicate(true), contact().transmission_seq, sim.civic.town.blueprints.discovered.duplicate()]
	check(sim.send([order],0.0) and sim.last_refused.size() == 1 and sim.last_refused[0].reason == "civic:" + why,"refuse " + why)
	check(before == [contact().exchanges, contact().known_hosts, contact().transmission_seq, sim.civic.town.blueprints.discovered], "refused order has no effects")

func refusals(op: Dictionary) -> void:
	var missing := op.duplicate()
	missing.erase("tx_id")
	refuse(missing,"transmission_missing_tx_id")
	missing = op.duplicate()
	missing.erase("payload_ids")
	refuse(missing,"transmission_missing_payload")
	for ids: Array in [[], ["unknown"], ["efficiency_blueprint","star_map"]]:
		refuse(op.merged({"payload_ids":ids},true),"transmission_missing_payload")
	refuse(op.merged({"speaker_id":"not_crew"},true),"transmission_invalid_speaker")
	refuse(op.merged({"host_id":"CNS5:3627"},true),"wrong_contact_host")

func replay(op: Dictionary) -> void:
	refuse(op,"transmission_already_resolved")
	refuse(op.merged({"tx_id":"tx2"},true),"transmission_pending")
	refuse(SimBridge.civic_contact_action_intent(HOST,"beam_exchange","tx1"),"research_unavailable")

## The live bridge must keep the player order separate from the next tick.
func poll_order(op: Dictionary) -> bool:
	var start := int(sim.world.tick)
	if not check(sim.begin_contact_order(op,0.0), "accept a single asynchronous order"):
		return false
	check(sim.contact_order_pending and sim.in_flight() and not sim.begin_contact_order(op,0.0), "second click cannot write another order")
	check(sim.drain_tick() == SimBridge.DRAIN_LATE and not sim.drain(), "heartbeat cannot steal the order's reply")
	var result := SimBridge.DRAIN_LATE
	while result == SimBridge.DRAIN_LATE:
		await process_frame
		result = sim.poll_contact_order()
	return check(result == SimBridge.DRAIN_OK and int(sim.world.tick) == start+1 and not sim.contact_order_pending and not sim.in_flight(), "one tick applied and polling stopped")

func run() -> void:
	play()
	if failures == 0:
		refuse(SimBridge.civic_contact_action_intent(HOST,"wait_for_reply","tx1"),"transmission_not_pending")
		refuse(SimBridge.compose_contact_intent(HOST,BODY,"tx1","efficiency_blueprint",SPEAKER,false),"transmission_already_resolved")
		check(FileAccess.get_file_as_string(FIXTURE).strip_edges() == "\n".join(frames), "recorded contact panels equal real sim output")
		var beam := SimBridge.civic_contact_action_intent(HOST,"beam_exchange","tx1")
		var before := int(contact().sol_beams_sent)
		var readiness := float(contact().earth_salvation_readiness)
		refuse(beam.merged({"arg":"tx9"},true),"research_unavailable")
		refuse(SimBridge.civic_contact_action_intent("CNS5:3627","beam_exchange","tx1"),"research_unavailable")
		check(not sim.begin_contact_order(LEG,0.0) and sim.poll_contact_order()==SimBridge.DRAIN_FAIL,"only a contact order can start the poll")
		sim.queue([beam])
		if await poll_order(beam):
			check(sim.queued == [beam] and sim.last_refused.is_empty(), "queued work remains separate from the accepted report")
			var queue: Array = contact().pending_sol_beams
			var reports: Array = contact().get("research_reports",[])
			check(contact().sol_beams_sent == before+1 and not queue.is_empty() and queue.back().arrive_sol_yr > sim.world.clock.t+4.0 and reports.size()==1 and reports.front().arrive_sol_yr == queue.back().arrive_sol_yr and reports.front().blueprint_id == contact().exchanges.front().blueprint_id,"one light-speed report with the actual arrival year")
			check(sim.send([],0.0) and sim.queued_refused().size() == 1 and sim.caller_refused().is_empty() and sim.queued.is_empty(), "queued duplicate refused on the next heartbeat")
			if await poll_order(beam):
				var refused := sim.caller_refused()
				check(refused.size()==1 and refused.front().reason=="civic:research_already_sent", "surface the refusal of an asynchronous order")
			refuse(beam,"research_already_sent")
			check(contact().sol_beams_sent == before+1 and contact().earth_salvation_readiness == readiness,"no duplicate report or instant Earth benefit")
	sim.stop()
	print("contact-reply-bridge: %d passed, %d failures" % [checks-failures, failures])
	quit(1 if failures else 0)
