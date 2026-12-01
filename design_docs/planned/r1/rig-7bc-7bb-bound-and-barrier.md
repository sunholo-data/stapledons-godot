# Rows 7bc+7bb: raise the rig/full bound to 9,000 s and replace top-target-j2's overlap with a barrier (D-177, answer A)

**Status:** Planned (designer note, mission iteration 137, 2026-12-01, at HEAD `ee8e207d`). No code has landed; awaiting the sprint plan.
**Release:** r1. **Milestone:** none (merge tooling; charter rows 7bc and 7bb, ruled as **one tooling row**).
**Priority:** P1. Three nights running, `rig/full` was cut at 7,200 s with targets unrun (D-177), and the same red nights carry a flaky control that blocks the merge gate's `make test`.
**Implements:** ledger [D-177](../../stapledon-mission.md) answer **A**, verbatim: *"raise RIG_TEST_S from 7,200 to 9,000 s (row 7bc) and replace top-target-j2's overlap timing with a barrier (row 7bb), ahead of D-168 B, as one tooling row (fast tier, independent judge, D-166 C applies)"* (Mark, attended 2026-12-01). Charter rows [7bc](../../stapledon-mission.md) and [7bb](../../stapledon-mission.md).
**Depends on:** the current 7,200 s bound of [rig-watchdog-7200.md](../../implemented/r1/rig-watchdog-7200.md) (D-126 C) and the M1a profiler plus its hygiene row ([rig-profile-secret-hygiene.md](../../implemented/r1/rig-profile-secret-hygiene.md), 7aw) — both on main. No sim, package, physics, scene or player-visible change. Per D-166 C this is a test/tooling row: fast tier plus an independent judge suffice.
**Estimated LOC:** ~25 shell lines in three files, measured against the sites at HEAD (§Design), plus a CHANGELOG entry at landing:
- `tools/rig_check.sh`: 1 changed line (the default and its comment).
- `tools/test_rig_check.sh`: 2 changed lines (the two pins of `bound 7200s`).
- `tools/test_suite_profile.sh`: ~20 lines in one case (a written 5-line barrier helper with a drill-delay argument, a jobs knob, a drill-mode paired-file trace, the paired-files final assertion; the two attribution assertions kept verbatim).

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
3. **The flake did not reproduce on demand.** In this mission's measurements at this checkout, 150 idle + 120 loaded runs of each case failed **zero** times (verification log, V11). The production rate (6 of 207) happens under overnight wrapper delays; local runs start children in ~0.1 s (V10). So the acceptance test is the barrier's **determinism plus a forced-delay drill**, not a reproduced flake rate. The barrier helper, the drill, the serial control and the mutation control were prototyped and **actually run** by the mission controller outside the repo (scratch `/tmp/stap-i137/proto.busj`, 2026-12-01 ~21:20 CET — V13–V17); the §M2 design below is that prototype verbatim in shape, so every acceptance command on it is measured, not asserted.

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
3. **Interaction with the nightly (measured answer).** `tools/rig_nightly.sh` reads no `RIG_TEST_S`; it calls `rig_check.sh`, which owns the bound. The launchd plist (`tools/launchd/dev.stapledon.rig-nightly.plist`) tries at 22:30, 23:30, 00:30, 04:15, 05:15 and 06:15; `rig_nightly.sh:64-66` refuses to **start** during 01:45–04:00 (the AILANG eval window) but never stops a run in progress (V8, V18). Worst case is the **00:30 slot**: a rig/full that starts then and runs to the new bound ends **03:00 — 75 min inside the eval window** (at today's 7,200 s bound it ends 02:30, 45 min inside). A 23:30 start ends 02:00, overlapping the window's start by 15 min; a 22:30 start ends 01:00, outside it. **D-177 did not address the eval window, so this row — not the ruling — accepts the extra 30 min of in-progress overlap** as a disclosed residual; it is reported to Mark in the iteration report, and neither `rig_nightly.sh` nor the plist changes in this row. The golden half is separately GPU-gated and runs from the later slots, so a bound-hitting night shifts rig/golden at most ~30 min later, and only on nights that reach the bound. Recent spans (6,946.1–7,200 s, row 7bc) leave ≥1,800 s of headroom at 9,000 s, and recent nights actually started 22:30 and 04:15 CET (V18).

### M2 (7bb): a barrier for `top-target-j2`

Replace the timing assertion in `tools/test_suite_profile.sh:74-79`; keep the fixture's top-level shape (`all: p q`, a submake per child) and the two attribution checks.

1. **Signal — one ordering: the drill delay comes FIRST, before the marker.** The case writes a helper `barrier.sh` into the case dir (the controller's verified prototype, V13–V14). Each child recipe gets two lines: line 1 calls `sh "$D/barrier.sh" child-p child-q "$D" 0` / `… child-q child-p "$D" "${J2_DRILL_DELAY_S:-0}"`; line 2 is the profiled `sleep 0.1`. Make invokes the wrapper `SHELL` once **per recipe line**, so the barrier line and the sleep line are separate profiler rows under the same column-6 target (V13). The helper, in order: (a) sleeps its DELAY argument (0 for child-p; the drill only ever delays child-q); (b) writes its own marker `: > "$D/$me.started"`; (c) polls for the sibling's marker against a **wall-clock deadline**: `t0=$(date +%s)`; `while [ ! -e "$D/$other.started" ] && [ $(( $(date +%s) - t0 )) -lt 15 ]; do sleep 0.1; done`; (d) writes `"$D/$me.paired"` = `1 <waited>` if the sibling's marker appeared, else `0 <waited>` (waited = elapsed `date +%s` seconds, so V14's `1 5` under DLY=4 is t0-rounding of ~4 s). Only then does line 2's `sleep 0.1` run.
2. **Wait with a deadline that is wall-clock-bounded, not iteration-bounded.** The 15 s cap is `date +%s` arithmetic: under load, where each `sleep 0.1` iteration may stretch (Problem 1's load mean 24.77, max 74.76), the wait still ends ≤15 s of wall time — V15 measured the serial child's barrier row at 14.36 s. 15 s ≈ 5× the worst measured late start (2.9 s, D-177): a stalled-but-alive sibling still pairs; only a sibling that cannot start (a serial make) misses the deadline.
3. **Assertion — the paired files, never interval overlap.** Replace the final overlap awk with: both `child-*.paired` files exist, both first fields are `1`, **and** when `${J2_DRILL_DELAY_S:-0}` ≥ 4 child-p's waited field is ≥ 3 — the drill cannot pass vacuously (V14 measured `1 5`). Interval overlap is explicitly not the assertion: the old awk is timing-dependent even on the barrier fixture (V17: at DLY=4 the awk returned rc 1 on one run, while on V14's run the two sleep rows did overlap — child-q 4.438–4.633 s, child-p 4.458–4.735 s). The attribution asserts stay verbatim (`row child-p | awk -F '\t' 'END {exit !($7=="p")}'`, same for `q`): each child now yields two profiler rows with the same column-6 name; `row` matches both and the END-awk reads the last, whose `$7` is unchanged (V13). When the drill knob is set the case also cats both paired files into the log, so A6's run trace shows the actual wait.
4. **Drill knob (acceptance, deterministic, and a fair stand-in for the flake).** `J2_DRILL_DELAY_S=4` makes child-q write its marker ~4 s after child-p wrote its own — one child late after its sibling has started, exactly the shape of the production flake (a 0.13–2.9 s late **start** of one child's timed recipe while the sibling ran). The delay is injected at the marker, the latest point where pairing still matters, and sized just above the worst measured flake (4 s vs 2.9 s; the 15 s deadline is ≈5× the drill). A barrier that absorbs a 4 s late signal absorbs a ≤2.9 s late start. Injecting inside the barrier line rather than trying to delay the make wrapper keeps the drill deterministic and inside the same case body the acceptance table drives; it was measured end-to-end by the controller (V14: rc 0, 5 s wall, child-p's barrier row 4.44 s of genuine waiting).
5. **Jobs knob (acceptance, negative control).** The case's `run --jobs 2 -- all` becomes `run --jobs "${J2_JOBS:-2}" -- all`. Under `J2_JOBS=1` make completes child-p before child-q can start; child-p polls to the wall-clock deadline with no `child-q.started`, records `paired 0` (V15: `child-p.paired` = `0 15`, child-q then pairs `1 0`), and the case **fails** — the serial-fails property from the ruling. Cost is ~15 s of wall time (20 s measured with the drill active, V15), paid only in the forced control (default stays `--jobs 2`).
6. **`parallel-overlap` (lines ~85-88) recommendation.** It has the same sleep-overlap shape (`p q: @sleep 0.2`, `--jobs 2`, an overlap awk on the two rows). Evidence: it passed 150/150 idle and 120/120 loaded locally (V11), and 1 of 1 here (V10); row 7bb's widening note names `load-sampler`/`sampler-cleanup`, not it; D-177 names `top-target-j2` only. **Recommendation to the planner: keep it out of this sprint** and fold it into the 7bb-family follow-up if the night's log ever shows it red. Not settled scope either way.

## Acceptance criteria

Every command runs from the repo root at the change's HEAD.

| # | Criterion | Command | Pass condition |
|---|---|---|---|
| A1 | New default and comment | `sed -n '26p' tools/rig_check.sh; git grep -n 'bound 7200s' -- tools \| wc -l` | line 26 reads `TEST_S=${RIG_TEST_S:-9000}` and cites D-177 A; grep count is 0 |
| A2 | Rig-check control green (both pins moved, override case intact) | `make rig-check-control` | rc 0, `rig-check control: N cases, 0 failures` |
| A3 | Profiler control green in full | `sh tools/test_suite_profile.sh` | rc 0, `0 failures` |
| A4 | Determinism, 100 runs idle | `i=0; n=0; d=$(date +%s); while [ $i -lt 100 ] && [ $(( $(date +%s) - d )) -lt 900 ]; do sh tools/test_suite_profile.sh top-target-j2 >/tmp/j2.$i.log 2>&1 && n=$((n+1)); i=$((i+1)); done; echo $n/$i` | prints `100/100` — the denominator is the actual run count, so a slow host the 900 s box truncates early prints e.g. `87/87` (n == i, zero flakes; rerun when idle for the full 100) rather than a misleading `87/100` (N=100: had the ~1-in-35 flake survived, P(≥1 failure) = 1-(34/35)^100 ≈ 0.945; at V10's 1.66 s/run, 100 runs take ≈3 min, far under the box) |
| A5 | Determinism under bounded load, 30 runs | `for w in 1 2 3 4 5 6 7 8; do yes > /dev/null & done; lp=$(jobs -p); i=0; n=0; while [ $i -lt 30 ]; do sh tools/test_suite_profile.sh top-target-j2 >/tmp/j2l.$i.log 2>&1 && n=$((n+1)); i=$((i+1)); done; kill $lp; echo $n/30` | `30/30` (8 `yes` workers; ~2–5 min, bounded by the loop count) |
| A6 | Forced-delay drill passes | `J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2` | rc 0, and the drill assertions hold on the printed paired files: both read `1 <waited>` and child-p's waited is ≥ 3 — the barrier absorbs a 4 s late sibling and cannot pass vacuously (measured, V14: `child-p.paired` = `1 5`, `child-q.paired` = `1 0`, rc 0, 5 s wall) |
| A7 | Mutation control: the old design fails the drill | mutate the case back to the HEAD^ design with the delay injected before child-q's timed row — fixture `child-p:\n\t@sleep 0.1`, `child-q:\n\t@sleep ${J2_DRILL_DELAY_S:-0}\n\t@sleep 0.1` (the delay lands after child-p has started, before child-q's measured sleep) — keeping the HEAD^ overlap awk (per `git show HEAD^:tools/test_suite_profile.sh \| sed -n '/top-target-j2/,/;;/p'`) against `"$D/out/profile.tsv"`; run it once with the knob unset and once with `J2_DRILL_DELAY_S=4`, `echo rc=$?`; restore | rc 0 with the knob unset (the control proves the mutated case is otherwise sound) **and** rc ≠ 0 at J2_DRILL_DELAY_S=4 — both arms measured on exactly this mutation by the controller (V16: DLY=0 → rc 0, DLY=4 → rc 1); the change, not the drill, is what passes A6 |
| A8 | Negative control: serial make fails | `J2_JOBS=1 sh tools/test_suite_profile.sh top-target-j2; echo rc=$?` | rc ≠ 0 after ~15 s of wall time: child-p polls to the wall-clock deadline because child-q cannot start until child-p exits, `child-p.paired` reads `0 15` and the case fails (measured, V15: barrier row 14.36 s; child-q then pairs `1 0`). The deadline is `date +%s`-bounded, so ~15 s holds under load (§M2.2) |
| A9 | Fast tier unaffected | `make ci-fast` | green (this row touches nothing it covers; `rig-check-control` is in `make test` via `mk/m45.mk:56`, noted in that file as deferred from ci-fast) |

## Sub-milestones and estimates

| Sub-milestone | Content | Estimate |
|---|---|---|
| M1 | `rig_check.sh:26` + two pins in `test_rig_check.sh`, test-first; A1, A2 | ~1 h |
| M2 | barrier helper + knobs + assertion swap in `test_suite_profile.sh`; A3–A8 (A4+A5 ≈ 25 min compute) | ~3 h |

Landing: move this doc to `design_docs/implemented/r1/`, add the CHANGELOG entry, close rows 7bc/7bb in the charter per the loop's usual bookkeeping.

## Risks

- **A night stalled past 15 s per child start** turns M2's deadline into a false red. Mitigated: 15 s is ≥5× the worst measured 2.9 s wrapper start, and the failing assertion is named (`paired` file), so the red night tells you which child never paired.
- **The 9,000 s bound pushes rig/golden later** (up to ~30 min, only on bound-hitting nights; §M1.3). Worst case a 00:30-slot rig/full ends 03:00 — 75 min inside the AILANG eval window versus 45 min today; D-177 did not address the window, so the extra 30 min is **this row's disclosed residual acceptance**, reported to Mark in the iteration report.
- **A night worse than 9,000 s still cuts.** The bound is tolerance; the stall's cause stays an open row (non-goal). If spans approach 9,000 s, row 7bc's log shows it first.
- **Drill/jobs knobs leak into other cases.** They are read only inside `top-target-j2`'s case body and default to today's behaviour. The control's hermetic prologue needs no change: its line 6 reads `unset MAKELEVEL MAKEFLAGS MFLAGS MAKEOVERRIDES GNUMAKEFLAGS MAKE_TERMOUT MAKE_TERMERR` (V19) — it strips make-level pollution only; it neither unsets the new knobs nor touches `SUITE_TOP_TARGET` (which the `caller-top-poison` case sets deliberately, V6), so nothing in the prologue fights the drill.

## Open questions for Mark

None. Both halves were ruled verbatim (D-177 A); the stall investigation belongs to row 7bc's open question, not to this row. The §M1.3 eval-window residual (75 min on a bound-hitting 00:30 night, 30 min more than today) is **disclosed** by this row and reported in the iteration report, not asked; no `rig_nightly.sh` or plist change ships here.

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
| V13 | Profiler timestamp sites (mission controller, 2026-12-01 ~21:20 CET, scratch prototype outside the repo) | inspected `tools/timed_recipe_shell.sh` and `tools/suite_profile.sh` | start timestamp at wrapper line 3 and end at line 11 (perl ms clock), one TSV row per invocation written at line 14; `suite_profile.sh:174` runs make with `SHELL=timed_recipe_shell.sh`; make invokes SHELL once **per recipe line**, so a two-line recipe yields two rows sharing the column-6 target name, and the `row()` helper's END-awk attributes by the last — this is what §M2.1's two-line recipes and §M2.3's attribution checks rely on |
| V14 | Barrier drill, parallel (controller, scratch `/tmp/stap-i137/proto.busj`: Makefile child recipes = `sh barrier.sh <me> <other> <dir> <delay>` + `sleep 0.1`, i.e. §M2.1 verbatim) | `DLY=4 make -j2` under `SHELL=timed_recipe_shell.sh` | rc 0, 5 s wall; `child-p.paired` = `1 5`, `child-q.paired` = `1 0`; profiler rows: child-q barrier 4.21 s, child-p barrier 4.44 s (child-p genuinely waits through the drill), then both sleep rows ~0.2–0.3 s |
| V15 | Serial negative control (controller, same prototype) | same fixture, `-j1` | `child-p.paired` = `0 15` (its barrier row 14.36 s — the wall-clock deadline holds when the sibling cannot start), `child-q.paired` = `1 0`, 20 s wall; a paired-files assertion fails a serial make at a ~15 s wall-clock cost |
| V16 | Mutation arm discriminates (controller) | HEAD fixture plus one extra recipe line `sleep $(DLY)` before child-q's `sleep 0.1` (delay before the timed row, after child-p has started), checked with the HEAD overlap awk | DLY=0 → rc 0 (control passes), DLY=4 → rc 1 (the old design fails the drill) — A7's arm is measured in both directions |
| V17 | The old overlap awk is unfit even on the barrier fixture (controller) | barrier fixture at DLY=4, checked with the old overlap awk | rc 1 on one run, while on V14's run the two sleep rows **did** overlap (child-q 0.1 s row 4.438–4.633 s, child-p's 4.458–4.735 s) — interval overlap is timing-dependent here; hence §M2.3 asserts the paired files (plus child-p waited ≥ 3 under the drill), never intervals |
| V18 | The 00:30 slot is the real worst case (controller) | `tools/launchd/dev.stapledon.rig-nightly.plist`; `sed -n '64,66p' tools/rig_nightly.sh` | the plist also tries 00:30; `rig_nightly.sh:64-66` refuses to **start** during 01:45–04:00 but never stops a running night: a 00:30 start at the bound ends 02:30 today (45 min inside the window) and 03:00 at 9,000 s (75 min); recent nights started 22:30 and 04:15 CET |
| V19 | Control's hermetic prologue | `sed -n '1,6p' tools/test_suite_profile.sh` | line 6 reads `unset MAKELEVEL MAKEFLAGS MFLAGS MAKEOVERRIDES GNUMAKEFLAGS MAKE_TERMOUT MAKE_TERMERR` — no fixture-knob names, no `SUITE_TOP_TARGET`; backs the Risks claim that the prologue needs no change |

## Quorum log

- **Round 1: BLOCKED, 3 of 3 rejects** (oc-glm-5-3, claude-fable-5-2, codex:gpt-6.2-astra). One shared core objection: the M2 drill was self-contradictory — §M2.1 appended the `started` marker *before* sleeping `J2_DRILL_DELAY_S` while §M2.4 claimed the marker arrived 4 s late — so A6 passed vacuously (nothing '4 s late' ever happened under the drill), A7's 'the old awk fails deterministically' assumed a profiler-row span the doc never established, and no V-row had ever run the barrier, the drill, the `J2_JOBS=1` path or a multi-line-recipe fixture. Secondary catches: §M1.3's 'worst case' omitted the 00:30 slot and said 'accepted by the ruling' though D-177 never addressed the eval window; the '15 s deadline' was iteration-bounded (150 × sleep 0.1), not wall-clock-bounded; A4 printed a fixed `/100` denominator; the Risks 'unset `SUITE_TOP_TARGET`' parenthetical had no verification row.
- **This revision:** §M2.1 is now one ordering — the delay **before** the marker, deadline on `date +%s` wall-clock deltas — verbatim the controller's scratch prototype, which was actually run (V13 timestamp sites; V14 drill rc 0, wall 5 s, child-p waited 5; V15 serial rc ≠ 0 at a real 14.36 s deadline wait; V16 mutation rc 0 at DLY=0 / rc 1 at DLY=4; V17 the old awk flapping on the barrier fixture). A6/A7/A8 were rewritten onto those measured arms, and §M2.3 asserts paired files with waited ≥ 3 under the drill instead of any interval overlap. §M1.3 and Risks now state the true worst case (00:30 slot, 03:00, 75 min into the window vs 45 min today) owned by this row as a disclosed residual, not by D-177 (V18). A4 prints `$n/$i`; the Risks prologue claim carries V19; §M2.4 justifies the drill as a fair stand-in for the 0.13–2.9 s late-start flake. Everything else — scope, non-goals, M1 pins, deliverables — is unchanged.
