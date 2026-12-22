# R1-7AV-O3-LATE-REPLY sprint

Implement the [revision 2 design](m4-7av-o3-late-reply.md) on `mission/stapledon-iter144` at `74eb98cf`. An intent-free heartbeat can miss a 20 Hz boundary while the bridge keeps one reply in flight. Late boundaries consume a nominal 50 ms slot, send no input and hold the last applied world. D-171 B and D-172 C authorize O3 and require Mark's dev-build OK before merge. The design records quorum rounds 1 and 2 and the final narrow refinement. The executor has no human decision to wait for during M1–M3b.

## Slot and handoff

| Order | Milestone | Changed LOC estimate | Executor cap |
|---|---|---:|---:|
| 1 | M1 — Framing, deadline and counters with bridge witnesses | 130 production + 85 fixture/test/gate = 215 | 26 min |
| 2 | M2 — Map and tour integration with driver witnesses | 12 production + 35 test ≈ 47 | 19 min |
| 3 | M3a — Byte identity, final reply and split reply | 55 fixture/test | 13 min |
| 4 | M3b — Continuous stream, supervisor and gated target | 90 fixture/test/gate | 17 min |
| Later | M4 — Bench counters, counted GPU run and dev-build review | 5 code plus changelog and report | 0 min in this slot |

One executor run for M1 through M3b, with cumulative stop points at 26, 45, 58 and 75 minutes. Each stop point has a working `late-reply-test` with the arms introduced to that point. The ~407 in-slot LOC include the early test scaffolding redistributed from design M3a. The recent seven-day changelog scan found no LOC metrics and Git showed 40 non-merge commits, with 14 additions and 4 deletions in the touched source families. The comparable row 7aa counted-gate fix changed 14 lines in its test and the prior package slot hit its 75-minute cap. The longest existing tour gate has previously taken 490–649 s. The controller owns that full run. Use the measured focused gate costs plus the milestone caps to size this run.

If the clock prevents the whole stream slice from going green, stop at green M3a. Its deadline, bounded work, partial reply and caller checks remain in force. Defer the stream arm, supervisor, and DR9 together, keep the direct counted gate, and report AC2's stream evidence outstanding. Keep M3b and AC2 pending, and park the candidate for the missing evidence. If an earlier checkpoint is incomplete, hand off the last green slice and its evidence. The following ~75 minutes cover controller reruns and a cross-family independent evaluation. Suggested budget is 45 minutes for controller evidence, 25 for evaluation, and 5 for handoff, with CI running separately where available. Prioritize a verified checkpoint over starting a new slice near a cap.

Registry reuse decisions are `none` for M1 (native Godot pipe), M2 (existing Godot drivers), M3a (existing local harness), M3b (local test supervisor), and M4 (existing bench and release workflow). No package capability changes, so the sprint-planner registry search and syntax gates for package-like work and `.ail` changes do not apply. The previously released crew and social pins are already present.

## Base audit

The only delta from design base `70c1af13` to `74eb98cf` is the design file. All named tracked implementation paths, in-repo links, fixtures, and V24 source files exist. All 399 line-listed V24 entries contain the stated call token, including exclusions and repeated calls. These are the useful corrections for execution.

- `bridge/sim_bridge.gd:327` is the pre-send drain, `:351–359` is the blocking drain, `:383–389` is write/pipe/synchronous reply, and `:250` transfers the warm buffer. The old read loop is `:557–579`, with the 2 ms sleep at `:565`. V4/V22's end at `:582` includes the next section's comment. Queue splicing and relay collection are at `:371–378`. The bridge records the projected journal at `:379–382` and tees the actual bytes at `:462–467`. `:785–807` still implements failure and teardown.
- `ui/galaxy_map.gd:985` and `demos/solar_departure.gd:171` are the two drains. The map queue is consumed at `:989–991` (`:977` enqueues cancel and `:1005` is the paused pacing assignment). The stale-commit branch is at `:1007–1013`. Refusal reporting follows at `:1014–1016`. The self-heal condition and refresh are `:1063–1065`, before auto ticks. A successful tick refreshes at `:1020`. `demos/ship_geometry_demo.gd:502–507,1187,1255–1266` and `tools/m4_ship_bench.gd:36,78,91,100–102` still point at the stated paths. In D5 the HUD call and definition at `:549,1744–1748` refer to `demos/ship_geometry_demo.gd`.
- `tests/fixtures/fake_sim.py` is present and allowlisted as a harness at `tools/python-allowlist.txt:14`. Its existing fixture modes cover silent, truncated, wrong-tick and ignore-quit paths. The cited launch override is at `tests/test_sim_bridge.gd:25` and the timeout arm is at `:308–326`. The two planned script files, `tests/test_sim_late_reply.gd` and its `.uid`, are new. No new Python files.
- The target scan using `grep -n '^[a-z-]*:' Makefile mk/*.mk` confirms all five existing names in the design. `Makefile:487,496,1297,1377,1455–1456` are `sim-bridge`, `ui`, `ship-demo-consolidation-test`, `solar-departure-test`, and `sim-pipeline-test`. `mk/script-gates.mk:1–7` describes and defines `SCRIPT_GATE`, and line 12 pins 118 ungated invocations. `late-reply-test` is a new target. `tests/test_sim_pipeline.gd:64–66` is the tight guided polling loop.
- The named designer probes for V19–V22 and V24–V25 exist in the ignored designer scratch. The SDK's `sys/pipe.h` exists. The V25 source request `h4.req.ndjson` is historical bundle evidence under iteration 108 and absent from the local tree and the cited historical scratch path. R0's `quiet2.sh` and `gate.sh` are extracted artifacts, present in ignored scratch, with their sources in the attribution doc. The adjacent design checkout is absent as V16 records, so the linked design-repo canon could only be identified by its references. The future drill wrapper, result logs and reports are generated artifacts.

### Design checks that affect implementation

- **Timing arithmetic.** 192 KiB is 196,608 charged bytes. Read and scan each count, including LF, so the nominal 81,921-byte fixture costs 163,842 work bytes, within one allowance when already readable. Two passes total at most 384 KiB = 393,216 work bytes. A 2 ms ordinary envelope fits inside 10 ms and inside the 50 ms expired-call envelope, which starts at entry and includes the ordinary pass. Reserve only one further 192 KiB. Check time between chunks, cap reads at 4,096 and scan only the remaining allowance, including when a continuously readable pipe consumes it.
- **Timing assertions.** Expiry is at the first entry at or after the 2,000 ms send deadline. V20's slowest return implies `2500 − 2239 = 261 ms`. The stated 21 ms remainder uses two separate deductions, `261 − 190 − 50 = 21 ms`. This is a conservative fixture margin, since V20 already includes scheduling gap and teardown. At a 190 ms entry delay and a 300 ms call, the total is 2,490 ms, satisfying both checks. A later entry can exceed the send window despite satisfying the per-call cap. Measure both bounds separately. The existing teardown can wait up to 1,000 ms and completed-line parsing allocates outside the I/O envelope. The 300 ms assertion applies to the cooperative timeout fixtures and the 50 ms bounds completion I/O. Use the same monotonic send anchor in code and test to avoid a sub-ms rounding error at the lower bound. Keep genuine budget failures as evidence and capture scheduler/load context.
- **Wire identity.** `sent_log` contains tick/source/intents and omits `dtau`. AC3 needs both that projection and byte-for-byte comparison of the `record_path` input lines, with an explicit nonempty intended tick sequence. Compare final world, crew, and an exercised refusal as separate checks.
- **Blocking callers.** `new_game()` discards the return from `drain()` and currently falls through to `_write()` when that drain closed the pipe. Preserve the anchored timeout and return false before writing on a closed bridge. Preserve the existing new-game reset when the child stayed live after a nonfatal response. Keep `send()` short-circuiting and keep `stop()`'s cleanup.
- **Watchdog recipe.** `GODOT_SIM` starts with a shell environment assignment. When it follows the Python supervisor as argv, forward it via `env $(GODOT_SIM)` so Python starts `env` and Godot gets the pinned runtime. Use doubled `$$` in the Make ERE. The new Godot process group needs its own guaranteed teardown on external signals because the outer script gate supervises a different group.
- **D-147 evidence.** The suggested `&&` bench chain skips the +3 s quiet check if the bench returns 2 for a genuine MISS. Capture bench rc, always take the timed post reading, then classify. The GPU measurement is a follow-up and Mark's approval is the merge gate.

## Base gate evidence

All commands ran serially on unchanged HEAD with Godot 4.7.2 and AILANG v0.56.1, with `AILANG=runtime/bin/ailang` and the pinned runtime first on PATH. Wall times include imports where the target depends on them. Each command was externally bounded to 590 s with a 2 s termination grace. A standalone process-table query is denied here. The counted bridge, pipeline and consolidation tests completed with their own summaries. A counted Godot result requires its own summary and zero `SCRIPT ERROR` lines. Import is a setup command and has no test summary.

| Command | Wall | Base result |
|---|---:|---|
| `make import AILANG=runtime/bin/ailang` | 2.88 s | **SETUP**, rc 0. Import completed, rc 0. Godot logged base editor settings and catalogue CSV import noise. |
| `make sim-bridge AILANG=runtime/bin/ailang` | 91.90 s | **PASS**, rc 0. sim bridge: 110 passed, 0 failures |
| `make sim-pipeline-test AILANG=runtime/bin/ailang` | 56.14 s | **PASS**, rc 0. sim-pipeline: 8 passed, 0 failures. Guided voyage 510 steps in each run, both arrived. |
| `make ui AILANG=runtime/bin/ailang` | 10.92 s | **UNINFORMATIVE UNDER SANDBOX**, rc 2. Comms station 42/0. Earth Feed printed 70/0 and then the recipe failed on SCRIPT ERROR from a denied user://earth_feed_test_cache directory and null store_buffer at tests/test_earth_feed.gd:319. Galaxy-map script did not run. |
| `make ui AILANG=runtime/bin/ailang (temp user-directory env retry)` | 10.49 s | **UNINFORMATIVE UNDER SANDBOX**, rc 2. Retry with XDG_DATA_HOME, XDG_CONFIG_HOME, XDG_CACHE_HOME and CFFIXED_USER_HOME pointing to writable temp storage produced the same Earth Feed failure. |
| `make -o earth-feed-test ui AILANG=runtime/bin/ailang` | 52.13 s | **UNINFORMATIVE UNDER SANDBOX**, rc 2. Diagnostic with only Earth Feed skipped. Comms station 42/0, beams 29/0, comms history 37/0, reason card 107/0. Map 197/6 and SCRIPT ERROR at tests/test_galaxy_map.gd:322 because user://names_mismatch.json could not be written. Its other failed assertions depend on the denied user://test_galaxy_map_input.ndjson. |
| `make solar-departure-test AILANG=runtime/bin/ailang` | 592.28 s | **CAPPED**, rc 124. All seven stops reached, no failure or SCRIPT ERROR in test output through the cutoff. The outer bound stopped the follow-on skip-stage fixture before a counted summary. Controller runs the full gate on the native host. |
| `make ship-demo-consolidation-test AILANG=runtime/bin/ailang` | 11.87 s | **PASS**, rc 0. ship-demo-consolidation: 18 passed, 0 failures |
| `make script-gate-lint AILANG=runtime/bin/ailang` | 1.30 s | **PASS**, rc 0. 297 scripts, 179 gated, 118 on baseline, 40 includes, 41 makefiles and 9 prerequisite pairs |
| `make python-guard AILANG=runtime/bin/ailang` | 0.79 s | **PASS**, rc 0. python-guard: ok (25 allowlisted, 0 awaiting AILANG port) |
| `make uid-guard AILANG=runtime/bin/ailang` | 0.15 s | **PASS**, rc 0. uid-guard: ok (495 .uid files) |
| `make late-reply-test AILANG=runtime/bin/ailang` | 0.13 s | **ABSENT**, rc 2. No rule to make target late-reply-test. The sprint adds the recipe. |
| `test -z "$(git diff --name-only 74eb98cf...HEAD -- sim/)"` and `git diff --name-only 74eb98cf...HEAD` | 0.05 s | **PASS**, rc 0. Empty base diff. |

For an informative existing base gate, require the same success predicate on the candidate. A known base failure measures the base or its environment, so log both sides in a comparable setup and have the controller investigate differences. Mark process-table or sysctl denial as **UNINFORMATIVE UNDER SANDBOX**. The executor can use named behavior and byte checks for progress, with native process cleanup and wall-time verdicts owned by the controller. Full UI belongs to the controller because of the recorded sandbox write failures.

**Sizing from one control per target.** The passing executor controls (import, bridge, pipeline, consolidation, lint and Python guard) total 164.88 s. The new fixture has no base runtime. Budget 30 s provisionally for one complete fixture run including import and measure the first green M3b run before drills. This puts one focused control set at about 3.25 min. The requested allowance is `2 × (0 executor drills + 1) × 3.25 + 20 = 26.5 min`. The milestone caps leave the balance of 75 minutes for test-first fixture construction, repeated checkpoint gates and debugging. All eight gate-running mutations belong to the controller, whose separate fixture reserve starts at `2 × (9 drills + 1) × 0.5 = 10 min` and is recalculated from one measured native positive. The estimate includes DR6, which exits before make. The long or sandbox-affected tour and UI controls are outside the executor estimate.

## Milestone gates and order

Run from the root with the pinned runtime. For a fresh clone run `make import AILANG=runtime/bin/ailang` first. Use `bounded 590 make …` for commands in the executor (helper below). Capture the named red witness before each implementation or fixture edit, then run that milestone's positive gate set. The new test reports one counted outcome per arm, using `ok <arm>` or `FAIL <arm>: <detail>`, and terminates with `sim-late-reply: N passed, F failures`. Tests continue through ordinary failures after bounded cleanup. Parse errors or a missing summary do not count as a red witness.

### M1 — Framing and deadline | 215 LOC | 26 min

Files are `bridge/sim_bridge.gd` (~130), `tests/fixtures/fake_sim.py`, `tests/test_sim_late_reply.gd`, its `.uid`, and `Makefile` (~85 together). AC1, AC2's silent and blocking paths, AC5 bridge.

1. Add the test entry point, counted direct `late-reply-test: import` recipe beside `sim-pipeline-test`, fixture `slow_step 120` and three arms. Use a method-existence guard, a dynamic call and local expected result codes until the new API exists. Report named failures while `drain_tick()` is absent. For blocking calls, run the direct-send witness on the old bridge before the deadline edit. Add the closed-pipe new-game branch witness after the named red, since the base new-game branch can emit an engine write error. Preserve the fixture's existing `MODE [DUMP_PATH]` positional callers when adding optional arguments, and keep hello/new_game immediate.
2. `late_bound` checks ≤10 ms for each pre-expiry pending poll, at least one skip, same pending tick/world/journal/wire count, exact counter increments (1 and 50) and one eventual `stepped`. Subsequent success and idle polls keep the counters fixed. The same 120 ms fixture reaches ≥100 ms in the immediate blocking-drain positive control.
3. `late_timeout` uses `silent_step`, deadlines at `t_send + n × 50 ms` and an independent 3,000 ms arm cutoff with the named failure. Verify each pending boundary, the first expired call's failure with `step_timeout`, child gone, [2,000, 2,500] ms since send, and ≤300 ms from call entry. `late_send_during_inflight` calls public `send()` at about 1,900 ms, verifies entry before 2,000 ms, the same send-to-return window, and exactly one input on the wire. Add the equivalent closed-pipe guard check for `new_game()` within that arm.
4. Implement one incremental framing/parse consumer with cursor and remaining combined allowance. Scan buffered data first, preserve unread bytes on yield, and consume non-JSON lines under the same budget. Test liveness after readable data and recheck the pipe if it went empty just before observing child exit. Keep complete/EOF/bad/pending distinct and let the existing parser and `_finish()` decide response validity. Reset cursor and buffer together in cleanup and transfer them together in warm adoption.
5. Implement the 2 ms ordinary poll and the fresh-byte-only 50 ms completion from expired call entry. Decouple a per-pass byte count from the progress timestamp. A pre-expiry call yielding pending returns late even if it just crossed the deadline. On the first expired call, apply complete replies before timeout and clear in-flight state before callbacks. Use `send_ms_total` for poll elapsed time, preserving historical aggregation for the separate blocking drain. Stamp `_inflight_at` immediately before writing the serialized pipelined input. Anchor the blocking drain before clearing in-flight state and keep synchronous hello/new-game/new-input budgets. Retain the exact source anchors in the drill table.

Install the direct recipe at M1. M3b replaces only its command prefix with the supervised form.

```makefile
.PHONY: late-reply-test
LATE_REPLY_LOG ?= $(SCRATCH)/late-reply.log
late-reply-test: import
	@$(SCRIPT_GATE) late-reply-test $(LATE_REPLY_LOG) 600 '^sim-late-reply: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_sim_late_reply.gd
```

| Command | Expected result |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang` | `sim-late-reply: 3 passed, 0 failures` |
| `make sim-bridge AILANG=runtime/bin/ailang` | `sim bridge: 110 passed, 0 failures` |
| `make script-gate-lint AILANG=runtime/bin/ailang` | `script-gate-lint: ok` with 118 on the baseline and all 9 prerequisite pairs intact |

### M2 — Boundary callers | 47 LOC | 19 min

Files are `ui/galaxy_map.gd`, `demos/solar_departure.gd`, and `tests/test_sim_late_reply.gd`. If needed for AC4, touch the guided loop in `tests/test_sim_pipeline.gd` here so M2 ends green. AC3 driver arms, AC4 and AC5.

1. Add `late_map_boundary` and `late_tour_boundary` first. With a delayed heartbeat pending, require benign true, no send, unchanged world and queued actions, and subsequent progress. The old blocking boundaries must fail the skip/time or no-send checks by these names. Test the real driver entry points with minimal valid fixture state and record enough context to tell whether a send occurred. For the tour check `failed` and an unchanged dwell/pending decision. For the map check no error and queued intent survives until a tick sends.
2. Replace both entry drains. On `DRAIN_LATE` return true before consuming queues, tour dwell, arrival, interlude or pacing decisions. Keep existing failure reasons and the synchronous path for intent-bearing ticks. Leave host cadence and world application on the existing path.
3. Run real-sim equivalence directly after the switch. If the guided loop spends its attempt cap on pending polls, pace only its pipelined late iterations at the existing boundary cadence. Use the late counter delta to identify those iterations. Keep the summary, journal/world/crew checks and synchronous run. At the base's 510 equivalent steps, even pacing roughly one late iteration per useful step adds about 26 s. Retain the attempt cap and clock evidence.

| Command | Expected result |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang` | `sim-late-reply: 5 passed, 0 failures` |
| `make sim-pipeline-test AILANG=runtime/bin/ailang` | `sim-pipeline: 8 passed, 0 failures`. Both guided runs arrive and journals/worlds match |
| `make ui AILANG=runtime/bin/ailang` (controller) | All UI prerequisites and `galaxy map: 205 passed, 0 failures`. Use the base setup above. |
| `make solar-departure-test AILANG=runtime/bin/ailang` (controller) | `solar-departure: 134 passed, 0 failures` in the historical full run |
| `make ship-demo-consolidation-test AILANG=runtime/bin/ailang` | `ship-demo-consolidation: 18 passed, 0 failures` |

### M3a — Identity, EOF and healthy over-capacity reply | 55 LOC | 13 min

Files are the existing Python fixture and `tests/test_sim_late_reply.gd` from M1. AC2 remaining cooperative fixture paths and AC3 identity.

1. Add `late_order_identity`, `late_child_exit` and `late_partial_reply` before their fixture behavior. With the old fixture these must fail named preconditions (no exercised refusal, child stays live, no split payload). Ensure a failed precondition terminates the arm promptly and still leaves a counted Gate result.
2. Drive a 70 ms synchronous/pipelined matched pair with exactly the same requested intent actions and heartbeat `dtau`, a witnessed skip before the intent flush, and a deterministic nonempty refusal and crew witness. Compare raw input lines and the projection plus final world/crew/refusal. Assert the intent tick number and that an intent tick still completes synchronously.
3. Add `reply_then_exit` and an empty-exit control. Wait boundedly for child exit, require the final buffered reply applied once and no error, and require `child_eof` in the empty control. Implement `big_reply` with exactly 81,921 UTF-8 bytes including LF, first flushed 69,632, then after 10 ms the remaining 12,289. Verify an incomplete progressing poll, one application by the first scheduled boundary after the fixture's second-flush marker, and a fresh fixture with no polling for 2,500 ms that succeeds via one delegated completion. Stamp the marker immediately after the final flush with system time and use monotonic time for the deadline, elapsed time and schedule. Reset paths per arm. Set readiness before the over-capacity write, so waiting for readiness cannot deadlock the writer. Use a test subclass to count the completion-helper call and delegate to the production implementation on both normal and stall paths.

| Command | Expected result |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang` | `sim-late-reply: 8 passed, 0 failures` |
| `make python-guard AILANG=runtime/bin/ailang` | `python-guard: ok` |

### M3b — Newline-free stream and independent watchdog | 90 LOC | 17 min

Files are `tests/fixtures/fake_sim.py`, `tests/test_sim_late_reply.gd`, and `Makefile`. AC2 streaming, AC4 rerun and DR9 handoff.

1. Add `late_stream_no_newline` first, with a bounded readiness and overall arm cutoff. Require readable bytes, persistent partial data and a monotonic scan cursor. Check ≤10 ms each pre-expiry, one completion call on the first expired boundary with fresh bytes, a fail with `step_timeout`, child cleanup and both timing bounds. Fail by name on the unextended fixture. Add a flushed, paired begin/end marker per call, with entry age/result/elapsed and an increasing call index. Run the stream arm first.
2. Add the fixture which establishes readiness and streams 4,096-byte newline-free chunks until teardown. It should keep attempting writes across the send deadline. Handle broken pipes and stop on teardown. Start the watchdog mode before opening any legacy fixture dump argument.
3. Supervise Godot as a separate process group with a monotonic timer and a 45 s overall limit for the fixture suite. Read stdout/stderr without blocking on a partial line, forward logs/status, and pair the markers by call index. Check the pre-expiry 10 ms durations and first expired return independently. Kill and reap the group at 300 ms if a begun call has no end and print `FAIL late_stream_no_newline: drain_tick watchdog`. If an end arrives with a measured violation, report this arm's watchdog failure and leave ordinary subsequent arms runnable. In particular DR3 must still reach `late_timeout`'s own arm cutoff. On SIGTERM, SIGINT, SIGHUP, overall timeout or exception, terminate the inner group and reap it. The outer script gate cannot clean up the separate group on its own. Confirm cleanup on both normal exit and timeout. Include the fixture PID with the stream trace so the controller can check whether Godot's bridge child survived either route. Use the existing harness and standard library only. Leave enough margin before the outer deadline for its signal handlers to finish reaping.
4. Replace the direct prefix with `-- python3 tests/fixtures/fake_sim.py poll_watchdog env $(GODOT_SIM) --headless --path . --script tests/test_sim_late_reply.gd`. Keep `LATE_REPLY_LOG ?= $(SCRATCH)/late-reply.log` as a recipe override for drills, the `import` prerequisite, the 600 s `SCRIPT_GATE` timeout and the ERE `'^sim-late-reply: [1-9][0-9]* passed, 0 failures$$'` in the Makefile. The independent watchdog enforces its shorter caps. Keep the script gate ratchet at 118.
5. Deliver the Godot-generated `tests/test_sim_late_reply.gd.uid` alongside its script. The executor has no Git writes. Controller stages/commits both in the same commit, then verifies `make uid-guard`. The guard reads the index, so also check the sidecar exists in the executor output before handoff.

| Command | Expected result |
|---|---|
| `make late-reply-test AILANG=runtime/bin/ailang` | `sim-late-reply: 9 passed, 0 failures`, including `ok late_stream_no_newline` |
| `make sim-pipeline-test AILANG=runtime/bin/ailang` | `sim-pipeline: 8 passed, 0 failures` |
| `make script-gate-lint AILANG=runtime/bin/ailang` | `script-gate-lint: ok`, 118 ungated, 9 prerequisite pairs |
| `make python-guard AILANG=runtime/bin/ailang` | `python-guard: ok` |
| `make uid-guard AILANG=runtime/bin/ailang` (controller after staging) | `uid-guard: ok (496 .uid files)` with the new test UID |

## Controller acceptance and independent evaluation

Run outside the executor sandbox on the patch proposed for review. Keep raw logs, elapsed durations, rc, exact revision and target summaries. Re-run the targeted positives above, including `late-reply-test` with native monotonic timing, child liveness/reaping and a recorded host load. Establish one positive late-reply control before any mutation and one after restoration. Use a comparable native base run for a sandbox-affected or capped existing gate. Keep the candidate and base separate while comparing the scripted journal. The executor leaves all JSON `passes` fields false. The controller sets fields only when their evidence is green.

| Controller command | Required evidence |
|---|---|
| `make import AILANG=runtime/bin/ailang` | Fresh-clone import before scripts, with no script load errors |
| `make ui AILANG=runtime/bin/ailang` | All prerequisites and `galaxy map: 205 passed, 0 failures` without `SCRIPT ERROR`. Run with writable Godot data on base and candidate. |
| `make solar-departure-test AILANG=runtime/bin/ailang` | `solar-departure: 134 passed, 0 failures` in the historical full run. Use the target's native deadline and compare against a native base if the planner cap was reached. |
| `make ci-fast AILANG=runtime/bin/ailang` | Whole fast tier green for the candidate being reviewed. Keep default relative `SCRATCH`. Its `deps` recipe restores lock files via Git, so use the controller checkout. |
| `make strict AILANG=runtime/bin/ailang` | Zero exit, strict VM controls match interpreter/closed form, and counted codec/digest checks pass. Confirm the candidate diff has no `sim/` changes. |
| `make parity AILANG=runtime/bin/ailang` | `replay: 1 cases, all identical` for `diag_thrust600` |
| `make replay AILANG=runtime/bin/ailang` | `replay: 12 cases, all identical` with the existing tracked goldens |
| `make playthrough-time AILANG=runtime/bin/ailang` | `playthrough-time=PASS` and the design's ≤360 s scripted proxy |
| `make playthrough SCRIPT=tests/playthrough_min.json AILANG=runtime/bin/ailang` | `playthrough: N passed, 0 failures` and no `SCRIPT ERROR`. Compare the recorded `.godot/tmp/playthrough/session.ndjson` bytes between base and candidate in the same default AI mode, then use AC8's replay checks |
| `make uid-guard AILANG=runtime/bin/ailang` | `uid-guard: ok` and the new test plus its tracked sidecar in the candidate |
| `test -z "$(git diff --name-only 74eb98cf...HEAD -- sim/)"` and `git diff --name-only 74eb98cf...HEAD` | Empty sim diff and only the scoped implementation/harness/Make files and two planning artifacts. Expect the new test and its UID. The optional guided-equivalence pacing edit belongs to M2. |
| DR1–DR9 below | Proven mutations, named behavioral failures, restored sources and post-drill green control |

Collect the named strict/parity/replay logs from the fast tier if it runs those exact targets on the candidate with the same settings. If any evidence is missing, run the individual target outside the sandbox with a controller deadline. Do not start overlapping jobs that share `.godot/tmp`. Schedule wall-time and stream checks without competing heavy jobs. The independent evaluator (a different model family from the executor) inspects the exact candidate, the base/after comparisons, deadline edge cases, queue/refusal and stepped-signal behavior, and the controller drill logs. Apply the project evaluation gate of ≥70/100 and resolve blocking findings before assigning passes or progressing the parked PR. The long or native-only controller commands, the new behavior and drills have no pre-implementation result from this planning run.

## Controller mutation drills

Perl matched once on the eight specified source anchors and zero times for DR6 in the planner's literal-text check. The wrapper's scratch self-check preserved rc 0/2/3 and restored the source. It rejected a parse error and a wrong arm name with rc 1. Run the Godot mutations only after implementation.

Use a disposable implementation checkout. Bootstrap with `make import AILANG=runtime/bin/ailang` before the fresh-clone control. Each expression is tied to a literal source fragment below. Keep those fragments and indentation so the substitutions match once. The DR6 expression must match zero times. Keep all diagnostics from the wrapper and use a fresh per-drill gate log.

| Drill | File | Exact Perl substitution | Source anchor and expected evidence |
|---|---|---|---|
| DR1 | `bridge/sim_bridge.gd` | `s/^(\t\t)if can_skip:\n(\t\t\tsend_ms_total\b)/${1}if false:\n$2/m` | Two tabs before `if can_skip:`, next line three tabs then `send_ms_total`. Red `late_bound`. |
| DR2 | `bridge/sim_bridge.gd` | `s/^(\t\t\t)return DRAIN_LATE$/${1}_inflight = -1\n${1}return DRAIN_LATE/m` | Three tabs before `return DRAIN_LATE`. Red both `late_bound` and `late_order_identity`. |
| DR3 | `bridge/sim_bridge.gd` | `s/^const STEP_LATE_AFTER_MS := 2000$/const STEP_LATE_AFTER_MS := 1000000/m` | Exact constant line. Red `late_timeout` at its own `FAIL late_timeout: 3000 ms wall bound` cutoff. |
| DR4 | `ui/galaxy_map.gd` | `s/^(\t)if d == SimBridge\.DRAIN_LATE:$/${1}if d == SimBridge.DRAIN_FAIL:/m` | One tab before `if d == SimBridge.DRAIN_LATE:`. Red `late_map_boundary`. |
| DR5 | `bridge/sim_bridge.gd` | `s/^## O3 \(row 7av, D-172 C\):/## O3 (row 7av, D-172 C, drill):/m` | Exact comment prefix `## O3 (row 7av, D-172 C):`. Green control, nine arms and one gate OK. |
| DR6 | `bridge/sim_bridge.gd` | `s/NO_SUCH_TEXT/x/` | Absent token. Exit 3 before make. |
| DR7 | `bridge/sim_bridge.gd` | `s/^(\t)var deadline := mini\(now \+ 2000, _inflight_at \+ STEP_LATE_AFTER_MS\)$/${1}var deadline := now + 2000/m` | Exact blocking deadline line in `drain()`. Red `late_send_during_inflight`, near 3,900 ms from the heartbeat. |
| DR8 | `bridge/sim_bridge.gd` | `s/^(\t\t)if r\.new_bytes > 0:$/${1}if false:/m` | Two tabs before `if r.new_bytes > 0:` in `drain_tick()`. Red `late_partial_reply` on resumed healthy reply. |
| DR9 | `bridge/sim_bridge.gd` | `s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}poll_reply(0x7fffffff, 0x7fffffffffffffff)/m` | One tab then `var r := poll_reply(POLL_PASS_BYTES, poll_until)` in `drain_tick()`. Red `late_stream_no_newline` from the external watchdog. |

The portable command bound below is suitable for the local gates and each drill. Define `bounded` in Bash before using it. In the drill script place the same function before its invocation. A canceled or expired command receives TERM and then KILL after a short grace. The inner watchdog also handles signals because its process group is separate.

```bash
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
```

Append this drill body after the function in a scratch shell script. Invoke with explicit absolute `ROOT`, repo-relative file, `red` or `green`, one literal expression from the table, and the required FAIL names. DR6 uses `green` with no labels. The controller expects rc 2 for a witnessed red, 0 for DR5 and 3 for DR6. Run each independently and check its rc even when the previous drill returned its expected red. A failure to run make or a top-level timeout is not a witnessed red.

```bash
set -u
ROOT=${1:?absolute ROOT}
FILE=${2:?relative FILE}
EXPECT=${3:?red or green}
EXPR=${4:?perl substitution}
shift 4 || exit 1
case "$ROOT" in /*) ;; *) exit 1 ;; esac
F="$ROOT/$FILE"
test -f "$F" || exit 1
mkdir -p "$ROOT/.godot/tmp" || exit 1
T=$(mktemp -d "$ROOT/.godot/tmp/m47av-o3.XXXXXX") || exit 1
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
        test "$(grep -c '^sim-late-reply: 9 passed, 0 failures$' "$L")" -eq 1 || exit 1
        test "$(grep -c '^script-gate: late-reply-test ok: sim-late-reply: 9 passed, 0 failures (' "$T/make.log")" -eq 1 || exit 1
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

For DR9 require an independent watchdog failure line with prefix `FAIL late_stream_no_newline: drain_tick watchdog`. In a budget cut ending at M3a, use 8 in the DR5 green assertions and record DR9 as pending. The controller can run DR1–DR8 against the direct gate. Do not reclassify the skipped stream evidence as green.

## M4 — Parked for Mark | 5 code LOC plus record | later

Files are `tools/m4_ship_bench.gd`, the design's AC11 report, and one `changelogs/unreleased/` fragment. The candidate from this slot omits the counter print and associated M4 report/fragment. Keep the full AC9 file-set record and AC11/AC12 pending until their scope lands. Controller verifies the in-slot file set and keeps this explicit deferral in the handoff.

1. Add the expected output witness first, `^bench-bridge: late_skips=[0-9]+ late_ms_total=[0-9]+$`, which the uninstrumented driver lacks. Snapshot counter values at the start of measured transit and emit their deltas at the end. Require `late_ms_total == 50 × late_skips`. Use the same sampling, validity, thresholds, and exit codes.
2. On the GPU rig, extract the attribution R0 predicate and verify its recorded SHA-256. Run `sh .godot/tmp/7av/bin/quiet2.sh`, then `make bench SCENE=bridge AILANG=runtime/bin/ailang` on a valid precheck, save the bench rc, then `sleep 3` and `sh .godot/tmp/7av/bin/quiet2.sh` even after a MISS. Preserve pre/post `=> YES`, the docked-control p99 ≤16.7 ms, transit frame-ms and slow-frame counts, the new counter line, and the verdict. Read the driver's verdict to distinguish invalid control, counted MISS and counted transit p99 <16.7 ms. The outer Make rc alone cannot distinguish the two failure outcomes. The GPU evidence can follow merge. If the bench edit is added to the parked PR, run the applicable final checks on that revision.
3. Park the reviewed PR for Mark. The authorized maintainer's later review build is `make publish-dev` from the prepared PR clone and Mark installs via `tools/install_review_build.sh --dev`. Record the date and Mark's approval before merge under D-172 C. The executor and this planning run have no M4 build or publication step.
