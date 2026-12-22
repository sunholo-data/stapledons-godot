# D-228 A (row 7bt): independent evaluation, iteration 210

Judge: Claude Sonnet (Agent tool, slot judge-1), two rounds. Generator: Claude Opus executor (the Gemini lane was unavailable), directed by the Claude Opus controller. Same vendor, different model. PR #582.

| Round | Head | Tests /20 | Lint /10 | Acceptance /30 | Code /15 | Docs /15 | Design /10 | Total |
|---|---|---|---|---|---|---|---|---|
| 1 | 18f8c1bb | 20 | 10 | 26 | 11 | 12 | 7 | 86 FAIL (blocking B1) |
| 2 | 6ed96e85 | 20 | 10 | 30 | 13 | 12 | 8 | 93 PASS |

B1, fixed in round 2: at the captain's chair, leaving the Crew screen with an armed Assign rebuilt the situations deck and wiped its Hold marks. Reproduced on the live ship before the fix; after it the marks stay and the arm clears, on a screen switch and on closing the command view.

Measured by the judge: one press on the old code and two on the new gave byte-identical results in 2,345 cases (296 intents). `display-audit-crew` fails on the same 45 as the old code.

Faults planted: round 1, 32 of 37 caught; round 2, 5 of 6, including the three round 1 had missed. Two of the round 1 survivors (M26, M27) are equivalent changes.

Not blocking:
- J1: opening another station by script (`use()`) without stepping back keeps the arm. Not reachable by a player as far as the judge found.
- J2: the armed highlight is only a font colour, the one "Assigned" also uses. For Mark to judge on the dev build.
- J3: by reading, a double click arms and sends; a change to the ship's default consent or orders does not disarm.
- J4: no test covers the redraw of a non-Assign confirm when the chair closes (M39; older than this change).
- J5: a sim update that rebuilds the deck still drops Hold marks, as before (row 7cn).

Not verified by the judge: pixels, `make golden`, the full `make test`, a dev build.
