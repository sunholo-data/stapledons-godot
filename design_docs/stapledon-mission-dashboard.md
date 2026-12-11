# Mission dashboard — Stapledon
Updated 2026-12-11, iteration 165. **Your Wave-16 tranche is under way. W16-1 M1 is built on draft PR #543: in the app a key you save now wins over an env key; Remove falls back to the env key and re-checks it; a new key clears a latched "service down"; and the live AI child is fenced from Vertex/ADC (`ea48f119` + `898931cf`, judge Sonnet 88 PASS).** Before the build, the Wave-16 design doc went through two pick-time quorum rounds (revision 3 is on #543). Two changes came out of them: the Earth feed's live painting moved out of Wave 16 to row 7bx (attended), and the AI goldens are hand-edited, never re-recorded, so D-187 stays your call.

Your calls, first:
- **PR #543** (draft): the settings key card gains a "saved key · overrides env" line, and Remove shows whenever a saved key exists. You see it on the combined `--dev` build at W16-5; no separate install.
- **Row 7bx** (new, not a ledger ask): unblocking live Earth-feed painting means live spend on a Do-not-touch file. Yours to schedule.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction. It now includes main through Wave-15 and the tranche (`578a9c37`).
- **D-187**: your Wave-16 doc's V6 recorded a live HTTP 200 for `gemini-nano-banana-3`, which bears on option A. **D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged.

**What changed since iteration 164:**
- `ui/settings/ai_settings.gd`: env first only in automation, headless runs or `STAPLE_AI_KEY_PRECEDENCE=env`; otherwise the saved key, then env.
- `bridge/ai_session.gd` + `bridge/ai_bridge.gd`: a changed effective key calls `reset_failures()`; `LIVE_WRAP` adds `GOOGLE_GENAI_USE_VERTEXAI=false` and `CLOUDSDK_CONFIG=/nonexistent`.
- `test_ai_settings` 105 → 125 checks, 0 failures; `ai-godot` 91/2 and `ai-relay` 59/4, with the same failing names as base (D-187 pins).
- Design doc r2/r3 and the W16-1 plan (four milestones, about 630 LOC) on #543.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-1 M2 on #543: the `plate` image kind, its route, prompt and bridge admission, and cancel-on-drop. Then M3, M4, and W16-2 to W16-5. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #543 draft at `898931cf` (fast tier success, run 48868794990) + sprint JSON; PR #532 draft at `578a9c37` + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 16 red on `ea98e78c`. The next run is the first on main with #540, Wave-14 and Wave-15.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5, Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: as configured (over ration: openrouter, google). Designer Opus 5.5 (claude CLI); planner codex (232k tok); executor codex (159k tok); judge Sonnet (Agent tool, 64k tok); quorum Fable 5.2 + Astra seats (Kimi, GLM unreachable). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout untouched by the loop (`main`, clean). Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165` (#543 doc and plan), `../stapledons-godot-iter165-exec` (#543 head), `../stapledons-godot-iter165-judge` (judge, detached at `ea48f119`), `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 165.
