# Sprint plan for rows 7bc and 7bb · Rig watchdog bound and profiler barrier

**Sprint** R1-7BC-7BB-BOUND-BARRIER · **Iteration** 137 · **Release** r1 · **Status** planned. Mark’s D-177 A ruling authorizes both fixes as one tooling row. The approved revision 3 incorporates the three-reviewer quorum’s two rounds of feedback. [Approved design](rig-7bc-7bb-bound-and-barrier.md) · [Decision ledger](../../stapledon-mission.md#decision-ledger)

## Summary and baseline

Raise the nightly `rig/full` watchdog from 7,200 s to 9,000 s, then replace the `top-target-j2` overlap check with a wall-clock-bounded barrier. Land M1 and M2 in one PR. Plan one working day, about 4 hours including fixture runs and evidence review. The previous bound came from D-126 C. [7,200 s sprint](../../implemented/r1/rig-watchdog-7200-sprint.md)

| Source | Check | Result |
|---|---|---|
| Controller, before routing, untouched `origin/main` at `ee8e207d` | `make rig-check-control` | rc 0 in 157 s, `rig-check control: 27 cases, 0 failures`. The nested `sh tools/test_suite_profile.sh` passed (`rig-check control suite-profile: ok`). |
| Planner, `dd58a97d` on `sprint/r1-7bc-7bb-iter137` | A1 below and source inspection | Line 26 still has `:-7200`. A1 counts six `bound 7200s` matches. The implementation and gate files match `ee8e207d`. GNU Make 3.81 and 4.4.1 are on `PATH`. |
| Designer, scratch copy of the real harness | A3, A6, A7 and A8 | Full profiler control rc 0 in 41 s (44 cases). A6 rc 0 in 10 s with `1 4` for both children. A7 unset rc 0 and delay 4 rc 1 in 9 s. A8 rc 1 in 30 s with `0 15` for child-p. [Design verification V20–V26](rig-7bc-7bb-bound-and-barrier.md#verification-log) |

The planner verified both Make targets in `mk/m45.mk` and `Makefile`, CI’s PR invocation in `.github/workflows/ci.yml`, the harness’s single-case selector, and the shell commands used below. The latest change to the rig-check and profiler control files at the measured base was the November 24 row 7aw follow-up (`56ef2014`). Time estimates use the design’s budgets and measured fixture timings.

**Registry reuse** M1 reuses the POSIX rig control and its keep-going fixture. M2 reuses the profiler harness and wrapper. Both milestones have `action: none` for AILANG packages.

## M1 · Row 7bc · Raise the rig/full watchdog

**Files** `tools/rig_check.sh`, `tools/test_rig_check.sh`, `tools/test_rig_keep_going.sh` · **Estimate** ~1 h, seven changed lines · **Acceptance** A1–A2.

**Baseline correction.** The design’s inventory missed four `bound 7200s` pins in `tools/test_rig_keep_going.sh:91,112,119,127`. That fixture unsets `RIG_TEST_S`, copies the current `rig_check.sh`, and asserts the resulting status text. `tools/test_rig_check.sh:129` runs it inside A2. Leaving those four expectations at 7,200 would leave A1 at `4` and fail A2’s `keep-going` case. M1 includes the four literal expectation updates to satisfy the approved A1 and A2.

1. **RED on base.** Run A1 before editing. The measured `:-7200` line and count `6` fail the A1 pass condition.
2. Change only `tools/rig_check.sh:26` to the line below. Run `make rig-check-control` **RED** before updating any fixtures. Save the nonzero status and the named bound mismatches in `make-test-red`, `profile-red` (also exercised by `caller-poison`) and `keep-going`. The explicit 60 s `watchdog-override` should still pass. Compare unrelated failures with the baseline for the same environment.

   ```sh
   TEST_S=${RIG_TEST_S:-9000}   # make test is 66-90 min on the Studio; D-126 C 7,200 (2026-10-28); D-177 A 9,000 (Mark, 2026-12-01)
   ```

3. Change `bound 7200s` to `bound 9000s` in `tools/test_rig_check.sh:95,261` and in the four keep-going expectations above. Preserve `watchdog-override` at lines 100–101 verbatim, including `RIG_TEST_S=60` and the `bound 60s` expectations.
4. **GREEN.** Rerun A1 and `make rig-check-control`. Require the A1 line and zero stale pins. Require A2 rc 0 on the qualified host, including `make-test-red`, `profile-red`, `caller-poison`, `keep-going` and `watchdog-override` all `ok`.

## M2 · Row 7bb · Pair the profiled children at a barrier

**Files** `tools/test_suite_profile.sh`, `CHANGELOG.md` · **Depends on** M1 · **Estimate** ~3 h, ~27 shell lines touched plus one changelog entry · **Acceptance** A3–A8 locally, A9 on the PR.

1. **RED before replacing the case.** Run both A7 arms in a fresh scratch copy of the current `tools/` tree. Use the original overlap assertion with the exact A7 fixture below. The unset arm must pass. `J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2` must go **RED** on the overlap assertion. Save both statuses and discard the mutant. The designer’s V25 measured both arms. The ordinary unmodified case passed 270/270 local trials in V11, so use the forced-delay comparison for RED.
2. Replace only the `top-target-j2` case body with revision 3’s barrier. The stale-file guard comes first. Use the literal helper and fixture writers from §M2, the existing attribution checks, and the paired-file assertions below.

```sh
rm -f "$D"/child-p.started "$D"/child-q.started "$D"/child-p.paired "$D"/child-q.paired
printf '%s\n' \
  '# barrier.sh ME OTHER DIR DELAY' \
  '# DELAY=0: publish own marker, then wait for the sibling against a 15 s wall-clock deadline.' \
  '# DELAY>0 (the drilled child): wait for the sibling marker at the same deadline, then sleep' \
  '# DELAY (go late on purpose), then publish; either way pair iff the sibling marker appeared.' \
  'me=$1; other=$2; d=$3; delay=$4; t0=$(date +%s)' \
  'if [ "$delay" -gt 0 ] 2>/dev/null; then' \
  '  while [ ! -e "$d/$other.started" ] && [ $(( $(date +%s) - t0 )) -lt 15 ]; do sleep 0.1; done' \
  '  sleep "$delay"; : > "$d/$me.started"' \
  'else' \
  '  : > "$d/$me.started"' \
  '  while [ ! -e "$d/$other.started" ] && [ $(( $(date +%s) - t0 )) -lt 15 ]; do sleep 0.1; done' \
  'fi' \
  'waited=$(( $(date +%s) - t0 ))' \
  'if [ -e "$d/$other.started" ]; then printf "1 %s\n" "$waited"; else printf "0 %s\n" "$waited"; fi > "$d/$me.paired"' \
  'exit 0' > "$D/barrier.sh"
printf 'all: p q\np q:\n\t@$(MAKE) child-$@\nchild-p:\n\t@sh %s/barrier.sh child-p child-q %s 0\n\t@sleep 0.1\nchild-q:\n\t@sh %s/barrier.sh child-q child-p %s %s\n\t@sleep 0.1\n' "$D" "$D" "$D" "$D" "${J2_DRILL_DELAY_S:-0}" > Makefile
run --jobs "${J2_JOBS:-2}" -- all
row child-p | awk -F '\t' 'END {exit !($7=="p")}'
row child-q | awk -F '\t' 'END {exit !($7=="q")}'
if [ "${J2_DRILL_DELAY_S:-0}" != 0 ] || [ "${J2_JOBS:-2}" != 2 ]; then
  cat "$D"/child-p.paired "$D"/child-q.paired
fi
[ -f "$D/child-p.paired" ]
[ -f "$D/child-q.paired" ]
[ "$(cut -d' ' -f1 "$D"/child-p.paired)" = 1 ]
[ "$(cut -d' ' -f1 "$D"/child-q.paired)" = 1 ]
if [ "${J2_DRILL_DELAY_S:-0}" -ge 4 ] 2>/dev/null; then
  [ "$(cut -d' ' -f2 "$D"/child-p.paired)" -ge 2 ]
fi ;;
```

The `%s` arguments bake the absolute `$D` and the resolved delay into the fixture when it is written. The single-quoted format preserves `$(MAKE)` and `$@` for make. Child-p starts its timer before publishing its marker. Drilled child-q waits for that marker before starting its delay. Each child has two recipe lines with its own top-target attribution in column 7. The helper exits 0 and the parent case decides success from both paired files, including child-p’s waited floor in the drill. With `J2_JOBS=1`, child-p writes `0 15` before child-q can run.

3. **GREEN on the revised case.** On an idle host rerun `J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2` (A6). Require rc 0 and two `1 <waited>` records with child-p waited ≥ 2 for each make. The harness writes these records to its case log and shows the tail on failure. For A6 success evidence, preserve the per-make logs in a scratch copy of the revised harness before its EXIT cleanup. Run A8 next and require the expected serial failure and trace.
4. Add one entry under `## Unreleased` at the top of `CHANGELOG.md`. Name **D-177 A**, **row 7bc** (7,200 s → 9,000 s) and **row 7bb** (`top-target-j2` now uses a bounded pairing barrier, with delayed and serial controls). Run A3–A5 and replay A1–A2 on the combined change. The entry lands with M2. A9 is the PR fast-tier result.

**Executor reference** The designer’s working prototype is `/tmp/claude/stap-i137/scratch137/tools/test_suite_profile.sh`. It contains a scratch-only artifact-copy line and debug `cat` output. Implement the approved case above and keep the knob-gated paired-file trace. Scratch evidence capture belongs outside the submitted diff.

## Acceptance and gates

Run the commands from the tested checkout root. For A7 use a separate scratch root with its own `tools/` copy. Start the regular gates with both J2 knobs unset and use the explicit overrides only for the drills. Run A5 in a dedicated `sh` with no other jobs, then reap all eight `yes` workers, including on interruption. When running long commands in the background, poll the logs in a bounded `date +%s` loop and collect the actual exit status. Keep A4 and A5 sequential so idle measurements precede load.

| ID | Command | Expected result |
|---|---|---|
| A1 | `sed -n '26p' tools/rig_check.sh; git grep -n 'bound 7200s' -- tools \| wc -l` | Line 26 has `TEST_S=${RIG_TEST_S:-9000}` and cites D-177 A. Count is `0`. |
| A2 | `make rig-check-control` | rc 0, `rig-check control: 27 cases, 0 failures` on the controller’s setup. The override, keep-going and nested suite-profile cases pass. |
| A3 | `sh tools/test_suite_profile.sh` | rc 0, `0 failures` (44 cases on the two-make host). |
| A4 | Idle loop below | `100/100`. A truncated count with zero failures is partial evidence. Repeat to reach all 100. |
| A5 | Eight-worker loop below | `30/30`, with all workers reaped. |
| A6 | `J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2` | Idle host, rc 0, both children pair, and child-p waited ≥ 2 on each make. V22 measured `1 4` for child-p. |
| A7 | Run the scratch mutation below with the knob unset, then at 4 | Unset rc 0. Delay 4 rc nonzero from the old overlap assertion. |
| A8 | `J2_JOBS=1 sh tools/test_suite_profile.sh top-target-j2; echo rc=$?` | Harness rc nonzero, `top-target-j2: FAIL` with child-p `0 15` in the failure tail at about 15 s per make. Read the printed harness status. |
| A9 | `make ci-fast` | Green in GitHub CI on the PR, about 10 min. The fast tier covers no changed behavior in this sprint. |

**A4**

```sh
i=0; n=0; d=$(date +%s)
while [ $i -lt 100 ] && [ $(( $(date +%s) - d )) -lt 900 ]; do
  sh tools/test_suite_profile.sh top-target-j2 >/tmp/j2.$i.log 2>&1 && n=$((n+1))
  i=$((i+1))
done
echo $n/$i
```

**A5**

```sh
for w in 1 2 3 4 5 6 7 8; do yes > /dev/null & done
lp=$(jobs -p); i=0; n=0
stop_load() {
  kill $lp 2>/dev/null
  wait
}
trap 'stop_load; exit 1' HUP INT TERM
while [ $i -lt 30 ]; do
  sh tools/test_suite_profile.sh top-target-j2 >/tmp/j2l.$i.log 2>&1 && n=$((n+1))
  i=$((i+1))
done
stop_load
trap - HUP INT TERM
echo $n/30
```

**A7** Restore the base `top-target-j2` body in the scratch copy. Use `git show ee8e207d:tools/test_suite_profile.sh | sed -n '/^[[:space:]]*top-target-j2)/,/;;/p'` so it selects the original case on any final PR commit layout. Keep the two attribution assertions, `run --jobs 2 -- all` and the original overlap awk against `"$D/out/profile.tsv"`. Replace only the fixture writer with this exact line, which puts the delay before child-q’s measured line.

```sh
printf 'all: p q\np q:\n\t@$(MAKE) child-$@\nchild-p:\n\t@sleep 0.1\nchild-q:\n\t@sleep %s\n\t@sleep 0.1\n' "${J2_DRILL_DELAY_S:-0}" > Makefile
```

```sh
unset J2_DRILL_DELAY_S J2_JOBS
sh tools/test_suite_profile.sh top-target-j2; echo rc=$?
J2_DRILL_DELAY_S=4 sh tools/test_suite_profile.sh top-target-j2; echo rc=$?
```

Save both results and dispose of the scratch mutation. Missing tools, syntax errors, timeouts and unrelated case failures do not count as a RED result.

- **Executor** Capture M1’s A1 and A2 RED evidence and M2’s two A7 arms before finishing each change. Run A1–A8, including the final `make rig-check-control` and standalone full profiler control. If load probes are denied in the executor sandbox, compare A2 with the same-environment base and record any confirmed sandbox failure as unqualified. The controller’s out-of-sandbox result supplies the qualified A2 result. Record statuses, counts, timings and paired traces in the sprint state.
- **Controller, out of sandbox** Rerun A1–A8 on the final PR head, including the fresh A7 scratch mutant. Compare A2 with the pre-routing `ee8e207d` result (157 s, 27 cases, 0 failures, nested suite-profile green). Require direct A3 green, A4 `100/100`, A5 `30/30`, A6 GREEN and the expected A7 and A8 negatives. Confirm the Unreleased entry, then obtain the independent evaluation under D-166 C.
- **CI** A9 is the GitHub fast tier on the PR. The PR workflow already runs `make ci-fast`. The nightly on main owns the full suite and GPU checks under Mark’s 2026-11-03 and 2026-11-06 merge rules. [Project merge rules](../../../CLAUDE.md#commands)

## Risks and scope

| Risk | Handling |
|---|---|
| A child start stalls beyond the 15 s barrier | The deadline is over five times the measured 2.9 s wrapper delay. The stale-marker guard and paired-file evidence let a failure identify the child that missed the deadline. The ordered drill covers the q-first case measured in V26. |
| The whole nightly exceeds 9,000 s | Recent spans of 6,946.1–7,200 s leave at least 1,800 s of margin. The overnight stall investigation stays open on row 7bc. |
| A bound-hitting run pushes the schedule later | Up to 30 min later for the separate GPU half. At the new bound the 23:30 start runs to 02:00, 15 min into the eval window. The 00:30 start runs to 03:00, 75 min into it, up from 45 min. The design assigns the window decision to D-178 as a non-blocking follow-up. Report the overlap in the iteration report. |
| Caller environment affects fixture results | The two knobs are read inside `top-target-j2` only and default to delay 0 and jobs 2. Run the normal gates with the knobs unset. Keep the existing harness prologue. |

**Out of scope** Rows 7ba and 7ay (D-176), `load-sampler`, `sampler-cleanup`, `tools/rig_nightly.sh`, `tools/launchd/dev.stapledon.rig-nightly.plist`, and the D-178 eval-window decision. Keep `parallel-overlap` out as recommended in §M2.6. It passed 150/150 idle and 120/120 loaded in V11. Fold it into the row 7bb family follow-up if it goes red in a nightly log.

**Landing** Use the two milestones as one tooling PR, with the qualified targeted gates, green fast tier and independent judge. The controller handles the design-doc move and charter bookkeeping at landing. [Approved design](rig-7bc-7bb-bound-and-barrier.md#deliverables)
