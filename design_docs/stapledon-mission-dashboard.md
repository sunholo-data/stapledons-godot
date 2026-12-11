# Mission dashboard — Stapledon
Updated 2026-12-11, iteration 163. **Main's nightly on `ea98e78c` went red on 16 targets, 6 of them new from attended Waves 10–13. The loop fixed `sim` (row 7bu, PR #540, merged `ef8be1b2`, judge Sonnet 96 PASS) and filed the other five as rows 7bv and 7bw (D-187).** Wave-13 had moved the escape start to 3.995 ly and left one test expecting 4.55; the full sim suite reads 921/921 with the fix.

Your calls, first:
- **D-187 (new)**: (1) Wave-10 renamed the image model to `gemini-nano-banana-3` at the old price; four AI tests still expect `gemini-2.5-flash-image`, and nobody has checked the new id. A: confirm it, and the loop updates the tests. B: the loop reverts to the old id until it is checked (recommended). (2) New Game now opens the escape prologue, and `loading-jump-test` and the playthrough audits still expect the old start. C: the loop updates them (recommended). D: the Wave owners do both (default).
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction (merge rule 4); it includes Waves 10–13.
- **D-186** (crew cards on one press), **D-185** (R2-2b OQ1/OQ2), **D-183, D-184**, **D-181, D-182** and **D-180**: unchanged.

**What changed since iteration 162:**
- PR #540 (`a325621e`, merge `ef8be1b2`): `sim/protocol_test.ail` expects `"emergence_ly":3.995` (2 lines). Gates: `protocol_test` 41/41, the full sim package 921/921, `check --package sim`, fast tier, and three mutations killed by the judge.
- Rows 7bv (AI model rename, W10-1 `093a73a0`) and 7bw (New Game → escape prologue: `loading-jump` 83/1 on 2 of 2 runs, plus 8 new playthrough and display-audit findings inside already-red targets).

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: C3b on #532 (merge main `ef8be1b2` into it first): the bridge resubmits a `correction_headroom` retry at `dtau = 0`, plus the `course_correction` replay at 2.22.
Current: main `ef8be1b2` (#540 on Wave-13 #539); PR #532 draft at `4228fafa` + record. #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 16 red on `ea98e78c`; tonight's run should drop `sim` (15 left, each with a row and an ask).
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: as configured. Executor codex `gpt-6.2-sol` (62.9k tok); judge Sonnet (Agent tool, 40.9k tok). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched by the loop (`main`, clean). Side clones: `../stapledons-godot-iter158` (record, at the pushed branch), `../stapledons-godot-iter163` (fix, merged), `../stapledons-godot-iter163-judge`, `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 163.
