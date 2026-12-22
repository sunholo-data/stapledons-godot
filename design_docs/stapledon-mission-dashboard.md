# Mission dashboard — Stapledon

Updated 2026-12-22 · iteration 211 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**The script error when committing a course from the captain's chair is fixed ([#583](https://github.com/sunholo-data/stapledons-godot/pull/583)). It is built and reviewed but not merged:** it also makes a card appear there, partly cut off, so it waits on D-245.

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing the late-reply change in a dev build (#511).
- Main's nightly: 10 red checks at `cf9523eb`, which has #576 but not #577 or #579. Five display checks wait on D-241. #583 clears `captain-command-parity-test` when it merges.
- Next: 7cm (no-twitch setup), 7bq (publish audio 0.6.2). Then LL-20 (alien temperament) and LL-22.
- Known bugs, not fixed: a chart window minimised in the captain's chair cannot be restored (row 7cp). The commit dialog is too tall for the chair's screen (row 7co). Hold marks on the Crew console vanish on the next crew update (row 7cn). The Star Chart's banner calls a dormant black hole an artificial signal (row 7ck). Begin guided voyage is refused during the intro, and the intro is cancelled anyway (row 7ch).

## Waiting on Mark

- D-245: merge #583 now, or after the dialog fits the chair's screen? Recommended: now. Default: it waits.
- D-244: merge #582 (crew Assign confirm) now, or after a dev build? Recommended: now. Default: it waits.
- D-241: must the opening escape show the gas readout while the ship is parked? Recommended: no. Default: the display checks stay red.
- D-240, not blocking: charge AI pictures by size? Default: no change.
- #511: OK on a dev build.

## Operations

- Two-hour schedule. The record continues on draft #532. Its ledger must be compared with main's every iteration.
- Claude Opus controller and implementation (the Gemini lane was unavailable), Sonnet judge. Metered use $0 of $5.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
