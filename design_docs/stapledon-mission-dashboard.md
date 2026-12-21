# Mission dashboard — Stapledon

Updated 2026-12-21 · iteration 203 · [bookkeeping #574](https://github.com/sunholo-data/stapledons-godot/issues/574)

**LL-19 exposure report: 4 of 6 milestones built on draft [#573](https://github.com/sunholo-data/stapledons-godot/pull/573).** The report covers which listening worlds could have heard Earth and the ship, and when.
- New this iteration: `sunholo/observe` 0.12.0 is published ([ailang-packages #252](https://github.com/sunholo-data/ailang-packages/pull/252)). It computes the photon rate a laser delivers and how wide its beam spreads. The game now uses it for Earth's laser to the ship and for the ship's plans sent home. Independent reviews passed at 93/100 and 86/100.
- A listener counts as hearing only after it has listened long enough. A plan sent home lasts 30 days, so a world that stops listening partway through can miss it.
- No visual or audible change. Nothing merged this iteration.

## Where work stands

- R1 clauses 1–3 met, 4 open, 5 ongoing. AC12 waits on Mark seeing O3 in a combined dev build (#511), then the quiet-rig measurement. No new decision.
- LL-19 next: X3, the report tool. It reads TRAPPIST-1 and Aldebaran from the catalogue and gets its own Make targets and firewall check. Three review notes come first. Then X4, the 12-seed run and the finding.
- Package follow-up: three auto-generated contract checks in observe's microlens module fail under `ailang test` but not at publish. Reported to AILANG.
- Then LL-20 (alien temperament) and LL-22 (saving Earth). LL-21 M3a waits on attended Tern round 2 (#570).

## Operations

- Two-hour schedule. The record continues on draft #532.
- Claude Opus controller, Gemini Neon implementation (two runs), Sonnet judge (two runs). No designer or planner needed; the plan is from iteration 202.
- Metered use $0 of $5. Google subscription for the implementation, at 56% of the weekly allowance.
- [Full record](stapledon-mission-log.md) · [iteration index](stapledon-mission-index.md)
