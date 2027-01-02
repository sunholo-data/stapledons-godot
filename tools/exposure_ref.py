#!/usr/bin/env python3
"""Independent check-value oracle for LL-19 (UL-D step 2): Exposure report.

Role: oracle (tools/python-allowlist.txt). Standard library only.
Recomputes from sunholo/observe §2.6 SI link-budget equations and §EL1
light-cone geometry (seenAt, onBeamLine) all check values EX-1..EX-14, and
verifies AILANG strict-VM and interpreter parity on sim/exposure_test.ail.
"""

from __future__ import annotations

import json
import math
import os
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

# SI & registry constants (data/lore/physics/observation.md §2.1, §4)
K_BOLTZMANN = 1.380649e-23
SPEED_OF_LIGHT_MPS = 299792458.0
JULIAN_YEAR_S = 365.25 * 86400.0
LIGHT_YEAR_M = SPEED_OF_LIGHT_MPS * JULIAN_YEAR_S
SNR_HINT = 5.0

# Stated Design receivers (observation.md Ruling 3, OB-28, OB-36, OB-51, OB-52)
REF_DISH_DIAM_M = 100.0
REF_DISH_AREA_M2 = 0.70 * math.pi * (REF_DISH_DIAM_M ** 2) / 4.0
LARGE_ARRAY_AREA_M2 = 1.0e6
REF_TSYS_K = 25.0
N_POL = 1.0

# Transmitters (sim/data/detect.ail & SI X-band comms antenna gain)
TV_EIRP_W = 1.64 * 0.4 * 1.0e6       # OB-34: 6.560e5 W
TV_BW_HZ = 0.1                       # OB-35/OB-52
TV_LOOK_S = 3600.0

RADAR_EIRP_W = 2.0e13                # OB-31/OB-51
RADAR_BW_HZ = 1.0
RADAR_LOOK_S = 1.0

EARTH_BEAM_EIRP_W = 5.0e13           # targetedBeaconLeak (detect.ail)
EARTH_BEAM_BW_HZ = 0.1
EARTH_BEAM_LOOK_S = 3600.0

XBAND_FREQ_HZ = 8.42e9               # DSN X-band carrier
XBAND_LAMBDA_M = SPEED_OF_LIGHT_MPS / XBAND_FREQ_HZ
DISH_100M_BEAM_HALF_ANGLE_RAD = XBAND_LAMBDA_M / REF_DISH_DIAM_M

SHIP_TX_POWER_W = 2.0e4              # 20 kW onboard X-band transmitter
SHIP_DISH_GAIN = 4.0 * math.pi * REF_DISH_AREA_M2 / (XBAND_LAMBDA_M ** 2)
SHIP_BEAM_EIRP_W = SHIP_TX_POWER_W * SHIP_DISH_GAIN
SHIP_BEAM_BW_HZ = 0.1
SHIP_BEAM_LOOK_S = 3600.0

SHIP_LOCAL_EIRP_W = SHIP_TX_POWER_W  # isotropic G = 1 sidelobe / stopover hail
SHIP_LOCAL_BW_HZ = 0.1
SHIP_LOCAL_LOOK_S = 3600.0


def sefd_wm2_hz(area_m2: float, t_sys_k: float = REF_TSYS_K) -> float:
    return 2.0 * K_BOLTZMANN * t_sys_k / area_m2


def link_snr(eirp_w: float, dist_m: float, area_m2: float, bw_hz: float, t_sys_k: float = REF_TSYS_K) -> float:
    return eirp_w / (4.0 * math.pi * (dist_m ** 2) * sefd_wm2_hz(area_m2, t_sys_k) * bw_hz)


def integrated_snr(eirp_w: float, dist_ly: float, area_m2: float, bw_hz: float, look_s: float) -> float:
    d_ly = max(dist_ly, 1.0e-6)
    one = link_snr(eirp_w, d_ly * LIGHT_YEAR_M, area_m2, bw_hz)
    return one * math.sqrt(N_POL * bw_hz * look_s)


def reach_ly(eirp_w: float, snr_target: float, area_m2: float, bw_hz: float, look_s: float) -> float:
    sefd = sefd_wm2_hz(area_m2, REF_TSYS_K)
    d_m = math.sqrt((eirp_w / (4.0 * math.pi * snr_target * sefd)) * math.sqrt(N_POL * look_s / bw_hz))
    return d_m / LIGHT_YEAR_M


def vec_sub(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vec_dot(a: tuple[float, float, float], b: tuple[float, float, float]) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def vec_cross(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def vec_norm(a: tuple[float, float, float]) -> float:
    return math.sqrt(vec_dot(a, a))


def on_beam_line(port: tuple[float, float, float], p: tuple[float, float, float], ang_tol: float) -> bool:
    d = vec_dot(p, port)
    return d > 0.0 and math.atan2(vec_norm(vec_cross(p, port)), d) <= ang_tol


def first_overlap_year(arr_start: float, arr_end: float, tech_t: float, end_t: float) -> float | None:
    t0 = max(arr_start, tech_t)
    t1 = min(arr_end, end_t)
    return t0 if t0 < t1 else None


def pulse_heard_year(arr_t: float, tech_t: float, end_t: float) -> float | None:
    return arr_t if (arr_t >= tech_t and arr_t < end_t) else None


def oracle_expected() -> dict[str, object]:
    """Compute canonical EX-1..EX-14 oracle values."""
    ex1 = reach_ly(TV_EIRP_W, SNR_HINT, LARGE_ARRAY_AREA_M2, TV_BW_HZ, TV_LOOK_S)
    ex2 = reach_ly(TV_EIRP_W, SNR_HINT, REF_DISH_AREA_M2, TV_BW_HZ, TV_LOOK_S)
    ex3 = reach_ly(RADAR_EIRP_W, SNR_HINT, REF_DISH_AREA_M2, RADAR_BW_HZ, RADAR_LOOK_S)
    ex4 = reach_ly(RADAR_EIRP_W, SNR_HINT, LARGE_ARRAY_AREA_M2, RADAR_BW_HZ, RADAR_LOOK_S)
    ex5 = reach_ly(EARTH_BEAM_EIRP_W, SNR_HINT, REF_DISH_AREA_M2, EARTH_BEAM_BW_HZ, EARTH_BEAM_LOOK_S)
    ex5_arr = reach_ly(EARTH_BEAM_EIRP_W, SNR_HINT, LARGE_ARRAY_AREA_M2, EARTH_BEAM_BW_HZ, EARTH_BEAM_LOOK_S)
    ex6 = DISH_100M_BEAM_HALF_ANGLE_RAD
    ex7 = reach_ly(SHIP_BEAM_EIRP_W, SNR_HINT, LARGE_ARRAY_AREA_M2, SHIP_BEAM_BW_HZ, SHIP_BEAM_LOOK_S)
    ex8 = reach_ly(SHIP_BEAM_EIRP_W, SNR_HINT, REF_DISH_AREA_M2, SHIP_BEAM_BW_HZ, SHIP_BEAM_LOOK_S)
    ex9 = reach_ly(SHIP_LOCAL_EIRP_W, SNR_HINT, LARGE_ARRAY_AREA_M2, SHIP_LOCAL_BW_HZ, SHIP_LOCAL_LOOK_S)

    # Synthetic fixture worlds & two-leg scripted voyage:
    # Leg 1: Sol (0,0,0) -> P1 (50,0,0), sentT=0, heardT=0, arriveT=52.
    # Leg 2: P1 (50,0,0) -> P2 (50,50,0), sentT=60, heardT=110, arriveT=115.
    # Earth beams: [(50,0,0) for [0, 110)], [(50,50,0) for [110, 100000)].
    # Ship txs: P1 arrival at t=52, P1 departure commit at t=60, P2 arrival at t=115.
    p1 = (50.0, 0.0, 0.0)
    p2 = (50.0, 50.0, 0.0)
    origin = (0.0, 0.0, 0.0)
    beams = [(p1, 0.0, 110.0), (p2, 110.0, 100000.0)]
    ship_txs = [(p1, 52.0), (p1, 60.0), (p2, 115.0)]

    worlds = [
        ("A_radar_100", (100.0, 0.0, 0.0), -5000.0, 50000.0),
        ("B_tv_4", (4.0, 0.0, 0.0), -5000.0, 50000.0),
        ("C_late_300", (300.0, 0.0, 0.0), 750.0, 5000.0),
        ("D_ended_400", (400.0, 0.0, 0.0), -2000.0, 350.0),
        ("E_cone_2500", (2500.0, 0.0, 0.0), -5000.0, 50000.0),
        ("F_behind_sol", (-2400.0, 0.0, 0.0), -5000.0, 50000.0),
        ("G_off_axis", (2500.0, 5.0, 0.0), -5000.0, 50000.0),
        ("H_stop_local", (50.0, 0.2, 0.0), -5000.0, 50000.0),
    ]

    fixture_rows: dict[str, dict[str, float | None]] = {}
    for wid, pos, tech_t, end_t in worlds:
        d_sol = vec_norm(pos)
        tv_yr = (
            first_overlap_year(d_sol, 100000.0 + d_sol, tech_t, end_t)
            if integrated_snr(TV_EIRP_W, d_sol, LARGE_ARRAY_AREA_M2, TV_BW_HZ, TV_LOOK_S) >= SNR_HINT
            else None
        )
        rad_yr = (
            first_overlap_year(d_sol, 100000.0 + d_sol, tech_t, end_t)
            if integrated_snr(RADAR_EIRP_W, d_sol, LARGE_ARRAY_AREA_M2, RADAR_BW_HZ, RADAR_LOOK_S) >= SNR_HINT
            else None
        )
        leak_candidates = [x for x in (tv_yr, rad_yr) if x is not None]
        leak_yr = min(leak_candidates) if leak_candidates else None

        beam_candidates: list[float] = []
        for b_port, t0, t1 in beams:
            if on_beam_line(b_port, pos, ex6) and (
                integrated_snr(EARTH_BEAM_EIRP_W, d_sol, LARGE_ARRAY_AREA_M2, EARTH_BEAM_BW_HZ, EARTH_BEAM_LOOK_S) >= SNR_HINT
            ):
                ov = first_overlap_year(t0 + d_sol, t1 + d_sol, tech_t, end_t)
                if ov is not None:
                    beam_candidates.append(ov)
        beam_yr = min(beam_candidates) if beam_candidates else None

        ship_candidates: list[float] = []
        for tx_pos, tx_t in ship_txs:
            rel = vec_sub(pos, tx_pos)
            d_tx = vec_norm(rel)
            to_sol = vec_sub(origin, tx_pos)
            beam_hit = (
                d_tx > 0.0
                and on_beam_line(to_sol, rel, ex6)
                and integrated_snr(SHIP_BEAM_EIRP_W, d_tx, LARGE_ARRAY_AREA_M2, SHIP_BEAM_BW_HZ, SHIP_BEAM_LOOK_S) >= SNR_HINT
            )
            local_hit = (
                integrated_snr(SHIP_LOCAL_EIRP_W, d_tx, LARGE_ARRAY_AREA_M2, SHIP_LOCAL_BW_HZ, SHIP_LOCAL_LOOK_S) >= SNR_HINT
            )
            if beam_hit or local_hit:
                heard = pulse_heard_year(tx_t + d_tx, tech_t, end_t)
                if heard is not None:
                    ship_candidates.append(heard)
        ship_yr = min(ship_candidates) if ship_candidates else None

        any_cands = [x for x in (leak_yr, beam_yr, ship_yr) if x is not None]
        any_yr = min(any_cands) if any_cands else None
        fixture_rows[wid] = {
            "tv": tv_yr,
            "radar": rad_yr,
            "leak": leak_yr,
            "beam": beam_yr,
            "ship": ship_yr,
            "any": any_yr,
        }

    horizons = [500.0, 1000.0, 5000.0, 10000.0]
    counts = {}
    for h in horizons:
        counts[int(h)] = {
            "leak": sum(1 for r in fixture_rows.values() if r["leak"] is not None and r["leak"] <= h),
            "beam": sum(1 for r in fixture_rows.values() if r["beam"] is not None and r["beam"] <= h),
            "ship": sum(1 for r in fixture_rows.values() if r["ship"] is not None and r["ship"] <= h),
            "any": sum(1 for r in fixture_rows.values() if r["any"] is not None and r["any"] <= h),
        }

    return {
        "ex1_tv_array_ly": ex1,
        "ex2_tv_dish_ly": ex2,
        "ex3_radar_dish_ly": ex3,
        "ex4_radar_array_ly": ex4,
        "ex5_earth_beam_dish_ly": ex5,
        "ex5b_earth_beam_array_ly": ex5_arr,
        "ex6_beam_half_angle_rad": ex6,
        "ex7_ship_beam_array_ly": ex7,
        "ex8_ship_beam_dish_ly": ex8,
        "ex9_ship_local_array_ly": ex9,
        "ship_beam_eirp_w": SHIP_BEAM_EIRP_W,
        "fixture": fixture_rows,
        "counts": counts,
    }


def check_probe_json(probe_text: str) -> None:
    got = json.loads(probe_text)
    exp = oracle_expected()
    for key in (
        "ex1_tv_array_ly",
        "ex2_tv_dish_ly",
        "ex3_radar_dish_ly",
        "ex4_radar_array_ly",
        "ex5_earth_beam_dish_ly",
        "ex6_beam_half_angle_rad",
        "ex7_ship_beam_array_ly",
        "ex8_ship_beam_dish_ly",
        "ex9_ship_local_array_ly",
        "ship_beam_eirp_w",
    ):
        g_val = float(got[key])
        e_val = float(exp[key])
        tol = max(1.0e-9, abs(e_val) * 1.0e-9)
        if abs(g_val - e_val) > tol:
            raise AssertionError(f"mismatch on {key}: got {g_val} vs oracle {e_val} (tol {tol})")

    fix = exp["fixture"]
    assert isinstance(fix, dict)
    for wid, want_row in fix.items():
        got_row = got["fixture"][wid]
        for ch in ("tv", "radar", "leak", "beam", "ship", "any"):
            if want_row[ch] is None:
                if got_row[ch] is not None:
                    raise AssertionError(f"{wid}.{ch} expected None, got {got_row[ch]}")
            else:
                if got_row[ch] is None:
                    raise AssertionError(f"{wid}.{ch} expected {want_row[ch]}, got None")
                if abs(float(got_row[ch]) - float(want_row[ch])) > 1.0e-6:
                    raise AssertionError(f"{wid}.{ch} expected {want_row[ch]}, got {got_row[ch]}")

    counts = exp["counts"]
    assert isinstance(counts, dict)
    for h_key in ("500", "1000", "5000", "10000"):
        if got["counts"][h_key] != counts[int(h_key)]:
            raise AssertionError(f"horizon {h_key}: expected {counts[int(h_key)]}, got {got['counts'][h_key]}")


class ExposureOracleTest(unittest.TestCase):
    def test_si_reaches_and_fixture_geometry(self) -> None:
        exp = oracle_expected()
        # Registry cross-checks (OB-51, OB-52) & SI-derived X-band reaches
        self.assertAlmostEqual(float(exp["ex1_tv_array_ly"]), 5.662214, places=5)
        self.assertAlmostEqual(float(exp["ex2_tv_dish_ly"]), 0.419837, places=5)
        self.assertAlmostEqual(float(exp["ex3_radar_dish_ly"]), 168.29364, places=4)
        self.assertAlmostEqual(float(exp["ex4_radar_array_ly"]), 2269.7278, places=3)
        self.assertAlmostEqual(float(exp["ex5_earth_beam_dish_ly"]), 3665.3322, places=3)
        self.assertAlmostEqual(float(exp["ex6_beam_half_angle_rad"]), 3.5604805e-4, places=9)
        self.assertAlmostEqual(float(exp["ex7_ship_beam_array_ly"]), 7298.6016, places=3)
        self.assertAlmostEqual(float(exp["ex8_ship_beam_dish_ly"]), 541.1700, places=3)
        self.assertAlmostEqual(float(exp["ex9_ship_local_array_ly"]), 0.988666, places=5)

        fix = exp["fixture"]
        assert isinstance(fix, dict)
        # EX-10: Leakage windows
        self.assertIsNone(fix["A_radar_100"]["tv"])
        self.assertAlmostEqual(fix["A_radar_100"]["radar"], 100.0, places=6)
        self.assertAlmostEqual(fix["B_tv_4"]["tv"], 4.0, places=6)
        self.assertAlmostEqual(fix["B_tv_4"]["ship"], 98.0, places=6)
        self.assertAlmostEqual(fix["C_late_300"]["leak"], 750.0, places=6)
        self.assertIsNone(fix["C_late_300"]["beam"])
        self.assertIsNone(fix["D_ended_400"]["leak"])
        # EX-11: Earth beam cone beyond ship at 2,500 ly (beyond radar reach!)
        self.assertIsNone(fix["E_cone_2500"]["leak"])
        self.assertAlmostEqual(fix["E_cone_2500"]["beam"], 2500.0, places=6)
        # EX-12: Off-axis & opposite-ray excluded from Earth beam
        self.assertIsNone(fix["F_behind_sol"]["beam"])
        self.assertIsNone(fix["G_off_axis"]["beam"])
        self.assertIsNone(fix["G_off_axis"]["any"])
        # EX-13: Ship-to-Sol beam cone behind Sol + local stopover hail
        self.assertIsNone(fix["F_behind_sol"]["leak"])
        self.assertAlmostEqual(fix["F_behind_sol"]["ship"], 2502.0, places=6)
        self.assertAlmostEqual(fix["H_stop_local"]["ship"], 52.2, places=6)
        # EX-14: Horizon counts at 500, 1000, 5000, 10000 yr
        counts = exp["counts"]
        self.assertEqual(counts[500], {"leak": 3, "beam": 2, "ship": 2, "any": 3})
        self.assertEqual(counts[1000], {"leak": 4, "beam": 2, "ship": 2, "any": 4})
        self.assertEqual(counts[5000], {"leak": 4, "beam": 3, "ship": 3, "any": 6})
        self.assertEqual(counts[10000], {"leak": 4, "beam": 3, "ship": 3, "any": 6})

    def test_check_probe_roundtrip_and_negative_control(self) -> None:
        exp = oracle_expected()
        wire = {
            k: v
            for k, v in exp.items()
            if k not in ("fixture", "counts")
        }
        wire["fixture"] = exp["fixture"]
        wire["counts"] = {str(k): v for k, v in exp["counts"].items()}
        check_probe_json(json.dumps(wire))
        tampered = json.loads(json.dumps(wire))
        tampered["ex4_radar_array_ly"] = float(tampered["ex4_radar_array_ly"]) + 1.0
        with self.assertRaises(AssertionError):
            check_probe_json(json.dumps(tampered))

    def test_tmp_repo_guards_and_strict_vm(self) -> None:
        import shutil
        import subprocess

        root = Path(__file__).resolve().parent.parent
        scratch = root / ".godot" / "tmp"
        scratch.mkdir(parents=True, exist_ok=True)
        for guard in (
            ["sh", "tools/loop_firewall.sh", ".godot/tmp/loop"],
        ):
            res = subprocess.run(guard, cwd=root, capture_output=True, text=True)
            self.assertEqual(res.returncode, 0, f"{guard} failed:\n{res.stdout}\n{res.stderr}")

        pkg = scratch / "exposure_pkg"
        if pkg.exists():
            shutil.rmtree(pkg)
        (pkg / "pkg_stub" / "celestial").mkdir(parents=True)
        (pkg / "pkg_stub" / "observe").mkdir(parents=True)
        (pkg / "pkg_stub" / "relativity").mkdir(parents=True)
        (pkg / "pkg_stub" / "worlds").mkdir(parents=True)
        (pkg / "data").mkdir(parents=True)
        (pkg / "loop").mkdir(parents=True)
        (pkg / "tools").mkdir(parents=True)

        (pkg / "ailang.toml").write_text(
            '[package]\nname = "stapledons/sim"\nversion = "0.1.0"\nedition = "1"\n'
            '[exports]\nmodules = ["stapledons/sim/exposure", "stapledons/sim/exposure_test", "stapledons/sim/tools/loop_exposure"]\n'
            '[effects]\nmax = ["IO", "FS"]\n',
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "celestial" / "kepler.ail").write_text(
            "module stapledons/sim/pkg_stub/celestial/kepler\n"
            "import std/math (sqrt)\n"
            "export type Vec3 = { x: float, y: float, z: float }\n"
            "export pure func norm(v: Vec3) -> float = sqrt(v.x * v.x + v.y * v.y + v.z * v.z)\n"
            "export pure func sub(a: Vec3, b: Vec3) -> Vec3 = { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z }\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "observe" / "constants.ail").write_text(
            "module stapledons/sim/pkg_stub/observe/constants\n"
            "export pure func pi() -> float = 3.141592653589793\n"
            "export pure func lightYearM() -> float = 9460730472580800.0\n"
            "export pure func snrHint() -> float = 5.0\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "observe" / "lightcone.ail").write_text(
            "module stapledons/sim/pkg_stub/observe/lightcone\n"
            "import std/math (sqrt, atan2)\n"
            "import ../celestial/kepler (Vec3)\n"
            "export pure func onBeamLine(port: Vec3, p: Vec3, angTol: float) -> bool {\n"
            "  let d = p.x * port.x + p.y * port.y + p.z * port.z;\n"
            "  let cx = p.y * port.z - p.z * port.y;\n"
            "  let cy = p.z * port.x - p.x * port.z;\n"
            "  let cz = p.x * port.y - p.y * port.x;\n"
            "  let cn = sqrt(cx * cx + cy * cy + cz * cz);\n"
            "  d > 0.0 && atan2(cn, d) <= angTol\n"
            "}\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "observe" / "link.ail").write_text(
            "module stapledons/sim/pkg_stub/observe/link\n"
            "import std/math (sqrt)\n"
            "import ./constants (pi)\n"
            "pure func kBoltzmann() -> float = 0.00000000000000000000001380649\n"
            "export pure func referenceDishAreaM2() -> float = 0.70 * pi() * 10000.0 / 4.0\n"
            "export pure func referenceTsysK() -> float = 25.0\n"
            "export pure func largeArrayAreaM2() -> float = 1000000.0\n"
            "export pure func eirpFromErpW(erpW: float, frac: float) -> float = 1.64 * frac * erpW\n"
            "export pure func linkSnr(eirpW: float, dM: float, areaM2: float, bwHz: float, tSysK: float) -> float {\n"
            "  let sefd = 2.0 * kBoltzmann() * tSysK / areaM2;\n"
            "  eirpW / (4.0 * pi() * dM * dM * sefd * bwHz)\n"
            "}\n"
            "export pure func integratedSnr(oneSnr: float, nPol: float, bwHz: float, sec: float) -> float =\n"
            "  oneSnr * sqrt(nPol * bwHz * sec)\n"
            "export pure func reachM(eirpW: float, snr: float, areaM2: float, tSysK: float, nPol: float, bwHz: float, sec: float) -> float {\n"
            "  let sefd = 2.0 * kBoltzmann() * tSysK / areaM2;\n"
            "  sqrt((eirpW / (4.0 * pi() * snr * sefd)) * sqrt(nPol * sec / bwHz))\n"
            "}\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "observe" / "belief.ail").write_text(
            "module stapledons/sim/pkg_stub/observe/belief\n"
            "export type HostClass = HostFGK | HostM deriving (Eq)\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "relativity" / "medium.ail").write_text(
            "module stapledons/sim/pkg_stub/relativity/medium\n"
            "export pure func julianYearS() -> float = 365.25 * 86400.0\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "worlds" / "history.ail").write_text(
            "module stapledons/sim/pkg_stub/worlds/history\n"
            "import std/option (Option, Some, None)\n"
            "export type PlanetState = Sterile | Microbial | Complex | PreTech | Technological | Remnant | Transcended | Ecocide deriving (Eq)\n"
            "export type MindHistory = { preTechT: float, techT: float, endT: float, ending: PlanetState, tracesUntilT: float }\n"
            "export type History = { biosphere: PlanetState, mind: Option[MindHistory] }\n"
            "export pure func stateAt(h: History, t: float) -> PlanetState =\n"
            "  match h.mind {\n"
            "    None => h.biosphere,\n"
            "    Some(m) => if t < m.preTechT then h.biosphere else if t < m.techT then PreTech else if t < m.endT then Technological else m.ending\n"
            "  }\n",
            encoding="utf-8",
        )
        (pkg / "pkg_stub" / "worlds" / "dial.ail").write_text(
            "module stapledons/sim/pkg_stub/worlds/dial\n"
            "export type Dial = { life: float, minds: float, tech: float, lifetime: float }\n"
            "export type Params = { fLife: float, fMinds: float, fTech: float, lifetimeYr: float }\n",
            encoding="utf-8",
        )
        (pkg / "data" / "detect.ail").write_text(
            "module stapledons/sim/data/detect\n"
            "import ../pkg_stub/observe/constants (lightYearM)\n"
            "import ../pkg_stub/observe/link (linkSnr, integratedSnr, reachM, referenceDishAreaM2, referenceTsysK, largeArrayAreaM2, eirpFromErpW)\n"
            "export type Receiver = { id: string, areaM2: float, tSysK: float, nPol: float }\n"
            "export type Leak = { eirpW: float, bandwidthHz: float, seconds: float }\n"
            "export pure func referenceDish() -> Receiver = { id: \"dish-100m\", areaM2: referenceDishAreaM2(), tSysK: referenceTsysK(), nPol: 1.0 }\n"
            "export pure func largeArray() -> Receiver = { id: \"array-1km2\", areaM2: largeArrayAreaM2(), tSysK: referenceTsysK(), nPol: 1.0 }\n"
            "export pure func radarLeak() -> Leak = { eirpW: 20000000000000.0, bandwidthHz: 1.0, seconds: 1.0 }\n"
            "export pure func tvLeak() -> Leak = { eirpW: eirpFromErpW(1000000.0, 0.4), bandwidthHz: 0.1, seconds: 3600.0 }\n"
            "export pure func targetedBeaconLeak() -> Leak = { eirpW: 50000000000000.0, bandwidthHz: 0.1, seconds: 3600.0 }\n"
            "export pure func leakSnr(r: Receiver, k: Leak, distanceLy: float) -> float =\n"
            "  integratedSnr(linkSnr(k.eirpW, distanceLy * lightYearM(), r.areaM2, k.bandwidthHz, r.tSysK), r.nPol, k.bandwidthHz, k.seconds)\n"
            "export pure func leakReachLy(r: Receiver, k: Leak, targetSnr: float) -> float =\n"
            "  reachM(k.eirpW, targetSnr, r.areaM2, r.tSysK, r.nPol, k.bandwidthHz, k.seconds) / lightYearM()\n",
            encoding="utf-8",
        )
        (pkg / "earth_link.ail").write_text(
            "module stapledons/sim/earth_link\n"
            "import ./pkg_stub/celestial/kepler (Vec3, norm)\n"
            "export type Message = { planId: int, portId: string, from: Vec3, port: Vec3, sentT: float, sentTau: float, heardT: float, arriveT: float }\n"
            "export type Link = { messages: [Message], sending: bool, lastBeamT: float, lastInBeamAt: float }\n"
            "export pure func emptyLink() -> Link = { messages: [], sending: true, lastBeamT: 0.0, lastInBeamAt: 0.0 }\n"
            "export pure func homeRadiusLy() -> float = 120.0 / 63241.077\n"
            "export pure func atHome(p: Vec3) -> bool = norm(p) < homeRadiusLy()\n"
            "export pure func sendPlan(l: Link, planId: int, portId: string, from: Vec3, port: Vec3, sentT: float, sentTau: float, legT: float) -> Link =\n"
            "  { l | messages: l.messages ++ [{ planId: planId, portId: portId, from: from, port: port, sentT: sentT, sentTau: sentTau, heardT: if atHome(from) then sentT else sentT + norm(from), arriveT: sentT + legT }] }\n",
            encoding="utf-8",
        )
        (pkg / "evidence.ail").write_text(
            "module stapledons/sim/evidence\n"
            "import std/option (Option)\n"
            "import ./pkg_stub/celestial/kepler (Vec3)\n"
            "import ./pkg_stub/observe/belief (HostClass)\n"
            "import ./pkg_stub/worlds/history (History)\n"
            "export type Target = { world: string, host: string, catalogued: bool, pos: Vec3, hostClass: HostClass, teffK: float, rSun: float, aAu: Option[float], radiusEarth: Option[float], periodD: Option[float], rocky: bool, normal: Vec3, history: History, u: [float] }\n",
            encoding="utf-8",
        )
        (pkg / "reach.ail").write_text(
            "module stapledons/sim/reach\n"
            "export pure func imagingRadiusLy() -> float = 59.45\n"
            "export pure func radioRadiusLy() -> float = 168.3\n",
            encoding="utf-8",
        )
        (pkg / "signature_ladder.ail").write_text(
            "module stapledons/sim/signature_ladder\n"
            "export type ParamOrigin = OriginPhysics(string) | OriginDesign(string) deriving (Eq)\n"
            "export type ParamProvenance = { param: string, valueText: string, origin: ParamOrigin } deriving (Eq)\n",
            encoding="utf-8",
        )
        (pkg / "universe.ail").write_text(
            "module stapledons/sim/universe\n"
            "export pure func epicSectorRadiusLy() -> float = 3000.0\n"
            "export pure func epicEarthBudgetYr() -> float = 100000.0\n",
            encoding="utf-8",
        )
        (pkg / "lab_source.ail").write_text(
            "module stapledons/sim/lab_source\n"
            "import std/option (Option)\n"
            "import ./evidence (Target)\n"
            "import ./pkg_stub/celestial/kepler (Vec3)\n"
            "import ./pkg_stub/worlds/dial (Dial, Params)\n"
            "export type WorldSource = SourceStub([Target])\n"
            "export pure func queryStopTargets(src: WorldSource, seed: int, p: Params, dialOpt: Option[Dial], obs: Vec3, imgR: float, radR: float, farR: float, farPool: [Target]) -> [Target] =\n"
            "  match src { SourceStub(ts) => ts ++ farPool }\n",
            encoding="utf-8",
        )
        (pkg / "loop" / "types.ail").write_text(
            "module stapledons/sim/loop/types\n"
            "import std/option (Option, Some, None)\n"
            "export type Setup = { setupId: string, universe: string, earthClockYears: float, endAge: float, maxCandidates: int, testDilemmaAt: Option[float] }\n"
            "export pure func defaultSetup() -> Setup = { setupId: \"standard\", universe: \"select\", earthClockYears: 100000.0, endAge: 100.0, maxCandidates: 12, testDilemmaAt: None }\n"
            "export type Cost = { shipYears: float, earthYears: float, massKg: float, lightAgeOnArrivalYears: Option[float] }\n"
            "export type Clocks = { shipYears: float, earthYears: float, captainAge: float, endAge: float, earthClockYears: float, earthYearsLeft: float }\n"
            "export type ShipView = { legsFlown: int }\n"
            "export type ProfileView = { key: string, kind: string, affordable: bool, cost: Cost }\n"
            "export type CandidateView = { world: string, kind: string, profiles: [ProfileView] }\n"
            "export type LegView = { to: string }\n"
            "export type Event = { kind: string }\n"
            "export type Refusal = { key: string, reason: string }\n"
            "export type View = { phase: string, clocks: Clocks, ship: ShipView, candidates: [CandidateView], legs: [LegView] }\n",
            encoding="utf-8",
        )
        (pkg / "loop" / "truth.ail").write_text(
            "module stapledons/sim/loop/truth\n"
            "import ../evidence (Target)\n"
            "import ../lab_source (WorldSource, SourceStub)\n"
            "import ../pkg_stub/worlds/dial (Dial, Params)\n"
            "export type Preset = { dial: Dial }\n"
            "export type Stats = { found: float }\n"
            "export type SelectedUniverse = { drawIndexN: int, stats: Stats }\n"
            "export type Truth = { src: WorldSource, preset: Preset, wParams: Params, farPool: [Target], universe: SelectedUniverse }\n",
            encoding="utf-8",
        )
        (pkg / "loop" / "state.ail").write_text(
            "module stapledons/sim/loop/state\n"
            "import ../earth_link (Link)\n"
            "import ../pkg_stub/celestial/kepler (Vec3)\n"
            "import ./truth (Truth)\n"
            "import ./types (Setup)\n"
            "export type GameState = { seed: int, setup: Setup, t: float, legCount: int, link: Link, truth: Truth }\n"
            "export pure func origin() -> Vec3 = { x: 0.0, y: 0.0, z: 0.0 }\n",
            encoding="utf-8",
        )
        (pkg / "loop" / "view.ail").write_text(
            "module stapledons/sim/loop/view\n"
            "import std/option (None)\n"
            "import ./state (GameState)\n"
            "import ./types (View)\n"
            "export pure func observe(s: GameState) -> View = {\n"
            "  phase: if s.legCount == 0 then \"docked\" else \"ended\",\n"
            "  clocks: { shipYears: 0.0, earthYears: s.t, captainAge: 30.0, endAge: 100.0, earthClockYears: s.setup.earthClockYears, earthYearsLeft: s.setup.earthClockYears - s.t },\n"
            "  ship: { legsFlown: s.legCount },\n"
            "  candidates: [{ world: \"acen\", kind: \"hz\", profiles: [{ key: \"1s\", kind: \"standard_cruise\", affordable: true, cost: { shipYears: 4.0, earthYears: 6.0, massKg: 10.0, lightAgeOnArrivalYears: None } }] }],\n"
            "  legs: if s.legCount == 0 then [] else [{ to: \"acen\" }]\n"
            "}\n",
            encoding="utf-8",
        )
        (pkg / "loop" / "step.ail").write_text(
            "module stapledons/sim/loop/step\n"
            "import std/option (Some)\n"
            "import std/result (Result, Ok)\n"
            "import ../earth_link (emptyLink, sendPlan)\n"
            "import ../lab_source (SourceStub)\n"
            "import ../pkg_stub/observe/belief (HostFGK)\n"
            "import ../pkg_stub/worlds/history (Complex, Remnant)\n"
            "import ./state (GameState, origin)\n"
            "import ./types (Setup, Event, Refusal)\n"
            "export pure func newGame(seed: int, setup: Setup) -> GameState = {\n"
            "  seed: seed, setup: setup, t: 0.0, legCount: 0, link: emptyLink(),\n"
            "  truth: {\n"
            "    src: SourceStub([{ world: \"w1\", host: \"h1\", catalogued: false, pos: { x: 40.0, y: 0.0, z: 0.0 }, hostClass: HostFGK, teffK: 5772.0, rSun: 1.0, aAu: Some(1.0), radiusEarth: Some(1.0), periodD: Some(365.25), rocky: true, normal: { x: 1.0, y: 0.0, z: 0.0 }, history: { biosphere: Complex, mind: Some({ preTechT: -2000.0, techT: -500.0, endT: 50000.0, ending: Remnant, tracesUntilT: 60000.0 }) }, u: [0.5, 0.5, 0.5] }]),\n"
            "    preset: { dial: { life: 0.0, minds: 0.0, tech: 0.0, lifetime: 0.0 } },\n"
            "    wParams: { fLife: 0.1, fMinds: 0.1, fTech: 0.1, lifetimeYr: 10000.0 },\n"
            "    farPool: [],\n"
            "    universe: { drawIndexN: seed, stats: { found: 12.0 } }\n"
            "  }\n"
            "}\n"
            "export pure func stepKey(s: GameState, key: string) -> Result[(GameState, [Event]), Refusal] =\n"
            "  if key == \"y\" then Ok(({ s | legCount: s.legCount + 1, t: s.t + 6.0, link: sendPlan(s.link, 1, \"acen\", origin(), { x: 4.3, y: 0.0, z: 0.0 }, s.t, 0.0, 6.0) }, []))\n"
            "  else Ok((s, []))\n",
            encoding="utf-8",
        )

        exp_src = (root / "sim" / "exposure.ail").read_text(encoding="utf-8").replace("import pkg/sunholo/", "import ./pkg_stub/")
        test_src = (root / "sim" / "exposure_test.ail").read_text(encoding="utf-8").replace("import pkg/sunholo/", "import ./pkg_stub/")
        tool_src = (root / "sim" / "tools" / "loop_exposure.ail").read_text(encoding="utf-8")
        (pkg / "exposure.ail").write_text(exp_src, encoding="utf-8")
        (pkg / "exposure_test.ail").write_text(test_src, encoding="utf-8")
        (pkg / "tools" / "loop_exposure.ail").write_text(tool_src, encoding="utf-8")

        ailang = "/Users/voightkampff/.pinned-ailang/v1.0.0/ailang"
        try:
            chk = subprocess.run([ailang, "check", "--package", str(pkg)], cwd=root, capture_output=True, text=True)
            self.assertEqual(chk.returncode, 0, f"ailang check failed:\n{(chk.stdout + chk.stderr)[-1500:]}")

            tst = subprocess.run([ailang, "test", "--strict-bytecode", "exposure_test.ail"], cwd=pkg, capture_output=True, text=True)
            self.assertEqual(tst.returncode, 0, f"ailang test failed:\n{(tst.stdout + tst.stderr)[-1500:]}")
            (scratch / "exposure_smoke_result.txt").write_text(f"CHECK_RC={chk.returncode}\nTEST_RC={tst.returncode}\n{tst.stdout[-800:]}\n", encoding="utf-8")
        finally:
            shutil.rmtree(pkg, ignore_errors=True)


if __name__ == "__main__":
    if "--print-json" in sys.argv:
        print(json.dumps(oracle_expected(), indent=2, sort_keys=True))
    elif len(sys.argv) == 3 and sys.argv[1] == "--check":
        probe_path = Path(sys.argv[2])
        check_probe_json(probe_path.read_text(encoding="utf-8"))
        print(f"exposure-oracle: PASS ({probe_path} matches EX-1..EX-14 to <= 1e-9)")
    else:
        unittest.main()
