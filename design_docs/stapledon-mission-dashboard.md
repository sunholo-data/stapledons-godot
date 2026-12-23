# Mission dashboard — Stapledon

Updated 2026-12-23 · iteration 214 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**In the loop lab, who calls out and who stays silent now follows from each civilisation's character ([#586](https://github.com/sunholo-data/stapledons-godot/pull/586), merged into `play/loop-lab`).** Trusting, curious, patient worlds build beacons. Wary ones go quiet. No screen or wording changes; old loop-lab runs no longer replay (kernel 0.4.0).

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing the late-reply change in a dev build (#511).
- Loop lab: the queue now matches the code for LL-20, LL-22, LL-23 and LL-26. Still missing from LL-20: AM4, AM5 and wiring AM6 to AM9. Still missing from LL-22: SB1, the flyby package, SB3 and SB4.
- Next: LL-20 AM4 (how many contacts a voyage has), then AM5 (choose universes on the new shares).
- Main's nightly: 9 red checks in the last report read (`de54b8fb`). #585 clears `sound-synth-check`. The display checks wait on D-241. #583 clears `captain-command-parity-test` when it merges. `no-twitch-test` stays red until #582 merges and D-246 is answered.
- Known bugs, not fixed: rows 7cp (a minimised chart window is lost in the chair), 7co (the commit dialog is too tall there), 7cn (Hold marks vanish), 7ck (the chart calls a dormant black hole an artificial signal) and 7ch (guided voyage refused during the intro).

## Waiting on Mark

- D-247, new, not blocking: should the crew know that a technological world may be silent? Recommended: yes, teach them the general odds. Default: no change.
- D-246: may one press of M end the opening escape? Recommended: ask first, second press does it. Default: no change, the check stays red.
- D-245: merge #583 now, or after the dialog fits the chair's screen? Recommended: now. Default: it waits.
- D-244: merge #582 (crew Assign confirm) now, or after a dev build? Recommended: now. Default: it waits.
- D-241: must the opening escape show the gas readout while the ship is parked? Recommended: no. Default: the display checks stay red.
- D-240, not blocking: charge AI pictures by size? Default: no change.
- #511: OK on a dev build.

## Operations

- Two-hour schedule. The record continues on draft #532. Its ledger must be compared with main's every iteration.
- Claude Opus controller, design and implementation (the Gemini lane was unavailable), GPT planner, Sonnet judge. Metered use $0.35 of $5.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
