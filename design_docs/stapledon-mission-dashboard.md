# Mission dashboard — Stapledon

Updated 2026-12-21 · iteration 202 · [bookkeeping #547](https://github.com/sunholo-data/stapledons-godot/issues/547)

**LL-19 exposure report in progress on draft [#573](https://github.com/sunholo-data/stapledons-godot/pull/573).** The report covers which listening worlds could have heard Earth’s TV and radar, and when. 2 of 6 milestones are built: an independent Python check (X1) and the game’s radio leakage rules (X2a). Independent review passed 88/100.
- A listener counts as hearing Earth only after it has listened long enough to reach a signal-to-noise of 10, not the moment the signal arrives.
- No visual or audible change. Nothing merged this iteration.

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing O3 in a combined dev build (#511), then the quiet-rig measurement. No new decision.
- LL-19 next: publish `sunholo/observe` 0.12.0 (X0), then optical beams and the ship’s own plans (X2b). Two review findings come first: pin the TV signal’s end date in a test, and give the Python check the package’s exact radar dwell time.
- Then LL-20 (alien temperament) and LL-22 (saving Earth). LL-21 M3a waits on attended Tern round 2 (#570).
- Main nightly #392 still fails on 15 targets.

## Operations

- Two-hour schedule. The record continues on draft #532.
- Claude Opus controller and designer, Kimi planner, Gemini Neon implementation, Sonnet judge. Codex Astra was over its daily ration.
- Metered use about $0.63 of $5 (design review). Google subscription for the implementation.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
