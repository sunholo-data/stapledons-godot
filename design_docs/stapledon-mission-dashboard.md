# Mission dashboard — Stapledon
Updated 2026-12-09, iteration 159. **The crew's work readouts now come from the live sim, and a strained drive makes a black-hole approach cost more heat (R2-2b M2, draft PR #532, judge Sonnet 88 PASS).** At protocol 2.21 the sim sends the readouts (course, drive, comms, Archive) when a game starts and whenever they change. A GR entry costs 3 heat with a strained drive, 2 otherwise. With M1 (Stay a while), R2-2b's sim half is complete. Fast tier green; it waits on your look at a dev build.

Your calls, first:
- **PR #532**: a dev-build look at Stay a while (crew console, at rest, one week, then a hold) and, in a game that starts at Sgr A*, the crew's heat dropping by 2 on approach. Merge rule 4: it changes what the player sees.
- **Worth knowing (no ask):** the crew pack had no heat resource, so GR heat costs did nothing in play. A 2.21 game that starts in GR now gives the crew the ship's radiator headroom (4 units). The judge said keep it. A Sol game that later enters GR still has none (that is crew-lab work).
- **D-185**: OQ1 decay from each system's last pass (A, recommended) or from the voyage's first day (B, default, built); OQ2 send the course penalty now (C, default and recommended) or hold it (D). Unchanged.
- **D-183, D-184** (nightly reds in attended files), **D-181, D-182** (rows 7bn, 7bo) and **D-180** (a one-line confirm): unchanged.

**What changed since iteration 158:**
- Main moved to `61874105` (Wave-7 #533, Wave-8 #534); merged into PR #532 first, no conflicts.
- PR #532 M2: the `work` section, the GR heat cost, `make work-effects-mirror-test` (113 checks against the console's own calculation), the stay replay re-recorded from a 2.21 start (arm64 and x86_64 identical on CI).
- The nightly on `bfdb3b95` read 9 red, as predicted (rows 7bn, 7bq–7bs); `slice-a-test` was 17/0 here too.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 waits on your dev-build OK, then a quiet-rig re-measure); clause 5 ongoing.
Next: R2-2c (the course correction at rest, R2-2b's M3).
Current: main is `61874105`, plus PR #532 (draft, `3592fe77` + record). #511 is at `4d87f9c5`, unchanged.
Nightly: #392 open; 9 red on `bfdb3b95`.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1, audio 0.6.0 (`tools/audio` only).
Lanes this fire: executor codex `gpt-6.2-sol` (273k tok); judge Sonnet (Agent tool) 88 PASS; no designer or planner (doc and plan existed). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched (`main`, clean). Side clones `../stapledons-godot-iter158` (record and build) and `../stapledons-godot-iter159-judge` (judge).
Full history: stapledon-mission-log.md, entry 159.
