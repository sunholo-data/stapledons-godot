# Mission dashboard — Stapledon

Updated 2026-12-22 · iteration 210 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**Assign at the Crew console now asks for a confirm, as Mark ruled ([#582](https://github.com/sunholo-data/stapledons-godot/pull/582)). It is built and reviewed but not merged:** the player sees it, so it waits on D-244.

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing the late-reply change in a dev build (#511).
- Main's nightly: 10 red checks at `cf9523eb`, which has #576 but not #577 or #579. Five display checks wait on D-241. `no-twitch-test` stays red after #582, because its setup now plays the opening escape (row 7cm).
- Next: 7bs (commit dialog script error), 7cm (no-twitch setup), 7bq (publish audio 0.6.2). Then LL-20 (alien temperament) and LL-22.
- Known bugs, not fixed: Hold marks on the Crew console vanish on the next crew update (row 7cn). The Star Chart's banner calls a dormant black hole an artificial signal (row 7ck). Begin guided voyage is refused during the intro, and the intro is cancelled anyway (row 7ch).

## Waiting on Mark

- D-244: merge #582 now, or after a dev build? Recommended: now. Default: it waits.
- D-241: must the opening escape show the gas readout while the ship is parked? Recommended: no. Default: the display checks stay red.
- D-240, not blocking: charge AI pictures by size? Default: no change.
- #511: OK on a dev build.

## Operations

- Two-hour schedule. The record continues on draft #532. Its ledger must be compared with main's every iteration.
- Claude Opus controller and implementation (the Gemini lane was unavailable), Sonnet judge. Metered use $0 of $5.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
