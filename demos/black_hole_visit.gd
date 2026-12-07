extends RefCounted
## M3.6 of R1-M3-BLACK-HOLES (design m3-black-holes.md §M3.6, D-52, D-53): the Sgr A* demo
## aboard the unified 3D ship. Its own simulation session (scenario sgr_a, protocol 2.6), apart
## from the ship's normal navigation session, which it replaces while it runs.
##
## The journey: hover at 10^6 r_s (1.34 ly from Sgr A*), then the stops in STOPS, one per
## "next stop" (N): approach to 10 r_s at local beta 0.1, hover; on to 5 and 3 r_s; orbit at 3 r_s;
## hover again. Every number on the HUD is a field of the sim's gr section (hud_lines formats,
## it never derives). Pacing is the only client choice: how much ship time one tick asks for.
##
## Pacing (never shown, so it may be approximate): during an approach each tick asks for a
## fraction of the remaining ship time, estimated as distance / (beta_local c) in flat space;
## the sim lands on the target exactly and hovers for whatever is left of the tick (sim/gr.ail
## advanceS). So a long approach reads as a steady fall in log r. Hovering and orbiting run at
## WARP ship-seconds per real second.

const SCENARIO := "sgr_a"
const SEED := 424242
const TICK_HZ := 20.0 # GalaxyMap.TICK_HZ: the ship demo's live tick rate
const WARP := 30.0 # ship-seconds per real second while hovering or orbiting (one orbit at 3 r_s ~ 46 s)
const APPROACH_FRACTION := 0.05 # of the remaining (estimated) approach time per tick
const APPROACH_FLOOR_RS := 0.05 # the smallest approach step, in r_s of travel
const FINISH_FACTOR := 3.0 # K: ask for 3x the flat estimate; the sim lands exactly and hovers the rest
const C_MS := 299792458.0
const YEAR_S := 31557600.0
const BETA := 0.1
const MAX_DTAU := 1.0 # ship-years: the protocol's largest tick (sim/protocol.ail, bad_step above)
## The scripted stops after the start (hover at 10^6 r_s). Plan M3.6: approach 10^6 -> 10 at
## beta 0.1, hover, then 5 -> 3, then orbit.
const STOPS := [
	{"label": "Approach to 10 r_s (β 0.1)", "intents": [{"k": "gr_approach", "to_r": 10.0, "beta_local": BETA}]},
	{"label": "Approach to 5 r_s (β 0.1)", "intents": [{"k": "gr_approach", "to_r": 5.0, "beta_local": BETA}]},
	{"label": "Approach to 3 r_s (β 0.1)", "intents": [{"k": "gr_approach", "to_r": 3.0, "beta_local": BETA}]},
	{"label": "Orbit at 3 r_s", "intents": [{"k": "gr_orbit"}]},
	{"label": "Hover at 3 r_s", "intents": [{"k": "gr_hover"}]},
]
const SKY_CAPTION := "Sky: the Milky Way and stars as seen from Sol, lensed by the hole (the true Galactic-Centre sky is later work)"
const KERR_SKY_CAPTION := "Sky: Milky Way & starfield lensed by Kerr metric (Sol sky; catalogue star splats off for a/M > 0)"
const KERR_SPINS := [0.0, 0.5, 0.9, 0.998]
const KERR_RADII_RS := [10.0, 5.0, 3.0]
const KERR_MIN_VISIT_R_RS := 3.0
const KERR_MIN_ORBIT_R_RS := 3.0
const KERR_MAX_VISIT_R_RS := 1000000.0
const KERR_DEFAULT_MASS_MSUN := 4297000.0
const KERR_ROGUE_MASS_MSUN := 10.0
const KERR_BUBBLE_RADIUS_M := 100.0
const KERR_MODES := ["hover", "orbit_pro", "orbit_ret", "zamo"]

var sim: SimBridge
var stops_taken := 0
var ring_pending := false
var ring_reported := false
var last_error := ""
## The sim's Archive events this session, in order (bh_enter, bh_hover, bh_ring; design §M3.4).
var archive_events: Array = []

## R2-KERR K1.6 spinning Kerr black-hole visit state (presets & spin controls).
var kerr_active := false
var kerr_spin := 0.9
var kerr_r_rs := 10.0
var kerr_mass_msun := KERR_DEFAULT_MASS_MSUN
var kerr_mode := "hover"
var kerr_bubble_radius_m := KERR_BUBBLE_RADIUS_M


## A new sgr_a session. archive_rows: the codex table (LoreLoader.archive_rows), so the sim can
## unlock the black-hole entries. params: optional bh_mass_msun / bh_r (scenario parameters).
func start(archive_rows: Array, params := {}) -> bool:
	sim = SimBridge.new()
	sim.want_minor = SimBridge.GR_MINOR
	sim.archive_rows = archive_rows
	if not sim.start() or not sim.new_game(SEED, SCENARIO, false, params):
		last_error = sim.last_error
		sim.stop()
		return false
	if sim.gr.is_empty():
		last_error = "no gr section"
		sim.stop()
		return false
	_take_events(sim.state.get("events", []))
	return true


func _take_events(events: Array) -> void:
	for e in events:
		if e is Dictionary and e.get("k", "") == "archive":
			archive_events.append(str(e.get("event", "")))


func stop() -> void:
	if sim != null:
		sim.stop()


func gr() -> Dictionary:
	return sim.gr if sim != null else {}


func approaching() -> bool:
	return gr().get("mode", "") == "approach"


func next_label() -> String:
	return STOPS[stops_taken].label if stops_taken < STOPS.size() else ""


## N: the next stop's intents, at once (dtau 0). False past the last stop, during an approach,
## or when the sim refuses (last_error = its reason; the state is unchanged).
func next_stop() -> bool:
	if sim == null or stops_taken >= STOPS.size() or approaching():
		return false
	if not sim.send(STOPS[stops_taken].intents.duplicate(true), 0.0):
		last_error = sim.last_error
		return false
	_take_events(sim.last_events)
	if not sim.last_refused.is_empty():
		last_error = str(sim.last_refused[0].get("reason", "refused"))
		return false
	stops_taken += 1
	return true


## Intents at once (dtau 0), outside the scripted stops (captures: an orbit at 10 or 5 r_s).
func send_now(intents: Array) -> bool:
	if sim == null or not sim.send(intents, 0.0):
		return false
	_take_events(sim.last_events)
	return sim.last_refused.is_empty()


## One live tick (TICK_HZ): pace_years of ship time, with the first ring star if one is pending.
func step() -> bool:
	return _send(pace_years(gr()))


## K: the rest of an approach now, in as few ticks as the protocol allows (dtau <= 1 ship-year
## per tick): from 10^6 r_s that is ~14 ticks; from 10 r_s, one.
func finish_approach() -> bool:
	if not approaching():
		return false
	for i in 64:
		if not approaching():
			return true
		if not _send(minf(MAX_DTAU, FINISH_FACTOR * approach_rest_years(gr()) + APPROACH_FLOOR_RS * approach_unit_years(gr()))):
			return false
	return not approaching()


## The client saw its first ring star (the sky's ring-star path fired); the sim echoes bh_ring.
func report_ring() -> void:
	if not ring_reported:
		ring_pending = true


func _send(dtau: float) -> bool:
	if sim == null:
		return false
	var intents := [{"k": "gr_ring"}] if ring_pending else []
	sim.intent_source = "tick" # R1-SHIP-UI NT1: a client observation, never a decision
	if not sim.send(intents, dtau):
		last_error = sim.last_error
		return false
	_take_events(sim.last_events)
	if ring_pending:
		ring_pending = false
		ring_reported = true
	return true


## Ship-years per r_s of travel at the commanded local speed, flat estimate (pacing only).
static func approach_unit_years(g: Dictionary) -> float:
	return float(g.get("rs_m", 0.0)) / (maxf(float(g.get("beta_local", BETA)), 1e-6) * C_MS) / YEAR_S


static func approach_rest_years(g: Dictionary) -> float:
	return absf(float(g.get("r", 0.0)) - float(g.get("to_r", 0.0))) * approach_unit_years(g)


## Ship-years one live tick asks for.
static func pace_years(g: Dictionary) -> float:
	if g.get("mode", "") == "approach":
		return minf(MAX_DTAU, maxf(APPROACH_FRACTION * approach_rest_years(g), APPROACH_FLOOR_RS * approach_unit_years(g)))
	return WARP / TICK_HZ / YEAR_S


# ------------------------------------------------------------ HUD (formats only)
## The black-hole HUD: each number is one gr field, formatted (unit changes only: radians to
## degrees or arcseconds). Empty for an empty section.
static func hud_lines(g: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if g.is_empty():
		return out
	out.append("%s · %s M☉ · r_s %s m" % [g.hole_id, sci(float(g.mass_msun), 3), sci(float(g.rs_m), 2)])
	var r := r_text(float(g.r))
	var motion := "β_local %.4f (γ %.4f)" % [float(g.beta_local), float(g.gamma_local)]
	match str(g.mode):
		"approach": out.append("APPROACHING r = %s r_s → %s r_s · %s" % [r, r_text(float(g.to_r)), motion])
		"orbit": out.append("ORBITING at r = %s r_s · %s · %s" % [r, motion, "stable (r ≥ 3, the ISCO)" if g.orbit_stable else "UNSTABLE (inside the ISCO)"])
		_: out.append("HOVERING at r = %s r_s" % r)
	out.append("static clock %s · 1 ship-hour = %s home hours" % [ratio_text(float(g.static_clock), 6), ratio_text(float(g.home_per_ship), 4)])
	out.append("shadow half-angle %s · incoming light ×%s (blueshift)" % [angle_text(float(g.shadow)), ratio_text(float(g.blueshift), 4)])
	out.append("tide across the bubble %s g radial · %s g squeeze" % [sci(float(g.tidal_radial_g), 2), sci(float(g.tidal_transverse_g), 2)])
	match str(g.mode):
		"hover": out.append("hover %s g · not felt (bubble) · %s W per kg of m_eff" % [sci(float(g.hover_accel_g), 2), sci(float(g.hover_power_w_per_kg), 2)])
		"orbit": out.append("free fall: 0 W (in orbit nothing holds the ship up)")
		_: out.append("drive: kinematic approach (no hover load)")
	out.append(SKY_CAPTION)
	return out


const _SUP := {"0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻"}

static func _sup(n: int) -> String:
	var s := ""
	for ch in str(n):
		s += _SUP[ch]
	return s


## x in scientific form (d decimals) outside [0.01, 1000), plain otherwise.
static func sci(x: float, d := 2) -> String:
	if x == 0.0 or not is_finite(x):
		return "0" if x == 0.0 else str(x)
	var ax := absf(x)
	if ax >= 0.01 and ax < 1000.0:
		return ("%." + str(d) + "f") % x
	var e := floori(log(ax) / log(10.0))
	var m := x / pow(10.0, e)
	var ms := ("%." + str(d) + "f") % m
	if absf(float(ms)) >= 10.0: # rounding carried into the next decade
		e += 1
		ms = ("%." + str(d) + "f") % (x / pow(10.0, e))
	return "%s×10%s" % [ms, _sup(e)]


## A ratio near 1 with enough decimals to show its departure from 1 (at least min_d).
static func ratio_text(x: float, min_d := 4) -> String:
	var off := absf(x - 1.0)
	var d := min_d
	if off > 0.0:
		d = clampi(maxi(min_d, ceili(-log(off) / log(10.0)) + 2), min_d, 12)
	return ("%." + str(d) + "f") % x


static func r_text(r: float) -> String:
	return "%.2f" % r if r < 1000.0 else sci(r, 2)


static func angle_text(rad: float) -> String:
	var deg := rad_to_deg(rad)
	return "%.2f°" % deg if deg >= 0.01 else "%.3f″" % (deg * 3600.0)


# ------------------------------------------------------------ R2-KERR K1.6 Spinning Visit

## All 12 canonical Kerr visit presets (a/M in {0.0, 0.5, 0.9, 0.998} x r in {10, 5, 3} r_s).
static func kerr_presets() -> Array:
	var out := []
	for sp: float in KERR_SPINS:
		for r_val: float in KERR_RADII_RS:
			out.append({
				"id": "kerr_s%.3f_r%.0f" % [sp, r_val],
				"label": "a/M = %.3f · r = %.0f r_s" % [sp, r_val],
				"spin": sp,
				"r_rs": r_val,
				"isco_pro_r_rs": Kerr.isco_pro(sp),
				"isco_ret_r_rs": Kerr.isco_ret(sp)
			})
	return out


## Start or reconfigure a spinning Kerr black-hole visit session (equatorial plane, outside 3 r_s).
func start_kerr_visit(spin: float = 0.9, r_rs: float = 10.0,
		mass_msun: float = KERR_DEFAULT_MASS_MSUN, mode: String = "hover") -> bool:
	last_error = ""
	if not Kerr.valid_spin(spin) or spin > KerrTableLoader.MAX_TABLE_SPIN:
		last_error = "unsupported_spin"
		return false
	if not is_finite(r_rs) or r_rs < KERR_MIN_VISIT_R_RS or r_rs > KERR_MAX_VISIT_R_RS:
		last_error = "orbit_below_3rs_prohibited" if r_rs < KERR_MIN_VISIT_R_RS else "bad_radius"
		return false
	if not is_finite(mass_msun) or mass_msun <= 0.0:
		last_error = "bad_mass"
		return false
	if not KERR_MODES.has(mode):
		last_error = "bad_mode"
		return false
	kerr_spin = spin
	kerr_r_rs = r_rs
	kerr_mass_msun = mass_msun
	kerr_mode = mode
	kerr_active = true
	return true


func stop_kerr_visit() -> void:
	kerr_active = false


func set_kerr_spin(spin: float) -> bool:
	if not Kerr.valid_spin(spin) or spin > KerrTableLoader.MAX_TABLE_SPIN:
		last_error = "unsupported_spin"
		return false
	kerr_spin = spin
	last_error = ""
	return true


func set_kerr_radius(r_rs: float) -> bool:
	if not is_finite(r_rs) or r_rs < KERR_MIN_VISIT_R_RS or r_rs > KERR_MAX_VISIT_R_RS:
		last_error = "orbit_below_3rs_prohibited" if r_rs < KERR_MIN_VISIT_R_RS else "bad_radius"
		return false
	kerr_r_rs = r_rs
	last_error = ""
	return true


func set_kerr_mode(mode: String) -> bool:
	if not KERR_MODES.has(mode):
		last_error = "bad_mode"
		return false
	if (mode == "orbit_pro" or mode == "orbit_ret") and kerr_r_rs < KERR_MIN_ORBIT_R_RS:
		last_error = "orbit_below_3rs_prohibited"
		return false
	kerr_mode = mode
	last_error = ""
	return true


func select_kerr_preset(spin: float, r_rs: float, mode: String = "hover") -> bool:
	return start_kerr_visit(spin, r_rs, kerr_mass_msun, mode)


func kerr_telemetry() -> Dictionary:
	return build_kerr_telemetry(kerr_r_rs, kerr_spin, kerr_mass_msun, kerr_mode, kerr_bubble_radius_m)


## Build complete float64 Kerr visit telemetry from physics/kerr.gd (sunholo/relativity 0.14.0).
static func build_kerr_telemetry(r_rs: float, spin: float, mass_msun: float = KERR_DEFAULT_MASS_MSUN,
		mode: String = "hover", bubble_radius_m: float = KERR_BUBBLE_RADIUS_M) -> Dictionary:
	var u := 2.0 * r_rs
	var rs_m := Kerr.rs_metres(mass_msun)
	var horizon_r := Kerr.horizon_r(spin)
	var horizon_in := Kerr.horizon_inner_r(spin)
	var ergo_r := Kerr.static_limit_r(spin, 0.0)
	var ph_pro := Kerr.photon_orbit_pro(spin)
	var ph_ret := Kerr.photon_orbit_ret(spin)
	var isco_p := Kerr.isco_pro(spin)
	var isco_r := Kerr.isco_ret(spin)
	var isco_below_2 := isco_p < 2.0
	var isco_note := ("Prograde ISCO %.4f r_s (< 2 r_s; readout only, orbit floor %.0f r_s)" % [isco_p, KERR_MIN_ORBIT_R_RS]) if isco_below_2 else ("Prograde ISCO %.4f r_s" % isco_p)

	var lapse := Kerr.zamo_clock_rate(u, 0.0, spin)
	var static_clk := Kerr.static_clock_rate_kerr(u, 0.0, spin)
	var clk_pro := Kerr.orbit_clock_rate_kerr(u, spin, 1.0)
	var clk_ret := Kerr.orbit_clock_rate_kerr(u, spin, -1.0)
	var isco_p_clk := Kerr.orbit_clock_rate_kerr(2.0 * isco_p, spin, 1.0)
	var v_orb_pro := Kerr.orbit_local_speed_kerr(u, spin, 1.0)
	var v_orb_ret := Kerr.orbit_local_speed_kerr(u, spin, -1.0)

	var v_zamo: PackedFloat64Array
	var ship_clk: float
	var tide_mode: int
	var tide_param := 0.0
	var hovering := mode == "hover"
	if mode == "orbit_pro":
		v_zamo = Kerr.circular_velocity(u, spin, 1.0)
		ship_clk = clk_pro
		tide_mode = Kerr.TIDE_ORBIT
		tide_param = 1.0
	elif mode == "orbit_ret":
		v_zamo = Kerr.circular_velocity(u, spin, -1.0)
		ship_clk = clk_ret
		tide_mode = Kerr.TIDE_ORBIT
		tide_param = -1.0
	elif mode == "zamo":
		v_zamo = PackedFloat64Array([0.0, 0.0, 0.0])
		ship_clk = lapse
		tide_mode = Kerr.TIDE_ZAMO
	else:
		v_zamo = Kerr.static_velocity(u, spin)
		ship_clk = static_clk
		tide_mode = Kerr.TIDE_HOVER

	var gamma_z := Kerr.gamma_velocity(v_zamo)
	var omb_z := Kerr.one_minus_beta_velocity(v_zamo)
	var omega_fd := Kerr.frame_drag_omega(u, 0.0, spin)
	var omega_si := Kerr.frame_drag_rad_s(r_rs, mass_msun, spin)
	var omega_h := Kerr.horizon_omega(spin)

	var psi_pro := Kerr.boundary_angle(u, spin, PI)
	var psi_ret := Kerr.boundary_angle(u, spin, 0.0)
	var psi_top := Kerr.boundary_angle(u, spin, PI * 0.5)
	var asym_pct := 100.0 * (psi_ret - psi_pro) / (psi_ret + psi_pro)

	# Near-edge frame-dragging twist readout via Carter traceLens (prograde & retrograde sides).
	var twist_pro_rad := 0.0
	var twist_ret_rad := 0.0
	if spin > 0.0:
		var tr_p := Kerr.trace_lens(u, spin, Kerr.screen_dir(psi_pro + 0.05, PI), 0.005)
		var tr_r := Kerr.trace_lens(u, spin, Kerr.screen_dir(psi_ret + 0.05, 0.0), 0.005)
		if tr_p.get("ok", false):
			twist_pro_rad = float(Kerr.lens_angles(tr_p, psi_pro + 0.05)["twist"])
		if tr_r.get("ok", false):
			twist_ret_rad = float(Kerr.lens_angles(tr_r, psi_ret + 0.05)["twist"])

	var g_pro_edge := Kerr.frequency_ratio(u, spin, Kerr.screen_dir(psi_pro + 0.02, PI), v_zamo)
	var g_ret_edge := Kerr.frequency_ratio(u, spin, Kerr.screen_dir(psi_ret + 0.02, 0.0), v_zamo)
	var hover_blue := 1.0 / static_clk

	var hover_a_g := Kerr.hover_accel_si(r_rs, mass_msun, spin) / Kerr.G0_SI if hovering else 0.0
	var hover_p_kg := Kerr.hover_power_per_kg(r_rs, mass_msun, spin) if hovering else 0.0
	var hover_note := "not felt (bubble)" if hovering else ("free fall: 0 W" if mode.begins_with("orbit") else "ZAMO local rest frame")

	var weyl_tensor := Kerr.tidal_tensor(u, spin, v_zamo)
	var tide_active := Kerr.tidal_readout_g(r_rs, mass_msun, spin, tide_mode, bubble_radius_m, tide_param)
	var tide_hover := Kerr.tidal_readout_g(r_rs, mass_msun, spin, Kerr.TIDE_HOVER, bubble_radius_m)
	var tide_pro := Kerr.tidal_readout_g(r_rs, mass_msun, spin, Kerr.TIDE_ORBIT, bubble_radius_m, 1.0)
	var tide_ret := Kerr.tidal_readout_g(r_rs, mass_msun, spin, Kerr.TIDE_ORBIT, bubble_radius_m, -1.0)

	var hole_label := "Sgr A* (Kerr)" if absf(mass_msun - KERR_DEFAULT_MASS_MSUN) < 1.0 else ("Rogue 10 M☉ (Kerr)" if absf(mass_msun - KERR_ROGUE_MASS_MSUN) < 0.01 else "Kerr Black Hole")
	return {
		"hole_id": hole_label,
		"mass_msun": mass_msun,
		"rs_m": rs_m,
		"r_rs": r_rs,
		"u": u,
		"spin": spin,
		"mode": mode,
		"bubble_radius_m": bubble_radius_m,
		"horizon_r_rs": horizon_r,
		"horizon_inner_r_rs": horizon_in,
		"ergosphere_eq_r_rs": ergo_r,
		"photon_pro_r_rs": ph_pro,
		"photon_ret_r_rs": ph_ret,
		"isco_pro_r_rs": isco_p,
		"isco_ret_r_rs": isco_r,
		"isco_pro_below_2rs": isco_below_2,
		"isco_pro_readout_note": isco_note,
		"orbit_floor_r_rs": KERR_MIN_ORBIT_R_RS,
		"orbit_pro_stable": r_rs >= isco_p,
		"orbit_ret_stable": r_rs >= isco_r,
		"zamo_lapse": lapse,
		"static_clock": static_clk,
		"orbit_clock_pro": clk_pro,
		"orbit_clock_ret": clk_ret,
		"isco_pro_clock": isco_p_clk,
		"ship_clock": ship_clk,
		"home_per_ship": 1.0 / ship_clk,
		"v_zamo": v_zamo,
		"gamma_zamo": gamma_z,
		"one_minus_beta_zamo": omb_z,
		"orbit_v_zamo_pro": v_orb_pro,
		"orbit_v_zamo_ret": v_orb_ret,
		"frame_drag_omega": omega_fd,
		"frame_drag_rad_s": omega_si,
		"horizon_omega": omega_h,
		"shadow_psi_pro_deg": rad_to_deg(psi_pro),
		"shadow_psi_ret_deg": rad_to_deg(psi_ret),
		"shadow_psi_top_deg": rad_to_deg(psi_top),
		"pinch_asymmetry_pct": asym_pct,
		"twist_pro_near_deg": rad_to_deg(twist_pro_rad),
		"twist_ret_near_deg": rad_to_deg(twist_ret_rad),
		"doppler_pro_edge": g_pro_edge,
		"doppler_ret_edge": g_ret_edge,
		"hover_blueshift": hover_blue,
		"hover_accel_g": hover_a_g,
		"hover_power_w_per_kg": hover_p_kg,
		"hover_note": hover_note,
		"weyl_tensor_rs": weyl_tensor,
		"tidal_stretch_g": float(tide_active["stretch_g"]),
		"tidal_transverse_g": float(tide_active["transverse_g"]),
		"tidal_polar_g": float(tide_active["polar_g"]),
		"tidal_hover_stretch_g": float(tide_hover["stretch_g"]),
		"tidal_pro_stretch_g": float(tide_pro["stretch_g"]),
		"tidal_ret_stretch_g": float(tide_ret["stretch_g"]),
		"sky_caption": KERR_SKY_CAPTION
	}


## Format Kerr telemetry fields for HUD/test output (formats only, never derives).
static func kerr_hud_lines(t: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if t.is_empty():
		return out
	out.append("%s · a/M = %.3f · %s M☉ · r_s %s m" % [t.hole_id, float(t.spin), sci(float(t.mass_msun), 3), sci(float(t.rs_m), 2)])
	out.append("MODE %s at r = %s r_s (u = %.1f M) · horizon %.4f r_s · ergosphere %.2f r_s" % [str(t.mode).to_upper(), r_text(float(t.r_rs)), float(t.u), float(t.horizon_r_rs), float(t.ergosphere_eq_r_rs)])
	out.append("ISCO: %s · Retrograde %.4f r_s (%s)" % [str(t.isco_pro_readout_note), float(t.isco_ret_r_rs), "stable" if bool(t.orbit_ret_stable) else "UNSTABLE"])
	out.append("Clocks (dτ/dt): ZAMO %s · Static %s · Pro %s · Retro %s · 1 ship-hr = %s home-hr" % [
		ratio_text(float(t.zamo_lapse), 5), ratio_text(float(t.static_clock), 5),
		ratio_text(float(t.orbit_clock_pro), 5), ratio_text(float(t.orbit_clock_ret), 5),
		ratio_text(float(t.home_per_ship), 4)])
	out.append("Frame dragging: ω = %.6f c³/GM (%s rad/s) · twist pro/ret %.2f° / %.2f° · D-pinch %.1f%%" % [
		float(t.frame_drag_omega), sci(float(t.frame_drag_rad_s), 2),
		float(t.twist_pro_near_deg), float(t.twist_ret_near_deg), float(t.pinch_asymmetry_pct)])
	out.append("Shadow pro/ret/top: %.2f° / %.2f° / %.2f° · Doppler edge ×%.3f / ×%.3f" % [
		float(t.shadow_psi_pro_deg), float(t.shadow_psi_ret_deg), float(t.shadow_psi_top_deg),
		float(t.doppler_pro_edge), float(t.doppler_ret_edge)])
	if str(t.mode) == "hover":
		out.append("Hover thrust %s g · %s · %s W/kg m_eff" % [sci(float(t.hover_accel_g), 2), str(t.hover_note), sci(float(t.hover_power_w_per_kg), 2)])
	else:
		out.append("Drive: %s (hover 0 g · 0 W/kg)" % str(t.hover_note))
	out.append("Weyl tide (%.0f m bubble): stretch %s g · trans %s g · polar %s g" % [
		float(t.bubble_radius_m), sci(float(t.tidal_stretch_g), 2),
		sci(float(t.tidal_transverse_g), 2), sci(float(t.tidal_polar_g), 2)])
	out.append(str(t.sky_caption))
	return out
