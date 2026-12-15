# Mission dashboard — Stapledon
Updated 2026-12-15, iteration 177. **W16-2 M5 built on draft #544 (row 7cc): the F9 upload's time-limit wrapper now kills gcloud's leftover helpers before collecting gcloud's exit status, so the kill cannot reach an unrelated program that reused the number; normal-result tests no longer run under the 1 s timeout; the exporter test fails loudly when the exporter cannot load.** Judge Sonnet: 90 PASS. It also found an older bug, confirmed here: about 1 upload in 1,000 fails with a bogus status 125 because two setup calls race (row 7ce).

Your calls, first:
- **D-196:** raise the nightly limit to 10,800 s (A, recommended; the loop does it next fire), let the loop-lab session trim the night (B), or no change (C, the default).
- **D-189:** your play-loop ruling against Wave 16's remaining Godot UI (W16-3 M3/M4). Default **B**: held. **Also re-record the five rulings on main that reuse ids open here (D-185 to D-189)** with `mission_answer.sh` under new ids, D-197 onward.
- **D-188 (record branch):** loop-lab direction vs W16-4/W16-5 (default C; W16-4 held).
- **PRs #543, #544, #545** (drafts): reviewed together on the combined `--dev` build at W16-5; **#532**: one dev-build look covers Stay a while, readouts, GR heat, port correction.
- **D-187, D-186 (Wave-9 confirm), D-185 (R2-2b), D-183, D-184, D-181, D-182, D-180**: unchanged.
- **Host:** the mission Go cache (`~/.cache/ailang-mission-go`) is 56 GB and never cleaned automatically.

**What changed since iteration 176:**
- #544: plan `682dd265`, M5 code `a937c27d` (exporter suite 205 → 229 checks, 0 failures; fast tier success).
- Record: row 7cc (a)–(d), (f) closed; row 7ce filed; eval `eval_W16-2-M5_round_1_sonnet.json`.
- Main unchanged (`631bbc31`); no directive; no new nightly since iteration 176.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: D-196 A → the loop raises the bound next fire; otherwise row 7ce (a) (the `setpgrp` race, a real 0.1 % upload failure) with any later W16-2 touch, or record-only fires under D-168 C.
Current: main `631bbc31` (fast tier success); #544 draft at `a937c27d`; #545 draft at `0c506996` (stacked on #544, now behind it); #543 at `ef7746f3`; #532 draft + record; #511 at `4d87f9c5`.
Nightly: #392 open; 16 red on `a8542e25` (15 real, as filed, plus `bridge-monitors-test` killed by the limit).
Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0-rc.5 (CI and Makefile), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: controller Opus 5.5; planner codex `gpt-6.3-astra`; executor codex `gpt-6.2-sol` (OpenAI subscription); judge Sonnet 5.5 via the Agent tool (subscription). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (#544 head), `../stapledons-godot-iter177-judge` (judge, detached `a937c27d`), `../stapledons-godot-iter172` (detached `631bbc31`), plus older `iter160-c1`, `iter165-judge`, `iter165`, `iter160-judge`.
Full history: stapledon-mission-log.md, entry 177.
