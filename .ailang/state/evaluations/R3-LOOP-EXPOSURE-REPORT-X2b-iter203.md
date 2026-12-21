# Evaluation: R3-LOOP-EXPOSURE-REPORT X0-pin + X2b, iteration 203 (dcfeab6a, 5d7fec1a)
Score: 86/100. Verdict: PASS. Blocking findings: none.

| Category | Pts | Score |
|---|---|---|
| Tests pass | 20 | 19 |
| Lint | 10 | 9 |
| Acceptance criteria | 30 | 25 |
| Code quality | 15 | 12 |
| Documentation | 15 | 13 |
| Design fidelity | 10 | 8 |

## Recomputed values (python3 -I .godot/tmp/judge/recompute.py)
Taken from the design: 1 um, R=140, 10 m aperture, throughput 0.04, 192 px x 3e-5 dark, S/N threshold 10, 30 d look, 1 GW / 1 MW / 2.5e5 W, diffraction gain 4*pi*A/lambda^2, Sun 5772 K / 6.957e8 m disc, source distances (EX-9 Sol->listener 100 ly; EX-11 140 ly with Sol background at 100 ly; EX-16 3000 ly with Sol background at 2960 ly).
- EX-9: N_sig 1.3878e6, background 2.0604e6, S_full 1.2032e6, t_req 1.79e-4 s. Match.
- EX-11: N_sig 708.04, S_full 794.02, t_req 411.13 s. Match.
- EX-16: N_sig 0.38549, background 2351.6, S_full 12.797, t_req 18.319 d. Match.
Heard times: only light time plus t_req, which the code tests at 1e-9 / 1e-6 tolerances. I did not recompute them separately beyond t_req.

## Tests
- strict-bytecode exposure_test.ail: Passed 13, Failed 0. Interpreter: Passed 13, Failed 0. Same count.
- python3 -I tools/loop_exposure_ref.py --check: "loop-exposure-ref: 13/13 rows ok".
- Pin: sim/ailang.toml has "sunholo/observe" = "0.12.0"; the lock has version 0.12.0 with a new content_hash.

## Code vs design
Good: Earth's beam is Ray(port) from Sol; plans are Ray(Sol - A) from A (moved origin via sub(lPos, e.source)); segment times come from beamFrom/aimAt; the plan window is tOn..tOn+30 d; plans sent from home are skipped (atHome); legT = 1.1 x distance; the file imports no truth or history; X2a helpers (firstHeardInOverlaps, distanceLy, exposureThresholdSnr) are reused; DESIGN values are named with their source tags.
Non-blocking:
1. scriptedVoyageWithTol heard2/heard3 use a silent fallback arm (`_ => c2 + distanceLy(sol,p1Pos)`) when the message list shape is wrong. It would hide a bad link instead of failing. Prefer a hard failure or NaN-free assertion in tests.
2. The `|| tReq > lookS` test in opticalEval is redundant with `sFull < threshold` (t_req > t_look iff S_full < 10), so the 30-day cap is not independently guarded.
3. Duplicate labels "beam:P1" for plan 1 and plan 3 (both to P1) make the label ambiguous in later reporting.
4. EX-9 asserts only length(voy.beams)==3 and plans==2, not the beam segment timing or targets.
5. EX-10's Airy case checks a hit at 1.1e-7 rad only with the Airy tolerance; fine.
6. The dark term is unguarded by any test (see M5).

## Mutation drills (sim/exposure.ail, strict-VM exposure_test.ail, restored and cmp-verified)
| # | Mutation | Result |
|---|---|---|
| M1 | drop `|| tReq > lookS` | SURVIVED (equivalent mutant, see finding 2) |
| M2 | background at source distance instead of Sol distance | KILLED (2 fail) |
| M3 | tOn instead of tOn + dSrc | KILLED (3 fail) |
| M4 | plan tOff = horizon (drop 30-day clip) | KILLED (1 fail) |
| M5 | drop dark term (0.0) | SURVIVED: dark 5.76e-3 against background 2351.6 in EX-16 is 2.4e-6 relative, under the 0.001 tolerance |
| M6 | include plans sent from home | KILLED |
| M7 | legT factor 1.0 | KILLED |
| M8 | plan ray sign flipped (Sol->A instead of A->Sol) | KILLED (2 fail) |
| M9 | Earth beam Isotropic | KILLED |
| M10 | plan power 1e5 W | KILLED |
| M11 | `sFull<thr || tReq>look` -> `tReq>look` | SURVIVED (equivalent, as M1) |
| M12 | tvEndT -91 | KILLED (EX-5) |
| M13 | tvEndT -80 | KILLED (EX-5) |
Oracle: TV_END_T -91 killed (EX-5 -80.5 never), -80 killed (EX-5 -79.9 heard), RADAR_ON_S back to 217.6 SURVIVED (13/13; the EX-6 tolerance does not resolve 0.019 s).
Genuine survivors: M5 only (M1 and M11 are equivalent); one oracle survivor.

## Iteration-202 fixes
- tvEndT at -91 and -80 now go red in both sim test and oracle: confirmed (M12, M13, oracle drills).
- RADAR_ON_S now 217.5812831406462; oracle stays 13/13: confirmed. It is not observable by the checks, so it is correct but untested.

## Deductions
-1 tests (dark term unguarded), -1 lint (silent fallback arms), -5 AC (AC6 mutation resistance incomplete: dark term and 30-day cap are not independently exercised; EX-9 beam segments are checked by count only), -3 code quality (fallback arm, redundant check, duplicate labels), -2 documentation (the redundancy is not noted), -2 fidelity (silent fallback instead of failing). 
