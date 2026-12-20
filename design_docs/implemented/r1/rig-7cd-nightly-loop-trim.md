# Row 7cd: trim main's nightly of the loop-lab suites (D-232, answer B)

**Status:** Implemented (mission iteration 197, 2026-12-20; PR #569; design revision 2). Designed at `69e6166a` (origin/main). Revision 1 gates the guard's `test:` hook on `LOOP_SUITES=off`, so an unset `make test` (including play's after a merge of main) never runs it, and re-verifies a complete prototype (see §Quorum log).
**Release:** r1. **Milestone:** none (merge tooling; charter row 7cd).
**Priority:** P1. Since loop-lab #546 the nightly `rig/full` has twice come within a few minutes of its 9,000 s bound and once been cut at it (8,994.6 s on `a8542e25`, host load mean 24). Every target after the cut goes unrun.
**Implements:** ledger [D-232](../../stapledon-mission.md) answer **B**, verbatim: *"trim the night: the loop-lab suites leave main's nightly (make test's loop targets and sim/loop/ inside make sim), because the loop nightly on play/loop-lab (D-218) already runs them; the 9,000 s limit (D-177) stays."* (Mark, attended 2026-12-19). Charter row 7cd (record branch `mission/stapledon-iter158`).
**Depends on:** the 9,000 s bound of [rig-7bc-7bb-bound-and-barrier.md](../../implemented/r1/rig-7bc-7bb-bound-and-barrier.md) (D-177 A), the profiler's closure query (`tools/suite_profile.sh`, M1b/7aw), and the loop nightly `.github/workflows/loop-nightly.yml` (D-218). There is no sim, package, physics, scene or player-visible change. Per D-166 C this is a test/tooling row, so the fast tier plus an independent judge suffice.
**Estimated LOC:** about 75 lines in six files, all measured against a complete prototype that was actually run: a `git archive` of HEAD with every Makefile and tool change of M1 and M2 applied (V14–V22, V24–V28):
- `Makefile`: +16 lines and 1 changed (a 7-line `LOOP_SUITES` block above `sim:`, 1 changed line in `sim:`, a 3-line guard target, its `test:` hook inside a 3-line `ifeq ($(LOOP_SUITES),off)`, and `ifneq`/`endif` around two includes).
- `tools/nightly_trim_guard.sh`: new, 35 lines (verbatim in §M2).
- `tools/suite_profile.sh`: +4 and 1 changed (a `closure` subcommand that prints the closure the `run` subcommand already records, and its name in the usage line).
- `tools/rig_check.sh`: +1 and 4 changed (one `NIGHT_VARS=${RIG_NIGHT_VARS:-}` definition and the four `make test` sites).
- `tools/rig_nightly.sh`: 1 changed line and a comment (the launcher supplies `RIG_NIGHT_VARS='LOOP_SUITES=off'` to its `make test` call; revision 2).
- `tools/test_rig_check.sh`: the 27 existing cases unchanged, `RIG_NIGHT_VARS` added to the hermetic `unset`, and opt-in cases added (about 8 lines).
- `tools/test_rig_nightly.sh`: new launcher control with stubs (about 40 lines; revision 2).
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
2. G2: every other caller behaves exactly as today. That covers `make ci-fast`, `make test` by hand, `make strict`/`make parity`, release CI's full `make test`, and everything on `play/loop-lab`, including after main is merged there. The closures are byte-identical, and so is merged play's `make -n test` (V16, V25).
3. G3: a committed guard, hooked into `make test` only when `LOOP_SUITES=off`, runs inside the night itself and fails if a loop target or a `sim/loop/` test creeps back into the nightly. An unset `make test` never runs it. It carries known-positive controls, including one that its own hook stays gated.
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
- **Test files with no `test` block.** 10 of the 95 listed files (`cells_test`, `navigation_test`, `reach_test`, `trappist1_test` and six under `tools/`) hold no `test` block; other targets drive them with `--entry …Vm`. They give no rows under `--package` [V23]. Alone, `ailang test f.ail` on such a file exits 1 (`total_tests 0`, `success:false`). Inside a list with any real test file the call exits 0 [V27]. The nightly list always holds the 85 others, so this costs nothing. It also means a list that held only such files would fail loudly, not pass empty.
- **Lazy.** `SIM_TEST_ARGS` is recursively expanded, so `find` runs only when the `sim` recipe or the guard's dry run expands it. Unset, the line is `--package .` as today [V15]. An empty list becomes the unknown flag `--no-test-files-found`, so the step fails rather than running "all tests in the current directory".

**2. Makefile, the includes (lines 1637–1638 at HEAD; 1651–1652 once M1.1 and M2.3 are in).** Wrap only these two lines:

```make
ifneq ($(LOOP_SUITES),off)
include mk/loop-tui.mk
include mk/loop.mk
endif
```

Those two files are the only ones that hook `test`, `strict`, `parity` or `ci-fast` (`mk/loop-agent.mk` has no such line [V7]). Nothing else in `Makefile` or `mk/` names a target or variable from them: the only match outside them is an `echo` string at `Makefile:1610` [V7]. `mk/loop-agent.mk` (line 1639) stays outside the block on purpose. Play appends its new includes after that line, so main's edit and play's addition sit one unchanged base line apart, and `git merge-file` merges them with 0 conflicts [V18].

**3. The opt-in: `tools/rig_nightly.sh` supplies it, `tools/rig_check.sh` passes it on (revision 2).** The trim is an explicit opt-in supplied by main's nightly launcher; `rig_check.sh` keeps its existing behaviour when the opt-in is absent (quorum round 2, codex's fix).
- `tools/rig_check.sh`: add `NIGHT_VARS=${RIG_NIGHT_VARS:-}   # D-232 B: make variables for the make test run, supplied by the nightly launcher (tools/rig_nightly.sh); empty = make test exactly as before` on the line after `TEST_S` (line 26). Change the four `make test` sites (lines 113, 116, 119, 122) from `-k test` to `-k $NIGHT_VARS test` (unquoted: empty adds no word, so the argv is byte-identical to today's `-k test`; `LOOP_SUITES=off` is one make argument). The profiler's closure query passes `*=*` words on to `make -pq` (`tools/suite_profile.sh:37`), so on the night `closure.txt` and `closure_sha256` describe the trimmed graph. The `--golden`/`--golden-only` makes are untouched.
- `tools/rig_nightly.sh` (the launcher; launchd runs origin/main's copy, `tools/launchd/dev.stapledon.rig-nightly.plist`, and it only ever checks main's head, `gh api repos/$REPO/commits/main`): its `make test` call (line 85, `sh "$here/rig_check.sh" "$sha"`) becomes `RIG_NIGHT_VARS='LOOP_SUITES=off' sh "$here/rig_check.sh" "$sha"` with a comment citing D-232 B. The `--golden-only` call (line 89) is unchanged.
- So a per-PR `tools/rig_check.sh <PR>` run, and any `rig_check.sh` run on `play/loop-lab` after main is merged there, runs the full `make test` as today, loop suites included and the main-only guard excluded, unless the caller opts in with `RIG_NIGHT_VARS=LOOP_SUITES=off`. Revision 1's form (the switch hard-wired in `rig_check.sh`) would have trimmed those runs too and, on merged play, run the guard that V28 shows failing on `loop-chart-parity loop-chart-test`.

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
- A simulated three-way merge of the complete prototype `Makefile` (guard target and gated hook included) into play's gives 0 conflicts. On a `git archive` of play (`07284c80`), the closures of `test` (463 names), `ci-fast` (55) and `ci-loop` (15) are byte-identical before and after the merge, and none of them holds `nightly-trim-guard` [V18]. Merged play's `make -n -k test` prints the same 1,665 lines as play's own, apart from timings and pids that the dry run's executed drill lines print. It never names the guard and keeps `cd sim && ailang test --package .` [V25].

Play never sets `LOOP_SUITES`, so none of its gates loses a check, and none gains the main-only guard.

### M2: the guard (a committed check hooked into `make test` only when `LOOP_SUITES=off`, so it runs inside the night it guards and nowhere else)

**1. `tools/suite_profile.sh`: a `closure` subcommand** inserted before `summary)` (line 177), verbatim from the prototype (V14):

```sh
  closure)
    # D-232 guard: print the closure the run subcommand records for these make args (closure.txt), one name a line.
    maker=make; [ "${1:-}" = --make ] && { maker=$2; shift 2; }; [ "${1:-}" = -- ] && shift
    out=$(mktemp -d); trap 'rm -rf "$out"' EXIT; closure "$@" > /dev/null; cat "$out/closure.txt" ;;
```

The guard therefore reads the same `make -pq` walk the nightly profile records. At HEAD it prints 458 names for `test`, byte-identical to last night's `closure.txt` [V16]. Add the subcommand's name to the `die` usage line at the end of the file: `expected run, closure, summary, targets, compare, gap, agree or report`.

**2. `tools/nightly_trim_guard.sh`** (new, 35 lines, verbatim from the complete prototype that ran in V19–V21 and V24; `cmp` with the copy on merged play: identical):

```sh
#!/bin/sh
# D-232 B guard (row 7cd): main's nightly, make test with LOOP_SUITES=off (tools/rig_check.sh), runs no loop-lab
# suite: no loop-* target in its closure (the closure the profiler records) and no sim/loop/ test in make sim.
# Controls, every run: a planted loop target is caught by the same detector; the unset closure still has loop-*
# targets (so the variable, not their absence, is what trims); the sim list is non-empty and equals an independent
# find of sim/**/*_test.ail minus sim/loop/ (a new test file anywhere else is in it).
# Its own test: hook sits under ifeq LOOP_SUITES off: in the nightly closure, absent from the unset one (play's make test).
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
grep -qx nightly-trim-guard "$T/night.txt" || fail "the nightly closure lacks nightly-trim-guard (its test: hook, ifeq LOOP_SUITES off, is gone)"
bad=$(loops < "$T/night.txt" | tr '\n' ' '); [ -z "$bad" ] || fail "loop targets in the nightly closure: ${bad}(gate their mk file inside the Makefile's LOOP_SUITES block; D-232 B)"
sh "$SP" closure --make "$M" -- "$@" test > "$T/day.txt"
grep -qx nightly-trim-guard "$T/day.txt" && fail "the unset closure runs nightly-trim-guard (keep its test: hook inside ifeq LOOP_SUITES off; play's make test would fail)"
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
- The `unset` line is load-bearing. Run inside a parent `gmake -k LOOP_SUITES=off`, the guard without it inherits `LOOP_SUITES=off` through `MAKEFLAGS`, and its three unset-arm checks fail. With it, the guard passes [V21].
- The two `nightly-trim-guard` lines (revision 1) check the hook itself. The guard must be in the nightly closure, so the night really runs it. It must be absent from the unset closure, so no unset `make test` (play's included) ever runs it. Both arms fail on a planted mutation [V20 d, e].
- Zero extra arguments are fine. Under `set -eu` the bare `"$@"` expands to nothing on macOS `/bin/sh` (bash 3.2.57) [V24].
- `make -n sim` is safe to run. Its recursive `$(MAKE) sim-bridge`/`bh-hud-test` lines inherit `-n` and only print. The whole dry run takes under 1 s [V15]. A whole `make -n test` is not safe like that, because recipe lines that name `$(MAKE)` run in full under `-n` (V25 met an asset fetch), so the guard never dry-runs `test`.

**3. Makefile wiring** (directly after `sim:`'s recipe, so `LOOP_SUITES` is already set when the `ifeq` is read):

```make
.PHONY: nightly-trim-guard
nightly-trim-guard: ## D-232 B: main's nightly (make test LOOP_SUITES=off) has no loop-* target and make sim no sim/loop/ test (with controls)
	@NTG_MAKE=$(MAKE) sh tools/nightly_trim_guard.sh
ifeq ($(LOOP_SUITES),off)
test: nightly-trim-guard
endif
```

**Why a hook gated on `LOOP_SUITES=off` (decided in revision 1).** Revision 0 hooked the guard into `test` unconditionally. The quorum showed that this breaks play: after main is merged there, play's unset `make test` would run the guard, and the guard fails on play's own `loop-chart-parity loop-chart-test` (V18, V28). It would also have changed every unset closure (459, not 458). The reviewers offered two fixes, and revision 1 takes gemini's, the `ifeq` gate, over codex's, a separate goal in the driver (`rig_check.sh … -k $NIGHT_VARS test nightly-trim-guard`). Both run the guard only in the night, but the gate is better on three counts:
- It is the smaller change. The driver's four sites and eight pins already carry `LOOP_SUITES=off`, so the gate needs no second argv change or second set of pins.
- It keeps the guard inside `test`'s closure, which is the graph the profiler records. A10 can therefore check the guard's presence in the night's `closure.txt`, and the profiler's `test` accounting covers it.
- Unset, everything is byte-identical. The closures of `test` (458) and `ci-fast` (48) on main and of `test`/`ci-fast`/`ci-loop` on merged play match HEAD exactly, and merged play's `make -n test` never names the guard (V16, V18, V25).

Only a caller that sets `LOOP_SUITES=off` runs the guard: main's nightly, `tools/rig_check.sh <PR>`, and anyone who asks for the trimmed suite by hand. `make nightly-trim-guard` also runs it explicitly. Dropping `LOOP_SUITES=off` from `rig_check.sh` would leave the guard unrun, and `make rig-check-control`'s eight pins catch exactly that (A5, V26). The guard stays out of `ci-fast` because main's `ci-fast` reaches play's core job when main is merged there. On play, the explicit guard fails on `loop-chart-*` (V28), which would turn play's per-PR tier red over a main-only concern, the friction D-218 removed ("fast iteration is needed"). A play→main merge PR runs `make nightly-trim-guard` as its targeted gate (CLAUDE.md merge rule 2), and the guard's message names the fix.

**4. The driver half: `tools/test_rig_check.sh` pins, and a launcher control (revision 2).**
- The existing pins stay exactly as they are: with `RIG_NIGHT_VARS` absent the argv is today's (`-k test`), which is the merged-play/per-PR control the quorum asked for. Add `RIG_NIGHT_VARS` to the control's hermetic `unset` line (line 9) so a caller's value cannot reach the default cases.
- Add opt-in cases: the same `order`/`pcase` shapes run with `RIG_NIGHT_VARS=LOOP_SUITES=off` and pin the trimmed argv. The paragraph below (written for revision 1, where every pin moved) lists the sites and the trimmed strings; in revision 2 those strings become NEW opt-in cases beside the unchanged originals, not replacements.
- Add a launcher control: `tools/test_rig_nightly.sh` (new, hooked into `make test` via `rig-check-control`'s file `mk/m45.mk` or the guard's target) runs `tools/rig_nightly.sh` against stubs (`gh` answering the commit and status reads so the `make test` branch is taken; a stub `rig_check.sh` beside it that records its environment and argv; no network, no `gh issue` writes, everything under a `mktemp -d` root) and asserts the `make test` call carries `RIG_NIGHT_VARS=LOOP_SUITES=off` and the `--golden-only` call does not. Mutation: drop the opt-in from `rig_nightly.sh` → the control fails. If stubbing `rig_nightly.sh` end to end proves impractical inside one run, the executor reports that and falls back to a static check of the exact call line, labelled as weaker.

Revision 1's pin list, kept for the sites (each becomes an added opt-in case in revision 2):
- the `order` cases `full-no-setup` and `test-hang` (lines 183, 190): `'sky-assets -k test'` becomes `'sky-assets -k LOOP_SUITES=off test'`. In `golden-setup` (line 179) the pin goes on past `test`: `'sky-assets -k test deps …'` becomes `'sky-assets -k LOOP_SUITES=off test deps …'`;
- the `pcase` regexes at lines 236, 241, 245, 249 and 254: `-k test$` becomes `-k LOOP_SUITES=off test$`.

The stub's hang/fail matching on `" test "` still matches. Test-first: edit the pins, run `make rig-check-control` red, then edit `rig_check.sh`. On the prototype, the 8 moved pins against HEAD's `rig_check.sh` fail those 8 cases and `caller-poison`, which reruns the whole control under a caller's overrides and counts the same 8 (`18 of 26 ok`): `27 cases, 9 failures`, rc 1. With `NIGHT_VARS` in place the run reports `27 cases, 0 failures`, rc 0 [V26].

**5. Docs.** In CLAUDE.md's "full `make test` + `make golden`" paragraph, add: *"The nightly runs `make test` with `LOOP_SUITES=off` (D-232 B): the loop-lab suites run on `play/loop-lab`'s loop nightly and in main's `ci-fast`, not in main's night."* At landing, add a CHANGELOG entry.

## Acceptance criteria

Every command runs from the repo root at the change's HEAD. `$A` is `runtime/bin/ailang`.

| # | Criterion | Command | Pass condition |
|---|---|---|---|
| A1 | The nightly's `test` closure has no loop target and holds the guard; the unset closure is unchanged | `sh tools/suite_profile.sh closure --make gmake -- LOOP_SUITES=off test > /tmp/n.txt; sh tools/suite_profile.sh closure --make gmake -- test > /tmp/d.txt; grep -c '^loop-' /tmp/n.txt; comm -23 /tmp/d.txt /tmp/n.txt \| tr '\n' ' '; comm -13 /tmp/d.txt /tmp/n.txt \| tr '\n' ' '; grep -cx nightly-trim-guard /tmp/d.txt; git show HEAD^:Makefile > /tmp/prev.mk; sh tools/suite_profile.sh closure --make gmake -- -f /tmp/prev.mk test \| cmp - /tmp/d.txt && echo IDENTICAL` (HEAD^ = the pre-change main; its includes resolve against this checkout's unchanged `mk/`) | first count `0`. The removed names are exactly `loop-firewall loop-parity loop-replay-test loop-test loop-tui-firewall loop-tui-golden loop-tui-parity loop-tui-test`. The added name is exactly `nightly-trim-guard`. The guard count in the unset closure is `0`. Then `IDENTICAL`: the unset `test` closure (458 names) is byte-identical to the pre-change closure (complete prototype: night 451, unset 458, identical, V16) |
| A2 | `make sim`'s nightly test list = the baseline list minus exactly `sim/loop/` (derived from JSON) | Baseline: the controller's `/tmp/i197_base_pkgtest.json` (`cd sim && $A test --package . --json` at `69e6166a`, rc 0, 1,630 s wall at load 7–13, V23), or a rerun if it is gone. New: `cd sim && $A test --json $(make -n --no-print-directory sim LOOP_SUITES=off \| sed -n 's/^cd sim && [^ ]* test //p') > /tmp/new.json`. Lists: `L(){ jq -r '(.tests[], (.properties // [])[]) \| [(.location \| sub(":[0-9]+:[0-9]+$";"")), .name, .status] \| @tsv' "$1" \| LC_ALL=C sort; }; L /tmp/i197_base_pkgtest.json \| grep -v '^loop/' > /tmp/b.txt; L /tmp/new.json > /tmp/w.txt; cmp /tmp/b.txt /tmp/w.txt; L /tmp/i197_base_pkgtest.json \| grep -c '^loop/'; jq '.total_tests, .success' /tmp/new.json` | `cmp` silent (rc 0). The `loop/` count is 50 (22 + 6 + 11 + 11, V12, V23). The new run exits 0 with `921` and `true` (the baseline's 971 rows minus its 50 under `loop/`, all `pass`, V23). Record the new run's wall seconds and load beside the baseline's 1,630 s: it should come in near 1,630 − the `loop/` share (~116 s standalone, V12), allowing for load (Risk 1) |
| A3 | The guard passes on the tree, with no arguments, and inside a parent `make LOOP_SUITES=off -k` | `make nightly-trim-guard; sh tools/nightly_trim_guard.sh; gmake -k -j2 LOOP_SUITES=off nightly-trim-guard` | rc 0 three times: `nightly-trim-guard: ok (451 targets …, make sim runs 95 test files …)` (V19, V21, V24) |
| A4 | Mutation: the guard fails on planted regressions | (a) `printf 'test: loop-creep\nloop-creep:\n' > /tmp/creep.mk; sh tools/nightly_trim_guard.sh -f Makefile -f /tmp/creep.mk; echo rc=$?`. (b) `sed 's\|test $(SIM_TEST_ARGS)\|test --package .\|' Makefile > /tmp/rev.mk`, then `sh tools/nightly_trim_guard.sh -f /tmp/rev.mk; echo rc=$?`. (c) `sh tools/nightly_trim_guard.sh -f /tmp/prev.mk; echo rc=$?` (A1's HEAD^ copy). (d) The hook ungated: `perl -0pe 's/ifeq \(\$\(LOOP_SUITES\),off\)\ntest: nightly-trim-guard\nendif\n/test: nightly-trim-guard\n/' Makefile > /tmp/ungated.mk`, then the guard with `-f /tmp/ungated.mk`. (e) The hook removed: the same `perl` with an empty replacement, into `/tmp/nohook.mk` | (a) rc 1, `loop targets in the nightly closure: loop-creep`. (b) rc 1, `still runs ailang test --package`. (c) rc 1, `lacks nightly-trim-guard` and all 8 loop targets named. (d) rc 1, `the unset closure runs nightly-trim-guard`. (e) rc 1, `the nightly closure lacks nightly-trim-guard` (all five measured on the complete prototype, V20) |
| A5 | The launcher supplies the opt-in and the driver passes it; without the opt-in the driver is unchanged (revision 2) | `make rig-check-control` and `sh tools/test_rig_nightly.sh` | rc 0 both. The original 27 cases pass unchanged (opt-in absent → `-k test`); the added opt-in cases pin `-k LOOP_SUITES=off test`; the launcher control sees `RIG_NIGHT_VARS=LOOP_SUITES=off` on the `make test` call only. Test-first: the opt-in cases fail against the unchanged `rig_check.sh`; dropping the opt-in from `rig_nightly.sh` fails the launcher control |
| A6 | `ci-fast` unchanged (C2 decision) | `sh tools/suite_profile.sh closure --make gmake -- ci-fast \| grep -c .; … \| grep -c '^loop-'`, and `make ci-fast` | 48 names, 8 of them `loop-*`, byte-identical to HEAD^ (V16). `make ci-fast` green |
| A7 | Play is untouched by a merge of this change (C4) | `git merge-file -p <(git show origin/play/loop-lab:Makefile) <(git show 59d2c4e5:Makefile) Makefile > /tmp/m.mk; echo conflicts=$?`. Then, on two `git archive origin/play/loop-lab Makefile mk tools sim` trees, one with `Makefile` replaced by `m.mk` and this change's four `tools/` files: the closures of `test ci-fast ci-loop` in each, `grep -cx nightly-trim-guard` on each, and `gmake -n -k --no-print-directory test` in each, with stub `curl`/`gsutil`/`gcloud`/`wget` that exit 1 first on `PATH` (recipe lines naming `$(MAKE)` run in full under `-n`), normalised for the tree path, `in N s` and `sleep N` | `conflicts=0`. The three closures are byte-identical (463/55/15) and none holds `nightly-trim-guard`. The two dry runs are identical (1,665 lines) and neither names `nightly_trim_guard` (V18, V25). Revision 2 driver controls: on the merged-play tree, `sh tools/test_rig_check.sh` with `RIG_NIGHT_VARS` unset passes its 27 original cases (`make test` argv `-k test`, so the loop suites stay and the guard is absent), and `tools/rig_nightly.sh` there still reads only `commits/main` (`grep -c 'commits/main'`) |
| A8 | Policy guards | `make python-guard uid-guard` | green (no Python, no `.gd`/`.uid` touched) |
| A9 | Seconds saved, predicted from the profile | `awk -F'\t' '$5<=1 && ($6==$7\|\|$7=="") && $7 ~ /^loop-/ {w+=($2-$1)/1000} END{printf "%.1f\n",w}' <2b6eed52 profile.tsv>` plus A2's measured loop share | prints `347.0` (V9). Prediction for a night like `2b6eed52`: 347.0 s + the `sim/loop/` share of the package line (116 s standalone at load 9–14, V12; ~153–220 s at load 15–25, V2), so **~460–570 s**: 7,879 → ~7,310–7,420 s, a margin of ~1,580–1,690 s under 9,000. Reported in the iteration report. It is not a gate, because night load varies (row 7bc) |
| A10 | The first trimmed night | the next `rig/full` profile: `awk -F'\t' '$7 ~ /^loop-/' profile.tsv \| wc -l`, `grep -c '^loop-' closure.txt`, `grep -cx nightly-trim-guard closure.txt`, and `grep 'nightly-trim-guard: ok' <the night's log>` | `0`, `0`, `1`, and the guard's `ok` line is in the log: the night ran the guard, and it passed |

## Sub-milestones and estimates

| Sub-milestone | Content | Estimate |
|---|---|---|
| M1 | Makefile block + `sim:` line + include gate. `rig_check.sh` `NIGHT_VARS`, test-first against the 8 pins (A5). A1, A6, A7 | ~1 h |
| M2 | `suite_profile.sh closure` + `nightly_trim_guard.sh` + wiring; A3, A4, A8 | ~1 h |
| M3 | A2's new-form package run (~25 min under load, never alongside the nightly; the baseline is the controller's, V23), A9; CLAUDE.md sentence; CHANGELOG | ~1 h (mostly compute) |

Changed lines: ~75, well under 200. At landing, move this doc to `design_docs/implemented/r1/`, add the CHANGELOG entry, and close row 7cd. A10 is checked on the first night after the merge.

## Risks and mitigations

1. **File mode may cost differently from `--package` at scale.** In a probe with four fib(25) test files, both modes took the same time (1.29 s vs 1.12 s wall, user 1.61 vs 1.62 s) [V4]. The 95-file sim run has not been timed in file mode. The baseline `--package` run took 1,630 s wall at load 7–13 (V23; the night's line was 1,429.8 s, V10). A2 records the new run's wall and load beside it. If file mode is slower than the baseline minus the loop files, the executor reports it, and the loop targets' 347 s still comes off.
2. **A later play→main merge brings new loop mk files.** On play, `mk/loop-chart.mk` hooks `loop-chart-parity loop-chart-test` into `test` [V18]. When play lands on main, the guard turns that night red. Measured on a merged-play tree: an explicit `make nightly-trim-guard` fails naming exactly those two [V28], while play's unset `make test` never runs it [V18, V25]. The play→main merge PR should run `make nightly-trim-guard` as a targeted gate. The fix the message names is to move those includes inside the `ifneq` block.
3. **Pre/post-trim profiles do not compare.** `suite_profile.sh compare`/`agree` refuse a `closure mismatch` between a pre-trim and a trimmed night. That is correct, because they are different suites. The first trimmed night becomes the new baseline.
4. **`LOOP_SUITES=off` from a shell environment** trims a hand-run `make test` too (`?=`). This is documented in the Makefile comment. The guard unsets it for its own queries.
5. **Property-test seeds.** `--package` and file mode both report `master seed: 0` with derivation `ailang-property-seed-v1` [V4]. A2 compares the status of every test and property, so any drift shows up as a `cmp` difference.
6. **Release CI** (`ci.yml` with `full`) still runs the loop suites in its `make test` (G2). That is accepted, because D-232 scopes the trim to the night.

## Open questions for Mark

None block this row. D-232 B is applied as written, and the only interpretation is the scope: "main's nightly" is the `rig_check.sh` run, so `make test` by hand and `ci-fast` keep the loop suites (G2, §M1.4).

## Deliverables

1. `Makefile`: the `LOOP_SUITES` block, the `sim:` line, the include gate, and the `nightly-trim-guard` target with its `test:` hook inside `ifeq ($(LOOP_SUITES),off)`.
2. `tools/nightly_trim_guard.sh` (new), and `tools/suite_profile.sh` with its `closure` subcommand.
3. `tools/rig_check.sh` with `NIGHT_VARS=${RIG_NIGHT_VARS:-}` at its four sites; `tools/rig_nightly.sh` supplying the opt-in; `tools/test_rig_check.sh` with its 27 cases unchanged plus opt-in cases; `tools/test_rig_nightly.sh` (new launcher control).
4. A CLAUDE.md sentence, a CHANGELOG entry, and this doc moved to `implemented/` at landing.

## Verification log

These rows ran at `69e6166a` (`git log --oneline -1`) on 2026-12-20 on the Studio: V1–V13, V15, V17, V22 between 13:45 and 14:15 CET at load 6–14; the revision-1 rows (V14, V16, V18–V21, V23–V28) between 14:25 and 14:45 at load 3.4–7.4. Revision 0's prototype was a `Makefile` copy with only §M1.1–2 applied. The quorum caught that it lacked §M2.3's hook. Revision 1 rebuilt it as a complete tree: `/tmp/i197proto/r1` is `git archive HEAD Makefile mk tools sim`, with every Makefile and tool change of §M1 and §M2 applied, and every prototype row below ran there. Play rows used `origin/play/loop-lab` at `07284c80`. No repo file other than this doc was modified.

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
| V14 | The complete prototype, built as specified (revision 1) | `git archive HEAD Makefile mk tools sim \| tar -x -C /tmp/i197proto/r1`; `perl` edits for §M1.1, §M1.2, §M1.3, §M2.1, §M2.3, §M2.4; §M2.2's guard written to `tools/`; `diff` each file against `HEAD:` | `Makefile`: +16, 1 changed (the 7-line block at 491, `test $(SIM_TEST_ARGS)` at 501, the 6 guard lines at 504–509 with `ifeq ($(LOOP_SUITES),off)` / `test: nightly-trim-guard` / `endif`, `ifneq` at 1650, `endif` at 1653). `suite_profile.sh`: +4 at 177, usage line changed. `rig_check.sh`: `NIGHT_VARS` at 27, the four sites at 114/117/120/123. `test_rig_check.sh`: 8 lines changed. `nightly_trim_guard.sh`: 35 lines, `sh -n` ok |
| V15 | `make -n sim` is safe and fast | `perl -e 'alarm 120; exec @ARGV' make -n --no-print-directory sim` (HEAD) | rc 0, under 1 s, 22 lines: `ailang check --package sim`, `cd sim && ailang test --package .`, then the recursive sim-bridge/bh-hud-test lines printed, not run |
| V16 | Closures: HEAD vs the complete prototype (gmake 4.4.1) | in `/tmp/i197proto/r1`: `cl(){ sh tools/suite_profile.sh closure --make gmake -- "$@"; }` on `-f head.mk test` (HEAD's `Makefile`), `test`, `LOOP_SUITES=off test`, `-f head.mk ci-fast`, `ci-fast`; `cmp`; `comm -23`/`-13`; `grep -cx nightly-trim-guard`; `cmp` with `2b6eed52`'s `closure.txt` | unset `test` 458 = 458 `IDENTICAL`. `ci-fast` 48 = 48 `IDENTICAL`, 8 of them `loop-*`. Night 451, 0 `loop-*`. Removed: `loop-firewall loop-parity loop-replay-test loop-test loop-tui-firewall loop-tui-golden loop-tui-parity loop-tui-test`; added: exactly `nightly-trim-guard`. `nightly-trim-guard` count: unset `test` 0, `ci-fast` 0, night 1. HEAD's `test` closure equals last night's `closure.txt`: `IDENTICAL` |
| V17 | Loop targets' homes after the change | V13 + V16 | each of the 8 targets is in main's `ci-fast` (V16) and in play's `ci-loop` or loop nightly (V13), as tabled in §M1.5 |
| V18 | Merge into play (C4), complete prototype | `git archive origin/play/loop-lab Makefile mk tools sim` (`07284c80`) into `playtree`; `git merge-file -p mf_play mf_base(59d2c4e5) r1/Makefile`; a copy `playmerged` with the merged `Makefile` and the four changed `tools/` files; closures of `test ci-fast ci-loop` in each; `grep -cx nightly-trim-guard`; `cl LOOP_SUITES=off test \| grep '^loop-'` on merged; `git diff --quiet 59d2c4e5 origin/play/loop-lab -- <tool>` | `conflicts=0`, 0 markers. `test` 463/463, `ci-fast` 55/55, `ci-loop` 15/15, all `IDENTICAL`; `nightly-trim-guard` in play's and merged play's `test`: 0 and 0. `rig_check.sh`, `suite_profile.sh`, `test_rig_check.sh` unchanged on play. Merged play with `LOOP_SUITES=off`: 454 names, the guard among them, and `loop-chart-parity loop-chart-test` (Risk 2) |
| V19 | The guard passes on the complete prototype | in `/tmp/i197proto/r1`: `make nightly-trim-guard` (GNU Make 3.81) and `gmake nightly-trim-guard` (4.4.1) | `nightly-trim-guard: ok (451 targets in the nightly closure, no loop-*; make sim runs 95 test files, none under sim/loop/)`, rc 0 twice, 0.45 s |
| V20 | Mutation arms, complete prototype | the guard with (a) `-f Makefile -f creep.mk` (`test: loop-creep`); (b) `-f rev.mk` (`sim:` back to `--package .`); (c) `-f head.mk` (HEAD); (d) `-f ungated.mk` (the `ifeq`/`endif` around the hook removed); (e) `-f nohook.mk` (the 3 hook lines removed). zsh needs `${=c}` to split the arguments | (a) rc 1, `loop targets in the nightly closure: loop-creep (gate their mk file …)`. (b) rc 1, `still runs ailang test --package (sim/loop/ included)` + list differs. (c) rc 1, `the nightly closure lacks nightly-trim-guard`, all 8 loop targets, `--package`, list differs. (d) rc 1, `the unset closure runs nightly-trim-guard (keep its test: hook inside ifeq LOOP_SUITES off; play's make test would fail)`, which is the quorum's defect, caught. (e) rc 1, `the nightly closure lacks nightly-trim-guard (its test: hook, ifeq LOOP_SUITES off, is gone)` |
| V21 | Inside a parent make, and in the night's own harness; the `unset` line is load-bearing | in `/tmp/i197proto/r1`: `gmake -k -j2 LOOP_SUITES=off nightly-trim-guard`; `make -k LOOP_SUITES=off nightly-trim-guard`; `sh tools/suite_profile.sh run --make gmake --out prof -- -k LOOP_SUITES=off nightly-trim-guard` (the night's argv shape, through `timed_recipe_shell.sh`); then a wrapper running the guard with the `unset` line deleted under `gmake -k -j2 LOOP_SUITES=off` | rc 0 three times, each `ok (451 … 95 …)`; the profiler's `profile.tsv` books the recipe to `nightly-trim-guard`. Without `unset`: rc 2, `FAIL the unset closure runs nightly-trim-guard`, `FAIL control: the unset closure has no loop-* target`, `FAIL control: unset, make sim no longer runs ailang test --package .` |
| V22 | Rig control pins (sites only, not run) | `sed -n 110,123p tools/rig_check.sh`; `grep -n 'make test\|-k test' tools/test_rig_check.sh` | four `-k test` sites at 113/116/119/122; pins at 179, 183, 190 (`order`) and 236, 241, 245, 249, 254 (`pcase`) |
| V23 | Controller baseline (C6), re-derived | `cat /tmp/i197_base_pkgtest.rc`; `jq -c 'del(.tests,.properties)'`; `jq -c '[(.tests\|length), ((.properties // [])\|length)]'`; `jq -r '(.tests[], (.properties // [])[]) \| .status' \| sort \| uniq -c`; `… \| .location' \| awk -F/ '{ if ($1=="loop") l++; else o++ } END {print "loop", l, "other", o}'`; per-file `uniq -c` under `loop/`; files with rows vs `find sim -name '*_test.ail'` | `rc=0 wall=1630`. `module_path stapledons/sim`, `total_tests 971`, `passed_tests 971`, `failed_tests 0`, `skipped_tests 0`, `success true`, `seed "0"`, `ailang-property-seed-v1`, `total_duration 21m56.2s`. `[971,0]`: 971 tests, 0 properties, all `pass`. By location: `loop 50 other 921` (`loop/loop_test` 22, `session_test` 6, `screens_test` 11, `draw_test` 11, matching V12). Rows come from 89 of the 99 files; the other 10 hold no `test` block (`cells_test navigation_test reach_test trappist1_test`, `tools/catalogue_bytes_test destar_test extract_test reach_registry_test sky_model_test star_names_test`, driven by `--entry …Vm` targets). Agrees with the controller's reading |
| V24 | The guard with zero arguments (the quorum's `"$@"` sub-claim) | in `/tmp/i197proto/r1`: `sh tools/nightly_trim_guard.sh`; `NTG_MAKE=gmake /bin/sh tools/nightly_trim_guard.sh`; `/bin/sh --version` | rc 0 twice, `ok (451 … 95 …)`. `/bin/sh` is `GNU bash, version 3.2.57(1)-release (arm64-apple-darwin25)`. Bare `"$@"` under `set -eu` is fine, as the controller measured |
| V25 | Merged play's `make -n test` (G2) | in `playtree` and `playmerged` (V18): `PATH=stubs:$PATH gmake -n -k --no-print-directory test` (stub `curl gsutil gcloud wget` exit 1, because `-n` still runs recipe lines that name `$(MAKE)`: a first run without `-k` or stubs ran `starmap-assets`' fetch, which got a 404); normalise the tree path, `in N s` and `sleep N`; `cmp`; `grep -c nightly.trim.guard`; `grep 'test --package \.$'` | rc 2 in both, from the same 7 missing-data and no-Godot errors in an archive tree, at the same targets. 1,665 = 1,665 lines, `IDENTICAL` once normalised (raw diffs are only drill timings and pids). `nightly_trim_guard` 0 and 0. Merged play's dry run prints `cd sim && ailang test --package .` (line 536) |
| V26 | Rig control, green and red (A5) | in `/tmp/i197proto/r1`: `sh tools/test_rig_check.sh tools/rig_check.sh`; then the same pins against HEAD's `rig_check.sh` | green: `rig-check control: 27 cases, 0 failures`, rc 0, 131 s. Red: `27 cases, 9 failures`, rc 1: `golden-setup full-no-setup test-hang profile-on profile-off profile-absent gmake-missing profile-trace`, each `make calls [… -k test …], want [… -k LOOP_SUITES=off test …]`, plus `caller-poison` (`18 of 26 ok`, the same 8 rerun) |
| V27 | Test files with no `test` block in file mode | `cd sim && ailang test --json tools/star_names_test.ail`; `ailang test --json loop/draw_test.ail tools/star_names_test.ail` | alone: rc 1, `total_tests 0`, `success false`. Mixed: rc 0, 11 tests, `success true`. One summary for both files |
| V28 | The explicit guard on merged play (Risk 2) | `cd playmerged && gmake nightly-trim-guard` | rc 2: `FAIL loop targets in the nightly closure: loop-chart-parity loop-chart-test (gate their mk file inside the Makefile's LOOP_SUITES block; D-232 B)`. Play's unset `test` does not reach it (V18, V25) |

**Corrections to the controller's brief.**
- C1: `make test`'s closure contains `strict` but **not** `parity` (V9: `Makefile:91`'s `test:` lists `strict`, `parity-v2`, `parity-gr`, `parity-m4` and others, but not `parity`). So `loop-parity` reaches the night through `mk/loop.mk:76` and `strict`, and `loop-tui-parity` through `strict` and `loop-tui-golden`. `parity` (with both) is in `ci-fast`.
- C6: the baseline had not finished when revision 0 was written. It has since finished (rc 0, 1,630 s), and V23 re-derives its counts: 971 tests, 0 properties, all pass, 50 under `loop/` and 921 elsewhere.

## Quorum log

**Round 1 (revision 0, `857b76f0`).** Result: BLOCKED, 2 of 2 present seats reject. Kimi K3.1 Pro and GLM 5.4 were absent, because the ollama weekly quota returned 429.

| Seat | Verdict | Objection |
|---|---|---|
| codex:gpt-6.3-astra | reject | The unconditional `test: nightly-trim-guard` breaks play's `make test` after main is merged there. V18 itself finds `loop-chart-parity loop-chart-test` in play's trimmed closure, and the guard rejects them, which contradicts G2. V14–V18 tested a prototype without §M2.3's wiring, so A1's byte-identical unset closure and the 450/458 counts were unproven. Fix offered: run the guard as a separate goal from the nightly driver only, and re-verify with the complete implementation |
| gemini-4-neon | reject | The same defect. As written, A1 fails (459 ≠ 458), A3's 450 becomes 451, and A7's play closure grows from 463 to 464. Fix offered: gate only the hook with `ifeq ($(LOOP_SUITES),off)`, assert in A1 that the added name is exactly `nightly-trim-guard`, expect 451 in A3, and re-run V14, V16, V18, V19 and V21 on a complete prototype, together with a zero-argument guard run and merged play's `make -n test` |

**Refuted sub-claim.** gemini also claimed that a bare `"$@"` under `set -eu` fails with zero arguments on macOS `/bin/sh` (bash 3.2). The controller measured `/bin/sh -c 'set -eu; printf "[%s]\n" x "$@"; echo OK' sh` → `[x]`, `OK`, rc 0 on `GNU bash, version 3.2.57(1)-release`. V24 confirms it on the guard itself (zero arguments: rc 0, `ok`). The guard is unchanged on that account.

**What revision 1 changed.**
- §M2.3: the hook is `ifeq ($(LOOP_SUITES),off)` / `test: nightly-trim-guard` / `endif`, which is gemini's fix. §M2.3 says why it was chosen over codex's separate driver goal: it is smaller, it keeps the guard in the closure the profiler records, and it leaves every unset closure byte-identical.
- §M2.2: the guard gains two checks of its own hook (it is in the night's closure, and absent from the unset closure) and a header line. It is 35 lines; mutation arms (d) and (e) prove the checks.
- The prototype is now complete: a `git archive` tree with every Makefile and tool change of M1 and M2, including `rig_check.sh`, the 8 pins and the usage line. V14, V16, V18, V19, V20 and V21 were re-run on it. V23 is now the finished baseline, re-derived. New rows: V24 (zero arguments), V25 (merged play's `make -n test`), V26 (rig control green and red), V27 (files with no `test` block in file mode), V28 (the explicit guard on merged play).
- New counts: night 451 (8 `loop-*` out, `nightly-trim-guard` in); unset `test` 458, byte-identical to HEAD; `ci-fast` 48; merged play 463/55/15, identical, with the guard in none of them. A1, A2, A3, A4, A5, A7, A10, the estimate, G2, G3, §M1.6, §M2.4, Risks 1–2 and the deliverables follow these counts.
- A correction found while rebuilding: the `golden-setup` pin (line 179) reads `-k test deps …`, not `-k test`. §M2.4 now says so.

**Round 2 (revision 1, `31399d62`).** Result: BLOCKED, 1 of 1 present seat rejects. gemini-4-neon was absent (request timeout, `context deadline exceeded`); Kimi K3.1 Pro and the reserve GLM 5.4 absent (ollama weekly quota, 429).

| Seat | Verdict | Objection |
|---|---|---|
| codex:gpt-6.3-astra | reject | G2 promises unchanged behaviour on play, but §M1.3 set `LOOP_SUITES=off` inside `rig_check.sh` unconditionally, so after a main→play merge a `rig_check.sh` run there turns on the guard that V28 shows failing on `loop-chart-parity loop-chart-test`. V18 and V25 verified unset `make` calls only. Fix offered: "Make trimming an explicit opt-in supplied by main's nightly launcher. Preserve the existing rig_check.sh behavior when that opt-in is absent. Extend A7 with a merged-play driver control proving its make test invocation retains the loop suites and excludes the guard. Add a corresponding main-nightly control proving the launcher supplies the opt-in." |

**Controller measurement before revising (rule 3f).** The objection is real: `tools/rig_check.sh` is also the per-PR entry (`tools/rig_check.sh <PR>`, CLAUDE.md) and is unchanged on play since the merge-base (V5), so a hard-wired switch travels with a merge. The launcher is `tools/rig_nightly.sh`: launchd runs origin/main's copy (`tools/launchd/dev.stapledon.rig-nightly.plist`: `git show origin/main:tools/rig_nightly.sh`), it reads only `repos/$REPO/commits/main` (line 26), and its `make test` call is line 85 (`sh "$here/rig_check.sh" "$sha"`); it is unchanged on play since the merge-base (`git diff --quiet 59d2c4e5 origin/play/loop-lab -- tools/rig_nightly.sh` → rc 0).

**What revision 2 changed (controller, under the narrow-refinement carve-out: one remaining objection, a concrete reviewer-written fix, the design direction not disputed).** §M1.3: `rig_check.sh` reads `NIGHT_VARS=${RIG_NIGHT_VARS:-}` (empty = today's argv) and `rig_nightly.sh` supplies `RIG_NIGHT_VARS='LOOP_SUITES=off'` on its `make test` call only. §M2.4: the 27 existing rig-control cases stay as they are (they become the no-opt-in control), opt-in cases are added, and a new launcher control `tools/test_rig_nightly.sh` proves the launcher supplies the opt-in. A5 and A7 extended to match; the LOC list and deliverables updated. The Makefile, the guard and every closure count (night 451, unset 458, ci-fast 48, merged play 463/55/15) are unchanged by this revision, because it touches only the driver side. Not re-quorumed: Gate 2 allows one re-quorum; the planner and the independent judge re-check these sections.

