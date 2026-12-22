# D-181 A (row 7bn): independent evaluation, iteration 207

Judge: Claude Sonnet (Agent tool, slot judge-1). Generator: Gemini 4 Neon; controller additions and follow-up commit by Claude Opus. PR #576.

| Commit | Correctness /35 | Test strength /30 | Scope /15 | Evidence honesty /10 | Code quality /10 | Total |
|---|---|---|---|---|---|---|
| 91395a1f + 7033821f | 34 | 25 | 15 | 8 | 9 | 91 PASS |

Blocking on 91395a1f, cleared by 7033821f: `script-gate-lint` rejected an unguarded Godot call for the accepted fixture. The judge made the repaired control fail six ways.

Label text: 0 differences between base and new over 19,501 generated states and the crew, interlude, comms and min playthroughs.

Faults planted in the product (caught by):

| Fault | finder-ui-test | Display audit, interlude frames |
|---|---|---|
| Wrong shown, wrong total, label set by hand, label never updated | yes | yes |
| Wrong major, major part dropped | yes | no (no majors on this route; wrong major is caught on comms) |
| Plural swapped, literal number, `%d0` format | yes | no |
| Recorded context wrong, `record_context` off | no | yes |

Not blocking, carried on row 7ci:
- N1: the audit accepts a number written as fixed text or through the format string.
- N2: after a telescope survey sync the audit would fail correct text; it does not count synced detections.
- N3: the changelog's list of remaining audit findings is incomplete.
- N4: the initial empty state is in no sample and no fixture; crew and interlude contain no major signals.

The audit's classifier calls no product code but transcribes the same rules, so a wrong rule copied into both would pass.

Not verified by the judge: `make test` as a whole, `make golden`, the voyage route, `playable-voyage-test`, `display-audit-monitor-controls`, the GitHub job itself.
