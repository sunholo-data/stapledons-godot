# Mission dashboard — Stapledon

Updated 2026-12-21 · iteration 205 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**LL-19 exposure report: finished and merged into the play branch ([#573](https://github.com/sunholo-data/stapledons-godot/pull/573)).** It answers one question: which listening worlds could have heard Earth and the ship, and when?
- The answer, over 12 seeds and 3,510 listening worlds within 3,000 light years: only Earth's planetary radar ever reaches anyone. It reaches 33 worlds with a modest dish, and nearly all of them with a huge array given 10,000 years. Nobody hears TV, Earth's laser to the ship, or the plans the ship sends home.
- The table and the exact wording are in the design doc's Finding section. Numbers only, no ruling.
- This iteration made the report's two built-in checks able to fail. Each one now refuses to pass when there is nothing to check. Both are proven by planting faults and watching them go red. An independent review passed it at 91/100.
- No visual or audible change. Merged by the D-211 rule (green CI, play gates, independent judge).

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing O3 in a combined dev build (#511), then the quiet-rig measurement. No new decision.
- Next: LL-20 (alien temperament), which can now use these numbers. Then LL-22 (saving Earth). LL-21 M3a waits on attended Tern round 2 (#570).
- Main's nightly is still red on 15 targets (#392). Those rows wait on your open asks D-186, D-187 and D-199.

## Operations

- Two-hour schedule. The record continues on draft #532.
- Claude Opus controller, Gemini Neon implementation (one run, 16 min), Sonnet judge (one run). No designer or planner needed.
- Metered use $0 of $5. Google subscription for the implementation, at 61% of the weekly allowance.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
