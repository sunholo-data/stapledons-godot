# R3-LOOP-EXPOSURE-REPORT X4 evaluation (iter 205), commit 39eaf49e vs 21bb8adc

Judge: Claude (independent of the Gemini executor). Score: **91 / 100, PASS**. No blocking findings.

## Score breakdown
| Area | Pts | Got | Notes |
|---|---|---|---|
| N1 EX-13 non-vacuous, real-listener ball | 15 | 14 | Edge ball centre = tech world nearest (0,0,-2950) from an independent `cellCandidatesShellAged(2850,3000)` scan, not read from the listener list; fails loudly on worlds=0 or no candidate. M1 (radius maxR-200) now KILLED on seed 7. worlds=1 only (the edge world), so the sample is thin; the scan uses the same shell function the listeners come from. |
| N1/EX-14 reconciliation | 15 | 13 | Expected = `Measured.catalogued` spans plus a full population (`queryStopTargets` over `makeAgedCoreSource`) of non-archive gate rows; gate side = `gateWindowSpanKeys`. Not self-compared. Weakness: the non-archive row set is selected by `any spanInWindow gs.spans` from the gate side, so a star whose window spans the gate dropped entirely is never reconciled. Real drop1 on seed 1 drops a real span; seed 7 fails with a clear message. |
| N2 oracle structural checks | 15 | 12 | Catches reversed/swapped order, duplicate id, >3000 ly, empty spans, spans outside window. Still blind to omitted listeners (shrunk radius, spanInWindow lower bound) and a wrong tier label. |
| N3 voyageOk fallback | 10 | 10 | `extractVoyageHeardTimes` factored out and tested for ok/empty/short2/short3. Real-list result unchanged (all 24 files cmp-identical to the staged run). Tool guard line 761 `failWith` is not exercised by a test. |
| N4 bytecode deviation recorded | 5 | 5 | In sprint doc X3/X4 section; re-probe at next bump stated. |
| X4 summary/finding | 20 | 18 | Table byte-identical to the controller's summary.txt; every sum recomputed. Sentences supported except the ΣP wording (below). No ruling or tuning. |
| Changelog + scope | 10 | 9 | Format matches (H1 + ### Added; the 12-20 fragment does the same). Scope exact: 7 files, the AC11 diff is empty. |
| Verification gates | 10 | 10 | tests, oracle, seed runs all as expected. |

## Findings
Blocking: none.

Non-blocking:
1. `spanInWindow` lower bound -> 1000 (M2) SURVIVES: EX-13, EX-14 and the oracle all pass on seed 1 (the tool, the checks and the oracle share the window; the oracle cannot see omitted listeners). tools/loop_exposure_ref.py run_dump.
2. The oracle accepts a dump with 30 listeners removed and a listener with `tier` changed (both rc 0). It does not recompute the listener set.
3. EX-13 `worlds=1` on seeds 1 and 7 (only the edge anchor world); the fixed balls contain 0 technological worlds on these seeds. It can fail (M1) but samples little. A non-vacuity floor of 1 is the minimum.
4. EX-14 non-archive selection derives from gate spans (sim/tools/loop_exposure.ail `nonArchiveWindowGateRows`, around line 301): a star the gate wrongly emptied would be skipped.
5. design doc Finding sentence "an expected 18.057 / 1,677.192 crossings caught by year 10,000" omits the §2 definition (P assumes a listener that stares at Sol whenever technological and in the radar's light; ΣP is the expected number of such listeners that caught a crossing). Add "staring" for precision. Not a ruling; mild over-statement only.
6. The header cites AILANG `32083c8` and "branch ... at HEAD 21bb8adc"; I could not verify the hash independently (the per-seed bytes did match staged, which supports the "byte-identical" claim).
7. EX-14 `drop1` cannot run on seed 7 (0 gate spans); AC9 documents this explicitly. Fine.

## Verification of the plain sentences (item 5)
- 3,510 = 13 + 3,497; catalogue seeds 1,2,9,10 (3+4+3+3=13): true.
- 33 dish listeners across 7 seeds (1,2,6,8,9,10,11), all in the first column: true. Array 66/315/3,472/3,500: recomputed from rows, true.
- "remaining 10 cell listeners cease being technological before radar light reaches them": checked in ac13 JSON; exactly 10 listeners have null radar_array, all `cell` tier, every endT < d-39 (e.g. 2136 ly, endT 1780). True.
- TV 0 on dish and array, beam 0, plans 0, Airy 0/0/0/0: true.

## Commands and results
- `ailang test --strict-bytecode exposure_test.ail`: `15 tests: 15 passed, 0 failed, 0 skipped`
- `ailang test exposure_test.ail`: `15 tests: 15 passed, 0 failed, 0 skipped`
- `python3 -I tools/loop_exposure_ref.py --check`: `loop-exposure-ref: 13/13 rows ok`
- `make loop-exposure EXPOSURE_SEEDS=1 EXPOSURE_CHECKS=1`: `EX-13 balls=4 worlds=1 missing=0` / `EX-14 catalogued=3 gate=3 missing=0 extra=0 mismatched=0`, rc 0
- `... EXPOSURE_SEEDS=1 EXPOSURE_CHECKS=drop1`: `EX-14 catalogued=3 gate=2 missing=1 extra=0 mismatched=0`; `checks failed`, make Error 1
- `... EXPOSURE_SEEDS=7 EXPOSURE_CHECKS=drop1`: `EX-14 drop1 needs a seed with a real gate span (seed=7 has 0 gate spans in window)`, Error 1
- `python3 -I tools/loop_exposure_ref.py --dump .godot/tmp/judge-x4/out/seed-1.json`: `all 853 rows agree`
- cmp of exec-1 loop-exposure vs loop-exposure-ac13, seeds 1-12 .txt/.json: all identical. diff of the doc block vs ll19-x4/summary.txt: identical. staged==final summary rows.
- 6 seed runs used (1 clean, M1, drop1 x2, Mut C, M2).

## Mutations
| ID | Mutation | Result |
|---|---|---|
| M1 | cellListenersOf `> maxR` -> `> maxR - 200.0`, seed 7 checks=1 | KILLED: `EX-13 balls=4 worlds=1 missing=1`, `checks failed` |
| M2 | spanInWindow `t1 > tvStartT()` -> `t1 > 1000.0`, seed 1 checks=1, then oracle on the dump | SURVIVED (EX-13/14 pass, oracle 853 rows agree) |
| M3 | perturbed dumps: reversed order; adjacent swap | KILLED (sort order violated, 852 / 1 mismatch) |
| M4 | perturbed dump: duplicate row / span before window / empty spans / pos at 3100 ly | all KILLED (rc 1, clear message) |
| M5 | perturbed dump: 30 listeners removed; tier relabelled | SURVIVED (rc 0) |
| A (own) | exposure.ail fallback `voyageOk: false` -> true | KILLED (14 pass, 1 fail, strict) |
| B (own) | exposure.ail `heard2: m2.heardT + 1.0` | KILLED (3 failures) |
| C (own) | tool: disable non-archive full population (`if true then []`), seed 2 checks=1 | KILLED: `EX-14 catalogued=0 gate=4 missing=0 extra=4`; shows the widening is exercised on seed 2 |

## Restoration
All mutated files restored from copies; final `git diff --stat` (tracked files) is empty; `git status --short` shows only the untracked X3 evaluation file and this report.
