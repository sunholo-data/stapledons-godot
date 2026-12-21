# Evaluation: R3-LOOP-EXPOSURE-REPORT, X1 + X2a (iteration 202, head 244dfafd)

Evaluator: independent (Sonnet 5.5); generator: Gemini 4 Neon via agy + controller. Scope: X1 oracle, X2a pure core. AILANG v1.0.0 (runtime/bin/ailang).

## Score: 88/100 — PASS (70 needed)

| Category | Pts | Score | Justification |
|---|---|---|---|
| Tests pass | 20 | 19 | `loop_exposure_ref.py --check`: 13/13 rows ok. `ailang test --strict-bytecode exposure_test.ail`: 9/9; interpreter: 9/9 (same count). `ailang check exposure.ail`: no errors. `make python-guard`: ok (30 allowlisted). -1: tvEndT precision is not pinned (see findings). |
| Lint clean | 10 | 10 | check + effect check clean; pure funcs; no IO effects. |
| Acceptance criteria | 30 | 26 | AC4 (oracle, 13/13, allowlisted) and AC5 (EX-1..8, 15; both engines equal) met for the X1/X2a share. AC6 (not run by me: strict/parity make targets are controller's) UNMEASURED. -4: oracle/sim radarOnS mismatch (below) means the oracle does not yet agree with the sim to the 1e-6 X3 tolerance, and EX-9..11, EX-16 sim rows are X2b. |
| Code quality | 15 | 12 | Imports only the named package/game functions (`evidence.radarOnS/radarCrossingSnr/tvLookSnr/radarHintReachLy/radarCrossingChance/narrowbandThreshold`, `detect.leakReachLy`/receivers, `ladder.julianYearS/areciboRandomLitShare`). Pure; imports no truth/history/optical module. -3: duplicated logic: `radarCrossingRatePerYear` re-derives lambda (programmes*share/onS*yr) beside `evidence.radarCrossingChance`; `leakageFirstHeard` duplicates `tvEval`/`radarEval` bodies instead of calling them (drift risk when X2b adds the optical arm); `radarLitSeconds` repeats the overlap clipping of `scanOverlaps`. |
| Documentation | 15 | 14 | Every Design value is a named DESIGN function with source; header states conventions; oracle documented. |
| Design fidelity | 10 | 7 | §4.1 rule implemented as stated (t_req = t_look(10/S)^2, overlap >= t_req, whole crossing for radar, completion o1+t_req, spans normalised, horizon clip). -3: oracle hardcodes 217.6, design's EX-8 values are also derived from 217.6, but the sim uses the real `radarOnS()` (see below). |
| Conditional | n/a | n/a | not triggered (no compiler paths touched). |

## Blockers
None.

## Hand-computed values (independent python, not the oracle)
- EX-3: t_req = 30 d * (10/23.648)^2 = 5.3645 d (design 5.3645; test asserts 5.3645 at 1e-3). Completion -163 + 463491 s / 31557600 = -162.985313 (design/test equal).
- EX-4: array t_req = 30*(10/43.014)^2 = 1.62144 d (design 1.6215); -154 + 140093/yr = -153.995561 (equal).
- EX-15: t_req 25.943 d > 1 d, so never; matches.
- EX-8: share = (100*3600/yr)*(1e6/2e13) = 5.7039e-10; lambda = share/217.6*yr = 8.27206e-5 /yr (design 8.2721e-5); P = 1-exp(-0.827206) = 0.562731 (design 0.56273). With the real radarOnS 217.581283: lambda 8.27277e-5, P 0.562762.
- Expected test values are copied from the design table, not from sim output; tolerances equal the design's (1e-4 rel, 1e-6 y, 1e-9 y). Tolerances cannot admit a wrong formula for the rows mutated below (M1, M2, M3 all red).

## Known issue: RADAR_ON_S = 217.6 (oracle) vs ladder 217.581283 (sim)
Confirmed. Effects: lambda differs 6.7e-5 relative, P by 3.1e-5 absolute (5.5e-5 relative), litSeconds by 0.019 s per crossing, reaches ~2e-5 relative. S_full scales sqrt(onS) but t_req = onS*(10/S)^2 is invariant, so t_req and heard-years agree to <1e-9 y. The sim's tests pass at the design's 1e-4 tolerance, so this is not an X1/X2a test failure. But the X3 `--dump` tolerance of 1e-6 on probabilities WILL fail on every radar probability (3e-5 > 1e-6). It is an X1 fidelity defect that will block X3 unless fixed: set the oracle to 217.581283... (ladder.typicalRadarOnS value) or have X3 pass radarOnS in the dump, and correct the design's EX-8 print (8.2728e-5, 0.56276 vs 8.2721e-5, 0.56273; both fit the 1e-4 tolerance). Rated non-blocking now, must-fix before X3.

## Oracle independence
`tools/loop_exposure_ref.py` imports only json, math, sys; no subprocess, no AILANG. Radiometer, photon, Planck and geometry are its own arithmetic. It mirrors the design (rows, §4.1, whole-crossing radar). It also covers EX-9..11 and EX-16 (X2b rows) already.

## Mutation drills (all restored byte-identical via cp from .godot/tmp/judge/, verified with cmp)
| # | Mutation | Command | Result | Restore |
|---|---|---|---|---|
| M1 (X2a) | requiredIntegrationS: `tLookS*ratio*ratio` -> `tLookS*ratio` | `ailang test --strict-bytecode exposure_test.ail` | RED: 6 failed (EX-3,4,5,6,7,15), 3 passed | cmp ok |
| M2 (X2a) | radarLitSeconds drop `- onS` | same | RED: EX-8 fails, 8 pass | cmp ok |
| M3 (X2a) | radarEval `minOv = maxf(tReq, radarOnS())` -> `tReq` | same | RED: EX-6 fails (short-overlap case), 8 pass | cmp ok |
| M4 (X1) | oracle RADAR_START_T -139 -> -138 | `loop_exposure_ref.py --check` | RED: 11/13 (EX-6, EX-7) | cmp ok |
| M5 (X1) | oracle TV_END_T -90 -> -100 | `--check` | RED: 12/13 (EX-5) | cmp ok |
| M6 (survivor) | oracle TV_END_T -90 -> -80 | `--check` | GREEN 13/13 | cmp ok |
| M7 (survivor) | sim `tvEndT` -90 -> -91 | strict test | GREEN 9/9 | cmp ok |
`git status --porcelain` shows only the evaluation file (and untracked `.godot/tmp/judge/`, `runtime/`).

## Non-blocking findings
1. Weak pin on the TV shell end: M6 and M7 survive because EX-5's two cases (tech from -50 / -85 at 10 ly) are insensitive to tvEndT in [-91, -80]. The design table drives this, but a boundary case (tech from just inside the arrival window end) would pin it. Suggest an extra test and oracle row.
2. Duplicate logic noted above (leakageFirstHeard vs tvEval/radarEval; lambda re-derivation). Refactor before X2b adds the optical arm.
3. No test exercises `normalizeSpans` merging (overlapping/touching spans) or `leakageFirstHeard` dispatch directly; only through single-span listeners.
4. `tvFullSnr`/`radarFullSnr` return 0 for distance <= 0 (a listener at Sol is silently Never); document or test.
5. Determinism: all functions pure; two engines gave identical counts; no hidden state. Strict-VM clean for the exposure module itself (test run strict). `make strict`/parity not run (controller's).
