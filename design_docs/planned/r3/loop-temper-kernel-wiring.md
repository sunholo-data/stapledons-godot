# R3-LOOP-TEMPER-KERNEL-WIRING: who beacons and who falls silent follows from each world's mind (LL-20 AM3)

**Status:** Planned (design only; nothing built). Revised after quorum round 1; changes are marked **[Q214]**. For charter row **LL-20, slice AM3**.
**Release:** R3, loop lab (D-185: rules go into the `sim/loop/` kernel first). Branch `mission/stapledon-iter214-ll20-am3` from `origin/play/loop-lab` `06358b04`; the PR targets `play/loop-lab`.
**Priority:** P1. AM4 and AM5 wait on it, and AM1/AM2 (built) change nothing in the game until it lands.
**Implements:** [loop-alien-temperament.md](loop-alien-temperament.md) (the parent) §1.3, §3.2, §3.3, §3.5, §6.1 (first half), §8.2 and its AM3 row. Direction approved by Mark (D-220, D-221, D-222) and not reopened here. Physics: design repo `physics/observation.md` §7.1–§7.3 (the radar, TV and beacon classes), unchanged.
**Depends on:** AM1 `sim/loop/mind.ail`, AM2 `sim/loop/mind_truth.ail` (the parent calls it `temper.ail`), LL-18 (far beacon layer), all merged. AILANG v1.0.0. No package release.
**Replaces in the parent:** `Setup.mindRules`, the `"minds"` header key and "old runs replay byte-identically" (parent §8.1, AC-T4) are void under **D-224**. There is one rule. The old functions go, the kernel version rises, and old runs are refused.
**Estimated LOC:** about 460 changed or added, in four milestones of 180, 50, 160 and 70. **[Q214]** The society fold adds about 50.

## Game vision alignment

Scored with the `game-vision-designer` rubric (feature-validation mode, the parent's pillar list). **ALIGNED**, net +5, no pillar negative: go.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | 0 | 0 | No new choice. |
| The Game Doesn't Judge | + | +1 | Calling out, leaking and hiding each follow from a mind's own reasons. None is marked as right. |
| Time Has Emotional Weight | ++ | +2 | A hush has a date. A signal heard in one light can be gone in later light. |
| The Ship Is Home | 0 | 0 | No ship mechanism. |
| Grounded Strangeness | ++ | +2 | A beacon now says something true about its builders: trusting, curious, patient. Before, it was a coin flip. |
| We Are Not Built For This | 0 | 0 | The crew's readings of silence are AM7 and AM9. |
| **Net** | | **+5** | **Go.** |

**Decision quality (CLAUDE.md gate 7).** AM3 adds no option and no number to a card, so it creates no dominant choice. *Informed (D-21):* the cards keep showing distance, light age and S/N from real records. *Situational:* where to listen and fly now depends on a galaxy that may be bright or dark, which the player can only infer. *Incommensurable:* the existing trade (ship years listening against Earth years against mass) is unchanged. *No tuning:* the 10 % share stays pinned at zero darkness by the parent's constant, and no count here is a target. *Playtesting:* the guardrails (parent §7.3) and persona sweep belong to AM4 and AM8. *Diegetic AI:* untouched.

## Problem

| Fact on `06358b04` | Where |
|---|---|
| A beacon is a keyed coin flip: `beaconUniform(t) < beaconPrevalence()`, with 0.1 | `sim/evidence.ail:558`, `:562`, `:563`; read at `:582` |
| A beacon is on for the builders' whole technological life, from year 0 | `sim/evidence.ail:583` |
| Every technological world leaks at full strength for its whole life | `sim/evidence.ail:181` (`tv: s==Technological`), `:469` on |
| The minds are drawn and tested, but nothing the ship hears reads them. `mind_truth` is imported only by `harm.ail`, `temper_exposure.ail`, tests and `loop_harm.ail` | V2 |

So a world drawn as wary and patient may beacon, and a trusting one may not. AM7's readings would then teach the player a relation that the truth does not have.

## Goals and non-goals

**Goals.** (1) A beacon is heard only from a world whose mind builds one, from the year it is built. (2) A hushed world's leakage drops to its residual at its hush age. (3) Darkness offsets every mind in the universe. **[Q214]** (4) When a hushed world's residual leakage is not detected, it and its silent twin give byte-identical radio records under the same observing conditions and keyed draws. A detected residual is an honest measurement and may tell them apart. (5) One rule, no flag.

**Out of scope, and what AM3 leaves for it**

| Slice | What it gets from AM3 |
|---|---|
| AM4, measurement table | `Truth.darknessDeltaPpm`, which a tool can set to `darkForestDarknessPpm()`; `truth.signalsAt` to count beacons and hushes |
| AM5, selection alignment and pin | The truth whose shares its knots must match. `selectAcceptance` is untouched (`truth.ail:102`) |
| AM7, readings | Records that already contain the hushes and beacons it explains |
| AM8, responses | A hush caused by exposure. AM3's hush depends on age only. AM8 changes what `signalsAt` answers, not the seam |
| The chronicle's reveal (AM-A4) | `Truth.darknessDeltaPpm`. AM3 shows it nowhere, not even at the end |
| Any screen | Nothing changes |

**What the unaligned selection costs until AM5. [Q214]** A universe is still accepted on old shares: 30–40 % of long-lived worlds beacon, and every leaker leaks for life. The parent computed that acceptance should be 0.023094 (one in 43.3) where the pin says 0.027619 (one in 36.2) (parent §6.1).

The end screen's "living civilisations a ship could detect" is the same closed form, not a count of worlds. `revealAtEnd` prints `u.stats.found`, which is habitable worlds × lineage chance × (lifetime ÷ window) × the reach share at that lifetime (`sunholo/worlds` 0.6.0 `selection.ail:330`). It never looks at a world's mind. **Hushed worlds are therefore counted as detectable, at the full radar share**, as leakers are.

So the overcount has both causes, and the beacon share is by far the larger. At zero darkness, against the parent's aligned shares (V14):

| Lifetime | Reach share now | Aligned | Printed count too high by | Beacons alone | Hushes alone |
|---|---:|---:|---:|---:|---:|
| 10,000 years | 0.441 | 0.268 | 1.65 × | 1.57 × | 1.02 × |
| 100,000 years | 0.643 | 0.458 | 1.41 × | 1.38 × | 1.01 × |

Seed 7's universe (lifetime 61,751 years) prints 9.1. The number was already too high before AM3, because the truth had 10 % beacons then too. AM3 adds only the hush part and the darkness spread. No record is wrong. AM5 should follow directly.

## Design

### 1. The seam: `evidence.ail` asks, the truth answers

`evidence.ail` gains one type and takes one function. It imports nothing from `sim/loop/`.

```
export type RadioTruth = {leak:float, beacon:bool}      -- leak: share of full EIRP, 0..1
sig: (Target, float) -> RadioTruth                      -- the float is the EMISSION year
```

`sig` is the first parameter of `observeTargetAtRest`, `observeAtRest`, `lensRadio`, `beaconAimed`, `beaconTarget` and `beaconsAtRest`. `radioAtRest` takes the plain number `leak`. `truth.ail` supplies the function:

```
export pure func signalsAt(tr: Truth) -> (Target, float) -> RadioTruth
```

It returns `{0.0, false}` for a world with no mind or outside `[techT, endT)`. Otherwise it reads `worldMindTruthOf(tr.universe.seed, t.world, tr.darknessDeltaPpm)`, then `worldLeakFactorAtAge` and `worldBeaconActiveAtAge` (`mind_truth.ail:76`, `:98`, `:102`).

**Why a function.** The answer depends on the emission year, which differs per world and per look and is computed inside `evidence.ail` (`seenAt`). A field on `Target` would have to be recomputed at every look. It would also touch every builder of targets, including those the Godot game uses (`targetOf`, `cells.ail:321`). The function is called only for a world already found technological, so it costs nothing elsewhere.

**Every path that can hear radio**

| Path | Reaches radio through | Covered how |
|---|---|---|
| A look at rest: opening, arrival, survey, wait | `step.lookAround` (`step.ail:337`) → `truth.scanAtRest` (`truth.ail:722`) → `observeAtRest`, twice (`:739`, `:740`) | `signalsAt(tr)` passed to both |
| The beacon pass at rest, near builders and the far layer | `scanAtRest` → `beaconsAtRest` (`truth.ail:744`) | `signalsAt(tr)` passed; one builder list, so both layers |
| The dish through a dark lens | `step.ail:981`, `:1064` → `truth.lensScan` (`:778`) → `lensRadio` (`:784`) → `observeTargetAtRest` | `signalsAt(tr)` passed |
| A lens look's spectrum | `lensLook` (`evidence.ail:352`) | Not affected: it reads oxygen, red edge, CF4, CFC-11 and lights, no radio. Heat and gases are not hushed (parent §3.3) |
| The hole's blind sweep | `lensSweepWith` (`truth.ail:839`) → `lensLook` | Not affected, same reason |
| In flight | `observeAtCruise` → `cruiseTarget` (`evidence.ail:681`) records `QPlanet` only | Not affected: no radio at cruise. The loop's flight does not call it |
| Arrival report and world look | `look.ail:77`, `arrivalReport` → `emissionAt` | Not affected: they read state and air, never `tv` or `radar` |
| The hunt for lone holes | `hunt.ail`, `watchPassages` | Not affected: astrometry, no radio |
| Society's messages | `society.ail`, `act_evidence.ail` | No `evidence.ail` radio: their own channel. **[Q214]** Their minds are folded in (§3.1) |
| `truth.scan` (`truth.ail:460`) → `observeAtStop` | The old campaign radio at full strength | **Deleted.** Nothing calls it (V3); only two import lists name it. Left in place it would be a way to hear a hushed world |
| The Godot game | `finder.ail:441`, `:632`, `strategy_runner.ail`, `lab_voyage.ail` → `observeAtStop` → `radioRecords` (`evidence.ail:270`) | Deliberately not changed: frozen campaign drivers (D-185). `emissionAt`, `observeTarget` and `observeAtStop` keep their signatures and results |

`hasBeacon`, `beaconUniform` and `beaconPrevalence` are deleted.

### 2. Time: age when the light left

- **Onset** is `Mind.techT`. The history has one start for the technological era, and `stateAt` calls a world Technological for `techT <= t < endT` (`sunholo/worlds` 0.6.0 `history.ail:53`). The parent's "years after radio onset" is measured from it. A separate radio date would be a new history parameter and is not proposed.
- **Emission year** is `tEm = seenAt(time, ship, world)`, already the record's `lastLightYear` (`evidence.ail:507`). Age is `tEm - techT`. A world 100 ly away is judged by what it was doing 100 years ago.
- **Before onset and after the ending** nothing is on: leak 0, no beacon. There is no residual after an ending.
- **Conversion**, in one function in `truth.ail`:

```
ageMilliOf(techT, tEm) = 0 if a <= 0;  1,000,000 if a >= 1000 y;  else floatToInt(a * 1000.0)     where a = tEm - techT
```

The cap stops overflow for very old worlds and changes no answer: the last threshold is 216 years (50 + 166 for a beacon, 213.5 for a hush, AT-13). `floatToInt` truncates, so a switch can fall at most 0.001 year late. The shortest rest look is 30 days, 0.082 year. Near `techT` = 10¹⁰ years a float64 still resolves 2 microyears.

### 3. The darkness offset

`Truth` gains one field, `darknessDeltaPpm: int`, set in `newTruthIn` to `drawGalaxyDarknessPpm(seed, u.drawIndexN)`.

| Mode | `drawIndexN` | Set at |
|---|---|---|
| select | the accepted draw, n ≥ 1 | `universe.ail`, `selectUniverseWithProb` |
| pure | 1 | `universe.ail`, `ModePure` |
| `dial:<preset>` | 0 | `universe.ail`, `ModeDial` |
| fallback, any mode | 0 | `truth.ail:127` |

- When selection accepts draw 1, that universe is the pure one, and it has the same darkness (seed 1: +241,021 in both). That is correct.
- All dials of one seed share a darkness, and so does the fallback. That is accepted: a dial sets life and minds, not mood.
- **Why a field is needed.** The dark-forest scenario fixes the offset at −300,000, which no draw index produces. AM4 and the tests need to set it. The name `darknessDeltaPpm` is already barred from clients and from the View by R16.

Seed 7 selected, the usual test game, is a dark universe: −272,320.

#### 3.1 One mind per world: the society engine's copy is folded in [Q214]

`society.ail:522` (`seedWorldBase`) draws a world's mind a second time. Compared key by key with `worldMindTruthOf` over 4,024 (seed, id) pairs (V13):

- The **raw** draw is identical in all five traits.
- The **effective** mind is not. `society.ail` never applies the darkness offset. At −272,320, stranger trust differs in 4,023 of 4,024 pairs. The other four traits agree.

So one world could hush because its trust is low while its society receives the ship with the higher, undarkened trust. The society engine is not in play yet (`step`, `state` and `truth` do not import it), so no game shows this today. It is fixed here, before anything wires it:

- `seedWorldBase` and the private `mindDomain` in `society.ail` are deleted. Callers use `mindBaseWithDarkness(seed, worldId, deltaPpm)` from `mind_truth.ail`. The two `MindBase` records have the same shape, and the result type-checks as society's (V13).
- `oneFactionWorld`, `seedFactionSociety`, `touchSociety` and `world_web.addWebNode` take `deltaPpm` after `seed`. Whoever wires society later passes `Truth.darknessDeltaPpm`.
- Existing tests pass 0 and keep their pinned values. `mind_test.ail:147` compared the two copies; it now checks `mindBaseWithDarkness` at 0 against `seedAlienBase`.

### 4. What the leak factor does

Let `f` be the factor: 1 before a hush and for every world that does not hush, else the residual (0.0013 to 0.079).

| Item | Rule |
|---|---|
| Radar | S/N and flux × f. The chance that a beam crosses is unchanged: a hush lowers power (parent §3.3), not the number of programmes |
| TV carrier | S/N and flux × f |
| Detection | `hit(f × S/N)`, with the same keyed uniform as today |
| The record of a detection | S/N and flux are the scaled ones, as an instrument would measure. **[Q214]** This may tell a hushed world from an empty one, and is allowed to |
| A miss at a known world | S/N is the **full-strength** TV value, and the gate `tvX >= threshold` also uses full strength. The record says what the look could have heard from an ordinary leaker. Writing the scaled value would reveal the hush. **[Q214]** A miss therefore says nothing about a hush |
| Looking again for a held candidate | Unchanged formula: first S/N × √(look ÷ first integration). If the world hushed in between, this is an honest "not seen again" |
| False alarms | Unchanged: a silent known world draws one at 1 in 2,769, whether it is empty or hushed with its residual undetected. **[Q214]** The same path and the same keyed draw serve both |
| `f = 1` | Multiplying by 1.0 is exact, so an ordinary leaker's records are byte-identical to today's (TW-1) |

**How often this shows.** The TV carrier reaches S/N 10 at 1.54 ly in 30 days, 5.1 ly in ten years and 16.2 ly in a thousand. A radar crossing is 1 in 147,170 per 30-day look. So in ordinary play the change the player meets is **beacons**. A hush shows close by, on long waits, and through a dark lens.

**One consequence to know about.** The ship's belief table gives a technological world leakage with certainty (`sunholo/observe` 0.12.0 `seti.ail:191`, presence 1.0). A strong miss at a hushed neighbour will therefore convince the crew, wrongly and almost completely, that nobody there is technological. This is a real miscalibration that AM3 introduces. It is limited to the short ranges above, and it has its own fix (OQ-TW1).

### 5. The pre-filters stay supersets

| Filter | Assumes | Why nothing is lost |
|---|---|---|
| Radio gate spans (`truth.ail`, `gateSpansOf`) | radio only inside `[techT, endT)` | Leak and beacon are both zero outside it |
| Cell memo and heard cells (`radioOnlyTargetsWith`, `:658`) | a candidate is Technological at emission | Same |
| `radioRestReachLy` (`evidence.ail:452`) | full EIRP | S/N scales with f ≤ 1, so the scaled reach is never larger |
| `beaconListRadiusLy`, `farBeaconLayer` (`:695`) | the universe's living share | Reads no beacon choice; the policy is applied after the list is built |

`detectionProb` rises with S/N and the uniform is the same, so every leak heard at factor f would also be heard at factor 1. TW-9 tests this.

### 6. Tests and their witnesses

Three witnesses depend on the old coin flip:

| Today | Now |
|---|---|
| `chart_test.ail:2506`–`:2509`, `:2547`, `:2566`–`:2567`: `technologicalLineage(id, pos, 0.006)`, chosen because 0.006 beacons | The id decides. `technologicalLineage` loses its `u2` parameter |
| `loop_test.ail:1797`–`:1799`: `beaconBuilder(u2)` and the `beaconU` search | A search over ids |
| `loop_test.ail`, `checkBeaconAimedAtSol`: 160–240 beacons in 2,000 uniforms, and `beaconPrevalence() == 0.1` | TW-7 |

New helper beside `technologicalLineage` in `truth.ail`:

```
export pure func witnessName(tr: Truth, stem: string, outcome: string) -> string   -- first "stem-k" with that outcome
```

It uses the truth's own seed and darkness and searches at most 5,000 names, then returns `""`, which every caller asserts against. Tests bind the name (DR-2's "w500" and "w2000" become variables). To set an age, a test updates `techT` and `endT` on the witness; this needs no history import, so R3 holds.

Witnesses found for seed 7 selected: beacon `tw-340` (built at 78.174 y), leak `tw-0`, hush `tw-7` (at 40.245 y, residual 12,862 ppm), quiet `tw-49` (at 24.993 y). For seed 34 pure: `tw-5`, `tw-0`, `tw-10`, `tw-15`.

`evidence_test.ail` passes `\t e. {leak:1.0, beacon:false}`, defined in the test file. No "full power" default is exported.

### 7. D-68: what the View can show

- **Can: [Q214]** the records, including a detected residual with its scaled S/N and flux. That is a measurement.
- **Cannot: [Q214]** the mind, outcome, hush age, leak factor, residual or darkness, as View fields. (The end-of-run reveal is AM-A4's, parent §5.6; AM3 adds nothing to it.) Nor may a non-detection hint at a hush: when the residual is not detected, a hushed world and its silent twin give byte-identical radio records under the same observing conditions and keyed draws. The miss S/N and its gate use the full-strength TV value, and both share one false-alarm path.
- **The intended boundary is TW-3. [Q214]** On a 1,000-year look the residual of `tw-7` is heard, and its record rightly differs from its silent twin's. The same holds through a dark lens (TW-14). D-68 hides the cause, not the signal.
- **`CONTRACT.md` will state: [Q214]** "A radio miss at a known world carries the S/N an ordinary leaker would have reached. It does not say whether the world is empty or has gone quiet. Faint leakage that the dish does detect is recorded as measured. The View never carries why a world is loud or quiet."
- **Firewall R16** (`tools/loop_firewall.sh`) grows: its name list gains `signalsAt`, `RadioTruth` and `witnessName`. The rule now also covers every `sim/loop/*.ail` except `truth`, `mind_truth`, `temper_exposure`, `harm`, `*_test` and **[Q214]** `society` and `world_web` (already truth by R12); today only the client list is held to it. All other modules already pass (V4). `sim/evidence.ail` is held to the import half.
- **New controls:** `view.ail` calling `signalsAt`; `actions.ail` calling `witnessName`; `evidence.ail` importing `mind_truth`.
- **Twin truths. [Q214]** TW-5: at 1 ly on 30-day looks with no radar crossing, where the residual is below detection **[Q214b]** (a crossing is heard even after a hush, V16), a known hushed world and the same world without a mind give byte-identical radio records, false alarms included. TW-5b: on a 1,000-year look they differ, as they should. TW-6: two games that differ only in `darknessDeltaPpm`, with no affected world in range, give byte-identical Views.

### 8. Cost

- One policy costs about 43 µs, and a radio look at a technological world costs about 49 µs more than today (V6). It is paid only by worlds technological at emission. The 16 selected universes measured have 0 to 8 of them on beacon lists that hold Sol, so a look costs under a millisecond more.
- `radioAtRest` gains one parameter and two bindings. The whole seam ran on the strict VM within the register limit (V5).
- `play-quick` gains the seed 9 probe (§9), one more short game. Budget: at most 3 s.

### 9. Version, fingerprint and goldens

**The committed fingerprint does not notice this rule.** With the new rule wired into a scratch copy, the probes still hash to `a043fdc7059280cf`, and the canon and TUI golden games are byte-identical (V7, V8). Seed 7 hears no beacon under either rule. Left alone, a later change to who beacons could merge unseen.

So AM3 adds a third probe to `probeDigest` (`loop_test.ail`): seed 9, the default setup, the key `a` (listen again). Under the new rule it hears a beacon at the opening and confirms it. Under the old rule it hears nothing (V7). It stays a View-and-events digest, as OR-2 requires.

Then `kernelVersion()` becomes `loop-kernel-0.4.0` and `rulesFingerprint()` takes the new hash. The four golden files change in one header line each. Any other difference is a defect, not something to re-record. No old run replays (D-224).

**What changes in play** (selected universes, seeds 1–16, embedded sky, builders technological in the light now at Sol with Sol on their list): 27 worlds. The old rule gave 0 beacons. The new rule gives 3, in seeds 1, 9 and 13, all in universes that are not dark, and 6 of the 27 are hushed. This is a small sample and a finding, not a target; AM4 measures it properly.

## Conflict surface

| File | Exported names touched | Who else uses them |
|---|---|---|
| `sim/evidence.ail` | new `RadioTruth`; changed `radioAtRest`, `observeTargetAtRest`, `observeAtRest`, `lensRadio`, `beaconAimed`, `beaconsAtRest`; deleted `hasBeacon`, `beaconUniform`, `beaconPrevalence` | Only the loop kernel, its tests, `evidence_test.ail`, `loop_chart_probe.ail` and `loop_minds.ail`. The Godot game's callers use `observeAtStop`, `observeAtCruise`, `targetsOf` and beliefs, none of which change |
| `sim/loop/truth.ail` | new `Truth.darknessDeltaPpm`, `signalsAt`, `witnessName`; changed `technologicalLineage`; deleted `scan` | `Truth` is built only in `newTruthIn`; elsewhere it is updated by field. `scan` is named by the imports in `step.ail:35` and `loop_test.ail:29`. The type `Scan` stays: `scanAtRest` returns it |
| `sim/tools/loop_chart_probe.ail` | `farBuilder` (`:77`) used `hasBeacon` | It takes the truth and asks `signalsAt` at the last technological year inside the play window. Beacons never switch off before the end, so it is still an upper bound |
| `sim/tools/loop_minds.ail` | `:313` used `hasBeacon`; `:332` prints "prevalence 0.1" | Asks `signalsAt` at each world's emission year; the label says "from temperament" |
| `sim/exposure.ail`, `sim/tools/loop_exposure.ail` | none | They use `radarCrossingSnr`, `tvLookSnr` and `radarCrossingChance`, all unchanged |
| `sim/signature_ladder.ail`, `sim/tools/lab_probe_detect.ail` | none | They use `emissionAt`, unchanged |
| `sim/loop/society.ail`, `sim/loop/world_web.ail` **[Q214]** | `seedWorldBase` deleted; `deltaPpm` added to `oneFactionWorld`, `seedFactionSociety`, `touchSociety`, `addWebNode` | Each other and `society_test`, `world_web_test`, `mind_test`. `tech.ail` and `cohorts.ail` import other names. Not the game |
| `sim/loop/mind_truth.ail`, `harm.ail`, `temper_exposure.ail`, `reading.ail` | none | Read or left alone (two comments in `mind_truth.ail` name the deleted copy) |
| `sim/loop/state.ail` | none | GameState stays at 42 fields; the new field is inside `Truth` |

## Check values

Look: the ship at Sol, 30 days unless stated, `shipSuite()`. Ages are at emission. "Scratch" values were measured on the strict VM (V5); the tests must reproduce them from the real modules.

| Id | Quantity | Value | Tolerance | Source |
|---|---|---|---|---|
| TW-1 | Leaker `tw-0` at 1 ly, 30 days and 1,000 years: records pinned as today's text | S/N 23.648128047370722 at 30 days; text identical at both | exact | scratch against the unchanged function |
| TW-2 | Known hushed `tw-7` at 1 ly, long after its hush | one miss, S/N 23.648128047370722, value 0, no candidate; unknown to the ship: no record | exact | §4; scratch |
| TW-3 | The same world, 1,000-year look: residual heard | S/N 33.56137600771; flux 7.501586830573e-30 W/m² = 0.012862 × 5.832364197304e-28 | 1e-9 relative | AT-14's formula; scratch |
| TW-4 | `tw-7` at 1 ly with onset at year −30: look at t = 0 (age 29), then t = 12 (age 41), candidate held | heard at 23.648 and a candidate; then a miss at 23.648, status "not seen again" | 1e-9 relative | hush age 40.245 y; scratch |
| TW-5 **[Q214]** | Twin worlds at 1 ly, both known: hushed `tw-7`, and the same target with no mind. 30-day looks 1..50 and 7,776, every emission age after the 40.245 y hush. **[Q214b]** The TV residual's S/N is 0.3042; below 5 a hit has chance exactly 0. The radar residual would be heard at 1 ly (S/N 26,867), but no crossing falls on these looks: the first is look 195,204 | records and new candidates byte-identical: a miss at S/N 23.648128047370722 on looks 1..50; on look 7,776 the same false alarm, S/N 10, flux 7.799160665130e-28 W/m², one candidate. Then look 7,777 with that candidate held: identical again | exact | D-68; V15 |
| TW-5b **[Q214]** | The same twins, a 1,000-year look (look 1) | hushed: TW-3's detection. Silent: a miss, value 0, S/N 2,609.343493057871, no candidate | 1e-9 relative | the boundary of D-68; V15 |
| TW-6 | Twin games, seed 7: darkness −272,320 and +272,320 set on the same state | `encodeView` byte-identical | exact | D-68 |
| TW-7 | Beacons among 2,000 ids at seed 7, darkness 0, age 1,000 y, through `signalsAt` | 160 to 240 | range | the ruled 0.1 (AT-15 holds the tight bound) |
| TW-8 | Beacon `tw-340` at 100 ly, onset year −200, built at 78.174 y: on when t − 100 + 200 ≥ 78.174 | silent at t = −22 (age 78), heard at t = −21 (age 79) | exact | light delay; scratch |
| TW-9 | Over 200 ids × 1 and 100 ly × 30 days and 1,000 years: heard at the true factor implies heard at factor 1 | no counterexample, and at least one world heard only at factor 1 | exact | §5 |
| TW-10 | Darkness by mode: seed 7 select, pure, `dial:stapledon` | −272,320; +110,494; −309,702 | exact | `drawGalaxyDarknessPpm` at indices 4, 1, 0 |
| TW-11 | `ageMilliOf` at a = −1, 0, 0.5, 999, 10⁹ years | 0; 0; 500; 999,000; 1,000,000 | exact | §2 |
| TW-12 | Before onset and from the end year on | leak 0, no beacon | exact | `history.ail:53` |
| TW-13 | Seed 9, default setup: opening, then `a` | world `far:far:1:9:hz`, a beacon candidate, then confirmed | exact | scratch |
| TW-14 | Lens radio, gain 10⁴, hushed `tw-7` at 1 ly | S/N 3,041.622229 | 1e-9 relative | §1; scratch |
| TW-15 **[Q214]** | Society's mind for `tw-7`, seed 7, through `oneFactionWorld`: at darkness 0, and at −272,320 | at 0, `seedAlienBase`; at −272,320, `worldMindTruthOf`'s effective mind | exact | §3.1 |

## Mutation drills (each must turn its check red)

| Mutation | Caught by |
|---|---|
| `signalsAt` always returns leak 1 | TW-2, TW-4 |
| The miss records the scaled S/N | TW-2, TW-5 |
| The miss gate uses the scaled S/N | TW-2, TW-5 |
| Age from arrival time, not emission time | TW-8 |
| The beacon ignores its build age | TW-8 |
| Flux left unscaled | TW-3 |
| **[Q214]** The residual suppressed to zero | TW-3, TW-5b |
| **[Q214]** Hushed worlds skip the false-alarm draw | TW-5, look 7,776 |
| **[Q214]** Society ignores the darkness it is given | TW-15 |
| `lensRadio` passed a constant function | TW-14, run through `lensScan` |
| The darkness field set to 0 | TW-10 |
| Darkness copied into a View field | TW-6; R16 |
| The third probe removed | the committed fingerprint no longer matches (`rulesPinned`) |

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-1 | TW-1..TW-4, TW-9 (evidence side) on the strict VM | `make evidence-test` |
| AC-2 | TW-5, TW-5b, TW-6..TW-8 and TW-10..TW-14 are named checks in `loopVm` | `make play-quick` |
| AC-3 | The far-layer checks pass with id-chosen witnesses (DR-1, DR-2, DR-3, DR-9) | `make loop-chart-test` |
| AC-4 | The old rule is gone | `! git grep -n -e 'hasBeacon(' -e 'beaconUniform(' -e 'beaconPrevalence(' -- sim` |
| AC-5 | The firewall passes and its three new controls trip | `make loop-firewall` |
| AC-6 | The version is 0.4.0 and the fingerprint matches the three probes | `make loop-rules-bump loop-rules-print` |
| AC-7 | Goldens differ from `06358b04` in one line each | `git diff --numstat 06358b04 -- tests/fixtures/loop` shows `1 1` for each of the four files |
| AC-8 | The golden games and their replays pass | `make loop-tui-test loop-canon-golden loop-replay-test` |
| AC-9 | Minds and policies are untouched | `make loop-mind-test` |
| AC-10 | The Godot game's evidence is unchanged | `make evidence-d68 evidence-parity lab-agree` |
| AC-11 | The reports still run | `make loop-minds loop-far-beacons` (controller) |
| AC-13 **[Q214]** | One mind draw: TW-15 passes, society's pinned values hold at darkness 0, and the copy is gone | `make loop-society-test loop-mind-test`; `! git grep -n 'seedWorldBase' -- sim` |
| AC-12 | Strict VM equals the interpreter | `make loop-parity loop-chart-parity loop-society-parity` (controller or nightly, D-218) |

## Milestones

| Id | Slice | LOC | Gates |
|---|---|---:|---|
| M1 | The seam in `evidence.ail`; the field, `ageMilliOf`, `signalsAt` and `witnessName` in `truth.ail`; the old functions and `scan` deleted; every call site and old witness moved; the two tools | 180 | `make play-quick loop-chart-test evidence-test` |
| M2 **[Q214]** | The society fold (§3.1): the copy deleted, `deltaPpm` through four functions, about 30 one-line call sites, TW-15 | 50 | `make loop-society-test loop-mind-test` |
| M3 | TW-1..TW-14 with TW-5b; R16's wider list and controls; the drills, run and recorded | 160 | `make play-quick evidence-test loop-firewall` |
| M4 | The third probe, version 0.4.0, the fingerprint, four golden headers, `CONTRACT.md` | 70 | `make play-quick loop-tui-test loop-canon-golden loop-replay-test loop-firewall` |

M1 is green on its own because the current fingerprint does not move (V7). All four land in one PR, so no game is recorded on a changed rule under the old version.

## Risks

| Risk | Mitigation |
|---|---|
| The crew become wrongly certain that a hushed neighbour is empty | Known and bounded (§4); OQ-TW1 |
| Dark universes, seed 7 among them, feel emptier | Intended (D-221). AM4 reports it; nothing is tuned |
| Selected universes are quieter than promised until AM5 | Stated above; AM5 next |
| A missed call site keeps full-strength leakage | The parameter is mandatory and has no exported default, so it does not compile |
| **[Q214]** A later slice wires society and passes darkness 0 | The parameter is mandatory; §3.1 names the value to pass |

## Open questions for Mark

- **OQ-TW1. Should the crew know that a technological world may be silent?** Today their reasoning says every technological world leaks. After AM3 that is false: averaged over the darkness prior, about 15 % hush (from the parent's §3.5 table). The change needs one line in the design repo's `observation.md` §7.2 and a small `sunholo/observe` release. **Recommendation: yes, as its own slice after AM3 and before AM7.** Use the average over the public prior, never this universe's own share. The same release should revisit the beacon row, which says 0.05 where the average is now about 0.11.

## Files

- `sim/evidence.ail`, `sim/evidence_test.ail`
- `sim/loop/truth.ail`, `sim/loop/step.ail` (one import), `sim/loop/types.ail` (version and fingerprint)
- `sim/loop/loop_test.ail`, `sim/loop/chart_test.ail`
- **[Q214]** `sim/loop/society.ail`, `sim/loop/world_web.ail`, `sim/loop/society_test.ail`, `sim/loop/world_web_test.ail`, `sim/loop/mind_test.ail`, `sim/loop/mind_truth.ail` (comments)
- `sim/loop/CONTRACT.md` (lines 263–272, who builds a beacon; the miss statement of §7; the R16 text)
- `sim/tools/loop_chart_probe.ail`, `sim/tools/loop_minds.ail`
- `tools/loop_firewall.sh`
- `tests/fixtures/loop/canon_golden.md`, `canon_golden.ndjson`, `tui_golden.md`, `tui_golden.ndjson` (header line only)
- On landing: this doc moves to `implemented/r3/`, and the parent's AM3 row is updated

## Verification log

Run on `06358b04`, AILANG v1.0.0 (`32083c8`), strict bytecode VM unless stated. Scratch modules and a scratch copy of `sim/` were deleted afterwards. **Not run:** `loop-test`, `loop-parity`, `ci-loop`, `make test`, `play-quick`, `loop-chart-test`, Godot, and every gate that needs the built change.

| Id | What | Result |
|---|---|---|
| V1 | `ailang --version`; `git log -1` | v1.0.0; `06358b04` |
| V2 | `grep -rl mind_truth sim` | imported by `harm.ail`, `temper_exposure.ail`, `mind_test.ail`, `reading_test.ail` and `loop_harm.ail`; `mind.ail` and `reading.ail` name it in comments only |
| V3 | Callers of `truth.scan`, and of the at-rest functions, over `sim/` | `scan`: none, two import lists. At-rest functions: loop kernel, tests and loop tools only |
| V4 | R16's current name list over every `sim/loop/*.ail` and `sim/evidence.ail` | hits only in `harm`, `mind_truth`, `temper_exposure`, `mind_test`, `reading_test` |
| V5 | The seam in a scratch copy of `evidence.ail` | compiles and runs; the values of TW-1..TW-4, TW-8 and TW-14; a pre-technological twin gave the hushed world's exact miss |
| V6 | Timing, wall clock on a busy host | 200,000 policies in 11.5 s against 3.0 s start-up; 20,000 looks in 4.5 s against 3.6 s with a constant function |
| V7 | The rule wired into a scratch copy of the kernel: `rulesProbe`, and the openings of seeds 1, 9 and 13 | hash still `a043fdc7059280cf`; each seed hears one beacon, confirmed by `a`. Unmodified kernel, seed 9: nothing |
| V8 | The canon and TUI golden games on that scratch kernel (non-strict VM, as their targets run) | `.md` and `.ndjson` byte-identical to the committed files |
| V9 | Draw index and darkness, seeds 1–12 and 34 select and pure, seeds 1 and 7 dial | indices as in §3; the values of TW-10 |
| V10 | Aimed builders in the far pool, select seeds 1–16 | 27 aimed; 0 beacons by the old rule, 3 by the new; 6 hushed |
| V11 | `make loop-mind-test`; `make loop-rules-print` | ok; `a043fdc7059280cf` |
| V12 | Prior averages in OQ-TW1 | trapezoid over the parent's §3.5 table: hush 0.148, beacon 0.109 |
| V13 **[Q214]** | `society.seedWorldBase` against `worldMindTruthOf`, seeds 1, 7, 9, 34 × 1,006 ids, five traits | raw: 0 differences in 4,024 pairs. Effective at −272,320: `strangerTrust` differs in 4,023, the rest in 0. `mindBaseWithDarkness` type-checks as society's `MindBase` and equals `seedWorldBase` at 0 |
| V14 **[Q214]** | `revealAtEnd`, `statisticsOf` and `stapledon3000LyReachKnots` read; volume shares measured: radar 0.1293 (1 h) and 1.0 (30 days), beacon 1.0, heat on | a closed form with no per-world test, so hushed worlds are counted. The table in "until AM5" is hand arithmetic from these shares and the parent's §6.1 columns |
| V15 **[Q214]** | The silent twin (`tw-7` with no mind, known, 1 ly) on the unmodified kernel | miss at 23.648 (30 days, look 1) and 2,609.343 (1,000 years); false alarms among looks 1..20,000 at 7,776, 11,108 and 18,220. **[Q214b]** The hushed side has now been run on every TW-5 and TW-5b look: V16 |
| V16 **[Q214b]** | Both twins on one scratch build with the rule wired (strict VM, seed 7, darkness −272,320; known, 1 ly; the hushed twin's age starts at 41.5 y, factor 0.012862). Probe, raw output and rerun: `~/.ailang/state/stapledon-iter214/v16/` (`bash run.sh`, about 35 s) | **Every undetected case is identical.** Details below |

**V16 in detail [Q214b]**

| Case | Records and new candidates, byte for byte |
|---|---|
| 30-day looks 1..50 | 50 of 50 the same: a miss at S/N 23.648128047370722 |
| Look 7,776 | the same: a false alarm at S/N 10, one candidate |
| Look 7,777, that candidate held | the same: a miss at S/N 10 |
| 1,000-year look (TW-5b) | differ, as designed: hushed detected at S/N 33.561376, one candidate; silent a miss at S/N 2,609.343 |
| Mutation: hushed worlds skip the false-alarm draw | fails on looks 7,776 and 7,777. Restored (`evidence.ail` equal to the base file): passes |
| Mutation: a miss writes the scaled S/N | fails on all 50 of looks 1..50. Restored: passes |

- **View and events.** Playing key `a` with each twin planted, at looks 1, 2, 50, 7,776 and 7,777 (candidate held), gives identical `encodeView` bytes and identical event bytes. Each play added one `tw-7` record. Not produced: View bytes for the other looks, or for the 1,000-year look.
- **Why the paths are the same** (`sim/evidence.ail` at `06358b04`; the rule changes only the S/N given to `hit` and the detection's S/N and flux). Only `:474`, `:476` and `:477` read whether the world is technological, and they feed only `real` (`:478`). If nothing real is heard, both twins take the same branch: `:487` or the held-candidate miss with a candidate held, else `:494` then `:495`. Those lines read the look number, the world's own uniform `u[2]` (`lookDraw`, `:461`), the look length, the distance, `known` and the held candidate. All are equal for the twins.
- **The floor.** `hit` is `y>=snrHint() && …` (`:475`), and `snrHint()` is 5.0 (`sunholo/observe` 0.12.0 `constants.ail:53`). Below 5 the test is false before any draw, so the chance is exactly 0.
- **The radar exception.** The floor rules out the TV residual, not the radar's. At 1 ly a radar crossing of the hushed twin is heard at S/N 26,867. It happens at looks 195,204 and 467,169 in the first million; look 195,204 was run, and the twins differ there. That is a detected residual, so Goal 4 and §7 hold.
- **The false-alarm rate.** 1 in 2,769 is right (`seti.ail:165`). Over looks 1..300,000 the silent twin gave 109 false alarms, against 108.3 expected. The first 20,000 looks hold 3, against 7.2 expected: a low stretch, about a 7 % chance.

## Quorum log [Q214]

| Round | Result | Objection | Answer |
|---|---|---|---|
| 1 | **Blocked**, 3 of 3 present: `oc-kimi-k3-1-pro`, `codex:gpt-6.3-astra`, `oc-glm-5-4`. `gemini-4-neon` absent (unreachable) | One, shared: Goal 4 and §7 promised identical records for hushed and empty worlds, while TW-3 lets the residual be heard | The behaviour stays; the invariant is restated (Goal 4, §4, §7), TW-5 is scoped and TW-5b added. `oc-glm-5-4`'s two checks were run: V13 found a real difference, now folded in (§3.1); V14 corrected the end-screen attribution |
| 2 **[Q214b]** | **Rejected**, one shared, narrow point from all three reviewers | The hushed half of TW-5 had never been run | Run on one build with both twins (V16): identical wherever the residual is undetected, and both mutations fail as they should. The run also corrected TW-5's reason: a radar crossing can be heard at 1 ly, but none falls on its looks |
