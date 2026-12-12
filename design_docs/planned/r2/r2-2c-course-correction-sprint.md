# R2-2c sprint plan — Course correction at rest

## Goal

Freeze the pilot's course cost at commit and pay it at the next port. Each paying tick spends at most 30 crew days at rest and stops on a hold. The next leg can be planned during the correction, and can be committed on the tick after the debt clears. Follow [M3, the Conflict surface, G5 and the round-2 quorum rulings](r2-2b-crew-work-live-sim.md).

D-185 uses OQ1 B and OQ2 C. Keep voyage-start decay and send `correction_days` on the plan and the commit event. The commit-card display is attended work. The sim and the recorder are the implementation boundary for this row.

## Baseline

Branch `mission/stapledon-iter158`, base `74a272477934b08baa86056e0efe9923e97b517a`. R2-2b M1 and M2 are built, and main `0de28f09` includes Wave-9 (#535). Baseline environment is **controller, outside the sandbox**, with pinned AILANG `v1.0.0-rc.5`.

| Command | Reading |
|---|---|
| `ailang check --package sim` | Controller rc 0, 234 files |
| `make ci-fast`, `make stay-test`, `make crew-work-effects-test`, `make work-effects-mirror-test`, `make hello-pin`, `make crew-events-check`, `make replay-compat`, `make replay-map-index`, `make finder-perf-test`, `make voyage-events-sim-test`, `make spire-prologue-ail-test`, `make uid-guard`, `make script-gate-lint` | baseline: see controller gate log |

AILANG prompt version loaded **v0.16.21**. C1 reuses `sunholo/crew_core@0.6.1` for current and archived completions and `sunholo/relativity@0.14.1` for the existing plan. C2 reuses both pins for the hold-stopping crew loop and at-rest integration. C3 uses the existing Godot transport and replay harness. There is no package or showcase module in this row.

The [M1/M2 sprint record](r2-2b-crew-work-live-sim-sprint.md) and M2 implementation `dfe162c7` show that wire tests, headless integration and recording materially add to the design's 270 LOC estimate. The three milestones deliver the committed cost, the atomic sim tick and the bridge transport. That lets the same-tick eligibility and retry land with the drain, where they share the post-control crew state. It also lets the bridge test start from a stable retry envelope. Budget about one executor day, plus CI turnaround. Estimates include handwritten tests and inputs. State goldens are generated.

## C1 · Quote and carry the leg's cost (~170 LOC, 75 min)

Write the wire assertions in `sim/stay_test.ail` first and run `make stay-test` for a named failure on the missing fields. Add typed lifecycle checks as the records land. Use `newCrewGame(21, "sol", "orders")` for the opted-in world, `startWork` to make the pilot fixture, and verify the derived course with `workEffectsFromCrew` before using it. Anchor the floor case to an independently computed `floor(0.05 × tauTotal × 365.25)` with a positive expected integer. Use the fixture technique in `heatFixture` to mark one started pilot task complete at day zero for course 80. A day-750 no-pass crew gives 0. Check the baseline course 50 too, using the existing 1.875% formula.

| Test | Red first and green outcome |
|---|---|
| `correctionCourseQuote` | A real plan and successful `ICommit` show the expected natural integer at courses 0 and 80. The zero quote is present. Use both typed and raw reply assertions, and re-encode/decode optional fields, including absence. Verify planning leaves both counters zero and the commit fixes the charge using the crew state after its intents and before ordinary crew time. Exercise a crew change after quoting and confirm the committed value stays frozen while the crew readout changes. |
| `correctionArrival` | A real commit, flight and arrival moves the frozen amount once, clears `legCorrection`, emits the existing arrival exactly once and has no paying tick on arrival. Include the case that commits and arrives within one base tick. Compare flight position, clocks and elapsed against the same leg with work effects off. Use the existing short `plan` fixture and `elapsed` or the explicit `Arrived` arm. |
| `correctionLegacy` | Exercise minor 20 with crew, minor 21 without crew and a minor-18 crew game re-helloing as 21. Plan and commit ordinarily, with no new keys or events, no debt, and unchanged legacy event order. In C2 extend the transcript through arrival and the next tick. |

| File and base anchor | Change |
|---|---|
| `sim/core.ail:132–200,244–246,400–415,572–591,1049–1112` | Add zero-initialized `World.legCorrection` and `World.correctionOwed`. Add pure `courseCorrectionDays(workFx, crew, tauTotal) -> Option[int]` using `workEffectsFromCrew`, `legCorrectionDays`, `daysPerYear` and floor. Thread the post-crew-intent crew and `workFx` from `tickBase` through `Pending` into `commitIntent`. On success, store the optional frozen quote on `Commitment` (it survives arrival for the plan view), put its integer value in `legCorrection`, and attach the option to `Event.correctionDays`. Replace the sole `noteEvent` call with the payload-bearing constructor. Keep the existing event tag `committed`, used by `observeFlat` and current consumers. In the `tickBase` `fly` arm transfer the applied commitment's charge to owed on its `f.arrived` transition and clear the active amount. Use the applied value so a commit and arrival within one base tick still transfers the charge. The existing `planView` constructor defaults the new typed field to `None`. |
| `sim/protocol.ail:430–500,882–889,924–931` | Add `correction_days` as an optional final plan field in `planViewFields` and as an optional field in `encodeEvent`. Fill the plan option in `encodeJourneyDepartureS` only at `s.minor >= workMinor()` and `w.workFx`: live quote for `Planned`, frozen quote for `Committed` and `Arrived`. Extend `decodePlanView` and `decodeEvent` with natural-integer validation and absence support. In `finishTick`, project events at the negotiated minor, omitting the new property below 21. Keep the legacy generic encoders' served inputs absent when the feature is disabled. Compare complete plan bytes through `withDepartureCached`, so a changed live quote can publish without a new plan ID. |
| `sim/core_test.ail:450`, `sim/protocol_test.ail:124–194` | Update the `apCommit` fallback and `edgeView` record. Extend `eventEq`, `planViewEq` and existing codec fixtures for present zero and absence. |
| `sim/stay_test.ail` | Add and register the cases above in the named tests and `stayVm`. Reuse `replyTick`, `stateOf`, `samePosition` and the existing crew fixture helpers. Keep large startup states out of the transcript. |

Acceptance commands are `ailang check --package sim`, `make stay-test`, `(cd sim && ailang test --bytecode core_test.ail protocol_test.ail)`, `make crew-work-effects-test`, `make hello-pin`, `make strict`, `make parity` and `make replay SESSION=tests/replays/stay_at_stop.ndjson`. Run the C1 mutation below. The existing replay includes a true 2.21 GR crew game and Sol stays on a non-opted-in world. It keeps its bytes. C2 delivers payment and C3 delivers live retry transport for the completed row.

## C2 · Drain at rest and reject oversized ticks atomically (~245 LOC, 115 min)

Write the `sim/stay_test.ail` cases below first and run `make stay-test` for named failures. Build on C1's counters and existing wire decoding. Use raw JSON for the first retry- and correction-event assertions, then add typed round-trip checks.

| Test | Red first and green outcome |
|---|---|
| `correction730HoldDay3` | Use `focusOnEngineer`, `startWork`, `handsOn` and the seed-2 day-three breakdown pattern in `checkHoldDay3` / `sim/crew_hold_test.ail`'s `checkHold`. Arm 730 debt after fixture setup. First zero-base tick emits one normal hold and a correction of 3 days, 727 owed, `halted_by_hold: true`, crew turn +3, both clocks +3/365.25 within 1e-9, fixed position. Several held zero-base ticks spend 0 days. Resume the actual hold ID and set orders to `off` in that same tick for the uninterrupted fixture. Count 25 paying ticks including the resume tick (24 × 30 + 7). Assert monotone debt, exactly 730 crew days and both clock deltas within 1e-9, one correction event per paying tick and no duplicate charge after zero. Plan a valid next leg and attempt its commit on each tick with debt, including held and final ticks. It is accepted on the following zero-base tick at elapsed 0. |
| `correctionCarry` | On a fixture stand-down hold, only base `dtau` banks in `dayRem` and the same base time reaches both clocks. Near-full fractional carry survives extra rest days, and release consumes the accumulated base time once. Use the day-three case for a newly opened hold and the headroom case for a same-line resume. |
| `noRestDaysFlown`, `correctionStayRefused`, `correctionThrustRefused`, `correctionGrRefused` | With final debt, the valid commit, stay, nonzero (and zero) diagnostic thrust and `IGrApproach` receive their exact reasons at their original indices. Compare position, journey, GR state, ledger and clocks to each equivalent at-rest result. Exercise reversed intent order and planning during debt, plus a valid commit at elapsed 0 one tick later. Include an active-GR defensive fixture with a normally valid approach to pin refusal precedence and base-time-only GR integration. Reuse `checkMixed` to retain the separate `stay:mixed` behavior with commit, thrust and GR. |
| `correctionHeadroom` | Through regular `GInput`, 1.0 and 0.99 give `status: "retry"`, `code: "correction_headroom"`, old tick, empty changes/events/refusals and `full: false`. Use a crew command on the rejected line to detect consumption and compare with a direct zero-base control. Assert world, counters, all six populated caches and their memo stamps unchanged. Retry at the original input tick with identical intents and `dtau = 0`. Pay the full scheduled chunk unless the day-three hold interrupts. Check exact equality at the headroom boundary and one just above. A held world alone is ineligible. A same-line `crew_resume` can make it eligible and must roll back on retry. |
| `correctionReachHeadroom` | Exercise `newSessionWithReach`, `pReachFixture` and `starPlan` through `tryServeReachInput`. Include an unresolvable target before a resolvable plan and a refused ship intent to prove that retry emits no partial refusals and accepted retry reports original indices. Compare accepted reply bytes and caches to the clean zero-base run, then compare the next reply too so stale memo tags cannot suppress a later delta. |
| `correctionEarthWeeks` | Cross Earth weeks in a 30-day flat correction. Compare both clocks and the Earth link/log to the same effective at-rest control, including `earth_weeks` answered from the after-world. Verify no second arrival or news draw, no fake departure/new flight digest, and no new Earth-log entries on retry. |

| File and base anchor | Change |
|---|---|
| `sim/crew_work_effects.ail:249–323` | Export `restDays(c, seed, rng, n)` over the existing `stayLoop`, using fixed days at a star and the existing hold stop and carry restoration. Return crew, RNG, days actually passed, halt flag and underlying error. The caller schedules at most `maxStayDays()`. Keep `stayAWhile` and its idle/expiry semantics. |
| `sim/core.ail:132–177,484–493,572–591,652–661,735–815,885–907` | Add `CorrectionEvent` and optional event payload. In `tick`, run existing `crewControl`, `crewIntents`, and `crewLines` once into immutable candidate values. Derive `n = min(correctionOwed, maxStayDays())` only for an opted-in crew world at rest, GR off, outside `Committed`, with no hold **after** the crew intents. Evaluate full scheduled headroom before `restDays`, `tickBase` or publication of any candidate. Add `Ticked.retry: Option[string]` and return the input world with empty events/refusals and `Some("correction_headroom")` on overflow. Set `None` at accepted constructors (`tickBase`, `grTick`, and final `tick` returns); keep the +1 contract for accepted ticks and equality to the old tick for retries. Factor the accepted continuation into a private function if needed to keep the early retry branch out of the normal path. |
| `sim/core.ail:244–273,437–493,735–815` | Capture `correcting` from positive debt **before** the drain and carry it into `Pending` through `tickBase`. In `applyIntent` match `ICommit`, `IThrust` and `IGrApproach` in separate arms returning `a.correcting`, then use that boolean to refuse with `correcting` ahead of the committed and GR tables. Increment the index once. `applyStay` gives `stay:correcting` to each stay at its original index while debt is owed, including held and final ticks. While debt is owed merge the stay refusals in both the held and paying paths, with no stay time added. Keep `Pending.staying` for actual stays. On the paying path call `restDays` once, merge its new hold event and the `correction` event (days, owed after payment, halt flag), update crew/RNG, and subtract actual days even if the underlying crew step stops early. Preserve the remaining debt if that step errors. The accepted tick uses base `dtau + daysPassed / daysPerYear()` for `tickBase`; ordinary `autoStep` receives base `input.dtau` only. Keep `observe`, ship events, `linkAfter`, `logAfter` and `digestAfter` in their current order. |
| `sim/protocol.ail:77,480–504,924–931,984–991,1069–1071,1359–1395,1451–1453,1484–1493` | Extend the typed event codec for `correction` and `StateMsg` with optional `code`. Add a pure retry encoder using the empty-state shape of `malformed` (old world tick), with `status = "retry"` and the code. Branch on `Ticked.retry` in both `serveMessage`'s `GInput` and `tryServeReachInput`, before `finishTick` and before publishing remapped refusals. Keep legacy invalid-line and wrong-tick precedence. Omit correction events below 21. If a custom client re-hellos below 21 on a previously opted-in world, preserve its latched debt and use the existing empty `bad_step` response for headroom overflow. |
| `sim/protocol_test.ail`, `sim/stay_test.ail`, `mk/ai.mk:660–670` | Update `stateEq`, `eventEq` and codec fixtures, register the new cases in `stayVm` with compact retry/payment output, and update the `stay-test` help. The gate already runs named tests and compares strict VM/interpreter bytes, and already belongs to both `test` and `ci-fast`. |

`finishTick` calls `tickExtrasCached`, which threads `withDepartureCached`, `withEarthCached` and `withWorldsCached`. It then calls `withEvidenceCached`. The retry returns the **original Session value** from before either input branch. The existing `sim/ship.ail` `loop` writes one reply and recurs with that same session. Consequently `finderCache`, `lastEvidenceJson`, `lastWorldsDeltaJson`, `lastJourneyJson`, `lastEarthJson` and `worldsLocalCache` retain the same values and tick tags, including worlds/evidence fast paths that can advance a memo without emitting a delta. `resolveIntentsAt` and the core crew preview are pure. Do not feed even an unchanged world to `finishTick` on a retry. On the accepted resubmission, those helpers run once and cache the actual after-world. In tests, compare all six fields explicitly using populated Sol/Reach controls, compare a deterministic encoded world built from the same clock, ship, journey, crew, ledger and RNG readouts, and compare the complete underlying world as well. This covers fields the wire snapshot omits, including holds, `dayRem` and debt.

Acceptance commands are `ailang check --package sim`, `make stay-test`, `(cd sim && ailang test --bytecode core_test.ail protocol_test.ail)`, `make strict`, `make parity`, `make crew-perf`, `make finder-perf-test`, `make crew-events-check`, `make replay SESSION=tests/replays/stay_at_stop.ndjson` and the C2 mutations below.

## C3 · Resubmit once in the bridge and record the drain (~190 LOC, 90 min)

Extend the real **`make sim-bridge`** target's existing script first. After Godot import, the retry checks must fail by name against the current bridge. `Makefile:485–499` already runs it through `SCRIPT_GATE`, and `make test` reaches it through `sim`. Keep that wiring.

| File and base anchor | Change |
|---|---|
| `tests/test_sim_bridge.gd:20–26,234–279,475–502,566–610` | Add `test_correction_retry` to `_init`'s test list. Reuse the inline Python child pattern of `PY_SIMILAR` and `fake_similar` (or extend that test-local transport seam) with a 2.21 fake that dumps raw stdin and returns the new exact retry envelope once. Cover synchronous nonempty and pipelined empty input. Assert two actual wire attempts at the same tick, identical assembled intents including caller/queued/relay entries, `dtau = 0` on the second, one relay take, one accepted signal/event delivery, one logical `sent_log` entry, correct refusal offsets and next tick. Compare `record_path` to the child dump with only the superseded input removed. Keep `test_record_tee` intact for ordinary sends. Include controls for a repeated retry, a wrong retry tick, and an unrelated refusal, with no extra resend. Use the existing `assert_bool` summaries and existing script UID. |
| `bridge/sim_bridge.gd:95–170,335–442,478–484,842–865` | Refactor the common reply path used by `_send` and `drain` to retain the single assembled input. After a valid retry on an outstanding nonzero input at negotiated minor 21, validate the prior accepted tick and empty partial-state shape, then resend that input once at zero. Reuse the existing absolute reply deadline, and reach `_finish` only for the final reply. Leave queued/relay arrays, origins, callbacks and `sent_log` at one logical send. Preserve unrelated error handling, and fail closed for a mismatched retry envelope or retry at zero. Split transport from file tee in `_write` with an optional deferral and a small shared recording helper. Hold the potentially replaceable tick log entry until its first reply determines which input to record. Flush an ordinary entry before `_finish` and any callback, and a pending ordinary entry before quit on `_cleanup` (including timeout/EOF). On a valid retry replace the pending entry with the zero-base line so replay contains only the effective input at that tick. The child dump still sees both attempts. Keep hello, new game and quit ordering, and ordinary tee behavior. Update the `record_path` contract to describe the normalization. |
| `tests/replays/course_correction.ndjson`, `tests/replays/course_correction.state.arm64.sha256`, `tests/replays/course_correction.state.x86_64.sha256` | Add a true-2.21 Sol crew replay with the drain tail below. Keep the existing mixed `stay_at_stop` recording as a byte-identity control. |
| `CHANGELOG.md` | Record the opt-in behavior, retry normalization, and x86_64 golden verification route. |

Acceptance commands are `make import`, `make sim-bridge`, `make stay-test`, `make work-effects-mirror-test`, `make replay SESSION=tests/replays/course_correction.ndjson`, `make replay-map-index`, the existing-byte diff below, `make replay`, `make replay-compat`, `make crew-parity`, `make script-gate-lint`, `make uid-guard` and the C3 mutation below. Run the recorder procedure before comparing the new golden. The bridge gate must report a positive pass count and zero failures, including the recorder and pipeline cases.

## Protocol and replay goldens

Use **2.21 under `workFx`**. `workMinor()` is already 21, `sessionMinor` already caps at 21, and Godot's `SESSION_MINOR` is 21. M3 explicitly assigns the prospective field to minor 21. The new response is additive and limited to opted-in worlds with eligible debt. The existing simulation flag is established by `withCrewForGame` in `serveMessage`'s `GNewGame`. `GHello` resets the session's wire caches but does not retrofit the game. A game created below 21 has zero debt and emits no new correction bytes. A 21 game without `workFx` (including an 18 game upgraded by hello alone) also has zero debt, no retry and no optional keys, even when the quote would round to zero. Preserve existing message key order and the established `committed` event name. New code uses `code` only for the tick-level retry, without an intent index.

Current recordings supersede the design's pre-M1 inventory. `stay_at_stop.ndjson` has 18 lines including quit, and each state golden is 190,887 bytes at base. A 2.21 Sgr A* game tests work/GR. A minor-18 Sol `new_game` followed by a 2.21 hello tests stays with `workFx` still off. GR mode is established by `withHole` at `new_game(sgr_a)`, while `IGrApproach` enters approach within that mode via `applyGr`. The refusal covers that actual intent, including while flat with debt, and introduces no new GR transition. The existing Sol replay segment cannot exercise opt-in correction.

1. Author a new 2.21 Sol, seed-2, crew-orders session with auto-run off. Use empty ticks within the one-year cap to reach at least crew day 750 before planning, keeping the 730-day case in pure tests. Choose a real, correctly indexed catalogue target such as `CNS5:1676` from `godot_map_voyage.ndjson`. Tune the legal cruise rapidity using the actual plan's `ship_years` / core `tauTotal` so 5% yields roughly 31–45 correction days. Verify the raw plan and successful commit quote. Fly in legal steps through arrival, then plan the next leg while the first chunk runs, attempt a valid commit while the final remainder is owed, and commit on the next zero-base tick with elapsed 0. Use the same zero-base line the bridge records on a retry. The bridge test proves that transport/recording path and the pure test proves the rejected oversized input. End the replay with quit.
2. Run `make replay-record LOG=tests/replays/course_correction.ndjson` on native arm64. Review the raw sim transcript before relying on its digest. Obtain it with `ailang run --quiet --bytecode --package-dir sim --caps IO --entry main sim/ship.ail < tests/replays/course_correction.ndjson` in the base runtime environment, with stdout collected in scratch. Check reply count, quote, arrival without payment, each paid/owed value, refusal and next commit, frozen debt total, and Earth clocks. The real `tools/replay.py` `record` function checks VM/interpreter byte equality and `expected_replies`. Its `DIGEST_OVER` boundary is 256 KiB. M2 measured a true 2.21 Sol startup at 627 KB. Use the existing digest format for the new case, preserving the existing NDJSON goldens. Require the recorder's report to confirm the new case is above the threshold.
3. Follow M1 commit `c3020afc` and M2 commit `dfe162c7`: seed the x86_64 golden with the arm64 bytes (`cp tests/replays/course_correction.state.arm64.sha256 tests/replays/course_correction.state.x86_64.sha256`), then let the pinned Ubuntu x86_64 CI fast tier's ordinary `make replay` comparison supply the native measurement. A mismatch requires native x86_64 `make replay-record LOG=tests/replays/course_correction.ndjson`, review and a green recheck. An architecture label alone is insufficient. Verify the new case on both architectures via `make replay SESSION=tests/replays/course_correction.ndjson`; log the native CI reading.
4. Prove the existing corpus byte-for-byte, including the 21-without-`workFx` segment of `stay_at_stop`. Run the following diff and `make replay`, `make replay TICKS=2000`, `make replay-compat` and `make crew-parity`. `make replay` checks actual engine output against the untouched architecture goldens, including the whole mixed replay. The diff pins the existing input and output corpus, and the compatibility and crew gates cover their frozen streams. For the C1 `correctionLegacy` plan/commit controls, capture compact pre-change reply digests from base and compare the exact reply bytes by digest. This covers the no-crew 21 path and ordinary sub-21 behavior alongside the recorded re-hello case.

```sh
git diff --exit-code 74a27247 -- tests/replays tests/fixtures tests/crew \
  ':(exclude)tests/replays/course_correction.ndjson' \
  ':(exclude)tests/replays/course_correction.state.arm64.sha256' \
  ':(exclude)tests/replays/course_correction.state.x86_64.sha256' || exit 1
```

## Acceptance map

| Criterion | Milestone and commands | Green evidence |
|---|---|---|
| AC9, course half | C1, `make stay-test` and `make crew-work-effects-test` | `correctionCourseQuote` tests 0 and 80 from a real plan and commit. |
| G5 / AC14 | C2, `make stay-test` | `correction730HoldDay3` and `correctionCarry` prove pause, same-tick resume, 3 + 24 × 30 + 7 days, no double charge and no stall at rest in accepted, uninterrupted paying ticks. |
| AC15 | C2, run `subtractRequestedDays` below, using `make stay-test` | Named AC14 failure on the mutant. Byte-identical restore and green rerun. |
| AC16 | C2, `make stay-test` | `noRestDaysFlown`, the separate refusal tests and existing `stayMixed` pin zero-thrust integration and the final-drain refusal, with commit at elapsed 0 on the next tick. |
| AC17 | C2 and C3, `make stay-test`, `make sim-bridge` | Both input routes retry without changing sim or cache state, 0.99 and 1.0 yield the same retry code, and the bridge records the replacement line once. |
| AC13 | Mark, attended, already pending on PR #532 | Mark checks the live stay in the combined dev build and replies on the PR. D-185 OQ2 C leaves the commit card for attended follow-up. |

## Mutation drills

Run the block from the repository root with `sh -s C1`, `sh -s C2` or `sh -s C3` as a heredoc. The progress file supplies the complete command for each milestone. The named assertions distinguish behavior failures from compile errors. Run serially on an idle executor checkout. Each exact-line anchor is part of the planned source. Keep a single parent temporary directory for the drill set.

```sh
work=$(mktemp -d) || exit 1
file=
restore() {
    cp "$work/original" "$file" || exit 1
    cmp "$work/original" "$file" || exit 1
    file=
}
cleanup() {
    if test -n "$file"; then restore || exit 1; fi
    rm -f "$work/original" "$work/log" || exit 1
    rmdir "$work" || exit 1
}
trap cleanup 0 || exit 1
trap 'exit 1' HUP INT TERM || exit 1
mutate() {
    source=$1 old=$2 new=$3 target=$4 witness=$5
    make "$target" || exit 1
    cp "$source" "$work/original" || exit 1
    file=$source
    OLD="$old" NEW="$new" perl -pi -e '
        s/^([ \t]*)\Q$ENV{OLD}\E$/$1$ENV{NEW}/ and $n++;
        END { die "expected one mutation anchor\n" unless $n == 1 }
    ' "$file" || exit 1
    if cmp -s "$work/original" "$file"; then
        exit 1
    else
        test "$?" -eq 1 || exit 1
    fi
    if make "$target" >"$work/log" 2>&1; then
        cat "$work/log" || exit 1
        exit 1
    else
        test "$?" -eq 2 || exit 1
    fi
    cat "$work/log" || exit 1
    awk -v witness="$witness" 'index($0, witness) && ($0 ~ /[Ff][Aa][Ii][Ll]|✗/) { found=1 } END { exit(found ? 0 : 1) }' "$work/log" || exit 1
    restore || exit 1
    make "$target" || exit 1
}

case "$1" in
C1)
    # freezeAtZero
    mutate sim/core.ail \
      'let correction = courseCorrectionDays(a.workFx, a.crew, pl.trip.tauTotal);' \
      'let correction = courseCorrectionDays(a.workFx, a.crew, 0.0);' \
      stay-test correctionCourseQuote || exit 1
    ;;
C2)
    # subtractRequestedDays (AC15)
    mutate sim/core.ail \
      'let owed = w.correctionOwed - r.daysPassed;' \
      'let owed = w.correctionOwed - n;' \
      stay-test correction730HoldDay3 || exit 1
    # allowFinalCommit
    mutate sim/core.ail 'ICommit(_) => a.correcting,' 'ICommit(_) => false,' \
      stay-test noRestDaysFlown || exit 1
    # allowStayWhileOwed
    mutate sim/core.ail \
      'if w.correctionOwed > 0 then {plain | refused: map(\item. match item { (i, _) => {i: i, reason: "stay:correcting"} }, requests)}' \
      'if w.correctionOwed < 0 then {plain | refused: map(\item. match item { (i, _) => {i: i, reason: "stay:correcting"} }, requests)}' \
      stay-test correctionStayRefused || exit 1
    # allowThrustWhileOwed
    mutate sim/core.ail 'IThrust(_) => a.correcting,' 'IThrust(_) => false,' \
      stay-test correctionThrustRefused || exit 1
    # allowGrWhileOwed
    mutate sim/core.ail 'IGrApproach(_) => a.correcting,' 'IGrApproach(_) => false,' \
      stay-test correctionGrRefused || exit 1
    # ignoreCorrectionHeadroom
    mutate sim/core.ail \
      'let overCap = input.dtau + intToFloat(n) / daysPerYear() > 1.0;' \
      'let overCap = input.dtau + intToFloat(n) / daysPerYear() > 2.0;' \
      stay-test correctionHeadroom || exit 1
    ;;
C3)
    # recordOversizedInput. Leave transmission correct but write the attempt to replay.
    mutate bridge/sim_bridge.gd '_pending_record = retry_line' '_pending_record = initial_line' \
      sim-bridge 'correction retry records normalized input' || exit 1
    ;;
*) exit 1 ;;
esac
```

## Risks and controller gates

- **Cache commits.** A retry after `finishTick` can dirty memo stamps even with an unchanged world. Check all six fields plus a following accepted delta, and use `finder-perf-test` to detect regression in the planner fast path.
- **Holds and elapsed time.** The stand-down branches in `sim/crew_auto.ail:94–95,119–121` bank time in `dayRem`. The shared day loop must keep the original fractional remainder, stop on a newly raised hold and debit actual crew turns. Headroom is for the scheduled chunk even when an imminent hold shortens it. A stand-down can halt before advancing its day. The test should distinguish that zero-day attempt from the day-three breakdown case. AC14's 730-day case uses the real crew loop and asserts every chunk, but burdens the gate more than an ordinary 30-day tick.
- **Performance.** Compare warm pinned runs on the controller. Existing `crew-perf` ceilings are 4.0 s for `crewSkip`, 30.0 s for `crewSkipUnheld`, 8.0 s total for critical-only chunked and 30.0 s for busy chunked, both with a 1.0 s maximum chunk. Those calls guard existing skip workloads. Record the correction fixture's duration and representative warm 30-day reply latency separately, including the bridge's 2 s deadline. Report machine load if the baseline is marginal. Keep the current ceilings and 30-day bound.
- **Earth log and news.** A month can add several received frames and change current Earth/news age in one tick. Keep `earth_weeks` answered from the after-world via `withWeeks` and `withEarthLog`. `observeFlat` should only draw arrival news when the normal `arrived` event occurs. `linkAfter` and `digestAfter` should retain their departure/flight boundaries. Use the Earth week control and review the raw replay tail.
- **Refusal ordering.** `applyIntent` applies intents before physics and increments the original slot, while `mergeRefused` and the Reach path remap refusals. Capture debt before payment so paid rest time reaches only zero-thrust flat `step`, even when the final paying tick contains a valid commit, thrust or approach. Keep the existing `committed`, `in_gr`, `diag_only`, `not_in_gr` and `stay:mixed` outcomes when the new guards do not apply. Planning, crew controls and read-only Earth queries still use their existing paths.

The controller owns gate execution outside the sandbox and all git writes. Run serially in a shared checkout. The four Make commands in `.github/workflows/ci.yml` run steps are `make deps`, `make lore-import CHECK=1 D=/tmp/stapledons-design AILANG=ailang`, `make ci-fast` and `make test`. Run them in their configured modes with pinned AILANG/Godot, the design clone for the lore step, and PR/main `REPLAY_TICKS` 2000/10000. Use the full headless path for its imported Godot gates in full CI or nightly. The merge path follows the fast tier and targeted runs in CLAUDE.md.

Targeted controller runs include all milestone commands and drills above, `make sim-bridge` after `make import`, `make crew-bridge-test`, `make comms-log-bridge-test`, `make session-minor-guard session-minor-guard-controls similar-test`, `make finder-perf-test`, `make voyage-events-sim-test`, `make spire-prologue-ail-test`, and `make slice-a-test` with the matching generated Reach Registry staged as in M2. Capture the old-byte diff and both architecture readings. Evaluate across model families after execution. For gate 7, compare the consequences of leaving with an unplotted course versus completing pilot work first, and of a held versus uninterrupted payment. The wire exposes the cost and actual passed days; Mark's existing attended review is the place to judge the player-visible pacing.

### Built notes

- C2 also updates `sim/consequence_test.ail`. Its fallback-event walker now updates the event list on the existing `Ticked` record, preserving the new retry field. The first package check identified this additional consumer.
- The C2 source, test, and Make help diff is 312 net lines. The stay and protocol tests account for 246 of those lines, including the two retry routes, populated cache comparisons, and the 25-tick continuation after the day-three hold.
- C3b (iteration 164, `4f7321a8` + `ed996a1b`) builds the bridge row at protocol 2.22: `_take_input_reply` shared by `_send` and `drain`, `_can_retry_correction`, and the `_pending_record` hold that the C3 drill mutates. Two additions beyond the row: `test_pipelined_late_drain` (a pipelined tick's 2 s reply window starts at `drain()`, as before C3b; the executor's first version started it at send and failed this test with `step_timeout`) and `test_record_unanswered_input` (the held line is flushed on cleanup; the judge's one surviving mutation). `new_game` now returns false when its pre-drain has already closed the child. The replay and the judge-161 survivors are C3c.
