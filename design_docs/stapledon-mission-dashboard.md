# Mission dashboard — Stapledon
Updated 2026-12-16, iteration 178. **W16-2 M6 built on draft #544 (row 7ce): the F9 playtest upload no longer fails about one time in a thousand with a bogus "local error" (status 125). The wrapper and gcloud both tried to set up gcloud's process group and raced; gcloud now accepts that the wrapper already did it. Measured: 9 of 3,000 runs failed before, 0 of 3,000 after.** New checks also cover the signal-mask restore, inherited masks, a stopped gcloud and the alarm's TERM-then-KILL order. Judge Sonnet: 91 PASS.

Your calls, first:
- **D-199 (was D-196 on the record branch):** raise the nightly limit to 10,800 s (A, recommended), let the loop-lab session trim the night (B), or no change (C, the default). New: the night on `631bbc31` (same code as the over-limit night) finished inside 9,000 s with about 600 s to spare, so the cut depends on host load.
- **Ledger ids:** your attended D-196 to D-198 on main reused an id this branch had open (its nightly ask, now D-199). Open asks live only on the unmerged record branch #532, so main cannot see them; that is why D-185 to D-189 and D-196 collided. Merging #532, or recording under D-199 onward, avoids more.
- **D-189:** your play-loop ruling against Wave 16's remaining Godot UI (W16-3 M3/M4). Default **B**: held. Also re-record the five main rulings that reuse ids open here (D-185 to D-189) with `mission_answer.sh`, D-200 onward.
- **D-188 (record branch):** loop-lab direction vs W16-4/W16-5 (default C; W16-4 held).
- **PRs #543, #544, #545** (drafts): reviewed together on the combined `--dev` build at W16-5; **#532**: one dev-build look covers Stay a while, readouts, GR heat, port correction.
- **D-187, D-186 (Wave-9 confirm), D-185 (R2-2b), D-183, D-184, D-181, D-182, D-180**: unchanged.
- **Host:** the Studio restarted about 12:57 on 2026-12-15; the nightly (an Aqua launch agent) did not run until a GUI login, which came at 08:43 today, so no nightly ran last night. The mission Go cache is 64 GB and never cleaned automatically.

**What changed since iteration 177:**
- #544: plan `bc2f12f0`, M6 code `296040f2` (exporter suite 229 → 235 checks plus an opt-in 3,000-run stress; fast tier success).
- Record: row 7ce (a)–(d) closed; row 7cf filed (one surviving mutation, a single stress batch); D-196 → D-199; eval `eval_W16-2-M6_round_1_sonnet.json`.
- Main `7661f8b9`: four attended ledger rows (D-196 to D-198). No directive.

R1: clauses 1–3 MET; clause 4 UNMET (AC12: O3 on #511 waits on your dev-build OK); clause 5 ongoing.
Next: D-199 A → the loop raises the bound next fire; otherwise row 7cf (small, the last headless W16-2 item), then record-only fires under D-168 C.
Current: main `7661f8b9` (fast tier success); #544 draft at `296040f2`; #545 draft at `0c506996` (stacked on #544, now two milestones behind it); #543 at `ef7746f3`; #532 draft + record; #511 at `4d87f9c5`.
Nightly: #392 open; last report 15 red on `631bbc31` (inside the bound); none since the reboot.
Bookkeeping thread: **#547** (week of 2026-12-14).
Latest release: none since `v0.3.2-m2-journey`; newest dev tag `v0.4.0-dev.37-living-bridge`. Pins: AILANG v1.0.0 (runtime), Godot 4.7.2, relativity 0.14.1, crew_core 0.6.1, social_dynamics 0.4.1.
Lanes this fire: controller Opus 5.5; planner codex `gpt-6.3-astra`; executor codex `gpt-6.2-sol` (OpenAI subscription); judge Sonnet 5.5 via the Agent tool (subscription). Metered $0 of $5.
Cadence: armed six-hour driver. A ruling, a directive, a changed nightly result on #392 or an unread mission-inbox message wakes the next fire.
Canonical checkout: attended `backup/dispatch-review-20261212` at `b81aaa26`, clean; untouched. Side clones: `../stapledons-godot-iter158` (record), `../stapledons-godot-iter165-exec` (#544 head), `../stapledons-godot-iter177-judge` (judge, detached `296040f2`), `../stapledons-godot-iter172` (detached `631bbc31`), plus older `iter160-c1`, `iter165-judge`, `iter165`, `iter160-judge`.
Full history: stapledon-mission-log.md, entry 178.
