# Mission dashboard — Stapledon
Updated 2026-12-09, iteration 158. **Stay a while now works in the live sim (R2-2b M1, draft PR #532, judge Sonnet 91 PASS).** Until today the crew console's Stay a while button sent an intent the sim rejected as `bad_intent` for the whole tick. Now, at rest, the crew works one day at a time, a hold stops the stay, and the ship and home clocks move together. The fast tier is green. It needs your look on a dev build before it merges.

Your calls, first:
- **PR #532**: a dev-build look at Stay a while (crew console, at rest, one week; then a hold). Merge rule 4: it changes what the player sees.
- **D-185** (new): two questions from R2-2b's design before M2 (the work readouts). OQ1: should a readout's decay count from the system's last pass (A, recommended) rather than the voyage's first day (B, default)? OQ2: the sim sends the course penalty before the commit card shows it (C, default and recommended) or holds it back (D).
- **D-183, D-184** (nightly reds in attended files), **D-181, D-182** (rows 7bn, 7bo) and **D-180** (a one-line confirm): unchanged.

**What changed since iteration 157:**
- #531 (rc.5 nightly fixes) merged as `bfdb3b95`.
- R2-2b design doc: Opus 5.5 (GLM and Kimi lanes were out of Ollama quota). The quorum blocked twice. Round 2's two verbatim fixes were applied under the narrow-refinement carve-out. The course correction became its own row, **R2-2c**.
- PR #532: protocol 2.21, the `stay_a_while` intent, eight refusals, `make stay-test` in `test` and `ci-fast`, and a new replay `stay_at_stop` (arm64 and x86_64 identical on CI).

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 waits on your dev-build OK, then a quiet-rig re-measure); clause 5 ongoing.
Next: R2-2b M2 (the work readouts, on D-185's defaults), then R2-2c.
Current: main is `bfdb3b95`, plus PR #532 (draft). #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; expect 9 red after #531 (rows 7bn, 7bo, 7bq–7bs).
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: designer Opus 5.5 (rotation fall-through over two 429 lanes); planner and executor codex `gpt-6.2-sol`; judge Sonnet (Agent tool) 91 PASS. Metered $0.09 of $5 (Gemini quorum seats).
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (`main`, clean). Side clones `../stapledons-godot-iter158` (record and build) and `../stapledons-godot-iter158-judge` (judge).
Full history: stapledon-mission-log.md, entry 158.
