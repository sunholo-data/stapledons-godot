# Rows 7ba+7ay(b): the gate supervisor reaps its test on TERM, and a failed sim start fails fast (D-176, answer A)

**Status:** Implemented (mission iteration 138, 2026-12-02): PR #505, merge `0e80ae00`; fast tier green on the PR head `3d6fe3b8`; judge Sonnet 5.5 88 PASS (`.ailang/state/evaluations/eval_R1-7BA-7AYB-REAP-FASTFAIL_round_1_sonnet.json`). Revision 2, after quorum rounds 1 and 2 (§Quorum log). Designed at `baa6d803`; every design premise was measured (in scratch copies under `/tmp/stap-i138-designer/`) or logged against a file:line cite (verification log). No tracked file other than this note was changed.
**Release:** r1. **Milestone:** none (nightly test tooling; charter rows 7ba and 7ay (b), ruled as **one test/tooling row**).
**Priority:** P1. When the nightly bound fires, the gated Godot test keeps running (pid 84274 ran for more than a day, row 7ba). A failed sim start turns a 5 s FAIL into a 600 s gate timeout, and on `d2b2d125` that pushed the night past its bound (row 7ay).
**Implements:** ledger [D-176](../../stapledon-mission.md) answer **A**, verbatim: *"build both small headless nightly fixes (rows 7ba supervisor process-group reap and 7ay b stop reading sim world after failed start) next fire ahead of D-168 B, as one test/tooling row (fast tier, independent judge, D-166 C applies)."* (Mark, attended 2026-12-01). Charter rows [7ba](../../stapledon-mission.md) and [7ay](../../stapledon-mission.md) (b).
**Depends on:** row 7x's `tools/script_gate.sh` supervisor and `tools/test_script_gate.sh` drills, and `tools/rig_check.sh`'s `bounded()` (D-177 A, 9,000 s). All are on main. No sim, package, physics, scene or player-visible change. Under D-166 C a same-vendor, different-model judge suffices if the cross-vendor judge returns no verdict.
**Estimated LOC:** about 47 lines in five files, counted against the scratch diffs (V7, V14, V18), plus a CHANGELOG entry at landing:
- `tools/script_gate.sh`: line 28 changed (the supervisor, 1,030 characters of Perl) and about 2 header-comment lines (9–12).
- `mk/script-gates.mk`: line 24 changed (`SG_SUP`, the same text with `$$`) and 1 comment line (22–23).
- `tools/test_script_gate.sh`: +30 lines after line 60 (`stub-outer-term` with its ready-marker control and retry, `sg-sup-parity` and `stub-term-unblocked`; §M1.5–M1.6; the rev2 scratch file is 30 lines longer than main's, V37).
- `tests/test_ship_star_identification.gd`: −2/+8 (a `_finish()` helper, a guard after line 82, and line 210 calls `_finish()`).
- `Makefile`: +4 after line 1283 (`ship-star-identification-failstart`, wired into `ship-demo-ci`).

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
| **Net** | | **0** | **Go.** Mark ruled this nightly test hygiene directly (D-176 A), and no pillar scores negative. D-88 A applies: test hygiene goes ahead at a net score of 0. |

## Problem

1. **The supervisor dies without passing on the stop signal (7ba).** `tools/script_gate.sh:28` forks the test into its own process group (`setpgrp(0, 0)`) and installs no signal handler (V3). `rig_check.sh`'s `bounded()` (lines 33–39; lines 31–32 are its comment, V4) TERMs make's process group at the bound, sleeps 2 s, then KILLs that group. The supervisor and `script_gate.sh`'s `sh` are both in make's group, so both die on the TERM. The test is in its own group, so it is never signalled, and its own deadline died with the supervisor. Reproduced in scratch: the drill below, run under main's supervisor, leaves the gated `sleep` running after `bounded` returns 124 (V6, V23). `mk/script-gates.mk:24`'s `SG_SUP` is byte-identical after `$$` unescaping (V3), so the self-tests' outer deadline leaks in the same way. That matters for `script-gate-drill`, which runs real Godot under it.
2. **A failed sim start becomes a 600 s hang (7ay b).** `tests/test_ship_star_identification.gd:82` records the failed `start()`/`new_game(17)` check. Line 84 then reads `planet_sim.world.system`, and `world` is `{}`. Measured with `AILANG_BIN=/usr/bin/false`: `ERROR: actual body fields available…` at :82, then `SCRIPT ERROR: Invalid access to property or key 'system'` at :84. `_run` stops before `quit()`, and the gate times out at its full budget (rc 142, V13 and V31 at 60 s, V19 at 120 s; the real gate is 600 s, `Makefile:1278`).

## Goals and non-goals

**Goals.** G1: a TERM, INT or HUP to the supervisor, **at any point after it starts**, stops the test's whole group (TERM, then KILL after a grace) **before** `bounded()`'s KILL arrives 2 s later, and the supervisor exits once, with 128+signo. G2: `SG_SUP` gets the same text, and a parity check keeps the two copies identical. G3: a failed sim start in the star-identification test ends in seconds with a counted FAIL, rc 1, no SCRIPT ERROR and no leftover sim. G4: each fix has a drill that fails on `baa6d803` and passes after the change (test-first).

**Non-goals.** Finding why the sim start fails (7ay a). The overnight stall (7bc). The `rig_nightly` schedule and the eval window (D-178). Children that call `setsid`/`setpgrp` themselves: that is parked row 7ad's larger runner (`m4-7ad-bounded-script-supervisor.md`), and the script-gate header still states the limit. No changes to `rig_check.sh`, `rig_nightly.sh` or launchd. No sim, physics, package, scene or player-visible change. No Python.

**Other tests with the same start/new_game pattern are out of scope.** `start() and X.new_game(` appears at 38 sites in 21 test files (V30). Whether each later reads `world` unguarded is not measured. D-176 A names only `test_ship_star_identification.gd:84`, the one test measured to turn a failed start into a hang that cut a night (`d2b2d125`). The `_finish()` + early-return guard is the pattern to copy if more are found.
**Follow-up (not this row):** a separate charter row to sweep those 37 other sites for unguarded `world` reads after a failed start, each fix with the same `AILANG_BIN=/usr/bin/false` drill.
**Follow-up (not this row; D-176 A did not ask for it):** a 7ba follow-up row for a post-night orphan sweep, for example `pgrep -x godot` after `rig/full` ends, failing the night on a survivor. Today the only `pgrep` in `rig_nightly.sh`/`rig_check.sh` is the overlap guard at `rig_nightly.sh:67` (V36). The "morning check" in row 7ba's tags is the mission loop's manual per-iteration inspection.

## Design, by sub-milestone

### M1 (7ba): the supervisor traps TERM/INT/HUP and reaps its child's group

1. **Supervisor text** (`script_gate.sh:28`, which `script_gate.sh` passes `"$limit" env "$@"`; `SG_SUP` is the same text with every `$` doubled). This is the exact text run in V6–V11 and V23–V29:

       use POSIX qw(:sys_wait_h :signal_h); use Time::HiRes (); my $secs = shift; my ($pid, $busy); sub reap { $busy = 1; my $g = Time::HiRes::time() + shift; kill "TERM", -$pid; while (Time::HiRes::time() < $g) { last if waitpid($pid, WNOHANG) == $pid; select(undef, undef, undef, 0.05) } kill "KILL", -$pid; waitpid($pid, 0); kill "KILL", -$pid } my %sn = (HUP => 1, INT => 2, TERM => 15); for my $s (keys %sn) { $SIG{$s} = sub { return if $busy; reap(0.5) if $pid; exit 128 + $sn{$s} } } my ($set, $old) = (POSIX::SigSet->new(SIGHUP, SIGINT, SIGTERM), POSIX::SigSet->new); sigprocmask(SIG_BLOCK, $set, $old); $pid = fork; die "fork: $!" unless defined $pid; if ($pid == 0) { setpgrp(0, 0); sigprocmask(SIG_SETMASK, $old); exec @ARGV or exit 127; } setpgrp($pid, $pid); sigprocmask(SIG_SETMASK, $old); my $end = time + $secs; my $st; while (1) { my $r = waitpid($pid, WNOHANG); if ($r == $pid) { $st = $?; last } if (time >= $end) { reap(2); exit 142 } select(undef, undef, undef, 0.1) } exit($st & 127 ? 128 + ($st & 127) : $st >> 8)

   - **Fork window (revision 1).** HUP, INT and TERM are blocked from just before `fork` until `$pid` is assigned and the parent's `setpgrp($pid, $pid)` has made the group. A signal that arrives in that span is held by the kernel and delivered at the unblock, when `-$pid` names a real group. The child restores the old mask before `exec`, because `exec` keeps a signal mask, so the test runs with TERM unblocked (V27). A pending TERM in the child before `exec` runs its inherited handler, where `$pid` is 0, so it just exits. The deadline path calls the same `reap(2)`: TERM, a 2 s wall-clock grace, KILL, exit 142, unchanged in behaviour (`stub-ignore-alrm` still exits 1 in 4 s, V7).
   - **Re-entrancy (revision 1).** `reap` sets `$busy` first, and every handler returns at once if `$busy` is set. A second signal during the grace, or any signal during the deadline's `reap(2)`, therefore does not start a nested reap: the first reap finishes and the supervisor exits once (V28).
   - **Why not signal the pid as well as the group** (the controller's cheaper option)? Perl runs `%SIG` handlers "when it is about to execute a new opcode" (`perlipc`, Deferred Signals). A handler can therefore run between `fork` returning and the `$pid =` assignment, while `$pid` is still undefined, and then the handler cannot name the child at all. Widened in scratch (V25 W2), pid+group orphans the child exactly as the round-0 text does. The mask closes the window by construction.
2. **The grace is 0.5 s, measured against `bounded()`'s 2 s.** `bounded()` signals the supervisor and then sleeps 2 s, so the handler must have KILLed the child group within that window. With 24 `yes` workers on 16 cores, a rev1 supervisor whose child ignores TERM exits **0.54–0.62 s** after the TERM (V9). With a 1.0 s grace the same exit took 1.04–1.12 s. A hung headless Godot dies on TERM in 15 ms (rc 143, V12), so the KILL is only a backstop. The drill proves the property: with `reap(3)` in the handler it fails (V23).
3. **Exit code and the `sh` parent.** The supervisor exits 128+signo for the first signal it handles (143, 130, 129), which is distinct from the timeout's 142. When only the supervisor is interrupted, `script_gate.sh` reports `FAIL; rc 143, want 0; no summary line…` and the sleep is gone (V10). Under `bounded()`, `script_gate.sh`'s `sh` is in make's group and dies on the TERM with no report. **No trap is added there:** `sh` has no other child, and the supervisor stays in `bounded()`'s group, so `bounded()`'s KILL at +2 s is the backstop.
4. **`SG_SUP` gets the same text.** The two copies are identical today (V3), and `script-gate-drill` runs real Godot under `$(SG_SUP) 600`. The `sg-sup-parity` check compares the supervisor in `script_gate.sh` line 28 with `SG_SUP` after `$$`→`$`, so every drill of the gate's supervisor also covers `SG_SUP`, including the mask and the guard. Through `/usr/bin/make` 3.81 and gmake 4.4.1, the selftest passes 21/21 under the rev1 `SG_SUP`, and a TERM reaps a TERM-ignoring child (`Error 143`, V11). I rejected extracting the supervisor into a shared file: it would mean a new artifact for a ruling that asked for a few lines.
5. **The `stub-outer-term` drill reuses the real `bounded()`.** Sourcing `rig_check.sh` would run its top-level code (`usage`, `gh`), so the drill extracts the function instead with `eval "$(sed -n '/^bounded() {$/,/^}$/p' "${RIG_CHECK_SH:-tools/rig_check.sh}")"`. If `bounded()` changes, the drill follows it. If the function is renamed, `bounded` is not found and the case fails closed. Inserted after `test_script_gate.sh:60`, followed by `sg-sup-parity` (5 lines: `sed` the Perl text out of `"$gate"` line 28 and out of `SG_SUP` with `$$` unescaped, then compare). The `stub-outer-term` body below is exactly what V37 ran; 6 comment lines precede it:

       eval "$(sed -n '/^bounded() {$/,/^}$/p' "${RIG_CHECK_SH:-tools/rig_check.sh}")"
       n=$((n + 1)) a=0 v=slow
       while [ "$a" -lt 3 ] && [ "$v" = slow ]; do
         a=$((a + 1)) r=$((800000 + ($$ + a * 37) % 100000)) t0=$(date +%s); rm -f "$tmp/s19.ready"
         bounded 2 sh "$gate" stub-outer-term "$tmp/s19.log" 60 "$S" -- sh -c "trap '' TERM; : > '$tmp/s19.ready'; exec sleep $r" > /dev/null 2>&1
         brc=$? secs=$(($(date +%s) - t0))
         if [ ! -e "$tmp/s19.ready" ]; then pkill -KILL -f "^sleep $r\$" 2>/dev/null; echo "test-script-gate: stub-outer-term attempt $a of 3: no ready marker (bounded rc $brc in $secs s)"
         elif pgrep -f "^sleep $r\$" > /dev/null 2>&1; then v=survived; pkill -KILL -f "^sleep $r\$" 2>/dev/null
         elif [ "$brc" != 124 ] || [ "$secs" -gt 8 ]; then v=rc
         else v=ok; fi
       done
       case $v in
         ok) echo "test-script-gate: ok   stub-outer-term (bounded rc 124 in $secs s; ready marker seen, sleep $r gone; attempt $a)" ;;
         slow) echo "test-script-gate: FAIL stub-outer-term: environment too slow to drill (no ready marker in 3 attempts)"; bad=$((bad + 1)) ;;
         survived) echo "test-script-gate: FAIL stub-outer-term: a sleep $r survived bounded's TERM+KILL (bounded rc $brc in $secs s)"; bad=$((bad + 1)) ;;
         *) echo "test-script-gate: FAIL stub-outer-term: bounded rc $brc in $secs s, want 124 within 8 s"; bad=$((bad + 1)) ;;
       esac

   The gated `sleep` ignores TERM, so **only the supervisor's KILL ends it**. **Control (revision 2, Kimi K3's fix):** the gated command writes `$tmp/s19.ready` just before it `exec`s the sleep. If the marker is missing when `bounded` returns, the attempt proves nothing: any late sleep is killed, and the case retries with a fresh `r`, up to 3 times. After three misses it fails with its own label, `environment too slow to drill`, never with the survival verdict. Only after a marker does an empty `pgrep` judge the reap, so "a sleep … survived" is reachable only through a real survivor. `stub-orphan-child`'s control earlier in the same run proves that `pgrep` can see the `^sleep N$` pattern (`test_script_gate.sh:56-58`, V35). `bound` stays 2, preserving the "reap before `bounded()`'s +2 s KILL" property. The `r` values stay in 800000–899999, clear of `stub-orphan-child`'s 700000+ (V35), and cleanup uses `pkill -KILL`. Spurious red now needs three independent spawn stalls of more than about 2 s. The forced-slow path was measured: an inner command that sleeps 3 s before writing the marker gets 3 retries and then the slow label (V37). The three cases add about 4 s to `script-gate-selftest` (13 s on main; 17–18 s after the change, V5, V7, V11), which runs in both `make test` and `ci-fast` (`mk/script-gates.mk:27-28`, V34).
6. **Permanent drills for the revision-1 windows: one added, two declined.**
   - **Added: `stub-term-unblocked`** (2 lines). `case_ stub-term-unblocked 1 10 'rc 143, want 0' sh "$gate" stub-term-unblocked "$tmp/s20.log" 5 "$S" -- sh -c 'kill -TERM $$; echo "drill: 1 passed, 0 failures"'`. The command TERMs itself. If the mask leaked through `exec`, it would survive, print a passing summary and the gate would pass. The check is deterministic, takes about 1 s, and kills the "child forgets to unblock" mutation (V26).
   - **Declined: the fork window.** Only a delay injected into the production text can hit it, so a drill would need a test-only hook in the supervisor. The window is closed by construction and was measured on widened scratch variants instead (V24–V25). A mutation that drops the parent's unblock is still caught, by `stub-outer-term` (V26).
   - **Declined: re-entrancy.** Back-to-back `kill -TERM; kill -INT` is dispatched INT first by Perl, and gives rc 130 **with and without** the guard (V29). A delayed second signal is timing-dependent under load. The guard's observable result (one exit code and a ≤0.6 s exit instead of up to about 1.3 s) does not change the gate outcome under `bounded()`, so it stays a measured V-row (V28), not a flaky drill.

### M2 (7ay b): stop before reading the world when the sim start fails

1. **Guard (the test's own idiom).** Line 82 becomes `var sim_ok:=planet_sim.start() and planet_sim.new_game(17)`, then the same `check(sim_ok, …)`. If the check fails, the test prints `sim start failed (<last_error>): stopping before the world is read`, then runs `planet_sim.stop();demo.queue_free();await process_frame;_finish();return`. The new helper `_finish()` holds the summary `print` and `quit(1 if failed else 0)` from line 210, and line 210 calls it. The `return` skips **every** later dependent read: line 84, lines 106–107 and every use of `earth`, including `hidden_earth` at line 149. `stop()` matters because `new_game` returns false with the child still running when the sim refuses (`sim_bridge.gd:300-302`, V17). A fake sim that refuses was gone after the test exited (V16).
2. **How to force a failed start headlessly:** set `AILANG_BIN=/usr/bin/false`. `SimBridge.find_ailang()` reads `AILANG_BIN` first, and the launch fails with `child_eof`. With the guard the test prints `26 passed, 1 failures`, rc 1, no SCRIPT ERROR, in 2–5 s (V14, V31). The real sim still passes 60/0 in 8 s (V15).
3. **The drill is a permanent negative gate, and it belongs in `make test` only.** It needs headless Godot and `import`, like `ship-star-identification-test`, which is wired only through `ship-demo-ci` → `test` (V22). Added after `Makefile:1283`:

       ship-demo-ci: ship-star-identification-failstart
       ship-star-identification-failstart: import
       	@$(SCRIPT_GATE) ship-star-identification-failstart $(SCRATCH)/ship-star-identification-failstart.log 120 '^ship-star-identification: [1-9][0-9]* passed, 1 failures$$' 1 -- AILANG_BIN=/usr/bin/false $(GODOT) --headless --path . --script tests/test_ship_star_identification.gd

   The target uses `$(GODOT)`, not `$(GODOT_SIM)`, because `GODOT_SIM` sets `AILANG_BIN` itself. `script-gate-lint` accepts it (V18). On a normal night it adds about 5 s.

## Acceptance criteria

Every command runs from the repo root at the change's HEAD. `baa6d803` is main before the change.

| # | Criterion | Command | Pass condition |
|---|---|---|---|
| A1 | Drills, parity and existing cases green | `make script-gate-selftest 2>&1 \| grep -E 'stub-outer-term\|sg-sup-parity\|stub-term-unblocked\|^test-script-gate: ok \('` | 4 lines: `ok   stub-outer-term (bounded rc 124 in 4 s; ready marker seen, sleep N gone; attempt 1)` (any attempt ≤ 3 passes), `ok   sg-sup-parity …`, `ok   stub-term-unblocked (exit 1 in N s: rc 143, want 0)`, `test-script-gate: ok (21 cases: 21 stub, 0 Godot)` (V7) |
| A2 | Test-first: the drill fails on main's supervisor | `git show baa6d803:tools/script_gate.sh > /tmp/sg_main.sh && SCRIPT_GATE_SH=/tmp/sg_main.sh SCRIPT_GATE_TMP=/tmp/sg-a2 sh tools/test_script_gate.sh \| grep -E '^test-script-gate: FAIL'` | `FAIL stub-outer-term: a sleep N survived bounded's TERM+KILL`, `FAIL sg-sup-parity …`, `FAIL 2 of 21 cases` (V23) |
| A3 | Mutation: grace ≥ bounded()'s 2 s | `sed 's/reap(0.5) if/reap(3) if/' tools/script_gate.sh > /tmp/sg_mut.sh && SCRIPT_GATE_SH=/tmp/sg_mut.sh SCRIPT_GATE_TMP=/tmp/sg-a3 sh tools/test_script_gate.sh \| grep -E '^test-script-gate: FAIL'` | `FAIL stub-outer-term: a sleep N survived…`, `FAIL sg-sup-parity …`, `FAIL 2 of 21 cases` (V23) |
| A4 | Failed start is a fast counted FAIL | `make ship-star-identification-failstart` | `script-gate: ship-star-identification-failstart ok: ship-star-identification: 26 passed, 1 failures (rc 1, no SCRIPT ERROR, N s of 120 s)` with N ≤ 30 (measured 2–5, V20, V31) |
| A5 | Test-first: main's test hangs on a failed start | `git show baa6d803:tests/test_ship_star_identification.gd > .godot/tmp/sid_main.gd && sh tools/script_gate.sh sid-main .godot/tmp/sid-main.log 60 '^ship-star-identification: [1-9][0-9]* passed, 1 failures$' 1 -- AILANG_BIN=/usr/bin/false godot --headless --path . --script .godot/tmp/sid_main.gd` | `FAIL; timeout after 60 s (rc 142) …; 1 SCRIPT ERROR line(s)` (V13, V31) |
| A6 | Real sim unaffected | `make ship-star-identification-test` | `ok: ship-star-identification: 60 passed, 0 failures` (V15) |
| A7 | Ratchet holds | `make script-gate-lint` | `script-gate-lint: ok (297 --script invocations: 179 through $(SCRIPT_GATE), 118 on the baseline; …)` (V18) |
| A8 | Fast tier | `make ci-fast` | green |

## Test plan: the mutation each test kills

Every mutation below was applied to **both** `script_gate.sh` and `SG_SUP` in a copy of the rev1 tree (unless noted) and run through the full stub selftest (V26). The `stub-outer-term` rows were re-run on the rev2 drill (V37).

| Test | Mutation | Measured result |
|---|---|---|
| `stub-outer-term` | no handler (main's text) | `sleep N survived`, `FAIL 2 of 21` with parity (V23) |
| `stub-outer-term` | TERM dropped from `%sn` | survived, `FAIL 1 of 21` |
| `stub-outer-term` | handler only TERMs (no reap) | survived, `FAIL 1 of 21` |
| `stub-outer-term` | grace 3 s ≥ bounded's 2 s | survived, `FAIL 1 of 21` (and A3) |
| `stub-outer-term` | parent never unblocks after `fork` | survived, `FAIL 1 of 21` |
| `stub-term-unblocked` | child does not restore the mask before `exec` | `exit 0 … want 1 … 'rc 143, want 0'`, `FAIL 1 of 21` |
| `sg-sup-parity` | rev1 gate, main's `SG_SUP` | `FAIL sg-sup-parity`, `FAIL 1 of 21` |
| `stub-outer-term` control | the gated command never reaches its marker (scratch: `sleep 3` before `: > ready`) | 3 × `attempt N of 3: no ready marker`, then `FAIL … environment too slow to drill`, never "survived" (V37); the same variant on main's supervisor still says `survived` (its unsignalled command writes the marker at 3 s) |
| `stub-orphan-child` control (unchanged) | broken `^sleep N$` `pgrep` pattern | `control (sleep N) not visible to pgrep` (`test_script_gate.sh:58`, V35) |
| none (V-row only) | drop the `$busy` guard | selftest stays 21/21 green; V28 shows rc 130/129 and up to 1.27 s instead of 143 in ≤0.78 s |
| `ship-star-identification-failstart` | no guard (main) | timeout rc 142 + SCRIPT ERROR (V13, V19, V31) |
| same | guard without `return` | `1 SCRIPT ERROR line(s)`, 5 s (V21) |
| same | guard quits before `check` records the failure | `rc 0, want 1`, 4 s (V21) |

## Risks

- **Night load stretches the handler past 2 s.** At a 0.5 s grace the measured exit is ≤0.62 s under 24 busy workers. If it ever overran, `bounded()`'s KILL would still take the supervisor but leave the test running; no automated detector exists today (V36), so the 7ba follow-up row must add a post-night pgrep sweep; the drill itself runs inside the busy `make test`.
- **The mask is process-wide while it is held.** The block lasts only from `fork` to `setpgrp` (a few opcodes) in the parent, and until `exec` in the child. Signals are deferred, not lost (V24–V25).
- **Parked 7ad's runner** proposes a 3 s cleanup budget, which exceeds `bounded()`'s 2 s. If 7ad resumes, `stub-outer-term` will fail it. That is intended, and a note for that row.
- **`AILANG_BIN=/usr/bin/false`** depends on `find_ailang()` preferring the environment variable (`sim_bridge.gd:164`). If that changes, A4 prints `0 failures`, rc 0, and the gate goes red rather than silently passing.

## Deliverables

1. `tools/script_gate.sh` and `mk/script-gates.mk` with the rev1 supervisor, and the header comments updated (the setsid/setpgrp limit stays stated).
2. `tools/test_script_gate.sh` with `stub-outer-term`, `sg-sup-parity` and `stub-term-unblocked`.
3. `tests/test_ship_star_identification.gd` with the guard and `_finish()`, and `Makefile` with `ship-star-identification-failstart`.
4. This note, moved to `design_docs/implemented/r1/` at landing, plus a CHANGELOG entry.

## Quorum log

- **Round 1: BLOCKED, 1 of 3 rejects.** GLM 5.3 pass, Kimi K3 pass, Gemini 4 Carbon REJECT. The objection, in one line: a signal between `fork` and either `setpgrp` targets a group that does not exist yet, so `waitpid($pid, 0)` can block indefinitely, and a second signal re-enters `reap()`. Asked for: `sigprocmask` across `fork`, a re-entrancy guard, and a row on sibling tests.
- **Revision 1:** both claims were measured before the fix. The child being slow before its own `setpgrp` was already covered by the parent's `setpgrp` (V24 W1). Delaying both `setpgrp` calls left round 0 blocked past a 6 s cap with the child alive (V25 W3). A signal before `$pid` is assigned orphaned the child under both round 0 and pid+group (V25 W2). A second signal re-entered `reap` (rc 130/129, up to 1.27 s, V28). Fix: `sigprocmask` across `fork` and the `$busy` guard (§M1.1), with W1–W3 all reaped by rev1. The mask provably does not leak into the test (V27), and a new `stub-term-unblocked` drill keeps it that way. Every M1 number (V6–V11, V23) was re-measured on the rev1 text. Sibling tests are scoped out with a measured count (V30) and a Follow-up.
- **Round 2 (on revision 1): BLOCKED, 2 of 3 rejects.** Gemini 4 Carbon pass, GLM 5.3 REJECT, Kimi K3 REJECT; neither reject disputes the mechanism. GLM, in one line: the log's coverage claim outran it (no rows for the `SG_SUP 600` + Godot drill, the 600 s budget, the tier wiring, the duration separation, or the "morning check"). Kimi, in one line: `stub-outer-term`'s `pgrep` sighting control was timing-dependent and could report "survived" for a slow spawn; it also verify-or-strike the backstop claim and noted the ci-fast wiring lacked a V-row.
- **Revision 2 (this text), routed under the narrow-refinement carve-out with no third round.** It applies only the reviewers' fixes. GLM's: V32–V36 with its commands, the header now reads "measured or logged against a file:line cite", Risk 1's last sentence is GLM's text (V36: no automated orphan sweep exists), and the post-night sweep is a Follow-up line. Kimi's: the ready-marker control, the 3-attempt retry with a fresh `r`, the distinct `environment too slow to drill` label, and the absence check judged only after a marker, with `bound` kept at 2 (§M1.5, V37). A1, the test plan, the LOC estimate (+30 test lines), V7 and V23 were updated to the rev2 drill. The supervisor text and M2 are unchanged.

## Verification log

Round-0 entries were made 2026-12-02 between 04:17Z and 04:31Z, revision-1 entries between 04:39Z and 04:47Z, and revision-2 entries between 04:53Z and 05:01Z, all at `baa6d803`. The scratch trees are `/tmp/stap-i138-designer/{base,rev1tree,rev2tree}/` (`cp -R tools`, plus `mk/script-gates.mk`). `base` is main plus the round-0 `stub-outer-term` drill. `rev1tree` adds §M1's supervisor and all three cases. `rev2tree` is `rev1tree` with the §M1.5 marker-and-retry drill; its gate and mk are byte-identical to `rev1tree`'s. Main's nightly `rig/full` was running on `baa6d803` throughout (load 3–19). My drills used `sleep` durations of 800000 and up, and its `stub-orphan-child` uses 700000 and up. My cleanup `pkill` calls matched only `^sleep 8…` and `yes`, which the suite never spawns.

| # | Premise | Command | What it printed |
|---|---|---|---|
| V1 | D-176 A wording | `grep -n '^\| *D-176' design_docs/stapledon-mission.md` | *"ANSWERED — A: build both small headless nightly fixes …"* as quoted |
| V2 | Row history | `grep -nE '^7ba\.\|^7ay\.' design_docs/stapledon-mission.md` | pid 84274 (started 05:11:16Z on 2026-11-27, own group, parent 1); `:84` amplifier on `d2b2d125` |
| V3 | No handler; `SG_SUP` identical | `sed -n 28p tools/script_gate.sh`; compare against `SG_SUP` with `$$`→`$` | no `$SIG`; `IDENTICAL` |
| V4 | `bounded()` site | `sed -n 31,40p tools/rig_check.sh` | lines 33–39: TERM group, `sleep 2`, KILL group; exit 124 on ALRM |
| V5 | Main's selftest | `make script-gate-selftest` (04:24Z) | rc 0, 13 s, `ok (18 cases: 18 stub, 0 Godot)` |
| V6 | Drill on main's supervisor | `sh tools/test_script_gate.sh` in `base` | `FAIL stub-outer-term: a sleep 876423 survived … (bounded rc 124 in 5 s)`, rc 1; on the rev1 harness see V23 |
| V7 | Drill on rev1 (rev2 drill) | same, in `rev2tree` (04:53Z, again 04:57Z; rev1tree 04:41Z) | `ok stub-outer-term (bounded rc 124 in 4 s; ready marker seen, sleep 883691 gone; attempt 1)`, `ok sg-sup-parity`, `ok stub-term-unblocked (exit 1 in 1 s: rc 143, want 0)`, `ok (21 cases: 21 stub, 0 Godot)`, rc 0, 17 s; `stub-ignore-alrm` exit 1 in 4 s |
| V8 | Round-0 mutations (superseded by V26) | `noterm`, `reap(3)`, TERM-only, `SG_SUP` drift on the round-0 text | each rc 1 with the named FAIL |
| V9 | Grace vs 2 s | 8 runs: supervisor on `trap '' TERM; exec sleep`, `kill -TERM`, time to exit, 24 `yes` on 16 cores | rev1: 0.54–0.62 s, rc 143, group gone each run; round-0 text: grace 1.0 → 1.04–1.12 s, grace 0.5 → 0.55–0.67 s |
| V10 | Exit-code report (rev1) | `rev1tree/tools/script_gate.sh` on a TERM-ignoring sleep, TERM to the supervisor only | `FAIL; rc 143, want 0; no summary line …`, rc 1, sleep gone |
| V11 | `SG_SUP` through make (rev1) | `make -f mk/script-gates.mk script-gate-selftest` with 3.81 and 4.4.1; include makefile running `$(SG_SUP) 60` on a TERM-ignoring sleep, TERM to the supervisor | 21/21 rc 0, 18 s each; `Error 143`, group reaped, both makes |
| V12 | Godot on TERM | hung `runtime_error` fixture, `kill -TERM` after 4 s, ×3 | rc 143 in 0.015–0.016 s |
| V13 | 7ay premise | A5's command on the tracked test (04:24Z) | `ERROR: actual body fields…` (:82), `SCRIPT ERROR: Invalid access … 'system'` (:84), `timeout after 60 s (rc 142)` |
| V14 | Guarded copy | same with `/tmp/…/m2/test_ship_star_identification.gd` (diff −2/+8) | `ok: … 26 passed, 1 failures (rc 1, no SCRIPT ERROR, 5 s …)`; `sim start failed (child_eof)` |
| V15 | Positive control | guarded copy, real gate ERE, `AILANG_BIN=runtime/bin/ailang` (v0.56.1) | `60 passed, 0 failures (rc 0 …, 8 s of 240 s)` |
| V16 | Refusal branch | fake sim answering hello and then `status: refused_by_fake` | `26 passed, 1 failures`, 3 s; no fake or Godot left |
| V17 | Refusal keeps the child | `sed -n 299,312p bridge/sim_bridge.gd` | `status != "ok"` returns false without `_fail` (no cleanup); `SimBridge extends RefCounted` |
| V18 | Lint accepts the target | `script_gate_lint.sh` with `SCRIPT_GATE_FILES` and `SCRIPT_GATE_ALL_MAKEFILES` set to a scratch Makefile carrying §M2.3 | `ok (297 … 179 through $(SCRIPT_GATE), 118 on the baseline …)`; main: 296/178/118 |
| V19 | Target on main | `make -f <scratch Makefile> -o import ship-star-identification-failstart` (04:27Z) | `FAIL; timeout after 120 s (rc 142) …; 1 SCRIPT ERROR`, make rc 2 |
| V20 | Target on the fix | same recipe aimed at the guarded copy | `ok: … 26 passed, 1 failures (rc 1, no SCRIPT ERROR, 4 s of 120 s)` |
| V21 | M2 mutations | guarded copy without `return`; without the `check` | `1 SCRIPT ERROR line(s)` (5 s); `rc 0, want 1; no summary line` (4 s) |
| V22 | Wiring | `grep -n ship-demo-ci Makefile`; `grep -n '^ci-fast:' Makefile mk/*.mk`; `git grep '18 cases'` | `test: ship-demo-ci`, `ship-demo-ci: ship-star-identification-test`; not in `ci-fast`; no case-count pin |
| V23 | A2/A3 shapes (rev2 drill) | `SCRIPT_GATE_SH=<main gate>` and `=<reap(3) gate>` in `rev2tree` (04:54Z; rev1tree 04:41Z, same lines) | each: `FAIL stub-outer-term … survived`, `FAIL sg-sup-parity`, `FAIL 2 of 21 cases`, rc 1 |
| V24 | Window W1: child sleeps 1 s before its `setpgrp`; TERM to the supervisor at 0.3 s | `sh r1/exp.sh <variant>.W1.pl term R` | round 0: rc 143, 0.27 s, child gone (the parent's `setpgrp` already made the group); pid+group: same; rev1: rc 143, 0.74 s, gone |
| V25 | W2: parent pauses 1 s between `fork` and `$pid =`; W3: both `setpgrp` calls delayed 1 s | same with `.W2.pl` and `.W3.pl` | W2: round 0 and pid+group rc 143 in 0.26 s with **child ALIVE** (orphaned); rev1 rc 143, child gone (1.44 s, held by the widened pause). W3: round 0 **still running after the 6 s cap, child alive**; pid+group rc 143, 0.25 s, gone; rev1 rc 143, 1.02 s, gone |
| V26 | Rev1 mutations, each on gate + `SG_SUP` | `sh mut.sh <name> <perl expr>`; `sgsup` = rev1 gate + main mk | `noterm`, `grace3`, `termonly`, `nounblock-parent`: `FAIL stub-outer-term`, `FAIL 1 of 21`; `nounblock-child`: `FAIL stub-term-unblocked`; `sgsup`: `FAIL sg-sup-parity`; `noguard`: `ok (21 cases …)` |
| V27 | Exec'd child has TERM unblocked | rev1 / rev1-without-child-unblock running `sh -c 'kill -TERM $$; sleep 1; echo survived'` and the same in `perl -e` | rev1: rc 143 (sh and perl); no-unblock: rc 0 `survived` (both) |
| V28 | Re-entrancy | TERM at 0.6 s, INT 0.1 s later (×3); also with HUP 0.1 s after that (×2) | round 0 and no-guard: rc 130 in 0.95–1.03 s; three signals rc 129 in 1.23–1.27 s; rev1: rc 143 in 0.75–0.78 s, three signals rc 143 in 0.69–0.78 s; child gone every run |
| V29 | Back-to-back signals do not discriminate | `kill -TERM $sp; kill -INT $sp` at 0.3 s, ×3 per variant | rev1 and no-guard both rc 130, child gone (INT is dispatched first) |
| V30 | Sibling-test surface | `git grep -n 'SimBridge.new()' tests/ \| wc -l`; `git grep -nE '\.start\(\) and [a-z_]+\.new_game\(' tests/ \| wc -l`; `git grep -cE …` per file | 65; 38 sites in 21 files (20 besides this test, which has 1; `test_sim_bridge` has 12). The controller's list of 17 files omits `test_sim_bridge`, `test_sim_pipeline`, `test_ring_protocol`, `test_sim_bootstrap` and `test_telescope_map`. `git grep -n 'planet_sim\.start' tests/` returns only `test_ship_star_identification.gd:82` |
| V31 | M2 through the rev1 gate (04:45Z) | `rev1tree/tools/script_gate.sh` with the guarded copy; then with the tracked test at 60 s | `ok: … 26 passed, 1 failures (rc 1, no SCRIPT ERROR, 2 s of 120 s)`; tracked test: `timeout after 60 s (rc 142)`, SCRIPT ERROR at :84 |
| V32 | `script-gate-drill` runs real Godot under `$(SG_SUP) 600` | `sed -n '/script-gate-drill/,+3p' mk/script-gates.mk Makefile` | `mk/script-gates.mk:68`: `@SCRIPT_GATE_TMP=$(SCRATCH)/script-gate/drill MAKE="$(MAKE)" GODOT="$(GODOT)" $(SG_SUP) 600 sh $(SG_TOOLS)/test_script_gate.sh --godot`; the stream runs on into `Makefile:1-2`, `GODOT ?= godot` (the real binary, 4.7.2); `Makefile` itself has no match |
| V33 | The star-identification gate budget is 600 s | `sed -n 1278p Makefile` | `@$(SCRIPT_GATE) ship-star-identification-test $(SCRATCH)/ship-star-identification.log 600 '^ship-star-identification: …` |
| V34 | Tier wiring | `sed -n 27,28p mk/script-gates.mk`; `make -n test 2>&1 \| grep script-gate-selftest` and the same for `ci-fast` (each capped at 120 s) | `test: script-gate-lint script-gate-selftest script-gate-drill` / `ci-fast: script-gate-lint script-gate-selftest`. The `make -n` greps print **0** lines for both, because dry runs print recipes, not target names. The selftest recipe (`SCRIPT_GATE_TMP=.godot/tmp/script-gate/selftest …`) appears once in each; the drill recipe (`script-gate/drill`) appears in `test` only (2 lines) and not in `ci-fast`. Caveat: `make -n test` is **not** a pure dry run here. `script-gate-drill`'s recipe mentions `$(MAKE)`, so make executed it for real (headless Godot, 24 cases; `make-sim-parse` failed because its inner make inherited `-n`), and it ended rc 2; no tracked file changed. Clean cross-check: `make -pn __no_such_target__` (no recipe runs) lists `script-gate-selftest` under both `ci-fast:` and `test:`, and `script-gate-drill` under `test:` only |
| V35 | Duration separation | `grep -n '700000\|stub-orphan-child' tools/test_script_gate.sh` | `54:o=$((700000 + $$ % 100000)) c=$((700000 + $$ % 100000 + 1))` (700000–799999, plus 800000 at most for `c`); `55:case_ stub-orphan-child …`; `58:` its `pgrep` control; `60:` its survivor check. The rev2 drill's `r` is `800000 + ($$ + a*37) % 100000` |
| V36 | Is there an automated morning orphan check? | `grep -n 'pgrep' tools/rig_check.sh tools/rig_nightly.sh` (also `'pgrep\|orphan'`); control `grep -c pgrep tools/test_script_gate.sh` | only `tools/rig_nightly.sh:67: if pgrep -f "rig_chec[k]\.sh" … "a rig check is already running"` (the overlap guard, not an orphan sweep); control 3. **None exists**, hence Risk 1 and the Follow-up |
| V37 | Rev2 drill (Kimi's control) | `rev2tree` selftest; A2/A3 shapes; V26's `noterm`, `grace3`, `termonly`, `nounblock-parent` via `mut2.sh`; `slowtree` = `rev2tree` with `sleep 3;` before `: > ready`, on the rev1 and main supervisors (04:53Z–04:57Z) | selftest rc 0, 18 s, 21/21, `attempt 1`; A2 and A3: `FAIL … a sleep N survived`, `FAIL 2 of 21`; each mutation `FAIL … survived`, `FAIL 1 of 21`; slow on rev1: `attempt 1/2/3 of 3: no ready marker (bounded rc 124 in 4–5 s)`, then `FAIL … environment too slow to drill`, rc 1, 26 s; slow on main: `FAIL … a sleep 879472 survived`; no leftover sleeps; file +30 lines against `baa6d803` |
