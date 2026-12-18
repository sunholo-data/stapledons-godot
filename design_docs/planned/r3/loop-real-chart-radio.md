# R3-LOOP-REAL-CHART-RADIO: the radio listens over the whole registry through a one-draw gate, and the far field leaves the catalogue (RG-1..RG-12)

**Status:** Planned (design only; nothing built). The mission loop split this out of [loop-real-chart.md](loop-real-chart.md) in iteration 188 (2026-12-18). Its scope is unchanged: the parent's sub-milestone **M2** and **AC7** ("The radio hears registry stars to its reach through the one-draw gate; no `far:` lineage inside 326 ly"), queued as charter row **LL-7** (Mark attended, 2026-12-17). The parent stays as it is. It has M1 and M5 built attended and M3, M4, M6 and M7 still to come, and it has never been through the design quorum. Iterations 183 to 186 split single milestones out in the same way, so the quorum reviews exactly what is about to be built (model: `loop-world-minds-upheavals.md` on `mission/stapledon-iter185-ll5`).
**Release:** R3, loop lab (D-185: new rules go into the `sim/loop/` kernel and the TUI first). Branch `mission/stapledon-iter188-ll7` from `origin/play/loop-lab` `cb1ce6c0`; the PR targets `play/loop-lab`.
**Priority:** P1. On the real chart today the radio hears a catalogue star only inside the 59 ly imaging ball (V4). The dish's reach is 646 ly (V6). Every later loop mechanic that listens (beacons, the web of worlds D-191, M3's cells) needs the dish to hear what is really there.
**Implements:** [loop-real-chart.md](loop-real-chart.md) M2 (the sub-milestone table), AC7, the "Radio (M1 limit)" and "Far field (interim, M1)" bullets of "Truth", the Risks row "Replay drift" and OQ5; design repo [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §7 (radio reach by the ladder). Ledger: **D-68** (the View never shows what the ship cannot know), **D-185** (kernel and TUI first), **D-193** (star ages gate the truth), **D-196** (the ship's radio ledger; the sweep's gate this one copies), **D-7** (no hidden state; every input recorded).
**Scope:** in the pure kernel: (1) a one-draw radio gate over every catalogue star, prepared once per game and kept in the truth; (2) each look populates only the gate's stars that are technological when their light leaves for the ship, and the dish (no telescope) observes them and every world the ship already knows within its reach; (3) the far pool loses every lineage within 326 ly of Sol; (4) the rules are versioned by a new catalogue id, `reach-100pc-2`, so M1 runs replay unchanged; (5) named fixture checks, a real-data recipe step and new probe steps.
**Out of scope:** M3 (the seeded cells beyond 326 ly that replace the far field; the far field beyond 326 ly stays as M1 drew it); M4 (measured exoplanets; see Risks); M6 (`loop-chart-probe` as a budget gate, the persona sweep and goldens on the real chart); M7 (telescope time); the GUI, Universe Lab and the protocol (`sim/reach.ail` and `sim/lab_source.ail` are not edited); any change to the embedded catalogue or its goldens.
**Depends on:** the M1 build on `play/loop-lab` (the catalogue, `Truth.measured`, the `stars` header field); the starmap assets (`make starmap-assets`, verified in this clone); AILANG v1.0.0 (V1); `sunholo/worlds` 0.6.0 as pinned (its `paramsAt` contract, V13). No package bump, no new formula.
**Estimated LOC:** about 380: `truth.ail` ~120, `catalogue.ail` ~20, `chart_test.ail` ~170, `loop_chart_probe.ail` ~40, `loop_play.ail` ~6, `mk/loop-chart.mk` ~15, `mk/loop-tui.mk` ~3. Two sub-milestones of about 75 minutes each.

## Game vision alignment

Scored with the `game-vision-designer` skill's pillar rubric (feature-validation mode, against `vision/core-pillars.md`), 2026-12-18. The change is in what the ship can hear, so it touches few pillars, and the score is modest. **ALIGNED** (net +4, no pillar negative): go.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | + | +1 | A leak heard from a star 200 ly away is a real destination 200 ly away. Flying to it costs centuries of Earth time, and whatever it was may have ended by the time the ship gets there. |
| The Game Doesn't Judge | 0 | 0 | Nothing is ranked or marked. A heard world joins the chart through the same beliefs and the same interest order as any other find. |
| Time Has Emotional Weight | + | +1 | A world is heard only while its light shows it technological. The light from 300 ly left 300 years ago. Listening again later can find the same star silent. |
| The Ship Is Home | 0 | 0 | No ship mechanism. |
| Grounded Strangeness | + | +2 | The far field's invented lineages leave the measured volume. Inside 326 ly every voice the dish can hear comes from a real Gaia or CNS5 star, with its measured position, colour and age. |
| We Are Not Built For This | 0 | 0 | No crew mechanism. |
| **Net** | | **+4** | **Go.** |

**Decision quality (CLAUDE.md gate 7).**
- **What the captain can now hear.** In M1 the chart's radio finds came from two places: the 2,241 imaged systems within 59 ly, and invented `far:` lineages placed anywhere beyond 81.5 ly, including inside the catalogue. After M2 the dish hears any catalogue star's technological world within its reach. At seed 7 that is up to 521 candidate stars within 168 ly of Sol and 3,360 within 330 ly (V18). It never hears a `far:` lineage inside 326 ly. A heard world becomes a find with a position, so the captain can trade the incommensurable costs (ship years against Earth centuries) for a real target far beyond the imaging ball.
- **Informed, not blind (D-21).** A heard world reaches the chart only as a belief built from the ship's own radio records, with its reason card (distance, the light's age, the odds now) bound before confirm. The gate itself is never shown: it decides only which hidden worlds the kernel bothers to build.
- **No hidden truth reaches the View (D-68).** The gate is truth: it reads world histories. So it lives in `truth.ail`, in `Truth.measured`, never in the `Catalogue` (which clients may import, V20), and never in a run file. §3 proves that the ship's records with the gate are the same records the ship would make if every star were built. So the View cannot tell which stars passed. RG-5 and RG-6 check this on fixtures. RG-11 and `make loop-firewall` check the module boundary.
- **No dominant option, no tuned number.** M2 adds no choice and no target. It removes a bias: in M1 only the invented far field could be heard beyond 59 ly. The interest order (`types.interestBefore*`) is unchanged.

## Problem

Measured on this clone (V4 to V7, V17, V18):

| Fact | Where | Consequence |
|---|---|---|
| "The radio hears a catalogue star's world only inside the imaging ball until M2 gives the radio its own one-draw gate over the registry … populating every star in the radio's 646 ly costs ~30 s a look." | `sim/loop/truth.ail:215`–`:217` | A star 60 to 646 ly away is silent on the real chart even if it is broadcasting |
| The far pool starts at `coreRadiusLy()` = 81.539094425 ly | `truth.ail:178` (`innerMeasuredLy: coreRadiusLy()`), `:185`; `lab_source.ail:43` | Invented `far:` lineages may sit inside the 326 ly registry, where every real star is already listed |
| The dish's rest reach is 646.3579490434918 ly for a stop look | `evidence.ail:452`; probe `targets` row | The radio could hear the whole registry from Sol |
| Building the worlds model's row for every star within 330 ly (302,742 of 302,808) takes 30.8 s on the VM, and `mindsPossible` over them 14.5 s more; 3,360 pass at seed 7 | the scratch prototype (V18) | A gate that builds every row first costs 45 s, more than the whole opening (29.3 s, V17) |
| Populating the 3,331 passing stars beyond 59 ly takes 4.5 s and builds 10,085 worlds | V18 | Even after the gate, building every passing star at every look is too slow |

`reach.radioQueryPrepared` (V8), which the GUI and Universe Lab use, does not fit the loop as it stands, for three reasons. (1) It needs a `StarRow` for every star (`prepareRadioEntries`), which is the 30.8 s above. (2) It draws with the universe's parameters, not the star's aged ones (D-193, `lab_source.agedParamsFor`). (3) Its window, `techT <= windowYr && endT > 0` (`reach.ail:404`–`:409`), ignores how long the light takes. A world whose technological era ended 300 years ago, 400 ly away, is still heard by the ship today, yet that test drops it. The loop keeps the RE1b2 draw plans (`prepareHistoryDrawPlan`, `historyUniformsFromPlan`) and the one-draw idea, and replaces the rest.

## Design

### 1. What the radio can hear, exactly

**Which stars the gate admits: every catalogue star.** Both tiers are included: the 5,685 stars of `stars.json` and all 297,123 registry rows, 302,808 in all (V17). This is not a ball around Sol or around the ship. It is decided by the numbers:
- The dish's reach for a stop look is 646.36 ly (`radioRestReachLy`, V6). That is more than the registry's 326.16 ly radius (`reachRadiusLy`, V5), so from Sol it covers every star. From anywhere within 320 ly of Sol it covers every star except those on the far side.
- `radioRadiusLy` (168 ly, V5) is the RE1b2 query radius for a stop. The loop's dish does not use it: `scanAtRest` listens to `radioRestReachLy` (`truth.ail:496`).
- A ball would have to be re-gated whenever the ship moved, and a ball keyed by position cannot be prepared once per game.
- Registry rows are visited by index (`reach.starAt`, 0 to `count − 1`), not by `starsInBall`, because 66 rows lie beyond 330 ly (V18: a 330 ly ball returns 302,742 of 302,808).

**What "could be heard" means.** A star passes the gate when at least one of its worlds has a mind at some time under the star's aged parameters. That is exactly `lab_source.mindsPossible(seed, wParams, catalogueStarAges(), rowOfStar(s))` (V10), the gate the hole's sweep already uses and checks (`chart_test.sweepGate`). The dish hears only leakage and beacons, and both need the world to be Technological when the light leaves (`evidence.ail:175`–`:182`, `:583`). Technological needs a mind. So no star the gate refuses can ever produce a real radio record. The predicate depends on the seed, the universe's parameters and the catalogue only. It has no time and no position in it, so it holds from anywhere at any time and can be prepared once per game.

**Computing it without 302,808 rows: two stages.** The result must be exactly the set `mindsPossible` gives (RG-4, RG-12).
- *Exact path* (`mindsPossible` on `rowOfStar(s)`): every `stars.json` star (this also covers `curated`'s Alpha Centauri and Proxima bodies, V19); every registry star whose id is in `worlds_catalogue`'s curated lists; every registry star that `surveyApplies` could touch (V ≤ 8.0 and within 25 pc, `worlds_rules.ail:5`–`:6`); and every survivor of stage 1.
- *Stage 1* (every other registry star, from the `ReachStar` alone, no row): (a) the plan's one draw, `unit53(keyed(seed, 0x776f726c6473, idHash(id) ^ idHash("hz"), 0)) < etaEarth(class)`, with the class taken from the temperature alone (below 3,900 K `MDwarf`, η 0.16; else `FGK`, η 0.4; V11, V12); (b) for a star that passes (a), `historyOf(wParams, true, historyUniformsFromKey(seed, key))` has a mind under the universe's **unaged** parameters.
- Why stage 1 never drops a star the exact path keeps:
  - (a) A star with no curated values and no measured planet gets the plan `ChanceHistory(idHash(id) ^ idHash("hz"), etaEarth(cls))` (`worlds_model.ail:187`–`:194`). Its `cls` is the temperature's class, or `Other`, and `Other` has no habitable slot and fails anyway (`worlds_catalogue.ail:45`; `etaEarth(Other) = 0`).
  - (b) The uniforms of a `ChanceHistory` do not depend on the parameters (`worlds_model.ail:196`–`:200`). `historyOf` has a mind iff `life < fLife`, `rank < fMinds` and `tech < fTech` (`history.ail:40`–`:42`). Ageing lowers only `fLife`, `fComplex` and `fMinds` (worlds 0.6.0 `age.paramsAt`, `ensures {result.fLife <= p.fLife, … result.fMinds <= p.fMinds}`, V13), and it leaves `fTech`, `windowYr` and `lifetimeYr` alone. So a mind under aged parameters implies a mind under unaged ones.
- The gate entry for a passing star keeps the star's row and, for each of its worlds with a mind under the aged parameters, the span `(techT, endT)`. Ageing does not change the span: onset and lifetime use `windowYr` and `lifetimeYr` only (`history.ail:44`–`:45`).

**Which of those stars a look populates.** Only those it can actually hear. On a look from `pos` at galaxy time `t`, a gate star `s` with `imagingRadiusLy < |s − pos| ≤ radR` is populated when one of its spans holds the emission time: `techT ≤ seenAt(t, pos, s.pos) < endT`, where `seenAt` is the same `sunholo/observe` `lightcone.seenAt` the instruments use (`t − |obs − src|`, V14). That is exactly `stateAt(h, tEm) == Technological` (`history.ail:53`), the condition for the TV carrier, the radar and the beacon. Population uses the imaging ball's own function (`truth.populated`: the aged core source, the same keys). So a star's worlds are the same draws whether the ball builds them or the radio does, and a world appears once (`dedupTargets`, by world id). Stars inside the imaging ball are not populated here: the ball has built them already, in full.

**The dish's list.** `radioOnly = heard-now gate stars' worlds ++ every world in tr.known with imagingRadiusLy < |w − pos| ≤ radR`, without the ball's worlds. `tr.known` holds the full truth of every world the ship has detected (`truth.ail:362`–`:366`), so known worlds need no gate. The list is observed by the dish alone: `observeAtRest(suite, 0.0, radioLookS, false, look, cands, knownWorlds, radioOnly, pos, t)`, which takes no telescope look (`withImaging` false, so no transit and no direct imaging, `evidence.ail:509`–`:510`). Its records join the look's records before the beliefs are built. Its worlds join the beacon builders and the host classes. §3 shows why the known worlds must be in the list.

**The far pool.** On M2 rules the pool is M1's pool less every lineage within `reachRadiusLy()` (326.1563777 ly) of Sol:
`farPool = filter(\t. norm(t.pos) > reachRadiusLy(), farFieldTechPool(src, seed, wParams, reachLy))`.
It is a filter, not a new inner radius. The far field's 250 ly shells are keyed from their inner edge (`lab_source.ail:578`–`:590`), so moving `innerMeasuredLy` would redraw every lineage beyond as well. Filtering keeps every lineage beyond 326 ly as M1 drew it, at the same density, until M3 replaces them. So no `far:` lineage lies inside the catalogue. Seed 7's pool is 29 lineages, and none lies within 326 ly (V18), so seed 7's opening keeps the same far field. The far *living* worlds (`farLocalBiospheres`, beyond `catalogueRadiusLy`) are unchanged. The sweep already drops far lineages inside the catalogue (`truth.ail:658`), so it is unchanged too.

### 2. Where the gate lives, and what it costs

- **In the truth.** `Measured` gains one field: `radio: Option[RadioGate]`, with `RadioGate = { stars: [GateStar] }` and `GateStar = { row: StarRow, spans: [(float, float)] }`. Both types are defined in `truth.ail` and are not exported to any client. `None` on M1 rules and `None` in the embedded game (`Truth.measured` is `None` there, `truth.ail:190`).
- **Built at `newTruthIn`, eagerly, once.** The opening's first look needs it at once, so building it lazily would save nothing. It is a pure function of (seed, `wParams`, `catalogueStarAges()`, the catalogue) and does not depend on where the ship is. So every later look, from any position, filters it (§1) and never rebuilds it. On replay it is recomputed by `newTruthIn` from the header's seed and catalogue. It is never serialised: a run file is a header and the inputs (`record.ail:3`–`:6`, `encodeRun`).
- **Not in the `Catalogue`.** The catalogue is public astrometry that clients may import (`tools/loop_firewall.sh:21`–`:22`, `:66`, V20), and the gate reads histories (`historyOf`). Firewall R3 and the kernel rule "only truth.ail reads histories" also keep it out of `lab_source` and any new loop module.
- **Measured cost** (V18, VM, seed 7, canon-standard, load 6.6 to 8.0): building rows for the 302,742 stars within 330 ly took 30.8 s, `mindsPossible` over them 14.5 s (seed 1: 12.2 s), and populating the 3,331 passing stars beyond 59 ly 4.5 s (10,085 worlds, 3,331 with a mind). The prototype's peak RSS was 5.77 GB, with all 302,742 rows held.
- **The two-stage gate's cost: an estimate, not a measurement.** Stage 1 is one draw per registry star (RE0 measured 3.8 µs a draw and 1.15 s for the packed gate over 302k rows, V9), plus eight more draws for the η survivors (at most 40 % of FGK and 16 % of M stars, about 60,000 rows, about 1.8 s), plus each star's id and its hash (not measured). The exact path then runs for the 5,685 `stars.json` stars and the stage-1 survivors (at least the 3,360 that pass; about 150 µs each, measured above): about 1.5 s. Total **about 3 to 6 s**, once per game. Memory: the gate keeps a few thousand rows and spans, against the 302,742 rows the prototype held. The new probe steps (§5) measure it. The sprint records the figure; it is not a gate.

### 3. Why the gate is lossless (the D-68 argument)

Claim: for every look, the records the ship makes of worlds beyond the imaging ball are the same with the gate as with every catalogue star in reach built and observed by the dish.
- **A world nobody knows, not heard.** The dish records nothing for it. There is no real hit, no false candidate and no silence, because both of the latter need `known` (`evidence.ail` `radioAtRest`, the `None` branch). Built or not, it leaves no record.
- **A world that is heard.** Its star passed the gate, because hearing needs Technological. It also passes the heard-now test, because that test is the same Technological-at-emission condition. So it is built.
- **A world the ship knows.** It may get a silence, a false candidate or a candidate re-look whatever its truth (`radioAtRest`'s `known` branches and its `Some(c)` branch; a candidate's world is known, since it has a detected record). So every known world in reach is in the list, gate or no gate. Without this, a known world would get a silence only when its star passed the gate. That would leak the gate, and through it the truth, to the chart.
- **No telescope beyond the ball.** A transit has no distance limit in the model (`evidence.ail:229`–`:242`). If radio-only worlds were imaged, a transit 200 ly away would appear only at stars that passed the gate. That is a leak too. So the list is observed with `withImaging` false. This keeps M1's behaviour: the telescope sees catalogue stars only within 59 ly.

Corollary: the beliefs, the chart and the View built from the records do not depend on which stars the gate built. RG-5 and RG-6 check the claim on fixtures, against a full population, record for record.

### 4. Versioning: a new catalogue id, `reach-100pc-2`

**Decision.** M2's rules are named by the catalogue id, as the parent's Risks row says. A new `Setup` field is not used.
- *Why the id.* (1) M2 changes the truth only for a measured catalogue. The id is already in the header (`"stars"`, written only when not `embedded`, `record.ail:93`), and `replayRunIn` already refuses a run on the wrong id (`record.ail:163`–`:164`). (2) A new `Setup` field would be set in every setup (`types.ail:147`–`:149`, `:188`–`:190`) and written into every new game's header, embedded games included. The embedded golden's header lists every rules field (`tests/fixtures/loop/tui_golden.ndjson` line 1, V16), so it would have to be re-recorded, against the rule that the embedded catalogue and its goldens stay byte-identical. The id touches no embedded byte.
- *How this meets the tranche rule* ("versioned like `Setup.hopSpeeds` / `Setup.chartFinds`"): the header records the rules, a header without the new value replays on the old rules, and the old value is kept. Here that value is the `stars` field. M3 makes the next id, `reach-100pc-3`.

**What changes:**
- `catalogue.ail`:
  - `measuredId()` stays `"reach-100pc"` (M1's rules). New `radioId() = "reach-100pc-2"`.
  - `catalogueKnown` accepts both.
  - New `radioRules(c) = c.id == radioId()`.
  - New `catalogueAs(c, id)`: the same stars under another measured id; it refuses `embedded`.
  - New `registryStars(c)`: every registry row by index.
  - `measuredCatalogue` and `measuredOf` still build `reach-100pc`. The existing fixture checks therefore keep testing M1's rules byte for byte, and become the M1 control.
- `truth.newTruthIn`: builds the gate and filters the far pool only when `radioRules(cat)`.
- `scanAtRest`: adds the dish's list only when the gate is `Some`.
- `types.ail` and `record.ail`: no code change. A header `"stars":"reach-100pc-2"` decodes through the existing `getString(hj, "stars")` (`record.ail:140`).
- `sim/tools/loop_play.ail` (about 6 lines):
  - `catalogueFor(id)` accepts `reach-100pc` and `reach-100pc-2`, reads the files once and returns `catalogueAs(cat, id)`. The error text names both ids.
  - `loadingNotice` tests `isMeasured(cat)`, not `cat.id != measuredId()` (`:858`).
  - Replays already use the header's id (`recordStars`, `:917`, `:1049`, `:1215`).
- `make play STARS=`: accepts `reach-100pc-2` (the new default, `mk/loop-tui.mk:42`), `reach-100pc` (M1's rules, still playable for comparison) and `embedded`. The fetch condition at `mk/loop-tui.mk:82` becomes a prefix match (`case "$(STARS)" in reach-100pc*)`). Ids stay exact, not aliased: the id a player asks for is the id the header records (OQ-R2).
- **The M1 control.** M1 runs still replay. On fixtures this is RG-8. On real data, `make loop-real-chart`'s existing scripted game passes `"stars":"reach-100pc"` (`mk/loop-chart.mk:45`), so it keeps playing, recording and replaying M1's rules, unchanged (§5).

### 5. Determinism, purity, the strict VM and the probe

- **Pure and keyed.** Every draw in the gate and in the populations is `keyed(seed, …)` on a star or world id, as in M1. The gate is a function of its inputs and holds no hidden state. A look's list depends on (gate, `tr.known`, pos, t, radR) only.
- **Strict VM.** `chartVm` (`chart_test.ail:145`), with every new check, must run whole on `--strict-bytecode` and print the same bytes as the interpreter (`make loop-chart-parity`, `mk/loop-chart.mk:23`–`:34`). `loopVm` (play-quick) must stay green on the strict VM. The gate's code is first-order list code over records, like `mindsPossible`. Long lists are traversed with `foldl`/`filter`/`map`, never with non-tail recursion over 297,123 rows.
- **The probe** (`sim/tools/loop_chart_probe.ail`, `mk/loop-chart.mk:53`–`:58`; a measurement, never a gate):
  - `main` hands the catalogue to `measure` as `catalogueAs(cat, radioId())`, so the existing steps measure M2.
  - New steps: `truth1` (`newTruthIn` on `reach-100pc`: M1's truth in the same run, for the difference), `radio` (the opening look's dish list from Sol: `radio heard=<n> known=0`).
  - Two more, for `make loop-real-chart`: `radiocheck` (seed 7: `radiocheck in330=3360 in168=521 in59=29 far=29 farIn326=0`) and `gateExact` (the gate against `mindsPossible` on all 302,808 rows; about 50 s; run once by the executor and reported, not in any recipe).
  - The recipe's step list becomes `load truth1 truth targets radio records scan game`.
- **What the probe should print after M2** (seed 7):
  - `targets n=4519 radio=646.3579490434918`: unchanged, because `lookTargets` is unchanged and none of seed 7's 29 far lineages is inside 326 ly.
  - `truth far=29`, plus the gate's pass count.
  - `scan beliefs=` 402 plus the heard worlds.
  - `game candidates=` 13, or more if a heard world ranks.

### 6. Performance

From the controller's baseline (`make loop-chart-probe` at `cb1ce6c0`, `/tmp/probe_base_i188.log`, rc 0, V17). The host is loaded, so wall ≈ CPU. Each row includes the rows above it.

| Step (seed 7, VM) | Baseline real / user (s) | After M2 (expected) |
|---|---|---|
| load (302,808 stars, 2,241 within 59 ly) | 43.05 / 39.00 | unchanged. The later rows also load the catalogue in 7 to 8 s, so most of this first row is not the load itself (it ran first in a cold process) |
| truth (far 29) | 7.96 / 7.15 | + the gate, about 3 to 6 s (estimate, §2) |
| targets (4,519) | 9.50 / 9.69 | + the gate; the look itself unchanged |
| records (1,004; 476 detected) | 12.50 / 12.07 | + the gate |
| scan (402 beliefs) | 15.81 / 15.73 | + the gate + the dish list (a few heard stars built; known worlds: none at the opening) |
| game (13 destinations) | 29.18 / 29.33 | about 32 to 35 s on this host |
| a look from a new position | not in the probe | M1's ball (about 1.7 s for 2,241 systems, the parent's table) + filtering about 3,400 gate entries + building the few heard stars + the dish over the known worlds in reach (about 0.5 ms a world, from `records`: 2.4 s for 4,519) |

The parent's M6 budget (an opening under 15 s and a new-position look under 5 s on a quiet host) is not a gate in M2. The baseline opening already misses it on this loaded host (29.3 s). The parent measured 9 to 13 s quiet, and M2 should add about 3 to 6 s to that. A new-position look should stay within 5 s. M6 decides whether the gate's stage 1 must also be kept per catalogue (it does not depend on the seed: the keys, classes and the survey flags).

## Check rows

Fixture rows run in `sim/loop/chart_test.ail` (no data files), named in `chartVm`, on the strict VM and the interpreter. The fixture is M1's: the 29 embedded stars under their catalogue ids (`fixture()`). It has no registry, so this doc adds **quick stars**: ReachStars `rgq:1` to `rgq:12`, copies of twelve fixture stars' V and temperature placed at 100, 150, …, 650 ly along +x. One more copies an FGK row with `flags 1` (a giant). The gate takes `(exact: [StarRow], quick: [ReachStar])` explicitly, so stage 1 is tested without a registry. **Dense parameters** `dense()`: the universe's parameters with `fLife = fComplex = fMinds = fTech = 1`, `windowYr = 2` and `lifetimeYr = 10⁹`. Every habitable world then holds a mind, technological from at most 1 year after 0 for 10⁹ years. The executor checks `validParams(dense())` first and records the values; if it is refused, use the smallest change that `validParams` accepts.

| Row | What | Expected (exact) | How computed |
|---|---|---|---|
| RG-1 | ids and the edge | `measuredId() == "reach-100pc"`, `radioId() == "reach-100pc-2"`; `catalogueKnown` true for both and for `embedded`; `radioRules` true only for `catalogueAs(fixture(), radioId())`; `catalogueAs(c, "embedded")` refused; the far edge is `reachRadiusLy()` = 326.1563777 | by hand, §4 |
| RG-2 | the gate passes nothing when nothing can hold a mind | over seeds 1–12, the gate on (fixture rows, quick stars) is `[]` with `fMinds = 0`, and `[]` with `fLife = 0` | by hand: `historyOf` has a mind only if `life < fLife` and `rank < fMinds` (`history.ail:40`–`:42`) |
| RG-3 | the gate by hand under `dense()` | over seeds 1–12: a star passes iff `historyUniformsFromPlan(seed, dense(), prepareHistoryDrawPlan(rowOfStar(s), []))` is non-empty (it has a habitable slot that won its η draw); the giant copy never passes; every passing star's spans are all `(onset, onset + 10⁹)` with onset in [−1, 1) | by hand: with every fraction 1, a habitable world always has a mind; `Other` has no slot |
| RG-4 | exactness | over seeds 1–12, under the seed's own universe **and** under `dense()`: the gate's ids, in catalogue order, equal `filter(mindsPossible(seed, p, ages, rowOfStar(s)))` over the same stars; for each passing star, its spans equal the `(techT, endT)` of the worlds with a mind that `populated` builds for it, in the same order. Control: the `dense()` pass set is non-empty | two AILANG paths compared; `mindsPossible` is the sweep's checked gate (`sweepGate`) |
| RG-5 | lossless hearing, and a radio-only world heard | `dense()` truth (`{ tr \| wParams: dense(), measured: Some({ m \| radio: Some(gate) }) }`), seeds 1–12, the ship at P = (150, 0, 0) ly, t ∈ {0, 1,000, 10,000} yr, radioLookS = stopLookS: the dish records of the M2 list, sorted by (world, quantity), equal those of `observeAtRest(…, false, …)` over **every** fixture and quick star's worlds with 59 < d ≤ radR. Positive control: at least one detected `QLeakage` record from a star more than 59 ly from P (the world the ship can now hear). The same look on M1's rules (gate `None`) has no record of a fixture or quick star's world beyond 59 ly (only `far:` lineages can be heard there) | equivalence (§3); control by construction under `dense()` |
| RG-6 | lossless for known worlds | seeds 1–12, the seed's own universe: look 1 at a fixture star's position S (imaging, so its worlds become known), look 2 from P2 = S + (0, 120, 0) ly. Look 2's records of the worlds known from look 1 equal a full population's, record for record. Control: at least one record (a silence or a false candidate) of a known world beyond 59 ly over the grid. If there is none, the executor moves P2 closer, never under 60 ly, and records it | equivalence (§3, known worlds) |
| RG-7 | the far pool's edge | seeds 1–40, `defaultSetup()`: the M2 fixture game's `farPool` equals `filter(\t. norm(t.pos) > 326.1563777, …)` of the M1 fixture game's, in the same order. No M2 lineage lies within 326.1563777 ly. Controls: summed over the seeds, the M1 pools hold at least one lineage within 326 ly and the M2 pools are non-empty (if the first is 0, extend to seeds 1–200 and record it). `newTruth(seed, defaultSetup()).farPool` (embedded) is unchanged: equal to `farFieldTechPool` with inner edge 81.539094425 | the far pool does not depend on the catalogue's stars (`lab_source.ail:666`–`:680`), so the fixture is representative |
| RG-8 | M1's rules still replay | the existing `opening`, `replayOnCatalogue`, `truthStars` and `sweepGate` pass unchanged on `fixture()` (`reach-100pc`), and its truth has `radio == None`. A run with header `"stars":"reach-100pc"` replays through `replayRunIn` on `catalogueAs(fixture(), measuredId())` to the digest of `newGameIn` on it. It is refused on `catalogueAs(fixture(), radioId())` with `the run was played on the reach-100pc star catalogue, not reach-100pc-2`, and the reverse | `record.ail:163`–`:164` |
| RG-9 | the embedded control | `embeddedUnchanged` passes unchanged; `newTruth(7, defaultSetup()).measured == None`; no file under `tests/fixtures/loop/` changes | `git diff --exit-code origin/play/loop-lab -- tests/fixtures/loop/` (empty) |
| RG-10 | strict VM = interpreter | `chartVm` with RG-1 to RG-9 prints `chart-ok` byte-identically on both | `make loop-chart-parity` |
| RG-11 | D-68 boundary | `RadioGate`, `GateStar` and the gate's builder are named only in `truth.ail` and `chart_test.ail`; `make loop-firewall` passes with its 18 controls | `git grep -n 'RadioGate\|GateStar\|radioGateOf' -- sim ai` (hits only in those two files); `make loop-firewall` |
| RG-12 | real data (seed 7, canon-standard, select) | the probe's `radiocheck` prints `radiocheck in330=3360 in168=521 in59=29 far=29 farIn326=0`: the gate's stars within 330, 168 and 59 ly of Sol, the far pool and its part within 326 ly. `gateExact` (run once, reported) prints the same pass set as `mindsPossible` over all 302,808 rows | the scratch prototype (V18): `mindsPossible` over the 302,742 rows within 330 ly gave 3,360, 521 and 29; the far pool 29, 0 within 326 ly |

**Oracle: none.** Every fixture row is either an invariant by hand (RG-1 to RG-3, RG-7 to RG-9) or an equivalence between two AILANG paths (RG-4 to RG-6). An oracle would have to reimplement `rowOf`'s stellar inference, the occurrence model, `historyOf` and the instruments, which is most of the game, to recompute counts that this design does not fix in advance. RG-12's numbers come from the game's own `mindsPossible`, measured on the VM. The keyed draw it rests on already has its oracle (`tools/rng_ref.py`). No Python is added.

## Acceptance criteria

The executor runs them with `AILANG=/…/stapledons-godot/runtime/bin/ailang` (v1.0.0, V1), on the shared host, one at a time. Never `make loop-test`, `loop-parity`, `test`, `loop-tui-golden` or `LONG=1` locally: they run on GitHub.

| # | Criterion | Command |
|---|---|---|
| AC-R1 | RG-1 to RG-9 pass (new named checks, fixture only, no data files) | `make loop-chart-test` |
| AC-R2 | RG-10: `chartVm` on the strict VM = the interpreter, `chart-ok` | `make loop-chart-parity` |
| AC-R3 | Real data. The existing `reach-100pc` game is unchanged (M1 control: header, catalogue event, no `far:` on screen, replay identical). A new scripted game on `reach-100pc-2` (the same keys, `out` subdirectory `m2/`) records `"stars":"reach-100pc-2"`, opens with the catalogue event, shows no `far:` id and replays identically. RG-12's `radiocheck` line is exact. The recipe changes by these two steps | `make loop-real-chart` |
| AC-R4 | A measurement, recorded in the sprint report: the probe after M2 against the baseline of §6, plus `/usr/bin/time -l` RSS of the `game` step and `gateExact`'s result | `make loop-chart-probe` |
| AC-R5 | D-68: no client names the gate; the firewall's controls all fail as they should | `make loop-firewall` |
| AC-R6 | The play loop type-checks and `loopVm` is green on the strict VM | `make play-quick` |
| AC-R7 | An M1 run replays as recorded through the shell | `make play-replay RUN=<AC-R3's reach-100pc run>` (done inside AC-R3's recipe, which calls the same `replay` entry) |
| AC-R8 | Embedded and legacy runs unchanged (CI and the background play gates, not locally) | `make loop-replay-test`, `make loop-tui-test` (golden transcript and its replay), RG-9's `git diff --exit-code` |

`make script-gate-lint` exists (`mk/script-gates.mk:33`), but no Godot `--script` recipe is touched, so it does not apply.

## Sub-milestones and estimates

| M | What | LOC | Time | Depends on |
|---|---|---|---|---|
| **M2a** | Tests first: RG-1 to RG-4, RG-7 to RG-9 in `chart_test.ail` (failing). Then `catalogue.ail` (ids, `catalogueAs`, `registryStars`), the gate and `Measured.radio` in `truth.ail`, the far-pool filter in `newTruthIn`. AC-R1, AC-R2, AC-R5, AC-R6 | ~230 | 75 min | M1 (built) |
| **M2b** | RG-5, RG-6 (failing), then the dish's list in `scanAtRest`. `loop_play.catalogueFor`, `loadingNotice`; `mk/loop-tui.mk` STARS; the probe steps and the `loop-real-chart` recipe; RG-11, RG-12. AC-R3, AC-R4, AC-R7; the background gates (AC-R8) after the push | ~150 | 75 min | M2a |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Stage 1 costs more than estimated (building 297,123 id strings and hashing them was not measured) | The new probe steps measure it (`truth1` against `truth`). If the gate passes 8 s, keep stage 1's seed-free part (key, class, survey flag) in one packed array per catalogue, as RE0's packed gate did (1.15 s, V9). The sprint records the figure; M6 owns the budget. |
| Stage 1 drops a star the exact path keeps (a curated or survey star missed, or a future `paramsAt` that raises a fraction) | RG-4 on fixtures, and RG-12 and `gateExact` on all 302,808 real rows. The argument rests on worlds 0.6.0's `ensures` (V13); a `worlds` bump re-runs both. |
| M4 gives hosts measured planets, so their plans become `FixedHistories` with other keys | Stage 1 must then send every host with an observed planet to the exact path. M4's design must name this; RG-4 catches it if M4 forgets. |
| A heard world's light age tempts a far flight that is no longer worth it | Honest by design: the card shows the light's age (D-21), and arrival reveals the truth (hindsight). Not a mechanic to tune. |
| Replay drift for M1 runs | They name `reach-100pc`. The gate and the filter run only for `reach-100pc-2` (RG-8, AC-R3's M1 game). |
| Mark's habit `make play STARS=reach-100pc` now gives M1's rules | OQ-R2; the loading notice names the rules it runs. |
| Memory | The gate keeps thousands of rows, not 302,742. The probe records RSS (AC-R4). |

## Conflict surface

Attended agents are working in `actions.ail`, `view.ail`, `screens.ail`, `step.ail`, `truth.ail` (the sweep) and `loop_play.ail` (pictures).
- **`sim/loop/truth.ail`** (attended: the sweep). One field in `Measured` (`:63`). About 6 lines in `newTruthIn` (`:169`–`:192`): the gate and the far filter. About 8 lines in `scanAtRest` (`:493`–`:524`): the dish's list and its records. One new section of about 100 lines placed after `lookTargets` (`:218`–`:227`), before the hole's section. The sweep's functions (`:548`–`:668`) are not touched. Imports: `historyOf` from `worlds/history`, `seenAt` from `observe/lightcone`, `historyUniformsFromKey`/`prepareHistoryDrawPlan`/`historyUniformsFromPlan` from `worlds_model`, `etaEarth` from `worlds/occurrence`, `reachRadiusLy` from `reach`, `registryStars`/`catalogueAs`/`radioRules` from `catalogue`.
- **`sim/loop/catalogue.ail`** (not attended): about 20 lines, all additions. New exports: `radioId`, `radioRules`, `catalogueAs`, `registryStars`. It stays within firewall rules R1–R3: no truth, no history.
- **`sim/tools/loop_play.ail`** (attended: pictures): about 6 lines in `catalogueFor` (`:557`–`:568`) and `loadingNotice` (`:858`), nowhere near the picture code.
- **`step.ail`, `actions.ail`, `view.ail`, `screens.ail`, `types.ail`, `record.ail`:** not touched.
- **`sim/loop/chart_test.ail`, `sim/tools/loop_chart_probe.ail`, `mk/loop-chart.mk`, `mk/loop-tui.mk` (`:42`, `:80`, `:82`):** additions, and the probe's step list.
- **Shared with the GUI and Universe Lab:** `sim/reach.ail` and `sim/lab_source.ail` are **not edited**. The loop calls their existing exports (`starAt`, `reachRadiusLy`, `mindsPossible`, `agedParamsFor` and the far-field functions). Their behaviour, and the GUI's and Universe Lab's outputs, stay byte-identical by construction.

## Open questions for Mark

| # | Question | Recommendation (the build's default) |
|---|---|---|
| OQ-R1 | **Versioning.** Name M2's rules by a new catalogue id `reach-100pc-2` (the parent's Risks row), or by a new header field such as `"radio_rules"`? | The id (§4). It leaves every embedded byte alone, and the header already carries it. A field would re-record the embedded golden. |
| OQ-R2 | **What `STARS=` means.** Exact ids (`reach-100pc-2` is the new default; `reach-100pc` plays M1's rules, for comparison) or `reach-100pc` as an alias for the newest rules? | Exact ids. The header then says what was asked for. One letter more if you type it; the default needs nothing. |
| OQ-R3 | **The dish listens to every world the ship knows within its reach**, not only the imaged ones. Known worlds far off can now gain a radio silence or a false candidate between visits. | Yes. It is what a dish does, and §3 needs it so the chart cannot betray the gate (D-68). |
| OQ-R4 | **No telescope beyond the imaging ball.** A heard world beyond 59 ly gets radio records only, no transit, until M7 decides telescope time. | Yes (M1's reach, D-68 §3). |
| OQ-R5 | **The loading notice.** Add one line: "The dish then listens to all 302,808 for a voice"? | Yes (Design wording; one line in `loadingNotice`). |

## Deliverables

1. `sim/loop/truth.ail` (the gate, `Measured.radio`, the far filter, the dish's list), `sim/loop/catalogue.ail` (the ids and helpers).
2. `sim/loop/chart_test.ail` (RG-1 to RG-11), `sim/tools/loop_chart_probe.ail` (`truth1`, `radio`, `radiocheck`, `gateExact`), `mk/loop-chart.mk`, `mk/loop-tui.mk`, `sim/tools/loop_play.ail` (`catalogueFor`, `loadingNotice`).
3. A sprint report with AC-R4's measurements (the gate's preparation, the opening and a new-position look before and after, RSS, `gateExact`), and an evaluation by a different model (generator ≠ judge).

## Verification log

`A=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang`. Commands run in this clone at `cb1ce6c0` unless stated. `W=~/.ailang/cache/registry/sunholo/worlds/0.6.0`.

| # | Claim | Command | Observed |
|---|---|---|---|
| V1 | The pinned AILANG is v1.0.0 | `$A --version` | `AILANG v1.0.0`, `Commit: 32083c8` |
| V2 | The parent's M2 row, AC7, the Radio and Far-field bullets, the Replay drift risk | `cat design_docs/planned/r3/loop-real-chart.md` | M2 row: "Radio over the registry: `reach`'s one-draw gate (prepared once per game, ~1.2 s) … The far pool's inner edge moves to 326 ly"; AC7 as quoted in the Status line; "Radio (M1 limit). A catalogue star's world is heard only inside the imaging ball. M2 adds the one-draw gate."; Risks: "M2/M3 bump it (`reach-100pc-2`) so older measured runs keep replaying on the M1 rules" |
| V3 | RE0's figures | `cat data/reach/re0-measurements.md` | "Keyed draw … **3.80 µs**"; "One-draw gate, 100 pc, packed \| 301,770 rows … **1.15 s**"; "Full population, 59 ly … **1.69 s**" |
| V4 | The `lookTargets` M1 limit, with file:line | `sed -n 215,218p sim/loop/truth.ail` | `:215`–`:217` "… The radio hears a catalogue star's world only inside the imaging ball until M2 gives the radio its own one-draw gate over the registry (design "M1 limits"): populating every star in the radio's 646 ly costs ~30 s a look."; `:218` `export pure func lookTargets(tr: Truth, seed: int, pos: Vec3, imgR: float, radR: float) -> (Truth, [Target])` |
| V5 | The radii | `sed -n 37,39p sim/reach.ail`; `sed -n 43p sim/lab_source.ail`; `sed -n 83p sim/loop/catalogue.ail` | `imagingRadiusLy() = 59.0`, `radioRadiusLy() = 168.0`, `reachRadiusLy() = 326.1563777`; `coreRadiusLy() = 81.539094425`; `catalogueRadiusLy(c) = match c.reg { Some(_) => reachRadiusLy(), None => coreRadiusLy() }` (a registry-less fixture reaches 81.5 ly) |
| V6 | `radioRestReachLy` and its value for a stop look | `sed -n 452,456p sim/evidence.ail`; `grep -n 'targets n=' /tmp/probe_base_i188.log` | `max(radarHintReachLy(s), tvHintReachLy(s, lookS))`; `targets n=4519 radio=646.3579490434918` (the probe passes `radioRestReachLy(suite, suite.stopLookS)`); `truth.ail:496` `let radioR = radioRestReachLy(suite, radioLookS);` |
| V7 | The far pool's current inner edge and where it is set | `sed -n 178p; sed -n 185p sim/loop/truth.ail`; `sed -n 556,600p sim/lab_source.ail` | `:178` `makeAgedCoreSource(rows, [], Some({ innerMeasuredLy: coreRadiusLy(), maxRangeLy: reachLy, … }), ages)`; `:185` `farPool: farFieldTechPool(src, seed, wParams, reachLy)`; shells: `let lo = rMin + intToFloat(shellIdx) * 250.0`, keyed `"far-shell-count:${show(shellIdx)}"` (moving `rMin` moves every shell) |
| V8 | `radioQueryPrepared`'s signature and what `RareHit` carries | `sed -n 76p; sed -n 397,410p sim/reach.ail` | `:76` `export type RareHit = { starId: string, techT: float, endT: float }`; `:397` `RadioEntry = { starId: string, plan: HistoryDrawPlan }`; `:399` `prepareRadioEntries(rows: [StarRow], obsIdx) -> [RadioEntry]`; `:402` `radioQueryPrepared(entries: [RadioEntry], seed: int, p: Params, windowYr: float) -> [RareHit]`, keeping `m.techT <= windowYr && m.endT > 0.0` |
| V9 | `makeReach326PreparedSource` prepares rows for every star in a ball | `sed -n 248,265p sim/lab_source.ail` | `starsInBall(reg, origin, prepRadiusLy)`, `map(\s. reachStarRow(s, obsIdx), combined)`, `prepareRadioEntries(rows, obsIdx)` |
| V10 | `mindsPossible`, the sweep's gate | `sed -n 341,344p sim/lab_source.ail`; `sed -n 653,660p sim/loop/truth.ail` | `pa = agedParamsFor(seed, p, ages, row.id, …)`; `any(\u. (historyOf(pa, true, u)).mind is Some, historyUniformsFromPlan(seed, pa, prepareHistoryDrawPlan(row, [])))`; the sweep filters with it at `:656` |
| V11 | The plan, its one draw, the uniforms | `sed -n 186,200p sim/worlds_model.ail`; `sed -n 41,42p sim/worlds_model.ail` | `ChanceHistory(idHash(row.id)^idHash("hz"), etaEarth(row.starClass))` when no observation, slot eligible, no survey; `ChanceHistory(key,eta) => if unit53(keyed(seed,0x776f726c6473,key,0)) < eta then [historyUniformsFromKey(seed,key)] else []` (no `p`); `historyUniformsFromKey = map(\n. unit53(keyed(seed,0x776f726c6473,key,n+100)), [0..7])`; `SurveyHistory(row) => eligibleHistoryUniforms(seed,p,row,[])` (uses `p`) |
| V12 | The class and η | `sed -n 44,45p sim/worlds_catalogue.ail`; `grep -n 'func etaEarth' $W/occurrence.ail`; `sed -n 5,6p sim/data/worlds_rules.ail` | `cls = if nonDwarf then Other else if temp < 3900.0 then MDwarf else FGK`; `etaEarth(c) = match c {FGK=>0.4, MDwarf=>0.16, Other=>0.0}`; `rvSurveyBrightV() = 8.0`, `rvSurveyRadiusPc() = 25.0` |
| V13 | Ageing only lowers fractions; the mind test | `sed -n 157,159p $W/age.ail`; `sed -n 40,47p $W/history.ail`; `sed -n 225,227p sim/ailang.lock` | `paramsAt` `ensures {result.fLife <= p.fLife, result.fComplex <= p.fComplex, result.fMinds <= p.fMinds, …}`, body changes only `fLife`, `fComplex`, `fMinds`; `else if life>=p.fLife then barren()`, `if rank>=p.fMinds \|\| tech>=p.fTech then {…, mind:None}`, `onset=(u4-0.5)*p.windowYr`, `endT=onset+p.lifetimeYr`; the lock pins `sunholo/worlds` `0.6.0` |
| V14 | `seenAt` and `stateAt`; a target sits at its star | `sed -n 30,34p ~/.ailang/cache/registry/sunholo/observe/0.8.0/lightcone.ail`; `sed -n 51,54p $W/history.ail`; `grep -n 'export pure func targetOf' -A4 sim/evidence.ail` | `seenAt(t, obs, src) = t - norm(sub(obs, src))`; `… else if t<m.techT then PreTech else if t<m.endT then Technological …`; `pos:row.pos`; the lock pins `sunholo/observe` `0.8.0` |
| V15 | `chart_finds`/`dest_rank` versioning; the `stars` field; replay refusal | `sed -n 81,95p; sed -n 136,141p; sed -n 159,168p sim/loop/record.ail`; `grep -n 'chartFinds\|destRank\|stars' sim/loop/types.ail` | `record.ail:89` `(if chartFinds then [kv("chart_finds", jb(true))] else [])`; `:90` `(if destRank == legacyDestRank() then [] else [kv("dest_rank", js(destRank))])`; `:93` `(if stars == embeddedId() then [] else [kv("stars", js(stars))])`; `:139`–`:140` decode with defaults false, `legacyDestRank()`, `embeddedId()`; `:163`–`:164` `if r.stars != cat.id then Err("the run was played on the ${r.stars} star catalogue, not ${cat.id}")`; `types.ail:125`–`:127`, `:132` the fields; `:147`–`:149` defaults `true`, `true`, `"interest2"`; `:154` `stars: "embedded"` |
| V16 | The embedded golden's header lists every rules field and no `stars` | `head -c 600 tests/fixtures/loop/tui_golden.ndjson`; `git log --oneline -3 -- tests/fixtures/loop/tui_golden.ndjson` | `{"kind":"header","seed":7,…,"survey_rules":2,"hop_speeds":true,"chart_finds":true,"dest_rank":"interest2","sweep_cards":true,"voyage_view":true}`; last changed by `cb1ce6c0` (the voyage view's new field) and `8ebcbc5a`, `6cf1b69a` before it |
| V17 | The baseline probe numbers | `cat /tmp/probe_base_i188.log /tmp/probe_base_i188.rc` (the controller's `make loop-chart-probe`) | `load stars=302808 within59=2241` 43.05 / 39.00; `truth far=29` 7.96 / 7.15; `targets n=4519 radio=646.3579490434918` 9.50 / 9.69; `records targets=4519 records=1004 detected=476` 12.50 / 12.07; `scan beliefs=402` 15.81 / 15.73; `game candidates=13` 29.18 / 29.33 (real / user s); `rc=0 for cb1ce6c0` |
| V18 | The prototype's measured costs and counts | scratch `sim/tools/d188_gate_scratch.ail` (deleted before commit; a copy in `/tmp/d188`, removed at the end). `uptime`, then `/usr/bin/time -l env -u AI_LIVE $A run --quiet --package-dir sim --bytecode --caps IO,FS,Clock --max-recursion-depth 1000000 --entry main sim/tools/d188_gate_scratch.ail`. It loads the catalogue as the probe does; `newTruthIn(7, canonSetup("standard"), cat)`; rows `map(rowOfStar, cat.nav ++ registryStarsWithin(cat, origin, 330.0))`; `filter(mindsPossible(7, tr.wParams, catalogueStarAges(), r))`; `queryStopTargets(makeAgedCoreSource(pass beyond 59 ly, [], None, ages), 7, …, origin, 400, 400, 0, [])`; the gate again for seed 1; `std/clock.now()` between steps | `truth far=29 farIn326=0` (386 ms); `rows n=302742 catalogue=302808` (30,813 ms); `gate seed7 pass=3360 in59=29 in168=521` (14,506 ms); `populate beyond59 worlds=10085 withMind=3331` (4,462 ms); `gate seed1 pass=3899 in168=594` (12,153 ms); `rc=0`; whole process 64.57 s real, 65.36 s user, peak RSS 5,772,050,432 bytes; load average 6.55 before, 7.97 after |
| V19 | `curated` touches named bodies and destination stars | `sed -n 28,31p sim/worlds_catalogue.ail` | ids `CNS5:3627` (acen-a), `HIP 71681` (acen-b), `Gaia DR3 5853498713190525696` (proxima), then `destinationStars()` by `catalogueId` |
| V20 | The catalogue is a client-importable module held to R1–R3; only truth reads histories | `sed -n 1,60p tools/loop_firewall.sh` | `:21`–`:22` R5 lets clients import "the ship's star catalogue (catalogue: … itself held to R1-R3 below)"; `:66` `allowed="types record draw screens tui session picture media catalogue"`; header: "inside the kernel only truth.ail reads histories"; `mk/loop.mk:62` "… 18 failing controls" |
| V21 | No radio gate exists yet in `sim/loop`; the names this doc adds are free | `git grep -n -i 'radiogate\|radioQueryPrepared\|prepareRadioEntries\|RareHit' -- sim/loop` beside `git grep -c mindsPossible -- sim/loop`; `git grep -n 'catalogueAs\|radioId\|reach-100pc-2' -- sim mk tools` | first: no output, rc 1; control: `chart_test.ail:3`, `truth.ail:3`; second: no output, rc 1 (`catalogue.ail` has `measuredId` 3 times, the control) |
| V22 | `step.ail` looks only through `scanAtRest`; `Measured` is built in one place | `grep -n '[^A-Za-z]scan(' sim/loop/step.ail`; `grep -n 'scanAtRest(' sim/loop/step.ail`; `grep -n 'ballAt: None\|Measured = ' sim/loop/*.ail` | no `scan(` call (it is imported at `:26`); `:250` `let rs = scanAtRest(s.truth, s.seed, s.pos, s.t, …)`; `truth.ail:63` the type, `:190` the only construction |
| V23 | The play and probe recipes as they stand | `sed -n 42p; sed -n 82p mk/loop-tui.mk`; `sed -n 45,46p; sed -n 55p mk/loop-chart.mk`; `sed -n 557,559p; sed -n 858p sim/tools/loop_play.ail` | `STARS ?= reach-100pc`; `if [ "$(STARS)" = reach-100pc ] && ! sh tools/starmap_assets.sh verify …`; the scripted game passes `\"stars\":\"reach-100pc\"` and greps `'"stars":"reach-100pc"'`; `for w in load truth targets records scan game`; `catalogueFor`: `else if id != measuredId() then Err(…)`; `if cat.id != measuredId() then () else {` |
| V24 | Every cited make target exists | `grep -n '^loop-chart-test:\|^loop-chart-parity:\|^loop-real-chart:\|^loop-chart-probe:\|^loop-firewall:\|^play-quick:\|^play-replay:\|^script-gate-lint:\|^loop-replay-test:\|^loop-tui-test:' Makefile mk/*.mk` | `mk/loop-chart.mk:18`, `:23`, `:39`, `:53`; `mk/loop-tui.mk:89` (play-replay), `:124` (loop-tui-test); `mk/loop.mk:45` (loop-replay-test), `:62` (loop-firewall), `:117` (play-quick); `mk/script-gates.mk:33` |
| V25 | `chartVm` and the parity recipe | `sed -n 145,153p sim/loop/chart_test.ail`; `sed -n 13p; sed -n 27p mk/loop-chart.mk` | `export pure func chartVm(_u: int) -> string` with six named checks; `LOOP_CHART_PARITY := loop/chart_test:chartVm:chart-ok`; `--bytecode --strict-bytecode --entry $$e` |
| V26 | No tracked run file was recorded on a measured catalogue | `git ls-files \| grep -E '\.ndjson$' \| xargs grep -l '"stars":"reach-100pc"'` beside `… xargs grep -l '"kind":"header"' \| wc -l` | no output; control: 12 tracked run files with a header. Hence AC-R3 records its own M1 run |
| V27 | The `RG-` prefix is unused | `git grep -I -c 'RG-[0-9]'` here, and in the design clones `stapledons-design-{observe,hole,biospheres}` (HEAD and `-hole`'s `origin/main` `37f233d`), with controls `git grep -c RE0a -- design_docs data` and `git grep -c OB-150 -- physics` | no hit anywhere (rc 1 each); controls: `reach-sprint.md:6`, `re0-measurements.md:2`; `physics/observation.md:5` in each design clone and in `origin/main`. `/Users/voightkampff/dev/sunholo-data/stapledons-design` does not exist on this host (`ls -d …/stapledons-design*` lists only the three clones), so the design repo was checked through them |
| V28 | The 66 registry rows beyond 330 ly | V18's `rows n=302742 catalogue=302808`, with `starCount = length(nav) + reg.count` (`catalogue.ail:81`) | the 330 ly ball misses 66 of the registry's rows. Hence the gate visits rows by index |
