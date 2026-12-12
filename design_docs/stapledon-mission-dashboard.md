# Mission dashboard — Stapledon
Updated 2026-12-12, iteration 168. **W16-1 is fully built on draft PR #543 (M1–M4). M4 wires the orbital and close-up paintings to the new `plate` AI kind through one shared request: one stable key per star and regime (or per body), JPG and PNG both paint, one bridge deadline, and any failure keeps the procedural picture and shows `Retry AI paint` with the reason, so "Painting scene…" can no longer stick (`3d6d34cc` + `461bad54`, judge MiniMax M3 81 PASS).** You will see it on the combined `--dev` build at W16-5: the orbital paint button turns into `✦ Retry AI paint` after a failure, and the close-up gets a Retry button beside its vista.

Your calls, first:
- **`data/ai/routing.json`** (from M2) has one `plate` entry, reusing the image model `gemini-nano-banana-3`. The file is outside the Wave-16 file grant, so it is flagged for your veto.
- **PR #543** (draft): reviewed on the combined `--dev` build at W16-5; no separate install.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction.
- **D-187, D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged. M4 changed no model id and no protocol field.
- **Row 7bx** (Earth-feed live painting): yours to schedule, unchanged; M4 left the `feed` kind and `ui/earth_feed.gd` alone.

**What changed since iteration 167:**
- New `ui/plate_paint_request.gd`: canonical ids (`orb_…`/`cls_…`, full-slug hash), the one pending request, outcomes matched on its own `req`, the deadline `AiBridge.TIMEOUT_MS["plate"]`, and a late result for a timed-out key held until Retry.
- `ui/orbital_visual_plate.gd` and `ui/body_closeup_inspector.gd`: `feed` → `plate`, JPG/PNG blobs, Retry (cache first, then at most one new request).
- `bridge/ai_relay.gd` `plate_notes` + `on_refused`, called from `SimBridge._finish`: a refused or cancelled plate request ends only its own wait; nothing new reaches the sim.
- Gates: `test_inner_outer_ui` 130/0 (base 69/0), `kerr-exoplanet-arrival` 163/0 (base 113/0), `ai-relay`/`ai-godot` keep only their base (D-187) failures, `ci-fast` rc 0, `make -k ai-test` red only on the four D-187 targets.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-2 (F9 playtest snapshot and log exporter), which needs its own sprint-plan section first; then W16-3 to W16-5. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #543 draft at `ef7746f3` (fast tier success on `3d6d34cc`); PR #532 draft + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 15 red on `4a2a3afe`, all filed; no newer night yet.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: codex over its daily ration, so executor Claude Sonnet 5.5 (claude CLI, 75k output tok) and judge MiniMax M3 (pi, re-routed off Sonnet for generator ≠ judge, $1.70). Metered $1.70 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended work in progress on `backup/dispatch-review-20261212` (local HEAD ahead of the pushed `3a4fbc06`, untracked `voyage-r0` reports); the loop did not touch it. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (#543 executor, branch `w16-1-m4` = #543 head; its `runtime/` holds v1.0.0, not the CI pin), `../stapledons-godot-iter160-c1` (M4 judge, detached `3d6d34cc`), `../stapledons-godot-iter165-judge` (base/rc.5 checks, detached `3d6d34cc`), `../stapledons-godot-iter165`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 168.
