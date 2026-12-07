# R1-7BK-LATE-REPLY-LOAD | Iteration 145 sprint

Make the O3 `late-reply-test` merge gate reliable under host contention while preserving its production deadlines and regression coverage. The approved [7bk design](m4-7bk-late-reply-load-robust.md#quorum-log) records the revision 2 fixes for both quorum objections. The planning baseline is `78c682dd` on `mission/stapledon-iter144` (draft PR #511), above O3 evidence head `eac6bf4b`. This sprint ends at the tested, snapshotted 7bk candidate. The existing O3 dev-build approval still governs landing.

| Order | Work | Estimated tracked LOC | Executor minutes |
|---|---|---:|---:|
| M1 | Derived poll bound, watchdog range, kept red log | 95 | 20 |
| M2 | Deterministic stall arm | 95 | 24 |
| M3 | Dying-child race and cleanup-cursor checks | 50 | 16 |
| | Total | 240 | 60 |

The estimates include the fixture and regression tests. All milestones are below the ~150 LOC flag. O3's four implementation slices added 717 lines and removed 28 across six files (`git diff --stat 74eb98cf..05ab94b4 -- Makefile bridge/sim_bridge.gd ui/galaxy_map.gd tests/test_sim_late_reply.gd tests/fixtures/fake_sim.py tests/test_sim_late_reply.gd.uid`). Its executor plan had 75 minutes. The comparable targeted gate took 16 s inside the sandbox here and 18 s on O3's native host. The last native bridge and pipeline checks took 91 s and 133 s. Budget roughly 30 s per ordinary late-reply run and up to 90 s inside the watchdog for a slow drill. Run the new milestone drills as implementation witnesses, and leave the complete native matrix to the controller and independent evaluator. At the session cap report the last completed snapshot and outstanding evidence.

The registry decision is `none` for each milestone. M1 uses the existing Godot clock, local Python watchdog and Make gate. M2 extends the existing pipe fixture and test subclass. M3 uses Godot process liveness and the existing bridge lifecycle. These are repository-specific harness changes with no package-like capability or `.ail` change. The existing headless test and fixture serve as executable examples. The only approved production edit is the behaviour-identical liveness seam. OQ1–OQ4 use their recorded defaults. There is no executor human-decision gate.

## Session and acceptance

Run in Bash from the repo root. Use the pinned runtime and the shared drill script below.

```bash
export PATH="$PWD/runtime/bin:$PATH"
mkdir -p .godot/tmp/7bk
W=.godot/tmp/7bk/drill.sh
```

All executor commands and the handoff use **no git write operations**. The executor runs focused tests and drills, and never starts CPU load workers. It leaves all JSON `passes` fields false for controller verification. Label sandbox-denied socket, process, or user-directory observations **UNINFORMATIVE UNDER SANDBOX** and record the failing operation, rc and log. Keep a setup or timing miss distinct from the specifically requested drill failure. A source or test failure with the required witness is a measured red.

The full late-reply gate for each milestone is `make late-reply-test AILANG=runtime/bin/ailang`. Require make rc 0 and the gate-ok line with the exact milestone count. Use a distinct `LATE_REPLY_LOG` for any evidence run that needs to be preserved. Run drills serially after any baseline gate completes, since they temporarily edit one source file and the fixture uses shared scratch. Use the wrapper's `bounded` function for executor commands when an outer cap is needed. A timeout is a separate outcome.

### Snapshots

After restoring all drills and verifying each milestone, snapshot cumulative **full file contents** with repo-relative paths. Use the three files for M1 and M2, and include the bridge for M3. The commands below run from the repo root with `k` set to the completed milestone number.

```bash
snapshot=".snap/M$k"
files=(Makefile tests/test_sim_late_reply.gd tests/fixtures/fake_sim.py)
if [[ "$k" == 3 ]]; then files+=(bridge/sim_bridge.gd); fi
for f in "${files[@]}"; do
    mkdir -p "$snapshot/$(dirname "$f")" &&
        cp -p "$f" "$snapshot/$f" &&
        cmp -s "$f" "$snapshot/$f" || exit 1
done
```

Keep snapshots out of the controller's commits. When running policy gates after an earlier snapshot exists, temporarily hold `.snap` in ignored scratch. The lint's all-Makefile scan would otherwise see `.snap/M1/Makefile` as a missing include. Run this exact policy gate block from the root (use it at M1 and M3 and in the native rerun).

```bash
(
    hold=$(mktemp -d .godot/tmp/7bk/snap-hold.XXXXXX) || exit 1
    trap 'rc=$?; if [[ -d "$hold/.snap" ]]; then mv "$hold/.snap" .snap || exit 1; fi; rmdir "$hold" || exit 1; exit "$rc"' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    if [[ -d .snap ]]; then mv .snap "$hold/.snap" || exit 1; fi
    make script-gate-lint uid-guard python-guard AILANG=runtime/bin/ailang
)
```

Expected rc 0 and these lines (the list of prerequisite pairs follows the indicated prefix).

```text
script-gate-lint: ok (298 --script invocations: 180 through $(SCRIPT_GATE), 118 on the baseline; 40 includes, all in mk/*.mk; 41 makefiles scanned)
script-gate-prereqs: ok (9 pairs hold in Makefile:
uid-guard: ok (496 .uid files)
python-guard: ok (25 allowlisted, 0 awaiting AILANG port)
```

## M1 | Derived poll bound, watchdog range, kept red log

**Files** `tests/test_sim_late_reply.gd`, `tests/fixtures/fake_sim.py`, `Makefile`.

1. Add `late_poll_stimulus` first and require the printed stimulus summary and the new watchdog begin field in the gate log. On O3 the positive control has nine arms, and both new lines are absent. Build the calibration around the existing `slow_step 1100` mode. Require 20 scheduled 50 ms pre-reply boundaries, each LATE and in flight, then one OK application (tick 1 and one `stepped`) by send + 1300 ms. Format an early boundary failure as `FAIL late_poll_stimulus: pending poll result=<r> elapsed_us=<t> bound_us=<b> late_us=<L>`. Exercise a no-sleep boundary as a no-sample control and check the floor/ceiling and nearest-rank Q90 with fixed inputs before relying on host measurements.
2. Make `_wait_until(at)` return that wait's nonnegative lateness. Append a run-wide sample only if it actually slept. At the five timed sites (`late_bound`, `late_timeout`, `late_map_boundary`, `late_tour_boundary`, `late_stream_no_newline`) and calibration, compute the bound before timing the poll from `min(50000, max(10000, 2 * max(local_late, q90)))`. Use L = 0 for calls with no preceding sleep and sort a copy for nearest-rank Q90. Log `bound_us` and `late_us` in timing FAILs. Emit one final stimulus line with sample count, Q90, max, and min/max of actually used bounds. M1 prints `force_inconclusive=0`.
3. Advance the direct `send` and `new_game` wake by `clampi(4 * q90, 100000, 500000)` from the send deadline. Preserve the existing direct-call send-age and wire checks. Extend partial and stream readiness waits to 2000 ms. For partial-normal only, allow one pending poll after confirmed final flush if that poll took at least `SimBridge.POLL_RETRY_US`. Require application at the next boundary and keep the split witness and zero completions.
4. Send `late_stream begin <i> <age_us> <bound_us>` to the watchdog. Its independent pre-expiry range is `10000 <= bound_us <= 50000`, with `0 <= elapsed <= bound_us` and result 0. Keep the 300 ms no-end timer and expired checks, print `bound_us` in result witnesses and raise both the suite deadline and its diagnostic to 90 s. Keep the Make gate's predicate and `--script` segment, and add red-log retention with a UTC timestamp, recipe PID, host load and HEAD. Quote paths and make the kept-path announcement conditional on successful copying and metadata append. Keep the existing Make failure rc and gate FAIL line. Report a copy/metadata error explicitly.
5. Run the focused M1 gates and drills, then snapshot M1. Use DR9 for the watchdog-kill witness and DR13 for the completed-run retention witness. DR13 at M1 yields the legacy `partial-stall result=-1 … completions=1 … error=step_timeout` line. The final D2 window diagnostic belongs to M2.

| Gate command | Expected |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bk/m1.log` | `script-gate: late-reply-test ok: sim-late-reply: 10 passed, 0 failures (rc 0, no SCRIPT ERROR, … s of 600 s)` |
| `grep -Fx 'ok late_poll_stimulus' .godot/tmp/7bk/m1.log` | `ok late_poll_stimulus` |
| `grep -E '^late-reply stimulus: samples=[0-9]+ q90_us=[0-9]+ max_us=[0-9]+ bound_min_us=[0-9]+ bound_max_us=[0-9]+ force_inconclusive=0$' .godot/tmp/7bk/m1.log` | Exactly one full stimulus line, with at least 20 samples and bounds in [10000, 50000]. |
| `grep -m 1 -E '^late_stream begin 1 [0-9]+ [0-9]+$' .godot/tmp/7bk/m1.log` | `late_stream begin 1 <age_us> <bound_us>` |
| Policy gate block above | The four rc-0 output lines above. |

M1 must turn DR10, DR11, DR12 (quiet regime) and DR17 red by their names below. Run DR9 and DR13 as specified above. The inherited DR1–DR4, DR7–DR9 matrix is rerun on M3 by the controller and evaluator. Use the 10-arm unmutated M1 gate as the green checkpoint. DR5's shared wrapper is the final 12-arm green control. M1 proves the D1 and retention portion of AC3, AC6, AC8 and AC10.

## M2 | Deterministic stall arm

**Files** `tests/test_sim_late_reply.gd`, `tests/fixtures/fake_sim.py`. Depends on M1's bound.

1. Keep the normal partial arm and move the stall branch to its own attempt loop. Write the verdict assertions and line formats first, including `completions == 1`, the unchanged 50 ms window envelope and elapsed ≤ 300000 µs through return. Use DR19 to witness an elapsed failure even though the window check passes. Add the DR18b paired control to witness a forced inconclusive attempt with the full tail readable and zero production reader entries, followed by a valid attempt. O3's attempt record and both control assertions are absent.
2. Reuse the fixture's exact 81921-byte wire line. For `big_reply DUMP MARKER gated`, flush 32768 bytes, create `MARKER.ready`, then wait for `MARKER.release` (about 200 µs poll and 10 s cap). Make the pre-release wait recognize quit or stdin EOF so a missing completion can still tear down. Write and flush the remaining 49153 bytes, including LF, then publish `MARKER` atomically via `MARKER.tmp` and `os.replace`. Handle `BrokenPipeError` on the reply writes and flushes and return to existing quit handling after success.
3. Arm `CountedBridge` after the heartbeat send with release/ready paths. Leave unarmed bootstrap calls on the existing delegation path. On the first armed completion, record its deadline, count and bytes already read, disarm, write release and poll every 100 µs up to `until - 32000`. Classify before any `super` call. For a ready, unforced attempt with at least 32000 µs remaining, time one `super(allowance, until)` with the original deadline. Otherwise return a default pending `SimBridge.ReplyPass`, record `super_entries=0 super_us=-1`, and let the existing failure path clean up. Set the test knob once using `clampi(OS.get_environment("LATE_REPLY_FORCE_INCONCLUSIVE").to_int(), 0, 6)`. A forced attempt is recorded as such only when it would have been valid.
4. Use a fresh bridge for each of at most six attempts, clearing the four marker paths per attempt. After part-A readiness, resume at send + 2500000 µs. Take the call's start and immediate post-return time, and compute the D1 bound from that wait. Every attempt prints D2's full record before checking the completion count, window range [50000, 50000 + bound], and elapsed cap, in that order. Check that the setup classification agrees with `super_entries`. Inconclusive attempts require FAIL with `step_timeout`, a dead saved child PID, no tick application and no production reader entry. Only these attempts retry. A valid attempt requires OK, tick 1 and exactly one `stepped`, the 81921-byte framed reply witness, empty error and idempotent subsequent OK. Stop at the first valid failure or success. Six inconclusive attempts emit `FAIL late_partial_reply: partial-stall no valid control in 6 attempts` with the setup records.
5. Run the focused gates and DR8, DR13, DR14, DR18, DR18b and DR19 using the shared wrapper. For the M2 forced-inconclusive positive, run the unmutated 10-arm gate below. The evaluator adds the final paired DR5 wrapper run at M3. Capture the detailed kept-log checks from the drill section, then snapshot M2.

| Gate command | Expected |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bk/m2.log` | `script-gate: late-reply-test ok: sim-late-reply: 10 passed, 0 failures (rc 0, no SCRIPT ERROR, … s of 600 s)` |
| `grep '^late_partial_reply stall attempt' .godot/tmp/7bk/m2.log` | The last stall line is exactly one `class=valid result=1 ready=1 forced=0 ... super_entries=1 ... window_us=<w> elapsed_us=<t>`; preceding lines, if any, are inconclusive. The suite prints `ok late_partial_reply`. |
| `LATE_REPLY_FORCE_INCONCLUSIVE=1 make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bk/m2-forced.log` | Same 10-arm gate-ok line. Require the exact forced attempt 1 prefix and the attempt 2 positive defined below on a quiet run, and the final stimulus line ends in `force_inconclusive=1`. |

M2 covers AC7 and the stall portion of AC2. A failed valid control is a failure even after any number of inconclusive attempts.

## M3 | Dying-child race and cleanup-cursor checks

**Files** `bridge/sim_bridge.gd`, `tests/fixtures/fake_sim.py`, `tests/test_sim_late_reply.gd`. The two witnesses are independent of M2. Sequence M3 after the M2 checkpoint.

1. Register both tests before `late_partial_reply`. For `late_child_exit_race`, add the `exit_on_release DUMP MARKER` fixture. It waits for the release with 1 ms polls and a 10 s cap, writes and flushes the normal tick-1 reply, writes the marker, and exits. In the subclass, arm the liveness override after the heartbeat send. On first invocation, record `fired=1`, publish release, and poll actual child liveness every 1 ms up to 2 s. A live child at the cap is a setup failure. Before adding the seam, capture the `fired=0` race-arm red with parser and fixture startup working.
2. Add the single overridable `_child_running() -> bool` seam and use it in the empty-chunk condition. Its body returns `OS.is_process_running(_pid)`. Check the first drain did not fail and fired exactly once. Within three further 50 ms boundaries require OK, tick 1, one `stepped`, empty error and the saved child's exit. Run DR15 to remove only the re-read and witness `child_eof` with `fired=1 tick=0`.
3. For `late_cleanup_cursor`, prepare the newline-free fixture and take two pre-expiry boundaries. Require `_line_scan_at >= 4096` and `_line_bytes.size() >= _line_scan_at`, then call `_fail("step_timeout")`. Capture cursor, bytes and bridge/child teardown state before restart. Require cursor 0, bytes empty, `_pid == -1`, and the saved PID dead. Reuse the same object with default fixture mode and `record_path = ""`. Start, `new_game(7)`, send one heartbeat and require tick 1 within 1 s. Preserve the cleanup observation across the restart and print both results on failure. Run DR16 to verify a stale cursor fails independently of the restart. Stop each child and clear markers.
4. Run the gates below and DR15/DR16, then the DR5 final green control. Snapshot M3. Check AC9 against the source baseline, including the three existing test/harness/recipe paths and the one bridge seam.

| Gate command | Expected |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bk/m3.log` | `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (rc 0, no SCRIPT ERROR, … s of 600 s)` |
| `grep -E '^ok late_(child_exit_race|cleanup_cursor)$' .godot/tmp/7bk/m3.log` | `ok late_child_exit_race` then `ok late_cleanup_cursor`. |
| `make sim-bridge sim-pipeline-test AILANG=runtime/bin/ailang` | `script-gate: sim-bridge ok: sim bridge: 110 passed, 0 failures (…)` and `script-gate: sim-pipeline-test ok: sim-pipeline: 8 passed, 0 failures (…)`. |
| Policy gate block above | The four rc-0 output lines above. |
| `git diff --name-only 78c682dd -- Makefile bridge/ tests/ sim/ shaders/ physics/` | Exactly `Makefile`, `bridge/sim_bridge.gd`, `tests/fixtures/fake_sim.py`, `tests/test_sim_late_reply.gd`. Also inspect `git status --short --untracked-files=all` for out-of-scope edits, including other directories. |
| `git diff --numstat 78c682dd -- bridge/sim_bridge.gd` and `git diff 78c682dd -- bridge/sim_bridge.gd \| grep -Ec '^[-+].*(_child_running\|OS\.is_process_running\(_pid\))'` | Bridge numstat at most 6 added / exactly 1 deleted, grep `4`, and inspect the diff for exactly the seam. |

M3 proves AC4, AC5, AC9 and AC11, and reaches the final count required by AC1–AC3.

## Shared drill wrapper

Save the following as `.godot/tmp/7bk/drill.sh` (ignored). The executor and independent evaluator use this same wrapper. It combines O3's `bounded()` and drill body, uses a 12-arm green check, and forwards the forced green control's attempt evidence before deleting the private run log. Each drill prints its gate log and named failures. The EXIT trap restores and compares the mutated file. Validate rc **and** the witness, including the final `drill: red as expected (make rc 2)` line for a red and its green counterpart for a green. A missing witness, parse error or gate timeout is an invalid drill.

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
mkdir -p "$ROOT/.godot/tmp/7bk" || exit 1
T=$(mktemp -d "$ROOT/.godot/tmp/7bk/drill.XXXXXX") || exit 1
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

### Drill commands and witnesses

Run each command from the repo root with `W` set above. Each red requires wrapper rc 2, exactly one gate FAIL and the named detail below. DR5 and the paired DR18b control require wrapper rc 0 and exactly one 12-arm gate-ok line. DR6 requires wrapper rc 3 and `drill: mutation changed nothing` before make. Patterns below are prefixes or EREs for variable fields. Run DR12, DR8 and DR13–DR14/DR18–DR19 (including DR18b) at native 1-min load < 8 for the quiet-control claims. For DR12 additionally require the run's `bound_max_us < 30000`. If the ambient load or required setup class misses, record that attempt as inconclusive, keep its evidence and continue with unrelated checks. The controller completes the native quiet witnesses. A failed valid control remains red regardless of load.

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
| DR10 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, deadline_us)/m' late_poll_stimulus late_timeout` | `FAIL late_poll_stimulus:` and `FAIL late_timeout: pending poll result=0 elapsed_us=[12][0-9]{6}`, with bound and lateness appended. |
| DR11 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const POLL_RETRY_US := 2000$/const POLL_RETRY_US := 100000/m; s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, poll_until)/m' late_poll_stimulus late_timeout` | `FAIL late_poll_stimulus:` and `FAIL late_timeout: pending poll result=0 elapsed_us=[1-9][0-9]{5}`, with bound and lateness appended. |
| DR12 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t\t)late_skips \+= 1$/${1}OS.delay_usec(30000)\n${1}late_skips += 1/m' late_poll_stimulus` | `FAIL late_poll_stimulus:` with elapsed at least 30000 µs and below-slot bound smaller than the elapsed time. |
| DR13 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const REPLY_COMPLETION_US := 50000$/const REPLY_COMPLETION_US := 0/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 window_us=[0-9]+`, below 50000 µs (M2+). M1 uses the legacy stall failure described above. |
| DR14 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^const REPLY_COMPLETION_US := 50000$/const REPLY_COMPLETION_US := 2000000/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 window_us=2[0-9]{6}`. |
| DR15 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\tif chunk\.is_empty\(\) and not _child_running\(\):\n\t\t\t# The child may have flushed and exited after the empty read\.\n)\t\t\tchunk = _pipe\.get_buffer\(size\)\n/$1/m' late_child_exit_race` | `FAIL late_child_exit_race: result=-1 error=child_eof fired=1 tick=0`. |
| DR16 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t_line_bytes\.clear\(\)\n)\t_line_scan_at = 0\n/$1/m' late_cleanup_cursor` | `FAIL late_cleanup_cursor: after cleanup cursor=<n> bytes=0` with cursor ≥ 4096 and restart result in the detail. |
| DR17 | `bash "$W" "$PWD" tests/test_sim_late_reply.gd red 's/^const POLL_FLOOR_US := 10000$/const POLL_FLOOR_US := 2000000/m; s/^const POLL_CEILING_US := 50000$/const POLL_CEILING_US := 2000000/m' late_stream_no_newline` | `FAIL late_stream_no_newline: drain_tick watchdog call 1` with `bound_us=2000000`. Require Godot's internal 10-arm (M1) or 12-arm (M3) zero-failure summary in the raw log. |
| DR18 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(const REPLY_COMPLETION_US := 50000\n)/${1}static var dr18_skipped := false\n/m; s/^(\t\t\tif end >= 0:\n)(\t\t\t\tr\.status = _parse_reply_line\(end\)\n)/${1}\t\t\t\tif wait_on_empty and end >= 65536 and not dr18_skipped:\n\t\t\t\t\tdr18_skipped = true\n\t\t\t\t\tOS.delay_usec(maxi(0, until - Time.get_ticks_usec()))\n\t\t\t\t\treturn r\n${2}/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 valid control result=-1 error=step_timeout`. The log has exactly one attempt line. |
| DR18b | `LATE_REPLY_FORCE_INCONCLUSIVE=1 bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(const REPLY_COMPLETION_US := 50000\n)/${1}static var dr18_skipped := false\n/m; s/^(\t\t\tif end >= 0:\n)(\t\t\t\tr\.status = _parse_reply_line\(end\)\n)/${1}\t\t\t\tif wait_on_empty and end >= 65536 and not dr18_skipped:\n\t\t\t\t\tdr18_skipped = true\n\t\t\t\t\tOS.delay_usec(maxi(0, until - Time.get_ticks_usec()))\n\t\t\t\t\treturn r\n${2}/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 2 valid control result=-1 error=step_timeout`. Require the two ordered attempt witnesses below. |
| DR19 | `bash "$W" "$PWD" bridge/sim_bridge.gd red 's/^(\t\t\tr = complete_reply\(POLL_PASS_BYTES, t0 \+ REPLY_COMPLETION_US\)\n)/${1}\t\t\tif r.status == REPLY_READY:\n\t\t\t\tOS.delay_usec(2000000)\n/m' late_partial_reply` | `FAIL late_partial_reply: partial-stall attempt 1 elapsed_us=2[0-9]{6} window_us=[0-9]+`. The window FAIL count is 0. |
| DR18b positive | `LATE_REPLY_FORCE_INCONCLUSIVE=1 bash "$W" "$PWD" bridge/sim_bridge.gd green 's/^## O3 \(row 7av, D-172 C\):/## O3 (row 7av, D-172 C, drill):/m'` | One 12-arm gate-ok line, two attempt lines as below, `force_inconclusive=1`. |

For retained-log assertions, set `export LATE_REPLY_KEEP=$(mktemp -d .godot/tmp/7bk/kept.XXXXXX)` before a drill and capture its stdout and rc separately. Require one `^late-reply-test: red log kept at ` line. Set `f=$(sed -n 's/^late-reply-test: red log kept at //p' < "$out")`, then require `test -s "$f"`. Use the printed path for the checks below. Keep all artifacts for evaluation. For independent runs use a fresh directory, or `unset LATE_REPLY_KEEP` to restore the default.

| Check | Command after the drill | Expected |
|---|---|---|
| AC8 red then green | On a fresh keep dir, run DR13 with stdout and stderr to `"$out"`. Run `find "$LATE_REPLY_KEEP" -type f -name '*.log' \| wc -l`, `grep -c '^FAIL late_partial_reply:' "$f"`, and `grep -Ec '^late-reply-red: load=.+ head=[0-9a-f]+$' "$f"`. Then run `make late-reply-test AILANG=runtime/bin/ailang` and recount. | Red rc 2 and preserved named FAIL, one metadata line and file count 1. The green gate is rc 0 with the stage's counted summary, with file count still 1. |
| DR9 | `grep -F 'FAIL late_stream_no_newline: drain_tick watchdog call 1 had no end after 300 ms' "$f"` | Independent no-end witness. |
| DR12 | `grep '^late-reply stimulus:' "$f"` | `bound_max_us` < 30000. |
| DR17 | `grep -E '^FAIL late_stream_no_newline: drain_tick watchdog call 1 .*bound_us=2000000' "$f"; grep -E '^sim-late-reply: (10\|12) passed, 0 failures$' "$f"` | Watchdog verdict plus internally green Godot summary at the correct milestone. |
| DR18 | `grep '^late_partial_reply stall attempt' "$f"` | One line, attempt 1 `class=valid result=-1 ready=1 forced=0 ... super_entries=1`, no later attempt. |
| DR18b and green control | `grep '^late_partial_reply stall attempt' "$f"` for red or `grep '^late_partial_reply stall attempt' "$out"` for the wrapper's green. For the M2 unmutated control use `.godot/tmp/7bk/m2-forced.log`. | Exactly two lines. First matches `^late_partial_reply stall attempt 1 class=inconclusive result=-1 ready=1 forced=1 .* super_entries=0 super_us=-1 `. Second matches `^late_partial_reply stall attempt 2 class=valid result=-1 ready=1 forced=0 .* super_entries=1 ` (red), or use `result=1` (green). |
| DR19 | `awk '/^FAIL late_partial_reply: partial-stall attempt [0-9]+ window_us=/{n++} END{print n+0}' "$f"` | `0`, only after the wrapper's positive elapsed FAIL witness. |

## Controller commands and evaluator handoff

The controller executes these outside the executor sandbox. It reruns every gate and the full drill matrix, verifies acceptance, sets milestone progress and owns all commits. A different model independently evaluates the retained evidence and exercises the shared wrapper. Capture exact revision, starting load, elapsed time, rc, gate output, and raw logs. Start with a positive control before mutating and finish with one on restored files.

- For the native checkpoint rerun, use the contents of `.snap/M1`, then `.snap/M2`, then `.snap/M3` in the controller's review workspace. Run each milestone's gate table and assigned drills at its stage and the policy block with snapshots held in scratch. Record the 10/10/12 arm progression, including the M2 forced control. On the final tree run all DR1–DR19, including DR18b and its paired green, plus the retained-log and file-scope checks.
- For final AC1 run the following Bash block on the native host at normal ambient load. The log paths retain each result separately.

```bash
for r in 1 2 3; do
    out=".godot/tmp/7bk/ac1-$r.out"
    if ! make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=".godot/tmp/7bk/ac1-$r.log" > "$out" 2>&1; then
        cat "$out"
        exit 1
    fi
    grep '^script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (' "$out" || exit 1
done
```

- For AC2, the controller alone creates and runs `bash .godot/tmp/7bk-load/load.sh` from the root, using the code below. Require four distinct valid runs at 1-min load ≥ 10.00. Preserve the transcript and run directory, including any red or below-threshold result. If foreground execution requires backgrounding, redirect to a log, set a 20-minute overall poll bound, and collect/verify its rc and the final `workers_left=0`. On expiry signal the script and confirm worker cleanup.
- Run `make ci-fast AILANG=runtime/bin/ailang` for AC12 with rc 0 and preserve strict VM, parity, replay and crew-parity evidence. O3's native predecessor took 878 s. This and the load run are controller-only.
- Apply OQ2 only after reading an AC2 failure's preserved log. The controller may authorize one retune for a D1 host-timing witness or exhausted inconclusive setups, within K ≤ 3, attempts ≤ 8 and MIN_BUDGET_US 32000–40000. Record the revision and repeat AC2 and DR10–DR19 including DR18b. A failed valid control and the other contract reds remain defects. Landing owns the changelog and separate O3 review-build approval.

Controller-only AC2 script, `.godot/tmp/7bk-load/load.sh`. Plan verification uses syntax or synthetic data only.

```bash
#!/usr/bin/env bash
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
export PATH="$PWD/runtime/bin:$PATH"
mkdir -p .godot/tmp/7bk-load || exit 1
D=$(mktemp -d .godot/tmp/7bk-load/run.XXXXXX) || exit 1
pids=()
left=0
cleanup() {
    local p
    if (( ${#pids[@]} > 0 )); then
        kill "${pids[@]}" 2>/dev/null || :
        for p in "${pids[@]}"; do wait "$p" 2>/dev/null || :; done
        left=0
        for p in "${pids[@]}"; do
            if kill -0 "$p" 2>/dev/null; then left=$((left + 1)); fi
        done
        pids=()
    fi
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
load_at_least_ten() {
    awk '{ good = ($1 == "{" && $2 + 0 >= 10) } END { exit !good }' <<< "$1"
}
printf 'evidence_dir=%s\n' "$D"
for ((i = 0; i < 16; i++)); do
    yes > /dev/null &
    pids+=("$!")
done
printf '%s\n' "${pids[@]}" > "$D/pids" || exit 1
t0=$SECONDS
while (( SECONDS - t0 < 180 )); do
    load=$(sysctl -n vm.loadavg) || exit 1
    if load_at_least_ten "$load"; then break; fi
    sleep 2
done
ok=0
for r in 1 2 3 4; do
    load=$(sysctl -n vm.loadavg) || exit 1
    printf 'run %s load %s\n' "$r" "$load"
    out="$D/make-$r.txt"
    log="$D/run-$r.log"
    make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG="$log" > "$out" 2>&1
    rc=$?
    printf 'run %s rc=%s\n' "$r" "$rc"
    grep -E '^script-gate: late-reply-test|^late-reply-test: red log kept' "$out"
    grep -E '^late-reply stimulus:|^late_partial_reply stall attempt' "$log"
    if [[ "$rc" == 0 ]] && load_at_least_ten "$load" &&
        [[ "$(grep -c '^script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (' "$out")" == 1 ]] &&
        awk '
            /^late-reply stimulus:/ { stimuli++; if ($NF == "force_inconclusive=0") normal++ }
            /^late_partial_reply stall attempt / {
                last = $6
                if ($5 == "class=valid" && $6 == "result=1") valid++
                else if ($5 != "class=inconclusive" || valid) bad++
            }
            END { exit !(stimuli == 1 && normal == 1 && valid == 1 && last == "result=1" && !bad) }
        ' "$log"; then
        ok=$((ok + 1))
    fi
done
cleanup
printf 'counted=%s/4\n' "$ok"
printf 'workers_left=%s\n' "$left"
[[ "$ok" == 4 && "$left" == 0 ]]
```

Expected AC2 output includes four `run <r> load { <L> …` lines with L ≥ 10, four `run <r> rc=0` lines, four 12-arm gate-ok lines, four normal stimulus lines, the valid-last attempt witness for each run, `counted=4/4`, `workers_left=0` as the last line, and rc 0.

## Design corrections

These instructions supersede the corresponding lines of the approved design for execution.

| Design issue | Sprint correction and evidence |
|---|---|
| AC1's `make … \| grep '^script-gate: late-reply-test'` accepts FAIL text and can mask make rc 2. | Capture each make rc before filtering and require the exact 12-arm ok line. The injected red control printed three FAIL lines and the original loop returned 0. The rc-first check caught the red immediately. |
| AC2's load script exits on the worker count alone, and explicit cleanup plus the EXIT trap signals the same PIDs twice. | Count four separately validated passes, require each run's load and evidence, and empty the saved PID array after the kill and reap. A synthetic `run 1 rc=1` with `workers_left=0` returned 0 under the original terminal predicate. The revised record predicate accepts the ordered positive and rejects a leaked knob or an attempt after the valid one. |
| The final 12-arm checks are listed under M1, and the design's progress path points to the O3 JSON. | The baseline has 9 `ok` lines. M1 adds 1, M2 changes an existing arm, and M3 adds 2, yielding 10/10/12. Run DR5 with the fixed 12-arm wrapper at M3. Use unmutated 10-arm stage controls for M1/M2, including M2's forced positive. Keep iteration 145 progress in `.ailang/state/sprints/sprint_R1-7BK-LATE-REPLY-LOAD.json`. |
| DR15 and DR17's literal anchors belong to future code, and DR11/DR17/DR18 include two substitutions. | Preserve the expressions. Make their exact anchors part of M3 and M1 respectively, using the text below. Require one match per clause. The scratch probes showed 0 today for the future anchors, with one each after projection, and 1 + 1 for the applicable compound expressions. DR6 is the intentional unchanged-file control. |
| The valid stall reply is described as `last_line` containing 81 921 bytes with LF, but the bridge saves decoded JSON without LF. | Require `b.last_line.to_utf8_buffer().size() + 1 == 81921`, with the fixture writing LF and success proving it was framed. The parser takes `slice(0, end).get_string_from_utf8().strip_edges()` at bridge line 686 and assigns `last_line = line` at 695. The current arm already uses the framed-byte calculation at test line 370. |
| D2 says the override always writes release. DR8 bypasses the override entirely, leaving the fixture waiting when cleanup writes quit. | Make the fixture's gated wait responsive to quit/EOF even before release. At bridge lines 400–401 the mutation makes the only expired-branch completion call unreachable. At 912–919 cleanup writes quit, closes the pipe and waits for the child. Require the named completions FAIL and clean teardown. |
| D1 describes a strict 50 ms boundary while its specified test and watchdog checks are inclusive. Its inventory also groups the pre-expiry blocking direct calls with the expired drain's 300 ms cap. | Preserve the explicit inclusive comparisons, so polls **above** 50 ms are always red, along with DR10/DR11. Apply the 300 ms entry cap to expired drain checks and every D2 stall attempt. The direct `send`/`new_game` tests assert entry < 2000 ms and final age in [2000, 2500] ms in current lines 165–180. Waking up to 500 ms early can legitimately put those blocking calls past 300 ms from entry. |
| D3 announces that copying worked even if it failed, and a process killed mid-suite cannot log later evidence. AC7/AC8 use the newest file by mtime. | Announce a kept path only after the copy and metadata succeed. Use a fresh keep dir and read the path from the same drill's stdout. Retain every emitted line. With an unusable keep path, the scratch recipe returned rc 2 and printed only the keep-error notice. The baseline raw log's first stream begin is near the start and the stimulus is scheduled at suite end, while watchdog lines 84–86 return immediately on no end. DR9 cannot require later records. |
| AC9 uses the pre-design head and describes a +4/−1 seam. | Use `78c682dd` for the code file set and inspect status for out-of-scope changes. `git diff --name-only eac6bf4b...HEAD` already prints the approved design at planner start. The projected seam yielded +6/−1 physical lines and exactly four changed expression lines. Keep the two documentation comments, one method and one replaced call site. |
| This mission requires cumulative snapshots with a literal `Makefile`; the lint scans untracked Makefiles. | Hold `.snap` temporarily under ignored scratch during policy gates and restore it on exit. `git check-ignore .snap/M1/Makefile` returned 1 while the scratch positive control returned 0. `tools/script_gate_lint.sh:81` enumerates untracked Makefiles. |

For D3 keep the existing gate command and append the following continuation. `LATE_REPLY_KEEP ?= $(SCRATCH)/late-reply-red` goes next to `LATE_REPLY_LOG`.

```make
	  || { k="$(LATE_REPLY_KEEP)/late-reply-$$(date -u +%Y%m%dT%H%M%SZ)-$$$$.log"; \
	       load=$$(sysctl -n vm.loadavg 2>/dev/null || { test -r /proc/loadavg && cut -d' ' -f1-3 /proc/loadavg; } || LC_ALL=C uptime | sed -nE 's/^.*load averages?:[[:space:]]*(.*)$$/\1/p'); \
	       head=$$(git rev-parse --short HEAD); \
	       if mkdir -p "$(LATE_REPLY_KEEP)" && cp "$(LATE_REPLY_LOG)" "$$k" && \
	          printf 'late-reply-red: load=%s head=%s\n' "$${load:-unavailable}" "$$head" >> "$$k"; then \
	           echo "late-reply-test: red log kept at $$k"; \
	       else echo "late-reply-test: failed to keep red log at $$k" >&2; fi; exit 1; }
```

The watchdog deadline and the 600 s gate ceiling remain separate. The host-load direct sysctl read is **UNINFORMATIVE UNDER SANDBOX** here (`Operation not permitted`). `uptime` returned a load report, which provides the red-log metadata fallback on this Darwin host. AC2 uses the native Studio sysctl read.

## Plan verification

All substitutions ran against fresh copies under `.godot/tmp/7bk-plan/` at `78c682dd`. The scratch probe extracts each exact expression from the two input tables, runs `perl -0pi -e "$expr" "$copy"`, repeats each clause while printing its substitution count, then repeats with the `g` modifier to check anchor uniqueness. It verifies all three outputs are byte-identical and compares against the original. The table shows `substitutions / global / changed`; + separates clauses. The post-milestone projections are scratch text controls, so they establish applicability only. No full mutation gate was run during planning.

| Command from repo root | Observed output |
|---|---|
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR1` | `1 / 1 / yes`, bridge skip branch. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR2` | `1 / 1 / yes`, bridge LATE return. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR3` | `1 / 1 / yes`, bridge step deadline constant. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR4` | `1 / 1 / yes`, GalaxyMap LATE branch. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR5` | `1 / 1 / yes`, bridge O3 comment. Positive control for DR6 on the same file. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR6` | `0 / 0 / no`, intentional absent token. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR7` | `1 / 1 / yes`, blocking drain deadline. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR8` | `1 / 1 / yes`, expired completion condition. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR9` | `1 / 1 / yes`, drain poll invocation. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR10` | `1 / 1 / yes`, drain poll invocation. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR11` | `1+1 / 1+1 / yes`, poll retry constant and drain invocation. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR12` | `1 / 1 / yes`, skip counter. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR13` | `1 / 1 / yes`, collapsed completion constant. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR14` | `1 / 1 / yes`, expanded completion constant. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR15 DR15-current-control DR15-post` | Current `0 / 0 / no`; the original `OS.is_process_running(_pid)` anchor control `1 / 1 / yes`; projected M3 condition `1 / 1 / yes`. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR16` | `1 / 1 / yes`, cleanup reset only. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR17 DR17-current-control DR17-post` | Current `0+0 / 0+0 / no`; existing `SLOT_US` constant control `1 / 1 / yes`; projected M1 constants `1+1 / 1+1 / yes`. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR18` | `1+1 / 1+1 / yes`, completion constant and LF parse branch. |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR18b` | `1+1 / 1+1 / yes`, identical edits to DR18 (environment changes only at runtime). |
| `python3 -I .godot/tmp/7bk-plan/check-drills.py DR19` | `1 / 1 / yes`, expired completion call. |
| `PATH="$PWD/runtime/bin:$PATH" make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bk-plan/baseline.log` | rc 0, `script-gate: late-reply-test ok: sim-late-reply: 9 passed, 0 failures (rc 0, no SCRIPT ERROR, 16 s of 600 s)`. Import reported denied editor-settings write, unrelated to the counted gate. |
| `awk '/^late-reply stimulus:/{s++} /^late_partial_reply stall attempt/{a++} /^late_stream begin 1 /{print; b=NF} END{printf "stimulus=%d attempts=%d first_begin_fields=%d\n",s,a,b}' .godot/tmp/7bk-plan/baseline.log` | `late_stream begin 1 50954` positive marker, then `stimulus=0 attempts=0 first_begin_fields=4`. Also `grep -c '^ok ' .godot/tmp/7bk-plan/baseline.log` → `9`. |
| `SCRIPT_GATE_BASELINE_ROWS=118 sh tools/script_gate_lint.sh`; `bash tools/uid_guard.sh`; `sh tools/python_guard.sh`; `sh tools/script_gate_prereqs.sh Makefile <the 9 pairs from make -n script-gate-lint>` | The four baseline policy lines listed above, all rc 0. |
| `git diff --no-index --numstat bridge/sim_bridge.gd .godot/tmp/7bk-plan/projected-seam.gd`; `git diff --no-index bridge/sim_bridge.gd .godot/tmp/7bk-plan/projected-seam.gd \| rg -c '^[-+].*(_child_running\|OS\.is_process_running\(_pid\))'` | `6 1` and `4` respectively. |
| `bash -n .godot/tmp/7bk-plan/drill-preview.sh`; `bash -n .godot/tmp/7bk-plan/load-preview.sh`; `bash .godot/tmp/7bk-plan/drill-preview.sh "$PWD/.godot/tmp/7bk-plan/wrapper-root" bridge.gd green 's/NO_SUCH_TEXT/x/'` | Both Bash syntax checks rc 0. Wrapper printed `drill: mutation changed nothing` and returned 3. `cmp -s bridge/sim_bridge.gd .godot/tmp/7bk-plan/wrapper-root/bridge.gd` returned 0. |
| `awk -f .godot/tmp/7bk-plan/load-record.awk .godot/tmp/7bk-plan/load-record.good`; same check with `force_inconclusive=1` or with an inconclusive attempt appended after the valid one | Ordered positive rc 0. Leaked knob and post-valid attempt rc 1 each. Synthetic transcripts only. |
| `make -f .godot/tmp/7bk-plan/retention.mk late-reply-test`; rerun with `DRILL_RC=0`, then with `LATE_REPLY_KEEP=.godot/tmp/7bk-plan/retention.out` pointing to an existing file | Synthetic red rc 2 kept one log with `load=14.61 13.51 14.73 head=78c682dd`. Green rc 0 kept the count at 1. Storage-error control rc 2 and `late-reply-test: failed to keep red log at ...`. |
| `sysctl -n vm.loadavg`; `uptime` | Direct read **UNINFORMATIVE UNDER SANDBOX** (permission denied). Uptime positive control printed `load averages: 16.10 16.87 16.10` after the baseline. This was ambient host load with no workers started. |

DR15 must match exactly the following three post-M3 lines. The first line has two leading tabs and the other two have three.

```gdscript
		if chunk.is_empty() and not _child_running():
			# The child may have flushed and exited after the empty read.
			chunk = _pipe.get_buffer(size)
```

DR17 must match these exact post-M1 constant declarations, each at column one.

```gdscript
const POLL_FLOOR_US := 10000
const POLL_CEILING_US := 50000
```
