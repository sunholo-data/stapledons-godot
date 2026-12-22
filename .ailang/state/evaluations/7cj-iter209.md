# D-181 A (row 7cj): independent evaluation, iteration 209

Judge: Claude Sonnet (Agent tool, slot judge-1), one round. Generator: Claude Opus executor (the Gemini lane was unavailable), directed by the Claude Opus controller. Same vendor, different model. PR #579.

| Round | Head | Correctness /35 | Tests /25 | Scope /15 | Regression /15 | Honesty /10 | Total |
|---|---|---|---|---|---|---|---|
| 1 | 6b2fd591 | 34 | 20 | 14 | 15 | 8 | 91 PASS |

Measured by the judge: every label property identical between old and new UI files over about 16,500 states, including states no playthrough reaches; text, `session.ndjson` and `states.ndjson` identical on five routes; audit failures comms 1,699 to 24, min 1,999 to 6, voyage 2,008 to 6, crew 45, interlude 0, all transit-ISM. The D-78 edit changes the scene address only and does not loosen the ruling.

Faults planted: product 11 of 12 caught, audit 21 of 23, harness 1 of 2.

Not blocking, carried on row 7cl:
- J1: `tests/display_audit.gd`, `check_copy` runs only when a label reads a copy field. A converted label with a typed number bound to an unrelated empty field passes the audit (title, badge, banner, eyebrow). Run it for every `COPY_NODES` name.
- J2: no control covers the `quiet_outer` entry of `live_words_cover`, or the strongest-SNR choice in `spotlight()` (needs two candidates of one class).
- J3: no route samples a synced detection or an Archive dispute, and `"read": true` forced in `dispatch_row` survives.
- J4: `emergence_body_stage6.ndjson` fails for two reasons.
- J5: `live_words_cover` misses the product's empty-phase flyby case (a false failure, seen only with a mock).
- J6: the unit test never has more than 4 dispatches, so a total capped at 8 passes it.
- J7: the changelog and commit message say the telemetry drawer was renamed on 2026-12-10. `2b504c21` created it and moved the captions into it.

Not verified by the judge: the failed tries during the build (none recurred), `make test`, `ci-fast`, golden or GPU gates, pixels.
