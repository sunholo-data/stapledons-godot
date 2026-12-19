#!/usr/bin/env python3
"""Independent stdlib-only deterministic oracle for sunholo/crew_core 0.8.0 (DW-1..DW-17).

Implements integer coupled Friedkin-Johnsen influence, band centres/thresholds,
cohort opinion means, largest-remainder apportionment, position-based contactNet,
section 2 validation order, and expected-mode one-week drift purely from the
design doc (loop-world-minds-cohorts.md). Reuses no AILANG code, runs no
subprocesses, and writes nothing.
"""

from __future__ import annotations

import argparse
import sys
from typing import Any

PPM_SCALE = 1_000_000
SETTLE_CAP = 64
SELF_FLOOR_PPM = 200_000
CONTACT_SELF_PPM = 600_000
CONTACT_TWIN_PPM = 200_000

# Required deterministic check IDs (22 checks)
REQUIRED_CHECKS: tuple[str, ...] = (
    "DW-1 constants and bands",
    "DW-2 SD-13b",
    "DW-4 contact weights",
    "DW-5 pulled down",
    "DW-5c low-neighbour control",
    "DW-6 one anchor band",
    "DW-8(1) shape",
    "DW-8(2) net duplicate",
    "DW-8(3) missing",
    "DW-8(4) unknown",
    "DW-8(5) row length",
    "DW-8(6) stochastic",
    "DW-8(7) self floor",
    "DW-8(8) precedence",
    "DW-8(9) empty net",
    "DW-8(11) population duplicates",
    "DW-8(12) empty population",
    "DW-9 order",
    "DW-10 children",
    "DW-14 one-band bound",
    "DW-15 settle cost",
    "DW-17 duplicate contacts",
)

RELATIONAL_LAWS: tuple[str, ...] = (
    "DW-3 identity",
    "DW-7 weekly invariance",
    "DW-12 split",
    "DW-13 backend parity",
    "DW-16 additive bytes",
)

# Expected values declared verbatim from mission/loop-world-minds-cohorts.md
EXPECTED: dict[str, Any] = {
    "DW-1 constants and bands": {
        "constants": {
            "settleCap": 64,
            "selfFloorPpm": 200000,
            "contactSelfPpm": 600000,
            "contactTwinPpm": 200000,
        },
        "bandCentrePpm": {
            -1: 875000,
            0: 875000,
            1: 625000,
            2: 375000,
            3: 125000,
            4: 125000,
        },
        "trustBandOfPpm": {
            1000000: 0,
            750000: 0,
            749999: 1,
            500000: 1,
            499999: 2,
            250000: 2,
            249999: 3,
            0: 3,
        },
        "opinion_nonempty": 637500,
        "opinion_empty": 375000,
    },
    "DW-2 SD-13b": {
        "settled": ([813534, 538649, 627432], 12, "Converged"),
        "targets": ("Ok", [0, 1, 1]),
        "identity_targets": ("Ok", [0, 2, 1]),
        "decay_20_7": 865,
        "b_week_with": [0, 7, 93, 0],
        "b_week_drift": [0, 0, 100, 0],
    },
    "DW-4 contact weights": {
        "a": [
            [600000, 200000, 114286, 85714, 0],
            [200000, 600000, 114286, 85714, 0],
            [218182, 72727, 600000, 109091, 0],
            [200000, 66667, 133333, 600000, 0],
            [160000, 53333, 106667, 80000, 600000],
        ],
        "b": [
            [600000, 0, 400000, 0],
            [200000, 600000, 200000, 0],
            [400000, 0, 600000, 0],
            [240000, 0, 160000, 600000],
        ],
        "c": [
            [600000, 400000, 0],
            [400000, 600000, 0],
            [300000, 100000, 600000],
        ],
        "d": [
            [1000000, 0],
            [400000, 600000],
        ],
        "contract_ok": True,
    },
    "DW-5 pulled down": {
        "w": [
            [600000, 200000, 200000],
            [200000, 600000, 200000],
            [200000, 200000, 600000],
        ],
        "settled": ([732142, 196428, 196428], 8, "Converged"),
        "targets": ("Ok", [1, 3, 3]),
        "identity_targets": ("Ok", [0, 3, 3]),
        "a_week_with": [93, 7, 0, 0],
        "a_week_drift": [100, 0, 0, 0],
    },
    "DW-5c low-neighbour control": {
        "settled": ([779761, 422618, 422618], 7, "Converged"),
        "targets": ("Ok", [0, 2, 2]),
        "identity_targets": ("Ok", [0, 2, 2]),
    },
    "DW-6 one anchor band": {
        "settled": ([624999, 624999, 624999], 14, "Converged"),
        "targets": ("Ok", [1, 1, 1]),
        "identity_targets": ("Ok", [1, 1, 1]),
    },
    "DW-8(1) shape": ("Err", ("ShapeMismatch", 3, 2)),
    "DW-8(2) net duplicate": ("Err", ("DuplicateCohort", "a")),
    "DW-8(3) missing": ("Err", ("MissingCohort", "c")),
    "DW-8(4) unknown": ("Err", ("UnknownCohort", "d")),
    "DW-8(5) row length": ("Err", ("BadRowLength", "b", 2)),
    "DW-8(6) stochastic": {
        "sum_short": ("Err", ("NotStochastic", "b")),
        "neg_entry": ("Err", ("NotStochastic", "c")),
        "wrap_min": ("Err", ("NotStochastic", "c")),
        "wrap_scale": ("Err", ("NotStochastic", "c")),
    },
    "DW-8(7) self floor": {
        "below": ("Err", ("SelfBelowFloor", "c", 199999)),
        "exact_id_base": ("Ok", [0, 2, 1]),
        "exact_dw2_base": ("Ok", [0, 1, 1]),
    },
    "DW-8(8) precedence": ("Err", ("ShapeMismatch", 2, 3)),
    "DW-8(9) empty net": ("Err", ("MissingCohort", "a")),
    "DW-8(11) population duplicates": {
        "aa_noinf": ("Err", ("DuplicateCohort", "a")),
        "aa_swapped": ("Err", ("DuplicateCohort", "a")),
        "aa_shape": ("Err", ("ShapeMismatch", 1, 2)),
        "abba_noinf": ("Err", ("DuplicateCohort", "b")),
    },
    "DW-8(12) empty population": {
        "empty_targets": ("Ok", []),
        "empty_contact": ([], []),
        "extra_a": ("Err", ("UnknownCohort", "a")),
    },
    "DW-9 order": ("Ok", [0, 1, 1]),
    "DW-10 children": {
        "w": [
            [600000, 200000, 80000, 80000, 40000, 0],
            [200000, 600000, 80000, 80000, 40000, 0],
            [114286, 114286, 600000, 114285, 57143, 0],
            [114286, 114286, 114285, 600000, 57143, 0],
            [100000, 100000, 100000, 100000, 600000, 0],
            [88889, 88889, 88889, 88889, 44444, 600000],
        ],
        "settled_hi": ([609668, 609668, 232435, 604776, 799028, 805692], 14, "Converged"),
        "settled_lo": ([609668, 609668, 232435, 604776, 799028, 213587], 15, "Converged"),
        "targets_hi": ("Ok", [1, 1, 3, 1, 0, 0]),
        "targets_lo": ("Ok", [1, 1, 3, 1, 0, 3]),
    },
    "DW-14 one-band bound": True,
    "DW-15 settle cost": {
        "total_rounds": 6994,
        "max_rounds": 15,
    },
    "DW-17 duplicate contacts": {
        "aa_net": (["a", "a"], [[600000, 400000], [400000, 600000]]),
        "aa_err": ("Err", ("DuplicateCohort", "a")),
        "abba_net": (
            ["a", "b", "b", "a"],
            [
                [600000, 133334, 133333, 133333],
                [133334, 600000, 133333, 133333],
                [133334, 133333, 600000, 133333],
                [133334, 133333, 133333, 600000],
            ],
        ),
        "abba_err": ("Err", ("DuplicateCohort", "b")),
        "contract_ok": True,
    },
}


def clamp(lo: int, hi: int, x: int) -> int:
    if x < lo:
        return lo
    if x > hi:
        return hi
    return x


def band(v: int) -> int:
    if v >= 75:
        return 0
    if v >= 50:
        return 1
    if v >= 25:
        return 2
    return 3


def band_centre_ppm(b: int) -> int:
    return 875_000 - 250_000 * clamp(0, 3, b)


def trust_band_of_ppm(v: int) -> int:
    if v >= 750_000:
        return 0
    if v >= 500_000:
        return 1
    if v >= 250_000:
        return 2
    return 3


def trust_opinion_ppm(trust: list[int], anchor: int) -> int:
    h = sum(trust)
    if h <= 0:
        return anchor
    t0, t1, t2, t3 = trust
    return (875_000 * t0 + 625_000 * t1 + 375_000 * t2 + 125_000 * t3) // h


def apportion(k: int, ws: list[int]) -> list[int]:
    total = sum(ws)
    if total <= 0 or k <= 0:
        return [0] * len(ws)
    base = [(k * w) // total for w in ws]
    left = k - sum(base)
    rems = [(k * w) % total for w in ws]
    order = sorted(range(len(ws)), key=lambda i: (-rems[i], i))
    for i in order[:left]:
        base[i] += 1
    return base


def fj_step(w: list[list[int]], lambdas: list[int], u: list[int], x: list[int]) -> list[int]:
    n = len(w)
    out: list[int] = []
    for i in range(n):
        row = w[i]
        dot = sum(row[j] * x[j] for j in range(n))
        mean = dot // PPM_SCALE
        lam = lambdas[i]
        nxt = (lam * mean + (PPM_SCALE - lam) * u[i]) // PPM_SCALE
        out.append(nxt)
    return out


def fj_settle(w: list[list[int]], u: list[int], x0: list[int], cap: int = SETTLE_CAP) -> tuple[list[int], int, str]:
    lambdas = [PPM_SCALE - w[i][i] for i in range(len(w))]
    cur = list(x0)
    for k in range(cap):
        nxt = fj_step(w, lambdas, u, cur)
        if nxt == cur:
            return (cur, k, "Converged")
        cur = nxt
    return (cur, cap, "CapReached")


def twin_of(cid: str) -> str | None:
    if cid == "children":
        return None
    if len(cid) > 9 and cid.endswith("-shipborn"):
        return cid[:-9]
    return cid + "-shipborn"


def unit_row(n: int, pos: int) -> list[int]:
    return [PPM_SCALE if j == pos else 0 for j in range(n)]


def no_influence(cohorts: list[tuple[str, list[int]]]) -> tuple[list[str], list[list[int]]]:
    n = len(cohorts)
    return ([cid for cid, _ in cohorts], [unit_row(n, i) for i in range(n)])


def contact_net(cohorts: list[tuple[str, list[int]]]) -> tuple[list[str], list[list[int]]]:
    """Position-based contact network (§4, [Q186])."""
    n = len(cohorts)
    ids = [cid for cid, _ in cohorts]
    heads = [sum(tr) for _, tr in cohorts]
    rows: list[list[int]] = []
    other_budget = PPM_SCALE - CONTACT_SELF_PPM
    for i in range(n):
        cid = ids[i]
        if cid == "children":
            ws = [heads[j] if (j != i and ids[j] != "children" and heads[j] > 0) else 0 for j in range(n)]
            if sum(ws) == 0:
                rows.append(unit_row(n, i))
            else:
                row = apportion(other_budget, ws)
                row[i] = CONTACT_SELF_PPM
                rows.append(row)
        else:
            tid = twin_of(cid)
            twin_idx: int | None = None
            for j in range(n):
                if j != i and ids[j] == tid and heads[j] > 0:
                    twin_idx = j
                    break
            ws = [
                heads[j]
                if (j != i and j != twin_idx and ids[j] != "children" and heads[j] > 0)
                else 0
                for j in range(n)
            ]
            others_sum = sum(ws)
            if twin_idx is None and others_sum == 0:
                rows.append(unit_row(n, i))
            elif twin_idx is not None and others_sum == 0:
                row = [0] * n
                row[i] = CONTACT_SELF_PPM
                row[twin_idx] = other_budget
                rows.append(row)
            elif twin_idx is not None and others_sum > 0:
                twin_share = min(CONTACT_TWIN_PPM, other_budget)
                row = apportion(other_budget - twin_share, ws)
                row[i] = CONTACT_SELF_PPM
                row[twin_idx] = twin_share
                rows.append(row)
            else:
                row = apportion(other_budget, ws)
                row[i] = CONTACT_SELF_PPM
                rows.append(row)
    return (ids, rows)


def first_duplicate(ids: list[str]) -> str | None:
    seen: set[str] = set()
    for cid in ids:
        if cid in seen:
            return cid
        seen.add(cid)
    return None


def resolve_net(
    pop_ids: list[str],
    net: tuple[list[str], list[list[int]]],
) -> tuple[str, Any]:
    """Validate and resolve a CohortNet to population order in exact §2 order."""
    net_ids, net_w = net
    # Step 1: ShapeMismatch
    if len(net_ids) != len(net_w):
        return ("Err", ("ShapeMismatch", len(net_ids), len(net_w)))
    # Step 2: DuplicateCohort (population first, then net), always
    dup = first_duplicate(pop_ids)
    if dup is not None:
        return ("Err", ("DuplicateCohort", dup))
    dup = first_duplicate(net_ids)
    if dup is not None:
        return ("Err", ("DuplicateCohort", dup))
    same_order = net_ids == pop_ids
    if not same_order:
        net_set = set(net_ids)
        for pid in pop_ids:
            if pid not in net_set:
                return ("Err", ("MissingCohort", pid))
        pop_set = set(pop_ids)
        for nid in net_ids:
            if nid not in pop_set:
                return ("Err", ("UnknownCohort", nid))
    # Step 3: BadRowLength, then NotStochastic (entry bounds before sum!), then SelfBelowFloor (in net order)
    n = len(net_ids)
    for k in range(n):
        if len(net_w[k]) != n:
            return ("Err", ("BadRowLength", net_ids[k], len(net_w[k])))
    for k in range(n):
        row = net_w[k]
        if any(v < 0 or v > PPM_SCALE for v in row):
            return ("Err", ("NotStochastic", net_ids[k]))
        if sum(row) != PPM_SCALE:
            return ("Err", ("NotStochastic", net_ids[k]))
    for k in range(n):
        if net_w[k][k] < SELF_FLOOR_PPM:
            return ("Err", ("SelfBelowFloor", net_ids[k], net_w[k][k]))
    if same_order:
        return ("Ok", [list(r) for r in net_w])
    pos = {nid: idx for idx, nid in enumerate(net_ids)}
    perm = [pos[pid] for pid in pop_ids]
    return ("Ok", [[net_w[r][c] for c in perm] for r in perm])


def trust_targets(
    cohorts: list[tuple[str, list[int]]],
    signals: dict[str, int],
    net: tuple[list[str], list[list[int]]],
    grievances: dict[str, int] | None = None,
    cap: int = SETTLE_CAP,
) -> tuple[str, Any]:
    """Compute trust targets under hold (grievance 0 unless provided)."""
    pop_ids = [cid for cid, _ in cohorts]
    resolved = resolve_net(pop_ids, net)
    if resolved[0] == "Err":
        return resolved
    w_p: list[list[int]] = resolved[1]
    if len(cohorts) == 0:
        return ("Ok", [])
    gr_map = grievances or {}
    u: list[int] = []
    x: list[int] = []
    for cid, tr in cohorts:
        sig_trust = signals.get(cid, None)
        base = 1 if (sig_trust is None or sig_trust < 0) else band(sig_trust)
        gr = 0 if cid == "children" else gr_map.get(cid, 0)
        tb = clamp(0, 3, gr + base)
        anc = band_centre_ppm(tb)
        u.append(anc)
        x.append(trust_opinion_ppm(tr, anc))
    settled_x, _, _ = fj_settle(w_p, u, x, cap=cap)
    return ("Ok", [trust_band_of_ppm(v) for v in settled_x])


def decay(r: int, n: int) -> int:
    r = clamp(0, 1000, r)
    n = clamp(0, 400, n)
    acc = 1000
    for _ in range(n):
        if acc <= 0:
            break
        acc = (acc * (1000 - r)) // 1000
    return clamp(0, 1000, acc)


def binom_expected(n: int, p: int) -> int:
    if n <= 0 or p <= 0:
        return 0
    if p >= 1000:
        return n
    return clamp(0, n, (n * p + 500) // 1000)


def shift_expected_week(bands: list[int], target: int) -> list[int]:
    moved = 1000 - decay(20, 7)
    rate = moved // 2
    down = [rate if i < target else 0 for i in range(4)]
    up = [rate if i > target else 0 for i in range(4)]
    downs = [0 if i == 3 else binom_expected(bands[i], down[i]) for i in range(4)]
    ups = [0 if i == 0 else binom_expected(bands[i] - downs[i], up[i]) for i in range(4)]
    return [
        bands[i] - downs[i] - ups[i] + (downs[i - 1] if i > 0 else 0) + (ups[i + 1] if i < 3 else 0)
        for i in range(4)
    ]


def contact_contract_ok(cohorts: list[tuple[str, list[int]]], net: tuple[list[str], list[list[int]]]) -> bool:
    ids, w = net
    n = len(cohorts)
    if len(ids) != n or len(w) != n:
        return False
    for i, row in enumerate(w):
        if len(row) != n:
            return False
        if not all(0 <= v <= PPM_SCALE for v in row):
            return False
        if sum(row) != PPM_SCALE:
            return False
        if row[i] < CONTACT_SELF_PPM:
            return False
    return True


def run_all_checks() -> dict[str, Any]:
    out: dict[str, Any] = {}

    # DW-1
    out["DW-1 constants and bands"] = {
        "constants": {
            "settleCap": SETTLE_CAP,
            "selfFloorPpm": SELF_FLOOR_PPM,
            "contactSelfPpm": CONTACT_SELF_PPM,
            "contactTwinPpm": CONTACT_TWIN_PPM,
        },
        "bandCentrePpm": {b: band_centre_ppm(b) for b in (-1, 0, 1, 2, 3, 4)},
        "trustBandOfPpm": {
            v: trust_band_of_ppm(v)
            for v in (1000000, 750000, 749999, 500000, 499999, 250000, 249999, 0)
        },
        "opinion_nonempty": trust_opinion_ppm([30, 50, 15, 5], 625000),
        "opinion_empty": trust_opinion_ppm([0, 0, 0, 0], 375000),
    }

    # Fixtures
    sd = [("a", [100, 0, 0, 0]), ("b", [0, 0, 100, 0]), ("c", [0, 100, 0, 0])]
    sd_sig = {"a": 80, "b": 30}
    sd_w = [
        [600000, 200000, 200000],
        [300000, 400000, 300000],
        [100000, 100000, 800000],
    ]
    sd_net = (["a", "b", "c"], sd_w)

    # DW-2
    dw2_u = [875000, 375000, 625000]
    dw2_settled = fj_settle(sd_w, dw2_u, dw2_u, SETTLE_CAP)
    dw2_targets = trust_targets(sd, sd_sig, sd_net)
    dw2_id_targets = trust_targets(sd, sd_sig, no_influence(sd))
    b_with = shift_expected_week([0, 0, 100, 0], dw2_targets[1][1])
    b_drift = shift_expected_week([0, 0, 100, 0], dw2_id_targets[1][1])
    out["DW-2 SD-13b"] = {
        "settled": dw2_settled,
        "targets": dw2_targets,
        "identity_targets": dw2_id_targets,
        "decay_20_7": decay(20, 7),
        "b_week_with": b_with,
        "b_week_drift": b_drift,
    }

    # DW-4
    dw4a_pop = [
        ("engineering", [120, 0, 0, 0]),
        ("engineering-shipborn", [40, 0, 0, 0]),
        ("gardens", [80, 0, 0, 0]),
        ("medical", [60, 0, 0, 0]),
        ("children", [30, 0, 0, 0]),
    ]
    dw4b_pop = [
        ("engineering", [120, 0, 0, 0]),
        ("engineering-shipborn", [0, 0, 0, 0]),
        ("gardens", [80, 0, 0, 0]),
        ("children", [0, 0, 0, 0]),
    ]
    dw4c_pop = [
        ("engineering", [120, 0, 0, 0]),
        ("engineering-shipborn", [40, 0, 0, 0]),
        ("children", [10, 0, 0, 0]),
    ]
    dw4d_pop = [
        ("engineering", [120, 0, 0, 0]),
        ("children", [10, 0, 0, 0]),
    ]
    dw4a_net = contact_net(dw4a_pop)
    dw4b_net = contact_net(dw4b_pop)
    dw4c_net = contact_net(dw4c_pop)
    dw4d_net = contact_net(dw4d_pop)
    dw4_contract = all(
        contact_contract_ok(pop_x, net_x)
        for pop_x, net_x in (
            (dw4a_pop, dw4a_net),
            (dw4b_pop, dw4b_net),
            (dw4c_pop, dw4c_net),
            (dw4d_pop, dw4d_net),
        )
    )
    out["DW-4 contact weights"] = {
        "a": dw4a_net[1],
        "b": dw4b_net[1],
        "c": dw4c_net[1],
        "d": dw4d_net[1],
        "contract_ok": dw4_contract,
    }

    # DW-5
    split3 = [("a", [100, 0, 0, 0]), ("b", [0, 0, 0, 100]), ("c", [0, 0, 0, 100])]
    split_sig = {"a": 90, "b": 10, "c": 10}
    split3_net = contact_net(split3)
    dw5_u = [875000, 125000, 125000]
    dw5_settled = fj_settle(split3_net[1], dw5_u, dw5_u, SETTLE_CAP)
    dw5_targets = trust_targets(split3, split_sig, split3_net)
    dw5_id_targets = trust_targets(split3, split_sig, no_influence(split3))
    out["DW-5 pulled down"] = {
        "w": split3_net[1],
        "settled": dw5_settled,
        "targets": dw5_targets,
        "identity_targets": dw5_id_targets,
        "a_week_with": shift_expected_week([100, 0, 0, 0], dw5_targets[1][0]),
        "a_week_drift": shift_expected_week([100, 0, 0, 0], dw5_id_targets[1][0]),
    }

    # DW-5c: low-neighbour control (b and c at trust 30 -> band 2 -> 375000, opinions also 375000)
    split3_low = [("a", [100, 0, 0, 0]), ("b", [0, 0, 100, 0]), ("c", [0, 0, 100, 0])]
    split_sig_low = {"a": 90, "b": 30, "c": 30}
    dw5c_u = [875000, 375000, 375000]
    dw5c_net = contact_net(split3_low)
    dw5c_settled = fj_settle(dw5c_net[1], dw5c_u, dw5c_u, SETTLE_CAP)
    dw5c_targets = trust_targets(split3_low, split_sig_low, dw5c_net)
    dw5c_id_targets = trust_targets(split3_low, split_sig_low, no_influence(split3_low))
    out["DW-5c low-neighbour control"] = {
        "settled": dw5c_settled,
        "targets": dw5c_targets,
        "identity_targets": dw5c_id_targets,
    }

    # DW-6
    dw6_pop = [("a", [100, 0, 0, 0]), ("b", [0, 0, 0, 100]), ("c", [0, 0, 100, 0])]
    dw6_net = contact_net(dw6_pop)
    dw6_u = [625000, 625000, 625000]
    dw6_x = [875000, 125000, 375000]
    dw6_settled = fj_settle(dw6_net[1], dw6_u, dw6_x, SETTLE_CAP)
    dw6_targets = trust_targets(dw6_pop, {}, dw6_net)
    dw6_id_targets = trust_targets(dw6_pop, {}, no_influence(dw6_pop))
    out["DW-6 one anchor band"] = {
        "settled": dw6_settled,
        "targets": dw6_targets,
        "identity_targets": dw6_id_targets,
    }

    # DW-8 faults
    id3 = [[1000000, 0, 0], [0, 1000000, 0], [0, 0, 1000000]]
    out["DW-8(1) shape"] = trust_targets(sd, sd_sig, (["a", "b", "c"], id3[:2]))
    out["DW-8(2) net duplicate"] = trust_targets(sd, sd_sig, (["a", "b", "a"], id3))
    out["DW-8(3) missing"] = trust_targets(sd, sd_sig, (["a", "b"], [[1000000, 0], [0, 1000000]]))
    out["DW-8(4) unknown"] = trust_targets(
        sd,
        sd_sig,
        (["a", "b", "c", "d"], [unit_row(4, i) for i in range(4)]),
    )
    out["DW-8(5) row length"] = trust_targets(
        sd,
        sd_sig,
        (["a", "b", "c"], [[1000000, 0, 0], [0, 1000000], [0, 0, 1000000]]),
    )
    out["DW-8(6) stochastic"] = {
        "sum_short": trust_targets(
            sd,
            sd_sig,
            (["a", "b", "c"], [[1000000, 0, 0], [0, 999999, 0], [0, 0, 1000000]]),
        ),
        "neg_entry": trust_targets(
            sd,
            sd_sig,
            (["a", "b", "c"], [[1000000, 0, 0], [0, 1000000, 0], [-1, 1, 1000000]]),
        ),
        "wrap_min": trust_targets(
            sd,
            sd_sig,
            (
                ["a", "b", "c"],
                [[1000000, 0, 0], [0, 1000000, 0], [0, 4611686018427387904, 4611686018427387904]],
            ),
        ),
        "wrap_scale": trust_targets(
            sd,
            sd_sig,
            (
                ["a", "b", "c"],
                [
                    [1000000, 0, 0],
                    [0, 1000000, 0],
                    [6148914691236850539, 6148914691236850539, 6148914691236850538],
                ],
            ),
        ),
    }
    out["DW-8(7) self floor"] = {
        "below": trust_targets(
            sd,
            sd_sig,
            (["a", "b", "c"], [[1000000, 0, 0], [0, 1000000, 0], [400000, 400001, 199999]]),
        ),
        "exact_id_base": trust_targets(
            sd,
            sd_sig,
            (["a", "b", "c"], [[1000000, 0, 0], [0, 1000000, 0], [400000, 400000, 200000]]),
        ),
        "exact_dw2_base": trust_targets(
            sd,
            sd_sig,
            (["a", "b", "c"], [sd_w[0], sd_w[1], [400000, 400000, 200000]]),
        ),
    }
    out["DW-8(8) precedence"] = trust_targets(sd, sd_sig, (["a", "a"], id3))
    out["DW-8(9) empty net"] = trust_targets(sd, sd_sig, ([], []))

    # DW-8(11) population duplicates
    dup_aa = [("a", [100, 0, 0, 0]), ("a", [0, 0, 100, 0])]
    dup_abba = [
        ("a", [100, 0, 0, 0]),
        ("b", [100, 0, 0, 0]),
        ("b", [100, 0, 0, 0]),
        ("a", [100, 0, 0, 0]),
    ]
    out["DW-8(11) population duplicates"] = {
        "aa_noinf": trust_targets(dup_aa, {}, no_influence(dup_aa)),
        "aa_swapped": trust_targets(dup_aa, {}, (["a", "a"], [[0, 1000000], [1000000, 0]])),
        "aa_shape": trust_targets(dup_aa, {}, (["a"], [[1000000, 0], [0, 1000000]])),
        "abba_noinf": trust_targets(dup_abba, {}, no_influence(dup_abba)),
    }

    # DW-8(12) empty population
    empty_pop: list[tuple[str, list[int]]] = []
    out["DW-8(12) empty population"] = {
        "empty_targets": trust_targets(empty_pop, {}, ([], [])),
        "empty_contact": contact_net(empty_pop),
        "extra_a": trust_targets(empty_pop, {}, (["a"], [[1000000]])),
    }

    # DW-9 order: ids [c, a, b] with rows & cols permuted
    perm = [2, 0, 1]
    perm_ids = [["a", "b", "c"][i] for i in perm]
    perm_w = [[sd_w[r][c] for c in perm] for r in perm]
    out["DW-9 order"] = trust_targets(sd, sd_sig, (perm_ids, perm_w))

    # DW-10 children
    big = [
        ("eng", [30, 50, 15, 5]),
        ("eng-shipborn", [10, 20, 30, 40]),
        ("gardens", [5, 10, 25, 60]),
        ("medical", [70, 20, 10, 0]),
        ("science", [0, 0, 0, 50]),
        ("children", [0, 40, 0, 0]),
    ]
    big_net = contact_net(big)
    sig1_hi = {"eng": 60, "gardens": 20, "medical": -1, "science": 90, "children": 90}
    sig1_lo = {"eng": 60, "gardens": 20, "medical": -1, "science": 90, "children": 10}
    u_hi = [
        band_centre_ppm(1 if (sig1_hi.get(cid, -1) < 0) else band(sig1_hi[cid]))
        for cid, _ in big
    ]
    u_lo = [
        band_centre_ppm(1 if (sig1_lo.get(cid, -1) < 0) else band(sig1_lo[cid]))
        for cid, _ in big
    ]
    x_big = [trust_opinion_ppm(tr, u_hi[i]) for i, (_, tr) in enumerate(big)]
    settled_hi = fj_settle(big_net[1], u_hi, x_big, SETTLE_CAP)
    settled_lo = fj_settle(big_net[1], u_lo, x_big, SETTLE_CAP)
    targets_hi = trust_targets(big, sig1_hi, big_net)
    targets_lo = trust_targets(big, sig1_lo, big_net)
    out["DW-10 children"] = {
        "w": big_net[1],
        "settled_hi": settled_hi,
        "settled_lo": settled_lo,
        "targets_hi": targets_hi,
        "targets_lo": targets_lo,
    }

    # DW-14 one-band bound across contactNet cases in DW-2..DW-12
    dw14_cases: list[tuple[list[tuple[str, list[int]]], dict[str, int]]] = [
        (sd, sd_sig),
        (dw4a_pop, {"engineering": 90, "gardens": 10, "medical": 10}),
        (dw4b_pop, {"engineering": 90, "gardens": 10}),
        (dw4c_pop, {"engineering": 90, "engineering-shipborn": 10}),
        (dw4d_pop, {"engineering": 90, "children": 10}),
        (split3, split_sig),
        (split3_low, split_sig_low),
        (dw6_pop, {}),
        (big, sig1_hi),
        (big, sig1_lo),
    ]
    bound_ok = True
    for pop_c, sig_c in dw14_cases:
        c_net = contact_net(pop_c)
        t_c = trust_targets(pop_c, sig_c, c_net)
        t_i = trust_targets(pop_c, sig_c, no_influence(pop_c))
        assert t_c[0] == "Ok" and t_i[0] == "Ok"
        for a_t, b_t in zip(t_c[1], t_i[1]):
            if abs(a_t - b_t) > 1:
                bound_ok = False
    out["DW-14 one-band bound"] = bound_ok

    # DW-15 settle cost: 16 cohorts (g0..g14 of 100, children 60)
    pop16 = [(f"g{i}", [100, 0, 0, 0]) for i in range(15)] + [("children", [60, 0, 0, 0])]
    net16 = contact_net(pop16)
    u16 = [band_centre_ppm(i % 4) for i in range(16)]
    total_rounds = 0
    max_rounds = 0
    for k in range(520):
        x0 = [((i + k) * 61803) % 1_000_001 for i in range(16)]
        _, rds, _ = fj_settle(net16[1], u16, x0, SETTLE_CAP)
        total_rounds += rds
        if rds > max_rounds:
            max_rounds = rds
    out["DW-15 settle cost"] = {
        "total_rounds": total_rounds,
        "max_rounds": max_rounds,
    }

    # DW-17 duplicate contacts
    aa_net = contact_net(dup_aa)
    abba_net = contact_net(dup_abba)
    out["DW-17 duplicate contacts"] = {
        "aa_net": aa_net,
        "aa_err": trust_targets(dup_aa, {}, aa_net),
        "abba_net": abba_net,
        "abba_err": trust_targets(dup_abba, {}, abba_net),
        "contract_ok": contact_contract_ok(dup_aa, aa_net) and contact_contract_ok(dup_abba, abba_net),
    }

    return out


def check() -> int:
    if set(EXPECTED.keys()) != set(REQUIRED_CHECKS):
        missing = sorted(set(REQUIRED_CHECKS) - set(EXPECTED.keys()))
        extra = sorted(set(EXPECTED.keys()) - set(REQUIRED_CHECKS))
        print(f"FAIL: expected table mismatch: missing={missing} extra={extra}", file=sys.stderr)
        return 1
    actual = run_all_checks()
    if set(actual.keys()) != set(REQUIRED_CHECKS):
        missing = sorted(set(REQUIRED_CHECKS) - set(actual.keys()))
        extra = sorted(set(actual.keys()) - set(REQUIRED_CHECKS))
        print(f"FAIL: check registry mismatch: missing={missing} extra={extra}", file=sys.stderr)
        return 1
    failures = 0
    for cid in REQUIRED_CHECKS:
        if actual[cid] != EXPECTED[cid]:
            failures += 1
            print(f"FAIL [{cid}]:\n  expected: {EXPECTED[cid]!r}\n  actual:   {actual[cid]!r}", file=sys.stderr)
        else:
            print(f"PASS [{cid}]")
    print(f"Relational laws verified by AILANG tests (not recomputed in Python): {', '.join(RELATIONAL_LAWS)}")
    if failures:
        print(f"FAILED: {failures}/{len(REQUIRED_CHECKS)} checks failed", file=sys.stderr)
        return 1
    print(f"OK: {len(REQUIRED_CHECKS)}/{len(REQUIRED_CHECKS)} deterministic oracle checks passed")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Independent oracle for crew_core 0.8.0 (DW-1..DW-17).")
    parser.add_argument("--check", action="store_true", help="Recompute and verify all deterministic check rows.")
    parser.add_argument("--root", default="", help="Optional root directory (unused; oracle is self-contained).")
    args = parser.parse_args(argv)
    if args.check:
        return check()
    parser.print_help()
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
