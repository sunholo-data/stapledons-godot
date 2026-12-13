# Mission dashboard — Stapledon
Updated 2026-12-13, iteration 170. **W16-2 M2 is built on draft PR #544: F9, or the new `📤 F9` button at the top right, saves a playtest snapshot (screenshot, key-free game state, the last 100 sim/AI events, the end of the Godot log), scans every byte for key values, and only then uploads it to the private dev bucket in the background.** The toast says whether it uploaded or why not (no gcloud, not signed in, permission denied, timeout), and the local copy is always kept. It does nothing in headless or automation runs and refuses while the AI settings panel is open.

Your calls, first:
- **Nothing new.** Whether your gcloud login can write `playtest-logs/` shows up on your first F9 in the W16-5 build; the toast will say.
- **`data/ai/routing.json`** (from W16-1 M2) has one `plate` entry outside the Wave-16 file grant, still flagged for your veto.
- **PRs #543 and #544** (drafts): reviewed together on the combined `--dev` build at W16-5; no separate install.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction.
- **D-187, D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged.

**What changed since iteration 169:**
- `ui/playtest_exporter.gd`: the exporter (bundle, scrub, guard, two-copy upload with a 60 s alarm, toasts, join at teardown); `demos/ship_consoles.gd`: F9 and the button, hidden during display-audit recordings.
- Tests: `test_playtest_exporter` 190/0; `no-twitch-test` NT6 proves headless F9 writes nothing (the ten standing failures are unchanged).
- Judge Claude Opus 5.5 (Agent tool): 84 PASS, then 91 PASS after two fixes (Contact state was always empty; the teardown join was unproven).
- Row 7by: the alarm does not stop child processes that hold gcloud's pipe (the benchmark uploader shares this); `local error` needs adding to the design's reason list.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-2 M3 (Studio `make pull-playtest-log`, guard before read, `make test` wiring), then W16-3 to W16-5. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #544 draft at `5020b37f`; PR #543 draft at `ef7746f3`; PR #532 draft + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 15 red on `4a2a3afe`, all filed; no newer night.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: codex over its daily ration; OpenRouter over ration, so the judge re-routed to Opus. Executor Claude Sonnet 5.5 (claude CLI), judge Claude Opus 5.5 (Agent tool). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `10596284`, clean; the loop did not touch it. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (executor, branch `mission/stapledon-iter169` = #544 head; its `runtime/` holds v1.0.0, not the CI pin), `../stapledons-godot-iter165-judge` (judge, detached `eec370cc`), `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter165`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 170.
