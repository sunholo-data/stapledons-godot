# Mission dashboard — Stapledon
Updated 2026-12-09, iteration 157. **Main's nightly on `789603dd` went red on 11 targets, 5 of them new. The loop fixed the two that broke in the AILANG rc.5 migration (`hello-pin`, `ai-adapter`) in PR #531, judge Sonnet 88 PASS. It filed the other three new ones, which sit in your files or need a publish.** The fix also stops `make publish-dev`'s strict export check from failing on the old relativity 0.12.0 cache witness.

Your calls, first:
- **D-183**: sunholo/audio 0.6.0 no longer type-checks on rc.5, so `sound-synth-check` is red (row 7bq). The fix, audio 0.6.2, is already merged in ailang-packages but was never published. A: the loop publishes it and pins `tools/audio`. Default B: your R2-SOUND session does it.
- **D-184**: two attended changes broke nightly tests. Since #528, M no longer opens the chart in `ship-console-test` (row 7br): was that intended? Since Wave-4, the commit dialog's reason card is used after it is freed (row 7bs). Recommendation C: the loop fixes 7bs only. Default B: your sessions fix both.
- **D-180** (re-opened in iteration 156): confirm A in one line if it is your ruling. Nothing waits on it.
- **D-181** (finder numerals, row 7bn) and **D-182** (helm commit with the 100 pc registry, row 7bo): unchanged. On 7bo, the nightly actually read `comms-station` 42/0, `slice-a` 17/0 and `ui` 205/0, so its predicted red did not show (one night's log).

**What changed since iteration 156:**
- #530 (R2-2 gate wiring) merged. The 2026-12-08 nightly ran on `789603dd`: 11 red. In brief: 2 fixed by #531, 3 new rows (7bq–7bs), 6 already row 7bn.
- PR #531: protocol 2.20 now reports relativity 0.14.1 (2.8–2.19 keep 0.12.0, so no golden changes); the AI refusal test grants the caps the game's launch grants. `ci-fast`, `make sim` and 10k replays are green.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 waits on your dev-build OK, then a quiet-rig re-measure); clause 5 ongoing.
Next: R2-2b (W2/W4 into the live sim), design doc first, unless D-183 or D-184 gets an A or C.
Current: main is `789603dd`, plus PR #531. #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; last red on 11 targets on `789603dd`; after #531, expect 9.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: planner and executor codex `gpt-6.2-sol`; judge Sonnet (Agent tool) 88 PASS; no designer (no design doc needed). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (`main`, clean, 4 behind origin). Side clones `../stapledons-godot-iter157` (record and build) and `../stapledons-godot-iter157-judge` (judge).
Full history: stapledon-mission-log.md, entry 157.
