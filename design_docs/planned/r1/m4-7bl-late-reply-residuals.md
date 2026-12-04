# M4.6 row 7bl — Late-reply gate residuals

| Pillar | Relevance | Score | Alignment |
|---|---:|---:|---|
| Choices Are Final | 0 | 0 | Retain O3's byte-identity and intent-order witnesses (V3, V11). |
| The Game Doesn't Judge | 0 | 0 | Scope is two test files. |
| Time Has Emotional Weight | 0 | 0 | Keep O3's drop-not-carry pacing policy (V11). |
| The Ship Is Home | + | 0 | Preserve the gate's ability to detect a blocking frame while allowing measured host stalls. |
| Grounded Strangeness | 0 | 0 | Scope is two test files. |
| We Are Not Built For This | 0 | 0 | Crew decisions and replies are outside the change. |
| Hard sci-fi authenticity (spec) | 0 | 0 | Scope excludes physics, shaders and the sim. |
| **Net** | | **0** | **Go** under D-88 (V10). |

**Status** · Planned, revision 2 after the round-2 narrow refinement, mission iteration 146, unattended. Pillars use the locally recorded canon names and the game-vision-designer method (V10).

**Release and milestone** · R1 M4.6, queue row 7bl, clause 4 hygiene for 7av O3, routed under D-172 C.

**Priority** · P2 follow-up to 7bk. Eligible for draft PR #511 ahead of Mark's OK. The O3 merge proceeds on its own gates and Mark's dev-build OK (V10–V11).

**Implements** · The test-gate portion of [7av O3](m4-7av-o3-late-reply.md) and [R1 foundations M4.6](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r1-foundations.md), [Journey System](https://github.com/sunholo-data/stapledons-design/blob/main/features/phase3-gameplay/journey-system.md). Physics scope is empty under the [relativity spec](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md).

**Depends on** · [7bk design](m4-7bk-late-reply-load-robust.md), [sprint](m4-7bk-late-reply-load-robust-sprint.md), and tested source at `a1de1bb9`, verified on `22986075` (V1, V7–V9).

**Estimated LOC** · About 205 across two milestones in one executor session.

## Problem

- The first 16-worker set was 3/4 and the second 4/4. The O3 base was 0/4. On the head red, stream poll 29 returned pending at age 1,474,962 µs and took 56,416 µs against the frozen 50,000 µs ceiling. The same run's wake summary reached 143,798 µs and the earlier call 15 entered 53,562 µs after its scheduled boundary. OQ2's retune leaves the ceiling fixed (V2, V5–V7).
- The iteration-146 premise check refuted the prefix-wake maximum. Run 1 had a pending stream call at 56,478 µs against a 32,222 µs bound and a prefix maximum of 24,727 µs. Twice that maximum is 49,454 µs. Across six runs, just two runs had a pre-expiry stream poll above 30,000 µs, one apiece. Run 1 stopped at the red call. Run 2 applied tick 1 once at send age 1,313,879 µs and failed the old application cutoff. Runs 3–6 passed (V13, V15).
- The judge saw application ages 1,302,473, 1,302,552 and 1,304,976 µs at ambient load 10–19 in 3 of 21 runs with timing-unrelated mutations, and zero misses in three unmutated runs. The arm drives a 1,100 ms fixture against a fixed 1,300 ms send-age cutoff (V2, V8).
- CEIL60 changes only the test's ceiling from 50,000 to 60,000 µs. FLOOR5 changes only its floor from 10,000 to 5,000 µs. Both survived. WDRANGE_ONLY relaxes only the fixture's independent range comparison to `bound >= 0`. It survived ordinary traffic, while the paired WDLIVE injection exercised the range. RESCUE_ONLY continues after a failed valid control and survived on healthy input. The first-valid-control fault pair exposed that rescue (V4, V8).

## Goals and non-goals

Qualify eight consecutive loaded head runs against a paired eight-run baseline, cover the test/watchdog policy independently of traffic, and require tick 1 to apply on the first scheduled poll with a witnessed complete reply. Preserve O3's 50 ms cadence, absolute 2 s expiry, 50 ms completion budget, input order and exactly-once application. Keep the 7bk valid-control classification, cleanup arms and red-log retention (V2–V4, V11). Scope is GDScript tests and the existing Python harness. Production bridge, sim, shaders, physics, Make recipe, NDJSON and deployment are outside the change. Timing observations affect test verdicts only. Simulation inputs, clocks, replay bytes and random seeds have no timing dependency from this row.

## Design

Keep the per-poll bounds and distinguish an isolated elapsed overrun from repeated or deadline-scale waits. Witness the fixture's flush before checking the first application boundary.

### M1 — Allow one recovered pending overrun per arm

Keep the 7bk per-call bound `clampi(2 * maxi(local_late, q90), POLL_FLOOR_US, POLL_CEILING_US)`, with literals 10,000 and 50,000 µs. Derive it before calling the bridge. Apply the exception only to pre-expiry pending polls in the stream and stimulus arms. The absolute elapsed cap is 80,000 µs inclusive. A pending poll may exceed its 7bk bound once per arm, and the next poll must be pre-expiry and return within its own bound. The first ready-boundary application may confirm stimulus recovery if it passes every M2 check. An expiry poll or arm exit cannot confirm recovery. A second exceedance, consecutive or separated, fails. Result, in-flight, state and cursor checks still apply to every eligible call.

Use one test-local timing state per arm. Track `exceedances` (0 or 1), whether the exception needs a successor, and the confirmed count (0 or 1). Check the cap before comparing with the derived bound. Above the bound, admit the first overrun provisionally and set the successor flag. A valid within-bound successor clears the flag and increments the confirmed count. Use the exact guards `if elapsed_us < 0 or elapsed_us > POLL_HARD_CAP_US:` and `if exceedances > 0:` in that timing state, with `const POLL_HARD_CAP_US := 80000`. Expose the terminal check as `return not needs_recovery`. At stream expiry or an otherwise successful arm exit with an outstanding exception, report `unconfirmed pending poll recovery` under the arm's existing name. Keep the existing elapsed and bound details on timing failures and append `prior_exceedances=<n>` on rejected pending polls. Collect the maximum elapsed over all measured pre-expiry polls in these two arms, including the ready call and rejected calls. Print exactly one suite line on completed runs, `late_poll tolerated=<n> max_elapsed_us=<n>`, before the existing suite summary. Only a confirmed successor contributes to `tolerated` (0–2 per run).

**Evidence and separation.** In V18, none of 32 arm-runs had two overruns. Both stream overruns recovered on the next pre-expiry poll against that successor’s own bound. All stimulus polls were within bound. Keep one overrun per arm and round the observed maximum of 74,541 µs up to 80,000 µs on the 10 ms grid. The new state uses the measured poll and its successor. Prefix wake samples have no effect beyond the original 7bk derivation. The 80,000 µs cap sits 20,000 µs below DR11’s 100,000 µs wait.

Require the first held stimulus poll and first silent-child poll to enter by `sent + EXPIRY_US / 2`. A later first entry fails with `first poll lacks blocking witness` under the relevant arm. With that entry and a held or silent child, DR10 waits at least 1,000,000 µs toward expiry. DR11 waits at least 100,000 µs on its first full retry window, and repeated over-bound waits would also fail the count rule. Descheduling between measured entry and the bridge clock read is part of measured elapsed. If the bridge enters at expiry and returns terminal, the existing result/expiry checks reject the early-terminal call. Silent timeout, map, tour, `late_bound` and partial-stall checks keep their strict 7bk limits. DR12's repeated 30,000 µs delay fails at the second stimulus exceedance under the inherited quiet precondition. DR9 still has the stream watchdog's independent 300 ms no-end timer. DR7, DR14 and DR19 retain their 2,500 ms send-age, completion-window and 300 ms elapsed witnesses respectively (V2–V4, V9, V14).

Pin the timing state inside the counted stimulus arm with fixed inputs under `fixed-input poll policy`. Use a synthetic recovery of 2,100 µs against 32,222 µs after 56,478 µs against 32,222 µs, and require exactly one confirmed exception. Check two 60,000 µs calls against 50,000 µs consecutively, and again separated by a timely poll, with the second overrun rejected both times. Check acceptance at 80,000 µs with timely recovery, rejection at 80,001 µs, and terminal rejection with a provisional exception still outstanding. These inputs are independent of the GDScript policy literals.

**Independent stream watchdog.** The watchdog owns `POLL_FLOOR_US = 10000`, `POLL_CEILING_US = 50000`, and `POLL_HARD_CAP_US = 80000`. Before any arm, GDScript emits exactly one declaration on its own line.

```gdscript
	print("late_poll_contract %d %d %d" % [POLL_FLOOR_US, POLL_CEILING_US, POLL_HARD_CAP_US])
```

Compare the declaration to the watchdog's own tuple. Emit `ok late_poll_contract` for the tuple. Mismatches name actual and wanted floor, ceiling and hard cap in that order. Missing, duplicate or malformed declarations emit `FAIL late_poll_contract:` with the respective detail. Match the marker before parsing and keep draining after a policy failure. Leave the existing begin/end syntax at three integers per line (V14).

For each paired pre-expiry stream record, independently require nonnegative age and elapsed, a pending result, and `POLL_FLOOR_US <= bound <= POLL_CEILING_US`. Use the same one-exception, 80,000 µs and next-within-own-bound rules on those records, recomputing the stream's exception state from the pairs. At the expiry pair, or process exit after a provisional exception, fail through the existing watchdog witness if recovery is outstanding. Keep the separate expiry result, 300 ms elapsed, 2,500 ms send-age, begin/end pairing, 300 ms no-end and 90 s suite checks (V4). A policy red stays sticky through an internally green Godot summary. Stimulus and silent-child verdicts come from the GDScript arms. DR17's corrupted 2,000,000 µs bound reaches the watchdog, which rejects both the declaration and the per-call range. Do not add a GDScript range assertion that would prevent DR17's raw 12/0 control.

### M2 — Witness readiness and fence application by send age

Use a `stimulus_step` fixture that sleeps 1,100 ms on input receipt, then waits for release before flushing the normal small tick-1 reply. Pass the globalized `b.record_path + ".ready"` as `stimulus_marker` (V14). Reuse `wait_for_release(stimulus_marker, 0.001)`. After the reply flush, write a nonempty marker via `stimulus_marker + ".tmp"` and atomically publish it with `os.replace(stimulus_marker + ".tmp", stimulus_marker)`. Clear those paths and `stimulus_marker + ".release"` before launch and after stopping the child on every exit. Use a single outer stop-and-clear path around the arm's work, following the exit-race pattern (V12, V16).

Run pending polls on the send-relative 50,000 µs grid until 20 actual sleeps have contributed samples. Advance to the next future grid point if a previous wake ran over, with expiry as the outer limit. Keep the pending-result, in-flight and M1 timing checks. Only then publish the release marker. Capture `var release_entry_us := Time.get_ticks_usec()` before writing and `release_us` after closing it. Require both at or before `sent + STIMULUS_RELEASE_AGE_US`, with `const STIMULUS_RELEASE_AGE_US := 1300000`. Fail `late_poll_stimulus: fixture release age_us=<n> limit_us=1300000` on either violation. This preserves the old age as a release fence. Normally the 20 sleeps take about 1,000 ms and release precedes the fixture's 1,100 ms sleep completing.

Until `Time.get_ticks_usec() >= sent + EXPIRY_US`, poll for a nonempty flush marker with `OS.delay_usec(1000)` between reads. Capture `ready_seen_us` after a successful read and require it to be strictly before expiry. The readiness wait uses no `_wait_until` calls and contributes no grid samples. On deadline, stop and clean up with `FAIL late_poll_stimulus: fixture readiness missing`. After readiness, compute `var application_due_us := _next_stimulus_boundary(sent, ready_seen_us)`. The helper returns `now + SLOT_US - posmod(now - sent, SLOT_US)`. If `application_due_us >= sent + EXPIRY_US`, fail `late_poll_stimulus: application boundary at expiry` before dispatch.

Set `const STIMULUS_APPLICATION_AGE_US := 1450000` and use the absolute deadline `sent + STIMULUS_APPLICATION_AGE_US`. V8, V13 and V18 put the latest recorded application at 1,313,879 µs. Round it up to 1,350,000 µs on the existing grid and allow two slots for first-boundary dispatch and bounded application. This is a fixed test fence, independent of the observed entry, release and poll bound on any run. Schedule the first poll at the first grid point strictly after readiness and require `due <= entry < deadline` before calling. Reject an entry outside that window with `application missed boundary`. Make zero bridge polls between observing readiness and that entry, even if the wake slips by a full slot (V5). The first call must return OK with tick 1, one `stepped` and no in-flight tick, or fail `application ready boundary result=<n>` with the release, readiness, due, entry, tick and signal count in the detail. Capture `var application_returned_us := Time.get_ticks_usec()` immediately after the call. Require `application_returned_us <= deadline` or fail `application deadline`, and independently require elapsed within the call's own 7bk bound or fail `application poll elapsed_us=<n>`. A successful application confirms any outstanding M1 recovery. APP-LATE1 returns pending on that first ready call and fails immediately. APP-RELEASE-LATE holds release until send age 1,950,000 µs and fails the named release fence.

Pin the boundary helper at `(sent=0, now=1299999) → 1300000` and `(sent=0, now=1300000) → 1350000` under `fixed-input application schedule`. Emit the success line `late_poll application: release_us=<n> ready_us=<n> due_us=<n> entry_us=<n> bound_us=<n> deadline_us=<n> returned_us=<n> samples=<n>`, with send-relative timestamps. The sample count is for the pending grid before release, so readiness and application waits cannot satisfy it.

## Acceptance criteria

Run from the root of the isolated executor clone. Extract the wrapper and save `load.sh` before AC1 or AC2. The designer uses the recorded controller evidence. The executor and independent evaluator collect the native witnesses.

| ID | Command | Expected result |
|---|---|---|
| AC1 | `PATH="$PWD/runtime/bin:$PATH" LATE_REPLY_FORCE_INCONCLUSIVE=0 make late-reply-test LATE_REPLY_LOG=.godot/tmp/7bl/green.log`, then `bash .godot/tmp/7bl/load.sh check-head .godot/tmp/7bl/green.log`. | Make rc 0, exactly one gate-ok line with 12/0, and a valid contract, fixture, application, timing and last-valid-control record. The checker verifies the exact send-age fence, 20 pre-release samples, first grid boundary after readiness, dispatch at or after that boundary and before the absolute deadline, and application elapsed within its own bound. |
| AC2 | `bash .godot/tmp/7bl/load.sh` using [the paired protocol](#16-worker-qualification). | Eight distinct rc-0 head runs and eight classified unmodified `22986075` base runs in the same worker session. All start with 16 live workers and one-minute load ≥10. Print `counted=8/8`, `head_attempts=8/8`, `head_tolerated=<n>`, `base_red=<n>`, `base_residual_red=<n>`, and `workers_left=0`. Require a head tolerance or a base red on a named residual. If `head_tolerated` and `base_residual_red` are both zero, report inconclusive and run one more paired set of eight each under the same workers. If the second set also lacks discrimination, return rc 3. A qualified red head remains in the denominator. Each version has at most 16 attempts per set to collect eight counted runs. |
| AC3 | Run the exact DR1–DR19 commands from the [7bk sprint drill table](m4-7bk-late-reply-load-robust-sprint.md#drill-commands-and-witnesses), including DR18b and its paired control. Use its EREs and attempt/log predicates and the wrapper below. Then run `bash .godot/tmp/7bl/load.sh blocking-drills`. | Named inherited witnesses. DR10/11 include stimulus and silent timeout pending-poll elapsed failures. DR12 additionally shows `prior_exceedances=1` under quiet conditions. DR17 also emits `FAIL late_poll_contract:` while the raw Godot summary is 12/0 and the stream witness reports `bound_us=2000000`. DR5 and the DR18b positive are green. DR6 is rc 3. Loaded DR10/11 print both drill rc values as 2 and `workers_left=0`; batch rc 0. |
| AC4 | Run the [new mutation drills](#mutation-drills) through the wrapper, and run the [watchdog controls](#watchdog-controls). | Each mutation produces its named witness. The transcript controls pin the range, a recovered 80,000 µs poll, cap overflow, a second overrun, recovery missing at expiry and recovery missing at end of output. |
| AC5 | `PATH="$PWD/runtime/bin:$PATH" make script-gate-lint uid-guard python-guard`, then `git --no-optional-locks diff --name-only 22986075 -- .` and `git --no-optional-locks status --short --untracked-files=all` after restoring the drill files. | Three policy gates rc 0 with named ok lines. The two paths under [Files](#files) are the only code changes. Design, sprint and evaluation evidence is scoped to this row. |

### Wrapper setup

Extract the existing 7bk wrapper before running any acceptance command. It restores from a byte-checked backup and validates the gate rc, named witnesses, parser errors and timeout (V9).

```bash
mkdir -p .godot/tmp/7bl
export W=.godot/tmp/7bl/drill.sh LATE_REPLY_KEEP="$PWD/.godot/tmp/7bl/red"
awk 'BEGIN{f=sprintf("%c%c%c",96,96,96)} /^## Shared drill wrapper$/{s=1} s && $0==f "bash"{p=1;next} p && $0==f{exit} p{print}' \
    design_docs/planned/r1/m4-7bk-late-reply-load-robust-sprint.md > "$W"
bash -n "$W" && rg -n '^bounded\(\)|^exit "\$make_rc"$' "$W"
```

### 16-worker qualification

Save this as `.godot/tmp/7bl/load.sh`. Run the paired sets in foreground on the native host (V6, V9). Warm the import with AC1. Within each set, alternate head and base while both still need counted runs. Use byte copies of both test files from `22986075` for the base because the watchdog and GDScript policy change together. Preserve make rc, starting load, both source hashes, and all raw logs. The EXIT trap restores and compares the candidate files and kills and reaps the workers. Run this in the dedicated executor clone with no concurrent gate using these fixtures.

```bash
#!/usr/bin/env bash
set -o pipefail
export PATH="$PWD/runtime/bin:$PATH" LATE_REPLY_FORCE_INCONCLUSIVE=0
check_head() {
    awk '
        /^ok late_poll_contract$/ { policy++ }
        /^ok late_poll_stimulus$/ { stimulus++ }
        /^late_poll application:/ {
            app++
            if (NF != 10) bad++
            for (i=3; i<=NF; i++) {
                if ($i !~ /^[a-z_]+=[0-9]+$/) bad++
                split($i, kv, "="); v[kv[1]]=kv[2]+0
            }
            elapsed=v["returned_us"]-v["entry_us"]
            if (v["samples"] < 20 || v["release_us"] <= 0 ||
                v["release_us"] > 1300000 || v["ready_us"] < v["release_us"] ||
                v["due_us"] % 50000 || v["due_us"] <= v["ready_us"] ||
                v["due_us"] - v["ready_us"] > 50000 || v["entry_us"] < v["due_us"] ||
                v["deadline_us"] != 1450000 || v["entry_us"] >= v["deadline_us"] ||
                v["returned_us"] > v["deadline_us"] || elapsed < 0 ||
                v["bound_us"] < 10000 || v["bound_us"] > 50000 || elapsed > v["bound_us"]) bad++
        }
        /^late_poll tolerated=/ {
            timing++
            if ($0 !~ /^late_poll tolerated=[012] max_elapsed_us=[0-9]+$/) bad++
            split($2, count, "="); split($3, max, "=")
            tolerated=count[2]+0; max_elapsed=max[2]+0
        }
        /^late-reply stimulus:/ { summaries++; if ($NF == "force_inconclusive=0") normal++ }
        /^late_partial_reply stall attempt / {
            if (valid) bad++
            if ($5 == "class=valid" && $6 == "result=1") valid++
            else if ($5 != "class=inconclusive") bad++
        }
        /^sim-late-reply: 12 passed, 0 failures$/ { suite++ }
        /^FAIL |SCRIPT ERROR/ { bad++ }
        END {
            if (policy != 1 || stimulus != 1 || app != 1 || timing != 1 || summaries != 1 ||
                normal != 1 || valid != 1 || suite != 1 || max_elapsed < elapsed ||
                max_elapsed > 80000 || (tolerated && max_elapsed <= 10000) || bad) exit 1
            print tolerated
        }
    ' "$1"
}
if [[ "${1:-}" == check-head ]]; then
    check_head "${2:?raw gate log}"
    exit "$?"
fi

W=.godot/tmp/7bl/drill.sh
source <(sed -n '/^bounded() {$/,/^}$/p' "$W")
declare -F bounded >/dev/null || exit 1
D=$(mktemp -d .godot/tmp/7bl/load.XXXXXX) || exit 1
files=(tests/test_sim_late_reply.gd tests/fixtures/fake_sim.py)
pids=()
restore=0
install_files() {
    local version="$1" file
    for file in "${files[@]}"; do
        cp -p "$D/$version-${file##*/}" "$file" &&
            cmp -s "$D/$version-${file##*/}" "$file" || return 1
    done
}
cleanup() {
    local pid left=0 status=0
    for pid in "${pids[@]}"; do kill -TERM "$pid" 2>/dev/null || :; done
    for pid in "${pids[@]}"; do wait "$pid" 2>/dev/null || :; done
    for pid in "${pids[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then left=$((left + 1)); fi
    done
    if (( restore )); then install_files head || status=1; fi
    printf 'workers_left=%s\n' "$left"
    [[ "$left" == 0 && "$status" == 0 ]]
}
trap 'rc=$?; cleanup || rc=1; exit "$rc"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'evidence_dir=%s\n' "$D"
if [[ "${1:-}" != blocking-drills ]]; then
    for file in "${files[@]}"; do
        cp -p "$file" "$D/head-${file##*/}" &&
            git show "22986075:$file" > "$D/base-${file##*/}" || exit 1
    done
    shasum -a 256 "$D"/head-* "$D"/base-* || exit 1
    restore=1
fi
for ((i = 0; i < 16; i++)); do
    yes > /dev/null &
    pids+=("$!")
done
printf '%s\n' "${pids[@]}" > "$D/pids" || exit 1
load_at_least_ten() {
    awk '$1 == "{" && $2 + 0 >= 10 { good=1 } END { exit !good }' <<< "$1"
}
live_workers() {
    local pid live=0
    for pid in "${pids[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then live=$((live + 1)); fi
    done
    printf '%s\n' "$live"
}
stop_at=$(($(date +%s) + 180))
while :; do
    load=$(sysctl -n vm.loadavg) || exit 1
    if load_at_least_ten "$load"; then break; fi
    (( $(date +%s) < stop_at )) || exit 1
    sleep 2
done

if [[ "${1:-}" == blocking-drills ]]; then
    export LATE_REPLY_KEEP="$PWD/$D/red"
    poll_to_deadline='s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, deadline_us)/m'
    poll_for_100ms='s/^const POLL_RETRY_US := 2000$/const POLL_RETRY_US := 100000/m; s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, poll_until)/m'
    blocking_drill() {
        local label="$1" expr="$2" minimum="$3" rc
        [[ $(live_workers) == 16 ]] && load_at_least_ten "$(sysctl -n vm.loadavg)" || return 1
        bash "$W" "$PWD" bridge/sim_bridge.gd red "$expr" late_poll_stimulus late_timeout > "$D/$label.txt" 2>&1
        rc=$?
        cat "$D/$label.txt"
        printf '%s rc=%s\n' "$label" "$rc"
        [[ "$rc" == 2 && $(live_workers) == 16 ]] &&
            rg -q '^drill: red as expected \(make rc 2\)$' "$D/$label.txt" &&
            awk -v min="$minimum" '
                /^FAIL (late_timeout|late_poll_stimulus): pending poll result=0 elapsed_us=/ {
                    split($6, elapsed, "=")
                    if (elapsed[2] + 0 >= min) ok[$2]=1
                }
                END { exit !(ok["late_timeout:"] && ok["late_poll_stimulus:"]) }
            ' "$D/$label.txt"
    }
    blocking_drill DR10 "$poll_to_deadline" 1000000 &&
        blocking_drill DR11 "$poll_for_100ms" 100000
    exit "$?"
fi

base_residual() {
    awk '
        /^FAIL late_stream_no_newline: pending stream result=0 elapsed_us=[0-9]+ / ||
        /^FAIL late_poll_stimulus: pending poll result=0 elapsed_us=[0-9]+ / {
            split($6, elapsed, "=")
            for (i=7; i<=NF; i++) {
                if ($i ~ /^bound_us=[0-9]+$/) {
                    split($i, bound, "=")
                    if (elapsed[2]+0 > bound[2]+0) residual=1
                }
            }
        }
        /^FAIL late_stream_no_newline: drain_tick watchdog call [0-9]+ age_us=[0-9]+ result=0 elapsed_us=[0-9]+ bound_us=[0-9]+$/ {
            split($7, age, "=")
            split($9, elapsed, "=")
            split($10, bound, "=")
            if (age[2]+0 < 2000000 && elapsed[2]+0 > bound[2]+0) residual=1
        }
        /^FAIL late_poll_stimulus: application age_us=[0-9]+ / {
            split($4, age, "=")
            if (age[2]+0 > 1300000) residual=1
        }
        END { exit !residual }
    ' "$1"
}

paired_set() {
    local set="$1" r version live load out log rc n
    local head_ok=0 head_attempts=0 tolerated=0 base_valid=0 base_red=0 residual_red=0
    for ((r=1; r<=16 && (head_attempts<8 || base_valid<8); r++)); do
        for version in head base; do
            if [[ "$version" == head && "$head_attempts" == 8 ]] ||
                [[ "$version" == base && "$base_valid" == 8 ]]; then
                continue
            fi
            install_files "$version" || return 1
            live=$(live_workers)
            load=$(sysctl -n vm.loadavg) || return 1
            printf 'set=%s run=%s source=%s workers=%s load %s\n' "$set" "$r" "$version" "$live" "$load"
            if [[ "$live" != 16 ]] || ! load_at_least_ten "$load"; then
                continue
            fi
            out="$D/$set-$r-$version.make"
            log="$D/$set-$r-$version.log"
            bounded 125 make late-reply-test LATE_REPLY_LOG="$log" LATE_REPLY_KEEP="$D/red" > "$out" 2>&1
            rc=$?
            printf 'set=%s run=%s source=%s rc=%s\n' "$set" "$r" "$version" "$rc"
            rg '^script-gate: late-reply-test|^late-reply-test: red log kept' "$out"
            [[ -s "$log" ]] && rg '^late_poll |^FAIL ' "$log"
            if [[ "$rc" == 3 || $(live_workers) != 16 ]]; then
                continue
            fi
            if [[ "$version" == head ]]; then
                head_attempts=$((head_attempts + 1))
            fi
            if [[ "$rc" == 0 ]] &&
                [[ $(rg -c '^script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures ' "$out") == 1 ]]; then
                if [[ "$version" == head ]]; then
                    if n=$(check_head "$log"); then
                        head_ok=$((head_ok + 1))
                        tolerated=$((tolerated + n))
                    fi
                elif [[ -s "$log" ]]; then
                    base_valid=$((base_valid + 1))
                fi
            elif [[ "$version" == base && "$rc" == 2 ]] &&
                rg -q '^script-gate: late-reply-test FAIL; rc 1, want 0;' "$out" &&
                rg -q '^FAIL ' "$log" &&
                ! rg -q 'SCRIPT ERROR|poll_watchdog: suite exceeded' "$log"; then
                base_valid=$((base_valid + 1))
                base_red=$((base_red + 1))
                if base_residual "$log"; then
                    residual_red=$((residual_red + 1))
                fi
            fi
        done
    done
    printf 'set=%s counted=%s/8 head_attempts=%s/8 head_tolerated=%s base_red=%s base_counted=%s/8 base_residual_red=%s\n' \
        "$set" "$head_ok" "$head_attempts" "$tolerated" "$base_red" "$base_valid" "$residual_red"
    (( head_ok == 8 && head_attempts == 8 && base_valid == 8 )) || return 1
    if (( tolerated == 0 && residual_red == 0 )); then
        printf 'AC2 inconclusive set=%s\n' "$set"
        return 3
    fi
    return 0
}
for set in 1 2; do
    paired_set "$set"
    rc=$?
    [[ "$rc" == 3 && "$set" == 1 ]] || exit "$rc"
done
```

For DR12 keep the inherited quiet regime (`bound_max_us < 30000` and native 1-min load <8). For DR8, DR13–DR14 and DR18–DR19 including DR18b use the inherited quiet setup and witness checks. A run missing a drill's setup witness is inconclusive.

### Mutation drills

For each new row run `bash "$W" "$PWD" FILE red 'EXPRESSION' NAME` with the file, expression and the arm name following `FAIL` below. The on-disk fixture and implementation anchors are specified by M1/M2. Require the full detail prefix from the retained raw log. Confirm each substitution once against the isolated candidate before running it. Run AC1 on the restored source as the positive control.

| Drill | File | Exact Perl expression | Expected named FAIL |
|---|---|---|---|
| CEIL60 | `tests/test_sim_late_reply.gd` | `s/^const POLL_CEILING_US := 50000$/const POLL_CEILING_US := 60000/m` | `FAIL late_poll_contract: floor_us=10000 want_floor_us=10000 ceiling_us=60000 want_ceiling_us=50000 hard_cap_us=80000 want_hard_cap_us=80000` |
| FLOOR5 | `tests/test_sim_late_reply.gd` | `s/^const POLL_FLOOR_US := 10000$/const POLL_FLOOR_US := 5000/m` | `FAIL late_poll_contract: floor_us=5000 want_floor_us=10000 ceiling_us=50000 want_ceiling_us=50000 hard_cap_us=80000 want_hard_cap_us=80000` |
| CAP100 | `tests/test_sim_late_reply.gd` | `s/^const POLL_HARD_CAP_US := 80000$/const POLL_HARD_CAP_US := 100000/m` | `FAIL late_poll_contract:` with `hard_cap_us=100000 want_hard_cap_us=80000`. Also require `FAIL late_poll_stimulus: fixed-input poll policy`. |
| POLL-COUNT-OFF | `tests/test_sim_late_reply.gd` | `s/^(\t+)if exceedances > 0:$/$1if false:/m` | `FAIL late_poll_stimulus: fixed-input poll policy` on the second 60,000 µs exceedance. |
| POLL-CAP-OFF | `tests/test_sim_late_reply.gd` | `s/^(\t+if elapsed_us < 0) or elapsed_us > POLL_HARD_CAP_US:$/$1:/m` | `FAIL late_poll_stimulus: fixed-input poll policy` on the 80,001 µs input. |
| POLL-TAIL-OFF | `tests/test_sim_late_reply.gd` | `s/^(\t+return )not needs_recovery$/$1true/m` | `FAIL late_poll_stimulus: fixed-input poll policy` on terminal state before recovery. |
| CONTRACT-MISSING | `tests/test_sim_late_reply.gd` | `s/print\("late_poll_contract %d %d %d"/print("late_poll_contract_hidden %d %d %d"/` | `FAIL late_poll_contract: missing declaration` |
| CONTRACT-DUP | `tests/test_sim_late_reply.gd` | `s/^(\tprint\("late_poll_contract %d %d %d"[^\n]*\))$/$1\n$1/m` | `FAIL late_poll_contract: duplicate declaration` |
| CONTRACT-BAD | `tests/test_sim_late_reply.gd` | `s/"late_poll_contract %d %d %d"/"late_poll_contract bad %d %d %d"/` | `FAIL late_poll_contract: malformed declaration` |
| TIMEOUT-LATE-ENTRY | `tests/test_sim_late_reply.gd` | `s/^(\tvar boundary := sent)\n(\twhile Time\.get_ticks_usec\(\) < sent \+ 3000000:)/$1 + EXPIRY_US - 99000\n$2/m` | `FAIL late_timeout: first poll lacks blocking witness` |
| APP-MARKER | `tests/fixtures/fake_sim.py` | `s/os\.replace\(stimulus_marker \+ "\.tmp", stimulus_marker\)/os.unlink(stimulus_marker + ".tmp")/` | `FAIL late_poll_stimulus: fixture readiness missing` |
| APP-GRID | `tests/test_sim_late_reply.gd` | `s/^(\treturn now \+ SLOT_US - posmod\(now - sent, SLOT_US\))$/$1 + SLOT_US/m` | `FAIL late_poll_stimulus: fixed-input application schedule` |
| APP-RELEASE-LATE | `tests/test_sim_late_reply.gd` | `s/^(\t+)(var release_entry_us := Time\.get_ticks_usec\(\))$/$1OS.delay_usec(maxi(0, sent + EXPIRY_US - SLOT_US - Time.get_ticks_usec()))\n$1$2/m` | `FAIL late_poll_stimulus: fixture release age_us=<n> limit_us=1300000`, with age ≥1,950,000 µs. |
| APP-EXPIRED | `tests/test_sim_late_reply.gd` | `s/^(\tvar application_due_us := )_next_stimulus_boundary\(sent, ready_seen_us\)$/$1sent + EXPIRY_US/m` | `FAIL late_poll_stimulus: application boundary at expiry` |
| APP-LATE1 | `bridge/sim_bridge.gd` | `s/^(func drain_tick\(\) -> int:\n)/static var app_late1_skipped := false\n\n${1}\tif _inflight >= 0 and not app_late1_skipped and record_path.ends_with("\/stimulus.ndjson") and FileAccess.file_exists(record_path + ".ready"):\n\t\tapp_late1_skipped = true\n\t\treturn DRAIN_LATE\n/m` | `FAIL late_poll_stimulus: application ready boundary result=0` while the held-reply setup passes. The marker is `b.record_path + ".ready"`. |
| APP-OVERRUN | `tests/test_sim_late_reply.gd` | `s/^(\t+var application_returned_us := )Time\.get_ticks_usec\(\)$/$1sent + STIMULUS_APPLICATION_AGE_US + 1/m` | `FAIL late_poll_stimulus: application deadline` after a successful tick application. |

Use the inherited mutation expressions and gate predicates. DR1/2 require `late_bound` and `late_poll_stimulus` (DR2 also `late_order_identity`), DR3 `late_timeout`, DR4 `late_map_boundary`, DR7 `late_send_during_inflight`, DR8 `late_partial_reply` completion count, DR9 the independent stream watchdog, DR10/11 the named timing lines in AC3, DR12 `late_poll_stimulus` on the second overrun, DR13/14 `late_partial_reply` window, DR15 `late_child_exit_race`, DR16 `late_cleanup_cursor`, DR17 both watchdog predicates in AC3, DR18/18b `late_partial_reply` failed valid control and DR19 its elapsed check. DR5 and DR6 retain their green and no-op roles (V9, V11).

### Watchdog controls

Pass complete synthetic records through the actual watchdog (V4, V14). This isolates WDRANGE_ONLY in the paired range probe. DR18/DR18b cover the evaluator's RESCUE_ONLY fault (V8–V9).

```bash
fixture=tests/fixtures/fake_sim.py
probe=.godot/tmp/7bl/range-off.py
watchdog_case() {
    local file="$1" label="$2" want_rc="$3" witness="$4" rc
    local out=".godot/tmp/7bl/watchdog-$label.log"
    shift 4
    python3 "$file" poll_watchdog bash -c '
        printf "%s\n" "late_poll_contract 10000 50000 80000" "$@"
    ' bash "$@" > "$out" 2>&1
    rc=$?
    cat "$out"
    [[ "$rc" == "$want_rc" ]] && rg -qx 'ok late_poll_contract' "$out" || return 1
    if [[ "$want_rc" == 0 ]]; then
        ! rg -q '^FAIL ' "$out"
    else
        rg -Fq "FAIL late_stream_no_newline: drain_tick watchdog $witness" "$out"
    fi
}
expired=('late_stream begin 3 2000000 50000' 'late_stream end 3 -1 1')
watchdog_case "$fixture" range-edges 0 '' \
    'late_stream begin 1 50000 10000' 'late_stream end 1 0 1' \
    'late_stream begin 2 100000 50000' 'late_stream end 2 0 1' "${expired[@]}" &&
watchdog_case "$fixture" range-low 1 'call 1 age_us=50000 result=0 elapsed_us=1 bound_us=9999' \
    'late_stream begin 1 50000 9999' 'late_stream end 1 0 1' &&
watchdog_case "$fixture" range-high 1 'call 1 age_us=50000 result=0 elapsed_us=1 bound_us=50001' \
    'late_stream begin 1 50000 50001' 'late_stream end 1 0 1' &&
watchdog_case "$fixture" recovered 0 '' \
    'late_stream begin 1 50000 50000' 'late_stream end 1 0 80000' \
    'late_stream begin 2 150000 10000' 'late_stream end 2 0 10000' "${expired[@]}" &&
watchdog_case "$fixture" cap 1 'call 1 age_us=50000 result=0 elapsed_us=80001 bound_us=50000' \
    'late_stream begin 1 50000 50000' 'late_stream end 1 0 80001' &&
watchdog_case "$fixture" own-bound 1 'call 2 age_us=150000 result=0 elapsed_us=10001 bound_us=10000' \
    'late_stream begin 1 50000 50000' 'late_stream end 1 0 60000' \
    'late_stream begin 2 150000 10000' 'late_stream end 2 0 10001' &&
watchdog_case "$fixture" repeat 1 'call 3 age_us=200000 result=0 elapsed_us=60000 bound_us=50000' \
    'late_stream begin 1 50000 50000' 'late_stream end 1 0 60000' \
    'late_stream begin 2 150000 10000' 'late_stream end 2 0 1' \
    'late_stream begin 3 200000 50000' 'late_stream end 3 0 60000' &&
watchdog_case "$fixture" expiry-tail 1 'unconfirmed pending poll recovery' \
    'late_stream begin 1 1950000 50000' 'late_stream end 1 0 60000' \
    'late_stream begin 2 2000000 50000' 'late_stream end 2 -1 1' &&
watchdog_case "$fixture" eof-tail 1 'unconfirmed pending poll recovery' \
    'late_stream begin 1 50000 50000' 'late_stream end 1 0 60000' || exit 1

perl -0pe 's/POLL_FLOOR_US <= bound <= POLL_CEILING_US/0 <= bound/' "$fixture" > "$probe"
if cmp -s "$fixture" "$probe"; then exit 1; fi
diff -u "$fixture" "$probe"
watchdog_case "$probe" relaxed 0 '' \
    'late_stream begin 1 50000 50001' 'late_stream end 1 0 1' \
    'late_stream begin 2 100000 50000' 'late_stream end 2 0 1' "${expired[@]}"
```

The paired diff changes only the range comparison. The relaxed transcript forwards `late_stream end 1 0 1` with the contract witness and a complete expiry pair. The valid call 2 keeps the watchdog indices consecutive (V20). Treat a missing witness or an unchanged mutation as a failed control.

## Sub-milestones and estimates

| Milestone | Work | Estimate |
|---|---|---:|
| M1 | Implement pending-overrun and recovery state, watchdog declarations and parity, and the silent-child witness. Exercise the fixed-input, transcript and relevant inherited drills. | ~115 LOC |
| M2 | Gate and witness the calibration reply, add the release and application fences, and qualify the complete paired sets and drill matrix. Depends on M1. | ~90 LOC |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| A host stall exceeds the cap. The observed maximum leaves 5,459 µs of headroom. | Keep the 80,000 µs cap. If AC2 goes red, retain the witness and park under OQ1. |
| An isolated overrun is followed by a slow successor or expiry. | Require timely pre-expiry recovery and cap every pending call. Keep the watchdog and fixed-input witnesses for both failure modes. |
| A ready small reply misses the 2 ms production fence under descheduling. | Preserve entry, return, readiness and wake evidence. The first poll after readiness owns the verdict. |
| Routine traffic leaves a weakened rule unexercised. | Exercise the count, cap, terminal and range branches with fixed inputs and paired faults. Require evidence in the loaded comparison. |
| A setup or worker witness is lost. | Preserve the logs and report the run as unqualified. The controller can continue 7av's own merge path. |

## Open questions for Mark

0. **Conflict surface.** The 7bl queue row on `origin/main` (V19) gives D-172 C authority to decide by measurement, with no new decision. Under that instruction, this row supersedes [7bk OQ2's frozen effective ceiling](m4-7bk-late-reply-load-robust.md#open-questions-each-has-a-default-the-loop-proceeds-on) for pre-expiry pending polls in the stream and stimulus arms. The default and recommendation are to proceed with one recovered overrun per arm through 80,000 µs under D-88 test-only hygiene. The 10,000–50,000 µs per-poll calculation, all other arms' limits, expiry and completion, and valid-control rules retain their 7bk or O3 contracts. Keeping the old universal ceiling leaves the V13 stall red.
1. **If a loaded run still goes red.** Default and recommendation are to keep the count and cap, report the exact witness, and park 7bl for fix-forward if it falls short. Raising the cap toward 100 ms spends DR11's separation and retrying an evaluated arm changes the evidence. The 7av merge can proceed independently.
2. **If the readiness witness shows a new fixture stall.** Default and recommendation are to keep the release, absolute application, expiry and valid-control fences and diagnose from the retained log. A production change would require new evidence of an O3 contract defect.

## Files

- `tests/test_sim_late_reply.gd` for the pending poll rule, declaration, silent witness and ready-boundary application check.
- `tests/fixtures/fake_sim.py` for the independent watchdog rule and gated fixture mode. Existing allowlisted harness (V4).

## Deliverables

The two-file implementation, paired native transcripts with PID cleanup and source restoration, inherited and new drill witnesses with raw red logs, and a cross-family evaluation. Measurements and scripts for these checks live under the executor's worktree. The design deliverable for iteration 146 is this document.

## Quorum log

| Round | Seat | Verdict | Objection |
|---|---|---|---|
| 1 | claude-fable-5-2 | REJECT | Prefix wake had no demonstrated coverage, inflated the ceiling indefinitely, left AC2 non-discriminating and reduced application timing to entry plus bound. |
| 1 | gemini-4-carbon | REJECT | An immediate marker read races the 1,100 ms fixture sleep, an unbounded wait reaches the suite watchdog, and the wrapper and drill anchors needed verification. |
| 1 | oc-kimi-k3 | ABSENT | Unreachable. |
| 1 | oc-glm-5-3 | ABSENT | Unreachable. |
| 1 | OpenAI | Sat out | Author's vendor. |
| 2 | claude-fable-5-2 | REJECT | Measure uncensored overruns, cite the charter authority and verify the residual parser. |
| 2 | gemini-4-carbon | REJECT | Verify log fields, DR17 and EOF, bound qualification attempts, complete the relaxed watchdog stream and allow delayed first dispatch within the deadline. |
| 2 | oc-kimi-k3 | ABSENT | Unreachable. |
| 2 | oc-glm-5-3 | ABSENT | Unreachable. |

Round 1 blocked. The controller's six-run check refuted the prefix premise at run 1 call 20, where 49,454 µs of proposed wake allowance fell below 56,478 µs elapsed (V13). Revision 1 replaces it with one capped, recovered overrun per arm, records the OQ2 conflict, and requires paired head/base qualification. It also bounds marker polling, adds send-age fences and a release-delay drill, and extracts the wrapper before qualification.

- round 2: Fable's V18 uncensored distribution, one-overrun count and measured 80,000 µs cap applied under the narrow-refinement carve-out.
- round 2: Fable's V19 verbatim charter citation and OQ0 authority applied under the narrow-refinement carve-out.
- round 2: Fable's V20 log grammar and V17 synthetic residual checks applied under the narrow-refinement carve-out.
- round 2: Gemini's V18 source, retained log, exact DR17 substitution and watchdog EOF checks recorded in V20 and applied under the narrow-refinement carve-out.
- round 2: Gemini's bounded per-version attempts, red head denominator and three pending-poll residual witnesses applied under the narrow-refinement carve-out.
- round 2: Gemini's expiry pair for the relaxed watchdog control applied under the narrow-refinement carve-out.
- round 2: Gemini's first-dispatch window `due <= entry < deadline` in M2 and `check_head()` applied under the narrow-refinement carve-out.

## Verification log

Read-only inspection at `22986075`. V5–V8 record iteration 145, V13 and V18 record the iteration-146 controller runs, and V19 cites the charter on `origin/main`. The recovery rule, new application fences and mutation outcomes are executor acceptance targets.

| # | Claim | Command | Result |
|---|---|---|---|
| V1 | Source and measurement identity, with a positive diff control | `git --no-optional-locks status --short; git rev-parse --short HEAD; git branch --show-current; git --no-optional-locks diff --name-only a1de1bb9 -- bridge/sim_bridge.gd tests/test_sim_late_reply.gd tests/fixtures/fake_sim.py Makefile; git --no-optional-locks diff --name-only eac6bf4b a1de1bb9 -- bridge/sim_bridge.gd tests/test_sim_late_reply.gd tests/fixtures/fake_sim.py Makefile` | Status initially empty. `22986075`, `mission/stapledon-iter144`. No source path differs from measurement head. Control shows all four paths differ from O3 base. |
| V2 | Calibration, timing and stall assertions in the GDScript test | `sed -n '141,293p' tests/test_sim_late_reply.gd; rg -n '^(const (SLOT_US\|POLL_FLOOR_US\|POLL_CEILING_US\|EXPIRY_US\|STALL_ATTEMPTS\|MIN_BUDGET_US\|CALL_ENTRY_LIMIT_US)\|func _wait_until\|func _bounded_lateness\|func _poll_bound)\|wake_lateness.append\|clampi\(2 \* maxi\|range\(1, 27\)\|\[1100\]\|returned <= sent \+ 1300000\|force_inconclusive\|window < SLOT_US\|elapsed > CALL_ENTRY_LIMIT_US\|var boundary := sent$' tests/test_sim_late_reply.gd` | Lines 6–12 give 50,000 / 10,000 / 50,000 / 2,000,000 / 6 / 32,000 / 300,000. Lines 154–175 show the early no-sleep return, append, and capped local/Q90 expression. Lines 197–207 show `slow_step 1100`, 26 grid points, and the 1,300,000 cutoff. Lines 265–287 show the immediate silent poll, expiry and timeout assertions. Lines 668,670 check completion window and elapsed independently. |
| V3 | Bridge poll, completion and input-order contract | `sed -n '342,441p;603,684p' bridge/sim_bridge.gd` | 354–358 show 2,000 ms expiry, 192 KiB, 2,000 µs retry, 50,000 µs completion and 50 ms boundary. 383–408 polls bounded work up to the absolute deadline, records pending skip, and takes the one expired completion branch on progress. 430–441 show send/order handling and empty-intent pipelining. 634–640 pass `false` for poll and `true` for completion. |
| V4 | Independent watchdog, red-log recipe and reusable fixture primitives | `sed -n '1,115p;165,238p' tests/fixtures/fake_sim.py; sed -n '111,136p;228,256p' tests/fixtures/fake_sim.py; sed -n '1452,1473p' Makefile; rg -n 'fake_sim.py' tools/python-allowlist.txt` | Fixture line 76 independently checks literal `10000 <= bound <= 50000`; 66/85 set and report the 300 ms no-end timer, 35/88 enforce 90 s, 78 preserves the 300,000 and 2,500,000 expiry fences. Line 117 flushes on print, 125 defines `wait_for_release` and 231/240 sleep then flush in the slow path. Makefile 1460–1468 wraps the watchdog in the gate and retains logs with load/head. Allowlist line 14 marks `fake_sim.py` as `harness`. |
| V5 | The retained red and what was observable before it | `sed -n '1,68p;296,299p' design_docs/reports/7bk-iter145/ac2-head-set1-run2-red.log; awk '/^late_stream begin / && $3 < 29 {d=$4-$3*50000; if(d>m){m=d;i=$3}} END {printf "max earlier entry slip %d us at call %d\n",m,i}' design_docs/reports/7bk-iter145/ac2-head-set1-run2-red.log` | Call 29 is pending, age `1474962`, elapsed `56416`, bound `50000`, local wake lateness `24915`. End-of-run `samples=121 q90_us=29567 max_us=143798`; trailer `load={ 22.56 13.75 13.34 } head=a1de1bb9`. Largest earlier entry slip is `53562 us at call 15`. The begin/end format provides entry age and elapsed; the wake maximum is printed in the end-of-suite summary (V2, V4). |
| V6 | All three 16-worker sets and failure details | `cat design_docs/reports/7bk-iter145/ac2-{head-set1,head-set2,base-eac6bf4b,base-fail-lines}.txt` | Head 3/4 then 4/4, base 0/4. All three end `workers_left=0`. Base reds include four stream watchdog failures and one partial stall. Green head runs have the attempt-1 valid control. |
| V7 | Base/head gate results and executor controls | `cat design_docs/reports/7bk-iter145/{controller-gates-head,controller-gates-base-eac6bf4b,executor-gate-lines,ci-fast-head-key-lines}.txt` | Head controller reports `ci-fast rc=0 940s` and base verdicts for the targeted gates. Executor lines include bridge 110/0, pipeline 8/0, DR5 and the DR18b positive green at 12/0, and DR6 rc 3. Fast-tier key lines include strict VM, parity and policy evidence. |
| V8 | Judge's residual application misses and exact mutations | `cat .ailang/state/evaluations/eval_R1-7BK-LATE-REPLY-LOAD_round_1_sonnet.json` | 76 PASS. Ages `1302473/1302552/1304976` at load 10–19 in three of 21 runs, zero of three unmutated. CEIL60 and FLOOR5 each rc 0, as did WDRANGE_ONLY (`fake_sim` range relaxed alone) and RESCUE_ONLY (rescue alone). WDLIVE adds 60,000 to printed bounds with test checks loosened and produces a stream range failure, while WDLIVE_OFF goes green. VC_FAULT1 fails attempt 1 and VC_FAULT1_RESCUE goes green. |
| V9 | 7bk timing derivation, bounded wrapper, load protocol, OQ2 and inherited drills | `sed -n '56,124p;310,355p;372,393p;401,427p' design_docs/planned/r1/m4-7bk-late-reply-load-robust.md; sed -n '117,367p' design_docs/planned/r1/m4-7bk-late-reply-load-robust-sprint.md; rg -n '"status"\|"progress"\|DR10\|DR11\|DR17' .ailang/state/sprints/sprint_R1-7BK-LATE-REPLY-LOAD.json` | D1 uses actual sleeps and local/Q90. D2 quorum fixes keep pre-read validity and elapsed through return. OQ2 keeps FLOOR and CEILING frozen. Sprint specifies 16 `yes` workers, PID kill/reap, load ≥10, a bounded restore wrapper and exact commands for DR1–DR19 plus DR18b and its control. Sprint JSON is `built-parked` with milestones controller-verified at `a1de1bb9`. |
| V10 | D-88 / D-172 route and local pillar reference | `for f in ../stapledons-design/vision/core-pillars.md /tmp/ctx/stapledons-design/vision/core-pillars.md design_docs/planned/r1/m4-7av-sortedjson-keyed-sort.md; do if test -r "$f"; then printf 'readable %s\n' "$f"; rg -n '^\| (Choices Are Final\|Hard sci-fi authenticity)' "$f"; else printf 'unavailable %s\n' "$f"; fi; done; rg -n '^\| D-88 \|\|^\| D-172 \|' design_docs/stapledon-mission.md \| cut -c1-90` | Both canon checkout paths unavailable, paired with the local pillar table readable at lines 21 and 27. Ledger entries D-88 and D-172 are RESOLVED at lines 233 and 310. Reading those entries gives D-88 A for neutral hygiene and D-172 C for O3 with its dev-build OK before merge. |
| V11 | O3 acceptance and decision scope | `sed -n '1,19p;230,264p' design_docs/planned/r1/m4-7av-o3-late-reply.md; rg -n 'OQ[123]\|AC3 \|' design_docs/planned/r1/m4-7av-o3-late-reply.md; cat design_docs/reports/7av-iter144/drills-summary.txt` | O3 AC3 requires byte-identical input order and snapshots with a skip. OQ1 is drop-not-carry, OQ2 keeps D-147's bench rule and OQ3 defers attribution until a counted bench. The O3 drill summary has DR1–4 and DR7–9 rc 2, DR5 rc 0, DR6 rc 3 and green restored controls. |
| V12 | Test scratch and marker helpers, and direct-send age fence | `rg -n 'var record_path\|^func _clear_markers\|^func _marker\|^const SCRATCH\|^func _done\|^func _start\|^func _late_stream_no_newline\|^func _identity_run\|sent \+ 2500000\|age > 2500000' bridge/sim_bridge.gd tests/test_sim_late_reply.gd` | Bridge line 127 has `record_path`. Test line 13 uses `res://.godot/tmp/late-reply`; 128/140 define `_start` and `_done`, 470/480 define `_marker` and `_clear_markers`. Direct assertions at 305/319 reject age over 2,500,000 µs. |
| V13 | Iteration-146 controller premise test and application residual | `cat design_docs/reports/7bl-iter146/{instr-README.md,instr-load-summary.txt}` and `rg -n '^FAIL \|^instr_wake 20 \|^late_stream (begin\|end) (20\|40) \|^sim-late-reply:' design_docs/reports/7bl-iter146/instr-load-run-*.log`. The controller ran `bash /tmp/instr_load_iter146.sh` with the README's one temporary `instr_wake` print immediately before `late_stream begin`. Its loop ran `make late-reply-test LATE_REPLY_LOG="$D/run-$r.log" LATE_REPLY_KEEP="$D/red"` six times with 16 `yes` workers and a 150 s per-run deadline. | The README records restored source by SHA-256, quiet control 12/0, and loaded results `2,2,0,0,0,0` with `workers_left=0`. Starting one-minute load was 14.05 and peaked at 28.36. Run 1 call 20 shows elapsed `56478`, bound `32222`, prefix W `24727`, and local late `11176`, so `2W=49454` refutes the proposed allowance. Run 2 red is `application age_us=1313879`, tick 1, stepped 1, 25 samples. Pre-expiry counts over 10/30/50 ms by run are `2/1/1, 2/1/0, 1/0/0, 1/0/0, 2/0/0, 2/0/0`. Exclude call 40, the expiry poll when present. |
| V14 | Iteration-146 controller symbol check for APP-LATE1, loaded drills and log grammar | `rg -n '^(const DRAIN_(OK\|LATE\|FAIL)\|const POLL_RETRY_US\|func (drain_tick\|poll_reply\|complete_reply))\|var r := poll_reply\(POLL_PASS_BYTES, poll_until\)\|_inflight >= 0' bridge/sim_bridge.gd`; `sed -n '97,140p;154,163p;197,215p;265,277p' tests/test_sim_late_reply.gd`; `sed -n '62,70p' tests/fixtures/fake_sim.py`. | At `22986075`, bridge 351–353 defines DRAIN_OK/LATE/FAIL as `1/0/-1`, 356 sets `POLL_RETRY_US := 2000`, 383 and 392 match the drain and call anchors, 634 and 638 define the two functions, and 364/675 use `_inflight >= 0`. Test 131 creates `<label>.ndjson` and 197 uses `stimulus`. Test 213/275 format `pending poll result=%d elapsed_us=%d`, which `_arm` prefixes with `FAIL <arm>:`. `elapsed_us=` is field 6. Fixture 63 parses exactly three integers after `late_stream begin`; line 69 does the same for `end`. Test 154–163 has the zero-return/no-sample early branch. |
| V15 | One observed exceedance of the actual per-call bound and right-censored successor | `for f in design_docs/reports/7bl-iter146/instr-load-run-*.log; do awk '/^late_stream begin / {b=$5} /^late_stream end / && $3<40 {if($5>b) printf "over call=%d elapsed=%d bound=%d\n",$3,$5,b; if($3==21) printf "successor=%d/%d\n",$5,b}' "$f"; done`. | Run 1 prints only `over call=20 elapsed=56478 bound=32222`; it has no call-21 record. Runs 2–6 form the positive control for call 21, printing `2091/38968`, `2145/40686`, `2071/42612`, `2097/46348`, `1158/46226` respectively and no over-bound record. |
| V16 | Existing bounded fixture and teardown patterns used by M2 | `nl -ba tests/fixtures/fake_sim.py` (117–140, 155–170); `nl -ba tests/test_sim_late_reply.gd` (470–498); `nl -ba bridge/sim_bridge.gd` (914–929); `rg -n '^7b[k-l]\.\|^\| D-88 \|' design_docs/stapledon-mission.md`. | Fixture 117–118 flushes output, 125–140 waits for `.release` with quit/EOF and a 10 s deadline, and 165–167 uses temporary-marker replacement. Test 470–498 has bounded marker polling, marker clearing and the exit-race wrapper's stop-and-clear pattern. Bridge 914–929 writes quit, closes the pipe, then gives the child 1,000 ms before kill. The checkout has the D-88 row at 233 as a positive match. The mission's 7bl wording is supplied by the controller for this revision. |
| V17 | Command and predicate checks | Extract the three Bash fences and the 7bk wrapper to subprocess stdin and run `bash -n`. Run the load script text with `bash -c` in `check-head /dev/stdin` mode on synthetic records. Extract `base_residual()` and run it with `bash -c` on individual synthetic lines and the retained stream and application lines from V20. Exercise `paired_set()` with stubbed load, worker, gate and log I/O in Bash. Pipe the projected mutation-anchor lines and the actual bridge source into `perl -0pe "$expr"` with the respective expressions. | All four scripts parse. The revised head checker accepts a dispatch 60,000 µs after due with a timely return, with either `tolerated=1` or `0`. Wrong due, early entry, entry at the deadline, late return, elapsed above bound and elapsed above the hard cap fail. The residual parser accepts the GDScript stream, watchdog stream, synthetic stimulus pending overrun and old application age miss. It rejects the pre-7bk lines without bounds, elapsed equal to bound, an expiry watchdog call, a nonpending stimulus result and an application within the old fence. The stubbed sets qualify after load, worker or rc-3 misses, retain a red head at `7/8`, stop at 16 attempts and return rc 3 for a nondiscriminating set. In round 1, all five checked projected anchors (POLL-COUNT-OFF, POLL-CAP-OFF, POLL-TAIL-OFF, APP-RELEASE-LATE and APP-OVERRUN) changed once, as did each loaded DR10/11 expression on the live poll call. |
| V18 | Uncensored overrun distribution | Read section 2 of [the controller report](../../reports/7bl-iter146/instr-README.md) and `rg -n '^(instr_over stream\|instr_stim\|instr_app\|late_stream (begin\|end)) ' design_docs/reports/7bl-iter146/uncensored-run-*.log`. The controller reran with a temporary patch that logged over-bound pre-expiry pending polls in both arms and continued to expiry. The independent stream watchdog still reported the overruns. | 16 runs, 16 `yes` workers, one-minute load 11.2–44.0, `workers_left=0`, source restored and verified by SHA-256. The table gives per-arm counts, maxima and successors. Zero of 32 arm-runs had two overruns. Stream runs 13 and 15 each had one, at `39520/31608` and `74541/46638` µs elapsed/bound, followed by `22913/50000` and `6638/46638` respectively. The stream maximum was 74,541 µs. The stimulus maximum was 26,398 µs with zero overruns. The controller summary reports six application ages above 1,300,000 µs. The table and raw `instr_app` lines show four (runs 3, 6, 10 and 11). Both give a maximum of 1,310,565 µs (V13 round-1 maximum 1,313,879 µs). The count stays at one. Rounding 74,541 µs up to the 10 ms grid yields the 80,000 µs cap. |
| V19 | Charter authority for OQ0 | `git show origin/main:design_docs/stapledon-mission.md \| sed -n 601p` | `origin/main` at `f6cb2634`, `design_docs/stapledon-mission.md:601`, contains the queue row quoted verbatim below. It assigns the measured decision to row 7bl under D-172 C. The older charter at `22986075` predates the row. |
| V20 | Residual line grammar, DR17 anchors and watchdog EOF | `rg -n '^FAIL late_stream_no_newline:' design_docs/reports/7bk-iter145/ac2-base-fail-lines.txt design_docs/reports/7bl-iter146/instr-load-run-*.log`. Read `tests/test_sim_late_reply.gd:119,213,721`, `design_docs/planned/r1/m4-7bk-late-reply-load-robust-sprint.md:252` and `tests/fixtures/fake_sim.py:49–95`. Run the existing `python3 tests/fixtures/fake_sim.py poll_watchdog bash -c 'printf "%s\n" "$@"' bash` against the watchdog control records. Apply DR17's exact Perl expression to the GDScript source on stdin. | Run 1 log lines 66–67 show the same `56478/32222` overrun. GDScript `pending stream result=0` and stimulus `pending poll result=0` have `elapsed_us=` in field 6 and a later `bound_us=`. The stream watchdog `drain_tick watchdog call` has age in field 7, result in 8, elapsed in 9 and bound in 10. The pre-7bk file lacks the bounds. DR17 changes each of `POLL_FLOOR_US := 10000` and `POLL_CEILING_US := 50000` to `2000000` once. The existing watchdog returns 0 on range edges with expiry and 1 on each out-of-range record. At EOF it rejects an unmatched begin. It rejects the 80,000 µs recovery example immediately under the old per-poll rule, and it has no provisional-recovery state. The relaxed transcript includes call 2 before expiry call 3, since a gap produces `unpaired begin at call 3`. |

**V19 · Verbatim queue row, `origin/main:design_docs/stapledon-mission.md:601`**

> 7bl. [NEW iteration 145] [LOOP] **`late-reply-test` residuals after 7bk** · clause 4 (row 7av O3's merge gate, hygiene) · routable under D-172 C (the same row family; no new decision). Measured iteration 145 at `a1de1bb9`: (a) under 16 busy workers one run in 8 went red when a pre-expiry poll took 56.4 ms against the fixed 50 ms ceiling, in a run whose own sleeps woke up to 143.8 ms late (`design_docs/reports/7bk-iter145/ac2-head-set1-run2-red.log`). The design's premise that no load lets a poll hold a whole slot is false on this rig, and OQ2's retune cannot reach the frozen ceiling. Decide by measurement whether the ceiling should follow the run's own measured worst stall (with a hard cap that still turns DR10 and DR11 red) or whether the arm should retry. (b) `late_poll_stimulus` holds a fixed `sent + 1300000` application bound (`tests/test_sim_late_reply.gd:207`), which the judge saw miss by 2–5 ms in 3 of 21 runs at load 10–19: derive it from the boundary schedule and the measured lateness, as 7bk did for the polls. (c) The judge's surviving mutations CEIL60 and FLOOR5: pin `POLL_CEILING_US` and `POLL_FLOOR_US` against the watchdog's own constants with a named check. Acceptance: 8 of 8 under the 16-worker load script, the 7bk drills DR1–DR19 still red by name, and CEIL60 and FLOOR5 killed. It may land on #511 before Mark's OK arrives; it never delays that merge.
