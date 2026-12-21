# Mission dashboard — Stapledon

Updated 2026-12-22 · iteration 206 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**D-229 is on main ([#575](https://github.com/sunholo-data/stapledons-godot/pull/575)): five of the nightly's 15 red checks are fixed.** Tests only; the game itself did not change.
- Four AI checks expected an old picture-model name. One loading check expected the ship at rest, but New game now opens in the escape from the black hole.
- Two playthrough checks now play to the end. They still fail afterwards, because some numbers on screen are not wired to the game's data (rows 7bn and 7ci).

**The loop had missed eleven of Mark's answers from 19 December.** It was reading an old copy of the decision list. They are now copied in, and four of them unblock work.

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing the late-reply change in a dev build (#511).
- Next: 7bn (the star finder's count), 7bt (crew Assign asks for a second press; Mark sees it in a dev build), 7bs (commit dialog script error), 7bq (publish audio 0.6.2). Then LL-20 (alien temperament) and LL-22.
- Bug found, not fixed: Begin guided voyage is refused during the intro, and the intro is cancelled anyway (row 7ch).

## Waiting on Mark

- D-240, not blocking: charge AI pictures by size? Default: no change.
- #511: OK on a dev build.

## Operations

- Two-hour schedule. The record continues on draft #532. Its ledger must be compared with main's every iteration.
- Claude Opus controller, Gemini Neon implementation (one run, 8 min), Sonnet judge (two rounds). Metered use $0 of $5.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
