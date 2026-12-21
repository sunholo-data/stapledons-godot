#!/usr/bin/env python3
"""Independent Python oracle for R3-LOOP-EXPOSURE-REPORT (EX-1..EX-16).

Role: oracle (tools/python-allowlist.txt). Standard library only.
Reproduces the 13 analytical check rows (EX-1..EX-11, EX-15, EX-16) under §4.1's
integration-aware hearing rule, and recomputes every cell of a seed JSON dump.

Usage:
    python3 tools/loop_exposure_ref.py --check
    python3 tools/loop_exposure_ref.py --dump <seed-N.json>

Expected dump JSON shape:
    {
      "seed": 7,
      "voyage": {
        "p1": {"id": "...", "pos": [x, y, z]},
        "p2": {"id": "...", "pos": [x, y, z]},
        "tol_rad": 1e-7
      },
      "listeners": [
        {
          "id": "...",
          "pos": [x, y, z],
          "spans": [[techT, endT], ...],
          "tv_dish": null | float,
          "tv_array": null | float,
          "radar_dish": null | float,
          "radar_array": null | float,
          "p_radar_array": float,
          "p_radar_dish": float,          # optional
          "beam": null | "beam:P1#1@<t>" | {"label": "beam:P1#1", "t": float},
          "plans": null | "plan2@<t>" | {"label": "plan2", "t": float}
        }
      ]
    }
"""
import json
import math
import sys

# --- Physical constants (SI / IAU) ---
C_M_S = 299792458.0
H_J_S = 6.62607015e-34
K_B_J_K = 1.380649e-23
JULIAN_YEAR_S = 365.25 * 86400.0
LIGHT_YEAR_M = C_M_S * JULIAN_YEAR_S
DAY_S = 86400.0

SUN_TEMP_K = 5772.0
SUN_RADIUS_M = 6.957e8

# --- Design & registry parameters (design_docs/planned/r3/loop-exposure-report.md) ---
DISH_AREA_M2 = 0.70 * math.pi * (100.0 / 2.0) ** 2
ARRAY_AREA_M2 = 1.0e6
T_SYS_K = 25.0
N_POL = 1.0
SNR_THRESHOLD = 10.0
SNR_HINT = 5.0

TV_EIRP_W = 1.64 * 0.4 * 1.0e6
TV_BW_HZ = 0.1
TV_LOOK_S = 30.0 * DAY_S
TV_START_T = -164.0
TV_END_T = -90.0

RADAR_EIRP_W = 2.0e13
RADAR_BW_HZ = 1.0
# Unrounded OB-127 value from sunholo/observe ladder.typicalRadarOnS() (printed 217.6).
RADAR_ON_S = 217.5812831406462
RADAR_START_T = -139.0
RADAR_PROGRAMMES = 1.0
# Arecibo planetary radar: 100 tx-hours/yr * (1 MW / 2e13 W) / 1.0 full sky
ARECIBO_LIT_SHARE = (100.0 * 3600.0 / JULIAN_YEAR_S) * (1.0e6 / 2.0e13)

HORIZON_T = 10000.0
MAX_RADIUS_LY = 3000.0
BEAM_TOL_RAD = 1.0e-7
HOME_RADIUS_LY = 120.0 / 63241.077

EARTH_BEAM_POWER_W = 1.0e9
SHIP_PLAN_POWER_W = 1.0e6
BEAM_LAMBDA_M = 1.0e-6
BEAM_APERTURE_M = 10.0
OPTICAL_THROUGHPUT = 0.04
OPTICAL_N_PIX = 192.0
OPTICAL_DARK_PER_PIX_S = 3.0e-5
OPTICAL_DARK_S = OPTICAL_N_PIX * OPTICAL_DARK_PER_PIX_S
OPTICAL_RESOLUTION = 140.0
OPTICAL_LOOK_S = 30.0 * DAY_S
PLAN_SEND_DAYS = 30.0
LEG_TIME_FACTOR = 1.1
PORT_STAY_YEARS = 10.0


# --- Vector & ray geometry ---
def vec_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vec_norm(v):
    return math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])


def vec_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def vec_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def on_beam_line(ray_dir, offset, ang_tol=BEAM_TOL_RAD):
    if vec_norm(ray_dir) <= 0.0 or vec_norm(offset) <= 0.0:
        return False
    d = vec_dot(offset, ray_dir)
    if d <= 0.0:
        return False
    ang = math.atan2(vec_norm(vec_cross(offset, ray_dir)), d)
    return ang <= ang_tol


# --- Radio radiometer physics ---
def radiometer_gain(n_pol, bw_hz, look_s):
    return math.sqrt(n_pol * bw_hz * look_s)


def sefd_wm2_hz(area_m2, t_sys_k=T_SYS_K):
    return 2.0 * K_B_J_K * t_sys_k / area_m2


def radio_snr(eirp_w, bw_hz, look_s, area_m2, dist_ly):
    if dist_ly <= 0.0:
        return math.inf
    dist_m = dist_ly * LIGHT_YEAR_M
    flux = eirp_w / (4.0 * math.pi * dist_m * dist_m)
    link_snr = flux / (sefd_wm2_hz(area_m2) * bw_hz)
    return link_snr * radiometer_gain(N_POL, bw_hz, look_s)


def radio_reach_ly(eirp_w, bw_hz, look_s, area_m2, target_snr=SNR_THRESHOLD):
    flux_needed = target_snr * sefd_wm2_hz(area_m2) * bw_hz / radiometer_gain(N_POL, bw_hz, look_s)
    dist_m = math.sqrt(eirp_w / (4.0 * math.pi * flux_needed))
    return dist_m / LIGHT_YEAR_M


# --- Optical photon-counting physics ---
def aperture_gain(eff, area_m2, lam_m):
    return 4.0 * math.pi * eff * area_m2 / (lam_m * lam_m)


def airy_first_null_rad(lam_m, aperture_m):
    return 1.21967 * lam_m / aperture_m


def photon_rate_mono(eirp_w, dist_m, lam_m, area_m2, throughput):
    flux = eirp_w / (4.0 * math.pi * dist_m * dist_m)
    return flux * area_m2 * throughput * lam_m / (H_J_S * C_M_S)


def planck_photon_radiance(temp_k, lam_lo, lam_hi, steps=64):
    """Integrate 2*c / (lam^4 * (exp(h*c/(lam*k_B*T)) - 1)) over [lam_lo, lam_hi]."""
    h_step = (lam_hi - lam_lo) / steps

    def integrand(lam):
        x = H_J_S * C_M_S / (lam * K_B_J_K * temp_k)
        return 2.0 * C_M_S / ((lam ** 4) * math.expm1(x))

    total = integrand(lam_lo) + integrand(lam_hi)
    for i in range(1, steps):
        total += (4.0 if i % 2 == 1 else 2.0) * integrand(lam_lo + i * h_step)
    return total * h_step / 3.0


_SOL_RADIANCE_1UM = planck_photon_radiance(
    SUN_TEMP_K,
    BEAM_LAMBDA_M * (1.0 - 0.5 / OPTICAL_RESOLUTION),
    BEAM_LAMBDA_M * (1.0 + 0.5 / OPTICAL_RESOLUTION),
)


def sol_bg_rate(dist_sol_ly):
    if dist_sol_ly <= 0.0:
        return math.inf
    d_m = dist_sol_ly * LIGHT_YEAR_M
    a_rx = math.pi * (BEAM_APERTURE_M / 2.0) ** 2
    return math.pi * (SUN_RADIUS_M / d_m) ** 2 * _SOL_RADIANCE_1UM * a_rx * OPTICAL_THROUGHPUT


def optical_budget(power_w, dist_src_ly, dist_sol_ly, look_s=OPTICAL_LOOK_S):
    a_tx = math.pi * (BEAM_APERTURE_M / 2.0) ** 2
    a_rx = a_tx
    eirp_w = power_w * aperture_gain(1.0, a_tx, BEAM_LAMBDA_M)
    sig = photon_rate_mono(eirp_w, dist_src_ly * LIGHT_YEAR_M, BEAM_LAMBDA_M, a_rx, OPTICAL_THROUGHPUT)
    bg = sol_bg_rate(dist_sol_ly)
    denom = sig + bg + OPTICAL_DARK_S
    snr = sig * math.sqrt(look_s) / math.sqrt(denom) if sig > 0.0 and denom > 0.0 else 0.0
    t_req_s = (SNR_THRESHOLD ** 2) * denom / (sig * sig) if sig > 0.0 else math.inf
    return sig, bg, snr, t_req_s


# --- §4.1 Integration-aware overlap and completion ---
def merge_spans(spans):
    clean = sorted((float(a), float(b)) for a, b in spans if b > a)
    if not clean:
        return []
    merged = [clean[0]]
    for a, b in clean[1:]:
        pa, pb = merged[-1]
        if a <= pb:
            merged[-1] = (pa, max(pb, b))
        else:
            merged.append((a, b))
    return merged


def first_heard_overlaps(arr_on, arr_off, spans, t_req_s, min_overlap_s=None, horizon_t=HORIZON_T):
    if not math.isfinite(t_req_s):
        return None
    if min_overlap_s is None:
        min_overlap_s = t_req_s
    req_yr = t_req_s / JULIAN_YEAR_S
    min_yr = min_overlap_s / JULIAN_YEAR_S
    for s0, s1 in merge_spans(spans):
        o1 = max(arr_on, s0)
        o2 = min(arr_off, s1, horizon_t)
        if o2 - o1 >= min_yr:
            return o1 + req_yr
    return None


def tv_first_heard(pos, spans, area_m2):
    d = vec_norm(pos)
    s_full = radio_snr(TV_EIRP_W, TV_BW_HZ, TV_LOOK_S, area_m2, d)
    if s_full < SNR_THRESHOLD:
        t_req_s = TV_LOOK_S * (SNR_THRESHOLD / s_full) ** 2 if s_full > 0.0 else math.inf
        return None, s_full, t_req_s
    t_req_s = TV_LOOK_S * (SNR_THRESHOLD / s_full) ** 2
    heard = first_heard_overlaps(TV_START_T + d, TV_END_T + d, spans, t_req_s)
    return heard, s_full, t_req_s


def radar_first_possible(pos, spans, area_m2):
    d = vec_norm(pos)
    s_full = radio_snr(RADAR_EIRP_W, RADAR_BW_HZ, RADAR_ON_S, area_m2, d)
    if s_full < SNR_THRESHOLD:
        t_req_s = RADAR_ON_S * (SNR_THRESHOLD / s_full) ** 2 if s_full > 0.0 else math.inf
        return None, s_full, t_req_s
    t_req_s = RADAR_ON_S * (SNR_THRESHOLD / s_full) ** 2
    heard = first_heard_overlaps(
        RADAR_START_T + d, HORIZON_T, spans, t_req_s, min_overlap_s=max(t_req_s, RADAR_ON_S)
    )
    return heard, s_full, t_req_s


def radar_lit_seconds_and_prob(pos, spans, area_m2):
    d = vec_norm(pos)
    s_full = radio_snr(RADAR_EIRP_W, RADAR_BW_HZ, RADAR_ON_S, area_m2, d)
    lam_s = RADAR_PROGRAMMES * ARECIBO_LIT_SHARE / RADAR_ON_S
    lam_yr = lam_s * JULIAN_YEAR_S
    if s_full < SNR_THRESHOLD:
        return 0.0, lam_yr, 0.0
    lit_s = 0.0
    arr_on = RADAR_START_T + d
    for s0, s1 in merge_spans(spans):
        o1 = max(arr_on, s0)
        o2 = min(HORIZON_T, s1)
        if o2 > o1:
            lit_s += max(0.0, (o2 - o1) * JULIAN_YEAR_S - RADAR_ON_S)
    prob = 1.0 - math.exp(-lam_s * lit_s)
    return lit_s, lam_yr, prob


def optical_beam_first_heard(src, ray_dir, t_on, t_off, power_w, pos, spans, tol_rad=BEAM_TOL_RAD):
    offset = vec_sub(pos, src)
    d_src = vec_norm(offset)
    d_sol = vec_norm(pos)
    if not on_beam_line(ray_dir, offset, tol_rad):
        return None, 0.0, 0.0, 0.0, math.inf
    sig, bg, s_full, t_req_s = optical_budget(power_w, d_src, d_sol, OPTICAL_LOOK_S)
    if s_full < SNR_THRESHOLD or t_req_s > OPTICAL_LOOK_S:
        return None, sig, bg, s_full, t_req_s
    heard = first_heard_overlaps(t_on + d_src, t_off + d_src, spans, t_req_s)
    return heard, sig, bg, s_full, t_req_s


# --- Scripted voyage (§3) ---
def build_scripted_voyage(p1_pos, p2_pos):
    d1 = vec_norm(p1_pos)
    d2 = vec_norm(p2_pos)
    d12 = vec_norm(vec_sub(p2_pos, p1_pos))
    a1 = LEG_TIME_FACTOR * d1
    c2 = a1 + PORT_STAY_YEARS
    heard2 = c2 + d1
    a2 = c2 + LEG_TIME_FACTOR * d12
    c3 = a2 + PORT_STAY_YEARS
    heard3 = c3 + d2
    plan_dur_yr = PLAN_SEND_DAYS * DAY_S / JULIAN_YEAR_S
    beams = [
        ("beam:P1#1", p1_pos, 0.0, heard2),
        ("beam:P2#2", p2_pos, heard2, heard3),
        ("beam:P1#3", p1_pos, heard3, HORIZON_T),
    ]
    plans = []
    if d1 >= HOME_RADIUS_LY:
        plans.append(("plan2", p1_pos, c2, c2 + plan_dur_yr))
    if d2 >= HOME_RADIUS_LY:
        plans.append(("plan3", p2_pos, c3, c3 + plan_dur_yr))
    return {
        "a1": a1, "c2": c2, "heard2": heard2,
        "a2": a2, "c3": c3, "heard3": heard3,
        "beams": beams, "plans": plans,
    }


def first_of_emissions(pos, spans, emissions, power_w, tol_rad, from_sol):
    best = None
    for label, port_pos, t_on, t_off in emissions:
        if from_sol:
            src, ray_dir = (0.0, 0.0, 0.0), port_pos
        else:
            src, ray_dir = port_pos, (-port_pos[0], -port_pos[1], -port_pos[2])
        t_h, _, _, _, _ = optical_beam_first_heard(src, ray_dir, t_on, t_off, power_w, pos, spans, tol_rad)
        if t_h is not None and (best is None or t_h < best[1]):
            best = (label, t_h)
    return best


# --- Self-check (--check): 13 analytical rows ---
def check_rel(got, want, rel_tol, label):
    if want == 0.0:
        return abs(got) <= rel_tol, f"{label}: got={got} want={want}"
    err = abs(got - want) / abs(want)
    return err <= rel_tol, f"{label}: got={got:.8g} want={want:.8g} rel_err={err:.3e} (tol={rel_tol})"


def check_abs(got, want, abs_tol, label):
    if got is None:
        return False, f"{label}: got=never want={want}"
    err = abs(got - want)
    return err <= abs_tol, f"{label}: got={got:.10f} want={want:.10f} abs_err={err:.3e} (tol={abs_tol})"


def check_never(got, label):
    return got is None, f"{label}: got={got} want=never"


def run_check():
    always = [(-1.0e6, 1.0e6)]
    rows = []

    # EX-1: TV carrier 30 d, S/N 10 reaches (dish / array)
    d_tv = radio_reach_ly(TV_EIRP_W, TV_BW_HZ, TV_LOOK_S, DISH_AREA_M2, SNR_THRESHOLD)
    a_tv = radio_reach_ly(TV_EIRP_W, TV_BW_HZ, TV_LOOK_S, ARRAY_AREA_M2, SNR_THRESHOLD)
    rows.append(("EX-1", [
        check_rel(d_tv, 1.5378, 1e-4, "tv_dish_reach"),
        check_rel(a_tv, 20.740, 1e-4, "tv_array_reach"),
    ]))

    # EX-2: Radar crossing 217.6 s reaches (dish / array at S/N 10; dish S/N 5 hint)
    d_rad = radio_reach_ly(RADAR_EIRP_W, RADAR_BW_HZ, RADAR_ON_S, DISH_AREA_M2, SNR_THRESHOLD)
    a_rad = radio_reach_ly(RADAR_EIRP_W, RADAR_BW_HZ, RADAR_ON_S, ARRAY_AREA_M2, SNR_THRESHOLD)
    h_rad = radio_reach_ly(RADAR_EIRP_W, RADAR_BW_HZ, RADAR_ON_S, DISH_AREA_M2, SNR_HINT)
    rows.append(("EX-2", [
        check_rel(d_rad, 457.05, 1e-4, "radar_dish_reach"),
        check_rel(a_rad, 6164.2, 1e-4, "radar_array_reach"),
        check_rel(h_rad, 646.37, 1e-4, "radar_dish_hint_reach"),
    ]))

    # EX-3: TV at 1.0 ly, tech throughout, dish
    t3, s3, req3 = tv_first_heard((1.0, 0.0, 0.0), always, DISH_AREA_M2)
    rows.append(("EX-3", [
        check_rel(s3, 23.648, 1e-3, "ex3_s_full"),
        check_rel(req3 / DAY_S, 5.3645, 1e-3, "ex3_t_req_d"),
        check_abs(t3, -162.985313, 1e-6, "ex3_heard"),
    ]))

    # EX-4: TV at 10 ly, tech throughout, dish / array
    t4_d, _, _ = tv_first_heard((10.0, 0.0, 0.0), always, DISH_AREA_M2)
    t4_a, s4_a, req4_a = tv_first_heard((10.0, 0.0, 0.0), always, ARRAY_AREA_M2)
    rows.append(("EX-4", [
        check_never(t4_d, "ex4_dish"),
        check_rel(s4_a, 43.014, 1e-3, "ex4_array_s_full"),
        check_rel(req4_a / DAY_S, 1.6215, 1e-3, "ex4_array_t_req_d"),
        check_abs(t4_a, -153.995561, 1e-6, "ex4_array_heard"),
    ]))

    # EX-5: TV shell end at 10 ly, tech from -50 / -85 / -80.5 / -79.9, array
    t5_late, _, _ = tv_first_heard((10.0, 0.0, 0.0), [(-50.0, 1.0e6)], ARRAY_AREA_M2)
    t5_ok, _, _ = tv_first_heard((10.0, 0.0, 0.0), [(-85.0, 1.0e6)], ARRAY_AREA_M2)
    t5_edge_in, _, _ = tv_first_heard((10.0, 0.0, 0.0), [(-80.5, 1.0e6)], ARRAY_AREA_M2)
    t5_edge_out, _, _ = tv_first_heard((10.0, 0.0, 0.0), [(-79.9, 1.0e6)], ARRAY_AREA_M2)
    rows.append(("EX-5", [
        check_never(t5_late, "ex5_from_-50"),
        check_abs(t5_ok, -84.995561, 1e-6, "ex5_from_-85"),
        check_abs(t5_edge_in, -80.495561, 1e-6, "ex5_from_-80.5"),
        check_never(t5_edge_out, "ex5_from_-79.9"),
    ]))

    # EX-6: Radar at 100 ly, tech from -500, dish (plus short-overlap < 217.6 s control)
    t6, s6, req6 = radar_first_possible((100.0, 0.0, 0.0), [(-500.0, 1.0e6)], DISH_AREA_M2)
    t6_short, _, _ = radar_first_possible((100.0, 0.0, 0.0), [(-39.0, -39.0 + 100.0 / JULIAN_YEAR_S)], DISH_AREA_M2)
    rows.append(("EX-6", [
        check_rel(s6, 208.90, 1e-3, "ex6_s_crossing"),
        check_rel(req6, 0.4986, 1e-3, "ex6_t_req_s"),
        check_abs(t6, -39.0 + 1.58e-8, 1e-9, "ex6_heard"),
        check_never(t6_short, "ex6_short_overlap"),
    ]))

    # EX-7: Radar at 500 ly, tech throughout, dish / array
    t7_d, _, _ = radar_first_possible((500.0, 0.0, 0.0), always, DISH_AREA_M2)
    t7_a, s7_a, req7_a = radar_first_possible((500.0, 0.0, 0.0), always, ARRAY_AREA_M2)
    rows.append(("EX-7", [
        check_never(t7_d, "ex7_dish"),
        check_rel(s7_a, 1519.9, 1e-3, "ex7_array_s_crossing"),
        check_rel(req7_a, 0.0094, 5e-3, "ex7_array_t_req_s"),
        check_abs(t7_a, 361.0 + 3.0e-10, 1e-9, "ex7_array_heard"),
    ]))

    # EX-8: Radar expectation for 10,000 lit years (less one crossing), plus sub-ms lit_s control
    lit_s, lam_yr, p8 = radar_lit_seconds_and_prob((100.0, 0.0, 0.0), [(0.0, 10000.0)], DISH_AREA_M2)
    want_lit_s = 10000.0 * JULIAN_YEAR_S - RADAR_ON_S
    rows.append(("EX-8", [
        check_rel(lam_yr, 8.2721e-5, 1e-4, "ex8_lambda_yr"),
        check_rel(p8, 0.56273, 1e-4, "ex8_prob"),
        check_abs(lit_s, want_lit_s, 1e-3, "ex8_lit_seconds_sub_ms"),
    ]))

    # EX-9: Earth's beam (AT-17): 1 GW on port (40,0,0) from t=10; listener (100,0,0)
    # plus scripted voyage times and indexed beam segments for P1=(40,0,0), P2=(0,30,0).
    t9, sig9, bg9, s9, req9 = optical_beam_first_heard(
        (0.0, 0.0, 0.0), (40.0, 0.0, 0.0), 10.0, HORIZON_T, EARTH_BEAM_POWER_W, (100.0, 0.0, 0.0), always
    )
    voy9 = build_scripted_voyage((40.0, 0.0, 0.0), (0.0, 30.0, 0.0))
    b1, b2, b3 = voy9["beams"]
    rows.append(("EX-9", [
        check_rel(sig9, 1.3878e6, 1e-3, "ex9_n_sig"),
        check_rel(bg9, 2.0604e6, 1e-3, "ex9_n_bg"),
        check_rel(s9, 1.2032e6, 1e-3, "ex9_s_full"),
        check_rel(req9, 1.79e-4, 5e-3, "ex9_t_req_s"),
        check_abs(t9, 110.0 + 5.7e-12, 1e-9, "ex9_heard"),
        check_abs(voy9["a1"], 44.0, 1e-9, "ex9_voy_a1"),
        check_abs(voy9["c2"], 54.0, 1e-9, "ex9_voy_c2"),
        check_abs(voy9["heard2"], 94.0, 1e-9, "ex9_voy_heard2"),
        check_abs(voy9["a2"], 109.0, 1e-9, "ex9_voy_a2"),
        check_abs(voy9["c3"], 119.0, 1e-9, "ex9_voy_c3"),
        check_abs(voy9["heard3"], 149.0, 1e-9, "ex9_voy_heard3"),
        (b1[0] == "beam:P1#1", f"ex9_b1_label: got={b1[0]} want=beam:P1#1"),
        check_abs(b1[2], 0.0, 1e-9, "ex9_b1_ton"),
        check_abs(b1[3], 94.0, 1e-9, "ex9_b1_toff"),
        (b2[0] == "beam:P2#2", f"ex9_b2_label: got={b2[0]} want=beam:P2#2"),
        check_abs(b2[2], 94.0, 1e-9, "ex9_b2_ton"),
        check_abs(b2[3], 149.0, 1e-9, "ex9_b2_toff"),
        (b3[0] == "beam:P1#3", f"ex9_b3_label: got={b3[0]} want=beam:P1#3"),
        check_abs(b3[2], 149.0, 1e-9, "ex9_b3_ton"),
        check_abs(b3[3], 10000.0, 1e-9, "ex9_b3_toff"),
    ]))

    # EX-10: Earth's beam (AT-18): 5 deg off and 1e-6 rad off at 100 ly
    ang5 = math.radians(5.0)
    t10_a, _, _, _, _ = optical_beam_first_heard(
        (0.0, 0.0, 0.0), (40.0, 0.0, 0.0), 10.0, HORIZON_T, EARTH_BEAM_POWER_W,
        (100.0 * math.cos(ang5), 100.0 * math.sin(ang5), 0.0), always
    )
    ang6 = 1.0e-6
    t10_b, _, _, _, _ = optical_beam_first_heard(
        (0.0, 0.0, 0.0), (40.0, 0.0, 0.0), 10.0, HORIZON_T, EARTH_BEAM_POWER_W,
        (100.0 * math.cos(ang6), 100.0 * math.sin(ang6), 0.0), always
    )
    rows.append(("EX-10", [
        check_never(t10_a, "ex10_5deg_off"),
        check_never(t10_b, "ex10_1e-6rad_off"),
    ]))

    # EX-11: Plans home: 1 MW plan sent at t=55 from (40,0,0) for 30 d; listener (-100,0,0)
    plan_dur_yr = PLAN_SEND_DAYS * DAY_S / JULIAN_YEAR_S
    t11, sig11, bg11, s11, req11 = optical_beam_first_heard(
        (40.0, 0.0, 0.0), (-40.0, 0.0, 0.0), 55.0, 55.0 + plan_dur_yr, SHIP_PLAN_POWER_W, (-100.0, 0.0, 0.0), always
    )
    rows.append(("EX-11", [
        check_rel(sig11, 708.04, 1e-3, "ex11_n_sig"),
        check_rel(bg11, 2.0604e6, 1e-3, "ex11_n_bg"),
        check_rel(s11, 794.02, 1e-3, "ex11_s_full"),
        check_rel(req11, 411.13, 1e-3, "ex11_t_req_s"),
        check_abs(t11, 195.000013, 1e-6, "ex11_heard"),
    ]))

    # EX-15: Short span at edge of reach: TV, array, 20 ly
    day_yr = DAY_S / JULIAN_YEAR_S
    t15_short, s15, req15 = tv_first_heard((20.0, 0.0, 0.0), [(-144.0, -144.0 + day_yr)], ARRAY_AREA_M2)
    t15_ok, _, _ = tv_first_heard((20.0, 0.0, 0.0), [(-144.0, -143.9)], ARRAY_AREA_M2)
    rows.append(("EX-15", [
        check_rel(s15, 10.754, 1e-3, "ex15_s_full"),
        check_rel(req15 / DAY_S, 25.943, 1e-3, "ex15_t_req_d"),
        check_never(t15_short, "ex15_1day"),
        check_abs(t15_ok, -143.928971, 1e-6, "ex15_fit"),
    ]))

    # EX-16: Truncated, threshold-limited plan: 2.5e5 W at t=55 for 30 d from (40,0,0), listener (-2960,0,0)
    t16_all, sig16, bg16, s16, req16 = optical_beam_first_heard(
        (40.0, 0.0, 0.0), (-40.0, 0.0, 0.0), 55.0, 55.0 + plan_dur_yr, 2.5e5, (-2960.0, 0.0, 0.0), always
    )
    t16_10d, _, _, _, _ = optical_beam_first_heard(
        (40.0, 0.0, 0.0), (-40.0, 0.0, 0.0), 55.0, 55.0 + plan_dur_yr, 2.5e5,
        (-2960.0, 0.0, 0.0), [(3055.0, 3055.0 + 10.0 * day_yr)]
    )
    t16_15d, _, _, _, _ = optical_beam_first_heard(
        (40.0, 0.0, 0.0), (-40.0, 0.0, 0.0), 55.0, 55.0 + plan_dur_yr, 2.5e5,
        (-2960.0, 0.0, 0.0), [(3055.0 + 15.0 * day_yr, HORIZON_T)]
    )
    rows.append(("EX-16", [
        check_rel(sig16, 0.38549, 1e-3, "ex16_n_sig"),
        check_rel(bg16, 2351.6, 1e-3, "ex16_n_bg"),
        check_rel(s16, 12.797, 1e-3, "ex16_s_full"),
        check_rel(req16 / DAY_S, 18.319, 1e-3, "ex16_t_req_d"),
        check_abs(t16_all, 3055.050154, 1e-6, "ex16_throughout"),
        check_never(t16_10d, "ex16_first_10d"),
        check_never(t16_15d, "ex16_from_15d"),
    ]))

    passed = 0
    for row_id, checks in rows:
        bad = [msg for ok, msg in checks if not ok]
        if not bad:
            passed += 1
        else:
            for msg in bad:
                print(f"FAIL {row_id}: {msg}", file=sys.stderr)
    print(f"loop-exposure-ref: {passed}/{len(rows)} rows ok")
    return 0 if passed == len(rows) else 1


# --- Dump verification (--dump <json>) ---
def parse_vec3(obj):
    if isinstance(obj, dict):
        return (float(obj["x"]), float(obj["y"]), float(obj["z"]))
    return (float(obj[0]), float(obj[1]), float(obj[2]))


def parse_spans(raw_spans):
    out = []
    for sp in raw_spans:
        if isinstance(sp, dict):
            out.append((float(sp["techT"]), float(sp["endT"])))
        else:
            out.append((float(sp[0]), float(sp[1])))
    return out


def parse_labeled(val):
    if val is None or val == "never":
        return None
    if isinstance(val, dict):
        return (str(val["label"]), float(val["t"]))
    if isinstance(val, str) and "@" in val:
        label, t_str = val.rsplit("@", 1)
        return (label, float(t_str))
    raise ValueError(f"unsupported labeled cell: {val!r}")


def parse_opt_year(val):
    if val is None or val == "never":
        return None
    return float(val)


def opt_year_agree(got, want, tol=1e-6):
    got_v = parse_opt_year(got)
    if got_v is None and want is None:
        return True
    if got_v is None or want is None:
        return False
    return abs(got_v - float(want)) <= tol


def labeled_agree(got, want, tol=1e-6):
    if got is None and want is None:
        return True
    if got is None or want is None:
        return False
    return got[0] == want[0] and abs(got[1] - want[1]) <= tol


def run_dump(path):
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    seed = data["seed"]
    voy_in = data["voyage"]
    p1_pos = parse_vec3(voy_in["p1"]["pos"] if isinstance(voy_in["p1"], dict) and "pos" in voy_in["p1"] else voy_in["p1"])
    p2_pos = parse_vec3(voy_in["p2"]["pos"] if isinstance(voy_in["p2"], dict) and "pos" in voy_in["p2"] else voy_in["p2"])
    voy = build_scripted_voyage(p1_pos, p2_pos)

    mismatches = []
    if "tol_rad" not in voy_in:
        mismatches.append("voyage.tol_rad: missing")
        tol_rad = BEAM_TOL_RAD
    else:
        tol_rad = float(voy_in["tol_rad"])

    for k in ("a1", "c2", "heard2", "a2", "c3", "heard3"):
        if k not in voy_in:
            mismatches.append(f"voyage.{k}: missing")
        elif abs(float(voy_in[k]) - voy[k]) > 1e-6:
            mismatches.append(f"voyage.{k}: dump={voy_in[k]} ref={voy[k]}")

    listeners = data["listeners"]
    seen_ids = set()
    prev_sort_key = None
    for row in listeners:
        lid = row["id"]
        pos = parse_vec3(row["pos"])
        spans = parse_spans(row["spans"])
        dist = vec_norm(pos)

        # Structural checks (N2): unique ids, sorted by (distance from Sol, id) matching
        # cmpEvalRow, within 3,000 ly of Sol, non-empty spans, every span overlaps [-164, 10000].
        if lid in seen_ids:
            mismatches.append(f"{lid}: duplicate listener id")
        else:
            seen_ids.add(lid)

        sort_key = (dist, lid)
        if prev_sort_key is not None and sort_key < prev_sort_key:
            mismatches.append(
                f"{lid}: listener sort order violated (prev={prev_sort_key} > cur={sort_key})"
            )
        prev_sort_key = sort_key

        if dist > MAX_RADIUS_LY:
            mismatches.append(f"{lid}: distance {dist:.6f} ly exceeds max radius {MAX_RADIUS_LY} ly")

        if not spans:
            mismatches.append(f"{lid}: listener has no spans")
        else:
            for t0, t1 in spans:
                if not (t1 > t0 and t0 <= HORIZON_T and t1 > TV_START_T):
                    mismatches.append(
                        f"{lid}: span [{t0}, {t1}) does not overlap window [{TV_START_T}, {HORIZON_T}]"
                    )

        ref_tv_d, _, _ = tv_first_heard(pos, spans, DISH_AREA_M2)
        ref_tv_a, _, _ = tv_first_heard(pos, spans, ARRAY_AREA_M2)
        ref_rad_d, _, _ = radar_first_possible(pos, spans, DISH_AREA_M2)
        ref_rad_a, _, _ = radar_first_possible(pos, spans, ARRAY_AREA_M2)
        _, _, ref_p_d = radar_lit_seconds_and_prob(pos, spans, DISH_AREA_M2)
        _, _, ref_p_a = radar_lit_seconds_and_prob(pos, spans, ARRAY_AREA_M2)
        ref_beam = first_of_emissions(pos, spans, voy["beams"], EARTH_BEAM_POWER_W, tol_rad, True)
        ref_plans = first_of_emissions(pos, spans, voy["plans"], SHIP_PLAN_POWER_W, tol_rad, False)

        for col, ref_val in (
            ("tv_dish", ref_tv_d),
            ("tv_array", ref_tv_a),
            ("radar_dish", ref_rad_d),
            ("radar_array", ref_rad_a),
        ):
            if col not in row:
                mismatches.append(f"{lid} {col}: missing")
            elif not opt_year_agree(row[col], ref_val):
                mismatches.append(f"{lid} {col}: dump={row[col]} ref={ref_val}")

        for col, ref_p in (
            ("p_radar_array", ref_p_a),
            ("p_radar_dish", ref_p_d),
        ):
            if col not in row:
                mismatches.append(f"{lid} {col}: missing")
            elif row[col] is None or abs(float(row[col]) - ref_p) > 1e-6:
                mismatches.append(f"{lid} {col}: dump={row[col]} ref={ref_p}")

        if "beam" not in row:
            mismatches.append(f"{lid} beam: missing")
        else:
            dump_beam = parse_labeled(row["beam"])
            if not labeled_agree(dump_beam, ref_beam):
                mismatches.append(f"{lid} beam: dump={dump_beam} ref={ref_beam}")

        if "plans" not in row:
            mismatches.append(f"{lid} plans: missing")
        else:
            dump_plans = parse_labeled(row["plans"])
            if not labeled_agree(dump_plans, ref_plans):
                mismatches.append(f"{lid} plans: dump={dump_plans} ref={ref_plans}")

    if mismatches:
        print(f"loop-exposure-ref: seed {seed} {len(mismatches)} mismatch(es); first: {mismatches[0]}", file=sys.stderr)
        return 1
    print(f"loop-exposure-ref: seed {seed} all {len(listeners)} rows agree")
    return 0


def main(argv):
    if argv == ["--check"]:
        return run_check()
    if len(argv) == 2 and argv[0] == "--dump":
        return run_dump(argv[1])
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
