# R3-LOOP-DISH-PHYSICS-REACH: the dish hears every beacon aimed at the ship's star, to its link budget (DR-1..DR-13)

**Status:** Planned (design only; nothing built). Written by the mission loop in iteration 193 (2026-12-19) for charter row **LL-18**, "The dish at its physics reach (D-219; priority: before LL-9)", from [loop-real-chart-cells.md](loop-real-chart-cells.md) OQ-C1 and [reach.md](reach.md) line 177 (the sliced beacon shell).
**Release:** R3, loop lab (D-185: new rules go into the `sim/loop/` kernel and the TUI first). Branch `mission/stapledon-iter193-ll18` from `origin/play/loop-lab` `c9073554`; the PR targets `play/loop-lab`.
**Priority:** P1 (Mark: before LL-9's follow-ups). Today a beacon is heard only from a builder inside the dish's leak radius, 646.36 ly. That limit comes from the leak link budget, not the beacon's, which reaches S/N 10 at 8,415 ly (V5). D-219 says every instrument's reach comes from its own link budget.
**Implements:** design repo (`sunholo-data/stapledons-design`) [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §7 (radio reach by the ladder) and [features/next/galaxy-beyond-measurement.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/galaxy-beyond-measurement.md) §2 (lazy, deterministic cells); [loop-lab.md](loop-lab.md) §1.6 (beacons aim at the 160,000 nearest living-world stars, Benford et al. 2010); [reach.md](reach.md) line 177 ("Beacons, later: rare over a shell, run once per stop in slices"). Ledger: **D-219** (reach follows the link budget; cost is solved by slicing, memoising or a cheaper draw, never by shortening reach), **D-224** (a rule change replaces the old rule; no new Setup field, header flag or catalogue id), **D-68** (the View never shows what the ship cannot know), **D-185** (text first, kernel first), **D-187** (the ship learns only from fair worlds), D-7 (no hidden state).
**Scope:** (1) the ship's beacon builders become every world whose beacon list holds the ship's star, within the cells' 3,000 ly sphere, not only those within 646 ly; (2) the rare layer comes from the dish's existing memo (`Measured.cells`) and the existing aged scan: in a universe whose list can reach past the dish, that memo becomes Sol-centred and grows outward one shell at a time, so no volume is drawn twice; no new cache, no new traversal (§10); (3) a cheaper, exact "minds-first" order for that scan; (4) the contacts-per-voyage report for Mark.
**Out of scope:** leaks (they are already at their physics reach, §1); mid-IR waste heat (not modelled in the kernel, §1; OQ-D2); LL-21's removal of old ids and flags; the embedded catalogue and `reach-100pc`/`-2` (their far field stays until LL-21); the GUI and Universe Lab (`cells.ail` gains one export; existing exports keep their outputs byte for byte; the GUI's `cellRareCandidatesInShell` is not touched, §10).
**Depends on:** `c9073554` (M3 cells and M4 planets merged: `cellsRules`, `Measured.cells`, `withCellPool`, `cellCandidatesNearAged`); starmap assets (`make starmap-assets`); AILANG v1.0.0 (V1); `sunholo/observe` 0.11.0 (beacon link, `designBeaconTargets`). No package bump: every reach used here is an existing function (§1, gate 3).
**Round 1 revision (quorum, 2026-12-19).** `gemini-4-neon` blocked round 1 on completeness: the draft added a second rare-candidate cache and a second shell scanner without a conflict-surface analysis. Changes are marked **[Q193]**: §4 now reuses `Measured.cells` (no `BeaconPool`, no new `Measured` field); §5 extends the existing aged iterator with an inner bound instead of adding a scanner; the new §10 is the conflict surface; DR-6, DR-8 and DR-9 are restated, DR-13 is new; V21–V23 inspect the reused code (Quorum log).
**Estimated LOC:** about 400: `sim/cells.ail` ~55, `sim/lab_source.ail` ~8, `sim/loop/truth.ail` ~80, `sim/loop/chart_test.ail` ~175, `sim/tools/loop_chart_probe.ail` ~60, `mk/loop-chart.mk` ~15, `tools/loop_firewall.sh` ~8, `sim/loop/CONTRACT.md` ~6.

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

Measured on `c9073554` (Verification log V1–V20; reused code V21–V23):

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

New builders = **the far layer**: worlds `b` with `|b − x| > radR` (inside `radR` they are already in `tsAll`), `|b − S| ≤ L` and `|b| ≤ 3,000 ly` (the cells' edge, `re3RadiusLy`). They come from the cells' rare candidates and, for completeness when the ship is far from Sol, from the catalogue's own candidates beyond `radR` (the radio gate's stars and, on `reach-100pc-4`, `m.catalogued`), filtered as `radioOnlyTargetsWith` already filters them inside `radR` (`:628`–`:640`, V26). **[C193]** They stay in scope (D-219: no reach cut) and DR-9 carries a catalogue case. The beacon's own reach needs no new cut: inside the sphere no builder is more than 6,000 ly from the ship, below the 8,415 ly S/N-10 reach, and beyond that `beaconHearChance` already falls with the link budget.

**When the layer is empty, nothing is drawn.** The region is empty exactly when `L + |x − S| ≤ radR`. The ship rests within 0.1 ly of its star (`inSystemLy`, `beaconSiteAt`), and every selected and dial universe measured has `L ≤ 560 ly < 646.36 ly` (V7–V8). So the default game does one comparison per look, draws nothing, and its records are byte-identical (DR-1).

### 3. Why the rare layer holds every far builder

The cells-doc argument (loop-real-chart-cells §1) extends to 3,000 ly. The ship starts at Sol, or reaches Sol before its first look in the hole opening (`step.ail:137`–`:149`), and never outruns light, so at every look `t ≥ |x|`, taking Sol as the origin. A builder with `|b| ≤ 3,000` is therefore heard at emission time `tEm = t − |b − x| ≥ t − |x| − |b| ≥ −3,000`, and `tEm ≤ t ≤` Earth's clock `≤ 100,000`. That is the cells' play window exactly (`cells.ail:52`–`:53`). A Technological world at `tEm` has a trace in the window, so it is in the candidate layer and passes `hasRareTraceInWindow` (`cells.ail:393`–`:397`). The common layer cannot hold one, for the cells doc's reason. DR-10 pins `playWindowLoYr() ≤ −re3RadiusLy()` and every setup's clock `≤ playWindowHiYr()`.

### 4. The far layer: the dish's own memo, made Sol-centred where the list is long [Q193]

**One cache, not two.** The dish already memoises its rare candidates in `Measured.cells: Option[CellPool]`, with `CellPool = { at, radiusLy, pool }` (`truth.ail:75`–`:76`). `withCellPool` (`:599`–`:612`) reuses it only for the same position and a radius at least as large; otherwise it draws a fresh ship-centred ball (V22). The far layer is the same layer (aged rare candidates, `326.16 < |s| ≤ 3,000`) over a larger volume, so it lives in the same record, and `Measured` gains no field. What changes is the shape of the memo, and only in one kind of universe:

- `longList(tr, radR) = beaconListRadiusLy(tr.priorVec) + inSystemLy() > radR`. This is a property of the universe, the same at every rest, because the ship rests within `inSystemLy` (0.1 ly) of its site (`beaconSiteAt`, `:576`–`:581`; every branch of `beaconSiteAt` returns a star within `inSystemLy` of `pos`, and its only kernel call is `scanAtRest` `:662`, V24 **[C193]**). It is false in every selected and dial universe measured (V7–V8). **When false, `withCellPool` and every caller run exactly as on the parent**, byte for byte; the far layer is never drawn.
- When true, the memo is **Sol-centred** (`at` = Sol) and only grows. A request for a ball `(c, r)` is *covered* when `cp.at` is Sol and either `|c| + r ≤ cp.radiusLy` or `cp.radiusLy ≥ re3RadiusLy()`. A covered request is answered by filtering the pool with the scan's own predicate (`dist2Vec(w.pos, c) ≤ r·r`, the same expression as `cells.ail:757`), so it equals a fresh `cellCandidatesNearAged(c, r)` in ids and histories; **[C193]** the memo is kept in world-id order and every comparison sorts both sides by world id first (V25), so in a long-list universe the dish's list is in world-id order, a rule replacement under D-224 (DR-6, DR-14). An uncovered request draws **only the new shell** `(cp.radiusLy, R']` around Sol with the same aged iterator (§5), merges it by world id, and stores `{ at: Sol, radiusLy: R' }`.
- `farNeedLy(site, ship, radR) = min(re3RadiusLy(), max(|ship| + radR, |site.star| + L))`: the one Sol radius that answers both readers at this rest (DR-8). In a long-list universe `scanAtRest` grows the memo to it **once, before** `radioOnlyTargetsWith`. The dish's request is then covered, and so is the beacon layer's.
- **[C193]** `growCellPool(seed, p, cp: Option[CellPool], c, r, needLy, long: bool) -> CellPool`: a pure helper holding the grow logic, which takes the long-list decision as an argument; `withCellPool` calls it with `longList(tr, radR)`. This is what lets DR-14 force the long-list branch on a dense universe.
- `farBeaconNeeded(site, radR) = site.living && longList` (exported, DR-7). **[C193]** One predicate: no separate ship-offset test, because the ship is always within `inSystemLy` of its site (V24).
- `farBeaconLayer(tr, seed, site, ship, radR, ts) -> [Target]`: under `cellsRules` and `farBeaconNeeded`, it returns the memo's worlds in the §2 region plus the catalogue's candidates there, minus world ids already in `ts`, sorted by world id. It reads the memo and never draws (DR-9).
- `scanAtRest` (`:653`–`:664`): `builders = beaconBuilders(tr, site, tsAll) ++ far`. The grown memo is threaded into `scan.truth`, as `radioOnlyTargetsWith`'s already is. Records keep the fold order (`beaconsAtRest`, `evidence.ail:599`), and each builder's hear draw is keyed by world and look, so the near builders' records are exactly the parent's.

A game in a long-list universe therefore draws at most the 3,000 ly sphere once, in disjoint Sol shells, however the ship moves. A universe whose `L ≥ 3,000` draws the whole sphere at its first look and nothing afterwards. The sweep's own draw (`sweepTargets`, `:824`–`:825`, a separate `G` action from the hole) is unchanged.

**Determinism.** The memo is a pure function of `(seed, p, radiusLy)` and of `longList`. A Sol pool grown in slices equals a fresh draw to the same radius (DR-6). Nothing is serialised: a replay rebuilds the truth from the header.

### 5. The cheaper draw: minds-first, exact, on the existing aged iterator [Q193]

**No new traversal.** The loop's rare candidates already come from one aged iterator: `cellRareCandidatesNearWith` → `scanXRangeNearWith` / `scanYRangeNearWith` / `scanZRangeNearWith` → `scanCandidateSlotsNearWith` (`cells.ail:735`–`:882`; called through `lab_source.cellCandidatesNearAged`, `:733`–`:734`). It gains **one private parameter**, `inner2` (squared inner radius about the centre). It skips a leaf whose farthest point from the centre is within `inner2` before drawing its count, and a slot with `dCtr2 ≤ inner2`, mirroring the GUI scan's `effInner2` (`cells.ail:514`–`:515`). The existing export passes `inner2 = −1.0` and is unchanged. One new export, `cellRareCandidatesNearShellWith(seed, p, aged, center, innerLy, radiusLy, maxRadiusLy)`, passes `innerLy²`; `lab_source.cellCandidatesShellAged(seed, p, center, innerLy, radiusLy)` wraps it with `cellAgedHook` and `re3RadiusLy()`. The shell is inner-exclusive and outer-inclusive.

**Minds-first.** In `scanCandidateSlotsNearWith` each slot pays for its position (`starPosOf`), its class and HZ draws, then all eight history uniforms, before the first `hasRareTraceInWindow` test, which is on the unaged history (`:766`–`:769`). A history has a mind only when `u0 < fLife`, `u1 < fMinds` and `u3 < fTech` (`sunholo/worlds` 0.6.0 `historyOf`, V14), and `u0`, `u1`, `u3` are raw slot uniforms (`computePrimaryUniforms`, `:637`–`:647`; only `u4` goes through `onsetForLayer`). A new private helper, `mindsPossibleSlot(seed, p, starKey)`, tests those three first, under the universe's unaged `p`. It rejects only slots whose unaged history has no mind, which the existing first test already rejects. So the result set and every built Target are unchanged (V23 proves this for every stellar age).

Prototype measured (V13; scratch copy, VM, 16-core host, load 6–9, 3–7 jobs at once): pure seed 34 to 3,000 ly, 68.8 s → 33.2 s. Seed 7 select to 3,000 ly, 73.1 s → 60.9 s, with the same 284 worlds in the same order. Pure seed 18 to 1,404 ly, 12.2 s → 6.3 s. Leaf iteration alone (Poisson counts, no slots) is 19.6 s to 3,000 ly. That is the floor this order cannot remove. Totals include about 3 s of compile and universe draw (V9).

### 6. Cost, before and after

| Case | Parent `c9073554` | After (expected; the executor measures it with `make loop-far-beacons`) |
|---|---|---|
| Seed 7 select opening (`reach-100pc-3` game) | 36.5 s total on the VM (V15) | Same: region empty, one comparison |
| Seed 7 select, look from a new position | No far work | Same: no far work |
| Rare-life pure universe, `L ≥ 3,000 + |S|`, opening | No far draw (beacons cut at 646 ly) | +~30 s once (the whole sphere, minds-first), then +0 for every later look |
| Pure seed 18 (`L` 1,404 ly), opening | No far draw | +~3 s (Sol ball to 1,404 ly) |
| Same universe, rest at a star `|S|` ly out | Dish ball drawn fresh (~1–3 s) | Only the Sol shell from the memo's radius to `farNeedLy`; the dish's ball is filtered from it. At most the sphere's ~30 s over a whole game |

M6's budget (opening < 15 s, a new-position look < 5 s, [loop-real-chart.md](loop-real-chart.md) "Performance budget") holds for every selected and dial universe. It holds for a new-position look in every universe once the sphere is drawn. It does **not** hold for the opening of a rare-life pure universe (+~30 s on the VM, about 5× that in `make play` until ailang#2797 is fixed). D-219 rules out shortening reach, so this is recorded as a measured cost (Risks; OQ-D1).

### 7. Contacts per voyage, before and after (for Mark's dial question)

**There is no persona sweep on the real chart yet.** `loop_bots.ail` is not in the tree (V16), and loop-real-chart M6 plans it. `make loop-agents SEEDS=1..12 BRIEFS=all` runs seven briefs, but its step mode starts new runs on the embedded catalogue (`loop_play.ail:583`–`:586`; `StepArgs` has no `stars`, `:1104`). There `measured` is `None` and this change cannot act. `make loop-minds` likewise uses `newGame` (embedded, V17).

**A cheaper, faithful measurement.** The change alters a voyage's records only through far builders' `QBeacon` records. Near builders' records are identical (§4, fold order and keyed draws). A far record needs (a) a non-empty region at some rest, which needs `L > radR − 0.1` ly (a property of the universe, whatever the route), and (b) a far builder: a candidate in the sphere that builds a beacon and is Technological at some `tEm` in the play window. So per seed and universe, `farBuilders` (the count of (b) when (a) holds, else 0) is an upper bound on the extra distinct beacon contacts any voyage by any persona can gain. When it is 0, contacts per voyage are equal before and after for every route. The new probe entry `farbeacons` prints, per seed 1..12 × {select, pure}: `L`, `radR`, region empty or not, far layer size, `farBuilders`, and the far `QBeacon` records at the opening from Sol. `make loop-far-beacons` runs it (about 4 min: 24 list radii in seconds, plus up to six ~30 s sphere draws; controller's list).

**Measured now (scratch probe, V7–V11):** select seeds 1–12: `L` 464–471 ly, region empty, **+0**. Pure seeds 1 and 4–8: `L` 463–465 ly, **+0**. Pure seeds 2, 3 and 9–12: `L` 486,381 ly to 1,000,000 ly, but the 3,000 ly sphere holds **0** rare candidates, **+0**. Extra probes: pure 18 and pure 34 also have 0. **Before = after in all 26 universes.** For the dial question: far contacts are bounded by the list (160,000 targets, so `L` ≈ 465 ly wherever life is common) and by beacon prevalence (0.1, `evidence.ail:558`). Seed 7 has 284 rare candidates within 3,000 ly, but none of their lists reaches Sol. Dish reach does not set the count of far contacts.

### 8. D-224: a replacement, not a version

No new catalogue id, no `Setup` field, no header flag. The rule replaces today's for every cells catalogue (`cellsRules`: `reach-100pc-3`, `reach-100pc-4`, `catalogue.ail:49`). `reach-100pc` and `-2` keep their far field until LL-21 removes those ids; this design does not touch them, and the embedded game is unchanged. **What moves:** no tracked golden is on a cells id (V18), and the scripted `make loop-real-chart` games are seed 7 select (region empty), so none is expected to move. A run recorded on the current kernel replays unchanged unless its universe has `L > radR` and a far builder; none of the 26 measured does. If the executor's replay checks find one that moves, it is re-recorded (D-224) and listed in the PR. Existing checks that compare beacons against `tsAll` builders (`chart_test.ail:1241`–`:1245`) run in selected universes and stay valid.

### 9. The firewall and D-68

Only `truth.ail` reads the pool's histories. R10's name list (`tools/loop_firewall.sh:107`) already holds `withCellPool`, `CellPool` and `cellRareCandidates` (which covers `cellRareCandidatesNearShellWith`). It gains `farBeaconLayer|farNeedLy|cellCandidatesShell`. A new control appends `farBeaconLayer(…)` to a copy of `view.ail` and must trip R10 (DR-11). Rules R1–R12 must still pass.

### 10. Conflict surface: what already exists, and what is reused [Q193]

| Existing machinery | What it does (V21–V22) | Decision |
|---|---|---|
| `cells.cellRareCandidatesInShell` (`cells.ail:613`–`:635`) and its private traversal `scanXRange` → `scanCandidateSlotsInShell` (`:494`–`:611`) | **Unaged**: one history test on `computePrimaryHistory(seed, p, …)` (`:277`–`:285`, `:524`–`:525`); no per-star 3,000 ly clip (only `rOrig2 ≤ rIn2`, `dCtr2 ≤ effInner2`, `dCtr2 > outer2`, `:514`–`:515`); inner bound `max(326.16, innerLy)` about the **centre** (`:620`). Callers: the GUI and Universe Lab far field (`lab_source.ail:695`, the `SourceReach3000Cells` branch); `cells_test.ail:265`, `:282`, `:329`; `chart_test.ail:986`, `:992`, `:1040` as the unaged reference for CC-3 | **Not used, not changed.** The far layer must be aged (D-193; the loop ages every world, cells doc §2), clipped per star at 3,000 ly ([C191]) and drawn through the per-star hook `aged(id, mSun)`, which needs `id` and `mass` before the second test. The GUI traversal has none of these. Routing the GUI export through the aged iterator with an identity hook would be byte-identical (CC-3 already checks `cellRareCandidatesNearWith(idHook, Sol, R)` against it, `chart_test.ail:985`–`:986`), but it would move a GUI export, which needs the GUI's gates (`cells_test`, `make reach-cells-vm`), for no gain to this row. Left as OQ-D4. **LL-18 adds no traversal:** the inner bound joins the existing aged iterator (§5) |
| `cells.cellRareCandidatesNearWith` and `scanCandidateSlotsNearWith` (`:735`–`:882`), via `lab_source.cellCandidatesNearAged` (`:733`–`:734`) | The loop's only aged rare scan: unaged test first, then aged (`:766`–`:777`), per-star clip, no centre exclusion. Callers: `truth.ail:606`, `:610`, `:825`; tests; the probe | **Reused and extended**: gains the private `inner2` (−1 for the existing export) and `mindsPossibleSlot`. One new thin export for a shell |
| `truth.Measured.cells: Option[CellPool]` and `withCellPool` (`truth.ail:75`–`:76`, `:599`–`:612`) | Ship-centred ball `{at: pos, radiusLy: radR}`; reused only at the same position with radius ≥ `radR` (filtered by `norm`), else redrawn fresh. Read only by `radioOnlyTargetsWith` (`:626`); tests read `m.cells` at `chart_test.ail:1162`, `:1225`, `:1392`–`:1404`, `:1597`–`:1600`, all in selected universes (`defaultSetup`, or `cdenseCellsTruth`, which keeps the select prior) | **Reused as the one memo.** No `BeaconPool`. Short-list universes keep its exact behaviour, so those tests see the same memo. Long-list universes make it Sol-centred and growing (§4) |
| `truth.Truth.farPool` and `beaconBuilders` (`:84`, `:595`–`:596`) | The far field's lineages; `[]` on cells rules | Kept as is for `reach-100pc`/`-2` (LL-21 removes them). The far layer is appended next to it |

**No volume is drawn twice in a rest.** In a short-list universe the only rare draw in a rest is the dish's ship-centred ball, as on the parent; the far layer is never drawn. In a long-list universe the only rare draw in a rest is one Sol shell `(R, farNeedLy]`, made before both readers, which then filter it. Across a game the shells are disjoint, because `R` only grows. A leaf wholly inside `R` is skipped before its Poisson count (the `inner2` leaf test). Only leaves cut by the seam sphere are counted again, and their inner slots are rejected by position before anything is built: one leaf layer, about 3,300 of the sphere's 1.8 × 10⁶ leaves at `R` = 646 ly. DR-13 checks that a second rest at a covered position draws nothing. Overlaps that existed before this row are unchanged and out of scope: the parent redraws the dish's ball at each new position in short-list universes, and the `G` sweep draws its own ball from the hole.

## Check rows (named checks; each with the mutation it kills)

| Id | Check (`sim/loop/chart_test.ail` unless noted) | Kills |
|---|---|---|
| DR-1 | `farLayerEmptySelected`: seeds {1, 7, 12} select and seed 7 `dial:stapledon` on the fixture cells catalogue, `scanAtRest` at Sol: `measured.cells` is the parent's ship-centred `{at: Sol, radiusLy: 646.36}` with the parent's pool, and the `QBeacon` records equal a reference from `beaconsAtRest` over `tsAll` (the parent's builders) | drawing the far layer unconditionally; a Sol-centred memo in a short-list universe; any change to the near builders' records |
| DR-2 | `farBeaconHeardFromSol`: truth for pure seed 34 (asserts `beaconListRadiusLy > 2,000`, else fails with the value), `Measured.cells` pre-seeded `{at: Sol, radiusLy: 3000, pool: [technologicalLineage("w2000", (2000,0,0), 0.006)]}` (covered, so nothing is drawn), `scanAtRest` at Sol, t = 3.6, look 1: `radio` holds a `QBeacon` for `w2000` | dropping `far` from the builders; inverting the region test |
| DR-3 | `farBeaconListBound`: the same witness on seed 7 select (`L` 465.47), with the same pre-seeded memo: no record for `w2000` (short list, region empty) | ignoring `L` in the region or the far filter |
| DR-4 | `leakReachStays`: `radioRestReachLy(stopLookS)` = 646.3579490434918 (±1e-9); the same for a 1,000-year listen; `tvHintReachLy(1,000 yr) < 25` | taking the dish's leak radius from the beacon link |
| DR-5 | `mindsFirstExact`: `cellCandidatesNearAged(seed, p, (400,0,0), 100)` equals the rare-trace filter of `cellFullLeafWith` over every leaf within 100 ly of that point (ids and histories), for seed 7 `dial:teeming` (must be non-empty) and seed 1 select | prefiltering on the wrong uniform (`u2` for `u3`) or on aged `fTech`; a dropped slot |
| DR-6 | `shellSlicesEqualFresh`: for seed 7 select, `shell(Sol, 326.16, 700) ++ shell(Sol, 700, 1000)` sorted = `cellCandidatesNearAged(Sol, 1000)` (21 worlds); and the covered-filter of that Sol pool at (400, 0, 0), radius 600 equals `cellCandidatesNearAged((400,0,0), 600)` byte for byte | a seam gap or double count (inner/outer inclusivity); an unsorted merge; a covered filter whose predicate differs from the scan's |
| DR-7 | `farNeededCases`: true for (`L` 3,059.73, `radR` 646.36, ship at site); false for (465.47, 646.36); **[C193]** true for (646.30, 646.36, ship 0.1 ly off site); false when the site is not living; `longList` false for every select seed 1–12 truth | `<` vs `≤`; dropping the `inSystemLy` margin from `longList` |
| DR-8 | `farNeedCases`: ship and site at Sol, `L` 1,404 → 1,404; site at 500 ly, `L` 1,404 → 1,904; `L` 465 at Sol → 646.36 (the dish's ball); `L` 1e6 → 3,000 | a ship-centred ball; forgetting the dish's own need; no cap at the cells' edge |
| DR-9 | `farLayerFilter`: a Sol memo of four Targets (inside `radR`; beyond `L` of the site; already in `ts`; valid) yields only the valid one, and the memo record is unchanged afterwards; **[C193]** a catalogue candidate beyond `radR` and within `L` of the site is in the layer, one beyond `L` is not | duplicate records; the reader drawing; dropping the catalogue's far candidates |
| DR-13 | `oneShellPerRest`: pure seed 18 (asserts `L > 646.36`): `scanAtRest` at Sol leaves `measured.cells = {at: Sol, radiusLy: 1,404.86…}`; a second `scanAtRest` at Sol (look 2) leaves the memo record identical (no draw); the dish's list both times equals the fresh `cellCandidatesNearAged(Sol, 646.36)` filter | a second cache or a ship-centred redraw in a long-list universe; a memo that shrinks |
| DR-14 | **[C193]** `solMemoGrowsNonVacuous`: seed 7 select (dense: 21 worlds to 1,000 ly, 284 to 3,000 ly), long-list forced true through `growCellPool`. (a) From `None`, a request (Sol, 646.36) with need 1,000 gives a pool that is non-empty and equals `cellCandidatesNearAged(Sol, 1000)` in ids, histories and order (both sorted by world id). (b) A second request at (400, 0, 0), r 646.36, need 1,500 gives a memo equal to a fresh Sol draw to 1,500, and the returned dish list equals `cellCandidatesNearAged((400,0,0), 646.36)` (both sorted by world id). (c) A third, covered request leaves the record identical | an empty or dropped pool; an unsorted or duplicate merge; a wrong stored radius; a wrong coverage inequality |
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
| AC-6b | One memo, one shell per rest in a long-list universe, grown non-vacuously; the short-list memo is the parent's | `make loop-chart-test` (DR-13, DR-14, DR-1) |
| AC-7 | Firewall R1–R12 pass; the new R10 control trips | `make loop-firewall` (DR-11) |
| AC-8 | Strict VM = interpreter for the chart checks | `make loop-chart-parity` (controller) |
| AC-9 | Contacts per voyage before/after and the far-draw cost, 12 seeds × select/pure | `make loop-far-beacons` (DR-12, controller) |

## Sub-milestones (60–120 LOC; slice gates are short)

| Id | Slice | LOC | Slice gates (executor) |
|---|---|---:|---|
| D1 | `cells.ail`: the private `inner2` on the aged iterator (`scanXRangeNearWith` … `scanCandidateSlotsNearWith`; −1 from the existing export), `mindsPossibleSlot`, the export `cellRareCandidatesNearShellWith`. `lab_source.ail`: `cellCandidatesShellAged`. Checks DR-5, DR-6 | ~110 | `make loop-chart-test`, `make loop-firewall` |
| D2 | `truth.ail`: `longList`, `farNeedLy`, `farBeaconNeeded`, `growCellPool` (**[C193]**); `withCellPool` gains the Sol-centred, grow-only branch (the short-list branch unchanged); `farBeaconLayer`; `scanAtRest` grows the memo once, then threads it. Checks DR-7, DR-8, DR-9 | ~115 | `make loop-chart-test`, `make loop-firewall` |
| D3 | Scan-level checks DR-1, DR-2, DR-3, DR-4, DR-10, DR-13, DR-14 (**[C193]**) | ~95 | `make loop-chart-test` |
| D4 | Firewall R10 names and control (DR-11); `CONTRACT.md` note; probe entries `farbeacons` and `farcost` in `loop_chart_probe.ail`; `make loop-far-beacons` (DR-12) | ~90 | `make loop-firewall` (1 s); probe entry type-checks (`ailang check --package sim`) |

**Controller's list (not slice gates):** `make loop-chart-parity`, `make play-quick`, `make loop-real-chart`, `make loop-far-beacons` (~4 min, the §7 report and the §6 costs), then the background play gates and the GitHub fast tier. No local `make loop-test`, `loop-parity`, `make test` or `LONG=1` (D-218).

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| A rare-life pure opening costs +~30 s on the VM (×~5 in `make play`, ailang#2797), over M6's 15 s | Measured and reported (§6). Only the player's hardcore `pure` choice reaches it, and only when `L > 646` ly. Further byte-identical leaf-loop speed-ups (hoist `muLeaf` per `cz`; FNV over the digits without building the `leafKey` string) attack the 19.6 s floor: OQ-D1 |
| The minds-first reorder changes the dish pool's output | DR-5 against full leaves; DR-6; the prototype gave the same 284 ids in order (V13) |
| A world appears both in `tsAll` and in `far` | Filtered by world id (DR-9) |
| The §3 light-cone bound fails for a future opening that looks before reaching Sol | DR-10 pins the window; a new opening must keep `t ≥ |x|` at its looks or widen the window |
| Changing `withCellPool` moves the dish's memo in today's games | The short-list branch is the parent's code unchanged; DR-1 pins the memo record and pool; the existing memo checks (`chart_test.ail:1162`, `:1392`–`:1404`) run in short-list universes |
| A long-list rest far from Sol grows the Sol memo further than the dish alone would draw | Bounded by the 3,000 ly sphere once per game (§4); only rare-life `pure` universes reach it |

## Open questions

| # | Question | Status |
|---|---|---|
| OQ-D1 | Rare-life pure openings exceed M6's budget by ~30 s. | Informational. D-219 authorises cheaper draws; the leaf-loop speed-ups are a follow-up row if Mark plays pure universes. |
| OQ-D2 | Mid-IR waste heat (`sim/data/detect.ail` `mirWasteHeatSnr`, Wright et al. 2014) is not a loop instrument. | Informational. LL-18 says "where the kernel models it"; adding it is a new instrument, a separate row. |
| OQ-D3 | Far contacts are +0 in all 26 universes; the list size (160,000) and prevalence (0.1) set them. | For Mark's dial question; no change proposed here. |
| OQ-D4 | Two rare-candidate traversals remain in `cells.ail`: the GUI's unaged `cellRareCandidatesInShell` and the loop's aged iterator (§10). | Informational. Retiring the GUI's onto the aged iterator with an identity hook is byte-identical by CC-3, but it is a GUI change with its own gates; a follow-up row, not LL-18. |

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
| V21 | The GUI shell scan: signature, ageing, inclusivity, callers | `sed -n 612,622p;494,516p;277,285p sim/cells.ail`; `git grep -n cellRareCandidatesInShell -- sim`; `sed -n 692,697p sim/lab_source.ail` | `cellRareCandidatesInShell(seed, p, center, innerLy, outerLy)`, no hook; `effInner = maxF(reachRadiusLy(), innerLy)` (`:620`); slot skip `rOrig2 <= rIn2 \|\| dCtr2 <= effInner2 \|\| dCtr2 > outer2` (inner-exclusive, outer-inclusive, no `maxR2`); history `computePrimaryHistory(seed, p, …)` unaged. Callers: `lab_source.ail:695` (`SourceReach3000Cells`), `cells_test.ail:265,282,329`, `chart_test.ail:986,992,1040` |
| V22 | The dish's memo: geometry, population, readers | `sed -n 75,76p;599,612p;626p sim/loop/truth.ail`; `grep -n 'm\.cells' sim/loop/chart_test.ail`; `grep -n 'func cdenseCellsTruth' -A4 sim/loop/chart_test.ail` | `type CellPool = { at: Vec3, radiusLy: float, pool: [Target] }` (private); reuse iff `sameVec(cp.at, pos) && cp.radiusLy >= radR` (filtered by `norm(sub(w.pos, pos)) <= radR`), else `cellCandidatesNearAged(seed, p, pos, radR)` fresh; one reader (`:626`); tests at `:1162`, `:1225`, `:1392`, `:1404`, `:1597`–`:1600`, on `defaultSetup` (select) or `cdenseCellsTruth` (`newTruthIn(seed, defaultSetup(), cat3)`, select prior kept) |
| V23 | The prefilter is necessary at every stellar age | `sed -n 637,647p;393,397p;766,777p sim/cells.ail`; `sed -n 714,715p sim/lab_source.ail`; `sed -n 225,226p sim/lab_source.ail`; `grep -n 'func paramsAt' -A10 …/sunholo/worlds/0.6.0/age.ail` | `u0`, `u1`, `u3` raw `unit53(keyed(seed, domainHist(), starKey, n))`; `hasRareTraceInWindow` is `false` for `mind = None`; the existing scan tests `hUnaged` first (`:768`); `cellAgedHook = \id m. agedParamsFor(seed, p, [], id, m)` = `paramsAt(p, habitableYr(…))`; `paramsAt` `ensures {result.fLife <= p.fLife, … result.fMinds <= p.fMinds}` and sets only `fLife`, `fComplex`, `fMinds` (`fTech` unchanged). So a slot failing `u0<p.fLife ∧ u1<p.fMinds ∧ u3<p.fTech` has no mind unaged, and at any age, and is rejected today by `:768`; the prefilter removes nothing the existing tests keep |

| V24 **[C193]** | The ship is within `inSystemLy` of its beacon site at every call | `sed -n 576,581p sim/loop/truth.ail`; `git grep -n 'beaconSiteAt(' -- sim`; `git grep -n 'func inSystemLy' -- sim` | Sol branch only when `norm(pos) < inSystemLy()`; no living target near → `star: pos` (distance 0); else the first living target with `norm(sub(tg.pos, pos)) < inSystemLy()`. So `|pos − site.star| < inSystemLy` = 0.1 ly (`evidence.ail:187`) in every branch. Kernel call: `truth.ail:662` (`scanAtRest`) only; the other four calls are tests (`chart_test.ail:636`, `:648`, `:1179`, `:1241`) |
| V25 **[C193]** | Order of `cellCandidatesNearAged` output | not measured by the controller; the design does not rely on traversal order | every comparison against a fresh draw (DR-6, DR-14) sorts both sides by world id first, and the memo is stored in world-id order |
| V26 **[C193]** | `radioOnlyTargetsWith`'s far filters inside `radR` | `sed -n 615,644p sim/loop/truth.ail` | `heardRows`: `gate.stars` with `imgR < d ≤ radR` and emission time inside a tech span, populated by `populated(…)`; `heardCells`: cell pool, `imgR < d ≤ radR`, Technological at `seenAt`; `knownBand` (`tr.known`) and `catBand` (`m.catalogued`), both `imgR < d ≤ radR`; deduplicated, minus ids in `ts0` |

## Quorum log

| Round | Reviewer | Verdict | Objection | What changed |
|---|---|---|---|---|
| 1 | `gemini-4-neon` | BLOCKED (completeness) | No conflict-surface analysis: §5 added a second shell scanner beside `cellRareCandidatesInShell` with no inspection; §4 added a second memo (`Measured.beacons`/`BeaconPool`) beside `Measured.cells`/`withCellPool` without justification or a proof that no volume is scanned twice | Applied the proposed fix and went further, to reuse. §4: no `BeaconPool`; the far layer lives in `Measured.cells`, Sol-centred and grow-only in long-list universes, unchanged elsewhere. §5: no new scanner; the existing aged iterator gains a private inner bound. New §10 (conflict surface and the no-double-draw proof). V21–V23 added. DR-1, DR-2, DR-3, DR-6, DR-8 and DR-9 restated; DR-13 and AC-6b new; D1–D3 and the R10 names updated; OQ-D4 new |
| 2 | `claude-fable-5-2@claude-p` (author's vendor; recalled because `oc-kimi-k3-1-pro`, `gemini-4-neon`, `oc-glm-5-4` were unreachable and `codex:gpt-6.3-astra` over quota) | BLOCKED (verification) | The Sol-centred grow-only branch had no non-vacuous check (every long-list universe measured has 0 candidates); `farBeaconNeeded` claimed to imply `longList` while DR-7's third case contradicted it; no V-row for the ship-site distance, for `radioOnlyTargetsWith` `:628`–`:640`, or for the order of `cellCandidatesNearAged` | **[C193]** Applied the reviewer's proposed fix by the controller under the narrow-refinement carve-out (direction not disputed): `growCellPool` helper taking the long-list decision; DR-14 on seed 7 select with long-list forced; one `longList` predicate (`L + inSystemLy() > radR`) and `farBeaconNeeded = site.living && longList`; DR-7's third case now (646.30, ship 0.1 ly off site); V24 (ship within `inSystemLy` of its site at every call), V25 (both sides sorted by world id), V26 (`radioOnlyTargetsWith`'s filters); catalogue far candidates kept, with a DR-9 case |
