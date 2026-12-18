# Mission dashboard — Stapledon
Updated 2026-12-18, iteration 184. **LL-4 (view bank M2, imaging) BUILT AND PUBLISHED. `sunholo/observe` 0.10.0 adds `imaging` (OB-218..OB-232: disc resolution, the lens image's pixels and time, the WholeDisc class, light-curve turns, ground resolution, orbit drag, the float, de-orbit and wind), reusing relativity 0.15.0's `bubble` for float density and drag. ailang-packages #247; docs, plan and oracle on draft #552. Judge Sonnet 90 PASS, 0 blocking.**

Your calls, first:
- **D-216 (new):** the view bank said the 1,000 km survey orbit's drag "costs under a milligram a year". Re-derived, it is about **0.64 g a year** (1.7 mg a day). **A** charge it like any other mass spend (recommended), **B** keep it uncharged as station keeping under departure 8 (default).
- **OQ17 (`loop-view-bank.md`, on #552):** a Sun-lens look holds 10 minutes in play, which gives Lalande 21185 about 134 px. Should a look be able to hold longer for a sharper picture?
- **Sim pins (attended):** `play/loop-lab` still pins relativity/observe below 0.15.0 / 0.10.0; view bank M3 (LL-12) needs the pin.
- **The inherited red:** #549 and #551 fail `script-gate-lint` on the unguarded `hole-model` / `hole-picture` `--script` gates in attended `mk/loop-pictures.mk`. #552 shares that base, so expect the same.
- **D-215** (publish social_dynamics 0.5.0 with today's tests), the World minds caps on #551, **D-189** (re-record list; D-217 onward free), **D-199**, **D-188**; older asks unchanged.

**What changed since iteration 183:**
- Main unchanged at `e0954cbd`. Three quorum rounds ($0.685): parent BLOCKED twice (fixed the lens caption, zoom key, replay claim) → imaging split out as `loop-view-bank-imaging.md` → its narrow fixes applied verbatim [C184].
- Re-deriving the tables caught a 1,000× slip in the drag figures (µg/mg for mg/g), now D-216.
- Executor lane: Gemini 4 Neon (agy) soft-denied a file read and wrote nothing; codex gpt-6.2-sol built it instead.
- New: observe 0.10.0 on the registry, ailang-packages #247, draft #552 against `play/loop-lab`.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: LL-5 (worlds 0.7.0 `history.upheavalsIn`) or LL-6 (crew_core 0.8.0 `driftWith`). View bank M3+ waits on the parent's two round-2 objections and the sim pin.
Current: #552 draft `a962950a` (fast tier running at record time); #551 draft `413bdd7a` (red, inherited lint); #550 draft `1deff8ed`; #549 draft `4d100fac`; #544; #545; #543; #532 draft + record; #511. ailang-packages #247 `22e7177` (published), #246 `3f18251` (unpublished, D-215).
Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins on main: AILANG v1.0.0, Godot 4.7.2.
Lanes this fire: designer Opus 5.5 via claude-sub; planner codex gpt-6.3-astra (114,403 tok); executor agy Neon failed → codex gpt-6.2-sol (176,927 tok); judge Sonnet via the Agent tool (102,416 tok). Metered $0.685 of $5 (quorum only).
Cadence: two-hour driver; google bucket about 20 % of the week after this fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched. Side clones: `../stapledons-godot-iter184` (#552), `../ll4-iter184` (#247 package clone and scratch), `../ll4-iter184-judge` (judge clones), `../stapledons-godot-iter183` (#551), `../stapledons-godot-iter181` (#549, #550), `../stapledons-godot-iter158` (record).
Full history: stapledon-mission-log.md, entry 184.
