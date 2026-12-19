# LL-9 · R3-LOOP-REAL-CHART-EXOPLANETS · iteration 192

Build `reach-100pc-4`: the archive's measured planets (`data/planets/exoplanets.json`, exoplanets-2026.11) on their real catalogue hosts, through the same `lab_source` path Universe Lab uses, in the telescope's ball, the dish's list, the radio gate and the hole's sweep. Follow [the quorum-reviewed design](loop-real-chart-exoplanets.md) including **[Q192]** and **[C192]**: checks EX-1..EX-15, acceptance AC-E1..AC-E12, slices M4a..M4f. OQ-E1's recommendation (replace a host's synthetic system with its measured planets) is the build ruling; OQ-E2..OQ-E4 are informational. No human-decision gate.

## Nine sequential executor runs

The design's six slices (about 580 LOC) become nine runs of 25–105 planned LOC: M4c, M4e and M4f each split in two, and the firewall rule R11 moves forward to run 3 so every later slice boundary is checked against it. EX ids are unchanged. Each run is one slice; a later run starts only from the controller's commit of the previous green slice.

| Run | Slice | LOC (code + tests) | EX checks it makes pass | Files | Executor gate |
|---|---|---:|---|---|---|
| **A** | **M4a** ids, fields, loader, re-tag, fixture planets | 45 + 60 = **105** | EX-1, EX-2 | `sim/loop/catalogue.ail`, `sim/loop/chart_test.ail` | firewall, chart-test |
| **B** | **M4b** one row per star, archive names, published uninhabitable | 25 + 70 = **95** | EX-3 (rows; `uninhabitableWorlds(fixture()) == []`), EX-8 (`uninhabitableWorlds(c4)` set), EX-9 (`worldNameIn`), EX-15 (names, `namedStar`) | `sim/loop/catalogue.ail`, `sim/loop/actions.ail`, `sim/loop/chart_test.ail` | firewall, chart-test |
| **C** | **M4f.1** firewall R11 and its two controls (moved forward) | 15 + 10 = **25** | EX-12 | `tools/loop_firewall.sh`, `sim/loop/CONTRACT.md` | firewall (chart-test only if an `.ail` file changed) |
| **D** | **M4c.1** the truth populates planet hosts; `Measured.catalogued` | 30 + 55 = **85** | EX-4, EX-5 | `sim/loop/truth.ail`, `sim/loop/chart_test.ail` | firewall, chart-test |
| **E** | **M4c.2** the sweep's one-draw filter with observations | 12 + 38 = **50** | EX-10 | `sim/lab_source.ail` (two additive exports), `sim/loop/truth.ail`, `sim/loop/chart_test.ail` | firewall, chart-test |
| **F** | **M4d** the dish's `catBand`; planet hosts on the gate's exact path | 20 + 70 = **90** | EX-6, EX-7 | `sim/loop/truth.ail`, `sim/loop/chart_test.ail` | firewall, chart-test |
| **G** | **M4e.1** what the ship knows: `uninhabitable`, `habitableIn` | 15 + 50 = **65** | EX-8 (prior, fairWorld), EX-15 (`habitableIn`, `fairWorld`, scope basis, View names) | `sim/loop/knowledge.ail`, `sim/loop/step.ail`, `sim/loop/chart_test.ail` | firewall, chart-test |
| **H** | **M4e.2** the opening sentence, old-rule game equality, replay; `chartVm` complete | 10 + 50 = **60** | EX-3 (game), EX-9 (opening), EX-11 | `sim/loop/catalogue.ail` (`catalogueText`), `sim/loop/chart_test.ail` | firewall, chart-test, fixture diff |
| **I** | **M4f.2** shell, `make play` default, probe steps, M4 real-data recipe | 90 + 0 = **90** | EX-13, EX-14 instrumentation (run by the controller) | `sim/tools/loop_play.ail`, `sim/tools/loop_chart_probe.ail`, `mk/loop-chart.mk`, `mk/loop-tui.mk`, `sim/loop/CONTRACT.md` | firewall, chart-test, AC-E11 grep |

**Total: 665 planned LOC over nine runs** (the design's 580, plus the split slices' own test scaffolding and the moved-forward firewall slice). Velocity says to expect about twice that in actual insertions (below); size each run by its planned LOC, not by the expected overrun.

### Roots, syntax and scope

- Root: `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter192`, branch `mission/stapledon-iter192-ll9`, base `ffcb575d` (`origin/play/loop-lab`); the PR targets `play/loop-lab`. `cd` to the root in the same shell call as every command.
- Every invocation uses `AILANG=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang` (verified **AILANG v1.0.0**, commit `32083c8`). **AILANG prompt version loaded: v0.16.21** (`ailang prompt`, 3,022 lines, loaded on the pinned runtime). Never substitute a PATH `ailang`.
- Executor: **Gemini 4 Neon via `ailang exec agy`**, one slice per run, **no Git write operations** (no add, commit, stash, checkout, reset). The controller commits.
- **agy's 10-minute silence watchdog.** Per-slice gates are only `make loop-firewall` (about 1 s) and `make loop-chart-test` (107 s wall measured at planning, below). Run chart-test under a 540 s alarm with a 60 s heartbeat (command below) so no single command is silent for 10 minutes. A fast compile check while editing: `cd sim && $AILANG check loop/chart_test.ail` (19 s measured; a check, not a gate).
- **Never run locally:** `make loop-chart-parity`, `make play-quick`, `make loop-real-chart`, `make loop-chart-probe` (all the controller's, after run I), and never `make loop-test`, `make loop-parity`, `make test`, `make golden`, `make loop-tui-golden`, or anything with `LONG=1`.
- No new showcase/demo module. Contracts **skip: the design specifies no new verified runtime contract**. Effects **skip: kernel and fixture additions stay pure; the only effectful edits are the existing FS entry (`loop_play.catalogueFor`) and the probe, whose effect rows do not change**. Inline tests **include: 15 named EX rows; EX-1..EX-11 and EX-15 are named `test "EX-n …"` blocks in `chart_test.ail` and rows of `chartVm`; EX-12 is the firewall; EX-13 and EX-14 are the controller's real-data rows**.
- **Old ids replay byte-identically.** `embedded`, `reach-100pc`, `-2` and `-3` keep their behaviour (EX-3, EX-11); every planet branch is gated by `planetsRules(cat)` or an empty planet list. Fixtures under `tests/fixtures/loop/` must not change: `git diff --exit-code ffcb575d -- tests/fixtures/loop/` at every slice boundary (read-only).
- Edits stay inside the design's Conflict surface table. `rowOfStar` stays exported and unchanged; `lifePossible`/`mindsPossible` stay byte-identical; nothing existing in `sim/lab_source.ail` changes; no protocol, GUI, Universe Lab, package, lock or snapshot change.

## Velocity baseline (short)

| Sprint | Planned LOC | Actual insertions (sim, mk, tools) | Wall, plan commit to last slice |
|---|---:|---:|---|
| LL-7 M2 radio (iter 188) | 380, 4 slices | 761 (`9599ac74..7de446f5`) | about 1 h 45 m |
| LL-8 M3 cells (iter 191) | 640, 7 slices | 1,446 (`bc9dc12f..fda41ee5`) | about 2 h (03:09 to 05:11), slices 71 to 477 insertions |

Planned LOC have run at 2.0x and 2.3x actual; tests dominate the overrun. M3's slices averaged about 200 actual insertions and every one landed in one run. So a 105-LOC planned slice here is about 210–240 actual, inside one run. `make loop-chart-test` at `ffcb575d`, pinned runtime, load about 2.4: **33/33 passed, 1 m 36 s test time, 107 s wall** (design V14: 123 s). Expect about 45 rows and 3–4 min by run H; if any run's chart-test passes 8 minutes, stop and report rather than drop seeds.

## Registry reuse audit

No package-like capability is added. Every slice **depends** on the pinned `sunholo/worlds` 0.6.0 (via `sim/worlds_model.ail`, `sim/lab_source.ail`) and `std/crypto.sha256Hex` (already used by `sim/loop/media.ail`); the design states no new formula (habitability, insolation and the archive's stellar values are existing `worlds_model` / `worlds_catalogue` functions, V9, V10), so nothing goes to a sunholo package first; no package bump, no lock change. M4f.1 and M4f.2 are **none** (firewall, shell and make wiring).

## Test-first and mutation protocol

Write each slice's named `test "EX-n …"` rows first and capture the intended red (a missing-symbol failure from `ailang check loop/chart_test.ail`, or the assertion failing in `make loop-chart-test`) before implementing. Add each row to `chartVm` in the slice that writes it (the controller's parity run executes `chartVm`; run H checks it is complete). For every row, apply its mutation in the working copy, require the row to fail behaviourally (a compile error is not a kill), revert, confirm green. Never leave a mutant in the tree.

| Row | Slice | Mutation that must fail it (design's "Mutation it kills") |
|---|---|---|
| EX-1 | M4a | `radioRules` or `cellsRules` not extended to `-4`; planets surviving `catalogueAs(c4, cellsId())` |
| EX-2 | M4a | drop any one refusal (undecodable, version, `snapshotSha256`, `registrySha256`); skip the catalogue-host filter |
| EX-3 | M4b (rows), M4e.2 (game) | an ungated planet branch; planet fields not cleared on re-tag |
| EX-4 | M4c.1 | `populated` given `[]`; rows built without observations |
| EX-5 | M4c.1 | the catalogued list built from `rowOfStar`, or with other ages |
| EX-6 | M4d | stage 1 still drawing the HZ slot's key (`prepareHistoryDrawPlan(row, [])`) for a planet host |
| EX-7 | M4d | `catBand` omitted; duplicate `Target`s |
| EX-8 | M4b (set), M4e.1 (prior) | the `uninhabitable` map ignored by `priorFor`; measured planets admitted to learning |
| EX-9 | M4b (names), M4e.2 (opening) | names not looked up; the planet sentence on old ids |
| EX-10 | M4c.2 | the sweep filter without observations |
| EX-11 | M4e.2 | `-4` unknown to the record (`catalogueKnown`) |
| EX-12 | M4f.1 | R11 missing or mis-scoped (each control must trip) |
| EX-15 | M4b, M4e.1 | a parser that splits on `:` and returns the raw id; `habitableIn` falling back to the slot rule for a measured id |

## Slice details

### M4a · ids, fields, loader, re-tag, fixture planets (run A)
`catalogue.ail`: `planetsId() = "reach-100pc-4"`, `planetsRules`, `catalogueKnown` accepts it, `radioRules`/`cellsRules` true for `-3` and `-4`; `Catalogue` gains `planets`, `planetList`, `planetNames`, `planetsVersion` (set empty in `embedded()` and `measuredOf`, the only two literals, V15); `withPlanets(c, exoJson, starsJson)` decodes with `exoplanets_snapshot.snapshotFromJson` (`None` maps to `Err`), refuses `version != "exoplanets-2026.11"`, `sha256 != ce6345482ca387dd6a8fca73d909d25b78c3ce24eea5efab1afdbda279ea335b`, `registrySha256 != sha256Hex(starsJson)`, keeps planets whose `census.observedIdentity` is a catalogue star (`starOf`), indexes them with `census.observedIndex`, returns id `planetsId()`. `catalogueAs`: to `-4` refuses a catalogue with no planets; to any other id clears the four fields.
Fixture in `chart_test.ail`: `fixtureStarsText()` (a short stand-in string), `fixturePlanetsJson()` with the pins and `registrySha256 = sha256Hex(fixtureStarsText())`, 13 planets: Proxima b, c, d; TRAPPIST-1 b–h; `nasa-ps:Teegarden's Star b` (host `Gaia DR3 35227046884571776`); `fixture:tauceti-hz` on Tau Ceti (`Gaia DR3 2452378776434477184`, radius 1.0 R⊕, `a_au` inside its HZ: invented, named as such); one planet whose host is not in `fixture()` (dropped). Copy every real planet's identity and `fields` values from `data/planets/exoplanets.json` (`a_au`, `radius_earth`, `period_d`, mass and the `host_*` values the row reads); build the records with a compact `std/json` helper rather than escaped literals. `c4 = withPlanets(fixture(), fixturePlanetsJson(), fixtureStarsText())`. EX-2 expects 12 planets on 4 hosts.

### M4b · one row per star, names, published uninhabitable (run B)
`catalogue.rowOfStarIn(c, s) = rowOf(…, observedFor(c.planets, s.id))`; `navRows`, `rowIn`, `fgkRowsWithin` use it (so `luminosityIn`, `teffIn`, `radiusMassIn`, `ageMassIn` follow without edits). `catalogue.uninhabitableWorlds(c)`: kept planets with `worlds_model.habOf(rowOfStarIn(c, host), o) == NotHabitable` (`catalogue.ail` imports `habOf`; it reads no history). `actions.worldNameIn(c, world)` looks up `c.planetNames` first, else M3's rule. EX-3 rows: every fixture star `rowOfStarIn(fixture(), s) == rowOfStar(s)`, `uninhabitableWorlds(fixture()) == []`. EX-8 set: `uninhabitableWorlds(c4)` equals the planets with `habOf == NotHabitable` computed in the test, and contains `trappist-1b`, `-1c`, `-1d`, `-1h`, `proxima-c`, `proxima-d` (a different set from real fixture values is a finding to report, not a list to edit). EX-9/EX-15 names: `worldNameIn(c4, "proxima-b") == "Proxima Centauri b"`, `worldNameIn(c4, "nasa-ps:Teegarden's Star b") == "Teegarden's Star b"` and never the id for every fixture planet; `namedStar(worldNameIn(c4, "nasa-ps:Teegarden's Star b"))`.

### M4f.1 · firewall R11, moved forward (run C)
`tools/loop_firewall.sh`: `re_r11='systemFrom|withHistoryParams|historyOf|historyUniforms|populateRowWithParams|queryStopTargets|makeAgedCoreSource|makeCoreSource|coreSystems|physicalSystem|historyOnlySystem|prepareHistoryDrawPlan|eligibleHistoryUniforms|HistoryDrawPlan|FixedHistories|ChanceHistory|SurveyHistory'`; `r11` over the R10 client set (add it to `client()`), header comment; controls: `catalogue.ail` with a `systemFrom(` line appended, `view.ail` with a `queryStopTargets(` line appended, both must trip R11 (follow the existing `control`/`c` helpers; scratch copies only). Tests exempt as today. `CONTRACT.md`: one R11 paragraph. Write the two controls first and see them fail to be caught (red), then add the rule. Moving this ahead of the truth slices is a planning decision: R11 passes today (V13, V34), and run B's new `habOf` import is the first edit it guards.

### M4c.1 · the truth populates planet hosts (run D)
`truth.ail`: `populated(seed, p, dial, known, rows, pos, r)` passes `known` to `makeAgedCoreSource(rows, known, None, catalogueStarAges())`; every caller passes `planetList(m.cat)` (empty on old ids). `freshBall` maps `rowOfStarIn(m.cat, ·)`; `newTruthIn`'s `src` takes the planet list; `Measured` gains `catalogued: [Target]`, built once in `newTruthIn` as `populated(…, planetList, <planet hosts' rows by rowOfStarIn>, Sol, reachRadiusLy() + 1.0)` on `-4`, `[]` otherwise (update every `Measured` literal). EX-4 (on `c4`, `lookTargets` at Sol: Proxima's worlds exactly the three ids, TRAPPIST-1's the seven, all `catalogued`, `aAu` equal to the archive's `a_au`, no `synth:` world at a planet host, every other fixture star's `Target`s equal those on `-3`). EX-5 (each fixture planet's ball `Target` equals, field by field, its `m.catalogued` entry and the `queryStopTargets(makeAgedCoreSource(<rows by rowOf with observations>, planets, None, catalogueStarAges()), …)` reference).

### M4c.2 · the sweep (run E)
`lab_source.ail` gains `lifePossibleWith(seed, p, ages, row, obs)` and `mindsPossibleWith(…)` (the existing bodies with `prepareHistoryDrawPlan(row, obs)`); `lifePossible`/`mindsPossible` become the `obs = []` cases, byte-identical. `truth.sweepTargets` passes `observedFor(m.cat.planets, r.id)` and the planet list to `populated`. EX-10: the `[]` cases equal the old functions on every fixture row; under `cdense`, a sweep over Tau Ceti on `c4` reads `fixture:tauceti-hz` exactly when the full population's lens look would.

### M4d · the dish and the gate (run F)
`radioOnlyTargetsWith`: `catBand = filter(imgR < d <= radR, m.catalogued)`, merged as `dedupTargets(heard ++ heardCells ++ knownBand ++ catBand)`; `radR` is the look's own (`scanAtRest` passes `radioRestReachLy(shipSuite(), radioLookS)`, unchanged). `quickGateStep`: a star in `cat.planets` takes the exact path; `gateSpansOf` and `exactGateStep` take the star's observations and draw `prepareHistoryDrawPlan(row, obs)` with `row = rowOfStarIn`. EX-6 (assert Teegarden's Star is on the quick path: not curated, not survey-bright; its `c4` spans equal the exact spans from `prepareHistoryDrawPlan(rowOfStarIn, obs)`; under `cdense` a planet host appears in `heard` only when one of its planets is Technological at emission). EX-7 (from Sol, `imgR = 1 ly`, `radR = 100 ly`, seeds 1–20: every catalogued fixture world once in `radioOnlyTargets`; radio records of catalogued worlds over `ts0 ++ radioOnly` equal `observeAtRest(…, false, …)` over the full population of the planet hosts, silences and false candidates included). Keep all 20 seeds.

### M4e.1 · what the ship knows (run G)
`knowledge.ail`: `Knowledge` gains `uninhabitable: Map[string, bool]` (`emptyMap()` in `literature()`'s one record literal, `:323`); `habitableIn(k, world) = not member(k.uninhabitable, world) && habitableWorld(world)` replaces `habitableWorld` in `priorFor` (`:535`) and `predictAt` (`:560`); `fairWorld` unchanged. `step.baseState` sets `uninhabitable` from `uninhabitableWorlds(cat)` (`step.ail:90`). EX-8 (`priorFor(k4, "trappist-1b", host) == sterile()`, `priorFor(k4, "trappist-1e", host) == predictiveFor(k4, host)`, `fairWorld` false for every measured id even when census-seen). EX-15 (per fixture id: `habitableIn(k4, id) == (habOf(row, o) != NotHabitable)`, `fairWorld` false, `separationOf(c4, t).basis != "hz"`, and in a `c4` game a detected measured planet's `CandidateView.name`/`FindView.name` hold no `nasa-ps:` text while `world` keeps the id). The test may import `habOf` and `ObservedPlanet` (tests are firewall-exempt), but do not add a new non-test module in `sim/loop/` for fixtures (iteration 191's firewall lesson).

### M4e.2 · opening, old-rule game, replay (run H)
`catalogueText` on `-4` only adds "It also holds the {n} planets astronomers have found around {h} of these stars (NASA Exoplanet Archive, November 2026)." with `n`, `h` counted from the catalogue. EX-3 game (View encodings after the opening and keys `b`, `m`, `1` equal for games on `catalogueAs(c4, cellsId())` and `catalogueAs(fixture(), cellsId())`, seed 7). EX-9 opening (the `c4` catalogue event holds the sentence with the fixture counts, `-3` does not; no `nasa-ps:` or `synth:` text in the opening frame at 60 columns). EX-11 (a `c4` game's header holds `"stars":"reach-100pc-4"`; `replayRunIn(run, c4)` identical; `Err` on `-3` and on `embedded()`). Confirm `chartVm` holds every EX-1..EX-11 and EX-15 row and its sentinel is still `chart-ok`; fixture diff empty.

### M4f.2 · shell, default, probe, real-data recipe (run I)
`loop_play.catalogueFor` accepts `-4`: measured catalogue as today, then `withPlanets(c, readFile("data/planets/exoplanets.json"), readFile(starsJsonPath()))`; a missing or refused planet file is an error naming the file, never a silent `-3`; the unknown-id error lists all five ids. `loop_play` must not import `exoplanets_snapshot` or `census` (R5). `loadingNotice` gains a `-4` line. `mk/loop-tui.mk`: `STARS ?= reach-100pc-4` and its comment. `loop_chart_probe.ail`: `planetcheck` (built on the truth path: `newTruthIn` on `-4`, `lookTargets` at Sol, `m.catalogued`; also compares `withPlanets`' Proxima and TRAPPIST-1 planets to the compiled `sim/data/exoplanets.ail` `planets()`), `truth4`, `targets4`, `radio4` (counts and times, `-3` beside them) and the living/minded counts at the 1,060 hosts on `-3` and `-4` (EX-14). `mk/loop-chart.mk`: keep the M1/M2/M3 games and pins unchanged; add the M4 game (out `m4/`, `"stars":"reach-100pc-4"`, planet sentence, no `far:`, `farbio:`, `syn1:`, `nasa-ps:` on the screen, identical replay) and the `planetcheck` pin `planetcheck planets=1578 hosts=1060 in59=279 band=1299 proxima=proxima-b,proxima-c,proxima-d trappist=7 synthAtHosts=0 uninhabitable=1561` verbatim from the design; add `truth4 targets4 radio4` to `loop-chart-probe`'s step list. `CONTRACT.md`: the `-4` catalogue and `Measured.catalogued`. **The executor does not run the real-data or probe targets**; it compile-checks the two tools (`cd sim && $AILANG check tools/loop_play.ail`, `… tools/loop_chart_probe.ail`) and runs the AC-E11 grep.

## Commands

Every command runs from the root with the pinned runtime.

```sh
R=/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter192
AIL=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang
# firewall (every slice boundary)
cd $R && perl -e 'alarm shift; exec @ARGV' 120 env AILANG=$AIL make loop-firewall
# chart-test (every slice that touches .ail), with a heartbeat for agy's watchdog
cd $R && ( while :; do sleep 60; echo "loop-chart-test: running $(date +%T)"; done ) & hb=$!; \
  perl -e 'alarm shift; exec @ARGV' 540 env AILANG=$AIL make loop-chart-test; rc=$?; kill $hb; exit $rc
# old fixtures untouched (read-only, every slice boundary)
cd $R && git diff --exit-code ffcb575d -- tests/fixtures/loop/
```

| AC | Command | Runner |
|---|---|---|
| AC-E1, E2 (fixture part), E3, E4, E5, E6, E7 | `make loop-chart-test` | executor, every slice touching `.ail` |
| AC-E9 | `make loop-firewall` | executor, every slice boundary |
| AC-E11 (default) | `grep -q '^STARS ?= reach-100pc-4' mk/loop-tui.mk` | executor, run I |
| AC-E10 | `make loop-chart-parity` (strict VM = interpreter, `chart-ok`; interpreter half 20–70 min) | **controller after run I** |
| AC-E11 (quick gate) | `make play-quick` (8–23 min) | **controller after run I** |
| AC-E2 (real), E6 (real), E8 (real) | `make loop-real-chart` (about 16 min; EX-13: M1/M2/M3 lines unchanged, the M4 game, `planetcheck`) | **controller after run I** |
| AC-E12 | `make loop-chart-probe` (`truth4`, `targets4`, `radio4`, counts; a measurement, recorded in this JSON, not a gate) | **controller after run I** |

Controller's post-slice list, in order, after run I: `make loop-chart-parity`; `make play-quick`; `make loop-real-chart`; `make loop-chart-probe` (record EX-14 in the sprint JSON); the play gates and the GitHub fast tier in the background; then the independent generator≠judge evaluation. If `planetcheck` differs from the design's line, that is a finding to explain in the report, never a pin to edit silently.

## Snapshots and partial runs

After each green slice, copy every source file created or modified so far (cumulative) into `.godot/tmp/snap/<slice>/` (git-ignored, so the tree stays judgeable), with the diff against `ffcb575d`, `git status --short`, the commands run and their log tails. If a run ends mid-slice, leave the previous snapshot untouched, put the work in progress in this slice's snapshot, set the slice's status to `blocked` with the failing command, and claim nothing.

## Risks

- **Chart-test runtime.** EX-7's 20 seeds, EX-3's two games and EX-11's game grow the suite from 107 s. Stop at 8 minutes and report; do not drop seeds, games or controls.
- **Replay drift on old ids.** Every new branch gated by `planetsRules` or an empty planet list; EX-3 and EX-11 prove it; fixture diff empty.
- **`Measured`/`Catalogue`/`Knowledge` gain fields.** Update every record literal (`Catalogue`: two; `Knowledge`: one; `Measured`: the literals in `truth.ail` and any in `chart_test.ail`). MOD015: alias any newly imported name that collides (`import M (x as mX)`).
- **The fixture's planets must be the archive's values.** EX-4 (`aAu`), EX-8 (the uninhabitable set) depend on them; copy, do not round.
- **Strict VM.** `sha256Hex`, `snapshotFromJson`, `observedIndex` and `habOf` already run identically on both engines (V22, V33); a strict-VM disagreement is an upstream AILANG bug to report (`ailang messages`, inbox `user`), never worked around.
- **Attended files** (`truth.ail`, `actions.ail`, `step.ail`, `knowledge.ail`, `catalogue.ail`, `loop_play.ail`): only the Conflict-surface edits; no refactor.
- **Life thins at planet hosts** (OQ-E1, V8): intended; EX-14 reports the counts for Mark.

## Decisions made in planning (design left open)

1. R11 (design M4f) runs as run C, before the truth slices, so every later boundary is checked against it; its id stays M4f.1.
2. M4c, M4e and M4f each split in two (M4c.1/M4c.2, M4e.1/M4e.2, M4f.1/M4f.2) to keep runs at 25–105 planned LOC; EX-8's catalogue set moves with `uninhabitableWorlds` into M4b, its knowledge part stays in M4e.1.
3. Snapshots go to `.godot/tmp/snap/<slice>/` (git-ignored) instead of iteration 191's untracked `.snap/`.
4. The `planetcheck` recipe pins the design's line verbatim; the controller measures it, and a mismatch is reported, not re-pinned by the executor.
5. Chart-test runs under a 540 s alarm with a 60 s heartbeat because of agy's 10-minute silence watchdog.
