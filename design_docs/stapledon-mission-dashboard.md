# Mission dashboard — Stapledon
Updated 2026-12-15, iteration 176. **Main's nightly now runs out of its 9,000 s limit before it finishes (row 7cd).** Since the loop-lab merge (#546), `make sim` also runs the loop kernel's tests and `make test` gained the loop targets. Last night (`a8542e25`, a busy host) hit the limit at 00:00 UTC: `bridge-monitors-test` was stopped mid-run (listed red, nothing in it failed) and 13 targets never completed, including the loop lab's own `loop-test` and `loop-tui-test`. No build: the limit is your ruling. Judge Sonnet: 84 PASS.

Your calls, first:
- **D-196 (new):** raise the nightly limit to 10,800 s (A, recommended; the loop does it next fire), let the loop-lab session trim the night (B; e.g. `loop-test` repeats two steps `make sim` already runs), or no change (C, the default).
- **D-189:** your play-loop ruling against Wave 16's remaining Godot UI (W16-3 M3/M4). Default **B**: held. **Also re-record the five rulings on main that reuse ids open here (D-185 to D-189)** with `mission_answer.sh` under new ids, D-197 onward (main's D-190 to D-195 do not collide).
- **D-188 (record branch):** loop-lab direction vs W16-4/W16-5 (default C; W16-4 held while your loop-lab words send new rules to the kernel).
- **PRs #543, #544, #545** (drafts): reviewed together on the combined `--dev` build at W16-5; **#532**: one dev-build look covers Stay a while, readouts, GR heat, port correction.
- **D-187, D-186 (Wave-9 confirm), D-185 (R2-2b), D-183, D-184, D-181, D-182, D-180**: unchanged.
- **Host:** the mission Go cache (`~/.cache/ailang-mission-go`) is 55 GB and never cleaned automatically.

**What changed since iteration 175:**
- Main: loop-lab #546 merged (`78db8e55`); your attended rows D-189 to D-195 (all `verdict=fleet`, not acted on by the loop).
- Record: row 7cd, ask D-196, D-189's re-record list amended; eval `eval_MISSION-ITER-176_record_sonnet.json`.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: D-196 A → the loop raises the bound next fire; otherwise row 7cc (a)/(b), W16-2 test hardening on #544.
Current: main `631bbc31` (fast tier success); #544 draft at `863143e9`; #545 draft at `0c506996` (stacked on #544); #543 at `ef7746f3`; #532 draft + record; #511 at `4d87f9c5`.
Nightly: #392 open; 16 red on `a8542e25` (15 real, as filed, plus `bridge-monitors-test` killed by the limit); run cut at 8,994.6 s.
Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: controller Opus 5.5; judge Sonnet 5.5 via the Agent tool (subscription); no designer, planner or executor (no build). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter172` (detached at `631bbc31`, rc.5 runtime staged; this fire's measurements), `../stapledons-godot-iter165-exec` (#544 head), `../stapledons-godot-iter160-c1` (judge, detached `74dcc035`), plus older `iter165-judge`, `iter165`, `iter160-judge`.
Full history: stapledon-mission-log.md, entry 176.
