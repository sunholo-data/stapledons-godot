# Mission dashboard — Stapledon
Updated 2026-12-13, iteration 171. **W16-2 is built end to end on draft PR #544. Its last piece is M3: on the Studio, `make pull-playtest-log` fetches the newest F9 snapshot from the private dev bucket into `.godot/tmp/playtest-latest`, but only after the repo's secret guard has checked every byte, the screenshot included.** A bundle with a key value in it, a bad pointer, a missing tool, a host with no key values to check against, or a hung gcloud is refused, and the previous copy stays exactly as it was. Both playtest suites now run in `make test`, not in `ci-fast`.

Your calls, first:
- **Nothing new.** Whether your gcloud login can write `playtest-logs/` shows up on your first F9 in the W16-5 build; the toast will say. Nobody has run a real pull yet; the first one is yours or the W16-5 controller's.
- **`data/ai/routing.json`** (from W16-1 M2) has one `plate` entry outside the Wave-16 file grant, still flagged for your veto.
- **PRs #543 and #544** (drafts): reviewed together on the combined `--dev` build at W16-5; no separate install.
- **PR #532**: one dev-build look covers Stay a while, the work readouts, GR heat and the port correction.
- **D-187, D-186, D-185, D-183, D-184, D-181, D-182, D-180**: unchanged.
- **Host:** the controlplane says this mission's Go cache (`~/.cache/ailang-mission-go`) is 40 GB and is never cleaned automatically.

**What changed since iteration 170:**
- `tools/pull_playtest_log.sh` (jq, no Python; unchanged evidence guard with `--require-candidates`; 120 s alarm per gcloud call), `tests/test_pull_playtest_log.sh` (190 checks, fake gcloud and fake `mv`), `mk/playtest.mk`.
- Judge Claude Opus 5.5 (Agent tool): 84 PASS, then 92 PASS after one fix (the previous copy could be deleted if the publish and the restore both failed).
- Row 7bz: the parking folder name can clash with a stale one; an interrupted cleanup can leave a `.playtest-prior.*` folder; the 120 s default has no test.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: W16-3 (the phase-aware Contact workspace and the orbital first-contact reply): planner first, then M1. W16-4 and W16-5 follow. C3c on #532 waits behind Wave 16.
Current: main `4a2a3afe`; PR #544 draft at `a64105cf`; PR #543 draft at `ef7746f3`; PR #532 draft + record; #511 at `4d87f9c5`, unchanged.
Nightly: #392 open; 15 red on `4a2a3afe`, all filed; no newer night.
Bookkeeping thread: **#523** (week of 2026-12-07).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: codex over its daily ration; OpenRouter over ration, so the judge re-routed to Opus. Executor Claude Sonnet 5.5 (claude CLI), judge Claude Opus 5.5 (Agent tool). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `10596284`, clean; the loop did not touch it. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (executor, branch `mission/stapledon-iter169` = #544 head), `../stapledons-godot-iter165-judge` (judge, detached `a64105cf`), `../stapledons-godot-iter160-c1`, `../stapledons-godot-iter165`, `../stapledons-godot-iter160-judge`.
Full history: stapledon-mission-log.md, entry 171.
