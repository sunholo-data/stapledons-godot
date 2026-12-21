# R3-LOOP-EXPOSURE-REPORT X3 evaluation (iter 204): score 78/100, PASS (no blocking findings; 3 non-blocking that should be fixed in X4 or before the 12-seed claim)

## Gates (judge-1 @ 6cc87554, pinned v1.0.0)
| Gate | Result |
|---|---|
| exposure_test.ail --strict-bytecode | 14 named tests ran on VM, 0 fell back; all pass |
| exposure_test.ail interpreter | 14/14 pass |
| oracle `loop_exposure_ref.py --check` | 13/13 rows ok; python-guard ok |
| AC7/EX-12 two `make loop-exposure EXPOSURE_SEEDS=7` | seed-7.txt and .json byte-identical (cmp); ~68 s per run |
| AC8 oracle --dump | "seed 7 all 15 rows agree" |
| AC9 checks=1 seed 7 | `EX-13 balls=3 missing=0`, `EX-14 missing=0 extra=0 mismatched=0` |
| AC9 drop1 seed 7 | `EX-14 missing=1`, "checks failed", non-zero exit (stderr message present) |
| AC10 make loop-firewall | PASS, 64 controls |
| AC11 git diff --exit-code 2e1d242e on frozen paths | exit 0 |
| Seed 3 checks=1 (extra) | EX-13/EX-14 clean; 29 listeners, catalogue=0, cell=29 |

## Iteration-203 notes
(a) voyageOk flag added (exposure.ail:94, 530-541) and main fails loudly (loop_exposure.ail main: voyageOk check). Done, but see N1.
(b) beams labelled `beam:P1#1/P2#2/P1#3`; test and oracle updated. Done.
(c) new test "EX-9 voyage times" asserts a1..heard3, beam tOn/tOff, labels; oracle mirrors it. Done. Mutation idx+1 -> idx: KILLED by that test.

## Mutations (mine, on the X3 production diff; all restored and cmp-verified)
| # | Mutation | Check | Result |
|---|---|---|---|
| M1 | cellListenersOf radius `maxR` -> `maxR-200` | seed 7 checks=1 + oracle | SURVIVED (output changed to 13 rows; EX-13 0 missing, oracle agrees) |
| M2 | spanInWindow lower bound `tvStartT()` -> 1000.0 | same | SURVIVED (output byte-identical: seed 7 has no span ending in [-164,1000]) |
| M3 | cmpEvalRow reversed (nearest last) | same | SURVIVED (JSON differs; oracle never checks order; spec §6 sort order unverified) |
| M4 | earthBeamSegmentsFrom `idx+1` -> `idx` (duplicate labels) | exposure_test strict VM | KILLED (new voyage-times test) |
Executor's T1 survived on seed 7 as well, so selection (radius, window, order) is effectively unverified by any shipped check on seed 7.

## Claim 6: is AC9 vacuous on seed 7?
Largely yes.
- EX-14 compares `meas.catalogued` spans against gate-derived spans. The catalogue tier is empty on seed 7 (and on seed 3), so the real reconciliation compares empty to empty and can only print 0/0/0. It has never run on real catalogue data in anything I observed.
- drop1 with an empty gate side takes the `[] =>` branch (loop_exposure.ail, `ex14Res`), which injects a synthetic `__drop1_control__` span into the expected list. That proves the arithmetic of reconcileEx14 and the exit path, not that the gate/catalogued sets agree on real data. It is honest as a control of the comparator, but the code comment and the claim "drop1 -> missing=1" should say it is synthetic; the executor did disclose it.
- EX-13: the three 59 ly balls contain no seed-7 listener, so `missing=0` is trivially true; M1 shows the cell shell can lose 200 ly of radius unnoticed. The ball check does not even assert non-empty ball contents.
- Smallest fix: make EX-13 print and assert `candidates_in_balls>0` (and EX-14 print `expected=N actual=N`) and fail "vacuous" when both are 0; and/or choose ball centres per seed at real cell listeners (e.g. nearest listener, then an offset), keeping the three fixed centres as well. Also add a mutation-style control for the cell shell (drop1-like control removing one cell listener from allLs before runEx13).
- Blocking? No for X3: the design fixed seed 7 and the three balls, the tool does what AC9 literally says, and the executor disclosed the gap. But the report must not call EX-13/14 "verified" for X3; treat as N1 to fix.

## Claim 7: --bytecode vs --strict-bytecode
Acceptable. §7 asks for strict, but std/fs builtins are evaluator-only (BC001) on v1.0.0; loop_chart_probe and loop_voices_check in this repo already use `--bytecode` for the same reason. The pure core (sim/exposure.ail, and the tool's pure functions) is exercised under strict in exposure_test. Recommend noting the deviation in the sprint doc and re-probing at the next AILANG bump. Non-blocking.

## Tool review (design §2, §6, R5)
- Selection: catalogue tier = gate star spans with t1>t0, t0<=10000, t1>-164, |pos|<=3000; cell tier = shell targets filtered the same way; ids `<starId>#k` and world id. Matches §2. Missing-from-gate catalogued hosts are added as `#missingK` listeners (good, per Q202).
- Sort: distance then id; deterministic; but untested (M3).
- JSON keys the oracle reads (seed, voyage.p1/p2.pos, tol_rad, a1..heard3, listeners[].id/spans/tv_*/radar_*/p_radar_*/beam/plans) all present; oracle now fails on missing keys (improvement; `tier` not read). Labeled values are strings `label@t` using `show(t)`; the oracle parses them.
- Determinism: no wall clock or host paths in outputs; confirmed by cmp.
- R5: new firewall control "loop_play importing loop_exposure" caught; tool sits in sim/tools, not imported by any client. OK.
- summary entry and Makefile targets are sensible; `loop-exposure` is not in ci-loop/make test, as designed.

## Findings
Non-blocking:
- N1 (loop_exposure.ail, main ~lines 640-690; ex14Res drop1 branch): EX-13/EX-14 vacuous on seed 7 (and seed 3): no catalogue-tier listeners, no listener inside any ball; drop1 uses a synthetic span. Add non-empty assertions/printed counts and a real-listener ball (or per-seed ball), so AC9 can fail for a real regression (M1 survived).
- N2 (tools/loop_exposure_ref.py run_dump): oracle checks per-row physics only; no check of listener set, tier, radius, window or order (M1-M3 survive). Add expectation of `listeners` sorted by (distLy,id), pos norm <=3000, spans in window.
- N3 (loop_exposure.ail main): voyageOk is checked, but exposure_test does not exercise the false path (cannot force the fallback); heard2/heard3 fallback expressions remain in exposure.ail:530-531 silently computing a value when voyageOk=false. Acceptable since the tool fails loudly, but a clients-of-scriptedVoyage caller can still ignore the flag.
- N4: --bytecode deviation should be recorded in the sprint doc and re-probed at the next bump.
No blocking findings.

## Score
Correctness and gates 30/35 (all gates reproduced); judge-note fixes 15/15; determinism/oracle 12/15; check non-vacuity 8/20 (N1, three of four mutations survive); R5/firewall/doc hygiene 13/15. Total 78.
