# Mission dashboard — Stapledon
Updated 2026-12-20, iteration 197. **Your D-232 B ruling is in: main's nightly no longer runs the loop-lab suites. #569 merged into `main` (`7d344f17`, CI green).** The nightly launcher asks `make test` for `LOOP_SUITES=off`: make test's eight loop targets and `sim/loop/` inside `make sim` drop out, and a guard fails the night if one comes back. `ci-fast`, `make test` by hand, release CI and `play/loop-lab` (where the loop nightly runs them, D-218) keep every loop suite. The 9,000 s bound stays. Independent judge 90 PASS.

Your calls, first:
- **No new ask this iteration.** Nothing in play changes; nothing visual or audible.
- **D-180 … D-187**: older asks unchanged.

**What changed since iteration 196:**
- Row 7cd LANDED: `Makefile` switch, `tools/nightly_trim_guard.sh`, `tools/suite_profile.sh closure`, the opt-in in `tools/rig_nightly.sh` passed through `tools/rig_check.sh`, a new `tools/test_rig_nightly.sh` control.
- Measured: `make sim`'s package test 1,630 s → 1,252 s with the 921 non-loop tests identical; the loop targets were 347 s of last night's 7,879 s. The first trimmed night (A10) is read next.
- The design quorum blocked twice, both on real defects (the guard would have broken play's `make test`; the switch would have reached play's rig runs). Revision 2 put the switch in main's nightly launcher only.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next:
- A10: the first trimmed nightly on main (wall time, no loop targets).
- LL-21 M3 (`destRank`, the old catalogue ids; a kernel bump and re-pin).
- LL-23 (H5, H7, H15); LL-18 follow-ups; LL-9 and LL-8 follow-ups, WM6, LL-7b; then LL-19, LL-20, LL-10, LL-22.

Current PRs:
- Drafts: #552, #550, #545 (held after M2, D-231), #544, #543, #532 (draft + record); open: #511.

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire:
- Designer: Opus, two runs (127,189 output tok, subscription). Planner: codex Astra (131,992 tok).
- Executor: agy `gemini-4-neon-high`, one run, finished (list-price equivalent $2.32, subscription).
- Judge: Sonnet via the Agent tool, one round (74,483 tok).
- Quorum: Kimi and GLM seats out of ollama weekly quota; Gemini timed out in round 2.
- Metered: about $0.05 of $5.

Cadence: two-hour driver; google bucket 47 % of the week.
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones: `../stapledons-godot-iter158` (record); the iter197 work and judge clones deleted after the merge.
Full history: stapledon-mission-log.md, entry 197.
