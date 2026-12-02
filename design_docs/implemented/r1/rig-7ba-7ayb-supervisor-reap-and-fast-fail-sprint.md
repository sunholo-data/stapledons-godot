# Sprint plan for rows 7ba and 7ay (b) · Supervisor reap and failed sim start

**Sprint** R1-7BA-7AYB-REAP-FASTFAIL · **Iteration** 138 · **Release** r1 · **Status** landed (PR #505, merge `0e80ae00`, judge 88 PASS). D-176 A authorizes both fixes as one tooling row. Approved revision 2 adds the ready-marker control from quorum round 2 and keeps the signal-mask and re-entrancy fixes from round 1. [Approved design](rig-7ba-7ayb-supervisor-reap-and-fast-fail.md) · [Decision ledger](../../stapledon-mission.md#decision-ledger)

## Summary and baseline

Reap the gated test's process group on interruption, then make the star-identification test exit with a counted failure when its sim fails to start. Estimate 2 hours for about 47 changed lines across five files, including targeted replays and mutation evidence review. PR CI and the landing changelog are separate from that estimate.

The planner inspected `cbb34268` on `mission/stapledon-iter138` using `git show HEAD:<path>` and numbered the committed contents. The design note is the sole difference from the measured base `baa6d803`. All requested line numbers match.

| HEAD location | What the planner saw |
|---|---|
| `tools/script_gate.sh:28` | Inline Perl uses a child process group, sends TERM then KILL at the deadline, exits 142 on timeout and installs no signal handlers. Header comments are at 9–12. |
| `mk/script-gates.mk:22–24` | Lines 22–23 describe the shared outer-deadline behavior. Line 24 defines `SG_SUP` with the same Perl and doubled dollars. |
| `mk/script-gates.mk:27–28` | Line 27 adds lint, stub selftest and Godot drill to `test`. Line 28 adds lint and stub selftest to `ci-fast`. |
| `mk/script-gates.mk:68` | The Godot drill runs `$(SG_SUP) 600 sh $(SG_TOOLS)/test_script_gate.sh --godot`. |
| `tools/test_script_gate.sh:54–60` | Line 54 assigns the sleep durations. Lines 55–59 run the orphan fixture, prove `pgrep` sees the control sleep and clean it up. Line 60 checks for survivors. `stub=$n` follows at 61. |
| `tests/test_ship_star_identification.gd:82–84` | Line 82 checks `start() and new_game(17)`. Line 83 initializes `earth`. Line 84 reads `planet_sim.world.system.bodies` unconditionally. |
| `tests/test_ship_star_identification.gd:105–107` | Initializes `moon`, reads the same world bodies and duplicates the Moon record. |
| `tests/test_ship_star_identification.gd:149` | `hidden_earth` duplicates `earth`. |
| `tests/test_ship_star_identification.gd:210` | Prints the counted summary and quits with rc 1 on failure or 0 on success. |
| `Makefile:1263` | `test: ship-demo-ci`. |
| `Makefile:1278` | The positive star-identification recipe uses `$(SCRIPT_GATE)` with a 600 s budget and runs headless through `$(GODOT_SIM)`. |
| `Makefile:1283` | `ship-demo-ci: ship-star-identification-test`. |

Designer scratch evidence at `baa6d803` records 18/18 baseline stub cases in 13 s (V5). The original GDScript reads missing `system` after the startup failure and hits A5's 60 s deadline with child rc 142 (V13, V31). These are design measurements. The planner ran source checks only. [Verification log](rig-7ba-7ayb-supervisor-reap-and-fast-fail.md#verification-log) · [Quorum log](rig-7ba-7ayb-supervisor-reap-and-fast-fail.md#quorum-log)

**Registry reuse** M1 reuses the stub harness and extracts the real `bounded()` function. M2 reuses `SimBridge`, the existing check counts and the script gate. Both have `action: none` for AILANG packages.

## M1 · Row 7ba · Reap the gated process group

**Files** `tools/script_gate.sh`, `mk/script-gates.mk`, `tools/test_script_gate.sh` · **Estimate** 75 min, about 35 changed lines · **Acceptance** A1–A3, shared A7–A8.

1. **Write the drills first.** After the existing orphan control at line 60, add revision 2's `stub-outer-term`, `sg-sup-parity` and `stub-term-unblocked`. Extract `bounded()` as in design §M1.5. Use its 2 s bound, a TERM-ignoring sleep, the ready marker and up to three attempts with fresh durations. A recorded marker is required for a survivor verdict. Keep the existing `pgrep` sighting control. Compare the two supervisor texts after unescaping `$$` and have the child in `stub-term-unblocked` send itself TERM.
2. **RED with both supervisors unchanged.** Run A2 with only the harness edits in place. Require harness rc 1, `FAIL stub-outer-term: a sleep N survived bounded's TERM+KILL` and `FAIL 1 of 21 cases`. The two base texts still agree, so parity passes. A missing marker after three attempts means the environment was too slow to establish this RED result.
3. **Implement and go GREEN.** Install the approved supervisor text at shell line 28 and in `SG_SUP` at line 24, doubling dollars in the Make copy. Block HUP/INT/TERM across fork and process-group setup, restore the old mask in both processes, and guard against re-entrant reap. The handler uses a 0.5 s grace and exits 128+signal. The deadline uses a 2 s grace and exits 142. Update the shell header and Make comment, retaining the shell header's `setsid`/`setpgrp` limit. Run A1 for 21/21, replay A2 with only the base wrapper swapped in, and run A3. Each replay should now give the named survivor and parity failures in the table.
4. **Snapshot.** Copy the three full post-M1 files to `.snap/M1/` under their repo-relative paths before starting M2.

| Controller/judge mutation or control | Test and expected failure |
|---|---|
| Restore the base wrapper while keeping the new `SG_SUP` (no handlers). | A2 catches the survivor in `stub-outer-term` and the drift in `sg-sup-parity`. |
| In both copies, drop TERM from the signal map, replace the handler's reap with TERM only, raise its grace to 3 s, or omit the parent's mask restore. Apply one mutation at a time. | Each makes `stub-outer-term` report a surviving sleep and the selftest report `FAIL 1 of 21 cases`. A3 is the wrapper-only 3 s variant and also fails parity. |
| In both copies, omit the child's mask restore before `exec`. | `stub-term-unblocked` reports `exit 0` where it wants 1 and the reason `rc 143, want 0`. |
| Restore only the base `SG_SUP`. | `FAIL sg-sup-parity`, `FAIL 1 of 21 cases`. |
| In scratch, delay 3 s immediately before the ready marker with the fixed supervisor. | Three `attempt N of 3: no ready marker` lines, then `FAIL stub-outer-term: environment too slow to drill (no ready marker in 3 attempts)`. In the V37 base variant the unsignalled command reaches the marker and reports a survivor. |
| Break the existing orphan control's `pgrep` pattern. | `stub-orphan-child` reports `control (sleep N) not visible to pgrep`. |

The `$busy` guard removal survives the selftest. V28 records the changed exit code and timing under delayed repeated signals. V24–V25 cover deliberately widened fork windows. Those measurements supplement the permanent drills. [Design test plan](rig-7ba-7ayb-supervisor-reap-and-fast-fail.md#test-plan-the-mutation-each-test-kills)

## M2 · Row 7ay (b) · Finish the test on failed sim startup

**Files** `tests/test_ship_star_identification.gd`, `Makefile` · **Depends on** M1 · **Estimate** 45 min, about 12 changed lines · **Acceptance** A4–A6, shared A7–A8.

1. **Write the drill first.** After Makefile line 1283, add `ship-star-identification-failstart: import` and attach it to `ship-demo-ci`. Use the approved `$(SCRIPT_GATE)` recipe with a 120 s bound, the anchored positive pass count and exactly one failure, expected child rc 1, and `AILANG_BIN=/usr/bin/false $(GODOT)`. `$(GODOT_SIM)` sets `AILANG_BIN` itself.
2. **RED with unchanged GDScript.** On the controller's host, prepare assets with `make import` and run A5 for the 60 s baseline, then A4 against the unmodified tracked test to prove the new recipe catches it. A4 must report `FAIL; timeout after 120 s (rc 142)` with `1 SCRIPT ERROR line(s)` and make rc 2. A5 must show the corresponding 60 s timeout after the invalid `system` read. Preserve the named failures and statuses before changing the test.
3. **Implement and go GREEN.** Evaluate `start() and new_game(17)` into `sim_ok` and keep the counted check. On failure print `sim start failed (<last_error>): stopping before the world is read`, stop the sim, queue-free the demo, await a frame, call `_finish()` and return ahead of all dependent reads. `stop()` also cleans up a child left running after a refused `new_game`. Move the summary and quit from line 210 into `_finish()` and call it on the normal path too. A4 must pass with 26/1, child rc 1 and no script error within 30 s. A6 must pass with the real sim at 60/0.
4. **Snapshot.** Copy all five full post-M2 files to `.snap/M2/` under their repo-relative paths. Replay the M1 checks on the cumulative change and run A7.

| Controller/judge mutation | Test and expected failure |
|---|---|
| Remove the guard or restore the original test. | A4 gives child timeout rc 142 at 120 s and `1 SCRIPT ERROR line(s)`. A5 demonstrates the 60 s variant. |
| Keep the guard but remove its `return`. | A4 reports `1 SCRIPT ERROR line(s)` from the dependent read. |
| Finish before the failed `check` is counted. | A4 reports `rc 0, want 1` and a missing matching summary. |

## Acceptance and gates

Run commands from the tested checkout root. Capture the underlying process status and full gate log before filtering A1–A3. The `grep` exit status only reports a match. Keep each local command within 300 s. Run A8 in GitHub CI.

| ID | Command | Expected result |
|---|---|---|
| A1 | `make script-gate-selftest 2>&1 \| grep -E 'stub-outer-term\|sg-sup-parity\|stub-term-unblocked\|^test-script-gate: ok \('` | Make rc 0. `test-script-gate: ok   stub-outer-term (bounded rc 124 in 4 s; ready marker seen, sleep N gone; attempt 1)` is the measured line. Require rc 124 within 8 s, marker seen and sleep gone on any attempt 1–3. Also require `ok   sg-sup-parity`, `ok   stub-term-unblocked (exit 1 in N s: rc 143, want 0)` and `test-script-gate: ok (21 cases: 21 stub, 0 Godot)`. |
| A2 | `git show baa6d803:tools/script_gate.sh > /tmp/sg_main.sh && SCRIPT_GATE_SH=/tmp/sg_main.sh SCRIPT_GATE_TMP=/tmp/sg-a2 sh tools/test_script_gate.sh \| grep -E '^test-script-gate: FAIL'` | Harness rc 1. `FAIL stub-outer-term: a sleep N survived bounded's TERM+KILL`. Before the supervisor edits the count is `FAIL 1 of 21 cases`. On replay with updated `SG_SUP`, also require `FAIL sg-sup-parity` and `FAIL 2 of 21 cases`. |
| A3 | `sed 's/reap(0.5) if/reap(3) if/' tools/script_gate.sh > /tmp/sg_mut.sh && SCRIPT_GATE_SH=/tmp/sg_mut.sh SCRIPT_GATE_TMP=/tmp/sg-a3 sh tools/test_script_gate.sh \| grep -E '^test-script-gate: FAIL'` | Harness rc 1. `FAIL stub-outer-term: a sleep N survived bounded's TERM+KILL`, `FAIL sg-sup-parity`, `FAIL 2 of 21 cases`. |
| A4 | `make ship-star-identification-failstart` | Make rc 0 after the fix. `script-gate: ship-star-identification-failstart ok: ship-star-identification: 26 passed, 1 failures (rc 1, no SCRIPT ERROR, N s of 120 s)`, with N ≤ 30. The drill-first RED is in M2 step 2. |
| A5 | `git show baa6d803:tests/test_ship_star_identification.gd > .godot/tmp/sid_main.gd && sh tools/script_gate.sh sid-main .godot/tmp/sid-main.log 60 '^ship-star-identification: [1-9][0-9]* passed, 1 failures$' 1 -- AILANG_BIN=/usr/bin/false godot --headless --path . --script .godot/tmp/sid_main.gd` | Gate rc 1. Look for `ERROR: actual body fields available for foreground test`, `SCRIPT ERROR: Invalid access to property or key 'system'` and `script-gate: sid-main FAIL; timeout after 60 s (rc 142)` with `1 SCRIPT ERROR line(s)`. |
| A6 | `make ship-star-identification-test` | Make and test rc 0. `script-gate: ship-star-identification-test ok: ship-star-identification: 60 passed, 0 failures` with no script error. |
| A7 | `make script-gate-lint` | rc 0. `script-gate-lint: ok (297 --script invocations: 179 through $(SCRIPT_GATE), 118 on the baseline; …)` on the cumulative change. |
| A8 | `make ci-fast` | Green in GitHub PR CI, including `script-gate-selftest` and `script-gate-lint`. |

- **Executor** Works in the Codex sandbox with zero Git writes. Hand off each drill-only state for qualified RED, then each full cumulative snapshot for GREEN and replay. Record output, statuses and timing in sprint state. Sandbox gate output is diagnostic only. Label failures that may result from sandbox restrictions **UNINFORMATIVE UNDER SANDBOX** and leave qualification to the controller.
- **Controller** Run the targeted gates and mutations outside the sandbox. A1–A3 are stub-only and still require working process-group signals and `pgrep`. A4–A6 require real headless `godot` and assets prepared with `make import`. Run `mkdir -p .godot/tmp` if needed before A5. A6 also requires the pinned AILANG runtime. Use scratch copies for mutations. Keep the numbered evidence with the two milestone checkpoints.
- **Tiers and merge** `make script-gate-selftest` and `make script-gate-lint` run in GitHub's `make ci-fast` and in `make test`. The new failstart gate joins only the `make test` tier via `ship-demo-ci`. Under D-166 C, merge requires green fast CI, qualified targeted local gates and a passing independent judge. A different-model judge from the same vendor is eligible when the cross-vendor judge returns no verdict. GPU checks and a dev build are outside this tooling row. [Project merge rules](../../../CLAUDE.md#commands)

**Landing** The controller commits the two milestone snapshots, lands one tooling PR and adds one entry under `## Unreleased` in `CHANGELOG.md` naming D-176 A and both fixes. The controller handles the design-doc move and charter bookkeeping. [Approved deliverables](rig-7ba-7ayb-supervisor-reap-and-fast-fail.md#deliverables)
