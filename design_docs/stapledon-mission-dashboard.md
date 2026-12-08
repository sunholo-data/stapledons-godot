# Mission dashboard — Stapledon
Updated 2026-12-08, iteration 154. **Main's nightly is red again, now on Wave-3 code. The loop traced it to two lines and is asking whether it may fix them.** It built nothing (D-168 C).

Your calls, first:
- **D-181** (new): the nightly has failed on 7 targets two nights running (`10a770f7`, `195d2b85`). The R3-REASONS map UI from Wave-3 #522 puts two numbers on screen that don't go through a display binding: the finder's "138 of 138 candidates" (`ui/finder_overlay.gd:229`) and the reason card in the commit dialog (`ui/galaxy_map.gd:538`). Nothing the player sees is wrong; the audits reject the code path. A: the loop binds them next fire, with no change to the text on screen. B (default): your attended session fixes it. C: accept them as known findings. Recommended: A.
- **D-180** (open): O3 (#511) is ready for you to try in the next combined dev build, and it merges on your OK. **Also say if you want row 7bm.**
- **The loop has no product row left.** Name the next loop-suitable row if you want it working rather than idling.

**What changed since iteration 153:**
- Rows 7as and 7at are **confirmed fixed**: `ui-theme-check` and `basis-gate` pass on both nights.
- New red, row 7bn: `ui`, `playable-voyage-test`, `display-audit-comms`, `display-audit-monitor-controls`, `scene-session-audits`, `display-audit-interlude`, `display-audit-crew`. Removing either line in a scratch clone turns its target green; the parent `ba90e9d3` is green.
- `ai-loopback` failed once on `10a770f7`, passed 4 of 4 local runs and passed on the second night: a flake, not filed.

R1: clauses 1–3 MET; clause 4 UNMET (AC12); clause 5 ongoing.
Next: on D-181 A the loop builds 7bn; otherwise record-only until a ruling. O3 goes into the next combined dev build, then AC12 is re-measured on a quiet rig.
Current: main is `195d2b85`, plus this fire's record PR. #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; red on 7 targets (row 7bn) on `10a770f7` and `195d2b85`.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v0.56.1, Godot 4.7.2, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: judge Sonnet (Agent tool) only, 91 PASS; no designer, planner or executor. Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (`main`, clean). Record clone `../stapledons-godot-iter154`. No other side clones.
Full history: stapledon-mission-log.md, entry 154.
