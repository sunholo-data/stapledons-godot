# Mission dashboard — Stapledon
Updated 2026-12-03, iteration 141. Rows 7bh and 7bi (D-179's default A, under D-172 C): crew_core 0.6.1's seven false promises are fixed, so the registry's checker (v0.64.1) finds no counterexample. The release candidate was built and independently judged **91/100 PASS**. **Nothing is published yet**; that is the next slot's job.

Your calls, first:
- **D-179** (still OPEN; this fire acted on its default A): if you prefer B (fix on package main first) or C (hold), say so before the next fire publishes.
- **D-178** (open, blocks nothing): accept that the 9,000 s nightly bound can run into the AILANG eval window (A, recommended, default), or stop late starts (B).
- **Rows 7bf and 7bg** are filed, not authorized (D-168 C).
- **Make the nightly green** (not a ledger decision): 7as (`ui/survey_map_layer.gd` colour override) and 7at (`demos/ship_finish_review.gd:74`).

**What happened this fire:**
- Codex (GPT-6.2 Sol) revised the 7av design. One contract takes the open ailang-packages PR 207's `ruleSource` fix byte for byte; that PR had sat unrecorded since 11-23. The other six get a precondition or a narrower promise. All seven get a test of the failing case, and behaviour does not change.
- Two more review rounds (3 of 3 blocked, then 2 of 3) were both about the registry-reading helpers in the publish steps. I checked each claim against the live registry. One real bug was fixed (the validator version is under `.validator`), plus a missing wait for CI.
- M1 (codex): the crew tree is byte-identical to the judge's own rebuild. The new checker finds 0 counterexamples. Both clients' dry runs give the planned hashes, the crew tests pass 231/231 (7 new), the game replays byte-identical with the new pins, and old bytes are rejected 8 out of 8 times.
- Judge (Sonnet, Agent tool): **91 PASS**. Caveat: 5 of the 7 contracts are "not refuted" rather than proved. The registry accepts that.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: one counted miss at 17.338 ms, iteration 107); clause 5 ongoing. Row 7av (the clause-4 path) is unblocked.
Next: row 7av M3–M5. Re-check the validator, merge #206 and publish social 0.4.1, then land and publish crew 0.6.1 from `design_docs/reports/7av-iter141/` and close ailang-packages PR 207 as superseded. Then pin the game and re-measure AC12. After that, design O3.
Current: main is `d1c9f147` (#507) plus this fire's PR #508. Main's #507 merge has no CI push run (its tree equals the green PR head). Nothing visible changed, so no dev build is needed.
Nightly: red on `d1c9f147` (#392): `ui-theme-check` (7as) and `basis-gate` (7at).
Bookkeeping thread: **#497** (week of 2026-11-30).
Blocked: L11 waits on attended #435 (open since 2026-11-12), which needs `sunholo/observe` 0.2.0.
Packages: ailang-packages#206 (social 0.4.1) and PR 207 (superseded once crew 0.6.1 is out) are both open on purpose.
Last design: `design_docs/planned/r1/m4-7av-publish-and-pin.md` (iterations 139–141; quorum rounds 1–4).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins unchanged (AILANG v0.56.1, Godot 4.7.2, crew_core 0.6.0, social_dynamics 0.4.0).
Lanes this fire: designer, planner and executor codex `gpt-6.2-sol`; judge Sonnet (Agent tool); controller Opus 5.5. Metered $1.20 of $5 (two quorum rounds).
Cadence: armed six-hour driver. A new nightly report on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter139`.
Full history: stapledon-mission-log.md, entry 141.
