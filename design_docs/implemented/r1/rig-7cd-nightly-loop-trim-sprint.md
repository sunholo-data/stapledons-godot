# Sprint plan for row 7cd · Trim loop-lab suites from main’s nightly

**Sprint** R1-7CD-NIGHTLY-LOOP-TRIM · **Iteration** 197 · **Release** r1 · **Status** planned · 2026-12-20
[Approved design, revision 2](rig-7cd-nightly-loop-trim.md) · [D-232 B](../../stapledon-mission.md#decision-ledger) · [Merge rules](../../../CLAUDE.md#commands)

## Summary and baseline

Only main’s nightly launcher opts its headless half into `LOOP_SUITES=off`. Remove eight loop targets and four loop test files from that run, retain the whole-package type check and keep D-177’s **9,000 s** bound. Preserve the full suite for manual, PR, release and merged-play callers. D-218’s play gates and main’s fast tier continue to cover the loop.

One tooling PR, one executor session on day 1, **28 minutes** including drills and evidence (M1 10 min, M2 18 min, about 160 touched lines). The controller owns host qualification, both long A2 measurements, CI, landing and A10. No game, physics, visual, package, workflow or plist work.

| Source | Check | Result |
|---|---|---|
| Controller, `3622f4c7` | `make rig-check-control` | rc 0 in 132 s. Planner re-read `/tmp/i197_base_rigctl.log` and confirmed `rig-check control: 27 cases, 0 failures`, including caller-poison, keep-going and suite-profile. |
| Controller, `69e6166a` | `cd sim && ailang test --package . --json` | `/tmp/i197_base_pkgtest.rc` says `rc=0 wall=1630`. Planner re-counted `/tmp/i197_base_pkgtest.json` with jq. All 971 passed, 0 properties, 50 in loop/ (11 draw, 22 loop, 11 screens, 6 session), 921 elsewhere. Reuse this run. |
| Planner, `3622f4c7` | `git diff --name-only 69e6166a 3622f4c7`, `ailang --version`, `make --version`, `gmake --version` | Only the design changed. AILANG v1.0.0, GNU Make 3.81 and 4.4.1. `git ls-files 'sim/*_test.ail'` gives 99 files, 4 loop, 95 retained. Ten retained files have no JSON rows. |
| Planner, base | Inert `gmake -pq --eval='__nop__:' __nop__` database walk using profiler edges. `make -n --no-print-directory sim LOOP_SUITES=off` | `test` 458, `ci-fast` 48, both with eight loop targets. `test` includes `strict` and excludes `parity`. Standalone `strict` and `parity` each have 14. Even with off, sim prints `cd sim && ailang test --package .`. |
| [Design V16–V28](rig-7cd-nightly-loop-trim.md#verification-log) | Complete revision 1 Makefile and guard, play `07284c80` at merge base `59d2c4e5` | Night 451, 95 files, guard ~0.45 s. Play 463/55/15. Explicit guard on merged play rejects both chart targets. V26 measured the superseded driver, so collect fresh revision 2 evidence. |

**Planner findings and decisions**

- The header, non-goal excluding launcher edits, PR example in §M2.3 and moved pins in V26 predate the [round 2 resolution](rig-7cd-nightly-loop-trim.md#quorum-log). Apply revision 2 §§M1.3, M2.4, A5 and A7. The 27 original cases stay. The eight additions require changing the hard-coded totals at `tools/test_rig_check.sh:276–284`. The revision 1 estimate of ~75 lines omits the expanded controls.
- A2’s example changes directory too early. In `sim/`, `make -n --no-print-directory sim LOOP_SUITES=off` exits 2 with “No rule to make target ‘sim’”. Resolve the list at the root and use pinned PATH before changing directory. A7 needs **six** changed or new shell files in total. V18 copied four.
- `mk/m45.mk:54–57` already calls `tools/test_rig_check.sh` from `test: rig-check-control`. A second recipe line changes A7’s byte comparison. A planner `gmake -n` probe with that line added in memory printed two commands instead of one. Invoke the launcher control from the existing shell harness once, keeping the Make recipe intact. This also keeps the original play dry run comparable. No defect found in the design’s Makefile blocks or 35-line guard. Use them verbatim.

**Registry reuse** Both milestones use repository-specific shell and Make glue, with `action: none` for packages. M1 reuses the profiler’s graph walk. M2 reuses the rig fixtures. No AILANG modules or package-like capabilities are added.

### Execution setup

Use a fresh shell from the clone root, with one short, private scratch path. Run each executor command or short block under `perl -e 'alarm 290; exec @ARGV'` (use `sh -c` for a block). Preserve the scratch path across calls. Capture actual statuses and matching lines in the sprint notes. Clean only the scratch directory on exit. No Git writes by the executor.

```sh
export PATH="$PWD/runtime/bin:$PATH" LC_ALL=C
unset LOOP_SUITES RIG_NIGHT_VARS RIG_CHECK_NESTED AILANG MAKEFLAGS MAKELEVEL MFLAGS MAKEOVERRIDES GNUMAKEFLAGS
D=$(mktemp -d "$PWD/.7.XXXXXX") || exit 1
export D TMPDIR="$D"
test "${#D}" -le 75 || exit 1
git show 3622f4c7:Makefile > "$D/base.mk"
git show 3622f4c7:tools/rig_check.sh > "$D/base-check.sh"
git show 3622f4c7:tools/rig_nightly.sh > "$D/base-night.sh"
```

Use the fixed base even after the controller commits. Capture each command’s result separately, including expected failures. Run the setup in `/bin/sh` or bash so the shell examples use the same expansion rules. Any gate needing network, real `sysctl`/`ps` or writes outside the clone is **UNINFORMATIVE UNDER SANDBOX**. The controller runs those gates outside it. Never count probe failures, missing tools, timeouts or syntax failures as a mutation kill. No executor `make test`, `make sim`, `make ci-fast`, package tests, real rig, GPU work or whole-suite dry run.

## M1 · Gate loop includes and sim discovery, then guard both

**Files** `Makefile`, `tools/suite_profile.sh`, new `tools/nightly_trim_guard.sh` · **Estimate** 10 min, ~57 lines · **Depends on** base only.

1. **RED on base.** `sh tools/suite_profile.sh closure --make gmake -- test` must exit 1 with `suite-profile: expected run, summary, targets, compare, gap, agree or report`. Save the off-mode package line above. Add only design §M2.1’s `closure)` arm before `summary)` and update usage. Copy §M2.2 verbatim. Run drill C while the real Makefile is still untouched. Require the missing hook, all eight leaks and package diagnostic.
2. Insert §M1.1’s lazy block above `sim:` and change just its test line. Preserve `$(AILANG) check --package sim`, both recursive recipes, the sorted recursive walk and empty-list sentinel. Gate only `mk/loop-tui.mk` and `mk/loop.mk` per §M1.2. Keep `mk/loop-agent.mk` outside. Insert §M2.3 after the sim recipe with a real tab and only the `test:` hook under `ifeq ($(LOOP_SUITES),off)`. Round 1 established why the hook needs its own gate. Keep the guard’s environment reset.
3. **GREEN.** Run the comparisons below, A3 and all A4 drills. Rerun the clean guard after the mutations. `sh -n` each changed shell file separately.

**Executor gates** A1, A3, A4, A6 graph, standalone strict/parity comparisons. **Controller gates** repeat these on the final head, confirm the profiled A3 arm and run A2. A6 execution belongs to GitHub CI.

### A1, A3 and A6 commands

```sh
graph() { sh tools/suite_profile.sh closure --make gmake -- "$@"; }
for goal in test ci-fast strict parity; do
  graph -f "$D/base.mk" "$goal" > "$D/$goal.base" || exit 1
  graph "$goal" > "$D/$goal.day" || exit 1
  cmp "$D/$goal.base" "$D/$goal.day" || exit 1
done
graph LOOP_SUITES=off test > "$D/night" || exit 1
wc -l "$D"/*.day "$D/night"
comm -23 "$D/test.day" "$D/night"
comm -13 "$D/test.day" "$D/night"
awk '/^loop-/{l++} /^nightly-trim-guard$/{g++} END{print l+0,g+0}' "$D/night"
awk '/^loop-/{l++} /^nightly-trim-guard$/{g++} END{print l+0,g+0}' "$D/ci-fast.day"
make -n --no-print-directory sim LOOP_SUITES=off | grep -x 'ailang check --package sim'
make nightly-trim-guard
sh tools/nightly_trim_guard.sh
gmake -k -j2 LOOP_SUITES=off nightly-trim-guard
```

Require four silent comparisons (458/48/14/14 in loop order), night 451. Exactly `loop-firewall loop-parity loop-replay-test loop-test loop-tui-firewall loop-tui-golden loop-tui-parity loop-tui-test` leave, only `nightly-trim-guard` enters. Counts are `0 1` and `8 0`. The type check must print. All three guard commands exit 0 with `nightly-trim-guard: ok`, 451 targets, 95 files, no loop targets or loop files. Its planted positive, independent file comparison and unset controls must run.

**Controller, profiled A3** Run `sh tools/suite_profile.sh run --make gmake --out "$D/prof" -- -k LOOP_SUITES=off nightly-trim-guard`. Require rc 0, the same ok line and `awk -F '\t' '$7=="nightly-trim-guard"{n++} END{exit !n}' "$D/prof/profile.tsv"` green. This probes attribution with real load sampling. Its single-goal closure is separate from A1’s `test` graph.

## M2 · Opt in at the launcher and prove both boundaries

**Files** `tools/test_rig_check.sh`, new `tools/test_rig_nightly.sh`, `tools/rig_check.sh`, `tools/rig_nightly.sh`, `CLAUDE.md` · **Estimate** 18 min, ~103 lines · **Depends on** M1.

1. **Tests first.** Add `RIG_NIGHT_VARS` to the harness’s initial `unset`. Leave the original 27 cases and pins intact. After `preport profile-red` insert a block delimited by `# BEGIN D-232 cases` and `# END D-232 cases`. Export `RIG_NIGHT_VARS=LOOP_SUITES=off` only for that block and unset immediately afterwards. Run in the current shell so `fails` survives. Use `night-` prefixed case names throughout, including matching log paths.
   - Copy the `order` calls for `golden-setup`, `full-no-setup` and `test-hang`. Expect `sky-assets -k LOOP_SUITES=off test`, followed only for `--golden` by `deps starmap-assets planet-assets import golden`. Preserve the 2 s hang and reaper assertions.
   - Copy the five `prun`/`pcase`/`preport` groups for `profile-on`, `profile-off`, `profile-absent`, `gmake-missing` and `profile-trace`. Change only the test suffix in each regex to `-k LOOP_SUITES=off test$`. Keep the original trace, shell, fallback and summary assertions. Match the prefixed fallback names in `prun`’s long-version selection too.
   - Change the nested count to 34, outer to 35, and both `26` references in caller-poison’s check/message to 34. Include `RIG_NIGHT_VARS=LOOP_SUITES=off` in the poison environment. After the nested verdict, inside the outer-only branch, run `sh "$TOOLS/test_rig_nightly.sh"` and propagate failure. Treat this as a separate launcher verdict outside the 35 driver cases. `make test` reaches it via `mk/m45.mk:55–57` → `rig-check-control` → `test_rig_check.sh`. Verify `make -n rig-check-control` still prints only `sh tools/test_rig_check.sh tools/rig_check.sh` and the actual target reports both controls.
2. **RED on base drivers.** Build the launcher control below. Before changing either production script run D and L in the drill table. Save both failures separately. For the controller’s full RED replay, use a scratch copy of the proposed tree with only the two base drivers restored from `$D`. Run `make rig-check-control` there and require the new argv failures. Run the launcher control separately too. The default pins should stay green.
3. **Implement revision 2 §M1.3.** After `TEST_S` add `NIGHT_VARS=${RIG_NIGHT_VARS:-}` and the design comment. Replace `-k test` with `-k $NIGHT_VARS test` at all four base sites (113/116/119/122). Leave the expansion unquoted so empty supplies zero words. Keep `$trace`, order, watchdog, setup, status and golden calls. At launcher line 85 prefix only `sh "$here/rig_check.sh" "$sha"` with `RIG_NIGHT_VARS='LOOP_SUITES=off'` and cite D-232 B. Leave line 89 alone. Add the exact sentence from design §M2.5 to CLAUDE.md’s nightly paragraph.
4. **GREEN.** Run the focused driver and standalone launcher against the changed scripts. Drill the missing opt-in, golden leakage and unconditional trim. Repeat clean. Require `sh -n` on each script, `grep -Fc -- '-k $NIGHT_VARS test' tools/rig_check.sh` = 4, `grep -F 'TEST_S=${RIG_TEST_S:-9000}' tools/rig_check.sh` still matches and `make python-guard uid-guard` (A8) exits 0 with both ok lines. Review `git diff --check` and the two new files.

**Executor gates** A5 focused and launcher, driver drills, A8 and M1 regression. **Controller gates outside sandbox** full A5 RED/GREEN, A7 including the merged driver, final A8 after tracking new files, A6 via CI. `suite_profile.sh run` probes `sysctl` at lines 156–158 and during sampling. The full harness also deliberately passes a long TMPDIR that triggers `/tmp` fallback at lines 12–16. A sandbox summary cannot qualify A5 or A7.

### Focused A5 in the clone

Extract the real helpers and new block into scratch. Reuse the deterministic probe from `test_suite_profile.sh:16–19` in both stub paths, including `nogmake`. This fixture exercises all eight opt-ins without the slow nested controls, real load reads or external temp fallback. Preserve the existing case function names and marker lines.

```sh
cp tools/suite_profile.sh tools/timed_recipe_shell.sh "$D/"
sed -n '17,18p' tools/test_suite_profile.sh > "$D/sysctl"
chmod +x "$D/sysctl"
awk '
  /^# run <case>/ {prefix=0}
  NR==1 {prefix=1}
  prefix {print; next}
  /^alive\(\)/,/^reaped\(\)/ {print}
  /^order\(\)/,/^}/ {print}
  /^prun\(\)/,/^preport\(\)/ {print}
  /^# BEGIN D-232 cases/ {
    print "cp \"$TOOLS/sysctl\" \"$T/bin/\""
    print "cp \"$TOOLS/sysctl\" \"$T/nogmake/\""
    print "order default-full \"\" none 0 \"sky-assets -k test\" success \"make test green\""
  }
  /^# BEGIN D-232 cases/,/^# END D-232 cases/ {print}
  END {print "test \"$fails\" = 0"}
' tools/test_rig_check.sh > "$D/focus.sh"
sh "$D/focus.sh" tools/rig_check.sh
sh tools/test_rig_nightly.sh
```

Require nine `: ok` driver lines (default plus eight `night-`), both launcher phases and rc 0 for each command. Check that the probe file contains the shebang and both `vm.loadavg` and `hw.ncpu` answers. For full A5 the controller runs `make rig-check-control` and `sh tools/test_rig_nightly.sh` independently with the 290 s limit per command. Expect `rig-check control: 35 cases, 0 failures`, `caller-poison: ok` and `rig-nightly control: ok` on the final tree. V26’s 27/9 result is historical.

### Launcher control specification

An end-to-end stub is practical. Use POSIX `sh`, `set -eu` and an optional first argument defaulting to `tools/rig_nightly.sh` for mutations. Resolve it before changing directory. Model the adjacent scripts on `test_rig_keep_going.sh:14–20`. Never invoke launchd, the real driver or a real GitHub client.

- Allocate `T=$(mktemp -d "${TMPDIR:-/tmp}/rig-night.XXXXXX")` with a physical absolute path, trap cleanup on EXIT and exit on signals. Put `home`, `tmp`, `bin`, the launcher copy, sibling `rig_check.sh`, transcripts, snapshots and captured stdout/stderr under `$T`. Run from there using `env -i HOME="$T/home" TMPDIR="$T/tmp" PATH="$T/bin:/usr/bin:/bin" RIG_NIGHTLY_FORCE=1 ROOT="$T" PHASE="$phase" SHA="$sha" /bin/sh ./rig_nightly.sh`. No inherited opt-in, credentials, `RIG_DIR` or Make flags. Use `sha=0123456789abcdef0123456789abcdef01234567`. Run twice with `phase=test` and `phase=golden`. Each launcher process runs at most one half.
- Make `$T/bin/gh` executable and verify PATH resolution. Log each request in the phase directory or a phase-specific file. Allow exactly four reads per invocation in order. For `api repos/sunholo-data/stapledons-godot/commits/main -q .sha` print the SHA. For `api repos/sunholo-data/stapledons-godot/commits/$SHA/statuses -q …` inspect `$4` for the quoted context `rig/full` then `rig/golden`. Return the **filtered string**, one space and newline for no verdict, for both on the test run. On the golden run return `success ` for full and one space for golden. For `issue list --repo sunholo-data/stapledons-godot --label nightly-rig --state open --json number -q '.[0].number // ""'` return empty output and rc 0. No open issue means no close. Any other request, including issue create/comment/close, label create or status post, appends to `$ROOT/unexpected` and exits 97. Assert the file is absent even if the caller ignores the status. Never delegate to real `gh`.
- In the sibling stub append `printf '%s\n' "$#" "$@" "RIG_NIGHT_VARS=${RIG_NIGHT_VARS-<unset>}"` to `"$ROOT/$PHASE.calls"` and exit 0 without a log pointer. Compare whole files. Test must have three lines (`1`, SHA, `RIG_NIGHT_VARS=LOOP_SUITES=off`). Golden must have four (`2`, SHA, `--golden-only`, `RIG_NIGHT_VARS=<unset>`). Require rc 0, exactly one call per phase, the four reads, no unexpected file and `main 01234567 make test green` or `main 01234567 make golden green`. Emit the exact phase failure lines in L/G below and `rig-nightly control: ok` only after both pass.
- **External commands audited at lines 23–131.** Normal path uses `dirname`, `date`, `gh`, `cut`, `mktemp`, `sh`, `cat`, `sed`, `head`, `rm` plus shell builtins. Force skips `pgrep`, `sysctl`, `awk`, `curl`, absolute `/usr/bin/python3` and `sleep` in the idle checks. Stub `curl`, `pgrep` and `sysctl` to log unexpected calls and fail. `tail` and the error extractor’s `awk` are confined to close/error handling. The only launcher files are `mktemp -t rig-nightly` (redirected driver output, removed at line 130) and on failure `mktemp -t rig-nightly-body` (left for root cleanup). Wrap `mktemp` in the private bin to accept just those `-t` prefixes, log the request and exec `/usr/bin/mktemp "$TMPDIR/$2.XXXXXX"`. Expect one output allocation per phase, no body and no remaining output. `rlog` is only read. Other redirects go to captured streams or `/dev/null`. There is no persistent launcher state file.
- **Observation only.** Before and after both runs, including failure, compare snapshots stored inside `$T`. For each real path record absence or `shasum -a 256` and `wc -l` for existing regular files. Include the plist’s `/Users/voightkampff/Library/Logs/stapledon-rig-nightly.log`, the original launcher and sibling, plus the possible real driver paths using the original `RIG_DIR` or `${TMPDIR:-/tmp}/rig-check/$sha` before isolation (`.log`, `.golden.log`, `.profile/{header.txt,closure.txt,profile.tsv,load.tsv}`, directory existence). Neither the plist nor driver runs here. Never create, seed, truncate, restore or remove a real file. Fail on any delta and investigate concurrent log activity separately. All writes, including the positive call records, stay inside the disposable root.

## Mutation drills

Build these fixtures in `$D` after the corresponding GREEN, except the base copies already available for first RED. Check that each edit changed the intended line. Every command in the table must exit **1** and show the indicated failure line or quoted substring. Capture diagnostics before cleanup. Rerun clean A3 and focused A5 afterwards.

```sh
printf 'test: loop-creep\nloop-creep:\n' > "$D/creep.mk"
sed 's/test $(SIM_TEST_ARGS)/test --package ./' Makefile > "$D/rev.mk"
awk '/^ifeq \(\$\(LOOP_SUITES\),off\)$/ {getline; print; getline; next} {print}' Makefile > "$D/ungated.mk"
awk '/^ifeq \(\$\(LOOP_SUITES\),off\)$/ {getline; getline; next} {print}' Makefile > "$D/nohook.mk"
sed 's/ -k \$NIGHT_VARS test/ -k LOOP_SUITES=off test/g' tools/rig_check.sh > "$D/always.sh"
sed '/--golden-only > /s/^  sh /  RIG_NIGHT_VARS=LOOP_SUITES=off sh /' tools/rig_nightly.sh > "$D/leak.sh"
sed "s/RIG_NIGHT_VARS='LOOP_SUITES=off' sh /sh /" tools/rig_nightly.sh > "$D/drop.sh"
```

| Mutation | Exact command that must go RED | Expected failure line or stable part |
|---|---|---|
| A4a · extra loop prerequisite | `sh tools/nightly_trim_guard.sh -f Makefile -f "$D/creep.mk"` | `nightly-trim-guard: FAIL loop targets in the nightly closure: loop-creep` |
| A4b · restore package discovery | `sh tools/nightly_trim_guard.sh -f "$D/rev.mk"` | `nightly-trim-guard: FAIL make sim (LOOP_SUITES=off) still runs ailang test --package (sim/loop/ included)` |
| C / A4c · base Makefile | `sh tools/nightly_trim_guard.sh -f "$D/base.mk"` | `FAIL the nightly closure lacks nightly-trim-guard`, `FAIL loop targets in the nightly closure:` with all eight A1 names, and `still runs ailang test --package` |
| A4d · remove only the condition | `sh tools/nightly_trim_guard.sh -f "$D/ungated.mk"` | `nightly-trim-guard: FAIL the unset closure runs nightly-trim-guard` |
| A4e · delete the hook | `sh tools/nightly_trim_guard.sh -f "$D/nohook.mk"` | `nightly-trim-guard: FAIL the nightly closure lacks nightly-trim-guard` |
| D · base driver ignores opt-in | `sh "$D/focus.sh" "$D/base-check.sh"` | `rig-check control night-full-no-setup: FAIL` with `make calls [sky-assets -k test], want [sky-assets -k LOOP_SUITES=off test]`. All eight new pins fail, default passes. |
| P · force trim on every caller (round 2) | `sh "$D/focus.sh" "$D/always.sh"` | `rig-check control default-full: FAIL` with `make calls [sky-assets -k LOOP_SUITES=off test], want [sky-assets -k test]` |
| L · base launcher | `sh tools/test_rig_nightly.sh "$D/base-night.sh"` | `rig-nightly control: FAIL test expected RIG_NIGHT_VARS=LOOP_SUITES=off` |
| L2 · drop just the launcher assignment | `sh tools/test_rig_nightly.sh "$D/drop.sh"` | `rig-nightly control: FAIL test expected RIG_NIGHT_VARS=LOOP_SUITES=off` |
| G · leak assignment to golden | `sh tools/test_rig_nightly.sh "$D/leak.sh"` | `rig-nightly control: FAIL golden expected RIG_NIGHT_VARS unset` |

## Controller acceptance and landing

**CONTROLLER ONLY, outside sandbox.** Qualify the combined head with the milestone gates above. Use fresh scratch and pinned PATH. A2 is long-running controller work, roughly 27 minutes per package run. A10 waits for the scheduled night. Neither consumes executor time.

### A2 · Compare the two sim test invocations

Reuse the controller’s completed `69e6166a` baseline. If lost, the controller alone regenerates it from that base with `(cd sim && ailang test --package . --json)` and records status. On the candidate, away from the nightly, use `/bin/sh` with `set -e` and disable globbing. Record elapsed seconds, host load before and after, and rc. Check the extraction before invoking AILANG to avoid accidentally running the default suite.

```sh
set -ef
D=$(mktemp -d /tmp/i197-rows.XXXXXX)
export PATH="$PWD/runtime/bin:$PATH" LC_ALL=C
base=/tmp/i197_base_pkgtest.json
make -n --no-print-directory sim LOOP_SUITES=off > "$D/sim.dry"
sed -n 's/^cd sim && [^ ]* test //p' "$D/sim.dry" > "$D/args"
test "$(wc -l < "$D/args")" -eq 1
set -- $(cat "$D/args")
test "$#" -eq 95
printf '%s\n' "$@" > "$D/actual"
git ls-files 'sim/*_test.ail' | sed -e '/^sim\/loop\//d' -e 's,^sim/,,' | sort > "$D/expected"
cmp "$D/expected" "$D/actual"
uptime
start=$(date +%s)
rc=0
(cd sim && ailang test --json "$@") > "$D/new.json" || rc=$?
echo "rc=$rc wall=$(($(date +%s)-start))"
uptime
test "$rc" -eq 0
rows() {
  jq -r '(.tests[], (.properties // [])[]) | [(.location | sub(":[0-9]+:[0-9]+$";"")), .name, .status] | @tsv' "$1" | sort
}
rows "$base" > "$D/all"
test "$(grep -c '^loop/' "$D/all")" -eq 50
grep -v '^loop/' "$D/all" > "$D/nonloop"
rows "$D/new.json" > "$D/new"
cmp "$D/nonloop" "$D/new"
jq -e '.total_tests == 921 and .passed_tests == 921 and .success == true' "$D/new.json"
```

Expect exactly 50 removed rows, both comparisons silent, 921 passes and true. Preserve duplicates and any properties. Compare timing with 1,630 s at load 7–13. Report slowdowns even if equality holds.

### A7 · Simulate main into play without touching a branch

Use controller scratch **outside** any Git tree, with `ROOT=$PWD` saved at the candidate. Keep both play trees on the same make and PATH. Use a fresh `$D` there and a fresh shell with the candidate’s pinned PATH. No checkout or merge into the live play clone.

```sh
set +f
ROOT=$PWD
D=$(mktemp -d /tmp/i197-play.XXXXXX) || exit 1
P=07284c80
mkdir "$D/play" "$D/merged" "$D/bin"
git archive "$P" Makefile mk tools sim | tar -x -C "$D/play"
cp -R "$D/play/." "$D/merged/"
git show 59d2c4e5:Makefile > "$D/ancestor.mk"
git merge-file -p "$D/play/Makefile" "$D/ancestor.mk" Makefile > "$D/merged/Makefile" || exit 1
for f in suite_profile nightly_trim_guard rig_check rig_nightly test_rig_check test_rig_nightly; do
  cp "tools/$f.sh" "$D/merged/tools/" || exit 1
done
for tool in curl gsutil gcloud wget gh; do
  printf '#!/bin/sh\nexit 1\n' > "$D/bin/$tool"
  chmod +x "$D/bin/$tool"
done
unset RIG_NIGHT_VARS LOOP_SUITES RIG_CHECK_NESTED
for tree in play merged; do
  for goal in test ci-fast ci-loop; do
    (cd "$D/$tree" && sh "$ROOT/tools/suite_profile.sh" closure --make gmake -- "$goal") > "$D/$tree.$goal" || exit 1
  done
  rc=0
  (cd "$D/$tree" && PATH="$D/bin:$PATH" gmake -n -k --no-print-directory test) > "$D/$tree.raw" 2> "$D/$tree.err" || rc=$?
  echo "$tree dry rc=$rc"
  TREE="$D/$tree" perl -pe 's/\Q$ENV{TREE}\E/TREE/g; s/in [0-9.]+ s/in N s/g; s/sleep [0-9.]+/sleep N/g' "$D/$tree.raw" > "$D/$tree.norm"
done
for goal in test ci-fast ci-loop; do
  cmp "$D/play.$goal" "$D/merged.$goal" || exit 1
  wc -l "$D/merged.$goal"
  grep -cx nightly-trim-guard "$D/merged.$goal" || :
done
cmp "$D/play.norm" "$D/merged.norm" || exit 1
wc -l "$D/"*.norm
grep -Ec 'nightly[-_]trim[-_]guard' "$D/"*.norm || :
grep -Fx 'cd sim && ailang test --package .' "$D/merged.norm"
grep -c '^loop-' "$D/merged.test"
grep -c 'commits/main' "$D/merged/tools/rig_nightly.sh"
(cd "$D/merged" && sh tools/test_rig_check.sh)
```

Require merge rc 0, closures byte-identical at 463/55/15, no guard, loop targets present in merged `test`, one main commit read and unchanged sim package line. V25 saw 1,665 lines each and matching rc 2 from seven missing-data/Godot targets. Compare stderr targets and inspect any raw diff. Accept only the same archive limitations and documented path, time or process-ID noise. Never erase a recipe difference. Lines containing `$(MAKE)` may execute even under `-n`, hence the stubs. The merged driver must pass all 35 cases including all 27 original cases with unset argv `-k test`, and the launcher control. The explicit trimmed play graph is outside the play gate.

### A6, A9 and A10

| Owner and timing | Command | Pass condition or observation |
|---|---|---|
| GitHub fast tier, controller checks PR | `make ci-fast` | Green plus M1’s byte-identical 48-name closure with eight loop targets. |
| Controller report, A9 | Set `OLD` to the `2b6eed52` profile.tsv. Run `awk -F'\t' '$5<=1 && ($6==$7\|\|$7=="") && $7 ~ /^loop-/ {w+=($2-$1)/1000} END{printf "%.1f\n",w}' "$OLD"` | 347.0 s in direct targets plus the loop share of A2. Design V9/V12 predict ~460–570 s total savings from 7,879 s. Report measured wall and load separately. No speed threshold. |
| Controller after merge, A10 | Set `P` to the first trimmed rig/full profile directory and `LOG` to its matching full log. Run `awk -F'\t' '$7 ~ /^loop-/{n++} END{print n+0}' "$P/profile.tsv"`, `grep -c '^loop-' "$P/closure.txt"`, `grep -cx nightly-trim-guard "$P/closure.txt"`, `grep -F 'nightly-trim-guard: ok' "$LOG"` | Require nonempty artifacts for that main SHA, green rig/full, 0 loop rows, 0 loop names, exactly 1 guard name and the guard’s ok line. A zero-match grep returns 1. Save this profile as the new baseline. |

**Landing** Controller collects qualified evidence, green CI and an independent cross-family evaluation (D-166 C, ≥70/100). At landing add the D-232 B Unreleased entry, move the design and sprint to implemented/r1, update state paths and handle charter/roadmap bookkeeping. Keep A10 pending until observed.

## Risks and scope

| Risk | Mitigation |
|---|---|
| A future play merge brings `mk/loop-chart.mk` | V28 names `loop-chart-parity` and `loop-chart-test`. Run `make nightly-trim-guard` as a targeted gate on that merge PR and gate new includes there. Leave play and `mk/loop*.mk` alone here. |
| Caller variables escape or hide a missing switch | Preserve the guard’s `unset`, the nested poison case, default driver pins and clean launcher environment. An explicit shell `LOOP_SUITES=off` also trims a manual run. |
| File mode changes discovery or runtime | A3 checks the file list against disk, A2 checks actual rows and timing. Keep the 9,000 s bound even if host load obscures the savings. |
| Wrong baseline or misleading green | Profile compare/agree reject different closures. Keep pre-trim evidence separate. Full rig controls and merged play require host qualification. A10 proves the hook ran in production. |
