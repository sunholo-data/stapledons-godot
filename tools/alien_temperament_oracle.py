#!/usr/bin/env python3
"""Independent Python oracle for R3-LOOP-ALIEN-TEMPERAMENT (AM0 / AT check values).

Stdlib-only reference reproducing every AT check value in
design_docs/planned/r3/loop-alien-temperament.md §7.1 for AM0, AM1, and AM2:
  - AT-1..AT-9:   beta = 11/14, H(h), d(h, T), contact appetite S & outcomes
  - AT-10..AT-12: 18^4 midpoint lattice threshold c (exact float & integer LUT),
                  beacon/hush/quiet shares, dark-forest shift (-0.3)
  - AT-13..AT-14: hush age a_hush and residual leak factor
  - AT-15:        10^5 keyed draws (domain "mind" 0x6d696e64, splitmix64-1)
  - AT-16:        OCEAN -> 5-trait MindBase (neutral, archive, anxious, extreme,
                  Earth's 4 factions §2.3, all ship departments in 0.43..0.66,
                  advisor stances)
  - AT-24, AT-26: strike/hide shares vs distance & darkness offset (D-221 A1)

Also supports --verify-sim <file> to check key=value lines dumped by
sim/loop/mind_test.ail (strict VM) bit-for-bit against this oracle.

Usage:
    python3 tools/alien_temperament_oracle.py [--check]
    python3 tools/alien_temperament_oracle.py --dump
    python3 tools/alien_temperament_oracle.py --verify-sim path/to/dump.txt
"""

from __future__ import annotations

import argparse
import math
from pathlib import Path
import sys
from typing import Dict, List, Tuple

S = 1_000_000
BASE_MIN = 50_000
BASE_MAX = 950_000
DARKNESS_MIN = -350_000
DARKNESS_MAX = 350_000

# Exact 21-knot LUTs (integer pipeline, §8.3, matching sim/loop/society.ail & mind.ail)
# H(h) = 10^(1 + 2*h) in milli-years
H_KNOTS: Tuple[int, ...] = (
    10000, 12589, 15849, 19953, 25119, 31623, 39811, 50119, 63096, 79433, 100000,
    125893, 158489, 199526, 251189, 316228, 398107, 501187, 630957, 794328, 1000000,
)
# consensus lag 10^(0.7 + 1.6*k) in milli-years
LAG_KNOTS: Tuple[int, ...] = (
    5012, 6026, 7244, 8710, 10471, 12589, 15136, 18197, 21878, 26303, 31623,
    38019, 45709, 54954, 66069, 79433, 95499, 114815, 138038, 165959, 199526,
)
# residual leak 10^(-1 - 2*k) in ppm
RES_KNOTS: Tuple[int, ...] = (
    100000, 79433, 63096, 50119, 39811, 31623, 25119, 19953, 15849, 12589, 10000,
    7943, 6310, 5012, 3981, 3162, 2512, 1995, 1585, 1259, 1000,
)

# Pinned thresholds over 18^4 midpoint lattice of [0.05, 0.95]
C_EXACT_FLOAT = 0.039957
C_INT_PIN_PPM = 40_129

# SplitMix64 constants (identical to tools/rng_ref.py / sim/rng.ail)
MASK64 = (1 << 64) - 1
GAMMA64 = 0x9E3779B97F4A7C15
MUL_A = 0xBF58476D1CE4E5B9
MUL_B = 0x94D049BB133111EB
MIND_DOMAIN = 0x6D696E64      # "mind"
DARKNESS_DOMAIN = 0x6461726B  # "dark"


def mix64(z: int) -> int:
    z &= MASK64
    z = ((z ^ (z >> 30)) * MUL_A) & MASK64
    z = ((z ^ (z >> 27)) * MUL_B) & MASK64
    return z ^ (z >> 31)


def splitmix64(state: int, n: int) -> int:
    return mix64(state + (n + 1) * GAMMA64)


def id_hash(text: str) -> int:
    h = 0xCBF29CE484222325
    for byte in text.encode("utf-8"):
        h = ((h ^ byte) * 0x100000001B3) & MASK64
    return h


def keyed(seed: int, domain: int, key: int, n: int) -> int:
    return splitmix64(mix64(mix64(seed) ^ domain) ^ key, n)


def top53(v: int) -> int:
    return (v & MASK64) >> 11


def seed_alien_base(seed: int, world_id: str) -> Tuple[int, int, int, int, int]:
    h = id_hash(world_id)
    return tuple(50_000 + (top53(keyed(seed, MIND_DOMAIN, h, i)) % 900_001) for i in range(5))  # type: ignore[return-value]


def draw_galaxy_darkness_ppm(seed: int, universe_draw_idx: int) -> int:
    return DARKNESS_MIN + (top53(keyed(seed, DARKNESS_DOMAIN, universe_draw_idx, 0)) % 700_001)


# ---------------------------------------------------------------------------
# Continuous (exact float) model
# ---------------------------------------------------------------------------

def h_exact(h: float) -> float:
    return 10.0 ** (1.0 + 2.0 * h)


def d_exact(h: float, t_years: float) -> float:
    hm = h_exact(h)
    return hm / (hm + t_years)


def s_exact(b: float, h: float, x: float, t: float, r_ly: float = 500.0, vw: float = 0.1) -> float:
    tb = 2.0 * r_ly
    th = r_ly * (1.0 + 1.0 / vw)
    return t * (11.0 / 14.0) * x * d_exact(h, tb) - (1.0 - t) * (1.0 + 2.0 * (1.0 - b)) * d_exact(h, th)


def ahush_exact(k: float, h: float) -> float:
    return 50.0 * (1.0 - h) + 10.0 ** (0.7 + 1.6 * k)


def residual_exact(k: float) -> float:
    return 10.0 ** (-1.0 - 2.0 * k)


# ---------------------------------------------------------------------------
# Integer fixed-point model (mirrors sim/loop/mind.ail bit-for-bit)
# ---------------------------------------------------------------------------

def clamp_ppm(v: int) -> int:
    return 0 if v < 0 else S if v > S else v


def clamp_base(v: int) -> int:
    return BASE_MIN if v < BASE_MIN else BASE_MAX if v > BASE_MAX else v


def lut_eval(knots: Tuple[int, ...], ppm: int) -> int:
    p = clamp_ppm(ppm)
    scaled = p * 20
    idx = scaled // S
    frac = scaled - idx * S
    if idx >= 20:
        return knots[20]
    lo = knots[idx]
    hi = knots[idx + 1]
    return lo + ((hi - lo) * frac) // S


def h_milli_int(h_ppm: int) -> int:
    return lut_eval(H_KNOTS, h_ppm)


def lag_milli_int(k_ppm: int) -> int:
    return lut_eval(LAG_KNOTS, k_ppm)


def residual_ppm_int(k_ppm: int) -> int:
    return lut_eval(RES_KNOTS, k_ppm)


def discount_ppm_int(h_ppm: int, t_years: int) -> int:
    hm = h_milli_int(h_ppm)
    return (hm * S) // (hm + 1000 * t_years)


def appetite_ppm_int(b: int, h: int, x: int, t: int, r_ly: int = 500) -> int:
    db = discount_ppm_int(h, 2 * r_ly)
    dh = discount_ppm_int(h, 11 * r_ly)
    tx_k = (t * x) // 1000
    ben = (11 * tx_k * db + 7_000_000_000) // 14_000_000_000
    lam = S + 2 * (S - b)
    loss_k = ((S - t) * lam) // 1000
    loss = (loss_k * dh + 500_000_000) // 1_000_000_000
    return ben - loss


def policy_of_int(s_ppm: int, c_ppm: int = C_INT_PIN_PPM) -> str:
    if s_ppm > c_ppm:
        return "beacon"
    if s_ppm < -c_ppm:
        return "hush"
    return "leak"


def hush_age_milli_int(k_ppm: int, h_ppm: int) -> int:
    return (50 * (S - h_ppm)) // 1000 + lag_milli_int(k_ppm)


def ocean_to_base_int(o: int, c: int, e: int, a: int, n: int) -> Tuple[int, int, int, int, int]:
    do, dc, de, da, dn = o - 50, c - 50, e - 50, a - 50, n - 50
    return (
        clamp_base(500_000 + (320 * do - 130 * dc + 250 * de - 170 * da - 130 * dn) * 10),
        clamp_base(500_000 + (100 * do + 100 * dc - 50 * de - 50 * dn) * 10),
        clamp_base(500_000 + (500 * do + 300 * de) * 10),
        clamp_base(500_000 + (250 * do + 150 * de + 250 * da - 250 * dn) * 10),
        clamp_base(500_000 + (-150 * do + 200 * dc - 150 * de + 200 * da - 200 * dn) * 10),
    )


def outcome_of_int(b: int, h: int, x: int, t: int, k: int, c_ppm: int = C_INT_PIN_PPM) -> str:
    pol = policy_of_int(appetite_ppm_int(b, h, x, t), c_ppm)
    if pol == "hush" and hush_age_milli_int(k, h) < 25_000:
        return "quiet"
    return pol


# ---------------------------------------------------------------------------
# Assertions / checks
# ---------------------------------------------------------------------------

def expect(cond: bool, msg: str) -> None:
    if not cond:
        raise AssertionError(msg)


def rel_err(actual: float, expected: float) -> float:
    return abs(actual - expected) / max(abs(expected), 1e-12)


def run_checks() -> Dict[str, object]:
    results: Dict[str, object] = {}

    # Verify LUT knots match exact formula rounded to nearest int
    for i in range(21):
        u = i / 20.0
        expect(H_KNOTS[i] == round(10.0 ** (1.0 + 2.0 * u) * 1000.0), f"H_KNOTS[{i}] mismatch")
        expect(LAG_KNOTS[i] == round(10.0 ** (0.7 + 1.6 * u) * 1000.0), f"LAG_KNOTS[{i}] mismatch")
        expect(RES_KNOTS[i] == round(10.0 ** (-1.0 - 2.0 * u) * S), f"RES_KNOTS[{i}] mismatch")

    max_h_err = max(rel_err(h_milli_int(p) / 1000.0, h_exact(p / S)) for p in range(0, S + 1, 1000))
    max_lag_err = max(rel_err(lag_milli_int(p) / 1000.0, 10.0 ** (0.7 + 1.6 * p / S)) for p in range(0, S + 1, 1000))
    max_res_err = max(rel_err(residual_ppm_int(p) / S, residual_exact(p / S)) for p in range(0, S + 1, 1000))
    expect(max_h_err < 0.007, f"H LUT rel err {max_h_err:.5f} >= 0.007")
    expect(max_lag_err < 0.007, f"LAG LUT rel err {max_lag_err:.5f} >= 0.007")
    expect(max_res_err < 0.007, f"RES LUT rel err {max_res_err:.5f} >= 0.007")

    # AT-1: beta = 11/14 exact so S(0.5, 0.5, 0.5, 0.5) = 0
    expect(abs(s_exact(0.5, 0.5, 0.5, 0.5)) == 0.0, "AT-1 exact midpoint != 0")
    expect(appetite_ppm_int(500_000, 500_000, 500_000, 500_000) == 0, "AT-1/AT-9 int midpoint != 0")
    print("ok AT-1/AT-9: beta = 11/14, S(0.5,0.5,0.5,0.5) = 0 (exact float & int)")

    # AT-2: H(0.05), H(0.5), H(0.95)
    for h_ppm, want_y in ((50_000, 12.589), (500_000, 100.0), (950_000, 794.33)):
        got_y = h_milli_int(h_ppm) / 1000.0
        expect(rel_err(got_y, want_y) < 0.007, f"AT-2 H({h_ppm})={got_y} vs {want_y}")
    print(f"ok AT-2: H(0.05)={h_milli_int(50_000)/1000:.3f}, H(0.5)={h_milli_int(500_000)/1000:.3f}, H(0.95)={h_milli_int(950_000)/1000:.3f} (max err {max_h_err*100:.2f}%)")

    # AT-3: d(0.5, 1000), d(0.5, 5500) within 2 ppm
    d_b_50 = discount_ppm_int(500_000, 1000)
    d_h_50 = discount_ppm_int(500_000, 5500)
    expect(abs(d_b_50 - 90_909) <= 2, f"AT-3 d(0.5,1000)={d_b_50}")
    expect(abs(d_h_50 - 17_857) <= 2, f"AT-3 d(0.5,5500)={d_h_50}")
    print(f"ok AT-3: d(0.5,1000)={d_b_50} ppm, d(0.5,5500)={d_h_50} ppm")

    # AT-4: d(0.05, 1000), d(0.95, 1000) within 0.7%
    d_05 = discount_ppm_int(50_000, 1000)
    d_95 = discount_ppm_int(950_000, 1000)
    expect(rel_err(d_05 / S, 0.012433) < 0.007, f"AT-4 d(0.05,1000)={d_05}")
    expect(rel_err(d_95 / S, 0.442688) < 0.007, f"AT-4 d(0.95,1000)={d_95}")
    print(f"ok AT-4: d(0.05,1000)={d_05} ppm, d(0.95,1000)={d_95} ppm")

    # AT-5..AT-8: contact appetite & policy
    cases = [
        ("AT-5", (500_000, 900_000, 900_000, 900_000), 225_628, "beacon"),
        ("AT-6", (200_000, 900_000, 500_000, 100_000), -225_619, "hush"),
        ("AT-7", (500_000, 100_000, 500_000, 500_000), 191, "leak"),
        ("AT-8", (900_000, 900_000, 500_000, 200_000), -68_400, "hush"),
    ]
    for cid, (b, h, x, t), want_s, want_pol in cases:
        got_s = appetite_ppm_int(b, h, x, t)
        got_pol = policy_of_int(got_s)
        expect(rel_err(got_s, want_s) < 0.007, f"{cid} S={got_s} vs {want_s}")
        expect(got_pol == want_pol, f"{cid} policy={got_pol} vs {want_pol}")
        print(f"ok {cid}: S={got_s} ppm -> {got_pol}")

    # AT-10..AT-11: 18^4 midpoint lattice of [0.05, 0.95]
    igrid = [75_000 + i * 50_000 for i in range(18)]
    fgrid = [0.05 + (i + 0.5) * 0.90 / 18.0 for i in range(18)]
    n4 = 18 ** 4
    idx90 = int(0.9 * n4)

    fvals = sorted(s_exact(b, h, x, t) for b in fgrid for h in fgrid for x in fgrid for t in fgrid)
    c_float_meas = fvals[idx90]
    expect(abs(c_float_meas - C_EXACT_FLOAT) < 1e-6, f"AT-10 float c={c_float_meas:.6f}")

    ivals = sorted(appetite_ppm_int(b, h, x, t) for b in igrid for h in igrid for x in igrid for t in igrid)
    c_int_meas = ivals[idx90 - 1]
    expect(c_int_meas == C_INT_PIN_PPM, f"AT-10 int c={c_int_meas} vs pinned {C_INT_PIN_PPM}")
    results["c_int_pin_ppm"] = c_int_meas

    beacon_share = sum(1 for v in ivals if v > C_INT_PIN_PPM) / n4
    hush_share = sum(1 for v in ivals if v < -C_INT_PIN_PPM) / n4
    quiet_count = 0
    for h in igrid:
        quiet_ks = sum(1 for k in igrid if hush_age_milli_int(k, h) < 25_000)
        if quiet_ks == 0:
            continue
        for b in igrid:
            for x in igrid:
                for t in igrid:
                    if appetite_ppm_int(b, h, x, t) < -C_INT_PIN_PPM:
                        quiet_count += quiet_ks
    quiet_share = quiet_count / (n4 * 18)
    expect(abs(beacon_share - 0.1000) <= 0.001, f"AT-11 beacon={beacon_share:.4f}")
    expect(abs(hush_share - 0.1400) <= 0.001, f"AT-11 hush={hush_share:.4f}")
    expect(abs(quiet_share - 0.035) <= 0.003, f"AT-11 quiet={quiet_share:.4f}")
    print(f"ok AT-10: c_exact={c_float_meas:.6f} (39957 ppm), c_int_pin={c_int_meas} ppm")
    print(f"ok AT-11: beacon={beacon_share:.4f}, hush={hush_share:.4f}, quiet={quiet_share:.4f}")

    # AT-12 & AT-26: darkness offset table
    def lattice_shares(delta_ppm: int, r_ly: int = 500) -> Tuple[float, float, float]:
        bc = hc = sc = 0
        for b in igrid:
            for h in igrid:
                for x in igrid:
                    for t in igrid:
                        tp = clamp_base(t + delta_ppm)
                        sv = appetite_ppm_int(b, h, x, tp, r_ly)
                        if sv > C_INT_PIN_PPM:
                            bc += 1
                        elif sv < -C_INT_PIN_PPM:
                            hc += 1
                            if tp <= 150_000 and b >= 750_000:
                                sc += 1
        return bc / n4, hc / n4, sc / n4

    at26_expected = {
        -350_000: (0.006, 0.307),
        -300_000: (0.012, 0.285),
        -200_000: (0.032, 0.237),
        -100_000: (0.062, 0.189),
               0: (0.100, 0.140),
         100_000: (0.142, 0.095),
         200_000: (0.184, 0.058),
         300_000: (0.226, 0.031),
         350_000: (0.248, 0.021),
    }
    for d_ppm, (want_b, want_h) in at26_expected.items():
        got_b, got_h, _ = lattice_shares(d_ppm)
        expect(abs(got_b - want_b) <= 0.001, f"AT-26 d={d_ppm} beacon={got_b:.4f} vs {want_b:.4f}")
        expect(abs(got_h - want_h) <= 0.001, f"AT-26 d={d_ppm} hush={got_h:.4f} vs {want_h:.4f}")
    df_b, df_h, _ = lattice_shares(-300_000)
    expect(abs(df_b - 0.0123) <= 0.001 and abs(df_h - 0.2845) <= 0.001, f"AT-12 dark forest ({df_b:.4f}, {df_h:.4f})")
    print(f"ok AT-12: dark-forest (-0.3): beacon={df_b:.4f}, hush={df_h:.4f}")
    print("ok AT-26: all 9 darkness offset rows match §3.5 within 0.001")

    # AT-24: strike and hide shares at 500 ly / 20 ly
    at24_expected = [
        (0, 500, 0.1400, 0.0072),
        (0, 20, 0.6391, 0.0247),
        (-350_000, 500, 0.3073, 0.0359),
        (-350_000, 20, None, 0.1111),
        (350_000, 500, None, 0.0000),
        (350_000, 20, None, 0.0000),
    ]
    for d_ppm, r_ly, want_h, want_st in at24_expected:
        _, got_h, got_st = lattice_shares(d_ppm, r_ly)
        if want_h is not None:
            expect(abs(got_h - want_h) <= 0.001, f"AT-24 d={d_ppm} r={r_ly} hide={got_h:.4f} vs {want_h:.4f}")
        expect(abs(got_st - want_st) <= 0.001, f"AT-24 d={d_ppm} r={r_ly} strike={got_st:.4f} vs {want_st:.4f}")
    print("ok AT-24: strike & hide shares match §7.1 within 0.001")

    # AT-13: hush age
    ahush_cases = [
        ((50_000, 950_000), 8.526),
        ((500_000, 500_000), 56.623),
        ((950_000, 50_000), 213.459),
        ((500_000, 900_000), 36.623),
    ]
    for (k_ppm, h_ppm), want_y in ahush_cases:
        got_y = hush_age_milli_int(k_ppm, h_ppm) / 1000.0
        expect(abs(got_y - want_y) <= 0.01, f"AT-13 ({k_ppm},{h_ppm})={got_y:.3f} vs {want_y:.3f}")
    print("ok AT-13: a_hush = [8.526, 56.623, 213.459, 36.623] y")

    # AT-14: residual leak factor
    res_cases = [(50_000, 0.07943), (500_000, 0.01), (950_000, 0.001259)]
    for k_ppm, want in res_cases:
        got = residual_ppm_int(k_ppm) / S
        expect(rel_err(got, want) < 0.007, f"AT-14 k={k_ppm} res={got:.6f} vs {want:.6f}")
    print("ok AT-14: residual leak = [0.07943, 0.01000, 0.001259]")

    # AT-15: 10^5 keyed draws (domain "mind" 0x6d696e64)
    beacon_cnt = hush_cnt = quiet_cnt = leak_cnt = 0
    for i in range(100_000):
        b, h, x, t, k = seed_alien_base(7, f"w_{i}")
        out = outcome_of_int(b, h, x, t, k)
        if out == "beacon":
            beacon_cnt += 1
        elif out == "quiet":
            quiet_cnt += 1
            hush_cnt += 1
        elif out == "hush":
            hush_cnt += 1
        else:
            leak_cnt += 1
    b_share = beacon_cnt / 100_000
    expect(abs(b_share - 0.100) <= 0.003, f"AT-15 beacon share={b_share:.5f}")
    print(f"ok AT-15: 10^5 keyed draws seed=7 -> beacon={b_share:.5f} (hush={hush_cnt/100_000:.5f}, quiet={quiet_cnt/100_000:.5f}, leak={leak_cnt/100_000:.5f})")

    # AT-16: OCEAN -> MindBase & Earth factions & departments & stances
    ocean_cases = [
        ("neutral", (50, 50, 50, 50, 50), (500_000, 500_000, 500_000, 500_000, 500_000)),
        ("archive", (85, 80, 30, 55, 40), (527_500, 580_000, 615_000, 595_000, 567_500)),
        ("anxious", (50, 50, 50, 50, 90), (448_000, 480_000, 500_000, 400_000, 420_000)),
        ("extreme", (100, 0, 100, 0, 0), (950_000, 500_000, 900_000, 700_000, 250_000)),
        ("builders", (60, 80, 50, 60, 45), (482_500, 542_500, 550_000, 562_500, 575_000)),
        ("leavers", (75, 50, 70, 45, 50), (638_500, 515_000, 685_000, 580_000, 422_500)),
        ("doubters", (35, 65, 45, 40, 35), (456_500, 510_000, 410_000, 467_500, 570_000)),
        ("listeners", (80, 55, 55, 75, 40), (572_500, 537_500, 665_000, 670_000, 527_500)),
    ]
    for name, oc, want in ocean_cases:
        got = ocean_to_base_int(*oc)
        expect(got == want, f"AT-16 {name}: got {got} vs {want}")

    depts = [
        ("engineering", (55, 80, 40, 50, 35)),
        ("hydroponics", (60, 70, 50, 70, 40)),
        ("infirmary", (60, 75, 55, 80, 40)),
        ("navigation", (70, 70, 65, 50, 35)),
        ("archive", (85, 80, 30, 55, 40)),
        ("habitation", (65, 60, 70, 80, 45)),
        ("maintenance", (45, 75, 45, 55, 45)),
        ("children", (60, 60, 60, 70, 40)),
    ]
    for name, oc in depts:
        mb = ocean_to_base_int(*oc)
        expect(all(430_000 <= v <= 660_000 for v in mb), f"AT-16 dept {name} out of 0.43..0.66: {mb}")

    anx_b = ocean_to_base_int(50, 50, 50, 50, 90)
    arc_b = ocean_to_base_int(85, 80, 30, 55, 40)
    anx_s = appetite_ppm_int(anx_b[0], anx_b[1], anx_b[2], anx_b[3])
    arc_s = appetite_ppm_int(arc_b[0], arc_b[1], arc_b[2], arc_b[3])
    expect(rel_err(anx_s, -7_458) < 0.007 and anx_s < 0, f"AT-16 anxious stance S={anx_s}")
    expect(rel_err(arc_s, 16_138) < 0.007 and arc_s > 0, f"AT-16 archive stance S={arc_s}")
    print(f"ok AT-16: OCEAN map, Earth 4 factions, 8 depts in [0.43, 0.66], stances anxious={anx_s} archive={arc_s}")

    # AM2 sanity: galaxy darkness draws span [-350000, +350000] deterministically
    ds = [draw_galaxy_darkness_ppm(7, i) for i in range(1000)]
    expect(all(DARKNESS_MIN <= d <= DARKNESS_MAX for d in ds), "darkness draw out of range")
    expect(ds[0] == draw_galaxy_darkness_ppm(7, 0), "darkness draw non-deterministic")
    print(f"ok AM2: darkness draws in [-350000, +350000] (draw(7,0)={ds[0]}, draw(7,1)={ds[1]})")

    return results


def expected_dump_lines() -> List[str]:
    """Deterministic key=value dump matching sim/loop/mind_test.ail mindOracleDump."""
    lines: List[str] = []
    lines.append(f"c_int_pin={C_INT_PIN_PPM}")
    lines.append(f"h_05={h_milli_int(50_000)}")
    lines.append(f"h_50={h_milli_int(500_000)}")
    lines.append(f"h_95={h_milli_int(950_000)}")
    lines.append(f"d_50_1000={discount_ppm_int(500_000, 1000)}")
    lines.append(f"d_50_5500={discount_ppm_int(500_000, 5500)}")
    lines.append(f"d_05_1000={discount_ppm_int(50_000, 1000)}")
    lines.append(f"d_95_1000={discount_ppm_int(950_000, 1000)}")
    lines.append(f"at5_s={appetite_ppm_int(500_000, 900_000, 900_000, 900_000)}")
    lines.append(f"at6_s={appetite_ppm_int(200_000, 900_000, 500_000, 100_000)}")
    lines.append(f"at7_s={appetite_ppm_int(500_000, 100_000, 500_000, 500_000)}")
    lines.append(f"at8_s={appetite_ppm_int(900_000, 900_000, 500_000, 200_000)}")
    lines.append(f"at9_s={appetite_ppm_int(500_000, 500_000, 500_000, 500_000)}")
    lines.append(f"ahush_1={hush_age_milli_int(50_000, 950_000)}")
    lines.append(f"ahush_2={hush_age_milli_int(500_000, 500_000)}")
    lines.append(f"ahush_3={hush_age_milli_int(950_000, 50_000)}")
    lines.append(f"ahush_4={hush_age_milli_int(500_000, 900_000)}")
    lines.append(f"res_05={residual_ppm_int(50_000)}")
    lines.append(f"res_50={residual_ppm_int(500_000)}")
    lines.append(f"res_95={residual_ppm_int(950_000)}")
    for name, oc in (
        ("builders", (60, 80, 50, 60, 45)),
        ("leavers", (75, 50, 70, 45, 50)),
        ("doubters", (35, 65, 45, 40, 35)),
        ("listeners", (80, 55, 55, 75, 40)),
        ("archive", (85, 80, 30, 55, 40)),
        ("anxious", (50, 50, 50, 50, 90)),
    ):
        b = ocean_to_base_int(*oc)
        lines.append(f"{name}={b[0]},{b[1]},{b[2]},{b[3]},{b[4]}")
    anx_b = ocean_to_base_int(50, 50, 50, 50, 90)
    arc_b = ocean_to_base_int(85, 80, 30, 55, 40)
    lines.append(f"anxious_s={appetite_ppm_int(anx_b[0], anx_b[1], anx_b[2], anx_b[3])}")
    lines.append(f"archive_s={appetite_ppm_int(arc_b[0], arc_b[1], arc_b[2], arc_b[3])}")
    for w in ("tau_ceti", "alpha_cen_a", "eps_eridani"):
        b = seed_alien_base(42, w)
        lines.append(f"alien_{w}={b[0]},{b[1]},{b[2]},{b[3]},{b[4]}")
    lines.append(f"dark_7_0={draw_galaxy_darkness_ppm(7, 0)}")
    lines.append(f"dark_7_1={draw_galaxy_darkness_ppm(7, 1)}")
    # AT-15 count over 100,000 worlds for seed 7, neutral darkness
    bc = hc = qc = lc = 0
    for i in range(100_000):
        b, h, x, t, k = seed_alien_base(7, f"w_{i}")
        out = outcome_of_int(b, h, x, t, k)
        if out == "beacon":
            bc += 1
        elif out == "quiet":
            qc += 1
            hc += 1
        elif out == "hush":
            hc += 1
        else:
            lc += 1
    lines.append(f"at15_seed7={bc},{lc},{hc},{qc}")
    return lines


def main(argv: List[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Run all AT check values (default)")
    parser.add_argument("--dump", action="store_true", help="Print expected key=value dump")
    parser.add_argument("--verify-sim", type=Path, help="Verify strict-VM dump file bit-for-bit")
    args = parser.parse_args(argv)

    if args.dump:
        print("\n".join(expected_dump_lines()))
        return 0

    if args.verify_sim is not None:
        want = expected_dump_lines()
        got = [line.strip() for line in args.verify_sim.read_text(encoding="utf-8").splitlines() if line.strip()]
        if got != want:
            print("alien_temperament_oracle: FAIL sim dump mismatch", file=sys.stderr)
            for idx, (a, b) in enumerate(zip(got, want)):
                if a != b:
                    print(f"  line {idx + 1}: sim={a!r} vs oracle={b!r}", file=sys.stderr)
            if len(got) != len(want):
                print(f"  line count: sim={len(got)} vs oracle={len(want)}", file=sys.stderr)
            return 1
        print(f"alien_temperament_oracle: PASS ({len(want)} key=value rows match strict VM bit-for-bit)")
        return 0

    run_checks()
    print("alien_temperament_oracle: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
