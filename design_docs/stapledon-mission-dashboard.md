# Mission dashboard — Stapledon
Updated 2026-11-29, iteration 130. A record-only fire with nothing new to record: nothing is built until you rule.

Your calls, first:
- **D-177**: raise the nightly limit to 9,000 s (7bc) and fix the flaky check (7bb)? A both (recommended: two good nights do not show the slowdown has gone), B neither (default), C the check only.
- **D-176**: may the loop build the two small nightly fixes (7ba and 7ay b) ahead of D-168 B? Recommendation A (yes); default B (stay record-only).
- **Make the nightly green** (not a ledger decision): fix one colour override in `ui/survey_map_layer.gd` (7as) and one inline conversion at `demos/ship_finish_review.gd:74` (7at).
- **Rotate the exposed credentials** (names in the private `[SECURITY]` message) and refresh the rig's environment cache.

**Nothing changed since the last fire.** No nightly has run since this morning's (`ee568e96`, all 766 lines, 254 s to spare), you have not ruled, and no row moved. This fire ran only because of a loop rule: a fire may not record its "nothing changed" fingerprint if any role was handed to a backup model, and the codex model is over its daily ration, so every fire has a backup listed, even when it spawns no role. That makes the six-hour driver write a full record of nothing new. It is filed to the fleet loop as row 7bd (the same problem World had hit 14 times); the loop does not fix its own harness.
R1: clauses 1–3 are MET. Clause 4 is UNMET: AC12 (frames during the live transit must stay under 16.7 ms, judged on the slowest 1 % of frames, the p99) has one counted miss on a valid run, 17.338 ms (iteration 107); row 7av waits on D-172. Clause 5 is ongoing. This iteration did not move the goal.
Next: record-only fires under D-168 B unless you rule. After the next nightly, recount the slow steps (7bc): a cut night reopens the question; more full nights strengthen "gone". No code change.
Current: main is `466ee85c` (iteration 129's record). Fast tier green. Nothing visible changed, so no dev build is needed.
Nightly: red, 2 targets on `ee568e96` (#392, 44 comments): `ui-theme-check` (7as), `basis-gate` (7at).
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
Harness: 7bd (idle record barred on a lane-fallback fire) filed to the fleet loop, not blocking.
Last design: `design_docs/implemented/r1/rig-profile-secret-hygiene.md` (iteration 114).
Latest release: none since the milestone tag `v0.3.2-m2-journey` (2026-10-02); the newest dev tag is `v0.4.0-dev.37-living-bridge` (2026-10-26). Game and runtime pins are unchanged (AILANG v0.56.1, Godot 4.7.2). A newer AILANG is on the rig's PATH; a bump is attended work.
Lanes: codex `gpt-6.2-sol` was over its daily ration, so the driver handed planner to `pi:ollama/kimi-k3:cloud` and executor to `claude:claude-haiku-5-5`; neither ran. Controller Opus 5.5; judge Sonnet 5.5 (Agent tool).
Cadence: armed six-hour driver; unchanged fires are skipped only after a fire records its fingerprint (7ax, 7bd), and a new nightly report on #392 wakes the next fire (7az).
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter130`.
Full history: stapledon-mission-log.md, entry 130.
