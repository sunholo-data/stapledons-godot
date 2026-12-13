# Mission dashboard — Stapledon
Updated 2026-12-13, iteration 169. **W16-2 (the F9 playtest log exporter) is planned and its first milestone is built on draft PR #544, stacked on #543.** Packaged builds now keep a Godot log file; the sim and AI bridges keep the last 100 events as codes and ids only; and a secret guard that gives the same verdict as `tools/evidence_secret_guard.sh` will block an upload carrying a key value, even inside the screenshot's bytes (`34cec17a` + `5d167bca`, judge MiniMax M3 93 PASS). Nothing visible yet: the F9 key, the `📤 F9` button and the toasts come in M2, and you see them on the combined `--dev` build at W16-5.

Your calls, first:
- **Nothing new.** The uploader will inherit Godot's environment (no `env -u CLOUDSDK_CONFIG`), as the design says; I overruled the plan on that. Whether your gcloud login can write `playtest-logs/` is still to be seen (the toast will say).
- **`data/ai/routing.json`** (from W16-1 M2) has one `plate` entry outside the Wave-16 file grant, still flagged for your veto.
- **PRs #543 and #544** (drafts): reviewed together on the combined `--dev` build at W16-5; no separate install.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction.
- **D-187, D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged.

**What changed since iteration 168:**
- Plan `design_docs/planned/r3/wave16-w16-2-sprint.md`: M1 logging, rings and guard; M2 F9, bundle, upload, toasts; M3 `make pull-playtest-log`.
- `project.godot` file logging (5 logs); `SimBridge`/`AiRelay` trace rings (allow-listed codes and ids); `ui/playtest_exporter.gd` with `PlaytestSecretGuard`; `tests/test_playtest_exporter.gd` 99/0.
- AC4b (read-only): `gs://stapledons-voyage-dev-builds` has public access prevention enforced and no `allUsers` binding.
- Gates: `ai-relay`, `ai-godot` and `no-twitch-test` keep only their base failures; `ci-fast` rc 0; fast tier green on `34cec17a`.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-2 M2 (F9 key and button, bundle, fixture-tested upload, toasts), then M3, then W16-3 to W16-5. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #544 draft at `4d5dbf55`; PR #543 draft at `ef7746f3`; PR #532 draft + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 15 red on `4a2a3afe`, all filed; no newer night.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: codex over its daily ration; Ollama cloud over its weekly limit (its probe still said ok: fleet ticket `probe-false-green:pi-ollama-429-rc0`). Planner Kimi K3.1 Pro on OpenRouter ($0.47), executor Claude Sonnet 5.5 (claude CLI), judge MiniMax M3 (pi, $1.09). Metered $1.56 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `10596284`, clean; the loop did not touch it. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (executor, branch `mission/stapledon-iter169` = #544 head; its `runtime/` holds v1.0.0, not the CI pin), `../stapledons-godot-iter160-c1` (judge, rc.5, detached `34cec17a`), `../stapledons-godot-iter165-judge` (base checks, detached `ef7746f3`), `../stapledons-godot-iter165`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 169.
