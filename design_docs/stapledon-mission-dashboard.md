# Mission dashboard — Stapledon

Updated 2026-12-21 · iteration 204 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**LL-19 exposure report: 5 of 6 milestones built on draft [#573](https://github.com/sunholo-data/stapledons-godot/pull/573).** The report covers which listening worlds could have heard Earth and the ship, and when.
- New this iteration: the report tool itself. `make loop-exposure` writes one table per seed, listing every world within 3,000 light years that is technological during the report window, and the year each of Earth's emissions reaches it. An independent review passed it at 78/100.
- First numbers (12 seeds, 3,510 listening worlds): planetary radar is the only signal anyone could catch. Nobody hears TV, Earth's laser to the ship, or the plans the ship sends home. The full finding comes with the last milestone.
- The review found two built-in checks that prove nothing on seed 7, because seed 7 has nothing for them to check. Fixing that comes first in the last milestone.
- No visual or audible change. Nothing merged this iteration.

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing O3 in a combined dev build (#511), then the quiet-rig measurement. No new decision.
- LL-19 next: X4. First the review's fixes, then the controller's 12-seed run and the written finding.
- Then LL-20 (alien temperament, which needs these numbers) and LL-22 (saving Earth). LL-21 M3a waits on attended Tern round 2 (#570).

## Operations

- Two-hour schedule. The record continues on draft #532.
- Claude Opus controller, Gemini Neon implementation (one run, 21 min), Sonnet judge (one run). No designer or planner needed; the plan is from iteration 202.
- Metered use $0 of $5. Google subscription for the implementation, at 60% of the weekly allowance.
- Reported to AILANG: file reads and writes don't run on the strict VM yet, so the report tool uses the ordinary VM.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
