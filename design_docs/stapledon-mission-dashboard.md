# Mission dashboard — Stapledon

Updated 2026-12-22 · iteration 208 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**The opening's directive line and the Star Chart's journey figures are wired to the game's data, on main ([#577](https://github.com/sunholo-data/stapledons-godot/pull/577)).** The player sees the same words. The display check on the guided crossing is clean; the one on the crew voyage waits on one question (D-241).

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing the late-reply change in a dev build (#511).
- Main's nightly: 10 red checks at `cf9523eb`; #577 should clear one, and D-241 can clear two more.
- Next: 7cj (the dispatch ticker's counts and the last unwired labels), 7bt (crew Assign asks for a second press; Mark sees it in a dev build), 7bs (commit dialog script error), 7bq (publish audio 0.6.2). Then LL-20 (alien temperament) and LL-22.
- Known bug, not fixed: Begin guided voyage is refused during the intro, and the intro is cancelled anyway (row 7ch).

## Waiting on Mark

- D-241, new: must the opening escape show the gas readout while the ship is parked? Recommended: no. Default: two or more nightly checks stay red.
- D-240, not blocking: charge AI pictures by size? Default: no change.
- #511: OK on a dev build.

## Operations

- Two-hour schedule. The record continues on draft #532. Its ledger must be compared with main's every iteration.
- Claude Opus controller, Gemini Neon implementation (two runs), Sonnet judge. Metered use $0 of $5.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
