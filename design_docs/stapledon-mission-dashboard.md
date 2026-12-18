# Mission dashboard — Stapledon
Updated 2026-12-18, iteration 187. **The inherited red on `play/loop-lab` is fixed on PR #555, not yet merged.** `script-gate-lint` had failed since the rogue-hole renders landed. `hole-picture` and `hole-model` ran Godot `--script` unwrapped, so a render that never parsed read as success. Measured on a fresh clone without `make import`: 40 `SCRIPT ERROR` lines, rc 0. Both now run through `$(SCRIPT_GATE)`. One file changed, baseline unchanged. Judge Sonnet 94 PASS, 0 blocking.

Your calls, first:
- **No new ask this iteration.** #555 merges itself on green CI (D-211, about 3–4 h). After that, the tranche's PRs (#549, #551–#554) can go green once rebased.
- **A candidate row for you:** the hole targets assume `make import` has run once after clone. A missing import now fails loudly instead of silently. Adding an `import` prerequisite is your call, because it changes the recipe.
- **Lanes need an attended fix:** codex refuses (sign-in expired or revoked); Ollama Cloud GLM and Kimi are at their weekly limit.
- **D-215 (open):** publish social_dynamics 0.5.0? crew_core 0.8.0 (#249) waits on it too.
- **D-216 (open):** charge the 1,000 km survey orbit's drag (about 0.64 g a year)? **A** charge it (recommended), **B** uncharged (default).
- **Sim pins (attended):** `play/loop-lab` still pins relativity, observe and worlds below 0.15.0, 0.10.0 and 0.7.0.
- **D-189**, **D-199**, **D-188**; older asks unchanged. OQ-C1 (#554), OQ-U1/OQ-U3 (#553) and OQ17 (#552) are Design defaults you can overrule.

**What changed since iteration 186:**
- Main unchanged at `e0954cbd`. The red was picked ahead of LL-7 because it blocks every loop merge.
- Executor Neon (agy): 2 min, 8 turns. The controller checked outside any sandbox:
  - the lint, rc 2 at the base and rc 0 on the fix;
  - real size-16 renders of both views through the gate;
  - the old form's rc 0 on a parse failure, as a negative control;
  - `play-quick`, ok.
- Judge Sonnet: 6 mutation drills, all caught.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: merge #555 on green, rebase the tranche PRs, then LL-7 (Real chart M2: radio over the registry).
Current PRs:
- #555 `83b702c9`, CI in progress.
- Drafts: #554 `08294d09`, #553, #552, #551, #550, #549, #545, #544, #543, #532 (draft + record), #511.
- ailang-packages: #249 (unpublished, D-215), #246 (unpublished, D-215), #232 (crew_core 0.7.0).

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire:
- Executor: agy Neon (61,095 tok, $0.41 list-equivalent).
- Judge: Sonnet via the Agent tool (52,315 tok).
- No designer, planner or quorum ran. Metered $0 of $5.
Cadence: two-hour driver; google bucket 21 % of the week (pace line 47.9 %); codex unavailable (sign-in).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones:
- `../stapledons-godot-iter187` (#555) and `../stapledons-godot-iter187-judge`;
- `../stapledons-godot-iter186` (#554), `../ll6-iter186`, `../ll6-iter186-judge`;
- `../stapledons-godot-iter185` (#553), `../stapledons-godot-iter184` (#552), `../stapledons-godot-iter183` (#551), `../stapledons-godot-iter181` (#549, #550);
- `../stapledons-godot-iter158` (record).
Full history: stapledon-mission-log.md, entry 187.
