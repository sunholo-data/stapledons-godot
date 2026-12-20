# Mission dashboard — Stapledon
Updated 2026-12-20, iteration 195. **LL-21 M2 part 1 is in your game: #565 merged into `play/loop-lab` (`f5f4309d`).** Six of the eleven old compatibility switches are now simply the current rule (D-224): the radiator project and its `u` key are gone, and beacons, the chart action, the voyage view, survey speeds and fading sweep evidence are always on. Current games are byte-identical (fingerprint unchanged). Independent judge 89 PASS.

Your calls, first:
- **No new ask this iteration.** What you might notice: nothing in play. The `u` key was already dead in current games (D-197); now it is gone from the code too.
- **Lanes need an attended look (third fire running):** the executor's primary, agy Neon, has not finished a run in three fires (soft-denials in 193 and 194; the 30-minute cap here while its own `play-quick` ran on a loaded rig). Each time it did real work first; codex Sol finished the rest. The planner is still pinned to codex `gpt-6.3-astra`, against a project note from 2026-10-03 not to use Astra for Codex agents.
- **Rig load:** load average 15–27 all fire (other missions' suites, a local model). `play-quick` took up to 30 minutes instead of 8, so this fire landed three of M2's eight slices.
- **D-189**, **D-199**, **D-188**; older asks unchanged.

**What changed since iteration 194:**
- LL-21 M2 planned (codex Astra, eight runs, 34 verification rows) and its first three slices built (agy Neon S1a, codex Sol S1b and S2) and landed.
- Measured: fingerprint `a529491958e80445` and every golden unchanged; `play-quick` ok (118 named checks); `loop-chart-test` 62/62; CI 3/3 green on the PR head.
- The judge asked for two stronger tests (the sweep's pull on the minds estimate; the fast and slow survey keys); both added and re-drilled.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next:
- LL-21 M2 part 2: S3 (sweepCards), S4 (holeHunt, counselRules, societyRules, contactRules), S5 (the `Setup` type to 11 fields, CONTRACT.md, the OR-11 guard); then M3 (`destRank`, the old catalogue ids).
- LL-18 follow-ups; LL-9 and LL-8 follow-ups, WM6, LL-7b; then LL-19, LL-20, LL-10, LL-22, LL-23.

Current PRs:
- Drafts: #552, #550, #545, #544, #543, #532 (draft + record); open: #511.

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire:
- Designer: not needed (M2 already designed).
- Planner: codex `gpt-6.3-astra` (266,817 tok).
- Executor: agy Neon (run A, cap after S1a), then codex `gpt-6.2-sol` (four runs, 453,522 tok).
- Judge: Sonnet via the Agent tool, three rounds (150,738 tok).
- Metered: $0 of $5.

Cadence: two-hour driver; google bucket 40 % of the week (pace line 73.5 %).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones: `../stapledons-godot-iter195` (#565, merged), (verify and judge clones deleted), `../stapledons-godot-iter158` (record).
Full history: stapledon-mission-log.md, entry 195.
