# Controller verification of row 7bl at dc80e02e (iteration 146)

Run outside the executor's sandbox by the mission controller on 2026-12-04.

| File | What it is |
|---|---|
| `ac2.out` | AC2 paired 16-worker qualification, head `dc80e02e` vs base `22986075`: `set=1 counted=8/8 head_attempts=8/8 head_tolerated=2 base_red=2 base_counted=8/8 base_residual_red=1`, `workers_left=0`, rc 0, start loads 11.3-37 |
| `ac2-runs/` | Every run's make output; logs for the two red base runs (1-2, 1-5) and the two head runs with a tolerated, recovered overrun (1-5: 50,979 us; 1-8: 55,758 us) |
| `ac3-blocking.out`, `ac3-blocking/` | AC3 loaded batch: DR10 rc=2 at load 22.84, DR11 rc=2 at load 25.58, both with the timing FAILs; `workers_left=0`; `bridge/sim_bridge.gd` restored (sha256 `f331c576...`) |
| `watchdog-controls.out` | The plan's watchdog transcript controls, rc 0 |
| `drill-matrix.out`, `drill-summaries.txt` | The 37-drill matrix on `dc80e02e`, each at its expected rc and restored byte-identically. The quiet-regime drills (DR8, DR12, DR13, DR14, DR18, DR18b, DR19) were INCONCLUSIVE on their load < 8 setup check: the ambient load from other rig jobs was 7-35 all evening. Each was still red |
| `load-ctl.diff`, `load.sh.txt` | **Plan defect:** under macOS `/bin/bash` 3.2, `source <(sed ...)` on load.sh line 60 defines nothing, so the plan's load.sh exits 1 with no output. The controller ran `load-ctl.sh`, which differs by that one line (`eval "$(sed ...)"`). The scripts also need a real `rg` binary on PATH (the agent shell's `rg` is a function that subprocesses cannot see) |

Gates on `dc80e02e` (load 25-29): late-reply-test 12/0, script-gate-lint ok, uid-guard ok (496), python-guard ok
(25), sim-bridge 110/0, sim-pipeline-test 8/0. GitHub fast tier (`make ci-fast`) run 47393037849 success.
Judge: Sonnet 87/100 PASS, 0 blocking (`.ailang/state/evaluations/eval_R1-7BL-LATE-REPLY-RESIDUALS_round_1_sonnet.json`).
