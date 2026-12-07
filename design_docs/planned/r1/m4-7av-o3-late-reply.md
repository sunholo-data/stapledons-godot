# M4.6 row 7av O3 — the frame does not block on a late sim reply

**Status:** Planned — **revision 2**, final bounded refinement after quorum round 2 (3/3 block with concrete fixes; see [round 2](#quorum-round-2-and-revision-2-narrow-refinement-carve-out)) — mission iteration 144, designer, unattended, under [D-172 C](../../stapledon-mission.md#decision-ledger) · **Release:** R1 · **Milestone:** M4.6, queue row 7av option O3 (M4 AC12, bar clause 4) · **Priority:** P1<br>
**Implements:** [D-171 B and D-172 C](../../stapledon-mission.md#decision-ledger) ("design O3 next … own design doc, dev build, and Mark's OK before merge"); [M4 AC12](m4-first-journey.md) (`make bench SCENE=bridge`, bar clause 4); [row 7av's attribution, option O3](m4-7av-transit-hitch-attribution.md#design-the-options-for-mark-none-is-built); R1 foundations M4.6 in the design repo ([roadmap/r1-foundations.md](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r1-foundations.md), [journey system](https://github.com/sunholo-data/stapledons-design/blob/main/features/phase3-gameplay/journey-system.md)). Physics: no spec section changes — γ, 1−β and every rendered physics value still come from the sim ([relativity spec](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md)); O3 adds no physics formula in GDScript. The design repo is not checked out in this sandbox (V16); the in-repo links are the local canon.<br>
**Depends on:** the published and pinned decision-day fix (social_dynamics 0.4.1, crew_core 0.6.1, PR #509) at base `70c1af13` (V1, V2), whose measured residue this row addresses: a decision day still costs 73–85 ms per call against the 50 ms tick window ([iteration 143](../../reports/7av-iter143/README.md), V12); D-147 (the 16.7 ms bound and the docked-control validity rule stay, Mark's alone to change); the bench method ([7m-ac1-iteration-103.md](../../reports/7m-ac1-iteration-103.md), [7md quiet2 predicate](m4-7md-docked-p99-attribution.md)); [the sortedJson design and report](m4-7av-sortedjson-keyed-sort.md) (iterations 108–109) and [publish-and-pin](m4-7av-publish-and-pin.md) (iterations 140–143).<br>
**Estimated:** ~412 tracked LOC across M1 (~130), M2 (~12), M3a (~175), M3b (~90), and M4 (~5), plus one untracked drill wrapper.

## Game vision alignment

Scored with the `game-vision-designer` feature-validation method. `../stapledons-design/vision/core-pillars.md` is not readable in this sandbox (V16, rc 1), so the scores use the [iteration 109 pillar table](m4-7av-sortedjson-keyed-sort.md#game-vision-alignment) as the local reference — the same substitute iteration 141's quorum accepted ("canon readability rc 1, with the local alignment table as a positive read", [publish-and-pin V1](m4-7av-publish-and-pin.md)).

| Pillar | Relevance | Score | Alignment |
|---|---:|---:|---|
| Choices Are Final | + | 0 | No choice, refusal or outcome changes. Intent ticks keep today's exact send-and-wait semantics; queued intents flush on the same tick numbers (D3, D4). |
| The Game Doesn't Judge | 0 | 0 | No copy, dialogue or judgement change. |
| Time Has Emotional Weight | + | 0 | Pacing is untouched: dtau per tick stays a fixed constant or a world-derived value (V10). Each late boundary holds the previous world and drops one 50 ms slot of pacing. The counters record how many slots the run actually skipped (D2). The callout and the option are OQ1. |
| The Ship Is Home | ++ | **+1** | The decision-day stall — a 73–85 ms frame every 53–54 ticks, the per-run 55–98 ms maximum's candidate — leaves the frame. The home's motion stops hitching on the crew's monthly decision day. |
| Grounded Strangeness | 0 | 0 | No content change. |
| We Are Not Built For This | 0 | 0 | The crew's decision day still costs what it costs in the sim; O3 hides the wait, not the work. The upstream decomposition (report F3) stays open. |
| Hard sci-fi authenticity (spec) | 0 | 0 | No physics change: the sky still takes β, γ, 1−β, heading and position from the sim's `world` (V9); nothing is recomputed in GDScript. |
| **Net** | | **+1** | **Go under Mark's attended D-172 C.** No pillar is negative. The 0s are neutral alignments, not conflicts; the one pillar O3 moves is The Ship Is Home (+1). |

**Callout (the stop rule):** no pillar scores below 0. Every 0 is a neutral score with its reason in the row. If Mark reads any 0 as a stop, the pillar to look at is Time Has Emotional Weight (OQ1): O3's only pacing-visible effect is that ship time falls behind wall time by the dropped dtau of a skipped interval, bounded by the observed skipped slots.

## Problem

AC12 requires live-transit p99 < 16.7 ms at 2560×1440 (`make bench SCENE=bridge`). Every counted run so far misses on a small tail of slow frames, not on the steady state (p50 ≈ 10.6 ms everywhere; 23–47 of ~3,200 frames over 16.7 ms; [iteration 103](../../reports/7m-ac1-iteration-103.md)). The attribution measured that tail's game-side component: **the frame waiting on the sim**.

1. **Every 53–54 ticks the sim's step costs far more than the tick window.** crew_core's monthly auto-run decision day (D-76; ticks 406, 460, 513, 566, 620 in the recorded cruise) cost 62.6–64.8 ms of step plus 17.6–18.1 ms of reply encoding on the VM, ~80 ms per reply, against ordinary ticks' 0.32–1.02 ms step; the frame waited 11.0–92.5 ms of it ([attribution, iteration 108](m4-7av-transit-hitch-attribution.md#iteration-108-where-the-crew-replys-time-goes), V13).
2. **The published sortedJson fix cut about a third of the step, byte-identically, and it is pinned at base — but a decision day is still over the window.** On the recorded day-460 input, 50 calls per run: 118.44 → 80.20, 113.64 → 84.72, 108.16 → 73.34 ms per call (~31 %), replies byte-identical (640 lines, sha256 `dd62855c…1d04` both pins; [iteration 143](../../reports/7av-iter143/README.md), V12). The tick window is 50 ms (TICK_HZ 20, `ui/galaxy_map.gd:58`), so ~44 ms of step plus ~18 ms of encoding still lands across a boundary.
3. **The frame blocks because every tick boundary drains before it decides.** `GalaxyMap.tick()` starts with `if not sim.drain()` (`ui/galaxy_map.gd:985`), and `send()` itself drains first (`bridge/sim_bridge.gd:327`). `drain()` on an in-flight tick blocks in `_read_state(deadline = now + 2000, "step_timeout")` (`bridge/sim_bridge.gd:351–359`), whose loop polls the pipe every 2 ms until a complete reply line arrives (`:557–582`). The 2026-10-14 pipelining pass (commit `76ec1785`) made the *send* of an intent-free heartbeat non-blocking (`:384–386`), but the *next* boundary's drain still waits for that reply — so a 73–85 ms decision-day reply stalls the frame at the next boundary for however much of it has not elapsed yet (V3, V4).
4. **The AC12 bench already runs with pipelining on**, so this is what it measures: the flag `journey_sim.pipelined = journey_auto_tick and not benchmark.running` (`demos/ship_geometry_demo.gd:502`) is off only for the ship-demo *views* benchmark (`demos/ship_demo_benchmark.gd`, a different harness); the AC12 driver `tools/m4_ship_bench.gd` never runs it and sets `journey_auto_tick = true` for the transit phase (`:78`). O3 is therefore a change the bench can see (V7, V8).

The boundary cannot assume a reply fits in the pipe. Cruise lines are 33.0–42.6 KB, and tick 460 is 38,908 bytes including LF. The Darwin SDK defines a 16,384-byte normal pipe and a 65,536-byte large pipe. The host Godot pipe filled to 65,536 bytes in V25.

## Goals and non-goals

**Goals.**

- Keep ordinary tick boundaries responsive with a non-blocking poll that bounds both pipe reads and newline scanning. AC1 and AC2 require pre-expiry fixture polls within 10 ms (D1).
- Use one send-anchored 2000 ms deadline for an in-flight tick, including blocking drains reached by `send()` and `stop()`. A boundary with fresh bytes at expiry gets one completion attempt capped at 50 ms. A silent or endlessly streaming child fails on the first boundary that starts at or after expiry (D2, AC2).
- Apply an over-capacity reply within one boundary of its last byte and recover a pending healthy reply after a 2500 ms host stall (AC2). Record skipped slots and their nominal wall time (AC1, AC11).
- Preserve intents, refusals and input order (D3, D4). Keep sub-milestones under ~250 LOC, the counted re-measure separate from merge, and Mark's dev-build OK as the last gate (D-172 C).

**Non-goals.**
- No change to the 16.7 ms bound or the docked-control validity rule (D-147; both are Mark's).
- No change to the sim: `sim/` is untouched; `sim/core.ail` stays pure and passes `--strict-bytecode` (AC7). The delay used by the new test lives in the existing `tests/fixtures/fake_sim.py` harness (V15), never in the sim.
- No change to dtau policy or pacing constants; no catch-up carry of skipped dtau (rejected in D2 — it would make the sent stream timing-dependent).
- No physics formula in GDScript, no shader change, no new SR/GR visual (D5): γ and 1−β still come from the sim (`interior/interior_sky.gd:198–216`).
- Not O2 (the hidden-map redraw gate, [attribution](m4-7av-transit-hitch-attribution.md#design-the-options-for-mark-none-is-built)): a separate row if the re-measure still misses.
- No change to `tools/m4_ship_bench.gd`'s targets, exit codes or structure (D6).
- The Sgr A* visit (`demos/black_hole_visit.gd`) keeps its synchronous sim (it never pipelines; V6); not on AC12's path.

## Design

### D1. The non-blocking read, and where it is called

`_read_state()` currently searches `_line_bytes` from the start, then calls the non-blocking `_pipe.get_buffer(4096)` until a full line appears. It sleeps 2 ms on an empty read from a live child and fails at its deadline. V19 measured 1000 empty reads at a maximum of 2 µs. V25 measured a readable Godot pipe with an 81,921-byte line split across two flushes, with a partial line visible between them.

1. Share framing and parsing between `_read_state()` and `drain_tick()`. Keep `_line_bytes` and a scan cursor across calls. Search only unscanned bytes and charge both bytes read and bytes searched against the work limit. A newline-free prefix is never rescanned at the next boundary. Preserve the existing handling of non-JSON lines, `bad_response`, and the final reply of a child that exited (V22). Test liveness after consuming buffered and readable data.
2. At a tick boundary, `drain_tick()` returns `DRAIN_OK` without I/O when nothing is in flight. Otherwise its ordinary pass has **192 KiB of combined read and scan work** with reads capped at 4096 bytes each. A pass that has appended bytes can retry immediately for at most **2 ms** in total to catch the rest of the line. An empty pipe with no fresh progress returns straight away. Keep any incomplete bytes and cursor, and check the original send deadline on a work or time yield (D2).
3. An expired boundary with fresh bytes can spend a reserved **192 KiB** on one completion attempt. The **384 KiB per-call combined limit** includes both passes, and the 50 ms clock is measured from entry into that expired boundary. Check wall time between chunks, bound each search to the remaining allowance, and stop on time or byte exhaustion. The completed line goes through the shared parser and `_finish(tick)` once. M1 specifies progress accounting and the order of the deadline and result checks.
4. **Blocking callers.** `drain()` computes `min(now + 2000, _inflight_at + STEP_LATE_AFTER_MS)` before clearing `_inflight` and passes it to `_read_state()`. This covers the pre-send drain inside `send()`, teardown via `stop()`, and the pre-`new_game()` drain. A direct caller can still wait for the remaining time on the original tick. V24 identifies live paths that can use this wait. The no-in-flight early return, handshake, and the synchronous wait for a newly sent intent tick retain their existing budgets.

`GalaxyMap.tick()` (`ui/galaxy_map.gd:985`) and `SolarDeparture.step()` (`demos/solar_departure.gd:171`) poll at their existing 20 Hz boundaries. `DRAIN_LATE` returns before further decisions and the next boundary tries again. The map's per-frame tick-change check refreshes the HUD in the frame that applies the reply (`ui/galaxy_map.gd:1065–1067`). The title refers to these ordinary boundaries. D2 defines the bounded completion at expiry, and V24 identifies the direct blocking callers outside the boundary.

### D2. Late slots, progress and the send deadline

| Condition | Boundary behaviour |
|---|---|
| Complete reply | Apply through `_finish(tick)` and return `DRAIN_OK`, including when the poll starts late. A complete final reply remains eligible after child exit (V22). A dead child in an exhausted pipe produces `child_eof`. An invalid state line produces `bad_response`. |
| Incomplete reply before expiry | Return `DRAIN_LATE`. Send nothing and preserve `_inflight`, `_line_bytes`, and the scan cursor. The accumulator consumes the slot (`demos/ship_geometry_demo.gd:503–507`, `ui/galaxy_map.gd:1068–1073`). Each return increments `late_skips` by one and `late_ms_total` by 50 nominal boundary milliseconds. The ship clock drops that slot's dtau. Carrying it forward would make the next input depend on wall timing (D4, V10). |
| Incomplete reply at expiry, no new bytes in this poll | Fail `step_timeout` on that boundary. Previously buffered partial bytes keep their meaning as progress on their original pass. `_inflight_progress_at` records the most recent append and a per-pass byte count distinguishes fresh progress even when timestamps tie. |
| Incomplete reply at expiry, fresh bytes in this poll | Give the reply one completion attempt with the 50 ms wall deadline and the reserved work allowance from D1. Return `DRAIN_OK` if it completes. On exhaustion with no valid reply, fail `step_timeout` **on this same boundary**. Additional bytes update `_inflight_progress_at` without extending the deadline or restoring the allowance. This is how the same rule accepts a healthy partial reply after a stall and times out an endless newline-free stream. |
| Caller result and timing | `DRAIN_LATE` returns benign `true` from either driver and leaves the previous world current. `DRAIN_FAIL` uses the existing failure path. `send_ms_total` includes time spent in the boundary poll and any completion attempt so the bench still measures main-thread sim-link time. |

A boundary is at expiry if it starts at or after `_inflight_at + STEP_LATE_AFTER_MS`. If a pre-expiry pass crosses the deadline or spends its work allowance, it returns promptly with `DRAIN_LATE` for a pending reply. The first call starting at or after expiry owns the decision. A silent child gets zero reply-wait at expiry, and a progressing reply gets at most 50 ms inside that call, plus existing teardown on failure. V20 measured **2113–2239 ms from send through return** on the loaded baseline with **37–49 ms** of teardown. The AC2 fixture window is **[2000, 2500] ms**. Its 261 ms margin above V20's slowest result includes a 190 ms allowance based on the largest observed boundary gap and the 50 ms completion allowance, leaving 21 ms. The existing blocking-path `< 3500 ms` test stays in AC5.

A 73–85 ms reply crosses a 50 ms slot before arrival. Partial delivery can defer application across further boundaries, so V12 does not establish a 1–2-skip maximum on decision days. AC2 checks application within one boundary of the final byte for the two-flush fixture, and AC11 reports the observed skip count and milliseconds in live transit.

### D3. Intents: what happens when the player acts while a heartbeat is late

Today a tick carrying intents is never pipelined (`bridge/sim_bridge.gd:333–341`, `:384`; the only `pipelined_ok = true` callers are the map's heartbeat `ui/galaxy_map.gd:1006`, the tour's cruise heartbeats `demos/solar_departure.gd:190, 194`, and the equivalence test — V6), so its refusals and order are exact. O3 changes none of that:

- A player action queues exactly as today: the map's `_queue`/`_pending` (`ui/galaxy_map.gd:977, 1005`), the bridge's `queued` (`:714–715`, the Crew page), or the relay's `_queue` (drained at send time by `take_intents()`, `bridge/ai_relay.gd:93–96`, `bridge/sim_bridge.gd:377`).
- The next boundary after the action calls `drain_tick()`. If the heartbeat's reply is late, the boundary skips; the queued intents stay queued and flush with the **first tick that is actually sent** — which is tick `world.tick + 1`, the *same tick number* a blocking run would have used, because tick numbering derives from applied replies (`bridge/sim_bridge.gd:368`), and skipping sends nothing. The intent tick then waits for its own reply as today (`send()` → `_send` → `_read_state(now + 2000)` → `_finish`, `:327, 387–390`): refusals (`last_refused`, `queued_refused()`, `caller_refused()`) and the stale-commit replan (`ui/galaxy_map.gd:1014–1016`) are untouched.
- **Order proof.** Sends are strictly sequential: a send happens only after the previous reply was applied (by `drain_tick` returning `DRAIN_OK` at the boundary, or by `send()`'s internal drain at `:327`, bounded by the same send deadline). The intent order within a send is unchanged (`intents + queued + relay_intents`, `:371–378`). Therefore the *sequence of input lines* is identical to a blocking run's: same tick numbers, same dtau per tick, same intents attached to the same ticks — only the wall time between lines differs. AC3 asserts it byte for byte with a skip injected between sends.

### D4. Determinism and replay

**The property O3 keeps.** The sim has no hidden state; same seed and inputs give byte-identical output. O3 does not touch the sim, the seed, or any input *content*; what it changes is *when* boundaries send. With drop-not-carry (D2) and boundary-only skips:

- **The sent stream is byte-identical to a blocking run's, given the same player actions.** Every heartbeat carries the same dtau (a fixed constant per phase, or `pacing.step`, which derives from `world.clock.tau` and plan fields — never wall time, V10); intent ticks carry the same intents on the same tick numbers (D3). `sent_log` (`bridge/sim_bridge.gd:159, 379–381`), the `record_path` tee (`:462–467`) and every recorded log therefore replay byte-identically through the sim: whatever was sent is a complete, deterministic input journal.
- **A live run's input sequence stays timing-independent in every component O3 touches.** dtau is never wall-derived (V10); skipped intervals drop rather than change the next dtau; intent and relay flush points can move by the skipped boundaries. The one pre-existing wall-time dependence O3 can shift is the async AI path: the relay can enqueue an intent when a provider reply lands (`bridge/ai_relay.gd:174–192`), and `take_intents()` runs at send time, so a delayed send can carry a relay intent that arrived inside that window. That was already true across frames before O3 (the enqueue instant is wall-driven); the recorded journal remains a faithful record, and replaying it reproduces the run exactly.
- **The scripted minimum-path proxy and the named replay, capture and smoke controls use synchronous input paths** (V18): scripted drivers turn auto-tick off or drive ticks themselves with `pipelined` false — the playthrough harness disables node `_process` and calls `demo.journey_tick()` directly (`tests/m4_playthrough_ship.gd:72, 135`), the export smoke sets `journey_auto_tick = false` first (`demos/ship_geometry_demo.gd:879`), the capture harness the same (`tools/m4_ship_capture.gd:50`), and the AC12 bench's commit runs before auto-tick is enabled (`tools/m4_ship_bench.gd:36, 78`). `make replay`, `make parity` and `make strict` replay *recorded files*, which O3 cannot alter. The minimum-path proxy (`make playthrough`, `make playthrough-time`, bar clause 4: plan → commit → transit → arrive → news, under 10 minutes, byte-identical replay) is synchronous end to end. The live game, the AC12 bench and the pipelined equivalence runs exercise O3 (V24).

### D5. What the player sees

**Per tick, not per frame.** The render side reads `sky_world`, a per-tick copy of `sim.world`: `_apply_journey_world()` duplicates the world, sets the camera heading and calls `sky.apply(sky_world)` after every applied tick (`demos/ship_geometry_demo.gd:1255–1266`); `InteriorSky.apply` takes β, γ, `one_minus_beta`, heading, position and GR straight from that dictionary and sets them on the starfield, background and system view (`interior/interior_sky.gd:198–216`). The HUD label is rebuilt per frame but from the same per-tick `sky_world` (`:549, 1744–1748`); the map's per-frame self-heal refreshes when `sim.world.tick` changed (`ui/galaxy_map.gd:1065–1067`); the map's own `refresh()` runs at the end of every `tick()` (`:1020`). **There is no interpolation between ticks today, and O3 adds none.**

Each skipped boundary keeps the previous world current for another nominal 50 ms slot. β, γ, the clocks and the transit card advance when the reply applies. `stepped` observers then fire once in the same order. They include voyage sound (`audio/ship_sound.gd:75, 131–132`), the crew console (`ui/crew_console.gd:90`), the console log (`demos/ship_consoles.gd:1096–1102`), and archive narration (`demos/ship_geometry_demo.gd:1073`).

**SR/GR visuals: unchanged.** Every rendered physics value is the same sim output applied to the same uniforms; O3 changes no value, no formula, no shader. The sequence of *rendered frames* per wall second can differ during a late window only in that one valid world is held longer — which already happens under any frame stall. Therefore no spec check values, no GPU golden case and no human-reviewed render are triggered by O3 itself; the existing goldens stay green because their drivers are synchronous (D4, AC8). If a reviewer disagrees and wants a golden row for the held-frame case, that is OQ3's tail, not a silent addition.

### D6. The bench after O3, and what AC12 measures

- **Existing bench path.** The AC12 bench already measures the live pipelined path (V8): `tools/m4_ship_bench.gd` sets `journey_auto_tick = true` for transit (`:78`) and never touches `benchmark.running`, so `demos/ship_geometry_demo.gd:502` leaves `pipelined` on. O3 is exercised by every counted run. The `not benchmark.running` term at `:502` stays: it belongs to the ship-demo *views* benchmark, which freezes all gameplay ticks so its per-view frames carry no sim I/O — a gate that predates pipelining (V7) and that O3 keeps.
- **What changes in the bench's output:** the per-frame `sim_wait` column (`send_ms_total` deltas, `tools/m4_ship_bench.gd:91, 100–102`) reports elapsed time in the bridge — a late boundary contributes the time spent polling. The bench adds one line with transit-only `late_skips` and `late_ms_total` deltas (M4, AC11). The transit p99 and the slow-frame count are the arbiter AC12 names, and they are exactly what O3 moves: the sim-wait class was 11.3 % of the slow frames and the per-run maxima (55–98 ms) were its candidates.
- **The re-measure is a separate, GPU-gated step that does not gate the merge** (CLAUDE.md's merges rule: "a merge never waits on the GPU or a quiet host"). AC11 names the counted-run protocol: quiet pre-check, `make bench SCENE=bridge`, quiet re-check 3 s after, docked control p99 ≤ 16.7 for the run to count (D-147), reported in the row's record (AC11).

## Design by sub-milestone

### M1 — `SimBridge` reply poll, deadlines and counters (~130 LOC)

The shared consumer returns a status (`REPLY_READY`, `REPLY_PENDING`, `REPLY_EOF`, `REPLY_BAD`), the number of bytes appended during the pass and whether it yielded on an empty pipe or exhausted its allowance. `_line_scan_at` is the next byte to inspect. Use a forward-only search over at most the unspent allowance. Clamp each read size to the remaining allowance and charge the bytes returned. Every scan charges the bytes visited including LF. Keep the unscanned suffix when the allowance runs out. After a newline, consume its prefix once, reset the cursor to the start of the remaining suffix, and use today's strip, JSON and dictionary checks. Losing a non-JSON line consumes work on the same budget. Reset the cursor with the buffer on teardown and transfer it with the buffer in `_adopt_warm()` (`:250`). The blocking `_read_state()` wrapper continues on a work yield, sleeps 2 ms only on an empty pipe, and uses its caller's absolute deadline for every batch.

The following sketch fixes the decision order. `poll_reply()` reads and scans in bounded chunks using the shared consumer. Its 2 ms envelope allows immediate retries only after new bytes in that pass. `complete_reply()` may wait on an empty pipe and yields to the child with waits up to 2 ms, clamped to the remaining time. It keeps both the buffer and cursor and checks the same absolute cutoff on every retry. A bounded pass reaches EOF only when no bytes remain readable and the child has exited.

```gdscript
## O3 (row 7av, D-172 C): bounded reply work at the existing tick boundaries.
const DRAIN_OK := 1
const DRAIN_LATE := 0
const DRAIN_FAIL := -1
const STEP_LATE_AFTER_MS := 2000
const POLL_PASS_BYTES := 192 * 1024  # each read byte and each scanned byte costs one
const POLL_RETRY_US := 2000
const REPLY_COMPLETION_US := 50000
const TICK_BOUNDARY_MS := 50  # both O3 callers tick at 20 Hz (V13, V26)
var _inflight_at := 0  # milliseconds, taken immediately before writing the pipelined input
var _inflight_progress_at := -1  # last byte arrival observed for this tick, monotonic microseconds
var _line_scan_at := 0
var late_skips: int = 0
var late_ms_total: int = 0

func drain_tick() -> int:
	if _inflight < 0:
		return DRAIN_OK
	var t0 := Time.get_ticks_usec()
	var deadline_us := (_inflight_at + STEP_LATE_AFTER_MS) * 1000
	var expired := t0 >= deadline_us
	var poll_until := t0 + POLL_RETRY_US
	if not expired:
		poll_until = mini(poll_until, deadline_us)
	var r = poll_reply(POLL_PASS_BYTES, poll_until)
	if r.status == REPLY_PENDING:
		# On every yield check the original deadline. A call that began before it still yields.
		var can_skip := Time.get_ticks_usec() < deadline_us or not expired
		if can_skip:
			send_ms_total += (Time.get_ticks_usec() - t0) / 1000.0
			late_skips += 1
			late_ms_total += TICK_BOUNDARY_MS
			return DRAIN_LATE
		if r.new_bytes > 0:
			r = complete_reply(POLL_PASS_BYTES, t0 + REPLY_COMPLETION_US)
		# The completion may exhaust time or work. Neither earns a further attempt.
	return finish_drain_tick(r.status, t0)
```

`finish_drain_tick()` captures the tick, clears `_inflight` and progress before callbacks, accounts for elapsed `send_ms_total` as the blocking drain does, and maps the statuses through `_finish`, `child_eof`, `bad_response`, or `step_timeout` for `REPLY_PENDING`. Each append stamps `_inflight_progress_at`; `new_bytes` is local to the ordinary pass and is zero for a scan of existing bytes alone. The 50 ms deadline bounds completion I/O and retries, with parsing of a completed line and `_fail` teardown reported separately. Taking `_inflight_at` just before `_write()` anchors both paths to the same send. On the pipelined branch `_send()` sets `_inflight` and resets progress for the new tick (`:384–386`).

The defence-in-depth edit in existing `drain()` comes **before** `_inflight = -1`:

```gdscript
	var now := Time.get_ticks_msec()
	var deadline := mini(now + 2000, _inflight_at + STEP_LATE_AFTER_MS)
```

Use `_read_state(deadline, "step_timeout")` in that branch. Keep `send()`'s `drain() and _send(...)` short circuit so a timed-out tick prevents a second write.

### M2 — The two drivers (~12 LOC, `ui/galaxy_map.gd`, `demos/solar_departure.gd`)

```gdscript
# ui/galaxy_map.gd, replacing line 985's "if not sim.drain(): return false":
	var d := sim.drain_tick()
	if d == SimBridge.DRAIN_LATE:
		return true # O3: the reply is late; this boundary sends nothing, no error
	if d != SimBridge.DRAIN_OK:
		return false

# demos/solar_departure.gd, replacing line 171's drain:
	var d := sim.drain_tick()
	if d == SimBridge.DRAIN_LATE:
		return true # a late heartbeat: no decision this boundary (the drain is before any decision)
	if d != SimBridge.DRAIN_OK:
		failed = sim.last_error
		return false
```

`journey_tick()` keeps its existing accumulator and per-boundary world re-apply. V21 measured a dwell world of about 26 KB and `duplicate(true)` at 0.125 ms mean and 0.425 ms max. The same re-apply runs on the tour's existing pause, attitude hold, pending choice and crossing-card boundaries. The live post-`true` paths consume the slot, refresh presentation and run the existing leg checks. `SolarDeparture.step()` returns before changing its decisions, dwell or interlude on `DRAIN_LATE`. The updated skip count comes from AC11, since V25 established that wire delivery can span several bursts.

### M3a — Existing late-reply arms, send deadline and split-reply fixture (~175 LOC)

Use `tests/fixtures/fake_sim.py`, the existing allowlisted protocol harness (V15), and `tests/test_sim_late_reply.gd`. Hello and new_game remain immediate. Each assertion starts with its arm name. The SceneTree test prints `sim-late-reply: N passed, 0 failures` only when all checks pass.

- **`late_bound`** uses `slow_step 120` (delay on input replies). Measure each pending boundary within 10 ms. Assert `DRAIN_LATE`, `_inflight` still set, unchanged `world.tick`, `sent_log` and record file, and exact increments of one `late_skips` and 50 `late_ms_total` per skip. Require at least one skip. On landing assert `DRAIN_OK`, `world.tick + 1`, `stepped` once, and counters unchanged on success and a subsequent idle drain. The positive control calls blocking `drain()` immediately after the same send and asserts ≥ 100 ms.
- **`late_timeout`** uses `silent_step`. Drive boundaries from `t_send + n × 50 ms` to avoid accumulated sleep drift (V20). Each pre-expiry call returns `DRAIN_LATE` within 10 ms. The first whose entry age is ≥ 2000 ms returns `DRAIN_FAIL`, reports `step_timeout`, cleans the child and returns within 300 ms of call entry and [2000, 2500] ms from send. An arm deadline of 3000 ms prints `FAIL late_timeout: 3000 ms wall bound` if the deadline never fires (DR3).
- **`late_order_identity`** compares the scripted synchronous and pipelined sequences with 70 ms replies and a skip. Assert byte-equal `sent_log`, `world`, `crew` and `last_refused`, including the intent tick number. **`late_tour_boundary`** and **`late_map_boundary`** exercise the two drivers with a pending heartbeat and assert benign `true`, no send and subsequent progress, with no tour `failed` flag or map error.
- **`late_child_exit`** uses `reply_then_exit` (send the first full input reply, then exit). Assert that a dead child's final reply applies on the next poll, including the tick increment and empty `last_error` (V22). Check `child_eof` on the empty-pipe dead-child control.
- **`late_send_during_inflight`** uses `silent_step`. Send a pipelined heartbeat, then use short, monotonic-clock waits to call public `send()` directly near `t_send + 1900 ms` with the heartbeat still in flight. Assert a false result, `step_timeout`, send-to-return **[2000, 2500] ms**, and no second input in the record. The control checks the pre-call age is below 2000 ms so it measures the remaining wait. DR7 restores the old fresh 2000 ms wait.
- **`late_partial_reply`** uses `big_reply`. Take the usual valid fixture state reply and pad one JSON string to **81,921 bytes including LF**, with **69,632 bytes** in flush one and **12,289 bytes** in flush two. Sleep **10 ms after the first flush completes** before writing the second. The first flush exceeds the measured capacity by itself (V25), so it can still be pending when the stalled main thread wakes. A test-only sidecar timestamps the finished second flush using system time (`time.time_ns` in Python, `Time.get_unix_time_from_system` for boundary entry in Godot). The send deadline and poll durations use the engine’s monotonic clock. In the 50 ms schedule, require an incomplete `DRAIN_LATE` with new bytes, then apply exactly once on or before the first boundary after the last byte. Separately start a fresh heartbeat with `big_reply` and withhold main-thread polls for **2500 ms**. Use a test subclass that counts calls to the completion helper and delegates to `super` to verify that the resumed call takes that path once, returns `DRAIN_OK`, applies the padded reply and leaves `last_error` empty. The small gap and over-capacity first flush exercise the completion after expiry (DR8).

### M3b — Newline-free stream, independent watchdog and gate (~90 LOC)

- Add `newline_free_stream` to `fake_sim.py`: after immediate hello/new_game, write and flush successive 4096-byte chunks with no LF starting with the input and keep writing past the 2000 ms send deadline. Stop on closed pipe or test teardown. Require readable, nonempty chunks before expiry and one call to the delegated completion helper on the first expired poll so the test exercises the fresh-progress exception. A fixture readiness marker starts polling after writing begins.
- **`late_stream_no_newline`** drives the same anchored 50 ms schedule as `late_timeout`. Pre-expiry polls must return `DRAIN_LATE` within **10 ms**. At the first boundary entered at or after expiry, even with fresh bytes, require `DRAIN_FAIL` with `step_timeout`, child cleanup and the AC2 elapsed bounds. The single 50 ms completion or its remaining byte allowance can be used on this one call. The arm also checks partial-byte retention and monotonic cursor advance on the known newline-free prefix.
- Run a watchdog **outside Godot**, as a test-only supervisor mode of the existing Python fixture harness. Launch the test process in its own process group and supervise the stream arm first. A flushed begin/end marker pair identifies each `drain_tick()` call and carries entry age, result and engine-measured duration. The supervisor independently checks the 10 ms limit on each pre-expiry result and the first-expired result. A per-call **300 ms** external timer from the begin marker bounds a call that never sends an end marker. This secondary timer permits marker delivery and teardown, and returning polls still have the 10 ms assertion. On expiry of that timer print `FAIL late_stream_no_newline: drain_tick watchdog`, kill and reap the process group, and exit nonzero. Keep the gate's overall timeout as the outer bound.
- Add `late-reply-test: import` beside `sim-pipeline-test` (`Makefile:1455–1456`). Run the test through `$(SCRIPT_GATE) late-reply-test $(SCRATCH)/late-reply.log 600 '^sim-late-reply: [1-9][0-9]* passed, 0 failures$' -- python3 tests/fixtures/fake_sim.py poll_watchdog $(GODOT_SIM) --headless --path . --script tests/test_sim_late_reply.gd`. The supervisor forwards output and Godot's status when the watchdog passes. The gate requires the summary, no `SCRIPT ERROR` and a successful, bounded exit (`mk/script-gates.mk:1–6`). Existing gate baseline stays at 118 ungated invocations.
- Re-run `make sim-pipeline-test` (AC4). The equivalence harness's guided pipelined loop at `tests/test_sim_pipeline.gd:64–66` currently calls `step()` without real boundary spacing. Check the existing identity gate on the implementation, since a fast test loop can spend its attempt cap on `DRAIN_LATE`. If required to keep the equivalent-input control, pace only its pipelined pending iterations at the existing boundary cadence so the loop represents the live driver. The existing acceptance assertions remain in force.

### M4 — Measurement and review (~5 LOC plus record)

- In `tools/m4_ship_bench.gd`, snapshot both counters at the start of the measured transit window and print their deltas as `bench-bridge: late_skips=<n> late_ms_total=<ms>` at the end. Include that line with the docked-control and frame-ms lines in the AC11 record. Keep the same sampling, validity, target and exit codes.
- AC11 runs the AC12 re-measure under the D-147 counted protocol. AC12 records Mark's dev-build OK (D-172 C).

## Acceptance criteria (each a command, run from the repo root of any clone)

| # | Criterion | Command |
|---|---|---|
| AC1 | Pre-expiry ticks on a 120 ms slow reply return within 10 ms and send nothing while late. They preserve the pending tick and increment `late_skips` and `late_ms_total` by one and 50 respectively per skip. The reply applies once. An immediate blocking `drain()` positive control takes ≥ 100 ms. | `make late-reply-test` (`late_bound`, gated on `^sim-late-reply: [1-9][0-9]* passed, 0 failures$`) |
| AC2 | A silent child and a newline-free stream fail `step_timeout` on the first boundary whose entry age is ≥ 2000 ms. Both return within **[2000, 2500] ms** from send and **300 ms** from call entry including teardown. All pre-expiry polls return within 10 ms, independently checked for the stream. Pending bytes at expiry get a single completion attempt with at most **50 ms** of reply wait and the fixed work allowance. A two-flush reply applies within one boundary of its last byte and returns `DRAIN_OK` after a **2500 ms** main-thread stall. Direct `send()` at about t_send + 1900 ms fails `step_timeout` within the same [2000, 2500] ms window with no second write. A dead, empty child fails `child_eof`. A dying child’s final reply still applies. D2 derives the timing margin from V20. | `make late-reply-test` (`late_timeout`, `late_stream_no_newline`, `late_partial_reply`, `late_send_during_inflight`, `late_child_exit`) |
| AC3 | Byte-identity with a skip injected: same inputs in the same order (`sent_log` byte-equal, intent tick numbers unchanged), same final `world`, `crew` and refusals as the synchronous run; the map and tour boundaries skip benignly | `make late-reply-test` (the `late_order_identity`, `late_tour_boundary`, map-driver checks) |
| AC4 | The existing pipelining equivalence still passes at the new tree | `make sim-pipeline-test` |
| AC5 | The bridge, map, tour, consolidation and playthrough gates stay green (all synchronous drivers, O3-off by construction) | `make sim-bridge ui solar-departure-test ship-demo-consolidation-test playthrough` |
| AC6 | The scripted minimum-path proxy is unchanged (≤ 360 s, byte-identical replay; bar clause 4) | `make playthrough-time && make playthrough SCRIPT=tests/playthrough_min.json` |
| AC7 | The sim is untouched and stays pure: nothing under `sim/` changes and the strict VM core passes | `test -z "$(git diff --name-only origin/main...HEAD -- sim/)" && make strict` |
| AC8 | VM/interpreter parity and the replay goldens are unchanged (12 cases identical) | `make parity && make replay` |
| AC9 | The change set covers the bridge, the two drivers, fixture and gate, the late-reply test and its `.uid`, the additive AC11 counters line, and the changelog fragment. Any pacing adjustment to the existing equivalence harness is limited to AC4 (M3b). No new physics code. | `git diff --name-only origin/main...HEAD` |
| AC10 | The GitHub fast tier is green (the merge gate: lock, policy lints, strict VM, parity, replay golden, crew parity) | `make ci-fast` |
| AC11 | The AC12 re-measure is GPU-gated on a quiet rig with a valid D-147 docked control. The row’s report includes the docked-control and frame-ms lines and `bench-bridge: late_skips=<n> late_ms_total=<ms>` for the measured transit window. The measurement does not gate merge. | `s=.godot/tmp/7av; sh $s/bin/quiet2.sh && make bench SCENE=bridge AILANG=runtime/bin/ailang && sleep 3 && sh $s/bin/quiet2.sh` (extract `quiet2.sh` with [attribution R0](m4-7av-transit-hitch-attribution.md); check `rg -n '^bench-bridge: late_skips=[0-9]+ late_ms_total=[0-9]+$'` on the captured bench log) |
| AC12 | Mark's dev-build OK before merge (D-172 C) — the last gate: the OK and its date are recorded in the ledger row | `make publish-dev` from the PR clone, then Mark installs and OKs: `tools/install_review_build.sh --dev` |

## Mutation drills

Run each mutation in the implementation clone with the expected `FAIL` labels from the row. The wrapper restores the original file, requires an actual mutation, and checks the expected gate result and named assertion. The watchdog emits the stream arm’s failure in the same log that the gate checks. A parser error or a bare nonzero exit cannot satisfy a red drill.

```bash
#!/bin/bash
# usage: m47av_o3_drill.sh ROOT FILE EXPECT(red|green) PERL_EXPR [FAIL_NAME ...]
set -u
ROOT=${1:?ROOT}; FILE=${2:?FILE}; EXPECT=${3:?red|green}; EXPR=${4:?perl}
F="$ROOT/$FILE"; test -f "$F" || { echo "drill: no $F"; exit 2; }
shift 4
mkdir -p "$ROOT/.godot/tmp" || exit 1
T=$(mktemp -d "$ROOT/.godot/tmp/m47av_o3.XXXXXX") || exit 1
trap '[ -f "$T/orig" ] && cp "$T/orig" "$F"; rm -rf "$T"' EXIT
cp "$F" "$T/orig"
perl -0pi -e "$EXPR" "$F"
cmp -s "$T/orig" "$F" && { echo "drill: mutation changed nothing"; exit 3; }
make -C "$ROOT" import late-reply-test AILANG=runtime/bin/ailang > "$T/make.log" 2>&1
rc=$?
case "$EXPECT" in
  green) test "$rc" = 0 || { echo "drill: expected green, make rc $rc"; exit "$rc"; } ;;
  red)   test "$rc" != 0 || { echo "drill: expected red, make rc 0"; exit 1; } ;;
esac
L="$ROOT/.godot/tmp/late-reply.log"
test -s "$L" || exit 1
grep -q 'SCRIPT ERROR' "$L" && { echo "drill: SCRIPT ERROR in the log"; exit 1; }
case "$EXPECT" in
  green) test "$(grep -Ec '^script-gate: late-reply-test ok: sim-late-reply: [1-9][0-9]* passed, 0 failures' "$T/make.log")" = 1 || { echo "drill: expected one gate ok line"; exit 1; } ;;
  red)   test "$#" -gt 0 || exit 1
         for name in "$@"; do
           grep -Eq "^FAIL $name(:| )" "$L" || { echo "drill: missing FAIL $name"; exit 1; }
         done ;;
esac
echo "drill: $EXPECT as expected (make rc $rc)"; exit 0
```

| Drill | Mutation (perl) | File | Target | Must |
|---|---|---|---|---|
| DR1 (the skip is unreachable) | `s/if can_skip:\n(\t+send_ms_total)/if false:\n$1/` | `bridge/sim_bridge.gd` | `make late-reply-test` | `FAIL late_bound`: the first pending boundary fails early instead of skipping and counting the slot. |
| DR2 (a skip corrupts the stream) | `s/(\t+)return DRAIN_LATE/$1_inflight = -1\n$1return DRAIN_LATE/` | `bridge/sim_bridge.gd` | `make late-reply-test` | `FAIL late_bound` and `FAIL late_order_identity`: `DRAIN_LATE` still returns once. The next boundary returns `DRAIN_OK` with no reply applied, and the tick desyncs. |
| DR3 (the timeout stops firing) | `s/STEP_LATE_AFTER_MS := 2000/STEP_LATE_AFTER_MS := 1000000/` | `bridge/sim_bridge.gd` | `make late-reply-test` | `FAIL late_timeout` at the arm's own 3000 ms wall bound. The supervisor records ordinary assertion failures and lets the remaining arms run, so this name is still checked after the stream arm. |
| DR4 (the driver treats late as failure) | `s/d == SimBridge.DRAIN_LATE/d == SimBridge.DRAIN_FAIL/` | `ui/galaxy_map.gd` | `make late-reply-test` | `FAIL late_map_boundary`: the benign skip check goes red. |
| DR5 (green control) | `s/(# O3 \(row 7av)/$1 (drill)/` | `bridge/sim_bridge.gd` | `make late-reply-test` | Exactly one gate ok line. |
| DR6 (no-op is refused) | `s/NO_SUCH_TEXT/x/` | `bridge/sim_bridge.gd` | Wrapper | Exit 3. |
| DR7 (pre-send drain restarts the clock) | `s/var deadline := mini\(now \+ 2000, _inflight_at \+ STEP_LATE_AFTER_MS\)/var deadline := now + 2000/` | `bridge/sim_bridge.gd` | `make late-reply-test` | `FAIL late_send_during_inflight`: direct send returns near 3900 ms from the heartbeat send, outside AC2. |
| DR8 (expired progress is discarded) | `s/if r\.new_bytes > 0:/if false:/` | `bridge/sim_bridge.gd` | `make late-reply-test` | `FAIL late_partial_reply`: the resumed stall poll reports `step_timeout` with a healthy two-flush reply pending. |
| DR9 (readable pipe defeats the poll fence) | `s/poll_reply\(POLL_PASS_BYTES, poll_until\)/poll_reply(0x7fffffff, 0x7fffffffffffffff)/` | `bridge/sim_bridge.gd` | `make late-reply-test` | `FAIL late_stream_no_newline` from the independent watchdog. The mutation removes both ordinary pass limits, so the stream holds the call or breaks the 10 ms assertion. |

## Sub-milestones and estimates

| Sub-milestone | Files | LOC | Gate |
|---|---|---:|---|
| M1 — bridge framing and policy | `bridge/sim_bridge.gd` | ~130 | `make sim-bridge` and the bridge arms in `make late-reply-test` |
| M2 — boundary integration | `ui/galaxy_map.gd`, `demos/solar_departure.gd` | ~12 | `make ui solar-departure-test` and the driver arms in `make late-reply-test` |
| M3a — late, direct-send and partial cases | `tests/fixtures/fake_sim.py`, `tests/test_sim_late_reply.gd` and `.uid` | ~175 | AC1–AC3, DR1–DR8 |
| M3b — streaming case, watchdog and gate | Same fixture/test, `Makefile`, AC4 equivalence harness if needed | ~90 | AC2, AC4–AC6, DR9 |
| M4 — measurement and review | `tools/m4_ship_bench.gd`, report and changelog fragment | ~5 code | AC10–AC12 |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Shared framing drifts from blocking reads | Use one incremental parser. Run `make sim-bridge` and `make sim-pipeline-test` (AC4, AC5) and keep the final-reply-before-EOF test (V22). |
| A long line arrives in separate bursts or the main thread resumes after 2000 ms | V25 measured a partial line across the two flushes. Preserve bytes and scan cursor, use fresh progress for the single 50 ms completion, and exercise both normal arrival and a 2500 ms stall (`late_partial_reply`, DR8). |
| An unterminated stream monopolizes the frame or extends its own deadline | Charge reads and scans to a fixed budget. Fresh bytes can use only one expired-call completion and cannot renew it. The external watchdog can interrupt a stuck call (`late_stream_no_newline`, DR9). |
| An off-boundary `send()` or teardown waits on the pending heartbeat | V24 lists the live entry points. `drain()` takes the lesser of the local and send-anchored deadlines. Direct operations still wait for the remaining original window (DR7). The fixture's `_fail` teardown measured 37–49 ms in V20. The existing hard-kill wait is up to 1000 ms. |
| A healthy delay visibly holds the last world and drops a pacing slot | Each late boundary adds one to `late_skips` and 50 to `late_ms_total`. AC11 records both transit deltas. V21 measured 0.125 ms mean and 0.425 ms maximum for the extra world copy. Partial delivery can increase the observed number of skipped slots. |
| A sim-side delay still costs 73–85 ms on decision days | The upstream decomposition (report F3) and off-cadence bursts (F4) remain open. The counted frame p99 and main-thread sim-link time in AC11 show how much wait this change removes. |
| The accumulator clamps at four slots during a frame stall | The counters count `DRAIN_LATE` results. The existing accumulator clamp can also drop boundary debt outside that count. |

## Open questions for Mark

- **OQ1. The skipped interval's ship time.** O3 drops the dtau of a skipped boundary (the sim clock skips one nominal 50 ms pacing slot per `DRAIN_LATE`, recorded by AC11). The alternative — carrying it into the next tick — keeps ship time in lock-step with wall time but makes the dtau sequence timing-dependent, which breaks the byte-identical input stream this project's determinism rule requires. **Recommended default: drop** (as designed). Mark's call only if he wants ship time to never fall behind wall time on screen.
- **OQ2. The counted-run rule for the AC12 re-measure.** This doc re-measures under D-147 unchanged (pre/post quiet readings, valid docked control). Whether a counted run should also require the in-run contention gate (the attribution doc's OQ1, `gate.sh`) is already Mark's open question there; this row does not change the rule. **Recommended default: re-measure under the existing rule and attach the sampler file, no rule change here.**
- **OQ3. If the quiet-rig re-measure still misses 16.7 ms.** The attribution found the residual tail is mostly in-run contention a pre/post reading cannot see; O3 removes the game-side sim-wait class but cannot fix a contended rig. If a counted run still misses, the next options are O2 (the hidden-map redraw gate) or holding AC12 for a quiet window. **Recommended default: wait for the counted re-measure before designing anything further; O2 only if a counted run still misses on tick-frame game time.**

## Deliverables

- This design doc; then the sprint plan (`m4-7av-o3-late-reply-sprint.md`, a separate step that stops for approval).
- M1–M3: the bridge poll, the two driver edits, the `slow_step`, `reply_then_exit`, `big_reply` and `newline_free_stream` fixture modes, `tests/test_sim_late_reply.gd` and the watchdog-backed `late-reply-test` gate (AC1–AC6), plus the drill wrapper (untracked, verbatim above, as 6pR3's).
- M4: the AC12 re-measure record including both late counters, and the changelog fragment under `changelogs/unreleased/`.
- Mark's dev build (`make publish-dev`) and his OK recorded in the ledger row (D-172 C) — the last gate before merge.

## Quorum round 1 and revision 1

Round 1 (Claude Fable 5.2, GPT-6.2 Astra, Gemini 4 Carbon) returned three rejections on a shared defect. These are revision 1’s changes. Revision 2 updates its timing window, progress rule and blocking call audit below.

- **claude-fable-5-2** — the D1/D2 timeout fallback restarted the 2000 ms deadline at the fallback (~4000 ms to fail for a hung sim), contradicting AC2's own 3500 ms bound and the "identical to today" wording; the get-buffer premise and the fail-time baseline had no verification rows; DR3 would hit the gate's 600 s timeout with no named FAIL. → the ONE deadline is anchored to the send and the first boundary at or past it fails at once, with no second blocking wait (D1, D2, M1 sketch, Goals, Risks); the premise is measured (V19) and the baseline with it (V20); revision 1 narrowed AC2 to a send-anchored return window and the arm has its own 3000 ms wall bound that prints `FAIL late_timeout` (AC2, M3, drills DR1–DR3).
- **gpt-6.2-astra** — a live child that never replies could block a second 2000 ms in the fallback, violating the non-blocking boundary contract and AC2. → the same send-anchored deadline (D1, D2); the `late_timeout` arm measures elapsed from the send and asserts the expiring boundary's own return bound (300 ms; measured teardown 37–49 ms), so a reintroduced block reads red (AC2, M3).
- **gemini-4-carbon** — bounded-wait axiom violation (the same ~4000 ms path); two unmeasured premises: `journey_tick()`'s unconditional `_apply_journey_world()` (a "~40 KB" copy per late boundary) and the no-other-caller assumption; and the dying-child race in `_consume_reply()`'s liveness check. → D1/D2/AC2 as above; every call site of `GalaxyMap.tick()` and `SolarDeparture.step()` enumerated and the re-apply measured (V21: ≈26 KB world, 0.125 ms mean / 0.425 ms max — M2 keeps the re-apply unconditional on that measurement, gating rejected as a wider behaviour change); the race measured on today's path (V22: the final reply applies from a dead child, 77 µs) and covered from birth by the `reply_then_exit` fixture mode and the `late_child_exit` arm (M3, AC2).

Side notes answered with them: the deadline arithmetic and every "identical to today"/"as today" wording are fixed throughout (D1, D2, Goals, Risks, M1); V4 and V14 record the base blocking path. `send()`’s existing tests keep their 3500 ms bound (AC5).

## Quorum round 2 and revision 2 (narrow-refinement carve-out)

Round 2 blocked 3 of 3 with fixes to the existing direction. This is the final bounded revision under the carve-out.

| Reviewer and objection | Revision 2 change |
|---|---|
| Kimi K3 — an uncensused direct send or teardown can restart the 2000 ms wait, and AC2's loaded margin is too narrow. | V24 classifies every call. D1/M1 anchor every blocking drain on an in-flight tick to the original send. `late_send_during_inflight` and DR7 exercise the public API. AC2 uses [2000, 2500] ms and D2 derives the margin from V20’s measured 2113–2239 ms. |
| Claude Fable 5.2 — real replies can be partial, a stalled frame can kill a healthy sim, late skips are silent, and DR2 breaks indentation. | V25 measures day 460 and the host pipe, and exercises two flushes over capacity. D1/M1 preserve progress and give a single 50 ms completion after expiry when new bytes arrived. `late_partial_reply` and DR8 cover the 2500 ms stall. AC1 asserts both counters, AC11 records them, and DR2 preserves indentation and asserts the next boundary's desync. |
| GPT-6.2 Astra — an always-readable unterminated reply can bypass the deadline, and the watchdog cannot interrupt an in-process read loop. | D1/M1 cap reads and scanning per poll, retain the cursor, and check the send deadline on a yield. A stream gets one completion attempt on the first expired call with fresh bytes, with no renewed time or work allowance. `late_stream_no_newline` and an independent watchdog enforce the pre-expiry 10 ms checks and first-expired result (DR9). |

## Verification log

Every premise measured for this doc, with the command and the decisive line. Commands ran from the repo root of `stapledons-godot-iter144` (base `70c1af13`), AILANG v0.56.1 at `runtime/bin/ailang`, Godot 4.7.2 at `/opt/homebrew/bin/godot`. A claim with no row is a claim, not a fact. V19–V22 and V24–V26 use the worktree’s gitignored `.godot/tmp/i144-designer/` (V23). The timing probes use headless `--script`. Each revision 2 probe has its own printed result line.

| # | Premise | Command | Decisive output |
|---|---|---|---|
| V1 | The base commit and a clean tree (the pin landed) | `git log --oneline -1; git status --porcelain` | `70c1af13 Merge pull request #510 from sunholo-data/record/stapledon-iter143`; status empty |
| V2 | The decision-day fix is pinned at base | `grep -n "social_dynamics\|crew_core" sim/ailang.toml` | `:41 "sunholo/crew_core" = "0.6.1" …; :42 "sunholo/social_dynamics" = "0.4.1"` |
| V3 | `send()` blocks on the previous reply before sending | `sed -n '325,330p' bridge/sim_bridge.gd` | `var ok := drain() and _send(intents, dtau, pipelined_ok)` (`:327`) |
| V4 | `drain()` waits up to 2000 ms in a 2 ms busy poll | `sed -n '351,359p;557,582p' bridge/sim_bridge.gd` | `_read_state(Time.get_ticks_msec() + 2000, "step_timeout")` (`:357`); the loop's `OS.delay_msec(2)` (`:565`); deadline → `_fail(timeout_code)` |
| V5 | A zero-deadline `_read_state` cannot be the non-blocking read (it fails and kills the sim) | `sed -n '785,807p' bridge/sim_bridge.gd` | `_fail` sets `world["status"]` and calls `_cleanup()` (`:789`), which kills the child (`:805`) |
| V6 | Intent ticks are never pipelined; the only `pipelined_ok = true` callers are the map heartbeat and the tour's cruise heartbeats | `grep -rn "send(.*, true)\|,true)" --include="*.gd" demos ui main.gd tests` | `ui/galaxy_map.gd:1006` (heartbeat), `demos/solar_departure.gd:190, 194` (cruise heartbeats), `tests/test_sim_pipeline.gd:37`; `main.gd` has none; `demos/black_hole_visit.gd` has none |
| V7 | Why `:502` gates pipelining on `not benchmark.running`: it mirrors the views benchmark's tick freeze, which predates pipelining | `git log -S "if journey_map!=null and journey_auto_tick and not benchmark.running" --oneline \| tail -1; git log -S "journey_sim.pipelined" --oneline` | `fd0cde97` (2026-10-04) added the accumulator gate (the views benchmark freezes gameplay ticks); `76ec1785` (2026-10-14) added `pipelined=journey_auto_tick and not benchmark.running` on the same gate ("tests and scripted runs drive ticks themselves and stay synchronous") |
| V8 | The AC12 bench leaves pipelining ON during transit, so O3 is what AC12 measures | `grep -n "benchmark" tools/m4_ship_bench.gd; grep -n "journey_auto_tick" tools/m4_ship_bench.gd` | only `:9 const Summary := preload("res://demos/ship_demo_benchmark.gd")` (the `summarize` helper); `:36 journey_auto_tick = false`, `:78 = true` (transit), `:105 = false`; `benchmark.running` is never set |
| V9 | Consumers read the per-tick `sky_world` copy; nothing interpolates per frame | `sed -n '1255,1266p' demos/ship_geometry_demo.gd; sed -n '198,216p' interior/interior_sky.gd; sed -n '1065,1067p' ui/galaxy_map.gd` | `_apply_journey_world()` copies `journey_sim.world` → `sky_world` and calls `sky.apply(sky_world)` per tick; `InteriorSky.apply` reads β, γ, `one_minus_beta`, heading, pos from the dictionary; the map self-heals per frame on a tick change |
| V10 | dtau per tick is a fixed constant or world-derived, never wall-dt | `sed -n '58,65p;996,1013p' ui/galaxy_map.gd; sed -n '19,52p' ui/journey_pacing.gd; grep -rn "Transit" ui/transit_harness.gd ui/legacy_screen.gd` | `HOST_DTAU`/`TRANSIT_DTAU` constants; `pacing.step` derives from `world.clock.tau` and plan fields; the wall-dt transit clock (`bridge/transit.gd`) is used only by the legacy harness screens |
| V11 | `test_sim_pipeline.gd` passes at base, run the way the Makefile runs it | `grep -n "test_sim_pipeline" Makefile mk/*.mk` then `PATH=$PWD/runtime/bin:$PATH make sim-pipeline-test AILANG=runtime/bin/ailang` (measured 2026-12-04, load 5.86) | `Makefile:1456` is the only target; the run printed `script-gate: sim-pipeline-test ok: sim-pipeline: 8 passed, 0 failures (rc 0, no SCRIPT ERROR, 49 s of 600 s)` |
| V12 | The decision day after the pin: 73–85 ms per call, replies byte-identical, still over the 50 ms window | `sed -n '1,20p' design_docs/reports/7av-iter143/README.md; cat design_docs/reports/7av-iter143/reply-identity.sha256; tail -3 design_docs/reports/7av-iter143/decision-1-new.log` | pairs 118.44→80.20, 113.64→84.72, 108.16→73.34 ms/call; both reply files sha256 `dd62855c…1d04`; `decision tick 460 reps 50 total_ms 4010` (80.2 ms/call) |
| V13 | The tick window is 50 ms and the decision-day frame wait was measured | `grep -n "TICK_HZ" ui/galaxy_map.gd` + [attribution, iteration 108](m4-7av-transit-hitch-attribution.md) | `TICK_HZ := 20.0`; frame waits 11.0–92.5 ms on decision days, ordinary waits p50 1.11–1.16 ms; the comb is every 53–54 ticks (crew_core's monthly decision day) |
| V14 | The 2000 ms step_timeout has a test at base | `sed -n '308,326p' tests/test_sim_bridge.gd` | `test_step_timeout("silent_step")` asserts `last_error == "step_timeout"` within 3500 ms |
| V15 | The slow reply is injected through the existing harness fixture, not the sim | `grep -n "launch_override" tests/test_sim_bootstrap.gd tests/test_sim_bridge.gd; grep -n fake_sim tools/python-allowlist.txt` | `launch_override = {"bin": "python3", "args": [ … fake_sim.py …]}`; `tools/python-allowlist.txt:14 tests/fixtures/fake_sim.py harness` |
| V16 | The design-repo canon is not readable here; the local pillar table is the reference | `test -r ../stapledons-design/vision/core-pillars.md; echo "rc=$?"` | `rc=1` (no such directory); the [iteration 109 table](m4-7av-sortedjson-keyed-sort.md#game-vision-alignment) is used, as iteration 141's quorum accepted |
| V17 | The session's `ailang messages list --unread` check | `ailang messages list --unread` (bounded 60 s) | timed out at 60 s (messaging env not exported); this is an unattended mission stage, where the protocol skips that step — recorded, not blocking |
| V18 | The playthrough, ship capture, export smoke and the bench's commit use synchronous input paths | `grep -n "journey_tick\|auto_tick\|_process" tests/m4_playthrough_ship.gd tools/m4_ship_capture.gd; sed -n '879,885p' demos/ship_geometry_demo.gd` | the playthrough harness disables node `_process` and drives `journey_tick()` itself (`:72, 135`); the capture sets `journey_auto_tick = false` (`:50`); the export smoke sets it false before its commit (`:879`); the bench's `_commit()` runs before `:78` enables auto-tick |
| V19 | The pipe read the poll rests on does not block: `_pipe.get_buffer(4096)` with no data pending returns an empty buffer at once, on this host's Godot, through the test fixture | `godot --version`; then `godot --headless --path . --script .godot/tmp/i144-designer/probe_v19_get_buffer.gd` (fake_sim.py `silent_step` through `launch_override`, exactly as `tests/test_sim_bridge.gd:25` launches it; 1000 calls timed) | `4.7.2.stable.official.ed1daf0bf`; `probe_v19: PASS 1000 calls, all empty=true, max 2 usec per call` |
| V20 | Today's time-to-`step_timeout` from the send for a pipelined heartbeat plus the next boundary's drain — the loaded baseline used for AC2’s margin — and the failure path's teardown cost | `godot --headless --path . --script .godot/tmp/i144-designer/probe_v20_timeout_baseline.gd` (4 runs, load average 7.2–9.3) | `send_ms=0` (the pipelined send returns at once); `drain` blocks 2000 ms from its own call (`drain_ms=2037–2049`); `from_send_ms=2113, 2178, 2221, 2239`, `teardown_ms=37–49` (the 50 ms boundary gap landed 73–190 ms under load); `last_error=step_timeout`, `child_gone=true` every run. The old wait begins at the drain call and the measured send-to-return interval includes `_fail`/`_cleanup`. |
| V21 | Every call site of `GalaxyMap.tick()` and `SolarDeparture.step()`, each one's post-`true` side effects when nothing was sent, and the cost of the late-boundary re-apply | `grep -rn "\.tick()" --include="*.gd" demos ui tests tools main.gd` (66 hits) + `grep -rn "tour\.step()\|controller\.step()" --include="*.gd" demos ui tests tools main.gd` (30 hits) + `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script .godot/tmp/i144-designer/probe_v21c_tour_world.gd` (the real sim; the probe_v21/v21b pair measured the at-rest world) | 66 `.tick()` = 53 `GalaxyMap.tick()` across 14 files (the 13 `it./gr.` hits are Interior/GrLens); reachable with pipelining on only `ui/galaxy_map.gd:1071` (the `_process` accumulator; post-`true`: `_overlay.queue_redraw()`, the slot consumed by design, D2) and `demos/ship_geometry_demo.gd:1187` (`journey_tick`: tour-path `journey_map.refresh()`, `_apply_journey_world()`, `_show_interlude()`, then change-guarded leg bookkeeping) on the normal live tick paths. Other calls are scripted (main.gd's captures, 8 test files, 4 tools). See V24 for explicit pipelined fixtures and the exposure-recovery script. Of the 30 tour `step()` hits, the normal live host is `:1187`; the rest include 4 test files and 5 capture tools (`wf./f./black_hole.step()` are other classes). Re-apply: `max_world_bytes=25961` (system 20,503 B), `duplicate(true) max_ms=0.425 mean_ms=0.125` over 200 copies (at rest: 845 B, max 0.014 ms) |
| V22 | The dying-child race: a child that wrote its final reply and exited still has the reply applied — the bytes are read before the liveness check | `godot --headless --path . --script .godot/tmp/i144-designer/probe_v22_child_exit.gd` (a probe fixture: hello/new_game at once, the first input replied then the child exits) | `probe_v22: child_alive_before_drain=false drained=true world.tick=0->1 last_error= drain_us=77` → `probe_v22: PASS`; the path by line: `_read_state` reads `get_buffer(4096)` and consults `OS.is_process_running(_pid)` only when the chunk is empty (`bridge/sim_bridge.gd:557–582`), and `_consume_reply()` (M1) preserves that order. No round-0 arm covered it — M3 adds the `late_child_exit` arm on the `reply_then_exit` fixture |
| V23 | The mission's probe directory is read-only in this sandbox; the probes live in the worktree's gitignored scratch instead | `touch /tmp/i144-designer/x` | `Operation not permitted` (the directory is the controller's, seeded read-only with the round-0 doc); probes recorded at `.godot/tmp/i144-designer/`, untracked and wiped with the `.godot` cache |
| V24 | Kimi’s public bridge call-site census, including unqualified calls inside `SimBridge` | `rg -n --with-filename -g '*.gd' -e '\.send\(' -e '\.drain\(' -e '\.stop\(' demos ui main.gd tools tests bridge`; `rg -n '^\s*(var ok := )?drain\(' bridge/sim_bridge.gd`; scratch `probe_v24_callers.py` groups and counts the matches | `probe_v24_callers: PASS dotted_lines=390 unqualified_drains=3 bridge_calls=376 possible_inflight=20 no_inflight=356 excluded_matches=23`. Line-by-line classification follows. |
| V25 | Fable’s real reply and pipe capacity, plus the two-flush premise | [Attribution V7 and the parse measurement](m4-7av-transit-hitch-attribution.md#iteration-108-where-the-crew-replys-time-goes); bounded headless `probe_v25_real_reply.gd` with `AILANG_BIN=$PWD/runtime/bin/ailang`, reading the iteration 108 `h4.req.ndjson` through request line 462 and comparing the resulting `last_line` to the [iteration 143 pinned reply archive](../../reports/7av-iter143/README.md); scratch `probe_v25_pipe.py`, `probe_v25_godot_capacity.gd` with its Python fixture, and `probe_v25_big_pipe.gd`; `rg -n 'PIPE_SIZE\|BIG_PIPE_SIZE' /Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/usr/include/sys/pipe.h` | Recorded cruise lines **33.0–42.6 KB** (all cruise replies), including the **38.9 KB** parse example. `probe_v25_real_reply: PASS tick=460 last_line_chars=38907 utf8_bytes=38907 wire_bytes_with_lf=38908 matches_archive=true`. Darwin SDK normal `PIPE_SIZE=16384`, large `BIG_PIPE_SIZE=65536`. `probe_v25_pipe: PASS host=Darwin-arm64 fill_4096_bytes=65536 fill_131072_bytes=65536 archive_sha256_ok=true`. `probe_v25_godot_capacity: PASS stdout_mode=10000 filled_bytes=65536` (FIFO, with parent read paused). `probe_v25_big_pipe: PASS bytes=81921 flush1_bytes=69632 flush2_bytes=12289 gap_requested_ms=10 stall_requested_ms=2500 nonempty_reads=21 max_read_us=49`. The standalone Godot spike observed the incomplete first burst and recovered valid JSON. The new bridge arm tests the resulting `DRAIN_OK` during implementation. |
| V26 | Slot length for the late counters and native export platform for the capacity measurement | `rg -n 'const TICK_HZ' ui/galaxy_map.gd demos/solar_departure.gd`; `rg -n '^platform' export_presets.cfg`; `python3 -c 'import fcntl; print(fcntl.F_GETPIPE_SZ)'` | Both drivers set `TICK_HZ` to 20 Hz (50 ms per slot). The export preset is `platform="macOS"`. Capacity via `F_GETPIPE_SZ` is **UNMEASURED** on Darwin (`AttributeError: module 'fcntl' has no attribute 'F_GETPIPE_SZ'`); V25 measures it by filling the native pipe. |

### V24 call-site classification at `70c1af13`

The table lists lines by method and whether `_inflight >= 0` is possible on entry, including failures and teardown. Duplicate line numbers mean separate calls on the same line. Dotted matches in strings and calls on other receiver types are excluded. The scans for method references and indirect calls found no additional calls or bound bridge methods in the scanned directories.

- The normal map sends are after a successful boundary drain, or on the stale-commit path after a synchronous intent reply. The `DRAIN_LATE` branch returns ahead of both. The map’s existing entry drain can see a pending heartbeat and is replaced in M2. `SolarDeparture._send()` is shared by its post-drain tick path and direct actions. `skip_stage()` can reach its zero-length refresh before a boundary drain, and next-stop preparation can follow the heartbeat from the non-committed branch in `step()`.
- The committed-navigation console action and the Earth-weeks comms action call `send()` directly on the live journey. Crew console intents queue through `SimBridge.queue()` and `AiRelay` queues work for `_send()` to collect via `take_intents()`. There is no direct relay `send()`, `drain()` or `stop()` call. The sends in relay tests and in scripted conversation sessions use synchronous bridges. Sgr A*’s `BlackHoleVisit.stop()` delegates to its own synchronous bridge.
- Scene exit, navigation replacement and the finish review can stop a live bridge. The AC12 bench stops after live transit and may do so with one reply left. The optional `--live` finish-route control enables live tick processing. The exposure-sky recovery script leaves `journey_auto_tick` enabled before it switches off node processing and calls the bridge directly, so it is counted as a possible in-flight caller. In the pipeline equivalence test, repeated sends and final drains deliberately allow pending ticks. `drive()`'s stop follows its drain or a failed send; the tour’s stop can also be reached if a failed `step()` short-circuits the final drain.
- Warm-stop calls have completed only hello, and the fresh-session failure stop cannot yet have sent a heartbeat. The other test and tool calls use default-synchronous bridges, do not request `pipelined_ok`, or stop after a known successful drain. `test_no_twitch.gd:224–226` uses a demo with auto-tick disabled for this sweep and two synchronous sends. The unqualified drains are the calls inside `new_game()`, `send()` and `stop()` and can see a pending tick. All three use M1’s deadline calculation.

| File | No in-flight · `send` | No in-flight · `drain` | No in-flight · `stop` | Possible in-flight · `send` | Possible in-flight · `drain` | Possible in-flight · `stop` | Excluded `send`, `drain`, `stop` |
|---|---|---|---|---|---|---|---|
| `bridge/sim_bridge.gd` | — | — | 225, 241 | — | 294, 327, 423 | — | — |
| `demos/black_hole_visit.gd` | 94, 107, 142 | — | 56, 60, 74 | — | — | — | — |
| `demos/ship_consoles.gd` | — | — | — | 385, 1277 | — | — | — |
| `demos/ship_finish_review.gd` | — | — | — | — | — | 49 | — |
| `demos/ship_geometry_demo.gd` | — | — | 1068 | — | — | 838, 1134 | stop 839, 1843 |
| `demos/solar_departure.gd` | — | — | — | 123 | 171 | — | — |
| `main.gd` | 289, 700, 761, 907, 908, 912 | — | 419, 737, 780 | — | — | — | — |
| `tests/m4_playthrough_ship.gd` | 238, 244, 391, 397 | — | 500, 503, 530 | — | — | — | — |
| `tests/test_ai_bridge.gd` | — | — | 374 | — | — | — | send 170 |
| `tests/test_ai_relay.gd` | 131, 151, 152, 157, 158, 164, 165, 198, 199, 224, 225, 238, 240, 397, 399, 484 | — | 70, 132, 154, 160, 168, 202, 208, 230, 244, 400, 455, 488 | — | — | — | — |
| `tests/test_ai_settings.gd` | 367, 369, 414, 416 | — | 370, 417 | — | — | — | — |
| `tests/test_bridge_monitors.gd` | 40, 42, 76, 90, 142 | — | 92 | — | — | — | — |
| `tests/test_captain_command_parity.gd` | 135 | — | — | — | — | — | — |
| `tests/test_codex.gd` | — | — | 211 | — | — | — | — |
| `tests/test_conversation.gd` | — | — | 76, 291 | — | — | — | — |
| `tests/test_crew_bridge.gd` | 25, 29, 31, 37 | — | 33, 39, 43 | — | — | — | — |
| `tests/test_crew_console.gd` | 429, 440, 456, 466, 478, 483, 498 | — | 470, 489, 500 | — | — | — | — |
| `tests/test_crew_hold.gd` | 61, 62 | — | 77, 123, 140, 149, 185 | — | — | — | — |
| `tests/test_earth_beams.gd` | 154, 158, 159, 172 | — | 167, 177 | — | — | — | — |
| `tests/test_earth_history.gd` | 47, 49, 58, 61, 64, 141, 145, 163, 176, 212, 219, 227 | — | 123, 135 | — | — | — | — |
| `tests/test_earth_log_bridge.gd` | 63, 65, 99, 105, 111 | — | 118 | — | — | — | — |
| `tests/test_exposure_frames.gd` | — | — | 32, 121 | — | — | — | — |
| `tests/test_free_nav_recovery.gd` | — | — | 53, 99 | — | — | — | — |
| `tests/test_free_nav_stop.gd` | 142 | — | — | — | — | — | — |
| `tests/test_galaxy_map.gd` | — | — | 657 | — | — | — | — |
| `tests/test_interior.gd` | — | — | — | — | — | — | send 295 |
| `tests/test_live_journey.gd` | — | — | 43 | — | — | — | — |
| `tests/test_loading_jump.gd` | — | — | 162, 169, 174 | — | — | — | — |
| `tests/test_map_origin.gd` | 57, 65, 93 | — | 21, 29, 95, 96 | — | — | — | — |
| `tests/test_moon_lifecycle.gd` | — | — | 61 | — | — | — | — |
| `tests/test_navigation_usability.gd` | — | — | 61 | — | — | — | — |
| `tests/test_news.gd` | 289, 295, 350 | — | 392 | — | — | — | — |
| `tests/test_no_twitch.gd` | 224, 225 | 226 | — | — | — | — | — |
| `tests/test_planet_meter.gd` | — | — | 53 | — | — | — | — |
| `tests/test_planet_occlusion.gd` | — | — | 54 | — | — | — | — |
| `tests/test_planet_presentation.gd` | — | — | 97 | — | — | — | — |
| `tests/test_ring_protocol.gd` | 21 | — | 22 | — | — | — | — |
| `tests/test_ship_consoles.gd` | — | — | — | — | — | — | stop 475 |
| `tests/test_ship_finish_route.gd` | — | — | — | — | — | 37 | — |
| `tests/test_ship_planets.gd` | 47 | — | 52 | — | — | — | — |
| `tests/test_ship_sound.gd` | — | — | — | — | — | — | stop 224, 253 |
| `tests/test_ship_star_identification.gd` | — | — | 88, 148 | — | — | — | — |
| `tests/test_sim_bootstrap.gd` | 27 | — | — | — | — | — | — |
| `tests/test_sim_bridge.gd` | 73, 81, 85, 136, 148, 157, 174, 177, 188, 201, 205, 208, 213, 226, 246, 246, 262, 265, 267, 292, 313, 331, 356, 357, 361, 399, 399, 401, 409, 410, 415, 455, 463, 467, 515, 515 | — | 89, 98, 109, 154, 160, 179, 194, 210, 216, 227, 250, 269, 294, 295, 358, 362, 411, 416, 468, 472, 517, 531, 536, 543, 552, 562, 573 | — | — | — | — |
| `tests/test_sim_pipeline.gd` | — | — | 44 | 29, 33, 37 | 41, 67 | 69 | — |
| `tests/test_solar_departure.gd` | 70 | — | 16, 19, 30, 73, 168, 189 | — | — | — | — |
| `tests/test_sound.gd` | — | — | — | — | — | — | stop 162, 348, 415, 418, 459 |
| `tests/test_sound_archive.gd` | — | — | 47, 57 | — | — | — | — |
| `tests/test_sound_voyage.gd` | — | — | 72 | — | — | — | — |
| `tests/test_telescope_map.gd` | — | — | 69, 113 | — | — | — | — |
| `tests/test_transit.gd` | — | — | 198, 217 | — | — | — | — |
| `tools/bench.gd` | 104 | — | — | — | — | — | — |
| `tools/codex_preview.gd` | — | — | 47 | — | — | — | — |
| `tools/comms_golden.gd` | 202, 206, 272, 274 | — | 208 | — | — | — | — |
| `tools/comms_station_capture.gd` | 58, 61, 76, 190 | — | 143 | — | — | — | — |
| `tools/crew_console_fixture.gd` | 30, 33, 39, 43 | — | 35, 45, 92 | — | — | — | — |
| `tools/crossing_review_fixture.gd` | — | — | 56, 89 | — | — | — | — |
| `tools/earth_link_capture.gd` | 54, 58, 65 | — | 86, 143 | — | — | — | — |
| `tools/earth_rate_fixture.gd` | 26, 26, 33 | — | 53 | — | — | — | — |
| `tools/exposure_alpha_recovery.gd` | 11, 13, 14, 16 | — | 46 | — | — | — | — |
| `tools/exposure_auto_view.gd` | 30 | — | 32 | — | — | — | — |
| `tools/exposure_cpu_bench.gd` | — | — | 33 | — | — | — | — |
| `tools/exposure_frame_capture.gd` | — | — | 53 | — | — | — | — |
| `tools/exposure_sky_recovery.gd` | — | — | — | 30 | — | — | — |
| `tools/exposure_solar_recovery.gd` | 32, 35, 39 | — | 45 | — | — | — | — |
| `tools/glow_eps_sheet.gd` | 65, 69 | — | 85 | — | — | — | — |
| `tools/glow_planet_golden.gd` | — | — | 48 | — | — | — | — |
| `tools/guided_highlights_capture.gd` | 43 | — | 27, 52 | — | — | — | — |
| `tools/interior_capture.gd` | 56, 80, 124 | — | 110 | — | — | — | — |
| `tools/ism_capture.gd` | 88, 91, 102, 106 | — | 58 | — | — | — | — |
| `tools/ism_hud_capture.gd` | 117 | — | — | — | — | — | — |
| `tools/ism_service_bench.gd` | 17 | — | 20, 79, 117, 123, 130 | — | — | — | — |
| `tools/loading_profile.gd` | — | — | 61 | — | — | — | — |
| `tools/m45_session.gd` | 20, 24, 29, 34, 40, 52, 52 | — | 55 | — | — | — | — |
| `tools/m4_ship_bench.gd` | — | — | — | — | — | 177 | — |
| `tools/m4_ship_capture.gd` | — | — | 311 | — | — | — | — |
| `tools/planet_bounds_golden.gd` | — | — | 49 | — | — | — | — |
| `tools/real_time_tour_capture.gd` | — | — | 43 | — | — | — | — |
| `tools/recent_feature_movies.gd` | 254, 269, 273, 276, 302 | — | 101, 113 | — | — | — | stop 100, 112 |
| `tools/record_ai_session.gd` | 29, 35 | — | 95 | — | — | — | — |
| `tools/record_godot_session.gd` | 51, 54 | — | 59 | — | — | — | — |
| `tools/ring_golden.gd` | — | — | 95 | — | — | — | — |
| `tools/ship_demo_sky_states.gd` | 15, 15, 20 | — | 13, 16, 23, 26 | — | — | — | — |
| `tools/site_movie.gd` | 54, 57, 104, 118, 119, 133 | — | — | — | — | — | — |
| `tools/sound_check.gd` | — | — | — | — | — | — | stop 212 |
| `tools/sound_voyage_review.gd` | — | — | 159 | — | — | — | stop 253 |
| `tools/trappist1_capture.gd` | — | — | 38, 47 | — | — | — | — |
| `ui/captain_command.gd` | — | — | — | — | — | — | send 194, 219, 240 |
| `ui/comms_waterfall.gd` | — | — | — | — | — | — | stop 104, 188, 198 |
| `ui/conversation/conversation.gd` | — | — | 139, 147 | — | — | — | stop 272 |
| `ui/conversation/conversation_session.gd` | 77, 87, 124 | — | 114, 125 | — | — | — | — |
| `ui/galaxy_map.gd` | 1006, 1011, 1013, 1038 | — | — | — | 985 | — | — |
| `ui/loading_jump.gd` | — | — | 598 | — | — | — | — |
| `ui/telescope_app_probe.gd` | — | — | 122 | — | — | — | — |
| `ui/transit_harness.gd` | 64 | — | — | — | — | — | — |

**UNMEASURED in revision 2.** The quiet-rig AC12 measurement (AC11) and the bridge arms require implementation. This revision’s authorized scope is doc edits and headless probes. The attribution’s inferred-quiet boosting stretch recorded p99 15.59 ms with five slow frames. AC11 measures whether the implemented change meets 16.7 ms on a counted run.
