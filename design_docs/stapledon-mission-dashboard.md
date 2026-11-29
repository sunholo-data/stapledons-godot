# Mission dashboard — Stapledon

Updated 2026-11-29, iteration 128. Another record-only fire: nothing is built until you rule. **Last night's test run finished every test for the first time since 2026-11-26**, with 81 s to spare under its 2-hour limit. The overnight slowdown (row 7bc), where short steps took many times longer at the same CPU, did not show up: 5 slow steps, as on the good nights before it began, against 12–23 on the four cut nights. Every gauge read normal: the profiler's own check 109 s (184–321 s on cut nights), `crewSkip` 1.53 s, `world-hosts-check` 2.4 s. The cause is still unknown and one good night does not show it has gone, so the row stays open.
The nightly is still red, on two tests that are both yours and both old: `ui-theme-check` (7as) and `basis-gate` (7at). `basis-gate` looks new in the report only because it never got to run on the four cut nights.
Your calls, first:
- **D-177**: raise the nightly limit to 9,000 s (7bc) and fix the flaky check (7bb)? A both (recommended: last night's 81 s margin is thin), B neither (default), C the check only.
- **D-176**: may the loop build the two small nightly fixes (7ba and 7ay b) ahead of D-168 B? Recommendation A (yes); default B (stay record-only).
- **Make the nightly green** (not a ledger decision): fix one colour override in `ui/survey_map_layer.gd` (7as) and one inline conversion at `demos/ship_finish_review.gd:74` (7at).
- **Rotate the exposed credentials** (names in the private `[SECURITY]` message) and refresh the rig's environment cache.
Good news: the orphaned test (row 7ba, process 84274) is gone, so no kill is needed, and the old credential dump (`328b01f8`) is gone too. A new nightly report most likely wakes the loop after idle skips (7az): the 16:06Z and 22:06Z fires were skipped and this one ran (inferred from the changed hash; no other field differs).
R1: clauses 1–3 are MET. Clause 4 is UNMET: AC12 (frames during the live transit must stay under 16.7 ms, judged on the slowest 1 % of frames, the p99) has one counted miss on a valid run, 17.338 ms (iteration 107); row 7av waits on D-172. Clause 5 is ongoing. This iteration did not move the goal.
Next: record-only fires under D-168 B unless you rule. After each nightly, recount the slow steps (7bc): a cut night reopens the question; a second full night strengthens "gone". No code change.
Current: main is `c110ab62` (iteration 127's record). Fast tier green. Nothing visible changed, so no dev build is needed.
Nightly: red, 2 targets on `c110ab62` (#392, 43 comments): `ui-theme-check` (7as), `basis-gate` (7at). All 766 lines ran in 7,118.6 s.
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
Last design: `design_docs/implemented/r1/rig-profile-secret-hygiene.md` (iteration 114).
Latest release: no release tag. Game and runtime pins are unchanged (AILANG v0.56.1, Godot 4.7.2). AILANG v0.64.1 is on the rig's PATH; a bump is attended work.
Lanes: codex `gpt-6.2-sol` was over its daily ration, so the driver handed planner to `pi:ollama/kimi-k3:cloud` and executor to `claude:claude-haiku-5-5`; neither ran. Controller Opus 5.5; judge Sonnet 5.5 (Agent tool), 91 PASS.
Cadence: armed six-hour driver; unchanged fires are skipped (7ax), and a new nightly report on #392 wakes the next fire (7az).
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter128`.
Full history: stapledon-mission-log.md, entry 128.
