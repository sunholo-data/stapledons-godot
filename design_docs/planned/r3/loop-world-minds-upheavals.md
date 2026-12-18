# R3-LOOP-WORLD-MINDS-UPHEAVALS: the keyed upheaval stream and the unrest stream, `sunholo/worlds` 0.7.0 (UH-1..UH-14, UH-S1..UH-S6)

**Status:** Planned (design only; nothing built). The mission loop split this out of [loop-world-minds.md](loop-world-minds.md) in iteration 185 (2026-12-18). Its scope is unchanged: the parent's `worlds` 0.7.0 package step (§6.1, SD-14, the §15 "Then:" paragraph, OQ-M8), approved by Mark under **D-208** and queued as charter row **LL-5**. The parent blocked twice at the design quorum in iteration 183. Both of round 2's blocking objections are about the kernel: (a) §4.1's lazy-view linearity is false when a world has a stubborn virtual agent, because the FJ map is then affine, not linear; (b) the society's opinion vector x is never initialised at seeding. **Neither touches the upheaval stream, and both stay on the parent, untouched.** Round 2's passing reviewer asked for a verification row for the `worlds` and `crew_core` surfaces that §6.1 and §8.1 rely on (its "V29"). This doc's Verification log supplies it for `worlds` (V2 to V4, V13). `crew_core` is LL-6. Iterations 183 and 184 made the same split for LL-3 and LL-4 (model: [loop-view-bank-imaging.md](loop-view-bank-imaging.md) on `mission/stapledon-iter184-ll4`).
**[Q185] Revised after this doc's own round-1 quorum** (artifact `loop-world-minds-upheavals-2026-12-18T04-04-46Z.json`, BLOCKED; gemini-4-neon and codex:gpt-6.3-astra rejected). The objections and their answers: (Astra) a bad uniform silently emptied a cell, so every stream function now returns `Result[[Upheaval], StreamError]` with a named cause, and a valid empty window is `Ok([])` (§5, UH-2, UH-9); (Neon) the cell enumeration read one cell past a window ending on a boundary, and a window had no size bound, so cells now run `floor(t0/128)` to `ceil(t1/128) − 1` and a window longer than `maxUpheavalSpanYr()` = 2^20 years is `Err(OversizedWindow)`, sized from a strict-VM measurement (§3, §5, V25); (Neon) verification rows V22 to V26 were added; (both) publishing is closed as OQ-U4 under Mark's standing approval and runs last, after a dry run and the independent evaluation (§Release). Every passage changed in this revision is marked `[Q185]`.
**Release:** R3, loop lab. Headless package work (charter queue row LL-5).
**Priority:** P1. The parent's WM3 (unrest, upheavals, schisms) and `loop-tech.md` T2s/T5 (Earth's and the civilisations' support) need it.
**Implements:** [loop-world-minds.md](loop-world-minds.md) §6.1 ("Unrest and upheavals"), SD-14, §15's closing paragraph, OQ-M8; `loop-tech.md` (branch `design/loop-tech`, `60f83a0e`) §3.6's upheaval row (D-198: h 0.3 disaster, 0.5 revolution) and OQ-S4 ("Yes, package first: histories have one home. Earth's stream is the same function with Earth's key.").
**Scope:** pure functions, types and check rows in `sunholo/worlds` module `history`: the base upheaval stream, the unrest candidates and their thinning, the record type, a time-ordered merge, and the clip to a history's technological span. Tests first, CHANGELOG, `[release] kind = "feature"` (the field's value for an additive minor bump, V12), `ailang pkg quality` with no gates, publish. The game-side oracle `tools/world_upheavals_ref.py` (role `oracle`).
**Out of scope:** the sim pin `sunholo/worlds` 0.6.0 → 0.7.0 in `sim/ailang.toml` (an attended PR against `play/loop-lab`); every kernel rule (unrest accumulation, the 25-year unrest half-life, what an upheaval does to anchors and powers, schisms, coups, the strike, path independence, the firewall's new truth module): parent WM2/WM3; `crew_core` 0.8.0 `driftWith`: LL-6; the D-198 scalar: `loop-tech.md` T2s.
**Depends on:** AILANG v1.0.0 (V1); `sunholo/worlds` 0.6.0 (published; the build branch `feat/worlds-0.7.0-upheavals` is cut from `origin/worlds/star-age` `f902da2`, V13, V14). No new dependency; `sunholo/celestial` stays 0.7.1.
**Estimated LOC:** about 230 in `history.ail`, 330 in a new `upheaval_test.ail`, 250 in the oracle ([Q185]: the error type and its rows). One milestone of about 110 minutes [Q185].

## Game vision alignment

Scored with the `game-vision-designer` skill's pillar rubric (feature-validation mode, against `vision/core-pillars.md`), 2026-12-18. It is a package of history arithmetic. Most pillars are untouched, and the honest score is small. **ALIGNED** (net +2, no pillar negative): go.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | The stream is fixed by the seed. No choice of the ship's changes when a world's base upheavals fall. Unrest (the kernel's, from the ship's acts) only thins in extra ones. |
| The Game Doesn't Judge | + | +1 | Upheavals strike regardless of the ship's conduct ("Upheavals strike regardless", loop-tech §3.6). A silence after a revolution is the revolution, not a verdict on the ship. |
| Time Has Emotional Weight | + | +1 | A world's centuries carry revolutions and disasters at about one every 200 years (Earth, Design). The ship hears of each only when its light arrives, often long after. |
| The Ship Is Home | 0 | 0 | No ship mechanism. |
| Grounded Strangeness | 0 | 0 | A constant-hazard (Poisson) process is the standard model of rare independent events, but the rate is Design, not cited. No score claimed. |
| We Are Not Built For This | 0 | 0 | No crew mechanism. |
| Hard sci-fi authenticity (spec) | 0 | 0 | No physics. |
| **Net** | | **+2** | **Go.** |

**Decision quality (gate 7).** The stream is presentation of a world's own history. It adds no choice and must not create a dominant option.
- **It is truth-side (D-68).** The functions live in the `history` module. `tools/loop_firewall.sh` rule R3 already fails any loop client that imports `worlds/history` (V17), so only the truth modules can ask for a world's upheavals. The player cannot read a future upheaval. The ship learns of one only as news when its light arrives (parent §10, `loop-tech.md` AC-T15).
- **No farming.** The base stream does not depend on anything the player does. The unrest stream can only add upheavals, at most 3 × the base rate, and only through unrest the kernel computes from the ship's acts as the world received them. So no act lowers a world's base risk, and no act can be timed against a known upheaval.
- **Informed choices stay informed.** A card may say what the ship knows of a world's past upheavals (news already received) and how old that news is (D-21). It never shows a rate, a probability or a forecast.
- **No single number to tune.** No row here is a "fun" target. The statistical rows check that the process is the stated one, not that play feels a particular way.

## Problem

`sunholo/worlds` 0.6.0's `history` has epochs and endings only (V2). It has no upheaval of any kind (V3). D-198 needs upheavals to strike support ("σ ← σ · (1 − h)", loop-tech §3.6), and OQ-S4 put their source in this package. The parent needs the same stream for every world with a society, plus a second stream that unrest thins in (§6.1, SD-14, OQ-M8). The package is built around caller-supplied uniforms: `historyOf` takes eight keyed uniforms, and its comment says "no RNG and no fallback draw stream" (V4). So the stream must fit that pattern.

The kernel commits a world's state only at events and computes views between them over arbitrary windows (parent §4.1). So the stream must give the same events however a span of time is cut into windows, and in whatever order windows are asked.

## Design

### 1. Keying without an RNG: a caller-supplied uniform source

**Decision: option (a).** Every stream function takes a pure function `u: (int) -> float`, a *uniform source*. The package asks it for the uniform at an integer index. The caller owns the key: the sim builds the source from its own counter-based hash, for example

    \i. unit53(keyed(seed, 0x757068, idHash(worldId), i))      -- "uph": the base stream
    \i. unit53(keyed(seed, 0x756e72, idHash(worldId), i))      -- "unr": the unrest stream

with `keyed`, `idHash` and `unit53` from `sim/rng.ail` (V7). The domain constants are the kernel's choice (parent WM3), shown here only as an example.

Why not a hash inside the package (option b):
- The package states three times that it has no RNG: `history.ail:27` ("no RNG and no fallback draw stream"), the `ai_summary` in `ailang.toml` ("No RNG or I/O in public modules") and `AGENT.md:7` ("Callers own and key their RNG", V4). A counter-based hash in a public module would make all three false, or need a careful redefinition.
- The game already has one keyed hash with a bit-for-bit oracle (`sim/rng.ail`, `tools/rng_ref.py`). A second copy inside `worlds` would be a second definition to keep in step.
- It is the pattern `historyOf` already uses: the caller keys, the package maps uniforms to a history.

What this costs: the stream's quality is the source's. The package's own tests use a stated test source (§7), the same construction as `sim/rng.ail`, so the tests also check the source the sim will build.

A function-typed parameter keeps the functions pure. It compiles and runs on the strict bytecode VM and on the interpreter with the same result on the pinned AILANG v1.0.0 (V6). The stream is then a pure function of (source, rate, window), and the source is a pure function of the caller's key. So the stream is a pure function of (key, rate, window).

**The source's contract.** `u(i)` must return a float in [0, 1) for every int i, negative ones included. **[Q185]** A value the package reads that is outside [0, 1), or NaN, is an error, never a silent empty cell: the call returns `Err(InvalidUniform(cell, index, draw))`, naming the cell, the source index and the draw (count, position, kind or keep) that read it (§5, UH-9). The package never calls the source with an index outside the range §2 gives.

### 2. The construction: fixed cells, a count, positions on a grid

Time is cut into fixed **cells** of C = **128 years** (2^7). Cell c covers [128c, 128(c + 1)). Each cell draws its own events from its own fixed indices of the source:

| Index | Use |
|---|---|
| 256c | the cell's count |
| 256c + k, k = 1..64 | the k-th event's position |
| 256c + 64 + k | the k-th event's kind |
| 256c + 128 + k | the k-th candidate's keep value (unrest stream only) |
| 256c + 193 .. 256c + 255 | reserved, never read |

1. **Count.** With the per-cell mean λ = (f × rate) × 128.0 (f = 1 for the base stream, 3 for the unrest candidates; evaluated in that order), the count is the Poisson inverse CDF of u0 = u(256c): the smallest k in 0..63 with u0 < F(k), where p_0 = exp(−λ), p_j = p_{j−1} × λ / j and F(k) = p_0 + … + p_k summed in that order. If no k in 0..63 satisfies it, the count is the cap K = **64**.
2. **Positions.** For event k, q_k = min(floor(u_k × 2^20), 2^20 − 1) and **t_k = (c × 2^20 + q_k) / 2^13** years. The grid step is 128 / 2^20 years = 1.22 × 10⁻⁴ years, about 1.07 hours. **[Q185] The index bound.** Every cell a call can read has −2^33 ≤ c ≤ 2^33 − 1 (§3 enumerates only cells that meet the clamped window, and §5 clamps it to [−2^40, 2^40]: floor(−2^40/128) = −2^33, ceil(2^40/128) − 1 = 2^33 − 1). With 0 ≤ q_k ≤ 2^20 − 1, the integer n = c × 2^20 + q_k lies in [−2^33 × 2^20, (2^33 − 1) × 2^20 + 2^20 − 1] = **[−2^53, 2^53 − 1]**, so |n| ≤ 2^53. It is computed in 64-bit integer arithmetic, every integer of magnitude ≤ 2^53 is exact in a float64, and dividing by 2^13 is exact. So every t_k is **exactly representable**, lies strictly inside its cell (no rounding, no spill into the next cell), and |t_k| < 2^40. The source indices 256c … 256c + 255 stay within ±2^41 + 255, far inside int64. UH-10 reads the top cell (c = 2^33 − 1) and the bottom one (c = −2^33).
3. **Order.** A cell's events are sorted by (q_k, k). Two events on the same grid point are kept, in slot order.
4. **Kind.** Revolution if u(256c + 64 + k) < 0.5, else Disaster (§4).
5. **[Q185] Read order and errors.** A cell reads its count u(256c) first, then for k = 1 .. n in turn: position u(256c + k), kind u(256c + 64 + k), and (unrest stream only) keep u(256c + 128 + k). The first value read that is not in [0, 1) stops the call with `Err(InvalidUniform(c, index, draw))`. Indices the cell does not read (slots past its count, the base stream's keep slots, the reserved block) are never checked, so a bad value there changes nothing (UH-9's controls). Cells are read in ascending c, so the error a call reports is the one in its lowest faulty cell, and within that cell the first faulty read.

Given its count, a cell's positions are independent and uniform on the grid, so the events form a Poisson process of the given rate, quantised to 1.07 hours. A window that covers a fraction of a cell gets exactly that fraction of the grid points, so the expected count in any window is rate × length exactly, up to the grid (UH-S6 checks a window that straddles a cell boundary).

**Why 128 years and 64.** The rate is capped at **1/32 per year** (`maxUpheavalRatePerYr`, 6.25 × Earth's Design rate). The unrest candidates run at 3 × the rate, so the largest per-cell mean is λ = 3 × (1/32) × 128 = 12. The chance that a cell's true count exceeds the cap (so events are lost) is:

| Stream | λ per cell | P(N ≥ 65) |
|---|---|---|
| Earth base, 1/200 y | 0.64 | 1.6 × 10⁻¹⁰⁴ |
| Earth candidates, 3/200 y | 1.92 | 4.8 × 10⁻⁷⁴ |
| Base at the cap rate, 1/32 y | 4 | 3.2 × 10⁻⁵⁴ |
| Candidates at the cap rate | 12 | 1.3 × 10⁻²⁶ |

The float sum F(63) also saturates a few units in the last place below 1: 1 − F(63) is 1, −2, 3 and 3 ulps (2^-53) for those four rows (V20). So a uniform can land above F(63) with probability at most 3.3 × 10⁻¹⁶ per cell, and is then counted as 64, not lost. Both are negligible. A cell of 128 years keeps the cost low: Earth over 10,000 years is 79 cells, one count draw each and about 0.64 events each.

### 3. Window consistency

For a fixed source and rate, the set of events E is fixed: each event's time depends only on its cell and slot, never on the window. A window [t0, t1) returns exactly the events of E with t0 ≤ t < t1, in the order (t, cell, slot). **[Q185]** After the checks of §5, the function enumerates the cells c from **floor(t0/128) to ceil(t1/128) − 1** inclusive (t0, t1 here the clamped endpoints), which are exactly the cells that meet [t0, t1). It filters their events. A window ending on a cell boundary (t1 = 128m) reads no cell m. The first version enumerated to floor(t1/128) and read that extra cell. Its events were all filtered out, so no event value changes, but under §5 a fault in that cell would now be an error, and at t1 = 2^40 it would have been cell 2^33, outside §2's index bound. UH-9 has a row for the boundary case.

Write `⊕` for the concatenation of results: `Ok(a) ⊕ Ok(b) = Ok(a ++ b)`, `Err(e) ⊕ r = Err(e)`, `Ok(a) ⊕ Err(e) = Err(e)` (exported as `appendStreams`, §7). Since half-open windows partition time:

    stream(t0, t2) == stream(t0, t1) ⊕ stream(t1, t2)
        for every finite t0 ≤ t1 ≤ t2 with min(t2, 2^40) − max(t0, −2^40) ≤ maxUpheavalSpanYr()   [Q185]

exactly, including when t1 is a cell boundary or an event's own time, **and including which error**. If [t0, t2) passes §5's checks, both halves do too. The halves' cells together are the whole window's cells, in ascending order, with at most one cell (the one that holds t1) in both. So the lowest faulty cell of the whole window is the lowest faulty cell of the first half when that half has a fault, and otherwise that of the second (§2 item 5). With a bad rate, all three calls are `Err(BadRate)`. The same law holds for `unrestCandidates` and `upheavalsIn`. For `upheavalsWithUnrest`, which combines three sources of error (§6), it holds for every `Ok` value, and the whole window is an `Err` exactly when at least one half is. Which error it names can differ only when a window holds faults of two different sources. The spike checks all of this on 56 (fault, cut) cases (V27). A window's answer does not depend on what was asked before, because the functions are pure and keep no state; there is nothing to test beyond purity, so no separate row claims it. UH-5 proves the concatenation on 8 cut points and, with faults, on the 56 cases. The half-open convention is the one `history` already uses for epochs ([start, nextStart), V2).

**[Q185] Longer spans are several calls.** A window longer than `maxUpheavalSpanYr()` (2^20 = 1,048,576 years, §5) is `Err(OversizedWindow)`, never truncated. The kernel never needs one call for a history's 5 × 10⁹-year window: it asks only for the window between two commits of a world's state (parent §4.1). When that window is longer than the bound, it calls on consecutive pieces [t0, t0 + 2^20), [t0 + 2^20, t0 + 2^21), … and joins them with `appendStreams`. By the law above, the result is exactly the events of the whole span, and an error in any piece is an error of the whole. The 5 × 10⁹-year window would be 4,769 pieces. No loop step asks for it, because commits come at events.

### 4. The record, and which kinds the package draws

```ailang
export type UpheavalKind = Disaster | Revolution | Schism | Coup | Strike deriving (Eq)
export type Origin = BaseStream | UnrestStream | Injected deriving (Eq)
export type Upheaval = { t: float, kind: UpheavalKind, hPpm: int, origin: Origin }
```

- **The package draws two kinds:** `Disaster` (h = 300,000 ppm) and `Revolution` (h = 500,000 ppm), D-198's two severities (loop-tech §3.6: "0.3 disaster, 0.5 revolution"). **The split is Design: half and half** (`revolutionShare` = 0.5; OQ-U1). D-198 lists "a revolution, war, disaster or famine"; two political and two natural, hence even odds.
- **The kernel injects the other three** with `injected(t, kind, hPpm)`: `Schism` (parent §6.2, h 0.3), `Coup` (§6.3, h 0.5) and `Strike` (§6.1 and `loop-landing-contact.md` §4.4, h by the kernel). They are outcomes of the kernel's own rules, so the package has no business drawing them. The type has all five so the parent's single record `{ world, t, kind, h }` is one type and one list. The kernel adds `world` itself; the package does not know world ids.
- **h is integer ppm**, because the kernel's `influence.hit(v: int, h: int)` (parent §15) works in ppm. That avoids a float-to-int rounding at the boundary.
- **`origin`** says which stream a record came from. The kernel needs it for the parent's one-faction reduction (AC-W2: only `BaseStream` and `Injected` records reach a world without a society), and the tests use it for the thinning rows.

### 5. Units, range and errors [Q185]

**Units: years as float.** `history` is in float years relative to now (V2). The loop's clocks are float years too (`Clocks.shipYears`, `earthYears`: `sim/loop/types.ail:401-409`, V9). Integer days would add a conversion at both ends. The strict-VM concern with floats (rounding that differs between modes) does not arise: event times are exact grid values (§2), the only transcendental call is one `exp` per call, and the VM and the interpreter agree on it (V6). The kernel's day clock (parent §4.1, `decay(v, days, …)`) converts at its own boundary; with a 1.07-hour grid, two upheavals on the same day stay in list order.

**Rate:** per world, in events per year. The parent's Earth value is the **Design 1/200 y** (OQ-S4), exported as `referenceUpheavalRatePerYr()` = 0.005 so the kernel and the tests read one constant. Each civilisation's rate is the kernel's (OQ-U2).

**[Q185] Errors, never a silent empty list.** The first version returned `[]` for every bad input, so a fault looked like a quiet century. Now every stream-producing function returns a `Result` (`std/result`, the type `worlds`' `ensemble` and `selection` already return, V22) whose error names its cause:

```ailang
export type Draw = CountDraw | PositionDraw | KindDraw | KeepDraw deriving (Eq)
export type Endpoint = Start | End deriving (Eq)
export type StreamError =
    InvalidUniform(int, int, Draw)   -- cell c, source index, which draw read it (§2 item 5)
  | NonFiniteEndpoint(Endpoint)      -- t0 (Start) or t1 (End) is NaN or ±inf
  | ReversedWindow(float, float)     -- t1 < t0, both finite (the values passed)
  | BadRate                          -- rate NaN, ±inf, ≤ 0 or above 1/32 per year
  | OversizedWindow(float)           -- the clamped span, when above maxUpheavalSpanYr()
  | BadUnrest(float, int)            -- a candidate's time and the U (ppm) outside [0, 10⁶] that unrestAt gave it (§6)
  deriving (Eq)
```

No error carries the bad float itself: a NaN payload would make `==` on errors false, and the tests compare errors with `==`. The index is enough to read the value again. Every check runs before any cell is read, in this order, and the first failure is the result (UH-2 has each case and two precedence cases):
1. t0 not finite, then t1 not finite (a float x is finite iff `x - x == 0.0`; std/math has `isNaN` but no `isInfinite`, V6);
2. t1 < t0;
3. the rate. A bad rate is an error even for an empty window, since it is a caller's bug whatever the window;
4. clamp to [−2^40, 2^40]. If the clamped window is empty (t0 == t1, or a window wholly outside the domain), the result is **`Ok([])`**;
5. the clamped span min(t1, 2^40) − max(t0, −2^40) above `maxUpheavalSpanYr()`;
6. the cells, in ascending order (§2 item 5).

**`Ok([])` means "no event in a valid window"**: t0 == t1, a window with no event in it, or a world with no technological span (`upheavalsIn` of a barren history, §7). It never stands for a fault.

**Errors propagate.** `upheavalsIn` runs the checks on the caller's own window, then clips it (§7), so a bad window is an error even when the clip would have left nothing. `upheavalsWithUnrest` returns the base stream's error first, then the candidates', then the first `BadUnrest` in time order (§6). `appendStreams` and `mergeStreams` return the first error, the left argument's before the right's (§7). VM = interpreter holds on every error path (UH-14).

**The kernel must propagate an error.** This is a requirement on the consumer (parent WM3), stated here so the parent's sprint inherits it: on `Err` the kernel fails its step with its own error, naming the world and the `StreamError`. It never substitutes `[]`, an empty history, a retry with another key, or a default rate. The sim's own source (`unit53` of `keyed`, §1) is always in [0, 1), so in the shipped game an `Err` is a bug to surface, not a state to play through. The parent's firewall and replay tests are the place to assert it. Nothing in this package can.

**The domain** is |t| ≤ 2^40 years (1.1 × 10¹² years, far beyond any history's 5 × 10⁹-year window). Finite windows are clamped to [−2^40, 2^40], so no time is ever out of range and §2's index bound holds (UH-10).

**[Q185] The span bound: `maxUpheavalSpanYr()` = 2^20 = 1,048,576 years**, at most 8,193 cells per call (ceil(b/128) − floor(a/128) < (b − a)/128 + 2 = 8,194). Measured on the pinned v1.0.0 (V25): a prototype of §2's cell loop with the test source, at the cap rate's candidate mean λ = 12 with three draws per event (98,455 events, about 3.4 × 10⁵ source calls in 8,193 cells), takes **0.3 s on the strict VM and 8.4 s on the interpreter**. Four times the span takes 1.0 s and 31 s. Earth's base rate over 8,193 cells (5,322 events) takes 0.06 s and 0.39 s. The prototype does not sort or build records, so allow about twice these times for the real functions: well under a second per call on the VM the sim runs, at the worst rate. The bound is a construction constant, not Design. It is far above the usual window between two commits. Earth, for one, is committed at each of its upheavals, on average every 200 years. A world left uncommitted for longer is served by several calls (§3).

### 6. The unrest stream (thinning)

A world with a society draws the base stream unchanged plus **candidates** from a second source at 3 × the base rate (`unrestFactor` = 3). Each candidate carries `keepPpm` = min(floor(u(256c + 128 + k) × 10⁶), 999,999), an integer uniform on 0..999,999.

- **The keep rule:** a candidate is kept iff `keepPpm < U`, where U is the power-weighted unrest in ppm at the candidate's time, in [0, 1,000,000]. So P(keep) = U / 10⁶ exactly (to the 2^-53 grain of the source). **[Q185]** A U outside [0, 10⁶] is `Err(BadUnrest(t, U))`, not clamped. The first version clamped it, which would have hidden a kernel bug as a plausible keep rate.
- **U = 0 keeps nothing**, so the result is the base stream exactly, bit for bit (UH-6). **U = 10⁶ keeps every candidate** (`keepPpm` ≤ 999,999), so the total rate is 4 × base: 1/50 y for Earth (SD-14; UH-7, UH-S3).
- **How U is supplied.** U at a candidate's time depends on the kernel's commits before it (a revolution halves the winners' unrest, parent §6.1). A function of time fixed before the call cannot see commits made during it. So the package exposes the candidates and a pure keep test, and the kernel walks them in time order, merged with the base events, computing U from its view at each candidate:

      unrestCandidates(uU, rate, t0, t1) -> Result[[Candidate], StreamError]     [Q185]
      keeps(c, unrestPpm) -> Result[bool, StreamError]                          [Q185]
      keptUpheaval(c) -> Upheaval

  For callers whose U is already a function of time (the tests, and any world whose unrest does not move inside the window), `upheavalsWithUnrest(u, uU, rate, unrestAt, t0, t1)` does the walk with `unrestAt: (float) -> int`. Each candidate's decision depends only on its own fixed `keepPpm` and U at its own time, so window consistency carries over (UH-8), provided the kernel's U(t) is itself path-independent (the parent's AC-W4). **[Q185]** Its errors, in order: the base stream's, then the candidates', then the first candidate in time order whose U is out of range (`BadUnrest`). It asks `unrestAt` only after both streams are `Ok` (§3 gives the law this satisfies).

### 7. The API (module `sunholo/worlds/history`, all pure)

Added to `history.ail`, so firewall R3 covers them with no change (V17). Every 0.6.0 export keeps its signature and its bits.

```ailang
-- Types (§4)
export type UpheavalKind = Disaster | Revolution | Schism | Coup | Strike deriving (Eq)
export type Origin = BaseStream | UnrestStream | Injected deriving (Eq)
export type Upheaval = { t: float, kind: UpheavalKind, hPpm: int, origin: Origin }
export type Candidate = { t: float, kind: UpheavalKind, hPpm: int, keepPpm: int }
-- [Q185] Errors (§5)
export type Draw = CountDraw | PositionDraw | KindDraw | KeepDraw deriving (Eq)
export type Endpoint = Start | End deriving (Eq)
export type StreamError = InvalidUniform(int, int, Draw) | NonFiniteEndpoint(Endpoint)
                        | ReversedWindow(float, float) | BadRate | OversizedWindow(float)
                        | BadUnrest(float, int) deriving (Eq)

-- Constants (Design values marked; the rest fix the construction)
export pure func upheavalCellYr() -> float = 128.0
export pure func upheavalCap() -> int = 64
export pure func upheavalGrid() -> int = 1048576                  -- 2^20 positions a cell
export pure func upheavalDomainYr() -> float = 1099511627776.0    -- 2^40
export pure func maxUpheavalSpanYr() -> float = 1048576.0         -- 2^20 years, 8,193 cells at most [Q185]
export pure func maxUpheavalRatePerYr() -> float = 0.03125        -- 1/32
export pure func referenceUpheavalRatePerYr() -> float = 0.005    -- Earth, Design (OQ-S4)
export pure func unrestFactor() -> int = 3                        -- SD-14
export pure func unrestScale() -> int = 1000000                   -- S, ppm
export pure func revolutionShare() -> float = 0.5                 -- Design (OQ-U1)
export pure func disasterHitPpm() -> int = 300000                 -- D-198
export pure func revolutionHitPpm() -> int = 500000               -- D-198

-- [Q185] Every stream-producing function returns a Result (§5).
-- The base stream: every event of the source's process in [t0, t1), in time order.
export pure func upheavalStream(u: (int) -> float, ratePerYr: float, t0: float, t1: float) -> Result[[Upheaval], StreamError]
-- The same, clipped to a history's technological span [techT, endT); Ok([]) for a world with no mind.
export pure func upheavalsIn(h: History, u: (int) -> float, ratePerYr: float, t0: float, t1: float) -> Result[[Upheaval], StreamError]
export pure func mindSpan(h: History) -> Option[(float, float)]
-- The unrest stream (§6).
export pure func unrestCandidates(u: (int) -> float, ratePerYr: float, t0: float, t1: float) -> Result[[Candidate], StreamError]
export pure func keeps(c: Candidate, unrestPpm: int) -> Result[bool, StreamError]
export pure func keptUpheaval(c: Candidate) -> Upheaval
export pure func upheavalsWithUnrest(u: (int) -> float, uUnrest: (int) -> float, ratePerYr: float,
                                     unrestAt: (float) -> int, t0: float, t1: float) -> Result[[Upheaval], StreamError]
-- Records the kernel adds, and a stable time-ordered merge (ties: the first list's first).
export pure func injected(t: float, kind: UpheavalKind, hPpm: int) -> Upheaval
export pure func mergeUpheavals(a: [Upheaval], b: [Upheaval]) -> [Upheaval]
-- [Q185] The same on results: the first Err (a's before b's), else Ok of the merge / of a ++ b (§3's ⊕).
export pure func mergeStreams(a: Result[[Upheaval], StreamError], b: Result[[Upheaval], StreamError]) -> Result[[Upheaval], StreamError]
export pure func appendStreams(a: Result[[Upheaval], StreamError], b: Result[[Upheaval], StreamError]) -> Result[[Upheaval], StreamError]
```

Notes:
- **The name.** The parent and OQ-S4 write `upheavalsIn(h, key, t0, t1)`. Here the key is the source `u` (§1) and the rate is an argument, since it is per world and Design. Earth has no `worlds` History (its fate is `earth-fate-home.md` §2), so the sim calls `upheavalStream` for Earth: "Earth's stream is the same function with Earth's key" (OQ-S4).
- **The span.** `upheavalsIn` clips to [techT, endT): upheavals of a technological civilisation, the only kind that beams or answers (D-198). Whether pre-tech centuries should have them too is OQ-U3. The clip is an intersection of half-open intervals, so §3 still holds. **[Q185]** It runs §5's checks on the caller's (t0, t1, rate) first, then calls `upheavalStream` on [max(t0, techT), min(t1, endT)). An `Err` from that call is returned as it is. An empty intersection, or a history with no mind, is `Ok([])` and reads no cell.
- **`mergeUpheavals` stays on plain lists** because it cannot fail. The kernel uses it for its own injected records, and uses `mergeStreams` when either side is a stream's result.
- **Contracts.** `ensures` on `upheavalStream` and `unrestCandidates`: for an `Ok` result, every t in [t0, t1), the list sorted by t, every `hPpm` in {300,000, 500,000}, every `keepPpm` in [0, 999,999] [Q185]. Transcendental calls make these runtime assertions, not SMT proofs, as the package's AGENT.md already says of its other contracts.
- **The test source.** `upheaval_test.ail` defines `testSource(key) = \i. unit53(splitmix64(mix64(key), i))`, with `mix64`, `splitmix64`, `shr` and `unit53` copied from `sim/rng.ail` (V7) into the test file only (a package must not import game code; a test helper is not a public module, so the no-RNG statements stay true). It is `keyed`'s construction with the state `mix64(key)`.

## Check rows

Values from a scratch spike (`python3 -I /tmp/uh185/spike*.py`, stdlib only, untracked; V20). **[Q185]** It was revised as `spike4.py` and `spike5.py` (V27), which implement §2 to §6 independently of AILANG with this revision's `Result` semantics, half-open cell enumeration and span bound. Every value the first version tabled was recomputed: none moved. The error, span and edge values below are new. A list result below is the `Ok` value; an error is written `Err(…)` in full. The oracle (§Oracle) recomputes every row. Ids **UH-** are free in this repo, the package tree and a design-repo clone (V15). "Key n" means `testSource(n)`; the rate is 0.005 per year unless stated; λ = 0.64.

**Deterministic rows** (exact; event times are exact multiples of 2^-13; R = Revolution, D = Disaster):

| Row | Call | Expected | How computed |
|---|---|---|---|
| UH-1 | the constants | 128.0, 64, 1048576, 2^40, **1048576.0** [Q185], 0.03125, 0.005, 3, 1000000, 0.5, 300000, 500000 | §7 |
| UH-2 | [Q185] the checks of §5: `upheavalStream(key 185, rate, t0, t1)`, rate 0.005 unless stated | (10, 10) → `Ok([])`; (10, 5) → `Err(ReversedWindow(10.0, 5.0))`; (NaN, 10), (−inf, 0) and (NaN, NaN) → `Err(NonFiniteEndpoint(Start))`; (0, +inf) and (5, NaN) → `Err(NonFiniteEndpoint(End))`; over [0, 1024) and over (10, 10), rate 0, −0.005, NaN, +inf and 0.03125000001 → `Err(BadRate)` (an empty window does not excuse a bad rate); precedence: (NaN, 5) with rate NaN → `Err(NonFiniteEndpoint(Start))`, (10, 5) with rate NaN → `Err(ReversedWindow(10.0, 5.0))`. The span: [0, 2^20) → `Ok`, 5,321 events (8,192 cells); [−0.5, 2^20 − 0.5) → `Ok`, 5,321 events (8,193 cells, the most a call reads); [0, 2^20 + 1) → `Err(OversizedWindow(1048577.0))`; [0, 1e300) → `Err(OversizedWindow(1099511627776.0))` (the clamped span); [2^40 − 2^20, 2^40 + 1000) → `Ok`, 5,284 events (clamped span exactly 2^20); [2^40 − 2^20 − 1, 2^40 + 1000) → `Err(OversizedWindow(1048577.0))`; [2^41, 2^42) → `Ok([])` (wholly outside the domain) | spike4 |
| UH-3 | `upheavalStream(key 185, 0.005, 0, 1024)` | `Ok`, reading cells 0 to 7 only [Q185], 6 events: 181.5513916015625 R, 301.3450927734375 D, 505.6673583984375 R, 585.2152099609375 D, 701.6497802734375 D, 999.13671875 R; all `BaseStream`; hPpm 500000 for R, 300000 for D | spike |
| UH-4 | `upheavalStream(key 185, 0.005, −1000, 3000)` | `Ok`, 20 events, beginning −901.2489013671875 R, −653.267333984375 R, −299.5086669921875 D, −7.6219482421875 D, then UH-3's six, then 1108.0487060546875 D, 1266.8603515625 D, 1344.5660400390625 D, 1481.1541748046875 R, 1783.441650390625 D, 1823.9688720703125 D, 1892.7288818359375 D, 2252.862060546875 R, 2290.8626708984375 D, 2816.9869384765625 R | spike |
| UH-5 | concatenation: UH-4's result = `stream(−1000, t1) ⊕ stream(t1, 3000)` for t1 in {−1000, 0, 128, 256, 181.5513916015625 (an event's own time), 181.5513916015625 + 2^-13, 777.7, 3000}. **[Q185] With faults:** for key 185's source with NaN at index 256, 257, 321, 0, 1024, 2304, or at both 256 and 1024, and the cuts (t0, t1, t2) = (−1000, 0, 3000), (0, 128, 1024), (0, 181.55…, 1024), (100, 130, 300), (0, 0, 1024), (0, 1024, 1024), (129, 300, 2000): `stream(t0, t2) == stream(t0, t1) ⊕ stream(t1, t2)` (error included), the same for `unrestCandidates` (key 186's source, same faults), and for `upheavalsWithUnrest` at U = 250,000 the same `Ok` values and the same `Err`-ness | equal, all 8; 56 fault cases hold | spike4 (asserted) |
| UH-6 | U = 0: `upheavalsWithUnrest(key k, key k + 10⁶, 0.005, \t. 0, 0, 1024)` = `upheavalStream(key k, 0.005, 0, 1024)` | equal (both `Ok`) for k = 1..1,000 | §6 |
| UH-7 | `unrestCandidates(key 186, 0.005, 0, 1024)` | `Ok`, 13 candidates (t, kind, keepPpm): (31.9552001953125, R, 887847), (132.9930419921875, R, 738684), (169.6968994140625, D, 574861), (211.4378662109375, D, 233264), (236.2086181640625, D, 854253), (261.076416015625, R, 841340), (324.3480224609375, D, 228885), (412.268798828125, R, 428742), (423.083740234375, D, 919698), (570.0528564453125, D, 8878), (598.56982421875, D, 316174), (600.5240478515625, R, 230660), (798.0426025390625, D, 831061). With U = 10⁶ all 13 are kept: `upheavalsWithUnrest(key 185, key 186, …, \t. 1000000, 0, 1024)` has 19 events | spike |
| UH-8 | thinning with U = 250,000: `upheavalsWithUnrest(key 185, key 186, 0.005, \t. 250000, 0, 1024)` | `Ok`, 10 events in order: 181.55 R base, 211.44 D unrest, 301.35 D base, 324.35 D unrest, 505.67 R base, 570.05 D unrest, 585.22 D base, 600.52 R unrest, 701.65 D base, 999.14 R base (full times as UH-3, UH-7). U(t) = 0 before 500 and 10⁶ from 500: 10 events (the 6 base plus 570.05, 598.57, 600.52, 798.04). Cut at t1 = 324.3480224609375 and at 600: the halves concatenate to the same list | spike |
| UH-9 | [Q185] **errors, one per draw** (replaces the first version's silent drop), on sources patched at one index (or more), with results inline | Key 185's cell 1 has count 1; key 186's cell 0 has count 1. (a) `upheavalStream(key 185 patched, 0.005, 0, 1024)` with index 256 (cell 1's count) = NaN → `Err(InvalidUniform(1, 256, CountDraw))`; index 256 = 1.0 → the same; index 257 (position) = NaN → `Err(InvalidUniform(1, 257, PositionDraw))`; index 321 (kind) = −0.25 → `Err(InvalidUniform(1, 321, KindDraw))`; a source returning 1.0 everywhere → `Err(InvalidUniform(0, 0, CountDraw))`. (b) `unrestCandidates(key 186 patched, 0.005, 0, 1024)` with index 0 = NaN → `Err(InvalidUniform(0, 0, CountDraw))`; 1 = NaN → `(0, 1, PositionDraw)`; 65 = 2.0 → `(0, 65, KindDraw)`; 129 = NaN or 1.0 → `Err(InvalidUniform(0, 129, KeepDraw))`. (c) Controls, indices never read: in (a), index 258 (slot 2 > count), 322 (its kind) or 456 (reserved) = NaN → `Ok` with UH-3's 6 events; in (b), index 130 = NaN → `Ok` with UH-7's 13. (d) The boundary (§3): index 256 = NaN over [0, 128) → `Ok([])` (cell 1 is not read); over [0, 128 + 2^-13) → `Err(InvalidUniform(1, 256, CountDraw))`. (e) Propagation: `upheavalsWithUnrest(…, \t. 250000, 0, 1024)` with the base source's index 256 = NaN → `Err(InvalidUniform(1, 256, CountDraw))`; with the unrest source's 129 = NaN → `Err(InvalidUniform(0, 129, KeepDraw))`; with both → the base's; `upheavalsIn(h of UH-12, key 185 with 256 = NaN, 0.005, −1000, 3000)` → `Err(InvalidUniform(1, 256, CountDraw))`; `mergeStreams(Err(e1), Err(e2))` = `Err(e1)`, `mergeStreams(Ok(UH-3), Err(e2))` = `Err(e2)`, the same for `appendStreams`. (f) `BadUnrest`: `upheavalsWithUnrest(key 185, key 186, 0.005, \t. 1000001, 0, 1024)` → `Err(BadUnrest(31.9552001953125, 1000001))`; `\t. −1` → `Err(BadUnrest(31.9552001953125, −1))`; U = 250,000 before 500 and 2,000,000 from 500 → `Err(BadUnrest(570.0528564453125, 2000000))` (the first candidate in time order at or after 500); `keeps(c, 1000001)` → `Err(BadUnrest(c.t, 1000001))`, `keeps(c, 1000000)` → `Ok(true)` | spike4 |
| UH-10 | the domain (§2's index bound) [Q185] | `stream(2^40 − 256, 2^40 + 1000)` = `stream(2^40 − 256, 2^40)`: both read cells 2^33 − 2 and 2^33 − 1 only, `Ok`, 3 events: 1099511627532.771484375 D, 1099511627562.153076171875 D, 1099511627762.760986328125 R. The top cell at the cap rate, `stream(key 185, 1/32, 2^40 − 128, 2^40)`: `Ok`, 4 events, 1099511627648.1253662109375 D, 1099511627729.5848388671875 D, 1099511627762.760986328125 R, 1099511627765.6422119140625 R; each × 2^13 is an integer ≤ 2^53 − 1 (the largest grid point is (2^53 − 1)/2^13 = 1099511627775.9998779296875). The bottom: `stream(−2^40 − 1000, −2^40 + 256)` reads cells −2^33 and −2^33 + 1, `Ok`, 1 event: −1099511627573.3978271484375 D | spike4, spike5 |
| UH-11 | the count and the cap, on one cell [0, 128) (only cell 0 is read [Q185]) with a crafted source (index 0 returns u0; every other index 0.5, so every event sits at 64.0 and is a Disaster) | rate 0.005: u0 = 0.0 → 0 events, 0.6 → 1, 0.9 → 2, 0.99 → 3; rate 1/32 (λ = 4): u0 = 0.999999999 → 21 events; u0 = 1 − 2^-53 → 64 (the cap; F(63) saturates 3 ulps below 1) | spike; the last value rests on float saturation, so the oracle reports it but it is held to VM = interpreter (UH-14), not to the oracle |
| UH-12 | the history clip: h = `historyOf(allTech(), true, us())` from `history_test.ail` (techT 0, endT 10,000; V23) | `upheavalsIn(h, key 185, 0.005, −1000, 3000)` = `Ok` of UH-4's 16 events from 181.55 on (spike5: 16, first 181.5513916015625, last 2816.9869384765625); `mindSpan(h)` = Some((0.0, 10000.0)); a barren history (habitable false) gives `Ok([])` and None; [Q185] a barren history with (NaN, 10) → `Err(NonFiniteEndpoint(Start))` and with [0, 2^20 + 1) → `Err(OversizedWindow(1048577.0))` (the caller's window is checked before the clip) | V2, V23 |
| UH-13 | `mergeUpheavals` | merging UH-3's list with `[injected(301.3450927734375, Coup, 500000), injected(2000.0, Schism, 300000)]` gives 8 records; at 301.345… the base Disaster comes before the Coup; the Schism is last | §7 |
| UH-14 | VM = interpreter | every row above, the error rows of UH-2 and UH-9 included [Q185], passes under `ailang test` and `ailang test --strict-bytecode` | V5, V22 |

**Statistical rows** (each a fixed set of keys, so they cannot flake; each value is deterministic and the oracle reproduces it exactly, while the test asserts the 4σ bound):

| Row | What | N | Expected | sd | Bound (4σ) | Observed (spike) |
|---|---|---|---|---|---|---|
| UH-S1 | mean count in [0, 200) at 1/200 y | keys 1..10,000 | 1.0 | 0.01 | ±0.04 | 0.9993 |
| UH-S2 | share of keys with no event in [0, 200) | keys 1..10,000 | e⁻¹ = 0.367879 | 0.004822 | ±0.01929 | 0.3650 |
| UH-S3 | mean total in [0, 200) at U = 10⁶ (base key k, unrest key k + 10⁶) | 10,000 | 4.0 | 0.02 | ±0.08 | 4.0409 |
| UH-S4 | kept share of unrest candidates at U = 250,000, [0, 1000) | keys 10⁶+1..10⁶+2,000; M = 30,318 candidates | 0.25 M = 7,579.5 | √(0.1875 M) = 75.40 | ±301.6 | 7,529 |
| UH-S5 | Revolution share of base events, [0, 1000) | keys 1..2,000; 10,066 events | 0.5 × 10,066 = 5,033 | √(0.25 × 10,066) = 50.16 | ±200.7 | 5,121 |
| UH-S6 | mean count in [100, 156), straddling the boundary at 128 | keys 1..10,000 | 56 × 0.005 = 0.28 | 0.005292 | ±0.02117 | 0.2817 |

S4 and S5 use the realised M (or event count) in the bound, so the bound is exact for the binomial given M. The largest deviation is S3's 2.0σ.

## Oracle

`tools/world_upheavals_ref.py` in the game repo: stdlib only, role `oracle` in `tools/python-allowlist.txt` (one new line, V16).
- It implements `mix64`, `splitmix64` and `unit53` with 64-bit masks (the test source), and §2 to §6 from this doc's text alone, not from the AILANG source.
- `--check` recomputes UH-1 to UH-13 and UH-S1 to UH-S6 and compares each with the value written in this doc (exact for the deterministic rows and for the S rows' observed values), exiting 1 on any mismatch. [Q185] It models results as `Ok`/`Err` with the six causes of §5. It recomputes every error value of UH-2 and UH-9, the span and edge values of UH-2 and UH-10, and UH-5's 56 fault cases, and asserts that no cell outside floor(t0/128) .. ceil(t1/128) − 1 is read.
- **The exp guard.** Python's `math.exp` comes from the C library and Go's `math.Exp` from Go, so they may differ by one unit in the last place. A count could then differ only if a uniform lay within about 10⁻¹⁶ of a CDF threshold. The oracle records the smallest |u0 − F(k)| over every cell it evaluates and fails if it is below 10⁻¹². The spike's smallest was 9.1 × 10⁻⁵ over the deterministic rows and 1.2 × 10⁻⁶ over all the statistical rows (V20). UH-11's last case is exempt and is held to VM = interpreter instead.
- It is a harness for no pipeline step and writes nothing.

## Release: `sunholo/worlds` 0.7.0

- **Additive.** Every 0.6.0 export keeps its signature and returns the same bits. How that is tested:
  1. every 0.6.0 test file is unchanged (`git diff --stat f902da2 -- '*_test.ail'` lists only the new `upheaval_test.ail`) and passes;
  2. `history.ail` loses no line except its import lists (`git diff --numstat f902da2 -- history.ail`: at most 3 deletions, the `std/math`, `std/list` and `std/option` import lines, which gain names);
  3. `_smoke.ail` and `unchanged_probe_test.ail` (`--entry unchangedProbe`) print byte-identical output on the strict VM in the published 0.6.0 tree (`~/.ailang/cache/registry/sunholo/worlds/0.6.0`, whose `history.ail` equals the build base, V13) and in the 0.7.0 tree (`cmp`). [Q185] Both files exist in both trees and run (V24). The exact commands: `ailang run --strict-bytecode --entry unchangedProbe unchanged_probe_test.ail` and `ailang run --strict-bytecode --caps IO --entry main _smoke.ail` (`main` declares `{IO}`). The registry tree has no `ailang.lock`, so it is copied to a scratch directory and given the clone's `ailang.lock` (its `ailang.toml` is identical) before it runs. The cache itself is never written. On 0.6.0 the two trees already match: probe 311,423 bytes, smoke 17 lines (1,638 bytes), `cmp` silent.
- **CHANGELOG** `## 0.7.0`: the stream, the unrest thinning, the record, the constants and their Design status, the cap and its probabilities, the source contract, [Q185] the `StreamError` causes, the span bound and how to split a longer span.
- **`ailang.toml`:** version 0.7.0; `[release] kind = "feature"` with the comment "0.7.0: keyed upheaval stream and unrest thinning from caller-supplied uniform sources (LL-5, D-208); additive, 0.6.0 bits unchanged"; `ai_summary` gains one sentence and keeps "No RNG or I/O in public modules" (still true). The brief's "minor" is this field's `feature`: the field takes security | fix | feature | breaking (V12).
- **`AGENT.md`:** the `history` paragraph gains the source's index layout (§2), so other callers key it the same way, [Q185] and the error contract: `Ok([])` only for a valid empty window, and callers must propagate an `Err`, never treat it as no upheavals (§5).
- **Quality and lock:** `ailang pkg quality` exits 0 (no PUB gates); `ailang lock --check` passes (no dependency change).
- **[Q185] Publish: last, after a dry run and the independent evaluation.** The basis is Mark's standing approval of 2026-10-13, "you can publish and are always allowed to publish", which covers the sunholo packages (never `crew_lab`). The loop has published under it before: iteration 184 published `sunholo/observe` 0.10.0 and recorded "Standing package-publish approval (Mark, 2026-10)" in its log (`dc86d17c`, V26). Iteration 182 (`sunholo/relativity` 0.15.0, `sunholo/observe` 0.9.0) is the controller's measurement and was not re-read here. D-208 accepted OQ-M8 ("unrest raises upheavals up to 4× through a second keyed stream, package first"), and the charter's LL-5 row lists "Tests, CHANGELOG, publish" as the item's scope (V19, V26). The package's `README.md:25` ("Publication is an attended handoff") and `AGENT.md:354` ("Packages remain unpublished until the attended release handoff") predate the standing approval (V18). The publish commit cites the approval, D-208 and LL-5. For the record, V26 also quotes two older charter passages: the Guardrails' "Other packages or registries need Mark" (written with the 2026-09-27 relativity grant) and D-172's iteration-109 note that the loop did not then assume the 2026-10-13 remark. The controller's ruling for this revision is that the standing approval applies, as it did in iteration 184. The order is fixed: every gate in §Acceptance criteria (AC-U1 to AC-U7) and the independent evaluation (generator ≠ judge, 70 or more) pass first. Then `ailang publish --dry-run` (a real flag on v1.0.0: it builds the tarball, runs the quality report, and says "Tarball ready but not uploaded", V5). Only then the real publish, through the `ailang-publish` shell wrapper that supplies the registry key, as iteration 184 did (a bare `ailang publish` refuses without a key, V26). OQ-U4 is closed.

## Acceptance criteria

All commands run with the pinned `ailang` v1.0.0 (V1). Package commands run in `packages/worlds` of the ailang-packages clone.

| # | Criterion | Command |
|---|---|---|
| AC-U1 | UH-1 to UH-13 hold exactly; UH-S1 to UH-S6 hold to their 4σ bounds | `ailang test upheaval_test.ail` |
| AC-U2 | VM = interpreter: the same file passes on the strict bytecode VM (UH-14) | `ailang test --strict-bytecode upheaval_test.ail` |
| AC-U3 | The whole package type-checks, including STRICT_FALLBACK_001, and every test passes with no new failure against 0.6.0 | `ailang check --package .` · `ailang test --package .` |
| AC-U4 | Additive: 0.6.0 tests unchanged; `history.ail` loses only import lines; `_smoke.ail` and the unchanged probe are byte-identical to published 0.6.0 on the strict VM | `git diff --stat f902da2 -- '*_test.ail'` · `git diff --numstat f902da2 -- history.ail` · `ailang run --strict-bytecode --entry unchangedProbe unchanged_probe_test.ail > a` in both trees, `cmp a b`; `ailang run --strict-bytecode --caps IO --entry main _smoke.ail` likewise (the registry tree copied to scratch with the clone's `ailang.lock`, V24) [Q185] |
| AC-U5 | Quality gate clean; the lock is current | `ailang pkg quality .` (exit 0) · `ailang lock --check` |
| AC-U6 | The oracle reproduces every row, with the exp guard above 10⁻¹² | `python3 tools/world_upheavals_ref.py --check` (game repo) |
| AC-U7 | The oracle is allowlisted as `oracle` | `make python-guard` (game repo) |
| AC-U8 | [Q185] Released, **last**: only after AC-U1 to AC-U7 and the independent evaluation pass. Version 0.7.0, `kind = "feature"`, CHANGELOG `## 0.7.0`, dry run clean, published under the standing approval (§Release) | `grep -n '^version\|^kind' ailang.toml` · `grep -n '## 0.7.0' CHANGELOG.md` · `ailang publish --dry-run` (exit 0, "Tarball ready but not uploaded", no gates) · then `ailang-publish` · `ailang pkg info sunholo/worlds` lists 0.7.0 |

## Sub-milestones and estimates

| M | What | LOC | Time | Depends on |
|---|---|---|---|---|
| **M1** | `upheaval_test.ail` first (UH-1 to UH-14, UH-S1 to UH-S6, failing), then `history.ail` additions; the oracle and its allowlist line; CHANGELOG, toml, AGENT.md; quality, lock check (AC-U1 to AC-U7). [Q185] Publish (AC-U8) only after the independent evaluation passes | 600–850 (with the oracle) [Q185] | 110 min | none |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The statistical rows are slow (10,000 keys × 2 cells × a few hashes) | About 10⁵ source calls in all. [Q185] Measured cost (V25): about 3.4 × 10⁵ source calls take 0.3 s on the strict VM and 8.4 s on the interpreter, so the rows should take a few seconds, the interpreter being the slow side. If a row takes over 10 s on either, cut N to 2,500 and widen the bound to the new 4σ (stated in the row). |
| [Q185] A caller needs a window longer than 2^20 years | `Err(OversizedWindow)`, never a truncated list. The kernel splits the span into consecutive calls joined with `appendStreams`, exact by §3's law. The bound can rise in a later minor version if a measured need appears, because the law makes any split equivalent. |
| [Q185] A kernel maps an `Err` to "no upheavals" | §5 states the requirement for the parent's WM3 sprint (propagate, never substitute). The package can only make the error impossible to miss: a `Result`, not a list. |
| `ailang pkg quality` flags exported functions with function-typed parameters | None expected (V6 shows they compile and run). If a PUB gate fires, report it upstream (`ailang messages`) and do not publish until it is resolved. |
| libm and Go `exp` differ in the last bit | The oracle's exp guard (§Oracle); the VM and the interpreter both use Go's. |
| A caller's source is poor (not uniform, or correlated across indices) | The source contract (§1); the sim's source is `keyed`, which already has an oracle (`tools/rng_ref.py`). |
| Version clash: ailang-packages `main` has `worlds` 0.3.1; 0.4.0–0.6.0 were published from branches (V14) | Build on `feat/worlds-0.7.0-upheavals` from `worlds/star-age` `f902da2`, as 0.6.0 was; no other remote `worlds` branch claims 0.7.0 (V14). |

## Conflict surface

- **ailang-packages, `packages/worlds`:** `history.ail` (additions; import lines extended), new `upheaval_test.ail`, `CHANGELOG.md`, `ailang.toml` (version, release kind, `ai_summary`), `AGENT.md` (the `history` paragraph). `ailang.lock` unchanged.
- **Exports added:** 7 types (`UpheavalKind`, `Origin`, `Upheaval`, `Candidate`, and [Q185] `Draw`, `Endpoint`, `StreamError`) and 23 functions (12 constants, `maxUpheavalSpanYr` among them, and 11 others, `mergeStreams` and `appendStreams` among them) in `sunholo/worlds/history` (§7). No export removed or changed. `history.ail` gains the import `std/result (Result, Ok, Err)` (a new import line, not a deletion).
- **This repo:** `tools/world_upheavals_ref.py` (new) and one line in `tools/python-allowlist.txt`. No `sim/` change: `sim/ailang.toml:46` stays at 0.6.0 (V13) until the attended pin PR.
- **Parallel work:** LL-3 (`social_dynamics`) and LL-6 (`crew_core`) touch other packages. The parent's WM3 consumes this API; its two open kernel objections do not change it.

## Open questions for Mark

| # | Question | Recommendation |
|---|---|---|
| OQ-U1 | **Kind split.** Half revolutions (h 0.5) and half disasters (h 0.3)? Earth then loses on average 0.4 of its support per upheaval. | Accept 0.5 (Design). |
| OQ-U2 | **Other worlds' rates.** Earth is 1/200 y (Design). Should each civilisation draw its own rate, for example from its stability axis (parent §1.1), capped at 1/32 y? | The kernel's question (WM3); the package takes any rate up to 1/32 y. |
| OQ-U3 | **Which span.** Upheavals only while a world is Technological ([techT, endT)), or from PreTech? | Technological only: only then does a world beam or answer. |
| ~~OQ-U4~~ | **Closed [Q185].** Publishing `worlds` 0.7.0 rests on Mark's standing approval of 2026-10-13 for the sunholo packages, as iteration 184's publication of `observe` 0.10.0 did. It runs last, after the dry run and the independent evaluation (§Release). The publish commit records the basis. | — |

## Deliverables

1. `sunholo/worlds` 0.7.0 published: `history.ail` additions, `upheaval_test.ail`, CHANGELOG, toml, AGENT.md.
2. `tools/world_upheavals_ref.py` and its allowlist line in this repo.
3. The sprint JSON and an evaluation by a different model (generator ≠ judge), as for LL-3 and LL-4.

## Verification log

Run on 2026-12-18 in the clones named in the Status line. `A` = `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`; `P` = `ll5-iter185/pkgs/packages/worlds`.

| # | Claim | Command | Observed |
|---|---|---|---|
| V1 | The pinned AILANG is v1.0.0 | `$A --version` | `AILANG v1.0.0`, commit `32083c8` |
| V2 | worlds 0.6.0 `history` exports, with lines; half-open epoch boundaries | `grep -n export $P/history.ail` | `:7` `PlanetState`, `:8` `Mind`, `:9` `History`, `:16`–`:20` `preTechLeadLoYr`, `preTechLeadHiYr`, `collapseShare`, `ecocideShare`, `transcendenceShare`, `:33` `historyOf`, `:51` `stateAt`, `:59` `epochs`; `:58` comment "Boundaries are [start,nextStart)". Times are float years (`Mind` fields `float`) |
| V3 | No upheaval symbol exists in the package yet | `grep -rni upheaval --include=*.ail --include=*.md --include=*.toml $P` beside the control `grep -c historyOf $P/history.ail` | no output; control `1` |
| V4 | The package's no-RNG statements | `grep -n "no RNG" history.ail`; `grep -n "Callers own" AGENT.md`; `grep -n "No RNG" ailang.toml` | `history.ail:27` "Invalid/short vectors fail closed; no RNG and no fallback draw stream."; `AGENT.md:7` "Callers own and key their RNG."; `ailang.toml:16` (the `ai_summary` field, not `description`) "No RNG or I/O in public modules" |
| V5 | The real test, check, quality and lock flags | `$A test --help`; `$A check --help`; `$A pkg quality --help`; `$A lock --help`; `$A publish --help` | `test`: `--package`, `--bytecode`, `--strict-bytecode` ("As --bytecode, but a body the VM cannot run fails its test"); `check`: `-package`, `-strict-bytecode`; `pkg quality [--json] [--strict] [--no-run] [<package-dir>]`, exit 2 on PUB gates; `lock [--check]`; `publish [--key-file PATH] [--dry-run]`; [Q185] `$A publish --dry-run` on a scratch copy of the build base (`/tmp/uh185/trees/clone`): exit 0, the quality report (`compile: ✓ 28 files`, `release: kind feature changelog_section true`), then "⚠ Dry run complete. Tarball ready but not uploaded. Publishing credentials were not loaded or verified." |
| V6 | Function-typed parameters, `exp`, `floor`, `floatToInt` and the finiteness test run alike on the strict VM and the interpreter; std/math has no `isInfinite` | scratch `/tmp/uh185/probe_test.ail`: `$A test --strict-bytecode probe_test.ail`, `$A test probe_test.ail`; `$A docs std/math` | both: 2 passed, 0 failed (`applyAt(u: (int) -> float, i)`, a lambda with a negative index, `exp(0.0) == 1.0`, `floatToInt(floor(-2.5)) == -3`, `x - x == 0.0` false for NaN and ±inf). A first version importing `isInfinite` failed with `IMP010: symbol 'isInfinite' not exported by 'std/math'`; the docs list `exp(float) -> float`, `floor(float) -> float`, `floatToInt(float) -> int` (truncates), `isNaN(float) -> bool` |
| V7 | `sim/rng.ail` signatures | `grep -n func sim/rng.ail` | `:34` `shr(x: int, k: int) -> int`, `:37` `mix64(z0: int) -> int`, `:43` `splitmix64(state: int, n: int) -> int` = `mix64(state + (n + 1) * golden())`, `:70` `top53(v: int) -> int`, `:74` `idHash(s: string) -> int` (FNV-1a), `:78` `keyed(seed, domain, key, n) -> int` = `splitmix64(mix64(mix64(seed) ^ domain) ^ key, n)`, `:82` `unit53(v: int) -> float` = `top53(v) / 2^53` |
| V8 | How the game keys a draw | `sed -n 185,195p sim/loop/truth.ail`; `grep -n 'keyed(' sim/loop/truth.ail` | `:189` `fateDraw: unit53(keyed(seed, 0x666174, idHash("fate"), 1))`; `:278` `unit53(keyed(seed, 0x686f6c65, idHash("pass"), 0))` |
| V9 | The loop's clocks are float years | `grep -n "export type Clocks" -A 8 sim/loop/*.ail` | `sim/loop/types.ail:401` `Clocks = { shipYears: float, earthYears: float, … }` |
| V10 | The parent's text this doc implements | `sed -n` on `design_docs/planned/r3/loop-world-minds.md` | `:263`–`:270` §4.1 (commits only at events; views never stored; "Upheaval hits (×(1 − h)) are uniform too"); `:324` §6.1 "Upheavals come from `worlds.history.upheavalsIn(h, key, t0, t1)` … candidates at 3 × the base rate, each kept with probability U(t)/S … at most 4 × base (SD-14)"; `:325` "0.3 for a disaster, 0.5 for a revolution"; `:328` the record `{ world, t, kind: disaster\|revolution\|schism\|coup\|strike, h }`; `:550` SD-14 "U = 0: the base stream exactly; U = 10⁶: 4/200 = 1/50 y"; `:578` "`worlds` 0.7.0 adds `history.upheavalsIn` (loop-tech OQ-S4) and a keyed second stream for unrest thinning"; `:603` AC-W2, `:606` AC-W5; `:656` OQ-M8 |
| V11 | loop-tech's D-198 row and OQ-S4 | `git show 60f83a0e:design_docs/planned/r3/loop-tech.md`, lines 192 and 495 | `:192` "Upheaval … σ ← σ · (1 − h), h by severity (Design: 0.3 disaster, 0.5 revolution) \| a keyed stream on X's clock (OQ-S4)"; `:495` OQ-S4 "… one severe upheaval per 200 years for Earth … Yes, package first: histories have one home. Earth's stream is the same function with Earth's key." |
| V12 | Release kinds | `grep -n '^kind' $P/ailang.toml`; `grep -h '^kind' */ailang.toml \| sort \| uniq -c` in `pkgs/packages` | worlds `:22` `kind = "feature"   # 0.6.0: …; additive, 0.5.0 bits unchanged. security \| fix \| feature \| breaking`; across packages only `breaking`, `feature`, `fix` occur |
| V13 | worlds 0.6.0 is published and the build base equals it; the sim pins 0.6.0 | `ls ~/.ailang/cache/registry/sunholo/worlds/`; `cmp ~/.ailang/cache/registry/sunholo/worlds/0.6.0/history.ail $P/history.ail`; `grep -Hn sunholo/worlds sim/ailang.toml` | versions 0.1.0 … 0.6.0; `cmp` silent (identical); `sim/ailang.toml:46` `"sunholo/worlds" = "0.6.0"` |
| V14 | The build branch, its base, and other worlds branches | `git -C pkgs log -1 --oneline`; `git rev-parse --abbrev-ref HEAD`; `git branch -r \| grep -i world`; `git show origin/main:packages/worlds/ailang.toml \| grep -m1 version` | `f902da2 worlds 0.6.0: a star's age gates life's stages (D-193)` on `feat/worlds-0.7.0-upheavals`; remote branches `fix/worlds-0.1.1-celestial-0.7`, `fix/worlds-0.2.1-celestial-0.7`, `worlds/ensemble-prior`, `worlds/star-age` (none for 0.7.0); `main` has `version = "0.3.1"` |
| V15 | The `UH-` id prefix is free | `git grep -I -n "UH-[0-9]"` in this repo, in `ll5-iter185/pkgs` and in `stapledons-design-observe` (`487efd5`), with controls `git grep -I -c SD-14 -- design_docs`, `git grep -I -l OB-23 -- packages`, `git grep -I -c OB-150 -- physics` | no `UH-` hit anywhere; controls: `loop-world-minds.md:2`, `packages/observe/photon_test.ail`, `physics/observation.md:5`. The brief's `/Users/voightkampff/dev/sunholo-data/stapledons-design` does not exist on this host (`ls -d` lists only `-biospheres`, `-hole`, `-observe` clones), so the design repo was checked through the `-observe` clone at `487efd5`, which may lag its `main` |
| V16 | The oracle is not yet allowlisted; the guard exists | `grep -c world_upheavals_ref tools/python-allowlist.txt` beside `grep -n _ref.py tools/python-allowlist.txt`; `grep -n '^python-guard' Makefile` | `0`; control `:21 tools/rng_ref.py	oracle` (tab-separated path and role); `Makefile:1179 python-guard:` |
| V17 | Firewall R3 already fails a client that imports `worlds/history`; only `truth.ail` imports it in `sim/loop` | `grep -n 'R3\|worlds/history' tools/loop_firewall.sh`; `git grep -n worlds/history -- sim/loop` | `:15` "R3 no client reads a world history (stateAt, pkg/sunholo/worlds/history)", `:46` `re_history='stateAt\|worlds/history'`, `:63` the R3 check, `:124` its control; `sim/loop/truth.ail:38` imports it; `view.ail:6` is a comment saying it must not |
| V18 | Publication notes and the D-210 precedent | `grep -n -i publish $P/AGENT.md $P/README.md`; `git grep -n D-210 origin/main -- design_docs/stapledon-mission.md` | `README.md:25` "Publication is an attended handoff; this checkout is not a published version."; `AGENT.md:354` "Packages remain unpublished until the attended release handoff."; `stapledon-mission.md:347` D-210: explicit yes for `social_dynamics` 0.5.0 "asked explicitly because the package's AGENT.md requires separate authorisation to publish". No such line in `worlds`' AGENT.md |
| V19 | The charter row | `git grep -n LL-5 origin/main -- design_docs` | `stapledon-mission.md:576` "`[NEXT]` `[LOOP]` LL-5 · `sunholo/worlds` 0.7.0: `history.upheavalsIn` and the keyed unrest stream … approved D-208 …" (D-208 at `:345`) |
| V20 | Every check value, the tail probabilities and the CDF saturation | scratch `python3 -I /tmp/uh185/spike.py`, `spike2.py`, `spike3.py` (stdlib, untracked) | UH-3, UH-4, UH-7 as tabled; concatenation `concat ok 20`; P(N ≥ 65) 1.63 × 10⁻¹⁰⁴, 4.76 × 10⁻⁷⁴, 3.22 × 10⁻⁵⁴, 1.28 × 10⁻²⁶ at λ 0.64, 1.92, 4, 12; 1 − F(63) = 1, −2, 3, 3 ulps; counts 0, 1, 2, 3 at u0 0, 0.6, 0.9, 0.99 (λ 0.64), 21 at 0.999999999 and 64 at 1 − 2^-53 (λ 4); S rows 0.9993, 0.3650, 4.0409, 7,529 of 30,318, 5,121 of 10,066, 0.2817; smallest CDF gap 9.10 × 10⁻⁵ (deterministic rows), 1.16 × 10⁻⁶ (all rows). UH-8 to UH-10, UH-12 and UH-13 follow from these lists by the rules of §3 to §6 and were read off them by hand, not run; the oracle runs them. [Q185] Since revised: V27 runs UH-8, UH-9, UH-10 and UH-12 (and the merge errors), leaving only UH-13's tie order read by hand |
| V21 | crew_core bands | not cited | This doc does not use `crew_core`; U arrives as a ppm integer from the kernel |
| V22 | [Q185] `Result` on v1.0.0: the type, its import, and an ADT error with arguments under `==`, on both backends; `worlds` already uses it | `$A docs std/result`; `grep -n "Result\|Err(" $P/*.ail`; scratch `/tmp/uh185/cost/cost_test.ail` (the §5 types verbatim, a cell loop returning `Result[int, StreamError]`, the test `cells(\i. if i == 256 then 0.0/0.0 else src(185)(i), …) == Err(InvalidUniform(1, 256, CountDraw))` and `ceil(2.5) == 3.0`): `$A test --strict-bytecode cost_test.ail`, `$A test cost_test.ail` | `std/result`: "export type Result[a, e] = Ok(a) \| Err(e)", with `map`, `mapErr`, `flatMap`, `isOk`, `isErr`, `getOrElse`, `toOption`; `ensemble.ail:48` `import std/result (Result,Ok,Err)`, `ensemble.ail:118` `lifeNodes(g:Grid) -> Result[[(float,float)],SelectionError]`, `ensemble.ail:119` `… then Err(BadGrid)`; `selection.ail:71` `export type SelectionError = BadUniforms \| … \| NotConverged \| EndedOutsideWindow deriving (Eq)`; `AGENT.md:282` "A change above 1e-6 of `p` is `Err(NotConverged)`"; `_smoke.ail:13` imports it too. Probe: both backends "✓ Passed: 2, ✗ Failed: 0". `std/math` also has `ceil(float) -> float` (`$A docs std/math`, line 49) |
| V23 | [Q185] The `History` and `Mind` fields; the test fixtures UH-12 uses | `sed -n 7,9p $P/history.ail`; `grep -n "allTech\|func us" $P/history_test.ail` | `history.ail:8` `export type Mind = {preTechT:float,techT:float,endT:float,ending:PlanetState,tracesUntilT:float}`; `:9` `export type History = {biosphere:PlanetState,mind:Option[Mind]}`; `:7` `PlanetState = Sterile \| Microbial \| Complex \| PreTech \| Technological \| Remnant \| Transcended \| Ecocide`. `history_test.ail:9` `allTech() -> Params = {fLife:1.0,fComplex:1.0,fMinds:1.0,fTech:1.0,lifetimeYr:10000.0,windowYr:5e9,remnantLoYr:1e3,remnantHiYr:1e7}`; `:10` `us() -> [float] = [0.2,0.2,0.2,0.2,0.5,0.5,0.2,0.5]`. Both are module-private to the test file, so `upheaval_test.ail` copies them (two lines) rather than importing them. UH-12's techT 0 and endT 10,000 were checked by running `historyOf(allTech(), true, us())` (the two fixtures copied into a scratch module, `/tmp/uh185/trees/clone/zz_probe_test.ail`, entry `spanOf`): strict VM and interpreter both print `techT 0.0 endT 10000.0`. `mindSpan` reads `techT` and `endT` |
| V24 | [Q185] `_smoke.ail` and `unchanged_probe_test.ail` exist and run, in the build base and in the registry cache | `ls` in `$P` and in `~/.ailang/cache/registry/sunholo/worlds/0.6.0/`; both trees copied to `/tmp/uh185/trees/{clone,reg}`; in each, `$A run --strict-bytecode --entry unchangedProbe unchanged_probe_test.ail` and `$A run --strict-bytecode --caps IO --entry main _smoke.ail`; the interpreter run of `_smoke.ail` in `clone`; `cmp` | Both files are present in both trees (`unchanged_probe_test.ail:69` `export pure func unchangedProbe() -> string`; `_smoke.ail:58` `export func main() -> () ! {IO}`). Without `--caps IO`, `_smoke.ail` fails with `E_CAPS_MISSING: entrypoint "main" declares {IO}`. The registry tree first failed with `package "sunholo/celestial" not found in ailang.lock`, because the cache holds no `ailang.lock` (`diff -rq`: only `README.md`, `ailang.lock` and `tools/` are missing from it, and `ailang.toml` is identical). With the clone's lock copied in: exit 0 in both trees; probe 311,423 bytes and smoke 1,638 bytes (17 lines) in each; `cmp` silent for both pairs; smoke strict VM = interpreter in `clone` (`cmp` silent). The positive control is the first failing run, which shows the commands do reach the registry tree |
| V25 | [Q185] Strict-VM and interpreter cost per cell, for the span bound | scratch `/tmp/uh185/cost/cost_test.ail`, entries `capRun` (λ = 12, unrest draws, 8,193 cells), `capRun4` (32,772 cells), `earthRun` (λ = 0.64, base draws, 8,193 cells), each `$A run [--strict-bytecode] --entry …` timed by wall clock | strict VM: 98,455 events 0.30 s; 393,711 events 1.02 s; 5,322 events 0.06 s. Interpreter: the same counts in 8.35 s, 30.81 s and 0.39 s. The prototype has the count, position, kind and keep draws, the error checks and the integer grid, but no sort, filter or record build |
| V26 | [Q185] The publish basis and route | `git show dc86d17c:design_docs/stapledon-mission-log.md \| sed -n 1154p`; `git show origin/main:design_docs/stapledon-mission.md` (`e0954cbd`) lines 310, 345, 416–423, 576; `git show origin/mission/stapledon-iter183-ll3:design_docs/planned/r3/loop-world-minds-influence.md \| grep -n publish`; `zsh -ic 'functions ailang-publish'` | `:1154` (iteration 184): "`ailang-publish` (the key-file wrapper; bare `ailang publish` refuses without a key) published **sunholo/observe 0.10.0** … `ailang pkg info` lists v0.10.0. Standing package-publish approval (Mark, 2026-10)". Charter `:345` D-208 accepts "(M8) unrest raises upheavals up to 4× through a second keyed stream, package first"; `:576` LL-5 "… Tests, CHANGELOG, publish."; `:416`–`:423` Guardrails: standing permission (2026-09-27) for `sunholo/relativity`, "Other packages or registries need Mark"; `:310` D-172 (iteration 109): "Your 2026-10-13 attended remark 'you can publish and are always allowed to publish' is not in this charter's Guardrails, so the loop does not assume it". The LL-3 doc's publish basis is D-210, an explicit yes (`:111`, `[Q183]`). The wrapper is a shell function that sets the registry key and calls `ailang publish`. The controller rules that the 2026-10-13 approval applies (this revision's brief). Iteration 182's publications are its measurement and were not re-read here |
| V27 | [Q185] The revised check values | scratch `python3 -I /tmp/uh185/spike4.py`, `spike5.py`, `spike6.py` (stdlib, untracked; `spike4` is the revised model, `spike5` re-runs every first-version value and the exp guard under it, `spike6` the clip and merge rows) | UH-3, UH-4 (20), UH-7 (13), UH-8 (10; U-step 10), UH-11 (0, 1, 2, 3, 21, 64; only cell 0 read), UH-12 (16, 181.5513916015625 … 2816.9869384765625) and UH-S1 to UH-S6 (0.9993, 0.3650, 4.0409, 7,529 of 30,318, 5,121 of 10,066, 0.2817) unchanged; smallest CDF gap unchanged (9.10 × 10⁻⁵ deterministic rows, 1.16 × 10⁻⁶ all rows); UH-3 reads cells 0..7 (the first version read 0..8); every UH-2, UH-9 and UH-10 value as tabled; `law with errors ok 56`; asserted in `spike4` for every call: −2^33 ≤ c0, c1 ≤ 2^33 − 1, at most 8,193 cells, \|c·2^20 + q\| ≤ 2^53 and t·2^13 == c·2^20 + q |

## Change log

| Date | Change |
|---|---|
| 2026-12-18 | [Q185] Round-1 quorum answered (BLOCKED: gemini-4-neon, codex:gpt-6.3-astra). Errors are `Result[…, StreamError]` with six named causes, and `Ok([])` only for a valid empty window (§5). Out-of-range unrest is `BadUnrest`, no longer clamped (§6). Cells run floor(t0/128) .. ceil(t1/128) − 1, with the index bound \|c·2^20 + q\| ≤ 2^53 stated (§2, §3). `maxUpheavalSpanYr()` = 2^20 years, from a measured cost (V25). The concatenation law is over results, with the span qualifier, and longer spans are several calls (§3). `mergeStreams` and `appendStreams` were added. UH-2, UH-9 and UH-10 were rewritten, and UH-1, UH-5, UH-12 and UH-14 extended. The kernel must propagate errors (§5). OQ-U4 is closed, and publishing runs last after a dry run (§Release, AC-U8). V22 to V27 were added. No first-version check value moved. |
| 2026-12-18 | Split from loop-world-minds.md (mission iteration 185, LL-5) after the parent's two blocked quorum rounds, whose objections are all about the kernel. Settles the keying (a caller-supplied source), the cells (128 years, cap 64, a 2^20 grid), the unrest keep rule, the record and units, with UH-1..UH-14, UH-S1..UH-S6 and V1..V21. |
