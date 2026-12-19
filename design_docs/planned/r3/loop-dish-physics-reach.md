# R3-LOOP-DISH-PHYSICS-REACH: the dish hears every beacon aimed at the ship's star, to its link budget (DR-1..DR-12)

**Status:** Planned (design only; nothing built). Written by the mission loop in iteration 193 (2026-12-19) for charter row **LL-18**, "The dish at its physics reach (D-219; priority: before LL-9)", from [loop-real-chart-cells.md](loop-real-chart-cells.md) OQ-C1 and [reach.md](reach.md) line 177 (the sliced beacon shell).
**Release:** R3, loop lab (D-185: new rules go into the `sim/loop/` kernel and the TUI first). Branch `mission/stapledon-iter193-ll18` from `origin/play/loop-lab` `c9073554`; the PR targets `play/loop-lab`.
**Priority:** P1 (Mark: before LL-9's follow-ups). Today a beacon is heard only from a builder inside the dish's leak radius, 646.36 ly. That limit comes from the leak link budget, not the beacon's, which reaches S/N 10 at 8,415 ly (V5). D-219 says every instrument's reach comes from its own link budget.
**Implements:** design repo (`sunholo-data/stapledons-design`) [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §7 (radio reach by the ladder) and [features/next/galaxy-beyond-measurement.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/galaxy-beyond-measurement.md) §2 (lazy, deterministic cells); [loop-lab.md](loop-lab.md) §1.6 (beacons aim at the 160,000 nearest living-world stars, Benford et al. 2010); [reach.md](reach.md) line 177 ("Beacons, later: rare over a shell, run once per stop in slices"). Ledger: **D-219** (reach follows the link budget; cost is solved by slicing, memoising or a cheaper draw, never by shortening reach), **D-224** (a rule change replaces the old rule; no new Setup field, header flag or catalogue id), **D-68** (the View never shows what the ship cannot know), **D-185** (text first, kernel first), **D-187** (the ship learns only from fair worlds), D-7 (no hidden state).
**Scope:** (1) the ship's beacon builders become every world whose beacon list holds the ship's star, within the cells' 3,000 ly sphere, not only those within 646 ly; (2) the rare layer is drawn as Sol-centred shells, grown outward on demand and memoised in `Measured`; (3) a cheaper, exact "minds-first" order for the cells' rare-candidate scan; (4) the contacts-per-voyage report for Mark.
**Out of scope:** leaks (they are already at their physics reach, §1); mid-IR waste heat (not modelled in the kernel, §1; OQ-D2); LL-21's removal of old ids and flags; the embedded catalogue and `reach-100pc`/`-2` (their far field stays until LL-21); the GUI and Universe Lab (`cells.ail` gains one export; existing exports keep their outputs byte for byte).
**Depends on:** `c9073554` (M3 cells and M4 planets merged: `cellsRules`, `Measured.cells`, `withCellPool`, `cellCandidatesNearAged`); starmap assets (`make starmap-assets`); AILANG v1.0.0 (V1); `sunholo/observe` 0.11.0 (beacon link, `designBeaconTargets`). No package bump: every reach used here is an existing function (§1, gate 3).
**Estimated LOC:** about 400: `sim/cells.ail` ~55, `sim/lab_source.ail` ~8, `sim/loop/truth.ail` ~75, `sim/loop/chart_test.ail` ~170, `sim/tools/loop_chart_probe.ail` ~60, `mk/loop-chart.mk` ~15, `tools/loop_firewall.sh` ~8, `sim/loop/CONTRACT.md` ~6.

## Game vision alignment

Scored with the `game-vision-designer` pillar rubric (feature-validation mode) against `../stapledons-design/vision/core-pillars.md`, 2026-12-19. **ALIGNED** (net +3, no pillar negative): go.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | No new choice. A distant beacon, if one is heard, is a destination like any other. |
| The Game Doesn't Judge | 0 | 0 | Nothing is ranked. A far beacon enters the chart through the same records and beliefs as a near one. |
| Time Has Emotional Weight | + | +1 | A beacon from 2,000 ly was sent two thousand years ago, to a list its builders drew up when Earth had no radio. |
| The Ship Is Home | 0 | 0 | No ship mechanism. |
| Grounded Strangeness | + | +2 | The sky's silence is physical. Where the dish hears nothing, it is because no list holds the Sun, not because the game stopped drawing at 646 ly. |
| We Are Not Built For This | 0 | 0 | No crew mechanism. |
| **Net** | | **+3** | **Go.** |

**Decision quality (CLAUDE.md gate 7).** *Informed (D-21):* a beacon record carries its distance and light age to the card, as today. *Incommensurable and situational:* unchanged, because no option is added. *No hidden truth (D-68):* a far builder reaches the View only as a `QBeacon` record the dish made. The list radius stays hidden truth (`truth.ail:547`–`:552`), and the chart lists only detections. *No dominant option, no tuned number:* nothing is tuned and no target count is set. The selection targets (found in [3, 800]) are unchanged. The report in §7 is a finding, not a gate (Goodhart).

## Problem

Measured on `c9073554` (Verification log V1–V20):

| Fact | Where | Consequence |
|---|---|---|
| On the cells rules the far field is empty: `farPool = []` | `truth.ail:195` | `beaconBuilders` adds nothing beyond the look's targets |
| Beacon builders are the look's targets plus `tr.farPool` within the list radius | `truth.ail:595`–`:596`, called at `:663` | Builders are only worlds within the dish's leak radius `radioR` (`:656`) |
| The leak radius is `max(radar hint reach, TV hint reach over the listen)`, 646.36 ly for every listen | `evidence.ail:452`–`:457`; V4 | Leaks are already at their physics reach (§1) |
| The beacon (1e17 W, 1 Hz, 1 s) reaches S/N 10 at 8,414.68 ly; at 2,000 ly one 30-day look hears it with chance 0.99999991 | `evidence.ail:560`, `:575`–`:577`; V5 | Beyond 646 ly the cut comes from the builder list, not the link |
| A witness builder 2,000 ly out (`technologicalLineage`, `u2` 0.006) is heard from Sol by `beaconsAtRest` when the list radius is 3,059.73 ly, and not when it is 465.47 ly | V6 | The physics hears it. Today's kernel never offers it as a builder (row 2) |
| List radius per universe: select seeds 1–12: 464–471 ly; dial presets: 486–560 ly; pure seeds 1–12: 463–465 ly or ≥ 486,381 ly; pure seed 18: 1,404.86 ly; pure seed 34: 3,059.73 ly | V7–V9 | Every selected and dial universe has its list inside 646 ly, so no far builder aims at Sol (§2). Only rare-life pure universes are affected |
| Rare candidates within 3,000 ly of Sol: seed 7 select 284; pure seeds 2, 3, 9–12, 18 (to 1,404 ly) and 34: 0 | V10–V11 | Where the list is long, life is rare enough that no builder exists |
| Mid-IR waste heat is modelled only in `sim/data/detect.ail` (`mirWasteHeatSnr`); no kernel module calls it | V3 | Not a loop instrument. Left out (OQ-D2) |
| Drawing the rare layer around Sol: 1,000 ly ~3 s, 2,000 ly ~23 s, 3,000 ly ~65 s (current scan, VM) | V12 | A full 3,000 ly draw per look would break M6's 5 s budget |

**The result in one line.** On the parent commit a beacon heard from Sol is always within 646.36 ly. Under the rule designed here it may come from anywhere in the cells' sphere whose list holds Sol. In all 26 universes measured (§7), that adds no contact.

## Goals and non-goals

Goals: (1) the beacon pass at a rest offers every builder whose list holds the site's star and whose beacon can reach the ship, under the existing link budget; (2) a universe whose list radius is inside the leak radius does no extra work and its games are byte-identical; (3) the cost of the rare layer is bounded by slicing, memoising and a cheaper exact draw, and measured; (4) the kernel stays pure and deterministic, with strict VM = interpreter; only `truth.ail` reads histories (D-68). Non-goals: see "Out of scope".

## Design

### 1. Each signature at its physics reach, as the kernel stands

- **Leaks (radar, TV carrier).** `scanAtRest` already uses the listen it made: `radioR = radioRestReachLy(suite, radioLookS)` (`truth.ail:656`). A wait listens over the whole span (`step.ail:821`: `(s1.tau − s.tau) * julianYearS()`), and the TV carrier's S/N grows with look time (`evidence.ail:439`, `tvOver`). The reach still never moves from 646.36 ly. The TV carrier's hint reach is 2.17 ly over 30 days and 22.84 ly over 1,000 years, so radar's look-independent hint reach always dominates (V4). **No change.** DR-4 pins it.
- **Mid-IR waste heat.** Not in the kernel (V3). **Left out**; OQ-D2 queues it as a new instrument.
- **Beacons.** Cut at 646.36 ly by the builder list (Problem, rows 1–2). **This is the change.**

### 2. Which builders the ship can hear

`evidence.beaconAimed` (`:579`–`:585`) hears builder `b` at a site `S` (the ship's star, `truth.beaconSiteAt`, `:576`–`:581`) from ship position `x` when all of these hold: the site is living; `|b − S| ≤ L`, where `L` is the universe's list radius (`beaconListRadiusLy`, `:562`–`:565`); `b` builds a beacon (`hasBeacon`, prevalence 0.1); `b` is Technological when the light reaching `x` now left it; and `x` is inside the beam. The hear chance follows from the link budget at `|b − x|` (`beaconHearChance`). None of this changes. Only the list of candidates passed to it changes.

New builders = **the far layer**: worlds `b` with `|b − x| > radR` (inside `radR` they are already in `tsAll`), `|b − S| ≤ L` and `|b| ≤ 3,000 ly` (the cells' edge, `re3RadiusLy`). They come from the cells' rare candidates and, for completeness when the ship is far from Sol, from the catalogue's own candidates beyond `radR` (the radio gate's stars and, on `reach-100pc-4`, `m.catalogued`), filtered as `radioOnlyTargetsWith` already filters them inside `radR` (`:628`–`:640`). The beacon's own reach needs no new cut: inside the sphere no builder is more than 6,000 ly from the ship, below the 8,415 ly S/N-10 reach, and beyond that `beaconHearChance` already falls with the link budget.

**When the layer is empty, nothing is drawn.** The region is empty exactly when `L + |x − S| ≤ radR`. The ship rests within 0.1 ly of its star (`inSystemLy`, `beaconSiteAt`), and every selected and dial universe measured has `L ≤ 560 ly < 646.36 ly` (V7–V8). So the default game does one comparison per look, draws nothing, and its records are byte-identical (DR-1).

### 3. Why the rare layer holds every far builder

The cells-doc argument (loop-real-chart-cells §1) extends to 3,000 ly. The ship starts at Sol, or reaches Sol before its first look in the hole opening (`step.ail:137`–`:149`), and never outruns light, so at every look `t ≥ |x|`, taking Sol as the origin. A builder with `|b| ≤ 3,000` is therefore heard at emission time `tEm = t − |b − x| ≥ t − |x| − |b| ≥ −3,000`, and `tEm ≤ t ≤` Earth's clock `≤ 100,000`. That is the cells' play window exactly (`cells.ail:52`–`:53`). A Technological world at `tEm` has a trace in the window, so it is in the candidate layer and passes `hasRareTraceInWindow` (`cells.ail:393`–`:397`). The common layer cannot hold one, for the cells doc's reason. DR-10 pins `playWindowLoYr() ≤ −re3RadiusLy()` and every setup's clock `≤ playWindowHiYr()`.

### 4. The far layer: Sol-centred shells, grown outward, memoised

`Measured` gains `beacons: Option[BeaconPool]`, with `BeaconPool = { drawnLy: float, pool: [Target] }`: every aged rare candidate with `326.16 < |s| ≤ drawnLy`, sorted by world id. It is defined in `truth.ail`, exported only for tests, and `None` until first needed.

- `farBeaconNeeded(site, ship, radR) = site.living && site.listRadiusLy + |ship − site.star| > radR` (exported, DR-7).
- `beaconNeedLy(site) = min(re3RadiusLy(), |site.star| + site.listRadiusLy)`: the Sol radius that contains the list's ball inside the sphere (DR-8).
- `withBeaconPool(m, seed, p, need)`: if `drawnLy ≥ need`, the pool is used as it is. Otherwise **only the new shell** `(drawnLy, need]` is drawn with `lab_source.cellCandidatesShellAged`, merged by world id, and stored. A game's total work is therefore at most one draw of the 3,000 ly sphere, however the ship moves. A universe whose `L` exceeds 3,000 ly + `|S|` draws the whole sphere at its first look and nothing afterwards.
- `farBeaconLayer(tr, seed, site, ship, radR, ts) -> (Truth, [Target])`: under `cellsRules` and `farBeaconNeeded`, the pool's and the catalogue's worlds in the §2 region, minus world ids already in `ts`, sorted by world id. Otherwise `(tr, [])` and the memo is untouched (DR-9).
- `scanAtRest` (`:653`–`:664`): `builders = beaconBuilders(tr, site, tsAll) ++ far`, with the truth from `farBeaconLayer` threaded into `scan.truth`, as `radioOnlyTargetsWith`'s already is. Records keep the fold order (`beaconsAtRest`, `evidence.ail:599`), and each builder's hear draw is keyed by world and look, so the near builders' records are exactly the parent's.

**Determinism.** The pool is a pure function of `(seed, p, drawnLy)`, and a pool grown in slices equals a fresh draw to the same radius (DR-6). Nothing is serialised: a replay rebuilds the truth from the header.

### 5. The cheaper draw: minds-first, exact

In the current slot scan (`cells.ail:735`–`:789`, `scanCandidateSlotsNearWith`) each candidate slot pays for its position (`starPosOf`), its class and HZ draw, then all eight history uniforms. Only then is `hasRareTraceInWindow` tested. A history has a mind only when `u0 < fLife`, `u1 < fMinds` and `u3 < fTech` (`sunholo/worlds` 0.6.0 `historyOf`, V14). Those are raw slot uniforms (`computePrimaryUniforms`, `cells.ail:637`–`:647`), and ageing only lowers `fLife` and `fMinds`. So testing those three first is **a necessary condition, applied earlier**: the result set and every built Target are unchanged. The new private helper `mindsPossibleSlot(seed, p, starKey)` is used by the existing ship-centred scan (a byte-identical speed-up of the dish's own pool) and by the new Sol shell scan `cellRareCandidatesShellWith(seed, p, aged, innerLy, outerLy, maxRadiusLy)`, which is inner-exclusive and outer-inclusive. `lab_source.cellCandidatesShellAged(seed, p, innerLy, outerLy)` wraps it with `cellAgedHook` and `re3RadiusLy()`. GUI paths (`cellRareCandidatesInShell`, `cellFullLeaf`) are untouched.

Prototype measured (V13; scratch copy, VM, 16-core host, load 6–9, 3–7 jobs at once): pure seed 34 to 3,000 ly, 68.8 s → 33.2 s. Seed 7 select to 3,000 ly, 73.1 s → 60.9 s, with the same 284 worlds in the same order. Pure seed 18 to 1,404 ly, 12.2 s → 6.3 s. Leaf iteration alone (Poisson counts, no slots) is 19.6 s to 3,000 ly. That is the floor this order cannot remove. Totals include about 3 s of compile and universe draw (V9).

### 6. Cost, before and after

| Case | Parent `c9073554` | After (expected; the executor measures it with `make loop-far-beacons`) |
|---|---|---|
| Seed 7 select opening (`reach-100pc-3` game) | 36.5 s total on the VM (V15) | Same: region empty, one comparison |
| Seed 7 select, look from a new position | No far work | Same: no far work |
| Rare-life pure universe, `L ≥ 3,000 + |S|`, opening | No far draw (beacons cut at 646 ly) | +~30 s once (the whole sphere, minds-first), then +0 for every later look |
| Pure seed 18 (`L` 1,404 ly), opening | No far draw | +~3 s (Sol ball to 1,404 ly) |
| Same universe, rest at a star `|S|` ly out | No far draw | Only the shell from `drawnLy` to `|S| + L`; at most the sphere's ~30 s over a whole game |

M6's budget (opening < 15 s, a new-position look < 5 s, [loop-real-chart.md](loop-real-chart.md) "Performance budget") holds for every selected and dial universe. It holds for a new-position look in every universe once the sphere is drawn. It does **not** hold for the opening of a rare-life pure universe (+~30 s on the VM, about 5× that in `make play` until ailang#2797 is fixed). D-219 rules out shortening reach, so this is recorded as a measured cost (Risks; OQ-D1).

### 7. Contacts per voyage, before and after (for Mark's dial question)

**There is no persona sweep on the real chart yet.** `loop_bots.ail` is not in the tree (V16), and loop-real-chart M6 plans it. `make loop-agents SEEDS=1..12 BRIEFS=all` runs seven briefs, but its step mode starts new runs on the embedded catalogue (`loop_play.ail:583`–`:586`; `StepArgs` has no `stars`, `:1104`). There `measured` is `None` and this change cannot act. `make loop-minds` likewise uses `newGame` (embedded, V17).

**A cheaper, faithful measurement.** The change alters a voyage's records only through far builders' `QBeacon` records. Near builders' records are identical (§4, fold order and keyed draws). A far record needs (a) a non-empty region at some rest, which needs `L > radR − 0.1` ly (a property of the universe, whatever the route), and (b) a far builder: a candidate in the sphere that builds a beacon and is Technological at some `tEm` in the play window. So per seed and universe, `farBuilders` (the count of (b) when (a) holds, else 0) is an upper bound on the extra distinct beacon contacts any voyage by any persona can gain. When it is 0, contacts per voyage are equal before and after for every route. The new probe entry `farbeacons` prints, per seed 1..12 × {select, pure}: `L`, `radR`, region empty or not, far layer size, `farBuilders`, and the far `QBeacon` records at the opening from Sol. `make loop-far-beacons` runs it (about 4 min: 24 list radii in seconds, plus up to six ~30 s sphere draws; controller's list).

**Measured now (scratch probe, V7–V11):** select seeds 1–12: `L` 464–471 ly, region empty, **+0**. Pure seeds 1 and 4–8: `L` 463–465 ly, **+0**. Pure seeds 2, 3 and 9–12: `L` 486,381 ly to 1,000,000 ly, but the 3,000 ly sphere holds **0** rare candidates, **+0**. Extra probes: pure 18 and pure 34 also have 0. **Before = after in all 26 universes.** For the dial question: far contacts are bounded by the list (160,000 targets, so `L` ≈ 465 ly wherever life is common) and by beacon prevalence (0.1, `evidence.ail:558`). Seed 7 has 284 rare candidates within 3,000 ly, but none of their lists reaches Sol. Dish reach does not set the count of far contacts.

### 8. D-224: a replacement, not a version

No new catalogue id, no `Setup` field, no header flag. The rule replaces today's for every cells catalogue (`cellsRules`: `reach-100pc-3`, `reach-100pc-4`, `catalogue.ail:49`). `reach-100pc` and `-2` keep their far field until LL-21 removes those ids; this design does not touch them, and the embedded game is unchanged. **What moves:** no tracked golden is on a cells id (V18), and the scripted `make loop-real-chart` games are seed 7 select (region empty), so none is expected to move. A run recorded on the current kernel replays unchanged unless its universe has `L > radR` and a far builder; none of the 26 measured does. If the executor's replay checks find one that moves, it is re-recorded (D-224) and listed in the PR. Existing checks that compare beacons against `tsAll` builders (`chart_test.ail:1241`–`:1245`) run in selected universes and stay valid.

### 9. The firewall and D-68

Only `truth.ail` reads the pool's histories. R10's name list (`tools/loop_firewall.sh:107`) gains `BeaconPool|farBeaconLayer|withBeaconPool|cellCandidatesShell|cellRareCandidatesShell` (the last is already matched by `cellRareCandidates`). A new control appends `farBeaconLayer(…)` to a copy of `view.ail` and must trip R10 (DR-11). Rules R1–R12 must still pass.

## Check rows (named checks; each with the mutation it kills)

| Id | Check (`sim/loop/chart_test.ail` unless noted) | Kills |
|---|---|---|
| DR-1 | `farLayerEmptySelected`: seeds {1, 7, 12} select and seed 7 `dial:stapledon` on the fixture cells catalogue, `scanAtRest` at Sol: `measured.beacons` stays `None`, and the `QBeacon` records equal a reference from `beaconsAtRest` over `tsAll` (the parent's builders) | drawing the far layer unconditionally; any change to the near builders' records |
| DR-2 | `farBeaconHeardFromSol`: truth for pure seed 34 (asserts `beaconListRadiusLy > 2,000`, else fails with the value), `Measured.beacons` pre-seeded `{drawnLy: 3000, pool: [technologicalLineage("w2000", (2000,0,0), 0.006)]}`, `scanAtRest` at Sol, t = 3.6, look 1: `radio` holds a `QBeacon` for `w2000` | dropping `far` from the builders; inverting the region test |
| DR-3 | `farBeaconListBound`: the same witness and pre-seeded pool on seed 7 select (`L` 465.47): no record for `w2000`, and the pool is not consulted (region empty) | ignoring `L` in the region or the far filter |
| DR-4 | `leakReachStays`: `radioRestReachLy(stopLookS)` = 646.3579490434918 (±1e-9); the same for a 1,000-year listen; `tvHintReachLy(1,000 yr) < 25` | taking the dish's leak radius from the beacon link |
| DR-5 | `mindsFirstExact`: `cellCandidatesNearAged(seed, p, (400,0,0), 100)` equals the rare-trace filter of `cellFullLeafWith` over every leaf within 100 ly of that point (ids and histories), for seed 7 `dial:teeming` (must be non-empty) and seed 1 select | prefiltering on the wrong uniform (`u2` for `u3`) or on aged `fTech`; a dropped slot |
| DR-6 | `shellSlicesEqualFresh`: for seed 7 select, `shell(326.16, 700) ++ shell(700, 1000)` sorted = `shell(326.16, 1000)` = the `|s| ≤ 1000` part of `cellCandidatesNearAged(Sol, 1000)` (21 worlds) | a seam gap or double count (inner/outer inclusivity); an unsorted merge |
| DR-7 | `farNeededCases`: true for (`L` 3,059.73, `radR` 646.36, ship at site); false for (465.47, 646.36); true for (640, 646.36, ship 10 ly off site); false when the site is not living | `<` vs `≤`; ignoring the ship's offset |
| DR-8 | `beaconNeedCases`: site Sol with `L` 1,404 → 1,404; site at 500 ly with `L` 1,404 → 1,904; `L` 1e6 → 3,000 | a ship-centred ball; no cap at the cells' edge |
| DR-9 | `farLayerFilter`: a pre-seeded pool of four Targets (inside `radR`; beyond `L` of the site; already in `ts`; valid) yields only the valid one; `drawnLy` ≥ need leaves the pool unchanged | duplicate records; redrawing a covered radius |
| DR-10 | `lightConeWindow`: `playWindowLoYr() ≤ −re3RadiusLy()`; for `defaultSetup` and `canonSetup` standard/hard/harshest, `earthClockYears ≤ playWindowHiYr()` | shrinking the window under the §3 argument |
| DR-11 | `tools/loop_firewall.sh` R10 control: `view.ail` + `farBeaconLayer(…)` must fail R10 | a client reading the far pool |
| DR-12 | `make loop-far-beacons` (probe `farbeacons`): 24 rows plus a summary line; every select row reports "region empty" | the report silently skipping a universe |

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-1 | In a universe whose list radius exceeds 2,000 ly, a builder 2,000 ly out with Sol on its list is heard from Sol | `make loop-chart-test` (DR-2) |
| AC-2 | On the parent `c9073554` that builder is never offered (`farPool = []`, `truth.ail:195`, `:595`–`:596`), although `beaconsAtRest` hears it (V6) | recorded in the Verification log; DR-2 fails on the parent's kernel |
| AC-3 | In selected and dial universes (list radius under 646 ly) nothing is drawn and the beacon records are the parent's | `make loop-chart-test` (DR-1, DR-3); `make loop-real-chart` (seed 7 games replay identical) |
| AC-4 | The leak radius stays 646.36 ly for a stop look and for a 1,000-year listen | `make loop-chart-test` (DR-4) |
| AC-5 | The cheaper draw is exact and slices equal a fresh draw | `make loop-chart-test` (DR-5, DR-6) |
| AC-6 | Region, need-radius, filter and light-cone units | `make loop-chart-test` (DR-7–DR-10) |
| AC-7 | Firewall R1–R12 pass; the new R10 control trips | `make loop-firewall` (DR-11) |
| AC-8 | Strict VM = interpreter for the chart checks | `make loop-chart-parity` (controller) |
| AC-9 | Contacts per voyage before/after and the far-draw cost, 12 seeds × select/pure | `make loop-far-beacons` (DR-12, controller) |

## Sub-milestones (60–120 LOC; slice gates are short)

| Id | Slice | LOC | Slice gates (executor) |
|---|---|---:|---|
| D1 | `cells.ail`: `mindsPossibleSlot`, used in `scanCandidateSlotsNearWith`; `cellRareCandidatesShellWith`. `lab_source.ail`: `cellCandidatesShellAged`. Checks DR-5, DR-6 | ~110 | `make loop-chart-test`, `make loop-firewall` |
| D2 | `truth.ail`: `BeaconPool`, `Measured.beacons` (every `Measured` literal gains `beacons: None`), `farBeaconNeeded`, `beaconNeedLy`, `withBeaconPool`, `farBeaconLayer`; `scanAtRest` threads it. Checks DR-7, DR-8, DR-9 | ~115 | `make loop-chart-test`, `make loop-firewall` |
| D3 | Scan-level checks DR-1, DR-2, DR-3, DR-4, DR-10 | ~85 | `make loop-chart-test` |
| D4 | Firewall R10 names and control (DR-11); `CONTRACT.md` note; probe entries `farbeacons` and `farcost` in `loop_chart_probe.ail`; `make loop-far-beacons` (DR-12) | ~90 | `make loop-firewall` (1 s); probe entry type-checks (`ailang check --package sim`) |

**Controller's list (not slice gates):** `make loop-chart-parity`, `make play-quick`, `make loop-real-chart`, `make loop-far-beacons` (~4 min, the §7 report and the §6 costs), then the background play gates and the GitHub fast tier. No local `make loop-test`, `loop-parity`, `make test` or `LONG=1` (D-218).

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| A rare-life pure opening costs +~30 s on the VM (×~5 in `make play`, ailang#2797), over M6's 15 s | Measured and reported (§6). Only the player's hardcore `pure` choice reaches it, and only when `L > 646` ly. Further byte-identical leaf-loop speed-ups (hoist `muLeaf` per `cz`; FNV over the digits without building the `leafKey` string) attack the 19.6 s floor: OQ-D1 |
| The minds-first reorder changes the dish pool's output | DR-5 against full leaves; DR-6; the prototype gave the same 284 ids in order (V13) |
| A world appears both in `tsAll` and in `far` | Filtered by world id (DR-9) |
| The §3 light-cone bound fails for a future opening that looks before reaching Sol | DR-10 pins the window; a new opening must keep `t ≥ |x|` at its looks or widen the window |
| The `Measured` record gains a field, so every literal must change | D2 lists them; the type checker finds any it misses |

## Open questions

| # | Question | Status |
|---|---|---|
| OQ-D1 | Rare-life pure openings exceed M6's budget by ~30 s. | Informational. D-219 authorises cheaper draws; the leaf-loop speed-ups are a follow-up row if Mark plays pure universes. |
| OQ-D2 | Mid-IR waste heat (`sim/data/detect.ail` `mirWasteHeatSnr`, Wright et al. 2014) is not a loop instrument. | Informational. LL-18 says "where the kernel models it"; adding it is a new instrument, a separate row. |
| OQ-D3 | Far contacts are +0 in all 26 universes; the list size (160,000) and prevalence (0.1) set them. | For Mark's dial question; no change proposed here. |

## Deliverables

`sim/cells.ail`, `sim/lab_source.ail`, `sim/loop/truth.ail`, `sim/loop/chart_test.ail` (DR-1–DR-10), `sim/tools/loop_chart_probe.ail` (`farbeacons`, `farcost`), `mk/loop-chart.mk` (`loop-far-beacons`), `tools/loop_firewall.sh` (R10 names, control), `sim/loop/CONTRACT.md`, the sprint JSON, a changelog entry, and the §7 report in the PR body.

## Verification log

Scratch probe: `/tmp/i193/sim/tools/i193probe.ail` in a `git archive HEAD sim` copy (`/tmp/i193`), run as `A=…/stapledons-godot/runtime/bin/ailang; $A run --quiet --package-dir sim --bytecode --caps IO --max-recursion-depth 1000000 --entry <e> --args-json '<json>' sim/tools/i193probe.ail`. Host: 16 cores, load 6–9, several jobs at once.

| # | Claim | Command | Observed |
|---|---|---|---|
| V1 | Base commit and runtime | `git rev-parse --short HEAD`; `$A --version` | `c9073554`; `AILANG v1.0.0`, commit `32083c8` |
| V2 | Builders = targets + far pool; far pool empty on cells rules | `sed -n 190,196p;595,596p;653,664p sim/loop/truth.ail` | `:195` `let farPool = if withCells then []`; `:596` `ts ++ filter(… tr.farPool)`; `:663` `beaconBuilders(tr, site, tsAll)` |
| V3 | Waste heat not in the kernel (with a positive control) | `git grep -n -i -E 'wasteheat\|mirWaste' -- sim/loop sim/evidence.ail \| wc -l`; same on `sim/data/detect.ail` | `0`; control `11` |
| V4 | Leak reach for 1 h … 1,000 yr listens | entry `main`, `{"what":"reach"}` | radar hint 646.3579490434918; TV hint 0.42 / 2.17 / 4.06 / 7.22 / 12.85 / 22.84 ly; rest reach 646.3579490434918 for all six |
| V5 | Beacon S/N-10 reach and hear chance | same run | `beaconSnr10Ly=8414.682135600218`; 30 d at 2,000 ly 0.9999999078639916 |
| V6 | Witness heard only with a long list | entry `witness`, `{"r":3059.73}` | `u2=0.006 hasBeacon=true listR=3059.73 heard=1 snr=177.017`; `listR=465.47 heard=0` |
| V7 | List radius, select seeds 1–12 | entry `lists`, `{"seed":13,"mode":"select"}` | 465, 466, 464, 464, 471, 470, 465, 464, 464, 465, 465, 469 ly |
| V8 | List radius, dial presets (seed-independent) | entry `main`, `{"what":"list","mode":"dial:…"}` | lonely 545.28, scattered 547.65, stapledon 559.56, teeming 485.83 |
| V9 | List radius, pure seeds 1–40 (3.3 s total) | entry `lists`, `{"seed":41,"mode":"pure"}` | seeds 1, 4–8: 463–465; 2, 9–13: 1,000,000; 3: 486,380; 18: 1,404 (fLife 0.049); 34: 3,059 (fLife 0.0073, fMinds 0.141, fTech 0.061, lifetime 21.9 Myr) |
| V10 | Far rare candidates, pure | entry `main`, `{"what":"far","mode":"pure","r":3000}`, seeds 2, 3, 9–12, 34; seed 18 at `r` 1404 | `pool=0 … builders=0` for every one |
| V11 | Seed 7 select rare candidates | `far`, r 1000; `mf`, `{"what":"base","r":3000}` | 1,000 ly: `pool=21 beyondRadR=15 inList=0 builders=0`; 3,000 ly: `n=284` |
| V12 | Current scan cost about Sol (total incl. ~3 s compile) | `/usr/bin/time -p` on `far` | seed 34: 1,000 ly 6.26 s, 2,000 ly 26.41 s, 3,000 ly 68.77 s; seed 18 1,404 ly 12.23 s |
| V13 | Minds-first prototype (`cellMindsFirstNear`, scratch `cells.ail`) | entry `mf`, modes `base`/`mf`/`leaves` | seed 34 3,000 ly: mf 33.16 s, leaves 19.62 s; seed 7 3,000 ly: base 73.10 s, mf 60.88 s, id lists byte-identical (`[ "$a" = "$b" ]`), 284 worlds |
| V14 | A mind needs `u0<fLife`, `u1<fMinds`, `u3<fTech` | `sed -n` on `~/.ailang/cache/registry/sunholo/worlds/0.6.0/history.ail` `historyOf` | `if life>=p.fLife then barren()`; `if rank>=p.fMinds \|\| tech>=p.fTech then {…mind:None}` |
| V15 | Seed 7 openings today | `loop_chart_probe.ail` entries `game`, `truth4`, `radio4` (3 in parallel) | `game candidates=13` 36.46 s; `truth4 … gate=3340` 26.35 s; `radio4 heard=1299 cells=0` 28.88 s |
| V16 | No loop persona bots (with control) | `git ls-files \| grep -c loop_bots`; `… grep -c sim/tools/loop_minds.ail` | `0`; control `1` |
| V17 | Agents and loop-minds play the embedded catalogue | `sed -n 583,586p sim/tools/loop_play.ail`; `grep -n newGame sim/tools/loop_minds.ail` | `None => embeddedId()`; `:163`, `:290`, … `newGame(seed, setup)` |
| V18 | No tracked fixture on a cells id (with control) | `git grep -l 'reach-100pc' -- tests mk` | only `mk/loop-chart.mk`, `mk/loop-tui.mk` (positive control: the ids are found in mk) |
| V19 | Light-cone window constants | `sed -n 52,53p sim/cells.ail`; `grep -n earthClockYears sim/loop/types.ail` | `playWindowLoYr = −3000`, `playWindowHiYr = 100000`; `earthClockYears: 100000.0` (`:164`) |
| V20 | Firewall passes on the parent; R10 names | `make loop-firewall`; `sed -n 107p tools/loop_firewall.sh` | `loop-firewall: PASS …` (1.5 s); `re_cells_name='cellStarLookup\|…\|CellPool'` |
