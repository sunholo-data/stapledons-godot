class_name ErgosphereEscapeController
extends RefCounted
## Wave 11 Slice 2 (W11-2): Live 3-Act Ergosphere Escape & Solar System Flyby Controller.
##
## Drives the canonical opening sequence when launching a fresh Ergosphere Emergence voyage:
##   Act I   (0..8 s,  "kerr_escape"):         Accelerating out of the spinning 10 M_sun Kerr
##                                             black hole at 4.0 ly; r_rs climbs 5 -> 160 r_s
##                                             with real GPU kerr_sky.gdshader lensing.
##   Act II  (8..20 s, "relativistic_return"): Seamless handoff to flat-space SR sky at r_rs > 160;
##                                             relativistic Starbow cruise across 4.0 ly to Outer Sol.
##   Act III (20 s+,   "solar_flyby"):         Outer-to-inner planetary flyby showcase
##                                             (Neptune -> Saturn -> Jupiter -> Mars -> Earth 50,000 km).
##   Arrival ("earth_arrival" -> "complete"):  Sends {"k": "finish_escape_prologue"} to hand over
##                                             canonical 1 g / 20,000 kg helm control at Earth.
##
## Coordinates seamlessly with Slice 1's pure-AILANG "ergosphere_escape" scenario (and degrades
## cleanly if run standalone against a sim build without "ergosphere_escape") and Slice 3's
## SpirePrologueOverlay ("Next Flyby ->" calls skip_next_leg(); "Skip intro" calls skip_to_earth_orbit()).

signal phase_changed(phase: String)
signal leg_changed(leg_index: int, leg_id: String, leg_name: String)
signal escape_completed()
signal world_updated(world: Dictionary)

const SCENARIO := "ergosphere_escape"
const TICK_HZ := 20.0
const SECONDS_PER_YEAR := 31557600.0
const MINUTES_PER_YEAR := 365.25 * 24.0 * 60.0

const ACT1_DURATION_S := 8.0
const ACT2_DURATION_S := 12.0
const FLYBY_DWELL_S := 4.0
const FALLBACK_FLYBY_TRANSIT_S := 2.5

const KERR_START_R_RS := 5.0
const KERR_HANDOFF_R_RS := 160.0

const PHASE_KERR_ESCAPE := "kerr_escape"
const PHASE_RELATIVISTIC_RETURN := "relativistic_return"
const PHASE_SOLAR_FLYBY := "solar_flyby"
const PHASE_EARTH_ARRIVAL := "earth_arrival"
const PHASE_COMPLETE := "complete"

const DEFAULT_ITINERARY := [
	{"id": "neptune", "name": "Neptune", "kind": "body", "cruise_phi": 2.6466524123622457, "standoff_km": 92000.0},
	{"id": "saturn", "name": "Saturn", "kind": "body", "cruise_phi": 2.6466524123622457, "standoff_km": 220000.0},
	{"id": "jupiter", "name": "Jupiter", "kind": "body", "cruise_phi": 2.6466524123622457, "standoff_km": 260000.0},
	{"id": "mars", "name": "Mars", "kind": "body", "cruise_phi": 2.6466524123622457, "standoff_km": 25000.0},
	{"id": "earth", "name": "Earth", "kind": "body", "cruise_phi": 2.6466524123622457, "standoff_km": 50000.0},
]

var demo: Node = null
var sim: SimBridge = null
var backdrop: ArrivalKerrBackdrop = null

var using_sim_escape := false
var active := false
var complete := false
var paused := false
var in_flight := false
var escape_phase := PHASE_KERR_ESCAPE

var itinerary: Array = []
var leg_index := -1
var rogue_mass_msun := 10.0
var rogue_spin := 0.9
var emergence_ly := 4.0
var current_r_rs := KERR_START_R_RS
var current_v_zamo := 0.08

var act1_elapsed_s := 0.0
var act2_elapsed_s := 0.0
var leg_elapsed_s := 0.0
var dwell_left := 0.0

var visited_legs: Array[String] = []
var finish_intent_sent := false
var failed := ""

var _leg0_committed := false
var _leg_start_tau := 0.0
var _leg_plan_id := -1


func attach(host_demo: Node, bridge: SimBridge, kerr_backdrop: ArrivalKerrBackdrop) -> bool:
	demo = host_demo
	sim = bridge
	backdrop = kerr_backdrop
	failed = ""
	complete = false
	paused = false
	in_flight = false
	finish_intent_sent = false
	_leg0_committed = false
	_leg_start_tau = 0.0
	_leg_plan_id = -1
	visited_legs.clear()

	act1_elapsed_s = 0.0
	act2_elapsed_s = 0.0
	leg_elapsed_s = 0.0
	dwell_left = 0.0
	leg_index = -1
	escape_phase = PHASE_KERR_ESCAPE
	current_r_rs = KERR_START_R_RS
	current_v_zamo = 0.08

	var meta: Variant = bridge.world.get("ergosphere_escape", {}) if bridge != null and bridge.world is Dictionary else {}
	if meta is Dictionary and not (meta as Dictionary).is_empty() and (meta as Dictionary).get("legs", []) is Array and not ((meta as Dictionary).get("legs", []) as Array).is_empty():
		var m: Dictionary = meta
		using_sim_escape = true
		emergence_ly = float(m.get("emergence_ly", 4.0))
		rogue_mass_msun = float(m.get("rogue_mass_msun", 10.0))
		rogue_spin = float(m.get("rogue_spin", 0.9))
		itinerary = (m["legs"] as Array).duplicate(true)
	else:
		using_sim_escape = false
		emergence_ly = 4.0
		rogue_mass_msun = 10.0
		rogue_spin = 0.9
		itinerary = DEFAULT_ITINERARY.duplicate(true)

	active = true
	if backdrop != null:
		if demo != null and demo.get("sky") != null:
			backdrop.attach_sky(demo.sky)
		backdrop.configure(rogue_mass_msun, rogue_spin, KERR_START_R_RS, "%.0f M_sun Kerr Ergosphere" % rogue_mass_msun)
		if demo != null and demo.has_method("_kerr_bow_direction") and demo.has_method("_ship_up_world"):
			backdrop.set_sky_direction(demo._kerr_bow_direction(), demo._ship_up_world())
		backdrop.set_v_zamo(PackedFloat64Array([current_v_zamo, 0.0, 0.0]))
		backdrop.set_active(true)
	# Commit Leg 0 (4.0 ly -> Neptune return burn) at dtau = 0 during attach() so the ship is
	# committed from t = 0 (with beta = 0 at frame 0 for startup checks) and the first live
	# step() pays exactly 1 sim tick instead of plan+commit overhead.
	if not itinerary.is_empty():
		_leg0_committed = true
		if using_sim_escape and sim != null:
			_commit_leg(0, 0.0)
		else:
			leg_index = 0
			in_flight = true
	phase_changed.emit(escape_phase)
	return true


func is_active() -> bool:
	return active and not complete


func is_complete() -> bool:
	return complete


func current_leg_id() -> String:
	if leg_index < 0 or leg_index >= itinerary.size():
		return str(itinerary[0].get("id", "neptune")) if not itinerary.is_empty() else "earth"
	return str(itinerary[leg_index].get("id", ""))


func current_leg_name() -> String:
	if leg_index < 0 or leg_index >= itinerary.size():
		return str(itinerary[0].get("name", "Neptune")) if not itinerary.is_empty() else "Earth"
	return str(itinerary[leg_index].get("name", itinerary[leg_index].get("id", "")))


func status_line() -> String:
	match escape_phase:
		PHASE_KERR_ESCAPE:
			return "Escaping Rogue Kerr Well (%.1f ly) → Accelerating to Sol" % emergence_ly
		PHASE_RELATIVISTIC_RETURN:
			return "Relativistic Starbow Cruise → Approaching Outer Planets"
		PHASE_SOLAR_FLYBY:
			return "Solar System Approach · %s Flyby → Earth" % current_leg_name()
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return "Earth Orbit (50,000 km) · Helm Ready"
	return "Approaching Sol"


func where_text() -> String:
	match escape_phase:
		PHASE_KERR_ESCAPE:
			return "Escaping Kerr Ergosphere (r = %.1f r_s) · ACCELERATING" % current_r_rs
		PHASE_RELATIVISTIC_RETURN:
			var beta_val := float(sim.world.get("ship", {}).get("beta", 0.0)) if sim != null and sim.world is Dictionary else 0.0
			if beta_val > 0.9:
				return "→ Outer Sol · RELATIVISTIC CRUISE"
			return "→ Outer Sol · ACCELERATING"
		PHASE_SOLAR_FLYBY:
			if in_flight:
				return "→ %s · SOLAR APPROACH" % current_leg_name()
			return "%s Flyby · Solar System Approach" % current_leg_name()
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return "Near Earth · at rest"
	return "Approaching Sol"


## Abort the prologue controller cleanly without sending finish_escape_prologue
## (used when switching directly into Guided Voyage or Sgr A*).
func abort() -> void:
	active = false
	in_flight = false
	complete = true
	escape_phase = PHASE_COMPLETE
	if backdrop != null:
		backdrop.deactivate()


## Advance one 20 Hz controller tick.
func step(dt: float = 1.0 / TICK_HZ) -> bool:
	if not active or complete:
		return true
	if paused:
		if sim != null and not sim.queued.is_empty():
			return _send([], 0.0)
		return true
	if sim != null:
		if not sim.drain():
			failed = sim.last_error
			return false
	var step_dt := maxf(dt, 1.0 / TICK_HZ)

	# Commit Leg 0 (4.0 ly -> Neptune return burn) on the very first live step so the ship
	# accelerates immediately out of the Kerr ergosphere.
	if not _leg0_committed:
		_leg0_committed = true
		if not _commit_leg(0):
			return false

	match escape_phase:
		PHASE_KERR_ESCAPE:
			return _step_act1_kerr_escape(step_dt)
		PHASE_RELATIVISTIC_RETURN:
			return _step_act2_relativistic_return(step_dt)
		PHASE_SOLAR_FLYBY:
			return _step_act3_solar_flyby(step_dt)
		PHASE_EARTH_ARRIVAL:
			return _finish_escape()
	return true


func _step_act1_kerr_escape(dt: float) -> bool:
	act1_elapsed_s += dt
	var frac := clampf(act1_elapsed_s / ACT1_DURATION_S, 0.0, 1.0)
	var smooth := frac * frac * (3.0 - 2.0 * frac)
	current_r_rs = KERR_START_R_RS * pow(KERR_HANDOFF_R_RS / KERR_START_R_RS, smooth)

	var sim_ok := _step_flight_tick(dt)
	if not sim_ok:
		return false

	var ship_beta := float(sim.world.get("ship", {}).get("beta", 0.0)) if sim != null and sim.world is Dictionary else 0.0
	current_v_zamo = clampf(maxf(lerpf(0.08, 0.55, smooth), minf(ship_beta, 0.68)), 0.0, 0.72)

	if act1_elapsed_s >= ACT1_DURATION_S or current_r_rs >= KERR_HANDOFF_R_RS:
		current_r_rs = KERR_HANDOFF_R_RS + 1.0
		if backdrop != null:
			backdrop.set_escape_state(current_r_rs, PackedFloat64Array([current_v_zamo, 0.0, 0.0]), true)
		_set_phase(PHASE_RELATIVISTIC_RETURN)
		if using_sim_escape and not in_flight:
			# Leg 0 already arrived before Act I finished; transition directly to Neptune flyby.
			_enter_solar_flyby_at_leg(0)
	else:
		if backdrop != null:
			backdrop.set_escape_state(current_r_rs, PackedFloat64Array([current_v_zamo, 0.0, 0.0]), true)
	return true


func _step_act2_relativistic_return(dt: float) -> bool:
	act2_elapsed_s += dt
	if backdrop != null and backdrop.is_active():
		backdrop.deactivate()
	if not _step_flight_tick(dt):
		return false
	if using_sim_escape:
		if not in_flight:
			_enter_solar_flyby_at_leg(0)
	else:
		if act2_elapsed_s >= ACT2_DURATION_S:
			in_flight = false
			_enter_solar_flyby_at_leg(0)
	return true


func _step_act3_solar_flyby(dt: float) -> bool:
	if backdrop != null and backdrop.is_active():
		backdrop.deactivate()
	if in_flight:
		if not _step_flight_tick(dt):
			return false
		if not using_sim_escape:
			leg_elapsed_s += dt
			if leg_elapsed_s >= FALLBACK_FLYBY_TRANSIT_S:
				in_flight = false
				_on_leg_arrived()
		return true

	# Dwelling at the current planet (~4 s) before sequencing to the next flyby leg.
	if sim != null:
		if not _send([], dt / SECONDS_PER_YEAR):
			return false
	dwell_left = maxf(0.0, dwell_left - dt)
	if dwell_left <= 0.0:
		var next_idx := leg_index + 1
		if next_idx >= itinerary.size():
			return _finish_escape()
		return _commit_leg(next_idx)
	return true


## Skip forward to the next act or planetary flyby stop ("Next Flyby ->" button).
func skip_next_leg() -> bool:
	if not active or complete:
		return false
	if sim != null:
		sim.drain()
	if not _leg0_committed:
		_leg0_committed = true
		if not _commit_leg(0):
			return false

	match escape_phase:
		PHASE_KERR_ESCAPE:
			act1_elapsed_s = ACT1_DURATION_S
			current_r_rs = KERR_HANDOFF_R_RS + 1.0
			if backdrop != null:
				backdrop.deactivate()
			_set_phase(PHASE_RELATIVISTIC_RETURN)
			return true
		PHASE_RELATIVISTIC_RETURN:
			if backdrop != null and backdrop.is_active():
				backdrop.deactivate()
			if using_sim_escape and in_flight:
				if not _fast_forward_current_leg():
					return false
			else:
				act2_elapsed_s = ACT2_DURATION_S
				in_flight = false
			if escape_phase == PHASE_RELATIVISTIC_RETURN:
				_enter_solar_flyby_at_leg(0)
			return true
		PHASE_SOLAR_FLYBY:
			if in_flight:
				if using_sim_escape:
					return _fast_forward_current_leg()
				in_flight = false
				_on_leg_arrived()
				return true
			var next_idx := leg_index + 1
			if next_idx >= itinerary.size():
				return _finish_escape()
			if not _commit_leg(next_idx):
				return false
			if using_sim_escape and in_flight:
				return _fast_forward_current_leg()
			in_flight = false
			_on_leg_arrived()
			return true
		PHASE_EARTH_ARRIVAL:
			return _finish_escape()
	return false


## Immediately exit the escape prologue and jump cleanly into canonical 1 g Earth 50,000 km orbit
## (wired to "Skip intro" on SpirePrologueOverlay).
func skip_to_earth_orbit() -> bool:
	if complete:
		if backdrop != null and backdrop.is_active():
			backdrop.deactivate()
		return true
	return _finish_escape()


func _commit_leg(idx: int, initial_dtau: float = 1.0 / (TICK_HZ * SECONDS_PER_YEAR)) -> bool:
	if idx < 0 or idx >= itinerary.size():
		return _finish_escape()
	leg_index = idx
	leg_elapsed_s = 0.0
	in_flight = true
	var spec: Dictionary = itinerary[idx]
	if using_sim_escape and sim != null:
		if not sim.drain():
			failed = sim.last_error
			return false
		var intent := _body_intent(spec)
		if not _send([intent], 0.0):
			return false
		var plan_id := int(sim.world.get("journey", {}).get("plan_id", 0))
		_leg_plan_id = plan_id
		_leg_start_tau = float(sim.world.get("clock", {}).get("tau", 0.0))
		if not _send([{"k": "commit", "plan_id": plan_id}], maxf(initial_dtau, 0.0)):
			return false
		if str(sim.world.get("journey", {}).get("state", "")) == "arrived":
			in_flight = false
			_on_leg_arrived()
	if initial_dtau > 0.0:
		_cue_bow_view()
	leg_changed.emit(leg_index, current_leg_id(), current_leg_name())
	return true


func _step_flight_tick(dt: float) -> bool:
	if sim == null:
		return true
	if not using_sim_escape:
		return _send([], dt / SECONDS_PER_YEAR)
	if str(sim.world.get("journey", {}).get("state", "")) != "committed":
		in_flight = false
		return true

	var dtau := _compute_flight_dtau(dt)
	if not _send([], dtau):
		return false
	if str(sim.world.get("journey", {}).get("state", "")) == "arrived":
		in_flight = false
		_on_leg_arrived()
	return true


func _compute_flight_dtau(dt: float) -> float:
	var base_dtau := dt / SECONDS_PER_YEAR
	if sim == null or not (sim.world is Dictionary):
		return base_dtau
	var ship_phase := str(sim.world.get("ship", {}).get("phase", ""))
	var rem_yr := float(sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
	var plan: Dictionary = sim.world.get("journey", {}).get("plan", {}) if sim.world.get("journey", {}).get("plan") is Dictionary else {}
	var tau_now := float(sim.world.get("clock", {}).get("tau", 0.0))

	if leg_index == 0:
		if ship_phase == "boosting":
			if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > 12.0:
				var wall_left := maxf(ACT1_DURATION_S - act1_elapsed_s, 1.0)
				return clampf(rem_yr / (wall_left * TICK_HZ), base_dtau, 0.95)
			return base_dtau
		if ship_phase == "cruising":
			if rem_yr <= 0.0 and not plan.is_empty():
				var burn := float(plan.get("boost_minutes", 0.0)) / MINUTES_PER_YEAR
				var total := float(plan.get("ship_years", 0.0))
				rem_yr = maxf(0.0, (total - burn) - maxf(0.0, tau_now - _leg_start_tau))
			var wall_left := maxf(ACT2_DURATION_S - act2_elapsed_s, 0.5)
			var ticks_left := maxf(wall_left * TICK_HZ, 1.0)
			var step_yr := rem_yr / ticks_left if rem_yr > 0.0 else base_dtau
			if rem_yr > 0.0 and step_yr >= rem_yr:
				step_yr = rem_yr + maxf(rem_yr * 1.0e-9, 1.0e-18)
			return clampf(step_yr, base_dtau, 0.95)
		# Braking / final approach into Neptune
		if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > 12.0:
			return clampf(rem_yr / (3.0 * TICK_HZ), base_dtau, 0.95)
		return clampf(base_dtau * 2.0, base_dtau, 0.95)

	# In-system planetary flyby legs (Saturn, Jupiter, Mars, Earth): crisp real-time showcase.
	if ship_phase == "approaching":
		return base_dtau
	if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > 20.0:
		return clampf(rem_yr / (4.0 * TICK_HZ), base_dtau, 0.95)
	return clampf(base_dtau * 2.0, base_dtau, 0.95)


func _fast_forward_current_leg() -> bool:
	if sim == null or not using_sim_escape:
		in_flight = false
		return true
	if not sim.drain():
		failed = sim.last_error
		return false
	for _i in 240:
		if str(sim.world.get("journey", {}).get("state", "")) != "committed":
			break
		if not _send([], 0.0):
			return false
		if str(sim.world.get("journey", {}).get("state", "")) != "committed":
			break
		var left := float(sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
		var tau_now := float(sim.world.get("clock", {}).get("tau", 0.0))
		var step_dt: float
		if left > 0.0:
			step_dt = minf(left + maxf(left * 1.0e-9, maxf(absf(tau_now) * 4.0e-15, 1.0e-18)), 0.99)
		else:
			step_dt = 0.002
		if not _send([], step_dt):
			return false
	in_flight = str(sim.world.get("journey", {}).get("state", "")) == "committed"
	if not in_flight:
		_on_leg_arrived()
	return true


func _on_leg_arrived() -> void:
	var lid := current_leg_id()
	if not lid.is_empty() and not visited_legs.has(lid):
		visited_legs.append(lid)
	if leg_index == 0:
		if escape_phase == PHASE_KERR_ESCAPE:
			# Let Act I finish shrinking the Kerr backdrop naturally before switching phase.
			return
		_enter_solar_flyby_at_leg(0)
		return
	if leg_index >= itinerary.size() - 1 or lid == "earth":
		_finish_escape()
		return
	dwell_left = FLYBY_DWELL_S
	_cue_bow_view()
	leg_changed.emit(leg_index, lid, current_leg_name())


func _enter_solar_flyby_at_leg(idx: int) -> void:
	leg_index = idx
	in_flight = false
	dwell_left = FLYBY_DWELL_S
	var lid := current_leg_id()
	if not lid.is_empty() and not visited_legs.has(lid):
		visited_legs.append(lid)
	if backdrop != null and backdrop.is_active():
		backdrop.deactivate()
	_set_phase(PHASE_SOLAR_FLYBY)
	_cue_bow_view()
	leg_changed.emit(leg_index, lid, current_leg_name())


func _finish_escape() -> bool:
	_set_phase(PHASE_EARTH_ARRIVAL)
	if backdrop != null:
		backdrop.deactivate()
	if using_sim_escape and sim != null:
		if not sim.drain():
			failed = sim.last_error
			return false
		if not _send([{"k": "finish_escape_prologue"}], 0.0):
			return false
		finish_intent_sent = true
	active = false
	in_flight = false
	complete = true
	_set_phase(PHASE_COMPLETE)
	if demo != null:
		demo.last_stop = "Earth"
		demo.leg_from = "Earth"
		if demo.has_method("_apply_journey_world") and demo.get("journey_map") != null:
			demo._apply_journey_world()
			demo.journey_map.refresh()
	escape_completed.emit()
	return true


func _set_phase(next_phase: String) -> void:
	if escape_phase == next_phase:
		return
	escape_phase = next_phase
	phase_changed.emit(escape_phase)


func _cue_bow_view() -> void:
	if demo == null:
		return
	var dir_obj: Variant = demo.get("director")
	if dir_obj == null or bool(dir_obj.overridden):
		return
	var cons: Variant = demo.get("consoles")
	if cons != null and cons.get("command") != null and bool(cons.command.visible):
		return
	if dir_obj.has_method("walk_level") and dir_obj.walk_level():
		dir_obj.walk("bow")


static func _body_intent(spec: Dictionary) -> Dictionary:
	var intent := SimBridge.body_plan(
		str(spec.get("id", "earth")),
		float(spec.get("cruise_phi", 2.6466524123622457)),
		{"mode": "stop", "standoff_km": float(spec.get("standoff_km", 50000.0))}
	)
	if spec.has("timing") and spec["timing"] is Dictionary:
		intent["timing"] = (spec["timing"] as Dictionary).duplicate(true)
	return intent


func _send(intents: Array, dtau: float) -> bool:
	if sim == null:
		return true
	sim.intent_source = "tour" if not intents.is_empty() else "tick"
	if not sim.send(intents, dtau, false):
		failed = sim.last_error
		return false
	if not sim.caller_refused().is_empty():
		failed = str(sim.caller_refused())
		return false
	world_updated.emit(sim.world)
	return true
