# R3-LOOP-WORLD-MINDS-COHORTS: cohorts sway each other, `sunholo/crew_core` 0.8.0 `driftWith` (DW-1..DW-16)

**Status:** Planned (design only; nothing built). The mission loop split this out of [loop-world-minds.md](loop-world-minds.md) in iteration 186 (2026-12-18). Its scope is unchanged: the parent's `crew_core` 0.8.0 package step (§8.1 "Cohort ↔ cohort (scale a)", SD-13b, §15's closing "Then:" paragraph, AC-W10 and the package half of WM6), approved by Mark under **D-208** and queued as charter row **LL-6** (V18). The parent was BLOCKED twice at the design quorum in iteration 183. Both of round 2's blocking objections are about the kernel: (a) §4.1's lazy-view linearity is false when a world has a stubborn virtual agent, because the FJ map is then affine, not linear; (b) the society's opinion vector x is never initialised at seeding. **Neither touches crew_core's cohort drift, and both stay on the parent, untouched.** This doc's Verification log supplies the `crew_core` half of round 2's "V29" request (V2 to V4, V11, V19, V23); iteration 185 supplied the `worlds` half. Iterations 183, 184 and 185 made the same split for LL-3, LL-4 and LL-5 (model: `loop-world-minds-upheavals.md` on `mission/stapledon-iter185-ll5`).
**Release:** R3, loop lab. Headless package work (charter queue row LL-6).
**Priority:** P1. The parent's WM6 (the ship's cohorts, philosophies to cohorts) needs it.
**Implements:** [loop-world-minds.md](loop-world-minds.md) §8.1, SD-13b, §15 ("Then: `crew_core` 0.8.0 adds `driftWith(p, day, signals, short, net)` (drift with a cohort network; `drift` unchanged)"), AC-W10's package command; [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §1 ("one engine, two tempos": the same influence rule inside the ship as between worlds).
**Scope:** pure functions and types in `sunholo/crew_core` module `cohorts`: a cohort network keyed by cohort id, its builder from a Population (the parent's Design W), the trust targets a network gives, and `driftWith`. The FJ maths comes from `sunholo/social_dynamics` 0.5.0 `influence`. Tests first, CHANGELOG, `[release] kind = "feature"`, `ailang pkg quality` with no gates, publish (only after social_dynamics 0.5.0 is published; see Release). The game-side oracle `tools/world_minds_cohorts_ref.py` (role `oracle`).
**Out of scope:** the sim pin `sunholo/crew_core` 0.7.0 → 0.8.0 (and `sunholo/social_dynamics` 0.4.1 → 0.5.0, which must move with it) in `sim/ailang.toml`: an attended PR against `play/loop-lab`. Swapping `drift` for `driftWith` in `sim/loop/life.ail:772` or in `session.ail`'s `catchUp`: the kernel's WM6. §8.2 (ship ↔ world: a philosophy as a virtual agent in the cohort network, porosity by curriculum, the voice in messages): WM6, not this item; `driftWith` takes no virtual agents. Mood contagion (§5.5, OQ-C3). Every kernel rule of the parent.
**Depends on:** AILANG v1.0.0 (V1). `sunholo/crew_core` 0.7.0 (published; the build branch `feat/crew-core-0.8.0-driftwith` is `origin/crew-core/trust-births` `5a1ba81` plus `86441db`, V20, V23). `sunholo/social_dynamics` 0.5.0 with `influence` (built, judged, **unpublished**: ailang-packages PR #246 `3f18251`; publishing waits on Mark's open ruling **D-215**, default B "nothing published", V18).
**Estimated LOC:** about 110 in `cohorts.ail`, 260 in a new `cohorts_net_test.ail`, 40 in a new `drift_probe_test.ail`, 230 in the oracle. One milestone of about 120 minutes.

## Game vision alignment

Scored with the `game-vision-designer` skill's pillar rubric (feature-validation mode, against `vision/core-pillars.md` at `487efd5`), 2026-12-18. It is a package of crew arithmetic with a small, honest effect. **ALIGNED** (net +2, no pillar negative): go.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | No new choice. A choice's effect on one cohort can now reach its neighbours, but nothing is undone. |
| The Game Doesn't Judge | 0 | 0 | No verdict. A cohort pulled down by despairing neighbours is a fact on the population screen, not a score. |
| Time Has Emotional Weight | 0 | 0 | Weekly drift, unchanged in tempo. |
| The Ship Is Home | + | +1 | "Crew have opinions and reactions" and "relationships can strain": a department and its ship-born children now sway each other, and a cohort is no longer moved only by its own voice. |
| Grounded Strangeness | 0 | 0 | No aliens. Friedkin–Johnsen (1990) is the standard model of anchored group opinion, but the weights are Design, so no score is claimed. |
| We Are Not Built For This | + | +1 | Despair spreads: a lone hopeful cohort among two despairing ones loses heart (DW-5). Frailty is shared, not individual. |
| Hard sci-fi authenticity (spec) | 0 | 0 | No physics. |
| **Net** | | **+2** | **Go.** |

**Decision quality (gate 7).** The network changes how the captain's acts land: an act that moves one cohort's target (a voice's trust, a birth policy's grievance) now also pulls that cohort's contacts a little. It adds no choice. It must keep choices informed and must not create a dominant strategy.
- **Informed (D-21).** Before confirm, a host can call `trustTargets(p', signals', short', net)` on the population as the choice would leave it (for example with the new birth policy) and show each cohort's target band beside today's band, and name the contacts whose weight is non-zero in its row ("the ship-born and Gardens pull Engineering toward fair"). Everything it reads is already player-visible: cohort bands are in `populationJson` (`cohorts.ail:255-260`), and the voices are featured crew. It reveals no hidden truth (D-68).
- **Bounded, so no dominant placation.** With the contact network (self 0.6, so λ = 0.4) a cohort's settled opinion moves from its own anchor by at most k(0.6) × 750,000 = **157,895 ppm**, where k(s) = (1 − s)² / (1 − s + s²) (§5.4). A band is 250,000 ppm wide and an anchor sits 125,000 ppm from the nearest threshold. So influence moves a target by **at most one band**, and only when the contacts' settled mean is more than **593,750 ppm** (2.4 bands) away. A grievance moves a cohort's own anchor by one or two whole bands (`cohorts.ail:299-302`). So soothing one cohort can never cancel another cohort's grievance: the aggrieved cohort's own anchor carries 0.789 of its settled opinion. DW-5 and DW-5c test both sides of the line.
- **Self-play should show.** In the parent's persona sweep (WM8): the share of weekly steps where the network changes a target, per persona (a finding, not a gate); that no persona's best voyage depends on one cohort's placation; and the pathology guardrail "no target moves more than one band through influence" (a pure check, DW-14). The measured share in this doc's fixtures is small: across 256 identity-control cases, the contact network changed no outcome (V14). That is the parent's Design weight at work, and OQ-C1 asks Mark whether that is the strength he wants.
- **No single number to tune.** No row here is a "fun" target.

## Problem

`crew_core` 0.7.0's `drift` moves each cohort's trust toward a target set only by its own voice's signal and its grievance (`driftOne`, `cohorts.ail:304-312`, V2). No cohort hears another. The parent (§8.1) wants the same group-influence rule as between factions and worlds, Friedkin–Johnsen (FJ), now in `social_dynamics` 0.5.0 `influence` (V5). `crew_core` has no network type and no `driftWith` (V3).

Cohorts are not a fixed set. A department splits off its ship-born cohort mid-run (`splitOne`, `cohorts.ail:430-439`, inserted in place by `splitAll`, `:440-443`), and a cohort can fall to zero people. So a network indexed by position would silently give a row to the wrong cohort after a split.

## Design

### 1. The network type: keyed by cohort id, not `influence.Net`

**Decision: a crew_core type keyed by cohort id.**

```ailang
export type CohortNet = {ids: [string], w: [[int]]} deriving (Eq)
```

Row k and column k of `w` belong to cohort `ids[k]`. Weights are ppm (S = 1,000,000); each row is the cohort's listening weights, its own weight on its own column.

Why not `influence.Net` directly:
- `Net = {n, w, lambda}` is positional (`influence.ail:25`). A split inserts `<dept>-shipborn` right after its department (`splitAll`, V19), so every later cohort's index moves. A positional net built before the split would apply the wrong rows with no error. Keyed by id, a stale net fails closed with `MissingCohort("<dept>-shipborn")` (DW-12).
- `lambda` is a second degree of freedom. The parent fixes it as FJ's coupled form, λ_i = 1 − w_ii, which `influence.coupled` builds (`influence.ail:97-100, 425-428`). Taking only W leaves no way to pass an inconsistent λ.

`driftWith` resolves a `CohortNet` to the population's order once per call, then calls `influence.coupled` on the resolved W. Cohorts never change inside one call: `drift` maps over `p.cohorts` and never adds or removes one (`cohorts.ail:325`); only `yearsTo`/`yearsToTrusting` split (V19).

**Defined behaviour for order, missing, extra and new cohorts:**

| Case | Behaviour |
|---|---|
| Same ids in the same order as `p.cohorts` | Rows used as they are. This is the only path that accepts duplicate ids, so the identity control holds for every Population value, even hand-built ones with repeated ids (`noInfluence(p)` always takes it). |
| Same ids, another order | Rows and columns permuted to population order. The same targets (DW-9). |
| A population cohort not in the net | `Err(MissingCohort(id))` |
| A net id not in the population | `Err(UnknownCohort(id))` |
| A split mid-run (`<dept>-shipborn` appears after `yearsTo`) | A net built before the split: `Err(MissingCohort("<dept>-shipborn"))`. Hosts rebuild `contactNet(p)` for each call, which is O(n²) and always consistent (DW-12). |
| Births, deaths, promotion | No cohort is added or removed: births go to the existing `children` cohort (`born`, `:401`), promotion takes one person from an existing cohort (`promote`, `:522-523`), deaths remove people only (`dieOne`, `:344-351`). A stale net stays valid; its weights are the caller's. `contactNet` reweights by the new headcounts when rebuilt. |
| A cohort with no people | Allowed. Its opinion is its anchor (§3), its own bands never move (shift of zeros), and `contactNet` gives it zero weight as a contact (DW-11). |
| An empty population (no cohorts) with an empty net | `Ok(drift(p, day, signals, short))`: no settle is called (`coupled` requires a non-empty matrix, `influence.ail:426`). |

### 2. Faults fail closed: `Result`, with a named cause

`driftWith` returns `Result[Population, NetError]`. This is a deliberate change from the brief's sketch `-> Population`. A `Population` return would need a silent fallback (for example "drift without influence") on a bad network, and the LL-5 quorum rejected exactly that pattern ("a fault looked like a quiet century", `[Q185]`). The parent's §15 sentence gives no return type. On `Err` nothing is drifted; the caller must propagate it (the kernel's WM6 inherits this, as LL-5's consumers did).

```ailang
export type NetError =
    ShapeMismatch(int, int)      -- length(ids), length(w)
  | DuplicateCohort(string)      -- first repeated id (population order, then net order)
  | MissingCohort(string)        -- first population cohort the net lacks (population order)
  | UnknownCohort(string)        -- first net id the population lacks (net order)
  | BadRowLength(string, int)    -- first row (net order) whose length is not n, and its length
  | NotStochastic(string)        -- first row with an entry < 0 or > 1,000,000, or a sum ≠ 1,000,000
  | SelfBelowFloor(string, int)  -- first row whose own weight w_kk < 200,000, and that weight
  deriving (Eq)
```

The checks run in this order before any week is drifted; the first failure is the result:
1. `ShapeMismatch` if `length(ids) ≠ length(w)`.
2. If `ids` equals the population's id list exactly, skip to 3. Otherwise: `DuplicateCohort` (population ids first, then net ids), then `MissingCohort`, then `UnknownCohort`. After this step the ids match one to one.
3. `BadRowLength`, then `NotStochastic`, then `SelfBelowFloor`, each over the rows in net order. The entry bound in `NotStochastic` is checked before the sum, so the sum of a row of n ≤ 16 entries is at most 1.6 × 10⁷ and cannot overflow.

**Why the self floor of 200,000.** It keeps λ_i = 1 − w_ii ≤ 0.8, so every row of ΛW sums to at most 0.8, the parent's λ_max (SD-6, SD-7). Then the settle contracts by 0.8 a round in the max norm: 64 rounds bring any start within 0.8⁶⁴ × 10⁶ = 0.63 ppm of the real fixed point, plus rounding (§5.3). A network with a self weight of 0 is pure DeGroot for that cohort and can cycle without end. A floor of 200,000 itself is accepted (DW-8).

`trustTargets` uses the same checks and returns the same error (DW-8).

### 3. How the influence enters the weekly drift

Today, at each week boundary (`driftStep`, `cohorts.ail:322-328`), each cohort's trust moves toward `trustT` = clamp(0, 3, grievance + band of its voice's trust), with no voice or a voice of trust −1 counting as fair (`:308`). Bands are indexed 0 high, 1 fair, 2 low, 3 none (`:10-12`). `driftWith` keeps every part of that step and replaces only `trustT`:

1. **Anchor u_i** = today's `trustT` as a band centre in ppm: `bandCentrePpm(b) = 875,000 − 250,000 × b`, so 875,000, 625,000, 375,000, 125,000 (the parent's 0.875, 0.625, 0.375, 0.125; promotion already uses 87/62/37/12 per cent, `:521`).
2. **Opinion x_i** = the cohort's mean trust band in ppm, with integer floor division (every term is non-negative):
   `x_i = (875,000·n₀ + 625,000·n₁ + 375,000·n₂ + 125,000·n₃) / h`, h = n₀ + n₁ + n₂ + n₃; **x_i = u_i when h = 0**.
   With headcounts up to 10⁸ (the decoder's cap is 10⁷ per decade, `:177`) the numerator is below 8.75 × 10¹³, far inside int64.
3. **Settle:** `settle(coupled(W_p), u, x, 64)` from `influence` (V5), where W_p is the resolved W in population order. The cap is **64** (`settleCap()`). The result's `x` is used **whatever the status**: `Converged` gives the fixed point, and `CapReached` gives the exact 64th iterate, which is deterministic (integer 2-cycles exist, SD-17, `influence_test.ail`). Every value is in [0, 10⁶], as `settle`'s contract states (`:466-467`).
4. **Target:** `trustBandOfPpm(x*_i)`: **0 if x ≥ 750,000; 1 if x ≥ 500,000; 2 if x ≥ 250,000; else 3.** A boundary value belongs to the better band, as `band` does on 0..100 (`v >= 75 then 0`, `:289`).
5. **Drift:** the cohort's trust moves toward that target at today's rate (`toward(target, moved / 2)`, `:310`), with today's shift keys `"trust:${day}:${id}"`.

All cohorts' targets for a week are computed together from the cohorts as they stand at the start of that week (before any of the week's shifts), with the population's day set to the week boundary, as `driftOne` sees it today. Signals and shortages are the ones passed in, constant over the call, exactly as `drift` documents (`:314-321`).

**Mood is unchanged.** The parent puts only trust on the network (§8.1, SD-13b). Mood is a cohort's own condition: shocks, its voice's stress, shortages (`moodTarget`, `:293-294`). It feeds the calm share of births (`shareOf(cs, \c. c.mood)`, `:386`) and `pressure` (`:126-132`), which the loop reads for unrest. Spreading it would change birth rates and unrest, a second behaviour change Mark has not asked for. OQ-C3 asks.

**Implementation shape (bits preserved).** `driftOne` is split into `trustTarget(p, c, sig, short)` (today's `trustT`, `:307-308`) and `driftOneTo(p, c, sig, short, days, trustT)` (today's body with `trustT` passed in), with `driftOne = driftOneTo(…, trustTarget(…))`. `driftStepWith` is `driftStep` with the target list computed per week. A prototype of exactly this split, on a scratch copy, printed byte-identical `drift`, `yearsTo` and `yearsToTrusting` results to the published 0.7.0 tree (V16).

### 4. The Design network: `contactNet(p)`

Row i of `contactNet(p)`, from the parent's "self 0.6; the rest by contact: the cohort's ship-born or founder split, then other adult cohorts by headcount":

- **Self:** 600,000 (`contactSelfPpm()`).
- **Twin:** for a department `d`, the cohort `d-shipborn`; for `d-shipborn`, `d` (the naming `splitOne` uses, `:437`). It is a contact only if present with headcount > 0. It gets **200,000** (`contactTwinPpm()`) when other contacts exist, and the whole 400,000 when it is the only contact.
- **Others:** every other cohort that is not `children`, not itself and not its twin, weighted by headcount. They share 400,000 minus the twin's share, split by crew_core's own `apportion` (largest remainder, ties to the lowest index, `:63-64`). A cohort with no people gets 0.
- **No contact at all:** the row is the unit row (self 1,000,000).
- **Children listen but never speak.** The `children` row is self 600,000 plus 400,000 over every adult cohort with people, by headcount (no twin). Every adult row has 0 in the `children` column. Why: the parent names "other adult cohorts" as contacts; children's trust in the captain is learned from the adults around them; and children's trust has no adult-facing consequence today (births read adults only, `shareOf` filters `children` out, `:379`; at 18 a child joins a department at fair trust, `arrive`, `:403`). Letting children sway adults would give a group with no say in births or adult life an adult-facing lever. OQ-C2 asks Mark.

Every row sums to exactly 1,000,000 and every self weight is ≥ 600,000, so `contactNet(p)` always passes §2's checks (a contract and DW-4). Cost: O(n²) for n ≤ 16.

`noInfluence(p)` is the identity: `ids` = the population's ids in order, W = I.

### 5. Properties, strength and cost

**5.1 The identity reduces to `drift`, bit for bit.** With W = I, `coupled` gives λ = 0 (`:97-100`), so one `step` returns u exactly (`stepRows`: (0 × mean + S × u_i) / S = u_i, `:133`). `settle` returns u with `Converged` after 0 or 1 rounds. `trustBandOfPpm(bandCentrePpm(b)) = b` for b in 0..3, so every target is today's `trustT`, and the rest of the step is today's code with today's keys. DW-3 tests this on 256 cases.

**5.2 Influence acts through targets, not through present trust.** Within one call the anchors are constant: signals and shortages are fixed, and the grievance reads ages, mix and the birth policy, which only `yearsTo` changes. FJ's real fixed point x* = (I − ΛW)⁻¹(I − Λ)u does not depend on the start x. So present trust (x) changes a target only through integer rounding. In words: a cohort is swayed by where its neighbours are *heading* (their voices and grievances), not by where their trust sits today. This follows from the parent's spec (opinion as the start, settle to convergence) and is stated so nobody expects otherwise. DW-6 shows it: three cohorts with opinions 875,000, 125,000 and 375,000 but the same anchor settle together at 624,999 (floor rounding stops one ppm short). OQ-C4 offers the alternative, where present trust matters.

**5.3 Rounding bound.** Each step floors twice (the mean and the blend, `:132-133`), an error below 2 ppm a step. With λ ≤ 0.8 the iteration stays within 2 / (1 − 0.8) = 10 ppm of x* (with `contactNet`'s λ = 0.4, within 3.4 ppm). Anchors sit 125,000 ppm from the nearest threshold, so rounding can change a target only when x* itself lies within 10 ppm of a threshold. The integer computation is the definition, and the oracle reproduces it exactly.

**5.4 Strength.** For a cohort with self weight s (λ = 1 − s) whose contacts' settled weighted mean is m:
x*_i − u_i = k(s) · (m − u_i), with k(s) = (1 − s)² / (1 − s + s²).

| Self weight s | k(s) | Band moves when \|m − u\| exceeds | Largest move (\|m − u\| ≤ 750,000) |
|---|---|---|---|
| 0.6 (Design, `contactNet`) | 0.2105 | 593,750 ppm (2.4 bands) | 157,895 ppm: one band at most |
| 0.5 | 0.3333 | 375,000 (1.5 bands) | 250,000: one band at most |
| 0.4 (SD-13b's middle row) | 0.4737 | 263,889 (1.06 bands) | 355,263: one band at most |
| 0.2 (the floor) | 0.7619 | 164,063 (0.66 bands) | 571,429: up to two bands |

So with the Design weights only a cohort whose contacts are heading nearly the opposite way moves: a high cohort among none-target neighbours falls to fair (DW-5), but among low-target neighbours it stays high (DW-5c). SD-13b's middle cohort (s = 0.4) rises a band from a 375,000-ppm gap (DW-2).

**5.5 Cost.** At most 16 cohorts (the decoder's "1-15 groups plus children", `:230`; splits stop at 16, `:441`). One settle a week: at most 64 rounds × n² = **16,384 multiply-adds a week**, or 8.5 × 10⁷ a century of skipped weeks (5,200 weeks on the loop's 364-day year, `life.ail:772`; 5,218 on a 36,525-day century). Measured on the pinned v1.0.0 with a prototype on a scratch copy (V15):
- the settle itself, 16-cohort `contactNet` from 520 spread starts: mean 13.4 rounds, max 15, so about 3,440 multiply-adds a week (DW-15);
- strict VM, 520 weeks: 16 cohorts `drift` 0.76 s, `driftWith` 1.42 s (process start 0.45 s), so **+1.27 ms a week, about +6.6 s a century**; 8 cohorts 0.62 s and 0.83 s, so **+0.40 ms a week, about +2.1 s a century**;
- interpreter, 52 weeks, 16 cohorts: `drift` 0.83 s, `driftWith` 1.59 s.

This is the kernel's budget to carry (the parent's AC-W13 asks for under 2 s of society work a run). WM6 must measure a real run. If it is too slow, OQ-C5's settle-once-per-call form costs one settle a call (about 1.5 ms at 16 cohorts) and differs from this one only within §5.3's 10 ppm of a threshold. It would be a new function with its own bits, so it is not adopted silently.

### 6. One copy of the maths, and the name clash

`step`, `settle` and `coupled` come from `social_dynamics` 0.5.0 `influence`; crew_core re-implements none of them. What crew_core adds is plumbing it owns: band centres and thresholds, the opinion mean, row validation (a check, not the FJ rule) and the contact weights, which reuse crew_core's own `apportion`.

Both modules export a function called `decay` (`cohorts.ail:287`; `influence.ail:538`). AILANG v1.0.0 refuses an imported name that is also defined at module level (MOD015). The import is therefore an explicit list without `decay`:

```ailang
import pkg/sunholo/social_dynamics/influence (Net, Settled, coupled, settle)
```

If a later change needs `influence.decay`, alias it: `influence (…, decay as fjDecay)`. V10 checked all three forms on a scratch copy: the list above and the aliased form pass `ailang check -strict-bytecode cohorts.ail`; adding a bare `decay` fails with `MOD015: 'decay' is both imported … and defined in this module as a func`. No other name collides: `apportion` and `setAt` in `influence` are private (`influence.ail:92, 226`).

### 7. The API (module `sunholo/crew_core/cohorts`, all pure, strict-bytecode clean)

```ailang
export type CohortNet = {ids: [string], w: [[int]]} deriving (Eq)
export type NetError = ShapeMismatch(int, int) | DuplicateCohort(string) | MissingCohort(string)
                     | UnknownCohort(string) | BadRowLength(string, int) | NotStochastic(string)
                     | SelfBelowFloor(string, int) deriving (Eq)

-- Constants (Design values marked; OQ-C1)
export pure func settleCap() -> int = 64
export pure func selfFloorPpm() -> int = 200000
export pure func contactSelfPpm() -> int = 600000        -- Design (parent §8.1)
export pure func contactTwinPpm() -> int = 200000        -- Design
-- Bands in ppm (§3)
export pure func bandCentrePpm(b: int) -> int            -- 875000 - 250000 * clamp(0, 3, b)
export pure func trustBandOfPpm(v: int) -> int           -- >= 750000 → 0, >= 500000 → 1, >= 250000 → 2, else 3
export pure func trustOpinionPpm(c: Cohort, anchor: int) -> int   -- §3 item 2; the anchor when the cohort is empty
-- Networks (§1, §4)
export pure func noInfluence(p: Population) -> CohortNet
export pure func contactNet(p: Population) -> CohortNet
  -- ensures (as a contract): length(result.ids) == length(p.cohorts), every row has n entries in [0, 1000000]
  -- summing to 1000000, and every own weight w_kk >= 600000
-- The targets the next weekly step would move toward, in population order (D-21 previews)
export pure func trustTargets(p: Population, signals: [Signal], short: [string], net: CohortNet) -> Result[[int], NetError]
-- drift with a cohort network
export pure func driftWith(p: Population, day: int, signals: [Signal], short: [string], net: CohortNet) -> Result[Population, NetError]
  ensures { match result { Ok(q) => total(q) == total(p) && q.day >= p.day, Err(_) => true } }
```

Every 0.7.0 export keeps its signature and its bits (§Release). `trustTarget` and `driftOneTo` stay private.

## Check rows

Ids **DW-** ("drift with") are free in this repo (every local and remote branch's design docs), in both package directories and in the design repo clone (V12). Values come from a scratch prototype on a copy of the package (`/tmp/d186`, V13) and an independent stdlib spike (V24); each row says which. "Expected mode" is `mode: "expected"`. Fixtures: `co(id, trust, mood, shock, voice)` is a cohort of `sum(trust)` people aged 20-29 with mix [40, 60, 50, 50, 40]; `popOf(cs, mode, policy)` has seed 186, needs ["water"], split 25, day 0. **sd** = a [100,0,0,0], b [0,0,100,0], c [0,100,0,0] (trust; mood all content), hold, expected; signals `sdSig` = a (stress 10, trust 80), b (10, 30). **split3** = a [100,0,0,0], b and c [0,0,0,100]; `splitSig` = a trust 90, b and c trust 10. **big** = eng [30,50,15,5] (shock 300, voice), eng-shipborn [10,20,30,40], gardens [5,10,25,60] (shock 600), medical [70,20,10,0], science [0,0,0,50], children [0,40,0,0]. Signal set 1: eng (80, 60), gardens (10, 20), medical (70, −1), science (69, 90). Set 2: eng (−1, −1), gardens (100, 49), medical (0, 75), science (50, 24).

| Row | What | Expected | Source |
|---|---|---|---|
| DW-1 | Constants and bands | `settleCap` 64, `selfFloorPpm` 200000, `contactSelfPpm` 600000, `contactTwinPpm` 200000; `bandCentrePpm` 0..3 = 875000, 625000, 375000, 125000, and −1 → 875000, 4 → 125000; `trustBandOfPpm`: 1000000 → 0, 750000 → 0, 749999 → 1, 500000 → 1, 499999 → 2, 250000 → 2, 249999 → 3, 0 → 3; `trustOpinionPpm`: [30,50,15,5] → 637500 (= (26,250,000 + 31,250,000 + 5,625,000 + 625,000) / 100), [0,0,0,0] with anchor 375000 → 375000 | §3, by hand |
| DW-2 | **SD-13b through cohorts.** sd, `sdSig`, net {ids [a,b,c], w [[600000,200000,200000],[300000,400000,300000],[100000,100000,800000]]}. Anchors from the real targets high, low, fair: u = x = (875000, 375000, 625000) | `influence.settle` on them: x = [813534, 538649, 627432], 12 rounds, `Converged` (the package's SD-13b, `influence_test.ail:213-221`); `trustTargets` = `Ok([0, 1, 1])`; with `noInfluence` `Ok([0, 2, 1])`: **b's target rises from low to fair**. One week, `driftWith(sd, 7, …)`: b's trust [0, 7, 93, 0]; `drift`: [0, 0, 100, 0] (decay(20, 7) = 865, so the trust rate is (1000 − 865)/2 = 67 per mille; expected binom(100, 67) = (6,700 + 500)/1,000 = 7) | prototype, spike |
| DW-3 | **The identity control** (§8) | `driftWith(p, d, s, sh, noInfluence(p)) == Ok(drift(p, d, s, sh))` on every case; ≥ 200 of the cases have `drift(…) != p`; split3 with `splitSig` and `contactNet` differs from `drift` at d = 7 | prototype: 256/256 equal, 214 moved |
| DW-4 | `contactNet` exact W. Fixture: engineering 120, engineering-shipborn 40, gardens 80, medical 60, children 30 | rows: engineering [600000, 200000, 114286, 85714, 0]; engineering-shipborn [200000, 600000, 114286, 85714, 0]; gardens [218182, 72727, 600000, 109091, 0]; medical [200000, 66667, 133333, 600000, 0]; children [160000, 53333, 106667, 80000, 600000]. (b) empty twin: engineering 120, engineering-shipborn 0, gardens 80, children 0 → [[600000, 0, 400000, 0], [200000, 600000, 200000, 0], [400000, 0, 600000, 0], [240000, 0, 160000, 600000]]. (c) twin only: engineering 120, engineering-shipborn 40, children 10 → [[600000, 400000, 0], [400000, 600000, 0], [300000, 100000, 600000]]. (d) alone: engineering 120, children 10 → [[1000000, 0], [400000, 600000]]. Every row sums to 1,000,000 | prototype, spike |
| DW-5 | **Pulled down a band.** split3, `splitSig`, `contactNet` (W = [[600000,200000,200000],[200000,600000,200000],[200000,200000,600000]]); u = x = (875000, 125000, 125000) | settled [732142, 196428, 196428], 8 rounds, `Converged`; targets `Ok([1, 3, 3])`, identity `Ok([0, 3, 3])`: a falls from high to fair. One week: a's trust [93, 7, 0, 0] with the network, [100, 0, 0, 0] without | prototype, spike |
| DW-5c | Control: the same with b and c at trust 30 (anchors 375000) | settled [779761, 422618, 422618], 7 rounds; targets `Ok([0, 2, 2])`, the same as the identity's | prototype, spike |
| DW-6 | **All anchors in one band.** Cohorts a [100,0,0,0], b [0,0,0,100], c [0,0,100,0], no signals (every anchor 625000; opinions 875000, 125000, 375000), `contactNet` | settled [624999, 624999, 624999], 14 rounds; targets `Ok([1, 1, 1])`, the same as the identity's | prototype (targets), spike (values) |
| DW-7 | **Weekly invariance**, as `drift` promises. big (seeded, hold), set 1, short ["water"], `contactNet(big)` | `driftWith(p, 60, …)` == the daily fold of `driftWith(acc, d, …)` for d = 1..60 == `driftWith(driftWith(p, 25, …), 60, …)`, and != `Ok(p)` | prototype: true, moved |
| DW-8 | **Faults**, net against sd unless stated | (1) ids [a,b,c], 2 rows → `Err(ShapeMismatch(3, 2))`; (2) ids [a,b,a] → `Err(DuplicateCohort("a"))`; (3) ids [a,b], 2×2 identity → `Err(MissingCohort("c"))`; (4) ids [a,b,c,d], 4×4 identity → `Err(UnknownCohort("d"))`; (5) row b of length 2 → `Err(BadRowLength("b", 2))`; (6) row b [0, 999999, 0] → `Err(NotStochastic("b"))`; row c [−1, 1, 1000000] → `Err(NotStochastic("c"))`; row c [0, 4611686018427387904, 4611686018427387904] (2⁶² each, whose sum would overflow int64) → `Err(NotStochastic("c"))`, because the entry bound is checked first; (7) row c [400000, 400001, 199999] → `Err(SelfBelowFloor("c", 199999))`; row c [400000, 400000, 200000] → `Ok([0, 2, 1])` (the floor is allowed); (8) precedence: ids [a,a] with 3 rows → `Err(ShapeMismatch(2, 3))`; (9) ids [], w [] against sd → `Err(MissingCohort("a"))`; (10) `driftWith(sd, 7, sdSig, [], {ids [a,b], 2×2 I})` → `Err(MissingCohort("c"))`, the same error as `trustTargets`; (11) a population whose cohorts are both id "a": `noInfluence` → `Ok(drift(…))`; a net with ids [a, a] in another row order → `Err(DuplicateCohort("a"))`; (12) an empty population with `{ids: [], w: []}` → `Ok(drift(p, 14, [], []))` (day 14); with ids ["a"] → `Err(UnknownCohort("a"))` | prototype for 1–10; 11, 12 and the overflow case are specified, not prototyped |
| DW-9 | Order: the sd net with ids [c, a, b] and rows and columns permuted to match | `Ok([0, 1, 1])`, as DW-2 | prototype |
| DW-10 | **Children listen, never speak.** big (expected, hold), set 1, `contactNet(big)`, plus a children signal of trust 90, then of trust 10 | targets `Ok([1, 1, 3, 1, 0, 0])` and `Ok([1, 1, 3, 1, 0, 3])`: the five adult targets are identical. Settled values (spike): [609668, 609668, 232435, 604776, 799028, 805692] and the same with children 213587. Every adult row of `contactNet(big)` has 0 in the children column: [[600000, 200000, 80000, 80000, 40000, 0], [200000, 600000, 80000, 80000, 40000, 0], [114286, 114286, 600000, 114285, 57143, 0], [114286, 114286, 114285, 600000, 57143, 0], [100000, 100000, 100000, 100000, 600000, 0], [88889, 88889, 88889, 88889, 44444, 600000]] | prototype, spike |
| DW-11 | **An empty cohort.** DW-4(b)'s population, `driftWith(…, 70, [], [], contactNet)` | the empty engineering-shipborn and children keep trust [0, 0, 0, 0]; neither has weight in any other row (DW-4b) | prototype |
| DW-12 | **A split mid-run.** big (expected, encourage) with split 1, no needs, and 40 children aged 0-9: `yearsTo(p0, 20, [])` | cohort ids become [eng, eng-shipborn, gardens, gardens-shipborn, medical, medical-shipborn, science, science-shipborn, children]; `driftWith(p20, 7, [], [], contactNet(p0))` → `Err(MissingCohort("gardens-shipborn"))`; with `contactNet(p20)` → `Ok` | prototype |
| DW-13 | VM = interpreter | every row passes under `ailang test` and `ailang test --strict-bytecode` | prototype: `rows` and `faults` outputs equal on both (`cmp`) |
| DW-14 | The one-band bound (§5.4), over DW-2's to DW-12's `contactNet` cases | for every cohort, \|target with `contactNet` − target with `noInfluence`\| ≤ 1 | §5.4 |
| DW-15 | Settle cost, deterministic: the 16-cohort `contactNet` (g0..g14 of 100 each, children 60), anchors `bandCentrePpm(i mod 4)`, 520 starts x_i = ((i + k) × 61803) mod 1000001, k = 0..519 | total rounds 6,994, max 15 (so at most 15 × 256 = 3,840 multiply-adds a week here) | prototype, spike |
| DW-16 | **Additive:** 0.7.0's exports return the same bits | `drift_probe_test.ail` (`--entry driftProbe`: `drift` at 7, 60 and 365 days and `yearsToTrusting(yearsTo(drift(hear(…))))` on six big fixtures) prints the same bytes in the published 0.7.0 tree and in 0.8.0 | prototype: 25 lines, 73,025 bytes, `cmp` silent; VM = interpreter |

## The identity control (DW-3), so it cannot pass vacuously

- **Populations (7):** big in expected/hold, seeded/hold, seeded/restrict (grievance from fertile ages), expected/restrict, and seeded/encourage starting at day 3 (mid-week); sd; split3. Together: a non-empty children cohort, a ship-born cohort, shocked cohorts, a voiceless cohort, every trust band, both modes.
- **Signals (3 sets, plus each small fixture's own):** none; set 1; set 2; and on sd and split3 also `sdSig` and `splitSig` (sets 1 and 2 name big's cohorts, so without these the small fixtures would only see "no signal"; the prototype's 256 cases lacked them). Every shape: no signal, trust −1, trust in each band (20, 24; 30, 49; 60; 75, 80, 90), stress ≥ 70 (70, 80, 100) and below (−1, 0, 10, 50, 69).
- **Shortage:** [] and ["water"], where water is a need, so `short` is true in half the cases.
- **Days:** 0, 6, 7, 13, 60, 365 on every population; the multi-year skip **1,095 days** (156 weeks) on big seeded/restrict and big expected/hold with set 1, both shortages.
- **The assertion:** the whole `Population` compared with `==` against `Ok(drift(…))`.
- **Against vacuity:** (i) at least 200 cases move (`drift(…) != p`; measured 214 of 256); (ii) a network that does matter makes the comparison fail: DW-2 and DW-5's `driftWith` differ from `drift` after one week, and split3 with `contactNet` is in the case list with that inequality asserted; (iii) the mutation check of the sprint: making `driftWith` ignore its network must fail DW-2, DW-5 and DW-9.
- **Budget.** The prototype ran the 256 cases with five evaluations each in 14.1 s on the strict VM and 232 s on the interpreter (V14). The test needs two evaluations a case, so about 93 s on the interpreter. The executor keeps it under 60 s a backend by dropping the 365-day span from the seeded fixtures if needed. It never drops the 1,095-day skip, a mode, a signal shape or a shortage state.

## Oracle

`tools/world_minds_cohorts_ref.py` in the game repo: stdlib only, role `oracle` in `tools/python-allowlist.txt` (one new line; not there yet, V22).
- It implements, from this doc's text alone and reusing nothing from either package: integer FJ (`coupled`'s λ = S − w_ii, `step` with two floors, `settle` with `Converged`/`CapReached` as `influence.ail:12-17` states), band centres and thresholds, the opinion mean, crew_core's largest-remainder `apportion`, `contactNet`, the check order of §2, and the expected-mode one-week shift (`decay(20, 7)` by its integer loop, `binom` expected as (n·p + 500)/1000).
- `--check` recomputes DW-1, DW-2 (settled values, rounds, targets, b's week), DW-4 (a–d), DW-5, DW-5c, DW-6, DW-8's classification for rows 1–9 and 11–12, DW-9, DW-10 (anchors from set 1 under hold, where every grievance is 0), DW-14 and DW-15, and compares each with the value written here, exiting 1 on any mismatch. The relational rows (DW-3, DW-7, DW-12, DW-13, DW-16) are laws over seeded runs with SHA-256 draws; the AILANG tests carry them, and the oracle says so in its output.
- It is a harness for no pipeline step and writes nothing.

## The dependency: development form and release form

crew_core 0.7.0 pins `"sunholo/social_dynamics" = "0.4.1"` from the registry (`ailang.toml:13`, V20). 0.8.0 needs 0.5.0, which is not in the registry (V7).

- **Development form** (the build branch, the draft PR): `"sunholo/social_dynamics" = { path = "../social-dynamics" }`, the form `billing-service-api/ailang.toml` uses on ailang-packages `main` (V8). On v1.0.0 (V7, measured on a scratch copy): `ailang lock` writes the entry as `source "path"`, `path "../social-dynamics"`, version 0.5.0, and warns "resolved to 0.5.0 (was 0.4.1 in lockfile)"; `ailang lock --check` is then current (exit 0), and the old lock fails it (exit 1, naming path, source, version, hashes and the new `influence` export); `ailang test cohorts_test.ail` passes (exit 0, 30 s).
- **`ailang publish --dry-run` with the path form is refused.** It rewrites the dependency for the upload ("Rewrote dep sunholo/social_dynamics: path "../social-dynamics" → registry 0.5.0"), builds the quality report (28 files compile; 14 test files, 235 passed, 0 failed), then fails gate **PUB015**: "_smoke.ail failed: … failed to download sunholo/social_dynamics@0.5.0 from registry: package sunholo/social_dynamics@0.5.0 not found in registry", "publish blocked by 1 quality gate(s)", exit 1. `ailang.toml` is left as it was.
- **Release form:** `"sunholo/social_dynamics" = "0.5.0"` (registry), then `ailang lock`, `ailang lock --check`.
- **So crew_core 0.8.0 cannot be published until social_dynamics 0.5.0 is**, and that waits on **D-215** (OPEN; default B: nothing published, V18). Under D-215's option C (a `0.5.0-pre`), crew_core 0.8.0 still waits for the real 0.5.0: a release must not pin a pre-release (OQ-C6).
- **0.5.0 is additive over 0.4.1 for everything crew_core imports today.** crew_core imports `model`, `wire`, `engine`, `proposals`, `tasks`, `indicators`, `relationships` and `personality` (V9 lists every import with file:line). Each of those modules, and `conditions`, is byte-identical between the registry's 0.4.1 and the 0.5.0 tree (`cmp`, V9). 0.5.0 only adds `influence`. The 0.5.0 CHANGELOG says "All existing 0.4.1 modules, exports, and tests are unchanged".
- **The sim's pins move together.** `sim/ailang.toml:50-51` pins crew_core 0.7.0 and social_dynamics 0.4.1 directly (V17). The attended pin PR moves both.

## Release: `sunholo/crew_core` 0.8.0

- **Additive.** Every 0.7.0 export keeps its signature and returns the same bits. How that is tested:
  1. every 0.7.0 test file is unchanged (`git diff --stat 5a1ba81 -- '*_test.ail'` lists only the new `cohorts_net_test.ail` and `drift_probe_test.ail`) and passes;
  2. `git diff 5a1ba81 -- cohorts.ail` touches only the import block, the `driftOne` definition (split into `trustTarget`, `driftOneTo` and a one-line `driftOne`, §3) and appended lines;
  3. DW-16: `ailang run --strict-bytecode --entry driftProbe drift_probe_test.ail` prints the same bytes in the published 0.7.0 tree (`~/.ailang/cache/registry/sunholo/crew_core/0.7.0`, copied to scratch; it equals the build base, V23) and in the 0.8.0 tree (`cmp`). The probe imports only 0.7.0 exports, so it runs in both; the 0.7.0 tree runs it with or without the clone's `ailang.lock` (V16);
  4. DW-3, the identity control.
- **CHANGELOG** `## 0.8.0`: `driftWith`, `trustTargets`, `CohortNet`, `NetError` and its causes, `contactNet` and its Design weights, `noInfluence`, the band helpers, mood unchanged, the one-band bound, the cost, and the dependency on social_dynamics 0.5.0.
- **`ailang.toml`:** version 0.8.0; the social_dynamics pin as above; `[release] kind = "feature"` with the comment "0.8.0: driftWith, cohorts sway each other through social_dynamics influence (LL-6, D-208); drift unchanged. security | fix | feature | breaking" (the field's vocabulary, V20). `ailang = ">=0.56.1"` stays (v1.0.0 meets it).
- **`AGENT.md`:** it says nothing about cohorts today (V21). Add one paragraph: hosts rebuild `contactNet(p)` each call, must propagate an `Err`, and that `driftWith` takes no virtual agents.
- **Quality:** `ailang pkg quality .` exits 0 (no PUB gates) in the release form. In the development form the one expected gate is PUB015 (above).
- **Publish: last, under Mark's standing approval for sunholo packages, and only after social_dynamics 0.5.0 is in the registry.** The order: AC-C1 to AC-C7 and the independent evaluation (generator ≠ judge, 70 or more) pass in the development form; the package is left as a **draft PR**. When D-215 releases 0.5.0: switch to the release form, re-run AC-C1 to AC-C5, then `ailang publish --dry-run` (exit 0, "Tarball ready but not uploaded"), then the `ailang-publish` wrapper, as iteration 185 published `worlds` 0.7.0. crew_lab is never published.

## Acceptance criteria

All commands use the pinned `ailang` v1.0.0 (V1) in `packages/crew-core` of the ailang-packages clone, unless stated.

| # | Criterion | Command |
|---|---|---|
| AC-C1 | DW-1, DW-2, DW-4 to DW-12, DW-14 and DW-15 hold exactly; DW-3's identity holds on every case with its non-vacuity checks | `ailang test cohorts_net_test.ail` |
| AC-C2 | VM = interpreter (DW-13) | `ailang test --strict-bytecode cohorts_net_test.ail` |
| AC-C3 | The package type-checks (STRICT_FALLBACK_001 included); the changed and new files are strict-bytecode clean; every test passes on both backends with no failure against 0.7.0 (baseline 235 passed, 0 failed, V7) | `ailang check --package .` · `ailang check -strict-bytecode cohorts.ail` · `ailang check -strict-bytecode cohorts_net_test.ail` · `ailang check -strict-bytecode drift_probe_test.ail` · `ailang test --package .` · `ailang test --package . --strict-bytecode` (v1.0.0 refuses `check --package . --strict-bytecode`: "cannot be combined with --verify or --package (check one file at a time)", V6) |
| AC-C4 | Additive (DW-16): 0.7.0 tests unchanged; the probe is byte-identical to published 0.7.0 | `git diff --stat 5a1ba81 -- '*_test.ail'` · `ailang run --strict-bytecode --entry driftProbe drift_probe_test.ail > a` in both trees, `cmp a b` |
| AC-C5 | The lock is current; quality clean (release form) or PUB015 only (development form) | `ailang lock --check` · `ailang pkg quality .` |
| AC-C6 | The oracle reproduces every deterministic row | `python3 tools/world_minds_cohorts_ref.py --check` (game repo) |
| AC-C7 | The oracle is allowlisted as `oracle` | `make python-guard` (game repo) |
| AC-C8 | Released, **last**: only after social_dynamics 0.5.0 is in the registry (D-215), AC-C1 to AC-C7 in the release form and the independent evaluation. Version 0.8.0, `kind = "feature"`, CHANGELOG `## 0.8.0`, dry run clean | `grep -n '^version\|^kind\|social_dynamics' ailang.toml` · `grep -n '## 0.8.0' CHANGELOG.md` · `ailang publish --dry-run` · then `ailang-publish` · `ailang pkg info sunholo/crew_core` lists 0.8.0 |

## Sub-milestones and estimates

| M | What | LOC | Time | Depends on |
|---|---|---|---|---|
| **M1** | `cohorts_net_test.ail` and `drift_probe_test.ail` first (failing), then the `cohorts.ail` additions and the `driftOne` split; the path dependency and lock; the oracle and its allowlist line; CHANGELOG, toml, AGENT.md (AC-C1 to AC-C7). Draft PR. | 640 | 120 min | none |
| **M2** | When D-215 publishes social_dynamics 0.5.0: the release form, AC-C1 to AC-C5 again, publish (AC-C8) | 5 | 20 min | D-215, M1's evaluation |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| D-215 stays at its default (B): crew_core 0.8.0 can never publish | It is built, judged and kept as a draft PR; nothing in the game needs it before WM6. |
| The identity test is slow on the interpreter | The measured budget and the rule for trimming it (§ identity control). |
| The settle cost at 16 cohorts over a century (+6.6 s VM) breaks the kernel's budget | Measured here (§5.5); WM6 measures a real run; OQ-C5's settle-once form is ready if needed. |
| A host builds the network once and keeps it across a split | `Err(MissingCohort(…))`, never a wrong row (DW-12); AGENT.md says to rebuild each call. |
| Influence is too weak to notice with the Design weights | §5.4 states the threshold; OQ-C1 asks Mark. |
| A host treats `Err` as "no influence" | The return type forces a match; AGENT.md and the CHANGELOG state that an `Err` must be propagated. |
| A future change imports `influence.decay` unaliased | MOD015 fails the build at once (V10); §6 gives the alias. |
| `ailang pkg quality` flags something besides PUB015 | Report it upstream with `ailang messages` and do not publish until it is resolved. |

## Conflict surface

- **ailang-packages, `packages/crew-core`:** `cohorts.ail` (one import line added; `driftOne` split; additions appended), new `cohorts_net_test.ail` and `drift_probe_test.ail`, `CHANGELOG.md`, `ailang.toml` (version, the social_dynamics pin, release kind), `ailang.lock`, `AGENT.md`.
- **Exports added** to `sunholo/crew_core/cohorts`: 2 types (`CohortNet`, `NetError`) and 11 functions (`settleCap`, `selfFloorPpm`, `contactSelfPpm`, `contactTwinPpm`, `bandCentrePpm`, `trustBandOfPpm`, `trustOpinionPpm`, `noInfluence`, `contactNet`, `trustTargets`, `driftWith`). None removed or changed.
- **Version pins:** crew_core 0.8.0 → social_dynamics 0.5.0 (path now, registry at release). The game's `sim/ailang.toml:50-51` stays at 0.7.0 / 0.4.1 until the attended pin PR, which moves both.
- **Every in-package caller of `drift`/`driftStep`/`driftOne`** (V4), all unchanged in behaviour: `cohorts.ail:325` (`driftStep` calls `driftOne`), `:326` (recursion), `:330` (`drift` calls `driftStep`); `session.ail:16` (import), `:849` (`catchUp`); `cohorts_test.ail:89, 94, 95, 100, 106, 193, 194, 200, 201`. `auto.ail:13` imports only `division` and `pressure`. In the game repo: `sim/loop/life.ail:28` (import) and `:772` (`yearTick`), unchanged by this item.
- **This repo:** `tools/world_minds_cohorts_ref.py` (new) and one line in `tools/python-allowlist.txt`.
- **Parallel work:** LL-3 (`social_dynamics`), LL-5 (`worlds`) touch other packages. The parent's two open kernel objections do not change this API.

## Open questions for Mark

| # | Question | Recommendation |
|---|---|---|
| OQ-C1 | **Self weight.** At the parent's 0.6, a target moves only when a cohort's contacts head 2.4 bands the other way (§5.4); in this doc's 256 fixture cases it never did. At 0.4 a 1.06-band gap is enough. | Keep 0.6 for 0.8.0 (the parent's Design value, rare and dramatic flips); revisit after Mark plays it. The constant is a parameter of `contactNet` only; any `CohortNet` can use other weights. |
| OQ-C2 | **Children.** Listen to adults but never sway them (§4)? Or isolated (identity row)? | Listen, never speak. |
| OQ-C3 | **Mood.** Mood stays off the network (§3). Spread it too (emotional contagion), as a separate later change? | Not now: it would move births and unrest. |
| OQ-C4 | **Present trust.** Under the parent's spec a cohort is swayed by where its neighbours are heading, not by their present trust (§5.2). Prefer one FJ step a week from present opinions (present trust matters; slower, path-dependent)? | Keep the spec (settle). |
| OQ-C5 | **Cost.** If WM6's run is too slow: settle once per call from the anchors (one settle a call) instead of once a week? Targets differ only within 10 ppm of a threshold. | Only if WM6 measures a need. |
| OQ-C6 | **D-215.** Under option C (`social_dynamics` 0.5.0-pre), should crew_core 0.8.0 still wait for the real 0.5.0? | Yes: a release should not pin a pre-release. |
| OQ-C7 | **Contact weights.** Twin 0.2 of the 0.4, the rest by headcount. Should departments that share a deck or work (for example engineering and science) count more? | Keep headcount; crew_core has no deck or work graph yet. |

## Deliverables

1. `sunholo/crew_core` 0.8.0 as a draft PR on `feat/crew-core-0.8.0-driftwith`: `cohorts.ail` additions, `cohorts_net_test.ail`, `drift_probe_test.ail`, CHANGELOG, toml, lock, AGENT.md. Published only after social_dynamics 0.5.0 (D-215).
2. `tools/world_minds_cohorts_ref.py` and its allowlist line in this repo.
3. The sprint JSON and an evaluation by a different model (generator ≠ judge), as for LL-3 to LL-5.

## Verification log

Run on 2026-12-18. `A` = `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`; `P` = `ll6-iter186/pkgs/packages` (branch `feat/crew-core-0.8.0-driftwith`, `86441db`); `G` = this clone; `S` = the scratch copy `/tmp/d186/pkgs/packages` (since deleted). `A` prints an "Observatory: DB exceeds 2GB" notice on stderr for every command; it is filtered out below and is unrelated.

| # | Claim | Command | Observed |
|---|---|---|---|
| V1 | The pinned AILANG is v1.0.0 | `$A --version` | `AILANG v1.0.0`, commit `32083c8`, built 2026-12-09 |
| V2 | crew_core 0.7.0's cohort surfaces and drift, with lines | `cat -n $P/crew-core/cohorts.ail` | `:20` `Cohort = {id, department, mix, mood, trust, ages, voice, shock, carry}`; `:26` `Population = {cohorts, mode, seed, birthPolicy, …, day, …}`; `:30` `Signal = {cohort, stress, trust}`; `:10-12` bands "content, uneasy, strained, breaking" and trust "high, fair, low, none"; `:63-64` `apportion` (largest remainder, ties lowest index); `:95-101` `shift`; `:104-105` `toward(target, r)`; `:112-113` `meanBand` (0..300); `:287` `export pure func decay(r, n)`; `:289` `band(v) = if v >= 75 then 0 else if v >= 50 then 1 else if v >= 25 then 2 else 3`; `:293-294` `moodTarget`; `:299-302` `grievance` (trust +1 at tension 40, +2 at 100); `:304-312` `driftOne` (`:307` children have no grievance, `:308` `trustT = clamp(0, 3, gr.trust + (match sig { Some(s) => if s.trust < 0 then 1 else band(s.trust), None => 1 }))`, `:310` `toward(trustT, moved / 2)`, `:311` keys `"drift:${p.day}:${c.id}"`, `"trust:${p.day}:${c.id}"`); `:314-321` the weekly comment; `:322-328` `driftStep`; `:329-330` `drift` with `ensures { total(result) == total(p) && result.day >= p.day }` |
| V3 | No `driftWith` exists yet | `git -C pkgs grep -n driftWith -- packages`; control `git -C pkgs grep -c "export pure func drift(" -- packages/crew-core/cohorts.ail` | no output, exit 1; control `1` |
| V4 | Every caller of `drift`, `driftStep`, `driftOne` | `git -C pkgs grep -n "drift(\|driftStep\|driftOne\|cohorts (" -- packages/crew-core`; `git -C $G grep -n -E "drift\(\|crew_core/cohorts" -- sim` | as listed in Conflict surface; `auto.ail:13` imports `(Cohort, division, pressure)`; `session.ail:16` imports `drift`, `:849` `catchUp(s, drift(yearsTo(heard, t / 365, short), t, sig, short), …)`; `sim/loop/life.ail:28` imports `drift`, `:772` `drift(l.pop, year * 364, signalsOf(l, ctx), short)` |
| V5 | `influence` exports and the SD-13b test | `cat -n $P/social-dynamics/influence.ail`; `grep -n "13b" -A9 influence_test.ail`; `sed -n 1,30p influence_test.ail` | `:25` `Net = { n, w: [[int]], lambda: [int] }`; `:28` `Settled = { x, rounds, status }`; `:97-100` `diagLambdas` (S − w_ii); `:129-136` `stepRows` (`mean = dot(r, x) / S`, `(l * mean + (S − l) * ui) / S`); `:138-143` `settleLoop`; exports `:414` `scale`, `:417` `rowStochastic`, `:425` `coupled` (`requires validSquareStochastic`), `:430` `similarityWeights`, `:435` `withSources`, `:458` `step`, `:463` `settle` (ensures `:465-473`), `:477` `weighted`, `:503` `hit`, `:508` `gain`, `:518` `halfLifeTable`, `:538` `decay(v, days, halfLifeDays)`. `influence_test.ail:25-30`: W = [[600000, 200000, 200000], [300000, 400000, 300000], [100000, 100000, 800000]], u = [875000, 375000, 625000]; `:213-221`: `settle(coupled(W), u, u, 64) == { x: [813534, 538649, 627432], rounds: 12, status: Converged }` and `c2 > 500000`. The spike (V24) prints `([813534, 538649, 627432], 12, 'Converged') [0, 1, 1]` |
| V6 | The real flags on v1.0.0 | `$A check --help`; `$A test --help`; `$A publish --help`; `$A lock --help`; `$A pkg quality --help`; in `S/crew-core`: `$A check --package . --strict-bytecode`, `$A check --package .` | `check`: `-package`, `-strict-bytecode` ("Also compile to bytecode; fail with BC001 for each function the strict VM would refuse"); `test`: `--package`, `--bytecode`, `--strict-bytecode`; `publish [--key-file PATH] [--dry-run]`; `lock [--check]`; `pkg quality [--json] [--strict] [--no-run] [<package-dir>]`, exit 0 clean, 2 gates. `check --package . --strict-bytecode` → "Error: --strict-bytecode cannot be combined with --verify or --package (check one file at a time)"; `check --package .` (prototype) → "✓ 31 files checked, all passed!" |
| V7 | The path dependency on v1.0.0 | `cp -R` of `crew-core` and `social-dynamics` to `S`; in `S/crew-core`: `sed` the pin to `{ path = "../social-dynamics" }`; `$A lock --check` (old lock); `$A lock`; `$A lock --check`; `$A test cohorts_test.ail`; `$A publish --dry-run`; `grep social_dynamics ailang.toml` after | old lock: "ailang.lock is out of date: sunholo/social_dynamics: path "", expected "../social-dynamics"; source "registry", expected "path"; version "0.4.1", expected "0.5.0"; content_hash …; interface_hash …; exports […] expected […influence…]", exit 1. `lock`: "⚠ sunholo/social_dynamics resolved to 0.5.0 (was 0.4.1 in lockfile)", "✓ Generated ailang.lock (3 packages)", "→ sunholo/social_dynamics@0.5.0 (path: ../social-dynamics)"; entry `source "path"`, `path "../social-dynamics"`, `version "0.5.0"`, `content_hash sha256:3f13fa0d…`. `lock --check` → "✓ ailang.lock is current", exit 0. `test cohorts_test.ail` exit 0 (30.2 s wall). `publish --dry-run`: "Publishing sunholo/crew_core@0.7.0… → Rewrote dep sunholo/social_dynamics: path "../social-dynamics" → registry 0.5.0", "compile: ✓ 28 files", "release: kind feature changelog_section true", "tests: [attested] 14 files, 235 passed, 0 failed, 0 skipped", "✗ PUB015 _smoke.ail failed: … failed to download sunholo/social_dynamics@0.5.0 from registry: package sunholo/social_dynamics@0.5.0 not found in registry", "✗ 1 gate(s) — publish would be refused", exit 1. `ailang.toml` still has the path form. `ls ~/.ailang/cache/registry/sunholo/social_dynamics/` lists 0.3.0, 0.4.0, 0.4.1 only |
| V8 | The path form on ailang-packages main | `git -C pkgs show origin/main:packages/billing-service-api/ailang.toml \| grep -A6 dependencies` | `"sunholo/billing_entitlements" = { path = "../billing-entitlements" }` and four more of the same form |
| V9 | 0.5.0 is additive for what crew_core imports | `git -C pkgs grep -n "import.*social_dynamics" -- packages/crew-core`; `cmp ~/.ailang/cache/registry/sunholo/social_dynamics/0.4.1/$f.ail $P/social-dynamics/$f.ail` for model, wire, engine, proposals, tasks, indicators, relationships, personality, conditions; `head` of `CHANGELOG.md` | imports: `actor_policy.ail:9` wire (singleObject); `auto.ail:7` model (Task, Offered, Working); `codec.ail:7-8` model (unique, sorted, Value), wire (singleObject); `conversations.ail:7` model (Appraisal, Effect, RelationshipDelta, BoundedIndicatorDelta, Value); `flows.ail:3` model (Resource); `host_policy.ail:5` model (Policies, Principal, ActorPrincipal, State, Task, Authority, Allowed, Refused, Appraisal, Effect, RelationshipDelta); `personality_host.ail:7-8` model (Actor, State, Value, Host), personality (Personality, Receipt, MajorEvent, …, advance); `scenario.ail:8` model (Config, Actor, Resource, …, validId); `session.ail:7-13, 21` model, engine (init, advance, continueAdvance, abortAdvance), proposals (apply), tasks (findTask, halt), indicators (applyEffects), relationships (appraisalContext, deliver), wire (encodeState, encodeEvents, encodeError, encodeConfig), personality; tests `auto_test`, `codec_test`, `concerns_test`, `flows_test`, `scenario_test`, `session_test`, `stand_down_test`, `strain_test` import model, personality, proposals. All nine `cmp` "same". CHANGELOG 0.5.0: "All existing 0.4.1 modules, exports, and tests are unchanged" |
| V10 | MOD015 and the import forms | in `S/crew-core`, the prototype `cohorts.ail` with (a) `import pkg/sunholo/social_dynamics/influence (Net, Settled, coupled, settle)`, (b) the same plus `decay`, (c) plus `decay as fjDecay`: `$A check -strict-bytecode cohorts.ail` for (a) and (c), `$A check cohorts.ail` for (b) | (a) "✓ No errors found!"; (b) "Error MOD015: 'decay' is both imported (import pkg/sunholo/social_dynamics/influence (decay) at cohorts.ail:8:1) and defined in this module as a func (at cohorts.ail:288:8) — an imported name and a module-level definition may not share a name. Fix: … alias the import", exit 1; (c) "✓ No errors found!", exit 0 |
| V11 | The band thresholds and centres cited | V2's `:289`; `sed -n 521p cohorts.ail`; `sed -n 407-416p $G/design_docs/planned/r3/loop-world-minds.md` | `band`: ≥ 75 → 0 (high), ≥ 50 → 1, ≥ 25 → 2, else 3; `promote` `:521` trust = (t0·87 + t1·62 + t2·37 + t3·12) / h; parent §8.1 `:410` "band centres 0.875, 0.625, 0.375, 0.125", `:412` "self 0.6; the rest by contact: the cohort's ship-born or founder split, then other adult cohorts by headcount", `:415` SD-13b's values |
| V12 | The `DW-` prefix is free | `git grep -I -c -E "DW-[0-9]"` in `G`, in `pkgs` over `packages/crew-core packages/social-dynamics`, in `stapledons-design-observe` (`487efd5`); over the design docs of 67 remote refs of `G` matching mission/loop/play/design; controls `SD-[0-9]` and `UH-[0-9]` the same way | `DW-`: 0 files in each, 0 across the refs. Controls: `SD-` 3 files in `G`, 3 in `pkgs`; `UH-` across the refs: `origin/mission/stapledon-iter185-ll5:…/loop-world-minds-upheavals.md` and its sprint. The brief's `stapledons-design` path does not exist on this host (`ls -d` lists `-biospheres`, `-hole`, `-observe`), so the `-observe` clone was used; it may lag the design repo's `main` |
| V13 | The prototype's check values | `S/crew-core/cohorts.ail` with §3–§7 added (scratch), `zz_dw_test.ail` entries `show`, `faults`, `rows`, `more`, `dw5week`: `$A run --strict-bytecode --entry …` and `$A run --entry …`; `cmp` of the two outputs | `show`: "targets Ok([0, 1, 1]) identity Ok([0, 2, 1]) b.trust with [0, 7, 93, 0] drift [0, 0, 100, 0]" and DW-10's W. `faults`: "f1 Err(ShapeMismatch(3, 2)) f2 Err(DuplicateCohort("a")) f3 Err(MissingCohort("c")) f4 Err(UnknownCohort("d")) f5 Err(BadRowLength("b", 2)) f6 Err(NotStochastic("b")) f6b Err(NotStochastic("c")) f7 Err(SelfBelowFloor("c", 199999)) f7ok Ok([0, 2, 1]) f8 Err(ShapeMismatch(2, 3)) f9 Err(MissingCohort("a")) driftWith MissingCohort("c")". `rows`: "perm Ok([0, 1, 1]) down Ok([1, 3, 3]) downId Ok([0, 3, 3]) fair Ok([1, 1, 1]) weekly true moved true chHi Ok([1, 1, 3, 1, 0, 0]) chLo Ok([1, 1, 3, 1, 0, 3])", DW-4's and DW-4(b)'s W as tabled, "emptyBands [0, 0, 0, 0] [0, 0, 0, 0]". `more`: "lowc Ok([0, 2, 2])", DW-4(c) and (d) as tabled, "ids20 [eng, eng-shipborn, gardens, gardens-shipborn, medical, medical-shipborn, science, science-shipborn, children] stale MissingCohort("gardens-shipborn") fresh ok". `dw5week`: "a with [93, 7, 0, 0] drift [100, 0, 0, 0] empty drift day 14". `rows` and `faults`: strict VM = interpreter (`cmp` silent) |
| V14 | The identity control's size and timing | `zz_dw_test.ail` entries `identityCount` (252 cases, days to 3,650) and `identity2` (256 cases, §DW-3's set), each counting equal, moved and contact-differs, five evaluations a case | `identityCount`: "cases 252 equal 252 moved 180 contactDiffers 0", strict VM 35.3 s. `identity2`: "cases 256 equal 256 moved 214 contactDiffers 0", strict VM 14.1 s, interpreter 232.2 s |
| V15 | The cost | `zz_cost_test.ail` (16 cohorts g0..g14 + children; 8-cohort variant; `contactNet`), `/usr/bin/time -p $A run [--strict-bytecode] --entry …` | strict VM, 3,640 days: `plainExp` 0.76 s, `withExp` 1.42 s, `plainSeed` 0.82 s, `withSeed` 1.42 s; `tiny` (day 0) 0.45 s; `settleOnly` "settles 520 rounds total 6994 max 15" 1.21 s; 8 cohorts `plain8` 0.62 s, `with8` 0.83 s; 364 days: 0.48 s and 0.54 s. Interpreter, 364 days: `tiny` 0.43 s, `plainExp1` 0.83 s, `withExp1` 1.59 s |
| V16 | The additive probe | `drift_probe_test.ail` (scratch, as DW-16) copied into `/tmp/d186/reg/crew-core` (a copy of the registry's 0.7.0) and `S/crew-core`; `$A run --strict-bytecode --entry driftProbe` in each (the registry copy without, then with, the clone's `ailang.lock`); `$A run --entry driftProbe` in `S`; `wc`, `cmp` | registry copy exit 0 without a lock (0.7.0's `cohorts.ail` imports no package) and with it; 25 lines, 73,025 bytes in all three; `cmp` silent: published 0.7.0 VM = prototype VM = prototype interpreter |
| V17 | The sim's pins and its caller | `git -C $G grep -n crew_core -- sim/ailang.toml`; `git -C $G grep -n social_dynamics -- sim/ailang.toml`; `sed -n 767-773p sim/loop/life.ail` | `sim/ailang.toml:50` `"sunholo/crew_core" = "0.7.0"`, `:51` `"sunholo/social_dynamics" = "0.4.1"`; `life.ail:768` `export pure func yearTick(l: Life, ctx: Ctx, year: int) -> Tick`, `:772` the `drift` call |
| V18 | The charter row and the rulings | `git -C $G grep -n "LL-6 ·" origin/main -- design_docs/stapledon-mission.md`; `… grep -n "D-208\|D-210" origin/main …`; `git -C $G grep -n D-215` over every local and remote ref; `git show origin/mission/stapledon-iter158:design_docs/stapledon-mission.md \| sed -n 287p` | `stapledon-mission.md:577` (origin/main `e0954cbd`) "LL-6 · `sunholo/crew_core` 0.8.0: `driftWith` … with no cross-cohort influence it reduces to today's `drift` bit for bit (a test). Tests, CHANGELOG, publish (crew_core is a sunholo package; crew_lab is never published)."; `:345` D-208 "I accept all 17"; `:347` D-210 "yes you cna publish" (social_dynamics 0.5.0). D-215 is on the record branch `origin/mission/stapledon-iter158` (`394548f4`, 2026-12-18, "Record mission iteration 185: worlds upheaval stream published as worlds 0.7.0") only, `:287`: "OPEN … May `sunholo/social_dynamics` 0.5.0 … be published with the tests it can have today? … your D-210 says 'publish after tests (SD-1..SD-16)' … **A** … **B** — hold 0.5.0 unpublished until the kernel exists … **C** — publish as 0.5.0-pre … Recommendation: A … Default if unanswered: B (nothing published; the loop works other rows)." |
| V19 | Cohort-list changes: only splits add; the 16 limit | `sed -n` on `cohorts.ail` `:225-233`, `:401-403`, `:430-443`, `:468-477`, `:506-526` | `:226` the decoder adds an empty `children` when absent; `:230` "cohorts: 1-15 groups plus children (16 in all)"; `born` `:401` and `arrive` `:403` change bands of existing cohorts (new people at trust index 1); `splitOne` `:436-437` returns `[c, {id: "${c.id}-shipborn", …}]`; `splitAll` `:441` inserts the parts in place while `st.n < 16`; `yearOne` `:477` is the only caller of `splitAll` (`grep -n "splitAll(" *.ail`: the definition `:440` and `:477`); `promote` `:522-523` maps over cohorts, replacing one |
| V20 | crew_core 0.7.0's toml and the build branch | `grep -n "^version\|^ailang\|^kind\|social_dynamics\" =" $P/crew-core/ailang.toml`; `git -C pkgs log --oneline -3` | `:3` `version = "0.7.0"`; `:5` `ailang = ">=0.56.1"`; `:13` `"sunholo/social_dynamics" = "0.4.1"`; `:24` `kind = "feature"   # 0.7.0: … security \| fix \| feature \| breaking`. Log: `86441db stack: packages/social-dynamics at social_dynamics 0.5.0 (#246, 3f18251) …`, `5a1ba81 crew_core 0.7.0: births can follow trust in the captain …` |
| V21 | AGENT.md says nothing about cohorts or publishing | `grep -c -i cohort AGENT.md`; `grep -c -i publish AGENT.md`; control `grep -c -i scenario AGENT.md` | `0`, `0`; control `13` (150 lines) |
| V22 | The oracle is not yet allowlisted; the guard exists | `grep -c world_minds_cohorts_ref tools/python-allowlist.txt` beside `grep -n _ref.py tools/python-allowlist.txt`; `grep -n '^python-guard' Makefile`; `ls tools/world_minds_cohorts_ref.py` | `0`; control `:21 tools/rng_ref.py	oracle`; `Makefile:1179 python-guard:`; "No such file or directory" |
| V23 | The build base equals the published 0.7.0 | `ls ~/.ailang/cache/registry/sunholo/crew_core/`; `cmp` of `cohorts.ail`, `session.ail`, `ailang.toml` against the registry's 0.7.0 | versions 0.3.0 … 0.7.0; all three "same" |
| V24 | The independent spike | scratch `python3 /tmp/d186/spike/spike.py`, `rows.py` and two inline runs (stdlib; integer FJ as `influence.ail:129-143`, `contactNet` as §4) | SD-13b `[813534, 538649, 627432]`, 12, Converged; DW-4 (a)–(d) as tabled; DW-5 `([732142, 196428, 196428], 8)` → [1, 3, 3]; DW-5c `([779761, 422618, 422618], 7)` → [0, 2, 2]; DW-5b (a high among two fair) `([827380, 648808, 648808], 7)` → [0, 1, 1]; DW-6 `([624999, 624999, 624999], 14)` → [1, 1, 1]; DW-10 `([609668, 609668, 232435, 604776, 799028, 805692], 14)` and children 213587 (15 rounds); DW-15 "6994 15"; the big `contactNet` equal to the prototype's |
| V25 | Pillar wording | `sed -n 22,112p vision/core-pillars.md` in `stapledons-design-observe` | §4 "crew have opinions and reactions", "Relationships can strain or break"; §6 "Crew can go mad, mutiny, or break down — this is realistic, not failure" |

## Change log

| Date | Change |
|---|---|
| 2026-12-18 | Split from loop-world-minds.md (mission iteration 186, LL-6) after the parent's two blocked quorum rounds, whose objections are all about the kernel. Settles the network type (keyed by cohort id), the faults (`Result[…, NetError]`, seven causes), how influence enters the weekly drift, the Design network (children listen, never speak), the strength bound and the measured cost, the dependency forms, DW-1..DW-16 and V1..V25. |
