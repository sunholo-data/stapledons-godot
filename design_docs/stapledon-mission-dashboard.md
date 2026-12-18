# Mission dashboard — Stapledon
Updated 2026-12-18, iteration 189. **Your D-215 = A is done: `sunholo/social_dynamics` 0.5.0 (the group-influence rule) is published** with SD-1..SD-8, SD-10..SD-13b and SD-17..SD-19 (170/170 on both engines, no quality gates). SD-9, SD-14, SD-15 and SD-16 come with the WM1/WM2 kernel; the package CHANGELOG and README say so. Independent judge 91 PASS before publishing. **#556 (LL-7) now includes the latest `play/loop-lab`** (one conflict, keeping both sides' tests) and its CI is running; it merges itself on green (D-211).

Your calls, first:
- **No new ask this iteration.** D-215 and D-216 were seen and acknowledged: D-216's drag charge goes in with the view bank kernel (LL-12).
- **D-217 (search and advisors):** seen on main; its headless milestones are not yet in the loop's queue. They will be groomed in at a later fire.
- **Lanes need an attended fix:** codex refuses (sign-in expired); Ollama Cloud GLM and Kimi are unreachable. agy soft-denied a file read this fire, after it had finished its edits.
- **A design question from LL-7, not yet a ledger ask:** should the dish listen longer at rest, so that radio hearing shows up in an ordinary game?
- **Sim pins (attended):** `play/loop-lab` still pins relativity, observe and worlds below 0.15.0, 0.10.0 and 0.7.0.
- **D-189**, **D-199**, **D-188**; older asks unchanged.

**What changed since iteration 188:**
- #555 (the lint red fix) merged into `play/loop-lab` at 19:16Z. Main is `f296e45f` (your D-217).
- social_dynamics 0.5.0 published from ailang-packages #246 (`c228ec0a`). The Publish gate row V31 is on #551.
- #246's red `crew` job is inherited, as the judge confirmed: ailang-packages `main` holds crew_core 0.6.1 while the registry has 0.7.0.
- #556: merged with `play/loop-lab` (`05d5d134`); chart tests 19/19, parity ok, firewall PASS, `play-quick` ok.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: merge #556 on green; publish crew_core 0.8.0 (#249) against the new social_dynamics; LL-7's two follow-ups; then LL-8.
Current PRs:
- #556 `05d5d134`, CI pending.
- Drafts: #554, #553, #552, #551 (`04083d7e`), #550, #549, #545, #544, #543, #532 (draft + record), #511.
- ailang-packages: #246 (published 0.5.0, open), #249 (crew_core 0.8.0, next), #247, #248, #244, #245.

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire: executor agy Neon (one run, soft-denied after its edits); judge Sonnet via the Agent tool (55,887 tok); no designer, planner or quorum needed. Metered $0 of $5.
Cadence: two-hour driver; google bucket 24.0 % of the week (pace line 52.6 %).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones: `../ailang-packages-iter189` (#246), `../stapledons-godot-iter188` (#556), `../stapledons-godot-iter183` (#551), `../stapledons-godot-iter158` (record), and older ones as listed in entry 188.
Full history: stapledon-mission-log.md, entry 189.
