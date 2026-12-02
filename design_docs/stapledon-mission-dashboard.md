# Mission dashboard — Stapledon
Updated 2026-12-02, iteration 140. Row 7av (your D-172 C) was designed, built and independently judged, then **stopped before anything was published**: the registry would refuse crew_core 0.6.1.

Your calls, first:
- **D-179** (new; default A from the next fire): the registry's checker (v0.64.1) now finds 7 false promises (contracts) in crew_core that the game's pinned v0.56.1 cannot see, so crew_core 0.6.1 would be refused. They are already on package main and this release did not cause them. A: the loop fixes the 7 inside 0.6.1 under a revised design, then publishes both packages and pins them (row 7bh; recommended). B: you or the crew-lab work fix crew_core's contracts on package main first. C: hold 7av.
- **D-178** (open, blocks nothing): accept that the 9,000 s nightly bound can run into the AILANG eval window (A, recommended, default), or stop late starts (B).
- **Rows 7bf and 7bg** are filed, not authorized (D-168 C). Say the word if you want either built.
- **Make the nightly green** (not a ledger decision): one colour override in `ui/survey_map_layer.gd` (7as) and one inline conversion at `demos/ship_finish_review.gd:74` (7at).
- **Disk:** the mission's Go build cache is 96 GB (driver notice; notice level 40 GB) and is never cleaned automatically.

**What happened this fire:**
- Iteration 139 died when the Studio rebooted at about 13:02Z. Its codex designer had written the 7av design but had not finished measuring the crew half. This fire picked the doc up rather than redoing it.
- The design went through two review rounds. Round 1 (3 of 3 blocked) caught the unmeasured crew numbers, so the Opus 5.5 designer measured them. Round 2 (2 of 3 blocked) caught a loose lock comparison, which I measured and fixed with the reviewers' own text.
- M1 (codex): the two-line crew fix, release metadata and locks. Tests, quality and digests all match the plan. The game replays byte-identical with both new pins, and old bytes are rejected 8 out of 8 times.
- Independent judge (Sonnet 5.5): **88/100 PASS** for M1. It also re-checked and agreed with the stop below.
- **Why nothing was published:** before uploading I checked the live registry's version. It is v0.64.1, and it re-verifies every package's contracts. With that exact build, social 0.4.1 would publish, but crew_core 0.6.1 is refused (`PUB006`, 7 refuted contracts). Publishing social alone would waste a permanent version number, because crew 0.6.0 needs social 0.4.0 exactly. So #206 is still open, and the game is unchanged.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: one counted miss at 17.338 ms, iteration 107); clause 5 ongoing. Row 7av is the clause-4 path and now waits on 7bh.
Next: D-179 A → row 7bh (fix the 7 crew_core contracts inside 0.6.1, re-quorum, rebuild, judge), then publish both, pin, re-measure; then design O3.
Current: main is `4f6a9771` (#506) plus this fire's record PR. Nothing visible changed, so no dev build is needed.
Nightly: red on `baa6d803` (#392, 05:12Z): `ui-theme-check` (7as) and `basis-gate` (7at); `bound 9000s`.
Bookkeeping thread: **#497** (week of 2026-11-30).
Blocked: L11 waits on attended #435 (open since 2026-11-12), which needs `sunholo/observe` 0.2.0.
Package: ailang-packages#206 (social_dynamics 0.4.1) is open, unmerged and unpublished on purpose.
Harness: 7bd is with the fleet loop and is not blocking. Two fleet fixes this week were acknowledged (quorum OpenAI seat; OpenRouter token caps).
Last design: `design_docs/planned/r1/m4-7av-publish-and-pin.md` (iterations 139–140; parked).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins unchanged (AILANG v0.56.1, Godot 4.7.2, crew_core 0.6.0, social_dynamics 0.4.0).
Lanes this fire: designer GPT-6.2 Sol (iteration 139), revision Opus 5.5; planner and executor codex `gpt-6.2-sol`; judge Sonnet 5.5 (Agent tool); controller Opus 5.5. Metered $0.83 of $5 (two quorum rounds).
Cadence: armed six-hour driver. A new nightly report on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter139`.
Full history: stapledon-mission-log.md, entry 140.
