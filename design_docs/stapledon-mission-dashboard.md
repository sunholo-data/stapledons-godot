# Mission dashboard — Stapledon

Updated 2026-12-22 · iteration 207 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**The star finder's candidate count is wired to the game's data, on main ([#576](https://github.com/sunholo-data/stapledons-godot/pull/576)).** The player sees the same words. The nightly's display checks now recount the number themselves.
- One finding per frame is gone from all five test voyages. The display checks are still red on other labels (row 7ci).

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing the late-reply change in a dev build (#511).
- Main's nightly: 10 red checks at `16ef894a`, down from 15.
- Next: 7ci (the other unwired labels), 7bt (crew Assign asks for a second press; Mark sees it in a dev build), 7bs (commit dialog script error), 7bq (publish audio 0.6.2). Then LL-20 (alien temperament) and LL-22.
- Known bug, not fixed: Begin guided voyage is refused during the intro, and the intro is cancelled anyway (row 7ch).

## Waiting on Mark

- D-240, not blocking: charge AI pictures by size? Default: no change.
- #511: OK on a dev build.

## Operations

- Two-hour schedule. The record continues on draft #532. Its ledger must be compared with main's every iteration.
- Claude Opus controller, Gemini Neon implementation (one run), Sonnet judge. Metered use $0 of $5.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
