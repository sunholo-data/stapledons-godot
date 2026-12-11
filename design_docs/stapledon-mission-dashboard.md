# Mission dashboard — Stapledon
Updated 2026-12-11, iteration 164. **R2-2c C3b is built on PR #532: when the sim says a course-correction tick would run past the one-year headroom, the bridge resends that tick once at zero time and records only the line that took effect (`4f7321a8` + `ed996a1b`, judge Sonnet 86 PASS).** #532 also merged main through Wave-14 (`9c703a2f`, no conflicts). Nothing visible changed this fire.

Your calls, first:
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction (merge rule 4). It now includes Waves 10–14.
- **D-187** (Wave-10's image-model rename and New Game's escape prologue left five nightly targets red), **D-186** (crew cards on one press), **D-185** (R2-2b OQ1/OQ2), **D-183, D-184**, **D-181, D-182** and **D-180**: unchanged.

**What changed since iteration 163:**
- `bridge/sim_bridge.gd`: a valid `correction_headroom` retry (minor ≥ 22, prior tick, empty state, nonzero first `dtau`) is resent once at `dtau = 0` in the same 2 s window, and anything else fails closed. Relay, `sent_log` and `stepped` each fire once. The record holds each tick line until its reply.
- Tests in `make sim-bridge` (110 → 129, 0 failures): `test_correction_retry` (17 assertions), `test_pipelined_late_drain` and `test_record_unanswered_input`.
- Review catch: the executor's first version timed a pipelined heartbeat's reply from send instead of from drain, so a drain more than 2 s later would have killed the sim. Measured red, fixed, and now guarded.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: C3c on #532: the `course_correction` replay at 2.22 (record arm64, seed x86_64) and the judge-161 survivors G, I, J and N as sim tests.
Current: main `67a47583` (Wave-14 #541 on #540); PR #532 draft at `ed996a1b` + record. #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 16 red on `ea98e78c` (last run). Tonight's run is the first on `67a47583` and should drop `sim` (15 left, each with a row and an ask).
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: as configured (over ration: openrouter, google). Executor codex `gpt-6.2-sol` (129.6k tok); judge Sonnet (Agent tool, 63.6k tok). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched by the loop (`main`, clean). Side clones: `../stapledons-godot-iter158` (record, at the pushed branch), `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter160-judge` (judge for iterations 162 and 164, detached at `4f7321a8`).
Full history: stapledon-mission-log.md, entry 164.
