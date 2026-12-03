# Mission dashboard — Stapledon
Updated 2026-12-03, iteration 143. Row 7av M3–M5 **LANDED**: the decision-day sort fix is published and the game uses it. **social_dynamics 0.4.1** and **crew_core 0.6.1** are on the registry with exactly the planned hashes, and the game pins both (PR #509, merge `00fe7a48`, CI green). Replays are byte-identical, and the decision-day step is about 31% faster (108–118 → 73–85 ms per call). That is still above the 50 ms tick, so the hitch is smaller but not gone.

Your calls, first:
- **D-179** (still OPEN; the loop acted on its default A and that work is now done): nothing more is needed unless you want a different record.
- **D-178** (open, blocks nothing): accept that the 9,000 s nightly bound can run into the AILANG eval window (A, recommended, default), or stop late starts (B).
- **Rows 7bf, 7bg and 7bj** are filed, not authorized (D-168 C). 7bj is new: `stellar-protocol-test` fails when `SCRATCH` is an absolute path.
- **Make the nightly green** (not a ledger decision): 7as (`ui/survey_map_layer.gd` colour override) and 7at (`demos/ship_finish_review.gd:74`).

**What happened this fire:**
- The host rebooted at about 13:09Z, killing iteration 142 halfway through the release. It had already merged #206, published social 0.4.1 (verified) and opened the crew PR (#217). This fire checked all of that against the live registry and GitHub and carried on.
- #217's CI passed (it used 88 of its 90 minutes). Merged; the gates were re-run on the merged trees; **crew_core 0.6.1 published** and verified; the old PR #207 closed as superseded.
- Game pin: two files. The lock matches the judged one; the crew and journey replays are byte-identical; old package bytes are rejected 8 out of 8 times; the fast tier passes locally and on GitHub.
- Judge (Sonnet, its own fresh clones and HOME): **90 PASS**, nothing blocking.

R1: clauses 1–3 MET; clause 4 UNMET (AC12); clause 5 ongoing.
Next: design **O3** (D-171 B under D-172 C): the frame stops waiting on a late sim reply. Its own design doc, then a dev build and your OK before it merges. Then re-measure AC12.
Current: main is `00fe7a48` (#509), plus this fire's record PR. Nothing visible changed, so no dev build is needed.
Nightly: red on `f0c15e4b` (#392): `ui-theme-check` (7as) and `basis-gate` (7at).
Bookkeeping thread: **#497** (week of 2026-11-30).
Blocked: L11 waits on attended #435 (open since 2026-11-12), which needs `sunholo/observe` 0.2.0.
Packages: ailang-packages #206 and #217 merged; #207 closed. The Crew CLI lab CI is close to its 90-minute cap, so the next crew release may time out there.
Last design: `design_docs/planned/r1/m4-7av-publish-and-pin.md` (iterations 139–143).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v0.56.1, Godot 4.7.2, **crew_core 0.6.1, social_dynamics 0.4.1**.
Lanes this fire: controller Opus 5.5 ran M3–M5 as the plan assigns; judge Sonnet (Agent tool). Metered $0 of $5.
Cadence: armed six-hour driver. A new nightly report on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter139`.
Full history: stapledon-mission-log.md, entry 143.
