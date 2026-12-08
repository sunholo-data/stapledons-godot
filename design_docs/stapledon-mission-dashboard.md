# Mission dashboard — Stapledon
Updated 2026-12-08, iteration 155. **Wave-4 (#526) fixed half of the nightly red and brought one new problem that may affect players: with the 100 pc star registry present, committing a course at the helm fails in tests.** The loop built nothing (D-168 C).

Your calls, first:
- **D-182** (new): with Wave-4's 100 pc star registry (`reach_100pc.bin`) present, committing a course at the helm fails in tests: `comms-station-test` 39/3 with it, 42/0 without (3 runs each way, reproduced by the judge), and `slice-a-test` fails 4 plan-by-id checks. `make test` downloads the registry, so the nightly should stay red on `ui` from tonight. The cause is not found yet. A: the loop diagnoses and fixes it next fire. B (default): your attended session fixes it. Recommended: A, and look at it before the next dev build either way.
- **D-181** (open, now smaller): Wave-4 fixed the commit-dialog half (`make ui` galaxy map 205/0). The finder's "138 of 138 candidates" (`ui/finder_overlay.gd:229`) is unchanged.
- **D-180** (open): O3 (#511) is ready for you to try in the next combined dev build, and it merges on your OK. **Also say if you want row 7bm.**
- **The loop has no product row of its own.** Name the next loop-suitable row if you want it working rather than idling.

**What changed since iteration 154:**
- Wave-4 #526 merged as `dc2c9036` (pins `sunholo/relativity` 0.14.0, `sunholo/observe` 0.2.1). Fast tier green.
- Row 7bn: the `ui` half is fixed; the finder half still waits on the nightly's display audits.
- New row 7bo: plan-by-id commits fail when the registry is present. Judge: Sonnet 78 PASS; its one blocking finding (the loop had wrongly said the nightly lacks the registry) is applied.

R1: clauses 1–3 MET; clause 4 UNMET (AC12); clause 5 ongoing.
Next: on D-182 A the loop builds 7bo; otherwise record-only until a ruling. O3 goes into the next combined dev build, then AC12 is re-measured on a quiet rig.
Current: main is `dc2c9036`, plus this fire's record PR. #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; last red on 7 targets (row 7bn) on `195d2b85`; none yet on `dc2c9036`.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v0.56.1, Godot 4.7.2, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: judge Sonnet (Agent tool) only, 78 PASS; no designer, planner or executor. Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (`main`, clean, behind origin). Record clone `../stapledons-godot-iter155`. No other side clones.
Full history: stapledon-mission-log.md, entry 155.
