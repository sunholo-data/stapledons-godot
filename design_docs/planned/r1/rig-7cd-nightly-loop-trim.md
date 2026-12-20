# Row 7cd: trim main's nightly of the loop-lab suites (D-232, answer B)

**Status:** Planned (mission iteration 197, 2026-12-20). Designed at `69e6166a` (origin/main).
**Release:** r1. **Milestone:** none (merge tooling; charter row 7cd).
**Priority:** P1. Since loop-lab #546 the nightly `rig/full` has twice come within a few minutes of its 9,000 s bound and once been cut at it (8,994.6 s on `a8542e25`, host load mean 24). Every target after the cut goes unrun.
**Implements:** ledger [D-232](../../stapledon-mission.md) answer **B**, verbatim: *"trim the night: the loop-lab suites leave main's nightly (make test's loop targets and sim/loop/ inside make sim), because the loop nightly on play/loop-lab (D-218) already runs them; the 9,000 s limit (D-177) stays."* (Mark, attended 2026-12-19). Charter row 7cd (record branch `mission/stapledon-iter158`).
**Depends on:** the 9,000 s bound of [rig-7bc-7bb-bound-and-barrier.md](../../implemented/r1/rig-7bc-7bb-bound-and-barrier.md) (D-177 A), the profiler's closure query (`tools/suite_profile.sh`, M1b/7aw), and the loop nightly `.github/workflows/loop-nightly.yml` (D-218). There is no sim, package, physics, scene or player-visible change. Per D-166 C this is a test/tooling row, so the fast tier plus an independent judge suffice.
**Estimated LOC:** about 75 lines in six files, all measured against a prototype that was actually run (V14–V22):
- `Makefile`: +13 (a 7-line `LOOP_SUITES` block above `sim:`, 1 changed line in `sim:`, `ifneq`/`endif` around two includes, a 3-line guard target and its `test:` hook).
- `tools/nightly_trim_guard.sh`: new, 32 lines (verbatim in §M2).
- `tools/suite_profile.sh`: +4 (a `closure` subcommand that prints the closure the `run` subcommand already records).
- `tools/rig_check.sh`: 5 changed lines (one `NIGHT_VARS` definition and the four `make test` sites).
- `tools/test_rig_check.sh`: 8 changed pins (`-k test` becomes `-k LOOP_SUITES=off test`).
- `CLAUDE.md`: 1 sentence. `CHANGELOG.md`: 1 entry at landing.

## Game vision alignment

Scored with the `game-vision-designer` rubric. This is nightly-suite tooling. It has no player-facing surface, so every pillar is honestly N/A.

| Pillar | Relevance | Score | Notes |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | No game code. |
| The Game Doesn't Judge | 0 | 0 | No player-facing copy. |
| Time Has Emotional Weight | 0 | 0 | No clocks. |
| The Ship Is Home | 0 | 0 | No scene. |
| Grounded Strangeness | 0 | 0 | No visuals. |
| We Are Not Built For This | 0 | 0 | No crew. |
| Hard sci-fi authenticity (spec) | 0 | 0 | No physics. The physics suites gain headroom because the night stops being cut before they run. |
| Gameplay gate 7 (strategy-first, decision structure, playtest layers, diegetic pacing) | 0 | 0 | No mechanic, resource or event changes. The loop's own playtest gates keep running on `play/loop-lab` (table in §Design). |
| **Net** | | **0** | **Go.** Mark ruled on this merge-tooling hygiene directly (D-232 B), and no pillar is negative. D-88 A applies: test and audit hygiene does not stop at a 0 net. |

## Problem

1. **The night is near its bound, and loop-lab work fills the gap.** Last night's profile on `2b6eed52` totals `wall_s=7879.132` [V8, `suite_profile.sh summary`]. Row 7cd records a night cut at 8,994.6 s on `a8542e25` (load mean 24.19) and about 8,400 s on `631bbc31`. That leaves a margin of roughly 600 s, and the margin depends on host load [V2]. The loop-lab work in main's night [V9, profile.tsv columns 1–2, 3 and 7, level ≤ 1]:

   | Target | wall s | CPU s | How it enters `test` |
   |---|---:|---:|---|
   | `loop-test` | 162.0 | 264.9 | `mk/loop.mk:76` (repeats `ailang check --package sim` and `ailang test loop/loop_test.ail`) |
   | `loop-parity` | 98.1 | 115.2 | `mk/loop.mk:76`, and through `strict` (`mk/loop.mk:32`) |
   | `loop-tui-parity` | 43.8 | 50.4 | through `strict` (`mk/loop-tui.mk:62`) and `loop-tui-golden` |
   | `loop-tui-test` | 37.1 | 67.2 | `mk/loop-tui.mk:91` |
   | `loop-replay-test` | 5.8 | 6.4 | `mk/loop.mk:76` |
   | `loop-firewall` | 0.2 | 0.3 | `mk/loop.mk:76` |
   | `loop-tui-golden`, `loop-tui-firewall` | 0.0 | 0.0 | prerequisites of `loop-tui-test` |
   | **sum** | **347.0** | **504.4** | |

   On top of that, `make sim`'s `cd sim && ailang test --package .` line took 1,429.8 s wall and 3,582.6 s CPU [V10]. It discovers all 99 `*_test.ail` under `sim/`, 4 of them in `sim/loop/` [V11]. Run alone today, those 4 files took 82 + 29 + 5 + 0 = 116 s wall at load 8.7–13.9 for 50 tests (22 + 6 + 11 + 11; test-body time 66.8 + 25.9 + 4.0 + 0.03 s) [V12]. Row 7cd measured them at 153 s at load ~15 [V2].
2. **The same suites already run elsewhere.** On `play/loop-lab`, `make ci-loop` gates every loop PR (D-218), and the loop nightly runs the engine comparisons `loop-parity`, `loop-tui-parity loop-chart-parity` and `loop-interp-test` [V13]. Main's night re-runs an older copy of the same kernel. Main and play diverged at `59d2c4e5`.
3. **Main's `make test` is not play's.** Feature branches merge `origin/main` into `play/loop-lab`. Play has rewritten `mk/loop.mk` and `mk/loop-tui.mk` (+208/+104 lines since the merge-base) and appended 9 includes to the `Makefile` [V5]. Play's `make test` keeps the loop suites on purpose (its `mk/loop.mk` comment: *"nightly on play/loop-lab and in make test; nothing is dropped"*). An unconditional trim on main would drop them from play's `make test` without anyone noticing at the next merge of main into play. Edits inside `mk/loop*.mk` would conflict with play's rewrite.

## Goals and non-goals

**Goals.**
1. G1: main's nightly, `tools/rig_check.sh`'s `make test` run, has no `loop-*` target in its closure, and its `make sim` runs every `sim/**/*_test.ail` except `sim/loop/`. That includes any test file added later outside `sim/loop/`, with no hand-kept list.
2. G2: every other caller behaves exactly as today. That covers `make ci-fast`, `make test` by hand, `make strict`/`make parity`, release CI's full `make test`, and everything on `play/loop-lab`, including after main is merged there. The closures are byte-identical.
3. G3: a committed guard in `make test`, which therefore runs inside the night itself, fails if a loop target or a `sim/loop/` test creeps back into the nightly. It carries known-positive controls.
4. G4: `ailang check --package sim` is kept. It type-checks every module, including `sim/loop/`, and carries the STRICT_FALLBACK_001 gate that CLAUDE.md names.

**Non-goals.**
- No change to `RIG_TEST_S` or the 9,000 s bound (D-177, kept by D-232).
- No edits to `play/loop-lab`, to `sim/loop/*.ail` sources, or to `mk/loop*.mk`.
- No change to `make ci-fast` on main (§M1.4), to the loop nightly workflow, or to `tools/rig_nightly.sh` and its plist.
- Not chasing night-to-night load variance (row 7bc's open stall question).

## Design

### M1: a `LOOP_SUITES=off` switch that only the nightly driver sets

**1. Makefile, above `sim:` (line 491) and in `sim:` (line 494).** Verbatim from the prototype (V14):

```make
# D-232 B (Mark, attended 2026-12-19): main's nightly (tools/rig_check.sh) runs make test with LOOP_SUITES=off.
# The loop-lab suites leave it: mk/loop.mk and mk/loop-tui.mk are not read (their test, strict, parity and
# ci-fast hooks with them), and make sim's package test runs every *_test.ail under sim/ except sim/loop/, found
# the way --package finds them. Any other caller (ci-fast, make test by hand, release CI, play/loop-lab) leaves
# LOOP_SUITES unset and runs everything; the loop nightly on play/loop-lab (D-218) runs the loop suites.
LOOP_SUITES ?= on
SIM_TEST_ARGS = $(if $(filter off,$(LOOP_SUITES)),$(or $(shell cd sim && find . -name '*_test.ail' ! -path './loop/*' | sed 's|^\./||' | LC_ALL=C sort),--no-test-files-found),--package .)
```

and `sim:`'s second line becomes `cd sim && $(AILANG) test $(SIM_TEST_ARGS)`. `ailang check --package sim` stays as the first line (G4).
- **Why a file list, not a flag.** `ailang test` v1.0.0 has no exclude option. It does accept several paths in one call with one summary (`ailang test a.ail b.ail`) [V3]. `--package` discovers `*_test.ail` by walking the file system. That walk includes subdirectories and files the `[exports]` list does not name, and it even attempts hidden directories [V4]. `find` mirrors that walk. On this tree, `find sim -name '*_test.ail'` equals `git ls-files 'sim/*_test.ail'`, 99 files [V11].
- **Inline `tests [...]` tables.** `--package` does not run inline tables in non-test modules. In a probe package it ran the 2 named tests and not `inc`'s 2 inline rows, while `ailang test a.ail` alone did run those rows [V4]. The tree's only inline table is in `sim/reach.ail:81`, outside `sim/loop/`, and no `sim/loop/*.ail` has one [V6]. Listing `_test.ail` files therefore keeps exactly the non-loop tests `--package` ran today.
- **Lazy.** `SIM_TEST_ARGS` is recursively expanded, so `find` runs only when the `sim` recipe or the guard's dry run expands it. Unset, the line is `--package .` as today [V15]. An empty list becomes the unknown flag `--no-test-files-found`, so the step fails rather than running "all tests in the current directory".

**2. Makefile, the includes (lines 1637–1638).** Wrap only these two lines:

```make
ifneq ($(LOOP_SUITES),off)
include mk/loop-tui.mk
include mk/loop.mk
endif
```

Those two files are the only ones that hook `test`, `strict`, `parity` or `ci-fast` (`mk/loop-agent.mk` has no such line [V7]). Nothing else in `Makefile` or `mk/` names a target or variable from them: the only match outside them is an `echo` string at `Makefile:1610` [V7]. `mk/loop-agent.mk` (line 1639) stays outside the block on purpose. Play appends its new includes after that line, so main's edit and play's addition sit one unchanged base line apart, and `git merge-file` merges them with 0 conflicts [V18].

**3. `tools/rig_check.sh`.** Add `NIGHT_VARS='LOOP_SUITES=off'   # D-232 B (Mark, 2026-12-19): the loop-lab suites leave the night; play/loop-lab's loop nightly runs them (D-218)` next to `TEST_S` (line 26). Change the four `make test` sites (lines 113, 116, 119, 122) from `-k test` to `-k $NIGHT_VARS test`. The profiler's closure query passes `*=*` words on to `make -pq` (`tools/suite_profile.sh:37`), so `closure.txt` and `closure_sha256` describe the trimmed graph. The `--golden`/`--golden-only` makes are untouched. A per-PR `tools/rig_check.sh <PR>` run gets the same trim, since it runs the nightly's suite.

**4. ci-fast, `make strict`, `make parity` (C2, decided: unchanged).** On main, `ci-fast` pulls in all 8 loop targets (via `mk/loop.mk:75`, `mk/loop-tui.mk:92` and `strict`/`parity`). After the change its closure is byte-identical, 48 names [V16]. Reasons:
- D-232's text scopes the trim to *"main's nightly"*.
- CLAUDE.md's merge rule 1 makes `ci-fast` main's merge gate. Main still carries its own `sim/loop/`, and a PR that touches it on main must still be gated by something.
- The cost falls on GitHub's runners, not on the Studio's night.

Play's per-PR split (`ci-loop`, `CI_NO_LOOP`) reaches main with the next play→main merge, not with this row. Run by hand, `make strict` and `make parity` are unchanged. Under `LOOP_SUITES=off` they drop `loop-parity`/`loop-tui-parity`, which is how the night's `strict` sheds them.

**5. Where each loop suite runs after the change** (V9, V13, V16, V17):

| Target / suite | main nightly before | main nightly after | main `ci-fast` (per PR) | main `make test` by hand | loop nightly (play) | `ci-loop` (play PRs) |
|---|---|---|---|---|---|---|
| `loop-test` (incl. `sim/loop/loop_test.ail`) | yes, 162.0 s | **no** | yes | yes | — (its tests via `loop-interp-test`) | yes |
| `loop-parity` | yes, 98.1 s | **no** | yes (`strict`, `parity`) | yes | yes | — |
| `loop-replay-test` | yes | **no** | yes | yes | — | yes |
| `loop-firewall` | yes | **no** | yes | yes | — | yes |
| `loop-tui-parity` | yes, 43.8 s | **no** | yes (`strict`, `parity`) | yes | yes | — (`loop-tui-vm`) |
| `loop-tui-test` (incl. draw/screens/session `_test.ail`) | yes, 37.1 s | **no** | yes | yes | — (via `loop-interp-test`) | yes |
| `loop-tui-golden`, `loop-tui-firewall` | yes (aggregates) | **no** | yes | yes | — | yes (via `loop-tui-test`) |
| `sim/loop/*_test.ail` inside `make sim` | yes (in the 1,429.8 s line) | **no** | — (`make sim` is not in ci-fast) | yes | `loop-interp-test` (interpreter) | `loop-test`/`loop-tui-test` (strict VM) |

The play columns run play's copy of `sim/loop/`. Main's copy stays gated by main's `ci-fast` (every row above) and by `make test` by hand. Nothing in main's `sim/loop/` is left ungated.

**6. Merging into `play/loop-lab` (C4).**
- `tools/rig_check.sh`, `tools/suite_profile.sh` and `tools/test_rig_check.sh` are unchanged on play since the merge-base [V5].
- Play's `Makefile` differs from the base only at line 17 and the end-of-file appends [V5], so the sim block and the guard target merge cleanly too.
- A simulated three-way merge of the prototype `Makefile` into play's gives 0 conflicts. On a `git archive` of play, the closures of `test` (463 names), `ci-fast` (55) and `ci-loop` (15) are byte-identical before and after the merge, and `make sim` still runs `--package .` [V18].

Play never sets `LOOP_SUITES`, so none of its gates loses a check.

### M2: the guard (a committed check in `make test`, so it runs inside the night it guards)

**1. `tools/suite_profile.sh`: a `closure` subcommand** inserted before `summary)` (line 177), verbatim from the prototype (V14):

```sh
  closure)
    # D-232 guard: print the closure the run subcommand records for these make args (closure.txt), one name a line.
    maker=make; [ "${1:-}" = --make ] && { maker=$2; shift 2; }; [ "${1:-}" = -- ] && shift
    out=$(mktemp -d); trap 'rm -rf "$out"' EXIT; closure "$@" > /dev/null; cat "$out/closure.txt" ;;
```

The guard therefore reads the same `make -pq` walk the nightly profile records. At HEAD it prints 458 names for `test`, byte-identical to last night's `closure.txt` [V16]. Add the subcommand's name to the `die` usage line at the end of the file.

**2. `tools/nightly_trim_guard.sh`** (new, verbatim from the prototype that ran in V19–V22):

```sh
#!/bin/sh
# D-232 B guard (row 7cd): main's nightly, make test with LOOP_SUITES=off (tools/rig_check.sh), runs no loop-lab
# suite: no loop-* target in its closure (the closure the profiler records) and no sim/loop/ test in make sim.
# Controls, every run: a planted loop target is caught by the same detector; the unset closure still has loop-*
# targets (so the variable, not their absence, is what trims); the sim list is non-empty and equals an independent
# find of sim/**/*_test.ail minus sim/loop/ (a new test file anywhere else is in it).
#   sh tools/nightly_trim_guard.sh [extra make args, e.g. -f Makefile -f planted.mk]
set -eu
unset MAKELEVEL MAKEFLAGS MFLAGS MAKEOVERRIDES GNUMAKEFLAGS MAKE_TERMOUT MAKE_TERMERR LOOP_SUITES   # a guard run inside the nightly (make LOOP_SUITES=off -k test) must not hand its variables to the queries
M=${NTG_MAKE:-make}; SP=${SUITE_PROFILE:-tools/suite_profile.sh}; SP=$(cd "$(dirname "$SP")" && pwd -P)/$(basename "$SP"); fails=0
fail() { echo "nightly-trim-guard: FAIL $*"; fails=$((fails + 1)); }
loops() { grep -E '^loop-' || true; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
# 0. Detector control: a planted loop prerequisite of test is caught.
printf 'test: sim loop-planted\nsim:\nloop-planted:\n' > "$T/plant.mk"
(cd "$T" && sh "$SP" closure --make "$M" -- -f plant.mk test) > "$T/plant.txt"
[ -n "$(loops < "$T/plant.txt")" ] || fail "control: the detector missed a planted loop-planted"
# 1. The nightly's closure.
sh "$SP" closure --make "$M" -- "$@" LOOP_SUITES=off test > "$T/night.txt"
for t in test sim strict; do grep -qx "$t" "$T/night.txt" || fail "the nightly closure lacks $t (query broken?)"; done
bad=$(loops < "$T/night.txt" | tr '\n' ' '); [ -z "$bad" ] || fail "loop targets in the nightly closure: ${bad}(gate their mk file inside the Makefile's LOOP_SUITES block; D-232 B)"
sh "$SP" closure --make "$M" -- "$@" test > "$T/day.txt"
[ -n "$(loops < "$T/day.txt")" ] || fail "control: the unset closure has no loop-* target (retire this guard if loop-lab left main)"
# 2. make sim's package test, as the nightly would run it.
"$M" -n --no-print-directory "$@" sim LOOP_SUITES=off 2>/dev/null | sed -n 's/^cd sim && [^ ]* test //p' | tr ' ' '\n' | sed '/^$/d' > "$T/simnight.txt"
(cd sim && find . -name '*_test.ail' | sed 's|^\./||' | grep -v '^loop/' | LC_ALL=C sort) > "$T/want.txt"
[ -s "$T/simnight.txt" ] || fail "make sim (LOOP_SUITES=off) runs no test file"
grep -q -e '--package' "$T/simnight.txt" && fail "make sim (LOOP_SUITES=off) still runs ailang test --package (sim/loop/ included)"
bad=$(grep '^loop/' "$T/simnight.txt" | tr '\n' ' ' || true); [ -z "$bad" ] || fail "sim/loop tests in the nightly's make sim: $bad"
cmp -s "$T/simnight.txt" "$T/want.txt" || fail "make sim's list differs from find sim -name '*_test.ail' minus loop/: $(diff "$T/want.txt" "$T/simnight.txt" | grep '^[<>]' | head -5 | tr '\n' ' ')"
"$M" -n --no-print-directory "$@" sim 2>/dev/null | grep -q '^cd sim && [^ ]* test --package \.$' || fail "control: unset, make sim no longer runs ailang test --package ."
if [ "$fails" = 0 ]; then echo "nightly-trim-guard: ok ($(wc -l < "$T/night.txt" | tr -d ' ') targets in the nightly closure, no loop-*; make sim runs $(wc -l < "$T/simnight.txt" | tr -d ' ') test files, none under sim/loop/)"; else exit 1; fi
```

Notes:
- The `unset` line is load-bearing. Run inside a parent `gmake -k LOOP_SUITES=off`, the guard without it inherits `LOOP_SUITES=off` through `MAKEFLAGS`, and both unset-arm controls fail. With it, the guard passes [V21].
- `make -n sim` is safe to run. Its recursive `$(MAKE) sim-bridge`/`bh-hud-test` lines inherit `-n` and only print. The whole dry run takes under 1 s [V15].

**3. Makefile wiring** (after `sim:`'s recipe):

```make
.PHONY: nightly-trim-guard
nightly-trim-guard: ## D-232 B: main's nightly (make test LOOP_SUITES=off) has no loop-* target and make sim no sim/loop/ test (with controls)
	@NTG_MAKE=$(MAKE) sh tools/nightly_trim_guard.sh
test: nightly-trim-guard
```

**Why `make test` and not `ci-fast` (decided).** In `test`, the guard runs inside the very night it guards: a creep turns the night red with the guard's name, and `tools/rig_check.sh <PR>` runs it too. It is kept out of `ci-fast` because main's `ci-fast` reaches play's core job when main is merged there. On play, the trimmed closure would hold play's own `loop-chart-parity loop-chart-test` (measured, V18). The guard would then turn play's per-PR tier red over a main-only concern. That is the friction D-218 removed ("fast iteration is needed"). A play→main merge PR runs `make nightly-trim-guard` as its targeted gate (CLAUDE.md merge rule 2), and the guard's message names the fix.

**4. The driver half: `tools/test_rig_check.sh` pins.** The stub `make`/`gmake` log their argv, and these cases pin the `make test` argv. Each becomes the trimmed form, so `make rig-check-control` (in `make test`, `mk/m45.mk`) fails if `rig_check.sh` stops passing the switch:
- the `order` cases `golden-setup`, `full-no-setup` and `test-hang` (lines 179, 183, 190): `'… -k test'` becomes `'… -k LOOP_SUITES=off test'`;
- the `pcase` regexes at lines 236, 241, 245, 249 and 254: `-k test$` becomes `-k LOOP_SUITES=off test$`.

The stub's hang/fail matching on `" test "` still matches. Test-first: edit the pins, run `make rig-check-control` red, then edit `rig_check.sh`.

**5. Docs.** In CLAUDE.md's "full `make test` + `make golden`" paragraph, add: *"The nightly runs `make test` with `LOOP_SUITES=off` (D-232 B): the loop-lab suites run on `play/loop-lab`'s loop nightly and in main's `ci-fast`, not in main's night."* At landing, add a CHANGELOG entry.

## Acceptance criteria

Every command runs from the repo root at the change's HEAD. `$A` is `runtime/bin/ailang`.

| # | Criterion | Command | Pass condition |
|---|---|---|---|
| A1 | The nightly's `test` closure has no loop target; the unset closure is unchanged | `sh tools/suite_profile.sh closure --make gmake -- LOOP_SUITES=off test > /tmp/n.txt; sh tools/suite_profile.sh closure --make gmake -- test > /tmp/d.txt; grep -c '^loop-' /tmp/n.txt; comm -23 /tmp/d.txt /tmp/n.txt \| tr '\n' ' '; git show HEAD^:Makefile > /tmp/prev.mk; sh tools/suite_profile.sh closure --make gmake -- -f /tmp/prev.mk test \| cmp - /tmp/d.txt && echo IDENTICAL` (HEAD^ = the pre-change main; its includes resolve against this checkout's unchanged `mk/`) | first count `0`. The removed names are exactly `loop-firewall loop-parity loop-replay-test loop-test loop-tui-firewall loop-tui-golden loop-tui-parity loop-tui-test`. Then `IDENTICAL`: the unset `test` closure (458 names) is byte-identical to the pre-change closure (prototype: 450 / 458 / identical, V16) |
| A2 | `make sim`'s nightly test list = the baseline list minus exactly `sim/loop/` (derived from JSON) | Baseline: `cd sim && $A test --package . --json > /tmp/base.json` at `69e6166a` (or the controller's `/tmp/i197_base_pkgtest.json`). New: `cd sim && $A test --json $(make -n --no-print-directory sim LOOP_SUITES=off \| sed -n 's/^cd sim && [^ ]* test //p') > /tmp/new.json`. Lists: `L(){ jq -r '(.tests[], (.properties // [])[]) \| [(.location \| sub(":[0-9]+:[0-9]+$";"")), .name, .status] \| @tsv' "$1" \| LC_ALL=C sort; }; L /tmp/base.json \| grep -v '^loop/' > /tmp/b.txt; L /tmp/new.json > /tmp/w.txt; cmp /tmp/b.txt /tmp/w.txt; L /tmp/base.json \| grep -c '^loop/'` | `cmp` silent (rc 0). The `loop/` count is 50 (22 + 6 + 11 + 11, V12). The new run exits 0. Record both runs' wall seconds: the new form must not be slower than the baseline minus the loop files (Risk 1) |
| A3 | The guard passes on the tree and inside a parent `make LOOP_SUITES=off -k` | `make nightly-trim-guard; gmake -k LOOP_SUITES=off nightly-trim-guard` | rc 0 twice: `nightly-trim-guard: ok (450 targets …, make sim runs 95 test files …)` (V19, V21) |
| A4 | Mutation: the guard fails on planted regressions | (a) `printf 'test: loop-creep\nloop-creep:\n' > /tmp/creep.mk; sh tools/nightly_trim_guard.sh -f Makefile -f /tmp/creep.mk; echo rc=$?`. (b) Copy `Makefile` to `/tmp/rev.mk` with `sim:`'s line reverted to `test --package .` (`sed 's\|test $(SIM_TEST_ARGS)\|test --package .\|'`), then `sh tools/nightly_trim_guard.sh -f /tmp/rev.mk; echo rc=$?`. (c) `sh tools/nightly_trim_guard.sh -f <HEAD^ Makefile copy>; echo rc=$?` | (a) rc 1, `loop targets in the nightly closure: loop-creep`. (b) rc 1, `still runs ailang test --package`. (c) rc 1, all 8 loop targets named (all three measured on the prototype, V20) |
| A5 | The driver passes the switch | `make rig-check-control` | rc 0 with the 8 moved pins. Red if `NIGHT_VARS` is dropped from any of the four sites (test-first) |
| A6 | `ci-fast` unchanged (C2 decision) | `sh tools/suite_profile.sh closure --make gmake -- ci-fast \| grep -c .; … \| grep -c '^loop-'`, and `make ci-fast` | 48 names, 8 of them `loop-*`, byte-identical to HEAD^ (V16). `make ci-fast` green |
| A7 | Play is untouched by a merge of this change (C4) | `git merge-file -p <(git show origin/play/loop-lab:Makefile) <(git show 59d2c4e5:Makefile) Makefile > /tmp/m.mk; echo conflicts=$?` and, on a `git archive origin/play/loop-lab Makefile mk sim` tree, closures of `test ci-fast ci-loop` with `-f Makefile` vs `-f m.mk` | `conflicts=0`. The three closures are byte-identical (463/55/15 in V18) |
| A8 | Policy guards | `make python-guard uid-guard` | green (no Python, no `.gd`/`.uid` touched) |
| A9 | Seconds saved, predicted from the profile | `awk -F'\t' '$5<=1 && ($6==$7\|\|$7=="") && $7 ~ /^loop-/ {w+=($2-$1)/1000} END{printf "%.1f\n",w}' <2b6eed52 profile.tsv>` plus A2's measured loop share | prints `347.0` (V9). Prediction for a night like `2b6eed52`: 347.0 s + the `sim/loop/` share of the package line (116 s standalone at load 9–14, V12; ~153–220 s at load 15–25, V2), so **~460–570 s**: 7,879 → ~7,310–7,420 s, a margin of ~1,580–1,690 s under 9,000. Reported in the iteration report. It is not a gate, because night load varies (row 7bc) |
| A10 | The first trimmed night | the next `rig/full` profile: `awk -F'\t' '$7 ~ /^loop-/' profile.tsv \| wc -l` and `grep -c '^loop-' closure.txt` | `0` and `0`, and `nightly-trim-guard` is not in the red list |

## Sub-milestones and estimates

| Sub-milestone | Content | Estimate |
|---|---|---|
| M1 | Makefile block + `sim:` line + include gate. `rig_check.sh` `NIGHT_VARS`, test-first against the 8 pins (A5). A1, A6, A7 | ~1 h |
| M2 | `suite_profile.sh closure` + `nightly_trim_guard.sh` + wiring; A3, A4, A8 | ~1 h |
| M3 | A2's two package runs (~25 min each under load, run one after the other, never alongside the nightly), A9; CLAUDE.md sentence; CHANGELOG | ~1 h (mostly compute) |

Changed lines: ~75, well under 200. At landing, move this doc to `design_docs/implemented/r1/`, add the CHANGELOG entry, and close row 7cd. A10 is checked on the first night after the merge.

## Risks and mitigations

1. **File mode may cost differently from `--package` at scale.** In a probe with four fib(25) test files, both modes took the same time (1.29 s vs 1.12 s wall, user 1.61 vs 1.62 s) [V4]. The 95-file sim run has not been timed in file mode. A2 records both walls. If file mode is slower than the baseline minus the loop files, the executor reports it, and the loop targets' 347 s still comes off.
2. **A later play→main merge brings new loop mk files.** On play, `mk/loop-chart.mk` hooks `loop-chart-parity loop-chart-test` into `test` [V18]. When play lands on main, the guard turns that night red. The play→main merge PR should run `make nightly-trim-guard` as a targeted gate. The fix the message names is to move those includes inside the `ifneq` block.
3. **Pre/post-trim profiles do not compare.** `suite_profile.sh compare`/`agree` refuse a `closure mismatch` between a pre-trim and a trimmed night. That is correct, because they are different suites. The first trimmed night becomes the new baseline.
4. **`LOOP_SUITES=off` from a shell environment** trims a hand-run `make test` too (`?=`). This is documented in the Makefile comment. The guard unsets it for its own queries.
5. **Property-test seeds.** `--package` and file mode both report `master seed: 0` with derivation `ailang-property-seed-v1` [V4]. A2 compares the status of every test and property, so any drift shows up as a `cmp` difference.
6. **Release CI** (`ci.yml` with `full`) still runs the loop suites in its `make test` (G2). That is accepted, because D-232 scopes the trim to the night.

## Open questions for Mark

None block this row. D-232 B is applied as written, and the only interpretation is the scope: "main's nightly" is the `rig_check.sh` run, so `make test` by hand and `ci-fast` keep the loop suites (G2, §M1.4).

## Deliverables

1. `Makefile`: the `LOOP_SUITES` block, the `sim:` line, the include gate, and the `nightly-trim-guard` target with its `test:` hook.
2. `tools/nightly_trim_guard.sh` (new), and `tools/suite_profile.sh` with its `closure` subcommand.
3. `tools/rig_check.sh` with `NIGHT_VARS` at its four sites, and `tools/test_rig_check.sh` with the 8 pins moved.
4. A CLAUDE.md sentence, a CHANGELOG entry, and this doc moved to `implemented/` at landing.

## Verification log

These rows ran at `69e6166a` (`git log --oneline -1`) on 2026-12-20, 13:45–14:15 CET, on the Studio at load 6–14. The prototype rows (V14–V22) ran in `/tmp/i197proto`, which holds a copy of `Makefile` with exactly §M1.1–2 applied (`diff` shows 11 changed lines), a copy of `tools/suite_profile.sh` with exactly §M2.1, and §M2.2's guard. All of them run against this checkout's `mk/`, `sim/` and `tools/`. No repo file was modified.

| # | Premise | Command | What it printed |
|---|---|---|---|
| V1 | D-232 wording | `git show origin/main:design_docs/stapledon-mission.md \| grep -n 'D-232'` | line 366: RESOLVED, *"ANSWERED — B: trim the night: the loop-lab suites leave main's nightly (make test's loop targets and sim/loop/ inside make sim), because the loop nightly on play/loop-lab (D-218) already runs them; the 9,000 s limit (D-177) stays."* |
| V2 | Row 7cd | `git show origin/mission/stapledon-iter158:design_docs/stapledon-mission.md \| grep -n '^7cd\.'` | line 606: cut at 8,994.6 s on `a8542e25` (load mean 24.19); `sim`'s test line 1,708.4 s that night; four loop test modules 153 s at load ~15 (`loop_test` 113, `session_test` 33, `screens_test` 6, `draw_test` 1); `session_test` 81/91 s at load 22–25; `631bbc31` ~8,400 s |
| V3 | `ailang test` options | `runtime/bin/ailang --version; runtime/bin/ailang test --help` | `AILANG v1.0.0`. Options: `--json`, `--package` ("discover *_test.ail files via ailang.toml"), `--allow-skips`, `--seed`, `--bytecode`, `--strict-bytecode` and others, with no exclude option. Example: `ailang test a.ail b.ail  # Run tests in several files (one summary)` |
| V4 | `--package` discovery semantics (probe package in `/tmp/i197probe.*`: `a.ail` with a 2-row inline table, `a_test.ail`, an unexported `sub/b_test.ail`, then `testdata/`, `vendor/`, `node_modules/`, `.hidden/` dirs) | `ailang test --package . --json`; control `ailang test --json a.ail`; `ailang test --json a_test.ail sub/b_test.ail`; four fib(25) files timed both ways | `--package` ran `a-inc` and `b-unexported` only (2 tests, inline rows not run). The control `a.ail` ran `inc_test_1`, `inc_test_2`. File mode ran the same 2 tests with the same `location`s (`a_test.ail:5:1`, `sub/b_test.ail:3:1`). `--package` found testdata/vendor/node_modules and attempted `.hidden` (a `parse` failure row). Timing: `--package` 1.29 s real, user 1.61 s; file list 1.12 s real, user 1.62 s. Both report `master seed: 0` |
| V5 | Divergence and what play changed | `git merge-base origin/main origin/play/loop-lab`; `git diff --stat 59d2c4e5 origin/play/loop-lab -- Makefile mk/loop.mk mk/loop-tui.mk mk/loop-agent.mk tools/rig_check.sh tools/suite_profile.sh`; `git diff 59d2c4e5 origin/play/loop-lab -- Makefile`; `git diff --quiet 59d2c4e5 origin/play/loop-lab -- <file>` per tool | `59d2c4e5`. Play: `Makefile` 11, `mk/loop-agent.mk` 4, `mk/loop-tui.mk` 104, `mk/loop.mk` 208 lines changed. The play `Makefile` diff is line 17 (`AILANG_RELEASE`) plus 9 includes appended after `include mk/loop-agent.mk`. `rig_check.sh`, `suite_profile.sh`, `test_rig_check.sh` unchanged on play; `mk/m45.mk` changed |
| V6 | Inline tables (negative claim, with control) | `git ls-files 'sim/*.ail' \| xargs grep -c 'tests \[' \| grep -v ':0$'`; `git ls-files 'sim/loop/*.ail' \| xargs grep -c 'tests \['` | the control finds `sim/reach.ail:1` (line 81). All 17 `sim/loop/*.ail` print `:0` |
| V7 | Which loop files hook `test`/`ci-fast`, and outside references | `grep -n '^[a-z-]*test:\|^test\|^ci-fast\|^strict\|^parity' mk/loop-agent.mk`; `git grep -n 'LOOP_\|loop-[a-z]' -- Makefile 'mk/*.mk' ':!mk/loop.mk' ':!mk/loop-tui.mk' ':!mk/loop-agent.mk'` | `mk/loop-agent.mk`: only target definitions (`loop-step-test:` at 85/86, `loop-agent-test:` at 107), no `test:`/`ci-fast:`/`strict` hooks. Outside references: `Makefile:1610` (an echo string), `Makefile:1637`/`1639` (the includes, the positive control) |
| V8 | Last night's total | `sh tools/suite_profile.sh summary <…/2b6eed52….profile/profile.tsv> \| grep totals` | `totals wall_s=7879.132 cpu_s=11145.840 span_s=7887.674 lines=867` |
| V9 | Loop targets' cost, and the C1 graph | `awk -F'\t' '$5<=1 && ($6==$7\|\|$7=="") && $7 ~ /^loop\|^play/ {…}' profile.tsv`; `cat -n mk/loop.mk mk/loop-tui.mk`; `grep -nx 'parity\|strict\|sim\|test\|ci-fast' closure.txt` | `loop-test` 162.0 s / 264.9 CPU (5 lines), `loop-parity` 98.1/115.2, `loop-tui-parity` 43.8/50.4, `loop-tui-test` 37.1/67.2, `loop-replay-test` 5.8/6.4, `loop-firewall` 0.2/0.3, `loop-tui-golden` 0.0; all rc 0. `mk/loop.mk:32` `strict parity: loop-parity`, `:75` `ci-fast: …`, `:76` `test: …`; `mk/loop-tui.mk:62` `strict parity: loop-tui-parity`, `:91` `test: loop-tui-test`, `:92` `ci-fast: loop-tui-test`. Closure: `sim`, `strict`, `test` present; **`parity` absent** |
| V10 | `sim`'s package test line | `awk -F'\t' '$7=="sim" {…}' profile.tsv \| sort -n` | in order: 0.0 s (comment), 169.8 s (check), **1,429.8 s wall / 3,582.6 CPU** (`test --package .`), 82.0 s (sim-bridge), 21.7 s (bh-hud-test) |
| V11 | Test files `--package` sees | `(cd sim && find . -name '*_test.ail' \| sed 's\|^\./\|\|' \| sort)` vs `git ls-files 'sim/*_test.ail'`; `… \| grep -c '^sim/loop/'`; `grep -o '"stapledons/sim/[a-z_/]*_test"' sim/ailang.toml \| wc -l` | 99 = 99, `SAME`; 4 under `sim/loop/`; only 68 `_test` modules are exported (so discovery is the file walk, not `[exports]`, matching V4). `find sim -maxdepth 3 -name '.*' -type d` lists `sim/.ailang`, `sim/tools/.ailang`, `sim/loop/.ailang`, none holding a `_test.ail` |
| V12 | `sim/loop/` test files, each run alone (each under a 280 s alarm, sequentially, in the background) | `cd sim && ailang test --json loop/<f>.ail` ×4 | `loop_test` rc 0, 82 s (load 8.73), 22 tests, 66.8 s; `session_test` rc 0, 29 s (load 13.75), 6 tests, 25.9 s; `screens_test` rc 0, 5 s, 11 tests, 4.0 s; `draw_test` rc 0, 0 s, 11 tests, 0.03 s. Total 116 s, 50 tests |
| V13 | Where the loop suites run on play | `git show origin/main:.github/workflows/loop-nightly.yml \| grep -n 'targets\|LOOP_REF'`; `git show origin/play/loop-lab:mk/loop.mk \| sed -n 180,200p`; `git show origin/play/loop-lab:.github/workflows/ci.yml \| grep -n 'make '` | loop nightly: `LOOP_REF` default `play/loop-lab`; matrix `loop-parity` / `loop-tui-parity loop-chart-parity` / `loop-interp-test`. Play: `ci-loop: loop-rules-bump loop-one-rule $(if $(CI_SKIP_LOOP_TEST),,loop-test) loop-firewall loop-replay-test` (+ `loop-tui-test`, `loop-hunt-test loop-counsel-test`); `ci-fast: $(if $(CI_NO_LOOP),,ci-loop)`; `test: loop-test loop-parity loop-firewall loop-replay-test loop-interp-test`; play's CI core job runs `make ci-fast CI_NO_LOOP=1` |
| V14 | Prototype built as specified | `awk` edit of `Makefile` into `/tmp/i197proto/Makefile`; `diff Makefile /tmp/i197proto/Makefile`; `diff tools/suite_profile.sh /tmp/i197proto/suite_profile.sh` | 11 diff lines: the 7-line block at 491, `test $(SIM_TEST_ARGS)` at 494, `ifneq` before 1637, `endif` after 1638. suite_profile +4 lines at 177 |
| V15 | `make -n sim` is safe and fast | `perl -e 'alarm 120; exec @ARGV' make -n --no-print-directory sim` (HEAD) | rc 0, under 1 s, 22 lines: `ailang check --package sim`, `cd sim && ailang test --package .`, then the recursive sim-bridge/bh-hud-test lines printed, not run |
| V16 | Closures: HEAD vs prototype (gmake 4.4.1) | `cl(){ sh /tmp/i197proto/suite_profile.sh closure --make gmake -- "$@"; }` on `-f Makefile test`, `-f proto test`, `-f proto LOOP_SUITES=off test`, `ci-fast` ×2; `cmp` with `2b6eed52`'s `closure.txt` | `test` 458 = 458 `IDENTICAL`. `ci-fast` 48 = 48 `IDENTICAL`, with 8 `loop-*`. Night 450. Removed: `loop-firewall loop-parity loop-replay-test loop-test loop-tui-firewall loop-tui-golden loop-tui-parity loop-tui-test`; added: none. HEAD's `test` closure equals last night's `closure.txt`: `IDENTICAL` |
| V17 | Loop targets' homes after the change | V13 + V16 | each of the 8 targets is in main's `ci-fast` (V16) and in play's `ci-loop` or loop nightly (V13), as tabled in §M1.5 |
| V18 | Merge into play (C4) | `git merge-file -p mf_play mf_base proto/Makefile`; `git archive origin/play/loop-lab Makefile mk tools/suite_profile.sh sim \| tar -x`; closures `-f Makefile` vs `-f Makefile.merged`; `gmake -n sim` ×2; `cl -f Makefile.merged LOOP_SUITES=off test \| grep '^loop-'` | rc 0, 0 conflict markers (`ifneq`…`endif` around two lines, play's 9 includes after `loop-agent.mk`). `test` 463/463, `ci-fast` 55/55, `ci-loop` 15/15, all `IDENTICAL`. Both print `cd sim && ailang test --package .`. Trimmed on merged play: `loop-chart-parity loop-chart-test` (Risk 2) |
| V19 | The guard passes on the prototype, both makes | `NTG_MAKE=gmake SUITE_PROFILE=/tmp/i197proto/suite_profile.sh sh /tmp/i197proto/nightly_trim_guard.sh -f /tmp/i197proto/Makefile` (and `NTG_MAKE=make`) | `nightly-trim-guard: ok (450 targets in the nightly closure, no loop-*; make sim runs 95 test files, none under sim/loop/)`, rc 0, about 1 s each |
| V20 | Mutation arms | same guard with `-f proto -f creep.mk` (`test: loop-creep`); with `-f Makefile.simrev` (`sim:` back to `--package .`); with `-f Makefile` (HEAD) | creep: rc 1, `loop targets in the nightly closure: loop-creep (gate their mk file …)`. simrev: rc 1, `still runs ailang test --package` + list differs. HEAD: rc 1, all 8 loop targets, `--package`, list differs |
| V21 | Inside a parent make; the `unset` line is load-bearing | `gmake -f wrap.mk -k -j2 LOOP_SUITES=off g` (recipe runs the guard); the same with the `unset` line deleted | rc 0, `ok (450 … 95 …)`. Without `unset`: rc 2, `FAIL control: the unset closure has no loop-* target` and `FAIL control: unset, make sim no longer runs ailang test --package .` |
| V22 | Rig control pins (sites only, not run) | `sed -n 110,123p tools/rig_check.sh`; `grep -n 'make test\|-k test' tools/test_rig_check.sh` | four `-k test` sites at 113/116/119/122; pins at 179, 183, 190 (`order`) and 236, 241, 245, 249, 254 (`pcase`) |
| V23 | Controller baseline (C6) | `cat /tmp/i197_base_pkgtest.rc; ls -la /tmp/i197_base_pkgtest.json` at 14:07 | not finished: `.rc` absent, `.json` 0 bytes. A2 uses it when present, else reruns |

**Corrections to the controller's brief.**
- C1: `make test`'s closure contains `strict` but **not** `parity` (V9: `Makefile:91`'s `test:` lists `strict`, `parity-v2`, `parity-gr`, `parity-m4` and others, but not `parity`). So `loop-parity` reaches the night through `mk/loop.mk:76` and `strict`, and `loop-tui-parity` through `strict` and `loop-tui-golden`. `parity` (with both) is in `ci-fast`.
- C6: the baseline had not finished when this doc was written (V23).
