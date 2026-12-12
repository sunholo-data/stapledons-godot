# Mission dashboard — Stapledon
Updated 2026-12-12, iteration 167. **Wave 16 continues on draft PR #543. W16-1 M3 is built: the AI service can now read a JPEG painting. A `plate` reply is decoded as JPEG or PNG from its own bytes (Gemini's "thought" previews skipped), stored as a matching `.jpg`/`.png` cache entry, and a live plate request goes over Gemini Net. Portraits and avatars are unchanged, byte for byte (`de4079e1` + `99492c31`, judge MiniMax M3 91 PASS).** Nothing visible changes yet: M4 wires the orbital and close-up panels to request, load and retry the paintings.

Your calls, first:
- **`data/ai/routing.json`** (from M2) has one `plate` entry, reusing the image model `gemini-nano-banana-3`. The file is outside the Wave-16 file grant, so it is flagged for your veto.
- **PR #543** (draft): reviewed on the combined `--dev` build at W16-5; no separate install.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction.
- **D-187, D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged. M3 changed no model id.
- **Row 7bx** (Earth-feed live painting): yours to schedule, unchanged.

**What changed since iteration 166:**
- `ai/reply.ail`: `jpegSize` (SOF0–SOF2), `parsePlateImage` (skips thought parts, sniffs JPEG/PNG magic); `parseGeminiImage` stays PNG-only.
- `ai/provider.ail` `okImage`: `.jpg`/`image/jpeg` or `.png`/`image/png` from the decoded bytes.
- `ai/service.ail` `liveImageAt`: one live image dispatcher (plate → Gemini Net) shared by the service and `make ai-loopback`.
- The loopback lane now runs a plate job end to end (16:9 2K OPAQUE, one charged usage line); `ai-loopback-mutants` 8 killed.
- Gates: `ai-pkg-test` 73/73, `strict-ai` rc 0, `ci-fast` rc 0; `ai-adapter`/`ai-stub` keep only their base (D-187) failures, outputs byte-identical to base.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-1 M4 on #543 (orbital and close-up paint lifecycle), then W16-2 to W16-5. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #543 draft at `39f921a6` (fast tier success on `de4079e1`); PR #532 draft + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 15 red on `4a2a3afe`, all filed; no newer night yet.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: codex over its daily ration, so executor Claude Sonnet 5.5 (claude CLI, 46k output tok) and judge MiniMax M3 (pi, re-routed off Sonnet for generator ≠ judge, $0.89). Metered $0.89 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: clean, on the pushed `backup/dispatch-review-20261212` (`3a4fbc06`, attended R3-DISPATCH work plus a combined review build with W16-1 M1–M2); the loop did not touch it. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (#543 executor, branch `w16-1-m3` = #543 head), `../stapledons-godot-iter160-c1` (M3 judge, detached `de4079e1`), `../stapledons-godot-iter165-judge`, `../stapledons-godot-iter165`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 167.
