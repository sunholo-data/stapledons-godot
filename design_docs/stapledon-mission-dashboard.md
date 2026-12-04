# Mission dashboard — Stapledon
Updated 2026-12-04, iteration 146. Row 7bl is **built and judged** on draft PR #511. O3's test no longer goes red on a busy machine: green **8 of 8** times with 16 busy workers, while the previous version went red 2 of 8 in the same session. When the machine stalls one poll (seen at 51 and 56 ms), the test now accepts it once per arm, provided the poll stays under 80 ms and the next poll is on time. A truly blocking bridge (2 s, or 100 ms on every poll) is still caught. Only test code changed. Judge Sonnet **87 PASS**, nothing blocking.

Your calls, first:
- **D-180** (open, default A in progress): O3 is ready for you to try. Put #511 in the next combined dev build, and it merges on your OK. A skipped tick's 50 ms of ship time is dropped, which keeps replays byte-identical. B: carry that time forward (replays then depend on machine speed). C: hold O3.
- **D-178** (open, blocks nothing): accept that the 9,000 s nightly bound can run into the AILANG eval window (A, recommended, default), or stop late starts (B).
- **D-179** (still OPEN; its default A is done): no action needed.
- **Rows 7bf, 7bg and 7bj** are filed, not authorized (D-168 C).
- **Make the nightly green** (not a ledger decision): 7as (`ui/survey_map_layer.gd` colour override) and 7at (`demos/ship_finish_review.gd:74`).

**What happened this fire:**
- Design (codex Sol): two review rounds blocked it. The loop then ran the reviewers' own experiments instead of arguing. The first showed the original idea was wrong: an earlier slow wake-up does not predict a stalled poll. The second ran 16 loaded runs without stopping at the first failure. It found at most one stall per arm, at most 74.5 ms, always followed by an on-time poll. That data set the rule.
- Build (codex Sol): the 1.3 s fixed limit in the calibration arm became "apply on the first poll after the fixture says it is ready, before 1.45 s". The floor, ceiling and cap are now checked against the watchdog's own copy.
- **Leftovers (new row 7bm, lowest priority):** some checks are only exercised by a scratch script rather than by `make`, and a few test guards survive mutation. 7bm never delays your OK.

R1: clauses 1–3 MET; clause 4 UNMET (AC12); clause 5 ongoing.
Next: O3 (#511, with 7bk and 7bl) goes into the next combined dev build, merges on your OK, then AC12 is re-measured on a quiet rig. Row 7bm only if nothing on a bar clause is routable.
Current: main is `f6cb2634` (#513), plus this fire's record PR. #511 is a draft at `4d87f9c5`; no dev build was published (one combined build, your rule).
Nightly: red on #392: `ui-theme-check` (7as) and `basis-gate` (7at).
Bookkeeping thread: **#497** (week of 2026-11-30).
Blocked: L11 waits on attended #435, which needs `sunholo/observe` 0.2.0.
Last design: `design_docs/planned/r1/m4-7bl-late-reply-residuals.md` (on PR #511).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v0.56.1, Godot 4.7.2, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: designer, planner and executor codex Sol; quorum Fable and Gemini (Kimi and GLM unreachable); judge Sonnet (Agent tool). Metered $0.153 of $5.
Cadence: armed six-hour driver. A new nightly report on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (attended `feat/captain-command`). Loop clone `../stapledons-godot-iter144` (PR #511); record clone `../stapledons-godot-record146`.
Full history: stapledon-mission-log.md, entry 146.
