# Mission dashboard — Stapledon
Updated 2026-12-18, iteration 186. **LL-6 (cohort influence kernel) BUILT, not published. `sunholo/crew_core` 0.8.0 adds `driftWith`: each week a cohort's trust target settles through `social_dynamics` 0.5.0 `influence` over a fail-closed, id-keyed contact network (seven named `NetError` causes). `contactNet` is the Design network (children listen, never speak); `noInfluence` is the control; 0.7.0's exports return the same bytes. ailang-packages #249 (path dependency); docs, plan and oracle on draft #554. Judge Sonnet 90 PASS, 0 blocking.**

Your calls, first:
- **No new ask this iteration.** One finding in `loop-world-minds-cohorts.md` (on #554): **OQ-C1**, at the Design self weight 0.6 a cohort's target moves only when its contacts lean 2.4 bands the other way, and in 256 cases it never did. 0.4 would move one at a 1.06-band gap. Default: keep 0.6 (rare, dramatic flips).
- **Lanes need an attended fix:** codex refuses (sign-in expired or revoked; log in again on the Studio); Ollama Cloud GLM and Kimi are at their weekly limit. The design quorum ran on Neon alone in both rounds; six rounds since 184 at N−2 or worse.
- **D-215 (open):** publish social_dynamics 0.5.0? crew_core 0.8.0 (#249) waits on it too.
- **D-216 (open):** charge the 1,000 km survey orbit's drag (about 0.64 g a year)? **A** charge it (recommended), **B** uncharged (default).
- **Sim pins (attended):** `play/loop-lab` still pins relativity/observe/worlds below 0.15.0 / 0.10.0 / 0.7.0; crew_core 0.8.0 and social_dynamics 0.5.0 follow D-215.
- **The inherited red:** `script-gate-lint` on the unguarded `hole-model` / `hole-picture` `--script` gates in attended `mk/loop-pictures.mk`; #549–#554 share that base.
- **D-189**, **D-199**, **D-188**; older asks unchanged. OQ-U1/OQ-U3 (#553) and OQ17 (#552) still open to overrule.

**What changed since iteration 185:**
- Main unchanged at `e0954cbd`. LL-6 split out of `loop-world-minds.md` (kernel still blocked). Two quorum rounds ($0.18): a duplicate-id fast path (fixed by the designer, [Q186]); two never-run commands (run green by the controller, fix applied verbatim, [C186]).
- Planner fell through to OpenRouter Kimi ($0.40). Executor Neon wrote all four milestones, then hit its 30-minute cap; the controller verified everything outside the sandbox (264/264 both engines).
- Judge's five killable survivors die on four new rows (268/268).

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: LL-7 (Real chart M2: radio over the registry). World-minds kernel waits on the parent's round-2 objections; WM6 (sim uses `driftWith`) waits on D-215 and the pins.
Current: #554 draft `08294d09` (fast tier in progress at record time); #553 draft `2650a079`; #552; #551 (red, inherited lint); #550; #549; #544; #545; #543; #532 draft + record; #511. ailang-packages #249 `e370cb8` (unpublished, D-215), #248 (published), #247 (published), #246 (unpublished, D-215), #232 (crew_core 0.7.0).
Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire: designer Opus 5.5 via claude-sub (two runs); planner OpenRouter Kimi K3.1 Pro (155,948 tok, $0.40); executor agy Neon (590,300 tok, $7.85 list-equivalent); judge Sonnet via the Agent tool (130,512 tok). Metered $0.58 of $5.
Cadence: two-hour driver; google bucket about 20 % of the week before this fire; codex unavailable (sign-in).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched. Side clones: `../stapledons-godot-iter186` (#554), `../ll6-iter186` (#249 package clone and agy mirror), `../ll6-iter186-judge` (judge), `../stapledons-godot-iter185` (#553), `../ll5-iter185`, `../stapledons-godot-iter184` (#552), `../ll4-iter184`, `../stapledons-godot-iter183` (#551), `../stapledons-godot-iter181` (#549, #550), `../stapledons-godot-iter158` (record).
Full history: stapledon-mission-log.md, entry 186.
