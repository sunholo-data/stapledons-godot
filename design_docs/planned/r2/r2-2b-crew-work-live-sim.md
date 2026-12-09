# R2-2b: "Stay a while" and the work readouts in the live sim

**Status:** Planned (queue row R2-2b, iteration 158). Revised once after the design quorum (see "Quorum log").
**Release:** R2, milestone R2-CREW-WORK (W2 and part of W4).
**Priority:** P1 for R2. The Crew console shows a "Stay a while" button that the sim rejects.

**Implements:**
- [crew-work.md](crew-work.md) §W2 ("Crew time at a stop", OQ1 (a)) and §W4 ("Consequences: the ship reads the work", OQ3 starting values), approved by Mark on 2026-10-27.
- Design repo: [crew-psychology.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/crew-psychology.md) (work wears on the people doing it), [bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) (heat is one of the eight resources), [inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §1 (the crew's state shapes how the ship meets the outside).
- Physics spec: none. Nothing here is SR or GR maths (see "Physics" below).

**Depends on:** Wave 4's pure module `sim/crew_work_effects.ail` (landed), R2-2's gates (`make crew-work-effects-test` in `test` and `ci-fast`), protocol 2.20 (`reachMinor`).
**Not in this row:** W3 (renewable work from the crew lab and a crew_core release), W5, A1 Archive-aboard parity, A2/A3 live Archive state, A4 voice.
**Estimated LOC:** about 630 over three milestones: M1 about 220, M2 about 140, M3 about 270. Round 2 of the quorum took M3 past the 250-LOC milestone limit, so, by this doc's own rule, **this row's sprint is M1 and M2 (about 360 LOC)** and M3 moves unchanged to its own row, **R2-2c**, planned from this doc.

## Game vision alignment

Scored by hand against the six pillars, as crew-work.md was; the executor rescores with `game-vision-designer` before the sprint plan.

| Pillar | Score | Rationale |
|---|---|---|
| Choices Are Final | +2 | A stay spends days that never come back, on the ship and at home. A badly plotted leg costs its correction days at the port. |
| The Game Doesn't Judge | +1 | The costs are days and heat, never a grade. |
| Time Has Emotional Weight | +2 | A week at a star is a week at home: the Earth feed ages while the crew finish their work. |
| The Ship Is Home | +2 | The crew's finished work shows up in the ship's course and drive. |
| Grounded Strangeness | +1 | Each consequence is a ship system (course accuracy, radiator heat). |
| We Are Not Built For This | +1 | Holds stop a stay and a correction. The crew cannot be slept through. |
| **Net** | **+9** | **Go.** No pillar at 0 or below. |

## Problem

What the player experiences today: at a stop the Crew console offers "Stay a while" (one day, one week, until the current work is done). A second press confirms it. Nothing then happens. The crew's work does not progress, the clocks do not move, and the ship-system readouts at the top of the console never change a system.

Evidence (each claim has a row in the verification log):

1. **The sim rejects the intent.** `ui/crew_console.gd:463` returns `{"k":"stay_a_while","mode":…,"days":…}` and `demos/ship_consoles.gd:1402` queues the console's intents on the sim bridge. `sim/protocol.ail` and `sim/core.ail` contain no `stay_a_while` (0 matches each). Probe with `ailang` on PATH: a minor-20 session with the crew aboard answers the line with `"status":"bad_intent"` and the tick stays at 0. The next line, tick 1 with a `crew_orders` intent, is answered `"status":"ok"` at tick 1.
2. **The W2/W4 module is not in the game.** Only `sim/crew_work_effects.ail` and its test name `crew_work_effects` among the `sim/*.ail` files. `sim/core.ail` calls none of `legCorrectionDays`, `grHeatMultiplier` or `topSpeedAllowed`.
3. **The readouts on screen are the console's own maths.** `ui/crew_console.gd:228-293` recomputes the W4 readouts in GDScript from the crew section. `set_work_effects` (`ui/crew_console.gd:199`) is never called outside the console itself, and `stay_requested` is connected only in `tests/test_crew_work_and_archive_npc.gd:58`.
4. **Without W3, the readouts only fall.** `workEffectsFromCompleted` subtracts one point per 15 crew days counted from the voyage start (`c.turn`), and each member has one departure job (crew-work.md W3; r2-2 audit). With no renewable work, a readout at the baseline (50) reaches 0 at crew day 750 and a readout with one pass (80) at day 1,200. `topSpeedAllowed(drive)` goes false below 30, which with no drive pass is day 300 onward. A consequence wired today would turn into a fixed penalty a few years into any voyage, with no way to recover until W3 lands. This shapes the cut below.

## Goals and non-goals

**Goals:**
- Pressing "Stay a while" at a stop does what the button says: crew days pass at rest, ship and Earth clocks move together, work finishes, and a hold stops the wait.
- The sim publishes the canonical W4 readouts in a `work` section, derived from the crew state it already journals, so replays reproduce them. The console's GDScript mirror stays what the player sees until a later attended UI row wires `set_work_effects` to that section; a headless parity test keeps the two in step meanwhile.
- Two consequences act, at Mark's OQ3 values: a poorly plotted leg costs correction days at the port (up to +5% of the leg's ship days), paid in bounded steps that a crew hold pauses; and a strained drive makes GR heat events cost more heat (up to 1.5×).
- Older protocol minors and every recorded golden stay byte-identical.

**Non-goals:**
- New UI, or any change to the console's look. The only GDScript changes are the bridge's minor (one line) and a headless parity test.
- Renewable work (W3) and auto-run offering it (W5).
- The top-speed floor (`topSpeedAllowed`), recorded messages bringing Earth replies (`messagesQueued` plus Earth's beam), the link-window margin, and the Archive integrity repair (A2/A3). Why each waits is under "Deferred" below.

## Design

### Who decides what

The captain confirms a stay with a mode (`one_day`, `one_week`, `until_done`). The sim computes the span with `staySpanDays`. The `days` field that the console already sends is echoed but not trusted. Time passes only inside the tick that carries the confirmed intent. No timer and no wall clock is involved. A stay is a recorded input like any other intent, so replays reproduce it.

A course correction is not a new choice. It is the bill for the commit the captain already made, so the sim pays it on its own ticks at the port (M3). Ticks are the sim's recorded inputs, not a wall clock, so a replay pays it identically.

### M1. "Stay a while" live in the sim (about 220 LOC)

**Protocol 2.21 (`workMinor() = reachMinor() + 1`).**
- `helloFor` and `sessionMinor` gain a 21 branch. Minor 21 reports the current relativity pin. Minor 20 freezes the pin it has today ("0.14.1", a new `relativityPinReach`), following `relativityPinIsm`. `make hello-pin` moves its probe to minor 21.
- Intent `stay_a_while`: `{"k":"stay_a_while","mode":m}` with an optional natural `days`. An unknown mode is `bad_intent`. Below 21 the line stays `bad_intent`, so nothing changes for any older session (the guard sits beside `hasCrewIntent` in `serve`).
- `Intent` gains `IStay({mode: string, days: Option[int]})`. `encodeIntent` writes it back for the recorded stream. The per-intent tables in `tickBase` pass `ICrew` through untouched (`ICrew(_) => a` at `sim/core.ail:269` and `:461`; the commit-rule table says it has "one arm per Intent constructor and no wildcard"), so each gains the same `IStay` arm: the stay is handled in `tick`, not in `tickBase`.

**Core (`sim/core.ail`, pure, strict).** The stay runs in `tick` after the captain's crew intents and before `tickBase` (the full order is under "Conflict surface"):
- **Refusals** (one `Refusal` each, the tick still advances): `crew:no_crew`; `stay:moving` (the journey is `Committed`, or the ship is not at rest); `stay:gr` (GR mode active); `stay:held` (a crew hold is open); `stay:idle` (`until_done` with nobody working, a 0-day span); `stay:twice` (a second stay in the same tick); `stay:dtau` (`input.dtau + span / 365.25` would exceed the protocol's 1-year cap); `stay:correcting` (M3: correction days are still owed); `stay:mixed` (quorum round 2, gemini-4-neon: "refuse stay_a_while if the tick contains commit, nonzero thrust, or GR-entry", because `tickBase` applies the tick's intents before it integrates `dtau` on the post-intent world, `sim/core.ail:568-585`, so rest days in a tick that also commits, thrusts or enters GR would be flown, thrust through or passed in `grTick`). While a stay executes, thrust and GR entry in the same tick are refused too.
- **Accepted:** `stayAWhile(crew, seed, rng, mode, nearStar = true)` steps the crew one day at a time (its own `autoStep` call per day inside `stayLoop`) and stops on any hold. The tick then runs `tickBase` with `dtau = input.dtau + daysPassed / daysPerYear()`: only the days actually passed, never the span asked for. At rest that advances ship proper time and galaxy time together, so the Earth link, the Earth log and the Archive's memory health (all keyed to `tau`/`t`) see the days. The crew's ordinary `autoStep` for this tick (`sim/core.ail:753`, the only call in core) still gets only `input.dtau`, so no day is counted twice.
- **Event `stay`** (minor 21 and up): `mode`, `requested_days`, `days` (passed), `ship_days`, `earth_days`, `halted_by_hold`, `hold` (id or ""), `completed` (the recipes finished during the stay). A hold raised during the stay also emits the usual `crew_hold` event.

**Bridge.** `SimBridge.SESSION_MINOR` goes from 20 to 21. That one line changes what the player sees: the button starts working. `make session-minor-guard` and its controls cover it.

**Determinism and floating point.** The crew stream draws inside `autoStep` exactly as on any day. Same seed and same stays give the same bytes. Seven one-day stays and one one-week stay both step the crew through seven single-day `autoStep` calls of `oneCrewDayYears` each, so the crew are bit-identical. The test asserts exact equality of `crew.turn`, `crew.dayRem` and the encoded crew view.

The ship clock is the one place the two paths differ in floating point. Seven ticks add `1/365.25` seven times, and one tick adds `7/365.25` once. The results need not be bit-equal, so the test does not assert that. It asserts:
- exact equality of the integer day count passed (7 in both);
- `|Δtau| ≤ 1e-9` years and `|Δt| ≤ 1e-9` years between the two paths.

Why that tolerance: each addition at rest rounds by at most half an ulp of `tau`. For any `tau` below 8,192 years, an ulp is at most 1.8e-12 years, so eight roundings stay under 1e-11 years. That is a margin of 100× under 1e-9 years (about 0.03 s), which is far below any clock the game shows. The replay goldens fix the exact bytes of each path separately.

### M2. Readouts in the world, and the drive consequence (about 140 LOC)

**The readouts are derived, not stored.** `workEffectsFromCrew` is a pure function of the crew's completed tasks (crew_core's journal) and `crew.turn`. "Journalled" therefore needs no new world field: the readouts are as recorded and replayable as the crew. The sim sends them as a `work` section (minor 21 and up, crew aboard, in full states and whenever it changes, like `crew`): `encodeWorkEffects` plus `gr_heat_multiplier` and `leg_correction_pct`, the two fields the console's mirror already computes.

**The consequences switch on per world.** `World` gains `workFx: bool`, true only when the new game asks minor 21 or more and brings the crew aboard. This follows `withCrewNamed`'s `fit` flag, which keeps streams below 2.11 on the older name draw. Every recorded session and crew recording has the flag off and keeps its bytes.

- **Drive → GR heat.** `sim/crew_events.ail` raises `gr-in` (heat −2) and `gr-out` (heat +2). With `workFx` on, the `gr-in` cost becomes `−round(2 × grHeatMultiplier(drive))`. Mark's +50% shows as −3 at a strained drive. At this integer scale a sealed drive's 0.8× rounds back to −2, so the sealed drive's headroom shows no effect yet; the test pins it and the report says so. `gr-out` is unchanged.
- **Built addition (iteration 159, executor deviation kept by the judge): GR crews carry the radiator headroom.** The authored crew pack has no `heat` resource, and `forScenario` drops transfers to resources the pack lacks (`sim/crew_events_test.ail:38`), so before M2 the `gr-in`/`gr-out` heat transfers changed nothing in play. With `workFx` on and a GR start, `withCrewForGame` gives the crew the ship's radiator headroom (`shipUnits`' `heat`, 4 units) as a crew_core `capacity` resource (`initCrewWithHeat` in `sim/crew.ail`). Worlds below 2.21 and non-GR starts are unchanged (`workHeatTransfers` asserts the legacy reading). A Sol game that later enters GR still has no crew heat resource; folding `heat` into the authored pack is crew-lab work, not this row.

**Partly exercisable until W3.** Today each member has one departure job, so each system gets at most one pass on the departure roster. Course and drive can be raised once and then only fall (Problem 4). M2's and M3's tests therefore drive the consequences from fixture crews with set completed recipes and set `turn`, as `crew_work_effects_test.ail` already does. They do not use a played voyage. The live game will show the readouts falling over a long voyage until W3 brings recurring work.

**Deferred, and why:**
- `topSpeedAllowed` (drive below 30 refuses top speed): with no renewable work this turns false by about crew day 300 on every voyage, a soft-lock-shaped penalty under gate 7. It waits for W3.
- Recorded messages bring one Earth reply per leg: this needs Earth's beam (`sim/earth_link.ail`) and the news channel, and the medic's recurring "record messages" job is W3. Its own row.
- The link-window margin and the Archive integrity repair belong to A2/A3's live Archive state (not in this row).

**Mirror parity (headless, no UI change).** A new `tests/test_work_effects_mirror.gd` runs under `godot --headless --script`. It feeds the same crew sections to `CrewConsole.compute_work_effects` and to the sim, through a minor-21 session in `SimBridge` with fixture stays, and compares every shared key. Known differences the test must settle, either by naming them as expected or by failing:
- The mirror counts each member's last finished job (`done`); the sim counts every completed task. These agree while each member has one job, which is true until W3.
- The mirror's 12-point Archive gain is a literal; the sim's is `integrityRepairPerPass()` (12 today).

The console keeps drawing from its mirror. Feeding it the sim's `work` section (`set_work_effects`) is a later attended change.

### M3. Course → correction days, paid in bounded steps (about 230 LOC)

Round 1 put the whole correction into one arrival tick. The quorum showed why that breaks. On a 40-ship-year leg an unplotted course owes 730 days. That is 2 years in one tick, over the input's 1-year cap. Handing it to the ordinary `autoStep` would sleep through holds. Worse, during a stand-down hold `autoStep` banks the days in `dayRem` while the clocks jump the full span (`sim/crew_auto.ail:94-95`). M3 replaces that design with a debt paid in bounded steps.

**What the player experiences.** The pilot's course readout at commit sets a correction the ship owes at the next port. After arrival the ship spends those days at rest correcting: ship and Earth clocks move, the crew live through them, and a hold pauses the correction until the captain deals with it. The ship cannot commit to a new leg until the correction is paid.

**State.** With `workFx` on, `World` gains two integers. Both stay 0 when `workFx` is off.
- `legCorrection` is set at commit to `floor(legCorrectionDays(course, tauTotal × 365.25))`, using the plan's proper time; the relativity trip is left untouched.
- `correctionOwed` takes over `legCorrection` on the tick that turns the journey `Committed` → `Arrived`, which also zeroes `legCorrection`.

The plan view (minor 21) and the `commit` event carry `correction_days`. A course of 80 or more costs nothing, the baseline (50) costs 1.9% of the leg, and an unplotted course costs 5%.

**The drain.** It is automatic, on each tick from the one after arrival, and it runs only while all of these hold:
- `correctionOwed > 0`;
- the ship is at rest and GR is off;
- no crew hold is open.

On such a tick the sim pays `n = min(correctionOwed, maxStayDays())` days. **Headroom (quorum round 2, codex:gpt-6.2-astra, verbatim):** "Require an eligible correction tick to have headroom for `min(correctionOwed, 30)` days. If it lacks headroom, return an explicit retryable refusal before advancing clocks or consuming intents. Have the bridge resubmit the same intents with `dtau = 0` and record that input for replay." Headroom means `input.dtau + n / 365.25 ≤ 1.0`. The round-1 rule `floor((1.0 − input.dtau) × 365.25)` is withdrawn: at `dtau = 1.0` it paid 0 days while the clocks advanced a year and every commit stayed blocked, and at `dtau = 0.99` it paid 3 days a tick. The refusal is a tick-level reply (status `retry`, code `correction_headroom`) that leaves the world, the tick counter and the intents untouched; `bridge/sim_bridge.gd` resubmits the same line with `dtau = 0`, which is what the recorded stream holds. At the live map's rest pacing `dtau` is far below the bound, so the refusal fires only for large steps (skips and tests).

The days run through the same bounded, hold-stopping day loop as a stay. `sim/crew_work_effects.ail` exports `restDays(c, seed, rng, n)`, the existing `stayLoop` with a fixed count (about 10 LOC), so the stay and the drain share one loop. `tickBase` then advances by `daysPassed / 365.25` on top of `input.dtau`, and `correctionOwed` falls by `daysPassed` only. A hold raised on day k stops the loop at k: both clocks and the crew advance k days, and the rest stay owed.

While a hold is open the drain does not run. The crew's ordinary `autoStep` gets only `input.dtau`, which the clocks also advanced, so `dayRem` banks no more than the clock moved. Each paying tick emits a `correction` event (`days`, `owed`, `halted_by_hold`).

**Why automatic, under gate 7.** The informed choice is the commit, and the sim already sends `correction_days` on the plan and on the commit (shown on the commit card once OQ2's attended row lands). Asking the captain again at the port would offer no real alternative: the only options would be "pay now" or "never leave". Paying across ordinary ticks keeps each day's hold check, and a hold returns the decision to the captain.

**Refusals while owed.**
- `commit` is refused with `correcting` whenever `correctionOwed > 0` **before** the tick's drain (quorum round 2, gemini-4-neon: a commit in the tick that finishes the drain is refused and accepted on the next tick, so drain days are never flown by `fly`). It sits beside `committed` and `in_gr` in `sim/core.ail`'s per-intent refusal tables.
- Thrust and GR entry are refused while `correctionOwed > 0` (gemini-4-neon, round 2), so drain days are never integrated through a thrusting `step` or `grTick`.
- A stay is refused with `stay:correcting`, so the two never stack.
- Planning stays free.

**Exactly once.** The total paid always equals the owed amount set at arrival. `correctionOwed` only falls, by days actually passed, and only one place sets it. The named acceptance test (AC14) pins this with a hold on day 3 of a 730-day correction.

### Conflict surface

- **`earth_weeks` is not a clock.** It is a read-only query for a stack's weeks, answered from the received-frame log. It is decoded at `sim/protocol.ail:716`, and `sim/core.ail:113` documents it. It is answered into the reply tail at `:266-273` from the tick's after-world, the last query winning. It advances no clock and changes no world state, so it cannot carry a stay or a drain. When it shares a tick with a stay or a drain it needs no refusal: it is answered after the tick, so it includes the weeks that arrived during the days passed.
- **Order inside one tick** (minor 21, `tick` at `sim/core.ail:725`):
  1. Crew controls (`crew_orders`, `crew_resume`), then crew_core intents, as today.
  2. The drain if correction days are owed, otherwise the stay. A stay while days are owed is `stay:correcting`.
  3. `tickBase` with `dtau = input.dtau + days passed / 365.25`: plan, then commit, refused `correcting` if days are still owed.
  4. `observe` and ship events.
  5. The ordinary `autoStep(input.dtau)` at `:753`.
  6. An arrival in this tick moves `legCorrection` to `correctionOwed`, so the drain starts on the next tick.

  So a `crew_resume` and the drain in one tick pay from that tick. A commit in the tick that finishes the drain is refused `correcting` and accepted on the next tick (round 2). A stay in a tick that also carries a commit, a nonzero thrust or a GR entry is refused `stay:mixed`, and thrust or GR entry is refused while a stay executes or days are owed, because `tickBase` applies intents first and then integrates `dtau` through `fly`, `grTick` or `step(a.ship, a.thrust, dtau)` on the post-intent world (`sim/core.ail:568-585`). Rest days therefore only ever pass through the at-rest `step` with zero thrust.
- **One `autoStep` call site in core.** `sim/core.ail` calls `autoStep` once (line 753) with `input.dtau`. The stay and drain days never pass through that call. They reach the crew only through `stayLoop`'s own per-day `autoStep` inside `sim/crew_work_effects.ail`, and the clocks get exactly the days that loop reports.
- **`dayRem` during a hold.** For a stand-down hold, `autoStep` adds the tick's `dtau` to `dayRem` and runs no days (`sim/crew_auto.ail:94-95`). Because the stay and the drain are refused or paused while any hold is open, only `input.dtau` is ever banked, and the clocks moved by exactly that. The desync the reviewers named cannot arise.
- **The 1-year cap.** The protocol checks `0 ≤ dtau ≤ 1.0` on the input line (`sim/protocol.ail:788`, and `:1148` on the malformed-line path). `tickBase` itself states only `requires { input.dtau >= 0.0 }` (`sim/core.ail:565`). The design keeps the effective `dtau` at or below 1.0 through `stay:dtau` and the drain's headroom rule (a `correction_headroom` retry otherwise), so no inner code meets a span the protocol could not already send.

### Physics

None of these formulas is relativity. `legCorrectionDays` and `grHeatMultiplier` are gameplay tuning on top of crew_core's resource counts, so they stay in `sim/crew_work_effects.ail` and do not go into `sunholo/relativity`. The correction is a declared departure: real navigation errors are not a flat percentage of proper time. The pure option is "corrections cost 0 days". A `workFx = false` world plays exactly that, and every session below 2.21 does too. The trip's closed form, γ and 1−β are untouched, and no golden render changes.

### Gameplay mechanics (CLAUDE.md gate 7)

- **Informed.** Before the second press, the console shows the span on each button ("One day", "One week", "Until current work finishes", disabled when nobody is working) and the note "Ship and home clocks advance together at rest". Each member's card already shows "day two of three". After the stay, the sim's `stay` event reports the exact ship and Earth days and what finished. Gap: the commit card does not yet show `correction_days`. The sim sends the field at 2.21, but displaying it is UI work. That is OQ2.
- **Incommensurable.** A stay trades crew work finished (readouts, the crew's own tiredness and stress through crew_core) against Earth time (the home feed ages, and every week stayed is a week Earth's replies are later) and voyage time (the crew grow older at rest).
- **Not dominant.** Staying is wrong when nobody is working: the sim refuses `until_done` (`stay:idle`), and a day or a week then buys nothing while every readout keeps decaying (one point per 15 days). It is wrong when the next leg is long and well plotted: correction days are 0 at a course of 80 or more, so finishing the pilot's work no longer pays. It is wrong when a hold is coming: the stay stops on the hold, and only the days up to it are spent. It is right when one more day finishes a pass that saves 5% of a decades-long leg.
- **Pathology guardrails (headless, pure AILANG, new tests in `sim/crew_work_effects_test.ail` and a new `sim/stay_test.ail`):**
  - G1 no sleeping through a hold: a crew with a hold due on day 3 of a one-week stay stops with `days == 3` and `halted_by_hold`. A stay with a hold already open is refused, and no clock moves. The same holds for the correction drain (AC14).
  - G2 bounded: 200 back-to-back one-week stays keep every readout in 0..100. `until_done` never asks for more than 30 days and ends (0 when nobody works). No tick's effective `dtau` exceeds 1.0 under a stay or a drain.
  - G3 no free lunch: a stay with nobody working never raises any readout.
  - G4 the floor date: with no renewable work, the test records the crew day on which each readout reaches 0 (750 at the baseline). It asserts that the two wired consequences are bounded there (+5% days, heat −3) and that `topSpeedAllowed` is not called from `sim/core.ail`. It records a known W3 dependency and auto-tunes nothing.
  - G5 no endless debt: `correctionOwed` never rises after arrival, and once the hold clears a correction of D days finishes in `ceil(D / 30)` accepted, uninterrupted paying ticks (round 2, codex:gpt-6.2-astra: the bound is stated in accepted ticks; a `correction_headroom` retry is not an accepted tick and changes no state). It cannot stall while the ship is at rest with no hold.

### Protocol and goldens

- **Unchanged, byte for byte:** every file under `tests/replays` and `tests/fixtures`, and `tests/crew/*.ndjson`. No recorded session asks for minor 21 (the newest asks 18), and no crew recording turns `workFx` on. Proof: `git diff --exit-code origin/main -- tests/replays tests/fixtures tests/crew` (rc 0), with `make replay`, `make replay-compat` and `make crew-parity` green.
- **New:** `tests/replays/stay_at_stop.ndjson` with its arm64 and x86_64 state goldens. It is a minor-21 Sol session with the crew aboard: an offer and an ordered start, a one-week stay, an `until_done` stay, a refused stay under a hold, then a commit carrying `correction_days`, and the drain after arrival across more than one tick (at the baseline course that needs a leg over 1,600 ship days; the executor picks the destination from the plan's `tauTotal`), with a commit refused `correcting` mid-drain. It is recorded with `make replay-record LOG=tests/replays/stay_at_stop.ndjson`. The PR explains the bytes: a new file, no old bytes changed.
- **Astra's 730-day case is a pure AILANG test, not a replay.** An unplotted course needs about 750 crew days of decay before the commit, about 108 one-week stays in a replay. The test builds the world directly instead, with `correctionOwed = 730` and a fixture crew whose hold falls on day 3 (the pattern in `sim/crew_hold_test.ail`).

### The UI boundary

Every gate in this row is headless. The player-visible changes:
- At a stop, a confirmed stay now passes the days it names, work finishes, and the card states, readouts and Earth feed move.
- After a badly plotted leg, the clocks run on at the port for the correction days.
- A commit during a correction is refused with `correcting`, and a stay with `stay:correcting`. The console does not word either refusal yet.

The sim also starts sending the `work` section and `correction_days`, but the console does not read them yet. Under CLAUDE.md merge rule 4 the PR merges only after Mark's OK on a dev build (`make publish-dev`, installed with `tools/install_review_build.sh --dev`), combined with current `main` as the one-dev-build rule asks.

## Acceptance criteria

| # | Check | Command |
|---|---|---|
| AC1 | The stay works at minor 21: one week passes exactly 7 crew days and reports 7 ship and 7 Earth days; ship `tau` and `t` advance by 7/365.25 years within 1e-9. Seven one-day stays and one one-week stay give equal `crew.turn`, `dayRem` and crew view exactly, and `tau`/`t` within 1e-9 years | `make stay-test` (new: `ailang test sim/stay_test.ail`, plus strict VM == interpreter on its `stayVm` entry) |
| AC2 | Below minor 21 the line is `bad_intent`, as today; at 21 the eight refusals (`crew:no_crew`, `stay:moving`, `stay:gr`, `stay:held`, `stay:idle`, `stay:twice`, `stay:dtau`, `stay:correcting`) each fire | `make stay-test` |
| AC3 | G1–G5 pathology guardrails pass | `make crew-work-effects-test` and `make stay-test` |
| AC4 | The core stays pure: strict VM | `make strict` |
| AC5 | VM and interpreter stay identical | `make parity` and `make replay SESSION=tests/replays/stay_at_stop.ndjson` |
| AC6 | Every older golden is byte-identical | `git diff --exit-code origin/main -- tests/replays tests/fixtures tests/crew` rc 0, then `make replay`, `make replay-compat`, `make crew-parity` |
| AC7 | Hello: 21 reports the current pin, 20 keeps "0.14.1" | `make hello-pin` |
| AC8 | The bridge asks for 21, and the guards accept it | `make session-minor-guard session-minor-guard-controls similar-test` |
| AC9 | `work` section and consequences: a course of 0 gives `correction_days` equal to floor(5% of a fixture leg's ship days), 80 gives 0; a drive of 0 makes `gr-in` cost 3 heat, 50 makes it cost 2 | `make stay-test` |
| AC10 | The console's GDScript mirror agrees with the sim's `work` section on every shared key | `make work-effects-mirror-test` (new, headless Godot) |
| AC11 | Mutation control: change `r.daysPassed` to `r.daysPassed + 1` in the stay's `dtau`, and AC1 fails; restore it and check with `cmp` | `make stay-test` (rc ≠ 0, then 0) |
| AC12 | The fast tier stays green | `make ci-fast` (GitHub) with `stay-test` added to `ci-fast` and `test` |
| AC13 | Mark's dev-build OK on the live button | attended: `make publish-dev`; Mark replies on the PR |
| AC14 | **correction730HoldDay3**: with `correctionOwed = 730` at rest and a crew hold due on day 3, the first tick passes exactly 3 days: `crew.turn` +3, `tau` and `t` +3/365.25 within 1e-9, 727 owed, `halted_by_hold`. While the hold is open, ticks at `dtau` 0 move nothing and 727 stay owed. After `crew_resume`, the drain pays 30 a tick for 25 ticks (24 × 30 + 7). The total paid is exactly 730, `crew.turn` is +730 in all, `tau` is +730/365.25 within 1e-9, and nothing is charged again afterwards. Every commit is refused `correcting` until 0 are owed and accepted after | `make stay-test` |
| AC15 | Mutation control for AC14: change the drain to subtract the days asked for instead of `daysPassed`, and AC14 fails; restore it and check with `cmp` | `make stay-test` (rc ≠ 0, then 0) |
| AC16 | **noRestDaysFlown** (quorum round 2, gemini-4-neon): a commit on the final drain tick is refused `correcting` and accepted on the next tick, and a same-tick `[stay_a_while, commit]` is refused `stay:mixed`; in both, no stay or drain day passes through `fly`, `grTick` or a thrusting `step` (the ship's position and `journey` after the tick equal the at-rest result; the leg's elapsed proper time starts from 0 on the accepted commit). Same for a same-tick nonzero thrust and a GR entry | `make stay-test` |
| AC17 | **correctionHeadroom** (quorum round 2, codex:gpt-6.2-astra): with days owed, a tick at `dtau = 1.0` and one at `dtau = 0.99` each get the `retry`/`correction_headroom` reply and leave the world byte-identical (encoded state before = after, tick counter unchanged); the resubmitted `dtau = 0` line pays exactly `min(owed, 30)` days unless a hold interrupts it; a bridge test shows the resubmission is the line recorded for replay | `make stay-test` and `make sim-bridge-test` (or the bridge's existing headless test target, named by the planner) |

## Sub-milestones and estimates

| | What | LOC | Depends on | Order |
|---|---|---|---|---|
| M1 | 2.21; `stay_a_while` decode and guard; `IStay` in core with refusals; `stay` event; hello freeze; bridge minor; `stay_test.ail`, G1–G3; new replay golden (stay part) | about 220 | none | first |
| M2 | `work` section; `workFx` flag; GR heat multiplier; G4; mirror parity test | about 140 | M1 | second |
| M3 | `legCorrection` at commit and `correction_days` on the plan view and commit; `correctionOwed` at arrival; `restDays` export; the bounded drain; `correcting` and `stay:correcting` refusals; the `correction_headroom` retry and the bridge's `dtau = 0` resubmission; G5; AC14–AC17; the replay golden's drain tail | about 270 (round 2 added the headroom retry and the mixed-tick refusals; the planner may move M3 unchanged to row R2-2c if the sprint is over budget) | M2 | third |

This row's sprint is M1 and M2, about a day of executor work. M3 is row R2-2c (its own sprint from this doc), and M1 and M2 ship without the course consequence. M1's `stay:correcting` refusal and the `correcting` commit refusal arrive with M3; M1 keeps `stay:mixed`.

## Risks and mitigations

- **A stay or correction changes older bytes.** Everything new is gated on minor 21 or `workFx`. AC6 diffs the whole golden set against `origin/main` before any re-record.
- **A large `dtau` at rest touches more than the clocks.** The Earth log, the news tiers and the digest all read `tau`/`t`. A stay or a drain tick adds at most 30 days, and never takes the effective `dtau` past the protocol's 1-year cap (`stay:dtau`, the drain's headroom rule, G2). The new golden captures the Earth-log lines a week's stay and a multi-tick drain bring, and the reviewer reads them.
- **Cost of the crew loop.** A 30-day stay or drain tick is 30 `autoStep` calls in one tick. crew_core's skip measured about 11 s for a busy 10-year skip on the Studio (CLAUDE.md), so 30 days should cost far less. A 730-day correction is 25 such ticks. `make crew-perf` stays the ceiling check.
- **The readouts only fall until W3.** Both wired penalties are bounded, the top-speed floor is not wired, and G4 records when the floor arrives. W3 is the fix.
- **Integer heat hides the sealed drive's 0.8×.** This is stated, not hidden, and the test pins it. Finer heat is crew_core's resource scale, which belongs to the lab.
- **A correction feels like the game taking control.** It runs only at rest, pauses on every hold, and is announced by a `correction` event. Its size was shown at commit (once OQ2's display lands). The dev-build review (AC13) is where Mark judges the feel.

## Open questions for Mark

- **OQ1, when do the readouts start falling?** The module counts decay from the voyage's first day, so a pass done late is worth less, and every readout is 0 by crew day 750 whatever the crew did early. *Recommendation:* count each system's decay from its last finished pass (or from departure), which matches crew-work.md's "they fall slowly with time". *Default if unanswered:* keep the module's rule, wire only the two bounded consequences, and let G4 record the floor date for W3.
- **OQ2, the course penalty before the nav station shows it.** The sim will send `correction_days` on the plan and the commit, but the commit card does not show it yet, so the cost is not fully informed (gate 7). *Recommendation:* wire it now. The Crew console already says "Course: drifting" and its tooltip says plotting removes correction days. A one-line display on the commit card follows as an attended row. *Default:* wire it with `workFx`, and leave the commit card unchanged until Mark asks.

## Deliverables

- `sim/protocol.ail`, `sim/core.ail` (and `sim/crew_events.ail` for the heat), `sim/crew_work_effects.ail` (`restDays` export), `sim/stay_test.ail`, additions to `sim/crew_work_effects_test.ail`; `mk/ai.mk` targets `stay-test` and `work-effects-mirror-test`.
- `bridge/sim_bridge.gd` `SESSION_MINOR := 21`; `tests/test_work_effects_mirror.gd` and its `.uid`.
- `tests/replays/stay_at_stop.ndjson` and its two state goldens.
- A CHANGELOG entry; the W2 and W4 rows in crew-work.md pointing at this row's commands.
- A dev build for Mark (merge rule 4).

## Quorum log

| Round | Reviewer | Verdict | Objection |
|---|---|---|---|
| 1 | gemini-4-neon | reject | M2 injected the whole course correction (5% of the leg's ship days) into one arrival tick's `dtau` and gave it to ordinary `autoStep`. Above about 20 ship years that breaks the 1-year cap, and it either sleeps through holds (G1) or stalls the crew while the clocks jump. It also asked for a conflict surface (`earth_weeks`), a reworded Goal 2, more log rows, and the float-drift rule for 7×1 day against 1×7 days. |
| 1 | codex:gpt-6.2-astra | reject | The same surface: a 40-ship-year leg owes 730 days in one tick. It asked for pending days consumed in bounded steps through the crew stepping, and a 730-day case with a hold on day 3: 3 passed, 727 pending, the balance charged exactly once. |
| 1 | oc-glm-5-4, oc-kimi-k3-1-pro | absent | Unreachable. |

**Round 1: BLOCKED.** Both objections were on M2's single-tick correction. What changed in round 2:
- The course correction became its own milestone, M3, because M2 no longer fit about 250 LOC. M3 is a `correctionOwed` debt drained automatically at rest through the shared, hold-stopping day loop, at most 30 days a tick, with the effective `dtau` kept at or below 1.0. Clocks advance by days actually passed. Commits are refused `correcting` and stays `stay:correcting` while days are owed.
- Astra's case is AC14, with a mutation control, AC15.
- Added a "Conflict surface" section.
- Goal 2 now says the sim publishes the canonical `work` section and the mirror stays live until an attended UI row.
- Added the 7×1-day against 1×7-day rule: exact on integer days and crew state, 1e-9 years on `tau`/`t`, with the error bound.
- Added refusals `stay:dtau` and `stay:correcting` (AC2 now eight), guardrail G5, and new verification-log rows.
- Corrected the round-1 log row that counted `autoStep` matches as calls: it is 1 call plus the import.
- Nothing the reviewers did not object to changed.

| Round | Reviewer | Verdict | Objection |
|---|---|---|---|
| 2 | gemini-4-neon | reject | `tickBase` applies intents before integrating `dtau` on the post-intent world (`sim/core.ail:568-585`), so rest days from a stay or a drain in a tick that also commits (including the tick that finishes the drain), thrusts or enters GR would be passed through `fly`, a thrusting `step` or `grTick`. Fix (its second alternative, verbatim): "refuse ICommit with 'correcting' whenever correctionOwed > 0 before the tick's drain (changing 'A commit in the tick that finishes the drain is accepted' to 'accepted on the next tick'), refuse thrust/GR-entry while correctionOwed > 0 or a stay executes, and refuse stay_a_while if the tick contains commit, nonzero thrust, or GR-entry. Add a verification-log row for the full tickBase intent-vs-integration flow and an acceptance test in sim/stay_test.ail asserting that a final-drain-tick commit and a same-tick [stay_a_while, commit] never pass stay or drain days into fly, grTick, or thrust." |
| 2 | codex:gpt-6.2-astra | reject | M3's third bound `floor((1.0 − dtau) × 365.25)` pays 0 days at `dtau = 1.0` while the clocks advance a year, and 3 days at `0.99`, so G5's bound is false. Fix (verbatim): "Require an eligible correction tick to have headroom for `min(correctionOwed, 30)` days. If it lacks headroom, return an explicit retryable refusal before advancing clocks or consuming intents. Have the bridge resubmit the same intents with `dtau = 0` and record that input for replay. Add tests at `dtau = 1.0` and `0.99` that verify the refusal preserves state and the retry pays exactly the scheduled days unless a hold interrupts it. State G5's bound in accepted, uninterrupted paying ticks." |
| 2 | oc-glm-5-4, oc-kimi-k3-1-pro | absent | Unreachable (Ollama Cloud session quota, 429, measured by the controller's probe the same hour). |

**Round 2: BLOCKED; resolved by the narrow-refinement carve-out (mission-control Gate 2).** Neither objection disputes the design's direction; each carries a concrete reviewer-authored fix. The controller (not the designer) applied the two fixes verbatim in a bounded second revision: refusal `stay:mixed`; thrust and GR entry refused while a stay executes or days are owed; commit refused `correcting` whenever days are owed before the tick's drain; the headroom rule with the `correction_headroom` retry and the bridge's `dtau = 0` resubmission; G5 restated in accepted ticks; AC16 and AC17; a verification row for `tickBase`. Of Gemini's two alternatives the controller took the refusal one, which leaves `tickBase`'s single-`dtau` shape unchanged. No third quorum round was run.

## Verification log

Run in `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter158` at `bfdb3b95` on 2026-12-09. `runtime/bin/` does not exist in this clone (`ls runtime/bin/` gave "No such file or directory"). The probe used `ailang` on PATH (`/Users/voightkampff/go/bin/ailang`, `ailang --version` gave `AILANG v1.0.0-rc.5-31-g8d1b21319`), which is not exactly the pinned rc.5. Numbers taken from other docs are cited in the text, not listed here.

| Claim | Command | Observed |
|---|---|---|
| The console emits `stay_a_while` | `sed -n 450,470p ui/crew_console.gd` | line 463: `return [{"k": "stay_a_while", "mode": mode, "days": days}]` |
| The console's intents reach the sim bridge | `git grep -n 'crew_console.intents.connect' -- '*.gd'` | `demos/ship_consoles.gd:1402: crew_console.intents.connect(_crew_sim.queue)` |
| protocol.ail and core.ail have no `stay_a_while` (positive control: a handled intent) | `grep -c 'stay_a_while' sim/protocol.ail sim/core.ail; grep -c '"earth_weeks"' sim/protocol.ail` | `sim/core.ail:0`, `sim/protocol.ail:0`; control `3` |
| The sim rejects the stay line; a known crew intent in the same session is accepted (control) | `ailang run --quiet --package-dir sim --caps IO --entry main sim/ship.ail < /tmp/r22b/probe.ndjson` (hello 20, `new_game` sol with `"crew":"consent"`, tick 1 `stay_a_while` one_week, tick 1 `crew_orders` off, quit) | rc 0, 4 lines; hello `"minor":20`, `"relativity":"0.14.1"`; stay line: `"tick":0,"status":"bad_intent"`; control line: `"tick":1,"status":"ok"` |
| An unknown intent kind is `bad_intent` for the whole line | `sed -n 656,720p sim/protocol.ail`; `sed -n 786,790p sim/protocol.ail` | `intentOf` ends `else Err("bad_intent")`; input decodes with `all(decodeIntent, xs)` |
| The newest minor is 20 (`reachMinor`); minor 20 reports the current pin | `grep -n 'Minor\|relativityPin' sim/protocol.ail` | 219: `reachMinor() = evidenceMinor() + 1` (the chain from `surfaceMinor() = 13` makes 20); 82–85: "Minor 20 reports the current pin", `relativityPin() = "0.14.1"`; 86: `relativityPinIsm() = "0.12.0"` |
| The bridge asks minor 20 | `grep -n 'SESSION_MINOR *:\?=' bridge/sim_bridge.gd` | `88:const SESSION_MINOR := 20` |
| Only the module and its test import `crew_work_effects` (control: `crew_auto` has other importers) | `git grep -l 'crew_work_effects' -- 'sim/*.ail'`; `git grep -l 'crew_auto' -- 'sim/*.ail' \| head -5` | `sim/crew_work_effects.ail`, `sim/crew_work_effects_test.ail`; control: `sim/core.ail`, `sim/crew.ail`, `sim/crew_auto.ail`, `sim/crew_hold_test.ail`, `sim/crew_script.ail` |
| core.ail uses none of the consequence helpers (control: it calls `autoStep`) | `grep -n 'topSpeedAllowed\|grHeatMultiplier\|legCorrectionDays' sim/core.ail \| wc -l; grep -n 'autoStep' sim/core.ail` | `0`; control: 2 matching lines, the import at 31 and the one call at 753 (round 1 read the count `2` as calls; corrected in round 2) |
| `stay_requested` and `set_work_effects` have no live caller | `git grep -n 'stay_requested.connect\|\.set_work_effects(' -- '*.gd'` | one match: `tests/test_crew_work_and_archive_npc.gd:58` (the connect); no `.set_work_effects(` call |
| The GDScript mirror of the W4 maths | `sed -n 228,293p ui/crew_console.gd` | `work_system_of`, `compute_work_effects` counting `m["done"]["recipe"]`, `decay = elapsed / 15`, `"archive_integrity_gain": arc_n * 12` |
| Decay counts from `c.turn`; 15 days a point; baseline 50; +30 a pass; `until_done` capped at 30 | `sed -n 1,140p sim/crew_work_effects.ail` | `workEffectsFromCrew(c) = workEffectsFromCompleted(completedRecipesOf(c), c.turn)`; `decayDaysPerPoint() = 15`, `baselineReadout() = 50`, `workBoostPerPass() = 30`, `maxStayDays() = 30`; `topSpeedAllowed(drive) = drive >= 30` |
| The sim's Archive repair per pass is 12 | `grep -n 'func integrityRepairPerPass' sim/archive_health.ail` | `18:export pure func integrityRepairPerPass() -> int = 12` |
| A crew day is 1/365.25 year | `grep -n 'daysPerYear' sim/crew.ail` | `50:export pure func daysPerYear() -> float = 365.25` |
| GR heat events are −2 and +2 | `grep -n -i heat sim/crew_events.ail` | 49: `gr-in` `delta: 0 - 2`; 50: `gr-out` `delta: 2` |
| `shipYearsLeft` counts only on a committed leg | `grep -n 'func shipYearsLeft' -A1 sim/core.ail` | `941`: `Committed(c) => nonNeg(c.plan.trip.tauTotal - c.el), _ => 0.0` |
| Crew is brought aboard with a minor-gated draw flag (the `workFx` precedent) | `sed -n 826,870p sim/core.ail` | `withCrewNamed(w, captaincy, fit)`: "without it, the older draw, so streams below 2.11 keep their bytes" |
| No recorded replay asks minor 21; the newest asks 18 | `for f in $(git ls-files 'tests/replays/*.ndjson' 'tests/replays/scene/*.ndjson' \| grep -v state); do grep -o '"want":{"major":2,"minor":[0-9]*}' $f \| head -1; done` | 12 logs: minors 1, 1, 0, 0, 18 (`earth_log_voyage`), 1, 2, 2, 2, 1, 0, 15 (`scene/m4_scene_session`) |
| Crew recordings checked by `crew-parity` | `sed -n 244,256p Makefile` | six cases `consent orders shipevent argument console_v2 crossing_hold`, compared with `cmp` to `tests/crew/$n.ndjson` |
| The W2/W4 gate exists and is in `test` and `ci-fast` | `sed -n 662,672p mk/ai.mk` | `crew-work-effects-test:` …; `test: crew-work-effects-test`; `ci-fast: crew-work-effects-test` |
| The existing module test already covers the stay modes | `grep -n 'stay\|until_done' sim/crew_work_effects_test.ail \| head` | tests at lines 36, 54, 68 (`staySpanDays`, one_day/one_week clocks, until_done) |
| `earth_weeks` is a read-only log query, not a clock | `grep -n 'earth_weeks' sim/protocol.ail sim/core.ail` | protocol.ail:266 "the answer to a tick's `earth_weeks` query (the last one, if several), from the log"; :273 encodes it into the reply tail from `after.elog`; :349 `encodeIntent`; :716 decodes `IEarthWeeks({from, to})`; core.ail:113 "(protocol 2.18): `earth_weeks`, a read-only query for a stack's weeks" |
| The weeks answer uses the last query and the after-world | `grep -n 'withWeeks\|lastWeeks' sim/protocol.ail \| head -4` | 268–269 `lastWeeks` keeps the last `IEarthWeeks`; 270 `withWeeks(s, xs, after, x)` |
| The 1-year `dtau` cap is on the input line | `grep -n 'dtau' sim/protocol.ail \| grep '1\.0'` | 788: `check(dtau >= 0.0 && dtau <= 1.0, dtau, "bad_step")`; 1148: `else if !(dtau >= 0.0 && dtau <= 1.0) then Some(malformed(s, "bad_step"))` |
| `tickBase` states only `dtau >= 0`; at rest it steps the ship by the tick's `dtau` | `sed -n 561,583p sim/core.ail` | 564 `pure func tickBase(w: World, input: TickInput) -> Ticked`; 565 `requires { input.dtau >= 0.0 }`; 572–573 `Committed(c) => … fly(…, input.dtau)`; 578–579 `_ => if a.gr.active then grTick(w, a, input.dtau) else { let moved = step(a.ship, a.thrust, input.dtau);` |
| `tick`'s signature and order: crew intents, then `tickBase`, then the single `autoStep` | `grep -n 'export pure func tick(' sim/core.ail`; `sed -n 725,760p sim/core.ail` | 725 `export pure func tick(w: World, input: TickInput) -> Ticked`; 731–732 `crewControl`, `crewIntents`; 737 `let r0 = tickBase(w1, input);`; 753 `let a = autoStep(cr, o.seed, o.rng, input.dtau, nearStar);` |
| The stay module has its own per-day `autoStep` (control for "one call site in core") | `grep -n 'autoStep' sim/crew_work_effects.ail` | 29 import; 258 `let step = autoStep(c, seed, rng, oneCrewDayYears(), nearStar);` inside `stayLoop` |
| A stand-down hold banks the tick's `dtau` in `dayRem` and runs no days | `sed -n 88,100p sim/crew_auto.ail` | 94 "V8: while a stand-down waits for the captain, crew days wait too (carried in dayRem)"; 95 `if any(\h. h.rule == "stand_down", c.holds) then plain(plainDays({ c \| dayRem: c.dayRem + dtau }, rng, 0)) else autoStepOpen(…)` |
| `serve` and the crew-minor guard where the stay guard goes | `grep -n 'pure func hasCrewIntent\|hasCrewIntent(i.intents)\|pure func serve' sim/protocol.ail` | 982 `pure func hasCrewIntent(xs: [Intent]) -> bool`; 1162 `export pure func serve(s: Session, line: string) -> Served`; 1222 `else if s.minor < crewMinor() && hasCrewIntent(i.intents) then malformed(s, "bad_intent")` |
| The per-intent tables pass `ICrew` through; commit refusals live beside them | `grep -n 'ICrew(_) =>' sim/core.ail; grep -n 'ICommit(_) => refuseIntent' sim/core.ail`; `sed -n 244,249p sim/core.ail` | `269: ICrew(_) => a,`, `461: ICrew(_) => a,`; `253: … "committed"`, `424: … "in_gr"`; 247–248 "One arm per Intent constructor and no wildcard" |
| Module signatures the design calls | `grep -n 'export pure func stayAWhile\|export pure func legCorrectionDays\|export pure func grHeatMultiplier\|export pure func encodeWorkEffects\|^pure func stayLoop' sim/crew_work_effects.ail` | 117 `legCorrectionDays(course: int, baseLegDays: float) -> float`; 129 `grHeatMultiplier(drive: int) -> float`; 182 `encodeWorkEffects(e: WorkEffects) -> string`; 253 `stayLoop(c, seed, rng, mode, nearStar, left: int, passed: int) -> (CrewState, Rng, int, bool, Option[string])` (private; M3 exports a fixed-count wrapper); 275 `stayAWhile(c: CrewState, seed: int, rng: Rng, mode: string, nearStar: bool) -> StayResult` |
| A crew-hold test pattern exists for AC14's fixture | `grep -n 'resumeI' sim/crew_hold_test.ail \| head -1; grep -c 'Hold\|hold' sim/crew_hold_test.ail` | 51 `pure func resumeI(id: string) -> Intent = ICrew({ kind: "crew_resume", … })`; 35 matching lines |
| `tickBase` applies the tick's intents first, then integrates `dtau` on the post-intent world (controller, quorum round 2) | `sed -n 564,585p sim/core.ail` | 568: `let applied = applyIntents(w.diag, w.params, {ship: w.ship, thrust: 0.0, journey: w.journey, ...}, input.intents)`; 572–574: `Committed(c) => ... fly(w.params, ..., input.dtau)`; 579: `_ => if a.gr.active then grTick(w, a, input.dtau) else {`; 580: `let moved = step(a.ship, a.thrust, input.dtau)`. Control: the at-rest branch is the only one with `a.thrust` from intents, read on the same lines |
