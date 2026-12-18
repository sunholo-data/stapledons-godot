# Mission dashboard — Stapledon
Updated 2026-12-18, iteration 188. **LL-7 (Real chart M2: radio over the registry) is built on PR #556, not yet merged.** `STARS=reach-100pc-2` is now `make play`'s catalogue. A two-stage gate finds every star that could ever hold minds among all 302,808 (exactly `mindsPossible` on seed 7: 3,361 = 3,361). The far field starts past 326 ly. The dish can hear a transmitting gate star or a known world out to about 646 ly, not only inside the telescope's 59 ly. M1 (`reach-100pc`) and `embedded` are byte-identical. **What you would see: nothing new yet.** At the Sol opening with a normal stop the dish hears no extra star, and the scripted game differs from M1 only in its header; hearing needs a long stare or a beacon. Independent judge 80 PASS.

Your calls, first:
- **No new ask this iteration.** #555 merges itself on green CI (D-211). #556 then rebases onto it and merges on green.
- **A design question for the LL-7 follow-up, not yet a ledger ask:** should the dish listen longer at rest, so that radio hearing shows up in an ordinary game?
- **Lanes need an attended fix:** codex refuses (sign-in expired); Ollama Cloud GLM and Kimi are unreachable. The quorum ran with Neon alone for both rounds.
- **D-215 (open):** publish social_dynamics 0.5.0? crew_core 0.8.0 (#249) waits on it too.
- **D-216 (open):** charge the 1,000 km survey orbit's drag (about 0.64 g a year)? **A** charge it (recommended), **B** uncharged (default).
- **Sim pins (attended):** `play/loop-lab` still pins relativity, observe and worlds below 0.15.0, 0.10.0 and 0.7.0.
- **D-189**, **D-199**, **D-188**; older asks unchanged. OQ-R1..R5 (#556), OQ-C1 (#554), OQ-U1/OQ-U3 (#553) and OQ17 (#552) are Design defaults you can overrule.
- **Candidate row (from 187):** the hole targets assume `make import` has run once after clone.

**What changed since iteration 187:**
- Main unchanged at `e0954cbd`. #555 still in CI.
- Design: Opus wrote the design doc (`loop-real-chart-radio.md`). Two quorum rounds blocked, both fixed. Round 1 found a double observation, fixed by the designer; round 2 rested on four premises the controller measured true, and their fixes went in verbatim.
- Plan: OpenRouter Kimi, four slices.
- Build: Neon (agy), two 28-minute runs. The controller checked outside any sandbox:
  - chart tests 16/16 and strict VM = interpreter;
  - firewall, and fixture goldens unchanged;
  - `loop-real-chart` with the exact RG-12 radiocheck;
  - probe game 28.2 s against a 29.2 s baseline, 4.8 GB RSS;
  - `gateExact`, `play-quick` and `play-replay`.
- Judge Sonnet: 80 PASS. Follow-ups:
  - the end of a transmitting era is untested (fixture lifetimes are 1e9 years);
  - `gateExact` is in no gate.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: merge #555 on green, rebase and merge #556, then the LL-7 follow-ups (a finite-era RG row, `gateExact` in a gate), then the next tranche row.
Current PRs:
- #556 `7c8da721`, CI pending; #555 `83b702c9`, CI in progress.
- Drafts: #554 `08294d09`, #553, #552, #551, #550, #549, #545, #544, #543, #532 (draft + record), #511.
- ailang-packages: #249 (unpublished, D-215), #246 (unpublished, D-215), #232 (crew_core 0.7.0).

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire:
- Designer: Opus via claude-sub, two runs.
- Planner: OpenRouter Kimi (136,420 tok, $0.26).
- Executor: agy Neon, two runs (955,903 tok, $11.75 list-equivalent).
- Judge: Sonnet via the Agent tool (96,704 tok).
- Quorum: $0.16.
- Metered $0.42 of $5.
Cadence: two-hour driver; google bucket 22.0 % of the week at pick (pace line 50.3 %); codex unavailable (sign-in).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones:
- `../stapledons-godot-iter188` (#556) and `../stapledons-godot-iter188-judge`;
- `../stapledons-godot-iter187` (#555) and `../stapledons-godot-iter187-judge`;
- `../stapledons-godot-iter186` (#554), `../ll6-iter186`, `../ll6-iter186-judge`;
- `../stapledons-godot-iter185` (#553), `../stapledons-godot-iter184` (#552), `../stapledons-godot-iter183` (#551), `../stapledons-godot-iter181` (#549, #550);
- `../stapledons-godot-iter158` (record).
Full history: stapledon-mission-log.md, entry 188.
