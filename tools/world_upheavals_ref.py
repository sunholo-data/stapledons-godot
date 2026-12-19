#!/usr/bin/env python3
"""Independent stdlib-only oracle for sunholo/worlds 0.7.0 upheavals (LL-5, D-208).

Implements §§2-7 of design_docs/planned/r3/loop-world-minds-upheavals.md
(including [Q185], [C185], and controller rulings R1-R3) independently of
AILANG, with no game or package imports, subprocesses, file writes, or
generated fixtures.
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from enum import Enum
from fractions import Fraction
import math
import sys
from typing import Callable, Dict, Generic, List, Optional, Sequence, Set, Tuple, TypeVar


# ---------------------------------------------------------------------------
# Types (§4, §5, §7)
# ---------------------------------------------------------------------------

class UpheavalKind(Enum):
    Disaster = "Disaster"
    Revolution = "Revolution"
    Schism = "Schism"
    Coup = "Coup"
    Strike = "Strike"


class Origin(Enum):
    BaseStream = "BaseStream"
    UnrestStream = "UnrestStream"
    Injected = "Injected"


class Draw(Enum):
    CountDraw = "CountDraw"
    PositionDraw = "PositionDraw"
    KindDraw = "KindDraw"
    KeepDraw = "KeepDraw"


class Endpoint(Enum):
    Start = "Start"
    End = "End"


@dataclass(frozen=True)
class Upheaval:
    t: float
    kind: UpheavalKind
    h_ppm: int
    origin: Origin


@dataclass(frozen=True)
class Candidate:
    t: float
    kind: UpheavalKind
    h_ppm: int
    keep_ppm: int


@dataclass(frozen=True)
class InvalidUniform:
    cell: int
    index: int
    draw: Draw


@dataclass(frozen=True)
class NonFiniteEndpoint:
    endpoint: Endpoint


@dataclass(frozen=True)
class ReversedWindow:
    t0: float
    t1: float


@dataclass(frozen=True)
class BadRate:
    pass


@dataclass(frozen=True)
class OversizedWindow:
    span: float


@dataclass(frozen=True)
class BadUnrest:
    t: float
    unrest_ppm: int


T = TypeVar("T")


@dataclass(frozen=True)
class Ok(Generic[T]):
    value: T


@dataclass(frozen=True)
class Err:
    error: object


@dataclass(frozen=True)
class Mind:
    tech_t: float
    end_t: float


@dataclass(frozen=True)
class History:
    mind: Optional[Mind]


# ---------------------------------------------------------------------------
# Expected constants and tables from the design doc (declared BEFORE impl)
# ---------------------------------------------------------------------------

EXPECTED_CONSTANTS = (
    128.0,
    64,
    1048576,
    1099511627776.0,
    524288.0,
    0.03125,
    0.005,
    3,
    1000000,
    0.5,
    300000,
    500000,
)

D = 1099511627776.0  # 2^40
L = 524288.0         # 2^19
G = 2.0 ** -13       # grid step = 128 / 2^20
E_TIME = 181.5513916015625
S_SUB = 2.0 ** -1074
assert S_SUB > 0.0 and S_SUB / 128.0 == 0.0

R = UpheavalKind.Revolution
DIS = UpheavalKind.Disaster
BASE = Origin.BaseStream
UNR = Origin.UnrestStream
INJ = Origin.Injected


def _ev(t: float, kind: UpheavalKind, origin: Origin = BASE) -> Upheaval:
    h = 500000 if kind is R else 300000
    return Upheaval(t=t, kind=kind, h_ppm=h, origin=origin)


def _cand(t: float, kind: UpheavalKind, keep_ppm: int) -> Candidate:
    h = 500000 if kind is R else 300000
    return Candidate(t=t, kind=kind, h_ppm=h, keep_ppm=keep_ppm)


EXPECTED_UH3: List[Upheaval] = [
    _ev(181.5513916015625, R),
    _ev(301.3450927734375, DIS),
    _ev(505.6673583984375, R),
    _ev(585.2152099609375, DIS),
    _ev(701.6497802734375, DIS),
    _ev(999.13671875, R),
]

EXPECTED_UH4: List[Upheaval] = [
    _ev(-901.2489013671875, R),
    _ev(-653.267333984375, R),
    _ev(-299.5086669921875, DIS),
    _ev(-7.6219482421875, DIS),
    *EXPECTED_UH3,
    _ev(1108.0487060546875, DIS),
    _ev(1266.8603515625, DIS),
    _ev(1344.5660400390625, DIS),
    _ev(1481.1541748046875, R),
    _ev(1783.441650390625, DIS),
    _ev(1823.9688720703125, DIS),
    _ev(1892.7288818359375, DIS),
    _ev(2252.862060546875, R),
    _ev(2290.8626708984375, DIS),
    _ev(2816.9869384765625, R),
]

EXPECTED_UH7: List[Candidate] = [
    _cand(31.9552001953125, R, 887847),
    _cand(132.9930419921875, R, 738684),
    _cand(169.6968994140625, DIS, 574861),
    _cand(211.4378662109375, DIS, 233264),
    _cand(236.2086181640625, DIS, 854253),
    _cand(261.076416015625, R, 841340),
    _cand(324.3480224609375, DIS, 228885),
    _cand(412.268798828125, R, 428742),
    _cand(423.083740234375, DIS, 919698),
    _cand(570.0528564453125, DIS, 8878),
    _cand(598.56982421875, DIS, 316174),
    _cand(600.5240478515625, R, 230660),
    _cand(798.0426025390625, DIS, 831061),
]

EXPECTED_UH8_250K: List[Upheaval] = [
    _ev(181.5513916015625, R, BASE),
    _ev(211.4378662109375, DIS, UNR),
    _ev(301.3450927734375, DIS, BASE),
    _ev(324.3480224609375, DIS, UNR),
    _ev(505.6673583984375, R, BASE),
    _ev(570.0528564453125, DIS, UNR),
    _ev(585.2152099609375, DIS, BASE),
    _ev(600.5240478515625, R, UNR),
    _ev(701.6497802734375, DIS, BASE),
    _ev(999.13671875, R, BASE),
]

EXPECTED_UH8_STEP: List[Upheaval] = [
    _ev(181.5513916015625, R, BASE),
    _ev(301.3450927734375, DIS, BASE),
    _ev(505.6673583984375, R, BASE),
    _ev(570.0528564453125, DIS, UNR),
    _ev(585.2152099609375, DIS, BASE),
    _ev(598.56982421875, DIS, UNR),
    _ev(600.5240478515625, R, UNR),
    _ev(701.6497802734375, DIS, BASE),
    _ev(798.0426025390625, DIS, UNR),
    _ev(999.13671875, R, BASE),
]

EXPECTED_UH10_TOP: List[Upheaval] = [
    _ev(1099511627532.771484375, DIS),
    _ev(1099511627562.153076171875, DIS),
    _ev(1099511627762.760986328125, R),
]

EXPECTED_UH10_TOP_CAP: List[Upheaval] = [
    _ev(1099511627648.1253662109375, DIS),
    _ev(1099511627729.5848388671875, DIS),
    _ev(1099511627762.760986328125, R),
    _ev(1099511627765.6422119140625, R),
]

EXPECTED_UH10_BOT: List[Upheaval] = [
    _ev(-1099511627573.3978271484375, DIS),
]

EXPECTED_STAT_TOTALS = {
    "UH-S1": (9993, 10000),
    "UH-S2": (3650, 10000),
    "UH-S3": (40409, 10000),
    "UH-S4": (7529, 30318),
    "UH-S5": (5121, 10066),
    "UH-S6": (2817, 10000),
}

REQUIRED_CHECK_NAMES: Tuple[str, ...] = (
    "oracle UH-1 constants",
    "oracle UH-2 endpoints",
    "oracle UH-2 rates",
    "oracle UH-2 span",
    "oracle UH-2 clamp",
    "oracle UH-9(a) base draws",
    "oracle UH-9(b) candidate draws",
    "oracle UH-9(c) unread",
    "oracle UH-9(d) boundary",
    "oracle UH-9(d) tiny",
    "oracle UH-9(f) keeps",
    "oracle UH-11 counts",
    "oracle UH-3 base",
    "oracle UH-4 signed",
    "oracle UH-5 cuts",
    "oracle UH-5 faults",
    "oracle UH-5 tiny positive",
    "oracle UH-5 tiny negative",
    "oracle UH-6 quiet",
    "oracle UH-7 candidates",
    "oracle UH-8 thinning",
    "oracle UH-8 tie",
    "oracle UH-9(e) propagation",
    "oracle UH-9(f) bad unrest",
    "oracle UH-10 extremes",
    "oracle UH-12 clip",
    "oracle UH-13 injection",
    "oracle UH-S1 mean",
    "oracle UH-S2 empty",
    "oracle UH-S3 full",
    "oracle UH-S4 kept",
    "oracle UH-S5 kinds",
    "oracle UH-S6 straddle",
)


# ---------------------------------------------------------------------------
# Independent SplitMix64 test source (V7, 64-bit unsigned arithmetic)
# ---------------------------------------------------------------------------

MASK64 = (1 << 64) - 1
GOLDEN = 0x9E3779B97F4A7C15
MULA = 0xBF58476D1CE4E5B9
MULB = 0x94D049BB133111EB
INV_2_53 = 1.0 / 9007199254740992.0


def mix64(z0: int) -> int:
    z = z0 & MASK64
    z = ((z ^ (z >> 30)) * MULA) & MASK64
    z = ((z ^ (z >> 27)) * MULB) & MASK64
    return (z ^ (z >> 31)) & MASK64


def splitmix64(state: int, n: int) -> int:
    return mix64((state + (((n + 1) & MASK64) * GOLDEN)) & MASK64)


def top53(v: int) -> int:
    return (v & MASK64) >> 11


def unit53(v: int) -> float:
    return top53(v) / 9007199254740992.0


def test_source(key: int) -> Callable[[int], float]:
    state = mix64(key)
    return lambda i: unit53(splitmix64(state, i))


def patch_source(base: Callable[[int], float], patches: Dict[int, float]) -> Callable[[int], float]:
    return lambda i: patches[i] if i in patches else base(i)


# ---------------------------------------------------------------------------
# §7 Constants
# ---------------------------------------------------------------------------

def upheaval_cell_yr() -> float:
    return 128.0


def upheaval_cap() -> int:
    return 64


def upheaval_grid() -> int:
    return 1048576


def upheaval_domain_yr() -> float:
    return 1099511627776.0


def max_upheaval_span_yr() -> float:
    return 524288.0


def max_upheaval_rate_per_yr() -> float:
    return 0.03125


def reference_upheaval_rate_per_yr() -> float:
    return 0.005


def unrest_factor() -> int:
    return 3


def unrest_scale() -> int:
    return 1000000


def revolution_share() -> float:
    return 0.5


def disaster_hit_ppm() -> int:
    return 300000


def revolution_hit_ppm() -> int:
    return 500000


# ---------------------------------------------------------------------------
# Exp-guard gap tracker (§Oracle, R2)
# ---------------------------------------------------------------------------

class GapTracker:
    def __init__(self) -> None:
        self.min_all_guarded: float = float("inf")
        self.min_keyed_det: float = float("inf")
        self.min_keyed_all: float = float("inf")
        self.min_keyed_core_det: float = float("inf")
        self.mode: str = "keyed_det"
        self.exempt: bool = False

    def record(self, gap: float) -> None:
        if self.exempt:
            return
        if gap < self.min_all_guarded:
            self.min_all_guarded = gap
        if self.mode == "keyed_core_det":
            if gap < self.min_keyed_core_det:
                self.min_keyed_core_det = gap
            if gap < self.min_keyed_det:
                self.min_keyed_det = gap
            if gap < self.min_keyed_all:
                self.min_keyed_all = gap
        elif self.mode == "keyed_det":
            if gap < self.min_keyed_det:
                self.min_keyed_det = gap
            if gap < self.min_keyed_all:
                self.min_keyed_all = gap
        elif self.mode == "keyed_stat":
            if gap < self.min_keyed_all:
                self.min_keyed_all = gap


_GAP_TRACKER = GapTracker()


# ---------------------------------------------------------------------------
# §§2-7 Independent implementation
# ---------------------------------------------------------------------------

def _is_finite(x: float) -> bool:
    return (x - x) == 0.0


def _valid_uniform(x: float) -> bool:
    # NaN fails both comparisons; [0.0, 1.0) only.
    return x >= 0.0 and x < 1.0


def _validate_window(rate: float, t0: float, t1: float) -> Tuple[Optional[Err], Optional[Tuple[float, float]]]:
    if not _is_finite(t0):
        return Err(NonFiniteEndpoint(Endpoint.Start)), None
    if not _is_finite(t1):
        return Err(NonFiniteEndpoint(Endpoint.End)), None
    if t1 < t0:
        return Err(ReversedWindow(t0, t1)), None
    if (not _is_finite(rate)) or rate <= 0.0 or rate > max_upheaval_rate_per_yr():
        return Err(BadRate()), None
    dom = upheaval_domain_yr()
    a = max(t0, -dom)
    b = min(t1, dom)
    if a >= b:
        return None, None  # valid empty window -> Ok([])
    span = b - a
    if span > max_upheaval_span_yr():
        return Err(OversizedWindow(span)), None
    return None, (a, b)


def _corrected_floor_cell(x: float) -> int:
    c = math.floor(x / 128.0)
    if 128 * c > x:
        c -= 1
    return c


def _cell_bounds(a: float, b: float) -> Tuple[int, int]:
    # Design §3 corrected integer bounds
    c0 = _corrected_floor_cell(a)
    c1_f = _corrected_floor_cell(b)
    hi_excl = c1_f + 1 if 128 * c1_f < b else c1_f

    # Independent exact endpoint integer ratio check via Fraction
    frac_lo = math.floor(Fraction(a) / 128)
    frac_hi = math.ceil(Fraction(b) / 128)
    if c0 != frac_lo or hi_excl != frac_hi:
        raise AssertionError(
            f"Cell bound disagreement on [{a!r}, {b!r}): "
            f"corrected=({c0}, {hi_excl}) vs Fraction=({frac_lo}, {frac_hi})"
        )
    if hi_excl - c0 > 4097:
        raise AssertionError(f"Cell count {hi_excl - c0} exceeds 4097")
    if c0 < -(1 << 33) or hi_excl > (1 << 33):
        raise AssertionError(f"Cell range [{c0}, {hi_excl}) outside [-2^33, 2^33)")
    return c0, hi_excl


def _poisson_count(u0: float, lam: float, p0: float) -> int:
    cdf = p0
    term = p0
    for k in range(upheaval_cap()):
        _GAP_TRACKER.record(abs(u0 - cdf))
        if u0 < cdf:
            return k
        if k < upheaval_cap() - 1:
            term = term * lam / (k + 1)
            cdf = cdf + term
    return upheaval_cap()


def _scan_stream(
    u: Callable[[int], float],
    rate: float,
    t0: float,
    t1: float,
    is_candidate: bool,
    record_cells: Optional[List[int]] = None,
) -> Ok[List] | Err:
    err, clamped = _validate_window(rate, t0, t1)
    if err is not None:
        return err
    if clamped is None:
        return Ok([])

    a, b = clamped
    lo, hi_excl = _cell_bounds(a, b)
    factor = float(unrest_factor()) if is_candidate else 1.0
    lam = (factor * rate) * upheaval_cell_yr()
    p0 = math.exp(-lam)
    grid = upheaval_grid()

    reads: List[int] = []
    expected_reads: List[int] = []
    visited_cells: List[int] = []

    def tracked_read(idx: int) -> float:
        reads.append(idx)
        return u(idx)

    out: List = []
    for c in range(lo, hi_excl):
        assert -(1 << 33) <= c < (1 << 33), f"cell {c} out of range"
        visited_cells.append(c)
        base_idx = 256 * c

        expected_reads.append(base_idx)
        u0 = tracked_read(base_idx)
        if not _valid_uniform(u0):
            assert reads == expected_reads, f"read order mismatch: {reads} != {expected_reads}"
            if record_cells is not None:
                record_cells.extend(visited_cells)
            return Err(InvalidUniform(c, base_idx, Draw.CountDraw))

        count = _poisson_count(u0, lam, p0)
        cell_items: List[Tuple[int, int, object]] = []

        for k in range(1, count + 1):
            pos_idx = base_idx + k
            expected_reads.append(pos_idx)
            u_pos = tracked_read(pos_idx)
            if not _valid_uniform(u_pos):
                assert reads == expected_reads
                if record_cells is not None:
                    record_cells.extend(visited_cells)
                return Err(InvalidUniform(c, pos_idx, Draw.PositionDraw))

            kind_idx = base_idx + 64 + k
            expected_reads.append(kind_idx)
            u_kind = tracked_read(kind_idx)
            if not _valid_uniform(u_kind):
                assert reads == expected_reads
                if record_cells is not None:
                    record_cells.extend(visited_cells)
                return Err(InvalidUniform(c, kind_idx, Draw.KindDraw))

            keep_ppm = 0
            if is_candidate:
                keep_idx = base_idx + 128 + k
                expected_reads.append(keep_idx)
                u_keep = tracked_read(keep_idx)
                if not _valid_uniform(u_keep):
                    assert reads == expected_reads
                    if record_cells is not None:
                        record_cells.extend(visited_cells)
                    return Err(InvalidUniform(c, keep_idx, Draw.KeepDraw))
                keep_ppm = min(math.floor(u_keep * unrest_scale()), unrest_scale() - 1)

            q = min(math.floor(u_pos * grid), grid - 1)
            n = c * grid + q
            assert -(1 << 53) <= n < (1 << 53), f"grid tick {n} out of [-2^53, 2^53)"
            t = n / 8192.0
            assert t * 8192.0 == n, f"non-exact tick: {t} * 8192 != {n}"
            assert 128.0 * c <= t < 128.0 * (c + 1), f"event {t} escaped cell {c}"

            if u_kind < revolution_share():
                kind = UpheavalKind.Revolution
                h_ppm = revolution_hit_ppm()
            else:
                kind = UpheavalKind.Disaster
                h_ppm = disaster_hit_ppm()

            if is_candidate:
                rec: object = Candidate(t=t, kind=kind, h_ppm=h_ppm, keep_ppm=keep_ppm)
            else:
                rec = Upheaval(t=t, kind=kind, h_ppm=h_ppm, origin=Origin.BaseStream)
            cell_items.append((q, k, rec))

        cell_items.sort(key=lambda item: (item[0], item[1]))
        for _, _, rec in cell_items:
            if a <= rec.t < b:
                out.append(rec)

    assert reads == expected_reads, "unused or out-of-order reads detected"
    assert visited_cells == list(range(lo, hi_excl)), f"visited {visited_cells} != [{lo}, {hi_excl})"
    if record_cells is not None:
        record_cells.extend(visited_cells)
    return Ok(out)


def upheaval_stream(
    u: Callable[[int], float],
    rate: float,
    t0: float,
    t1: float,
    record_cells: Optional[List[int]] = None,
) -> Ok[List[Upheaval]] | Err:
    return _scan_stream(u, rate, t0, t1, is_candidate=False, record_cells=record_cells)


def unrest_candidates(
    u: Callable[[int], float],
    rate: float,
    t0: float,
    t1: float,
    record_cells: Optional[List[int]] = None,
) -> Ok[List[Candidate]] | Err:
    return _scan_stream(u, rate, t0, t1, is_candidate=True, record_cells=record_cells)


def mind_span(h: History) -> Optional[Tuple[float, float]]:
    if h.mind is None:
        return None
    return (h.mind.tech_t, h.mind.end_t)


def upheavals_in(
    h: History,
    u: Callable[[int], float],
    rate: float,
    t0: float,
    t1: float,
) -> Ok[List[Upheaval]] | Err:
    err, clamped = _validate_window(rate, t0, t1)
    if err is not None:
        return err
    if clamped is None:
        return Ok([])
    span = mind_span(h)
    if span is None:
        return Ok([])
    tech_t, end_t = span
    lo = max(clamped[0], tech_t)
    hi = min(clamped[1], end_t)
    if lo >= hi:
        return Ok([])
    return upheaval_stream(u, rate, lo, hi)


def keeps(c: Candidate, unrest_ppm: int) -> Ok[bool] | Err:
    if unrest_ppm < 0 or unrest_ppm > unrest_scale():
        return Err(BadUnrest(c.t, unrest_ppm))
    return Ok(c.keep_ppm < unrest_ppm)


def kept_upheaval(c: Candidate) -> Upheaval:
    return Upheaval(t=c.t, kind=c.kind, h_ppm=c.h_ppm, origin=Origin.UnrestStream)


def injected(t: float, kind: UpheavalKind, h_ppm: int) -> Upheaval:
    return Upheaval(t=t, kind=kind, h_ppm=h_ppm, origin=Origin.Injected)


def merge_upheavals(a: Sequence[Upheaval], b: Sequence[Upheaval]) -> List[Upheaval]:
    out: List[Upheaval] = []
    i = 0
    j = 0
    na = len(a)
    nb = len(b)
    while i < na and j < nb:
        if a[i].t <= b[j].t:
            out.append(a[i])
            i += 1
        else:
            out.append(b[j])
            j += 1
    if i < na:
        out.extend(a[i:])
    if j < nb:
        out.extend(b[j:])
    return out


def merge_streams(
    a: Ok[List[Upheaval]] | Err,
    b: Ok[List[Upheaval]] | Err,
) -> Ok[List[Upheaval]] | Err:
    if isinstance(a, Err):
        return a
    if isinstance(b, Err):
        return b
    return Ok(merge_upheavals(a.value, b.value))


def append_streams(
    a: Ok[List[T]] | Err,
    b: Ok[List[T]] | Err,
) -> Ok[List[T]] | Err:
    if isinstance(a, Err):
        return a
    if isinstance(b, Err):
        return b
    return Ok(a.value + b.value)


def upheavals_with_unrest(
    u: Callable[[int], float],
    u_unrest: Callable[[int], float],
    rate: float,
    unrest_at: Callable[[float], int],
    t0: float,
    t1: float,
) -> Ok[List[Upheaval]] | Err:
    base_res = upheaval_stream(u, rate, t0, t1)
    if isinstance(base_res, Err):
        return base_res
    cand_res = unrest_candidates(u_unrest, rate, t0, t1)
    if isinstance(cand_res, Err):
        return cand_res
    kept: List[Upheaval] = []
    for c in cand_res.value:
        k_res = keeps(c, unrest_at(c.t))
        if isinstance(k_res, Err):
            return k_res
        if k_res.value:
            kept.append(kept_upheaval(c))
    return Ok(merge_upheavals(base_res.value, kept))


# ---------------------------------------------------------------------------
# Assertion helper
# ---------------------------------------------------------------------------

def _assert_eq(check_id: str, actual: object, expected: object, label: str = "") -> None:
    if actual != expected:
        ctx = f" ({label})" if label else ""
        raise AssertionError(f"{check_id}{ctx}: actual={actual!r} != expected={expected!r}")


# ---------------------------------------------------------------------------
# All 33 oracle checks (matching M1.1 roster exactly)
# ---------------------------------------------------------------------------

def chk_uh1_constants() -> None:
    actual = (
        upheaval_cell_yr(),
        upheaval_cap(),
        upheaval_grid(),
        upheaval_domain_yr(),
        max_upheaval_span_yr(),
        max_upheaval_rate_per_yr(),
        reference_upheaval_rate_per_yr(),
        unrest_factor(),
        unrest_scale(),
        revolution_share(),
        disaster_hit_ppm(),
        revolution_hit_ppm(),
    )
    _assert_eq("UH-1", actual, EXPECTED_CONSTANTS)


def chk_uh2_endpoints() -> None:
    s185 = test_source(185)
    nan = float("nan")
    inf = float("inf")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 10.0, 10.0), Ok([]), "(10,10)")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 10.0, 5.0), Err(ReversedWindow(10.0, 5.0)), "(10,5)")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, nan, 10.0), Err(NonFiniteEndpoint(Endpoint.Start)), "(NaN,10)")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, -inf, 0.0), Err(NonFiniteEndpoint(Endpoint.Start)), "(-inf,0)")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, nan, nan), Err(NonFiniteEndpoint(Endpoint.Start)), "(NaN,NaN)")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 0.0, inf), Err(NonFiniteEndpoint(Endpoint.End)), "(0,+inf)")
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 5.0, nan), Err(NonFiniteEndpoint(Endpoint.End)), "(5,NaN)")
    _assert_eq("UH-2", upheaval_stream(s185, nan, nan, 5.0), Err(NonFiniteEndpoint(Endpoint.Start)), "prec Start vs BadRate")
    _assert_eq("UH-2", upheaval_stream(s185, nan, 10.0, 5.0), Err(ReversedWindow(10.0, 5.0)), "prec Reversed vs BadRate")


def chk_uh2_rates() -> None:
    s185 = test_source(185)
    bad_rates = (0.0, -0.005, float("nan"), float("inf"), 0.03125000001)
    for r in bad_rates:
        _assert_eq("UH-2", upheaval_stream(s185, r, 0.0, 1024.0), Err(BadRate()), f"rate={r} [0,1024)")
        _assert_eq("UH-2", upheaval_stream(s185, r, 10.0, 10.0), Err(BadRate()), f"rate={r} [10,10)")


def chk_uh2_span() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    cells1: List[int] = []
    res1 = upheaval_stream(s185, 0.005, 0.0, L, record_cells=cells1)
    assert isinstance(res1, Ok)
    _assert_eq("UH-2", len(res1.value), 2667, "[0,L) len")
    _assert_eq("UH-2", len(cells1), 4096, "[0,L) cells")

    cells2: List[int] = []
    res2 = upheaval_stream(s185, 0.005, -0.5, L - 0.5, record_cells=cells2)
    assert isinstance(res2, Ok)
    _assert_eq("UH-2", len(res2.value), 2667, "[-0.5,L-0.5) len")
    _assert_eq("UH-2", len(cells2), 4097, "[-0.5,L-0.5) cells")

    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 0.0, L + 1.0), Err(OversizedWindow(524289.0)), "[0,L+1)")


def chk_uh2_clamp() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 0.0, 1e300), Err(OversizedWindow(D)), "[0,1e300)")

    res_hi = upheaval_stream(s185, 0.005, D - L, D + 1000.0)
    assert isinstance(res_hi, Ok)
    _assert_eq("UH-2", len(res_hi.value), 2615, "[D-L, D+1000) len")

    _assert_eq(
        "UH-2",
        upheaval_stream(s185, 0.005, D - L - 1.0, D + 1000.0),
        Err(OversizedWindow(524289.0)),
        "[D-L-1, D+1000)",
    )
    _assert_eq("UH-2", upheaval_stream(s185, 0.005, 2.0 * D, 4.0 * D), Ok([]), "[2D,4D)")


def chk_uh9a_base_draws() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    nan = float("nan")
    _assert_eq("UH-9(a)", upheaval_stream(patch_source(s185, {256: nan}), 0.005, 0.0, 1024.0), Err(InvalidUniform(1, 256, Draw.CountDraw)))
    _assert_eq("UH-9(a)", upheaval_stream(patch_source(s185, {256: 1.0}), 0.005, 0.0, 1024.0), Err(InvalidUniform(1, 256, Draw.CountDraw)))
    _assert_eq("UH-9(a)", upheaval_stream(patch_source(s185, {257: nan}), 0.005, 0.0, 1024.0), Err(InvalidUniform(1, 257, Draw.PositionDraw)))
    _assert_eq("UH-9(a)", upheaval_stream(patch_source(s185, {321: -0.25}), 0.005, 0.0, 1024.0), Err(InvalidUniform(1, 321, Draw.KindDraw)))
    _assert_eq("UH-9(a)", upheaval_stream(lambda _: 1.0, 0.005, 0.0, 1024.0), Err(InvalidUniform(0, 0, Draw.CountDraw)))


def chk_uh9b_cand_draws() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s186 = test_source(186)
    nan = float("nan")
    _assert_eq("UH-9(b)", unrest_candidates(patch_source(s186, {0: nan}), 0.005, 0.0, 1024.0), Err(InvalidUniform(0, 0, Draw.CountDraw)))
    _assert_eq("UH-9(b)", unrest_candidates(patch_source(s186, {1: nan}), 0.005, 0.0, 1024.0), Err(InvalidUniform(0, 1, Draw.PositionDraw)))
    _assert_eq("UH-9(b)", unrest_candidates(patch_source(s186, {65: 2.0}), 0.005, 0.0, 1024.0), Err(InvalidUniform(0, 65, Draw.KindDraw)))
    _assert_eq("UH-9(b)", unrest_candidates(patch_source(s186, {129: nan}), 0.005, 0.0, 1024.0), Err(InvalidUniform(0, 129, Draw.KeepDraw)))
    _assert_eq("UH-9(b)", unrest_candidates(patch_source(s186, {129: 1.0}), 0.005, 0.0, 1024.0), Err(InvalidUniform(0, 129, Draw.KeepDraw)))


def chk_uh9c_unread() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    s186 = test_source(186)
    nan = float("nan")
    for idx in (258, 322, 385, 456):
        _assert_eq("UH-9(c)", upheaval_stream(patch_source(s185, {idx: nan}), 0.005, 0.0, 1024.0), Ok(EXPECTED_UH3), f"base unread {idx}")
    _assert_eq("UH-9(c)", unrest_candidates(patch_source(s186, {130: nan}), 0.005, 0.0, 1024.0), Ok(EXPECTED_UH7), "cand unread 130")


def chk_uh9d_boundary() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    p = patch_source(s185, {256: float("nan")})
    _assert_eq("UH-9(d)", upheaval_stream(p, 0.005, 0.0, 128.0), Ok([]), "[0,128)")
    _assert_eq("UH-9(d)", upheaval_stream(p, 0.005, 0.0, 128.0 + G), Err(InvalidUniform(1, 256, Draw.CountDraw)), "[0,128+g)")


def chk_uh9d_tiny() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    p = patch_source(s185, {0: float("nan")})
    _assert_eq("UH-9(d) tiny", upheaval_stream(p, 0.005, 0.0, S_SUB), Err(InvalidUniform(0, 0, Draw.CountDraw)), "[0,s)")
    _assert_eq("UH-9(d) tiny", upheaval_stream(p, 0.005, -1.0, S_SUB), Err(InvalidUniform(0, 0, Draw.CountDraw)), "[-1,s)")


def chk_uh9f_keeps() -> None:
    c0 = EXPECTED_UH7[0]
    _assert_eq("UH-9(f)", keeps(c0, 1000001), Err(BadUnrest(c0.t, 1000001)))
    _assert_eq("UH-9(f)", keeps(c0, -1), Err(BadUnrest(c0.t, -1)))
    _assert_eq("UH-9(f)", keeps(c0, 1000000), Ok(True))
    _assert_eq("UH-9(f)", keeps(c0, c0.keep_ppm), Ok(False))
    _assert_eq("UH-9(f)", keeps(c0, c0.keep_ppm + 1), Ok(True))


_UH11_SATURATION_COUNT: Optional[int] = None


def chk_uh11_counts() -> None:
    global _UH11_SATURATION_COUNT
    _GAP_TRACKER.mode = "crafted"

    def crafted(u0: float) -> Callable[[int], float]:
        return lambda i: u0 if i == 0 else 0.5

    for u0, exp_n in ((0.0, 0), (0.6, 1), (0.9, 2), (0.99, 3)):
        cells: List[int] = []
        res = upheaval_stream(crafted(u0), 0.005, 0.0, 128.0, record_cells=cells)
        assert isinstance(res, Ok)
        _assert_eq("UH-11", cells, [0], f"cells u0={u0}")
        _assert_eq("UH-11", len(res.value), exp_n, f"count u0={u0}")
        for ev in res.value:
            _assert_eq("UH-11", ev, _ev(64.0, DIS, BASE), f"ev u0={u0}")

    # Guarded near-threshold case at cap rate (λ = 4): gap ~6.536e-10 > 1e-12
    cells_21: List[int] = []
    res_21 = upheaval_stream(crafted(0.999999999), 0.03125, 0.0, 128.0, record_cells=cells_21)
    assert isinstance(res_21, Ok)
    _assert_eq("UH-11", cells_21, [0], "cells 0.999999999")
    _assert_eq("UH-11", len(res_21.value), 21, "count 0.999999999")
    for ev in res_21.value:
        _assert_eq("UH-11", ev, _ev(64.0, DIS, BASE), "ev 21")

    # Exempt saturation probe: u0 = 1 - 2^-53 (report count without enforcing Python equality)
    _GAP_TRACKER.exempt = True
    try:
        cells_sat: List[int] = []
        res_sat = upheaval_stream(crafted(1.0 - 2.0 ** -53), 0.03125, 0.0, 128.0, record_cells=cells_sat)
        assert isinstance(res_sat, Ok)
        _assert_eq("UH-11", cells_sat, [0], "cells sat")
        _UH11_SATURATION_COUNT = len(res_sat.value)
        for ev in res_sat.value:
            _assert_eq("UH-11", ev, _ev(64.0, DIS, BASE), "ev sat")
    finally:
        _GAP_TRACKER.exempt = False


def chk_uh3_base() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    cells: List[int] = []
    res = upheaval_stream(patch_source(s185, {2048: float("nan")}), 0.005, 0.0, 1024.0, record_cells=cells)
    _assert_eq("UH-3", res, Ok(EXPECTED_UH3))
    _assert_eq("UH-3", cells, list(range(8)), "cells 0..7")


def chk_uh4_signed() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    res = upheaval_stream(s185, 0.005, -1000.0, 3000.0)
    _assert_eq("UH-4", res, Ok(EXPECTED_UH4))


def chk_uh5_cuts() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    cuts = (-1000.0, 0.0, 128.0, 256.0, E_TIME, E_TIME + G, 777.7, 3000.0)
    for t1 in cuts:
        left = upheaval_stream(s185, 0.005, -1000.0, t1)
        right = upheaval_stream(s185, 0.005, t1, 3000.0)
        joined = append_streams(left, right)
        _assert_eq("UH-5 cuts", joined, Ok(EXPECTED_UH4), f"cut={t1}")
        if t1 == E_TIME:
            assert isinstance(left, Ok) and isinstance(right, Ok)
            assert all(ev.t < E_TIME for ev in left.value), "e leaked into left"
            assert right.value[0].t == E_TIME, "e missing from right"


def chk_uh5_faults() -> None:
    # R1: 8 fault sets ({} plus 7 fault sets) x 7 cuts = 56 cases
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    s186 = test_source(186)
    nan = float("nan")
    fault_sets: Tuple[Tuple[int, ...], ...] = (
        (),
        (256,),
        (257,),
        (321,),
        (0,),
        (1024,),
        (256, 1024),
        (2304,),
    )
    cuts: Tuple[Tuple[float, float, float], ...] = (
        (-1000.0, 0.0, 3000.0),
        (0.0, 128.0, 1024.0),
        (0.0, E_TIME, 1024.0),
        (100.0, 130.0, 300.0),
        (0.0, 0.0, 1024.0),
        (0.0, 1024.0, 1024.0),
        (129.0, 300.0, 2000.0),
    )
    count = 0
    for fset in fault_sets:
        patches = {idx: nan for idx in fset}
        p185 = patch_source(s185, patches)
        p186 = patch_source(s186, patches)
        for t0, t1, t2 in cuts:
            count += 1
            # Base stream
            wb = upheaval_stream(p185, 0.005, t0, t2)
            jb = append_streams(upheaval_stream(p185, 0.005, t0, t1), upheaval_stream(p185, 0.005, t1, t2))
            _assert_eq("UH-5 faults base", wb, jb, f"f={fset} cut=({t0},{t1},{t2})")

            # Candidate stream
            wc = unrest_candidates(p186, 0.005, t0, t2)
            jc = append_streams(unrest_candidates(p186, 0.005, t0, t1), unrest_candidates(p186, 0.005, t1, t2))
            _assert_eq("UH-5 faults cand", wc, jc, f"f={fset} cut=({t0},{t1},{t2})")

            # Combined stream at U = 250000
            wu = upheavals_with_unrest(p185, p186, 0.005, lambda _: 250000, t0, t2)
            ju = append_streams(
                upheavals_with_unrest(p185, p186, 0.005, lambda _: 250000, t0, t1),
                upheavals_with_unrest(p185, p186, 0.005, lambda _: 250000, t1, t2),
            )
            if isinstance(wu, Ok) or isinstance(ju, Ok):
                _assert_eq("UH-5 faults comb", wu, ju, f"f={fset} cut=({t0},{t1},{t2})")
            else:
                # Both Err: §3 allows distinct error identities only for faults in distinct sources.
                assert isinstance(wu, Err) and isinstance(ju, Err)
    _assert_eq("UH-5 faults count", count, 56)


def chk_uh5_tiny_positive() -> None:
    _GAP_TRACKER.mode = "crafted"
    craft = lambda i: 0.6 if i == 0 else (0.0 if i == 1 else 0.5)
    ev0 = _ev(0.0, DIS, BASE)
    _assert_eq("UH-5 tiny pos", upheaval_stream(craft, 0.005, -1.0, S_SUB), Ok([ev0]), "[-1,s)")
    _assert_eq("UH-5 tiny pos", upheaval_stream(craft, 0.005, S_SUB, 1.0), Ok([]), "[s,1)")
    whole = upheaval_stream(craft, 0.005, -1.0, 1.0)
    joined = append_streams(upheaval_stream(craft, 0.005, -1.0, S_SUB), upheaval_stream(craft, 0.005, S_SUB, 1.0))
    _assert_eq("UH-5 tiny pos", whole, Ok([ev0]), "[-1,1)")
    _assert_eq("UH-5 tiny pos", joined, whole, "join at s")


def chk_uh5_tiny_negative() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    p = patch_source(s185, {-256: float("nan")})
    _assert_eq("UH-5 tiny neg", upheaval_stream(p, 0.005, -S_SUB, 1.0), Err(InvalidUniform(-1, -256, Draw.CountDraw)))
    _assert_eq("UH-5 tiny neg", upheaval_stream(s185, 0.005, -S_SUB, 0.0), Ok([]))
    _assert_eq("UH-5 tiny neg", upheaval_stream(s185, 0.005, -S_SUB, S_SUB), Ok([]))


def chk_uh6_quiet() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    for k in range(1, 1001):
        sb = test_source(k)
        su = test_source(k + 1000000)
        b = upheaval_stream(sb, 0.005, 0.0, 1024.0)
        c = upheavals_with_unrest(sb, su, 0.005, lambda _: 0, 0.0, 1024.0)
        assert isinstance(b, Ok) and isinstance(c, Ok)
        _assert_eq("UH-6", c, b, f"k={k}")


def chk_uh7_candidates() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    s186 = test_source(186)
    res = unrest_candidates(s186, 0.005, 0.0, 1024.0)
    _assert_eq("UH-7", res, Ok(EXPECTED_UH7))

    full = upheavals_with_unrest(s185, s186, 0.005, lambda _: 1000000, 0.0, 1024.0)
    expected_full = merge_upheavals(EXPECTED_UH3, [kept_upheaval(c) for c in EXPECTED_UH7])
    _assert_eq("UH-7 full", full, Ok(expected_full))
    assert isinstance(full, Ok) and len(full.value) == 19


def chk_uh8_thinning() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    s186 = test_source(186)
    res250 = upheavals_with_unrest(s185, s186, 0.005, lambda _: 250000, 0.0, 1024.0)
    _assert_eq("UH-8 250k", res250, Ok(EXPECTED_UH8_250K))

    step_u = lambda t: 0 if t < 500.0 else 1000000
    res_step = upheavals_with_unrest(s185, s186, 0.005, step_u, 0.0, 1024.0)
    _assert_eq("UH-8 step", res_step, Ok(EXPECTED_UH8_STEP))

    for cut in (324.3480224609375, 600.0):
        j250 = append_streams(
            upheavals_with_unrest(s185, s186, 0.005, lambda _: 250000, 0.0, cut),
            upheavals_with_unrest(s185, s186, 0.005, lambda _: 250000, cut, 1024.0),
        )
        _assert_eq("UH-8 250k cut", j250, res250, f"cut={cut}")
        jstep = append_streams(
            upheavals_with_unrest(s185, s186, 0.005, step_u, 0.0, cut),
            upheavals_with_unrest(s185, s186, 0.005, step_u, cut, 1024.0),
        )
        _assert_eq("UH-8 step cut", jstep, res_step, f"cut={cut}")


def chk_uh8_tie() -> None:
    _GAP_TRACKER.mode = "crafted"
    base_u = lambda i: 0.6 if i == 0 else (0.25 if i == 1 else (0.0 if i == 65 else 0.5))
    unr_u = lambda i: 0.3 if i == 0 else (0.25 if i == 1 else (0.9 if i == 65 else (0.0 if i == 129 else 0.5)))
    ev_b = _ev(32.0, R, BASE)
    ev_u = _ev(32.0, DIS, UNR)
    _assert_eq("UH-8 tie 250k", upheavals_with_unrest(base_u, unr_u, 0.005, lambda _: 250000, 0.0, 128.0), Ok([ev_b, ev_u]))
    _assert_eq("UH-8 tie 0", upheavals_with_unrest(base_u, unr_u, 0.005, lambda _: 0, 0.0, 128.0), Ok([ev_b]))


def chk_uh9e_propagation() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    s186 = test_source(186)
    nan = float("nan")
    p185 = patch_source(s185, {256: nan})
    p186 = patch_source(s186, {129: nan})
    err_b = Err(InvalidUniform(1, 256, Draw.CountDraw))
    err_u = Err(InvalidUniform(0, 129, Draw.KeepDraw))

    _assert_eq("UH-9(e)", upheavals_with_unrest(p185, s186, 0.005, lambda _: 250000, 0.0, 1024.0), err_b, "base fault")
    _assert_eq("UH-9(e)", upheavals_with_unrest(s185, p186, 0.005, lambda _: 250000, 0.0, 1024.0), err_u, "unrest fault")
    _assert_eq("UH-9(e)", upheavals_with_unrest(p185, p186, 0.005, lambda _: 250000, 0.0, 1024.0), err_b, "both faults -> base wins")

    h_tech = History(mind=Mind(tech_t=0.0, end_t=10000.0))
    _assert_eq("UH-9(e)", upheavals_in(h_tech, p185, 0.005, -1000.0, 3000.0), err_b, "clip propagates")

    e1: Err = Err(BadRate())
    e2: Err = Err(OversizedWindow(524289.0))
    _assert_eq("UH-9(e)", merge_streams(e1, e2), e1, "merge Err/Err")
    _assert_eq("UH-9(e)", merge_streams(Ok(EXPECTED_UH3), e2), e2, "merge Ok/Err")
    _assert_eq("UH-9(e)", append_streams(e1, e2), e1, "append Err/Err")
    _assert_eq("UH-9(e)", append_streams(Ok(EXPECTED_UH3), e2), e2, "append Ok/Err")


def chk_uh9f_bad_unrest() -> None:
    _GAP_TRACKER.mode = "keyed_det"
    s185 = test_source(185)
    s186 = test_source(186)
    _assert_eq("UH-9(f)", upheavals_with_unrest(s185, s186, 0.005, lambda _: 1000001, 0.0, 1024.0), Err(BadUnrest(31.9552001953125, 1000001)))
    _assert_eq("UH-9(f)", upheavals_with_unrest(s185, s186, 0.005, lambda _: -1, 0.0, 1024.0), Err(BadUnrest(31.9552001953125, -1)))
    step_bad = lambda t: 250000 if t < 500.0 else 2000000
    _assert_eq("UH-9(f)", upheavals_with_unrest(s185, s186, 0.005, step_bad, 0.0, 1024.0), Err(BadUnrest(570.0528564453125, 2000000)))


def chk_uh10_extremes() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    nan = float("nan")

    # Poison outlying cells 2^33 and -2^33 - 1
    c_top_out = 1 << 33
    c_bot_out = -(1 << 33) - 1
    p_top = patch_source(s185, {256 * c_top_out: nan})
    p_bot = patch_source(s185, {256 * c_bot_out: nan})

    cells_clamp: List[int] = []
    res_clamp = upheaval_stream(p_top, 0.005, D - 256.0, D + 1000.0, record_cells=cells_clamp)
    cells_exact: List[int] = []
    res_exact = upheaval_stream(p_top, 0.005, D - 256.0, D, record_cells=cells_exact)
    _assert_eq("UH-10 top clamp", res_clamp, Ok(EXPECTED_UH10_TOP))
    _assert_eq("UH-10 top exact", res_exact, Ok(EXPECTED_UH10_TOP))
    _assert_eq("UH-10 top cells", cells_clamp, [(1 << 33) - 2, (1 << 33) - 1])
    _assert_eq("UH-10 top exact cells", cells_exact, [(1 << 33) - 2, (1 << 33) - 1])

    cells_cap: List[int] = []
    res_cap = upheaval_stream(p_top, 0.03125, D - 128.0, D, record_cells=cells_cap)
    _assert_eq("UH-10 top cap", res_cap, Ok(EXPECTED_UH10_TOP_CAP))
    _assert_eq("UH-10 top cap cells", cells_cap, [(1 << 33) - 1])
    assert isinstance(res_cap, Ok)
    for ev in res_cap.value:
        ticks = ev.t * 8192.0
        assert ticks == int(ticks) and ticks <= (1 << 53) - 1

    cells_bot: List[int] = []
    res_bot = upheaval_stream(p_bot, 0.005, -D - 1000.0, -D + 256.0, record_cells=cells_bot)
    _assert_eq("UH-10 bot", res_bot, Ok(EXPECTED_UH10_BOT))
    _assert_eq("UH-10 bot cells", cells_bot, [-(1 << 33), -(1 << 33) + 1])

    # R3: crafted bottom cell q = 0 sits at exactly -2^40 = -1099511627776.0
    _GAP_TRACKER.mode = "crafted"
    bot_idx = 256 * (-(1 << 33))
    craft_bot = lambda i: 0.6 if i == bot_idx else (0.0 if i == bot_idx + 1 else 0.5)
    res_bot_q0 = upheaval_stream(craft_bot, 0.005, -D, -D + 128.0)
    _assert_eq("UH-10 bot q=0 (R3)", res_bot_q0, Ok([_ev(-1099511627776.0, DIS, BASE)]))


def chk_uh12_clip() -> None:
    _GAP_TRACKER.mode = "keyed_core_det"
    s185 = test_source(185)
    # Matches historyOf(allTech(), true, us()) -> techT = 0.0, endT = 10000.0
    h_tech = History(mind=Mind(tech_t=0.0, end_t=10000.0))
    h_barren = History(mind=None)

    _assert_eq("UH-12 span", mind_span(h_tech), (0.0, 10000.0))
    _assert_eq("UH-12 barren span", mind_span(h_barren), None)

    clipped = upheavals_in(h_tech, s185, 0.005, -1000.0, 3000.0)
    _assert_eq("UH-12 clipped", clipped, Ok(EXPECTED_UH4[4:]))
    assert isinstance(clipped, Ok) and len(clipped.value) == 16
    _assert_eq("UH-12 first", clipped.value[0].t, 181.5513916015625)
    _assert_eq("UH-12 last", clipped.value[-1].t, 2816.9869384765625)

    # Clipped streams also obey the exact splitting law
    for cut in (0.0, E_TIME, 500.0):
        j_clip = append_streams(
            upheavals_in(h_tech, s185, 0.005, -1000.0, cut),
            upheavals_in(h_tech, s185, 0.005, cut, 3000.0),
        )
        _assert_eq("UH-12 split", j_clip, clipped, f"cut={cut}")

    # Missing mind or empty intersection reads nothing (poisoned source still Ok([]))
    poison = lambda _: float("nan")
    _assert_eq("UH-12 barren no-read", upheavals_in(h_barren, poison, 0.005, -1000.0, 3000.0), Ok([]))
    _assert_eq("UH-12 empty inters no-read", upheavals_in(h_tech, poison, 0.005, -1000.0, 0.0), Ok([]))

    # Barren history still validates caller window before clipping
    _assert_eq("UH-12 barren ok", upheavals_in(h_barren, s185, 0.005, -1000.0, 3000.0), Ok([]))
    _assert_eq("UH-12 barren NaN", upheavals_in(h_barren, s185, 0.005, float("nan"), 10.0), Err(NonFiniteEndpoint(Endpoint.Start)))
    _assert_eq("UH-12 barren oversized", upheavals_in(h_barren, s185, 0.005, 0.0, L + 1.0), Err(OversizedWindow(524289.0)))


def chk_uh13_injection() -> None:
    inj_list = [
        injected(301.3450927734375, UpheavalKind.Coup, 500000),
        injected(2000.0, UpheavalKind.Schism, 300000),
    ]
    merged = merge_upheavals(EXPECTED_UH3, inj_list)
    expected = [
        EXPECTED_UH3[0],
        EXPECTED_UH3[1],  # 301.345... Disaster BaseStream before Coup Injected
        inj_list[0],
        EXPECTED_UH3[2],
        EXPECTED_UH3[3],
        EXPECTED_UH3[4],
        EXPECTED_UH3[5],
        inj_list[1],      # 2000.0 Schism last
    ]
    _assert_eq("UH-13 merge", merged, expected)
    _assert_eq("UH-13 len", len(merged), 8)
    _assert_eq("UH-13 mergeStreams", merge_streams(Ok(EXPECTED_UH3), Ok(inj_list)), Ok(expected))


def chk_uh_s1_mean() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    total = 0
    for k in range(1, 10001):
        res = upheaval_stream(test_source(k), 0.005, 0.0, 200.0)
        assert isinstance(res, Ok)
        total += len(res.value)
    _assert_eq("UH-S1", (total, 10000), EXPECTED_STAT_TOTALS["UH-S1"])


def chk_uh_s2_empty() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    empty = 0
    for k in range(1, 10001):
        res = upheaval_stream(test_source(k), 0.005, 0.0, 200.0)
        assert isinstance(res, Ok)
        if len(res.value) == 0:
            empty += 1
    _assert_eq("UH-S2", (empty, 10000), EXPECTED_STAT_TOTALS["UH-S2"])


def chk_uh_s3_full() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    total = 0
    for k in range(1, 10001):
        res = upheavals_with_unrest(test_source(k), test_source(k + 1000000), 0.005, lambda _: 1000000, 0.0, 200.0)
        assert isinstance(res, Ok)
        total += len(res.value)
    _assert_eq("UH-S3", (total, 10000), EXPECTED_STAT_TOTALS["UH-S3"])


def chk_uh_s4_kept() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    m_total = 0
    kept = 0
    for k in range(1000001, 1002001):
        res = unrest_candidates(test_source(k), 0.005, 0.0, 1000.0)
        assert isinstance(res, Ok)
        m_total += len(res.value)
        for c in res.value:
            kr = keeps(c, 250000)
            assert isinstance(kr, Ok)
            if kr.value:
                kept += 1
    _assert_eq("UH-S4", (kept, m_total), EXPECTED_STAT_TOTALS["UH-S4"])


def chk_uh_s5_kinds() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    m_total = 0
    revs = 0
    for k in range(1, 2001):
        res = upheaval_stream(test_source(k), 0.005, 0.0, 1000.0)
        assert isinstance(res, Ok)
        m_total += len(res.value)
        for ev in res.value:
            if ev.kind is UpheavalKind.Revolution:
                revs += 1
    _assert_eq("UH-S5", (revs, m_total), EXPECTED_STAT_TOTALS["UH-S5"])


def chk_uh_s6_straddle() -> None:
    _GAP_TRACKER.mode = "keyed_stat"
    total = 0
    for k in range(1, 10001):
        res = upheaval_stream(test_source(k), 0.005, 100.0, 156.0)
        assert isinstance(res, Ok)
        total += len(res.value)
    _assert_eq("UH-S6", (total, 10000), EXPECTED_STAT_TOTALS["UH-S6"])


CHECKS: Dict[str, Callable[[], None]] = {
    "oracle UH-1 constants": chk_uh1_constants,
    "oracle UH-2 endpoints": chk_uh2_endpoints,
    "oracle UH-2 rates": chk_uh2_rates,
    "oracle UH-2 span": chk_uh2_span,
    "oracle UH-2 clamp": chk_uh2_clamp,
    "oracle UH-9(a) base draws": chk_uh9a_base_draws,
    "oracle UH-9(b) candidate draws": chk_uh9b_cand_draws,
    "oracle UH-9(c) unread": chk_uh9c_unread,
    "oracle UH-9(d) boundary": chk_uh9d_boundary,
    "oracle UH-9(d) tiny": chk_uh9d_tiny,
    "oracle UH-9(f) keeps": chk_uh9f_keeps,
    "oracle UH-11 counts": chk_uh11_counts,
    "oracle UH-3 base": chk_uh3_base,
    "oracle UH-4 signed": chk_uh4_signed,
    "oracle UH-5 cuts": chk_uh5_cuts,
    "oracle UH-5 faults": chk_uh5_faults,
    "oracle UH-5 tiny positive": chk_uh5_tiny_positive,
    "oracle UH-5 tiny negative": chk_uh5_tiny_negative,
    "oracle UH-6 quiet": chk_uh6_quiet,
    "oracle UH-7 candidates": chk_uh7_candidates,
    "oracle UH-8 thinning": chk_uh8_thinning,
    "oracle UH-8 tie": chk_uh8_tie,
    "oracle UH-9(e) propagation": chk_uh9e_propagation,
    "oracle UH-9(f) bad unrest": chk_uh9f_bad_unrest,
    "oracle UH-10 extremes": chk_uh10_extremes,
    "oracle UH-12 clip": chk_uh12_clip,
    "oracle UH-13 injection": chk_uh13_injection,
    "oracle UH-S1 mean": chk_uh_s1_mean,
    "oracle UH-S2 empty": chk_uh_s2_empty,
    "oracle UH-S3 full": chk_uh_s3_full,
    "oracle UH-S4 kept": chk_uh_s4_kept,
    "oracle UH-S5 kinds": chk_uh_s5_kinds,
    "oracle UH-S6 straddle": chk_uh_s6_straddle,
}


def run_all_checks() -> int:
    actual_names = set(CHECKS.keys())
    required_names = set(REQUIRED_CHECK_NAMES)
    missing = required_names - actual_names
    extra = actual_names - required_names
    if missing or extra:
        print(f"FAIL [roster]: missing={sorted(missing)} extra={sorted(extra)}")
        return 1

    # Reset tracker
    _GAP_TRACKER.min_all_guarded = float("inf")
    _GAP_TRACKER.min_keyed_det = float("inf")
    _GAP_TRACKER.min_keyed_all = float("inf")
    _GAP_TRACKER.min_keyed_core_det = float("inf")
    _GAP_TRACKER.exempt = False

    failures = 0
    for name in REQUIRED_CHECK_NAMES:
        try:
            CHECKS[name]()
            print(f"PASS [{name}]")
        except Exception as exc:
            print(f"FAIL [{name}]: {exc}")
            failures += 1

    # Exp guard check (> 1e-12 across every non-exempt draw)
    guard_ok = _GAP_TRACKER.min_all_guarded > 1e-12
    print(
        f"exp-guard: min_all_guarded={_GAP_TRACKER.min_all_guarded:.6e} (>1e-12: {guard_ok}) | "
        f"min_keyed_core_det={_GAP_TRACKER.min_keyed_core_det:.6e} | "
        f"min_keyed_det={_GAP_TRACKER.min_keyed_det:.6e} | "
        f"min_keyed_all={_GAP_TRACKER.min_keyed_all:.6e} | "
        f"uh11_sat_reported={_UH11_SATURATION_COUNT}"
    )
    if not guard_ok:
        print(f"FAIL [exp-guard]: min_all_guarded={_GAP_TRACKER.min_all_guarded:.6e} <= 1e-12")
        failures += 1

    passed = len(REQUIRED_CHECK_NAMES) - (failures - (0 if guard_ok else 1))
    print(f"Summary: {passed}/{len(REQUIRED_CHECK_NAMES)} checks passed, {failures} failed")
    return 1 if failures else 0


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Independent oracle for sunholo/worlds upheavals.")
    parser.add_argument("--check", action="store_true", help="Run all oracle checks against design doc tables.")
    parser.add_argument("--root", default=".", help="Optional workspace root directory.")
    args = parser.parse_args(argv)
    if args.check:
        return run_all_checks()
    parser.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main())
