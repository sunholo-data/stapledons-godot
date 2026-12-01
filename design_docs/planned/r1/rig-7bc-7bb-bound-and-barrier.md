# Rows 7bc+7bb: raise the rig/full bound to 9,000 s and replace top-target-j2's overlap with a barrier (D-177, answer A)

**Status:** Planned (designer note, mission iteration 137, 2026-12-01, at HEAD `ee8e207d`). No code has landed; awaiting the sprint plan.
**Release:** r1. **Milestone:** none (merge tooling; charter rows 7bc and 7bb, ruled as **one tooling row**).
**Priority:** P1. Three nights running, `rig/full` was cut at 7,200 s with targets unrun (D-177), and the same red nights carry a flaky control that blocks the merge gate's `make test`.
**Implements:** ledger [D-177](../../stapledon-mission.md) answer **A**, verbatim: *"raise RIG_TEST_S from 7,200 to 9,000 s (row 7bc) and replace top-target-j2's overlap timing with a barrier (row 7bb), ahead of D-168 B, as one tooling row (fast tier, independent judge, D-166 C applies)"* (Mark, attended 2026-12-01). Charter rows [7bc](../../stapledon-mission.md) and [7bb](../../stapledon-mission.md).
**Depends on:** the current 7,200 s bound of [rig-watchdog-7200.md](../../implemented/r1/rig-watchdog-7200.md) (D-126 C) and the M1a profiler plus its hygiene row ([rig-profile-secret-hygiene.md](../../implemented/r1/rig-profile-secret-hygiene.md), 7aw) — both on main. No sim, package, physics, scene or player-visible change. Per D-166 C this is a test/tooling row: fast tier plus an independent judge suffice.
**Estimated LOC:** ~25 shell lines in three files, measured against the sites at HEAD (§Design), plus a CHANGELOG entry at landing:
- `tools/rig_check.sh`: 1 changed line (the default and its comment).
- `tools/test_rig_check.sh`: 2 changed lines (the two pins of `bound 7200s`).
- `tools/test_suite_profile.sh`: ~20 lines in one case (a written barrier helper, a jobs knob, two changed assertions).

## Game vision alignment

| Pillar | Relevance | Score | Notes |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | No game code. |
| The Game Doesn't Judge | 0 | 0 | No player-facing copy. |
| Time Has Emotional Weight | 0 | 0 | No clocks. |
| The Ship Is Home | 0 | 0 | No scene. |
| Grounded Strangeness | 0 | 0 | No visuals. |
| We Are Not Built For This | 0 | 0 | No crew. |
| Hard sci-fi authenticity (spec) | 0 | 0 | No physics. |
| **Net** | | **0** | **Go.** Merge-tooling hygiene that Mark ruled directly (D-177 A). No pillar is negative. D-88 A applies: test and audit hygiene does not stop at a 0 net. |

## Problem

1. **The bound equals a busy night's duration (row 7bc).** `tools/rig_check.sh:26` (verified) reads `TEST_S=${RIG_TEST_S:-7200}   # make test is 66-90 min on the Studio; D-126 C (Mark, 2026-10-28)`. Row 7bc's record: iteration 135's night *"was cut at the bound (span 7,199.9 s, rc 143, 734 of 766 lines)"* at mean load 24.77 (max 74.76); iteration 132's quiet night took 7,014.7 s for all 766 lines; iteration 136's took 6,946.1 s. D-177 adds that for three nights the suite *"has been cut off at 7,200 s before about 40 of its targets run"*. What makes short steps wait overnight is **not yet known**; the bound rise is tolerance while the stall is investigated, not a diagnosis.
2. **`top-target-j2` asserts wall-clock overlap under a slow wrapper (row 7bb).** `tools/test_suite_profile.sh:74-79` (verified) writes a fixture `all: p q`, `p q: @$(MAKE) child-$@`, `child-p child-q: @sleep 0.1`, runs it `--jobs 2`, and asserts `s<r && q<e` on the two children's start/end columns — the 0.1 s sleeps must overlap. Per D-177 the profiler wrapper *"takes 0.13–2.9 s to start each one, so the case fails about 1 run in 35 (6 of 207 runs)"* and turned a night's `rig-check-control` red. A slow start, not a bug, fails the case.
3. **The flake did not reproduce on demand.** In this mission's measurements at this checkout, both the barrier and the design below were preceded by 150 idle + 120 loaded runs of each case with **zero** failures (verification log, V11). The production rate (6 of 207) happens under overnight wrapper delays; local runs start children in ~0.1 s (V10). So the acceptance test is the barrier's **determinism plus a forced-delay drill**, not a reproduced flake rate.

## Goals and non-goals

**Goals.**
1. G1: the rig/full watchdog default is 9,000 s everywhere the 7,200 s default is stated or pinned (`tools/rig_check.sh`, `tools/test_rig_check.sh`); the comment cites D-177 A.
2. G2: `top-target-j2` proves concurrency by construction (a barrier with a deadline), not by overlapping 0.1 s sleeps; the attribution assertions (column 7 == `p` / `q`) are kept.
3. G3: both controls (`make rig-check-control`, and `sh tools/test_suite_profile.sh` in full) are green at HEAD after the change, test-first.
4. G4: the case still **fails under a serial make** (`--jobs 1`) — it remains a real `-j2` check, not a tautology.

**Non-goals.**
- Finding the cause of the overnight stall. Row 7bc's open question stays open; D-168 B's record-only default is untouched (this row lands *ahead* of it, per the ruling).
- The other timing-bounded profiler cases row 7bb was widened to in iteration 127 — `load-sampler` (5 s sampler wait) and `sampler-cleanup` (1 s `header.txt` wait). They are a different pattern (fixed-bound waits for the sampler, not a child barrier), they are **not named in D-177**, and the ruling scopes this row to `top-target-j2`. Follow-up under row 7bb, not this sprint.
- The neighbouring `parallel-overlap` case (same sleep-overlap shape). Recommendation in §M2; not settled scope.
- Rows 7ba and 7ay (D-176, a separate row).
- No Python, no new dependencies, no changes to `tools/rig_nightly.sh` or the launchd plist.

## Design, by sub-milestone

### M1 (7bc): the default becomes 9,000 s

Test-first: run `make rig-check-control` red after editing only `rig_check.sh`, then update the pins.

1. `tools/rig_check.sh:26`: `TEST_S=${RIG_TEST_S:-7200}` → `TEST_S=${RIG_TEST_S:-9000}`, comment updated to end `; D-126 C 7,200 (2026-10-28); D-177 A 9,000 (Mark, 2026-12-01)`.
2. Every other place that states or tests the default — the catalog command is `git grep -n '7200\|7,200\|RIG_TEST_S\|TEST_S' -- tools Makefile CLAUDE.md CHANGELOG.md tests .github mk` (V3):
   - `tools/test_rig_check.sh:95` — the `make-test-red` case expects `bound 7200s` in the posted description. Change `7200` → `9000` (the stub reports the script's `$TEST_S`, so the pin must move with the default; the D-126 escape-hatch case `watchdog-override` at lines 100–101 pins an explicit `RIG_TEST_S=60` and is **unchanged** — it keeps guarding that an override still takes effect after the default moves).
   - `tools/test_rig_check.sh:261` — the caller-poison guard greps the stub's posts for `bound 7200s`. Change `7200` → `9000`.
   - `CHANGELOG.md:23` and `:140` — history of D-126 C; **unchanged** (the changelog is append-only; the landing adds a new entry).
   - `tests/fixtures/earth_link/strip.json` — a coordinate (`42.7200…`), false positive; unchanged.
   - `tools/rig_nightly.sh`, `Makefile`, `mk/`, `CLAUDE.md`, `.github` — no occurrence of the default; unchanged.
3. **Interaction with the nightly (measured answer).** `tools/rig_nightly.sh` reads no `RIG_TEST_S`; it calls `rig_check.sh`, which owns the bound. The launchd plist (`tools/launchd/dev.stapledon.rig-nightly.plist`) tries at 22:30, 23:30, 00:30, 04:15, 05:15 and 06:15; `rig_nightly.sh` refuses to **start** during 01:45–04:00 (the AILANG eval window) but never kills a run in progress. Worst case: a rig/full starting 22:30 that hits the new bound ends 01:00 — before the eval window; starting 23:30 it ends 02:00, overlapping the window's start by 15 min of wall time only. The golden half is separately GPU-gated and runs from the later slots, so a bound-hitting night shifts rig/golden at most ~30 min later, and only on nights that reach the bound. Recent spans (6,946.1–7,200 s, row 7bc) leave ≥1,800 s of headroom at 9,000 s.

### M2 (7bb): a barrier for `top-target-j2`

Replace the timing assertion in `tools/test_suite_profile.sh:74-79`; keep the fixture's shape and the two attribution checks.

1. **Signal.** The case writes a helper `barrier-child.sh` into the case temp dir. Each child recipe calls it with its name: it appends `started` to `"$D/barrier/$name.started"` (a marker file per child), then — only for the drilled child, see 4 — sleeps `J2_DRILL_DELAY_S` (default 0) **before** its sleep, then runs the profiled `sleep 0.1`.
2. **Wait with a deadline.** Before its `sleep 0.1`, each child polls for the sibling's marker: up to 150 × 0.1 s = **15 s deadline**, then writes `"$D/barrier/$name.paired"` = 1 (seen) or 0 (deadline). The deadline is ≥5× the worst measured wrapper start (2.9 s, D-177) and ≥3× the drill delay below; a stalled-but-alive sibling still pairs, only a sibling that cannot start misses it.
3. **Assertion.** Replace the final overlap awk with: both `child-*.paired` files exist and contain 1. The attribution asserts stay verbatim: `row child-p | … $7=="p"` and `row child-q | … $7=="q"`.
4. **Drill knob (acceptance, deterministic).** `J2_DRILL_DELAY_S=4` makes child-q signal 4 s late, simulating a slow wrapper start. The old overlap assertion fails this deterministically (child-p's 0.1 s sleep ends ~4 s before child-q's starts); the barrier passes it. This stands in for the unreproducible overnight flake (Problem 3).
5. **Jobs knob (acceptance, negative control).** The case's `run --jobs 2 -- all` becomes `run --jobs "${J2_JOBS:-2}" -- all`. Under `J2_JOBS=1` make runs child-p to completion first; child-p polls to the 15 s deadline with no `child-q.started`, records `paired 0`, and the case **fails** — the serial-fails property from the ruling. Cost is +15 s, paid only in the forced control (default stays `--jobs 2`).
6. **`parallel-overlap` (lines ~85-88) recommendation.** It has the same sleep-overlap shape (`p q: @sleep 0.2`, `--jobs 2`, an overlap awk on the two rows). Evidence: it passed 150/150 idle and 120/120 loaded locally (V11), and 1 of 1 here (V10); row 7bb's widening note names `load-sampler`/`sampler-cleanup`, not it; D-177 names `top-target-j2` only. **Recommendation to the planner: keep it out of this sprint** and fold it into the 7bb-family follow-up if the night's log ever shows it red. Not settled scope either way.

## Acceptance criteria

Every command runs from the repo root at the change's HEAD.

| # | Criterion | Command | Pass condition |
|---|---|---|---|
| A1 | New default and comment | `sed -n '26p' tools/rig_check.sh; git grep -n 'bound 7200s' -- tools \| wc -l` | line 26 reads `TEST_S=${RIG_TEST_S:-9000}` and cites D-177 A; grep count is 0 |
| A2 | Rig-check control green (both pins moved, override case intact) | `make rig-check-control` | rc 0, `rig-check control: N cases, 0 failures` |
| A3 | Profiler control green in full | `sh tools/test_suite_profile.sh` | rc 0, `0 failures` |
| A4 | Determinism, 100 runs idle | `i=0; n=0; d=$(date +%s); while [ $i -lt 100 ] && [ $(( $(date +%s) - d )) -lt 900 ]; do sh tools/test_suite_profile.sh top-target-j2 >/tmp/j2.$i.log 2>&1 && n=$((n+1)); i=$((i+1)); done; echo $n/100` | `100/100` (N=100: had the ~1-in-35 flake survived, P(≥1 failure) = 1-(34/35)^100 ≈ 0.945) |
| A5 | Determinism under bounded load, 30 runs | `for w in 1 2 3 4 5 6 7 8; do yes > /dev/null & done; lp=$(jobs -p); i=0; n=0; while [ $i -lt 30 ]; do sh tools/test_suite_profile.sh top-target-j2 >/tmp/j2l.$i.log 2>&1 && n=$((n+1)); i=$((i+1)); done; kill $lp; echo $n/30` | `30/30` (8 `yes` workers; ~2–5 min, bounded by the loop count) |
| A6 | Forced-delay drill passes | `J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2` | rc 0 (barrier absorbs a 4 s late sibling) |
| A7 | Mutation control: old assertion fails the drill | edit the case's final assertion back to the HEAD^ overlap awk (per `git show HEAD^:tools/test_suite_profile.sh \| sed -n '/top-target-j2/,/;;/p'`), then `J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2; echo rc=$?`; restore | rc ≠ 0 under the mutation (the change, not the drill, is what passes A6) |
| A8 | Negative control: serial make fails | `J2_JOBS=1 sh tools/test_suite_profile.sh top-target-j2; echo rc=$?` | rc ≠ 0 after ~15 s (first child hits the barrier deadline) |
| A9 | Fast tier unaffected | `make ci-fast` | green (this row touches nothing it covers; `rig-check-control` is in `make test` via `mk/m45.mk:56`, noted in that file as deferred from ci-fast) |

## Sub-milestones and estimates

| Sub-milestone | Content | Estimate |
|---|---|---|
| M1 | `rig_check.sh:26` + two pins in `test_rig_check.sh`, test-first; A1, A2 | ~1 h |
| M2 | barrier helper + knobs + assertion swap in `test_suite_profile.sh`; A3–A8 (A4+A5 ≈ 25 min compute) | ~3 h |

Landing: move this doc to `design_docs/implemented/r1/`, add the CHANGELOG entry, close rows 7bc/7bb in the charter per the loop's usual bookkeeping.

## Risks

- **A night stalled past 15 s per child start** turns M2's deadline into a false red. Mitigated: 15 s is ≥5× the worst measured 2.9 s wrapper start, and the failing assertion is named (`paired` file), so the red night tells you which child never paired.
- **The 9,000 s bound pushes rig/golden later** (up to ~30 min, only on bound-hitting nights; §M1.3). rig/golden is GPU-gated off the later launchd slots anyway; accepted by the ruling.
- **A night worse than 9,000 s still cuts.** The bound is tolerance; the stall's cause stays an open row (non-goal). If spans approach 9,000 s, row 7bc's log shows it first.
- **Drill/jobs knobs leak into other cases.** They are read only inside `top-target-j2`'s case body and default to today's behaviour; the control's own hermetic `unset` list needs no change (verified: it unsets `SUITE_TOP_TARGET`, not fixture-local knobs).

## Open questions for Mark

None. Both halves were ruled verbatim (D-177 A); the stall investigation belongs to row 7bc's open question, not to this row.

## Deliverables

1. `tools/rig_check.sh` — default 9,000 s, comment citing D-177 A.
2. `tools/test_rig_check.sh` — the two `bound 7200s` pins at lines 95 and 261 moved to 9000; `watchdog-override` untouched.
3. `tools/test_suite_profile.sh` — `top-target-j2` on the barrier, with `J2_DRILL_DELAY_S` / `J2_JOBS` knobs; attribution asserts kept.
4. This note, moved to `design_docs/implemented/r1/` at landing, plus the CHANGELOG entry.

## Verification log

All at HEAD `ee8e207d` (`git log --oneline -1`), this session unless noted.

| # | Premise | Command | What it printed |
|---|---|---|---|
| V1 | D-177 answer A wording | `awk '/\| D-177 \|/{print substr($0,RSTART,1700)}' design_docs/stapledon-mission.md` | *"ANSWERED — A: raise RIG_TEST_S from 7,200 to 9,000 s …"*, with the 0.13–2.9 s wrapper start and 6-of-207 flake |
| V2 | Row 7bc spans | `awk '/7bc\. \[/{print substr($0,RSTART,1500)}' design_docs/stapledon-mission.md` | 7,199.9 s cut (734/766 lines, load mean 24.77); 7,014.7 s; 6,946.1 s — as quoted in Problem 1 |
| V3 | Default catalog | `git grep -n '7200\|7,200\|RIG_TEST_S\|TEST_S' -- tools Makefile CLAUDE.md CHANGELOG.md tests .github mk` | only `rig_check.sh:26`, `test_rig_check.sh:95/261`, `CHANGELOG.md:23/140` (history), `strip.json` (coordinate); nothing else |
| V4 | Current default line | `grep -n 'TEST_S=' tools/rig_check.sh` | `26:TEST_S=${RIG_TEST_S:-7200}   # make test is 66-90 min on the Studio; D-126 C (Mark, 2026-10-28)` |
| V5 | Case line numbers | `grep -n 'top-target-j2\|parallel-overlap' tools/test_suite_profile.sh` | cases at lines 74 and 85; case selection at line 359 (`sh tools/test_suite_profile.sh <case>` works) |
| V6 | The two cases' bodies | `sed -n '74,88p' tools/test_suite_profile.sh` | fixture and overlap awks as quoted in Problem 2 / §M2.6 |
| V7 | Control wiring | `sed -n '50,58p' mk/m45.mk; grep -n 'suite_profile' tools/test_rig_check.sh` | `rig-check-control` recipe at `mk/m45.mk:56`, `test: rig-check-control`, "belongs in tools-test and ci-fast (deferred)"; `test_rig_check.sh:114` runs `sh tools/test_suite_profile.sh` |
| V8 | Nightly interaction | `cat tools/launchd/dev.stapledon.rig-nightly.plist; sed -n '50,90p' tools/rig_nightly.sh; grep -n 'TEST_S' tools/rig_nightly.sh` | six slots 22:30–06:15; 01:45–04:00 start-block; **no** `TEST_S` in `rig_nightly.sh` |
| V9 | ci-fast contents | `grep -n 'ci-fast' Makefile` | `Makefile:73` fast tier list; no rig-check control in it |
| V10 | Cases pass singly at HEAD | `time sh tools/test_suite_profile.sh top-target-j2` (and `parallel-overlap`) | both `ok`, `2 cases, 0 failures`, 1.66 s / 1.14 s wall |
| V11 | Flake not reproducible locally (prior session, same checkout, 2026-12-01 20:49–21:02 CET) | 150 idle + 120 loaded (24 `yes` workers) runs per case | 270/270 pass for **each** of `top-target-j2` and `parallel-overlap`; logs `/tmp/claude/i137-flake/{j2-idle,j2-load,po-idle,po-load}.*.log` with `.done` tallies |
| V12 | Row 7bb widening | `awk '/7bb\. \[/{print substr($0,RSTART,1500)}' design_docs/stapledon-mission.md` | iteration 127: `load-sampler` (5 s wait) and `sampler-cleanup` (1 s wait) failures; the family note quoted in Non-goals |
