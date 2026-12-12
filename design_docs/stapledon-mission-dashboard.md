# Mission dashboard — Stapledon
Updated 2026-12-12, iteration 166. **Wave 16 continues on draft PR #543. W16-1 M2 is built: the orbital and close-up paintings have their own AI image kind, `plate`, up to the bridge: a validated cache key, a route, a stage/regime/star prompt, a 16:9 2K opaque picture config and the image queue slot. A request the bridge rejects is now cancelled at once instead of waiting (`0e29c854` + `7f27cc08`, judge Sonnet 88 PASS).** Nothing visible changes yet: M3 decodes the JPEG reply, and M4 wires the two panels.

Your calls, first:
- **`data/ai/routing.json`** gains one `plate` entry, reusing the image model `gemini-nano-banana-3`. The file is outside the Wave-16 file grant. The plan names it as needed (the service refuses a routing table missing a kind), and it is flagged here so you can veto it.
- **PR #543** (draft): reviewed on the combined `--dev` build at W16-5; no separate install.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction.
- **D-187**: the plate golden carries the production image model, and the old portrait/avatar/feed pins are untouched. In the judge's reading, that does not decide D-187. **D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged.
- **Row 7bx** (Earth-feed live painting): yours to schedule, unchanged.

**What changed since iteration 165:**
- `sim/ai.ail` + `ai/key.ail`: kind/purpose `plate`; the stage must match its index (`arrival`…`first_exchange` → `0`…`5`); id `orb_`/`cls_` + stem + 8 hex.
- `ai/prompt.ail` `platePrompt`; `ai/sprite_sheet.ail` 16:9 2K OPAQUE; `bridge/ai_bridge.gd` priority 2, 120 s.
- `bridge/ai_relay.gd`: a bridge rejection cancels with `provider_error` (feed keeps its old drop).
- Gates: `ai-settings` 126/0, `ai-pkg-test` 70/70, `earth-feed-test` 74/0, `ci-fast` rc 0; `ai-godot` 92/2 and `ai-relay` 61/4 → 62/4 with the same failing names as base (the D-187 pins).

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-1 M3 on #543 (plate JPEG/PNG reply, Gemini Net transport), then M4, then W16-2 to W16-5. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #543 draft at `d1407d33` (fast tier success on `0e29c854`, `7f27cc08` and `d1407d33`); PR #532 draft + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 15 red on `4a2a3afe`, all filed (the `sim` red is fixed).
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: as configured (over ration: google). Executor codex (216k tok); judge Sonnet (Agent tool, 116k tok); designer and planner not needed. Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout (`main`): **holds uncommitted attended R3-DISPATCH work** (dispatch-consequences design, sprint and 14 modified files); the loop did not touch it. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (#543 M2 executor), `../stapledons-godot-iter165-judge` (#543 head, survivors), `../stapledons-godot-iter160-c1` (M2 judge, detached `0e29c854`), `../stapledons-godot-iter165`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 166.
