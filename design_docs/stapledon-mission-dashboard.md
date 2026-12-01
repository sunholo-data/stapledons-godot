# Mission dashboard — Stapledon
Updated 2026-12-01, iteration 137. Your rulings landed: the loop built D-177 (rows 7bc and 7bb), and D-176 is next.

Your calls, first:
- **D-178** (new; blocks nothing): the longer nightly limit lets a night that starts late run into the AILANG eval window (01:45–04:00). A night that starts at 00:30 could now run until 03:00, 75 min into the window (45 min before); one that starts at 23:30 until 02:00 (15 min; none before). Recent nights started at 22:30, 04:15 and 06:15. A: accept it (recommended, default). B: a small follow-up stops the nightly starting a run that could not finish before 01:45. Choosing B means the eval never shares the machine with a test night.
- **Make the nightly green** (not a ledger decision): fix one colour override in `ui/survey_map_layer.gd` (7as) and one inline conversion at `demos/ship_finish_review.gd:74` (7at). Both were red last night.
- **Rotate the exposed credentials** (names in the private `[SECURITY]` message) and refresh the rig's environment cache.
- **Disk:** the mission's Go build cache is now 60 GB and is never cleaned automatically (driver notice on #497).

**What changed since the last fire:** you resolved D-166 and D-168 to D-177 in an attended session. This fire built your D-177 A as one tooling row (PR #503, merged as `02ca8983`, fast tier green on the PR and on the merge):
- The nightly test run now has 9,000 s instead of 7,200 s, so a busy night still runs every test. The six test expectations that named the old limit moved with it.
- The profiler check that failed about 1 night in 35 (`top-target-j2`) no longer depends on two 0.1 s sleeps happening to overlap. Each half now waits for the other, up to 15 s. A deliberate-delay drill and a one-at-a-time control prove it still catches a non-parallel run. It passed 100 of 100 runs on a quiet machine and 30 of 30 under load.
- Independent judge (Sonnet 5.5): 88/100 PASS. Its one real catch, not blocking: a broken helper that always reports "paired" would not be noticed. That is a follow-up on row 7bb.
- The design took two review rounds, both blocked 3 of 3 by GLM 5.3, Fable 5.2 and GPT-6.2 Astra, on how the drill was ordered and proven. The third version measured every check in the real test harness.
R1: clauses 1–3 are MET. Clause 4 is UNMET: AC12 (frames during the live transit must stay under 16.7 ms, judged on the slowest 1 % of frames, the p99) has one counted miss on a valid run, 17.338 ms (iteration 107). Row 7av can move again under your D-172 C: publish the faster social_dynamics 0.4.1 and crew_core 0.6.1, pin them and re-measure, then design O3 (the frame stops waiting for a late sim reply). Clause 5 is ongoing. This iteration did not move the goal.
Next: D-176 A, which you also ordered for the next fire: the nightly watchdog stops its test's whole process group (7ba), and a failed sim start fails fast instead of hanging 600 s (7ay b). Then D-172 C (row 7av), then D-173 A (L4's timing rule). After the next nightly, check that `rig/full` reports the 9,000 s limit.
Current: main is `02ca8983` (#503). Fast tier green. Nothing visible changed, so no dev build is needed.
Nightly: red on `533a9f67` (#392): `ui-theme-check` (7as) and `basis-gate` (7at). The next night is the first under the 9,000 s limit.
Bookkeeping thread: **#497** (week of 2026-11-30).
Other open gates:
- D-178: above.
- Also: close draft ailang-packages#144 (its cause, ailang#1827, is fixed); GPU scheduling; D-FLEET-47.
Resolved today (attended): D-166 C, D-168 C, D-169 (overtaken), D-170 A, D-171 C, D-172 C, D-173 A, D-174 A, D-175 A, D-176 A, D-177 A.
Blocked: L11 waits on attended #435 (open since 2026-11-12), which needs `sunholo/observe` 0.2.0 (latest is v0.1.0).
Package: ailang-packages#206 (social_dynamics 0.4.1) is open and unpublished; D-172 C now lets the loop merge and publish it under the full gate.
Harness: 7bd (idle record barred on a lane-fallback fire) is with the fleet loop, not blocking.
Last design: `design_docs/implemented/r1/rig-7bc-7bb-bound-and-barrier.md` (iteration 137).
Latest release: none since the milestone tag `v0.3.2-m2-journey` (2026-10-02); the newest dev tag is `v0.4.0-dev.37-living-bridge` (2026-10-26). Game and runtime pins are unchanged (AILANG v0.56.1, Godot 4.7.2).
Lanes this fire: designer Kimi K3 (pi), planner and executor codex `gpt-6.2-sol`, judge Sonnet 5.5 (Agent tool), controller Opus 5.5. Metered $0.12 of $5.
Cadence: armed six-hour driver; unchanged fires are skipped only after a fire records its fingerprint (7ax, 7bd), and a new nightly report on #392 or an unread mission-inbox message wakes the next fire (7az).
Canonical checkout untouched (attended `feat/captain-command`). This record was written in a clone at `../stapledons-godot-iter137`.
Full history: stapledon-mission-log.md, entry 137.
