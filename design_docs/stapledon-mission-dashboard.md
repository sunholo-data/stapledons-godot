# Mission dashboard — Stapledon
Updated 2026-12-19, iteration 190. **LL-7 is in your game: #556 merged into `play/loop-lab` (`6ba50159`).** `make play` now defaults to `STARS=reach-100pc-2`: the radio gate over all 302,808 stars and the far field past 326 ly. An ordinary game looks the same so far (the dish hears nothing new at the Sol opening). **`sunholo/crew_core` 0.8.0 is published** (`driftWith`, cohorts sway each other through social_dynamics 0.5.0). Independent judge 92 PASS on both.

Your calls, first:
- **No new ask this iteration.** D-218 (the fast loop tier) was seen: it is what let #556 land inside this fire, 30 minutes from push to green instead of about 4 hours.
- **D-217 (search and advisors):** its headless milestones are not yet in the loop's queue; they will be groomed in at a later fire.
- **Lanes need an attended fix:** codex refuses (sign-in expired); Ollama Cloud GLM and Kimi are unreachable.
- **A design question from LL-7, not yet a ledger ask:** should the dish listen longer at rest, so that radio hearing shows up in an ordinary game?
- **D-189**, **D-199**, **D-188**; older asks unchanged.

**What changed since iteration 189:**
- Main `57a29c00`: your D-218 and the loop nightly (#558). `play/loop-lab` took #557 (fast tier), counsel and the lone-hole hunt, then #556.
- #556 needed a second merge-up: one textual conflict (`mk/loop-tui.mk`) and one semantic (`record.Run` gained `holeHunt` and `counselRules`; RG-8's literal updated). Chart 19/19, firewall PASS (31 controls), `play-quick` ok (113), hunt and counsel ok; CI 3/3 green.
- crew_core 0.8.0: path dependency → registry social_dynamics 0.5.0; 268/268 on both engines, no quality gates; published from ailang-packages #249 (`bc1f00d`).

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: WM6 (the sim's `drift` → `driftWith`, pinning crew_core 0.8.0 and social_dynamics 0.5.0); LL-7's two follow-ups; then LL-8.
Current PRs:
- Drafts: #554, #553, #552, #551, #550, #549, #545, #544, #543, #532 (draft + record), #511.
- ailang-packages: #249 (crew_core 0.8.0, published, open), #246 (social_dynamics 0.5.0, published, open), #247, #248, #244, #245.

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire: executor agy Neon (one run, success); judge Sonnet via the Agent tool (85,000 tok); no designer, planner or quorum needed. Metered $0 of $5.
Cadence: two-hour driver; google bucket 27.0 % of the week (pace line 54.3 %).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones: `../ll6-iter186/pkgs` (#249), `../stapledons-godot-iter188` (#556, merged: deletable once checked), `../stapledons-godot-iter158` (record), and older ones as listed in entry 188.
Full history: stapledon-mission-log.md, entry 190.
