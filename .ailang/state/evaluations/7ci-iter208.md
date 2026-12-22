# D-181 A (row 7ci, part 1): independent evaluation, iteration 208

Judge: Claude Sonnet (Agent tool, slot judge-1), one session, two rounds. Generator: Gemini 4 Neon; the stage 4 phrase exception by the Claude Opus controller. PR #577.

| Round | Head | Correctness /35 | Tests /25 | Scope /15 | Regression /15 | Honesty /10 | Total |
|---|---|---|---|---|---|---|---|
| 1 | b21b43dc | 29 | 14 | 11 | 13 | 5 | 72 FAIL (blocking finding) |
| 2 | 20df005d | 31 | 22 | 14 | 14 | 8 | 89 PASS |

Round 1 blocking: ten context-only paths added, two disclosed. Cleared in round 2.

Round 2 drills: 17 faults planted, 15 caught. Survivors: the Archive word forced to a wrong value (disclosed), and the listen-phrase exception applied outside the directive label.

Not blocking, carried on row 7cj:
- N1: "1-hr or 30-day" in the stage 4 directive matches lengths the sim uses. Bind the two numbers and remove the exception; the changelog does not mention it.
- N2: the changelog names only the crew targets as waiting on D-241. The same frames fail on comms (24), min (6) and voyage (6).
- N3: the audit's stay note reads only `crew.holds`; the console also counts an open Archive dispute as a hold (`ui/crew_console.gd:351`). No playthrough reaches it.

Not verified by the judge: `make test`, `ci-fast`, golden or GPU gates.
