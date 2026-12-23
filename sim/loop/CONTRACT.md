# Loop kernel: the client contract

R3-LOOP-LAB (design `design_docs/planned/r3/loop-lab.md` §1, §2, §8). This is everything a
client (the TUI in `sim/tools/loop_play.ail`, bots, agent captains) may depend on. A client
holds no rule: it shows the `View`, offers the legal `Action`s and sends back a key.

Kernel version: `loop-kernel-0.4.0` (`types.kernelVersion()`). The types live in
`sim/loop/types.ail` (imports only std, so no truth type can reach a client).

## API

| Module | Function | What it does |
|---|---|---|
| `stapledons/sim/loop/types` | `defaultSetup() -> Setup` | The Sol start (setup id `sol`, Earth's clock 100,000 years), universe `select`, 12 candidates, no test dilemma |
| `stapledons/sim/loop/types` | `canonSetup(difficulty: string) -> Setup` | Canon's opening (loop-lab §1.7, D-192, D-195): setup id `canon-<difficulty>`, emergence at the rogue black hole, Earth's clock N = 24,000 (`standard`, the play default), 16,000 (`hard`) or 10,000 (`harshest`) |
| `stapledons/sim/loop/step` | `newGame(seed: int, setup: Setup) -> GameState` | Sol, Earth year 0, captain 30, free mass 50,000 kg (canon's 50 t, D-75, RES-38); the first look at the sky is done. In canon's opening (`opening` `hole`) the ship starts at the hole and is thrown to Sol first (see "Canon's opening") |
| `stapledons/sim/loop/step` | `legal(s: GameState) -> [Action]` | The actions legal now, each with bound costs (empty once the run has ended) |
| `stapledons/sim/loop/step` | `step(s: GameState, a: Action) -> Result[(GameState, [Event]), Refusal]` | Applies the action whose **key** is `a.key` (the other fields are ignored; the kernel uses its own copy). Total: an illegal key is refused with a reason and the state is unchanged |
| `stapledons/sim/loop/step` | `stepKey(s: GameState, key: string) -> Result[(GameState, [Event]), Refusal]` | The same, by key |
| `stapledons/sim/loop/step` | `isEnded(s: GameState) -> bool` | The run has ended |
| `stapledons/sim/loop/step` | `voiceFor(s: GameState, key: string, question: Option[string]) -> Option[VoiceAsk]` | A2: whether pressing `key` now lets someone speak (`v`: the Archive; an answer to a crew card: its speaker), and what they may be told: the ship's own sensors only (D-68), with the offline line already chosen |
| `stapledons/sim/loop/step` | `stepVoice(s, key, question: Option[string], reply: Option[VoiceReply]) -> Result[(GameState, [Event]), Refusal]` | `stepKey` with the words a voice said (A2). `stepKey(s, k)` is `stepVoice(s, k, None, None)`. A reply that fails the kernel's screen is not heard |
| `stapledons/sim/loop/view` | `observe(s: GameState) -> View` | Everything the player may see (D-68 firewall) |
| `stapledons/sim/loop/view` | `viewJson(v: View) -> Json`, `eventJson(e: Event) -> Json`, `actionJson(a: Action) -> Json` | JSON forms (snake_case keys) |
| `stapledons/sim/loop/record` | see "Run record" | NDJSON run files, decode and replay |

`GameState` is opaque: it holds the hidden truth of the universe. A client must never read its
fields; use `observe`. AILANG has no opaque types, so this is a rule, checked by `make
loop-firewall` (`tools/loop_firewall.sh`) over every client (the projection `view.ail`; screens,
draw, tui, session, `loop_play`, the agent harness): no import of a truth module by any path, the
truth never named (no `.truth` field, record pattern or `Truth` type), no world history, a
GameState held by a rendering client only handed back to `stepKey`, `stepVoice`, `voiceFor`, `observe` or `isEnded`,
game imports allow-listed, and (R10, `reach-100pc-4`) no client — including `knowledge.ail`,
`catalogue.ail`, `hunt.ail` and `counsel.ail` — imports `cells` by any path or names the truth-only
cell and pool helpers listed in `tools/loop_firewall.sh` (including `cellStarLookup`, `cellFullLeaf`
and `radioOnlyTargetsWith`); each rule has a control that must trip it. Since `loop-dish-physics-reach`
(D-219) R10 also bars the far beacon layer: no client names `farBeaconLayer`, `farNeedLy` or
`cellCandidatesShell*`.

**R11 (`reach-100pc-4`, D-68).** Because `catalogue.ail` imports published habitability (`habOf`)
from `worlds_model.ail`, no client in the R10 set (the projection `view.ail`, every renderer,
`knowledge.ail`, `catalogue.ail`, `hunt.ail`, `counsel.ail`) may name any `worlds_model` or
`lab_source` history, population or draw-plan builder (`systemFrom`, `withHistoryParams`,
`historyOf`, `historyUniforms`, `populateRowWithParams`, `queryStopTargets`, `makeAgedCoreSource`,
`makeCoreSource`, `coreSystems`, `physicalSystem`, `historyOnlySystem`, `prepareHistoryDrawPlan`,
`eligibleHistoryUniforms`, `HistoryDrawPlan`, `FixedHistories`, `ChanceHistory`, `SurveyHistory`);
tests are exempt, and controls on `catalogue.ail` (`systemFrom(`) and `view.ail`
(`queryStopTargets(`) must trip R11.

**R16 (D-68, LL-20).** Why a world is loud or quiet is truth. Only the truth modules (`truth`,
`mind_truth`, `temper_exposure`, `harm`, `society`, `world_web`) and tests may import `mind_truth` or
name an alien mind, the universe's darkness, or the radio truth taken from them (`signalsAt`,
`RadioTruth`, `witnessName`). `sim/evidence.ail` asks through a function it is given and never imports
`mind_truth`. The View carries no field for a mind, an outcome, a hush, a leak factor or darkness.

**Star catalogues (`reach-100pc-4` and `embedded`, D-224).** Only two catalogue ids exist:
`reach-100pc-4` (`make play`'s default) and `embedded` (the 32-star test sky with its own far
field). `reach-100pc-4` combines the 302,808 measured stars, the radio gate over all of them,
seeded thin-disc cells beyond 326 ly, the far beacon layer and the pinned archive snapshot
`data/planets/exoplanets.json` (`exoplanets-2026.11`, verified by version, snapshot sha256 and
`stars.json` registry sha256 in `catalogue.withPlanets`). Every catalogue star carrying archive
planets is populated from those planets alone (`lab_source` with `observedIndex` and archive
stellar values); `Measured.catalogued` in `truth.ail` holds every kept planet's `Target` once
(built to `reachRadiusLy() + 1`), so the dish's band (`radioOnlyTargetsWith`) includes every
catalogued planet in `(imgR, radR]` losslessly and planet hosts take the radio gate's exact path.
The ship knows the published planets exist (`catalogued`) and which are uninhabitable from their
published orbits and sizes (`Knowledge.uninhabitable`, `habitableIn`), while histories stay in
`truth.ail` and measured planets do not enter `fairWorld` learning. Any other `STARS` value
(including empty) is refused before asset access.

## Setup

| Field | Type | Meaning |
|---|---|---|
| `setupId` | string | Recorded in the run header: `sol` (the Sol start), `canon-standard`, `canon-hard`, `canon-harshest` (canon's opening), `test-dilemma`. A replay takes its setup from the header |
| `opening` | string | `sol`: the ship starts docked at Sol. `hole`: canon's opening (§1.7) |
| `difficulty` | string | Canon's opening only: `standard`, `hard` or `harshest` (D-195); `""` for the Sol start |
| `universe` | string | How the universe is drawn: `select` (default), `pure` or `dial:<preset>` (see "Universe modes"). The mode is the player's choice; the universe it draws is hidden until the end |
| `earthClockYears` | float | Earth's clock: 100,000 in the Sol start; N in canon's opening, the Earth year the rogue black hole passes the Sun. The run ends when Earth's clock runs out |
| `endAge` | float | The captain's age at which the run ends: 100 |
| `maxCandidates` | int | Destinations on the chart (keys `1`..`n`) |
| `testDilemmaAt` | Option[float] | Tests only: a test dilemma at this fraction of the first leg's ship time |
| `life` | bool | Ship life (L2, loop-lab §1.5): the people aboard age, are born and die, raise crew cards and can mutiny, stepped at every whole ship year. True in every canonical setup; false only as an unrecorded quiet-crew test and measurement hook |
| `destRank` | string | How the chart ranks the worlds it offers as `1`..`n` (Mark, 2026-12-17). `interest2` is the banded interest order (D-214), used by every canonical setup. Unrecorded fixtures may use `interest` (the first interest order) or `kind` (minds, then life, then the habitable zone, each nearest first) |
| `stars` | string | Star catalogue id recorded in the run header: `embedded` (the 32-star test sky in `sim/loop/stars.ail`), or `reach-100pc-4` (the measured sky with archive planets, radio gate, cells and far beacons) handed to `step.newGameIn` by the shell |

The kernel reads no file: `newGame` uses the `embedded` 32-star test sky (`sim/loop/stars.ail`)
with its own far field, while `reach-100pc-4` is loaded and validated from `data/` by the shell
(`sim/tools/loop_play.ail`) and handed to `step.newGameIn`, which sets `Setup.stars` from the
catalogue it is given.

### Universe modes

Design `loop-lab.md` §1 "Universe modes"; `sim/universe.ail` on `sunholo/worlds` 0.3.1.

| Mode | The universe | Far field |
|---|---|---|
| `select` | Honest 1-in-N anthropic selection: keyed draws from the literature's priors (`universe.drawUniforms(seed, n)`), the first one `stapledon3000LySetting` accepts (3 to 800 living, detectable civilisations within 3,000 ly, at least 10 ended, at least 0.25 late arrivals). Never tilted or relaxed. The acceptance probability is pinned (`truth.selectAcceptance()`, p = 0.0374, one draw in 27; `make loop-test` checks it against the package on the strict VM). Cap 10,000 draws | 3,000 ly |
| `pure` | Draw #1, unselected (hardcore). Most are empty within reach | 3,000 ly |
| `dial:<preset>` | A preset dial (`sim/data/presets`: `lonely`, `scattered`, `stapledon`, `teeming`); `dial:stapledon` is the kernel before the modes | the Gaia sphere, 326 ly |

The same seed draws the same universe. The universe (its parameters, draw number and 1-in-N) is
hidden truth: no `View` carries it until the run ends, when `ChronicleView.universe` reveals it.
`make play UNIVERSE=select|pure|dial:<preset>` chooses the mode (an unknown one is refused);
`make loop-minds` measures what each mode puts within the ship's reach.

## Phases and keys

`View.phase` says what the captain is doing. Keys are stable for a given state, so a replayed
key script reproduces a run.

| Phase | Meaning | Keys |
|---|---|---|
| `docked` | At rest at a star (or Sol). Choose a destination and burn | `<n>c` `<n>s` `<n>p` plan to candidate `n` with Conserve Mass / Standard Cruise / Relativistic Push; `hc` `hs` `hp` plan home to Sol (away from Sol only); `w` wait one year here, `W` wait ten years (see "Waiting"); `z` study the life of the world a year, `Z` ten years, where the arrival confirmed life (see "Studying a living world"); `d` listen a day with the dish, `a` listen 30 days (see "Listening"); every rest basks (see "Basking"); `e` end the voyage (at Sol only); `@<world>` put a find on the chart (see "The finds and the chart") |
| `planned` | A plan is chosen but not committed | `y` commit (**final**: no action undoes it); `x` cancel the plan; any plan key replaces the plan; `w` `W` `z` `Z` `d` `a` (each drops the plan, as a wait always has); `@<world>` (the plan stays) |
| `decision` | A jump stopped at an event that needs the captain (a crew card, Earth grief, or the test dilemma), or a crew card raised at rest: a wait, study or stare stops at the first card, at a whole ship year, and the ship waits for the answer (no plan key until then) | `1` `2` `3` (the options of `View.decision`) |
| `survey` | Just arrived at a star: choose survey depth (`step.surveyDilemma`: strategy_decisions.stopoverDilemma without its Deep Harvest, which made matter inside the sealed bubble, D-11; loop-lab §1.4). The chart (`candidates`, `home`) already lists where the ship could go next, redrawn from the arrival star with the light and free mass as of arrival; no plan key is legal until the survey is chosen, and the survey's look redraws the chart (costs recalculated) | `1` flyby, `2` 30-day survey (neither adds mass or water) |
| `ended` | The run is over; `View.ending` holds the chronicle | none |

**In the TUI, the action bar** (Mark, 2026-12-14; 2026-12-15: *"we dont need 'what you can do now'
in the bridge screen anymore? we will always use bottom footer?"* and *"we can style and tidy up the
footer a bit as well"*) is the one list of what can be done: the bottom rows of every panel, in every
phase. Its items are grouped by the kind of the kernel action behind each (`screens.groupOfKind`):
`GO` (the star numbers, `h`, the burns, `y`, `x`), `LOOK` (the lens, a study, and any kind the table
does not name, so a new way of looking joins it without a change to the bar), `REST`, `LISTEN`,
`DECIDE` and `SURVEY` (the options), `END`, `ASK`. Each group is a one-cell icon in its
colour (▶ ◉ ◷ ≈ ◆ ⊙ ■ ✉; none East Asian Wide, none an emoji, `screens.groupIcon`) and a dim name,
then its keys as solid keycaps in that colour (`draw.Cap`: dark text on the colour; the brackets stay,
so plain text is unchanged) with short words where the icon carries the verb (`◷ REST [w] 1 y [W]
10 y`, `≈ LISTEN [d] 1 day [a] 30 d`, `◉ LOOK [1-12 g] lens`); the full words, and a rest's ☀ gain,
are on the action's card and in Help's "open now" (Mark, 2026-12-15: *"the footer could use more
icons instead of text? and one group per line? or two?"*). The groups stand in aligned columns, at
least 40 cells wide: one to a row on a phone, two at 80 and 100 columns, four at 160; a group too
wide for its column wraps within it. How to move about is dim (`←→ panels  n note  q quit`, the keys
alone where narrow): in a free cell of the last row, at the end of its last line, or on a row of its
own. The Bridge has no list and no cursor: ↑↓ step through
the stars from any panel and Enter opens the picked star's card; on the Bridge with nothing picked
Enter only points at the bar, so a stray Enter never steps the game. Every legal key is reachable
from the bar at 48 to 160 columns, and nothing in it is clipped (`screens_test actionBar`,
`barColumns`).

Only affordable plans are legal. An unaffordable plan key is refused with the mass it needs;
`View.candidates[].profiles[].affordable` lets a screen grey it out.

After `y` the cruise is **one closed-form jump** (no ticks): `step` returns every event in time
order up to arrival, or up to the first event that needs the captain (then the phase is
`decision`). Answering continues the same jump.

## Waiting (a span of time at rest)

`w` waits one year and `W` ten (`actions.waitSpans()`; one key each, so the TUI and agents send a
single character). At rest both clocks run together, so a wait's `cost` is the span on each and no
mass. The wait gathers events over the span: a `mark` ("At rest") at each whole year inside it, the
newest week of Earth's news (`news`, dated by `sentYears`) at each mark and at the end when a new
week has arrived, Earth's answer to the course (`reply`) when its light arrives, then one look at
the sky at the end (`observe`): the chart is redrawn from fresher light. Nothing else happens at
rest. A wait stops early, and ends the run, at the captain's end age or at Earth's clock. Every wait
basks (see "Basking"): its `cost.massKg` is the drive energy it keeps, negative.

The dish listens the whole span of a wait (see "Listening"), and the telescope integrates it too
(never less than its routine 30 days): its model credits a longer look (`evidence.observeTarget`:
direct imaging's S/N grows with the look, a transit counts only whole orbits inside it), so a year's
wait can see a world the 30-day look cannot (loop-lab §1.4; `loop-test restLooksLonger`).

## Basking (every rest keeps the star's light; loop-lab §1.4)

Mark, 2026-12-14 (OQ10): there are no bask keys. **Every rest near a star basks**: a wait (`w`,
`W`), a study (`z`, `Z`: the ship rests at the studied world's star) and a listen (`d`, `a`) credit the light the ship absorbs over the time actually rested (a
rest cut short by a crew card or a limit keeps what it gathered) to `ShipView.freeMassKg`, the
budget the drive spends: mass-energy, never atoms (bubble-resources §4b, "Basking"). The arrival
survey does not bask (the ship holds at the world it surveys, not near the star). The star is the
one the ship rests at (Sol, or the host of the world it arrived at); its luminosity is
`stars.starLuminositySun`.

The ship sits 0.1 AU from the star (the canon row), or farther where the light there would exceed
the radiators' heat ceiling, sigma T^4 over the whole wall; it absorbs a L pi R^2 / (4 pi d^2)
(a = 1, R = 100 m) and gains P t / c^2 (`sim/loop/bask.ail`). The radiators start at canon's
**300 K** (RES-3, 57.7 MW): a rest keeps 0.0203 kg a year at every star above 0.0135 suns (the
Sun, Alpha Centauri A and Lalande 21185 alike), less at dimmer red dwarfs (Proxima Centauri
0.0022 kg).

**No hot-radiator project (D-197, Mark 2026-12-15: "keep the physics, always"; "if radiators
are now essentially worthless, we remove").** At the physics price (demonstrated carbon-carbon
radiators, 2.9 kg/m², NASA TM-4555) 1 % of the wall is 3.6 t and repays in about 173,000 years of
rest; the canon's 1.5 kg a year would need 70 % of the wall, 256 t (`design_docs/planned/r3/loop-tech.md`).
Bare `u` is refused in every phase, and every rest keeps the 300 K trickle above.

**Short legs at physics (D-200, Mark 2026-12-16).** A lens look's trip out and back, a survey tour's
legs and its way back are flown at the speed that takes 30 days (Design), no slower than 0.01 c, and
cost m_eff · 2 atanh β each (m_eff 1 kg; `actions.shortLegAt`, observe survey.hopMassKg); a leg whose
hop speed would exceed the conserve-mass profile's `cruiseBeta` (0.9 c) falls back to that profile.
To the Sun's focal line (604 AU): 0.116 c, 0.23 kg and 30 days each way. Every game prices short
legs this way, learns from a sweep's absences, and reads an ended world's long-lived gas (CF4) as
fading with the time since its end (`sunholo/observe` 0.8.0 `GasFade`, per universe; loop-lab §1.6
departure 19; `step.relearn` via `knowledge.learnAllWith(..., true)`).

**Hop speeds (D-201, Mark 2026-12-16).** The captain picks a short hop's speed. Every lens look and
a star's deep survey are offered at three speeds, each a rule for every leg of the trip, priced as
above with the same conserve-mass profile fallback: Design (key `<n>g`, `G`; 30 days a leg, no slower
than 0.01 c; the default), fast (`<n>gf`, `Gf`; 10 days, 0.03 c) and slow (`<n>gs`, `Gs`; a year,
0.001 c). The action's `choice` names it (`design`, `fast`, `slow`), its label ends `(Design)`,
`(fast)` or `(slow)`, and its reasons say the speed (`speed Design: 0.116 c each way (30 days a leg,
no slower than 0.010 c)`). Through the Sun from Sol: fast 18.8 ship days, 20.0 Earth days, 1.46 kg;
Design 59.6, 60.0, 0.47 kg; slow 2.00 years on both clocks, 0.038 kg. Design is listed first, then
fast, then slow; a lens look offers each speed when affordable, and a star's deep survey offers
Design always and fast or slow when affordable.

The cards: a rest's `cost.massKg` is **negative**, the kilograms kept over its span; its
`reasons` start with the gain and where the ship sits (a wait) or end with them (a listen). A
study's `cost.massKg` stays what it builds; its `reasons` carry the same two lines after the
wait's, and its gain equals the wait card's of the same span (a study rests by the wait's step), so
a client shows it from that card: Help labels every rest "· ☀ +x kg" (the bar has only its span).
`ShipView`: `radiatorK` (300 K), `hotRadiatorsAt` (reserved `None` field kept for the View and
`GameState` layout after D-197 removed the radiator project), `baskKgPerYear` (what a year of rest
here keeps now; 0 in flight), `baskedKg` (what every rest has kept so far; already in `freeMassKg`).
Events: a rest ends with `bask` ("Drive energy +x kg") before the run's end, if any. `make
loop-bask` lists every embedded star at 300 K and at 1,000 K (thermal reference).

## Studying a living world (D-190; loop-lab §1.8)

`z` studies the life of the world the ship rests at for one year and `Z` for ten (`actions.studySpans()`, kind
`study`), offered only at a world whose arrival confirmed life: the kind of life is the arrival's finding
(`HindsightView.actualState`, `study.kindOfState`: `microbial`; `complex` for complex, pre-technological,
technological and transcended worlds; `remnant`), never the truth (D-68). At Sol, at a sterile or ecocide
world, before the survey and in flight the keys are refused with the reason ("nothing living to study here:
the arrival found Sterile"). It is the same rest as a wait (both clocks, the crew's year steps and cards,
marks, news, Earth's answer, the dish and the telescope over the span, the limits, the starlight kept as
drive energy (see "Basking"), and whatever else a wait keeps). Only light crosses the wall (D-11): the ship learns by imaging and spectra, never a sample.

What is learned is built into the household from the free mass (bubble-resources "Proto-Tech via
Information"): the share learned of a kind after Y study years (pooled across worlds of that kind) is
1 − exp(−Y/τ); the whole lesson closes a share of each gap (water back from the brine pool, the gardens'
yield towards full) and takes a whole-lesson mass, both built in proportion to what is learned
(`sim/loop/study.ail`, Design values: microbial τ 2 y, water 0.5, garden 0.15, 400 kg; complex τ 6 y, 0.2,
0.5, 600 kg; remnant τ 4 y, 0.35, 0.4, 500 kg).

The card (D-21): `cost` is the span on both clocks and `massKg` the free mass the build takes; `reasons` say
the kind of life, the share learned before and after, water and garden before and after with the canon
item, the build's mass, then a wait's lines (news, the chart, the starlight kept, the dish). It is offered only when the free
mass covers the build. Events: `study` (the ship studies the world), the rest's events (with its `bask`), `study` ("What
was learned is built": the stocks and the mass), then `observe`. A rest cut short by a card or a limit
keeps what it learned in the time studied; if births took the free mass below the build meanwhile, only
the share it covers is built. `View.biology` (`BiologyView`): `here` (the kind the ship can study now, or
""), the share learned of `microbial`, `complex` and `remnant`, and `studyYears`.

## Listening (a radio stare at rest; loop-lab §1.3)

`d` listens one day and `a` thirty (`actions.stareSpans()`, kind `stare`). Both clocks run for the
span, as in a wait, and it stops at the limits the same way. The dish integrates the span; the
telescope does not look, and the telescope's records of each world stand. The card (`reasons`)
says, before the key, how far the dish reaches in that span: the TV carrier over the whole span,
a radar for one crossing and the chance one crosses (evidence.tvReachLy, radarReachLy,
radarCrossingChance), and how many candidates it looks at again. Events: `stare`, then `observe`,
then one `signal` per world whose narrowband status changed.

Narrowband radio (evidence.observeAtRest, at every look at rest: the opening, an arrival, a survey,
a wait, a stare): the search's threshold is S/N 10 (Price et al. 2020). A signal expected near 10 is
a hit by chance (one expected at exactly 10, half the time), and one expected below 5 never is. A known
world (catalogued, or seen before) can give a false signal of interest at the rate Breakthrough
Listen measured, 1 in 2,769 looks. The first hit at a world is a **candidate** (`signal`: "A
narrowband signal at …"); every later look at rest looks for it again, at the S/N a steady
transmitter at the first hit's flux would give over the new look. Seen again it is **confirmed**;
not seen, the record is a miss at that S/N, and the belief falls back by how deep the re-look was
(a re-look as deep as the first halves the odds; twice as deep and more puts it below the prior).
A fresh radio miss at a known world is different: it carries the S/N an ordinary leaker would have
reached. It does not say whether the world is empty or has gone quiet. Faint leakage that the dish
does detect is recorded as measured. The View never carries why a world is loud or quiet.
The ship keeps every narrowband record it made (`GameState.radioLedger`, kernel-only), so a
world's belief weighs all its looks. The View carries only beliefs, as before.

## Beacons (loop-lab §1.6)

At every look at rest the dish also hears any beacon aimed at the star the ship rests at
(evidence.beaconsAtRest; Benford, Benford & Benford 2010). A beacon works through a list of target
stars, about a second on each: the living-world stars nearest its builder, as many as the
registry's beacon holds (160,000, each revisited every 1.852 days). Sol is a living star; any
other star is one if a world at it is alive. Nobody aims at the ship, so the ship must be inside
the beam: at the star, or on its focal line opposite the builder. Who builds one follows from each
world's own temperament (LL-20): the trusting, curious and patient do, some years into their radio
age, about one technological world in ten in a universe of ordinary darkness (Design). Others leak
all their lives, or hush and leave only faint leakage. All of it is judged in the light that reaches
the ship, so a world is heard as it was when that light left. A beacon heard is a `QBeacon` record
(signal `beacon`), a candidate (`signal`: "A beacon pulse from …"), confirmed when heard again; a
beacon candidate is looked for again only where its beam points, and not hearing it records
nothing. The View carries only the beliefs, as for leakage.

**The far beacon layer (`reach-100pc-4`, D-219; `loop-dish-physics-reach`).** A beacon is
heard to its link budget, not only within the dish's leak reach (646.36 ly): on `reach-100pc-4`
the builders at a rest are the dish's own targets plus every world beyond its ball whose list
holds the ship's star (within the list radius `L` of the site) inside the cells' 3,000 ly sphere:
the rare candidates, the gate's stars heard now and the catalogued worlds there
(`truth.farBeaconLayer`). The layer is needed only where the list is long (`L` + 0.1 ly beyond
the dish's reach, a property of the universe); every selected and dial universe measured has a
shorter list, so its region is empty, nothing more is drawn, and its records are the ones it made
before. In a long-list universe the truth's one rare-candidate memo is Sol-centred and only grows,
in disjoint Sol shells, to the one radius that answers the dish and the list at each rest, so a
game draws the sphere at most once; the dish's list there is in world-id order (a replacement under
D-224, not a version: no catalogue id, `Setup` field or header flag). The layer is truth: R10 bars
clients from naming `farBeaconLayer`, `farNeedLy` or `cellCandidatesShell*`. `make loop-far-beacons`
reports, for seeds 1..12 in select and pure universes, `L`, the reach, whether the region is empty,
the far builders and the far `QBeacon` records at the opening.

## The lens look (loop-lab §1.6)

At rest at a star, `<n>g` (kind `lens`, one per destination on the chart, the TUI's `g` after
picking the star) flies out along the star's focal line opposite world `n`, holds there as long
as its reading needs, and flies back (step.lensStep). D-196: the hold is the longest reading that
fits 90 days (Design, the canon's "months"), at least `lens.lensSettleYears` (10 minutes, Design:
braking onto the line, pointing and settling); a reading that would take longer is not taken and the
card says so (`night lights would take 202 days: not read`). The focal point is where rays passing at 1.05 stellar
radii meet (604 AU for the Sun; observe lens.focusAtImpactM), and the trip both ways is priced at
the chosen hop speed (Design, fast or slow, `actions.shortLegAt`; falling back to the conserve-mass
profile when the hop speed would exceed the profile's `cruiseBeta`). The card (`reasons`) shows the distance, the
gain at 1 micron, the S/N an Earth twin at that distance would reach, and that the radio gains
nothing (at the hydrogen line the Sun's corona moves the focus out to 0.60 ly). The cost is the
whole look: ship years and Earth years (the trip's ship and coordinate time both ways and the
integration) and the trip's mass both ways. On the line the dish listens the integration and the
telescope records the world through the lens (truth.lensScan): its planet, oxygen or
oxygen-methane, and the red edge, at the lensed S/N; those records replace the world's earlier
telescope records. From D-196 it also reads the technosignatures in that light (evidence.lensLook,
sunholo/observe 0.5.0 techno): record quantities `cf4` (CF4, an industrial gas that outlives its
makers by hundreds of thousands of years), `cfc11` (CFC-11, only while they make it) and
`night_lights` (city lights at Earth's level), each with its own reading time. These join the
ship's ledger like radio records (`radioLedger`), so one reading makes a candidate and a second
at another time confirms (evidence.technoStatus); a world's signals then carry `technosignature:
candidate` or `technosignature: confirmed`. Events: `lens`, the rest's news and marks, `observe`, any `signal`, `lens`.
A crew card that stops the rest early cuts the integration to the time held on the line.

**The ship's log of its looks** (Mark, 2026-12-15: three looks at one star before he knew what `g`
did). Every look that finishes adds a `state.LensLook` to `GameState.lensLooks`: the world, where
the ship rested (`lensAt`: the star's host id, or `hole`), the lens by name (`the Sun`, the star's
name, `the hole`), the Earth year it was done (and the ship's, `shipYears`, for the voyage lens), the best S/N of the look's own lensed records of the
world (0: too faint to read), the lens's gain over the Sun's, and whether radio was focused (a dark
lens). It is the ship's own record, never the truth. The View carries it per world as
`CandidateView.lensed`, and a look's card (`reasons`) opens with it:

- not lensed yet: `not lensed yet: the ship's best record of it so far is S/N 153` (or that nothing
  of it was read so far);
- through the same lens again: `already lensed: through the Sun's lens in Earth year 4, S/N 7.2e9`,
  then `the same lens reads it again at about that S/N: newer light, whose records replace the last
  look's; nothing is added` (truth.weighedRecords: fresh optical records replace the older ones,
  they are not combined). The repeat stays open: it is the captain's choice, made informed (D-21);
- through another lens: the same first line, then `this lens is another: it focuses 10 times the
  light the Sun's did, and radio too (no corona)` (from the hole after the Sun), or `…; it focuses no
  radio, as the hole's did` (from a star after the hole).

**In the TUI** (Mark, 2026-12-15: *"I don't see g hotkey in the bottom rail next to other hotkeys?
does it make sense to be there?"*). With a look open and no star it can look at picked, the action
bar shows one hint: the numbers it can look at, then g (`◉ LOOK [2-13 g] lens`, or
`hole lens` at the hole; Help: "look through this star's lens"). After a pick, `[g] lens 3`
(`[g] lens 3 again` for a world already lensed). `g` opens the look's card on the Plans panel and steps nothing: the lens, the
costs on both clocks and in free mass, and every reason; the bar then offers only `[y] take it (final)`
and `[x] back out`. D-201: when the look has speeds the card lists them, one row each with its key
(`[1] fast`, `[2] Design`, `[3] slow`), ship time, Earth time and free mass, the open one marked `▸`;
`1` `2` `3` (or `f`, `s`) switch while it is open (the bar offers the other two), so a look's key typed as a line (`3gf`) opens its card on that speed, and `g` opens on Design, or on the
slow speed then the fast if Design is not affordable (`screens_test hopSpeedCard`; `loop-test
hopSpeeds`). `G` at a star the same. `y` or Enter steps the key shown (`<n>g`, `<n>gf`, `<n>gs`); `x` or Esc backs out; any other key
closes the card and does what it does. These are UI states only: the kernel's actions and the run
record use the chosen speed's key. After the look the world stays picked
and the screen says where the results are (the Bridge's "while away" line; the world's card on the
Chart; the Log). A lensed world is marked `◉ lensed · the Sun, Earth year 4` under its row on the
Chart and the Plans lists and `◉ lensed through the Sun's lens, Earth year 4: S/N 7.2e9` on its card
(`screens_test lensBar`, `lensCard`, `lensed`; `loop-test lensFlow`).

## The deep survey (D-196)

`G` (kind `deepsurvey`) is the lens look made into a tour; its cost is the whole tour.

**At a star** (keys `G`, `Gf`, `Gs`): every world on the chart not yet lensed through this lens, in
nearest-neighbour order over their directions (observe survey.tourOrder, a heuristic), each leg
priced at the chosen hop speed (`actions.shortLegAt` via `actions.surveyPlanAt`, falling back to the
conserve-mass profile when a leg's hop speed would exceed the profile's `cruiseBeta`), each stop
held as long as its reading needs (a single look's hold), then the flight back. The card lists the
stops in order with what each adds
(`first look at its air` or `sharper`), the worlds skipped (already lensed here), the totals and
the radio line. The step runs the tour as rests on the line (crew cards may stop it; the stops read
so far are kept and logged as looks). Events: `deep_survey` at the start, one per stop and at the
end.

**At the hole** (keys `G1` `G2` `G3`): a blind sweep of the stars the ship knows, not the worlds it
knows. With no corona a dark lens finds a star's habitable zone in its image plane in under a second
(observe survey.offImageDwellS: 0.0094 s at 100 ly, 0.94 s at 1,000 ly, OB-213), so the ship hovers
on the focal line of every FGK star the catalogue holds within a radius, 2.69 AU out, hopping
between them. The targets come from one function, `actions.catalogueStars(radiusLy)` (today the
disc model, `universe.canonDisc` × the FGK share 0.20; it will read the REACH catalogue when that
lands). The presets trade time against mass and reach:

| Key | Radius | Hop speed | Stars | Tour (estimated) | Ship y | Earth y | kg |
|---|---|---|---|---|---|---|---|
| `G1` | 300 ly | 0.01 c | 46,036 | 1,826 AU | 3.8 | 3.8 | 921 |
| `G2` | 1,000 ly | 0.005 c | 1,339,732 | 9,828 AU | 56.6 | 56.6 | 13,397 |
| `G3` | 1,000 ly | 0.01 c | 1,339,732 | 9,828 AU | 41.0 | 41.0 | 26,796 |

Tour length: observe survey.nnTourLengthEstimate (0.8905 √(n · 4πr²) plus out and back). Each hop
costs the photon drive m_eff · 2 atanh β (survey.hopMassKg), never the 0.9 c cruise floor a leg
costs elsewhere; each star costs the settle floor (10 minutes, Design); the sweep's whole Earth time
costs the hover. The light read at each star left it when the sweep passed that star (the sweep goes
round the sky in longitude about the hole, `truth.sweepAt`). `GameState.sweeps` ([`SweepDone`]
`{lensAt, radiusLy, done, checked, found, signs, lifeChecked, from, shipYears, earthYears}`) records
how much of each sweep is done, the stars it has checked, the living worlds' signs counted, the
worlds it kept, and (for the voyage lens) where the ship was and its two clocks when the sweep began
(a continued sweep keeps them); a wider sweep's progress covers a narrower one (`actions.sweepDone`,
`step.widerDone`).

The sweep is a general scan, minds first (D-209, Mark 2026-12-17; `step.sweepRun`,
`truth.lensSweepWith(..., true)`): it reads every sign its settle reads — oxygen or oxygen with
methane, a red edge, CF4 (weighed by faded `IndustrialGas`), and CFC-11 (`ShortLivedGas`, observe
0.7.0) — never the planet alone, and never night lights or radio (those need a single look). Every
world showing makers' gases is kept on the chart with all its records (its technosignatures join the
radio ledger as candidates); a living world is kept on the chart when it is within
`truth.sweepLifeChartLy` of the hole (100 ly, Design), and every living world read is counted by the
signs it showed (`SweepDone.signs`). Where life is common that is thousands (seed 7, select: 13,423
living worlds within 300 ly, 537 of them within 100 ly), more than a chart or a step can carry as
beliefs, so the rest are counted, not charted. Over the measured catalogue every star whose worlds
can ever hold life is populated (`lab_source.lifePossible`); beyond the catalogue's edge (326 ly of
Sol) the far field holds only makers, so a sweep's living worlds come from the catalogue. The galaxy
estimate learns from all of it (`step.sweepEvidenceOf`, `knowledge.learnAllWith(..., true)`,
`SweepEvidence` with `general: true`, `finds`, `signs`, `signNulls`, `nulls`, `kept`): each makers'
find by its own records, each counted living world by η · (its signs' rows shown, the others' absent,
no gas), a null among the stars whose life it could read (`SweepDone.lifeChecked`, `signNulls`) by
1 − η · (1 − Π over the signs of (1 − row)), and a null beyond the catalogue's edge (`nulls`, where
the disc model draws only makers) by the faded gas row alone (gas-only outer nulls); charted sweep
worlds are excluded from census learning (`galaxy.worldsLearned` still counts worlds only).

A crew card **pauses** the sweep (`step.sweepOutcome`, `step.pauseSweep`): the share flown is
charged pro rata, the ship enters the card (`decision`), and `step.pauseSweep` appends one more
option last (`step.stopOption`), id `stop_sweep:<key>` (the preset it paused, e.g. `stop_sweep:G2`;
`step.pausedSweepOf` reads it back, so the pause lives in the card and the state holds nothing more),
labelled `"Stop the sweep here (N% swept)"`, whose badges say what it keeps and leaves. Answering
the card any other way (`step.answerCouncil`) resumes the sweep at once for the share left, at the
cost left (the same step; it may pause again at the next card). Taking `stop_sweep:<key>`
(`step.stopSweep`) ends the sweep there (moving no clock and spending nothing) and leaves the card
waiting without that option; once the card is answered, the stopped sweep is offered as `G<n>`
labelled `"Continue the sweep (98% left, 55.6 y)"` (`actions.sweepAction`) at the remaining share's
cost. Its events are kind `sweep` (the start, `"Sweep paused · 2% · 55.6 y to go"`,
`"The sweep resumes · …"`, `"The sweep stops here"`, `"The sweep is done"`,
`"The sweep ends at N%"`), each with its result line (`step.sweepResult`): the share swept and the
finds by kind, minds (makers' gases) first, then life, for the part and for the whole sweep. Its
yearly marks read `"sweep 12% · 49.8 y to go"`. The length and the cost are D-196's (D-209 item 3:
not rebalanced). Checked by `loop-test sweepOnlyGeneral`.

**In the TUI.** The bar shows one `[G] survey` in the ◉ LOOK group (its key opens the default: `G` at a
star, `G2` at the hole; D-209: a stopped sweep first, as `[G] continue the sweep (98% left, 55.6 y)`), and the Plans list shows that default with its totals. `G` opens the card on the Plans panel as `g` does (nothing steps): the
reasons, every preset's costs, and at the hole `[1][2][3] preset (now G2)`; `1` to `3` switch
preset, `y` or Enter takes it, `x` or Esc backs out. On the Chart a world with technosignature
records carries `◆ makers? candidate · CF4, CFC-11` (or `confirmed`) under its row.

## Canon's opening and the rogue black hole (loop-lab §1.7, D-192)

`make play` starts canon's opening (`SETUP=canon-$(DIFFICULTY)`, `DIFFICULTY=standard` by default, 24,000 years;
`SETUP=sol` the old start). The ship emerges 45 km/s × N from the Sun (3.6, 2.4 or 1.5 ly), at
the rogue black hole (`hole.ail`: 10 suns, spin 0.9, direction and throw timing from the main
game's `solar_departure`), and is thrown to Sol. `newGame` returns it docked at Sol with both
clocks moved by the throw (Earth years about the distance in ly, 4 hours aboard) and the first look done.
Events: `start` "Emergence", `hole` "The ship's records", `hole` "Thrown clear", `arrival`
"Arrival at Sol" (canon's greeting; "We lost contact <the throw in whole years> ago", "years ago" under the first labels), `hole` "The ship brings the news", then the look's.

The hole is destination `1` on the chart (kind `hole`, name "Rogue black hole", sure `strong`,
signals `records`, `lensed sky`; the worlds follow from `2`) wherever the ship is but at the hole,
priced by `burnProfilesForTarget` to where the hole will be one standard-cruise leg on (it closes
on the Sun at 45 km/s). Its profiles carry no prediction (`noPredictionReason` `no world`). On
arrival the ship is at the hole (`at` `hole`) and rests with it as it moves.

`View.hole` (Option[`HoleView`], only in canon's opening): `name`, `difficulty`, `massSun`,
`spin`, `speedKmS`, its place (`x` `y` `z` ly), `distanceLy` from the ship, `distanceFromSolLy`,
`passEarthYears` (N), `yearsToPass`, `seenBy` (the ship's records, the lensed sky astern, and
Earth's astrometry once the news has reached Earth and the confirmation could have reached the
ship), `earthConfirmed`. What canon says is seen; never the pass distance (D-68).

**The lens at the hole.** At rest at the hole, `<n>g` hovers on the hole's focal line opposite
world `n` (lens.darkLens, observe 0.4.1; D-196, Mark 2026-12-15: "a black hole is the galaxy's
observatory"). The observing radius is the top of what was a 90-day fall to the tide limit
(1.36e7 r_s, 2.69 AU); the gain does not depend on where on the line the ship is, so it does not
fall. Hovering there against 8.2e-3 m/s² is 709 m/s a day, which the photon drive pays at
m_eff Δv / c: 2.4e-6 kg a day (observe 0.6.0 survey.hoverDvPerDayMs, OB-210; lens.hoverKg). The
hold is sized by the reading, as at a star. The cost is the trip there both ways, the hold on both
clocks, and the hover's mass. The card shows the hover, the gain at 1 micron (1.17e12), the hold
and the S/N for an Earth twin, what it reads, the radio gain at the hydrogen line (5.5e6: a black
hole has no corona) and the hover's Δv and mass. On the line the dish hears the world that much
louder (evidence.lensRadio); its records join the radio ledger. Before D-196 the ship fell 90 days
down the line, flipped at 0.0214 c and climbed 90 days back.

**At N.** When Earth's clock reaches N the run ends (`earth_clock`, the text "the rogue black hole
passes the Sun") and `ChronicleView.fate` (Option[`FateView`]) says what became of Earth: `fate`
(`scorched`, `ejected`, `captured`; never `saved`, as no salvation path exists), `atN`, `passAu`
(the hidden pass distance, revealed), `kick` (Earth's velocity change over its orbital speed,
observe encounter.earthKickFraction), `chaotic` (a pass within 3 AU) and `lines`. Every ending of
canon's opening reveals the fate (`atN` false: the pass came after the voyage).

## The captain's years (D-209)

Canon: 100 years is the captain's lifespan, the captain's death ends the run, and the ship chooses
a successor the captain's legacy shapes (stapledons-design design-decisions 2025-12-06 and
2026-10-04; premise-and-loop). With ship life on (`step.baseState` passes `setup.life` to
`life.newLifeWith`), the captain's age raises
crew cards (`life.captainCard`, every number Design), before the state's and the library's cards and
after the mutiny warning and the birth council:

| Card | When | Speaker | Options |
|---|---|---|---|
| The captain turns 50 / 70 / 90 | the year step the age is reached (the portrait's stages), once each | the counselor | a feast in the Commons (all +, garden −4 %), a testament for the Archive (archive and founders +, Archive trust +4 %), mark it on watch and work on (engineering and navigation +, habitation −, counselor −5) |
| Who comes after the captain | from 60, again 20 years on while no one is named | the counselor | name the pilot and train them (navigation +, engineering and maintenance −), train a ship-born apprentice (ship-born +, navigation's and engineering's founders −; D-213), leave it to the ship's vote (all +, counselor −5) |
| The captain's sight / memory / heart | from 75, every 8 years (sight until 83, memory until 91, then the heart) | the medic | build the captain's care into the infirmary (400 kg of free mass, infirmary +, medic +5), let the Archive keep the captain's watch (navigation −, Archive trust +4 %), tell no one and carry on (all −, medic −10) |

Each option's badges say what it does before the key (D-21). None moves a clock or the end age. A
named successor is kept (`Life.successor`), and when the captain dies the ending's text names them.

## Endings (limits)

The run ends when the captain's age **reaches** `Setup.endAge` or Earth's clock **reaches**
`Setup.earthClockYears`, equality included, whatever moves the time: a wait, a survey's stay, a
hold or a jump. A wait or survey that would pass a limit stops at it; one that lands on it exactly
ends the run there (seven ten-year waits from 30 end at exactly 100: `captain_died`). A jump whose
arrival reaches a limit exactly ends at that limit, with no arrival. Tie rule: when both limits are
reached at the same moment, the captain's death comes first (`captain_died`). The age compared is
the captain's age as every Event shows it (`30 + shipYears`). Checked by `loop-test
limitsEndExactly` (exact, just short and just past, for waits, a survey and a jump, both clocks).

With ship life on, a **mutiny** ends the run too (`mutiny`): unrest (the share of adults whose
trust in the captain has fallen) at 35 % raises a warning card that names its cause; at 50 %, two
ship years or more after a warning, the crew take the ship at that year step (`loop-test
mutinyEnds`).


| Field | Meaning |
|---|---|
| `key` | What the player types |
| `kind` | `plan` `commit` `cancel` `choose` `survey` `wait` `study` `stare` `lens` `deepsurvey` `holewatch` `chart` `ask` `end` |
| `label` | Short words, no numbers |
| `target` | World id for plan/commit (`Sol` for home); decision id for choose/survey |
| `choice` | Burn profile id (`conserve_mass`, `standard_cruise`, `relativistic_push`) for plan/commit; option id for choose/survey |
| `cost` | `Cost` (below), every number a sim field |
| `reasons` | Facts for the card (text) |

`Cost`: `shipYears`, `earthYears`, `massKg` (negative when the action gains mass: a rest's drive energy, a decision option's mass), `lightAgeOnArrivalYears: Option[float]` (how old
the light this choice is based on will be on arrival). Costs are never summed into one number.

## Event

Every event carries the clocks at the moment it happened, so the time ribbon can be drawn
from events alone.

| Field | Meaning |
|---|---|
| `shipYears` | Ship (proper) years since leaving Sol |
| `earthYears` | Earth years since leaving Sol |
| `captainAge` | Captain's age (30 + shipYears) |
| `newestLightYears` | The Earth year whose light is the newest reaching the ship |
| `sentYears` | For light-cone news: the Earth year it was sent; `None` otherwise |
| `kind` | `start` `plan` `commit` `mark` `news` `reply` `decision` `answer` `arrival` `hindsight` `survey` `observe` `wait` `bask` `study` `stare` `lens` `deep_survey` `sweep` `signal` `crew` `ask` `voice` `hole` `chart` `ending` |
| `title`, `text` | Short words |
| `needsDecision` | True on the event a jump stopped at |

Marks are monthly on legs up to two ship years, yearly on longer legs, and every leg has at
least one; a wait marks each whole year (see "Waiting"). `news` is the newest light from Earth at a mark (Earth's feed for that week, dated
by `sentYears`); it is absent when no new week of light arrived. `reply` is Earth's answer to
the course the ship sent home at commit, received when its light reaches the ship.

## Voices (A2; loop-lab §6.3)

`v` (kind `ask`, label "Ask the Archive") is legal in every phase but the end and moves no clock.
With a question (`stepVoice(s, "v", Some(q), reply)`) it adds an `ask` event (the question) and a
`voice` event (the words heard); with none the question is "What do you see?". Answering a crew
card adds, after the `answer` event, a `voice` event in its speaker's words. `View.spoken` is the
last voice heard: `SpokenView{speaker, name, emotion, text, via, damaged}`; `via` is `live` or
`offline`.

What is heard is decided by the kernel alone. `voiceFor` gives the client a `VoiceAsk{purpose,
speaker, name, emotion, question, context: [VoiceField], offline, maxChars}`: the request's purpose
(`archive`, `crew_reply`), the facts it may use (ship years aboard, Earth years since departure,
where, legs flown, the newest news, the crew line; for a crew reply also the matter, what the
speaker asked, what was decided and how they take it) and the offline line, picked by seed and
input count from `voice.archiveOffline()` or `voice.crewOffline(reaction)`. A client may send the
ask to the `ai/` service and hand back a `VoiceReply{text, via}`. The kernel hears the reply only
if it parses as an emotion-marked line (sim/markers.ail), has no figure, fits `maxChars`, has no
out-of-world wording (ai/reply.ail's list) and names none of the run's secrets (`truth.secretPhrases`).
Otherwise the offline line is heard with `damaged: true` ("transmission damaged", archive-voice.md
§4). No reply (no key, no `AI_LIVE`, no network, a timeout, a key pressed while waiting) hears the
offline line, undamaged.

## View

| Field | Type | Meaning |
|---|---|---|
| `kernel`, `setupId`, `seed` | | Identity of the run |
| `destRank` | string | How the chart ranks its destinations (`Setup.destRank`): `interest` or `kind`. JSON `dest_rank`. A client shows the chances the order reads: the TUI's Plans rows add the chance of minds when it is `interest` |
| `phase` | string | See Phases |
| `clocks` | `Clocks` | `shipYears`, `earthYears`, `captainAge`, `endAge`, `earthClockYears`, `earthYearsLeft`, `newestLightYears`, `newestLightAgeYears` |
| `ship` | `ShipView` | `at`/`atName` (empty in flight), position `x y z` (ly), `distanceFromSolLy`, `freeMassKg`, `startMassKg`, `water`, `garden`, `cohesion`, `archiveTrust`, `signalIntel`, `calibration` (0..1), `legsFlown`, `radiatorK`, `hotRadiatorsAt`, `baskKgPerYear`, `baskedKg` (see "Basking") |
| `needs` | `NeedsView` | finder.shipNeeds: ranked resource tightness, the tightest, the crew's need |
| `candidates` | [`CandidateView`] | Listed while `docked`, `planned` or `survey` (empty in a `decision` and once `ended`). The chart: world, host, name, kind (`techno` `bio` `hz`), sure, snr, distance, light age now, signals (the quantities detected; D-196 adds `technosignature: candidate` or `technosignature: confirmed`), belief now, `livingNow` (chance of any living state in the ship's belief now, `strategy_decisions.livingProbOf`), `techNow` (chance of minds, `techProbOf`), `ageNote` (D-193: what the star's published age does to the chances, where it matters, e.g. `young star, 1.1 Gyr: too young for complex life`; at most 52 columns; `""` otherwise; from the estimate, never the hidden age; JSON `age_note`), three `ProfileView`s, and `lensed` ([`LensedView`], the ship's own lens looks at this world, oldest first: `earthYears` when done, `lens` (`the Sun`, a star's name, `the hole`), `at` (where the ship rested), `snr` (the best S/N of the look's lensed records; 0 too faint), `radio` (focused too, a dark lens); JSON `lensed` with `earth_years` `lens` `at` `snr` `radio`; see "The lens look") |
| `home` | Option[`CandidateView`] | The leg home (kind `home`, keys `hc hs hp`), when away from Sol (also listed, keyless, during `survey`) |
| `plan` | Option[`PlanView`] | The chosen, uncommitted plan |
| `decision` | Option[`DecisionView`] | The decision the captain must answer (phase `decision` or `survey`) |
| `cruise` | Option[`CruiseView`] | In flight (stopped mid-leg) |
| `hindsight` | Option[`HindsightView`] | The newest arrival's report: the light at commit, the prediction frozen at commit, what was there, and `biosphere` (below) |
| `legs` | [`LegView`] | Legs flown |
| `recent` | [`Event`] | The last 60 events |
| `actions` | [`Action`] | Same as `legal(s)` |
| `ending` | Option[`ChronicleView`] | Once ended: kind (`captain_died`, `earth_clock`, `ended_at_sol`, `mutiny`), legs, stars visited, totals, every hindsight, and `universe` (`UniverseView`, below); in canon's opening `fate` (`FateView`, see "Canon's opening"). Facts only, no score |
| `hole` | Option[`HoleView`] | Canon's opening only: the rogue black hole as the ship knows it (see "Canon's opening") |
| `stretch` | Option[`StretchView`] | The last stretch of time a step moved (`commit`, `choose`, `survey`, `wait`, `stare`, `lens`, `deepsurvey`): `kind`, the clocks `from…`/`to…`, the time passed (`shipYears`, `earthYears`, the kernel's own clock readings subtracted), `newsReceived`, `repliesReceived`, `newestSentYears`. Kept until the next step that moves time; the Bridge's "while away" line |
| `crew` | `CrewView` | Ship life (L2): `on`, `total` aboard, `births`, `deaths`, `birthPolicy` (`encourage` `hold` `restrict`), `birthRate` (the policy's births a year per 1,000 adults aged 20 to 44) and `moodBirthRate` (what the people's mood lets through now: the policy's rate × the calm share × the trusting share, crew_core 0.7.0), `calm` and `trusting` (shares), `unrest` (per mille), `warned`, `growthMassKg` (the drive mass the people beyond the founders cost, 70 kg each, RES-43), `shipborn`, `oldest`, `cohorts` (per department: `headcount`, `mood` and `trust` as band counts, `pressure`, `shipborn`) and `faces` (the five officers: role, name, department, age, emotion, trust, generation). `on` false: the rest is zero |
| `galaxy` | `GalaxyView` | The ship's estimate of how crowded the galaxy is (D-187): `radiusLy` (3,000), `habitableWorlds` within it, `livingShare` (an unseen habitable world's chance of life now), `livingExpected`, `mindsExpected` (means), `noMindsChance` (none with minds now), `worldsLearned`, `arrivalsLearned`, `mindsTrail` (`mindsExpected` after each change of the estimate, oldest first, the prior's first; JSON `minds_trail`). From the ship's knowledge alone: the literature's prior (Sandberg, Drexler & Ord 2018, via `sunholo/worlds` `ensemble`) weighted by the fair census worlds and arrivals it has seen; the Bridge's `◎ minds` line, whose sparkline is `mindsTrail` |
| `finds` | [`FindView`] | loop-real-chart M5: every world the ship holds a belief about and knows the place of (see "The finds and the chart"); JSON `finds`, left out when empty |
| `voyage` | Option[`VoyageView`] | Always present (`Some`) in `observe`: the route, the sweeps and the lens looks so far (see "The voyage"); JSON `voyage`, left out when None |
| `biology` | `BiologyView` | D-190: `here` (the kind of life the ship can study where it rests: `microbial`, `complex`, `remnant`, or ""), the share learned of each kind (0..1), `studyYears` (see "Studying a living world") |

`DecisionView.speaker`: Option[`SpeakerView`] (`role`, `name`, `emotion`, `words`): who raised a
crew card and what they said; each option's `badges` carry what it does to the people and the
stocks before the key (`[engineering +14 trust] [Isha Rao -10 trust] [hold births: 29 a year]
[1,960 kg of drive mass a year]`).

`ProfileView`: `key`, `kind`, `label`, `cost`, `cruiseOneMinusBeta`, `cruiseGamma`,
`earthPerShipYear` (the leg's Earth years over its ship years, the two `cost` fields divided; 0 when
the leg takes no ship time),
`affordable`, `massReserveFraction`, `predicted` (`exact` or `none`), `noPredictionReason`,
`arrivalBelief`, `livingAtArrival`, `techAtArrival`, `offer`.

`HindsightView.biosphere`: Option[`BiosphereView`] (D-194; loop-lab §1.8), the life found at a living
world, present only in an arrival's report (D-68: nothing of it is in any View before the ship is
there; `loop-test biosphereHidden`). `key`: the content key, ten closed buckets joined by `|` (star
class, stage, energy, colour, realm, biome, body, flight, signal mode, script); `buckets`: the same as
(field, value) pairs; `lines`: the report's description, each at most 48 columns; `traits`: every trait
as `TraitView{key, value, label, source}`, label `Known` (physics, Earth's record) or `Speculation` (a
design value). Drawn by `sunholo/biosphere` from the world's physics with uniforms keyed by the seed
and the world id (`sim/loop/biosphere.ail`, called only by `truth.ail`). `schema`: the trait schema id
(`biosphere-0.1.1`), which a picture key prefixes (`picture.BioKey`). JSON key `biosphere`.

`UniverseView` (only in the chronicle): `mode` (`select`, `pure`, `dial`), `name`, `drawIndex`
(select: the draw accepted; pure: 1; dial: 0), `oneInN` (select: draws per accepted universe on
average; pure: 1; dial: 1 over the prior chance of a universe this kind to minds or kinder),
`acceptanceProb`, `accepted` (whether the selection setting accepts this universe),
`luckOverMedianDex`, `expectedFound`, `expectedEnded`, `expectedLate` (the setting's expected
counts within `sectorLy`), and `lines` (the same facts as sentences of at most 76 characters).
JSON key `universe` with snake_case fields.

`BeliefView.p` is eight probabilities in the order sterile, microbial, complex, pretech,
technological, remnant, transcended, ecocide.

## The finds and the chart (loop-real-chart M5, D-200)

Mark, 2026-12-17 (D-200): *"the chart can list every find with the chart UI"*. A deep survey's sweep
at the hole finds hundreds of worlds; the chart's twelve destinations cannot show them.

**`View.finds`** (`view.findsOf`) lists every belief the ship holds whose position it knows, from its
own records only (D-68). They are in the chart's own order (`Setup.destRank`), the banded interest
order in every canonical setup.
Each is a `FindView`:

| Field | Meaning |
|---|---|
| `world`, `host`, `name` | Ids and the readable name (`actions.worldNameIn`) |
| `kind`, `sure` | As on the chart: `techno` `bio` `hz`; `strong` `hint` `none` |
| `hostClass` | `FGK` or `M` |
| `via` | How the ship came to know it, the first that holds: `arrived` (the ship was there), `swept` (kept by a deep survey's sweep), `lensed` (a lens look), `heard` (radio: leakage or a beacon), `imaged` (looked at from rest) |
| `signals` | The quantities detected (`actions.signalsOf`, as `CandidateView.signals`) |
| `distanceLy`, `fromSolLy` | From the ship now, and from Sol |
| `lightAgeYears` | How old the newest light from it is now (Earth years) |
| `livingNow`, `techNow` | The ship's chances of life and of minds now |
| `chart` | Its key on the chart (`CandidateView.index`), or 0 when it is not a destination |
| `found` | Option[`FoundView`]: what the ship's arrival found there (see "What arriving found"); None where it has not arrived |

JSON: `world host name kind sure host_class via signals distance_ly from_sol_ly light_age_years
living_now tech_now chart`, and `found` (`life minds label title earth_years`) when there is one.

**What arriving found** (Mark, 2026-12-17: *"when we visit a planet and see its
reality, does the star chart etc update so we know e.g minds % go to 0 when we know there isn't - and
we get an icon saying we visited?"*). `FindView.found` is read from the ship's own arrival report
(`HindsightView.actualState`, what close-range imaging and spectra showed in orbit; D-68: nothing
more), `view.foundOf`:

| Field | Values |
|---|---|
| `life` | `found`: a living biosphere was seen (microbes, complex life, minds with or without technology, the life among remnants, the world the departed left); `none`: none seen (sterile, or ended in ecocide) |
| `minds` | `found`: minds were seen (pre-technological or technological); `gone`: only their end was seen (ruins, an ecocide, a departure); `none`: none seen |
| `label`, `title` | The report's words (`actualLabel`, `outcomeTitle`) |
| `earthYears` | The Earth year of the arrival |

"None seen", not 0 %: the column says what the ship saw, not a probability. The TUI shows it in the
row's life and minds columns (`✓ found` / `none seen`; `◆ found` / `gone` / `none seen`), marks the row
`◎ visited`, counts the visited on the strip (`◎ visit`), draws them on the destinations' plot (`◎`,
at 100 % where life was found), and a picked visited find shows both, labelled: *what arriving found*
and *the light says now* (the ship's estimate from the world's light, unchanged). The ship's galaxy
estimate already learns from arrivals (`GalaxyView.arrivalsLearned`) and is unchanged.

**The voyage** (`View.voyage`, `VoyageView`; Mark, 2026-12-17: *"I guess we need a way to track the
ships route over time to get an idea on what we have surveyed or not"*), from the ship's records
only: its legs, its arrival reports, the hole's record, its sweeps and lens looks, the places of the
worlds it knows. Positions in ly from Sol, the catalogue's frame.

| Field | Meaning |
|---|---|
| `stops` | [`StopView`] in order: the opening (`emergence` at the hole and `thrown` to Sol, or `start` at Sol), each arrival (`hole`, `home`, `world` with its `found`), then a leg under way (`bound`, at its planned arrival). Each with `world`, `name`, `x y z`, `shipYears`, `earthYears` on arrival (the leg's clocks plus any hold answered in flight, which the report's Earth year shows) |
| `sweeps` | [`SweepView`]: `lensAt`, where it began (`x y z`: the hole as it was then), `radiusLy`, `done` (share of the sky, in longitude about the hole), `stars` read, `kept` worlds, `living` worlds counted, and when it began (`shipYears`, `earthYears`) |
| `looks` | [`LookView`]: each lens look and deep-survey look: `world`, `name`, `lens`, `lensAt`, `snr` (0: too faint), `radio`, both clocks, and the world's place (`placed`, `x y z`) |
| `studyYears` | Years spent studying life from orbit |
| `finds` | How many finds (`View.finds`) |

JSON `voyage`: `stops` (`kind world name x y z ship_years earth_years found?`), `sweeps` (`lens_at x y z
radius_ly done stars kept living ship_years earth_years`), `looks` (`world name lens lens_at snr radio
ship_years earth_years placed x y z`), `study_years`, `finds`.

**The interest order** (Mark, 2026-12-17: *"sort the list of destinations be interesting? obviously
chances of minds etc top"*; `types.interestBefore`), one order for the chart's destinations
(`actions.refreshOptions` takes the first `maxCandidates`) and the finds list (`K`, *most interesting*).
One key comes before all the rest (`Interest.visit`, in both orders below): a
world where arriving found minds first, then every world not arrived at, then the worlds where none
were seen. A destination is never a visited world, so it changes only the finds list.

1. a heard technosignature or leakage first (`kind` `techno`);
2. the chance of minds in the ship's belief now (`techNow`), highest first;
3. the chance of life in the ship's belief now (`livingNow`), highest first;
4. nearest the ship first; 5. the world id.

Only the ship's beliefs (D-68), the same numbers the rows show (life %, minds as *1 in N*), compared
exactly: no weight, no sum, nothing that depends on evaluation order, so the strict VM and the
interpreter give the same list.

**D-214, the banded order** (`destRank` `interest2` in every canonical setup; `types.interestBeforeIn`).
The unbanded `interest` order above remains available to unrecorded fixtures.

1. a heard technosignature or leakage first;
2. the chance of minds **by band**, highest first: factor-of-two bands of the figure the row shows
   (*1 in N* banded at 10,000 × 2^k: [5k, 10k), [10k, 20k), [20k, 40k), …; a percentage at 1, 2, 4,
   … 64 %; under one in a million one band; an exact zero another);
3. within a band, nearest first in **5-ly steps**; within a step the **named** stars (a common name,
   `types.namedStar`) before catalogue numbers (`Gaia DR3 …`, `CNS5 …`, `HIP …`), then nearest;
4. the chance of life as shown; 5. the world id.

All integer arithmetic on the displayed figures and one floor of the distance. Seed 7 at Sol on the
real sky: Mu Cassiopeiae (1 in 8.9k) still leads; Alpha Centauri B (4.3 ly, 1 in 15k) leads the
next band instead of sitting at #23 behind far stars a digit likelier.

**`@<world>`** (kind `chart`) puts a find on the chart while docked or with a
plan. One legal action stands for every find: its `key` is `@`, and `step` takes `@` followed by a
world id. It moves no clock and spends nothing. The find must be one the ship could go to: a belief
with a known position, at least 0.5 ly away and not visited (`actions.chartable`); anything else is
refused. `actions.refreshOptions` keeps the twelve ranked destinations and adds the finds put on the
chart after them, oldest first, numbered on (`13`, `14`, …, or from `14` when the hole is `1`), while
the ship could still go there; their burns are priced like any destination's, so `<n>c/s/p` and
`<n>g` work on them. The newest six are kept (`state.chartedMax`); `@` of one already there moves it
to the newest. One event, kind `chart`: *"On the chart as 13: Gliese 1061"*. A deep survey's tour
covers the ranked twelve only. `GameState.charted` holds the list.

**In the TUI the chart is a window onto a query** (`screens.ChartQuery`, UI state only: every key is
recorded in the key log, D-7, and none reaches `step` but `@`). The lens bar heads the Chart:
`destinations` (the chart's own keys `1`..`n`, as before), `every find`, `heard` (radio and
technosignatures), `lens & sweep`, `arrived`, each with its count, and
`voyage` (its stops' count): a summary of what has been searched, two top-down braille maps (the
route at true scale, the stops numbered as the table, the worlds looked at by lens `◉`, the ship `▶`;
the reach, Sol at the centre on a √ scale, each sweep's circle dense where it has swept and dotted
where not), then every stop, sweep and lens look in Earth's order with both clocks. A finds lens shows the query line
(order, kind, host, distance, search, rows left of all), a √-distance strip binned by count (one row
each for minds, life and HZ; a digit per column, `+` past nine, `·` none; the scale in light-years
under it), then one row per find: its number, the kind's glyph (◆ minds, ● life, ○ HZ, the chart's
colours), name, distance, the light's age, (72 columns and up) the chances of life and minds, how
it is known (◎ arrived, ⊙ swept, ◉ lensed, ≈ heard, · imaged, the footer's icons) and `▶n` when it
is on the chart as `n`. The picked find opens three lines under its row: how it is known, the host
class and distance from Sol, what was seen, and what Enter does. At 150 columns and up a picked find
on the chart has its reason card beside the list. No judging words: the row shows what the
instruments recorded and how old the light is.

A find's number is its row in the filtered, ordered list, not its row on the page, so a key log
replays the same whatever page was shown.

## The TUI's keys

Every key is a keyboard key and a button in the tap bar (`screens.barItems`, `barNav`; the phone's
pad adds ⇡ ⇣ for PgUp and PgDn and a number pad). No key is used twice.

| Key | Where | Does |
|---|---|---|
| `b` `m` `o` `f` `r` `i` `l` `j` `?` | anywhere | Bridge, Chart, Plans, Crew, Timeline, Hindsight, Log, Notes, Help |
| ← → (Tab) | anywhere | The previous and next panel |
| Esc | anywhere | The Bridge (while typing: drop the text) |
| digits | Chart (destinations), Plans, Bridge | Pick star `n` (digits typed together: `1` `2` is 12; a pause ends the number) |
| digits | Chart, a finds lens | Pick find `n` in the list as shown |
| digits | a decision or survey | Answer option `n` |
| ↑ ↓ | anywhere but a finds lens | The previous and next star |
| ↑ ↓ | a finds lens | The previous and next find |
| Enter | a star picked | Its reason card on Plans |
| Enter | a find picked | Its card on Plans when it is on the chart; else `@<world>` puts it there, then its card opens |
| `h` | away from Sol | The leg home |
| `c` `s` `p` | a star picked | Plan its Conserve, Cruise or Push burn |
| `g` | a star picked | Its lens look's card (`<n>g`, `f`/`s` for a speed where offered) |
| `G` | at the hole | The deep survey's card (`G1`..`G3`) |
| `y` `x` | a plan or card open | Commit (final), cancel |
| `w` `W` | at rest | Wait a year, ten years |
| `z` `Z` | at a living world | Study a year, ten years |
| `d` `a` | at rest | Listen a day, 30 days |
| `e` | at Sol | End the voyage |
| `v` | at rest | Ask the Archive (type the question, Enter) |
| `k` | anywhere | Open the Chart on its finds (`every find`); on the Chart, the next lens |
| `V` | anywhere | The Chart's voyage lens; on it, back to the destinations |
| `K` | Chart | Order the finds: most interesting (the interest order, a new game's default), kind, nearest, newest light |
| `F` | Chart | Kind: all, minds, life, HZ |
| `H` | Chart | Host star: all, FGK, M |
| `D` | Chart | Within: all, 20, 59, 100 ly, beyond 100 ly |
| `/` | Chart | Search a name or catalogue id (type, Enter; with a search set, `/` clears it) |
| `K` `F` `H` `D` `/` | elsewhere | The same, opening the Chart on its finds |
| PgDn PgUp | a panel taller than the terminal | The next and previous page (the shell's own: never recorded, never an input); a key that picks a find turns to its page |
| `t` | anywhere | The watch tick: off, month, year |
| `n` | anywhere | Write a note (into the run file, not the game) |
| `q` | anywhere | Quit (the run is saved) |

## Run record (L0c)

NDJSON. Line 1 is the header with all seven keys in the order shown, then one line per input:

```
{"kind":"header","seed":7,"kernel":"loop-kernel-0.4.0","rules":"dca344edc1e8b667","setup":"sol","universe":"select","stars":"embedded"}
{"kind":"input","key":"3s"}
{"kind":"input","key":"y","note":"pushing feels wrong here"}
```

Only canonical setups are recordable (D-224). `runFor` resolves `setupFor(setup.setupId)`, applies
the chosen universe and catalogue, and requires equality with the supplied Setup. An unknown
id or any other difference yields
`Err("not a recordable setup: <setupId> differs from setupFor(<setupId>) in <field list>")`.
The header always includes `universe` and `stars`; the rest of the setup is derived from its id.
Notes never reach `step`; a run replays identically with or without them.

`decodeRun` checks both kernel and rules fingerprint before reading universe, stars or inputs.
Missing rules count as `none`. A different kernel or rules fingerprint yields the message from
`record.refusalOf(kernel, rules)`:

> recorded on loop-kernel-0.3.0 (rules a043fdc7059280cf); this build is loop-kernel-0.4.0 (rules dca344edc1e8b667): the loop lab replays only runs from its own kernel (D-224). Its transcript (.md) still reads as played.

`loop_play` checks the record first in replay, step and adopt, before reading keys or choosing a
catalogue. A direct replay refused at that check prints `play-replay: <file>: <message>` to stderr
and exits 3. A genuine replay mismatch exits 1. GNU Make exits 2 for either failing recipe.
Step prints a JSON error and exits 1; adopt prints its diagnostic to stderr and exits 1.
The voice corpus prints a rejected run's diagnostic and skips it.
`loop_play` also validates `STARS` before any asset read: only `reach-100pc-4` (default) and
`embedded` (32-star test sky) are accepted (`catalogue.catalogueKnown`); any other value
(including empty) prints `loop_play: STARS=<id> is not a star catalogue: reach-100pc-4 (default) or embedded (32-star test sky)`
to stderr and exits 2 (`catalogue.catalogueRefusal`).

The run record is authoritative for the simulation. The TUI's key log (`<run>.keys`) only replays
what the person saw, and `loop_play --entry step` resumes from it only when it reproduces the
record byte for byte: a missing key log is rebuilt from the record's inputs (each note, then its
key), a key log that disagrees is refused, a transcript (`<run>.md`) the resumed run does not
reproduce is never written over, and a refusal writes nothing (eval F1; `make loop-step-recovery`).

| Function | |
|---|---|
| `record.runFor(seed, setup, inputs: [Input]) -> Result[Run, string]` | Construct a checked canonical record |
| `record.headerLine(seed, setup) -> Result[string, string]`, `record.inputLine(i: Input) -> string` | Encode, checking the setup for the header |
| `record.encodeRun(r: Run) -> string`, `record.decodeRun(text) -> Result[Run, string]` | Whole file |
| `session.runLines(s: Session) -> Result[[string], string]`, `session.runText(s: Session) -> Result[string, string]` | Checked header, accepted inputs, pictures, cues and trailing notes. Both propagate the same setup error; text ends with a newline |
| `session.kernelAgrees(s: Session, text: string) -> bool` | Checks that a decoded run replays on the session's catalogue to its View with zero refusals |
| `record.replay(seed, setup, inputs: [Input]) -> Replayed`, `record.replayIn(seed, setup, cat, inputs) -> Replayed` | Unrecorded replay, also for quiet crew and overridden Setup fields: `{ state, events, refusals }`. Every input is stepped in order; a refused input leaves the state unchanged and is listed |

`Input = { key: string, note: Option[string], ask: Option[string], reply: Option[string], via: Option[string] }`
(A2: the question asked with `v`, and the words a voice said with the input, as recorded; replay hands
them to `stepVoice`, so a run with live voices replays offline byte for byte):

```
{"kind":"input","key":"v","ask":"What do you see?","reply":"{curious} A pale star ahead, Captain.","via":"live"}
```

With live voices the TUI's key log carries every voice as its own line after its key: `<voice {"text":…,"via":"live"}>`, or `<voice offline>`,
so `make play-replay` replays it the same way.

`Run = { seed: int, kernel: string, rules: string, setupId: string, universe: string, stars: string, inputs: [Input] }`.
`record.universeKnown(u)` says whether a universe mode is valid.
`record.setupFor(id)` maps a header's setup id back to a `Setup` (`sol`, `canon-standard`, `canon-hard`, `canon-harshest`, `test-dilemma`).
Also: `record.input(key)` and `record.noted(key, note)` build inputs; `record.replayRun(r: Run) -> Result[Replayed, string]`
replays a decoded file in its header's universe on embedded stars; `record.replayRunIn(r, cat)`
does the same on the supplied catalogue. An unknown setup id or a catalogue mismatch is an error.
`record.replayDigest(r) -> string` is the byte witness
the replay check compares (whole final state, final View, every event and refusal). `view.encodeView(v) -> string`
is `encode(viewJson(v))`. Lines of any other `kind` are skipped by `decodeRun`, so later slices can add lines.

**Kernel version and rules pin (LL-21, D-224).** Every outcome change increments `n` in
`loop-kernel-0.n.0` in the same commit, then requires a new `rulesFingerprint()` literal
from `make loop-rules-print` and a refresh of the affected goldens and recording fixtures.
`rulesPinned` checks the first 16 hex digits of SHA-256 over three embedded replay probes' final
Views, events and refusals: a Sol game and a canon game at seed 7, and seed 9's opening beacon heard
again. Runs from before 0.4.0, where a beacon was a coin flip, are refused. `make loop-rules-bump`, part of `play-quick` and `ci-loop`, compares
both committed literals at HEAD and its merge base with `origin/play/loop-lab`. Under CI it
fetches missing history and fails if the base remains unavailable. A local run with no target ref
may skip. Repeat the guard at committed HEAD. Neither the probe nor the guard proves unvisited
hunt, landing, counsel or real-sky outcomes. Those changes also require the version increment,
new pin and their named checks.

## Pictures of worlds (D-193, loop-lab §4.2)

`HindsightView.look: Option[WorldLookView]` is what the ship records of the world in orbit at an
arrival (never before one; canon living-worlds.md §1): `world`, `name`, `host`, `starTeffK`,
`starRadiusSun`, `starMassSun`, `starLuminositySun`, `starAgeGyr` (None until the star-age work),
`orbitAu`, `radiusEarth`, `periodDays`, `rocky`, `insolationEarth`, `teqK`, `tidalLockGyr`, `state`,
`oxygen`, `methane`, `redEdge`, `source` (`catalogued` `synthesised` `cells` `template`). JSON key `look`.

`stapledons/sim/loop/picture` (pure, a client module) turns it into a picture:
`pictureOf(h: HindsightView) -> Option[PictureRef]` for a world with life (any state but sterile):
`{key, conds, prompt, caption, world, name, tArrive}`. `conditions(l)` are the buckets (star, age,
light, size, spin, life, air, cover, traits), `canonical(cs)` their text
(`world-picture/3|star=…|tint=…|…|traits=none`), `keyOf(cs)` its sha256: the same conditions give the same
key and the same prompt in every game. `pictureWith(h, Some(bio))` fills the trait slot from a
`BioKey {schema, buckets}` (D-194's BiosphereView buckets): `traits=<schema>/energy:…,colour:…,realm:…,biome:…`. `nearestOf(cs, entries)` picks the corpus picture that may
stand in (the same life and star class, the fewest weighted differences, then the smaller key).

A client that shows a picture records it in the run file after the inputs, one line per arrival:

```
{"kind":"picture","after":2,"key":"fb91…","sha256":"8976…","via":"corpus","shown":"fb91…","world":"synth:TauCeti:hz"}
```

`via`: `corpus` (this key's picture), `live` (painted now through the `ai/` service's `world` kind),
`nearest` (`shown` is the stand-in's key), `none` (the caption only). `decodeRun` skips these lines,
so a run plays identically with pictures on or off (AC15); the TUI's key log carries
`<picture {…}>` lines, so `make play-replay` shows the same pictures offline.

**The paint protocol (view-bank M1, [loop-view-bank.md](../../design_docs/planned/r3/loop-view-bank.md) §0).**
Optional fields, absent when empty (a line written before M1 reads back and re-encodes unchanged):

- `note`: what the screen said (`session.paintRefusal`).
- `why`: the reason this key's own picture is not shown, on every `nearest` and `none` line:
  `pending` (asked; the player played on before it landed), `timeout` (asked; no answer within the
  wait), `skipped` (not asked: no live painter, such as plain or line mode or voices off), `cap` (not
  asked: the game's paint cap), `no_corpus` (not asked, and no picture here at all;
  `session.pictureWhy`), or the service's refusal code (`budget`, `no_key`, `key_rejected:<route>`,
  `bad_output`, …).
- `late: true`: a `pending` or `timeout` paint that landed later, adopted at the tick it landed.
  `after` is then the number of inputs played by that tick, and `via` is `live`.

```
{"kind":"picture","after":2,"key":"8ee8…","sha256":"","via":"none","shown":"","world":"synth:TauCeti:hz","note":"…","why":"pending"}
{"kind":"picture","after":3,"key":"8ee8…","sha256":"8976…","via":"live","shown":"8ee8…","world":"synth:TauCeti:hz","late":true}
```

A paint never blocks play or swallows a key. A key pressed while it paints ends the wait and goes
to the game, and the request stays in flight (`session.inFlight`). On each idle tick the TUI
looks for the answer (`session.landedFor`), copies it into the corpus, and records it
(`session.adoptLate`). Replaying a key log adopts it at the same point (`session.pictureIn`). A
picture request's `context` carries the key as `conditions` and, since M1, its canonical text as
`canonical`. At the start of a game, any earlier game's answered requests whose key the corpus
lacks are adopted. `make views-adopt RUN=<run>.ndjson` adopts the answers of a run from before
M1: it replays the run's key log to recover the conditions (`session.picturesWanted`) and checks
that they hash to the key. It writes nothing into the run's own files. A corpus line from
adoption adds `"source":"adopted","run":…,"req":…`; a late in-game one adds `"late":true`.

## Pictures and sound in the browser (D-195, loop-lab §4.3)

`stapledons/sim/loop/media` (pure, a client module: it reads Views and Events, never the state)
chooses the sound cues of a step and writes the companion page's messages. A cue is a score over
the game's rendered sounds (`data/audio/assets_synth.json`, `data/audio/assets_companion.json`):
`CueRef {cue, canonical, key, notes, loop, label}`, `Note {ms, sample, cents, gain}` (gain in
percent; pitch in cents, played as a rate of 2^(cents/1200)). `key` is the sha256 of `canonical`.

| Cue | Canonical | When | Score |
|---|---|---|---|
| spire | `cue/1\|spire` | the game starts (a loop) | `spire_hum`, 6 % (Godot's −24 dB) |
| drive | `cue/1\|drive\|cents=N\|profile=P` | a commit (`kind` commit) | `commit_seal`, then `drive_boost` at 1.2 s, N = round(400 · acosh γ) cents, at most 1,200, from the plan's own cruise γ |
| lens | `cue/1\|lens` | a lens look or a deep survey (`kind` lens or deepsurvey) | `lens_ring` |
| arrival | `cue/1\|arrival` | an `arrival` event | `arrived` |
| world | `cue/1\|world\|world=ID\|traits=T` | an arrival whose fresh hindsight found minds (`look.state` technological) | `worldScore`: the world's signal from sha256(`world-signal/1\|ID\|traits=T`): one of three voices, its root, a pentatonic motif, a rhythm, counting (1 2 3 4) or the prime ladder (2 3 5), then the held carrier; T is 16 hex digits of the sha256 of the biosphere's schema and key (D-194), or `none` |

`cuesOf(before, after, kind, evs)` gives the cues of one step in order (drive, lens, arrival,
world); `cueOf(canonical)` rebuilds one from its text. A session with media on (`withMedia(s,
true)`, only when the TUI runs with `MEDIA=osc`) records one line per cue in the run file after
the inputs, the spire's first at `after` 0:

```
{"kind":"cue","after":2,"cue":"drive","key":"bf08…","canonical":"cue/1|drive|cents=1200|profile=relativistic_push"}
```

`decodeRun` skips them; a replay of a run file that has cue lines (`runHasCues`) regenerates the
same lines from the inputs. With media off no cue is chosen or recorded and every screen,
transcript and key log is byte-identical (named check `mediaOffSameScreens`).

**The message.** The TUI writes each message as a private OSC, `ESC ] 7690 ; <json> BEL`; inside
tmux (`MEDIA=osc` with `$TMUX` set) wrapped for passthrough, `ESC P tmux; ESC <osc> ESC \`, which
tmux forwards only with `allow-passthrough on` (and drops otherwise). Terminals ignore an OSC they
do not know. Messages, one JSON object each (`v` 1):

```
{"v":1,"kind":"cue","cue":"drive","key":"bf08ff81b5a686cf","label":"the drive (relativistic push)","loop":false,"srcs":["ec48….wav","f7f1….wav"],"score":[[0,0,0,40],[1200,1,1200,25]]}
{"v":1,"kind":"picture","key":"ed7678c932f91c02","name":"Tau Ceti · HZ world","caption":"complex world · K-early star · cool · spinning","label":"a generated picture, from orbit at arrival","src":"17ff….web.jpg"}
```

`srcs` and `src` name files by their sha256 (`<sha256>.wav`, `<sha256>.web.jpg`, the picture's
512 px JPEG baked beside its cells); the TUI copies them into `MEDIA_DIR` before it sends, and
`make media-serve` serves that directory read-only. `score` rows are `[ms, srcs index, cents,
gain %]`. The page replays the ambient cue and the current picture when the terminal is resized.

## The time ribbon (L0c, presentation only)

The TUI draws the events of a step on its Timeline panel (key `r`; the time ribbon,
`screens.ribbonRows`): one row per ship
moment, the clocks of that moment, what happened, `· · · quiet` when only a mark is there, news
with the Earth year it was sent, and a note when the captain's age passes a whole year (every one
on monthly rows, each tenth on yearly rows). The watch tick (TUI key `t`: off, month, year) stops
the ribbon at each row that starts a new ship month or a new year of the captain's age
(`screens.ribbonStops`) until a key. Neither changes an input, an event or the state: `loop-test
ribbonStable` plays the same keys with the tick off, by month and by year to the same run file.

## Display names and simplifications (L0b/L1b, as built)

- `CandidateView.name` is readable: the star's name and which world (`Alpha Centauri A · world 2`,
  `Lalande 21185 · HZ world` for the world in the habitable zone, `Proxima Centauri b` / `TRAPPIST-1 e`
  for a measured exoplanet on `reach-100pc-4`, `far star <10-hex> · HZ world` for
  an uncatalogued disc-model cell star on `reach-100pc-4` or `far star 3-12 · HZ world` in the `embedded`
  far field); `CandidateView.world` keeps the id (`synth:AlphaCenA:sag13-1`, `proxima-b`, `nasa-ps:...`). Star names
  come from `stars.starNames()` (names.json, the exoplanet archive's host names, Bayer designations;
  none invented). `ShipView.atName`, `LegView.toName`, `PlanView.name` and `HindsightView.name` carry
  the same readable name; `ChronicleView.starsVisited` keeps ids (a screen names them from `legs`).
- An in-flight dilemma's hold (a positive `shipYearsDelta`) is added to both clocks and delays arrival by
  the same amount, as `strategy_decisions.applyDilemmaChoice` books it on the ledger (an inherited
  simplification: a hold at cruise is counted as coasting time on both clocks).
- A survey adds its stay to both clocks (the ship is at rest at the star) and then looks again with
  the instruments' look time set to the stay (the 30- and 90-day looks see more than a flyby).
- The leg home is offered from any star (`hc`, `hs`, `hp`), priced with the ship's predictive prior, light age = distance.
- Every chance is the ship's (D-187, `knowledge.ail`): a belief is its records' Bayes update of the
  literature's prior as the ship has learned it (fair census worlds and arrivals, a world's own records left
  out), and a chance at arrival is that mixture of universes propagated exactly to arrival. The hidden
  universe decides only what is recorded and what is found. A non-HZ SAG13 slot is sterile. Burn costs
  are `strategy_decisions`'; its prediction is replaced by the ship's.
