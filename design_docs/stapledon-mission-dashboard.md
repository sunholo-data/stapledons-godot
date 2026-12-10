# Mission dashboard — Stapledon
Updated 2026-12-10, iteration 161. **The three course-correction mutations iteration 160's judge left alive now fail a named test each (R2-2c C3a, draft PR #532 `1ef2922d`, judge Sonnet 90 PASS).** Only `sim/stay_test.ail` changed. The bridge half (C3b) was held because your Wave-10 swarm had `sim/protocol.ail` and `bridge/sim_bridge.gd` in flight. Wave-10 then merged as #536 (`a9f7b70c`) and took protocol 2.21 for `civic`, the minor #532 uses for the crew's work. Next fire moves #532 to 2.22.

Your calls, first:
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction (merge rule 4). After the 2.22 renumber it will need a fresh build.
- **D-186**: Wave-9's crew decision cards act on one press of Assign; `no-twitch-test` (NT3, D-56) is red for it (row 7bt). A: the loop adds a confirm (recommended). B: the Wave-9 owner fixes it (default). C: relax NT3.
- **D-185**: OQ1 decay from each system's last pass (A, recommended) or from the voyage's first day (B, default, built); OQ2 send the course penalty now (C, built) or hold it (D).
- **D-183, D-184** (nightly reds in attended files), **D-181, D-182** (rows 7bn, 7bo) and **D-180** (a one-line confirm): unchanged.

**What changed since iteration 160:**
- PR #532: C3a `1ef2922d` (3 tests: `correctionRetryWorldCore`, `correctionNotWhileMoving`, `correctionHiddenBelow21`); fast tier green.
- Main moved to `a9f7b70c` (Wave-10 #536: windows, icon dock, star chart, Nano Banana 3, Gaia DR4/Roman, 3D Kerr/exoplanets, protocol 2.21 `civic`, Spire endgame). Fast tier green. #532 now conflicts in 6 files.
- The judge's new survivors (G, I, J, N: weak spots in the new tests, no behaviour at stake) go into C3b.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK; #511 `4d87f9c5`, 0 comments); clause 5 ongoing.
Next: merge main into #532 and renumber the work section, stays and correction to 2.22 (`civicMinor() + 1`), re-record `stay_at_stop`; then C3b (bridge resubmission at `dtau = 0`, `make sim-bridge`, the `course_correction` replay).
Current: main is `a9f7b70c`, plus PR #532 (draft, `1ef2922d` + record). #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; 10 red on `0de28f09`. Tonight's run is the first on Wave-10.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: executor codex `gpt-6.2-sol` (109k tok); judge Sonnet (Agent tool, 66k tok) 90 PASS. Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched by the loop (`main`, clean). Side clones `../stapledons-godot-iter158` (build and record, at the pushed branch), `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter160-judge` (judge, detached at `1ef2922d`).
Full history: stapledon-mission-log.md, entry 161.
