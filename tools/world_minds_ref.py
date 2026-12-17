#!/usr/bin/env python3
"""Independent rational and integer oracle for sunholo/social_dynamics/influence (WM0 / AC-W1).

Stdlib-only. Reads §14 of design_docs/planned/r3/loop-world-minds.md and
design_docs/planned/r3/loop-world-minds-influence.md, extracts expected fields,
and compares them against independently computed exact Fraction, high-precision
Decimal, and integer-ppm results.
"""

from __future__ import annotations

import argparse
from decimal import Decimal, getcontext
from fractions import Fraction
from pathlib import Path
import random
import re
import sys
from typing import Dict, List, Optional, Sequence, Tuple

S = 1_000_000

COMMON_SCOPED_IDS = [
    "SD-1", "SD-2", "SD-3", "SD-4", "SD-5", "SD-6", "SD-7", "SD-8",
    "SD-10", "SD-11", "SD-12", "SD-13", "SD-13b", "SD-17",
]
SPLIT_ONLY_IDS = ["SD-18", "SD-19"]
KERNEL_SKIPPED_IDS = ["SD-9", "SD-14", "SD-15", "SD-16"]


class CheckFailure(Exception):
    def __init__(self, row_id: str, field: str, message: str) -> None:
        super().__init__(f"[{row_id} / {field}] {message}")
        self.row_id = row_id
        self.field = field
        self.message = message


def fail(row_id: str, field: str, message: str) -> None:
    raise CheckFailure(row_id, field, message)


def expect_eq(row_id: str, field: str, actual: object, expected: object) -> None:
    if actual != expected:
        fail(row_id, field, f"mismatch: actual={actual!r}, expected={expected!r}")


def expect_true(row_id: str, field: str, cond: bool, message: str) -> None:
    if not cond:
        fail(row_id, field, message)


def fmt_frac(val: Fraction, digits: int) -> str:
    """Round exact Fraction half-to-even (standard Decimal/round) to `digits` decimals."""
    getcontext().prec = 60
    d = Decimal(val.numerator) / Decimal(val.denominator)
    q = Decimal(10) ** (-digits)
    return str(d.quantize(q))


# ---------------------------------------------------------------------------
# §14 Document Parsing
# ---------------------------------------------------------------------------

def parse_section14_table(doc_path: Path, expected_ids: Sequence[str], skipped_ids: Sequence[str]) -> Dict[str, Tuple[str, str, str]]:
    text = doc_path.read_text(encoding="utf-8")
    m_start = re.search(r"^### 14\.\s+Check values", text, re.MULTILINE)
    if not m_start:
        fail("REF-doc", f"{doc_path.name}:section14", "missing '### 14. Check values' heading")
    m_end = re.search(r"^### 15\.", text[m_start.end():], re.MULTILINE)
    if not m_end:
        fail("REF-doc", f"{doc_path.name}:section15", "missing '### 15.' heading after §14")
    section = text[m_start.start():m_start.end() + m_end.start()]

    rows: Dict[str, Tuple[str, str, str]] = {}
    for line in section.splitlines():
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 4:
            continue
        first = cells[0]
        if first in ("ID", "---") or set(first) <= {"-", ":"}:
            continue
        if not re.fullmatch(r"SD-\d+[a-z]?", first):
            continue
        if first in rows:
            fail(first, f"{doc_path.name}:duplicate", f"duplicate §14 row for {first}")
        rows[first] = (cells[1], cells[2], cells[3])

    for rid in list(expected_ids) + list(skipped_ids):
        if rid not in rows:
            fail(rid, f"{doc_path.name}:missing", f"missing §14 row {rid} in {doc_path.name}")
    return rows


def req_match(row_id: str, field: str, pattern: str, text: str) -> re.Match[str]:
    m = re.search(pattern, text)
    if not m:
        fail(row_id, field, f"failed to capture pattern {pattern!r} in {text!r}")
    return m


def parse_frac_num(token: str) -> Fraction:
    s = token.strip().replace("\u2212", "-").replace("−", "-").replace(",", "").replace("+", "")
    return Fraction(s)


def parse_matrix_frac(row_id: str, field: str, text: str) -> List[List[Fraction]]:
    m = req_match(row_id, field, r"\[\[(.*?)\]\]", text)
    raw = "[[" + m.group(1) + "]]"
    row_strs = re.findall(r"\[([^\[\]]+)\]", raw[1:-1])
    if not row_strs:
        fail(row_id, field, f"no matrix rows parsed from {raw!r}")
    mat: List[List[Fraction]] = []
    for rs in row_strs:
        mat.append([parse_frac_num(tok) for tok in rs.split(",")])
    return mat


def parse_int_tuple(row_id: str, field: str, pattern: str, text: str) -> Tuple[int, ...]:
    m = req_match(row_id, field, pattern, text)
    return tuple(int(tok.strip().replace(",", "")) for tok in m.group(1).split(","))


def parse_str_tuple(row_id: str, field: str, pattern: str, text: str) -> Tuple[str, ...]:
    m = req_match(row_id, field, pattern, text)
    return tuple(tok.strip() for tok in m.group(1).split(","))


def parse_frac_tuple(row_id: str, field: str, pattern: str, text: str) -> Tuple[Fraction, ...]:
    m = req_match(row_id, field, pattern, text)
    return tuple(parse_frac_num(tok) for tok in m.group(1).split(","))


# ---------------------------------------------------------------------------
# Independent Rational and Integer Arithmetic
# ---------------------------------------------------------------------------

def exact_solve(w: Sequence[Sequence[Fraction]], lam: Sequence[Fraction], u: Sequence[Fraction]) -> List[Fraction]:
    """Exact Fraction Gaussian elimination for (I - ΛW)x = (I - Λ)u."""
    n = len(u)
    mat: List[List[Fraction]] = [
        [(Fraction(1) if i == j else Fraction(0)) - lam[i] * w[i][j] for j in range(n)]
        for i in range(n)
    ]
    rhs: List[Fraction] = [(1 - lam[i]) * u[i] for i in range(n)]

    for col in range(n):
        pivot = None
        for row in range(col, n):
            if mat[row][col] != 0:
                pivot = row
                break
        if pivot is None:
            raise ValueError(f"singular matrix at column {col}")
        if pivot != col:
            mat[col], mat[pivot] = mat[pivot], mat[col]
            rhs[col], rhs[pivot] = rhs[pivot], rhs[col]
        piv_val = mat[col][col]
        for j in range(col, n):
            mat[col][j] /= piv_val
        rhs[col] /= piv_val
        for row in range(n):
            if row == col or mat[row][col] == 0:
                continue
            factor = mat[row][col]
            for j in range(col, n):
                mat[row][j] -= factor * mat[col][j]
            rhs[row] -= factor * rhs[col]
    return rhs


def stationary_2x2(w: Sequence[Sequence[Fraction]]) -> List[Fraction]:
    """Exact stationary left eigenvector πW = π, Σπ = 1 for a 2x2 stochastic matrix."""
    w01 = w[0][1]
    w10 = w[1][0]
    denom = w01 + w10
    return [w10 / denom, w01 / denom]


def int_step(w: Sequence[Sequence[int]], lam: Sequence[int], u: Sequence[int], x: Sequence[int]) -> List[int]:
    """One §2.5 integer step using two floor divisions."""
    n = len(u)
    out: List[int] = []
    for i in range(n):
        mean = sum(w[i][j] * x[j] for j in range(n)) // S
        val = (lam[i] * mean + (S - lam[i]) * u[i]) // S
        out.append(val)
    return out


def int_settle(w: Sequence[Sequence[int]], lam: Sequence[int], u: Sequence[int], x: Sequence[int], cap: int) -> Tuple[List[int], int, str]:
    """Bounded integer settle matching §2.5 / [C183] §15."""
    cur = list(x)
    for k in range(1, cap + 1):
        y = int_step(w, lam, u, cur)
        if y == cur:
            return (cur, k - 1, "Converged")
        cur = y
    return (cur, cap, "CapReached")


def int_weighted(p: Sequence[int], x: Sequence[int]) -> int:
    return sum(pi * xi for pi, xi in zip(p, x)) // S


def council_metrics(distances: Sequence[int], rho: Fraction, threshold: Fraction) -> Tuple[int, int, Fraction, int]:
    """SD-13 council timing arithmetic: interval = 2 * max(distances), first rho^k < threshold."""
    interval = 2 * max(distances)
    k = 0
    power = Fraction(1)
    while not (power < threshold):
        k += 1
        power *= rho
    return (interval, k, power, k * interval)


def apportion(scores: Sequence[int], target: int, eligible: Optional[Sequence[bool]] = None) -> List[int]:
    """Largest-remainder apportionment breaking equal remainders by lowest column index."""
    m = len(scores)
    elig = [True] * m if eligible is None else list(eligible)
    if target == 0:
        return [0] * m
    total = sum(s for s, e in zip(scores, elig) if e)
    if total <= 0:
        raise ValueError("apportion requires positive total eligible score when target > 0")
    base = [(target * s) // total if e else 0 for s, e in zip(scores, elig)]
    rems = [(target * s) % total if e else -1 for s, e in zip(scores, elig)]
    leftover = target - sum(base)
    order = sorted((j for j in range(m) if elig[j]), key=lambda j: (-rems[j], j))
    for j in order[:leftover]:
        base[j] += 1
    return base


def row_stochastic(weights: Sequence[Sequence[int]]) -> Optional[List[List[int]]]:
    if len(weights) == 0:
        return None
    out: List[List[int]] = []
    for row in weights:
        if len(row) == 0:
            return None
        if any(v < 0 for v in row):
            return None
        if sum(row) == 0:
            return None
        out.append(apportion(row, S))
    return out


def similarity_weights(kin: Sequence[Sequence[int]], power: Sequence[int], self_w: Sequence[int], cut: int) -> List[List[int]]:
    n = len(kin)
    out: List[List[int]] = []
    for i in range(n):
        scores = [0 if j == i or kin[i][j] <= cut else power[j] * (kin[i][j] - cut) for j in range(n)]
        elig = [j != i and scores[j] > 0 for j in range(n)]
        if sum(scores) == 0:
            out.append([S if j == i else 0 for j in range(n)])
        else:
            row = apportion(scores, S - self_w[i], elig)
            row[i] = self_w[i]
            out.append(row)
    return out


def with_sources(
    w: Sequence[Sequence[int]],
    lam: Sequence[int],
    u: Sequence[int],
    x: Sequence[int],
    values: Sequence[int],
    weights: Sequence[Sequence[int]],
    cap: int,
) -> Optional[Tuple[List[List[int]], List[int], List[int], List[int]]]:
    n = len(w)
    m = len(values)
    if n == 0 or len(lam) != n or len(u) != n or len(x) != n or len(weights) != n:
        return None
    if cap < 0 or cap > S:
        return None
    if any(v < 0 or v > S for v in u) or any(v < 0 or v > S for v in x) or any(v < 0 or v > S for v in values):
        return None
    for i in range(n):
        if len(w[i]) != n or any(c < 0 or c > S for c in w[i]) or sum(w[i]) != S:
            return None
        if lam[i] != S - w[i][i]:
            return None
        if len(weights[i]) != m or any(wt < 0 for wt in weights[i]):
            return None
        budget = S - w[i][i]
        max_src = (cap * budget) // S
        req_sum = sum(weights[i])
        if req_sum > max_src:
            return None

    new_w: List[List[int]] = []
    for i in range(n):
        budget = S - w[i][i]
        req_sum = sum(weights[i])
        rem_budget = budget - req_sum
        if rem_budget == 0:
            in_world = [0] * n
        else:
            elig = [j != i for j in range(n)]
            in_world = apportion(w[i], rem_budget, elig)
        in_world[i] = w[i][i]
        new_w.append(in_world + list(weights[i]))
    for s_idx in range(m):
        row = [0] * (n + m)
        row[n + s_idx] = S
        new_w.append(row)
    return (new_w, list(lam) + [0] * m, list(u) + list(values), list(x) + list(values))


def int_gain(v: int, g: int, r: int) -> int:
    if r >= 0:
        return v + (g * r * (S - v)) // (S * S)
    return v - (g * (-r) * v) // (S * S)


def int_hit(v: int, h: int) -> int:
    return v - (h * v) // S


def build_half_life_table() -> List[int]:
    getcontext().prec = 60
    two = Decimal(2)
    d256 = Decimal(256)
    dS = Decimal(S)
    return [int((dS * (two ** (Decimal(-k) / d256))).quantize(Decimal("1"))) for k in range(256)]


def int_decay(v: int, days: int, half_life_days: int, table: Sequence[int]) -> int:
    whole = days // half_life_days
    if whole >= 20:
        return 0
    idx = (256 * (days % half_life_days)) // half_life_days
    return ((v * table[idx]) // S) >> whole


def keyed_stream_trace(table: Sequence[int]) -> List[int]:
    """Independent scalar 64-event keyed replay (seed 183, anchor 375000)."""
    seed = 183
    v = 375000
    trace: List[int] = []
    for idx in range(64):
        seed = (48271 * seed) % 2147483647
        g = 1 + (seed % 1_000_000)
        d = seed % 366
        h_days = 365
        op = idx % 4
        if op == 0:
            v = v + (g * S * (S - v)) // (S * S)
        elif op == 1:
            v = v - (g * v) // S
        elif op == 2:
            r = (seed % 2_000_001) - S
            if r >= 0:
                v = v + (g * r * (S - v)) // (S * S)
            else:
                v = v - (g * (-r) * v) // (S * S)
        else:
            v = int_decay(v, d, h_days, table)
        trace.append(v)
    return trace


def to_ppm_matrix(w: Sequence[Sequence[Fraction]]) -> List[List[int]]:
    return [[int(v * S) for v in row] for row in w]


def to_ppm_vec(v: Sequence[Fraction]) -> List[int]:
    return [int(x * S) for x in v]


# ---------------------------------------------------------------------------
# Verification Checks (REF-doc, REF-rational, REF-integer, REF-policy)
# ---------------------------------------------------------------------------

def check_common_rows(doc_label: str, rows: Dict[str, Tuple[str, str, str]], table: List[int]) -> Dict[str, object]:
    out: Dict[str, object] = {}

    # --- SD-1 ---
    _, inp1, exp1 = rows["SD-1"]
    w1_f = parse_matrix_frac("SD-1", f"{doc_label}:W", inp1)
    lam1_f = list(parse_frac_tuple("SD-1", f"{doc_label}:lambda", r"diag\(W\)\s*=\s*\(([^)]+)\)", inp1))
    u1_f = list(parse_frac_tuple("SD-1", f"{doc_label}:u", r"u\s*=\s*\(([^)]+)\)", inp1))
    expect_eq("SD-1", f"{doc_label}:coupling", lam1_f, [1 - w1_f[i][i] for i in range(len(w1_f))])

    exp1_fracs = list(parse_frac_tuple("SD-1", f"{doc_label}:x*_frac", r"x\*\s*=\s*\(([^)]+)\)", exp1))
    exp1_dec = parse_str_tuple("SD-1", f"{doc_label}:x*_dec", r"x\*\s*=\s*\([^)]+\)\s*=\s*\(([^)]+)\)", exp1)
    exp1_int = list(parse_int_tuple("SD-1", f"{doc_label}:int_settle", r"integer settle\s*\(([^)]+)\)", exp1))
    m1_st = req_match("SD-1", f"{doc_label}:status", r"`(Converged|CapReached)`", exp1)
    m1_ru = req_match("SD-1", f"{doc_label}:rounds_u", r"in\s+(\d+)\s+rounds\s+from\s+u", exp1)
    m1_r0 = req_match("SD-1", f"{doc_label}:rounds_0", r"and\s+(\d+)\s+from\s+\(0,\s*0\)", exp1)
    m1_ev = req_match("SD-1", f"{doc_label}:evals", r"\((\d+)\s+and\s+(\d+)\s+step evaluations\)", exp1)

    x1_star = exact_solve(w1_f, lam1_f, u1_f)
    expect_eq("SD-1", f"{doc_label}:exact", x1_star, exp1_fracs)
    expect_eq("SD-1", f"{doc_label}:exact_6dp", tuple(fmt_frac(v, 6) for v in x1_star), exp1_dec)

    w1_i, lam1_i, u1_i = to_ppm_matrix(w1_f), to_ppm_vec(lam1_f), to_ppm_vec(u1_f)
    s1_u = int_settle(w1_i, lam1_i, u1_i, u1_i, 64)
    s1_0 = int_settle(w1_i, lam1_i, u1_i, [0, 0], 64)
    expect_eq("SD-1", f"{doc_label}:settle_u_x", s1_u[0], exp1_int)
    expect_eq("SD-1", f"{doc_label}:settle_u_rounds", s1_u[1], int(m1_ru.group(1)))
    expect_eq("SD-1", f"{doc_label}:settle_u_status", s1_u[2], m1_st.group(1))
    expect_eq("SD-1", f"{doc_label}:settle_u_evals", s1_u[1] + 1, int(m1_ev.group(1)))
    expect_eq("SD-1", f"{doc_label}:settle_0_x", s1_0[0], exp1_int)
    expect_eq("SD-1", f"{doc_label}:settle_0_rounds", s1_0[1], int(m1_r0.group(1)))
    expect_eq("SD-1", f"{doc_label}:settle_0_status", s1_0[2], m1_st.group(1))
    expect_eq("SD-1", f"{doc_label}:settle_0_evals", s1_0[1] + 1, int(m1_ev.group(2)))
    out["SD-1"] = {"w": w1_i, "lam": lam1_i, "u": u1_i, "x_star": x1_star, "settle_u": s1_u, "settle_0": s1_0}

    # --- SD-2 ---
    _, inp2, exp2 = rows["SD-2"]
    p2_f = list(parse_frac_tuple("SD-2", f"{doc_label}:p", r"p\s*=\s*\(([^)]+)\)", inp2))
    m2_sig = req_match("SD-2", f"{doc_label}:sigma", r"σ\s*=\s*([0-9]+/[0-9]+)\s*=\s*([0-9]+\.[0-9]+)", exp2)
    m2_anc = req_match("SD-2", f"{doc_label}:anchors_sigma", r"anchors alone would give\s*([0-9]+\.[0-9]+)", exp2)

    sig2_exact = sum(p * x for p, x in zip(p2_f, x1_star))
    anc2_exact = sum(p * u for p, u in zip(p2_f, u1_f))
    expect_eq("SD-2", f"{doc_label}:sigma_frac", sig2_exact, parse_frac_num(m2_sig.group(1)))
    expect_eq("SD-2", f"{doc_label}:sigma_6dp", fmt_frac(sig2_exact, 6), m2_sig.group(2))
    expect_eq("SD-2", f"{doc_label}:anchors_2dp", fmt_frac(anc2_exact, 2), m2_anc.group(1))
    p2_i = to_ppm_vec(p2_f)
    expect_eq("SD-2", f"{doc_label}:int_anchors", int_weighted(p2_i, u1_i), 660000)
    expect_eq("SD-2", f"{doc_label}:int_settled", int_weighted(p2_i, s1_u[0]), 555695)

    # --- SD-3 ---
    _, inp3, exp3 = rows["SD-3"]
    w3_f = parse_matrix_frac("SD-3", f"{doc_label}:W", inp3)
    lam3_f = [1 - w3_f[i][i] for i in range(len(w3_f))]
    u3_f = list(parse_frac_tuple("SD-3", f"{doc_label}:u", r"u\s*=\s*\(([^)]+)\)", inp3))
    p3_f = list(parse_frac_tuple("SD-3", f"{doc_label}:p", r"p\s*=\s*\(([^)]+)\)", inp3))

    exp3_fracs = list(parse_frac_tuple("SD-3", f"{doc_label}:x*_frac", r"x\*\s*=\s*\(([^)]+)\)", exp3))
    exp3_dec = parse_str_tuple("SD-3", f"{doc_label}:x*_dec", r"x\*\s*=\s*\([^)]+\)\s*=\s*\(([^)]+)\)", exp3)
    m3_sig = req_match("SD-3", f"{doc_label}:sigma", r"σ\s*=\s*([0-9]+\.[0-9]+)\s*\(integer\s+(\d+)\)", exp3)
    m3_anc = req_match("SD-3", f"{doc_label}:anchors_mean", r"weighted mean is\s*([0-9]+\.[0-9]+)", exp3)
    m3_u = req_match("SD-3", f"{doc_label}:settle_u", r"Integer settle from u:\s*\(([^)]+)\),\s*`(Converged|CapReached)`,\s*(\d+)\s+rounds", exp3)
    m3_0 = req_match("SD-3", f"{doc_label}:settle_0", r"From \(0,\s*0,\s*0\).*?\(([^)]+)\),\s*`(Converged|CapReached)`,\s*(\d+)\s+rounds", exp3)

    x3_star = exact_solve(w3_f, lam3_f, u3_f)
    expect_eq("SD-3", f"{doc_label}:exact", x3_star, exp3_fracs)
    expect_eq("SD-3", f"{doc_label}:exact_6dp", tuple(fmt_frac(v, 6) for v in x3_star), exp3_dec)
    sig3_exact = sum(p * x for p, x in zip(p3_f, x3_star))
    anc3_exact = sum(p * u for p, u in zip(p3_f, u3_f))
    expect_eq("SD-3", f"{doc_label}:sigma_6dp", fmt_frac(sig3_exact, 6), m3_sig.group(1))
    expect_eq("SD-3", f"{doc_label}:anchors_2dp", fmt_frac(anc3_exact, 2), m3_anc.group(1))

    w3_i, lam3_i, u3_i, p3_i = to_ppm_matrix(w3_f), to_ppm_vec(lam3_f), to_ppm_vec(u3_f), to_ppm_vec(p3_f)
    s3_u = int_settle(w3_i, lam3_i, u3_i, u3_i, 64)
    s3_0 = int_settle(w3_i, lam3_i, u3_i, [0, 0, 0], 64)
    expect_eq("SD-3", f"{doc_label}:settle_u_x", s3_u[0], [int(t.strip()) for t in m3_u.group(1).split(",")])
    expect_eq("SD-3", f"{doc_label}:settle_u_status", s3_u[2], m3_u.group(2))
    expect_eq("SD-3", f"{doc_label}:settle_u_rounds", s3_u[1], int(m3_u.group(3)))
    expect_eq("SD-3", f"{doc_label}:settle_0_x", s3_0[0], [int(t.strip()) for t in m3_0.group(1).split(",")])
    expect_eq("SD-3", f"{doc_label}:settle_0_status", s3_0[2], m3_0.group(2))
    expect_eq("SD-3", f"{doc_label}:settle_0_rounds", s3_0[1], int(m3_0.group(3)))
    expect_eq("SD-3", f"{doc_label}:sigma_int_u", int_weighted(p3_i, s3_u[0]), int(m3_sig.group(2)))
    expect_eq("SD-3", f"{doc_label}:sigma_int_0", int_weighted(p3_i, s3_0[0]), 477213)
    expect_true("SD-3", f"{doc_label}:below_threshold", int_weighted(p3_i, s3_u[0]) < 500000 and int_weighted(p3_i, u3_i) > 500000, "threshold crossing failed")
    out["SD-3"] = {"w": w3_i, "lam": lam3_i, "u": u3_i, "p": p3_i, "x_star": x3_star, "settle_u": s3_u, "settle_0": s3_0}

    # --- SD-4 ---
    _, inp4, exp4 = rows["SD-4"]
    x4_0_f = list(parse_frac_tuple("SD-4", f"{doc_label}:x0", r"x\(0\)\s*=\s*\(([^)]+)\)", inp4))
    m4_c = req_match("SD-4", f"{doc_label}:consensus", r"consensus\s+([0-9]+/[0-9]+)\s*=\s*([0-9]+\.[0-9]+)", exp4)
    exp4_eig = list(parse_frac_tuple("SD-4", f"{doc_label}:eig", r"left eigenvector\s*\(([^)]+)\)", exp4))

    eig4 = stationary_2x2(w1_f)
    expect_eq("SD-4", f"{doc_label}:eig_val", eig4, exp4_eig)
    cons4 = sum(a * b for a, b in zip(eig4, x4_0_f))
    expect_eq("SD-4", f"{doc_label}:consensus_frac", cons4, parse_frac_num(m4_c.group(1)))
    expect_eq("SD-4", f"{doc_label}:consensus_6dp", fmt_frac(cons4, 6), m4_c.group(2))
    deg4_step1 = int_step(w1_i, [S, S], u1_i, to_ppm_vec(x4_0_f))
    expect_eq("SD-4", f"{doc_label}:degroot_step1", deg4_step1, [580000, 260000])
    deg4_settle = int_settle(w1_i, [S, S], u1_i, to_ppm_vec(x4_0_f), 64)
    expect_eq("SD-4", f"{doc_label}:degroot_settle", deg4_settle, ([366662, 366662], 16, "Converged"))

    # --- SD-5 ---
    _, inp5, exp5 = rows["SD-5"]
    req_match("SD-5", f"{doc_label}:w_unit", r"W\s*=\s*\[1\]", inp5)
    req_match("SD-5", f"{doc_label}:lam_zero", r"λ\s*=\s*0", inp5)
    req_match("SD-5", f"{doc_label}:identity", r"x\s*≡\s*u", exp5)
    for u_val in (0, 375000, S):
        expect_eq("SD-5", f"{doc_label}:step_{u_val}", int_step([[S]], [0], [u_val], [123456]), [u_val])
        expect_eq("SD-5", f"{doc_label}:settle_from_u_{u_val}", int_settle([[S]], [0], [u_val], [u_val], 64), ([u_val], 0, "Converged"))
        other = 123456 if u_val != 123456 else 654321
        expect_eq("SD-5", f"{doc_label}:settle_from_other_{u_val}", int_settle([[S]], [0], [u_val], [other], 64), ([u_val], 1, "Converged"))

    # --- SD-8 ---
    _, inp8, exp8 = rows["SD-8"]
    m8_h = req_match("SD-8", f"{doc_label}:H", r"H\s*=\s*100\s*y\s*\(([\d,]+)\s*d\)", inp8)
    h100 = int(m8_h.group(1).replace(",", ""))
    m8_100 = req_match("SD-8", f"{doc_label}:100y", r"([\d,]+)\s+after\s+100\s*y\s+exactly", exp8)
    m8_50 = req_match("SD-8", f"{doc_label}:50y", r"([\d,]+)\s+after\s+50\s*y\s*\(continuous\s+([\d,]+)\)", exp8)
    m8_200k = req_match("SD-8", f"{doc_label}:below_200k", r"first below 200,000 on day\s+([\d,]+)\s*=\s*([0-9]+\.[0-9]+)\s*y\s*\(continuous\s+([0-9]+\.[0-9]+)\)", exp8)
    m8_19 = req_match("SD-8", f"{doc_label}:shift19", r"19·Hd,\s*Hd\)\s*=\s*(\d+)", exp8)
    m8_20 = req_match("SD-8", f"{doc_label}:shift20", r"20·Hd,\s*Hd\)\s*=\s*(\d+)", exp8)
    m8_long = req_match("SD-8", f"{doc_label}:long_gap", r"Hd\s*=\s*([\d,]+)\),\s*Δd\s*=\s*([\d,]+).*?q\s*=\s*([\d,]+),\s*⌊q/256⌋\s*=\s*(\d+)\s*→\s*(\d+)", exp8)

    expect_eq("SD-8", f"{doc_label}:d_100y", int_decay(S, h100, h100, table), int(m8_100.group(1).replace(",", "")))
    expect_eq("SD-8", f"{doc_label}:d_50y_18262", int_decay(S, 18262, h100, table), int(m8_50.group(1).replace(",", "")))
    expect_eq("SD-8", f"{doc_label}:d_50y_18263", int_decay(S, 18263, h100, table), 707107)
    getcontext().prec = 60
    cont_50 = int((Decimal(S) * (Decimal(2) ** Decimal("-0.5"))).quantize(Decimal("1")))
    expect_eq("SD-8", f"{doc_label}:cont_50y", cont_50, int(m8_50.group(2).replace(",", "")))

    # Search first threshold crossing below 200,000
    lo, hi = 0, 100000
    while lo < hi:
        mid = (lo + hi) // 2
        if int_decay(S, mid, h100, table) < 200000:
            hi = mid
        else:
            lo = mid + 1
    expect_eq("SD-8", f"{doc_label}:first_below_200k_day", lo, int(m8_200k.group(1).replace(",", "")))
    expect_eq("SD-8", f"{doc_label}:day_84892", int_decay(S, 84892, h100, table), 200224)
    expect_eq("SD-8", f"{doc_label}:day_84893", int_decay(S, 84893, h100, table), 199682)
    yr_table = (Decimal(lo) / Decimal("365.25")).quantize(Decimal("0.01"))
    expect_eq("SD-8", f"{doc_label}:first_below_200k_yr", str(yr_table), m8_200k.group(2))
    cont_yr = (Decimal(100) * (Decimal(5).ln() / Decimal(2).ln())).quantize(Decimal("0.01"))
    expect_eq("SD-8", f"{doc_label}:cont_below_200k_yr", str(cont_yr), m8_200k.group(3))

    expect_eq("SD-8", f"{doc_label}:clamp_19", int_decay(S, 19 * h100, h100, table), int(m8_19.group(1)))
    expect_eq("SD-8", f"{doc_label}:clamp_20", int_decay(S, 20 * h100, h100, table), int(m8_20.group(1)))
    h10 = int(m8_long.group(1).replace(",", ""))
    dd_long = int(m8_long.group(2).replace(",", ""))
    q_long = (256 * dd_long) // h10
    expect_eq("SD-8", f"{doc_label}:long_q", q_long, int(m8_long.group(3).replace(",", "")))
    expect_eq("SD-8", f"{doc_label}:long_shift", q_long // 256, int(m8_long.group(4)))
    expect_eq("SD-8", f"{doc_label}:long_val", int_decay(S, dd_long, h10, table), int(m8_long.group(5)))

    # --- SD-10 ---
    _, inp10, exp10 = rows["SD-10"]
    m10_g = req_match("SD-10", f"{doc_label}:g", r"g\s+([0-9]+\.[0-9]+)", inp10)
    r10_f = list(parse_frac_tuple("SD-10", f"{doc_label}:r", r"r\s*=\s*\(([^)]+)\)", inp10))
    p10_f = list(parse_frac_tuple("SD-10", f"{doc_label}:p", r"p\s*=\s*\(([^)]+)\)", inp10))
    g10_f = parse_frac_num(m10_g.group(1))
    v0_10 = Fraction(1, 2)

    exp10_anc = list(parse_frac_tuple("SD-10", f"{doc_label}:anchors", r"anchors\s*\(([^)]+)\)", exp10))
    m10_sp0 = req_match("SD-10", f"{doc_label}:spread0", r"spread\s+0\s*→\s*([0-9]+\.[0-9]+)", exp10)
    m10_all = req_match("SD-10", f"{doc_label}:all_to_all", r"all-to-all.*?settles\s*\(([^)]+)\),\s*spread\s+([0-9]+\.[0-9]+),\s*σ\s+([0-9]+\.[0-9]+)", exp10)
    m10_cut = req_match("SD-10", f"{doc_label}:cut", r"cut,\s*W\s*=\s*(\[\[.*?\]\]):\s*\(([^)]+)\),\s*spread\s+([0-9]+\.[0-9]+),\s*σ\s+([0-9]+\.[0-9]+)", exp10)
    m10_deg = req_match("SD-10", f"{doc_label}:degroot", r"consensus\s+([0-9]+\.[0-9]+)", exp10)

    u10_f = [
        v0_10 + g10_f * rv * (1 - v0_10) if rv >= 0 else v0_10 - g10_f * (-rv) * v0_10
        for rv in r10_f
    ]
    expect_eq("SD-10", f"{doc_label}:anchors_val", u10_f, exp10_anc)
    expect_eq("SD-10", f"{doc_label}:anchors_spread", max(u10_f) - min(u10_f), parse_frac_num(m10_sp0.group(1)))

    # Prose-pinned symmetric all-to-all matrix (indicated by "[[0.6, 0.2, 0.2], ...]")
    w10_all_f = [
        [Fraction(3, 5), Fraction(1, 5), Fraction(1, 5)],
        [Fraction(1, 5), Fraction(3, 5), Fraction(1, 5)],
        [Fraction(1, 5), Fraction(1, 5), Fraction(3, 5)],
    ]
    lam10_all_f = [1 - w10_all_f[i][i] for i in range(3)]
    x10_all = exact_solve(w10_all_f, lam10_all_f, u10_f)
    sig10_all = sum(p * x for p, x in zip(p10_f, x10_all))
    expect_eq("SD-10", f"{doc_label}:all_x_4dp", tuple(fmt_frac(v, 4) for v in x10_all), tuple(s.strip() for s in m10_all.group(1).split(",")))
    expect_eq("SD-10", f"{doc_label}:all_spread_2dp", fmt_frac(max(x10_all) - min(x10_all), 2), m10_all.group(2))
    expect_eq("SD-10", f"{doc_label}:all_sigma_4dp", fmt_frac(sig10_all, 4), m10_all.group(3))
    expect_eq("SD-10", f"{doc_label}:all_sigma_6dp", fmt_frac(sig10_all, 6), "0.595238")

    w10_cut_f = parse_matrix_frac("SD-10", f"{doc_label}:W_cut", m10_cut.group(1))
    lam10_cut_f = [1 - w10_cut_f[i][i] for i in range(3)]
    x10_cut = exact_solve(w10_cut_f, lam10_cut_f, u10_f)
    sig10_cut = sum(p * x for p, x in zip(p10_f, x10_cut))
    expect_eq("SD-10", f"{doc_label}:cut_x_4dp", tuple(fmt_frac(v, 4) for v in x10_cut), tuple(s.strip() for s in m10_cut.group(2).split(",")))
    expect_eq("SD-10", f"{doc_label}:cut_spread_4dp", fmt_frac(max(x10_cut) - min(x10_cut), 4), m10_cut.group(3))
    expect_eq("SD-10", f"{doc_label}:cut_sigma_4dp", fmt_frac(sig10_cut, 4), m10_cut.group(4))
    expect_eq("SD-10", f"{doc_label}:cut_sigma_6dp", fmt_frac(sig10_cut, 6), "0.601602")

    # DeGroot no-anchor control: doubly stochastic W_all has uniform stationary distribution (1/3,1/3,1/3)
    deg10_exact = sum(u10_f) / 3
    expect_eq("SD-10", f"{doc_label}:degroot_4dp", fmt_frac(deg10_exact, 4), m10_deg.group(1))

    # Integer SD-10 checks
    u10_i = [int_gain(500000, int(g10_f * S), int(rv * S)) for rv in r10_f]
    expect_eq("SD-10", f"{doc_label}:int_anchors", u10_i, [820000, 580000, 260000])
    s10_all = int_settle(to_ppm_matrix(w10_all_f), to_ppm_vec(lam10_all_f), u10_i, u10_i, 64)
    expect_eq("SD-10", f"{doc_label}:int_all", s10_all, ([743809, 572380, 343808], 7, "Converged"))
    expect_eq("SD-10", f"{doc_label}:int_all_sigma", int_weighted(to_ppm_vec(p10_f), s10_all[0]), 595237)
    s10_cut = int_settle(to_ppm_matrix(w10_cut_f), to_ppm_vec(lam10_cut_f), u10_i, u10_i, 64)
    expect_eq("SD-10", f"{doc_label}:int_cut", s10_cut, ([768008, 573043, 325903], 9, "Converged"))
    expect_eq("SD-10", f"{doc_label}:int_cut_sigma", int_weighted(to_ppm_vec(p10_f), s10_cut[0]), 601601)

    # --- SD-11 ---
    _, inp11, exp11 = rows["SD-11"]
    u11_base_f = list(parse_frac_tuple("SD-11", f"{doc_label}:u_base", r"anchors\s*\(([^)]+)\)", inp11))
    w11_base_f = parse_matrix_frac("SD-11", f"{doc_label}:W_B", inp11)
    m11_ext = req_match("SD-11", f"{doc_label}:W_ext", r"`withSources`\s+gives\s+(\[\[.*?\]\]),\s*u\s*=\s*x₀\s*=\s*\(([^)]+)\)", inp11)
    w11_ext_f = parse_matrix_frac("SD-11", f"{doc_label}:W_ext_mat", m11_ext.group(1))
    u11_ext_f = [parse_frac_num(t) for t in m11_ext.group(2).split(",")]

    exp11_wo = parse_str_tuple("SD-11", f"{doc_label}:without", r"without:\s*\(([^)]+)\)", exp11)
    exp11_cap = parse_str_tuple("SD-11", f"{doc_label}:with_cap", r"with the account at the cap:\s*\(([^)]+)\)", exp11)
    m11_int = req_match("SD-11", f"{doc_label}:int_settle", r"integer settle from u\s*\(([^)]+)\),\s*`(Converged|CapReached)`,\s*(\d+)\s+rounds", exp11)
    exp11_cf = parse_str_tuple("SD-11", f"{doc_label}:counterfactual_0.2", r"exact result\s*\(([^)]+)\)\)\s+is refused with `Err`", exp11)

    lam11_base_f = [1 - w11_base_f[i][i] for i in range(2)]
    x11_wo = exact_solve(w11_base_f, lam11_base_f, u11_base_f)
    expect_eq("SD-11", f"{doc_label}:without_6dp", tuple(fmt_frac(v, 6) for v in x11_wo), exp11_wo)

    lam11_ext_f = [1 - w11_ext_f[i][i] for i in range(3)]
    x11_cap = exact_solve(w11_ext_f, lam11_ext_f, u11_ext_f)
    expect_eq("SD-11", f"{doc_label}:cap_exact_frac", x11_cap, [Fraction(234, 785), Fraction(444, 785), Fraction(9, 10)])
    expect_eq("SD-11", f"{doc_label}:cap_6dp", tuple(fmt_frac(v, 6) for v in x11_cap[:2]), exp11_cap)

    # Counterfactual 0.2 without cap filter
    w11_cf_f = [
        [Fraction(3, 5), Fraction(1, 5), Fraction(1, 5)],
        [Fraction(3, 10), Fraction(7, 10), Fraction(0)],
        [Fraction(0), Fraction(0), Fraction(1)],
    ]
    x11_cf = exact_solve(w11_cf_f, [1 - w11_cf_f[i][i] for i in range(3)], u11_ext_f)
    expect_eq("SD-11", f"{doc_label}:counterfactual_6dp", tuple(fmt_frac(v, 6) for v in x11_cf[:2]), exp11_cf)

    # Integer withSources + refusal
    w11_b_i, lam11_b_i, u11_b_i = to_ppm_matrix(w11_base_f), to_ppm_vec(lam11_base_f), to_ppm_vec(u11_base_f)
    s11_wo_i = int_settle(w11_b_i, lam11_b_i, u11_b_i, u11_b_i, 64)
    expect_eq("SD-11", f"{doc_label}:int_without", s11_wo_i, ([276450, 563139], 11, "Converged"))
    sourced11 = with_sources(w11_b_i, lam11_b_i, u11_b_i, u11_b_i, [900000], [[120000], [0]], 300000)
    expect_true("SD-11", f"{doc_label}:with_sources_ok", sourced11 is not None, "with_sources unexpectedly refused cap=120000")
    assert sourced11 is not None
    w11_i, lam11_i, u11_i, x11_i = sourced11
    expect_eq("SD-11", f"{doc_label}:with_sources_W", w11_i, to_ppm_matrix(w11_ext_f))
    expect_eq("SD-11", f"{doc_label}:with_sources_lam", lam11_i, [400000, 300000, 0])
    expect_eq("SD-11", f"{doc_label}:with_sources_u", u11_i, [200000, 600000, 900000])
    expect_eq("SD-11", f"{doc_label}:with_sources_x", x11_i, [200000, 600000, 900000])
    s11_i = int_settle(w11_i, lam11_i, u11_i, x11_i, 64)
    expect_eq("SD-11", f"{doc_label}:int_cap_x", s11_i[0], [int(t.strip()) for t in m11_int.group(1).split(",")])
    expect_eq("SD-11", f"{doc_label}:int_cap_status", s11_i[2], m11_int.group(2))
    expect_eq("SD-11", f"{doc_label}:int_cap_rounds", s11_i[1], int(m11_int.group(3)))
    expect_true("SD-11", f"{doc_label}:refuse_200000", with_sources(w11_b_i, lam11_b_i, u11_b_i, u11_b_i, [900000], [[200000], [0]], 300000) is None, "expected Err for 200000")
    expect_true("SD-11", f"{doc_label}:refuse_120001", with_sources(w11_b_i, lam11_b_i, u11_b_i, u11_b_i, [900000], [[120001], [0]], 300000) is None, "expected Err for 120001")
    out["SD-11"] = {"w": w11_i, "lam": lam11_i, "u": u11_i, "x_star": x11_cap, "settle_u": s11_i}

    # --- SD-12 ---
    _, inp12, exp12 = rows["SD-12"]
    m12_u = req_match("SD-12", f"{doc_label}:u", r"anchors\s+([0-9]+\.[0-9]+)\s+and\s+([0-9]+\.[0-9]+)", inp12)
    u12_f = [parse_frac_num(m12_u.group(1)), parse_frac_num(m12_u.group(2))]
    w12_f = parse_matrix_frac("SD-12", f"{doc_label}:W", inp12)
    lam12_f = [1 - w12_f[i][i] for i in range(2)]
    exp12_fracs = list(parse_frac_tuple("SD-12", f"{doc_label}:x*_frac", r"^\(([^)]+)\)", exp12))
    exp12_dec = parse_str_tuple("SD-12", f"{doc_label}:x*_dec", r"=\s*\(([^)]+)\)", exp12)

    x12_star = exact_solve(w12_f, lam12_f, u12_f)
    expect_eq("SD-12", f"{doc_label}:exact", x12_star, exp12_fracs)
    expect_eq("SD-12", f"{doc_label}:exact_6dp", tuple(fmt_frac(v, 6) for v in x12_star), exp12_dec)
    s12_i = int_settle(to_ppm_matrix(w12_f), to_ppm_vec(lam12_f), to_ppm_vec(u12_f), to_ppm_vec(u12_f), 64)
    expect_eq("SD-12", f"{doc_label}:int_settle", s12_i, ([844736, 414911], 12, "Converged"))

    # --- SD-13 ---
    _, inp13, exp13 = rows["SD-13"]
    m13_d = req_match("SD-13", f"{doc_label}:distances", r"pairwise\s+([0-9,\s]+)\s*ly", inp13)
    dists13 = [int(t.strip()) for t in m13_d.group(1).split(",")]
    m13_rho = req_match("SD-13", f"{doc_label}:rho", r"ρ\s*=\s*([0-9]+\.[0-9]+)", inp13)
    rho13 = parse_frac_num(m13_rho.group(1))
    m13_c = req_match("SD-13", f"{doc_label}:council_2D", r"2D\s*=\s*(\d+)\s*y", exp13)
    m13_k = req_match("SD-13", f"{doc_label}:rounds_1pct", r"(\d+)\s+rounds\s+to\s+1\s*%\s*\([^=]+=\s*([0-9]+\.[0-9]+)\)", exp13)
    m13_tot = req_match("SD-13", f"{doc_label}:total_y", r"about\s+(\d+)\s*y", exp13)

    c_interval, k_rounds, rho_pow, total_y = council_metrics(dists13, rho13, Fraction(1, 100))
    expect_eq("SD-13", f"{doc_label}:council_interval", c_interval, int(m13_c.group(1)))
    expect_eq("SD-13", f"{doc_label}:rounds", k_rounds, int(m13_k.group(1)))
    expect_eq("SD-13", f"{doc_label}:rho_pow_4dp", fmt_frac(rho_pow, 4), m13_k.group(2))
    expect_eq("SD-13", f"{doc_label}:total_years", total_y, int(m13_tot.group(1)))

    # --- SD-13b ---
    _, inp13b, exp13b = rows["SD-13b"]
    u13b_f = list(parse_frac_tuple("SD-13b", f"{doc_label}:u", r"anchors\s*\(([^)]+)\)", inp13b))
    w13b_f = parse_matrix_frac("SD-13b", f"{doc_label}:W", inp13b)
    lam13b_f = [1 - w13b_f[i][i] for i in range(3)]
    exp13b_dec = parse_str_tuple("SD-13b", f"{doc_label}:x*_dec", r"^\(([^)]+)\)", exp13b)

    x13b_star = exact_solve(w13b_f, lam13b_f, u13b_f)
    expect_eq("SD-13b", f"{doc_label}:exact_6dp", tuple(fmt_frac(v, 6) for v in x13b_star), exp13b_dec)
    s13b_i = int_settle(to_ppm_matrix(w13b_f), to_ppm_vec(lam13b_f), to_ppm_vec(u13b_f), to_ppm_vec(u13b_f), 64)
    expect_eq("SD-13b", f"{doc_label}:int_settle", s13b_i, ([813534, 538649, 627432], 12, "Converged"))

    # --- SD-17 ---
    _, inp17, exp17 = rows["SD-17"]
    w17_f = parse_matrix_frac("SD-17", f"{doc_label}:W", inp17)
    lam17_i = list(parse_int_tuple("SD-17", f"{doc_label}:lam", r"λ\s*=\s*\(([^)]+)\)", inp17))
    u17_i = list(parse_int_tuple("SD-17", f"{doc_label}:u", r"u\s*=\s*\(([^)]+)\)", inp17))
    x17_0_i = list(parse_int_tuple("SD-17", f"{doc_label}:x0", r"x₀\s*=\s*\(([^)]+)\)", inp17))

    m17_alt = req_match("SD-17", f"{doc_label}:alternates", r"alternates\s*\(([^)]+)\)\s*↔\s*\(([^)]+)\)", exp17)
    m17_set = req_match("SD-17", f"{doc_label}:settle64", r"settle\(cap 64\)` returns x\s*=\s*\(([^)]+)\).*?rounds\s+(\d+),\s*`(Converged|CapReached)`", exp17)
    m17_xs = req_match("SD-17", f"{doc_label}:x*_ppm", r"x\*\s*=\s*\(([^)]+)\)", exp17)
    m17_ctrl = req_match("SD-17", f"{doc_label}:control", r"Control:.*?`(Converged|CapReached)`\s+in\s+(\d+)\s+rounds\s+at\s*\(([^)]+)\)", exp17)

    w17_i = to_ppm_matrix(w17_f)
    lam17_f = [Fraction(v, S) for v in lam17_i]
    u17_f = [Fraction(v, S) for v in u17_i]
    x17_star = exact_solve(w17_f, lam17_f, u17_f)
    expect_eq("SD-17", f"{doc_label}:x*_exact", x17_star, [Fraction(1750003, 3500000), Fraction(1750003, 3500000), Fraction(500003, 1000000)])
    exp17_xs_strs = tuple(t.strip() for t in m17_xs.group(1).split(","))
    expect_eq("SD-17", f"{doc_label}:x*_ppm_fmt", (fmt_frac(x17_star[0] * S, 3), fmt_frac(x17_star[1] * S, 3), str(int(x17_star[2] * S))), exp17_xs_strs)

    p1_exp = [int(t.strip()) for t in m17_alt.group(1).split(",")]
    p0_exp = [int(t.strip()) for t in m17_alt.group(2).split(",")]
    y1 = int_step(w17_i, lam17_i, u17_i, x17_0_i)
    y2 = int_step(w17_i, lam17_i, u17_i, y1)
    expect_eq("SD-17", f"{doc_label}:step1", y1, p1_exp)
    expect_eq("SD-17", f"{doc_label}:step2", y2, p0_exp)
    s17_64 = int_settle(w17_i, lam17_i, u17_i, x17_0_i, 64)
    s17_63 = int_settle(w17_i, lam17_i, u17_i, x17_0_i, 63)
    expect_eq("SD-17", f"{doc_label}:settle64_x", s17_64[0], [int(t.strip()) for t in m17_set.group(1).split(",")])
    expect_eq("SD-17", f"{doc_label}:settle64_rounds", s17_64[1], int(m17_set.group(2)))
    expect_eq("SD-17", f"{doc_label}:settle64_status", s17_64[2], m17_set.group(3))
    expect_eq("SD-17", f"{doc_label}:settle63", s17_63, (p1_exp, 63, "CapReached"))
    s17_ctrl = int_settle(w17_i, lam17_i, u17_i, u17_i, 64)
    expect_eq("SD-17", f"{doc_label}:ctrl_status", s17_ctrl[2], m17_ctrl.group(1))
    expect_eq("SD-17", f"{doc_label}:ctrl_rounds", s17_ctrl[1], int(m17_ctrl.group(2)))
    expect_eq("SD-17", f"{doc_label}:ctrl_x", s17_ctrl[0], [int(t.strip()) for t in m17_ctrl.group(3).split(",")])
    out["SD-17"] = {"w": w17_i, "lam": lam17_i, "u": u17_i, "x0": x17_0_i, "x1": y1, "x_star": x17_star}

    # --- SD-6 / SD-7 doc fields ---
    _, inp6, exp6 = rows["SD-6"]
    req_match("SD-6", f"{doc_label}:lam_max", r"λ_max\s*=\s*0\.8", inp6)
    req_match("SD-6", f"{doc_label}:loss", r"1\.8\s*ppm", inp6)
    req_match("SD-6", f"{doc_label}:interval", r"\(x\*_i\s*−\s*9,\s*x\*_i\]", exp6)

    _, inp7, exp7 = rows["SD-7"]
    req_match("SD-7", f"{doc_label}:cap64", r"cap\s+64", inp7)
    m7_tail = req_match("SD-7", f"{doc_label}:tail", r"0\.8⁶⁴\s*·\s*10⁶\s*=\s*([0-9]+\.[0-9]+)\s*ppm", exp7)
    tail7 = (Fraction(4, 5) ** 64) * S
    expect_eq("SD-7", f"{doc_label}:tail_2dp", fmt_frac(tail7, 2), m7_tail.group(1))
    req_match("SD-7", f"{doc_label}:interval", r"\(x\*_i\s*−\s*9\.7,\s*x\*_i\s*\+\s*0\.7\)", exp7)

    return out


def check_split_additions(split_rows: Dict[str, Tuple[str, str, str]], common: Dict[str, object]) -> None:
    # --- SD-1 [C183] cap 10 / cap 11 regression ---
    _, _, exp1 = split_rows["SD-1"]
    m_caps = req_match(
        "SD-1",
        "split:c183_caps",
        r"cap\s*=\s*10\s*→\s*`(CapReached)`,\s*cap\s*=\s*11\s*→\s*`(Converged)`;\s*both return\s*\(([^)]+)\)\s+with\s+rounds\s*=\s*(\d+)",
        exp1,
    )
    sd1 = common["SD-1"]
    assert isinstance(sd1, dict)
    w1, lam1, u1 = sd1["w"], sd1["lam"], sd1["u"]
    exp_vec = [int(t.strip()) for t in m_caps.group(3).split(",")]
    exp_r = int(m_caps.group(4))
    s_cap10 = int_settle(w1, lam1, u1, u1, 10)
    s_cap11 = int_settle(w1, lam1, u1, u1, 11)
    expect_eq("SD-1", "split:cap10", s_cap10, (exp_vec, exp_r, m_caps.group(1)))
    expect_eq("SD-1", "split:cap11", s_cap11, (exp_vec, exp_r, m_caps.group(2)))
    # Additional cap boundary checks from sprint plan
    expect_eq("SD-1", "split:cap0", int_settle(w1, lam1, u1, u1, 0), (u1, 0, "CapReached"))
    expect_eq("SD-1", "split:cap1", int_settle(w1, lam1, u1, u1, 1), ([772000, 132000], 1, "CapReached"))
    expect_eq("SD-1", "split:cap9", int_settle(w1, lam1, u1, u1, 9), ([737975, 130380], 9, "CapReached"))

    # --- SD-18 ---
    _, _, exp18 = split_rows["SD-18"]
    m18_1 = req_match("SD-18", "split:gain_pos", r"gain\((\d+),\s*(\d+),\s*(\d+)\)\s*=\s*(\d+)\s*\(exact\s*([0-9.]+)\)", exp18)
    m18_2 = req_match("SD-18", "split:gain_neg", r"gain\((\d+),\s*(\d+),\s*[−-](\d+)\)\s*=\s*(\d+)\s*\(exact\s*([0-9.]+)", exp18)
    m18_3 = req_match("SD-18", "split:hit", r"hit\((\d+),\s*(\d+)\)\s*=\s*(\d+)\s*=\s*gain\(\1,\s*\2,\s*[−-]S\)", exp18)
    req_match("SD-18", "split:sat_gain", r"gain\(0,\s*S,\s*S\)\s*=\s*S", exp18)
    req_match("SD-18", "split:sat_hit", r"hit\(S,\s*S\)\s*=\s*0", exp18)

    v1, g1, r1, e1_i, e1_ex = int(m18_1.group(1)), int(m18_1.group(2)), int(m18_1.group(3)), int(m18_1.group(4)), m18_1.group(5)
    exact_g1 = Fraction(v1) + Fraction(g1 * r1 * (S - v1), S * S)
    expect_eq("SD-18", "split:gain_pos_exact", fmt_frac(exact_g1, 3), e1_ex)
    expect_eq("SD-18", "split:gain_pos_int", int_gain(v1, g1, r1), e1_i)

    v2, g2, r2_abs, e2_i, e2_ex = int(m18_2.group(1)), int(m18_2.group(2)), int(m18_2.group(3)), int(m18_2.group(4)), m18_2.group(5)
    exact_g2 = Fraction(v2) - Fraction(g2 * r2_abs * v2, S * S)
    expect_eq("SD-18", "split:gain_neg_exact", fmt_frac(exact_g2, 2), e2_ex)
    expect_eq("SD-18", "split:gain_neg_int", int_gain(v2, g2, -r2_abs), e2_i)

    v3, h3, e3_i = int(m18_3.group(1)), int(m18_3.group(2)), int(m18_3.group(3))
    expect_eq("SD-18", "split:hit_int", int_hit(v3, h3), e3_i)
    expect_eq("SD-18", "split:hit_equiv_gain", int_gain(v3, h3, -S), e3_i)
    expect_eq("SD-18", "split:gain_sat", int_gain(0, S, S), S)
    expect_eq("SD-18", "split:hit_sat", int_hit(S, S), 0)

    # --- SD-19 ---
    _, _, exp19 = split_rows["SD-19"]
    m19_1 = req_match("SD-19", "split:eq_three", r"rowStochastic\(\[\[1,\s*1,\s*1\]\]\)\s*=\s*\[\[([0-9,\s]+)\]\]", exp19)
    m19_2 = req_match("SD-19", "split:two_one", r"\[\[2,\s*1\]\]\s*→\s*\[\[([0-9,\s]+)\]\]", exp19)
    req_match("SD-19", "split:errs", r"\[\[0,\s*0\]\],\s*\[\[1,\s*[−-]1\]\]\s*and\s*\[\]\s*→\s*`Err`", exp19)
    m19_sim = req_match("SD-19", "split:sim_tie", r"w_ii\s*=\s*([\d,]+).*?→\s*\[([0-9,\s]+)\]", exp19)

    expect_eq("SD-19", "split:row_111", row_stochastic([[1, 1, 1]]), [[int(t.strip()) for t in m19_1.group(1).split(",")]])
    expect_eq("SD-19", "split:row_21", row_stochastic([[2, 1]]), [[int(t.strip()) for t in m19_2.group(1).split(",")]])
    expect_true("SD-19", "split:err_zero", row_stochastic([[0, 0]]) is None, "expected Err for [[0,0]]")
    expect_true("SD-19", "split:err_neg", row_stochastic([[1, -1]]) is None, "expected Err for [[1,-1]]")
    expect_true("SD-19", "split:err_empty", row_stochastic([]) is None, "expected Err for []")
    self_tie = int(m19_sim.group(1).replace(",", ""))
    kin_tie = [
        [S, 800000, 800000],
        [800000, S, 800000],
        [800000, 800000, S],
    ]
    sim_tie = similarity_weights(kin_tie, [500000, 500000, 500000], [self_tie, self_tie, self_tie], 600000)
    expect_eq("SD-19", "split:sim_tie_row0", sim_tie[0], [int(t.strip()) for t in m19_sim.group(2).split(",")])


def check_sd6_sd7_bounds(common: Dict[str, object], seed: int = 183, trials: int = 4000) -> Dict[str, object]:
    """Exact cross-product verification on documented cases + 4,000 deterministic seeded networks."""

    def check_fixed_or_cycle(row_id: str, label: str, x_int: Sequence[int], x_star: Sequence[Fraction]) -> Fraction:
        max_under = Fraction(0)
        for i, (xi, xs) in enumerate(zip(x_int, x_star)):
            a, b = xs.numerator, xs.denominator
            # Require 0 <= a*S - b*xi < 9*b
            diff_num = a * S - b * xi
            expect_true(row_id, f"{label}[{i}]", 0 <= diff_num < 9 * b, f"out of (x*-9, x*]: diff={Fraction(diff_num, b)}")
            err = Fraction(diff_num, b)
            if err > max_under:
                max_under = err
        return max_under

    def check_cap64_bound(row_id: str, label: str, x_int: Sequence[int], x_star: Sequence[Fraction]) -> Tuple[Fraction, Fraction]:
        min_diff = Fraction(0)
        max_diff = Fraction(0)
        for i, (xi, xs) in enumerate(zip(x_int, x_star)):
            a, b = xs.numerator, xs.denominator
            # Require -7*b < 10*(a*S - b*xi) < 97*b  (i.e. x*-9.7 < xi < x*+0.7)
            diff_num = a * S - b * xi
            expect_true(row_id, f"{label}[{i}]", -7 * b < 10 * diff_num < 97 * b, f"out of (x*-9.7, x*+0.7): diff={Fraction(diff_num, b)}")
            signed = Fraction(xi * b - a * S, b)  # xi - x*_ppm
            if signed < min_diff:
                min_diff = signed
            if signed > max_diff:
                max_diff = signed
        return min_diff, max_diff

    # Documented cases
    for key in ("SD-1", "SD-3", "SD-11"):
        rec = common[key]
        assert isinstance(rec, dict)
        check_fixed_or_cycle("SD-6", f"{key}_u", rec["settle_u"][0], rec["x_star"])
        if "settle_0" in rec:
            check_fixed_or_cycle("SD-6", f"{key}_0", rec["settle_0"][0], rec["x_star"])
        for start_name, x0 in [("u", rec["u"]), ("zero", [0] * len(rec["u"])), ("allS", [S] * len(rec["u"]))]:
            sx, r, _ = int_settle(rec["w"], rec["lam"], rec["u"], x0, 64)
            expect_true("SD-7", f"{key}_{start_name}_rounds", 0 <= r <= 64, f"rounds={r}")
            check_cap64_bound("SD-7", f"{key}_{start_name}", sx, rec["x_star"])

    rec17 = common["SD-17"]
    assert isinstance(rec17, dict)
    check_fixed_or_cycle("SD-6", "SD-17_phase0", rec17["x0"], rec17["x_star"])
    check_fixed_or_cycle("SD-6", "SD-17_phase1", rec17["x1"], rec17["x_star"])
    check_fixed_or_cycle("SD-6", "SD-17_ctrl", rec17["u"], rec17["x_star"])
    for start_name, x0 in [("x0", rec17["x0"]), ("u", rec17["u"]), ("zero", [0, 0, 0]), ("allS", [S, S, S])]:
        sx, r, _ = int_settle(rec17["w"], rec17["lam"], rec17["u"], x0, 64)
        expect_true("SD-7", f"SD-17_{start_name}_rounds", 0 <= r <= 64, f"rounds={r}")
        check_cap64_bound("SD-7", f"SD-17_{start_name}", sx, rec17["x_star"])

    # 4,000 deterministic seeded networks (seed=183)
    rng = random.Random(seed)
    worst_step_loss = Fraction(0)
    worst_repeat_under = Fraction(0)
    worst_cap64_under = Fraction(0)
    worst_cap64_over = Fraction(0)
    cap_reached_count = 0
    cycle_count = 0
    max_rounds = 0

    for t in range(trials):
        nf = rng.randint(1, 5)
        ns = rng.randint(0, 3)
        n = nf + ns
        w_i: List[List[int]] = []
        for i in range(nf):
            # lambda <= 0.8 => w_ii >= 200,000
            if n == 1:
                w_ii = S
            else:
                w_ii = rng.randint(200_000, S)
            budget = S - w_ii
            if budget == 0:
                row = [S if j == i else 0 for j in range(n)]
            else:
                # Choose off-diagonal weights respecting source cap <= 0.3*B (valid budget)
                in_world_budget = budget
                src_weights = [0] * ns
                if ns > 0:
                    max_src = (300_000 * budget) // S
                    src_total = rng.randint(0, max_src)
                    if src_total > 0:
                        raw_s = [rng.randint(1, 1000) for _ in range(ns)]
                        src_weights = apportion(raw_s, src_total)
                    in_world_budget = budget - sum(src_weights)
                if nf == 1:
                    row_world = [w_ii]
                    if in_world_budget > 0:
                        # No other in-world faction: keep self weight S - sum(src)
                        row_world = [S - sum(src_weights)]
                else:
                    raw_w = [0 if j == i else rng.randint(0, 1000) for j in range(nf)]
                    if sum(raw_w) == 0:
                        other = (i + 1) % nf
                        raw_w[other] = 1
                    elig = [j != i for j in range(nf)]
                    row_world = apportion(raw_w, in_world_budget, elig)
                    row_world[i] = w_ii
                row = row_world + src_weights
            w_i.append(row)
        for s_idx in range(ns):
            row = [0] * n
            row[nf + s_idx] = S
            w_i.append(row)

        lam_i = [S - w_i[i][i] for i in range(n)]
        u_i = [rng.randint(0, S) for _ in range(n)]
        x0_i = [rng.randint(0, S) for _ in range(n)]

        w_f = [[Fraction(c, S) for c in row] for row in w_i]
        lam_f = [Fraction(v, S) for v in lam_i]
        u_f = [Fraction(v, S) for v in u_i]
        x_star = exact_solve(w_f, lam_f, u_f)

        # Check 1-step loss against exact map F(x0)
        y1 = int_step(w_i, lam_i, u_i, x0_i)
        for i in range(n):
            exact_next_ppm = lam_f[i] * sum(w_f[i][j] * x0_i[j] for j in range(n)) + (1 - lam_f[i]) * u_i[i]
            loss = exact_next_ppm - y1[i]
            expect_true("SD-6", f"fuzz_{t}_step_loss[{i}]", Fraction(0) <= loss < Fraction(18, 10), f"loss={loss}")
            if loss > worst_step_loss:
                worst_step_loss = loss

        # Run settle(cap=64) and check SD-7 endpoint
        sx, rounds, status = int_settle(w_i, lam_i, u_i, x0_i, 64)
        if rounds > max_rounds:
            max_rounds = rounds
        if status == "CapReached":
            cap_reached_count += 1
        min_d, max_d = check_cap64_bound("SD-7", f"fuzz_{t}_cap64", sx, x_star)
        if -min_d > worst_cap64_under:
            worst_cap64_under = -min_d
        if max_d > worst_cap64_over:
            worst_cap64_over = max_d

        # Track repeat/cycle separately from settle algorithm
        seen: Dict[Tuple[int, ...], int] = {}
        cur = list(x0_i)
        for step_idx in range(256):
            key = tuple(cur)
            if key in seen:
                cycle_len = step_idx - seen[key]
                if cycle_len > 1:
                    cycle_count += 1
                # Verify every point on the fixed point / cycle satisfies SD-6
                pt = list(cur)
                for _ in range(cycle_len):
                    u_err = check_fixed_or_cycle("SD-6", f"fuzz_{t}_repeat", pt, x_star)
                    if u_err > worst_repeat_under:
                        worst_repeat_under = u_err
                    pt = int_step(w_i, lam_i, u_i, pt)
                break
            seen[key] = step_idx
            cur = int_step(w_i, lam_i, u_i, cur)

    return {
        "seed": seed,
        "trials": trials,
        "worst_step_loss": float(worst_step_loss),
        "worst_repeat_under": float(worst_repeat_under),
        "worst_cap64_under": float(worst_cap64_under),
        "worst_cap64_over": float(worst_cap64_over),
        "cap_reached_count": cap_reached_count,
        "cycle_count": cycle_count,
        "max_rounds": max_rounds,
    }


def check_half_life_table_certified(table: List[int]) -> None:
    expect_eq("SD-8", "table_len", len(table), 256)
    expect_eq("SD-8", "table_L0", table[0], 1_000_000)
    expect_eq("SD-8", "table_L255", table[255], 501_356)
    expect_eq("SD-8", "table_sum", sum(table), 184_915_081)
    expect_eq("SD-8", "table_wsum", sum((k + 1) * v for k, v in enumerate(table)), 21_048_912_651)
    # Certify exact rounding via pure integer powers around each half-unit boundary:
    # (2*L[k] - 1)^256 * 2^k < (2*S)^256 < (2*L[k] + 1)^256 * 2^k
    rhs_base = (2 * S) ** 256
    for k, val in enumerate(table):
        expect_true("SD-8", f"table_range[{k}]", 0 < val <= S, f"out of (0, S]: {val}")
        if k > 0:
            expect_true("SD-8", f"table_strict_dec[{k}]", table[k - 1] > val, f"not decreasing at {k}")
        if k == 0:
            expect_eq("SD-8", "table_cert[0]", val, S)
        else:
            lo_lhs = ((2 * val - 1) ** 256) * (1 << k)
            hi_lhs = ((2 * val + 1) ** 256) * (1 << k)
            expect_true("SD-8", f"table_cert_lo[{k}]", lo_lhs < rhs_base, f"rounding lower cert failed at k={k}")
            expect_true("SD-8", f"table_cert_hi[{k}]", rhs_base < hi_lhs, f"rounding upper cert failed at k={k}")


def check_allowlist(root: Path) -> None:
    allowlist = root / "tools" / "python-allowlist.txt"
    if not allowlist.exists():
        fail("REF-policy", "allowlist_missing", f"missing {allowlist}")
    lines = allowlist.read_text(encoding="utf-8").splitlines()
    target = "tools/world_minds_ref.py\toracle"
    count = lines.count(target)
    expect_eq("REF-policy", "allowlist_exact_tab_entry", count, 1)
    # Ensure no malformed duplicate entry for world_minds_ref.py with another role/separator
    matching = [ln for ln in lines if "world_minds_ref.py" in ln and not ln.lstrip().startswith("#")]
    expect_eq("REF-policy", "allowlist_unique_script", matching, [target])


def compute_smoke_digest(table: Sequence[int]) -> List[int]:
    """Compute the 65-element pure integer digest matching WM0.4 _smoke.ail."""
    w3 = [[500000, 300000, 200000], [250000, 500000, 250000], [0, 100000, 900000]]
    lam3 = [500000, 500000, 100000]
    u3 = [800000, 500000, 100000]
    p3 = [500000, 300000, 200000]
    s3u = int_settle(w3, lam3, u3, u3, 64)
    s30 = int_settle(w3, lam3, u3, [0, 0, 0], 64)

    w11b = [[600000, 400000], [300000, 700000]]
    lam11b = [400000, 300000]
    u11b = [200000, 600000]
    ext11 = with_sources(w11b, lam11b, u11b, u11b, [900000], [[120000], [0]], 300000)
    assert ext11 is not None
    w11, lam11, u11, x11 = ext11
    s11 = int_settle(w11, lam11, u11, x11, 64)
    rej11_a = 1 if with_sources(w11b, lam11b, u11b, u11b, [900000], [[120001], [0]], 300000) is not None else 0
    rej11_b = 1 if with_sources(w11b, lam11b, u11b, u11b, [900000], [[200000], [0]], 300000) is not None else 0

    w17 = [[200000, 700000, 100000], [700000, 200000, 100000], [0, 0, 1000000]]
    lam17 = [800000, 800000, 0]
    u17 = [500000, 500000, 500003]
    x17 = [499999, 500000, 500003]
    s17 = int_settle(w17, lam17, u17, x17, 64)
    s17c = int_settle(w17, lam17, u17, u17, 64)

    w1 = [[600000, 400000], [200000, 800000]]
    lam1 = [400000, 200000]
    u1 = [900000, 100000]
    s1_10 = int_settle(w1, lam1, u1, u1, 10)
    s1_11 = int_settle(w1, lam1, u1, u1, 11)

    rs_ok = row_stochastic([[1, 1, 1]])
    assert rs_ok is not None
    rs_err = 1 if row_stochastic([[0, 0]]) is not None else 0

    sim_m = similarity_weights(
        [
            [S, 800000, 700000, 600000],
            [800000, S, 700000, 600000],
            [700000, 700000, S, 600000],
            [600000, 600000, 600000, S],
        ],
        [100000, 200000, 600000, 100000],
        [600000, 600000, 600000, 600000],
        600000,
    )
    sim_t = similarity_weights(
        [[S, 800000, 800000], [800000, S, 800000], [800000, 800000, S]],
        [500000, 500000, 500000],
        [899999, 899999, 899999],
        600000,
    )

    def st_code(st: str) -> int:
        return 1 if st == "Converged" else 0

    return [
        S,
        *s3u[0], s3u[1], st_code(s3u[2]), int_weighted(p3, s3u[0]),
        *s30[0], s30[1], st_code(s30[2]), int_weighted(p3, s30[0]),
        1, len(w11), *s11[0], s11[1], st_code(s11[2]),
        rej11_a, rej11_b,
        *s17[0], s17[1], st_code(s17[2]),
        *s17c[0], s17c[1], st_code(s17c[2]),
        *s1_10[0], s1_10[1], st_code(s1_10[2]),
        *s1_11[0], s1_11[1], st_code(s1_11[2]),
        int_gain(333333, 250000, 700000),
        int_gain(777777, 500000, -333333),
        int_hit(333333, 300000),
        int_gain(0, S, S),
        int_hit(S, S),
        *rs_ok[0], rs_err,
        *sim_m[0],
        *sim_t[0],
        int_decay(S, 0, 36525, table),
        int_decay(S, 18262, 36525, table),
        int_decay(S, 18263, 36525, table),
        int_decay(S, 36525, 36525, table),
        int_decay(S, 84892, 36525, table),
        int_decay(S, 84893, 36525, table),
        int_decay(S, 19 * 36525, 36525, table),
        int_decay(S, 20 * 36525, 36525, table),
        int_decay(S, 233760, 3652, table),
    ]


def run_check(root: Path, emit_fixtures: bool = False) -> int:
    parent_doc = root / "design_docs" / "planned" / "r3" / "loop-world-minds.md"
    split_doc = root / "design_docs" / "planned" / "r3" / "loop-world-minds-influence.md"
    if not parent_doc.exists():
        fail("REF-doc", "parent_doc", f"missing {parent_doc}")
    if not split_doc.exists():
        fail("REF-doc", "split_doc", f"missing {split_doc}")

    parent_rows = parse_section14_table(parent_doc, COMMON_SCOPED_IDS, KERNEL_SKIPPED_IDS)
    split_rows = parse_section14_table(split_doc, COMMON_SCOPED_IDS + SPLIT_ONLY_IDS, KERNEL_SKIPPED_IDS)

    table = build_half_life_table()
    check_half_life_table_certified(table)

    common_parent = check_common_rows("parent", parent_rows, table)
    common_split = check_common_rows("split", split_rows, table)
    check_split_additions(split_rows, common_split)
    fuzz = check_sd6_sd7_bounds(common_split, seed=183, trials=4000)

    trace = keyed_stream_trace(table)
    expect_eq("SD-5", "keyed_stream_len", len(trace), 64)
    digest = compute_smoke_digest(table)

    check_allowlist(root)

    print("OK world_minds_ref --check")
    print(f"  scoped_common: {len(COMMON_SCOPED_IDS)} ({', '.join(COMMON_SCOPED_IDS)})")
    print(f"  scoped_split_only: {len(SPLIT_ONLY_IDS)} ({', '.join(SPLIT_ONLY_IDS)})")
    print(f"  skipped_kernel_only: {len(KERNEL_SKIPPED_IDS)} ({', '.join(KERNEL_SKIPPED_IDS)})")
    print(
        f"  fuzz_sd6_sd7: seed={fuzz['seed']} trials={fuzz['trials']} "
        f"max_step_loss={fuzz['worst_step_loss']:.6f} "
        f"max_repeat_under={fuzz['worst_repeat_under']:.6f} "
        f"max_cap64_under={fuzz['worst_cap64_under']:.6f} "
        f"max_cap64_over={fuzz['worst_cap64_over']:.6f} "
        f"cap_reached={fuzz['cap_reached_count']} cycles={fuzz['cycle_count']} max_rounds={fuzz['max_rounds']}"
    )
    print(
        f"  half_life_table: len={len(table)} L0={table[0]} L255={table[255]} "
        f"sum={sum(table)} wsum={sum((k + 1) * v for k, v in enumerate(table))}"
    )
    print(
        f"  sd5_stream: len={len(trace)} first={trace[0]} last={trace[-1]} "
        f"sum={sum(trace)} wsum={sum((i + 1) * v for i, v in enumerate(trace))}"
    )
    print(f"  smoke_digest: len={len(digest)} sum={sum(digest)}")

    if emit_fixtures:
        print("FIXTURE_HALF_LIFE_TABLE:")
        for off in range(0, 256, 16):
            print("  " + ", ".join(str(v) for v in table[off:off + 16]) + ("," if off + 16 < 256 else ""))
        print("FIXTURE_SD5_STREAM:")
        for off in range(0, 64, 8):
            print("  " + ", ".join(str(v) for v in trace[off:off + 8]) + ("," if off + 8 < 64 else ""))
        print("FIXTURE_SMOKE_DIGEST:")
        print("  [" + ", ".join(str(v) for v in digest) + "]")
    return 0


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Independent oracle for sunholo/social_dynamics/influence")
    parser.add_argument("--check", action="store_true", help="Verify §14 docs and recompute all check values")
    parser.add_argument("--emit-fixtures", action="store_true", help="Also emit literal fixtures for AILANG tests")
    parser.add_argument("--root", type=str, default=None, help="Game root directory (defaults to parent of tools/)")
    args = parser.parse_args(argv)

    root = Path(args.root).resolve() if args.root else Path(__file__).resolve().parent.parent
    if not args.check and not args.emit_fixtures:
        parser.print_help()
        return 2
    try:
        return run_check(root, emit_fixtures=args.emit_fixtures)
    except (CheckFailure, NotImplementedError) as exc:
        print(f"FAIL world_minds_ref: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
