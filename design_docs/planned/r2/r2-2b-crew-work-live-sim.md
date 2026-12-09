# R2-2b: "Stay a while" and the work readouts in the live sim

**Status:** Planned (queue row R2-2b, iteration 158).
**Release:** R2, milestone R2-CREW-WORK (W2 and part of W4).
**Priority:** P1 for R2. The Crew console shows a "Stay a while" button that the sim rejects.

**Implements:**
- [crew-work.md](crew-work.md) §W2 ("Crew time at a stop", OQ1 (a)) and §W4 ("Consequences: the ship reads the work", OQ3 starting values), approved by Mark on 2026-10-27.
- Design repo: [crew-psychology.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/crew-psychology.md) (work wears on the people doing it), [bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) (heat is one of the eight resources), [inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §1 (the crew's state shapes how the ship meets the outside).
- Physics spec: none. Nothing here is SR or GR maths (see "Physics" below).

**Depends on:** Wave 4's pure module `sim/crew_work_effects.ail` (landed), R2-2's gates (`make crew-work-effects-test` in `test` and `ci-fast`), protocol 2.20 (`reachMinor`).
**Not in this row:** W3 (renewable work from the crew lab and a crew_core release), W5, A1 Archive-aboard parity, A2/A3 live Archive state, A4 voice.
**Estimated LOC:** about 450 (M1 about 220, M2 about 230), each milestone under 250.

## Game vision alignment

Scored by hand against the six pillars, as crew-work.md was; the executor rescores with `game-vision-designer` before the sprint plan.

| Pillar | Score | Rationale |
|---|---|---|
| Choices Are Final | +2 | A stay spends days that never come back, on the ship and at home. A badly plotted leg costs its correction days at the port. |
| The Game Doesn't Judge | +1 | The costs are days and heat, never a grade. |
| Time Has Emotional Weight | +2 | A week at a star is a week at home: the Earth feed ages while the crew finish their work. |
| The Ship Is Home | +2 | The crew's finished work shows up in the ship's course and drive. |
| Grounded Strangeness | +1 | Each consequence is a ship system (course accuracy, radiator heat). |
| We Are Not Built For This | +1 | Holds stop a stay. The crew cannot be slept through. |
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
- The sim, not the UI, owns the W4 readouts. It sends them in a `work` section, journals them through the crew state that already exists, and replays them.
- Two consequences act, at Mark's OQ3 values: a poorly plotted leg costs correction days at the port (up to +5% of the leg's ship days), and a strained drive makes GR heat events cost more heat (up to 1.5×).
- Older protocol minors and every recorded golden stay byte-identical.

**Non-goals:**
- New UI, or any change to the console's look. The only GDScript changes are the bridge's minor (one line) and a headless parity test.
- Renewable work (W3) and auto-run offering it (W5).
- The top-speed floor (`topSpeedAllowed`), recorded messages bringing Earth replies (`messagesQueued` plus Earth's beam), the link-window margin, and the Archive integrity repair (A2/A3). Why each waits is under "Deferred" below.

## Design

### Who decides what

The captain confirms a stay with a mode (`one_day`, `one_week`, `until_done`). The sim computes the span with `staySpanDays`. The `days` field that the console already sends is echoed but not trusted. Time passes only inside the tick that carries the confirmed intent. No timer and no wall clock is involved. A stay is a recorded input like any other intent, so replays reproduce it.

### M1. "Stay a while" live in the sim (about 220 LOC)

**Protocol 2.21 (`workMinor() = reachMinor() + 1`).**
- `helloFor` and `sessionMinor` gain a 21 branch. Minor 21 reports the current relativity pin. Minor 20 freezes the pin it has today ("0.14.1", a new `relativityPinReach`), following `relativityPinIsm`. `make hello-pin` moves its probe to minor 21.
- Intent `stay_a_while`: `{"k":"stay_a_while","mode":m}` with an optional natural `days`. An unknown mode is `bad_intent`. Below 21 the line stays `bad_intent`, so nothing changes for any older session (the guard sits beside `hasCrewIntent` in `serve`).
- `Intent` gains `IStay({mode: string, days: Option[int]})`. `encodeIntent` writes it back for the recorded stream.

**Core (`sim/core.ail`, pure, strict).** The stay runs in `tick` after the captain's crew intents and before `tickBase`:
- **Refusals** (one `Refusal` each, the tick still advances): `crew:no_crew`; `stay:moving` (the journey is `Committed`, or the ship is not at rest); `stay:gr` (GR mode active); `stay:held` (a crew hold is open); `stay:idle` (`until_done` with nobody working, a 0-day span); `stay:twice` (a second stay in the same tick).
- **Accepted:** `stayAWhile(crew, seed, rng, mode, nearStar = true)` steps the crew one day at a time through `autoStep` and stops on any hold. The tick then runs `tickBase` with `dtau = input.dtau + daysPassed / daysPerYear()`. At rest that advances ship proper time and galaxy time together, so the Earth link, the Earth log and the Archive's memory health (all keyed to `tau`/`t`) see the days. The crew's ordinary `autoStep` for this tick still gets only `input.dtau`, so no day is counted twice.
- **Event `stay`** (minor 21 and up): `mode`, `requested_days`, `days` (passed), `ship_days`, `earth_days`, `halted_by_hold`, `hold` (id or ""), `completed` (the recipes finished during the stay). A hold raised during the stay also emits the usual `crew_hold` event.

**Bridge.** `SimBridge.SESSION_MINOR` goes from 20 to 21. That one line changes what the player sees: the button starts working. `make session-minor-guard` and its controls cover it.

**Determinism.** The crew stream draws inside `autoStep` exactly as on any day. Same seed and same stays give the same bytes. `oneCrewDayYears` carries a 1e-7 year epsilon into the crew's `dayRem`. M1's test pins that seven one-day stays and one one-week stay leave the same `crew.turn` and ship `tau`.

### M2. Readouts in the world, and two consequences (about 230 LOC)

**The readouts are derived, not stored.** `workEffectsFromCrew` is a pure function of the crew's completed tasks (crew_core's journal) and `crew.turn`. "Journalled" therefore needs no new world field: the readouts are as recorded and replayable as the crew. The sim sends them as a `work` section (minor 21 and up, crew aboard, in full states and whenever it changes, like `crew`): `encodeWorkEffects` plus `gr_heat_multiplier` and `leg_correction_pct`, the two fields the console's mirror already computes.

**The consequences switch on per world.** `World` gains `workFx: bool`, true only when the new game asks minor 21 or more and brings the crew aboard. This follows `withCrewNamed`'s `fit` flag, which keeps streams below 2.11 on the older name draw. Every recorded session and crew recording has the flag off and keeps its bytes.

- **Course → correction days at the port.** At commit, the sim records `correctionDays = legCorrectionDays(course, legShipDays)`, rounded down to whole crew days. `legShipDays` is the plan's `tauTotal × 365.25`; the relativity trip is left untouched. The plan view (minor 21) and the `commit` event carry `correction_days`. On the first tick after arrival, while the journey is `Arrived` and the ship is at rest, those days are spent at the port: the tick's `dtau` grows by `correctionDays / 365.25`, and the crew get the days through their ordinary `autoStep`, holds included. Ship and Earth clocks both pay, as OQ3's "about 5% extra ship days" says. A `correction` event names the days. A course of 80 or more costs nothing, the baseline (50) costs 1.9% of the leg, and an unplotted course costs 5%.
- **Drive → GR heat.** `sim/crew_events.ail` raises `gr-in` (heat −2) and `gr-out` (heat +2). With `workFx` on, the `gr-in` cost becomes `−round(2 × grHeatMultiplier(drive))`. Mark's +50% shows as −3 at a strained drive. At this integer scale a sealed drive's 0.8× rounds back to −2, so the sealed drive's headroom shows no effect yet; the test pins it and the report says so. `gr-out` is unchanged.

**Partly exercisable until W3.** Today each member has one departure job, so each system gets at most one pass on the departure roster. Course and drive can be raised once and then only fall (Problem 4). M2's tests therefore drive the consequences from fixture crews with set completed recipes and set `turn`, as `crew_work_effects_test.ail` already does. They do not use a played voyage. The live game will show the readouts falling over a long voyage until W3 brings recurring work.

**Deferred, and why:**
- `topSpeedAllowed` (drive below 30 refuses top speed): with no renewable work this turns false by about crew day 300 on every voyage, a soft-lock-shaped penalty under gate 7. It waits for W3.
- Recorded messages bring one Earth reply per leg: this needs Earth's beam (`sim/earth_link.ail`) and the news channel, and the medic's recurring "record messages" job is W3. Its own row.
- The link-window margin and the Archive integrity repair belong to A2/A3's live Archive state (not in this row).

**Mirror parity (headless, no UI change).** A new `tests/test_work_effects_mirror.gd` runs under `godot --headless --script`. It feeds the same crew sections to `CrewConsole.compute_work_effects` and to the sim, through a minor-21 session in `SimBridge` with fixture stays, and compares every shared key. Known differences the test must settle, either by naming them as expected or by failing:
- The mirror counts each member's last finished job (`done`); the sim counts every completed task. These agree while each member has one job, which is true until W3.
- The mirror's 12-point Archive gain is a literal; the sim's is `integrityRepairPerPass()` (12 today).

The console keeps drawing from its mirror. Feeding it the sim's `work` section (`set_work_effects`) is a later attended change.

### Physics

None of these formulas is relativity. `legCorrectionDays` and `grHeatMultiplier` are gameplay tuning on top of crew_core's resource counts, so they stay in `sim/crew_work_effects.ail` and do not go into `sunholo/relativity`. The correction is a declared departure: real navigation errors are not a flat percentage of proper time. The pure option is "corrections cost 0 days". A `workFx = false` world plays exactly that, and every session below 2.21 does too. The trip's closed form, γ and 1−β are untouched, and no golden render changes.

### Gameplay mechanics (CLAUDE.md gate 7)

- **Informed.** Before the second press, the console shows the span on each button ("One day", "One week", "Until current work finishes", disabled when nobody is working) and the note "Ship and home clocks advance together at rest". Each member's card already shows "day two of three". After the stay, the sim's `stay` event reports the exact ship and Earth days and what finished. Gap: the commit card does not yet show `correction_days`. The sim sends the field at 2.21, but displaying it is UI work. That is OQ2.
- **Incommensurable.** A stay trades crew work finished (readouts, the crew's own tiredness and stress through crew_core) against Earth time (the home feed ages, and every week stayed is a week Earth's replies are later) and voyage time (the crew grow older at rest).
- **Not dominant.** Staying is wrong when nobody is working: the sim refuses `until_done` (`stay:idle`), and a day or a week then buys nothing while every readout keeps decaying (one point per 15 days). It is wrong when the next leg is long and well plotted: correction days are 0 at a course of 80 or more, so finishing the pilot's work no longer pays. It is wrong when a hold is coming: the stay stops on the hold, and only the days up to it are spent. It is right when one more day finishes a pass that saves 5% of a decades-long leg.
- **Pathology guardrails (headless, pure AILANG, new tests in `sim/crew_work_effects_test.ail` and a new `sim/stay_test.ail`):**
  - G1 no sleeping through a hold: a crew with a hold due on day 3 of a one-week stay stops with `days == 3` and `halted_by_hold`. A stay with a hold already open is refused, and no clock moves.
  - G2 bounded: 200 back-to-back one-week stays keep every readout in 0..100. `until_done` never asks for more than 30 days and ends (0 when nobody works).
  - G3 no free lunch: a stay with nobody working never raises any readout.
  - G4 the floor date: with no renewable work, the test records the crew day on which each readout reaches 0 (750 at the baseline). It asserts that the two wired consequences are bounded there (+5% days, heat −3) and that `topSpeedAllowed` is not called from `sim/core.ail`. It records a known W3 dependency and auto-tunes nothing.

### Protocol and goldens

- **Unchanged, byte for byte:** every file under `tests/replays` and `tests/fixtures`, and `tests/crew/*.ndjson`. No recorded session asks for minor 21 (the newest asks 18), and no crew recording turns `workFx` on. Proof: `git diff --exit-code origin/main -- tests/replays tests/fixtures tests/crew` (rc 0), with `make replay`, `make replay-compat` and `make crew-parity` green.
- **New:** `tests/replays/stay_at_stop.ndjson` with its arm64 and x86_64 state goldens. It is a minor-21 Sol session with the crew aboard: an offer and an ordered start, a one-week stay, an `until_done` stay, a refused stay under a hold, then a commit carrying `correction_days` and the arrival's correction tick. It is recorded with `make replay-record LOG=tests/replays/stay_at_stop.ndjson`. The PR explains the bytes: a new file, no old bytes changed.

### The UI boundary

Every gate in this row is headless. The player-visible change is one thing: at a stop, a confirmed stay now passes the days it names, work finishes, and the card states, readouts and Earth feed move. The sim also starts sending the `work` section and `correction_days`, but the console does not read them yet. Under CLAUDE.md merge rule 4 the PR merges only after Mark's OK on a dev build (`make publish-dev`, installed with `tools/install_review_build.sh --dev`), combined with current `main` as the one-dev-build rule asks.

## Acceptance criteria

| # | Check | Command |
|---|---|---|
| AC1 | The stay works at minor 21: one week passes 7 crew days, 7 ship days and 7 Earth days; ship `tau` and `t` advance by 7/365.25 years | `make stay-test` (new: `ailang test sim/stay_test.ail`, plus strict VM == interpreter on its `stayVm` entry) |
| AC2 | Below minor 21 the line is `bad_intent`, as today; at 21 the six refusals (`crew:no_crew`, `stay:moving`, `stay:gr`, `stay:held`, `stay:idle`, `stay:twice`) each fire | `make stay-test` |
| AC3 | G1–G4 pathology guardrails pass | `make crew-work-effects-test` and `make stay-test` |
| AC4 | The core stays pure: strict VM | `make strict` |
| AC5 | VM and interpreter stay identical | `make parity` and `make replay SESSION=tests/replays/stay_at_stop.ndjson` |
| AC6 | Every older golden is byte-identical | `git diff --exit-code origin/main -- tests/replays tests/fixtures tests/crew` rc 0, then `make replay`, `make replay-compat`, `make crew-parity` |
| AC7 | Hello: 21 reports the current pin, 20 keeps "0.14.1" | `make hello-pin` |
| AC8 | The bridge asks for 21, and the guards accept it | `make session-minor-guard session-minor-guard-controls similar-test` |
| AC9 | `work` section and consequences: a course of 0 gives `correction_days` equal to 5% of a fixture leg's ship days, 80 gives 0; a drive of 0 makes `gr-in` cost 3 heat, 50 makes it cost 2 | `make stay-test` |
| AC10 | The console's GDScript mirror agrees with the sim's `work` section on every shared key | `make work-effects-mirror-test` (new, headless Godot) |
| AC11 | Mutation control: change `r.daysPassed` to `r.daysPassed + 1` in the stay's `dtau`, and AC1 fails; restore it and check with `cmp` | `make stay-test` (rc ≠ 0, then 0) |
| AC12 | The fast tier stays green | `make ci-fast` (GitHub) with `stay-test` added to `ci-fast` and `test` |
| AC13 | Mark's dev-build OK on the live button | attended: `make publish-dev`; Mark replies on the PR |

## Sub-milestones and estimates

| | What | LOC | Depends on | Order |
|---|---|---|---|---|
| M1 | 2.21; `stay_a_while` decode and guard; `IStay` in core with refusals; `stay` event; hello freeze; bridge minor; `stay_test.ail`, G1–G3; new replay golden | about 220 | none | first |
| M2 | `work` section; `workFx` flag; correction days at commit and at the port; GR heat multiplier; G4; mirror parity test; re-record the new golden's tail | about 230 | M1 | second |

One sprint, about 1.5 days of executor work.

## Risks and mitigations

- **A stay or correction changes older bytes.** Everything new is gated on minor 21 or `workFx`. AC6 diffs the whole golden set against `origin/main` before any re-record.
- **A large `dtau` at rest touches more than the clocks.** The Earth log, the news tiers and the digest all read `tau`/`t`. A 30-day `dtau` is still under the protocol's 1-year cap. The new golden captures the Earth-log lines a week's stay brings, and the reviewer reads them.
- **Cost of the crew loop.** A 30-day `until_done` is 30 `autoStep` calls in one tick. crew_core's skip measured about 11 s for a busy 10-year skip on the Studio (CLAUDE.md), so 30 days should cost far less. `make crew-perf` stays the ceiling check.
- **The readouts only fall until W3.** Both wired penalties are bounded, the top-speed floor is not wired, and G4 records when the floor arrives. W3 is the fix.
- **Integer heat hides the sealed drive's 0.8×.** This is stated, not hidden, and the test pins it. Finer heat is crew_core's resource scale, which belongs to the lab.

## Open questions for Mark

- **OQ1, when do the readouts start falling?** The module counts decay from the voyage's first day, so a pass done late is worth less, and every readout is 0 by crew day 750 whatever the crew did early. *Recommendation:* count each system's decay from its last finished pass (or from departure), which matches crew-work.md's "they fall slowly with time". *Default if unanswered:* keep the module's rule, wire only the two bounded consequences, and let G4 record the floor date for W3.
- **OQ2, the course penalty before the nav station shows it.** The sim will send `correction_days` on the plan and the commit, but the commit card does not show it yet, so the cost is not fully informed (gate 7). *Recommendation:* wire it now. The Crew console already says "Course: drifting" and its tooltip says plotting removes correction days. A one-line display on the commit card follows as an attended row. *Default:* wire it with `workFx`, and leave the commit card unchanged until Mark asks.

## Deliverables

- `sim/protocol.ail`, `sim/core.ail` (and `sim/crew_events.ail` for the heat), `sim/stay_test.ail`, additions to `sim/crew_work_effects_test.ail`; `mk/ai.mk` targets `stay-test` and `work-effects-mirror-test`.
- `bridge/sim_bridge.gd` `SESSION_MINOR := 21`; `tests/test_work_effects_mirror.gd` and its `.uid`.
- `tests/replays/stay_at_stop.ndjson` and its two state goldens.
- A CHANGELOG entry; the W2 and W4 rows in crew-work.md pointing at this row's commands.
- A dev build for Mark (merge rule 4).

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
| core.ail uses none of the consequence helpers (control: it calls `autoStep`) | `grep -n 'topSpeedAllowed\|grHeatMultiplier\|legCorrectionDays' sim/core.ail \| wc -l; grep -n 'autoStep' sim/core.ail \| wc -l` | `0`; control `2` |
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
