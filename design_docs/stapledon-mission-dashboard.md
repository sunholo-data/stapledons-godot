# Mission dashboard — Stapledon
Updated 2026-12-14, iteration 175. **The F9 playtest upload can no longer hang the game (W16-2 M4, draft PR #544).** Before, gcloud's 60 s limit killed gcloud but not a helper it left holding the output, so the upload, and quitting while one was in flight, could wait as long as that helper lived. Now the whole process group is killed, on the limit and after a normal exit. `make pull-playtest-log` also refuses a leftover folder instead of nesting into it. Judge Opus: 81 FAIL round 1 (it found the normal-exit case), 88 PASS round 2.

Your calls, first:
- **D-189:** your play-loop ruling against Wave 16's remaining Godot UI (W16-3 M3 Contact workspace, M4 parked modals). Default **B**: held. **Also re-record the four rulings now on main by hand as D-185, D-186, D-187 and D-188** (each `fleet` provenance, each reusing an open id on the record branch) with `mission_answer.sh` under new ids (D-190 onward).
- **D-188 (record branch):** loop-lab direction vs W16-4/W16-5 (default C). The loop held W16-4 this fire because it adds new rules to the live sim.
- **PRs #543, #544, #545** (drafts): reviewed together on the combined `--dev` build at W16-5; **#532**: one dev-build look covers Stay a while, readouts, GR heat, port correction.
- **D-187, D-186 (Wave-9 confirm), D-185 (R2-2b), D-183, D-184, D-181, D-182, D-180**: unchanged.
- **Host:** the mission Go cache (`~/.cache/ailang-mission-go`) is 53 GB and never cleaned automatically.

**What changed since iteration 174:**
- Plan `d90740ba` (Kimi K3.1 Pro), code `405d02cd` + `74dcc035` (Claude Sonnet 5.5), test fix `7e74eabf`, sprint JSON `863143e9`; rows 7by closed, 7bz (a)(d) closed, follow-ups row 7cc.
- Gates outside any sandbox: playtest-exporter 205/0 (three cold runs), pull-playtest-log 195/0, uid/script-gate/python guards, `ci-fast` rc 0 on `405d02cd` and `74dcc035`.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: D-189 / D-188 decide the rest of Wave 16. Until then routable headless work is thin (row 7cc, 7bz (b)/(c)).
Current: main `3e2aa627`; #544 draft at `863143e9`; #545 draft at `0c506996` (stacked on #544); #543 at `ef7746f3`; #532 draft + record; #511 at `4d87f9c5`.
Nightly: #392 open; 15 red on `5fddc6c5`, the same set as 2026-12-11, all filed.
Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: codex over its daily ration; planner Kimi K3.1 Pro (Ollama cloud), executor Sonnet 5.5 (subscription), judge Opus 5.5 via the Agent tool (subscription). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (executor, now `mission/stapledon-iter169` = #544 head), `../stapledons-godot-iter160-c1` (judge, detached `74dcc035`), plus older `iter172`, `iter165-judge`, `iter165`, `iter160-judge`.
Full history: stapledon-mission-log.md, entry 175.
