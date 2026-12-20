# R3-LOOP-ONE-RULE-SET-M3B sprint · one measured catalogue

LL-21 · iteration 198 · planned · 2026-12-20 · [approved design](loop-one-rule-set.md) · [machine plan](../../../.ailang/state/sprints/sprint_R3-LOOP-ONE-RULE-SET-M3B.json)

## Findings before execution

- **Dry-run failure at base.** `make -n loop-views-test SCRATCH=/private/tmp/i198-plan-views` returned 2. The recursive recipe at mk/loop-views.mk:29–38 printed the child commands, then `cat` failed on `orphan/pics/local.ndjson` (Error 1). The target exists. No real make gate ran during planning, so runtime baseline status is unknown. Require the host gate with lateAdopt exercised [P5, P16, P18].
- **No bump.** No retained reader changes outcome. Keep `loop-kernel-0.2.0` and `a529491958e80445`. The two seed-7 replays feeding `probeDigest` use embedded through record.ail:145. `rulesProbe` at loop_test.ail:842 prints a parameterized header with the computed hash. The pin alone cannot establish measured parity [P7–8, P12–13, P20–22].
- **Test count.** Design §7 estimates roughly 12 deletes and 18 moves among 30. The 30 direct helper users split into 5 whole deletions and 25 moves after separating mixed assertions. Counting literals and predicates gives 33, including opening, replay and EX-2. Ten further fixture users bring the total to 43. Plan 38 moves and 5 deletes, then add OR-16 for 62 − 5 + 1 = 58 named tests [P10, P13–14, P19–20, P22].
- **AC-11 needs a saved parent.** The real recipe compares a game to its own replay and clears the m4 outputs. Capture the parent transcript before that cleanup. AC-14 below uses the controller's M2 merge base for this half in place of the design's full-series F [P1, P4, P14, P18, P21].

Controller decision for iteration 198 under D-224. Land M3b alone. Hold M3a (destRank, View.destRank, the 39 kindChart sites, screens_golden.txt and kernel 0.3.0). The controller reports that view.ail, screens.ail and screen goldens overlap attended Tern round 2 on wip/six-screens-round2 (PR #570) and five unpushed attended swarm branches. The design allows separate landings [P22]. Leave OR-15 and the destRank part of AC-7 open.

## Outcome and verification boundary

Use `07284c80`, the M2 merge on `origin/play/loop-lab`, for every location and comparison. Design head `615ea746`. Work in the iteration 198 clone on `mission/stapledon-iter198-ll21m3b` [P1]. D-224 retires compatibility with old games. Keep the two current skies, the default `STARS=reach-100pc-4` and `embedded` [P3–4, P7, P22]. No new setup, gameplay choice, save migration, registry package, effects in the kernel or field changes. Keep D-68 including the truth boundary, R10 and R11 [P3]. Registry reuse is **none for S1–S8**. Use the existing loader and test infrastructure.

| Base reader audit [P6–10, P12, P18, P20–23] | embedded | reach-100pc-4 |
|---|---|---|
| catalogue.ail:36–52,84 · radio, cells, planets → isMeasured | 000 → false | 111 → true |
| catalogue.ail:262–263, step.ail:133 · both suffixes | neither, no event | both, same event |
| truth.ail:188–205,217–224 · source, far pool, catalogue targets, gate | loop rows and ages, complete raw pool, no targets, None | measured rows and ages, empty pool, populated hosts, Some gate |
| truth.ail:243,260–265 · image ball | None arm 257 | aged cells and deduplicated ball |
| truth.ail:665–670,684,718,751,923–926 · memo, far layer and sweep | None arms 679,716,755,861,934 | grow and store memo, preserve reach and list tests, use aged FGK cells |
| chart_test.ail:12,346,350,361–362,826,830,841–844,1627,1801–03,1813,1838 | retain negative and empty controls | retain measured and loaded positives, delete old comparisons |

If an actual current outcome changes, stop and report the reader and failing comparison. Under §5 the outcome-changing commit must bump and re-pin together. A required 0.3.0 change would reopen scope with the controller. Never adjust a fixture, expectation or fingerprint to make a run green. [P3, P18]

## Delivery order and budget

Move chart consumers A–E, remove probe dependencies F, close the public boundary G, then simplify the surviving reader paths and turn on the guard H. A fold first would give old fixtures radio, cells and archive text while the tests still require those features absent. Keep existing exports until their consumers have migrated. Each removed export and its remaining imports or callers change together [P6–11, P14, P19–22].

| Run | Slice | Work | Changed lines | Minutes | Required gates in order |
|---|---|---|---:|---:|---|
| A | S1 | Retire replay and re-tag checks | 145 | 25 | P B I W J Q |
| B | S2 | Separate radio overlap from the old far pool | 149 | 27 | P B I W J Q |
| C | S3 | Move the radio and opening fixtures | 138 | 28 | P B I W J Q |
| D | S4 | Move cell and beacon checks | 142 | 28 | P B I W J Q |
| E | S5 | Finish archive and indirect fixture migration | 149 | 28 | P B I W J Q |
| F | S6 | Retire old real games and probe dispatch | 143 | 26 | P B I W T X J Q |
| G | S7 | Close the shell and catalogue boundary | 144 | 28 | P B I W T S R J Q |
| H | S8 | Fold the truth branches and enforce the source guard | 137 | 27 | P B I W T S R Z J Q |
| Total | 8 | Serial executor work | 1,147 | 217 | Plus host checks |

One run cannot fit. Each slice must pass its own Q and J, with one Q per run. Reserve 8–10 minutes for Q (controller estimate), about 8 for J (historical target at chart_test:431–432 [P21]) and 7–12 for the edits, focused drills and shorter checks. These are estimates including deletions, excluding temporary mutations. The design's approximate 900 lines cover both halves [P22]. The larger gross estimate here accounts for paired deletions and replacements across the 43 checks. Budget one working day including coordination, with separate controller time. Keep diffs near 150 lines by avoiding formatting churn. Split at a complete check boundary if necessary, with fresh gates for each additional slice. Keep export removals atomic.

Each run has 30 minutes wall time and a 10-minute silence watchdog. Start after controller baselines release scratch. Use the heartbeat below and log elapsed times. If the remaining budget cannot cover the next gate, snapshot and mark the slice pending. Resume incomplete work with fresh budget, rerun invalidated checks after edits, never claim partial green. Keep cumulative files, deletion list, outputs, rc, exact failed assertion, restored green, timings and remaining work under /tmp/i198/ll21/<run>/. Only the controller commits a fully restored, independently green slice.

## Slices

All line numbers are at the base. In A–E unqualified locations are in `sim/loop/chart_test.ail` including test names and chartVm registrations. DELETE removes the entire check. MOVE keeps a current invariant and deletes any comparison to a retired rule, even when only a low-level control survives. Avoid new test-only production switches.

Use `c4Res()` at 1781–82, which attaches the pinned fixture snapshot to `fixture()` at 67. Require Err to fail. Derive the 29 rows from the star mapping, 12 planets from Proxima 3 + TRAPPIST 7 + Teegarden 1 + Tau 1, four matched hosts and no unmatched stray. Use observed rows and the same ages, seed, dial and positions as the scenario for independent full draws. Specify these expectations before the run. Never record printed answers. In B–E retain any required positive witness. If it disappears, derive a deterministic witness from an independently constructed input and demonstrate the failure under mutation [P7–10, P14–15, P21–22].

### A · S1 · Retire replay and re-tag checks

**DELETE** checkRg8 476–512 (radio absent and M1 replay versus M2), checkCc12 1615–1660 (old no-cell scans, replays and four mismatch directions), checkEx1 1789–1828 (old id matrix, re-tag errors, preservation and clearing). Remove both registrations for each at 255/1699, 268/1712 and 274/1857. Remove the exported checkEx1 with its two references here. No permanent production edits. [P10, P14–15, P19–20]

**MOVE** checkEx2 1830–55 (275/1858). Keep fixture() as bare loader input here and in c4Res 1781–82. Replace 1838 with isMeasured. Carry the empty embedded and pre-attachment collections and version from 1804–05 into this check. Require the archive id, version, 12 entries, 4 hosts, 12 names, sorted identities, no stray, and all six error cases from the loader rules. Add to its success arm a seed-7 newTruthIn witness for Some measured, Some radio, initially None cells and 12 catalogued worlds. This preserves current coverage as the matrix goes. [P7–8, P10, P14, P17]

At chart_test:12 drop planetsRules now. Drop each further obsolete import at its last use in A–E. Keep catalogueKnown and the two retained id accessors for the positive checks. [P6, P10, P20, P23]

### B · S2 · Separate radio overlap from the old far pool

**DELETE** checkCc1 823–849 and 257/1701 (old id and re-tag matrix). **MOVE** checkRg7 448–474 (254/1698). Delete 449–452,455–464 and old conjunction/wrapper 471–474. Keep 453–454,465–470 as the embedded control. Rebuild the 81.539094425 ly source for seeds 1,7,12 with loop ages and the mode's reach. Compare ordered world ids with the complete farFieldTechPool. Keep checkRg9 514–519 for an inner positive. Retitle 1698. [P8, P10, P20]

**MOVE** checkRg6 727–819 (253/1697). Replace 728–731 by c4Res, remove firstFarInBand 707–717 and the obsolete pool injection 768–814 including the far-in-imaging assertion. Update 719–726. Keep Alpha's two offsets 741–742 and seeds 1,7,12. For 746–766 populate navRows with the planet list at 756. Compare only previously known catalogue worlds in (imgR,radR] against independent observeAtRest, with matching known ids and looks including seed 7 look 91. Compare leakage separately from beacons. Require nonempty known band, records, unique observation keys and positions. [P8, P10, P18]

Replace part two with a deterministic overlap. At the second position put one in-band catalogued planet in known and give it a non-beacon candidate (snr 12, positive stop seconds). Demand one leakage record even on a miss, one target after the merge, then zero copies in radioOnlyTargets when also supplied in ts0. Separately inject a copy of an in-band target with a distinct known world id absent from the catalogue and gate and demand exactly one. Keep techAt 577 for 2212. [P8, P10, P13, P15, P18]

### C · S3 · Move the radio and opening fixtures

**MOVE** checkRg1 343–368 (247/1691). Delete 344–366, keep the 326.1563777 ly edge and assert the two retained ids are known, c4Res measured and embedded unmeasured. Retitle. **MOVE** checkRg2 370–381, checkRg3 383–415 and checkRg4 433–446 via checkRg4For 417–429. Feed their low-level no-observations controls the same 29 astrometric rows from fixtureStars via rowOfStar and quickStars 316–326, with parameters from the current c4Res game (same seed and mode). Drop bare game creation at 376,391,440. Keep zero when either life or minds is zero, giant rejected, age-adjusted dense eligible draws and 1 Gyr spans, exact mindsPossible ids and full-population spans. These are empty-input controls of radioGateOf, paired with archive-aware EX-6, never an old game. [P8, P10, P14–15]

**MOVE** checkRg5 587–637 and checkRg5b 644–705 (251–252/1695–96). Replace 588–591 and 645–648 with c4Res. Delete 603–604,627–628 and m1Neg at 631. Clean 580–586,639–643. In denseRadioTruth 570–575 build radioGateIn with c4, navRows and quickStars. Recompute catalogued targets from the four host rows with the same dense parameters, ages, dial and planet list as the independent full draw (605,659,664). For these isolated tests supply a covered empty cell memo at the observing position spanning the dish (2714–15, preserve the recomputed planets). This bounds dense work and leaves actual cell generation to D. [P8, P10, P14–18]

Keep seeds 1,7,12, times 0,1000,10000. Derive dish input from full rows in (imgR,radR] minus look ids, deduplicated. Compare sorted receiver records at stop and long stare, requiring a detected distant leakage from an in-band host outside the look (count quick-star hits separately) and unique targets and positions. At the living site replace 673–675 by the combined list for short lists, assert short. Add its beacons to the independent records, recompute beliefs with target host classes and require every detected dish world once in known and positions. Keep the positive count. [P8, P10, P15, P18]

**MOVE** checkOpening 75–84 and checkReplayOnCatalogue 105–125 to c4Res. Replace 73,76,79,82,106,113–114,118. Require -4, 29 stars, nonempty candidates, measured hosts or valid cell hosts, clean names, no legacy far prefixes. Require both headers and decoded stars to name -4, no refusals on 1s,y, equal direct and file digests and embedded rejection. Strengthen 120 to the exact mismatch from record.ail:159. Keep 241–243/1685–87 and seeds 7,11 for opening, 7 for replay. Reword 3–8,86–87,1686 for the 32-star control. [P7–8, P10, P12, P16–20]

### D · S4 · Move cell and beacon checks

**MOVE** all the following chart_test checks to c4Res. Replace the old outer matches, preserving failure on Err. Keep 261–267,269,295,298–302 and 1705–11,1713,2708,2837–39,2922–23. Keep local bindings stable to avoid reindenting or renaming entire bodies. In cdenseCellsTruth 1098–1103 replace 1101 with radioGateIn using observations and reuse C's dense catalogue rebuild for the changed parameters. [P8, P10, P14–18]

* checkCc5 1105–37 (1106). At P1 = (400,0,0), 400 − 59 > 326.1563777. Compare with the nonempty deduplicated aged ball, count against the unaged ball, repeat memo hit and no cells at Sol.
* checkCc6 1139–1197 (1140–41). Delete 1151–52,1159,1171–73, m2NoSyn at 1174 and 1189–93 with its conjunct at 1194. Compare stop and stare against the full aged cell band (59,100] less look ids. Keep positive leakage, radio-only beliefs and memo radius ≥600.
* checkCc7 1217–1303 (1218). Retain the independent second ball plus known-band reference, the firing-look search, out-of-pool positive, beam equality and unique positions. The 100 ly ball near x=400 excludes the fixture hosts.
* checkCc8 1305–36 (1306–07). Delete 1314–15,1318,1325–26,1329–30 and eq2/noSyn2 at 1331. For 1320–22 use mindsPossibleWith and observedFor, full draw with planets. Require ordered catalogue FGK followed by nonempty aged FGK cells at distances [0.1,150] from x=300, no far ids. Drop unused catalogueRadiusLy at 12.
* checkCc11 1347–88 (1348–49). Delete 1381–84 and m2HasFar at 1385. Require empty farPool on 1..40 and clean targets, observations, beliefs, known, positions and candidates at Sol/P1 as applicable. CC-5 proves positive cell generation.
* checkCc13 1390–1462 (1391). Same inputs give equal seed-7 digests including decoded replay, seed 8 differs. Filter 120 to 100 and compare to fresh, displaced and undersized memo results. Stripping caches must preserve the second scan.
* checkCc9 1466–1527 (1467–68). Delete 1478–79 and end the surviving 1477 expression there. Keep the beyond-survey sentence, token names, arrival fields from cellStarLookup, HZ bounds and biosphere from true age. checkCc10 1529–1613 (1530) uses arrival luminosity for a cell, template without hindsight and catalogue values elsewhere. Only detected synthetic HZ planets qualify for fair learning.
* checkDr7 2645–68 (2654,2659). Compare L + inSystemLy to dish reach, including equality. checkDr9 2723–69 (2726,2754). Keep w-ok alone after region, exclusion and dedup, Tau and Teegarden in (5,20], and the nonempty (10,60] gate comparison. Use radioGateIn at 2759 and consistent dense catalogued targets.
* checkDr2 2781–2807 (2782) uses pure 34 with L > 2000, requiring w2000 and ordered near then far beacon records. checkDr3 2811–35 (2812) uses short seed 7 so no w2000 and no memo growth. checkDr1 2868–86 (2869) compares short-list records with image plus dish and the fresh local pool via 2850–65. checkDr13 2891–2920 (2892) uses pure 18, first Sol radius L, unchanged second memo, dish subset equal to fresh, then max coverage 1000 + 500 = 1500.

### E · S5 · Finish archive and indirect fixture migration

**DELETE** checkEx3Game 2440–61 and 287/2516. Both games compare re-tagged pre-archive frames. Remove frameNow and TuiNoInput at 56–57 with that exported check. Keep feed and the live TUI events. **MOVE** the following, keeping their named tests and parity registrations. Drop all obsolete catalogue imports from chart_test:12 as their last uses disappear. [P7–10, P13–19]

* checkEx3Rows 1867–1900 (276/1957). Delete the re-tag match and old equality/empty claims 1870–81,1893,1897 and redundant closing arm. Retitle to current rows. Compare non-hosts with rowOfStar, keep embedded emptiness, require Teegarden's archive 3034 K, 0.12 solar radii and 0.097 solar masses consistently via nav, row and accessors.
* checkEx4 2001–36 (280/2073). Remove second result at 2002–03,2007,2009. Replace 2031–32 with independent full population of non-host rows in the image ball using the same ages, seed and dial. Require nonempty equality and the exact 3+7+1+1 archive ids, orbital fields and no synthetic host additions. checkEx5 2038–71 (281/2074) drops extra matches and oldEmpty 2039–45,2068. Compare all 12 against the observed-row full draw and image subset for the three setups 2049.
* checkEx8Prior 2336–78 (285/2435). Drop second match 2337–38 and 2342,2344,2347's old map. At 2371–75 use k4 for unseen synthetic HZ and SAG13, predictive versus sterile. Require map size from habOf exclusions 1906–19, published sterile and habitable examples, no archive census learning, positive synthetic control.
* checkEx9Opening 2463–84 (288/2517). Delete old arms 2464–66,2469,2471–73 and corresponding terms at 2481. Require 12 planets around four stars and clean opening/chart/log at 60 columns. checkEx11 2486–2514 (289/2518) deletes second match 2487–88 and -3 mismatch 2504. Keep -4 header, zero refusals, matching digest and both embedded refusals. Add reverse embedded→-4 mismatch from record:159.
* checkNamesAndAges 129–41, checkTruthStars 145–51, checkScopeSeparation 198–216 and checkScopeFocus 220–234 use c4Res at 130,146,199,221. Same 29 astrometric rows and 23 ages, same Alpha/Barnard names and resolution (neither is an archive host). Sol's nonempty ball is measured and cached. Follow the actual first candidate, Plans/Chart rung 2 and Bridge 0. checkSweepGate 157–173 uses c4Res at 158, planet list at 163 and mindsPossibleWith with per-row observations at 164. Full draw hosts must equal gate positives, 81 ly counts rows and 1000 ly adds disc stars.
* checkEx9Names 1923–39 removes 1927/1935's duplicate bare comparison, retaining archive names and synthetic Alpha in both skies. checkEx10 2081–2144 replaces 2085–89 by c4 parameters and raw star rows for the explicit empty-observation equivalence. Keep both Tau sweeps against the full draw at 2113 and the mind-only census. EX-6 2189–2202 keeps the independent empty-observations control. Only loader construction should need fixture() at 67,1782,1831.

### F · S6 · Retire old real games and probe dispatch

In mk/loop-chart.mk reword 1–9,21,26,42. Drop top-level chart-7 cleanup at 43, preserve mkdir, asset verification and pairs-ok 29 at 44–47. Delete 48–54 (M1), 55–62 (M2), 63–65 (RG-12), 66–75 (M3), 76–80 (CC-16 including placeholder guard). Keep 81–96 verbatim including m4 path, header, event, clean ids, replay, identical and EX-13 pin. Drop truth1 and truth2 at 100. Keep the measurement and DR-12 targets. [P4–5, P9, P11]

In sim/tools/loop_chart_probe.ail delete truth1 151–157, truth2 158–168, radiocheck 169–181, cellcheck 250–266, isFarId 70 and their documentation 8–10,21. Remove catalogueAs, measuredId, radioId, cellsId and unused planetsId at 34. Add rowOfStarIn, change mindsPossible at 42 and drop radioRadiusLy at 58. Replace 414–422's split and default -3 re-tag by checked withPlanets for every game before dispatch. Bypass attachment for load 150 to preserve decode-only timing and pairs 327 as a separate entry. Route truth4, targets4, radio4, planetcheck and hosts34 through measure4 350–404. Keep hosts34 359–368 as EX-14's synthetic same-host population versus the archive, relabel 16 to explain that comparison without an old id. Use the hydrated catalogue for measure 147–306 including truth, targets, radio, records, scan, game, session, frame and hole measures. Keep explicit embedded and cell-only controls. Make records explicit at 300–304 and reject unknown words so removed probes cannot print records. At gateExact 267–278 compare with mindsPossibleWith, observedFor and rowOfStarIn for registry rows. [P7–9, P15]

Keep loop-far-beacons 107–121. Both farbeacons and farcost 148–149 (truth construction 111,137) currently inherit 419's -3, so move both to the same hydrated -4. Preserve 24 rows, summary, selected empty regions and cost seeds 18/34. Controller may inspect this measurement. No new numeric pin. [P4, P9, P11, P20, P23]

### G · S7 · Close the shell and catalogue boundary

**OR-16** in chart_test.ail at 239–243 and 1685 add both a chartVm verdict and a strict named test called oneMeasuredId. In one pure predicate require exact literals embedded and reach-100pc-4, both accepted, distinct, measured only on the latter, c4Res success, 29 stars and 12 planets. Build negative input strings from the retained literal's stem (split the text across string fragments, e.g. “reach-” plus “100pc”), then test bare stem, -1, -2, -3, -99, empty, junk and a suffixed -4. Require the exact two-name diagnostic for -3 from a shared pure formatter in catalogue.ail. Check actual process output with R. [P7, P10–14, P17, P19]

catalogue.ail 43 becomes equality with embeddedId or planetsId. Delete catalogueAs 54–62. Set measuredOf 87 to planetsId, keep its collections empty until withPlanets succeeds. Treat measuredCatalogue 131–138 as an intermediate load only. Preserve all validation at 101–113. Update 10–14,64–66,99–100,153–154. Delete measuredId 37 with its last use. Retain radioId and cellsId for the predicates until H. Confirm chart_test:12 and probe:34 already clean, remove remaining imports with each deletion. [P6–10]

sim/tools/loop_play.ail 45 imports membership and formatter, drops old helpers. Rewrite 549–552. At 559–562 reject unknowns before FS, including empty (remove the empty alias described at 549–550). Return embedded immediately for that id. At 565 remove the id qualifier, 573–578 always use checked withPlanets. Preserve errors. At 874–879 use the exact 875 string, drop 876–878. Keep 866's embedded silence, keep the pre-screen text at 882 byte-identical. Preserve play stderr/2 at 852–855 and shared catalogueFor paths 929,1066,1242. No decoder or wire changes. In mk/loop-tui.mk 40–45,84 list only default -4 and embedded, narrow 86's prefetch wildcard to exact -4. Keep 46,90–91. [P4, P7, P11–13, P17]

sim/tools/loop_sweep_real.ail 103–110 must attach and validate the same snapshot before returning Some. Fail closed and identify asset errors at 113,118. Update imports 16,24 and comment 13–14. At 94,96 compare full population with the list and mindsPossibleWith per host. Preserve 58–61's measurement and embedded comparison 68–74. Its old implicit input changes, outside retained games. [P7, P9, P14–15, P20]

CONTRACT.md 33,50–61,77,79–81,271–275,983–985 describe only -4 with archive, radio, cells and far beacons, and embedded with its own far field. Retain R10/R11. Document refusal alongside 814–818. Keep 76/570. Update types.ail:41 in place and knowledge.ail:341 wording. Add changelogs/unreleased/2026-12-20-loop-one-rule-set-m3b.md for D-224, the two names, refusal and stable games. [P1, P3, P16–17, P23]

**Shell contract.** At base, `catalogueFor` in sim/tools/loop_play.ail:559–562 accepts empty as embedded. The shell at 852–855 emits this template for an unknown name [P11, P21].

```text
loop_play: STARS=${id} is not a star catalogue: ${planetsId()} (make play's default), ${cellsId()} (M3 rules), ${radioId()} (M2 rules), ${measuredId()} (M1 rules) or ${embeddedId()} (the 32 stars)
```

For OR-16 require the following complete stderr line and exit 2 before asset access. The pure formatter supplies the part after the shell prefix. Reject the empty alias as a deliberate two-id policy. Narrow prefetch before running R and run R only with rejection in place. The VM predicate must compare against an independent literal expectation assembled from fragments. Keep the formatter out of the expectation.

```text
loop_play: STARS=reach-100pc-3 is not a star catalogue: reach-100pc-4 (default) or embedded (32-star test sky)
```

### H · S8 · Fold the truth branches and enforce the source guard

Delete catalogue.ail:38–39 radioId, cellsId and 45–52 radioRules, cellsRules, planetsRules. Keep embeddedId 36, planetsId 40 and isMeasured 84. Both catalogueText suffixes 262–263 now depend on isMeasured. Remove truth.ail:22's predicate and catalogueRadiusLy imports and 37's farLocalBiospheres. Recheck all three former importers chart_test:12, probe:34 and loop_play:45 with this atomic deletion. No changes to the Measured record or public test hooks. [P6–10, P15, P17, P20]

In truth.ail reuse measured 188 and delete aliases 189–191. At 195–199 select empty for measured and the entire raw farFieldTechPool for embedded, losing the interim radius filter. At 200–205 populate observed hosts only if measured. Inside measured Some at 217–224 always install Some(radioGateIn(...)) at 221. Preserve lazy cells and the empty embedded branch. Update 68–72,176–181,247–254,662–663,673–676. [P7–9, P15]

Within Measured the outer isMeasured selection already holds. Keep the aged cell ball at 243. At 260–265 keep dedupTargets(m1.ball), delete the farBio/farNear union. Unwrap 665–670 to grow the pool, store m1 unconditionally at 684. Remove only the catalogue tests at 718 and 751, preserving farBeaconNeeded and longList. At 923–926 retain aged FGK cell candidates and drop the pool fallback. Preserve outer None and radio Option handling, the embedded builders at 596, and both embedded sweep arms. [P8–9, P15]

Extend tools/loop_one_rule.sh at 117–142 with the controlled scan below, called before success by noLegacyBranches. Retain 144–151 routing and all M2 checks. Update mk/loop.mk:30 description without changing 31/185/208 wiring. [P4, P9, P13, P17, P20, P23]

Extend noLegacyBranches in tools/loop_one_rule.sh, already called by loop-one-rule in play-quick and ci-loop [P4, P9, P17, P20]. Require both positive commands to return 0 and the negative command to return exactly 1. Capture the negative status explicitly, report file and line for 0 and fail on any error. Include tracked worktree changes. Use this split pattern in the script so it scans itself too. No excluded files or comments. Keep retired literals out of new comments and build deliberate rejection inputs from fragments. Recheck the committed tree since git grep covers tracked files [P23].

```sh
git grep -nF 'isMeasured(' -- sim/loop/truth.ail
git grep -nF 'reach-100pc-4' -- sim/loop/catalogue.ail
git grep -nP '\b((radio|cells|planets)Rules|catalogue[A]s|(measured|radio|cells)Id|truth[12]|(radio|cell)check)\b|\breach-100[p]c\b(?!-4\b)' -- sim mk tools
```

## Executor gates

**AILANG prompt version loaded: v0.16.21** · CLI v1.0.0, commit `32083c8` [P1–2]. Use Bash from `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter198`. Keep the strict VM defaults and local guard mode [P4, P11, P13, P16–17]. The table above specifies every slice's commands. The JSON expands each with cwd, environment, heartbeat and timeout. Launch each separately, stop on nonzero. D is for focused drills only. Run only the commands listed for the slice.

```bash
export PATH=$PWD/runtime/bin:$PATH
unset CI AI_LIVE LONG LOOP_TEST_FLAGS
gate198() (
  (while sleep 60; do echo running; done) & hb=$!
  trap 'kill "$hb" 2>/dev/null || true' EXIT
  perl -e 'alarm shift; exec @ARGV' "$@"
)
# P
gate198 30 bash -eo pipefail -c 'p=sim/loop/types.ail; grep -n '\''rulesFingerprint()\|kernelVersion()'\'' "$p"; git show 07284c80:"$p" | grep -nE "(kernelVersion|rulesFingerprint)\(\)" | cmp - <(grep -nE "(kernelVersion|rulesFingerprint)\(\)" "$p")'
# B
gate198 30 bash -eo pipefail -c 'for f in tests/fixtures/loop/{tui_golden,canon_golden}.{md,ndjson} tests/fixtures/loop/screens_golden.txt; do git show "07284c80:$f" | cmp - "$f"; echo "$f identical"; done'
# I
gate198 30 bash -eo pipefail -c 'test "$(awk '\''/^export type GameState = \{/{f=1;next} f&&/^\}/{exit} f'\'' sim/loop/state.ail | grep -cE '\''^[[:space:]]+[a-zA-Z]+:'\'')" -eq 45; test "$(awk '\''/^export type Setup = \{/{f=1;next} f&&/^\}/{exit} f'\'' sim/loop/types.ail | grep -cE '\''^[[:space:]]+[a-zA-Z]+:'\'')" -eq 11'
# W
gate198 120 make loop-firewall
# T
gate198 150 ailang check sim/tools/loop_chart_probe.ail
# S
gate198 150 ailang check sim/tools/loop_sweep_real.ail
# X
gate198 30 bash -eo pipefail -c 'git grep -nF planetcheck -- mk/loop-chart.mk; git grep -nF planetcheck -- sim/tools/loop_chart_probe.ail; rc=0; git grep -nP "\b((radio|cells|planets)Rules|catalogue[A]s|(measured|radio|cells)Id|truth[12]|(radio|cell)check)\b|\breach-100[p]c\b(?!-4\b)" -- mk/loop-chart.mk sim/tools/loop_chart_probe.ail || rc=$?; test "$rc" = 1'
# R
gate198 150 bash -eo pipefail -c 'd=$(mktemp -d /tmp/i198-refusal.XXXXXX); rc=0; make play STARS=reach-100pc-3 MODE=plain PICTURES=off MEDIA=off VOICES=off SCRATCH="$d" LOOP_RUNS="$d" </dev/null >"$d/out" 2>&1 || rc=$?; cat "$d/out"; test "$rc" = 2; msg="loop_play: STARS=reach-100pc-3 is not a star catalogue: reach-100pc-4 (default) or embedded (32-star test sky)"; grep -Fxq "$msg" "$d/play-stderr.log"; grep -Fxq "$msg" "$d/out"'
# Z
gate198 60 make loop-one-rule
# J
gate198 900 make loop-chart-test
# Q
gate198 900 make play-quick
# D
gate198 180 bash -eo pipefail -c 'out=$(ailang run --quiet --strict-bytecode --max-recursion-depth 1000000 --package-dir sim --entry m3bDrill --args-json 0 sim/loop/chart_test.ail); echo "$out"; test "$out" = "CHECK ok"'
```

P compares the numbered lines of `grep -n 'rulesFingerprint()\|kernelVersion()' sim/loop/types.ail` with the base [P12]. Require these exact lines and the computed rulesPinned check via Q.

```text
21:export pure func kernelVersion() -> string = "loop-kernel-0.2.0"
24:export pure func rulesFingerprint() -> string = "a529491958e80445"
```

B compares every byte, including headers. I requires GameState 45 and Setup 11. W covers AC-8. J exercises the chart checks under strict bytecode. Q includes the structural guard, type checks, loopVm and counselVm. T and S cover the extra tools outside Q. X enforces F immediately while the kernel still has old symbols. R proves refusal through the real entry without a registry read. Z runs the extended guard directly [P4, P7, P9, P11–13, P16–17, P21–23].

**Forbidden** for executors are `make loop-test`, `make loop-parity`, `make test`, `make golden`, `LONG=1`, all git writes, GPU work, Godot windows, live services, publishing and all controller gates below. Treat any sandbox result requiring sockets or tmux as **UNINFORMATIVE UNDER SANDBOX**. Record it for controller rerun outside. Never count that result as a pass or as a product failure.

## Mutation evidence before each slice's gates

Write each changed assertion first. Plant one compiling regression at a time in the edited tree, save the specific failing assertion and exit code, restore by hand from a scratch copy and require the same check green. No git restore operations. A compiler failure, timeout, unrelated failure or missing positive control cannot prove a behavioural kill. If a mutant survives, strengthen the named check before running the full gates.

For D, temporarily expose a pure `m3bDrill` entry in chart_test taking integer 0 and calling exactly the indicated predicate. Return `CHECK ok` on true or `CHECK FAIL` on false. Log the predicate name, expect D to fail its string assertion on the latter, then rerun after restoration. Remove the entry before J and Q. Use X, R or Z directly for shell drills. Restore every mutation separately. Locations use the same verified sources as each slice [P4, P7–12, P17–23].

| Run | Check | Plant | Required failure |
|---|---|---|---|
| A | checkEx2 | Force the optional radio to None at truth.ail:221 as in the pre-radio game. | D fails on the new Some radio requirement for the hydrated fixture. |
| B | checkRg6 | Omit knownBand from the union at truth.ail:700 while leaving catalogue and heard worlds intact. | D loses the single injected known-only world. Also remove the lookIds filter alone and require the look exclusion to fail. |
| C | checkRg5 | Return the former empty dish result at truth.ail:682–701 even with Some gate (retain the incoming truth). | D loses the in-band long-stare detection or disagrees with the independent receiver list. |
| D | checkCc5 | At truth.ail:243 force cellBall empty as for the old radio-only catalogue. | D loses the nonempty aged P1 ball. |
| E | checkEx9Opening | At catalogue.ail:264 omit planetsTail as in the pre-archive opening. | D misses the exact twelve-planet, four-host sentence. |
| F | retiredProbeWords | Put truth2 back between load and truth at mk/loop-chart.mk:100. Separately restore just the old default id literal in the probe description at :10. | X prints each offending location and fails while both planetcheck controls succeed. Never run the measurement. |
| G | oneMeasuredId | Add the fragmented -3 spelling to catalogueKnown at catalogue.ail:43. Exercise only the pure predicate with this mutant. | D rejects the extra accepted id. In a separate drill omit embedded from the formatter. Both D and R must reject the shortened message. |
| G | catalogueFor refusal | With correct membership, return the former missing-catalogue error at loop_play.ail:561–562 for every unknown id before FS. | R sees failure but misses the exact two-name line. Require shell and log checks after restore. |
| H | checkRg9 | Give embedded the measured empty pool at truth.ail:195 (both arms empty). | D loses the positive inner far-world witness over seeds 1..40. Independently disable growth at :665 as in the pre-cell game and require checkCc6 to lose the threaded memo. |
| H | noLegacyBranches | Separately plant radioRules in a tracked truth comment and reach-100pc-3 in a tracked make comment. Repeat for the other banned names, bare stem, -1 and -2, one at a time. | Z reports file and line each time. Separately change each new positive needle in the guard invocation to an absent value and require a named control failure with the other positive intact. Force an invalid PCRE separately and require grep error, never clean. |

## Controller and acceptance

**Before A** save only a successful base real-chart result with matching provenance, outside `$(SCRATCH)/loop-real-chart`. Capture base wall time with Time. Reuse the controller's current baselines. If missing, run Real and Time on unchanged `07284c80` in isolated controller scratch before taking Save. Preserve the baseline across runs [P1, P4, P14, P21].

**After committed H** repeat P B I W Z J on the host. Run the remaining commands below in order. Schedule serially. Only the controller runs `loop-tui-golden`, `loop-views-test`, `loop-real-chart` and `loop-chart-parity`. Require actual tmux lateAdopt coverage. Use the same gate198 wrapper.

```bash
# Save
gate198 30 bash -eo pipefail -c 'test "$(git rev-parse --short=8 HEAD)" = 07284c80; mkdir -p /tmp/i198/ll21; f=.godot/tmp/loop-real-chart/m4/chart-7.md; test -s "$f"; cp -n "$f" /tmp/i198/ll21/base-07284c80.md; cmp "$f" /tmp/i198/ll21/base-07284c80.md'
# Hunt
gate198 900 make loop-hunt-test
# Counsel
gate198 900 make loop-counsel-test
# TUI
gate198 1200 make loop-tui-golden
# Sol
gate198 900 bash -eo pipefail -c 'd=$(mktemp -d /tmp/i198-sol.XXXXXX); f=tests/fixtures/loop; env -u AI_LIVE ailang run --quiet --bytecode --max-recursion-depth 1000000 --package-dir sim --caps IO,FS,Clock --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"golden\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$d\",\"profile\":\"default\",\"setup\":\"sol\",\"universe\":\"select\",\"build\":\"golden\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}" sim/tools/loop_play.ail < "$f/tui_script.txt" > "$d/out" 2> "$d/err"; cmp "$d/golden-7.md" "$f/tui_golden.md"; cmp "$d/golden-7.ndjson" "$f/tui_golden.ndjson"'
# Canon
gate198 900 make loop-canon-golden
# Views
gate198 1200 make loop-views-test
# Archive
gate198 900 make loop-archive-leak
# Real
gate198 3600 make loop-real-chart
# Compare
gate198 30 cmp /tmp/i198/ll21/base-07284c80.md .godot/tmp/loop-real-chart/m4/chart-7.md
# Parity
gate198 5400 make loop-chart-parity
# Stats
gate198 30 git diff --shortstat 07284c80..HEAD -- sim mk tools
# Time
gate198 900 /usr/bin/time make play-quick
```

* AC-8 and AC-10 require W, J, Hunt and Counsel green. Check TUI, fresh scripted Sol, Canon, Views and Archive. Preserve all five committed files byte-for-byte [P3–5, P12–13, P18, P21–22].
* AC-11 requires the real -4 header, catalogue event, 1,578 planets around 1,060 hosts, clean ids, identical replay and EX-13 pin, plus chartVm strict/interpreter parity ending in `chart-ok`. Compare the entire seed-7 60-column transcript to the saved parent, stronger than equality after line 3. If missing, leave AC-11 pending [P4, P18, P21]. Treat `loop-chart-probe` and `loop-far-beacons` as optional controller measurements only [P4, P9].
* AC-13 retains the field counts. For AC-14 quote the actual `git diff --shortstat 07284c80..HEAD -- sim mk tools` at the committed tip, reporting files, insertions, deletions and net change. Report elapsed seconds for `/usr/bin/time make play-quick` at base and tip and the delta. Keep estimates separate. Include the unchanged pins, guard controls, mutation logs and any pending host evidence in the milestone report [P1, P12, P18].

## Plan-time verification

The [JSON ledger](../../../.ailang/state/sprints/sprint_R3-LOOP-ONE-RULE-SET-M3B.json) under `plan_time_verification` pairs every row with the exact command run and observed output summary. All searches and line numbers refer to `07284c80`. Controller-supplied scheduling and branch conflicts are planning inputs.

Dry-run targets checked with `make -n` [P5, P17, P21–22] were `play-quick`, `loop-chart-test`, `loop-one-rule`, `loop-firewall`, `loop-hunt-test`, `loop-counsel-test`, `loop-canon-golden`, `loop-tui-golden`, `loop-real-chart`, `loop-chart-parity`, `loop-chart-probe`, `loop-far-beacons`, `play` and `loop-archive-leak` (all rc 0), plus `loop-views-test` (rc 2 as reported above). Also inspected the dry expansion of play with the rejected id. No real make execution by the planner.

| Row | Observed |
|---|---|
| P1 | Iteration 198 root, mission/stapledon-iter198-ll21m3b tracking origin/play/loop-lab, both 07284c80 (merge #567). Design last changed 615ea746. Runtime v1.0.0 32083c8, prompt v0.16.21. M2 fragment reports eleven folds. Last merge against first parent under sim/mk/tools was +149/−274 in seven files. |
| P2 | Loaded teaching prompt headed AILANG v0.16.21, explicit effects and pattern matching. |
| P3 | CONTRACT.md 27–48 D-68/R10/R11, 50–61 snapshot and older choices, 63–81 Setup, 271–285 beacon layer, 570 and 625–716 ranking, 791–865 headers and bump rule, 981–988 display names. |
| P4 | Chart mk 16–38 strict named tests and separate chartVm parity, 42–96 pairs plus four games and pins, 98–121 probe words and DR-12. Replay compares within one build. Guard 117–151 checks controls and grep status then chains three checks. loop.mk 185/208 both depend on loop-one-rule, 209–212 check loop files and loop_play then loopVm/counselVm. TUI 46 default -4, 127–130 screen/session comparisons, 140–142 scripted file comparisons. |
| P5 | 13 dry runs rc 0 (list below). Views rc 2, cat could not read orphan/pics/local.ndjson, make Error 1. mk/loop-views.mk 29,32–33,38 recursive make then read. Separate scratch under /private/tmp. |
| P6 | Symbol line counts catalogue/chart_test/truth/loop_chart_probe/loop_play 15/86/13/5/9. Old-id counts loop-chart/loop-tui/CONTRACT/catalogue/chart_test/probe/play 21/5/6/6/18/3/1. Positive -4 counts there 11/3/4/3/4/1/0 plus loop_test 2, types 1. All predicate hits confined to catalogue, truth and chart_test. TUI 40–46,84,86 includes a wildcard. |
| P7 | Catalogue 36–62 five ids, membership, predicates and re-tag branches. 79–111 embedded, non-embedded test, bare measuredOf, snapshot checks and host filter. 131–151 measuredCatalogue returns measuredOf, nav rows use observations. 259–264 both event suffixes. Other measuredCatalogue callers are play:571, probe:411 and sweep_real:106. |
| P8 | Truth 188–224 radio/cells/planets bits are 000 for embedded, 111 for -4 by P7. Embedded takes raw far pool, no targets, None. Measured takes [], populated hosts, Some gate. All seven downstream cells tests at 243,260,665,684,718,751,923 are inside Measured paths. None arms at 257,679,716,755,861,934 bypass them. No changed retained branch. |
| P9 | Probe 8–21 words, 34/42/58 imports, 70 isFarId, 104–150 DR-12, 151–181 three old arms, 250–266 fourth. 267–278 gateExact ignores observations. 300–304 fallback records. 327 pairs. 350–404 measure4 including hosts34 synthetic control and planetcheck. 411–422 default re-tags to cells. Sweep_real 73/93/106–108 builds truth from bare measuredCatalogue. Truth imports 22/37, legacy-only uses 262/926, embedded pool still used 257/596/861/934. loop.mk 30–31 runs noLegacyBranches. |
| P10 | Numbered chart_test.ail source. Fixture 60–67, verdicts 236–303, opening/scope 73–234, radio 307–819, cells 823–1683, archive 1723–2518 and dish 2522–2923. All affected base definitions, mixed assertions, registrations and expected inputs are transcribed in A–E below. |
| P11 | loop_play 549–581 maps empty or embedded to embedded, then explicit four-way allowlist and list error, checks snapshot only for -4. 841–857 stderr/exit 2, 865–884 four notices. 929/1066/1242 shared replay/adoption/step lookup. TUI 39–46,84–91 includes prefix prefetch. Probe call sites in chart mk. Rules guard uses git show and CI fetch. |
| P12 | types 21/24 match the two literals below. Setup 11, GameState 45. Five file comparisons all rc 0. loop_test 768–775/2814 hashes probe and compares literal, 842–849 prints a separate requested header. record 73/130–135 carries stars, 145 uses embedded, 156–161 checks mismatch. step 117–134 uses cat.id and measured event. |
| P13 | 62 named test blocks. Raw scan also hits a comment under eventsOf, excluded in P14. chart_test 56–57 session imports, 577/778/2212 techAt shared, 1325 catalogueRadiusLy, 2372–73 k3, 2447–56 frameNow and TuiNoInput. loop_test 759–768 two seed-7 replays. loop.mk 21 strict flags, 30–31 guard, 110–115 canon comparisons. TUI 24–27 pinned runner, 52–65 offline options. |
| P14 | Body scan ignoring comments gives 43 check names, 30 old helper users and 33 including literals/predicates. 307–414 synthetic stars, 1740–1768 three Proxima, seven TRAPPIST, Teegarden, Tau and stray. 1906–1919 published exclusions. 2371–75 prior controls. Truth 76/89 optional measured state, 627–649 cache coverage. lab_source 341–347 empty observations wrapper. SCRATCH .godot/tmp. |
| P15 | Truth 282–332 gate uses observedFor and rowOfStarIn, radioGateOf delegates with embedded. 586–611 lineage, beam and list bounds. Sweep_real 13–24/58–61 measurement imports and census. Probe 175 only radioRadiusLy call. chart_test 1098/1101 and 2759 rebuild gates, 2850–65 short-list reference. Deleted check references confined to chart_test in search. Chart mk only probe invoker, no sweep_real invocation under mk/tools/Makefile/.github. |
| P16 | CLI advertises --bytecode and --strict-bytecode. Catalogue 170–187 FGK rows and lookup, 191–205 syn1 names. Actions 96–106 planet names then synth fallback. Knowledge 341–349 and 542–544 prior and census. CI-only fetch at guard 84–86. Dry-run adopt.txt starts with printed recipe. |
| P17 | Dry play -3 expands wildcard and pinned runner with pictures and voices off. Dry chart-test executes strict named tests, dry loop-one-rule prints sh tools/loop_one_rule.sh noLegacyBranches. Combined negative pattern has 28/5/6/14/89/13/17/7 hits in chart mk/TUI mk/contract/catalogue/chart_test/truth/probe/play. Controls catalogue:40 and truth:188. chart_test 1456–60 two scans, 1804–05 empty fields, 2714–15 memo helper. |
| P18 | Evidence 452–527 max reach, keyed draws, positive-duration candidate yields hit or miss, known includes catalogued, imaging conditional. Truth 757–782 merges two looks and beacons then builds beliefs, known and positions. Chart imports 11–58. Views 50–51 lateAdopt skip. Design and M2 files tracked. Design 166/188/209/228/231/249 bump, estimate, OR-16, AC-11/14 and independent halves. |
| P19 | Chart line list starts 12,73,79,113,114,118 and ends 2869,2892. Exported EX-1 and EX-3-game definitions at 1789/2440, no chart_test import under sim/mk/tools. TUI 74 LOOP_RUNS, 77 build, 86 prefetch. step 123 sets cat.id, 133 suppresses embedded event. |
| P20 | Test predicate references at 12,346,350,361–362,826,830,841–844,1627,1801–03,1813,1838. types 68/95 both embedded. Truth 576–581 Sol living. Probe default cells at 419 versus sweep_real direct load 106. loop-one-rule at 30,185,208. |
| P21 | Dry loop-archive-leak rc 0. Chart output under $(SCRATCH)/loop-real-chart. Chart 431–432 historical aim under eight minutes, 580–637 stop/stare, 707–767 injected and known-band references. Truth 188–225 and 241–266 initialization and two balls. Play 852–855 prints prefixed error and exits 2. measuredOf callers are measuredCatalogue and fixture, with the three loader consumers in P7. |
| P22 | Archive gate mk/loop.mk:237. Chart 60–84 mapping, 316–329 quick ids and dense parameters, 448–474/514–519 raw embedded and inner control, 570–575/648–680 radio and builders. Catalogue 36–89 and 259–265 confirm id definitions and suffixes. Probe 414–422 confirms split. Design 188 estimates about 12 deletes and 18 moves, 209 OR-16, 249 M3 halves and about 900 lines combined. Truth 319 exports radioGateIn. |
| P23 | Exact H scan at base finds 28/5/6/14/89/13/17/7 lines respectively in chart mk, TUI mk, CONTRACT, catalogue, chart_test, truth, probe and play. Controls truth:188 and catalogue:40,51,100. Re-tag references in probe 34,151,158,169,419 and play 45,578. Test labels 1698–99,1701,1712,1857–58,1957,2516. CONTRACT old hits 33,51,60–61,271,984 and -4 at 77. Probe 111,137 DR-12 and 245 share the argument. |
