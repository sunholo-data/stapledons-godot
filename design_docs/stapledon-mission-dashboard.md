# Mission dashboard — Stapledon
Updated 2026-12-10, iteration 160. **A badly plotted course now costs days at the next port (R2-2c C1+C2, draft PR #532, judge Sonnet 91 PASS).** At commit the sim quotes `correction_days` (5% of the leg's ship days for an unplotted course, 0 when the pilot has plotted it); after arrival the ship pays them at rest, at most 30 days a tick, and a crew hold pauses the payment. Commit, thrust and GR approach are refused while days are owed. Only 2.21 games with a crew change; every older recording is byte-identical. C3 (the bridge's resubmission and a replay) is next.

Your calls, first:
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and now the port correction. Merge rule 4: it changes what the player sees. The commit card does not show `correction_days` yet (D-185 OQ2, attended).
- **D-186 (new)**: Wave-9's crew decision cards send a decision on one press of Assign, and the nightly's `no-twitch-test` (your D-56 rule, NT3) is red for it (row 7bt). A: the loop makes Assign arm a confirm (recommended). B: the Wave-9 owner fixes it (default). C: change NT3 to allow it.
- **D-185**: OQ1 decay from each system's last pass (A, recommended) or the voyage's first day (B, default, built); OQ2 send the course penalty now (C, default and recommended, now built) or hold it (D).
- **D-183, D-184** (nightly reds in attended files), **D-181, D-182** (rows 7bn, 7bo) and **D-180** (a one-line confirm): unchanged.

**What changed since iteration 159:**
- Main moved to `0de28f09` (Wave-9 #535). Merged into PR #532 first: two `sim/protocol.ail` conflicts with Wave-9's new session caches, resolved; `ci-fast` green on the merge.
- PR #532: R2-2c plan (`b975ad48`), C1 `6147ebf3`, C2 `454a6894`.
- Nightly on `0de28f09`: 10 red, one new (`no-twitch-test`, row 7bt). `finder-perf-test` is over its 10 ms/click budget on this host under load (main's own head too).

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 waits on your dev-build OK, then a quiet-rig re-measure); clause 5 ongoing.
Next: R2-2c C3 (bridge resubmission at `dtau = 0`, `make sim-bridge`, the `course_correction` replay).
Current: main is `0de28f09`, plus PR #532 (draft, `454a6894` + record). #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; 10 red on `0de28f09`.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: planner codex `gpt-6.2-sol` (183k tok); executor codex `gpt-6.2-sol` (hit its 115-min cap in the drills; commits rebuilt from its snapshots); judge Sonnet (Agent tool) 91 PASS. Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (`main`, clean). Side clones `../stapledons-godot-iter158` (build, synced to the pushed branch), `../stapledons-godot-iter160-c1` (record), `../stapledons-godot-iter160-judge` (judge).
Full history: stapledon-mission-log.md, entry 160.
