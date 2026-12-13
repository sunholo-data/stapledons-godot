extends SceneTree
## Use a standard free-navigation voyage. No injected signal, reply, crew or reward.
## Save only the views needed by the console. The bridge test compares this output.
const SEED := 1170324
const HOST := "Gaia DR3 5853498713190525696"
const BODY := "proxima-b"
const SPEAKER := "voice_nadia_voronova"
const FIXTURE := "res://tests/fixtures/contact_reply/proxima.ndjson"
const LEG := {"cruise_phi":2.64665241236225,"k":"plan",
	"star":{"name":"Proxima Centauri","teff":2904.7784,"v":11.0230246},
	"target":{"id":HOST,"index":0,"pos":{"x":2.944214,"y":-3.056768,"z":-0.142107}}}

var sim := SimBridge.new()
var checks := 0
var failures := 0
var frames := PackedStringArray()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label, " ", sim.last_error, " ", sim.last_refused)
	return ok

func start_leg() -> bool:
	sim.want_minor = SimBridge.SESSION_MINOR
	if not check(sim.start() and sim.hello_reply.proto.minor == 23, "live 2.23 session"):
		return false
	if not check(sim.new_game(SEED,"free_nav",false,{},"","consent"), "normal seeded start"):
		return false
	if not check(sim.send([LEG],0.0) and sim.last_refused.is_empty(), "plan from Sol"):
		return false
	if not check(sim.send([{"k":"commit","plan_id":1}],1.0) and sim.last_refused.is_empty(), "arrive at Proxima"):
		return false
	return check(contact().get("carrier_host_id") == HOST and contact().get("carrier_body_id") == BODY, "local receiver identifies the source")

func contact() -> Dictionary:
	return sim.civic.get("contact",{})

func record(stage: String) -> void:
	var c := contact()
	var frame := {"stage":stage,"contact":c,"clock":sim.world.clock}
	if stage == "arrival":
		frame["voices"] = sim.civic.town.voices
		frame["worlds"] = {"system":sim.world.worlds.system}
	frames.append(JSON.stringify(frame))

func send_ok(order: Dictionary, dtau := 0.0) -> bool:
	return check(sim.send([order],dtau) and sim.last_refused.is_empty(), order.action)

func refusals(_op: Dictionary) -> void:
	pass

func replay(_op: Dictionary) -> void:
	pass

func play() -> void:
	if not start_leg():
		return
	record("arrival")
	var decode := SimBridge.civic_contact_action_intent(HOST,"decode","deep")
	if not send_ok(decode,contact().get("decode_dtau",0.0)):
		return
	record("decoded")
	if not check(contact().active_target_decoding.translation_confidence >= 65.0,"crew opens the channel"):
		return
	var order := SimBridge.compose_contact_intent(HOST,BODY,"tx1","efficiency_blueprint",SPEAKER,false)
	refusals(order)
	if not send_ok(order):
		return
	record("sent")
	if not check(contact().exchanges.size() == 1,"one receipt"):
		return
	var receipt: Dictionary = contact().exchanges[0]
	check(receipt.status == "pending" and receipt.event_json == "" and receipt.outcome == "" and receipt.blueprint_id == "" and receipt.trust_delta == 0.0,"no privileged reply before arrival")
	check(receipt.payload_ids == ["efficiency_blueprint"] and receipt.speaker_id == SPEAKER and receipt.body_id == BODY and receipt.reply_delay_seconds > 0.0,"only the reviewed payload and speaker went out")
	check(contact().known_hosts.is_empty(), "sending does not create an ally")
	replay(order)
	if not send_ok(SimBridge.civic_contact_action_intent(HOST,"wait_for_reply","tx1")):
		return
	record("reply")
	var reply: Dictionary = contact().exchanges[0]
	check(reply.first_contact and reply.status == "received" and sim.world.clock.t >= reply.reply_arrive_galaxy_yr, "only announce first contact after delivery")
	check(contact().known_hosts.size() == 1 and is_equal_approx(contact().known_hosts[0].trust, 0.5 + float(reply.trust_delta)), "trust once")
	check(reply.blueprint_id != "" and sim.civic.town.blueprints.discovered.count(reply.blueprint_id) == 1, "one reward")
	var dispatch: Variant = JSON.parse_string(reply.event_json)
	check(dispatch is Dictionary and dispatch.template_id == "first_contact_reply" and dispatch.reactions.size() > 0, "dispatch with a crew reaction")

func run() -> void:
	play()
	sim.stop()
	if failures == 0:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIXTURE.get_base_dir()))
		var f := FileAccess.open(FIXTURE, FileAccess.WRITE)
		if check(f != null, "fixture writable"):
			f.store_line("\n".join(frames))
			f.close()
	print("contact-reply-fixture: %d passed, %d failures" % [checks-failures, failures])
	quit(1 if failures else 0)
