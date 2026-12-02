# Mission dashboard — Stapledon
Updated 2026-12-02, iteration 138. Both of your "next fire" orders are now built: D-177 (iteration 137) and D-176 (this fire). Row 7av (clause 4) is next.

Your calls, first:
- **D-178** (open, blocks nothing): the 9,000 s nightly limit lets a late start run into the AILANG eval window (01:45–04:00). A: accept it (recommended, default). B: a small follow-up stops the nightly starting a run that could not finish before 01:45. Tonight's night started at 03:15Z and ended at 05:12Z, outside the window.
- **Two new follow-up rows, filed, not authorized (D-168 C):** 7bf (38 other test sites start the sim the same way; check which hang on a failed start) and 7bg (no automated post-night orphan check exists; the judge's non-blocking survivors; `.PHONY`). Say the word if you want either built.
- **Make the nightly green** (not a ledger decision): one colour override in `ui/survey_map_layer.gd` (7as) and one inline conversion at `demos/ship_finish_review.gd:74` (7at). Both were red again tonight.
- **Rotate the exposed credentials** (names in the private `[SECURITY]` message) and refresh the rig's environment cache.
- **Disk:** the mission's Go build cache is now 76 GB and is never cleaned automatically (driver notice).

**What changed since the last fire:** this fire built your D-176 A as one tooling row (PR #505, merged as `0e80ae00`, fast tier green on the PR head):
- When the nightly's time limit fires, the test it was running now stops too. Before, the small supervisor that runs each Godot test died on the stop signal and the test ran on (one ran for more than a day). It now stops the test's whole process group within 0.5 s. A new drill uses the nightly's own limit function and proves nothing survives.
- If the sim fails to start, the star-identification test now fails in about 8 s instead of hanging for its full 600 s. A new negative gate keeps it that way.
- Independent judge (Sonnet 5.5): 88/100 PASS, nothing blocking. Its survivors (HUP and INT are not drilled, only TERM) are row 7bg.
- The design took two review rounds. Gemini found a real signal race in round 1, measured and fixed. GLM and Kimi asked for verification rows and a sturdier drill in round 2, and revision 2 applied their own fixes.
- First night under the 9,000 s limit (`baa6d803`): all 766 lines in 7,018 s, 1,982 s to spare, and no Godot process left afterwards.

R1: clauses 1–3 are MET. Clause 4 is UNMET: AC12 (live-transit frames under 16.7 ms at p99) has one counted miss on a valid run, 17.338 ms (iteration 107). Clause 5 is ongoing. This iteration did not move the goal; the last three landings were all nightly hygiene you ordered, so the report leads with a DRIFT note.
Next: D-172 C on row 7av: publish social_dynamics 0.4.1 and crew_core 0.6.1, pin, re-measure, then design O3 (the frame stops waiting for a late sim reply; dev build and your OK before merge). Then D-173 A (L4's timing rule).
Current: main is `0e80ae00` (#505). Fast tier green on the PR head and on the merge. Nothing visible changed, so no dev build is needed.
Nightly: red on `baa6d803` (#392): `ui-theme-check` (7as) and `basis-gate` (7at); `bound 9000s`.
Bookkeeping thread: **#497** (week of 2026-11-30).
Blocked: L11 waits on attended #435 (open since 2026-11-12), which needs `sunholo/observe` 0.2.0 (latest is v0.1.0).
Package: ailang-packages#206 (social_dynamics 0.4.1) is open and unpublished; D-172 C lets the loop merge and publish it under the full gate.
Harness: 7bd (idle record barred on a lane-fallback fire) is with the fleet loop, not blocking.
Last design: `design_docs/implemented/r1/rig-7ba-7ayb-supervisor-reap-and-fast-fail.md` (iteration 138).
Latest release: none since the milestone tag `v0.3.2-m2-journey` (2026-10-02); the newest dev tag is `v0.4.0-dev.37-living-bridge` (2026-10-26). Pins unchanged (AILANG v0.56.1, Godot 4.7.2).
Lanes this fire: designer Opus 5.5 (rotation), planner and executor codex `gpt-6.2-sol`, judge Sonnet 5.5 (Agent tool), controller Opus 5.5. Metered $0.86 of $5 (two quorum rounds).
Cadence: armed six-hour driver; a new nightly report on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter138`.
Full history: stapledon-mission-log.md, entry 138.
