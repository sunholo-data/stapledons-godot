# R2-2b sprint plan — live stays and crew-work readouts

## Goal

A confirmed stay at a stop spends crew days and advances ship and Earth time together. Protocol 2.21 also publishes crew-work readouts and makes the drive readout affect GR entry heat. The [approved design and quorum log](r2-2b-crew-work-live-sim.md) govern this sprint. R2-2c owns the course half of AC9, G5 and AC14–AC17, including the final-drain portion of `noRestDaysFlown`. M1 retains its mixed-tick controls independently.

## Baseline and notes

Measured on 2026-12-09 in `mission/stapledon-iter158` at `5b47a4b46ee5740fc0a580dd27499c956fb7d6ff` on Darwin arm64. `ailang --version` from PATH (`/Users/voightkampff/go/bin/ailang`) reported `AILANG v1.0.0-rc.5-31-g8d1b21319` (full commit `8d1b21319ca790591ecbef7f391c3ad6b35adf0c`). The repository pin is `v1.0.0-rc.5`. `godot --version` from PATH (`/opt/homebrew/bin/godot`) reported `4.7.2.stable.official.ed1daf0bf`. Godot import and Slice A ran in a temporary snapshot of this base.

| Command | rc | Reading |
|---|---:|---|
| `make crew-work-effects-test` | 0 | **PASS**. 14 tests: 14 passed, 0 failed, 0 skipped. crew-work-effects-test: crew-work-effects-ok (strict VM = interpreter) |
| `make hello-pin` | 0 | **PASS**. hello-pin: highest-minor hello reports relativity 0.14.1 = sim/ailang.toml pin; minors 4-5 keep 0.9.0 |
| `(cd sim && ailang test protocol_test.ail protocol_crew_test.ail protocol_interlude_test.ail archive_health_test.ail earth_log_test.ail earth_link_test.ail)` | 0 | **PASS**. 101 tests: 101 passed, 0 failed, 0 skipped (7m29.557s). An additional named-test run with `--bytecode` also passed all 101 tests (1m5.639s). |
| `make strict` | 0 | **PASS**. strict protocolVm: protocol-ok, 18 lines, digest f736163faa6de646 (strict VM = interpreter). Final crossing: 15 chunks, 1 hold, turn 391, digest a9a7c96e3b78a6c05cdfd7ef6e23c3d7b76fe9d664ef0a660b26911b6d766b03. |
| `make strict-m5` | 0 | **PASS**. `navigation-ok`, 8 lines, digest `e5c9789f38a1252c` (strict VM = interpreter). Data and system probes also passed. |
| `make parity` | 0 | **PASS**. diag_thrust600: 602 lines, sha256 1e9413ef538f0b0a. replay: 1 cases, all identical (14.2 s wall). |
| `make replay` | 0 | **PASS**. replay: 12 cases, all identical (299.8 s wall) |
| `make replay TICKS=2000` | 0 | **PASS**. replay: 12 cases, all identical (164.4 s wall) |
| `make replay-compat` | 0 | **PASS**. replay-compat: 4 compared, 8 skipped, nothing else moved (272.2 s wall) |
| `make crew-parity` | 0 | **PASS**. crew-parity: ok (6 recordings, VM == interpreter) |
| `git diff --exit-code 5b47a4b46ee5740fc0a580dd27499c956fb7d6ff -- tests/replays tests/fixtures tests/crew` | 0 | **PASS**. Empty diff. The post-recording version differs only by its three explicit new-file exclusions. |
| `make session-minor-guard session-minor-guard-controls similar-test` | 0 | **PASS**. SESSION_MINOR (20) = REACH_MINOR, 4 comparisons. Session-minor controls: 29 rejected, 3 accepted. Similarity controls: 15 rejected, 3 accepted. Both frozen similarity oracle checks passed. |
| `make replay-map-index` | 0 | **PASS**. Ran 11 tests. OK. |
| `make crew-events-check` | 0 | **PASS**. crew-events-check: ok (loss templates 8,15) |
| `sh -c 'if rg -n "topSpeedAllowed" sim/core.ail; then exit 1; else test "$?" -eq 1 || exit 1; fi'` | 0 | **PASS**. No topSpeedAllowed reference in core (rg rc 1, wrapper rc 0). |
| `make script-gate-lint` | 0 | **PASS**. 320 --script invocations, 202 through SCRIPT_GATE, 118 on baseline, all 49 includes scanned, 9 prerequisite pairs hold. |
| `make uid-guard` | 0 | **PASS**. uid-guard: ok (536 .uid files) |
| `make crew-perf` | 2 | **FAIL**. crew-perf: FAIL (crewSkip: days 3652 holds 1, 6.85 s; budget 4.0 s). Later cases did not run. Other baselines were running concurrently. |
| `make crew-perf (repeat)` | 2 | **FAIL**. crew-perf: FAIL (crewSkip: days 3652 holds 1, 4.88 s; budget 4.0 s). Later cases did not run. Repeat after both replay suites finished. Use pinned rc.5 and diagnose the base timing in the controller run. |
| `make slice-a-test` | 2 | **FAIL**. 7 passed, 3 failures in the clean temporary snapshot. The Reach Registry pair was absent and the registry load returned null. The generated 100 pc data pair is absent from the mission clone. |
| `make slice-a-test (staged Reach Registry)` | 2 | **UNINFORMATIVE UNDER SANDBOX**. 8 passed, 2 failures. Registry loaded. A diagnostic bridge run reported startup_timeout at 31.0 s, with no hello or child stderr. The headless bridge polls the process table and the sandbox denied writes to Godot user logs. Retain the live test on the controller. |
| `make lore-import CHECK=1 D=/tmp/stapledons-design AILANG=ailang` | 0 | **PARTIAL**. 21 files in data/lore hash-equal the manifest. Cross-repo check skipped because the design checkout at D is absent. |
| `make stay-test` | 2 | **ABSENT AT BASE**. No rule to make target stay-test. |
| `make work-effects-mirror-test` | 2 | **ABSENT AT BASE**. No rule to make target work-effects-mirror-test. |
| `make replay SESSION=tests/replays/stay_at_stop.ndjson` | 2 | **ABSENT AT BASE**. The replay target exists. Its new input is absent (FileNotFoundError). |
| `make deps` | — | **CONTROLLER**. Recipe invokes git checkout to restore lockfile timestamps. |
| `make ci-fast` | — | **CONTROLLER**. User excluded planner run. Workflow base and implementation use the pinned runtime. |
| `make test` | — | **CONTROLLER**. User excluded planner run. CI full headless path includes import. |
| `make publish-dev` | — | **ATTENDED**. AC13 requires the combined dev build and Mark’s review. |

Base findings. `make crew-perf` crossed the existing 4.0 s `crewSkip` limit on both attempts. The later crew-perf cases were not reached. Repeat at base and implementation with pinned rc.5 on the controller and record any remaining regression without changing the budgets. `slice-a-test` is red on an unstaged clone because its generated Reach Registry is absent. A staged retry loaded the registry but still hit the bridge startup deadline in the sandbox. Repeat on the controller with the same generated pair, including the live handshake and reach metadata checks. Neither result is evidence of a protocol 2.21 failure.

AILANG prompt version loaded **v0.16.21**. M1 reuses the already pinned `sunholo/crew_core@0.6.1` and `sunholo/relativity@0.14.1`, the existing `stayAWhile` loop and the current flight integrator. M2 reuses the same crew package, its completed-task summaries, the existing work-effects module and the ship-event transfer path. Both registry decisions are `depend` with the existing lock. The new `.ail` file is a pure test harness with named tests and a strict entry. There is no showcase module or package change.

The approved design's 220 LOC estimate for M1 predates the full session and test audit. Split implementation into M1a and M1b, with one M1 machine-progress feature. Estimates count source, tests and fixture inputs, with generated NDJSON replies accounted for separately. The preceding 7BP implementation changed 115 lines across 11 files (`3ce6c586`). This row includes new behavior, test harnesses and two native recordings, so allow about one executor day and allow one to two calendar days for the x86_64 and attended review turnaround.

## M1a · Negotiate 2.21 and seal the wire boundary (~150 LOC, 75 min)

Write `checkHelloPins` changes and the protocol cases in `sim/stay_test.ail` first. The numbered tests `stayWire`, `stayLegacy` and `stayEventCodec` should expose the current cap at 20, rejection of a 21 stay and the missing event codec. M1a verifies that the accepted 21 envelope can pass the version gate. M1b asserts the clock and crew effects. Use the existing `serve` helpers in `sim/protocol_test.ail` for pure transcript assertions. Build named wire tests before importing new symbols so the first failures demonstrate behavior. Add the typed round-trip checks as the constructors land.

| File and base anchor | Change |
|---|---|
| `sim/protocol.ail:82–108,219,280` | Export `workMinor() = reachMinor() + 1`. Add private `relativityPinReach() = "0.14.1"`. `helloFor` uses `relativityPin()` at 21 and above, `relativityPinReach()` at 20, and the same frozen helpers below 20. `sessionMinor` clamps 99 to 21 and retains its low-minor behavior. Follow the existing `relativityPinIsm` / `relativityPin` split from 7BP. |
| `sim/core.ail:103–118,132–133,249–273,439–464` | Add `StayReq` and `IStay(StayReq)` with `{mode: string, days: Option[int]}`. Add `StayEvent` and `Event.stay: Option[StayEvent]`, default `None` in `event`. `refuseWhileCommitted` and `applyFlat` send `IStay` through unchanged like `ICrew`. `applyGr` already delegates other intents to `applyFlat`. `sim/protocol_test.ail` has an exhaustive `intentEq` near lines 50–80 and needs an `IStay` arm. |
| `sim/protocol.ail:329–350,423–432,649–722,855–862` | Add the `encodeIntent` and `intentOf` arms. Validate the three modes and use the natural-integer decoder for optional `days`. Omitted stays omit the key when re-encoded. Add `encodeEvent`/`decodeEvent` support for `mode`, `requested_days`, `days`, `ship_days`, `earth_days`, `halted_by_hold`, `hold` and `completed`. In other event arms the optional payload contributes zero fields. Extend the existing codec tests to round-trip omission, explicit `days` and a populated payload, including an empty `hold` and a known completed recipe. Update `eventEq` and the round-trip fixtures in `sim/protocol_test.ail:120,586–591`. |
| `sim/protocol.ail:980–984,1133–1158,1218–1228` | Add `hasStayIntent` beside `hasCrewIntent`. Guard below 21 in `serve`'s normal `GInput` and in `tryServeReachInput` after `resolveIntentsAt`, before `tick`. The latter runs at 20 already and bypasses the normal guards. Test both a plain minor-20 stay and one alongside a valid star-by-ID plan in a reach test session. Assert `bad_intent`, identical world and counter, then accept the next valid line at the same tick number. At 21 require `bad_intent` for an unknown mode or present `days` that are negative, fractional or nonnumeric. |
| `bridge/sim_bridge.gd:83–88` | Add `const WORK_MINOR := 21` and set `const SESSION_MINOR := 21`. Keep the integer assignment because the guard parses it and needs a matching named minor. |
| `mk/m5.mk:31–38` | Keep the manifest vs `relativityPin()` and frozen navigation checks. Move the wire probe to 21 and also check the frozen 20 hello. Export `helloPinVm(_u: int) -> string` in `sim/protocol_test.ail`, returning `hello-pin-ok` only when `checkHelloPins` passes. After the existing source check run `$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry helloPinVm --args-json 0 sim/protocol_test.ail` and require `hello-pin-ok`. `checkHelloPins` exercises both direct `helloFor` and encoded `serve`/`decodeHello`, with separate literal 20 and manifest-bound 21 cases and explicit 99→21 negotiation. |
| `sim/stay_test.ail`, `mk/ai.mk` | New `stay-test` gate below. Land the wire controls and the `stayVm` entry in this slice. Expand the same entry in M1b and M2. |

### Minor-20 assertion audit

The scan covered `SESSION_MINOR`, `minor":20` (including escaped strings), `reachMinor`, `== 20`, and high hello probes across `tests/`, `tools/`, `sim/*_test.ail`, `mk/` and `Makefile`.

| File and base line | Action |
|---|---|
| `sim/protocol_test.ail:30,733–750` | Extend `checkHelloPins` through 21. Change both direct and served 99 results to 21. Keep the 2.20 freeze and the assertion at `:805` that `reachMinor() == 20` as a fixed protocol feature boundary. Its 2.19/2.20 reach metadata and registry tests at `:800–807` also stay on their original minors. |
| `sim/protocol_crew_test.ail:191–193,203` | Change `caseBelow`'s 99 response and its test name from newest 2.20 to 2.21. Keep the 2.11 envelope threshold. |
| `sim/protocol_interlude_test.ail:153` | Assert `helloFor(99).minor == workMinor()` in place of `archiveMinor() + 5`. The lower-bound probe at `:49` already adapts. The frozen interlude pins and stream digests stay. |
| `sim/archive_health_test.ail:40,42` | Change the 99 assertion and description to 2.21. Keep explicit 2.14 and 2.15 behavior. |
| `sim/earth_log_test.ail:189` | Change the 99 answer to 21. Keep the explicit 17 probe. |
| `sim/earth_link_test.ail:303` | The request `earthMinor() + 5` already asks for 21. Expect 21 and keep the exact 2.15 probe. |
| `tests/test_hindsight_and_326ly_map.gd:45–46,69–72`, `mk/finder.mk:14–16` | Update the live assertion, its label and the negotiated-hello comment/label at `:67–72` to describe the current session, retaining the reach/evidence floors and equality to the negotiated minor. Update help that describes the live session as 2.20. Verify via `make slice-a-test`. |
| `mk/m5.mk:31–38` | Change `hello-pin` as described above. `sim/protocol_ism_test.ail:22–24` and `sim/navigation_test.ail:286–294` already check frozen minors independently. |
| `Makefile:160–210`, `tools/session_minor_guard_controls.sh:141–154,188–194,238–249` | Both guard targets derive the values. The one-line-bump control derives its future minor too. No literal 20 edit is needed in the guard or tool. `make similar-test` runs frozen 2.13–2.15 sessions and its own similarity controls (`Makefile:81–137`), with no latest-minor assertion. |
| `tests/test_comms_station.gd:133`, `tests/test_bh_hud.gd:109,176`, `tests/test_ship_ui.gd:416`, `tests/test_telescope_map.gd:66`, `tools/finder_preview_capture.gd:93,154`, `tools/slice_a_preview_capture.gd:116` | These already follow `SimBridge.SESSION_MINOR`. `tests/fixtures/fake_ailang.py:9` and `tools/test_replay.py:220` use 20 to mean protocol 2.0. Other `== 20` hits are unrelated counts or thresholds. |

## M1b · Execute a stay at rest and record it (~240 LOC, 130 min)

Write the behavior tests first in `sim/stay_test.ail` and extend their `stayVm` transcript and summary so strict and interpreter exercise the new path. Use `sim/crew_hold_test.ail`'s `checkHold`, `orders` and `resumeI` setup with seed 2 and a hands-on crew for the day-three hold. Adapt `sim/crew_work_effects_test.ail`'s `offerStartCmds` and `startWork` when a fixture needs live work. Keep fixtures pure and small.

| Test | What must first go red |
|---|---|
| `stayWeekClocks`, `stayOneDayEquivalence` | Through a 2.21 `serve` session at `dtau = 0`, a week passes exactly 7 crew, ship and Earth days, and `tau` and `t` each advance by `7 / 365.25` within `1e-9` years. Seven one-day stays give identical `crew.turn`, `dayRem`, encoded `crewViewAt` and crew RNG, with the two clocks equal within `1e-9`. Use a control with nonzero base `dtau` to catch double-counting, a near-full fractional remainder to catch the `oneCrewDayYears` epsilon spilling across the day boundary, and deliberately exaggerated wire `days` to prove the mode controls the span. |
| `stayRefusals`, `stayDtauCap` | Cover no crew, nonzero rapidity, `Committed`, GR active, existing hold, idle `until_done`, a second stay and insufficient cap headroom. Check exact reasons and original indices, one refusal per offending intent and normal tick progression. Compare crew and clocks with an equivalent input using base `dtau` only. Check both cap overflow and exact equality at the limit. |
| `stayHoldDay3`, `stayBoundedAndIdle`, `stayThirtyDays` | A seven-day request stops after three, both clocks reflect three, `stay.hold` matches the single normal `crew_hold` event, and a subsequent held stay at zero `dtau` spends zero days. Exercise 200 consecutive weeks via a deterministic idle crew, verify the readout ranges and no idle increase, and require `until_done` to stop upon completion and cap at 30 for a long fixture task. Verify each accepted span and emitted completion recipes. Time the 30-day case independently from the 200-week guardrail. |
| `stayMixed` | Exercise both orderings of stay with a valid commit, nonzero diagnostic thrust and `IGrApproach`. Require `stay:mixed`, stable original indices, and the exact ordinary result of the same input without the stay (position, journey elapsed time or GR state, clocks and base-only crew stepping). A valid commit with base `dtau = 0` starts at elapsed 0. Check stay + zero thrust spends days at rest and refuses that thrust. Planning or `IEarthWeeks` may share a stay tick. Compare the weeks answer with the post-stay log. |

| File and base anchor | Change |
|---|---|
| `sim/core.ail:240–241,471–478,564–589,725–764` | Add a pure `applyStay` prepass after `crewControl`, `crewIntents` and `crewLines`, before `tickBase`. Inspect the complete input before running it: `ICommit`, nonzero `IThrust`, or `IGrApproach` conflicts regardless of position. Track the first stay and mark any later one `stay:twice`. Check for crew, active GR, `Committed` or moving (`absf(phi) >= restTolerance()`, as in `commitIntent`), holds, idle and `input.dtau + requested / daysPerYear() > 1.0`. Return `crew:no_crew`, `stay:gr`, `stay:moving`, `stay:held`, `stay:idle`, `stay:twice`, `stay:dtau` or `stay:mixed` as appropriate. For a valid stay, call `stayAWhile` once, propagate crew and RNG, append `stay` and any newly opened `crew_hold`, and keep original intent indices through `mergeRefused`. Feed `tickBase` `let stayDtau = input.dtau + intToFloat(r.daysPassed) / daysPerYear();` for the executing stay. Pass a `staying` guard to `Pending` via `tickBase` and refuse thrust (including zero) and `IGrApproach` with `stay:mixed` in `applyIntent` while spending stay days. A rejected mixed stay leaves the other intents under their ordinary rules and ordinary `dtau`. Currently GR activation is via `withHole` in `new_game(sgr_a)` and `IGrApproach` enters approach mode only inside GR. The guard covers the existing approach intent without adding a mode transition. |
| `sim/core.ail:737–764,768–785,820–826` | Run existing `observe`, `linkAfter` and `logAfter` from the proper before/after clocks, and keep `autoStep`'s ordinary argument `input.dtau`. Keep `digestAfter`'s active-leg boundary. Open holds before the stay cost zero extra days. If the underlying `StayResult.refused` is set, surface the crew error consistently with `crew:<error>` and account for any days already actually passed, so crew and clocks agree. |
| `sim/crew_work_effects.ail:240–271` | Keep `staySpanDays`, `stayAWhile` and the hold-stopping `stayLoop`. Preserve `dayRem` across an exact whole stay day, preventing the existing `oneCrewDayYears` epsilon from accumulating or pushing an almost-full remainder over the next day. Isolate that epsilon to the per-day `autoStep` call on zero fractional carry, then restore the incoming remainder on the returned crew, including when a stand-down stopped the day before it passed. The ordinary `autoStep(input.dtau)` remains responsible for regular tick fractions. |
| `sim/stay_test.ail`, `sim/crew_work_effects_test.ail` | Extend `stayVm` and add the M1b tests above. Put the long-run readout-bounds check with the existing module tests and keep the real `tick` cap and no-time controls in `stay_test.ail`. |
| `tests/replays/stay_at_stop.ndjson` and both `.state.<arch>.ndjson` files | Record the compact minor-21 Sol stay sequence described below. |
| `CHANGELOG.md`, `design_docs/planned/r2/crew-work.md:133` | Add W2's entry and point the W2 row at `make stay-test` and the new replay. |

## M2 · Publish canonical work readouts and apply GR heat (~205 LOC, 110 min)

Write `workSectionDelta`, `workHeatTransfers` and the Godot comparison first. The initial minor-21 Sol game should fail on missing `work`, and the fixture with a strained drive should receive the old −2 heat. Use the existing `withCrew`/`withHole` fixture patterns and the current crew pack. Set fixture `turn` with the session's matched tick, and fixture completed tasks or archive counts through the existing record shapes. Inspect actual transfers (and resulting crew heat with ample balance) with `gr-in` and `gr-out` at the correct transition. Keep ids, event prose and other transfers identical.

| File and base anchor | Change |
|---|---|
| `sim/core.ail:171,197–201,739–744,899–914`; `sim/crew_events.ail:22–33,47–50` | Add `World.workFx` false by default. In `crewMoments`, derive `grHeatCost` from `workEffectsFromCrew` only on a GR start with workFx and crew. Use the existing integer conversion pattern with `floor(2.0 * grHeatMultiplier(drive) + 0.5)` on the positive cost. Set `noMoments.grHeatCost = 2`, and make `shipEvents` use `delta: 0 - m.grHeatCost` for `gr-in`. Carry the computed integer via `Moments` to avoid the import cycle through `crew.ail`. Test drive 0/50/80 → −3/−2/−2, `gr-out` +2 in all cases, flag-off drive 0 → −2, and no duplicate charge on a continued approach. |
| `sim/crew_work_effects.ail:109–114,182–202` | Extend `encodeWorkEffects` with `gr_heat_multiplier` and `leg_correction_pct` using `grHeatMultiplier(e.drive)` and `legCorrectionDays(e.course, 100.0)`. Derive `workEffectsFromCrew` from live completions and the journal's `c.session.archive.completed` counts, by recipe, using the existing `workDone` precedent in `sim/cruise_digest.ail:207–211`. The base `completedRecipesOf` sees live tasks only. Keep that live list for task-level callers and combine archived counts in the derivation. No stored copy of any readout. |
| `sim/protocol.ail:988–999,1049–1060,1203–1211` | In `serve`'s `GNewGame` branch enable `workFx` only when `s.minor >= workMinor()` and `withCrewNamed` succeeds. Add `workFull` and `withWorkSection`, following `crewFull` and `withCrewSection`. Append the full derived section to the new-game tail and use the change comparison in `tickExtras`. Cover 20 with crew, 21 without crew, 21 full, unchanged tick omitted, and a changed section after completed work/decay. Check the existing `course` section still coexists. |
| `sim/stay_test.ail`; `sim/crew_work_effects_test.ail` | Add `workSectionDelta` and `workHeatTransfers` to `stayVm`, plus the G4 floor reading and archived-completion check in the module tests. At 750 days with no passes, course, drive and comms are zero and Archive still has its baseline because it does not decay. Compare with day 749, pin 1.50× and the bounded 5% course readout, and check `topSpeedAllowed` has no call in core. |
| `tests/test_work_effects_mirror.gd` and `tests/test_work_effects_mirror.gd.uid` | Headless `SceneTree._initialize` using the `tests/test_crew_bridge.gd` start/new-game/send/stop pattern. Request `WORK_MINOR`, compare `CrewConsole.compute_work_effects(b.crew)` against `b.world["work"]` from the real sim, and assert the explicit full key set (including nested `passes`), integer/string/bool equality and float tolerance `1e-9`. Cover initial, completed pilot/engineer/medic/analyst work, and later decay. The bridge supports a real `sim/ship.ail` session without a Reach Registry (`_launch_plan` can use its `main` entry), so the mirror gate needs only the Godot import and the installed AILANG packages. Check 2.20/crew and 2.21/no-crew absence. Stop each bridge and quit nonzero on any failure. `_finish` and `new_game` already retain generic sections. |
| `mk/ai.mk`; new stay replay's two state files; `CHANGELOG.md`; `design_docs/planned/r2/crew-work.md:135` | Add the headless target below and record the two new state goldens again after enabling work. Document the drive and readout gates in W4 and the changelog, including rounding at the sealed end. |

Mirror differences are pinned explicitly. `ui/crew_console.gd:228–293` uses the latest `done` per member and a literal 12 per Archive pass. The sim uses each completed task, including archived summaries, and `integrityRepairPerPass()` (12 today). Assert all shared values where the same tasks are present on both sides. Use a single-pass pre-archive window for the main comparisons, then an archived-pass case with explicit expected values for affected work counts/readouts and exact matches for everything else. A multiple-completions fixture in the pure tests pins the sim's count independently of the current one-job roster. `set_work_effects` at `ui/crew_console.gd:199` remains for a later attended UI change. The confirmed intent from `intents_for` at `:440–463` already emits the required mode and optional day count.

## Exact make recipes

Add to `mk/ai.mk` next to `crew-work-effects-test`. Keep the same package directory, strict compilation, separate interpreter invocation, byte comparison and positive end marker. `stayVm(0)` emits stable wire transcripts, named check results and final `stay-ok` only when every assertion passes. `work-effects-mirror-test` uses the real Godot/AILANG bridge and the `SCRIPT_GATE` summary contract.

```makefile
.PHONY: stay-test work-effects-mirror-test

stay-test: ## R2-2b live stay, wire and work effects: named tests, strict VM == interpreter
	@mkdir -p $(SCRATCH)
	cd sim && $(AILANG) test stay_test.ail
	@$(AILANG) run --quiet --bytecode --strict-bytecode --package-dir sim --entry stayVm --args-json 0 sim/stay_test.ail > $(SCRATCH)/stay-vm.txt
	@$(AILANG) run --quiet --package-dir sim --entry stayVm --args-json 0 sim/stay_test.ail > $(SCRATCH)/stay-interp.txt
	@cmp $(SCRATCH)/stay-vm.txt $(SCRATCH)/stay-interp.txt && test "$$(tail -1 $(SCRATCH)/stay-vm.txt)" = "stay-ok" && \
	  echo "stay-test: $$(tail -1 $(SCRATCH)/stay-vm.txt) (strict VM = interpreter)"
test: stay-test
ci-fast: stay-test

work-effects-mirror-test: import ## R2-2b canonical work readouts match the Crew console mirror
	@$(SCRIPT_GATE) work-effects-mirror-test $(SCRATCH)/work-effects-mirror-test.log 300 '^work-effects-mirror: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_work_effects_mirror.gd
test: work-effects-mirror-test
```

## Record and preserve replay goldens

1. Before adding the new fixture, require an empty `git diff --exit-code 5b47a4b46ee5740fc0a580dd27499c956fb7d6ff -- tests/replays tests/fixtures tests/crew`. The approved-design commits since `origin/main` touch only the design. Run the existing gates listed under AC6.
2. Author `tests/replays/stay_at_stop.ndjson` with hello 21, a Sol `new_game` with crew aboard, a canonical `crew_offer`/`crew_start` as orders (use `startTaskLine`/`startAsC` in `sim/crew_script.ail` or the console's `intents_for`), a one-week stay, another live job and `until_done`, then a hold and a refused stay. Use hands-on `crew_orders` and select a seed and tick sequence that demonstrates the hold in the raw replies, using the day-three fixture as a starting point. Use `dtau:0` on stay requests and add an `earth_weeks` query with a modest range so the golden exposes the additional light received. End with quit. Keep the compact output below the harness's 256 KiB threshold so both state goldens are NDJSON. There is no commit/arrival tail in this fixture.
3. On arm64 and on native x86_64 Linux run `make replay-record LOG=tests/replays/stay_at_stop.ndjson`, then `make replay SESSION=tests/replays/stay_at_stop.ndjson` and `make replay-map-index`. `Makefile:506–512` and `tools/replay.py:398–417` provide the real recorder, which requires equal VM/interpreter bytes and the expected reply count. Collect `tests/replays/stay_at_stop.state.arm64.ndjson` and `tests/replays/stay_at_stop.state.x86_64.ndjson`. The x86_64 result comes from a controller Linux runner or a draft CI run with the pinned runtime and the same source/input. `CHANGELOG.md:1022,1278` documents native x86_64 CI recording (draft #153, run 37742569263), even when bytes agree with arm64. An `--arch` label changes the filename alone. Repeat on the same input after M2 for the new `work` bytes. Review every added reply for the stay span, clocks, crew, hold and Earth-log changes. Never use `LOG=all` in this row.
4. After the controller includes the three new replay files in the implementation diff, require the following scoped proof of existing bytes. Check `git diff --name-status 5b47a4b46ee5740fc0a580dd27499c956fb7d6ff -- tests/replays tests/fixtures tests/crew` contains exactly three additions and run the comparators in AC6 again.

```sh
git diff --exit-code 5b47a4b46ee5740fc0a580dd27499c956fb7d6ff -- tests/replays tests/fixtures tests/crew \
  ':(exclude)tests/replays/stay_at_stop.ndjson' \
  ':(exclude)tests/replays/stay_at_stop.state.arm64.ndjson' \
  ':(exclude)tests/replays/stay_at_stop.state.x86_64.ndjson'
```

## Acceptance commands

Use the pinned AILANG v1.0.0-rc.5 for executor/controller results. Report each green reading at the implementation revision.

| ID | Owner | Command | Green reading |
|---|---|---|---|
| AC1 | M1 | `make stay-test` | Week and seven-day equivalence pass and `stay-ok` is byte-identical across strict VM and interpreter. |
| AC2 | M1 | `make stay-test` | Invalid or old-minor lines are `bad_intent` and leave the counter. Each in-scope refusal has its exact reason and index, including `stay:dtau` and `stay:mixed`. |
| AC3 | M1, M2 | `make crew-work-effects-test` and `make stay-test` | G1–G3 and M2's G4 pass with the named hold, cap, readout and bounded heat readings. Also run `sh -c 'if rg -n "topSpeedAllowed" sim/core.ail; then exit 1; else test "$?" -eq 1 || exit 1; fi'` for the no-call part of G4. G5 is R2-2c. |
| AC4 | M1, M2 | `make strict` | `strict protocolVm: protocol-ok` and the strict core/integration comparisons all pass. |
| AC5 | M1, M2 | `make parity` and `make replay SESSION=tests/replays/stay_at_stop.ndjson` | Both engine outputs equal each other and the native architecture goldens. |
| AC6 | M1, M2 | `git diff --exit-code 5b47a4b46ee5740fc0a580dd27499c956fb7d6ff -- tests/replays tests/fixtures tests/crew` before recording, then the scoped diff above, `make replay`, `make replay-compat`, `make crew-parity` | Empty existing-file diff, all architecture replays identical, frozen 2.0 compat comparisons pass, six crew recordings byte-identical. |
| AC7 | M1 | `make hello-pin` and `(cd sim && ailang test protocol_test.ail protocol_crew_test.ail protocol_interlude_test.ail archive_health_test.ail earth_log_test.ail earth_link_test.ail)` | 21 and 99 advertise the installed pin, 20 keeps the literal `0.14.1`, older pins and thresholds pass. |
| AC8 | M1 | `make session-minor-guard session-minor-guard-controls similar-test` and `make slice-a-test` | Guard reports `SESSION_MINOR (21) = WORK_MINOR`, controls reject the mutations and accept their bump, similarity bytes agree, live RE1c sees 21 and reach metadata. |
| AC9 (work and drive) | M2 | `make stay-test` and `make crew-events-check` | 21/crew work full/delta/absence controls pass, GR start costs 3/2/2 heat at drive 0/50/80, old worlds retain −2, GR-out is +2 and the existing news-loss templates remain 8 and 15. Course half is R2-2c. |
| AC10 | M2 | `make work-effects-mirror-test` | `work-effects-mirror: N passed, 0 failures` with shape, shared values and explicit archived-pass controls. |
| AC11 | M1 | `sh -s M1` with the mutation block below | The +1 day mutant fails `stayWeekClocks`, source restore passes `cmp`, and restored `stay-test` passes. The independent conflict and cap controls fail their named tests. |
| AC12 | M1, M2 | `make ci-fast` (controller/CI) | Green fast tier includes `stay-test`. `make test` includes both new targets. |
| AC13 | Mark, attended | `make publish-dev` on a combined, current-main dev build. Mark installs via `tools/install_review_build.sh --dev` and replies on the PR. | Confirm and use the live stay at a stop. Crew work progresses, clocks and Earth feed advance and a hold interrupts the stay. The informed choice trades crew progress against elapsed time. The review includes player-visible think-aloud. Keep this interaction available through the existing console and confirmation. |
| AC16 (M1 stay half) | M1 | `make stay-test` | `stayMixed` proves a same-tick commit, nonzero thrust or GR approach never consumes the stay's days. Remaining AC16 checks and AC14, AC15, AC17 are R2-2c. |

Additional targeted acceptance is `make replay-map-index` in M1 for the new replay, `make script-gate-lint` in M2 for the new recipe, and `make uid-guard` after creating and tracking the Godot script UID. All return rc 0. `make replay TICKS=2000` on the PR runner and `make replay` at 10k cover the CI variants.

## Mutation drills

Run this block from the repository root as `sh -s M1` or `sh -s M2`. The arguments are one-line source replacements. Keep the named test text in runner output (the Godot check prints `FAIL mirror full work section` on absence). Require the positive gate before mutation, verify the changed source differs, require the named behavior failure, restore by `cp` and check `cmp`, then rerun the gate. The exit trap restores a pending mutation if any check fails. Run the drills serially.

```sh
work=$(mktemp -d) || exit 1
file=
cleanup() {
    if test -n "$file"; then
        cp "$work/original" "$file" || exit 1
        cmp "$work/original" "$file" || exit 1
    fi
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
        END { die "expected exactly one mutation anchor\n" unless $n == 1 }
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
    grep -Ei 'FAIL|✗' "$work/log" | grep -F "$witness" || exit 1
    cp "$work/original" "$file" || exit 1
    cmp "$work/original" "$file" || exit 1
    file=
    make "$target" || exit 1
}

case "$1" in
M1)
    # stayDtauPlusOne (AC11): overcharge one ship and Earth day.
    mutate sim/core.ail \
      'let stayDtau = input.dtau + intToFloat(r.daysPassed) / daysPerYear();' \
      'let stayDtau = input.dtau + intToFloat(r.daysPassed + 1) / daysPerYear();' \
      stay-test stayWeekClocks || exit 1
    # stayMixedOff: pass the actual mixed intent through the stay preflight.
    mutate sim/core.ail \
      'else if mixed then refuse("stay:mixed")' \
      'else if mixed && false then refuse("stay:mixed")' \
      stay-test stayMixed || exit 1
    # stayDtauHeadroomOff: allow the same requested span up to two years.
    mutate sim/core.ail \
      'else if input.dtau + intToFloat(span) / daysPerYear() > 1.0 then refuse("stay:dtau")' \
      'else if input.dtau + intToFloat(span) / daysPerYear() > 2.0 then refuse("stay:dtau")' \
      stay-test stayDtauCap || exit 1
    ;;
M2)
    # workHeatFixed: retain the old cost despite the derived fixture drive value.
    mutate sim/crew_events.ail \
      'let gr = (if m.grStart then [ev(concat(["gr-in-", t]), "The forward sky loads the radiators as the ship falls toward the hole.", [{ resource: "heat", delta: 0 - m.grHeatCost }], "")] else [])' \
      'let gr = (if m.grStart then [ev(concat(["gr-in-", t]), "The forward sky loads the radiators as the ship falls toward the hole.", [{ resource: "heat", delta: 0 - 2 }], "")] else [])' \
      stay-test workHeatTransfers || exit 1
    # workSectionRenamed: prove the live test checks the actual wire section.
    mutate sim/protocol.ail \
      'pure func workSection(c: CrewState) -> string = f("work", encodeWorkEffects(workEffectsFromCrew(c)))' \
      'pure func workSection(c: CrewState) -> string = f("work_mutant", encodeWorkEffects(workEffectsFromCrew(c)))' \
      work-effects-mirror-test 'mirror full work section' || exit 1
    ;;
*) exit 1 ;;
esac
```

## Risks and controller run

- **Stay latency.** A maximum stay loops through 30 crew days in one bridge round trip. `make crew-perf` is the existing ceiling gate (one-shot critical-only decade under 4 s, busy no-hold decade under 30 s, critical-only chunked decade under 8 s and every chunk under 1 s). Also measure an uninterrupted busy 30-day `until_done` fixture with a warm strict VM on the controller and the live `send` path against the 2 s `step_timeout`. Require all 30 days in the timing case. A truncated hold case alone cannot establish the ceiling. Diagnose any regression before ship review.
- **Additional time in one tick.** Larger effective `dtau` affects the Earth log and received weeks, news tiers, and time-dependent Archive health. Inspect the new transcript and the named hold/cap cases for exactly the days actually spent and monotonic received-frame ids. Existing finish paths carry other changes. The completed crossing digest remains frozen during a stay.
- **Mirror drift.** The most recent visible `done` and the constant Archive repair value are current console behavior. The test makes the archive-window and multiple-completion differences visible. W3 owns renewable work. Respect the approved voyage-start decay default and keep the live top-speed floor unwired.
- **Compatibility.** A default `workFx = false` plus opt-in at successful minor-21 crew setup keeps old streams byte-identical, including old event transfers and state section order. Compare existing files both before and after the new fixture, and keep each architecture's generated state bytes tied to the exact implementation revision.

`.github/workflows/ci.yml` runs `make deps`, `make lore-import CHECK=1 D=/tmp/stapledons-design AILANG=ailang`, `make ci-fast` and `make test`. Run those existing workflow targets on the out-of-sandbox controller or their configured CI modes, including the full headless path for the Godot-import mirror gate. Populate the design clone at `D` as CI does. Stage `data/starmap/reach_100pc.bin` and `data/starmap/reach_100pc.json` for `slice-a-test`, from a matching generated pair or `make reach-registry` with the raw inputs in place. `make deps` uses a git checkout to restore lockfile timestamps, so the controller handles it. Use both PR and main replay tick settings. The targeted set includes `make stay-test`, `make work-effects-mirror-test`, `make crew-work-effects-test`, `make crew-perf`, `make crew-events-check`, `make hello-pin`, the focused AILANG test command in AC7, `make strict`, `make parity`, `make replay`, `make replay SESSION=tests/replays/stay_at_stop.ndjson`, `make replay-compat`, `make replay-map-index`, `make crew-parity`, `make session-minor-guard session-minor-guard-controls similar-test`, `make slice-a-test`, `make script-gate-lint`, `make uid-guard`, both milestone mutation sets and the existing-byte diff. The headless workflow is sufficient for automated validation. For the gate 7 review, compare a captain who leaves now with one who confirms a stay for an active job, using the visible span, crew state and Earth clocks. The pure guardrails cover idle waste and hold interruption. Record separate persona outcomes in the existing playtest review, with the player-facing walk-through under AC13. Existing AI remains within the recorded, sim-legal inputs. Mark's AC13 result and cross-family evaluation close the review.
