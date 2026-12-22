# M4.6 row 7bk: `late-reply-test` holds under load

**Status:** Planned. Mission iteration 145, designer, unattended. Revision 2 (quorum round 2 fixes A and B, narrow-refinement carve-out). Routed under [D-172 C](../../stapledon-mission.md#decision-ledger) and D-180 default A (V2). · **Release:** R1 · **Milestone:** M4.6, queue row 7bk (clause 4, the merge gate for row 7av O3) · **Priority:** P1, which blocks the merge of draft PR #511<br>
**Implements:** row 7bk ("Make `late-reply-test` load-robust before O3 (PR #511) merges", V2). This is test hygiene inside the approved sprint `R1-7AV-O3-LATE-REPLY` ([design](m4-7av-o3-late-reply.md), [sprint](m4-7av-o3-late-reply-sprint.md)); guardrail D-88 applies. It serves the same design-repo milestone as O3: R1 foundations M4.6 ([roadmap/r1-foundations.md](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r1-foundations.md)). Physics: none. The row changes no formula, shader, golden or sim file, so the [relativity spec](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md) is not touched.<br>
**Depends on:** O3 as built on `mission/stapledon-iter144` at `eac6bf4b` (V1). That includes its judged evaluation (Sonnet, 86, PASS, with M3 and M6 surviving, V15), the iteration-144 load measurement (V3) and drills DR1–DR9 (V19).<br>
**Estimated:** ~240 tracked LOC: M1 ~95, M2 ~95, M3 ~50. Of these, 4 lines are in `bridge/sim_bridge.gd` (a behaviour-identical seam, M3). The rest is in the test, the allowlisted fixture harness and the Makefile.

## Game vision alignment

Scored with the `game-vision-designer` feature-validation method. `../stapledons-design/vision/core-pillars.md` is not readable in this sandbox (V27, rc 1). As in O3, the [iteration 109 pillar table](m4-7av-sortedjson-keyed-sort.md#game-vision-alignment) is the local reference.

| Pillar | Relevance | Score | Alignment |
|---|---:|---:|---|
| Choices Are Final | 0 | 0 | No choice, refusal or intent path changes. `late_order_identity` keeps asserting the byte-identical input stream. |
| The Game Doesn't Judge | 0 | 0 | No text or dialogue change. |
| Time Has Emotional Weight | 0 | 0 | Pacing, dtau and the drop-not-carry rule (O3 OQ1, D-180 A) are unchanged. |
| The Ship Is Home | + | 0 | No player-visible change from this row. It unblocks O3's +1 (the decision-day hitch leaves the frame) by making its merge gate trustworthy. |
| Grounded Strangeness | 0 | 0 | No content change. |
| We Are Not Built For This | 0 | 0 | No crew or sim change. |
| Hard sci-fi authenticity (spec) | 0 | 0 | No physics, shader or sim change (AC9). |
| **Net** | | **0** | **Go.** No pillar is negative. The row is neutral test infrastructure that gates a +1 feature. Under D-88 it does not stop for Mark. |

## Problem

The O3 merge gate is `make late-reply-test`. Mark does not want gates that go red because the host is busy, not because the code is wrong. Merges are judged headless and quick on whatever host is free (CLAUDE.md "Merges"). This gate goes red on a busy host when the code is correct:

1. **Measured, iteration 144, on `05ab94b4`.** At 1-min load 6–7.5 the gate was green 8 of 8. With 16 busy `yes` workers (load 11.7–25.6), 3 of 4 runs were red (V3). The red lines were:
   - `late_stream_no_newline`: pre-expiry polls took 29 210, 15 784 and 16 057 µs against a fixed 10 000 µs bound. Both the arm (`tests/test_sim_late_reply.gd:408`) and the watchdog (`tests/fixtures/fake_sim.py:74`) enforce that bound (V8, V9).
   - `late_partial_reply`, stall case: once it returned `result=-1 … completions=1 … error=step_timeout`. The completion path was taken and the reply did not arrive within the 50 ms `REPLY_COMPLETION_US` window (`bridge/sim_bridge.gd:357, 401`, V10).
2. **The poll bound is a constant, while the delay it measures grows with load.** The schedule puts call *i* at `sent + i × 50 ms` (`:391, :416`, V4). Each red call began late: 26 260, 14 057 and 15 657 µs after its boundary. Each then took 1.03–1.12 × that lateness (V4). The 10 ms bound is measuring the host's scheduler as well as the bridge.
3. **The stall case needs two child wakes plus a fixed 10 ms gap inside a 50 ms window.** The fixture writes 69 632 bytes, which is more than the 65 536-byte pipe, and blocks. When Godot drains the pipe, the fixture wakes and finishes the write. It then sleeps `select.poll().poll(10)` before writing the last 12 289 bytes (`fake_sim.py:123–135`, V11). Under contention those wakes alone can use up the window. The production window did what its contract says.
4. **A red run leaves no evidence.** `tools/script_gate.sh` writes the command's output to `$log` with `>` (V6). `LATE_REPLY_LOG` defaults to `.godot/tmp/late-reply.log` (V5). The judge's red run was overwritten by the next run ("failing arm not captured", V15).
5. **Two judge mutations survive** (V15):
   - **M3:** "remove second get_buffer after dead child" (`bridge/sim_bridge.gd:667`, V12). No arm reaches the gap between the empty read (`:664`) and the liveness check (`:665`). `late_child_exit` waits for the child to exit before it polls (V29). In `reply_then_exit` the reply is already in the pipe, so the first read is not empty. In `empty_exit` both reads are empty. M3 changes neither result.
   - **M6:** "remove `_line_scan_at=0` in `_cleanup`" (`:928`, V13). Nothing checks the cursor after teardown. Nothing restarts a bridge object whose cursor ran past the next reply's first newline. `main.gd` keeps one `SimBridge` member and calls `start()` on it from four route functions (V22), so the stale cursor is reachable in principle.

Today `late-reply-test` is not reached by `make test` or `make ci-fast` (V7). It is a targeted gate, run by the executor and controller, so whoever runs it at merge time gets its load sensitivity. The row text notes that the nightly host reaches load 10–13. At load 10.7 this designer's baseline already had a pre-expiry poll at 8 246 µs (V16), 82 % of the bound.

## Goals and non-goals

**Goals.**
- (a) Replace every load-sensitive upper bound with one derived from a stimulus measured in the same run. The stimulus must be independent of the code under test. Each derived bound must still turn a known blocking drain red at any load (D1, drills DR10, DR11 and DR17).
- (b) Make the stall arm deterministic. The fixture holds the reply's tail until the production completion path asks for it. The test lets production read only after it has confirmed the whole tail is readable with at least `MIN_BUDGET_US` of production's unchanged window left. Such an attempt is a valid control and must apply the reply, at any load. An attempt whose setup missed is inconclusive: the test bypasses production's reader on it (it never calls `super`), logs it, tears the bridge down and retries, and it never counts as a pass. Every attempt, whatever its class, is held to O3's 300 ms call-entry limit, measured through `drain_tick()`'s return. No timeout is excused (D2).
- (c) Keep every red run's log under a unique name, with load and head, and print where it is (D3).
- (d) Give M3 and M6 one named check each (D4).
- Keep O3's behaviour contract intact. A dead sim fails `step_timeout` 2000–2500 ms after the send. There is no second blocking wait (now asserted directly, DR14). The sent-input stream stays byte-identical. DR1–DR9 stay red by name.

**Non-goals.**
- No change to `REPLY_COMPLETION_US`, `POLL_RETRY_US`, `POLL_PASS_BYTES`, `STEP_LATE_AFTER_MS` or any drain logic. The only production edit is the M3 liveness seam (D4), which behaves identically.
- No change to O3's AC2 contract windows: [2000, 2500] ms from send, 300 ms from call entry, and 50 ms completion.
- No change to the sim, shaders, physics or `tools/script_gate.sh`. No new Python file (`fake_sim.py` stays an allowlisted *harness*, V20).
- `late-reply-test` does not join `make test` or `ci-fast` here (OQ1).

## Design

### D1. A derived poll bound (goal a, milestone M1)

**Stimulus.** The stimulus is the wake lateness of the test's own sleeps. `_wait_until(at)` (`tests/test_sim_late_reply.gd:78–80`, V25) sleeps in chunks of at most 2 ms. When it actually slept (`at` was still in the future at entry), it records `lateness = now_after − at` in a run-wide sample list. A wait whose target had already passed records nothing. That way a slow bridge call, which pushes the next boundary into the past, can never feed its own bound. This is the same thread, the same process and the same run as the call it bounds. It contains no bridge code, so a regression in `drain_tick` cannot inflate its own allowance.

A baseline built from the bridge's own idle-poll cost was rejected for that reason. A mutation that adds a 30 ms sleep to every skipped poll (DR12) would raise such a baseline to about 30 ms and the bound to about 60 ms. Clamped to the 50 ms ceiling, that still passes a 30 ms block. The idle poll is still measured, but as a *checked* sample, not as the stimulus (the calibration arm below).

**Bound.** For pre-expiry call *i*:

```
S_i     = max(L_i, Q90)            L_i: lateness of the sleep just before call i (0 if none)
                                   Q90: the ceil(0.9·n)-th smallest of the n samples so far
bound_i = min(CEILING, max(FLOOR, K × S_i))
FLOOR   = 10 000 µs                CEILING = 50 000 µs                K = 2
```

- **FLOOR, 10 ms, is today's bound.** It was green 8 of 8 at load 6–7.5 (V3) and in all 11 controller and drill runs at normal load (V26). On a quiet host the gate is exactly as strict as now.
- **K = 2.** The worst ratio of poll time to the same call's lateness among the iteration-144 reds was 1.12 (V4). Doubling leaves 1.71×, 1.78× and 1.95× headroom on those three calls: 29 210 ≤ 50 000 (clamped from 52 520), 15 784 ≤ 28 114, 16 057 ≤ 31 314. Q90 covers a call preempted *during* the poll when its own wake was punctual: it tracks the run's load level without letting one outlier (V16 saw a single 48 963 µs wake at load 18) loosen every later call.
- **CEILING, 50 ms, is one tick slot.** That is `SimBridge.TICK_BOUNDARY_MS` (`:358`) and the 20 Hz boundary O3 exists to protect. No load can let a pre-expiry boundary hold the frame for a whole slot. The largest poll seen under 16 workers, 29.2 ms, is 1.7× below it.

**What the bound still catches** (drill table below):
- At any load, every pre-expiry wait of 50 ms or more turns red. That includes:
  - DR10: the boundary blocks until the 2000 ms deadline;
  - DR11: a 100 ms wait;
  - the fixtures' 70 and 120 ms replies;
  - a real decision day's 73–85 ms reply.

  A test that cannot tell a 2000 ms blocking wait from a slow poll cannot pass: DR10 is red by the timing assertion itself (`late_timeout: pending poll … elapsed_us=` ~2 000 000).
- On a host whose run has S < 15 ms, a 30 ms sub-slot stall turns red (DR12). Resolution degrades with measured load to the 50 ms ceiling and never past it. The per-run `late-reply stimulus:` line records which regime a run was in.
- Independently of Godot, the watchdog enforces its own FLOOR ≤ bound ≤ CEILING. A test edit that loosens the bound past 50 ms is caught outside the process (DR17). The watchdog's witness line gains `bound_us=<b>`.

**Where it applies.** The fixed bounds are replaced at five sites (V8):
- `late_bound` `:102`;
- `late_timeout` `:135`;
- `late_map_boundary` `:204`;
- `late_tour_boundary` `:240`, where the first call follows no sleep, so L = 0 and the bound is Q90-driven;
- `late_stream_no_newline` `:408`.

Each timing FAIL detail appends `bound_us=<b> late_us=<L_i>`.

**Calibration arm `late_poll_stimulus`.** This runs first, before the stream arm, so the first stream call already has n ≥ 20 samples.
- Use fixture `slow_step 1100`. Send one pipelined heartbeat.
- Then run 20 boundaries at `sent + n × 50 ms` (n = 1…20, all before the 1100 ms reply). Each one sleeps (recording a sample), then times `drain_tick()`. Each must return `DRAIN_LATE` with the tick still in flight, within `bound_n`.
- Continue the schedule until the reply applies, which must happen by `sent + 1300 ms`: `DRAIN_OK`, tick 1, `stepped` once. That also proves a clean landing after 20 skips.
- At the end of the suite, print once: `late-reply stimulus: samples=<n> q90_us=<q> max_us=<m> bound_min_us=<a> bound_max_us=<b> force_inconclusive=<f>` (`f` is D2's knob, 0 in every normal run).
- Cost: about 1.3 s.

**Watchdog protocol (`fake_sim.py poll_watchdog`).**
- The begin marker becomes `late_stream begin <i> <age_us> <bound_us>`.
- A pre-expiry call is valid iff `result == 0`, `0 ≤ elapsed ≤ bound_us` and `10000 ≤ bound_us ≤ 50000`. The last two numbers are the watchdog's own constants.
- The expired-call check (`:76`) and the per-call 300 ms no-end timer (`:65`, which kills DR9) are unchanged.
- The suite limit (`:34`) goes from 45 s to 90 s, because M2's worst case adds five 2.6 s stall attempts (13 s). That is still 6.7× inside the gate's 600 s. DR19's worst case (drill table) is about 62 s, also inside 90 s.

**Timing-bound inventory.** Every timing comparison in the test and watchdog, classed:

| Site (V8, V9) | Today | Class | 7bk |
|---|---|---|---|
| `:102, :135, :204, :240, :408`; watchdog `:74` | ≤ 10 000 µs | Load-sensitive upper bound, red at load (V3) | `bound_i` (D1) |
| `:364` partial-normal: pending at the first boundary after the final flush | Not allowed | Load-sensitive (the 2 ms poll fence can be preempted) | Allowed once, only when that call's own elapsed ≥ `POLL_RETRY_US`. The remainder fits one pass, so a pending result means the fence was reached. Then it must apply at the next boundary. |
| `:354–368` partial-stall: reply inside 50 ms of the resumed call | Must apply; no elapsed assertion (V35) | Load-sensitive, red at load (V3) | D2. The override checks readiness and budget *before* `super`. A valid control (tail confirmed readable, budget ≥ `MIN_BUDGET_US`) is the only attempt that enters `super`, and it must apply at any load. A missed setup is inconclusive: no `super`, torn down, retried, never a pass. Every attempt is held to `until − e` and to elapsed ≤ 300 000 µs from `e` through `drain_tick()`'s return. |
| `:159, :173` wake for a direct send at `sent + 1900 ms`, precondition entry < 2000 ms | Fixed | Load-sensitive precondition | Wake at `sent + 2000 ms − clamp(4 × Q90, 100 ms, 500 ms)`. At idle that is 1900 ms, unchanged. |
| `:142–143`, `:165`, `:179`, watchdog `:76`: expired call ≤ 300 ms from entry, [2000, 2500] ms from send | Contract | O3 AC2 behaviour contract, not red in any loaded run (V3) | **Kept** (rule 3) |
| Watchdog `:65`: 300 ms with no end marker | Liveness | Kills DR9 | Kept: 6× the ceiling, 10× the largest loaded poll |
| Watchdog `:34`: 45 s suite | Liveness | — | 90 s |
| `:352, :387`: fixture readiness ≤ 500 ms | Liveness | A longer wait costs nothing on a pass | 2000 ms |
| `:117` blocking control ≥ 100 ms; `:293` intent send ≥ 60 ms | Lower bounds | Load only lengthens them | Kept |
| `:128, :396` 3000 ms arm walls; `:210, :246, :281, :313` 1000 ms loops | Liveness | — | Kept |

### D2. A deterministic stall arm (goal b, milestone M2)

The stall case tests that a boundary resumed after a 2500 ms main-thread stall, finding fresh bytes at expiry, takes the completion path once and applies a healthy reply (O3 AC2, DR8). Its timing dependency was the fixture's own wakes (V11). The fixture and the test now make each step either guaranteed or observed:

1. **Fixture `big_reply DUMP MARKER gated`.** The partial-normal case keeps the existing ungated mode unchanged. The gated mode sends the same 81 921-byte line, split differently:
   - Write part A, 32 768 bytes, which is below pipe capacity and never blocks. Flush, then write `MARKER.ready`, so part A is in the pipe before the test resumes.
   - Wait for `MARKER.release`, polling every 0.2 ms with a 10 s liveness cap.
   - Write part B (49 153 bytes, ending in LF) and flush. **Only after `flush()` returns**, create `MARKER` atomically: write `MARKER.tmp`, then `os.replace` it to `MARKER`.

   The poll pass at the resumed boundary therefore *always* ends pending with new bytes: part A is readable at entry, and part B cannot exist before release. The completion path is the only place the release happens. The pipe holds 65 536 bytes (V30). Part B fits only if the poll pass has taken at least 16 385 bytes of part A, and a pass that reads bytes runs on to its 2 ms fence (V32), so at idle it takes all 32 768. If it doesn't, part B's flush blocks, no marker appears, and the attempt is inconclusive (step 3).
2. **Test hook (revision 2: readiness and budget are decided before `super`).** `CountedBridge` (`:10–15`) gains `release_path`, `ready_path`, `force_inconclusive` (bool) and the per-attempt records `ready`, `forced`, `a_read`, `budget_us`, `super_entries` and `super_us`. The paths are armed after the heartbeat send, so hello and new_game never trigger them, and disarmed on first use. Unarmed calls go straight to `super`, as today. On an armed `complete_reply(allowance, until)` it:
   - increments `completions`;
   - records `a_read = _line_bytes.size()`, writes the release file, then polls `FileAccess.file_exists(ready_path)` every 100 µs. It stops when the file exists (`ready = true`) or at the **setup deadline** `until − MIN_BUDGET_US` (`ready = false`);
   - reads `now = Time.get_ticks_usec()` and records `budget_us = until − now`;
   - **decides the class here, before production may read:** valid iff `ready and budget_us ≥ MIN_BUDGET_US and not force_inconclusive`. `forced = force_inconclusive and ready and budget_us ≥ MIN_BUDGET_US` records an attempt that the knob, not the host, made inconclusive;
   - **valid:** sets `super_entries = 1`, times `super(allowance, until)` as `super_us`, with **production's `until` untouched**, and returns its result. Production then does its real reading in its own window. The override delays `super`'s start; it never extends the window;
   - **inconclusive:** leaves `super_entries = 0` and `super_us = -1` and returns a fresh `SimBridge.ReplyPass.new()`, whose defaults are `status = REPLY_PENDING`, `new_bytes = 0` (`:611–614`, V36). Production's reader never runs on this attempt, so the attempt cannot consume a one-shot bridge fault such as DR18's.

   **Why the inconclusive return cannot pass.** `drain_tick` hands `REPLY_PENDING` to `_accept_reply(r.status, "step_timeout")`, whose `_` arm calls `_fail("step_timeout")` (`:626–631`, V36). So an inconclusive attempt always returns `DRAIN_FAIL` with `last_error = "step_timeout"` and the child cleaned. That is never `DRAIN_OK`, and the arm does not read the result to decide the class anyway: the class comes from the override's own record (`super_entries`), set before the return. The arm then calls `stop()` (a no-op once `_fail` has cleaned up), clears the four marker files and retries on a fresh bridge. An inconclusive attempt is never a pass and never a valid-control failure.

   `force_inconclusive` is armed for attempt *k* iff *k* ≤ `FORCE_INCONCLUSIVE`, which the test reads once at start from the environment: `FORCE_INCONCLUSIVE = clampi(OS.get_environment("LATE_REPLY_FORCE_INCONCLUSIVE").to_int(), 0, STALL_ATTEMPTS)`. Unset or empty gives 0, so the knob is inert in every normal run and the stimulus line prints `force_inconclusive=0`. The environment reaches Godot through make, `script_gate.sh`'s `env "$@"` and the watchdog's `Popen` without being scrubbed (V36). The knob can only turn would-be valid controls into inconclusive attempts that never enter `super`. It can only make the arm red (`no valid control`), never green. Only drill DR18b and its green control set it.

   Subclass dispatch from `drain_tick` into the override is proven by the existing `completions=1` evidence (V14).

   **Why "confirmed readable" survives the CATCH.** The verdict rests on one observation, made by the test thread *before* production may read: the marker exists. The fixture creates the marker only after a blocking `flush()` of part B has returned. That `flush()` returns only once every byte has entered the pipe (V34: with no room it waited for the reader; with room it returned in 0 ms). So when the marker exists, the whole line, LF included, is in `_line_bytes` or the pipe, and production needs nothing more from the child. Neither case in the CATCH can make an unready tail look ready:
   - *Preemption between the flush and the marker* only makes the marker appear later. That shrinks the budget, possibly to inconclusive. It can never certify a tail that isn't there.
   - *Cleanup before the marker* cannot happen during setup, because the bridge's teardown runs only after the override returns, and the override decides the class before it returns. A marker that is missing at the deadline makes the attempt inconclusive (no `super`), never excused or passed.
   - No timestamp is compared. `budget_us` is read from the monotonic clock in the same thread that calls `super` and that production uses for `until`. The old `until_wall`/`flush_ns` mapping is removed.

   **`MIN_BUDGET_US = 32 000`.**
   - *Read cost.* A Godot probe of the production read shape (`get_buffer(4096)` chunks, `append_array`, then `find(10)`) read a confirmed-ready 49 153-byte tail in a median of 125 µs and a maximum of 688 µs over 30 runs at 1-min load 14.3 (V31). 32 000 µs is 46× that maximum.
   - *Preemption.* The longest a single bridge call was stretched under 16 workers was 29 210 µs (V3), and 32 000 µs is 1.10× that. A valid control times out only if the bridge fails to consume a ready tail, or if the host stalls a sub-ms read for longer than any measured stall. Either way it is red, by design.
   - *Parse cost is outside the budget.* Once the LF is found, `_parse_reply_line` runs with no clock check (V32). The probe measured it at a maximum of 6 228 µs.
   - *Setup room.* The override is entered no earlier than `t0 + POLL_RETRY_US` (V32). That leaves 50 000 − 2 000 − 32 000 = 16 000 µs for release, fixture wake, flush, marker and observation. The same probe measured that sequence at a median of 5 905, p90 9 493 and maximum 11 126 µs at load 14.3 (V31). At idle the expected budget is about 44 000 µs.
3. **Classification, per attempt.** There are up to `STALL_ATTEMPTS = 6` attempts, each on a fresh bridge with `.ready`, `.release`, `MARKER` and `MARKER.tmp` cleared. For an attempt with entry `e`, taken just before the resumed `drain_tick()`, the test reads `x = Time.get_ticks_usec()` immediately after `drain_tick()` returns and sets `elapsed_us = x − e`. It prints the attempt line (below) and then runs the checks in this order. The first failure stops the arm:
   - **Always, whatever the class, before classifying:**
     - `completions == 1` (DR8 is red here). Detail: `partial-stall attempt <k> completions=<c> …`.
     - `50 000 ≤ until − e ≤ 50 000 + bound_i`. A collapsed window (DR13) or a second blocking wait (DR14) is red at any load. Detail: `partial-stall attempt <k> window_us=<until − e> …`. This is kept: it fixes the deadline, but it cannot see what happens after the deadline is set.
     - **`elapsed_us ≤ CALL_ENTRY_LIMIT_US = 300 000`**, O3 AC2's call-entry limit, measured through `drain_tick()`'s return, so it covers setup, the production read, the parse, `_finish` and any teardown. A bridge that holds a ready reply, or the resumed frame after applying it, beyond the contract is red here at any load (DR19), even though its window check passes. Detail: `partial-stall attempt <k> elapsed_us=<elapsed_us> window_us=<until − e> super_entries=<s>`.
     - `super_entries` is 1 for a valid attempt and 0 for an inconclusive one. Anything else fails with `partial-stall attempt <k> super_entries=<s> class=<c>`.
     - Any `DRAIN_OK` must apply tick 1 exactly once (`stepped == 1`).
     - Any `DRAIN_FAIL` must be `step_timeout` with the child cleaned.
   - **Valid control:** `ready`, `budget_us ≥ MIN_BUDGET_US`, not forced, and `super_entries == 1`. The attempt must return `DRAIN_OK`, with:
     - tick 1, `stepped` 1 and `completions` 1;
     - `last_line` of 81 921 bytes with LF;
     - an empty `last_error`;
     - a following `drain_tick()` that returns OK.

     Anything else fails, at any load, with `FAIL late_partial_reply: partial-stall attempt <k> valid control result=<r> error=<e> budget_us=<b> super_us=<s> stepped=<n> completions=<c>`. The arm stops there, so no later attempt can rescue it. **There is no excuse rule.**
   - **Inconclusive:** `ready` is false (the setup deadline passed), `budget_us < MIN_BUDGET_US`, or the attempt was forced. Production's reader was bypassed (`super_entries == 0`). The attempt's numbers are logged and it never counts as a pass. The bridge has already been torn down by `_fail`, and the arm moves on to the next attempt.
   - The arm passes at its first valid control, provided that control passes. If none of the 6 attempts is a valid control: `FAIL late_partial_reply: partial-stall no valid control in 6 attempts (<per-attempt ready/forced/a_read/budget_us>)`.
   - Each attempt prints `late_partial_reply stall attempt <k> class=<valid|inconclusive> result=<r> ready=<0|1> forced=<0|1> a_read=<n> budget_us=<b> super_entries=<0|1> super_us=<s> window_us=<w> elapsed_us=<t>`. The class printed is the override's setup class; the checks above still run before it decides anything. D3 keeps these lines, inconclusive ones included, in every red log.

   **Teardown stays inside 300 ms.** On an inconclusive attempt or a valid-control timeout, `elapsed_us` includes `_fail`'s `_cleanup`. That writes `quit`, closes the pipe and then waits up to 1000 ms for the child (`:909–923`, V37). The gated fixture must therefore exit promptly in every state after release. It handles `quit` like the default fixture (`:198`). Its part-B write and flush catch `BrokenPipeError` and `os._exit(0)`, as `newline_free_stream` already does (`:147`, V37). The override always writes the release before it returns, so the fixture is never left waiting for a release that won't come. O3's expired calls already meet ≤ 300 ms through the same `_fail` path under 16 workers (watchdog `:76`, V3, V9).

The verdict rests on what the test confirmed before production read, not on when the fixture says it flushed. A bridge that ignores a readable tail fails on its first valid control, even when a later attempt would succeed (DR18). It still fails when an earlier attempt was inconclusive with the tail already readable, because an inconclusive attempt never reaches production's reader and cannot use up a one-shot fault (DR18b). A bridge that delays the resumed frame after a successful completion fails the elapsed check (DR19). A correct bridge can go red in only three ways: six consecutive setups each overrun 16 ms (the measured maximum at load 14.3 was 11.1 ms), a sub-ms read is preempted for more than 32 ms, or one resumed call is stretched past 300 ms (about 10× the largest measured stall of a bridge call, V3). All three are named in the kept log, with `ready`, `budget_us`, `super_us` and `elapsed_us`. OQ2 limits the response, and neither case is excused.

**Why `REPLY_COMPLETION_US` does not change (rule 3).** No measurement shows the production window failing on a production-shaped write. The one red was the fixture's own sequence: a blocked write, then a 10 ms sleep, then a second write (V11). The gated fixture removes that sequence. D2 also adds the first direct assertion of the window's length.

### D3. Keep the red log (goal c, milestone M1)

The `late-reply-test` recipe keeps its `$(SCRIPT_GATE)` line unchanged, so `script-gate-lint` still classes the `--script` as gated (V21). A continuation is appended after it:

```make
LATE_REPLY_KEEP ?= $(SCRATCH)/late-reply-red
late-reply-test: import
	@$(SCRIPT_GATE) late-reply-test $(LATE_REPLY_LOG) 600 '^sim-late-reply: [1-9][0-9]* passed, 0 failures$$' -- python3 tests/fixtures/fake_sim.py poll_watchdog env $(GODOT_SIM) --headless --path . --script tests/test_sim_late_reply.gd \
	  || { k=$(LATE_REPLY_KEEP)/late-reply-$$(date -u +%Y%m%dT%H%M%SZ)-$$$$.log; mkdir -p $(LATE_REPLY_KEEP); \
	       cp $(LATE_REPLY_LOG) $$k; printf 'late-reply-red: load=%s head=%s\n' "$$(sysctl -n vm.loadavg 2>/dev/null || cut -d' ' -f1-3 /proc/loadavg)" "$$(git rev-parse --short HEAD 2>/dev/null)" >> $$k; \
	       echo "late-reply-test: red log kept at $$k"; exit 1; }
```

- The make rc on red stays 2, which the drill wrapper requires (V18).
- The gate's own single `script-gate: late-reply-test FAIL` line is unchanged.
- A green run writes nothing to `LATE_REPLY_KEEP`.
- The kept file holds:
  - every `FAIL` line;
  - the watchdog witnesses;
  - the `late-reply stimulus:` line and per-attempt stall lines (D1, D2);
  - load and head.
- `.godot/tmp` is gitignored scratch, so files are never pruned (OQ3).

### D4. Named checks for M3 and M6 (goal d, milestone M3)

**M3: `late_child_exit_race`.** The race window lies between two adjacent statements, `:664` and `:665` (V12). `_pipe` is a typed `FileAccess` (V24), so a test cannot substitute the pipe. Its process is outside Godot's control, so no outside stimulus can land in that window deterministically. One behaviour-identical seam makes it reachable:

```gdscript
		if chunk.is_empty() and not _child_running():
			# The child may have flushed and exited after the empty read.
			chunk = _pipe.get_buffer(size)
...
## Row 7bk: the liveness check of the dying-child re-read, overridable so the late-reply test can
## land a child's final flush and exit between the empty read and this check (judge mutation M3).
func _child_running() -> bool:
	return OS.is_process_running(_pid)
```

The rest of the arm:
- **Fixture `exit_on_release DUMP MARKER`.** On the input line it waits for `MARKER.release` (1 ms polls, 10 s cap), then writes the normal state reply (tick + 1), flushes, writes `MARKER` and calls `os._exit(0)`.
- **Override in the arm's bridge subclass.** On the first call after the heartbeat send, `_child_running()`:
  1. writes the release file;
  2. polls `OS.is_process_running(_pid)` every 1 ms until it is false (2 s liveness cap);
  3. returns that value.

  The override runs only on an empty read, because `and` short-circuits. So `fired == 1` proves the first read was empty.
- **Arm checks.** The first `drain_tick()` is not `DRAIN_FAIL`, and `fired == 1`. Within three further 50 ms boundaries the result is `DRAIN_OK`, with tick 1, `stepped` 1, empty `last_error` and the child dead.
- **Under M3**, the first call is `child_eof`: `FAIL late_child_exit_race: result=-1 error=child_eof fired=1 tick=0`. The first call carries the override's wait, so this arm asserts no elapsed bound.

**M6: `late_cleanup_cursor`.**
- Start `newline_free_stream` and send a heartbeat. After readiness, take two scheduled pre-expiry boundaries.
- Precondition (so the check can't pass vacuously): `_line_scan_at ≥ 4096` and `_line_bytes.size() ≥ _line_scan_at`.
- Call `b._fail("step_timeout")`. That is the exact failure entry `drain_tick` reaches through `_accept_reply` (`:626–631`), so the arm skips a ~1.9 s blocking `stop()`.
- Assert `_line_scan_at == 0`, `_line_bytes.is_empty()`, `_pid == -1` and the child dead.
- Then restart **the same object**. Set `launch_override` to the default fixture mode and `record_path = ""`. `start()`, `new_game(7)`, one pipelined heartbeat and `drain_tick()` must apply tick 1 within 1 s.
- Under M6 the cursor assertion fails: `FAIL late_cleanup_cursor: after cleanup cursor=<≥4096> bytes=0 …`. The restart's hello also fails, because a stale cursor past the hello line's newline never scans it. That costs up to the 5 s override bootstrap budget (V23), only under the mutation. The detail reports both.

The suite goes from 9 to 12 arms. In order:
1. `late_poll_stimulus`
2. `late_stream_no_newline`
3. `late_bound`
4. `late_timeout`
5. `late_send_during_inflight`
6. `late_map_boundary`
7. `late_tour_boundary`
8. `late_order_identity`
9. `late_child_exit`
10. `late_child_exit_race`
11. `late_cleanup_cursor`
12. `late_partial_reply`

The drill wrapper's green assertion moves from `9 passed` to `12 passed` (V18).

### Determinism and project rules

- No sim, shader or physics file changes (AC9). The sent-input byte identity stays asserted by `late_order_identity`, unchanged.
- The bridge seam returns exactly the expression it replaces, at the one site it replaces. It adds one method dispatch, and only on an empty read.
- Retries are bounded (6 stall attempts). Every attempt is held to the window contract (`until − e`) and to the 300 ms call-entry limit (`elapsed_us`), both before classification. An inconclusive attempt never enters production's reader and is never a pass. A failed valid control is never retried.
- The test-side knob `LATE_REPLY_FORCE_INCONCLUSIVE` is read once from the environment, defaults to 0 (inert), and is printed in the stimulus line. It can only remove valid controls, never add a pass. Only DR18b and its control set it.
- No test result depends on hidden state: every derived number (including `elapsed_us`, `super_entries` and the knob's value) is printed in the log.
- `fake_sim.py` gains two fixture modes and a marker field. It remains a harness and gets no pipeline role (V20). `tests/test_sim_late_reply.gd.uid` is already tracked (V29), and no new script is added.

## Acceptance criteria

Run from the repo root of the implementation clone, with `export PATH=$PWD/runtime/bin:$PATH`. Each `make` takes `AILANG=runtime/bin/ailang`.

| # | Criterion | Command | Expected |
|---|---|---|---|
| AC1 | Green at normal load, 3 of 3 | `for r in 1 2 3; do make late-reply-test AILANG=runtime/bin/ailang 2>&1 \| grep '^script-gate: late-reply-test'; done` | 3 lines `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures (…)` |
| AC2 | **Green 4 of 4 under 16 busy `yes` workers**, each run at 1-min load ≥ 10, with all workers killed by PID | `sh .godot/tmp/7bk-load/load.sh` (script below; run it in the background if the harness blocks foreground waits, and poll its output file) | 4 × `run <r> rc=0`; 4 × `script-gate: late-reply-test ok: sim-late-reply: 12 passed, 0 failures`; each `run <r> load { L …` with L ≥ 10.00; 4 × a `late-reply stimulus:` line, each ending `force_inconclusive=0`; in each run exactly one `late_partial_reply stall attempt <k> class=valid result=1` line, as the run's last stall line (any earlier lines are `class=inconclusive`); last line `workers_left=0` |
| AC3 | DR1–DR9 still red (or green, or no-op) by their named lines | `W=.godot/tmp/7bk/drill.sh` is assembled from the O3 sprint's `bounded()` function and drill body ([sprint](m4-7av-o3-late-reply-sprint.md), V18), with `9 passed` changed to `12 passed`. Per drill: `bash $W "$PWD" <file> <red\|green> '<expr>' <names…>`, using the O3 sprint table's DR1–DR9 expressions and names, unchanged | rc 2 with `^FAIL <name>` for DR1–DR4 and DR7–DR9 (DR9: `FAIL late_stream_no_newline: drain_tick watchdog`); DR5 rc 0 with one `12 passed` gate-ok line; DR6 rc 3 |
| AC4 | M3 killed by a named check | `bash $W "$PWD" bridge/sim_bridge.gd red '<DR15>' late_child_exit_race` | rc 2; `FAIL late_child_exit_race: result=-1 error=child_eof` |
| AC5 | M6 killed by a named check | `bash $W "$PWD" bridge/sim_bridge.gd red '<DR16>' late_cleanup_cursor` | rc 2; `FAIL late_cleanup_cursor: after cleanup cursor=` |
| AC6 | The derived bound still detects a blocking drain | Wrapper with DR10, DR11, DR17 (and DR12 on a host at 1-min load < 8) | rc 2 with the named lines in the drill table |
| AC7 | The stall arm is deterministic in its verdict, holds the 50 ms window and the 300 ms call-entry limit, gives no excuse to a valid control, and never lets an inconclusive attempt reach production's reader | Wrapper with DR8, DR13, DR14, DR18, DR19 (each at 1-min load < 8). DR18b: `LATE_REPLY_FORCE_INCONCLUSIVE=1 bash $W "$PWD" bridge/sim_bridge.gd red '<DR18>' late_partial_reply`, then `f=$(ls -t .godot/tmp/late-reply-red/*.log \| head -1); grep '^late_partial_reply stall attempt' $f`. DR18b control: `LATE_REPLY_FORCE_INCONCLUSIVE=1 bash $W "$PWD" bridge/sim_bridge.gd green '<DR5>'`. After DR19: `grep -c '^FAIL late_partial_reply: partial-stall attempt [0-9]* window_us=' $(ls -t .godot/tmp/late-reply-red/*.log \| head -1)` | rc 2; `FAIL late_partial_reply: partial-stall attempt 1 completions=0` (DR8); `… attempt 1 window_us=` (DR13, DR14); `… attempt 1 valid control result=-1 error=step_timeout` (DR18), and the run log has no `stall attempt 2` line. **DR18b:** rc 2; `FAIL late_partial_reply: partial-stall attempt 2 valid control result=-1 error=step_timeout`; the kept log's first stall line matches `^late_partial_reply stall attempt 1 class=inconclusive result=-1 ready=1 forced=1 .* super_entries=0 super_us=-1 ` and its second `^late_partial_reply stall attempt 2 class=valid result=-1 ready=1 forced=0 .* super_entries=1 `. DR18b control: rc 0, one `12 passed` gate-ok line. **DR19:** rc 2; `FAIL late_partial_reply: partial-stall attempt 1 elapsed_us=2[0-9]{6} window_us=[0-9]+`, and the window-FAIL count is `0` |
| AC8 | A red run's log is kept; a green run keeps nothing | `K=.godot/tmp/late-reply-red; n0=$(ls $K 2>/dev/null \| wc -l); bash $W "$PWD" bridge/sim_bridge.gd red '<DR13>' late_partial_reply > .godot/tmp/7bk/dr13.out; n1=$(ls $K \| wc -l); f=$(ls -t $K/*.log \| head -1); echo "added=$((n1-n0))"; grep -c '^FAIL late_partial_reply' $f; grep -c '^late-reply-red: load=' $f; make late-reply-test AILANG=runtime/bin/ailang >/dev/null; echo "after_green=$(( $(ls $K \| wc -l) - n1 ))"` | `added=1`; counts ≥ 1 and 1; `.godot/tmp/7bk/dr13.out` (the wrapper prints its make log) contains `late-reply-test: red log kept at .godot/tmp/late-reply-red/late-reply-`; `after_green=0` |
| AC9 | Only the named files change; no sim, shader or physics edit; the bridge edit is the seam alone | `git diff --name-only eac6bf4b...HEAD; git diff --numstat eac6bf4b...HEAD -- bridge/sim_bridge.gd; git diff eac6bf4b...HEAD -- bridge/sim_bridge.gd \| grep -c '^[-+].*_child_running\|^[-+].*OS.is_process_running(_pid)'` | Names ⊆ Files below; `bridge/sim_bridge.gd` numstat at most 6 added, exactly 1 deleted; the grep prints `4` (the old and the new condition line, `func _child_running` and its `return`); nothing under `sim/`, `shaders/`, `physics/` |
| AC10 | Policy gates green | `make script-gate-lint uid-guard python-guard AILANG=runtime/bin/ailang` | Each prints its ok line; rc 0 |
| AC11 | Bridge neighbours unchanged | `make sim-bridge sim-pipeline-test AILANG=runtime/bin/ailang` | `sim bridge: N passed, 0 failures` and `sim-pipeline: 8 passed, 0 failures` |
| AC12 | The GitHub fast tier | `make ci-fast AILANG=runtime/bin/ailang` | rc 0 |

**AC2 load script** (`.godot/tmp/7bk-load/load.sh`, untracked; the controller runs it, never the designer):

```sh
#!/bin/sh
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
export PATH="$PWD/runtime/bin:$PATH"
D=.godot/tmp/7bk-load; mkdir -p "$D"; : > "$D/pids"
i=0; while [ $i -lt 16 ]; do yes > /dev/null & echo $! >> "$D/pids"; i=$((i+1)); done
cleanup() { kill $(cat "$D/pids") 2>/dev/null; }
trap cleanup EXIT INT TERM HUP
t0=$(date +%s)   # let the 1-min load climb to >= 10, at most 180 s
until [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -ge 10 ] || [ $(( $(date +%s) - t0 )) -ge 180 ]; do perl -e 'select(undef,undef,undef,2)'; done
for r in 1 2 3 4; do
  echo "run $r load $(sysctl -n vm.loadavg)"
  make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG="$D/run-$r.log" > "$D/make-$r.txt" 2>&1
  echo "run $r rc=$?"
  grep '^script-gate: late-reply-test\|^late-reply-test: red log kept' "$D/make-$r.txt"
  grep '^late-reply stimulus:\|^late_partial_reply stall attempt' "$D/run-$r.log"
done
cleanup; perl -e 'select(undef,undef,undef,1)'
left=0; for p in $(cat "$D/pids"); do kill -0 "$p" 2>/dev/null && left=$((left+1)); done
echo "workers_left=$left"; test "$left" -eq 0
```

The host has 16 logical CPUs (V17), so 16 workers keep every core busy, as in iteration 144. A run whose first load figure is below 10.00 does not count, and the controller reruns it. A red run's log is kept by D3. Record it in the evaluation rather than retrying silently.

## Mutation and drill table

Run each drill with the O3 sprint wrapper. Its rules are rc 2 for a witnessed red, 0 for a green control and 3 for a no-op. The wrapper also requires the named `^FAIL <name>(:|space|$)` lines in the run's `LATE_REPLY_LOG`, one gate FAIL line, no `SCRIPT ERROR` and no gate timeout (V18). DR1–DR9 are O3's, with expressions and names unchanged ([sprint table](m4-7av-o3-late-reply-sprint.md)). Each new check also names the mutation it kills.

| Drill | File | Mutation (perl, `-0pi`) | Must be red by | What it proves |
|---|---|---|---|---|
| DR1 | `bridge/sim_bridge.gd` | O3 table (skip unreachable) | `late_bound` (also `late_poll_stimulus`) | Unchanged |
| DR2 | same | O3 table (skip clears `_inflight`) | `late_bound`, `late_order_identity` | Unchanged |
| DR3 | same | O3 table (`STEP_LATE_AFTER_MS` 1 000 000) | `late_timeout` (`3000 ms wall bound`) | Unchanged |
| DR4 | `ui/galaxy_map.gd` | O3 table | `late_map_boundary` | Unchanged |
| DR5 | `bridge/sim_bridge.gd` | O3 table (comment only) | green, `12 passed` | The new arms pass on a correct tree |
| DR6 | same | `s/NO_SUCH_TEXT/x/` | rc 3 | No-op refused |
| DR7 | same | O3 table (fresh 2000 ms in `drain()`) | `late_send_during_inflight` | The derived wake target (D1) keeps the precondition |
| DR8 | same | O3 table (`if r.new_bytes > 0:` → `if false:`) | `late_partial_reply: partial-stall attempt 1 completions=0` | D2's `completions == 1` |
| DR9 | same | O3 table (unbounded poll) | `late_stream_no_newline: drain_tick watchdog` | The watchdog's 300 ms net, unchanged |
| **DR10** | same | `s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, deadline_us)/m` | `late_poll_stimulus`, `late_timeout: pending poll result=0 elapsed_us=[12][0-9]{6}` | **A 2000 ms blocking boundary is red by the derived bound** at any load (ceiling) |
| **DR11** | same | `s/^const POLL_RETRY_US := 2000$/const POLL_RETRY_US := 100000/m; s/^(\tvar r := )poll_reply\(POLL_PASS_BYTES, poll_until\)$/${1}complete_reply(POLL_PASS_BYTES, poll_until)/m` | `late_timeout: pending poll result=0 elapsed_us=[1-9][0-9]{5}` | A 100 ms boundary wait is red at any load (≥ 2 × ceiling) |
| **DR12** | same | `s/^(\t\t\t)late_skips \+= 1$/${1}OS.delay_usec(30000)\n${1}late_skips += 1/m` | `late_poll_stimulus` (run at 1-min load < 8; the run's `bound_max_us` < 30000) | Floor-regime resolution: a 30 ms sub-slot stall is red on a quiet host |
| **DR13** | same | `s/^const REPLY_COMPLETION_US := 50000$/const REPLY_COMPLETION_US := 0/m` | `late_partial_reply: partial-stall attempt 1 window_us=[0-9]+` | The 50 ms window's length is asserted (D2) before classification, so a collapsed window is red even though its attempt is inconclusive (setup deadline already past) |
| **DR14** | same | `s/^const REPLY_COMPLETION_US := 50000$/const REPLY_COMPLETION_US := 2000000/m` | `late_partial_reply: partial-stall attempt 1 window_us=2[0-9]{6}` | O3's "no second blocking wait" now has a direct check |
| **DR15 (M3)** | same, after M3's seam | `s/^(\t\tif chunk\.is_empty\(\) and not _child_running\(\):\n\t\t\t# The child may have flushed and exited after the empty read\.\n)\t\t\tchunk = _pipe\.get_buffer\(size\)\n/$1/m` | `late_child_exit_race: result=-1 error=child_eof` | Kills the judge's M3 |
| **DR16 (M6)** | same | `s/^(\t_line_bytes\.clear\(\)\n)\t_line_scan_at = 0\n/$1/m` (matches `_cleanup` only; `_parse_reply_line`'s reset follows a different line, V13) | `late_cleanup_cursor: after cleanup cursor=` | Kills the judge's M6 |
| **DR17** | `tests/test_sim_late_reply.gd` | `s/^const POLL_FLOOR_US := 10000$/const POLL_FLOOR_US := 2000000/m; s/^const POLL_CEILING_US := 50000$/const POLL_CEILING_US := 2000000/m` | `late_stream_no_newline: drain_tick watchdog call 1` (its witness reports `bound_us=2000000`) | The watchdog enforces its own ceiling outside Godot. With the in-test bound loosened to accept a 2 s wait, the Godot arms pass, but the watchdog still turns the gate red. Both constants move, because the formula clamps to the ceiling last. |
| **DR18** | same as DR10 (`bridge/sim_bridge.gd`) | `s/^(const REPLY_COMPLETION_US := 50000\n)/${1}static var dr18_skipped := false\n/m; s/^(\t\t\tif end >= 0:\n)(\t\t\t\tr\.status = _parse_reply_line\(end\)\n)/${1}\t\t\t\tif wait_on_empty and end >= 65536 and not dr18_skipped:\n\t\t\t\t\tdr18_skipped = true\n\t\t\t\t\tOS.delay_usec(maxi(0, until - Time.get_ticks_usec()))\n\t\t\t\t\treturn r\n${2}/m` (run at 1-min load < 8) | `late_partial_reply: partial-stall attempt 1 valid control result=-1 error=step_timeout` | **A bridge that ignores the first confirmed-readable tail fails, even though the next attempt would succeed.** The once-flag is static, so attempt 2's fresh bridge would consume normally, and the old excuse rule passed exactly this. The flag fires only in a completion pass (`wait_on_empty`) that finds a line of 64 KB or more. That is the stall tail alone: partial-normal takes its line in poll passes (it asserts `completions == 0`, `:371`), and every other reply is small. The mutation applies cleanly, once, and parses (V33). If attempt 1 is inconclusive the drill proves nothing, so rerun it at lower load. |
| **DR18b** | same as DR18, with `LATE_REPLY_FORCE_INCONCLUSIVE=1` in the wrapper's environment (the test knob, D2 step 2) | DR18's expression, unchanged | `late_partial_reply: partial-stall attempt 2 valid control result=-1 error=step_timeout`; the kept log's attempt 1 line shows `class=inconclusive … ready=1 forced=1 … super_entries=0 super_us=-1` | **Objection A's case.** Attempt 1 is inconclusive with the tail already readable (`ready=1`), and it never enters `super` (`super_entries=0`), so DR18's static once-flag is still unset. The first valid attempt, attempt 2, enters `super`, the mutation drops its tail, and it fails `step_timeout` with no excuse. Under revision 1, attempt 1 would have entered `super`, consumed the flag, been discarded as inconclusive, and attempt 2 would have passed. If attempt 1 shows `ready=0`, rerun at lower load. Paired green control: the same knob with DR5's comment-only mutation must stay `12 passed` (attempt 1 forced, attempt 2 `class=valid result=1`). |
| **DR19** | `bridge/sim_bridge.gd` | `s/^(\t\t\tr = complete_reply\(POLL_PASS_BYTES, t0 \+ REPLY_COMPLETION_US\)\n)/${1}\t\t\tif r.status == REPLY_READY:\n\t\t\t\tOS.delay_usec(2000000)\n/m` (inserts two lines after `:401`, the expired branch's completion call; `REPLY_COMPLETION_US` stays 50 000; run at 1-min load < 8; V38) | `late_partial_reply: partial-stall attempt 1 elapsed_us=2[0-9]{6}` | **Objection B's case.** The bridge receives the ready reply inside the window, waits 2 s, then applies tick 1. `until − e` is still about 50 000 µs, so the window check passes (no `window_us=` FAIL line); only the elapsed check, measured through `drain_tick()`'s return, turns it red. Worst-case run time: inconclusive attempts never enter `super`, so the delay fires at most once in the stall arm, on its first valid attempt, and the arm stops there. Counting generously, with the delay also firing on each of the suite's four other expired calls (`late_timeout` 1, `late_send_during_inflight` 2, `late_stream_no_newline` 1): about 30 s of base suite, plus 6 × (2.5 s stall + 0.05 s window + 1 s cleanup cap) = 21.3 s, plus 2 s, plus 4 × 2 s = 8 s. That is about 62 s, under the watchdog's 90 s suite limit, the wrapper's 590 s and the gate's 600 s. The watchdog's 300 ms per-call timer covers only `late_stream` markers, which this arm does not print. |

Each new arm and assertion kills these mutations:
- `late_poll_stimulus` kills DR1, DR2, DR10, DR11 and DR12.
- The derived `bound_i` at the five sites kills DR10 and DR11.
- The watchdog's bound range kills DR17.
- D2's `completions == 1` kills DR8.
- D2's window assertion kills DR13 and DR14.
- D2's valid-control rule kills DR18. Deciding the class before `super`, so an inconclusive attempt never reaches production's reader, kills DR18b.
- D2's elapsed assertion (≤ 300 000 µs from `e` through `drain_tick()`'s return, before classification) kills DR19.
- `late_child_exit_race` kills DR15 (M3).
- `late_cleanup_cursor` kills DR16 (M6).

## Sub-milestones and estimates

| Milestone | Files | LOC | Proves |
|---|---|---:|---|
| **M1: derived poll bound, watchdog range, kept red log** (a, c) | `tests/test_sim_late_reply.gd` (stimulus samples, `_poll_bound`, `late_poll_stimulus`, five sites, wake target, liveness waits, the partial-normal fence allowance); `tests/fixtures/fake_sim.py` (begin marker bound, range check, 90 s); `Makefile` (D3) | ~95 | AC1, AC3 (DR1–DR9), AC6, AC8, AC10 |
| **M2: deterministic stall arm** (b) | `tests/fixtures/fake_sim.py` (`gated` split, post-flush atomic marker, `quit` and `BrokenPipeError` exits); `tests/test_sim_late_reply.gd` (`CountedBridge` release, readiness wait, `budget_us`, the pre-`super` class decision with the `ReplyPass` bypass, `super_entries`/`super_us`, `MIN_BUDGET_US`, the `LATE_REPLY_FORCE_INCONCLUSIVE` knob, `elapsed_us` against `CALL_ENTRY_LIMIT_US`, attempt classification) | ~95 | AC7 (DR8, DR13, DR14, DR18, DR18b and its control, DR19), AC2 stall half |
| **M3: M3 and M6 named checks** (d) | `bridge/sim_bridge.gd` (seam, +4/−1); `tests/fixtures/fake_sim.py` (`exit_on_release`); `tests/test_sim_late_reply.gd` (two arms) | ~50 | AC4, AC5, AC9, AC11 |

Order: M1, then M2 (M2's slack uses M1's `bound_i`), then M3, which is independent. Then the controller's AC2 load run, and AC12. This is one executor session. The changelog fragment is written at landing.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Preemption mid-poll that the stimulus misses goes red under load | Q90 tracks the run's load level, K = 2 doubles the worst observed ratio (V4), and the kept log shows `bound_us` and `late_us` for the failing call. OQ2 gives one bounded retune. |
| The derived bound becomes too loose to catch real regressions | The 50 ms ceiling is fixed and checked independently by the watchdog (DR17). DR10 and DR11 are red at any load. DR12 states the quiet-host resolution. |
| "Readable" is certified wrongly | It is certified only by the marker existing. The fixture creates the marker atomically, after a blocking flush has returned (V34). No timestamp or clock mapping is used (D2, step 2). Preemption or a missing marker can only make an attempt inconclusive. |
| Six inconclusive setups in a row on a correct bridge (red under extreme load) | The verdict names it (`no valid control in 6 attempts`, with each attempt's `ready`, `a_read` and `budget_us`). Setup has 16 ms of room against a measured maximum of 11.1 ms at load 14.3 (V31). OQ2's default sets the response. The 50 ms window and the contract are never loosened. |
| An inconclusive attempt hides a bridge fault by consuming it | It cannot: the class is decided before `super`, and an inconclusive attempt returns a default `ReplyPass` (`REPLY_PENDING`) without entering production's reader (`super_entries=0`, printed). DR18b proves it. |
| The 300 ms elapsed check goes red on a correct bridge because teardown lingers | `_cleanup` waits up to 1000 ms only for a child that ignores `quit` and a closed pipe. The gated fixture exits on `quit` and on `BrokenPipeError` (V37), and the override always writes the release first. A correct valid control finishes in about 50 ms plus a ≤ 6.2 ms parse (V31). The same 300 ms already holds for O3's expired calls under 16 workers (V3). It is not excused; a red here is in the kept log with `elapsed_us`. |
| The force knob leaks into a normal run | It defaults to 0 when unset, is printed in the stimulus line (AC2 requires `force_inconclusive=0`), and can only remove valid controls, so a leak can only make the gate red. |
| A valid control on a correct bridge is preempted for more than 32 ms during a sub-ms read | It is red, with no excuse. The kept log shows `budget_us` and `super_us`. 32 ms is above the largest measured stall of a bridge call under 16 workers (V3). OQ2 can make validity stricter, but it can never excuse a failed valid control. |
| The M3 seam drifts from the original expression | AC9 counts the changed lines. `make sim-bridge` (110 checks) and `late_child_exit` exercise the same path. |
| A restart in `late_cleanup_cursor` leaks a child | The default fixture exits on `quit`, and the arm ends with `stop()`. The existing `_cleanup` hard-kill wait bounds it. |

## Open questions (each has a default the loop proceeds on)

- **OQ1. Should `late-reply-test` join `make test` (the nightly) or `ci-fast`?** Today it joins neither (V7). **Default: no change in this row.** It stays a targeted merge gate for O3. The loop may propose adding it to `make test` once O3 has merged and 7bk's kept logs show no host-only reds.
- **OQ2. If AC2 shows a red under 16 workers.** **Default:** read the kept log. A host-only red has one of two forms: a D1 timing FAIL whose `late_us`/stimulus line shows the load, or `no valid control in 6 attempts`. For those, allow one retune within fixed limits:
  - K ≤ 3;
  - STALL_ATTEMPTS ≤ 8;
  - `MIN_BUDGET_US` may only be *raised*, to at most 40 000.

  FLOOR, CEILING, the classification rule and every production constant stay unchanged. Then rerun AC2 and DR10–DR19 (with DR18b). **A failed valid control is never host-late under this row.** No retune reclassifies it, and the rule has no excuse to retune. It is a defect to fix forward. If its kept log shows `super_us` above the measured stall (V3) for a ready tail, record it in the evaluation as a new measurement. Like any other red that is not host-only, it is not retried away. There is no stop for Mark (D-88).
- **OQ3. Retention of kept red logs.** **Default:** no pruning. They live in gitignored `.godot/tmp/late-reply-red/` and are about 10 KB each.
- **OQ4. The production seam for M3.** **Default: add it.** It is behaviour-identical and 4 lines. It is the only deterministic way to reach the two-statement race (V12, V24). Leaving M3 alive is the alternative, and the judge listed it as a finding.

## Files

- `tests/test_sim_late_reply.gd`: M1, M2 and M3. No new `.uid`; the script's `.uid` is already tracked.
- `tests/fixtures/fake_sim.py`: allowlisted harness (V20). Watchdog bound range, `gated` split with its post-flush atomic marker, `exit_on_release` mode.
- `Makefile`: `late-reply-test` recipe continuation and `LATE_REPLY_KEEP`.
- `bridge/sim_bridge.gd`: the `_child_running()` seam only (+4/−1).
- `changelogs/unreleased/<date>-7bk-late-reply-load-robust.md`: written at landing (the directory convention exists, V28).
- Untracked: `.godot/tmp/7bk-load/load.sh` (AC2) and the O3 drill wrapper with its green count set to 12.

## Deliverables

- The changes above on `mission/stapledon-iter144` (draft PR #511), committed per milestone.
- `.ailang/state/sprints/sprint_R1-7AV-O3-LATE-REPLY.json` progress for the 7bk milestones.
- Evaluation by a different model than the executor, with AC1–AC12 outputs, DR1–DR19 results (with DR18b and its control), the AC2 load transcript (with `workers_left=0`) and any kept red logs.
- The O3 merge itself still waits for Mark's dev-build OK (D-180 A, D-172 C).

## Quorum log

- **Round 1 (BLOCKED).** Seats:
  - codex `gpt-6.2-astra`: present, **REJECT**.
  - `oc-glm-5-3` and `oc-kimi-k3`: absent. Ollama Cloud hit its weekly usage limit (HTTP 429), so neither gave a verdict.
- **Objection, in one line:** at the 50 ms poll ceiling, D2's timeout excuse (`until_wall − (bound_i + POLL_RETRY_US)`) started 52 ms before the window's end, before the 50 ms window opened. Every timeout could be excused, so three excused misses and one success passed AC7. The flush timestamp and the marker could not prove the host caused a timeout. The controller checked this arithmetic and found it correct.
- **Revision 1 changes:**
  - D2 now uses the reviewer's synchronized control. After release, the override waits until the marker exists; the fixture creates it atomically after a blocking flush of the whole tail. Only then does it call `super` with production's `until` untouched, recording `budget_us`.
  - `budget_us ≥ MIN_BUDGET_US = 32 000` (V3, V31, V32) makes an attempt a **valid control**. A valid control must apply tick 1 exactly once, and if it doesn't, the arm fails with no excuse. A missed setup is **inconclusive**: logged, kept, never a pass. The gate fails if none of 6 attempts is valid.
  - The excuse rule, `until_wall` and `flush_to_end_us` are removed.
  - Added drill DR18, which ignores the first confirmed-readable tail.
  - Updated goal (b), the inventory row, AC2, AC7, the Risks table, OQ2 (its retune can only make validity stricter) and M2.
  - Added V30–V34.
- **Round 2 (BLOCKED).** Seats:
  - codex `gpt-6.2-sol`: present, **REJECT**.
  - codex `gpt-6.2-astra`: present, **REJECT**.
  - `oc-glm-5-3` and `oc-kimi-k3`: absent (Ollama weekly limit, HTTP 429).
- **Objection A (sol), in one line:** the override called `super` even on an inconclusive attempt, so that attempt could consume DR18's one-shot fault and time out, be discarded, and let the next valid attempt pass.
- **Objection B (astra), in one line:** the window assertion measures `until − e`, which is fixed once the deadline is set, so a bridge that holds the ready reply for 2 s and then applies tick 1 passed every valid-control check.
- The controller verified both premises (V35).
- **Revision 2 applies both reviewers' fixes under the narrow-refinement carve-out. There is no third round.**
  - Fix A: the override decides readiness and budget before `super`. An inconclusive attempt bypasses production's reader with a default `ReplyPass` (`REPLY_PENDING`, so `DRAIN_FAIL step_timeout`), records `completions` and the window, is torn down and retried. Added DR18b (env knob `LATE_REPLY_FORCE_INCONCLUSIVE=1` plus DR18), its green control, and `super_entries` in the attempt line.
  - Fix B: every attempt asserts `elapsed_us = x − e ≤ 300 000` through `drain_tick()`'s return, before classification, after the kept window check. Added DR19 (a 2 s wait after a successful expired-branch completion) and `elapsed_us` in the attempt line.
  - Updated goal (b), the inventory row, the check order, AC2, AC7, the drill table, the kills list, M2 (~95 LOC), Risks, Determinism, OQ2 and the estimate. Added V35–V38.

## Verification log

Run from the repo root of `stapledons-godot-iter144`, at HEAD `eac6bf4b`, on 2026-12-04, with AILANG `runtime/bin/ailang`. Probe output went to the gitignored `.godot/tmp/7bk-designer/`. Each negative result is paired with a positive control in the same command.

| # | Premise | Command | Observed |
|---|---|---|---|
| V1 | Base commit, clean tree | `git rev-parse --short HEAD; git status --porcelain \| wc -l` | `eac6bf4b`; `0` |
| V2 | Row 7bk and D-180 are on `origin/main`'s charter, not on this branch's copy | `grep -c 7bk\|D-180\|7av\|D-172 design_docs/stapledon-mission.md` (four counts); `git show origin/main:design_docs/stapledon-mission.md \| grep -n "7bk\|D-180"` | Branch: `7bk=0 D-180=0 7av=12 D-172=9` (7av is the control). origin/main `f7f74b1b`: `:318 \| D-180 \| OPEN \|`, with option **A** "the loop does row 7bk next under D-172 C"; `:600 7bk. [NEW iteration 144] [LOOP] **Make late-reply-test load-robust…**` |
| V3 | The iteration-144 load result | `cat design_docs/reports/7av-iter144/late-reply-under-load.txt` | 8 × `9 passed, 0 failures` at normal load. With 16 workers (load 11.7, 20.3, 24.5, 25.6): run 1 `7 passed, 2 failures` (`watchdog call 1 age_us=76260 result=0 elapsed_us=29210`; `partial-stall result=-1 bytes=262 completions=1 partial=false error=step_timeout`); run 2 green; runs 3 and 4 `8 passed, 1 failures` (`call 7 age_us=364057 … elapsed_us=15784`; `call 7 age_us=365657 … elapsed_us=16057`) |
| V4 | Red calls began late by about what they then took | V3's ages against the schedule `var boundary := sent + SLOT_US` and `boundary += SLOT_US` (`grep -n` → `:391, :416`), so call *i* is due at 50 000·*i* µs | Lateness 76 260−50 000 = **26 260**, 364 057−350 000 = **14 057**, 365 657−350 000 = **15 657** µs. Elapsed/lateness = 29 210/26 260 = 1.11, 15 784/14 057 = 1.12, 16 057/15 657 = 1.03 |
| V5 | Gate wiring and log path | `sed -n 1457,1460p Makefile; grep -n "^SCRATCH\|SCRIPT_GATE =" Makefile mk/script-gates.mk` | `LATE_REPLY_LOG ?= $(SCRATCH)/late-reply.log`; recipe `$(SCRIPT_GATE) late-reply-test … -- python3 tests/fixtures/fake_sim.py poll_watchdog env $(GODOT_SIM) …`; `Makefile:13 SCRATCH := .godot/tmp`; `mk/script-gates.mk:7 SCRIPT_GATE = sh $(SG_TOOLS)/script_gate.sh` |
| V6 | The gate truncates its log on every run | `grep -n '"$log" 2>&1' tools/script_gate.sh` | `:28` (the perl supervisor line ends `"$limit" env "$@" > "$log" 2>&1`) |
| V7 | `late-reply-test` is not reached by `make test` or `ci-fast` | (1) `make -pRrq :` → direct prerequisites of `test`/`ci-fast`, counting `python-guard` (control) and `late-reply-test`. (2) `perl -e 'alarm 200; exec @ARGV' make -n -k test` and `make -n ci-fast`, counting script names | (1) `test: python-guard=1 late-reply-test=0 (175 prereqs)`; `ci-fast: python-guard=1 late-reply-test=0 (28)`. (2) `test`: `test_sim_bridge.gd=1` (control, reached through `sim`'s recursive `$(MAKE)`), `test_sim_late_reply.gd=0`, `test_sim_pipeline.gd=0`. The dry run ended rc 2 after `-k` (3 errors in recursive drill cases), so it may be incomplete. `ci-fast`: rc 0, `test_sim_late_reply.gd=0` |
| V8 | The fixed 10 ms bound sites | `grep -n "10000" tests/test_sim_late_reply.gd` | `:102` (late_bound), `:135` (late_timeout), `:204` (map), `:240` (tour), `:408` (stream), each `elapsed > 10000` or `returned - entry > 10000` |
| V9 | Watchdog constants | `grep -n "10000\|300000\|2500000\|0.300\|+ 45\|split()\[2:\]" tests/fixtures/fake_sim.py` | `:34 suite_end = time.monotonic() + 45`; `:62 index, age = map(int, line.split()[2:])`; `:65 … + 0.300`; `:74 valid = 0 <= age and result == 0 and 0 <= elapsed <= 10000`; `:76 … elapsed <= 300000 and age + elapsed <= 2500000` |
| V10 | Production constants and call sites | `grep -n "^const POLL_RETRY_US\|^const REPLY_COMPLETION_US\|var r := poll_reply\|late_skips += 1\|r = complete_reply\|^func drain_tick" bridge/sim_bridge.gd` | `:356 POLL_RETRY_US := 2000`; `:357 REPLY_COMPLETION_US := 50000`; `:383 func drain_tick`; `:392 var r := poll_reply(POLL_PASS_BYTES, poll_until)`; `:397 late_skips += 1`; `:401 r = complete_reply(POLL_PASS_BYTES, t0 + REPLY_COMPLETION_US)` |
| V11 | The stall fixture's sequence | `sed -n 123,135p tests/fixtures/fake_sim.py` | `.ready` written; `write(line[:69632])`; flush; `select.poll().poll(10)`; `write(line[69632:])`; flush; marker `time.time_ns()` |
| V12 | The dying-child re-read | `sed -n 663,670p bridge/sim_bridge.gd \| cat -et` | `^I^Ivar chunk := _pipe.get_buffer(size)$` (`:664`); `^I^Iif chunk.is_empty() and not OS.is_process_running(_pid):$` (`:665`); comment (`:666`); `^I^I^Ichunk = _pipe.get_buffer(size)$` (`:667`); `^I^I^Iif chunk.is_empty():$`, then `r.status = REPLY_EOF` |
| V13 | Cursor resets | `grep -n "_line_scan_at = 0\|^func _cleanup" bridge/sim_bridge.gd; sed -n 925,929p bridge/sim_bridge.gd \| cat -et` | `:688` (in `_parse_reply_line`, after `_line_bytes = _line_bytes.slice(end + 1)`); `:909 func _cleanup`; `:927 ^I_line_bytes.clear()$`, `:928 ^I_line_scan_at = 0$` |
| V14 | Subclass overrides are dispatched from production's `drain_tick` | `sed -n 10,15p tests/test_sim_late_reply.gd`; V3's stall line | `class CountedBridge extends SimBridge` … `return super(allowance, until)`; the stall FAIL shows `completions=1` after `b.completions = 0` was set post-send |
| V15 | The judge's M3/M6 definitions and results | `cat .ailang/state/evaluations/eval_R1-7AV-O3-LATE-REPLY_round_1_sonnet.json` | M3 `"remove second get_buffer after dead child"`, `"9 passed, 0 failures"`, `"survived":true`; M6 `"remove _line_scan_at=0 in _cleanup"`, `"9 passed, 0 failures"`, `"survived":true`; tests_pass note: "failing arm not captured because the next run overwrote the log" |
| V16 | This designer's baseline at load 10.65 and 18.11 (no load generated) | `for r in 1 2; do sysctl -n vm.loadavg; make late-reply-test AILANG=runtime/bin/ailang LATE_REPLY_LOG=.godot/tmp/7bk-designer/baseline-$r.log \| tail -1; done`; then `awk` over `late_stream begin/end` (lateness = age − 50 000·i) | Both `9 passed, 0 failures (… 16 s of 600 s)`. Run 1: 39 pre-expiry calls, lateness median 5 545 / max 13 612 µs, elapsed max **8 246** µs. Run 2: median 4 134 / max **48 963** µs, elapsed max 3 053 µs; the 48 963 µs wake was followed by a 2 590 µs poll |
| V17 | Host CPU count | `sysctl -n hw.ncpu` | `16` |
| V18 | The O3 drill wrapper's checks | `sed -n 230,275p design_docs/planned/r1/m4-7av-o3-late-reply-sprint.md` | `LATE_REPLY_LOG="$L"` per drill; red requires `make_rc -eq 2`, exactly one `^script-gate: late-reply-test FAIL`, and `^FAIL ${arm}(:\|[[:space:]]\|$)`; green requires `^sim-late-reply: 9 passed, 0 failures$` |
| V19 | DR1–DR9 at iteration 144 | `cat design_docs/reports/7av-iter144/drills-summary.txt drills-named-fails.txt` | DR1–DR4, DR7–DR9 `rc=2 want=2`; DR5 `rc=0`; DR6 `rc=3`; control before/after `9 passed, 0 failures`; DR9 `FAIL late_stream_no_newline: drain_tick watchdog call 1 had no end after 300 ms` |
| V20 | The fixture is an allowlisted harness | `grep -n fake_sim tools/python-allowlist.txt` | `14:tests/fixtures/fake_sim.py	harness` |
| V21 | `script-gate-lint` classes each `--script` by its own command segment | `sed -n 6,7p tools/script_gate_lint.sh` | "it is gated only when its own shell command (the text after the last unquoted ; & \| before it) starts with $(SCRIPT_GATE)". D3's `\|\|` comes after the `--script` |
| V22 | One `SimBridge` object can be started more than once in `main.gd`; the ship demo makes a fresh one | `git grep -nE "sim *:?= *SimBridge.new\(\)\|var sim" -- main.gd …; git grep -nE "\.start\(\)" -- main.gd demos ui bridge` | `main.gd:52 var sim := SimBridge.new()`, `sim.start()` at `:289, :310, :343, :447`; `demos/ship_geometry_demo.gd:1049 journey_sim=SimBridge.new()`. Whether one process runs two routes is not established |
| V23 | Bootstrap budget with `launch_override` | `grep -n "static func bootstrap_budget_ms" -A1 bridge/sim_bridge.gd` | `:263 return 5000 if overridden else 30000` |
| V24 | The pipe is a typed `FileAccess` | `grep -n "var _pipe" bridge/sim_bridge.gd` | `:87 var _pipe: FileAccess` |
| V25 | The schedule's sleep | `sed -n 78,81p tests/test_sim_late_reply.gd` | `func _wait_until(at)` loops `OS.delay_usec(clampi(at - Time.get_ticks_usec(), 1, 2000))` |
| V26 | Normal-load controller runs at 144 | `cat design_docs/reports/7av-iter144/controller-gates-summary.txt` | `late-reply-test rc=0 18s load=4.77`; with V3's 8 and V19's two controls, 11 green runs at normal load |
| V27 | Pillar canon is not readable; the local table is | `test -r ../stapledons-design/vision/core-pillars.md; echo rc=$?; test -r design_docs/planned/r1/m4-7av-sortedjson-keyed-sort.md; echo control rc=$?` | `rc=1`; `control rc=0` |
| V28 | Changelog fragments live in `changelogs/unreleased/` | `ls changelogs/unreleased \| head -3` | `2026-10-27-m1-sky-landing.md`, … |
| V29 | `late_child_exit` polls only after the child exits; the test script's `.uid` is tracked | `sed -n 309,316p tests/test_sim_late_reply.gd; git ls-files tests/test_sim_late_reply.gd tests/test_sim_late_reply.gd.uid` | `for mode in ["reply_then_exit", "empty_exit"]:` … `while OS.is_process_running(b.child_pid) and … OS.delay_msec(2)` before the first `drain_tick()`; both paths listed (the `.gd` is the control) |
| V30 | The pipe holds 65 536 bytes; part B fits only when part A has been read | `python3 -I .godot/tmp/7bk-designer/pipecap.py` (non-blocking `os.pipe`: write 32 768, optionally read them back, write 49 153, then fill with 4 096-byte writes until `EAGAIN`) | `empty pipe: A=32768 then B accepted=32768, further=0`; control `A read back: A=32768 then B accepted=49153, further=16383` (49 153 + 16 383 = 65 536) |
| V31 | Setup time and the cost of reading a ready 49 153-byte tail, in Godot (load 14.32 before and after; no load generated) | `PROBE_DIR=$PWD/.godot/tmp/7bk-designer godot --headless --script .godot/tmp/7bk-designer/readprobe.gd` (30 runs). Each run: a Python writer emits 32 768 bytes, waits for a release file, writes 49 153 bytes ending in LF, flushes, then `os.replace`s a marker. Godot reads part A, writes the release, polls for the marker every 100 µs (setup), then reads in production's shape, `get_buffer(4096)` + `append_array` + `find(10)` with a 2 ms sleep on an empty read (read), then `get_string_from_utf8` + `JSON.parse_string` (parse). A `BAD iteration` line prints if the LF is not at 81 920 or the parse fails | No `BAD` line. `setup_us med=5905 p90=9493 max=11126`; `read_us med=125 p90=319 max=688` (under 2 000, so no empty read occurred); `parse_us med=1208 p90=2282 max=6228`. Godot `4.7.2.stable` |
| V32 | Production read-loop facts used by D2 | `grep -n "complete_reply(\|poll_until := t0\|elif r.new_bytes == 0" bridge/sim_bridge.gd; sed -n 655,662p bridge/sim_bridge.gd \| cat -et` | `:389 var poll_until := t0 + POLL_RETRY_US`. `:679 elif r.new_bytes == 0:` is the only exit from a non-waiting pass's empty read, so a pass that has read bytes spins to `poll_until`. `complete_reply(` is called only at `:401` (drain_tick) and `:620` (`_read_state`), defined at `:638`. `:658 ^I^I^Iif end >= 0:$`, `:659 ^I^I^I^Ir.status = _parse_reply_line(end)$`: the parse follows the LF with no clock check |
| V33 | DR18 applies once and parses; partial-normal takes no completion | `cp bridge/sim_bridge.gd .godot/tmp/7bk-designer/dr18_sim_bridge.gd; perl -0pi -e '<DR18>' …; diff …; grep -c '^\t\t\tif end >= 0:$' bridge/sim_bridge.gd`. Then `godot --headless --path . --check-only --script` on three scratch copies with `class_name` renamed: unmutated control, DR18, and a deliberate syntax error, counting `ERROR\|Parse Error`. Then `grep -n "completions != (1 if stalled" tests/test_sim_late_reply.gd` | The diff is `357a358 > static var dr18_skipped := false` and `658a660,663`, the four inserted lines; the anchor count is `1`. Check-only: control `errors=0`, DR18 `errors=0`, syntax-error control `errors=2`. All three exit with rc 0, so the error count is what tells them apart. `:371 or b.completions != (1 if stalled else 0)` |
| V34 | A blocking `flush()` returns only once every byte is in the pipe | `python3 -I .godot/tmp/7bk-designer/flushprobe.py`: buffered `open(w, "wb")` with 32 768 bytes already in the pipe. A thread writes and flushes 49 153 bytes; the main thread sleeps 300 ms, then reads | `A not drained: flush returned before reader=False, flush_ms=444`; control `A drained (control): flush returned before reader=True, flush_ms=0` |
| V35 | Round-2 premises: the stall case asserts no elapsed time today; the hook calls `super` unconditionally | `sed -n 338,376p tests/test_sim_late_reply.gd \| grep -c 'elapsed\|get_ticks_usec() - entry\|returned - '`; control `grep -c elapsed tests/test_sim_late_reply.gd`; `sed -n 10,15p tests/test_sim_late_reply.gd` | `stall elapsed=0`; control `19`; `completions += 1` then `return super(allowance, until)` with no condition (V14) |
| V36 | The inconclusive return's defaults and where they lead; the knob is new and reaches a grandchild through the gate | `grep -n "^enum.*REPLY\|class ReplyPass" -A3 bridge/sim_bridge.gd; sed -n 626,631p bridge/sim_bridge.gd; git grep -c "LATE_REPLY_FORCE\|FORCE_INCONCLUSIVE" -- tests bridge Makefile`. Env probe: `LATE_REPLY_FORCE_INCONCLUSIVE=1 sh tools/script_gate.sh envprobe .godot/tmp/7bk-designer/envprobe.log 20 '^knob=1$' -- python3 -I -c '<Popen(["sh","-c","echo knob=${LATE_REPLY_FORCE_INCONCLUSIVE:-unset}"])>'`, and the same without the variable (control). `grep -n "env -i\|env=" tools/script_gate.sh tests/fixtures/fake_sim.py`; `grep -n "Popen(" tests/fixtures/fake_sim.py` | `:609 enum { REPLY_PENDING, REPLY_READY, REPLY_EOF, REPLY_BAD }`; `:611 class ReplyPass`, `:612 var status := REPLY_PENDING`, `:613 var new_bytes := 0`; `_accept_reply`: `REPLY_READY: return true`, …, `_: return _fail(timeout_code)`. Knob grep: no matches (new name). Probe: `script-gate: envprobe ok: knob=1`, log `knob=1`; control log `knob=unset` (its gate line is a FAIL only because `knob=unset` carries no count, which is irrelevant here). No `env -i`/`env=` in either file. `:35 proc = subprocess.Popen(argv, stdout=…, stderr=…, start_new_session=True)`, with no `env=`. Positive control for the env route: `GODOT_SIM` (`Makefile:6`) passes `AILANG_BIN=…` the same way, and the bridge reads it with `OS.get_environment("AILANG_BIN")` (`bridge/sim_bridge.gd:165`) |
| V37 | Teardown waits for the child; the fixture's exits | `sed -n 909,923p bridge/sim_bridge.gd; sed -n 140,148p tests/fixtures/fake_sim.py; grep -n '"quit"' tests/fixtures/fake_sim.py` | `_cleanup`: writes `{"type":"quit"}`, `_pipe.close()`, then `while OS.is_process_running(_pid) and Time.get_ticks_msec() < deadline: OS.delay_msec(5)` with `deadline = now + 1000`, then `OS.kill`. Fixture `:147 except BrokenPipeError:` / `:148 os._exit(0)` (newline_free_stream); `:198 elif kind == "quit":` |
| V38 | DR19's anchor is the expired branch's completion line; the mutation applies once and parses | `sed -n 400,402p bridge/sim_bridge.gd \| cat -et`; `perl -0ne` count of the anchor; `cp bridge/sim_bridge.gd .godot/tmp/7bk-designer/dr19_sim_bridge.gd; perl -0pi -e '<DR19>' …; diff …`. Then `godot --headless --path . --check-only --script` on three scratch copies with `class_name` renamed (as V33): unmutated control, DR19, and DR19 with a dropped `)` | `:400 ^I^Iif r.new_bytes > 0:$`, `:401 ^I^I^Ir = complete_reply(POLL_PASS_BYTES, t0 + REPLY_COMPLETION_US)$`, `:402 ^Ivar tick := _inflight$`; anchor count `1`. Diff `401a402,403 > if r.status == REPLY_READY:` / `> OS.delay_usec(2000000)`. Check-only: control `errors=0`, DR19 `errors=0`, syntax-error control `errors=2`, all rc 0. `REPLY_READY` is the enum value at `:609` |
