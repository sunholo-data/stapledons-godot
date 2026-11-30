# Mission dashboard — Stapledon
Updated 2026-11-30, iteration 132. A record-only fire after a fourth full nightly: nothing is built until you rule.

Your calls, first:
- **D-177**: raise the nightly limit to 9,000 s (7bc) and fix the flaky check (7bb)? A both (recommended: the last three nights finished 254, 100 and 185 s inside the limit, with no code change), B neither (default), C the check only. Choosing A means a slow night still runs every test instead of being cut off before the last few dozen.
- **D-176**: may the loop build the two small nightly fixes (7ba and 7ay b) ahead of D-168 B? Recommendation A (yes); default B (stay record-only). Choosing A means one failed sim start no longer takes down the rest of the night's tests.
- **Make the nightly green** (not a ledger decision): fix one colour override in `ui/survey_map_layer.gd` (7as) and one inline conversion at `demos/ship_finish_review.gd:74` (7at).
- **Rotate the exposed credentials** (names in the private `[SECURITY]` message) and refresh the rig's environment cache.

**Last night ran every test for a fourth night, 185 s inside the limit** (7,014.7 s of 7,200 s; 100 s the night before, 254 s the night before that; no code changed). The time it takes moves up and down by about 150 s on its own, so a single slow night can still be cut off. The same five slow steps as before, so the overnight stall did not come back; its cause is still unknown. The only reds are still your two (7as, 7at). The driver pinned its code normally this time (row 7be did not recur). The rig's disk filled at about 06:25Z, after the nightly, from another loop's build cache; the fleet loop has it.
R1: clauses 1–3 are MET. Clause 4 is UNMET: AC12 (frames during the live transit must stay under 16.7 ms, judged on the slowest 1 % of frames, the p99) has one counted miss on a valid run, 17.338 ms (iteration 107); row 7av waits on D-172. Clause 5 is ongoing. This iteration did not move the goal.
Next: record-only fires under D-168 B unless you rule. After the next nightly, quote the span and margin, then recount the slow steps (7bc): a cut night reopens the question. No code change.
Current: main is `c3d182a5` (iteration 131's record). Fast tier green. Nothing visible changed, so no dev build is needed.
Nightly: red, 2 targets on `c3d182a5` (#392, 46 comments): `ui-theme-check` (7as), `basis-gate` (7at).
Bookkeeping thread: rotated this Monday, #474 → **#497**. The open-issue sweep found nothing untracked (2 open issues, both in the record).
Other open gates:
- D-175: keep loop evidence in the public bucket behind the guard (A, default), or move it to the private dev-builds bucket (B)?
- D-174: its default A ran in iteration 114 (7aw landed).
- D-173: approve the rule that a timing run counts when the CPU used outside it stays low (OQ1 with OQ3), the baseline source (OQ2), OQ4–OQ5; or choose B, C or D.
- D-172: publish 0.4.1 and crew_core 0.6.1, and is O3 next? Recommendation C. Until then, record-only on 7av (no publish, no O3).
- D-171: its default A ran; B is open.
- D-170: its default A ran in iteration 108.
- D-169: GPU window.
- D-166: default C applied (same-vendor judge on a tooling doc or record, flagged).
- D-168: C applied; in its B half (record-only fires).
- Also: close draft ailang-packages#144 (its cause, ailang#1827, is fixed); GPU scheduling; D-FLEET-47.
Blocked: L11 waits on attended #435 (open since 2026-11-12), which needs `sunholo/observe` 0.2.0 (latest is v0.1.0).
Package: ailang-packages#206 (social_dynamics 0.4.1) is OPEN, unmerged and unpublished.
Harness: 7bd (idle record barred on a lane-fallback fire) and 7be (driver pin lost a git fetch race; not recurred) are with the fleet loop, not blocking.
Last design: `design_docs/implemented/r1/rig-profile-secret-hygiene.md` (iteration 114).
Latest release: none since the milestone tag `v0.3.2-m2-journey` (2026-10-02); the newest dev tag is `v0.4.0-dev.37-living-bridge` (2026-10-26). Game and runtime pins are unchanged (AILANG v0.56.1, Godot 4.7.2). A newer AILANG is on the rig's PATH; a bump is attended work.
Lanes: as configured (designer Opus 5.5, planner and executor codex `gpt-6.2-sol`, none of them ran). Controller Opus 5.5; judge Sonnet 5.5 (Agent tool).
Cadence: armed six-hour driver; unchanged fires are skipped only after a fire records its fingerprint (7ax, 7bd), and a new nightly report on #392 wakes the next fire (7az).
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter132`.
Full history: stapledon-mission-log.md, entry 132.
