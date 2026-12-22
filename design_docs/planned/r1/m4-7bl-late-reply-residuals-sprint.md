# R1-7BL-LATE-REPLY-RESIDUALS · Sprint plan

Iteration 146 follows the approved [7bl design, revision 2](m4-7bl-late-reply-residuals.md#quorum-log). Planning head is `bae06a4b` on `mission/stapledon-iter144` (draft PR #511). The paired baseline is `22986075`, the verified 7bk tree. Qualify the 7bk gate's two test-side residuals while preserving the bridge's 50 ms cadence, 2 s expiry, 50 ms completion budget, input order and exactly-once application.

| Milestone | Work | Approx. LOC | Executor budget |
|---|---|---:|---:|
| M1 | One recovered pending overrun per arm, independent watchdog policy, first-poll witness | 115 | 33 min |
| M2 | Gated fixture and first witnessed-ready application | 90 | 34 min |
| | Total plus 8 min buffer | 205 | 75 min |

The estimates include the fixture and regression assertions. Neither milestone crosses the ~150 LOC flag. The three 7bk implementation commits added 444 and removed 76 lines in four source paths. From the 7bk controller transcripts, budget about 20 s for a late-reply run and about 4 min for the two adjacent gates combined. This plan has one executor session. Run focused stage gates and the assigned drills first. Preserve the last completed snapshot and the remaining gate list if the slot ends. The prior 7bk cap was crossed at 56,478 µs against 32,222 µs. The uncensored set recorded a 74,541 µs maximum and two stream exceptions that both recovered on the next poll. The latest measured old application was at 1,313,879 µs. [7bk controller results](../../reports/7bk-iter145/controller-gates-head.txt), [7bl measurements](../../reports/7bl-iter146/instr-README.md).

Registry reuse is `none` for both milestones. M1 uses the existing Godot clock, counted harness and Python watchdog. M2 uses the existing gated-wait and atomic marker idioms in `fake_sim.py`. Neither requires a package capability or new example file. The existing runnable fixture and counted suite demonstrate both behaviors.

D-172 C and D-88 govern this test-only row. Use the approved OQ0 policy. If a qualified head run is red or readiness exposes a new failure, preserve the named witness and park 7bl under OQ1/OQ2. The O3 decision remains with the controller.

## Executor setup and snapshots

Run from the root of the isolated executor clone in Bash. The executor makes **no Git write operations**, including add, commit, stash, checkout, reset or push, and starts **no CPU load workers**. The controller owns commits and sets `passes` after native verification. In sandboxed runs with positive evidence of socket or subprocess restrictions, identify the affected gate as **UNINFORMATIVE UNDER SANDBOX** and retain its output for the native rerun.

```bash
mkdir -p .godot/tmp/7bl/tmp
export PATH="$PWD/runtime/bin:$PATH"
export TMPDIR="$PWD/.godot/tmp/7bl/tmp"
export W=.godot/tmp/7bl/drill.sh
export LATE_REPLY_KEEP="$PWD/.godot/tmp/7bl/red"
export LATE_REPLY_FORCE_INCONCLUSIVE=0
```

Save the three Bash blocks below as `$W`, `.godot/tmp/7bl/load.sh`, and `.godot/tmp/7bl/watchdog-controls.sh`. Run `bash -n "$W" && bash -n .godot/tmp/7bl/load.sh && bash -n .godot/tmp/7bl/watchdog-controls.sh` (rc 0). The executor may invoke `load.sh check-head LOG`, which only reads the log. Put all test inputs, logs, synthetic transcripts, marker files, temporary files and probe copies inside the worktree. Observe external paths read-only if a gate calls for environmental evidence. Never seed an external path or use an external sentinel as an acceptance setup.

After restoring each drill, and once the milestone checks finish, use the following command with `k=1` for M1 and `k=2` for M2. Each snapshot contains full, cumulative bytes at their repo-relative paths. Save the two `cmp` checks and the SHA-256 output in the milestone evidence. Keep `.snap/` out of commits.

```bash
snap=".snap/M$k"
for f in tests/test_sim_late_reply.gd tests/fixtures/fake_sim.py; do
    mkdir -p "$snap/$(dirname "$f")" &&
        cp -p "$f" "$snap/$f" &&
        cmp -s "$f" "$snap/$f" || exit 1
done
shasum -a 256 "$snap/tests/test_sim_late_reply.gd" "$snap/tests/fixtures/fake_sim.py"
```

## M1 · Pending timing state and independent watchdog

Files are `tests/test_sim_late_reply.gd` (~72 LOC) and `tests/fixtures/fake_sim.py` (~43 LOC). Run these tasks in order.

1. In the existing counted stimulus arm, add fixed-input tests under `fixed-input poll policy`. Use a minimal strict-bound implementation to capture the first named red. Feed fresh state to each scenario. Require 56,478/32,222 followed by 2,100/32,222 to confirm exactly one recovery. Reject a second 60,000/50,000 both consecutively and across a timely successor. Require 80,000/50,000 to recover, reject 80,001/50,000, and reject exit with the exception outstanding. Use literal independent inputs. Put scenario detail after the named prefix. Preserve the two test-first source files in `.godot/tmp/7bl/m1-red-source/` with repo-relative paths for the controller's red replay.
2. Keep the 7bk derived 10,000–50,000 µs per-call bound computed before dispatch. Add one state per stream/stimulus arm, with a count of total admitted exceptions, a pending confirmation flag and a confirmed count. Check negative elapsed and the inclusive 80,000 µs cap first. Change recovery state only for a valid result with the arm's existing state, in-flight and cursor requirements satisfied. A second exceedance fails even after recovery. Fail `unconfirmed pending poll recovery` at expiry or otherwise successful termination while the flag is outstanding. In this checkpoint the old stimulus application stays as its stage control and cannot confirm recovery. Accumulate maximum elapsed for all measured pre-expiry calls in the two arms, including an application or rejected call. Sum confirmed recoveries after each arm returns, including red exits, and print one `late_poll tolerated=<0–2> max_elapsed_us=<n>` before the counted summary.
3. For the first pending attempt in stimulus and silent timeout, require entry age ≤1,000,000 µs before dispatch. Use a first-call flag/index independent of the scheduled timestamp so TIMEOUT-LATE-ENTRY still changes the first entry. The silent child retains the strict per-call bound. Preserve the first failure prefix `pending poll result=%d elapsed_us=%d bound_us=%d late_us=%d` and append `prior_exceedances=%d` on stimulus timing failures. Keep the `pending stream result=` prefix and its existing cursor, bytes and bound fields, plus the same prior count. Read the prior count before calling the timing-state method.
4. Save the watchdog controls below first. Verify the old fixture's positive range-edges and out-of-range controls, then capture its missing contract and its immediate 80,000 µs red as test-first evidence. Add the contract declaration before the first arm. The watchdog uses independent constants. Identify the exact marker token before parse, count all matching declarations, and report missing, duplicate or malformed as named sticky failures. An unterminated marker at EOF must still be recognized and rejected. Match the precise tuple and keep forwarding output on a policy red. Use the same stream recovery rules on validated begin/end pairs, including nonnegative age and elapsed, pending result and literal watchdog range. A valid within-bound successor may confirm recovery. Check outstanding recovery at both expiry and EOF. Preserve index pairing, 300 ms no-end, 90 s suite, expiry result and both expiry timing fences. A contract failure can coexist with a stream failure and a raw 12/0 Godot summary. Keep the GDScript bound range flexible under DR17 so both watchdog predicates are reachable.
5. Run the gates below and the M1 drills. Repeat the unmutated late-reply gate after restoring. Snapshot both files into `.snap/M1/`.

| Exact gate command | Expected |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bl/m1-red.log` after adding the fixed inputs, before implementing the exception | Make rc 2, `FAIL late_poll_stimulus: fixed-input poll policy`, and `sim-late-reply: 11 passed, 1 failures` in the gate log. |
| `make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bl/m1.log`, then `rg -n '^(late_poll_contract 10000 50000 80000$\|ok late_poll_contract$\|ok late_(poll_stimulus\|timeout\|stream_no_newline)$\|late_poll tolerated=[012] max_elapsed_us=[0-9]+$\|sim-late-reply: 12 passed, 0 failures$)' .godot/tmp/7bl/m1.log` | Make rc 0 and exactly one `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (` line. The grep prints exactly one of each selected record, with the contract before the arms and timing before the summary.  |
| `bash .godot/tmp/7bl/watchdog-controls.sh` | Script rc 0. See the [control lines](#watchdog-controls). |
| `make script-gate-lint uid-guard python-guard AILANG=runtime/bin/ailang` | rc 0, `script-gate-lint: ok (`, `script-gate-prereqs: ok (`, `uid-guard: ok (496 .uid files)`, `python-guard: ok (25 allowlisted, 0 awaiting AILANG port)`. |

M1 must kill CEIL60, FLOOR5, CAP100, POLL-COUNT-OFF, POLL-CAP-OFF, POLL-TAIL-OFF, CONTRACT-MISSING, CONTRACT-DUP, CONTRACT-BAD, TIMEOUT-LATE-ENTRY and WDRANGE_ONLY by the named lines below. Also run DR9, DR11, DR12 and DR17 with their listed witnesses. DR12 needs the native quiet setup. DR5 and DR6 cover restore and no-op. The two-arm pending version of DR10 belongs to M2, where the fixture holds the reply.

## M2 · Witnessed-ready application

Depends on the M1 checkpoint. Files are `tests/test_sim_late_reply.gd` (~81 LOC) and `tests/fixtures/fake_sim.py` (~9 LOC).

1. Add the fixed inputs for `_next_stimulus_boundary(sent, now)` inside the counted stimulus arm. A test-first helper returning the current point when aligned must yield `FAIL late_poll_stimulus: fixed-input application schedule` on `(0, 1300000)`. Require `(0, 1299999) → 1300000` and `(0, 1300000) → 1350000` with integer `posmod`. Preserve the two test-first source files in `.godot/tmp/7bl/m2-red-source/` with repo-relative paths for the controller's red replay.
2. Derive and globalize the expected stimulus record path with the same label as `_start`, before launch. The marker must equal the globalized `b.record_path + ".ready"` after `_start` assigns the path. Clear marker, `.tmp` and `.release` before launch. Wrap all work exits in one outer stop-and-clear path. In `stimulus_step`, wait 1,100 ms on input receipt, require `wait_for_release(stimulus_marker, 0.001)`, then flush the normal tick-1 reply and atomically replace the marker with a nonempty file. A quit/EOF while waiting releases no reply.
3. Run only pending polls on a send-relative 50,000 µs grid until **20 actual sleeps** have added samples. Skip crossed grid points to reach the next future boundary. Count the delta in `wake_lateness.size()` before release, cap the loop at expiry and preserve the M1 pending checks. Require the first poll by half expiry. Measure `release_entry_us` before publication and `release_us` immediately after close. Reject either age >1,300,000 µs with the specified release line, logging the offending age. Keep the fixture held until all pending polls finish.
4. Wait for a nonempty marker with 1,000 µs delays and record `ready_seen_us` after reading. Fail on missing readiness or an observation at/after send + 2 s. This wait adds zero grid samples. Compute `application_due_us` on the first grid point strictly after readiness. Fail if due reaches expiry. Make zero intervening bridge polls. Wait for due and check `due <= entry < sent + 1450000` before calling. Any delay within that window still gets exactly one eligible dispatch. Derive the call's own 7bk bound before entry. Require an OK result, tick 1, one stepped signal and no in-flight tick. On the first return, enforce the absolute deadline before the independent elapsed bound. A successful within-bound application may confirm a pending M1 exception. Emit the exact eight-field `late_poll application:` line from the design, in order, with send-relative timestamps and the pending-only sample count. Leave the literal anchors below in the stated scopes.
5. Run the M2 gates and drills, restore, run AC1 again and snapshot `.snap/M2/`. For a red readiness/setup, preserve its raw witness before teardown and follow OQ2.

| Exact gate command | Expected |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bl/m2-red.log` with the fixed schedule assertions before the strict-next helper | Make rc 2, `FAIL late_poll_stimulus: fixed-input application schedule` and `sim-late-reply: 11 passed, 1 failures` in the log. |
| `LATE_REPLY_FORCE_INCONCLUSIVE=0 make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bl/green.log`, then `bash .godot/tmp/7bl/load.sh check-head .godot/tmp/7bl/green.log` (AC1) | Make rc 0 and exactly one `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (`. Checker rc 0 prints one integer 0–2. It verifies the declaration, `ok late_poll_contract`, stream fixture, stimulus, timing, application and last-valid-control witnesses. |
| `bash .godot/tmp/7bl/watchdog-controls.sh` | rc 0 with the [control lines](#watchdog-controls). |
| `make sim-bridge sim-pipeline-test AILANG=runtime/bin/ailang` | rc 0, `script-gate: sim-bridge ok: sim bridge: 110 passed, 0 failures (` and `script-gate: sim-pipeline-test ok: sim-pipeline: 8 passed, 0 failures (`. |
| `make script-gate-lint uid-guard python-guard AILANG=runtime/bin/ailang` | rc 0 and the four M1 policy lines. |
| `git --no-optional-locks diff --name-only 22986075 -- .` and `git --no-optional-locks status --short --untracked-files=all` after restoration (AC5) | Only implementation paths `tests/fixtures/fake_sim.py` and `tests/test_sim_late_reply.gd`. Design, sprint, evaluation artifacts scoped to 7bl and the listed `.snap/M<k>/` evidence may also appear. |

M2 must kill APP-MARKER, APP-GRID, APP-RELEASE-LATE, APP-EXPIRED, APP-LATE1 and APP-OVERRUN by their named lines. Re-run DR1, DR2, DR10, DR11, DR12 and DR17 against the new fixture and timing path. Also run DR5 and DR18b positive and use the exact attempt predicates below. The controller verifies the full inherited matrix and all native stage gates. Both milestones use the same 12-arm green control.

## Shared drill wrapper

Save exactly this block as `.godot/tmp/7bl/drill.sh`. The executor and evaluator share it. This is the 7bk wrapper with scratch paths switched to 7bl and the same 12-arm count.

```bash
#!/usr/bin/env bash

bounded() {
    perl -MTime::HiRes=time,sleep -MPOSIX=WNOHANG -e '
        my $seconds = shift;
        my $interrupted = 0;
        $SIG{HUP}  = sub { $interrupted = 129 };
        $SIG{INT}  = sub { $interrupted = 130 };
        $SIG{TERM} = sub { $interrupted = 143 };
        my $pid = fork();
        exit 1 unless defined $pid;
        if ($pid == 0) {
            setpgrp(0, 0);
            exec @ARGV or exit 127;
        }
        setpgrp($pid, $pid);
        my $deadline = time() + $seconds;
        while (1) {
            my $waited = waitpid($pid, WNOHANG);
            if ($waited == $pid) {
                exit($? & 127 ? 128 + ($? & 127) : $? >> 8);
            }
            if ($interrupted || time() >= $deadline) {
                kill "TERM", -$pid;
                sleep(2);
                kill "KILL", -$pid;
                waitpid($pid, 0);
                exit($interrupted || 124);
            }
            exit 1 if $waited < 0;
            sleep(.05);
        }
    ' "$@"
}

set -u
ROOT=${1:?absolute ROOT}
FILE=${2:?relative FILE}
EXPECT=${3:?red or green}
EXPR=${4:?perl substitution}
shift 4 || exit 1
case "$ROOT" in /*) ;; *) exit 1 ;; esac
F="$ROOT/$FILE"
test -f "$F" || exit 1
mkdir -p "$ROOT/.godot/tmp/7bl" || exit 1
T=$(mktemp -d "$ROOT/.godot/tmp/7bl/drill.XXXXXX") || exit 1
trap 'rc=$?; if test -f "$T/orig"; then cp -p "$T/orig" "$F" && cmp -s "$T/orig" "$F" || exit 1; fi; rm -rf "$T" || exit 1; exit "$rc"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
cp -p "$F" "$T/orig" || exit 1
perl -0pi -e "$EXPR" "$F" || exit 1
cmp -s "$T/orig" "$F"
cmp_rc=$?
case "$cmp_rc" in
    0) printf '%s\n' 'drill: mutation changed nothing' || exit 1; exit 3 ;;
    1) ;;
    *) exit 1 ;;
esac
export PATH="$ROOT/runtime/bin:$PATH"
L="$T/late-reply.log"
bounded 590 make -C "$ROOT" late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG="$L" > "$T/make.log" 2>&1
make_rc=$?
cat "$T/make.log" || exit 1
case "$EXPECT" in
    green) test "$make_rc" -eq 0 || exit "$make_rc" ;;
    red)
        test "$make_rc" -ne 0 || exit 1
        test "$make_rc" -eq 2 || exit "$make_rc"
        ;;
    *) exit 1 ;;
esac
test -s "$L" || exit 1
test "$(grep -c 'SCRIPT ERROR' "$L")" -eq 0 || exit 1
test "$(grep -c '^script-gate: late-reply-test FAIL.*timeout after' "$T/make.log")" -eq 0 || exit 1
case "$EXPECT" in
    green)
        test "$#" -eq 0 || exit 1
        test "$(grep -c '^sim-late-reply: 12 passed, 0 failures$' "$L")" -eq 1 || exit 1
        test "$(grep -c '^script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (' "$T/make.log")" -eq 1 || exit 1
        if test "${LATE_REPLY_FORCE_INCONCLUSIVE:-0}" = 1; then
            grep -E '^late_partial_reply stall attempt|^late-reply stimulus:' "$L" || exit 1
        fi
        ;;
    red)
        test "$#" -gt 0 || exit 1
        test "$(grep -c '^script-gate: late-reply-test FAIL' "$T/make.log")" -eq 1 || exit 1
        test "$(grep -c '^script-gate: late-reply-test ok:' "$T/make.log")" -eq 0 || exit 1
        for arm in "$@"; do
            pattern="^FAIL ${arm}(:|[[:space:]]|$)"
            test "$(grep -Ec "$pattern" "$L")" -ge 1 || exit 1
            grep -E "$pattern" "$L" || exit 1
        done
        ;;
esac
printf 'drill: %s as expected (make rc %s)\n' "$EXPECT" "$make_rc" || exit 1
exit "$make_rc"
```

## Drill commands and witnesses

Run from the root with the exported `W`. For each drill use a fresh keep dir with `export LATE_REPLY_KEEP="$(mktemp -d "$PWD/.godot/tmp/7bl/kept.XXXXXX")"`. Capture the entire command output to a distinct `out` file and save its rc immediately. A red must return 2, print one gate FAIL, print `drill: red as expected (make rc 2)`, and match the full detail below. DR5 and the DR18b positive must return 0 and print `drill: green as expected (make rc 0)`. DR6 returns 3 before make. Inspect restored source bytes using `cmp` with the stage snapshot or a preserved pre-drill copy. Require no script or parser error and no suite timeout. DR9 explicitly exercises the watchdog's per-call timer.

For a red require `test "$(rg -c '^late-reply-test: red log kept at ' "$out")" = 1`, then `f=$(sed -n 's/^late-reply-test: red log kept at //p' "$out") && test -s "$f"`. Require one `^late-reply-red: load=.+ head=[0-9a-f]+$` trailer. Check witnesses in that raw file and require `! rg -n 'SCRIPT ERROR|Parse Error|Traceback|poll_watchdog: suite exceeded' "$f"`. For quiet DR8, DR12, DR13–DR14 and DR18–DR19 (including DR18b and its positive), capture native `sysctl -n vm.loadavg` immediately before launch and require its one-minute value <8. DR12 additionally requires the run's `bound_max_us < 30000`. Missing a quiet/setup witness yields an inconclusive trial, and a failed valid control remains red. Record the attempt and continue other checks. For retained-log control, use DR13 in a fresh keep directory, require one named red log with the trailer, then run a restored stage gate with the same keep path. `find "$LATE_REPLY_KEEP" -type f -name '*.log' | wc -l` must stay at 1 during the green run.

| Drill | Exact command | Expected witness |
|---|---|---|
| DR1 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t)if can_skip:\n(\t\t\tsend_ms_total\b)/${1}if false:\n$2/m' late_bound late_poll_stimulus` | `FAIL late_bound:` and `FAIL late_poll_stimulus:`. |
| DR2 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t\t)return DRAIN_LATE$/${1}_inflight = -1\n${1}return DRAIN_LATE/m' late_bound late_order_identity late_poll_stimulus` | `FAIL late_bound:`, `FAIL late_order_identity:` and `FAIL late_poll_stimulus:`. |
| DR3 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const STEP_LATE_AFTER_MS := 2000$/const STEP_LATE_AFTER_MS := 1000000/m' late_timeout` | `FAIL late_timeout: 3000 ms wall bound`. |
| DR4 | `bash "$W" "$PWD" ui/galaxy_map.gd red 's/^(\t)if d == SimBridge\.DRAIN_LATE:$/${1}if d == SimBridge.DRAIN_FAIL:/m' late_map_boundary` | `FAIL late_map_boundary: tick=false`. |
| DR5 | `bash "$W" "$PWD" bridge/sim_bridge.gd green 's/^## O3 \(row 7av, D-172 C\):/## O3 (row 7av, D-172 C, drill):/m'` | `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (…)`. |
| DR6 | `bash "$W" "$PWD" bridge/sim_bridge.gd green 's/NO_SUCH_TEXT/x/'` | `drill: mutation changed nothing`. |
| DR7 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t)var deadline := mini\(now \+ 2000, _inflight_at \+ STEP_LATE_AFTER_MS\)$/${1}var deadline := now + 2000/m' late_send_during_inflight` | `FAIL late_send_during_inflight: direct send: entry_us=<n> age_us=<n> inputs=1 error=step_timeout`, with age beyond 2500000 µs. |
| DR8 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t)if r\.new_bytes > 0:$/${1}if false:/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 completions=0`. |
| DR9 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}poll_reply(0x7fffffff, 0x7fffffffffffffff)/m' late_stream_no_newline` | `FAIL late_stream_no_newline: drain_tick watchdog call 1 had no end after 300 ms`. |
| DR10 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, deadline_us)/m' late_poll_stimulus late_timeout` | `FAIL late_poll_stimulus: pending poll result=0 elapsed_us=<n>` and `FAIL late_timeout: pending poll result=0 elapsed_us=<n>`, both n ≥1,000,000 µs, with bound and lateness appended. M2 and native loaded batch. |
| DR11 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const POLL_RETRY_US := 2000$/const POLL_RETRY_US := 100000/m; s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, poll_until)/m' late_poll_stimulus late_timeout` | `FAIL late_poll_stimulus: pending poll result=0 elapsed_us=<n>` and `FAIL late_timeout: pending poll result=0 elapsed_us=<n>`, both n ≥100,000 µs, with bound and lateness appended. M1, M2 and native loaded batch. |
| DR12 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t\t)late_skips \+= 1$/${1}OS.delay_usec(30000)\n${1}late_skips += 1/m' late_poll_stimulus` | `FAIL late_poll_stimulus: pending poll result=0 elapsed_us=<n>`, n ≥30,000 µs and n > bound, ending in `prior_exceedances=1`. Require the actual run to satisfy the quiet precondition. |
| DR13 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const REPLY_COMPLETION_US := 50000$/const REPLY_COMPLETION_US := 0/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 window_us=[0-9]+`, below 50,000 µs. |
| DR14 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const REPLY_COMPLETION_US := 50000$/const REPLY_COMPLETION_US := 2000000/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 window_us=2[0-9]{6}`. |
| DR15 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\tif chunk\.is_empty\(\) and not _child_running\(\):\n\t\t\t# The child may have flushed and exited after the empty read\.\n)\t\t\tchunk = _pipe\.get_buffer\(size\)\n/$1/m' late_child_exit_race` | `FAIL late_child_exit_race: result=-1 error=child_eof fired=1 tick=0`. |
| DR16 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t_line_bytes\.clear\(\)\n)\t_line_scan_at = 0\n/$1/m' late_cleanup_cursor` | `FAIL late_cleanup_cursor: after cleanup cursor=<n> bytes=0` with cursor ≥ 4096 and restart result in the detail. |
| DR17 | `bash "$W" "$PWD" tests/test_sim_late_reply.gd red 's/^const POLL_FLOOR_US := 10000$/const POLL_FLOOR_US := 2000000/m; s/^const POLL_CEILING_US := 50000$/const POLL_CEILING_US := 2000000/m' late_stream_no_newline late_poll_contract` | `FAIL late_poll_contract: floor_us=2000000 want_floor_us=10000 ceiling_us=2000000 want_ceiling_us=50000 hard_cap_us=80000 want_hard_cap_us=80000`; `FAIL late_stream_no_newline: drain_tick watchdog call 1` with `bound_us=2000000`; exactly one raw `sim-late-reply: 12 passed, 0 failures`. |
| DR18 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(const REPLY_COMPLETION_US := 50000\n)/${1}static var dr18_skipped := false\n/m; s/^(\t\t\tif end >= 0:\n)(\t\t\t\tr\.status = _parse_reply_line\(end\)\n)/${1}\t\t\t\tif wait_on_empty and end >= 65536 and not dr18_skipped:\n\t\t\t\t\tdr18_skipped = true\n\t\t\t\t\tOS.delay_usec(maxi(0, until - Time.get_ticks_usec()))\n\t\t\t\t\treturn r\n${2}/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 valid control result=-1 error=step_timeout`. The log has exactly one attempt line. |
| DR18b | `LATE_REPLY_FORCE_INCONCLUSIVE=1 bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(const REPLY_COMPLETION_US := 50000\n)/${1}static var dr18_skipped := false\n/m; s/^(\t\t\tif end >= 0:\n)(\t\t\t\tr\.status = _parse_reply_line\(end\)\n)/${1}\t\t\t\tif wait_on_empty and end >= 65536 and not dr18_skipped:\n\t\t\t\t\tdr18_skipped = true\n\t\t\t\t\tOS.delay_usec(maxi(0, until - Time.get_ticks_usec()))\n\t\t\t\t\treturn r\n${2}/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 2 valid control result=-1 error=step_timeout`. Require the two ordered attempt witnesses below. |
| DR19 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t\tr = complete_reply\(POLL_PASS_BYTES, t0 \+ REPLY_COMPLETION_US\)\n)/${1}\t\t\tif r.status == REPLY_READY:\n\t\t\t\tOS.delay_usec(2000000)\n/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 elapsed_us=2[0-9]{6} window_us=[0-9]+`. The window FAIL count is 0. |
| DR18b positive | `LATE_REPLY_FORCE_INCONCLUSIVE=1 bash "$W" "$PWD" bridge/sim_bridge.gd green 's/^## O3 \(row 7av, D-172 C\):/## O3 (row 7av, D-172 C, drill):/m'` | One 12-arm gate-ok line, two attempt lines as below, `force_inconclusive=1`. |

For DR10 and DR11 require the given threshold in **both** FAIL lines. For DR12 require the quiet witness and `prior_exceedances=1`, which distinguishes a second exceedance from a first over-cap call. DR17 checks both watchdog FAILs and the one raw Godot 12/0 summary even though make is red. DR18 must have exactly one `^late_partial_reply stall attempt` line matching `^late_partial_reply stall attempt 1 class=valid result=-1 ready=1 forced=0 .* super_entries=1 `. DR18b and its positive have exactly two lines. First matches `^late_partial_reply stall attempt 1 class=inconclusive result=-1 ready=1 forced=1 .* super_entries=0 super_us=-1 `, second matches `^late_partial_reply stall attempt 2 class=valid result=-1 ready=1 forced=0 .* super_entries=1 ` for red or `result=1` for green. Read the green pair from wrapper stdout and require `force_inconclusive=1` in the stimulus summary. DR19 requires `awk '/^FAIL late_partial_reply: partial-stall attempt [0-9]+ window_us=/{n++} END{print n+0}' "$f"` to print `0` after the positive elapsed FAIL check.

### New mutation drills

Use `bash "$W" "$PWD" FILE red 'EXPRESSION' ARM` for each row, with the exact file and expression. For CAP100 pass both `late_poll_contract late_poll_stimulus` as arm arguments. WDRANGE_ONLY is the paired transcript mutation in the next section. Re-run the unmutated stage gate after drills.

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

## Watchdog controls

Save as `.godot/tmp/7bl/watchdog-controls.sh`. Execute against the stage's live watchdog via synthetic child stdout. Every case, including the duplicate at EOF, emits `ok late_poll_contract`. Range edges, recovered and relaxed exit 0. Range-low/high, cap, own-bound, repeat and both tail cases exit 1 and print exactly the named prefix and detail passed as `witness`. The extra EOF contract case requires rc 1, `FAIL late_poll_contract: duplicate declaration` and the forwarded 12/0. The WDRANGE_ONLY diff isolates one comparison and the relaxed control must reach the expiry pair, with call 2 keeping the indices consecutive.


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

perl -0pe 's/POLL_FLOOR_US <= bound <= POLL_CEILING_US/0 <= bound/' "$fixture" > "$probe" || exit 1
if cmp -s "$fixture" "$probe"; then exit 1; fi
diff -u "$fixture" "$probe" || [[ "$?" == 1 ]] || exit 1
watchdog_case "$probe" relaxed 0 '' \
    'late_stream begin 1 50000 50001' 'late_stream end 1 0 1' \
    'late_stream begin 2 100000 50000' 'late_stream end 2 0 1' "${expired[@]}"

watchdog_eof=.godot/tmp/7bl/watchdog-contract-eof.log
rc=0
python3 "$fixture" poll_watchdog bash -c '
    printf "%s\n" "late_poll_contract 10000 50000 80000" "sim-late-reply: 12 passed, 0 failures"
    printf "%s" "late_poll_contract 10000 50000 80000"
' > "$watchdog_eof" 2>&1 || rc=$?
cat "$watchdog_eof"
[[ "$rc" == 1 ]] &&
    rg -qx 'ok late_poll_contract' "$watchdog_eof" &&
    rg -qx 'FAIL late_poll_contract: duplicate declaration' "$watchdog_eof" &&
    rg -qx 'sim-late-reply: 12 passed, 0 failures' "$watchdog_eof"
```

## Controller commands

All commands in this section are controller-only and run outside the executor sandbox. Use the same setup, shared wrapper and load script below. Record the revision/source hashes, start load, command, make/wrapper exit, elapsed and raw log names for each run. Run in a dedicated clone with one gate at a time.

1. Rebuild each stage from the byte-checked `.snap/M1/` and `.snap/M2/` in order. Rerun every stage gate in its table outside the sandbox, including fixed-input reds using the archived `.godot/tmp/7bl/m1-red-source/` and `.godot/tmp/7bl/m2-red-source/` bytes in the dedicated clone, the watchdog controls, log predicates, AC5 and adjacent gates. Replay stage-assigned drills, then DR1–DR19, DR18b and its positive plus all new mutations at final head. Native quiet misses are inconclusive; keep setup and failure evidence. The final restored AC1 must return 0.
2. AC2 paired qualification. After AC1, run `bash .godot/tmp/7bl/load.sh > .godot/tmp/7bl/ac2.out 2>&1` in foreground and collect its rc and raw run directory. The script alternates candidate and unmodified `22986075` using both test files. Each set has at most 16 slots per version to collect eight counted runs with 16 live workers and one-minute starting load ≥10. A qualified red head stays in the denominator. Require `counted=8/8 head_attempts=8/8`, `base_counted=8/8`, `head_tolerated=<n>`, `base_red=<n>`, `base_residual_red=<n>`, `workers_left=0` and rc 0. Require either a confirmed head recovery or a named base residual. One nondiscriminating set gets one repeat under the same workers. Two nondiscriminating sets return 3. A red head parks this row under OQ1.
3. AC3 under load. Run `bash .godot/tmp/7bl/load.sh blocking-drills > .godot/tmp/7bl/ac3-blocking.out 2>&1`. Require both starting worker/load records, each arm's timing FAIL, `DR10 rc=2`, `DR11 rc=2`, `workers_left=0` and batch rc 0.
4. Run `make ci-fast AILANG=runtime/bin/ailang > .godot/tmp/7bl/ci-fast.out 2>&1` on restored candidate files. Require rc 0 with lock, policy, strict VM, parity, replay and crew witnesses. The Makefile's `deps` invokes a Git checkout for lockfiles, so this command belongs in the controller's dedicated review clone.
5. The cross-family evaluator uses the same drill wrapper and reads the native transcripts, then records an independent evaluation. The controller verifies the restored bytes, scope and evidence before marking passes and committing milestone snapshots.

The script below is `.godot/tmp/7bl/load.sh`. Its `check-head LOG` mode is safe for the executor because it exits before any process or fixture setup. The load modes keep the inherited bounded runner, 16 workers, PID kill/reap and qualified-start protocol. Any foreground run that must move to the background needs a bounded `date +%s` poll of its output and status file, with cleanup verified on timeout. A bound of 145 minutes for AC2 covers both 16-slot-per-version sets at 125 s each, warm-up and cleanup. The loaded drill batch has a 25-minute overall bound. Native writes and all temporary fixture substitutions stay in the dedicated worktree.


```bash
#!/usr/bin/env bash
set -o pipefail
export PATH="$PWD/runtime/bin:$PATH" LATE_REPLY_FORCE_INCONCLUSIVE=0
check_head() {
    awk '
        BEGIN {
            split("release_us ready_us due_us entry_us bound_us deadline_us returned_us samples", fields)
        }
        /^late_poll_contract 10000 50000 80000$/ { declaration++ }
        /^ok late_poll_contract$/ { policy++ }
        /^late_stream fixture pid=[1-9][0-9]* pgid=[1-9][0-9]*$/ { fixture++ }
        /^ok late_poll_stimulus$/ { stimulus++ }
        /^late_poll application:/ {
            app++
            if (NF != 10) bad++
            for (i=3; i<=NF; i++) {
                if ($i !~ /^[a-z_]+=[0-9]+$/) bad++
                split($i, kv, "=")
                if (kv[1] != fields[i-2]) bad++
                v[kv[1]]=kv[2]+0
            }
            elapsed=v["returned_us"]-v["entry_us"]
            if (v["samples"] != 20 || v["release_us"] <= 0 ||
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
            if (declaration != 1 || policy != 1 || fixture != 1 || stimulus != 1 ||
                app != 1 || timing != 1 || summaries != 1 ||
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
        local live load
        live=$(live_workers)
        load=$(sysctl -n vm.loadavg) || return 1
        printf '%s workers=%s load %s\n' "$label" "$live" "$load"
        [[ "$live" == 16 ]] && load_at_least_ten "$load" || return 1
        bash "$W" "$PWD" bridge/sim_bridge.gd red "$expr" late_poll_stimulus late_timeout > "$D/$label.txt" 2>&1
        rc=$?
        cat "$D/$label.txt"
        printf '%s rc=%s\n' "$label" "$rc"
        [[ "$rc" == 2 && $(live_workers) == 16 ]] &&
            rg -q '^drill: red as expected \(make rc 2\)$' "$D/$label.txt" &&
            awk -v min="$minimum" '
                /^FAIL (late_timeout|late_poll_stimulus): pending poll result=0 elapsed_us=/ {
                    split($6, elapsed, "=")
                    if ($6 ~ /^elapsed_us=[0-9]+$/ && elapsed[2] + 0 >= min) ok[$2]=1
                }
                END { exit !(ok["late_timeout:"] && ok["late_poll_stimulus:"]) }
            ' "$D/$label.txt"
    }
    dr10=0
    dr11=0
    blocking_drill DR10 "$poll_to_deadline" 1000000 || dr10=$?
    blocking_drill DR11 "$poll_for_100ms" 100000 || dr11=$?
    (( dr10 == 0 && dr11 == 0 ))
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
            if [[ $(live_workers) != 16 ]]; then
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
                ! rg -q 'SCRIPT ERROR|Parse Error|Traceback|poll_watchdog: suite exceeded' "$log"; then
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

## Design corrections

These execution details supersede the corresponding lines of the approved design. The two deliverables carry the corrections so the approved design and its quorum log remain intact.

| Design issue | Sprint correction and measurement |
|---|---|
| AC1 promises exactly 20 pre-release sleeps and a valid contract/fixture, but the checker accepts any count ≥20 and does not check the declaration or fixture record. | Require 20, the exact declaration and a positive stream fixture PID/PGID record. Check the eight application keys in emitted order. Synthetic positives passed both scripts. The original accepted `samples=21`, no fixture, no tuple and a reordered application record (rc 0 each). The corrected checker rejected each (rc 1). The actual baseline printed `late_stream fixture pid=28999 pgid=28999`. |
| AC2 can discard a qualified head with rc 3. | Count every qualified head attempt after dispatch. The table consumes make results, whereas wrapper rc 3 means no mutation and set rc 3 means no discrimination. A stubbed rc-3 make under 16 workers and load 10.00 yielded 8/8 under the original skip and 7/8 with `head_attempts=8/8` under the corrected script. |
| The loaded DR10/DR11 batch skips DR11 if DR10 fails validation, and reports neither start load nor starting workers. | Run both when their respective setup qualifies, log starting workers/load and require both validations. A stubbed DR10 failure attempted only DR10 originally and both after correction. The batch remained rc 1. |
| A full two-arm DR10 pending witness depends on the held stimulus introduced in M2. | Keep that witness at M2, including native load. A direct run of the existing `slow_step 1100` fixture emitted tick 1 after about 1.29 s without a release input. DR10 waits toward send + 2 s and can consume that reply when the old M1 fixture is used. M1 exercises the cap with DR11 and the second exceedance with DR12. |
| The marker must be cleared before launch, but `b.record_path` is empty until `_start` assigns it. | Precompute the label-derived path before launch, then pass its globalized `.ready` form. `bridge/sim_bridge.gd:127` initializes `record_path` to an empty string. `tests/test_sim_late_reply.gd:131` assigns it inside `_start`. This yields the intended `stimulus.ndjson.ready` for APP-LATE1. |
| EOF currently prints the trailing bytes without routing them through a parser. A final unterminated duplicate contract could leave the first declaration accepted. | Validate the marker token at EOF too and fail malformed/duplicate as appropriate. The synthetic duplicate-at-EOF probe with a prior valid declaration and raw 12/0 yielded rc 1, `duplicate declaration`, and retained 12/0. Keep EOF recovery as a separate sticky stream witness. |
| WDRANGE_ONLY uses a bare `diff -u` inside a successful control. | Treat diff rc 1 as the expected changed comparison and continue to the relaxed transcript. The projected controls ran successfully under `bash -e`, including the relaxed rc-0 transcript. |
| Inherited witness text predates the 7bl policies. | DR10 and DR11 now require both pending timing lines with numeric minimums. DR12 requires a second exceedance under a below-30 ms bound. DR17 checks contract and stream failures against one internal 12/0. Scratch substitutions stayed 1, 1+1, 1 and 1+1 respectively. The projected DR17 transcript reported both watchdog failures, rc 1, plus raw 12/0. |
| V18 identifies an earlier discrepancy between the controller summary and the uncensored lines. | Use the raw count already recorded in the revised evidence. `awk '/^instr_app / { if($3>1300000) n++; if($3>max) max=$3; total++ } END {printf "records=%d above_cutoff=%d max_us=%d\n",total,n,max}' design_docs/reports/7bl-iter146/uncensored-run-*.log` printed `records=16 above_cutoff=4 max_us=1310565`. The larger round-1 maximum still controls the design's fixed fence derivation. |

## Plan verification

All 40 entries below ran the literal expressions with `perl -0pi -e` on scratch copies under `.godot/tmp/7bl-plan/drill-checks/`. The counted check applied each clause in order, counted all candidate anchors for that clause and checked output bytes against the original Perl command. Each `1+1` is two separate one-match clauses. A projected positive contains the exact required source anchor and checks matching only. Execution of future mutations remains a milestone gate.

The only inherited drill targeting the edited GDScript is DR17. Its two const declarations are preserved verbatim at M1/M2. All other inherited Perl expressions target `bridge/sim_bridge.gd` or `ui/galaxy_map.gd`, where the two-file scope preserves the anchors. Thus no inherited Perl expression needs a new source anchor. The re-derived inherited **witnesses** are DR10, DR11, DR12 and DR17, as reflected in the runnable drill table. DR17's wrapper also requires the additional contract arm. TIMEOUT-LATE-ENTRY is a new row already applicable today. Keep its adjacency across both checkpoints.

### Post-milestone anchors

Indentation below uses `<TAB>` to denote a literal tab. Each listed anchor must appear once in the candidate at its checkpoint. The report retains the original clause counts on `bae06a4b`.

| Stage | Drill | Exact anchor |
|---|---|---|
| M1 | CAP100 | `const POLL_HARD_CAP_US := 80000` |
| M1 | POLL-COUNT-OFF | `<TAB><TAB>if exceedances > 0:` |
| M1 | POLL-CAP-OFF | `<TAB><TAB>if elapsed_us < 0 or elapsed_us > POLL_HARD_CAP_US:` |
| M1 | POLL-TAIL-OFF | `<TAB><TAB>return not needs_recovery` |
| M1 | CONTRACT-MISSING, CONTRACT-DUP, CONTRACT-BAD | `<TAB>print("late_poll_contract %d %d %d" % [POLL_FLOOR_US, POLL_CEILING_US, POLL_HARD_CAP_US])` |
| M1 | WDRANGE_ONLY | Exactly one `POLL_FLOOR_US <= bound <= POLL_CEILING_US` comparison in the watchdog's pre-expiry branch. |
| M1 and M2 | TIMEOUT-LATE-ENTRY | `<TAB>var boundary := sent` immediately followed by `<TAB>while Time.get_ticks_usec() < sent + 3000000:`. Define the first-call flag/index before these two lines. |
| M1 and M2 | CEIL60, FLOOR5, DR17 | `const POLL_CEILING_US := 50000` and `const POLL_FLOOR_US := 10000`. Keep both existing lines. |
| M2 | APP-MARKER | `os.replace(stimulus_marker + ".tmp", stimulus_marker)` in `stimulus_step`. |
| M2 | APP-GRID | `<TAB>return now + SLOT_US - posmod(now - sent, SLOT_US)` in `_next_stimulus_boundary`. |
| M2 | APP-RELEASE-LATE | `<TAB>var release_entry_us := Time.get_ticks_usec()` before writing the release marker. |
| M2 | APP-EXPIRED | `<TAB>var application_due_us := _next_stimulus_boundary(sent, ready_seen_us)` at method-body scope. |
| M2 | APP-OVERRUN | `<TAB>var application_returned_us := Time.get_ticks_usec()` immediately after the ready call. |
| M2 | APP-LATE1 | Existing `func drain_tick() -> int:` at bridge method scope. The new fixture uses the existing `stimulus.ndjson` basename and publishes its `.ready` marker. |

| Drill | Command from root | Observed output |
|---|---|---|
| DR1 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR1` | `DR1: current=1 changed` |
| DR2 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR2` | `DR2: current=1 changed` |
| DR3 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR3` | `DR3: current=1 changed` |
| DR4 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR4` | `DR4: current=1 changed` |
| DR5 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR5` | `DR5: current=1 changed` |
| DR6 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR6` | `DR6: current=0 identical; DR5=1 changed on same input` |
| DR7 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR7` | `DR7: current=1 changed` |
| DR8 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR8` | `DR8: current=1 changed` |
| DR9 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR9` | `DR9: current=1 changed` |
| DR10 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR10` | `DR10: current=1 changed` |
| DR11 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR11` | `DR11: current=1+1 changed` |
| DR12 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR12` | `DR12: current=1 changed` |
| DR13 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR13` | `DR13: current=1 changed` |
| DR14 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR14` | `DR14: current=1 changed` |
| DR15 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR15` | `DR15: current=1 changed` |
| DR16 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR16` | `DR16: current=1 changed` |
| DR17 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR17` | `DR17: current=1+1 changed` |
| DR18 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR18` | `DR18: current=1+1 changed` |
| DR18b | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR18b` | `DR18b: current=1+1 changed` |
| DR19 | `python3 -I .godot/tmp/7bl-plan/check-drills.py DR19` | `DR19: current=1 changed` |
| DR18b positive | `python3 -I .godot/tmp/7bl-plan/check-drills.py "DR18b positive"` | `DR18b positive: current=1 changed` |
| CEIL60 | `python3 -I .godot/tmp/7bl-plan/check-drills.py CEIL60` | `CEIL60: current=1 changed` |
| FLOOR5 | `python3 -I .godot/tmp/7bl-plan/check-drills.py FLOOR5` | `FLOOR5: current=1 changed` |
| CAP100 | `python3 -I .godot/tmp/7bl-plan/check-drills.py CAP100` | `CAP100: current=0 identical; projected=1 changed` |
| POLL-COUNT-OFF | `python3 -I .godot/tmp/7bl-plan/check-drills.py POLL-COUNT-OFF` | `POLL-COUNT-OFF: current=0 identical; projected=1 changed` |
| POLL-CAP-OFF | `python3 -I .godot/tmp/7bl-plan/check-drills.py POLL-CAP-OFF` | `POLL-CAP-OFF: current=0 identical; projected=1 changed` |
| POLL-TAIL-OFF | `python3 -I .godot/tmp/7bl-plan/check-drills.py POLL-TAIL-OFF` | `POLL-TAIL-OFF: current=0 identical; projected=1 changed` |
| CONTRACT-MISSING | `python3 -I .godot/tmp/7bl-plan/check-drills.py CONTRACT-MISSING` | `CONTRACT-MISSING: current=0 identical; projected=1 changed` |
| CONTRACT-DUP | `python3 -I .godot/tmp/7bl-plan/check-drills.py CONTRACT-DUP` | `CONTRACT-DUP: current=0 identical; projected=1 changed` |
| CONTRACT-BAD | `python3 -I .godot/tmp/7bl-plan/check-drills.py CONTRACT-BAD` | `CONTRACT-BAD: current=0 identical; projected=1 changed` |
| TIMEOUT-LATE-ENTRY | `python3 -I .godot/tmp/7bl-plan/check-drills.py TIMEOUT-LATE-ENTRY` | `TIMEOUT-LATE-ENTRY: current=1 changed` |
| APP-MARKER | `python3 -I .godot/tmp/7bl-plan/check-drills.py APP-MARKER` | `APP-MARKER: current=0 identical; projected=1 changed` |
| APP-GRID | `python3 -I .godot/tmp/7bl-plan/check-drills.py APP-GRID` | `APP-GRID: current=0 identical; projected=1 changed` |
| APP-RELEASE-LATE | `python3 -I .godot/tmp/7bl-plan/check-drills.py APP-RELEASE-LATE` | `APP-RELEASE-LATE: current=0 identical; projected=1 changed` |
| APP-EXPIRED | `python3 -I .godot/tmp/7bl-plan/check-drills.py APP-EXPIRED` | `APP-EXPIRED: current=0 identical; projected=1 changed` |
| APP-LATE1 | `python3 -I .godot/tmp/7bl-plan/check-drills.py APP-LATE1` | `APP-LATE1: current=1 changed` |
| APP-OVERRUN | `python3 -I .godot/tmp/7bl-plan/check-drills.py APP-OVERRUN` | `APP-OVERRUN: current=0 identical; projected=1 changed` |
| DR10 loaded | `python3 -I .godot/tmp/7bl-plan/check-drills.py "DR10 loaded"` | `DR10 loaded: current=1 changed` |
| DR11 loaded | `python3 -I .godot/tmp/7bl-plan/check-drills.py "DR11 loaded"` | `DR11 loaded: current=1+1 changed` |
| WDRANGE_ONLY | `python3 -I .godot/tmp/7bl-plan/check-drills.py WDRANGE_ONLY` | `WDRANGE_ONLY: current=0 identical; projected=1 changed` |

| Probe | Command from root | Observed output |
|---|---|---|
| Baseline source scope | `git --no-optional-locks diff --name-only 22986075 -- Makefile bridge/sim_bridge.gd ui/galaxy_map.gd tests/fixtures/fake_sim.py tests/test_sim_late_reply.gd; git --no-optional-locks diff --name-only 78c682dd a1de1bb9 -- Makefile bridge/sim_bridge.gd ui/galaxy_map.gd tests/fixtures/fake_sim.py tests/test_sim_late_reply.gd` | Candidate/base produced no source paths. Positive control listed Makefile, bridge, fixture and late-reply test. |
| Baseline focused gate | `PATH="$PWD/runtime/bin:$PATH" LATE_REPLY_FORCE_INCONCLUSIVE=0 TMPDIR="$PWD/.godot/tmp/7bl-plan/native" make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bl-plan/baseline.log LATE_REPLY_KEEP=.godot/tmp/7bl-plan/red` | rc 0 in 21 s wall time, `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (rc 0, no SCRIPT ERROR, 18 s of 600 s)`. |
| Baseline policy | `PATH="$PWD/runtime/bin:$PATH" make script-gate-lint uid-guard python-guard AILANG=runtime/bin/ailang` | rc 0, 298 invocations (180 gated, 118 baseline), 40 includes, 41 makefiles, 9 prerequisite pairs, 496 UIDs and 25 allowlisted. |
| Host load observation | `sysctl -n vm.loadavg; printf 'sysctl_rc=%s\n' "$?"; uptime` | `Operation not permitted`, rc 1, **UNINFORMATIVE UNDER SANDBOX** for native load qualification. Positive control `uptime` returned `9.30 13.30 16.54`. |
| Block syntax | `for s in .godot/tmp/7bl-plan/{drill,load,load-original,watchdog-controls}.sh; do bash -n "$s" && printf '%s bash -n rc=0\n' "$s"; done` | All four printed `bash -n rc=0`. |
| Load parser and paired protocol | `python3 -I .godot/tmp/7bl-plan/probe-load.py` | A 60,000 µs late dispatch with valid return gave rc 0, tolerated `1`. Malformed head records in Design corrections and wrong due, early/late dispatch, late return, bound/cap overflow and a stall attempt after valid gave rc 1. The residual parser recognized retained stream and application reds plus a synthetic pending stimulus overrun. It rejected missing bound, equality, expiry and an application at the old fence. Stubs gave 8/8 after low load or missing workers, 7/8 on qualified head red, an attempt ceiling of 16, rc 3 on nondiscrimination and both loaded drill attempts even when DR10 failed. |
| Existing watchdog and projected policy | `python3 -I .godot/tmp/7bl-plan/probe-watchdog.py` | Existing watchdog range edges rc 0, out-of-range and unmatched EOF rc 1, and 80,000 µs still red under 7bk. Projected watchdog passed all ten transcript controls including the relaxed pair. Duplicate, missing and malformed contract records stayed red with raw 12/0; the hidden marker yielded missing. Projected DR17 emitted both watchdog failures and retained raw 12/0. |
| Boundary helper | `godot --headless --path . --log-file "$PWD/.godot/tmp/7bl-plan/boundary-godot.log" --script .godot/tmp/7bl-plan/boundary-check.gd` | rc 0, `just_before=1300000 on_boundary=1350000`. The engine also logged a sandbox-denied macOS CA lookup, which did not prevent the integer probe. |
| Legacy fixture positive control | `printf '%s\n' '{"type":"input","intents":[]}' '{"type":"quit"}' \| python3 tests/fixtures/fake_sim.py slow_step .godot/tmp/7bl-plan/legacy-stimulus-child.ndjson 1100` | rc 0 with a tick-1 reply and no release input. The timed subprocess reported 1,289 ms. |
