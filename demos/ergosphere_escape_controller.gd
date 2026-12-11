class_name ErgosphereEscapeController
extends RefCounted
## Wave 12 Slice 1 (W12-1): Multi-Orbit Kerr Linger, Periapsis Frame-Dragging Slingshot
## Maneuver to Sol, and Continuous 3D Non-Stop Saturn Flyby -> Earth Return Controller.
##
## Drives the canonical opening sequence when launching a fresh Ergosphere Emergence voyage:
##   Act I-A (0..24 s, "kerr_orbit"):          3 sweeping prograde orbits spiraling gently inward
##                                             from 4.4 r_s to close periapsis 2.45 r_s around the
##                                             10 M_sun s=0.9 Kerr hole (optional Hold Orbit lingers
##                                             indefinitely near 3.0 r_s). Real BPT72 prograde ZAMO
##                                             orbital speed & float64 Galactic attitude rotation
##                                             revolve the Milky Way 3x behind the lensing shadow.
##   Act I-B (12 s,    "kerr_slingshot"):      Penrose/Oberth frame-dragging periapsis slingshot
##                                             whip that lands C1-smoothly onto Sol's return vector,
##                                             rockets r_rs from 2.45 -> 180 r_s continuously, and
##                                             accelerates past 0.99c (gamma > 50) for a seamless
##                                             zero-pop handoff to flat-space SR.
##   Act II  (~10 s,   "relativistic_return"): Seamless handoff to flat-space SR sky at r_rs > 180;
##                                             relativistic Starbow cruise across ~4.38 ly to Outer Sol.
##   Act III (~18 s,   "solar_flyby"):         Single-leg continuous NON-STOP 3D Saturn ring flyby
##                                             (slowing gently near Saturn so ringed Saturn & Titan
##                                             swell and sweep past the bow window with zero pauses)
##                                             -> inner Sol glide -> smooth >= 40-tick deceleration
##                                             to beta = 0 at Earth 50,000 km! (Also preserves
##                                             compatibility with multi-leg itineraries.)
##   Arrival ("earth_arrival" -> "complete"):  Sends {"k": "finish_escape_prologue"} to hand over
##                                             canonical 1 g / 20,000 kg helm control at Earth.

signal phase_changed(phase: String)
signal leg_changed(leg_index: int, leg_id: String, leg_name: String)
signal escape_completed()
signal world_updated(world: Dictionary)

const SCENARIO := "ergosphere_escape"
const TICK_HZ := 20.0
const SECONDS_PER_YEAR := 31557600.0
const MINUTES_PER_YEAR := 365.25 * 24.0 * 60.0
const C_KM_PER_S := 299792.458
const AU_KM := 149597870.7
const LY_KM := 9460730472580.8

const ORBIT_DURATION_S := 45.0
const SLINGSHOT_DURATION_S := 15.0
const ACT1_DURATION_S := ORBIT_DURATION_S + SLINGSHOT_DURATION_S
const ACT2_DURATION_S := 60.0
const ACT2_SINGLE_LEG_DURATION_S := 60.0
const FLYBY_SINGLE_LEG_DURATION_S := 180.0
const FLYBY_GRAND_TOUR_DURATION_S := 180.0
const FLYBY_DWELL_S := 4.0
const FALLBACK_FLYBY_TRANSIT_S := 2.5

const SOLAR_FLYBY_ENTER_AU := 15.5
const SATURN_SLOW_RADIUS_KM := 8000000.0
const SATURN_VISIT_RADIUS_KM := 5000000.0
const SATURN_FOCUS_RADIUS_KM := 3500000.0
const EARTH_BRAKE_MIN_TICKS := 120
const FLYBY_MAX_ANGULAR_RAD_TICK := 0.0018
const FLYBY_MIN_DTAU_YR := 1.0e-11
const FLYBY_GAZE_MAX_SLEW_RAD_S := 3.5
const GRAND_TOUR_B_MIN_KM := {
	"saturn": 240000.0,
	"jupiter": 280000.0,
	"mars": 28000.0,
	"earth": 50000.0,
}

const GRAND_TOUR_STOPS := [
	{"id": "saturn", "name": "Saturn", "u_pass": 0.18, "u_enter": 0.00, "slow_km": 8000000.0, "visit_km": 5000000.0, "focus_km": 3500000.0, "approach_km": 15000000.0, "max_step_km": 220000.0},
	{"id": "jupiter", "name": "Jupiter", "u_pass": 0.52, "u_enter": 0.44, "slow_km": 9000000.0, "visit_km": 5500000.0, "focus_km": 4000000.0, "approach_km": 18000000.0, "max_step_km": 250000.0},
	{"id": "mars", "name": "Mars", "u_pass": 0.78, "u_enter": 0.72, "slow_km": 2200000.0, "visit_km": 1400000.0, "focus_km": 1000000.0, "approach_km": 8000000.0, "max_step_km": 32000.0},
]

const TARGET_ORBITS := 3
const KERR_START_R_RS := 4.4
const KERR_PERIAPSIS_R_RS := 2.45
const KERR_HOLD_R_RS := 3.0
const KERR_HANDOFF_R_RS := 180.0
const HOLD_ORBIT_OMEGA_RAD_S := TAU / 28.0
const ORBIT_SIM_DTAU_YR := 1.0e-15

const PHASE_KERR_ORBIT := "kerr_orbit"
const PHASE_KERR_SLINGSHOT := "kerr_slingshot"
const PHASE_KERR_ESCAPE := PHASE_KERR_ORBIT
const PHASE_RELATIVISTIC_RETURN := "relativistic_return"
const PHASE_SOLAR_FLYBY := "solar_flyby"
const PHASE_EARTH_ARRIVAL := "earth_arrival"
const PHASE_COMPLETE := "complete"

const DEFAULT_ITINERARY := [
	{
		"id": "earth",
		"name": "Earth",
		"kind": "body",
		"cruise_phi": 2.6466524123622457,
		"standoff_km": 50000.0,
		"timing": {
			"boost_s": 12.0,
			"cruise_s": 500000.0,
			"approach_s": 220000.0,
			"approach_deg": 0.00042,
		},
	},
]

var demo: Node = null
var sim: SimBridge = null
var backdrop: ArrivalKerrBackdrop = null

var using_sim_escape := false
var active := false
var complete := false
var paused := false:
	set(v):
		if paused == v:
			return
		paused = v
		if paused and can_interpolate_flight() and not _interp_showing_curr:
			_apply_interp_to_demo(1.0)
var in_flight := false
var hold_orbit := false
var escape_phase := PHASE_KERR_ORBIT

var itinerary: Array = []
var leg_index := -1
var rogue_mass_msun := 10.0
var rogue_spin := 0.9
var emergence_ly := 3.995
var current_r_rs := KERR_START_R_RS
var current_v_zamo := 0.35
var current_v_zamo_vec := PackedFloat64Array([-0.03, 0.0, 0.35])
var current_bow_dir_gltf := ArrivalKerrBackdrop.DEFAULT_BOW_DIR

var orbit_angle_rad := 0.0
var orbit_angular_vel_rad_s := 0.0
var orbit_elapsed_s := 0.0
var slingshot_elapsed_s := 0.0
var act1_elapsed_s := 0.0
var act2_elapsed_s := 0.0
var flyby_elapsed_s := 0.0
var leg_elapsed_s := 0.0
var dwell_left := 0.0

var visited_legs: Array[String] = []
var finish_intent_sent := false
var failed := ""

var _leg0_committed := false
var _leg_start_tau := 0.0
var _leg_plan_id := -1

# Single-leg continuous non-stop Grand Tour (Saturn -> Jupiter -> Mars -> Earth) state.
var flyby_bodies: Array[String] = ["saturn", "jupiter", "mars", "earth"]
var _flyby_passed: Dictionary = {"saturn": false, "jupiter": false, "mars": false}
var _flyby_min_dist_km: Dictionary = {"saturn": INF, "jupiter": INF, "mars": INF}
var _flyby_approach_total_yr := 0.0
var _flyby_focus_id := "saturn"
var _flyby_close_spectacle := false
var _earth_brake_ticks_done := 0
var _earth_brake_ticks_total := 0
var _phase_focus_elapsed_s := 0.0
var _measured_flyby_km_per_yr := 0.0
var _ema_du_per_sec := 1.0 / FLYBY_GRAND_TOUR_DURATION_S
var _flyby_gaze_gal := PackedFloat64Array()

# Lightweight float64 1-tick interpolation buffer for smooth 60/120-FPS flight rendering.
var _prev_interp_state: Dictionary = {}
var _curr_interp_state: Dictionary = {}
var _last_interp_tick := -1
var _interp_showing_curr := true

# Float64 orthonormal equatorial orbital basis in Galactic coordinates anchored to Sol:
# _e1 = to_sol_gal (forward), _j_spin = up_sol (spin axis), _e2 = _j_spin x _e1 (prograde tangent).
var _sol_basis := PackedFloat64Array()
var _e1 := PackedFloat64Array([0.0, -0.6, -0.8])
var _e2 := PackedFloat64Array([1.0, 0.0, 0.0])
var _j_spin := PackedFloat64Array([0.0, 0.8, -0.6])
var _orbit_mean_omega_kerr := 1.0

var _slingshot_start_angle := 0.0
var _slingshot_target_angle := TAU
var _slingshot_start_omega := HOLD_ORBIT_OMEGA_RAD_S
var _slingshot_start_r_rs := KERR_PERIAPSIS_R_RS
var _slingshot_start_v_zamo := PackedFloat64Array([0.05, 0.0, 0.58])
var _slingshot_start_bow_yaw_rad := 0.0


func attach(host_demo: Node, bridge: SimBridge, kerr_backdrop: ArrivalKerrBackdrop) -> bool:
	demo = host_demo
	sim = bridge
	backdrop = kerr_backdrop
	failed = ""
	complete = false
	paused = false
	in_flight = false
	hold_orbit = false
	finish_intent_sent = false
	_leg0_committed = false
	_leg_start_tau = 0.0
	_leg_plan_id = -1
	visited_legs.clear()

	orbit_angle_rad = 0.0
	orbit_elapsed_s = 0.0
	slingshot_elapsed_s = 0.0
	act1_elapsed_s = 0.0
	act2_elapsed_s = 0.0
	flyby_elapsed_s = 0.0
	leg_elapsed_s = 0.0
	dwell_left = 0.0
	leg_index = -1
	escape_phase = PHASE_KERR_ORBIT
	current_r_rs = KERR_START_R_RS
	current_bow_dir_gltf = ArrivalKerrBackdrop.DEFAULT_BOW_DIR
	_phase_focus_elapsed_s = 0.0
	_reset_interp_snapshots()

	_reset_grand_tour_state()

	var meta: Variant = bridge.world.get("ergosphere_escape", {}) if bridge != null and bridge.world is Dictionary else {}
	if meta is Dictionary and not (meta as Dictionary).is_empty() and (meta as Dictionary).get("legs", []) is Array and not ((meta as Dictionary).get("legs", []) as Array).is_empty():
		var m: Dictionary = meta
		using_sim_escape = true
		emergence_ly = float(m.get("emergence_ly", 3.995))
		rogue_mass_msun = float(m.get("rogue_mass_msun", 10.0))
		rogue_spin = float(m.get("rogue_spin", 0.9))
		itinerary = (m["legs"] as Array).duplicate(true)
		var fb_v: Variant = m.get("flyby_bodies", [])
		if fb_v is Array and not (fb_v as Array).is_empty():
			flyby_bodies.clear()
			for b_id: Variant in (fb_v as Array):
				flyby_bodies.append(str(b_id))
	else:
		using_sim_escape = false
		emergence_ly = 3.995
		rogue_mass_msun = 10.0
		rogue_spin = 0.9
		itinerary = DEFAULT_ITINERARY.duplicate(true)
		flyby_bodies = ["saturn", "jupiter", "mars", "earth"]

	_init_orbital_frame()
	var u0 := 2.0 * current_r_rs
	var v_phi0 := clampf(Kerr.orbit_local_speed_kerr(u0, rogue_spin, 1.0), 0.0, 0.85)
	var v_r0 := -0.03
	current_v_zamo_vec = PackedFloat64Array([v_r0, 0.0, v_phi0])
	current_v_zamo = sqrt(v_r0 * v_r0 + v_phi0 * v_phi0)
	orbit_angular_vel_rad_s = _orbit_omega_rad_s(current_r_rs)

	active = true
	if backdrop != null:
		if demo != null and demo.get("sky") != null:
			backdrop.attach_sky(demo.sky)
		backdrop.configure(rogue_mass_msun, rogue_spin, current_r_rs, "%.0f M_sun Kerr Ergosphere" % rogue_mass_msun)
		backdrop.set_sky_direction(current_hole_dir_world(), current_spin_axis_world())
		backdrop.set_v_zamo(current_v_zamo_vec)
		backdrop.set_active(true)
	# Commit Leg 0 at dtau = 0 during attach() so the ship is committed from t = 0
	# (with beta = 0 at frame 0 for startup checks) and the first live step() pays
	# exact 1 sim tick instead of plan+commit overhead.
	if not itinerary.is_empty():
		_leg0_committed = true
		if using_sim_escape and sim != null:
			_commit_leg(0, 0.0)
		else:
			leg_index = 0
			in_flight = true
	phase_changed.emit(escape_phase)
	return true


func is_single_leg_flyby() -> bool:
	return itinerary.size() == 1 and str(itinerary[0].get("id", "")) == "earth"


func _init_orbital_frame() -> void:
	var h_vec := PackedFloat64Array([0.0, -0.6, -0.8])
	if sim != null and sim.world is Dictionary:
		var ship_d: Variant = sim.world.get("ship", {})
		if ship_d is Dictionary:
			var hd: Variant = (ship_d as Dictionary).get("heading", {})
			if hd is Dictionary:
				var hx := float((hd as Dictionary).get("x", 0.0))
				var hy := float((hd as Dictionary).get("y", 0.0))
				var hz := float((hd as Dictionary).get("z", 0.0))
				var hm := sqrt(hx * hx + hy * hy + hz * hz)
				if hm > 1.0e-9 and is_finite(hm):
					h_vec = PackedFloat64Array([hx / hm, hy / hm, hz / hm])
	var sb := ShipFrame.ship_basis(h_vec)
	if sb.size() != 9:
		sb = ShipFrame.ship_basis(PackedFloat64Array([0.0, -0.6, -0.8]))
	_sol_basis = sb
	# ShipFrame.ship_basis returns columns [X, Y, Z] with Z = forward (e1), Y = up (j_spin),
	# and X = Y x Z = j_spin x e1 = e2 (prograde tangent).
	_e2 = PackedFloat64Array([sb[0], sb[1], sb[2]])
	_j_spin = PackedFloat64Array([sb[3], sb[4], sb[5]])
	_e1 = PackedFloat64Array([sb[6], sb[7], sb[8]])

	# Compute exact mean BPT72 orbital frequency over the 24 s inward spiral (4.4 -> 2.45 r_s)
	# so integrating omega(r) over ORBIT_DURATION_S sweeps exact TARGET_ORBITS * TAU radians.
	var acc := 0.0
	var n_quad := 64
	for i in n_quad:
		var f := (float(i) + 0.5) / float(n_quad)
		var r_f := _orbit_radius_at_frac(f)
		acc += Kerr.orbit_omega_kerr(2.0 * r_f, rogue_spin, 1.0)
	_orbit_mean_omega_kerr = maxf(acc / float(n_quad), 1.0e-6)


static func _orbit_radius_at_frac(frac: float) -> float:
	var f := clampf(frac, 0.0, 1.0)
	var smooth := f * f * (3.0 - 2.0 * f)
	return lerpf(KERR_START_R_RS, KERR_PERIAPSIS_R_RS, smooth)


func _orbit_radius_at_elapsed(elapsed_s: float) -> float:
	return _orbit_radius_at_frac(elapsed_s / ORBIT_DURATION_S)


func _orbit_omega_rad_s(r_rs_val: float) -> float:
	var u := 2.0 * maxf(r_rs_val, 2.05)
	var om := Kerr.orbit_omega_kerr(u, rogue_spin, 1.0)
	var mean_rate := float(TARGET_ORBITS) * TAU / ORBIT_DURATION_S
	return mean_rate * (om / _orbit_mean_omega_kerr)


func _orbit_bow_dir(theta: float) -> Vector3:
	var sway_rad := deg_to_rad(6.0 * sin(theta))
	return ArrivalKerrBackdrop.DEFAULT_BOW_DIR.rotated(Vector3.UP, sway_rad).normalized()


func _slingshot_angle_at(u: float) -> float:
	var t := clampf(u, 0.0, 1.0)
	var delta_theta := _slingshot_target_angle - _slingshot_start_angle
	var m0 := _slingshot_start_omega * SLINGSHOT_DURATION_S
	var one_m := 1.0 - t
	# C1 cubic Hermite spline: theta(0)=start, theta'(0)=m0, theta(1)=target, theta'(1)=0.
	return _slingshot_start_angle + delta_theta * (t * t * (3.0 - 2.0 * t)) + m0 * t * one_m * one_m


func _slingshot_radius_at(u: float) -> float:
	var t := clampf(u, 0.0, 1.0)
	var r_end := KERR_HANDOFF_R_RS + 1.0
	if _slingshot_start_r_rs > KERR_PERIAPSIS_R_RS + 0.02:
		if t < 0.15:
			var df := t / 0.15
			var s_dive := df * df * (3.0 - 2.0 * df)
			return lerpf(_slingshot_start_r_rs, KERR_PERIAPSIS_R_RS, s_dive)
		var w := (t - 0.15) / 0.85
		return KERR_PERIAPSIS_R_RS * pow(r_end / KERR_PERIAPSIS_R_RS, pow(w, 1.65))
	var r0 := maxf(_slingshot_start_r_rs, KERR_PERIAPSIS_R_RS)
	return r0 * pow(r_end / r0, pow(t, 1.65))


func _slingshot_v_zamo_at(u: float) -> PackedFloat64Array:
	var t := clampf(u, 0.0, 1.0)
	var smooth := t * t * (3.0 - 2.0 * t)
	var vr := lerpf(maxf(_slingshot_start_v_zamo[0], 0.05), 0.78, smooth)
	var vphi := lerpf(clampf(_slingshot_start_v_zamo[2], 0.25, 0.65), 0.22, smooth)
	var mag := sqrt(vr * vr + vphi * vphi)
	if mag > 0.86:
		var sc := 0.86 / mag
		vr *= sc
		vphi *= sc
	return PackedFloat64Array([vr, 0.0, vphi])


func _slingshot_bow_dir(u: float) -> Vector3:
	var t := clampf(u, 0.0, 1.0)
	var smooth := t * t * (3.0 - 2.0 * t)
	# Sweeps ~28 deg laterally across the wide Bridge bow dome as the ship flings past the hole.
	var yaw := lerpf(_slingshot_start_bow_yaw_rad, deg_to_rad(28.0), smooth)
	return ArrivalKerrBackdrop.DEFAULT_BOW_DIR.rotated(Vector3.UP, yaw).normalized()


func is_active() -> bool:
	return active and not complete


func is_complete() -> bool:
	return complete


func set_hold_orbit(on: bool) -> void:
	hold_orbit = on


func toggle_hold_orbit() -> bool:
	hold_orbit = not hold_orbit
	return hold_orbit


func set_paused(on: bool) -> void:
	paused = on


func toggle_pause() -> bool:
	paused = not paused
	return paused


func phase_focus_elapsed_s() -> float:
	return _phase_focus_elapsed_s


func current_orbit_number() -> int:
	var n := int(floor(maxf(orbit_angle_rad, 0.0) / TAU)) + 1
	if not hold_orbit and escape_phase == PHASE_KERR_ORBIT:
		return mini(maxi(n, 1), TARGET_ORBITS)
	return maxi(n, 1)


func total_orbits() -> int:
	return TARGET_ORBITS


func has_custom_attitude() -> bool:
	if not is_active():
		return false
	if escape_phase == PHASE_KERR_ORBIT or escape_phase == PHASE_KERR_SLINGSHOT:
		return true
	return escape_phase == PHASE_SOLAR_FLYBY and is_single_leg_flyby()


func attitude_basis_at(theta: float) -> PackedFloat64Array:
	if _sol_basis.size() != 9:
		return PackedFloat64Array()
	var c := cos(theta)
	var s := sin(theta)
	return PackedFloat64Array([
		c * _e2[0] - s * _e1[0],
		c * _e2[1] - s * _e1[1],
		c * _e2[2] - s * _e1[2],
		_j_spin[0],
		_j_spin[1],
		_j_spin[2],
		c * _e1[0] + s * _e2[0],
		c * _e1[1] + s * _e2[1],
		c * _e1[2] + s * _e2[2],
	])


func current_attitude_basis() -> PackedFloat64Array:
	if escape_phase == PHASE_SOLAR_FLYBY and is_single_leg_flyby():
		var g := _flyby_gaze_gal
		if g.size() != 3:
			g = _compute_flyby_target_gaze(_metrics_world({}), _grand_tour_u())
			_flyby_gaze_gal = g
		var b := ShipFrame.ship_basis(g)
		if b.size() == 9:
			return b
	return attitude_basis_at(orbit_angle_rad)


static func _smoothstep5(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(edge1 - edge0, 1.0e-9), 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _vec64_norm(v: PackedFloat64Array) -> PackedFloat64Array:
	if v.size() != 3:
		return PackedFloat64Array()
	var n := sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
	if not (n > 1.0e-12) or not is_finite(n):
		return PackedFloat64Array()
	return PackedFloat64Array([v[0] / n, v[1] / n, v[2] / n])


func _vec64_slerp_dir(a: PackedFloat64Array, b: PackedFloat64Array, t: float) -> PackedFloat64Array:
	var u := clampf(t, 0.0, 1.0)
	if a.size() != 3:
		return _vec64_norm(b)
	if b.size() != 3:
		return _vec64_norm(a)
	var dot_v := clampf(a[0] * b[0] + a[1] * b[1] + a[2] * b[2], -1.0, 1.0)
	if dot_v > 0.999999:
		return _vec64_norm(PackedFloat64Array([
			a[0] + (b[0] - a[0]) * u,
			a[1] + (b[1] - a[1]) * u,
			a[2] + (b[2] - a[2]) * u,
		]))
	if dot_v < -0.999999:
		# Rotate 180 deg smoothly around an orthogonal spin/up axis.
		var ax := _j_spin if _j_spin.size() == 3 else PackedFloat64Array([0.0, 0.0, 1.0])
		var px := ax[1] * a[2] - ax[2] * a[1]
		var py := ax[2] * a[0] - ax[0] * a[2]
		var pz := ax[0] * a[1] - ax[1] * a[0]
		var pn := sqrt(px * px + py * py + pz * pz)
		if pn < 1.0e-6:
			px = -a[1]
			py = a[0]
			pz = 0.0
			pn = maxf(sqrt(px * px + py * py + pz * pz), 1.0e-6)
		px /= pn
		py /= pn
		pz /= pn
		var ang := PI * u
		var ca := cos(ang)
		var sa := sin(ang)
		return _vec64_norm(PackedFloat64Array([a[0] * ca + px * sa, a[1] * ca + py * sa, a[2] * ca + pz * sa]))
	var theta := acos(dot_v)
	var s := sin(theta)
	var w0 := sin((1.0 - u) * theta) / s
	var w1 := sin(u * theta) / s
	return _vec64_norm(PackedFloat64Array([
		w0 * a[0] + w1 * b[0],
		w0 * a[1] + w1 * b[1],
		w0 * a[2] + w1 * b[2],
	]))


func _vec64_slew_dir(curr: PackedFloat64Array, target: PackedFloat64Array, dt: float) -> PackedFloat64Array:
	if curr.size() != 3:
		return target
	if target.size() != 3 or dt <= 0.0:
		return curr
	var dot_v := clampf(curr[0] * target[0] + curr[1] * target[1] + curr[2] * target[2], -1.0, 1.0)
	var ang := acos(dot_v)
	if ang <= 1.0e-6:
		return target
	var max_step := FLYBY_GAZE_MAX_SLEW_RAD_S * dt
	var desired_step := minf(ang * (1.0 - exp(-5.5 * dt)), max_step)
	return _vec64_slerp_dir(curr, target, clampf(desired_step / ang, 0.0, 1.0))


static func _body_dir_gal_in_world(w: Dictionary, body_id: String) -> PackedFloat64Array:
	if w.is_empty():
		return PackedFloat64Array()
	var sys_v: Variant = w.get("system")
	if not (sys_v is Dictionary):
		return PackedFloat64Array()
	var bodies_v: Variant = (sys_v as Dictionary).get("bodies")
	if not (bodies_v is Array):
		return PackedFloat64Array()
	for row_v: Variant in (bodies_v as Array):
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		if str(row.get("id", "")) != body_id:
			continue
		var rk_v: Variant = row.get("rel_km")
		if rk_v is Dictionary:
			var rk: Dictionary = rk_v as Dictionary
			return _vec64_norm(PackedFloat64Array([float(rk.get("x", 0.0)), float(rk.get("y", 0.0)), float(rk.get("z", 0.0))]))
	return PackedFloat64Array()


func _ship_heading_gal_in_world(w: Dictionary) -> PackedFloat64Array:
	if not w.is_empty():
		var ship_v: Variant = w.get("ship")
		if ship_v is Dictionary:
			var hd_v: Variant = (ship_v as Dictionary).get("heading")
			if hd_v is Dictionary:
				var hd: Dictionary = hd_v as Dictionary
				var u := _vec64_norm(PackedFloat64Array([float(hd.get("x", 0.0)), float(hd.get("y", 0.0)), float(hd.get("z", 0.0))]))
				if u.size() == 3:
					return u
	return _e1.duplicate()


## Automatic sunlit target-tracking gaze during the Grand Tour flyby:
## tracks each planet from approach through closest pass and looks BACK astern
## at its full-sunlit dayside before smoothly panning to the next world.
func _compute_flyby_target_gaze(w: Dictionary, u: float) -> PackedFloat64Array:
	var fwd := _ship_heading_gal_in_world(w)
	var d_sat := _body_dir_gal_in_world(w, "saturn")
	if d_sat.size() != 3:
		d_sat = fwd
	var d_jup := _body_dir_gal_in_world(w, "jupiter")
	if d_jup.size() != 3:
		d_jup = fwd
	var d_mar := _body_dir_gal_in_world(w, "mars")
	if d_mar.size() != 3:
		d_mar = fwd
	var d_ear := _body_dir_gal_in_world(w, "earth")
	if d_ear.size() != 3:
		d_ear = fwd
	if u < 0.04:
		return fwd
	if u < 0.10:
		return _vec64_slerp_dir(fwd, d_sat, _smoothstep5(0.04, 0.10, u))
	if u < 0.28:
		return d_sat
	if u < 0.36:
		return _vec64_slerp_dir(d_sat, d_jup, _smoothstep5(0.28, 0.36, u))
	if u < 0.62:
		return d_jup
	if u < 0.69:
		return _vec64_slerp_dir(d_jup, d_mar, _smoothstep5(0.62, 0.69, u))
	if u < 0.86:
		return d_mar
	if u < 0.93:
		return _vec64_slerp_dir(d_mar, d_ear, _smoothstep5(0.86, 0.93, u))
	return d_ear


func _update_flyby_gaze(dt: float, w: Dictionary) -> void:
	var target := _compute_flyby_target_gaze(w, _grand_tour_u_in_world(w))
	if _flyby_gaze_gal.size() != 3:
		_flyby_gaze_gal = target
	else:
		_flyby_gaze_gal = _vec64_slew_dir(_flyby_gaze_gal, target, dt)


func _world_dir_from_gltf_at(gltf_dir: Vector3, theta: float) -> Vector3:
	var basis := attitude_basis_at(theta)
	if basis.size() != 9:
		return Vector3(0.0, 0.0, -1.0)
	var ship_v := PackedFloat64Array(ShipCamera.ship_vector(gltf_dir.normalized()))
	var gal := ShipFrame.to_galactic(basis, ship_v)
	return SkyFrame.to_world(Vector3(gal[0], gal[1], gal[2])).normalized()


func current_hole_dir_world() -> Vector3:
	return _world_dir_from_gltf_at(current_bow_dir_gltf, orbit_angle_rad)


func current_spin_axis_world() -> Vector3:
	return SkyFrame.to_world(Vector3(_j_spin[0], _j_spin[1], _j_spin[2])).normalized()


func trigger_slingshot() -> bool:
	if not active or complete or escape_phase != PHASE_KERR_ORBIT:
		return false
	hold_orbit = false
	slingshot_elapsed_s = 0.0
	_slingshot_start_angle = orbit_angle_rad
	_slingshot_start_omega = maxf(orbit_angular_vel_rad_s, HOLD_ORBIT_OMEGA_RAD_S * 0.5)
	var m0 := _slingshot_start_omega * SLINGSHOT_DURATION_S
	# Guarantee delta_theta >= 0.45 * m0 > m0 / 3 so the C1 cubic Hermite arc is strictly
	# prograde monotonic with zero overshoot and lands on an exact multiple of TAU.
	var min_arc := maxf(0.55 * TAU, 0.45 * m0)
	var next_turns: float = float(ceil((_slingshot_start_angle + min_arc) / TAU))
	_slingshot_target_angle = next_turns * TAU
	_slingshot_start_r_rs = current_r_rs
	_slingshot_start_v_zamo = current_v_zamo_vec.duplicate()
	_slingshot_start_bow_yaw_rad = deg_to_rad(6.0 * sin(orbit_angle_rad))
	_set_phase(PHASE_KERR_SLINGSHOT)
	return true


func can_interpolate_flight() -> bool:
	if not is_active():
		return false
	if escape_phase != PHASE_RELATIVISTIC_RETURN and escape_phase != PHASE_SOLAR_FLYBY:
		return false
	if _prev_interp_state.is_empty() or _curr_interp_state.is_empty():
		return false
	return str(_prev_interp_state.get("journey_state", "")) == "committed" and str(_curr_interp_state.get("journey_state", "")) == "committed"


func _reset_interp_snapshots(keep_curr_from_sim: bool = false) -> void:
	_prev_interp_state = {}
	_curr_interp_state = {}
	_last_interp_tick = -1
	_interp_showing_curr = true
	if keep_curr_from_sim and sim != null and sim.world is Dictionary and not sim.world.is_empty():
		_curr_interp_state = _capture_interp_snapshot(sim.world)
		_last_interp_tick = int(sim.world.get("tick", -1))


static func _capture_interp_snapshot(world: Dictionary) -> Dictionary:
	var clk_v: Variant = world.get("clock")
	var clk: Dictionary = clk_v as Dictionary if clk_v is Dictionary else {}
	var ship_v: Variant = world.get("ship")
	var ship_d: Dictionary = ship_v as Dictionary if ship_v is Dictionary else {}
	var pos_v: Variant = ship_d.get("pos")
	var pos_d: Dictionary = pos_v as Dictionary if pos_v is Dictionary else {}
	var hd_v: Variant = ship_d.get("heading")
	var hd_d: Dictionary = hd_v as Dictionary if hd_v is Dictionary else {}
	var jrn_v: Variant = world.get("journey")
	var jrn_d: Dictionary = jrn_v as Dictionary if jrn_v is Dictionary else {}
	var cons_v: Variant = world.get("consequence")
	var cons_d: Dictionary = cons_v as Dictionary if cons_v is Dictionary else {}
	var bodies_map: Dictionary = {}
	var sys_v: Variant = world.get("system")
	if sys_v is Dictionary:
		var bodies_v: Variant = (sys_v as Dictionary).get("bodies")
		if bodies_v is Array:
			for row_v: Variant in (bodies_v as Array):
				if not (row_v is Dictionary):
					continue
				var row: Dictionary = row_v as Dictionary
				var bid := str(row.get("id", ""))
				if bid.is_empty():
					continue
				var rk_v: Variant = row.get("rel_km")
				var rk: Dictionary = rk_v as Dictionary if rk_v is Dictionary else {}
				var sd_v: Variant = row.get("sun_dir")
				var sd: Dictionary = sd_v as Dictionary if sd_v is Dictionary else {}
				bodies_map[bid] = {
					"rel_km": PackedFloat64Array([float(rk.get("x", 0.0)), float(rk.get("y", 0.0)), float(rk.get("z", 0.0))]),
					"sun_dir": PackedFloat64Array([float(sd.get("x", 0.0)), float(sd.get("y", 0.0)), float(sd.get("z", 0.0))]),
					"phase_deg": float(row.get("phase_deg", 0.0)),
				}
	return {
		"journey_state": str(jrn_d.get("state", "")),
		"tau": float(clk.get("tau", 0.0)),
		"t": float(clk.get("t", 0.0)),
		"year": float(clk.get("year", 0.0)),
		"age": float(clk.get("age", 0.0)),
		"ship_phase": str(ship_d.get("phase", "")),
		"ship_pos": PackedFloat64Array([float(pos_d.get("x", 0.0)), float(pos_d.get("y", 0.0)), float(pos_d.get("z", 0.0))]),
		"ship_heading": PackedFloat64Array([float(hd_d.get("x", 0.0)), float(hd_d.get("y", 0.0)), float(hd_d.get("z", 0.0))]),
		"ship_beta": float(ship_d.get("beta", 0.0)),
		"ship_gamma": float(ship_d.get("gamma", 1.0)),
		"ship_has_omb": ship_d.has("one_minus_beta"),
		"ship_omb": float(ship_d.get("one_minus_beta", 1.0)),
		"has_dist_rem": cons_d.has("distance_remaining"),
		"dist_rem": float(cons_d.get("distance_remaining", 0.0)),
		"has_progress": cons_d.has("progress"),
		"progress": float(cons_d.get("progress", 0.0)),
		"has_phase_rem": cons_d.has("phase_remaining_yr"),
		"phase_rem": float(cons_d.get("phase_remaining_yr", 0.0)),
		"bodies": bodies_map,
	}


func _record_interp_snapshot(world: Dictionary) -> void:
	if world.is_empty():
		return
	var w_tick := int(world.get("tick", -1))
	if w_tick >= 0 and w_tick == _last_interp_tick and not _curr_interp_state.is_empty():
		return
	var snap := _capture_interp_snapshot(world)
	var prev_ok := not _curr_interp_state.is_empty() \
		and str(_curr_interp_state.get("journey_state", "")) == "committed" \
		and str(snap.get("journey_state", "")) == "committed" \
		and float(snap.get("tau", 0.0)) >= float(_curr_interp_state.get("tau", 0.0))
	if prev_ok:
		_prev_interp_state = _curr_interp_state
		var d_tau := float(snap["tau"]) - float(_prev_interp_state["tau"])
		if escape_phase == PHASE_SOLAR_FLYBY and d_tau > 1.0e-14:
			var p0: PackedFloat64Array = _prev_interp_state["ship_pos"]
			var p1: PackedFloat64Array = snap["ship_pos"]
			var dx := p1[0] - p0[0]
			var dy := p1[1] - p0[1]
			var dz := p1[2] - p0[2]
			var d_km := sqrt(dx * dx + dy * dy + dz * dz) * LY_KM
			if d_km > 0.0 and is_finite(d_km):
				_measured_flyby_km_per_yr = d_km / d_tau
	else:
		_prev_interp_state = {}
	_curr_interp_state = snap
	_last_interp_tick = w_tick
	_interp_showing_curr = true


func _apply_interp_to_demo(alpha: float) -> void:
	if demo == null or not (demo.sky_world is Dictionary) or demo.sky_world.is_empty():
		return
	if _prev_interp_state.is_empty() or _curr_interp_state.is_empty():
		return
	var a := clampf(alpha, 0.0, 1.0)
	var p: Dictionary = _prev_interp_state
	var c: Dictionary = _curr_interp_state

	var clk_v: Variant = demo.sky_world.get("clock")
	if clk_v is Dictionary:
		var clk: Dictionary = clk_v as Dictionary
		var p_tau := float(p["tau"])
		var p_t := float(p["t"])
		var p_yr := float(p["year"])
		var p_age := float(p["age"])
		clk["tau"] = p_tau + (float(c["tau"]) - p_tau) * a
		clk["t"] = p_t + (float(c["t"]) - p_t) * a
		clk["year"] = p_yr + (float(c["year"]) - p_yr) * a
		clk["age"] = p_age + (float(c["age"]) - p_age) * a

	var ship_v: Variant = demo.sky_world.get("ship")
	if ship_v is Dictionary:
		var ship_d: Dictionary = ship_v as Dictionary
		var p_pos: PackedFloat64Array = p["ship_pos"]
		var c_pos: PackedFloat64Array = c["ship_pos"]
		var pos_v: Variant = ship_d.get("pos")
		if pos_v is Dictionary:
			var pos_d: Dictionary = pos_v as Dictionary
			pos_d["x"] = p_pos[0] + (c_pos[0] - p_pos[0]) * a
			pos_d["y"] = p_pos[1] + (c_pos[1] - p_pos[1]) * a
			pos_d["z"] = p_pos[2] + (c_pos[2] - p_pos[2]) * a
		var p_hd: PackedFloat64Array = p["ship_heading"]
		var c_hd: PackedFloat64Array = c["ship_heading"]
		var hx := p_hd[0] + (c_hd[0] - p_hd[0]) * a
		var hy := p_hd[1] + (c_hd[1] - p_hd[1]) * a
		var hz := p_hd[2] + (c_hd[2] - p_hd[2]) * a
		var hm := sqrt(hx * hx + hy * hy + hz * hz)
		if hm > 1.0e-12:
			hx /= hm
			hy /= hm
			hz /= hm
		else:
			hx = c_hd[0]
			hy = c_hd[1]
			hz = c_hd[2]
		var hd_v: Variant = ship_d.get("heading")
		if hd_v is Dictionary:
			var hd_d: Dictionary = hd_v as Dictionary
			hd_d["x"] = hx
			hd_d["y"] = hy
			hd_d["z"] = hz
		var p_beta := float(p["ship_beta"])
		var p_gamma := float(p["ship_gamma"])
		ship_d["beta"] = p_beta + (float(c["ship_beta"]) - p_beta) * a
		ship_d["gamma"] = p_gamma + (float(c["ship_gamma"]) - p_gamma) * a
		if bool(p["ship_has_omb"]) and bool(c["ship_has_omb"]):
			var p_omb := float(p["ship_omb"])
			var c_omb := float(c["ship_omb"])
			if p_omb > 0.0 and c_omb > 0.0 and p_omb != c_omb:
				ship_d["one_minus_beta"] = exp(log(p_omb) + (log(c_omb) - log(p_omb)) * a)
			else:
				ship_d["one_minus_beta"] = p_omb + (c_omb - p_omb) * a
		if demo.get("camera") != null:
			var cam_hd: PackedFloat64Array = demo.camera.heading
			if cam_hd.size() == 3:
				cam_hd[0] = hx
				cam_hd[1] = hy
				cam_hd[2] = hz
				demo.camera.heading = cam_hd
			else:
				demo.camera.heading = PackedFloat64Array([hx, hy, hz])

	var cons_v: Variant = demo.sky_world.get("consequence")
	if cons_v is Dictionary:
		var cons_d: Dictionary = cons_v as Dictionary
		if bool(p.get("has_dist_rem", false)) and bool(c.get("has_dist_rem", false)):
			var pd := float(p["dist_rem"])
			cons_d["distance_remaining"] = pd + (float(c["dist_rem"]) - pd) * a
		if bool(p.get("has_progress", false)) and bool(c.get("has_progress", false)):
			var pp := float(p["progress"])
			cons_d["progress"] = pp + (float(c["progress"]) - pp) * a
		if bool(p.get("has_phase_rem", false)) and bool(c.get("has_phase_rem", false)):
			var pr := float(p["phase_rem"])
			cons_d["phase_remaining_yr"] = pr + (float(c["phase_rem"]) - pr) * a

	var sys_v: Variant = demo.sky_world.get("system")
	if sys_v is Dictionary:
		var bodies_v: Variant = (sys_v as Dictionary).get("bodies")
		if bodies_v is Array:
			var p_bodies: Dictionary = p["bodies"]
			var c_bodies: Dictionary = c["bodies"]
			for row_v: Variant in (bodies_v as Array):
				if not (row_v is Dictionary):
					continue
				var row: Dictionary = row_v as Dictionary
				var bid := str(row.get("id", ""))
				if not p_bodies.has(bid) or not c_bodies.has(bid):
					continue
				var pb: Dictionary = p_bodies[bid]
				var cb: Dictionary = c_bodies[bid]
				var p_rk: PackedFloat64Array = pb["rel_km"]
				var c_rk: PackedFloat64Array = cb["rel_km"]
				var rk_v: Variant = row.get("rel_km")
				if rk_v is Dictionary:
					var rk: Dictionary = rk_v as Dictionary
					rk["x"] = p_rk[0] + (c_rk[0] - p_rk[0]) * a
					rk["y"] = p_rk[1] + (c_rk[1] - p_rk[1]) * a
					rk["z"] = p_rk[2] + (c_rk[2] - p_rk[2]) * a
				var p_sd: PackedFloat64Array = pb["sun_dir"]
				var c_sd: PackedFloat64Array = cb["sun_dir"]
				var sd_v: Variant = row.get("sun_dir")
				if sd_v is Dictionary:
					var sx := p_sd[0] + (c_sd[0] - p_sd[0]) * a
					var sy := p_sd[1] + (c_sd[1] - p_sd[1]) * a
					var sz := p_sd[2] + (c_sd[2] - p_sd[2]) * a
					var sm := sqrt(sx * sx + sy * sy + sz * sz)
					if sm > 1.0e-9:
						sx /= sm
						sy /= sm
						sz /= sm
					var sd: Dictionary = sd_v as Dictionary
					sd["x"] = sx
					sd["y"] = sy
					sd["z"] = sz
				var p_ph := float(pb["phase_deg"])
				row["phase_deg"] = p_ph + (float(cb["phase_deg"]) - p_ph) * a

	# Lightweight 60/120-FPS visual update: update smooth planet focus attitude and visible
	# SystemView disc shader uniforms directly — NEVER call demo.sky.apply() on intermediate
	# render frames (avoids 60-120 Hz system.duplicate(true) and star-catalogue exposure loops!).
	if escape_phase == PHASE_SOLAR_FLYBY and is_single_leg_flyby() and demo.get("camera") != null:
		var dt_vis := a / TICK_HZ
		var vis_u := _grand_tour_u_in_world(demo.sky_world)
		var target_gaze := _compute_flyby_target_gaze(demo.sky_world, vis_u)
		var vis_gaze := _vec64_slew_dir(_flyby_gaze_gal, target_gaze, dt_vis) if _flyby_gaze_gal.size() == 3 else target_gaze
		var vis_basis := ShipFrame.ship_basis(vis_gaze)
		if vis_basis.size() == 9:
			demo.camera.attitude_basis = vis_basis

	_update_visible_discs_fast(demo.sky_world)
	if demo.has_method("_sync_observer"):
		demo._sync_observer()
	_interp_showing_curr = a >= 1.0 - 1.0e-6


## Zero-allocation per-frame shader uniform update for visible SystemView planet discs.
func _update_visible_discs_fast(world: Dictionary) -> void:
	if demo == null:
		return
	var sky_obj: Variant = demo.get("sky")
	if sky_obj == null:
		return
	var sv_v: Variant = sky_obj.get("system_view")
	if not (sv_v is SystemView):
		return
	var sv: SystemView = sv_v as SystemView
	if not sv.visible or sv.discs.is_empty():
		return
	var sys_v: Variant = world.get("system")
	if not (sys_v is Dictionary):
		return
	var bodies_v: Variant = (sys_v as Dictionary).get("bodies")
	if not (bodies_v is Array):
		return
	var ship_v: Variant = world.get("ship")
	var ship_d: Dictionary = ship_v as Dictionary if ship_v is Dictionary else {}
	var beta_v := float(ship_d.get("beta", 0.0))
	var gamma_v := float(ship_d.get("gamma", 1.0))
	var omb_v := float(ship_d.get("one_minus_beta", 1.0))
	var moving := sv.relativistic_enabled and beta_v > 0.0
	var vel_hd := sv.velocity_heading
	var hd_v: Variant = ship_d.get("heading")
	if hd_v is Dictionary:
		var hd_d: Dictionary = hd_v as Dictionary
		var wh := SkyFrame.to_world(Vector3(float(hd_d.get("x", 0.0)), float(hd_d.get("y", 0.0)), float(hd_d.get("z", 0.0))))
		if wh.length_squared() > 1.0e-6:
			vel_hd = wh.normalized()
	for row_v: Variant in (bodies_v as Array):
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		var bid := str(row.get("id", ""))
		if not sv.discs.has(bid):
			continue
		var mi: MeshInstance3D = sv.discs[bid]
		if mi == null or not mi.visible:
			continue
		var m: ShaderMaterial = mi.material_override as ShaderMaterial
		if m == null:
			continue
		var rk_v: Variant = row.get("rel_km")
		if not (rk_v is Dictionary):
			continue
		var rad_km := float(row.get("radius_km", 0.0))
		if rad_km <= 0.0:
			continue
		var pl := Planets.place(rk_v as Dictionary, rad_km)
		m.set_shader_parameter("centre_w", pl[1])
		m.set_shader_parameter("radius", pl[2])
		if str(row.get("kind", "")) != "star" and row.get("sun_dir") is Dictionary:
			var sd := Planets.world_of(row["sun_dir"] as Dictionary)
			m.set_shader_parameter("sun_dir_w", Vector3(sd[0], sd[1], sd[2]).normalized())
		if moving:
			var extent := rad_km
			var ring_v: Variant = sv.ring_systems.get(str(row.get("ring_id", "")), {})
			if ring_v is Dictionary:
				for band_v: Variant in (ring_v as Dictionary).get("bands", []):
					if band_v is Dictionary:
						extent = maxf(extent, float((band_v as Dictionary).get("r_out_km", 0.0)))
			var w_vec := Planets.world_of(rk_v as Dictionary)
			var dist := float(pl[3])
			if dist > 1.0e-6:
				var c_dot := (w_vec[0] * vel_hd.x + w_vec[1] * vel_hd.y + w_vec[2] * vel_hd.z) / dist
				var cap := Planets.apparent_disc64(c_dot, Planets.angular_radius(extent, dist), beta_v, gamma_v)
				var transverse := Vector3(w_vec[0] / dist - c_dot * vel_hd.x, w_vec[1] / dist - c_dot * vel_hd.y, w_vec[2] / dist - c_dot * vel_hd.z)
				if transverse.length_squared() > 1.0e-20:
					transverse = transverse.normalized()
				else:
					transverse = Vector3.UP.cross(vel_hd).normalized() if absf(vel_hd.y) < 0.9 else Vector3.RIGHT.cross(vel_hd).normalized()
				var direction := vel_hd * cos(cap[0]) + transverse * sin(cap[0])
				m.set_shader_parameter("apparent_centre_w", direction * Planets.PLACE)
				m.set_shader_parameter("apparent_radius_sin", sin(cap[1]))
				m.set_shader_parameter("bounded_draw", cap[1] < deg_to_rad(60.0))
			m.set_shader_parameter("beta_dir", vel_hd)
			m.set_shader_parameter("beta_mag", beta_v)
			m.set_shader_parameter("gamma_f", gamma_v)
			m.set_shader_parameter("one_minus_beta", omb_v)


## Visual substep for butter-smooth 60/120-FPS Kerr sky rotation and inter-tick 3D planet/ship/clock interpolation.
func apply_visual_substep(sub_dt: float) -> void:
	if not is_active() or paused:
		return
	if escape_phase == PHASE_KERR_ORBIT or escape_phase == PHASE_KERR_SLINGSHOT:
		if backdrop == null or not backdrop.is_active():
			return
		var dt_vis := clampf(sub_dt, 0.0, 1.0 / TICK_HZ)
		if dt_vis <= 0.0:
			return
		var vis_angle := orbit_angle_rad
		var vis_r := current_r_rs
		var vis_v := current_v_zamo_vec
		var vis_bow := current_bow_dir_gltf
		if escape_phase == PHASE_KERR_ORBIT:
			vis_angle = orbit_angle_rad + orbit_angular_vel_rad_s * dt_vis
			if hold_orbit:
				vis_r = lerpf(current_r_rs, KERR_HOLD_R_RS, clampf(dt_vis * 1.2, 0.0, 1.0))
			else:
				vis_r = _orbit_radius_at_elapsed(minf(orbit_elapsed_s + dt_vis, ORBIT_DURATION_S))
			vis_bow = _orbit_bow_dir(vis_angle)
		elif escape_phase == PHASE_KERR_SLINGSHOT:
			var u_vis := clampf((slingshot_elapsed_s + dt_vis) / SLINGSHOT_DURATION_S, 0.0, 0.999)
			vis_angle = _slingshot_angle_at(u_vis)
			vis_r = minf(_slingshot_radius_at(u_vis), KERR_HANDOFF_R_RS - 0.05)
			vis_v = _slingshot_v_zamo_at(u_vis)
			vis_bow = _slingshot_bow_dir(u_vis)
		if demo != null and demo.get("camera") != null:
			demo.camera.attitude_basis = attitude_basis_at(vis_angle)
		backdrop.set_sky_direction(_world_dir_from_gltf_at(vis_bow, vis_angle), current_spin_axis_world())
		backdrop.set_escape_state(vis_r, vis_v, true)
		return
	if escape_phase == PHASE_RELATIVISTIC_RETURN or escape_phase == PHASE_SOLAR_FLYBY:
		if not can_interpolate_flight():
			return
		var alpha := clampf(sub_dt * TICK_HZ, 0.0, 1.0)
		_apply_interp_to_demo(alpha)


func _body_rel_state(body_id: String) -> Dictionary:
	if sim == null or not (sim.world is Dictionary):
		return {"found": false, "dist_km": INF, "ahead": false}
	var sys_v: Variant = sim.world.get("system", {})
	if not (sys_v is Dictionary):
		return {"found": false, "dist_km": INF, "ahead": false}
	var bodies_v: Variant = (sys_v as Dictionary).get("bodies", [])
	if not (bodies_v is Array):
		return {"found": false, "dist_km": INF, "ahead": false}
	var ship_d: Variant = sim.world.get("ship", {})
	var hx := _e1[0]
	var hy := _e1[1]
	var hz := _e1[2]
	if ship_d is Dictionary:
		var hd: Variant = (ship_d as Dictionary).get("heading", {})
		if hd is Dictionary:
			hx = float((hd as Dictionary).get("x", hx))
			hy = float((hd as Dictionary).get("y", hy))
			hz = float((hd as Dictionary).get("z", hz))
	for row_v: Variant in (bodies_v as Array):
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		if str(row.get("id", "")) != body_id:
			continue
		var rk_v: Variant = row.get("rel_km", null)
		if rk_v is Dictionary:
			var rk: Dictionary = rk_v as Dictionary
			var rx := float(rk.get("x", 0.0))
			var ry := float(rk.get("y", 0.0))
			var rz := float(rk.get("z", 0.0))
			var dist := sqrt(rx * rx + ry * ry + rz * rz)
			var along := rx * hx + ry * hy + rz * hz
			return {"found": true, "dist_km": dist, "ahead": along > 0.0, "along_km": along}
	return {"found": false, "dist_km": INF, "ahead": false}


func _heliocentric_dist_au() -> float:
	var sun_st := _body_rel_state("sun")
	if bool(sun_st.get("found", false)):
		return float(sun_st["dist_km"]) / AU_KM
	if sim != null and sim.world is Dictionary:
		var ship_d: Variant = sim.world.get("ship", {})
		if ship_d is Dictionary:
			var pos_v: Variant = (ship_d as Dictionary).get("pos", null)
			if pos_v is Dictionary:
				var pos: Dictionary = pos_v as Dictionary
				var px := float(pos.get("x", 0.0))
				var py := float(pos.get("y", 0.0))
				var pz := float(pos.get("z", 0.0))
				var d_ly := sqrt(px * px + py * py + pz * pz)
				return (d_ly * LY_KM) / AU_KM
	return INF


func _reset_grand_tour_state() -> void:
	_flyby_passed = {"saturn": false, "jupiter": false, "mars": false}
	_flyby_min_dist_km = {"saturn": INF, "jupiter": INF, "mars": INF}
	_flyby_approach_total_yr = 0.0
	_flyby_focus_id = "saturn"
	_flyby_close_spectacle = false
	_earth_brake_ticks_done = 0
	_earth_brake_ticks_total = 0
	_measured_flyby_km_per_yr = 0.0
	_ema_du_per_sec = 1.0 / FLYBY_GRAND_TOUR_DURATION_S
	_flyby_gaze_gal = PackedFloat64Array()


func _grand_tour_u_in_world(w: Dictionary) -> float:
	if using_sim_escape and not w.is_empty():
		var ship_phase := str(w.get("ship", {}).get("phase", ""))
		if ship_phase == "approaching":
			var rem_yr := float(w.get("consequence", {}).get("phase_remaining_yr", 0.0))
			if _flyby_approach_total_yr <= 0.0 and rem_yr > 0.0:
				_flyby_approach_total_yr = rem_yr
			if _flyby_approach_total_yr > 0.0:
				return clampf(1.0 - rem_yr / _flyby_approach_total_yr, 0.0, 1.0)
	return clampf(flyby_elapsed_s / FLYBY_GRAND_TOUR_DURATION_S, 0.0, 1.0)


func _grand_tour_u() -> float:
	if using_sim_escape and sim != null and sim.world is Dictionary:
		return _grand_tour_u_in_world(sim.world)
	return clampf(flyby_elapsed_s / FLYBY_GRAND_TOUR_DURATION_S, 0.0, 1.0)


func is_close_flyby_spectacle() -> bool:
	return is_single_leg_flyby() and escape_phase == PHASE_SOLAR_FLYBY and _flyby_close_spectacle


func _refresh_single_leg_flyby_focus() -> void:
	if not is_single_leg_flyby() or escape_phase != PHASE_SOLAR_FLYBY:
		return
	var u := _grand_tour_u()
	var body_states: Dictionary = {}
	for stop: Dictionary in GRAND_TOUR_STOPS:
		var bid := str(stop["id"])
		var st := _body_rel_state(bid)
		body_states[bid] = st
		var found := bool(st.get("found", false))
		var dist := float(st.get("dist_km", INF))
		var ahead := bool(st.get("ahead", false))
		if found:
			var prev_min := float(_flyby_min_dist_km.get(bid, INF))
			var cur_min := minf(prev_min, dist)
			_flyby_min_dist_km[bid] = cur_min
			if dist < float(stop["visit_km"]) and not visited_legs.has(bid):
				visited_legs.append(bid)
			if not bool(_flyby_passed.get(bid, false)):
				var passed_phys := not ahead and dist > float(stop["focus_km"]) and (visited_legs.has(bid) or cur_min < float(stop["slow_km"]) * 2.0)
				var passed_u := u > float(stop["u_pass"]) + 0.06
				if passed_phys or passed_u:
					_flyby_passed[bid] = true
					if not visited_legs.has(bid) and cur_min < 50000000.0:
						visited_legs.append(bid)
		else:
			if u >= float(stop["u_pass"]):
				if not visited_legs.has(bid):
					visited_legs.append(bid)
			if u >= float(stop["u_pass"]) + 0.05:
				_flyby_passed[bid] = true

	var prev_focus := _flyby_focus_id
	if not bool(_flyby_passed.get("saturn", false)):
		var sat_st: Dictionary = body_states["saturn"]
		var sat_found := bool(sat_st.get("found", false))
		var sat_dist := float(sat_st.get("dist_km", INF))
		_flyby_focus_id = "saturn"
		_flyby_close_spectacle = (sat_found and sat_dist < 8000000.0) or (not sat_found and u >= 0.08 and u <= 0.24)
	elif not bool(_flyby_passed.get("jupiter", false)):
		var jup_st: Dictionary = body_states["jupiter"]
		var jup_found := bool(jup_st.get("found", false))
		var jup_dist := float(jup_st.get("dist_km", INF))
		var jup_near := (jup_found and jup_dist <= 18000000.0) or u >= 0.44
		if jup_near:
			_flyby_focus_id = "jupiter"
			_flyby_close_spectacle = (jup_found and jup_dist < 9000000.0) or (not jup_found and u >= 0.44 and u <= 0.58)
		else:
			_flyby_focus_id = "quiet_outer"
			_flyby_close_spectacle = false
	elif not bool(_flyby_passed.get("mars", false)):
		var mars_st: Dictionary = body_states["mars"]
		var mars_found := bool(mars_st.get("found", false))
		var mars_dist := float(mars_st.get("dist_km", INF))
		var mars_near := (mars_found and mars_dist <= 8000000.0) or u >= 0.72
		if mars_near:
			_flyby_focus_id = "mars"
			_flyby_close_spectacle = (mars_found and mars_dist < 2200000.0) or (not mars_found and u >= 0.72 and u <= 0.84)
		else:
			_flyby_focus_id = "quiet_inner"
			_flyby_close_spectacle = false
	else:
		_flyby_focus_id = "earth"
		_flyby_close_spectacle = false

	if _flyby_focus_id != prev_focus:
		_phase_focus_elapsed_s = 0.0
		leg_changed.emit(leg_index, current_leg_id(), current_leg_name())


func _flyby_focus_is_saturn() -> bool:
	return is_single_leg_flyby() and escape_phase == PHASE_SOLAR_FLYBY and _flyby_focus_id == "saturn"


func current_leg_id() -> String:
	if is_single_leg_flyby() and escape_phase == PHASE_SOLAR_FLYBY:
		return _flyby_focus_id
	if leg_index < 0 or leg_index >= itinerary.size():
		return str(itinerary[0].get("id", "earth")) if not itinerary.is_empty() else "earth"
	return str(itinerary[leg_index].get("id", ""))


func current_leg_name() -> String:
	if is_single_leg_flyby() and escape_phase == PHASE_SOLAR_FLYBY:
		match _flyby_focus_id:
			"saturn":
				return "Saturn"
			"quiet_outer":
				return "Outer System Coast"
			"jupiter":
				return "Jupiter"
			"quiet_inner":
				return "Inner System Coast"
			"mars":
				return "Mars"
			_:
				return "Earth"
	if leg_index < 0 or leg_index >= itinerary.size():
		return str(itinerary[0].get("name", "Earth")) if not itinerary.is_empty() else "Earth"
	return str(itinerary[leg_index].get("name", itinerary[leg_index].get("id", "")))


func status_line() -> String:
	match escape_phase:
		PHASE_KERR_ORBIT:
			var hold_tag := " · Holding Orbit" if hold_orbit else ""
			return "Orbiting Rogue Kerr Hole (Orbit %d/%d%s · r = %.1f r_s) → Slingshot Armed" % [current_orbit_number(), TARGET_ORBITS, hold_tag, current_r_rs]
		PHASE_KERR_SLINGSHOT:
			return "Ergosphere Frame-Drag Slingshot (r = %.1f r_s) → Accelerating to Sol" % current_r_rs
		PHASE_RELATIVISTIC_RETURN:
			return "Relativistic Starbow Cruise → Approaching Outer Planets"
		PHASE_SOLAR_FLYBY:
			if is_single_leg_flyby():
				match _flyby_focus_id:
					"saturn":
						return "Saturn Ring Flyby (Non-Stop) → Jupiter"
					"quiet_outer":
						return "Outer System Curve → Approaching Giant Jupiter"
					"jupiter":
						return "Jupiter & Moons Flyby (Non-Stop) → Mars"
					"quiet_inner":
						return "Inner System Curve → Approaching Red Mars"
					"mars":
						return "Red Mars Flyby (Non-Stop) → Earth"
					_:
						return "Inner Solar System Glide → Braking for Earth"
			return "Solar System Approach · %s Flyby → Earth" % current_leg_name()
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return "Earth Orbit (50,000 km) · Helm Ready"
	return "Approaching Sol"


func where_text() -> String:
	match escape_phase:
		PHASE_KERR_ORBIT:
			var v_phi := float(current_v_zamo_vec[2]) if current_v_zamo_vec.size() == 3 else current_v_zamo
			var hold_tag := " · Holding Orbit" if hold_orbit else ""
			return "Kerr Prograde Orbit %d/%d (r = %.1f r_s · v_φ = %.2fc)%s" % [current_orbit_number(), TARGET_ORBITS, current_r_rs, v_phi, hold_tag]
		PHASE_KERR_SLINGSHOT:
			return "Kerr Slingshot Burn (r = %.1f r_s) · ACCELERATING TO SOL" % current_r_rs
		PHASE_RELATIVISTIC_RETURN:
			var beta_val := float(sim.world.get("ship", {}).get("beta", 0.0)) if sim != null and sim.world is Dictionary else 0.0
			if beta_val > 0.9:
				return "→ Outer Sol · RELATIVISTIC CRUISE"
			return "→ Outer Sol · ACCELERATING"
		PHASE_SOLAR_FLYBY:
			if is_single_leg_flyby():
				return status_line()
			if in_flight:
				return "→ %s · SOLAR APPROACH" % current_leg_name()
			return "%s Flyby · Solar System Approach" % current_leg_name()
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return "Near Earth · at rest"
	return "Approaching Sol"


func short_where_text() -> String:
	match escape_phase:
		PHASE_KERR_ORBIT:
			if hold_orbit:
				return "Kerr Orbit · Hold"
			return "Kerr Orbit %d/%d" % [current_orbit_number(), TARGET_ORBITS]
		PHASE_KERR_SLINGSHOT:
			return "Kerr Slingshot"
		PHASE_RELATIVISTIC_RETURN:
			return "Starbow Cruise"
		PHASE_SOLAR_FLYBY:
			if is_single_leg_flyby():
				match _flyby_focus_id:
					"saturn":
						return "Saturn Flyby"
					"quiet_outer":
						return "To Jupiter"
					"jupiter":
						return "Jupiter Flyby"
					"quiet_inner":
						return "To Mars"
					"mars":
						return "Mars Flyby"
					_:
						return "Earth Approach"
			if in_flight:
				return "To %s" % current_leg_name()
			return "%s Flyby" % current_leg_name()
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return "Near Earth · at rest"
	return "Approaching Sol"


static func _group_int(n: int) -> String:
	var s := String.num_int64(maxi(n, 0))
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


## Human-anticipation distance formatter for live top-bar countdowns (float64 km).
static func format_span_km(km: float) -> String:
	var d_km := maxf(0.0, km) if is_finite(km) else 0.0
	if d_km < 1.0e6:
		var rounded := int(round(d_km))
		if rounded < 1000000:
			return "%s km" % _group_int(rounded)
		return "1.00M km"
	if d_km < 25.0e6:
		return "%.2fM km" % (d_km / 1.0e6)
	if d_km < 0.1 * LY_KM:
		var au := d_km / AU_KM
		return ("%.2f AU" if au < 10.0 else "%.1f AU") % au
	var ly := d_km / LY_KM
	return ("%.2f ly" if ly < 100.0 else "%.1f ly") % ly


static func format_wait_s(sec: float) -> String:
	if not is_finite(sec) or sec < 2.0:
		return "now"
	var s := int(round(sec))
	if s < 2:
		return "now"
	if s < 60:
		return "%ds" % s
	return "%dm %02ds" % [s / 60, s % 60]


func _metrics_world(world_override: Dictionary = {}) -> Dictionary:
	if not world_override.is_empty():
		return world_override
	if demo != null:
		var sw: Variant = demo.get("sky_world")
		if sw is Dictionary and not (sw as Dictionary).is_empty():
			return sw as Dictionary
	if sim != null and sim.world is Dictionary:
		return sim.world
	return {}


static func _body_dist_km_in_world(w: Dictionary, body_id: String) -> float:
	if w.is_empty():
		return -1.0
	var sys_v: Variant = w.get("system")
	if not (sys_v is Dictionary):
		return -1.0
	var bodies_v: Variant = (sys_v as Dictionary).get("bodies")
	if not (bodies_v is Array):
		return -1.0
	for row_v: Variant in (bodies_v as Array):
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		if str(row.get("id", "")) != body_id:
			continue
		var rk_v: Variant = row.get("rel_km")
		if rk_v is Dictionary:
			var rk: Dictionary = rk_v as Dictionary
			var rx := float(rk.get("x", 0.0))
			var ry := float(rk.get("y", 0.0))
			var rz := float(rk.get("z", 0.0))
			var dist := sqrt(rx * rx + ry * ry + rz * rz)
			if is_finite(dist):
				return dist
	return -1.0


static func _ship_origin_dist_ly_in_world(w: Dictionary) -> float:
	if w.is_empty():
		return -1.0
	var ship_v: Variant = w.get("ship")
	if not (ship_v is Dictionary):
		return -1.0
	var pos_v: Variant = (ship_v as Dictionary).get("pos")
	if not (pos_v is Dictionary):
		return -1.0
	var pos: Dictionary = pos_v as Dictionary
	var px := float(pos.get("x", 0.0))
	var py := float(pos.get("y", 0.0))
	var pz := float(pos.get("z", 0.0))
	var d_ly := sqrt(px * px + py * py + pz * pz)
	return d_ly if is_finite(d_ly) else -1.0


func distance_hud_text(world_override: Dictionary = {}) -> String:
	var w := _metrics_world(world_override)
	match escape_phase:
		PHASE_KERR_ORBIT, PHASE_KERR_SLINGSHOT:
			var dist_sol_ly := _ship_origin_dist_ly_in_world(w)
			if dist_sol_ly <= 0.0:
				var sun_km := _body_dist_km_in_world(w, "sun")
				dist_sol_ly = (sun_km / LY_KM) if sun_km > 0.0 else emergence_ly
			return "r = %.1f r_s · To Sol %.2f ly" % [current_r_rs, dist_sol_ly]
		PHASE_RELATIVISTIC_RETURN:
			var sat_km := _body_dist_km_in_world(w, "saturn")
			if sat_km < 0.0:
				sat_km = _body_dist_km_in_world(w, "earth")
			if sat_km < 0.0:
				sat_km = _body_dist_km_in_world(w, "sun")
			if sat_km < 0.0:
				var pos_ly := _ship_origin_dist_ly_in_world(w)
				if pos_ly > 0.0:
					sat_km = pos_ly * LY_KM
				else:
					var frac := clampf(act2_elapsed_s / ACT2_SINGLE_LEG_DURATION_S, 0.0, 1.0)
					sat_km = maxf(13.0 * AU_KM, lerpf(emergence_ly * LY_KM, 13.0 * AU_KM, frac))
			return "To Saturn %s" % format_span_km(sat_km)
		PHASE_SOLAR_FLYBY:
			var u := _grand_tour_u()
			var earth_km := _body_dist_km_in_world(w, "earth")
			if earth_km < 0.0:
				var pos_ly := _ship_origin_dist_ly_in_world(w)
				earth_km = (pos_ly * LY_KM) if pos_ly > 0.0 else maxf(50000.0, (1.0 - u) * 9.5 * AU_KM)
			if is_single_leg_flyby():
				match _flyby_focus_id:
					"saturn":
						var sat_km := _body_dist_km_in_world(w, "saturn")
						if sat_km < 0.0:
							sat_km = maxf(240000.0, absf(0.18 - u) * 8.0 * AU_KM)
						return "To Saturn %s · Earth %s" % [format_span_km(sat_km), format_span_km(earth_km)]
					"quiet_outer", "jupiter":
						var jup_km := _body_dist_km_in_world(w, "jupiter")
						if jup_km < 0.0:
							jup_km = maxf(280000.0, absf(0.52 - u) * 8.0 * AU_KM)
						return "To Jupiter %s · Earth %s" % [format_span_km(jup_km), format_span_km(earth_km)]
					"quiet_inner", "mars":
						var mars_km := _body_dist_km_in_world(w, "mars")
						if mars_km < 0.0:
							mars_km = maxf(28000.0, absf(0.78 - u) * 6.0 * AU_KM)
						return "To Mars %s · Earth %s" % [format_span_km(mars_km), format_span_km(earth_km)]
					_:
						return "To Earth %s" % format_span_km(earth_km)
			var tid := current_leg_id()
			if tid == "earth":
				return "To Earth %s" % format_span_km(earth_km)
			var t_km := _body_dist_km_in_world(w, tid)
			if t_km < 0.0:
				t_km = earth_km
			return "To %s %s · Earth %s" % [current_leg_name(), format_span_km(t_km), format_span_km(earth_km)]
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return "At Earth 50,000 km"
	return "To Sol %.2f ly" % emergence_ly


func eta_hud_text(pace_mult: float = 1.0) -> String:
	if paused:
		return "PAUSED"
	var pace := maxf(1.0, pace_mult)
	match escape_phase:
		PHASE_KERR_ORBIT:
			if hold_orbit:
				return "HOLDING ORBIT"
			return "Slingshot in %s" % format_wait_s(maxf(0.0, ORBIT_DURATION_S - orbit_elapsed_s) / pace)
		PHASE_KERR_SLINGSHOT:
			return "Starbow in %s" % format_wait_s(maxf(0.0, SLINGSHOT_DURATION_S - slingshot_elapsed_s) / pace)
		PHASE_RELATIVISTIC_RETURN:
			var dur := ACT2_SINGLE_LEG_DURATION_S if is_single_leg_flyby() else ACT2_DURATION_S
			var label := "Saturn" if is_single_leg_flyby() else current_leg_name()
			return "%s in %s" % [label, format_wait_s(maxf(0.0, dur - act2_elapsed_s) / pace)]
		PHASE_SOLAR_FLYBY:
			if is_single_leg_flyby():
				var u := _grand_tour_u()
				var rate := clampf(_ema_du_per_sec, 1.0 / 900.0, 1.0 / 40.0)
				var target_id := "earth"
				var target_name := "Earth"
				var u_pass := 1.0
				match _flyby_focus_id:
					"saturn":
						target_id = "saturn"
						target_name = "Saturn"
						u_pass = 0.18
					"quiet_outer", "jupiter":
						target_id = "jupiter"
						target_name = "Jupiter"
						u_pass = 0.52
					"quiet_inner", "mars":
						target_id = "mars"
						target_name = "Mars"
						u_pass = 0.78
				if target_id != "earth":
					var b_km := float(GRAND_TOUR_B_MIN_KM.get(target_id, 50000.0))
					var dist_km := _body_dist_km_in_world(_metrics_world({}), target_id)
					if absf(u - u_pass) < 0.012 or u > u_pass or (dist_km >= 0.0 and dist_km < b_km * 1.35):
						return "Closest pass"
				var eta_s := maxf(0.0, u_pass - u) / (rate * pace)
				return "%s in %s" % [target_name, format_wait_s(eta_s)]
			if in_flight:
				return "%s in %s" % [current_leg_name(), format_wait_s(maxf(0.0, FALLBACK_FLYBY_TRANSIT_S - leg_elapsed_s) / pace)]
			return "Next in %s" % format_wait_s(maxf(0.0, dwell_left) / pace)
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return ""
	return ""


func progress_fraction() -> float:
	match escape_phase:
		PHASE_KERR_ORBIT:
			return clampf(orbit_elapsed_s / ORBIT_DURATION_S, 0.0, 1.0)
		PHASE_KERR_SLINGSHOT:
			return clampf(slingshot_elapsed_s / SLINGSHOT_DURATION_S, 0.0, 1.0)
		PHASE_RELATIVISTIC_RETURN:
			var w := _metrics_world({})
			var dist_km := _body_dist_km_in_world(w, "saturn")
			if dist_km < 0.0:
				dist_km = _body_dist_km_in_world(w, "sun")
			if dist_km < 0.0:
				var pos_ly := _ship_origin_dist_ly_in_world(w)
				if pos_ly > 0.0:
					dist_km = pos_ly * LY_KM
			if dist_km >= 0.0 and emergence_ly > 1.0e-6:
				return clampf(1.0 - (dist_km / LY_KM) / emergence_ly, 0.0, 1.0)
			return clampf(act2_elapsed_s / ACT2_SINGLE_LEG_DURATION_S, 0.0, 1.0)
		PHASE_SOLAR_FLYBY:
			if is_single_leg_flyby():
				var u := _grand_tour_u()
				var u_prev := 0.0
				var u_target := 1.0
				match _flyby_focus_id:
					"saturn":
						u_prev = 0.0
						u_target = 0.18
					"quiet_outer", "jupiter":
						u_prev = 0.18
						u_target = 0.52
					"quiet_inner", "mars":
						u_prev = 0.52
						u_target = 0.78
					_:
						u_prev = 0.78
						u_target = 1.00
				return clampf((u - u_prev) / maxf(u_target - u_prev, 1.0e-6), 0.0, 1.0)
			return clampf(float(leg_index + 1) / float(maxi(itinerary.size(), 1)), 0.0, 1.0)
		PHASE_EARTH_ARRIVAL, PHASE_COMPLETE:
			return 1.0
	return 0.0


## Abort the prologue controller cleanly without sending finish_escape_prologue
## (used when switching directly into Guided Voyage or Sgr A*).
func abort() -> void:
	active = false
	in_flight = false
	hold_orbit = false
	complete = true
	escape_phase = PHASE_COMPLETE
	_phase_focus_elapsed_s = 0.0
	_reset_interp_snapshots()
	if backdrop != null:
		backdrop.deactivate()


## Advance one 20 Hz controller tick.
func step(dt: float = 1.0 / TICK_HZ) -> bool:
	if not active or complete:
		return true
	if paused:
		if sim != null and not sim.queued.is_empty():
			return _send([], 0.0, false)
		return true
	if sim != null:
		if not sim.drain():
			failed = sim.last_error
			return false
		_record_interp_snapshot(sim.world)
	var step_dt := maxf(dt, 1.0 / TICK_HZ)
	_phase_focus_elapsed_s += step_dt

	# Commit Leg 0 if not yet committed.
	if not _leg0_committed:
		_leg0_committed = true
		if not _commit_leg(0):
			return false

	match escape_phase:
		PHASE_KERR_ORBIT:
			return _step_act1_kerr_orbit(step_dt)
		PHASE_KERR_SLINGSHOT:
			return _step_act1_kerr_slingshot(step_dt)
		PHASE_RELATIVISTIC_RETURN:
			return _step_act2_relativistic_return(step_dt)
		PHASE_SOLAR_FLYBY:
			return _step_act3_solar_flyby(step_dt)
		PHASE_EARTH_ARRIVAL:
			return _finish_escape()
	return true


func _step_act1_kerr_orbit(dt: float) -> bool:
	if hold_orbit:
		current_r_rs = lerpf(current_r_rs, KERR_HOLD_R_RS, clampf(dt * 1.2, 0.0, 1.0))
		orbit_angular_vel_rad_s = HOLD_ORBIT_OMEGA_RAD_S
		orbit_angle_rad += orbit_angular_vel_rad_s * dt
	else:
		orbit_elapsed_s += dt
		act1_elapsed_s += dt
		var target_r := _orbit_radius_at_elapsed(orbit_elapsed_s)
		# Smoothly rejoin the inward spiral if previously holding orbit near 3.0 r_s.
		if absf(current_r_rs - target_r) > 0.08:
			current_r_rs = lerpf(current_r_rs, target_r, clampf(dt * 2.5, 0.0, 1.0))
		else:
			current_r_rs = target_r
		orbit_angular_vel_rad_s = _orbit_omega_rad_s(current_r_rs)
		orbit_angle_rad += orbit_angular_vel_rad_s * dt

	var u := 2.0 * current_r_rs
	var v_phi := clampf(Kerr.orbit_local_speed_kerr(u, rogue_spin, 1.0), 0.0, 0.85)
	var v_r := 0.0 if hold_orbit else -0.03
	current_v_zamo_vec = PackedFloat64Array([v_r, 0.0, v_phi])
	current_v_zamo = sqrt(v_r * v_r + v_phi * v_phi)
	current_bow_dir_gltf = _orbit_bow_dir(orbit_angle_rad)

	# Keep exact 1 sim tick per step() at tiny dtau so strategy-dock 4x/1x pacing stays exact
	# while the ship lingers at 4.0+ ly with sim.ship.beta < 1e-4 until slingshot fires.
	if sim != null:
		if not _send([], ORBIT_SIM_DTAU_YR):
			return false

	if backdrop != null:
		backdrop.set_sky_direction(current_hole_dir_world(), current_spin_axis_world())
		backdrop.set_escape_state(current_r_rs, current_v_zamo_vec, true)

	if not hold_orbit and orbit_elapsed_s >= ORBIT_DURATION_S:
		trigger_slingshot()
	return true


func _step_act1_kerr_slingshot(dt: float) -> bool:
	slingshot_elapsed_s += dt
	act1_elapsed_s += dt
	var frac := clampf(slingshot_elapsed_s / SLINGSHOT_DURATION_S, 0.0, 1.0)
	orbit_angle_rad = _slingshot_angle_at(frac)
	current_r_rs = _slingshot_radius_at(frac)
	current_v_zamo_vec = _slingshot_v_zamo_at(frac)
	current_v_zamo = sqrt(current_v_zamo_vec[0] * current_v_zamo_vec[0] + current_v_zamo_vec[2] * current_v_zamo_vec[2])
	current_bow_dir_gltf = _slingshot_bow_dir(frac)

	var sim_ok := _step_flight_tick(dt)
	if not sim_ok:
		return false

	if slingshot_elapsed_s >= SLINGSHOT_DURATION_S or current_r_rs >= KERR_HANDOFF_R_RS:
		orbit_angle_rad = _slingshot_target_angle
		current_r_rs = KERR_HANDOFF_R_RS + 1.0
		if backdrop != null:
			backdrop.set_escape_state(current_r_rs, current_v_zamo_vec, true)
		_set_phase(PHASE_RELATIVISTIC_RETURN)
		if using_sim_escape and not in_flight:
			if is_single_leg_flyby():
				return _finish_escape()
			_enter_solar_flyby_at_leg(0)
	else:
		if backdrop != null:
			backdrop.set_sky_direction(current_hole_dir_world(), current_spin_axis_world())
			backdrop.set_escape_state(current_r_rs, current_v_zamo_vec, true)
	return true


func _enter_single_leg_solar_flyby() -> void:
	flyby_elapsed_s = 0.0
	dwell_left = 0.0
	_reset_grand_tour_state()
	if using_sim_escape and sim != null and sim.world is Dictionary:
		if str(sim.world.get("ship", {}).get("phase", "")) == "approaching":
			_flyby_approach_total_yr = float(sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
	in_flight = true
	if backdrop != null and backdrop.is_active():
		backdrop.deactivate()
	_set_phase(PHASE_SOLAR_FLYBY)
	_flyby_gaze_gal = _ship_heading_gal_in_world(_metrics_world({}))
	_refresh_single_leg_flyby_focus()
	_cue_bow_view()
	leg_changed.emit(leg_index, current_leg_id(), current_leg_name())


func _step_act2_relativistic_return(dt: float) -> bool:
	act2_elapsed_s += dt
	if backdrop != null and backdrop.is_active():
		backdrop.deactivate()
	if not _step_flight_tick(dt):
		return false
	if is_single_leg_flyby():
		if using_sim_escape:
			if not in_flight:
				return _finish_escape()
			var ship_phase := str(sim.world.get("ship", {}).get("phase", "")) if sim != null and sim.world is Dictionary else ""
			if ship_phase == "approaching" or _heliocentric_dist_au() < SOLAR_FLYBY_ENTER_AU:
				_enter_single_leg_solar_flyby()
		else:
			if act2_elapsed_s >= ACT2_SINGLE_LEG_DURATION_S:
				_enter_single_leg_solar_flyby()
		return true

	# Legacy multi-leg Act II -> Neptune arrival.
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
	if is_single_leg_flyby():
		# Single continuous NON-STOP 3D glide: Saturn ring flyby -> inner Sol -> smooth Earth braking!
		var u_before := _grand_tour_u()
		flyby_elapsed_s += dt
		_refresh_single_leg_flyby_focus()
		if in_flight:
			if not _step_flight_tick(dt):
				return false
			var u_after := _grand_tour_u()
			if dt > 1.0e-6 and u_after > u_before:
				var inst_rate := clampf((u_after - u_before) / dt, 1.0 / 900.0, 1.0 / 40.0)
				var blend := clampf(dt * 0.6, 0.02, 0.25)
				_ema_du_per_sec = clampf(lerpf(_ema_du_per_sec, inst_rate, blend), 1.0 / 900.0, 1.0 / 40.0)
			_refresh_single_leg_flyby_focus()
			_update_flyby_gaze(dt, _metrics_world({}))
			if not using_sim_escape and flyby_elapsed_s >= FLYBY_SINGLE_LEG_DURATION_S:
				in_flight = false
				_on_leg_arrived()
			return true
		return _finish_escape()

	# Legacy multi-leg Act III (Neptune -> Saturn -> Jupiter -> Mars -> Earth).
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
## In kerr_orbit, triggers the thrilling slingshot maneuver instead of skipping past it;
## calling skip_next_leg() again in kerr_slingshot jumps straight to relativistic_return.
func skip_next_leg() -> bool:
	if not active or complete:
		return false
	if sim != null:
		sim.drain()
	_reset_interp_snapshots(true)
	_phase_focus_elapsed_s = 0.0
	if not _leg0_committed:
		_leg0_committed = true
		if not _commit_leg(0):
			return false

	match escape_phase:
		PHASE_KERR_ORBIT:
			return trigger_slingshot()
		PHASE_KERR_SLINGSHOT:
			slingshot_elapsed_s = SLINGSHOT_DURATION_S
			act1_elapsed_s = ACT1_DURATION_S
			orbit_angle_rad = _slingshot_target_angle
			current_r_rs = KERR_HANDOFF_R_RS + 1.0
			if backdrop != null:
				backdrop.deactivate()
			_set_phase(PHASE_RELATIVISTIC_RETURN)
			if demo != null and demo.has_method("_apply_journey_world"):
				demo._apply_journey_world()
			return true
		PHASE_RELATIVISTIC_RETURN:
			if backdrop != null and backdrop.is_active():
				backdrop.deactivate()
			if is_single_leg_flyby():
				if using_sim_escape and in_flight:
					if not _fast_forward_to_approach():
						return false
					if not in_flight:
						return _finish_escape()
				else:
					act2_elapsed_s = ACT2_SINGLE_LEG_DURATION_S
				if escape_phase == PHASE_RELATIVISTIC_RETURN:
					_enter_single_leg_solar_flyby()
				return true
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
			if is_single_leg_flyby():
				return _skip_next_grand_tour_stop()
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
		_reset_interp_snapshots(true)
	if initial_dtau > 0.0:
		_cue_bow_view()
	leg_changed.emit(leg_index, current_leg_id(), current_leg_name())
	return true


func _step_flight_tick(dt: float) -> bool:
	if sim == null:
		return true
	if not using_sim_escape:
		return _send([], dt / SECONDS_PER_YEAR)
	var jstate := str(sim.world.get("journey", {}).get("state", ""))
	if jstate != "committed":
		in_flight = false
		if jstate == "arrived":
			_on_leg_arrived()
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
	var ship_d: Dictionary = sim.world.get("ship", {}) if sim.world.get("ship") is Dictionary else {}
	var ship_phase := str(ship_d.get("phase", ""))
	var ship_beta := float(ship_d.get("beta", 0.0))
	var rem_yr := float(sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
	var plan: Dictionary = sim.world.get("journey", {}).get("plan", {}) if sim.world.get("journey", {}).get("plan") is Dictionary else {}
	var tau_now := float(sim.world.get("clock", {}).get("tau", 0.0))

	if leg_index == 0:
		if escape_phase == PHASE_KERR_SLINGSHOT:
			if ship_phase == "boosting":
				var boost_budget := maxf(SLINGSHOT_DURATION_S * 0.80 - slingshot_elapsed_s, 0.5)
				if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > boost_budget:
					return clampf(rem_yr / (boost_budget * TICK_HZ), base_dtau, 0.95)
				return base_dtau
			# Once cruising during the final seconds of slingshot, step real-time so gamma (~252.5)
			# holds steady and the full relativistic Starbow cruise plays out during Act II.
			return base_dtau

		if is_single_leg_flyby() and escape_phase == PHASE_SOLAR_FLYBY:
			return _compute_single_leg_flyby_dtau(base_dtau, ship_phase, ship_beta, rem_yr)

		if ship_phase == "boosting":
			var wall_left := maxf(2.0 - act2_elapsed_s, 0.25)
			if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > wall_left:
				return clampf(rem_yr / (wall_left * TICK_HZ), base_dtau, 0.95)
			return base_dtau
		if ship_phase == "cruising":
			if rem_yr <= 0.0 and not plan.is_empty():
				var burn := float(plan.get("boost_minutes", 0.0)) / MINUTES_PER_YEAR
				var total := float(plan.get("ship_years", 0.0))
				rem_yr = maxf(0.0, (total - burn) - maxf(0.0, tau_now - _leg_start_tau))
			var target_act2 := ACT2_SINGLE_LEG_DURATION_S if is_single_leg_flyby() else ACT2_DURATION_S
			var wall_left := maxf(target_act2 - act2_elapsed_s, 0.5)
			var ticks_left := maxf(wall_left * TICK_HZ, 1.0)
			var step_yr := rem_yr / ticks_left if rem_yr > 0.0 else base_dtau
			if rem_yr > 0.0 and step_yr >= rem_yr:
				step_yr = rem_yr + maxf(rem_yr * 1.0e-9, 1.0e-18)
			return clampf(step_yr, base_dtau, 0.95)
		if is_single_leg_flyby() and ship_phase == "braking":
			# Step braking cleanly up to the approaching boundary without overshooting into arrival.
			if rem_yr > 0.0:
				var brake_step := rem_yr / maxf(1.5 * TICK_HZ, 1.0)
				if brake_step >= rem_yr:
					brake_step = rem_yr + maxf(rem_yr * 1.0e-9, 1.0e-18)
				return clampf(brake_step, base_dtau, 0.95)
			return base_dtau
		# Legacy Leg 0 braking / final approach into Neptune
		if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > 12.0:
			return clampf(rem_yr / (3.0 * TICK_HZ), base_dtau, 0.95)
		return clampf(base_dtau * 2.0, base_dtau, 0.95)

	# Legacy in-system planetary flyby legs (Saturn, Jupiter, Mars, Earth).
	if ship_phase == "approaching":
		return base_dtau
	if rem_yr > 0.0 and rem_yr * SECONDS_PER_YEAR > 20.0:
		return clampf(rem_yr / (4.0 * TICK_HZ), base_dtau, 0.95)
	return clampf(base_dtau * 2.0, base_dtau, 0.95)


func _skip_next_grand_tour_stop() -> bool:
	# Step smoothly to the next upcoming planet pass: Saturn -> Jupiter -> Mars -> Earth!
	if not bool(_flyby_passed.get("saturn", false)):
		return _skip_to_grand_tour_u(0.45, ["saturn"])
	if not bool(_flyby_passed.get("jupiter", false)):
		if _flyby_focus_id == "quiet_outer":
			return _skip_to_grand_tour_u(0.46, ["saturn"])
		return _skip_to_grand_tour_u(0.73, ["saturn", "jupiter"])
	if not bool(_flyby_passed.get("mars", false)):
		if _flyby_focus_id == "quiet_inner":
			return _skip_to_grand_tour_u(0.74, ["saturn", "jupiter"])
		_flyby_passed["mars"] = true
		if not visited_legs.has("mars"):
			visited_legs.append("mars")
		if using_sim_escape and in_flight:
			return _fast_forward_current_leg()
		return _finish_escape()
	if using_sim_escape and in_flight:
		return _fast_forward_current_leg()
	return _finish_escape()


func _skip_to_grand_tour_u(target_u: float, pass_ids: Array[String]) -> bool:
	for pid: String in pass_ids:
		_flyby_passed[pid] = true
		if not visited_legs.has(pid):
			visited_legs.append(pid)
	if using_sim_escape and sim != null and in_flight:
		if not sim.drain():
			failed = sim.last_error
			return false
		# Ensure we are in the approaching phase first.
		if str(sim.world.get("ship", {}).get("phase", "")) != "approaching":
			if not _fast_forward_to_approach():
				return false
			if not in_flight:
				return _finish_escape()
		var u_now := _grand_tour_u()
		if target_u > u_now + 0.005 and _flyby_approach_total_yr > 0.0:
			var want_yr := (target_u - u_now) * _flyby_approach_total_yr
			var rem_yr := float(sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
			var total_step := minf(want_yr, maxf(rem_yr * 0.92, 0.0))
			if total_step > 0.0:
				var n_sub := 4
				var sub_yr := total_step / float(n_sub)
				for _i in n_sub:
					if str(sim.world.get("journey", {}).get("state", "")) != "committed":
						in_flight = false
						break
					if not _send([], sub_yr, false):
						return false
					_refresh_single_leg_flyby_focus()
				if not in_flight:
					_on_leg_arrived()
					return true
		_measured_flyby_km_per_yr = 0.0
		_reset_interp_snapshots(true)
	else:
		flyby_elapsed_s = maxf(flyby_elapsed_s, target_u * FLYBY_GRAND_TOUR_DURATION_S)
	_refresh_single_leg_flyby_focus()
	_flyby_gaze_gal = _compute_flyby_target_gaze(_metrics_world({}), _grand_tour_u())
	return true


func _angular_rate_cap_yr(ship_beta: float) -> float:
	var v_kin_km_yr := maxf(ship_beta, 0.0) * C_KM_PER_S * SECONDS_PER_YEAR
	var v_est_km_yr := (5.0e9 / maxf(_flyby_approach_total_yr, 1.0e-5)) if _flyby_approach_total_yr > 0.0 else 0.0
	var v_eff_km_yr := maxf(v_kin_km_yr, _measured_flyby_km_per_yr if _measured_flyby_km_per_yr > 1.0 else v_est_km_yr)
	if v_eff_km_yr <= 1.0:
		return INF
	var min_cap_yr := INF
	for bid: String in ["saturn", "jupiter", "mars", "earth"]:
		var st := _body_rel_state(bid)
		if not bool(st.get("found", false)):
			continue
		var dist := float(st.get("dist_km", INF))
		if not is_finite(dist) or dist <= 0.0:
			continue
		var b_min := float(GRAND_TOUR_B_MIN_KM.get(bid, 50000.0))
		var r_eff := maxf(dist, b_min)
		# Smooth C-infinity apparent angular-rate law: d_theta = (ds * b_min) / r^2 <= 0.0018 rad/tick (~2.0 deg/s at 20 Hz).
		var max_km_by_angle := (r_eff * r_eff / b_min) * FLYBY_MAX_ANGULAR_RAD_TICK
		var cap_yr := max_km_by_angle / v_eff_km_yr
		if cap_yr < min_cap_yr:
			min_cap_yr = cap_yr
	return min_cap_yr


func _compute_single_leg_flyby_dtau(base_dtau: float, ship_phase: String, ship_beta: float, rem_yr: float) -> float:
	if rem_yr <= 0.0:
		return base_dtau
	if ship_phase != "approaching":
		# Finish any remaining cruise/braking ticks right up to the approaching boundary.
		var step_pre := rem_yr / maxf(1.0 * TICK_HZ, 1.0)
		if step_pre >= rem_yr:
			step_pre = rem_yr + maxf(rem_yr * 1.0e-9, 1.0e-18)
		return clampf(step_pre, base_dtau, 0.95)
	if _flyby_approach_total_yr <= 0.0:
		_flyby_approach_total_yr = rem_yr

	var u_now := _grand_tour_u()
	# Smooth constant-flow Grand Tour across Saturn -> Jupiter -> Mars with NO per-planet
	# brake-slamming; ease smoothly only into the final Earth arrival brake (u > 0.90).
	if u_now <= 0.90:
		var wall_left := maxf(FLYBY_GRAND_TOUR_DURATION_S - flyby_elapsed_s, 6.0)
		var ticks_left := maxf(wall_left * TICK_HZ, 60.0)
		var step_yr := rem_yr / ticks_left
		return clampf(step_yr, FLYBY_MIN_DTAU_YR, 0.95)

	# Final Earth arrival deceleration over u > 0.90 (>= EARTH_BRAKE_MIN_TICKS ticks).
	if _earth_brake_ticks_total <= 0:
		var brake_wall := maxf(FLYBY_GRAND_TOUR_DURATION_S - flyby_elapsed_s, 6.0)
		_earth_brake_ticks_total = maxi(int(round(brake_wall * TICK_HZ)), EARTH_BRAKE_MIN_TICKS)
		_earth_brake_ticks_done = 0
	var rem_ticks := maxi(_earth_brake_ticks_total - _earth_brake_ticks_done, 1)
	var step_brake := rem_yr / float(rem_ticks)
	if step_brake >= rem_yr:
		step_brake = rem_yr + maxf(rem_yr * 1.0e-9, 1.0e-18)
	elif rem_ticks > 1:
		_earth_brake_ticks_done += 1
	return clampf(step_brake, FLYBY_MIN_DTAU_YR, 0.95)


func _fast_forward_to_approach() -> bool:
	if sim == null or not using_sim_escape:
		return true
	if not sim.drain():
		failed = sim.last_error
		return false
	for _i in 120:
		if str(sim.world.get("journey", {}).get("state", "")) != "committed":
			in_flight = false
			break
		var ph := str(sim.world.get("ship", {}).get("phase", ""))
		if ph == "approaching":
			break
		var left := float(sim.world.get("consequence", {}).get("phase_remaining_yr", 0.0))
		var tau_now := float(sim.world.get("clock", {}).get("tau", 0.0))
		var step_dt: float
		if left > 0.0:
			step_dt = minf(left + maxf(left * 1.0e-9, maxf(absf(tau_now) * 4.0e-15, 1.0e-18)), 0.99)
		else:
			step_dt = 0.001
		if not _send([], step_dt, false):
			return false
	in_flight = str(sim.world.get("journey", {}).get("state", "")) == "committed"
	_reset_interp_snapshots(true)
	if not in_flight:
		_on_leg_arrived()
	return true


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
		if not _send([], 0.0, false):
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
		if not _send([], step_dt, false):
			return false
	in_flight = str(sim.world.get("journey", {}).get("state", "")) == "committed"
	_reset_interp_snapshots(true)
	if not in_flight:
		_on_leg_arrived()
	return true


func _on_leg_arrived() -> void:
	if is_single_leg_flyby():
		if not visited_legs.has("earth"):
			visited_legs.append("earth")
		if escape_phase == PHASE_KERR_ORBIT or escape_phase == PHASE_KERR_SLINGSHOT:
			return
		_finish_escape()
		return

	var lid := current_leg_id()
	if not lid.is_empty() and not visited_legs.has(lid):
		visited_legs.append(lid)
	if leg_index == 0:
		if escape_phase == PHASE_KERR_ORBIT or escape_phase == PHASE_KERR_SLINGSHOT:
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
	hold_orbit = false
	if not visited_legs.has("earth"):
		visited_legs.append("earth")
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
	_reset_interp_snapshots()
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
	_phase_focus_elapsed_s = 0.0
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


func _send(intents: Array, dtau: float, allow_pipeline: bool = true) -> bool:
	if sim == null:
		return true
	sim.intent_source = "tour" if not intents.is_empty() else "tick"
	if not sim.send(intents, dtau, allow_pipeline and intents.is_empty()):
		failed = sim.last_error
		return false
	if not intents.is_empty() and not sim.caller_refused().is_empty():
		failed = str(sim.caller_refused())
		return false
	_record_interp_snapshot(sim.world)
	world_updated.emit(sim.world)
	return true
