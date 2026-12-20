# Mission dashboard — Stapledon
Updated 2026-12-20, iteration 194. **LL-21 M1 is in your game: #564 merged into `play/loop-lab` (`3de0522d`).** The loop lab now records one current rule set (D-224). Each run file names its kernel (`loop-kernel-0.2.0`) and a rules fingerprint, and a run from any other kernel is refused with a plain message instead of being replayed wrongly. Current games are byte-identical past the version line. Independent judge 91 PASS.

Your calls, first:
- **No new ask this iteration.** What you will notice: `make play-replay` on any run recorded before tonight says it came from an older kernel (its transcript still reads as played). The setup ids are now `sol`, `test-dilemma` and `canon-*`; `standard` and `hole-*` are refused.
- **Lanes need an attended look:** agy (the executor's primary) died on a permission refusal for the second fire running (`write_file` here, `read_file` in 193), each time after finishing real work; codex Sol built the rest cleanly. GLM and Kimi stayed unreachable for the quorum (fifth fire). Also: the driver pins the planner to codex `gpt-6.3-astra`, while a project note from 2026-10-03 says not to use Astra for Codex agents; recent fires have used it as configured.
- **D-189**, **D-199**, **D-188**; older asks unchanged.

**What changed since iteration 193:**
- LL-21 designed (Opus; quorum round 1 revised [Q194], round 2's fix applied under the carve-out [C194]: only canonical setups are recorded), planned (codex Astra, eight runs) and built (agy Neon for S0, then codex Sol for S1–S4): OR-1..OR-17.
- Measured: Sol and canon goldens identical past the version line; `play-quick` ok (119, 479 s against 437 s before); strict VM = interpreter (`loop-chart-parity`); real-chart pins unchanged; CI 3/3 green.
- `play/loop-lab` also took your Wave-2 integration (#563: View Bank M9–M10, World Minds WM2+WM6, Tech T1–T2s, Landing M3–M4, Search H10–H15) earlier today.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next:
- LL-21 M2 (fold the 11 kernel switches; the fingerprint must not move), then M3 (`destRank`, the old catalogue ids).
- LL-18 follow-ups; LL-9 and LL-8 follow-ups, WM6, LL-7b; then LL-19, LL-20, LL-10, LL-22.

Current PRs:
- Drafts: #552, #550, #545, #544, #543, #532 (draft + record); open: #511.

Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire:
- Designer: Opus via `claude-sub` (two runs).
- Quorum: Neon ($0.05) and Astra (round 1); Astra alone (round 2).
- Planner: codex `gpt-6.3-astra` (190,170 tok).
- Executor: agy Neon (run A, soft-denied after S0), then codex `gpt-6.2-sol` (six runs, 844,789 tok).
- Judge: Sonnet via the Agent tool (100,750 tok).
- Metered: about $0.05 of $5.

Cadence: two-hour driver; google bucket 40 % of the week (pace line 70 %).
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched.
Side clones: `../stapledons-godot-iter194` (#564, merged), (verify and judge clones deleted), `../stapledons-godot-iter158` (record).
Full history: stapledon-mission-log.md, entry 194.
