# Mission dashboard — Stapledon
Updated 2026-12-04, iteration 144. Row 7av **O3 is built and judged but not merged** (draft PR #511). When the crew's monthly decision day makes the sim's reply late (73–85 ms against the 50 ms tick), the game keeps drawing frames and skips that tick instead of freezing. A dead sim still stops the game within 2–2.5 s. Nothing in the sky, the physics or the sim changed. Judge Sonnet **86 PASS**, nothing blocking.

Your calls, first:
- **D-180** (new): O3's look and the merge. A (recommended, default): the loop makes O3's new test robust on a busy machine first (row 7bk). You then try O3 in the next combined dev build and #511 merges on your OK. A skipped tick's 50 ms of ship time is dropped, which keeps replays byte-identical. B: carry that time forward instead (replays then depend on machine speed). C: hold O3.
- **D-178** (open, blocks nothing): accept that the 9,000 s nightly bound can run into the AILANG eval window (A, recommended, default), or stop late starts (B).
- **D-179** (still OPEN; its default A is done): no action needed.
- **Rows 7bf, 7bg and 7bj** are filed, not authorized (D-168 C).
- **Make the nightly green** (not a ledger decision): 7as (`ui/survey_map_layer.gd` colour override) and 7at (`demos/ship_finish_review.gd:74`).

**What happened this fire:**
- Design: GLM 5.3 (rotation) wrote it. Its quota ran out on revision 2, so codex finished it. Two paid review rounds ($0.27) blocked it; their fixes went in: one deadline from the send, a per-poll byte budget, and handling for partial replies. The sim's replies are 33–42 KB, more than the Mac's 16 KB pipe holds.
- Build (codex): every gate green outside the sandbox, including the fast tier (`make ci-fast`), the 143,081-check playthrough and the replay goldens. Drills red by name.
- **Finding:** the new test fails 3 of 4 times on a heavily loaded machine (load 12–26), because one of its bounds is a fixed 10 ms. The nightly rig gets that busy, so the test must be fixed before merge (7bk).

R1: clauses 1–3 MET; clause 4 UNMET (AC12); clause 5 ongoing.
Next: row 7bk (D-180 default A). Then O3 goes into the next combined dev build, merges on your OK, and AC12 is re-measured on a quiet rig.
Current: main is `70c1af13` (#510), plus this fire's record PR. #511 is a draft; no dev build was published (one combined build, your rule).
Nightly: red on #392: `ui-theme-check` (7as) and `basis-gate` (7at).
Bookkeeping thread: **#497** (week of 2026-11-30).
Blocked: L11 waits on attended #435, which needs `sunholo/observe` 0.2.0.
Last design: `design_docs/planned/r1/m4-7av-o3-late-reply.md` (on PR #511).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v0.56.1, Godot 4.7.2, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: designer GLM 5.3, then codex Sol; planner and executor codex Sol; judge Sonnet (Agent tool). Metered $0.27 of $5.
Cadence: armed six-hour driver. A new nightly report on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (attended `feat/captain-command`). Loop clone `../stapledons-godot-iter144` (PR #511); record clone `../stapledons-godot-record144`.
Full history: stapledon-mission-log.md, entry 144.
