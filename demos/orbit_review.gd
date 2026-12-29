extends RefCounted
## A disposable, offline flight for playtesting the next decision. The only
## inputs are a seed and an ordinary course. The findings below are assertions.
## No save, generated art, synthetic world, consent order or contact order.
const CASES := {
	"quiet":{"seed":424246,"host":"CNS5:3627","finding":"planet","body":"acen-a-b"},
	"bio":{"seed":424242,"host":"Gaia DR3 5853498713190525696","finding":"bio","body":"proxima-b"},
	"radio":{"seed":1170324,"host":"Gaia DR3 5853498713190525696","finding":"carrier","body":"proxima-b"},
}

func start(launcher: Node, which: String) -> String:
	if not CASES.has(which):
		return "choose --review-orbit=quiet, bio or radio"
	var preset: Dictionary = CASES[which]
	var tree := launcher.get_tree()
	await launcher._start_current_ship(true, {"from_menu":true,"opening_mode":"direct",
		"seed":preset.seed,"ai":false,"review_keep_launcher":true})
	var ship := tree.current_scene
	if ship == launcher or not ship.ready_ok or ship.journey_sim == null or ship.ai_session != null:
		return "offline ship failed to start"
	ship.frame_check.upload_enabled = false
	ship.journey_auto_tick = false
	var sim: SimBridge = ship.journey_sim
	var chart: GalaxyMap = ship.journey_map
	ship.show_loading_banner("Orbit review   ·   Flying from Sol with seed %d" % preset.seed)
	await tree.process_frame
	sim.pipelined = false
	chart.set_mode("helm",false)
	if not chart.select_by_id(preset.host) or not ship.journey_tick():
		return "cannot plot review course"
	var plan: Dictionary = sim.world.journey.get("plan",{})
	if plan.get("target",{}).get("id") != preset.host or not chart.open_commit_dialog():
		return "incorrect review target"
	if not chart.hold_commit(GalaxyMap.HOLD_S) or not ship.journey_tick() or not ship.live_journey:
		return "course refused"
	# Let the existing arrival observer see the departure. The sim can advance
	# one leg in a single input. Use its planned duration, never a guessed year.
	await tree.process_frame
	await tree.process_frame
	# The initial jump can cover hundreds of days of crew activity. Keep
	# drawing during this one longer request, with no controller racing it.
	var previous_mode := ship.process_mode
	ship.process_mode = Node.PROCESS_MODE_DISABLED
	sim.pipelined = true
	var result := SimBridge.DRAIN_LATE if sim.send([],float(plan.ship_years),true) else SimBridge.DRAIN_FAIL
	while result == SimBridge.DRAIN_LATE:
		await tree.process_frame
		result = sim._poll_inflight(60000)
	sim.pipelined = false
	ship.process_mode = previous_mode
	if result != SimBridge.DRAIN_OK or not ship.journey_tick():
		return "crossing failed " + sim.last_error
	ship.journey_auto_tick = true
	ship.hide_loading_banner()
	for i in 12:
		await tree.process_frame
		if ship.consoles.orbital_brief_open():
			break
	if not ship.consoles.orbital_brief_open() or not ship.is_time_paused() or chart.journey_state() != "arrived":
		return "no paused arrival"
	var place: Dictionary = ship.consoles.contact_console.flight.place
	if place.get("star_id") != preset.host or place.get("planet_id") != preset.body or place.get("evidence_kind") != preset.finding:
		return "observation changed for %s" % which
	if not sim.civic.contact.exchanges.is_empty():
		return "expected no prior exchange"
	tree.root.title = "Stapledon's Voyage   ·   Orbit review   ·   %s   ·   Seed %d" % [which,preset.seed]
	print("review-orbit: ready %s %s %s seed %d" % [which,preset.body,preset.finding,preset.seed])
	return ""
