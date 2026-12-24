class_name SimBridge
extends RefCounted
## Runs the AILANG simulation as a child process and talks protocol v2 NDJSON
## over its stdin/stdout (design m2-journey-core §M2.1): `hello`, then
## `new_game`, then one `input` line in and one `state` line out per tick.
## The world state lives in AILANG; Godot sends intents and mirrors the state
## by applying each reply's change-set to `world`.

const SIM_FILE := "sim/ship.ail"
const PROTO_MAJOR := 2
## 2.1 (AI.3): the sim's `ai` section and AI events; AiRelay reads them (AI.7).
const PROTO_MINOR := 1
## 2.3 (M5.1b): the `system` section (the star, planets and moons as seen from
## the ship). Asked for by setting `want_minor = SYSTEM_MINOR` before hello().
const SYSTEM_MINOR := 3
## 2.4 (M5.5a): body targets. Plans to a planet or moon (body_plan()); a body
## plan's journey.plan carries target_kind, intercept and pass or hold
## (parse_plan_nav()). Asked for by setting `want_minor = NAV_MINOR`.
const NAV_MINOR := 4
## 2.5: exact recorded journey departure for map route framing.
const DEPARTURE_MINOR := 5
## 2.6 (M3.4b): the black-hole mode. new_game(seed, "sgr_a", diag, {"bh_mass_msun": m,
## "bh_r": r}) (both optional: Sgr A*, 10^6 r_s); the intents gr_approach(),
## {"k": "gr_hover"}, {"k": "gr_orbit"} and {"k": "gr_ring"} (the first ring star);
## the `gr` section (parse_gr(), kept in `gr`) and `archive` events. Asked for by
## setting `want_minor = GR_MINOR`.
const GR_MINOR := 6
## 2.7 (D-54/D-58): a star plan may carry its catalogue row {"star": {name, v, teff}}; the
## system section adds inferred finite stars and each Sol body's sync_orbit.
const STOPS_MINOR := 7
## Protocol 2.8 (R1-ISM-DUST): new games fly the measured interstellar medium (lism-1): ship.ism
## names the medium and carries the dust impacts; journey.plan the media crossed and the hold limit.
const ISM_MINOR := 8
## Protocol 2.9 (R2-CREW): the crew. new_game(..., crew = "consent" | "orders") brings the synced
## crew aboard; crew_intent(kind, line) builds the six crew intents (crew_offer, crew_ask,
## crew_start, crew_relief, crew_cancel, crew_reply, crew_policy), each carrying one crew_core command; a
## refusal reason starts "crew:". The `crew` section (parse_crew(), kept in `crew`) arrives in the
## full state and whenever it changes. Asked for by setting `want_minor = CREW_MINOR`.
const CREW_MINOR := 9
## Protocol 2.10 (R2-INTERLUDE I1): the chunked crossing. While a journey is committed each state
## carries `cruise` {next_stop_years, stop_kind, digest} (parse_cruise(), kept in world.cruise): a cruise
## interlude steps exactly next_stop_years (a monthly crew check-in, the 365-day cap or the braking
## boundary), so a crew hold ends its chunk. Asked for by setting `want_minor = INTERLUDE_MINOR`.
const INTERLUDE_MINOR := 10
## Protocol 2.11 (R2-CREW-CONSOLE-V2 V1): the Crew console. Each crew member carries `work_state` (the
## sim names whose move it is: held, relief_asked, concern, declined, deferred, asked, agreed, offered,
## resting, working, done, stopped, free) and working work its start `terms`; crew_start may carry
## "as" (consent | orders) and crew_offer "start" (on_accept | now), envelope fields beside the line
## (crew_intent's `envelope`).
const CONSOLE_MINOR := 11
## Protocol 2.12 (R2-HOME-TIERS, ledger D-86): the crossing review's home time in sixteen tiers
## (cruise.digest.time.tier 0-15, tier_count 16) and the voyage's picture variant (time.variant).
const HOME_TIERS_MINOR := 12
## Protocol 2.13 (R2-STAR-SURFACES, ledger D-105): each finite star in the system section carries
## `surface` (its limb-darkening law, convection cells, spots at the emission time, provenance), which
## SystemView draws through StarSurface. The game's sessions ask for 2.16 (EARTH_MINOR), which includes it.
const SURFACE_MINOR := 13
## Protocol 2.14 (R2-SIMILAR-S0 S0.2): `similar` on new_game only, stored as sent by parse_similar(). Asked for
## by setting `want_minor = SIMILAR_MINOR`; a tick never carries it.
const SIMILAR_MINOR := 14
## Protocol 2.15 (ledger D-113): `archive` {memory_health}, the Archive's hidden Memory Health (0..100;
## sim/archive_health.ail), in full states and whenever it changes. Not shown to the player; the sound
## director's spire degradation layer follows it. Minor 14 is SIMILAR_MINOR (R2-SIMILAR-S0).
const ARCHIVE_MINOR := 15
## Protocol 2.16 (R3-EARTH-LINK, design r3/earth-link.md): `earth`, Earth's link (the Earth rate, the
## newest Earth light and its age, in_beam, Earth's beams, stale beams, plans in flight, the link window
## and a planned leg's preview; sim/earth_link.ail), in full states and whenever it changes. The comms
## station reads it (EL3), and the game's sessions (the ship, the map, the loading jump's prefetch) ask for it.
const EARTH_MINOR := 16
## Protocol 2.17 (R3-WORLDS): catalogue hosts and public physical planet fields.
const WORLDS_MINOR := 17
## Protocol 2.18 (R3-COMMS-V2 CV1, design r3/comms-station-v2.md §D1.2): `earth_log`, the received-frame
## log (every Earth week that has reached the ship: one record per ship day, with its send and arrival
## events and the newest week's feed), in full states; a tick that changed the open record carries it
## alone as `earth_log_tail`, which take_earth_log_tail() files by from_frame. Storage only, no arithmetic.
## Also `course` {ship_years_left} and the read-only `earth_weeks` intent.
const EARTH_LOG_MINOR := 18
## Protocol 2.19 (R3-REASONS RT2b/RT4): `evidence`, the destination finder's observations, posterior
## beliefs, arrival predictions, time-first leg costs, belief-weighted offers and ship needs.
const EVIDENCE_MINOR := 19
## Protocol 2.20 (R3-REACH RE1c): `reach.meta`, 100 pc measured hosts from the reach registry,
## star plan-by-id intent & echo, and `beyond_surveyed_medium` / `probable_binary` plan fields.
const REACH_MINOR := 20
## Protocol 2.21 (W10-3, R3-INNER-OUTER-PLAY IO3): live sidecar unification (`civic` section:
## town governance, blueprint fabrication, two-way Earth R&D beam, galactic contact network, and
## beat-coupled voyage events) plus additive `civic_*` intents, delta-memoized.
const CIVIC_MINOR := 21
## 2.22 is reserved. The 2.23 live receiver and transmission receipts use
## the Wave 16 civic protocol. Older replays keep their negotiated behaviour.
const CHARTER_MINOR := 23
## 7al: the protocol minor the game's three sessions ask: the map (main.gd _run_map), the ship
## (demos/ship_geometry_demo.gd _create_navigation) and the loading jump's prefetch (ui/loading_jump.gd _work_sim).
## A bump the game adopts moves this line; the session-minor guard and the four test comparisons follow it.
## Keep it equal to a protocol minor above (the guard checks this).
const SESSION_MINOR := 23
const WORK_STATES := ["held", "stand_down_asked", "relief_asked", "concern", "declined", "deferred", "asked", "agreed", "offered", "resting", "working", "done", "stopped", "free"]
const STOP_KINDS := ["braking", "check_in", "chunk"]
const CREW_INTENTS := ["crew_offer", "crew_ask", "crew_start", "crew_relief", "crew_cancel", "crew_reply", "crew_policy", "crew_orders", "crew_resume", "crew_stand_down"]

var _pipe: FileAccess
var _stderr: FileAccess
var _record: FileAccess
var _pid := -1
var _game := false
## Mirrored world: `tick`, `status` and every section the sim has sent
## (`clock`, `ship`, `params`, ...). A change-set replaces whole sections and
## leaves the others alone.
var world: Dictionary = {}
## The last message read from the sim, as parsed, and its raw text.
var state: Dictionary = {}
var last_line := ""
## Frame check (B): wall time the main thread spends in send(), cumulative, for FrameCheck to sample.
var send_count := 0
var send_ms_total := 0.0
## Optional local timing sink. Keep all request and reply contents private.
var trace_reply := Callable():
	set(value):
		trace_reply = value
		_trace_sent = -1
		_trace_queued_at = -1
var _trace_sent := -1
var _trace_queued_at := -1
var _trace_queue_us := -1
var _trace_intents := 0
var _trace_bytes := 0
var _trace_parse_us := 0
## The sim's hello reply (proto, sim, relativity, rng).
var hello_reply: Dictionary = {}
## `refused` and `events` of the last accepted input.
var last_refused: Array = []
## Every accepted step's events, after the relay has seen them (R1-ARCHIVE-VOICE: the Archive
## terminal listens for its answer; several sends can happen in one frame).
signal stepped(events: Array)
## The relay's intents in the last send and where they start in it (a refusal names its intent
## by index: R1-ARCHIVE-VOICE tells its own refused ai_open apart).
var relay_intents: Array = []
## R2-CREW C6: intents queued by a console (the Crew page), sent with the next tick and then cleared.
var queued: Array = []
## The queued intents the last tick carried, and where they start in it: a console tells its own
## refusals apart (queued_refused) and knows its intents were answered.
var last_queued: Array = []
var queued_from := 0
var relay_from := 0
var last_events: Array = []
var last_error := ""
## The seed of the running world (set by a new_game the sim accepted); -1 before any.
var last_seed := -1
var child_pid := -1
var launch_override: Dictionary = {}
## When set before start(), every line written to the sim's stdin is also
## appended here byte for byte: an NDJSON input log that replays the session.
var record_path := ""
## Optional AiRelay (AI.7): unset, nothing changes. Set, its queued intents
## (`take_intents()`) ride on every send after the caller's, and it is shown
## every accepted tick's events (`on_events`). Intents of a line the sim does
## not accept are dropped; their requests expire in the sim (ai_ttl_ticks).
var ai_relay: Object = null
## The protocol minor hello() asks for (PROTO_MINOR unless a caller opts in, before
## start()): the interior (M4.2) asks for 2 (ship.ism, consequence), the system view
## SYSTEM_MINOR. Everything else keeps 2.1, so the recorded replay goldens are unchanged.
var want_minor := PROTO_MINOR
## The codex table `archive: [{id, unlock}]` new_game carries (protocol 2.2, M4.7: LoreLoader.archive_rows()).
## Empty = the field is left out, so every existing session and its replay log are unchanged.
var archive_rows: Array = []
## The last `system` section, as parsed by parse_system(); {} until one arrives.
var system: Dictionary = {}
## The body planner's fields of the current plan, as parsed by parse_plan_nav();
## {} for a star plan or no plan.
var plan_nav: Dictionary = {}
## The last `gr` section, as parsed by parse_gr(); {} outside a black-hole scenario.
var gr: Dictionary = {}
## 2.9: the crew section (empty when no crew are aboard). See sim/protocol_crew.ail crewView.
var crew: Dictionary = {}
## 2.14: the `similar` section of the last new_game, as sent; {} below 2.14 and between games.
var similar: Dictionary = {}
## 2.19: the `evidence` section (candidates, beliefs, offers, ship needs); {} below 2.19.
var evidence: Dictionary = {}
## 2.20: the `reach` section (`meta` with tier radii, leaf size, registry sha); {} below 2.20.
var reach: Dictionary = {}
## 2.21: the `civic` section (`town`, `contact`, `events`); {} below 2.21 or in black-hole mode.
var civic: Dictionary = {}
var _line_bytes := PackedByteArray()
var _line_scan_at := 0
## R1-SHIP-UI record seam (record only; nothing sent changes): with record_sent on, every
## send() appends {tick, source, intents} to sent_log. `source` says who originated the
## line: "player" (a captain's console choice), "tour" (the guided itinerary's own legs,
## SolarDeparture) or "tick" (no intents, or client observations such as gr_ring). A caller
## sets intent_source just before send(); it is one-shot. Unset, a line with intents is
## "player" and an empty one is "tick". tests/test_no_twitch.gd reads it (NT1).
var record_sent := false
var sent_log: Array = []
var intent_source := ""


static func find_ailang() -> String:
	var env := OS.get_environment("AILANG_BIN")
	if env != "":
		return env
	for dir in OS.get_environment("PATH").split(":"):
		var p := dir.path_join("ailang")
		if FileAccess.file_exists(p):
			return p
	return ""


## Launch the sim and complete the handshake. The sim prints nothing before
## its hello reply.
func start() -> bool:
	if _adopt_warm():
		return true
	var launch := launch_override if not launch_override.is_empty() else _launch_plan()
	if launch.is_empty():
		return false
	var started := Time.get_ticks_msec()
	# Through the descriptor scrub (as AiBridge): execute_with_pipe sets no
	# close-on-exec, so the sim would otherwise inherit every pipe Godot holds.
	var proc := OS.execute_with_pipe(AiBridge.scrub_shell(), AiBridge.scrubbed(launch), false)
	if proc.is_empty():
		push_error("failed to start %s" % launch["bin"])
		return false
	_pipe = proc["stdio"]
	_stderr = proc["stderr"]
	_pid = proc["pid"]
	child_pid = _pid
	if record_path != "":
		_record = FileAccess.open(record_path, FileAccess.WRITE)
		if _record == null:
			push_error("cannot record to %s" % record_path)
	var budget := bootstrap_budget_ms(OS.has_feature("template"), not launch_override.is_empty(), launch.get("cold", false))
	if not hello(started + budget):
		return false
	if launch.has("started_marker"):
		mark_started(launch["started_marker"])
	return true


## The loading jump (ui/loading_jump.gd) starts the sim a title route will ask for on a
## worker thread: warm() spawns it and completes the same hello handshake there; the
## main thread then offer_warm()s it, and the next default start() (no launch_override,
## no record_path, the same want_minor) takes it over instead of spawning. Unused, it is
## stopped by discard_warm(). Every other start() is unchanged.
static var _warm: SimBridge = null
var _warming := false


## Worker thread: a started bridge, or null (the reason is pushed as an error).
static func warm(minor: int) -> SimBridge:
	var b := SimBridge.new()
	b.want_minor = minor
	b._warming = true # never adopts (it must not read _warm off the main thread)
	return b if b.start() else null


## Main thread only.
static func offer_warm(b: SimBridge) -> void:
	discard_warm()
	_warm = b


static func discard_warm() -> void:
	if _warm != null:
		_warm.stop()
	_warm = null


static func has_warm() -> bool:
	return _warm != null


func _adopt_warm() -> bool:
	if _warming:
		return false
	var w := _warm
	if w == null or not launch_override.is_empty() or record_path != "" or w.want_minor != want_minor:
		return false
	_warm = null
	if w._pid < 0 or not OS.is_process_running(w._pid):
		w.stop()
		return false
	_pipe = w._pipe
	_stderr = w._stderr
	_pid = w._pid
	child_pid = w.child_pid
	hello_reply = w.hello_reply
	state = w.state
	last_line = w.last_line
	_line_bytes = w._line_bytes
	_line_scan_at = w._line_scan_at
	w._pid = -1 # the child is this bridge's now
	w._pipe = null
	w._stderr = null
	return true


## An unpacked v1.0.0 runtime took 41.2 s to compile on a loaded Studio,
## 8.8 s cached. Only an uncached export gets extra time for the first hello.
## This does not extend new_game or input deadlines.
static func bootstrap_budget_ms(exported: bool, overridden: bool, cold := false) -> int:
	if overridden:
		return 5000
	return 75000 if exported and cold else 30000


## Whether an unpacked runtime may have to compile before its first hello: it has
## not answered one in the last 7 days. The app keeps this mark itself. Where
## AILANG keeps its compile cache depends on the version (in the project up to
## v1.6.2, then per user), and later versions drop what is unused for 14 days.
static func is_cold(marker: String) -> bool:
	return Time.get_unix_time_from_system() - FileAccess.get_modified_time(marker) > 7 * 86400


static func mark_started(marker: String) -> void:
	var f := FileAccess.open(marker, FileAccess.WRITE)
	if f != null: # without the mark the next launch only gets the longer budget
		f.store_string("1")


## Send `hello` and accept only an integer protocol major of 2.
func hello(deadline: int = Time.get_ticks_msec() + 5000) -> bool:
	if _pid < 0:
		return false
	_write(encode({"v": 2, "type": "hello", "want": {"major": PROTO_MAJOR, "minor": want_minor}}))
	if not _read_state(deadline, "startup_timeout"):
		return false
	var proto = state.get("proto")
	if state.get("type") != "hello" or typeof(proto) != TYPE_DICTIONARY \
			or not _is_count(proto.get("major")) or not _is_count(proto.get("minor")) or proto["major"] != PROTO_MAJOR:
		return _fail("bad_proto")
	hello_reply = state.duplicate(true)
	return true


## Start a world. Returns false (child kept, `last_error` = the sim's reason)
## if the sim refuses the request.
func new_game(seed: int, scenario: String = "sol", diag: bool = false, params: Dictionary = {}, ai_core: String = "", crew_captaincy: String = "") -> bool:
	if _pid < 0 or hello_reply.is_empty():
		last_error = "no_hello"
		return false
	var msg := {"v": 2, "type": "new_game", "seed": seed, "scenario": scenario, "diag": diag}
	if not params.is_empty():
		msg["params"] = params
	if ai_core != "":
		msg["ai_core"] = ai_core
	if crew_captaincy != "":
		msg["crew"] = crew_captaincy
	if not archive_rows.is_empty():
		msg["archive"] = archive_rows
	drain() # a heartbeat still in flight answers first; then the new game replaces the world
	if _pid < 0:
		return false
	_write(encode(msg))
	var ng_timeout := 10000 if (want_minor >= REACH_MINOR and launch_override.is_empty()) else 2000
	if not _read_state(Time.get_ticks_msec() + ng_timeout, "step_timeout"):
		return false
	return _accept_initial(seed)


## Shared with the offline playback control. A recording starts with the same
## full-state validation as the process-backed session.
func _accept_initial(seed: int) -> bool:
	if state.get("type") != "state":
		return _fail("bad_response")
	if state.get("status") != "ok":
		last_error = state.get("status", "bad_response")
		return false
	if state.get("full") != true or state.get("tick") != 0 or typeof(state.get("changes")) != TYPE_DICTIONARY:
		return _fail("bad_response")
	system = {}
	plan_nav = {}
	gr = {}
	crew = {}
	similar = {}
	evidence = {}
	reach = {}
	civic = {}
	if not _take_system(state["changes"]) or not _take_gr(state["changes"]) or not _take_crew(state["changes"]) or not _take_similar(state["changes"]) or not _take_evidence(state["changes"]) or not _take_reach(state["changes"]) or not _take_civic(state["changes"]):
		return _fail("bad_response")
	world = state["changes"].duplicate(true)
	world["tick"] = 0
	world["status"] = "ok"
	_game = true
	last_seed = seed
	return true


## One tick: `intents` (dictionaries tagged by "k") over `dtau` ship-years.
## True when the sim accepted the line and the tick advanced; refused intents
## are then in `last_refused`. A malformed line leaves `world` unchanged and
## returns false with the sim's reason in `last_error`; the child keeps
## running. Nothing is sent before new_game has been answered.
func send(intents: Array, dtau: float, pipelined_ok := false) -> bool:
	var drained := drain() # drain() accounts for its own time, including on failure.
	var t0 := Time.get_ticks_usec()
	var ok := drained and _send(intents, dtau, pipelined_ok)
	send_count += 1
	send_ms_total += (Time.get_ticks_usec() - t0) / 1000.0
	return ok


## Performance pass (Mark, 2026-10-14: "very laggy on laptop"): with `pipelined` on (the live
## game only) and a caller that asks for it (send(..., pipelined_ok = true): the map's and the guided
## voyage's heartbeats), an intent-free tick is written and send() returns at once; the sim
## computes while the game renders, and the next drain() (the start of the next tick, or any
## send) takes the reply. A tick that carries intents is never pipelined: it drains first and
## waits for its own reply, so refusals and order are exactly as before. Inputs and tick order are
## unchanged, so the sim, the journal and replays are byte-identical. world lags by at most the
## one tick in flight until drained.
var pipelined := false
var _inflight := -1
var _inflight_at := 0
var _inflight_progress_at := -1
## A full linguist shift advances sixty days of crew activity. Keep its one
## transaction on the wire and poll while rendering. Ordinary ticks and
## timeouts keep their existing budgets. Queued work belongs to the next tick.
const CONTACT_ORDER_TIMEOUT_MS := 30000
var contact_order_pending := false

## O3 (row 7av, D-172 C): bounded reply work at the existing tick boundaries.
const DRAIN_OK := 1
const DRAIN_LATE := 0
const DRAIN_FAIL := -1
const STEP_LATE_AFTER_MS := 2000
const POLL_PASS_BYTES := 192 * 1024
const POLL_RETRY_US := 2000
const REPLY_COMPLETION_US := 50000
const TICK_BOUNDARY_MS := 50
var late_skips := 0
## Nominal 1× tick duration summed across misses. This counts 50 ms slots
## even at 4×. Measure wall delay using receipt timestamps instead.
var late_ms_total := 0
## Local R0 comparison only. Keep the pre-O3 blocking heartbeat policy
## selectable without changing protocol, session content or installed app.
var blocking_control := OS.get_cmdline_user_args().has("--voyage-control")


func in_flight() -> bool:
	return _inflight >= 0


## Take the in-flight tick's reply, waiting for it if the sim has not finished. True when nothing
## is in flight or the reply was applied.
func drain() -> bool:
	if contact_order_pending:
		return false
	if _inflight < 0:
		return true
	var now := Time.get_ticks_msec()
	var deadline := _inflight_at + STEP_LATE_AFTER_MS
	# A pause or a suspended window can outlast the deadline while a complete
	# reply is waiting in the pipe. Use the same bounded final read as drain_tick.
	if now >= deadline:
		return _poll_inflight() == DRAIN_OK
	var tick := _inflight
	_inflight = -1
	_inflight_progress_at = -1
	var t0 := Time.get_ticks_usec()
	var ok := _read_state(deadline, "step_timeout") and _finish(tick)
	send_ms_total += (Time.get_ticks_usec() - t0) / 1000.0
	return ok


func drain_tick() -> int:
	if contact_order_pending:
		return DRAIN_LATE
	if _inflight < 0:
		return DRAIN_OK
	if blocking_control:
		return DRAIN_OK if drain() else DRAIN_FAIL
	return _poll_inflight()


func begin_contact_order(order: Dictionary, dtau: float) -> bool:
	if order.get("k") != "civic_contact_action" or contact_order_pending or not drain():
		return false
	contact_order_pending = true
	if not _send([order],dtau,true):
		contact_order_pending = false
		return false
	send_count += 1
	return true


func poll_contact_order() -> int:
	if not contact_order_pending or _inflight < 0:
		return DRAIN_FAIL
	var result := _poll_inflight(CONTACT_ORDER_TIMEOUT_MS)
	if result != DRAIN_LATE:
		contact_order_pending = false
	return result


func _poll_inflight(budget_ms := STEP_LATE_AFTER_MS) -> int:
	var t0 := Time.get_ticks_usec()
	var deadline_us := (_inflight_at + budget_ms) * 1000
	var expired := t0 >= deadline_us
	var poll_until := t0 + POLL_RETRY_US
	if not expired:
		poll_until = mini(poll_until, deadline_us)
	var r := poll_reply(POLL_PASS_BYTES, poll_until)
	if r.status == REPLY_PENDING:
		var can_skip := not expired
		if can_skip:
			send_ms_total += (Time.get_ticks_usec() - t0) / 1000.0
			if not contact_order_pending:
				late_skips += 1
				late_ms_total += TICK_BOUNDARY_MS
			return DRAIN_LATE
		if r.new_bytes > 0:
			r = complete_reply(POLL_PASS_BYTES, t0 + REPLY_COMPLETION_US)
	var tick := _inflight
	_inflight = -1
	_inflight_progress_at = -1
	var ok := _accept_reply(r.status, "step_timeout") and _finish(tick)
	send_ms_total += (Time.get_ticks_usec() - t0) / 1000.0
	return DRAIN_OK if ok else DRAIN_FAIL


func _send(intents: Array, dtau: float, pipelined_ok: bool) -> bool:
	if _pid < 0:
		return false
	if not _game:
		last_error = "no_game"
		return false
	var tick := int(world["tick"]) + 1
	relay_intents = []
	queued_from = intents.size()
	last_queued = [] if contact_order_pending else queued
	if not contact_order_pending and not queued.is_empty():
		intents = intents + queued
		queued = []
	relay_from = intents.size()
	if ai_relay != null and not contact_order_pending:
		relay_intents = ai_relay.take_intents()
		intents = intents + relay_intents
	var source := intent_source if not intent_source.is_empty() else ("tick" if intents.is_empty() else "player")
	intent_source = ""
	if record_sent:
		sent_log.append({"tick": tick, "source": source, "intents": intents.duplicate(true)})
	var line := encode({"v": 2, "type": "input", "tick": tick, "dtau": dtau, "intents": intents})
	if trace_reply.is_valid():
		_trace_intents = intents.size()
		_trace_sent = Time.get_ticks_usec()
		_trace_queue_us = _trace_sent - _trace_queued_at if _trace_queued_at >= 0 and not last_queued.is_empty() else -1
		_trace_queued_at = -1
	if contact_order_pending or (pipelined and pipelined_ok and intents.is_empty()):
		_inflight = tick
		_inflight_progress_at = -1
		_inflight_at = Time.get_ticks_msec()
		_write(line)
		return true
	_write(line)
	if not _read_state(Time.get_ticks_msec() + 2000, "step_timeout"):
		return false
	return _finish(tick)


## Apply a tick's reply (the state line already read into `state`).
func _finish(tick: int) -> bool:
	var apply_started := Time.get_ticks_usec() if trace_reply.is_valid() else 0
	if state.get("type") != "state" or typeof(state.get("changes")) != TYPE_DICTIONARY:
		return _fail("bad_response")
	if state.get("status") != "ok":
		last_error = state.get("status", "bad_response")
		return false
	if state.get("tick") != tick:
		return _fail("bad_response")
	var changes: Dictionary = state["changes"]
	if not _take_system(changes) or not _take_plan_nav(changes) or not _take_gr(changes) or not _take_crew(changes) \
			or not _take_evidence(changes) or not _take_civic(changes) \
			or (changes.has("cruise") and parse_cruise(changes["cruise"]).is_empty()):
		return _fail("bad_response")
	for section in changes:
		if section == "earth_log_tail":
			continue
		world[section] = changes[section].duplicate(true) if changes[section] is Dictionary else changes[section]
	take_earth_log_tail(world, changes.get("earth_log_tail"))
	world["tick"] = tick
	world["status"] = "ok"
	last_refused = state.get("refused", [])
	last_events = state.get("events", [])
	if trace_reply.is_valid() and _trace_sent >= 0:
		var applied := Time.get_ticks_usec()
		trace_reply.call(tick, _trace_intents, _trace_sent, applied, _trace_bytes, _trace_parse_us, applied - apply_started, _trace_queue_us)
		_trace_sent = -1
	if ai_relay != null:
		ai_relay.on_events(last_events)
		if ai_relay.has_method("on_refused") and not last_refused.is_empty():
			ai_relay.call("on_refused", last_refused, relay_intents, relay_from)
	stepped.emit(last_events)
	return true


func stop() -> void:
	if _pid < 0:
		return
	drain()
	_cleanup()


## JSON text for a request. Floats use Godot's shortest round-trip digits
## (`full_precision`), except -0.0, which Godot prints as "0.0" and std/json
## needs as "-0.0". Ints stay integers. Keys keep their order.
static func encode(v: Variant) -> String:
	match typeof(v):
		TYPE_DICTIONARY:
			var parts := PackedStringArray()
			for k in v:
				parts.append(JSON.stringify(str(k)) + ":" + encode(v[k]))
			return "{" + ",".join(parts) + "}"
		TYPE_ARRAY:
			var items := PackedStringArray()
			for x in v:
				items.append(encode(x))
			return "[" + ",".join(items) + "]"
		TYPE_FLOAT:
			return number(v)
		TYPE_INT:
			return str(v)
	return JSON.stringify(v)


static func number(x: float) -> String:
	if x == 0.0:
		var b := PackedByteArray()
		b.resize(8)
		b.encode_double(0, x)
		return "-0.0" if b[7] & 0x80 else "0.0"
	return JSON.stringify(x, "", true, true)


static func _is_count(v: Variant) -> bool:
	return (typeof(v) == TYPE_FLOAT and is_finite(v) and v == floorf(v) and v >= 0.0) or (typeof(v) == TYPE_INT and v >= 0)


func _write(line: String) -> void:
	_pipe.store_line(line)
	_pipe.flush()
	if _record != null:
		_record.store_string(line + "\n")
		_record.flush()


static func _run_args(ailang: String, sim_dir: String) -> PackedStringArray:
	# --package-dir holds ailang.toml, so module paths resolve from any cwd.
	return PackedStringArray([ailang, "run", "--quiet", "--bytecode", "--package-dir", sim_dir,
		"--caps", "IO", "--entry", "main", sim_dir.path_join(SIM_FILE.get_file())])


static func _run_args_reach(ailang: String, sim_dir: String, paths: Dictionary) -> PackedStringArray:
	return PackedStringArray([ailang, "run", "--quiet", "--bytecode", "--package-dir", sim_dir,
		"--caps", "IO,FS", "--entry", "mainReach", "--args-json", encode(paths), sim_dir.path_join(SIM_FILE.get_file())])


## Editor / source checkout: ailang from AILANG_BIN or PATH, sim from the repo.
## Exported build: the bundled runtime (pinned ailang + package cache + sim),
## unpacked once per version into user://, run with its own HOME because
## ailang's package cache is fixed at $HOME/.ailang/cache/registry.
func _launch_plan() -> Dictionary:
	if not OS.has_feature("template"):
		var bin := find_ailang()
		if bin == "":
			push_error("ailang not found; set AILANG_BIN or add it to PATH")
			return {}
		var sim_dir := ProjectSettings.globalize_path("res://" + SIM_FILE.get_base_dir())
		var reach_bin := ProjectSettings.globalize_path("res://data/starmap/reach_100pc.bin")
		var reach_json := ProjectSettings.globalize_path("res://data/starmap/reach_100pc.json")
		var stars_json := ProjectSettings.globalize_path("res://data/starmap/stars.json")
		if want_minor >= REACH_MINOR and FileAccess.file_exists(reach_bin) and FileAccess.file_exists(reach_json):
			var reach_args := _run_args_reach(bin, sim_dir, {"bin": reach_bin, "sidecar": reach_json, "starsJson": stars_json})
			return {"bin": reach_args[0], "args": reach_args.slice(1)}
		var dev_args := _run_args(bin, sim_dir)
		return {"bin": dev_args[0], "args": dev_args.slice(1)}
	var root := _unpack_runtime()
	if root == "":
		return {}
	var args := PackedStringArray(["HOME=" + root.path_join("home")])
	args.append_array(_run_args(root.path_join("runtime/bin/ailang"), root.path_join("sim")))
	var marker := root.path_join(".sim-started")
	return {"bin": "/usr/bin/env", "args": args, "cold": is_cold(marker), "started_marker": marker}


## Runtime cache identity includes simulation source and dependency pins. A new
## app revision must not execute a previous build's sim just because AILANG has
## the same version. Existing caches are retained for older builds.
static func runtime_fingerprint(version:String, inputs:Dictionary)->String:
	var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256)
	hash.update(version.to_utf8_buffer())
	var names:=inputs.keys();names.sort()
	for name in names:
		hash.update(str(name).to_utf8_buffer());hash.update(PackedByteArray([0]))
		hash.update(inputs[name]);hash.update(PackedByteArray([0]))
	return version+"-"+hash.finish().hex_encode()

## Stable relative paths include nested data modules imported by the sim.
static func runtime_inputs(directory:String, prefix:="")->Dictionary:
	var inputs:Dictionary={}
	var source:=DirAccess.open(directory)
	if source==null:return inputs
	for name in source.get_files():
		if name.ends_with(".ail") or name in ["ailang.toml","ailang.lock"]:
			inputs[prefix+name]=FileAccess.get_file_as_bytes(directory.path_join(name))
	for name in source.get_directories():
		if not name.begins_with("."):
			inputs.merge(runtime_inputs(directory.path_join(name),prefix+name+"/"))
	return inputs

static func _unpack_runtime() -> String:
	var version := FileAccess.get_file_as_string("res://runtime/VERSION").strip_edges()
	if version == "":
		push_error("exported build has no bundled runtime (res://runtime/VERSION missing)")
		return ""
	var inputs:=runtime_inputs("res://sim")
	if inputs.is_empty():return ""
	var root := ProjectSettings.globalize_path("user://runtime-%s" % runtime_fingerprint(version,inputs))
	var marker := root.path_join(".unpacked")
	if not FileAccess.file_exists(marker):
		for pair in [["res://runtime", root.path_join("runtime")], ["res://sim", root.path_join("sim")],
				["res://runtime/cache", root.path_join("home/.ailang/cache")]]:
			if not _copy_tree(pair[0], pair[1]):
				push_error("failed to unpack %s" % pair[0])
				return ""
		OS.execute("/bin/chmod", ["+x", root.path_join("runtime/bin/ailang")])
		FileAccess.open(marker, FileAccess.WRITE).store_string(version)
	return root


static func _copy_tree(src: String, dst: String) -> bool:
	DirAccess.make_dir_recursive_absolute(dst)
	var dir := DirAccess.open(src)
	if dir == null:
		return false
	for f in dir.get_files():
		var out := FileAccess.open(dst.path_join(f), FileAccess.WRITE)
		if out == null:
			return false
		out.store_buffer(FileAccess.get_file_as_bytes(src.path_join(f)))
	for d in dir.get_directories():
		if not _copy_tree(src.path_join(d), dst.path_join(d)):
			return false
	return true


enum { REPLY_PENDING, REPLY_READY, REPLY_EOF, REPLY_BAD }

class ReplyPass:
	var status := REPLY_PENDING
	var new_bytes := 0
	var empty := false


func _read_state(deadline: int, timeout_code: String) -> bool:
	var until := deadline * 1000
	while Time.get_ticks_usec() < until:
		var r := complete_reply(POLL_PASS_BYTES, until)
		if r.status != REPLY_PENDING:
			return _accept_reply(r.status, timeout_code)
	return _accept_reply(REPLY_PENDING, timeout_code)


func _accept_reply(status: int, timeout_code: String) -> bool:
	match status:
		REPLY_READY: return true
		REPLY_EOF: return _fail("child_eof")
		REPLY_BAD: return _fail("bad_response")
		_: return _fail(timeout_code)


func poll_reply(allowance: int, until: int) -> ReplyPass:
	return _consume_reply(allowance, until, false)


func complete_reply(allowance: int, until: int) -> ReplyPass:
	return _consume_reply(allowance, until, true)


func _consume_reply(allowance: int, until: int, wait_on_empty: bool) -> ReplyPass:
	var r := ReplyPass.new()
	while allowance > 0 and Time.get_ticks_usec() < until:
		if _line_scan_at < _line_bytes.size():
			var scan_end := mini(_line_bytes.size(), _line_scan_at + allowance)
			var end := -1
			if scan_end == _line_bytes.size():
				end = _line_bytes.find(10, _line_scan_at)
			else:
				for i in range(_line_scan_at, scan_end):
					if _line_bytes[i] == 10:
						end = i
						break
			var next := end + 1 if end >= 0 else scan_end
			allowance -= next - _line_scan_at
			_line_scan_at = next
			if end >= 0:
				r.status = _parse_reply_line(end)
				if r.status != REPLY_PENDING:
					return r
			continue
		var size := mini(4096, allowance)
		var chunk := _pipe.get_buffer(size)
		if chunk.is_empty() and not _child_running():
			# The child may have flushed and exited after the empty read.
			chunk = _pipe.get_buffer(size)
			if chunk.is_empty():
				r.status = REPLY_EOF
				return r
		if not chunk.is_empty():
			_line_bytes.append_array(chunk)
			r.new_bytes += chunk.size()
			allowance -= chunk.size()
			if _inflight >= 0:
				_inflight_progress_at = Time.get_ticks_usec()
		elif wait_on_empty:
			OS.delay_usec(clampi(until - Time.get_ticks_usec(), 0, POLL_RETRY_US))
		elif r.new_bytes == 0:
			r.empty = true
			break
	return r

## Row 7bk: the liveness check of the dying-child re-read, overridable so the late-reply test can
## land a child's final flush and exit between the empty read and this check (judge mutation M3).
func _child_running() -> bool:
	return OS.is_process_running(_pid)


func _parse_reply_line(end: int) -> int:
	var parse_started := Time.get_ticks_usec() if trace_reply.is_valid() else 0
	var line := _line_bytes.slice(0, end).get_string_from_utf8().strip_edges()
	_line_bytes = _line_bytes.slice(end + 1)
	_line_scan_at = 0
	if not line.begins_with("{"):
		return REPLY_PENDING
	var parsed = JSON.parse_string(line)
	if typeof(parsed) != TYPE_DICTIONARY:
		return REPLY_BAD
	state = parsed
	last_line = line
	if trace_reply.is_valid():
		_trace_bytes = end + 1
		_trace_parse_us = Time.get_ticks_usec() - parse_started
	return REPLY_READY

# ------------------------------------------------------------ 2.3 system (M5.1b)
# Parse-only: the sim computed every number; this checks the shape and keeps it.
# sun_dir is a unit vector for planets and moons and the zero vector for the
# star (kind "star"): never normalise a star's sun_dir.
const _BODY_STRINGS := ["id", "name", "kind", "host", "status", "ring_id", "source"]
const _BODY_NUMBERS := ["radius_km", "flattening", "w_deg", "r_au", "phase_deg", "e_v_lux", "p_v", "minnaert_k", "light_age_s"]
const _BODY_VECTORS := ["rel_km", "pole", "sun_dir"]

## A `system` section checked field by field: `{}` if anything is missing or mistyped.
static func parse_system(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or typeof(v.get("jd")) != TYPE_FLOAT or v.get("frame") != "galactic" \
			or not v.get("ephemeris") in ["jpl-approx", "mean-orbit"] or typeof(v.get("bodies")) != TYPE_ARRAY:
		return {}
	for b in v["bodies"]:
		if typeof(b) != TYPE_DICTIONARY or typeof(b.get("visitable")) != TYPE_BOOL:
			return {}
		for k in _BODY_STRINGS:
			if typeof(b.get(k)) != TYPE_STRING:
				return {}
		for k in _BODY_NUMBERS:
			if typeof(b.get(k)) != TYPE_FLOAT:
				return {}
		for k in _BODY_VECTORS:
			var x = b.get(k)
			if typeof(x) != TYPE_DICTIONARY or typeof(x.get("x")) != TYPE_FLOAT or typeof(x.get("y")) != TYPE_FLOAT or typeof(x.get("z")) != TYPE_FLOAT:
				return {}
	return v.duplicate(true)

func _take_system(changes: Dictionary) -> bool:
	if not changes.has("system"):
		return true
	var parsed := parse_system(changes["system"])
	if parsed.is_empty():
		return false
	system = parsed
	return true

# ------------------------------------------------------------ 2.4 body plans (M5.5a)
## The plan intent's body form. The sim computes the target from the id (any
## pos is ignored). approach: {} (a stop at the default stand-off),
## {"mode": "stop", "standoff_km": km} or {"mode": "flyby", "b_km": km,
## "clock_deg": deg, "run_out_km": km} (run_out_km optional).
static func body_plan(id: String, cruise_phi: float, approach: Dictionary = {}) -> Dictionary:
	var m := {"k": "plan", "target": {"kind": "body", "id": id}, "cruise_phi": cruise_phi}
	if not approach.is_empty():
		m["approach"] = approach
	return m

static func _is_vec(x: Variant) -> bool:
	return typeof(x) == TYPE_DICTIONARY and typeof(x.get("x")) == TYPE_FLOAT and typeof(x.get("y")) == TYPE_FLOAT and typeof(x.get("z")) == TYPE_FLOAT

static func _floats(d: Variant, keys: Array) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	for k in keys:
		if typeof(d.get(k)) != TYPE_FLOAT:
			return false
	return true

## A journey.plan's body fields checked: {target_kind, intercept{t, pos}, pass{t,
## b_km, beta, d_at_pass} | hold{body, offset_km}}; {} for a star plan or a bad shape
## (`ok` false then).
static func parse_plan_nav(plan: Variant) -> Dictionary:
	if typeof(plan) != TYPE_DICTIONARY or not plan.has("target_kind"):
		return {}
	var it = plan.get("intercept")
	if plan["target_kind"] != "body" or not _floats(it, ["t"]) or not _is_vec(it.get("pos")):
		return {"ok": false}
	var nav := {"ok": true, "target_kind": "body", "intercept": it.duplicate(true)}
	if plan.has("pass"):
		if not _floats(plan["pass"], ["t", "b_km", "beta", "d_at_pass"]):
			return {"ok": false}
		nav["pass"] = plan["pass"].duplicate(true)
	elif plan.has("hold"):
		var h = plan["hold"]
		if not _floats(h, ["offset_km"]) or typeof(h.get("body")) != TYPE_STRING:
			return {"ok": false}
		nav["hold"] = h.duplicate(true)
	else:
		return {"ok": false}
	return nav

func _take_plan_nav(changes: Dictionary) -> bool:
	if not changes.has("journey"):
		return true
	var j = changes["journey"]
	var parsed := parse_plan_nav(j.get("plan") if typeof(j) == TYPE_DICTIONARY else null)
	if parsed.get("ok", true) == false:
		return false
	plan_nav = parsed
	return true

# ------------------------------------------------------------ 2.6 GR (M3.4b)
# Parse-only, like the system section: every number (clocks, blueshift, shadow,
# local beta/gamma/1-beta, tides, hover acceleration and power) is the sim's,
# computed from sunholo/relativity. The HUD formats these fields; it never derives them.
const _GR_NUMBERS := ["mass_msun", "rs_m", "r", "to_r", "phase", "static_clock", "ship_clock", "home_per_ship", "blueshift", "shadow",
	"beta_local", "gamma_local", "one_minus_beta_local", "hover_accel_g", "hover_power_w_per_kg", "hover_power_w", "tidal_radial_g", "tidal_transverse_g"]

## The approach intent: radially to `to_r` (r_s, [2, 10^6]) at local speed `beta_local` (0, 0.99].
static func gr_approach(to_r: float, beta_local: float) -> Dictionary:
	return {"k": "gr_approach", "to_r": to_r, "beta_local": beta_local}

## A `gr` section checked field by field: `{}` if anything is missing or mistyped.
static func parse_gr(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or typeof(v.get("hole_id")) != TYPE_STRING or not v.get("mode") in ["hover", "orbit", "approach"] \
			or typeof(v.get("orbit_stable")) != TYPE_BOOL or not _floats(v, _GR_NUMBERS) or not _is_vec(v.get("dir_local")) or not _is_vec(v.get("hole_dir")):
		return {}
	return v.duplicate(true)

func _take_gr(changes: Dictionary) -> bool:
	if not changes.has("gr"):
		return true
	var parsed := parse_gr(changes["gr"])
	if parsed.is_empty():
		return false
	gr = parsed
	return true

## The `similar` section (2.14) as sent, deep-copied; {} unless it is a Dictionary. Nothing in it is
## read, rounded or recomputed here: the ranking is the sim's.
static func parse_similar(v: Variant) -> Dictionary:
	return v.duplicate(true) if typeof(v) == TYPE_DICTIONARY else {}

func _take_similar(changes: Dictionary) -> bool:
	if not changes.has("similar"):
		return true
	if typeof(changes["similar"]) != TYPE_DICTIONARY:
		return false
	similar = parse_similar(changes["similar"])
	return true

## The `evidence` section (2.19) as sent, deep-copied; {} unless it is a Dictionary.
static func parse_evidence(v: Variant) -> Dictionary:
	return v.duplicate(true) if typeof(v) == TYPE_DICTIONARY else {}

func _take_evidence(changes: Dictionary) -> bool:
	if not changes.has("evidence"):
		return true
	if typeof(changes["evidence"]) != TYPE_DICTIONARY:
		return false
	evidence = parse_evidence(changes["evidence"])
	return true

## 2.20 (R3-REACH RE1c): star plan-by-id intent. The sim resolves float64 position and
## provenance flags from the 100 pc reach registry or stars.json by catalogue id.
static func star_plan_by_id(id: String, cruise_phi: float) -> Dictionary:
	return {"k": "plan", "target": {"kind": "star", "id": id}, "cruise_phi": cruise_phi}

## The `reach` section (2.20, new_game) as sent, deep-copied; {} unless it is a Dictionary.
static func parse_reach(v: Variant) -> Dictionary:
	return v.duplicate(true) if typeof(v) == TYPE_DICTIONARY else {}

func _take_reach(changes: Dictionary) -> bool:
	if not changes.has("reach"):
		return true
	if typeof(changes["reach"]) != TYPE_DICTIONARY:
		return false
	reach = parse_reach(changes["reach"])
	return true

# ------------------------------------------------------------ 2.21 civic (W10-3)
## The `civic` section (2.21: `town`, `contact`, `events`), checked for top-level structure and
## deep-copied; {} if invalid.
static func parse_civic(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	if typeof(v.get("town")) != TYPE_DICTIONARY or typeof(v.get("contact")) != TYPE_DICTIONARY or typeof(v.get("events")) != TYPE_DICTIONARY:
		return {}
	return v.duplicate(true)

func _take_civic(changes: Dictionary) -> bool:
	if not changes.has("civic"):
		return true
	var parsed := parse_civic(changes["civic"])
	if parsed.is_empty():
		return false
	civic = parsed
	return true

static func civic_curriculum_intent(primary: String, minor: String = "") -> Dictionary:
	var intent := {"k": "civic_curriculum", "primary": primary}
	if minor != "":
		intent["minor"] = minor
	return intent

static func civic_birth_policy_intent(policy: String) -> Dictionary:
	return {"k": "civic_birth_policy", "policy": policy}

static func civic_beds_intent(food: int, oxygen: int, medicine: int, memorial: int) -> Dictionary:
	return {"k": "civic_beds", "food": food, "oxygen": oxygen, "medicine": medicine, "memorial": memorial}

static func civic_festival_intent(ritual: String = "founding_day") -> Dictionary:
	return {"k": "civic_festival", "ritual": ritual}

static func civic_fabricate_intent(blueprint_id: String) -> Dictionary:
	return {"k": "civic_fabricate", "blueprint_id": blueprint_id}

static func civic_beam_earth_intent(payload_id: String) -> Dictionary:
	return {"k": "civic_beam_earth", "payload_id": payload_id}

static func compose_contact_intent(host_id: String, body_id: String, tx_id: String, payload_id: String, speaker_id: String, hedged: bool) -> Dictionary:
	return {
		"k":"civic_contact_action", "action":"compose_send", "host_id":host_id, "body_id":body_id,
		"tx_id":tx_id, "payload_ids":[payload_id], "speaker_id":speaker_id, "hedged":hedged,
	}


static func civic_contact_action_intent(host_id: String, action: String, arg: String = "") -> Dictionary:
	return {"k": "civic_contact_action", "host_id": host_id, "action": action, "arg": arg}

static func civic_event_choice_intent(event_id: String, choice_id: String) -> Dictionary:
	return {"k": "civic_event_choice", "event_id": event_id, "choice_id": choice_id}

## Convenience 2.21 intent senders (execute immediately over the live bridge and update `world["civic"]`).
func civic_curriculum(primary: String, minor: String = "", dtau: float = 0.0) -> bool:
	return send([civic_curriculum_intent(primary, minor)], dtau)

func civic_birth_policy(policy: String, dtau: float = 0.0) -> bool:
	return send([civic_birth_policy_intent(policy)], dtau)

func civic_beds(food: int, oxygen: int, medicine: int, memorial: int, dtau: float = 0.0) -> bool:
	return send([civic_beds_intent(food, oxygen, medicine, memorial)], dtau)

func civic_festival(ritual: String = "founding_day", dtau: float = 0.0) -> bool:
	return send([civic_festival_intent(ritual)], dtau)

func civic_fabricate(blueprint_id: String, dtau: float = 0.0) -> bool:
	return send([civic_fabricate_intent(blueprint_id)], dtau)

func civic_beam_earth(payload_id: String, dtau: float = 0.0) -> bool:
	return send([civic_beam_earth_intent(payload_id)], dtau)

func civic_contact_action(host_id: String, action: String, arg: String = "", dtau: float = 0.0) -> bool:
	return send([civic_contact_action_intent(host_id, action, arg)], dtau)

func civic_event_choice(event_id: String, choice_id: String, dtau: float = 0.0) -> bool:
	return send([civic_event_choice_intent(event_id, choice_id)], dtau)

## R2-CREW C6: queue intents for the next tick (after the caller's own, before the relay's).
func queue(list: Array) -> void:
	if trace_reply.is_valid() and queued.is_empty() and not list.is_empty():
		_trace_queued_at = Time.get_ticks_usec()
	queued.append_array(list)


## The last tick's refusals of queued intents, each with the refused `intent` attached.
func queued_refused() -> Array:
	return last_refused.filter(_is_queued).map(func(r): var c: Dictionary = r.duplicate(); c["intent"] = last_queued[int(r["i"]) - queued_from]; return c)


## The last tick's refusals of the caller's own (and the relay's) intents: not the queued ones.
func caller_refused() -> Array:
	return last_refused.filter(func(r): return not _is_queued(r))


func _is_queued(r: Variant) -> bool:
	if not (r is Dictionary) or not (typeof(r.get("i")) in [TYPE_INT, TYPE_FLOAT]):
		return false
	var i := int(r["i"]) - queued_from
	return i >= 0 and i < last_queued.size()


## A crew intent: `kind` one of CREW_INTENTS, `command` the crew_core command as a dictionary.
## `envelope` (2.11): {"as": "orders"} on crew_start, {"start": "on_accept" | "now"} on crew_offer.
static func crew_intent(kind: String, command: Dictionary, envelope: Dictionary = {}) -> Dictionary:
	var i := {"k": kind, "line": JSON.stringify(command)}
	i.merge(envelope)
	return i

## The 2.9 crew section, checked: turn, captaincy, and members/requests/reliefs/heard/resources
## arrays; each member has an id, an indicators dictionary and a trust number or null. {} if wrong.
static func parse_crew(v) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or not _is_count(v.get("turn")) or typeof(v.get("captaincy")) != TYPE_STRING:
		return {}
	for k in ["members", "requests", "reliefs", "heard", "resources"]:
		if typeof(v.get(k)) != TYPE_ARRAY:
			return {}
	if v.has("holds") and typeof(v["holds"]) != TYPE_ARRAY: # C8: escalations awaiting the captain
		return {}
	for m in v["members"]:
		if typeof(m) != TYPE_DICTIONARY or typeof(m.get("id")) != TYPE_STRING or typeof(m.get("indicators")) != TYPE_DICTIONARY \
				or not (m.get("trust") == null or typeof(m.get("trust")) == TYPE_FLOAT or typeof(m.get("trust")) == TYPE_INT):
			return {}
	return v.duplicate(true)

## The 2.10 cruise section, checked: next_stop_years a number >= 0 with stop_kind one of STOP_KINDS
## (while committed), and/or `digest` (R2-INTERLUDE I2: the crossing review's digest, an object with
## time, home, medium and crew; on the arrival tick it comes alone). {} if wrong.
static func parse_cruise(v) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	var out := {}
	if v.has("next_stop_years") or v.has("stop_kind"):
		if not (typeof(v.get("next_stop_years")) in [TYPE_FLOAT, TYPE_INT]) or not (v.get("stop_kind") in STOP_KINDS) or float(v["next_stop_years"]) < 0.0:
			return {}
		out = {"next_stop_years": float(v["next_stop_years"]), "stop_kind": str(v["stop_kind"])}
	if v.has("digest"):
		var d = v["digest"]
		if typeof(d) != TYPE_DICTIONARY or not ["time", "home", "medium", "crew"].all(func(k): return d.has(k)) or typeof(d["time"]) != TYPE_DICTIONARY:
			return {}
		out["digest"] = d.duplicate(true)
	return out

func _take_crew(changes: Dictionary) -> bool:
	if not changes.has("crew"):
		return true
	var parsed := parse_crew(changes["crew"])
	if parsed.is_empty():
		return false
	crew = parsed
	return true

func _fail(code: String) -> bool:
	last_error = code
	if not world.is_empty():
		world["status"] = code
	_cleanup()
	return false

func _cleanup() -> void:
	if _pid < 0:
		return
	if _pipe != null and _pipe.is_open():
		_write(encode({"v": 2, "type": "quit"}))
		_pipe.close()
	if _record != null:
		_record.close()
		_record = null
	var deadline := Time.get_ticks_msec() + 1000
	while OS.is_process_running(_pid) and Time.get_ticks_msec() < deadline:
		OS.delay_msec(5)
	if OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1
	_game = false
	contact_order_pending = false
	_inflight = -1
	_inflight_progress_at = -1
	_line_bytes.clear()
	_line_scan_at = 0


## 2.18: file a tick's earth_log_tail into world.earth_log.records by from_frame: the open record
## replaces the newest when it has the same from_frame, otherwise it is appended (records stay
## oldest first). A tail is never applied to a world without a full-state log.
static func take_earth_log_tail(w: Dictionary, tail: Variant) -> void:
	if not tail is Array or not w.get("earth_log") is Dictionary:
		return
	var recs: Array = w.earth_log.get("records", [])
	for r: Variant in tail:
		if not r is Dictionary:
			continue
		if not recs.is_empty() and int(recs[-1].get("from_frame", -1)) == int(r.get("from_frame", -2)):
			recs[-1] = r.duplicate(true)
		else:
			recs.append(r.duplicate(true))
	w.earth_log["records"] = recs
