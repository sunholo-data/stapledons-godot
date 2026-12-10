# Mission dashboard — Stapledon
Updated 2026-12-10, iteration 162. **PR #532 now carries main through Wave-13, and the crew's work section moved from protocol 2.21 to 2.22 (R2-2c C3-R, merge `1f05e5fe` + `4228fafa`, judge MiniMax M3 95 PASS).** Wave-10 took 2.21 for `civic`, so a 2.22 session now gets civic and the crew's work, and a 2.21 session behaves as it does on main. The fast tier is green on `4228fafa`.

Your calls, first:
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction (merge rule 4). It now includes Wave-10 to Wave-13, so an earlier build of #532 is out of date.
- **D-186**: Wave-9's crew decision cards act on one press of Assign; `no-twitch-test` (NT3, D-56) is red for it (row 7bt). A: the loop adds a confirm (recommended). B: the Wave-9 owner fixes it (default). C: relax NT3.
- **D-185**: OQ1 decay from each system's last pass (A, recommended) or from the voyage's first day (B, default, built); OQ2 send the course penalty now (C, built) or hold it (D).
- **D-183, D-184** (nightly reds in attended files), **D-181, D-182** (rows 7bn, 7bo) and **D-180** (a one-line confirm): unchanged.

**What changed since iteration 161:**
- PR #532: `1f05e5fe` merges main `3b6c5288` (Wave-10/11/12) and resolves 6 conflicted files. `workMinor() = civicMinor() + 1`, so hello caps at 22, and the bridge has `WORK_MINOR = SESSION_MINOR = 22` and `CIVIC_MINOR = 21`. `stay_at_stop` is re-recorded with 22 hellos, and no other golden moved. `4228fafa` merges Wave-13 (`ea98e78c`) with no conflicts.
- The test `correctionHiddenBelow21` is now `correctionHiddenBelow22`. A no-crew 2.22 session's arrival reply now carries `civic`, so its byte pin was refreshed. The structured checks for no correction are unchanged.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK; #511 `4d87f9c5`, 0 comments); clause 5 ongoing.
Next: C3b. The bridge resubmits a `correction_headroom` retry at `dtau = 0` and records it once (`make sim-bridge`), plus the `course_correction` replay at 2.22. The iteration-161 judge's survivors G, I, J and N become tests.
Current: main `ea98e78c` (Wave-13 #539); PR #532 draft at `4228fafa` + record. #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 10 red on `0de28f09`. `rig/full` on `ea98e78c` started 21:30Z this evening (the first run with Wave-10 to Wave-13).
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: codex is over its daily ration. Executor was Sonnet 5.5 (claude CLI recipe, 33.6k output tok); judge was MiniMax M3 (pi/OpenRouter, rerouted because generator ≠ judge, $0.57). Metered $0.57 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched by the loop (`main`, clean). Side clones: `../stapledons-godot-iter158` (build and record, at the pushed branch), `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter160-judge` (judge, detached at `4228fafa`).
Full history: stapledon-mission-log.md, entry 162.
