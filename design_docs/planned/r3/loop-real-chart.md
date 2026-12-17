# R3-LOOP-REAL-CHART: the loop lab flies the game's real star catalogue

**Status:** Planned 2026-12-15. **M1 built** on `loop/real-chart` (from `play/loop-lab`, merged again 2026-12-16 with the lens bar, D-197's hot-radiator removal and the AILANG v1.0.0 pin); M2–M7 planned. Before hand-back only play-quick and the change's fast checks ran (D-186); the long suites run after the push. Origin, Mark on 2026-12-15: *"ok lets get to the real star chart now - not demo level. we want this tui to use same systems as the gui etc."*
**Release:** R3, under [loop-lab.md](loop-lab.md) (D-185: new rules go into the `sim/loop/` kernel and the TUI first). No new roadmap row.
**Priority:** P1. Every later loop mechanic (the web of worlds D-191, routes, lens survey, beacons) is judged on the stars it plays over; on 32 stars it is judged on a demo.

**Implements** (`sunholo-data/stapledons-design`):
- [features/next/destination-finder.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/destination-finder.md): the chart lists what the ship's instruments know, never truth.
- [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §7: imaging reach 59 ly, radio reach by the ladder.
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- Ledger: D-68 (the View never shows what the ship cannot know), D-153 (honest draws), D-187 (the ship learns from what it has seen), D-191 (the interworld web), D-193 (star ages).
- In this repo: [reach.md](reach.md) and [reach-sprint.md](reach-sprint.md) (R3-REACH: the 100 pc registry, its cells, the imaging and radio queries), [universe-lab.md](universe-lab.md) (the worlds model, `sim/lab_source.ail`), the RE0 measurements in [`data/reach/re0-measurements.md`](../../../data/reach/re0-measurements.md).

**Depends on:** the starmap assets (`data/starmap/reach_100pc.bin` and `.json`, `stars.json`, `names.json`; pinned in `data/starmap/SHA256SUMS`, fetched by `sh tools/starmap_assets.sh fetch` from `gs://stapledons-voyage-assets/starmap/`). AILANG v1.0.0 as pinned. No package bump, no protocol change, no new formula.

**Estimated LOC:** M1 about 1,100 (built); M2–M7 about 2,500–3,500 more, including tests. Planning ranges.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-15. **ALIGNED** (net +7, no pillar negative): go.

| Pillar | Score | What the captain experiences |
|---|---:|---|
| Choices Are Final | +1 | A leg is chosen among thousands of real stars, most never imaged. Passing one by is a real loss, not one of 12 menu rows. |
| The Game Doesn't Judge | +1 | Nothing on the chart is marked "best". The catalogue says what Gaia and the older surveys measured and what the telescope saw; the rest is the captain's. |
| Time Has Emotional Weight | +1 | Distances are the real ones. The nearest imaged life is 4 ly; a star 300 ly away costs centuries of Earth time, and the chart shows how old its light is. |
| The Ship Is Home | 0 | Neutral: the catalogue changes where the ship goes, not life aboard. |
| Grounded Strangeness | +2 | Every star is where Gaia DR3 and CNS5 put it, with its measured colour, brightness and (where published) age. The worlds are drawn by the same model as the galaxy map and Universe Lab. The strangeness comes from real sky. |
| We Are Not Built For This | +2 | The ship sees 2,241 star systems from Sol and 302,808 in the catalogue. Choosing among them is beyond any captain, which is the pillar. The UI has to help (search, filters, nearest) without choosing for them. |

**Mechanics check** (CLAUDE.md gate 7). *Informed:* each row still carries its reason card (D-21), now with real distances and measured hosts. *Incommensurable:* unchanged (ship years, Earth years, mass, light age). *Situational:* stronger, since what is near depends on where the ship is, and the catalogue around a star 60 ly out is different from Sol's. *Persona diversity:* M6 reruns the persona sweep on the real chart. The Beacon-Sprinter and the Ark-Shepherd should now spread over different parts of a real map rather than share the same 32 stars.

## Problem

The loop lab plays over 32 embedded stars (`sim/loop/stars.ail`) and a "far field" of synthetic technological lineages at random positions (`far:` ids). The chart lists about 12 options. The GUI and Universe Lab already use the measured catalogue: `stars.json` (5,685 stars within 25 pc / 81.5 ly), the R3-REACH registry out to 100 pc (297,123 rows beyond stars.json, 302,808 stars in all), and the seeded cells beyond. So the TUI, which is meant to be the game's engine (D-185), is the one client that does not fly the real sky.

Measured on the Studio (VM, seed 7, canon-standard, M1 build; host load 9–20, so wall ≈ CPU):

| Step | Cost | Result |
|---|---|---|
| Read and decode the registry (sha256 checked), `stars.json`, `names.json` | 2.2–3.1 s, 0.9–1.3 GB RSS | 302,808 stars |
| Imaging ball from Sol (59 ly) | | 2,241 stars, all in stars.json |
| Radio ball at 168 ly | | 44,451 stars |
| Populate the 2,241 imaged systems (`lab_source` worlds model, aged) | ~1.7 s | 4,519 worlds in reach, far field included |
| The instruments' look at rest over them | ~0.5 s | 1,004 records, 476 detected worlds |
| Beliefs, learning (D-187), the chart | ~2.5 s | 402 beliefs, 62 fair worlds learned |
| Whole opening, `step.newGameIn` | 9–13 s | 13 destinations on the chart |
| The same opening in the TUI shell | ~55 s | see "The shell runs on the evaluator" |

RE0's numbers ([re0-measurements.md](../../../data/reach/re0-measurements.md)): a bulk registry read is 0.014 s; a keyed draw is 3.8 µs; the one-draw radio gate over all 302k rows is 1.15 s packed.

The radio's rest reach (`radioRestReachLy`, 646 ly for a stop look: the radar hint reach) covers the whole registry. Populating every star the radio could hear costs about 30 s a look on the VM, so M1 cannot do it. M2 gives the radio the registry's one-draw gate instead.

**The shell runs on the evaluator.** `sunholo/terminal_ui` 0.3.0's adapter keeps `IO @limit` budgets. A function that passes an ADT to one becomes evaluator-only, and so does its caller, up to `loop_play.play`. All the pure kernel work the shell then drives runs on the tree-walker: 9–13 s of VM work takes ~55 s. A minimal repro (fib(30): 0.17 s on the VM, 3.2 s behind an `@limit` call) is reported upstream: ailang#2797 (`ailang messages`, 2026-12-15). Following the "fix at source" rule, M1 does not work around it. It does remove two quadratic scans, which were costs of the kernel itself (see M1).

## Goals and non-goals

Goals:
1. A new game's catalogue is the game's measured one: the same stars, positions, magnitudes, temperatures, ages and names as the galaxy map, and the same worlds model as Universe Lab.
2. The chart (the destination finder) lists what the instruments know: imaged worlds within 59 ly, radio candidates within the radio's reach. It never lists truth. D-68 holds (`make loop-firewall`), and only `truth.ail` reads histories.
3. Old runs replay exactly as they were recorded. The 32-star catalogue is kept as `embedded` for them and for the goldens.
4. The kernel stays pure and strict-bytecode (VM = interpreter); all file I/O stays in the FS entries.
5. The chart works at 48–160 columns over hundreds of thousands of stars.

Non-goals: a new physics formula; a change to the GUI or the protocol; the 3D map; star data beyond the registry and cells (Gaia DR4 is a separate track).

## Design

### Catalogue (`sim/loop/catalogue.ail`, new, pure)

`Catalogue = { id, reg: Option[ReachRegistry], nav: [ReachStar], navById, names }`.
- `embedded()` (id `embedded`): the 32 rows, as every run before this one.
- `measuredCatalogue(bin, sidecar, starsJson, namesJson)` (id `reach-100pc`): decodes the registry with `reach.decodeRegistry` (sha256 checked against the sidecar), `stars.json` as the 25 pc tier, `names.json` for names. The FS entry reads the files; the kernel only decodes strings.
- Queries: `starsWithin` (the 25 pc tier by scan, the registry by `reach.starsInBall`), `starOf`, `starNameIn` (names.json, then the embedded name through `stars.catalogueIds`, then the catalogue id), `hostNameIn`, `luminosityIn`, `radiusMassIn`, `catalogueText`.

Shared with the GUI and Universe Lab: `sim/reach.ail` (registry, balls, reach radii), `sim/lab_source.ail` (the worlds model, star ages, far field, `dedupTargets`, `farLocalBiospheres`: the last two now exported), `sim/evidence.ail` (the instruments), `pkg/sunholo/worlds`. Loop-only: the catalogue record, the ball memo, the chart and its screens.

The embedded rows that are real stars carry their catalogue ids (`stars.catalogueIds`, 29 pairs: 21 by position, 3 by V magnitude, 3 by the exoplanet archive's host id; `make loop-real-chart` checks them against `stars.json`). Through that table a measured game keeps every per-star rule the embedded one had: published ages (D-193, 23 stars), the Lalande 21185 build card, knowledge's catalogue hosts. Gl 581's outer world, HD 192310's far world and the Gaia-rim star have no catalogue star and stay embedded-only.

### Truth (`truth.ail`, the only module that reads histories)

`Truth.measured: Option[Measured]`. `None` is the embedded truth, unchanged (`newTruth = newTruthIn(.., embedded())`). `Some({ cat, ballAt, ball })` for a measured catalogue:
- **Imaging ball.** At each look, every catalogue star within 59 ly of the ship (both tiers) is populated by `lab_source`'s aged core source, with the same seed keys as Universe Lab. It is memoised by position, so a second look from the same place costs nothing.
- **Far field (interim, M1).** The same far pool of technological lineages as before (beyond 81.5 ly of Sol), and far living worlds only beyond the catalogue (326 ly): augment, never replace, so no synthesised world falls inside 100 pc. M2 and M3 remove it.
- **Radio (M1 limit).** A catalogue star's world is heard only inside the imaging ball. M2 adds the one-draw gate.
- **Beliefs.** `scanAtRest` is unchanged in what it computes. Records are grouped by world in one pass (`byWorld`, `candidatesByWorld`), and `knownWith`/`uniq` use a set. These were O(worlds × records) and O(n²), and the real chart has thousands. The same beliefs come out in the same order (the embedded goldens are unchanged).

### State, record, replay

- `Setup.stars` (`embedded` by default) and `GameState.stars: Catalogue`. `newGameIn(seed, setup, cat)` sets `setup.stars = cat.id` and adds the opening event "The ship's star catalogue" (e.g. *"302,808 stars out to 326 light-years, each where Gaia and the older surveys measured it. The telescope can image the worlds of the 2,241 within 59 light-years."*).
- The run header writes `"stars"` only when it is not `embedded`, so every run recorded before M1 has no `stars` field and decodes as `embedded`. `record.replayRunIn(r, cat)` refuses a catalogue that is not the run's. `replayRun` stays the embedded replay.
- `loop_play` (FS) reads the header's catalogue for `replay` and `step` and loads the files with `catalogueFor`. It refuses, with the fix (`make starmap-assets`), when they are missing. `make play STARS=reach-100pc|embedded`. The default is `reach-100pc` (OQ2); the play target fetches the assets by sha256 if they fail to verify.
- The goldens, agent step mode and `loop-pictures` pass `"stars":"embedded"` explicitly (until M6).

### The View and the chart

The View is unchanged: it projects beliefs, so the chart is already "what the instruments know". Names come from the catalogue (`worldNameIn`), so a measured world reads "Alpha Centauri A · HZ world" or, unnamed, "Gaia DR3 4468557611977674…". The chart's selection is unchanged in M1: the top 12 detected worlds by kind, then distance. At Sol that is 12 life worlds within 20 ly, where the embedded chart reached 56 ly.

**Chart UI for hundreds of thousands of stars (M5).** The chart becomes a window onto a query, not a list:
- **Lenses** (one key each, shown as a bar): *known worlds* (beliefs, the default), *heard* (radio candidates and confirmed signals), *imaged* (every star with a picture), *nearest* (catalogue stars by distance, imaged or not), *all*.
- **Filters**, toggled and combinable: kind (minds, life, HZ only), host class (M, FGK), distance band (in light-years; the light age shows beside it), age class.
- **Search** (`/`): by name or catalogue id prefix, over `names.json`, the catalogue ids and the embedded aliases. It is a pure function of the View plus the catalogue's name index. The index is part of the instrument record, not truth.
- **Paging**: 12 rows a page at 48–80 columns, 24 at 100+; `[`/`]` page, number keys pick on the page. At 48 columns the life/minds columns fold into one glyph column. At 160 columns the reason card sits beside the list.
- **Plot**: the √-distance strip stays, binned by count when a column holds more than one star (a digit, `+` past 9).
- The lens bar is shared with `loop/lens-bar`'s work in `screens.ail` (coordinate before M5).

**M5 as built (2026-12-17, branch `loop/chart-finds`; Mark, D-200: "the chart can list every find with the chart UI").**
- **The query is over the ship's finds.** `View.finds` (`view.findsOf`) lists every belief with a known position, about 450 after a G1 sweep at the hole on `reach-100pc`. Each has how the ship knows it (`via`: arrived, swept, lensed, heard, imaged), the light's age, the chances now and its chart key. Only the ship's records are read (D-68, `make loop-firewall`).
- **Lenses** (`k`): destinations (the chart's own `1`..`n`, unchanged), every find, heard, lens & sweep, arrived. The catalogue lenses (*nearest*, *all*: 302,808 stars with no find) and the *imaged* lens are left for M6. They list stars the ship has no record of, so they need the name index this doc's search describes, plus a pass over the catalogue that this View does not carry.
- **Filters:** `F` kind (minds, life, HZ), `H` host (FGK, M), `D` distance band (20, 59, 100, beyond 100 ly). **Order** (`K`): kind then nearest, nearest, newest light. The age-class filter is left for later. **Search** (`/`) matches part of a find's name, host id or world id, case-insensitive, over `View.finds` only. With a search set, `/` clears it.
- **Paging departs from the plan above.** The shell's PgDn/PgUp (and the phone pad's ⇡ ⇣) replace `[`/`]`. A find's number is its row in the filtered list, not its row on the page, so a recorded key never depends on the page shown. When a key picks a find, the shell turns to its page (`screens.focusPage`).
- **Making a find a destination.** Enter opens a find's card. A find not yet on the chart goes there first with a new kernel key, `@<world>` (kind `chart`, `Setup.chartFinds`, header `"chart_finds":true`). It moves no clock. It is numbered after the twelve ranked destinations, its burns are priced and the newest six are kept. A deep survey's tour still covers the ranked twelve.
- **Layout:** the binned √-distance strip has one row each for minds, life and HZ. The life and minds columns drop below 72 columns. At 150 columns and up, a picked find on the chart shows its reason card beside the list. Every key is in the tap bar (group `CHART`, ▦).
- **Checks:** `screens_test` `findsQuery`, `findsPick`, `findsFrames` and `findsBar` run over a 2,000-find fixture, at 48, 60, 100 and 160 columns and on an 80×24 terminal. `screensDemo` has five finds frames in the golden. `loop-test chartFinds` covers the kernel's `@`, the header and replay.
- **Fixture size:** AC9's 300k-star fixture belongs with the catalogue lenses (M6). The finds lenses never hold more than the ship's beliefs.

**The interest order (2026-12-17, branch `loop/interest-sort`; Mark: "sort the list of destinations be interesting? obviously chances of minds etc top").** On the real chart nearly every find is a life world, so ordering by kind came down to nearest first, and Sol's neighbourhood filled the twelve destinations. A world showing a 1-in-21k chance of minds at 25 ly sat below a 1-in-35k world at 7 ly.
- **One order** (`types.interestBefore`) for the chart's twelve and the finds list. A heard technosignature or leakage comes first. Then the chance of minds now, then the chance of life now, then nearest, then the world id. It uses the ship's beliefs only (D-68): the same `techNow` and `livingNow` the rows show.
- **Chances compare as shown.** Two worlds that both read "1 in 12k" (two significant figures; life as a whole percentage) tie, and the nearer one leads. A far world never outranks a near one on a digit that no row shows. The rounding is fixed integer arithmetic, `types.percentShown` and `oneInShown`, and `draw.chance` uses the same functions.
- **Versioned like `chart_finds`.** `Setup.destRank` is `"interest"` in every setup, and the header records `"dest_rank":"interest"`. A header without it ranks by kind, then nearest. Its finds list opens on *kind*, and it replays as played (`loop-test destRank`).
- **The finds list** opens on *most interesting*; the tap bar calls it *odds*, which is no longer than *kind*, so the CHART group keeps its two rows. `K` cycles most interesting, kind, nearest, newest light. Below 72 columns, in the interest order, the minds chance takes the light-age column, so the reason for the order stays on the row (D-21). The picked find's detail still gives the light's age.
- **Plans shows the minds chance too** (`View.destRank`): a column from 99 columns, and below 80 columns after the name, after the costs, or on its own row, so a figure is never cut. A run recorded before shows its Plans as played.
- **Measured** (seed 7, canon-standard, `reach-100pc`, at Sol, 402 finds). Before, the twelve were Alpha Centauri B, Alpha Centauri A and its world 1, Barnard's Star, Lacaille 8760 world 2, Kruger 60 world 2, 70 Ophiuchi A, Eta Cassiopeiae A and four Gaia DR3 worlds, all within 19.4 ly. Three of them were "bio" worlds whose life chance the ship puts at 0%. After, the twelve are Mu Cassiopeiae (25 ly, 1 in 8.9k), Barnard's Star (6 ly, 1 in 11k), LHS 1140 (49 ly, 1 in 11k) and Alpha Centauri A (4.3 ly, 1 in 14k), then eight Gaia DR3 worlds between 18 and 33 ly, each 1 in 14k. The nearest finds fall to these places: Alpha Centauri B to #23 (1 in 15k), Lalande 21185's HZ world to #52 (life 95 %, 1 in 50k), Epsilon Eridani's HZ world to #62 (life 100 %, minds 0 %), and Proxima's worlds to #63 and #64.

### The hole's sweep over the catalogue (M1b, 2026-12-16)

Mark, 2026-12-16: *"shall we do the hole catalogue now as well?"* The deep survey's blind sweep from the rogue hole (D-196, [loop-lab.md](loop-lab.md) §1.6) counted and visited stars from the disc model (`universe.canonDisc`, FGK share 0.20), because it was built on the embedded 32 stars. In a measured game it now visits the real catalogue:
- **Which stars.** `catalogue.fgkRowsWithin`: every catalogue star of 3,900 K or more, built into its row (`worlds_catalogue.rowOf`), kept when its class is FGK. That is 46,002 within 300 ly of Sol, against the disc model's 46,036, and 58,968 in the whole catalogue (out to 326 ly). The rows are built once, the first time the ship rests at the hole (`GameState.fgkRows`, about 5 s). An embedded game never builds them.
- **The card** (`actions.sweepStars`) counts the catalogue's FGK stars within the preset's radius. Beyond the catalogue's edge (G2 and G3, 326–1,000 ly) it adds the disc model's shell, and only that shell, so no star is counted twice.
- **The truth** (`truth.sweepTargets`). A star's worlds are built only when one of them could ever hold minds. `lab_source.mindsPossible` decides that from the keyed history draws alone: the uniforms `withHistoryParams` gives each habitable world (`worlds_model.historyUniformsFromPlan`, RE1b2's radio gate), under the star's age-gated parameters. A star it passes is populated exactly as a look populates it, so its worlds are the same wherever the ship looks from. A star it refuses has no world that can show its makers, so nothing the sweep reads changes. Against full population on the catalogue's 1,917 FGK dwarfs within 100 ly it misses none and adds none (seeds 1–3, `loop_sweep_real gate`; `loop-chart-test sweepGate` on the fixture, seeds 1–12). Beyond 326 ly the far field's technological lineages stand in for the disc model's stars there, as before. Only `truth.ail` reads histories (D-68).

**Measured** (`sim/tools/loop_sweep_real.ail`, 200 seeds, universe select, canon's opening with life off. The ship flies to the hole as `make loop-survey` flies it, and each preset then sweeps from that place and time, once over the disc model and once over the catalogue. G3 finds what G2 finds. *Ceiling*: the FGK worlds in reach whose light shows CF4 ≥ 1 PAL or CFC-11, the same test as `loop_minds` uses).

| 200 seeds, select | disc model (as before) | real catalogue |
|---|---|---|
| G1 300 ly: universes with ≥ 1 find | 17 (20 worlds) | **24 (27 worlds)** |
| G1: ceiling | 20 worlds in 17 universes | 27 worlds in 24 universes |
| G2/G3 1,000 ly: universes with ≥ 1 find | 130 | **133** |
| … with ≥ 5 finds | 30 | 31 |
| … median per universe, total | 1, 420 | 1, 428 |
| … real (technological, or a remnant with CF4 ≥ 1 PAL, when the light left) | 420 of 420 | 428 of 428 |
| … ceiling | 420 in 130 universes | 428 in 133 universes |

Universe pure (200 seeds): G1 finds in 5 universes (15 worlds) on the real catalogue, against 7 (17) on the disc model. G2/G3 finds in 19 (337), against 18 (335); with ≥ 5 finds, 9 against 9. Here too each sweep reaches its ceiling.

The disc column reproduces the table in loop-lab §1.6 (17 and 20; 130, 30, median 1, 420), so the method matches `make loop-survey`. Each sweep finds its whole ceiling: every FGK world in reach that shows an industrial gas is found. In select the real sky gives a little more inside 300 ly (24 universes, not 17); in pure a little less (5, not 7). Both are small-number differences. The disc model's FGK count there is right (46,036 against 46,002), so the real stars' ages and classes give a few more worlds with makers. Beyond 326 ly nothing changes, because it is still the disc model.

**Time** (dev AILANG 77a408cd4, VM, seed 7): the measured opening 8.7 s (the registry read included); the flight to the hole plus the FGK rows 11.5 s; the G1 sweep 4.2 s. The TUI's opening on the dev binary (ailang#2797 fixed) is 11 s.

### Performance budget (M6 gate)

The VM opening must stay under 15 s and a look from a new position under 5 s, measured by `make loop-chart-probe` on a quiet host. The shell's evaluator cost depends on ailang#2797; when that is fixed the TUI opening should match the VM's.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC1 | A new reach-100pc game records `"stars":"reach-100pc"` in its header, opens with the catalogue event, shows no `far:` id, and replays to the same screens | `make loop-real-chart` |
| AC2 | The 29 embedded-to-catalogue pairs match `stars.json` (V within 0.3; the 21 position matches within 0.01 ly) | `make loop-real-chart` |
| AC3 | Over a catalogue: the opening, names, ages, the truth's hosts are catalogue ids, a run replays on its own catalogue and is refused on another; the embedded game is unchanged | `make loop-chart-test`, `make loop-chart-parity` (strict VM = interpreter) |
| AC4 | Every run recorded before M1 replays as recorded (no `stars` field = embedded) | `make loop-replay-test` (incl. the legacy run), `make loop-tui-test` (golden transcript and its replay) |
| AC5 | D-68: no client imports the truth; `catalogue.ail` passes the client rules (it never imports the truth) | `make loop-firewall` |
| AC6 | The kernel stays pure; the embedded goldens are byte-identical | `make loop-parity`, `make loop-tui-parity`, `make loop-tui-test`, `make loop-step-test`, `make loop-pictures-test`, `make companion-test`, `make play-quick` |
| AC7 (M2) | The radio hears registry stars to its reach through the one-draw gate; no `far:` lineage inside 326 ly | `make loop-chart-test` (M2 checks) |
| AC8 (M3) | Beyond 326 ly the worlds are the seeded cells (`sim/cells.ail`); a new game has no `far:` id at all | `make loop-chart-test` (M3 checks) |
| AC9 (M5) | The chart at 48, 60, 100 and 160 columns: lenses, filters, search and paging over a 300k-star fixture. Built for the finds over a 2,000-find fixture (`screens_test` `finds*`, goldens in `screens_golden.txt`); the 300k-star catalogue lenses are M6 | `make loop-tui-test` (new screen goldens) |
| AC10 (M6) | Opening under 15 s, a new-position look under 5 s on the VM | `make loop-chart-probe` (as a gate in M6) |

## Sub-milestones (60–90 min each)

| M | What | Depends |
|---|---|---|
| **M1** (built) | The measured catalogue (stars.json + registry) replaces the 32 stars in a new game: catalogue module, `Setup.stars` and the header, ball populated per look, the catalogue event, names, ages and per-star rules through catalogue ids, replay on the header's catalogue, `make play STARS=`, gates `loop-chart-*` and `loop-real-chart`; two quadratic scans in the beliefs removed | — |
| M2 | Radio over the registry: `reach`'s one-draw gate (prepared once per game, ~1.2 s) picks the stars whose worlds could be heard; only those are populated. The far pool's inner edge moves to 326 ly | M1 |
| M3 | Cells beyond 326 ly (`lab_source.cellRareCandidatesInShell`, `cellTargetsInBall`) replace the far field; no `far:` id in a new game | M2 |
| M4 | Measured exoplanets: the known planets of `exoplanets.json` on their real hosts (`observedIndex`), so Proxima b and the TRAPPIST-1 worlds are the measured ones | M1 |
| M5 (built for the ship's finds, 2026-12-17) | The chart UI: lenses, filters, search, paging, binned plot; screen goldens at 48/60/100/160 columns (with `loop/lens-bar`). The catalogue lenses (*nearest*, *all*, *imaged*) and the age-class filter move to M6 | M1 |
| M6 | Real chart everywhere: agent step mode, persona sweep and goldens on `reach-100pc`; `loop-chart-probe` becomes a budget gate | M2, M5 |
| M7 | Telescope time: imaging 2,241 systems a look is RE1's survey model; a pointing budget (OQ1) if Mark wants it | OQ1 |

## Risks and mitigations

- **Shell latency (now):** ~55 s to open in the TUI. Upstream (ailang#2797). Until then, `STARS=embedded` gives the old 10 s start. M2's gate makes looks cheaper too.
- **Memory:** 1.9–2.9 GB RSS on the VM, mostly the decoded registry and the populated ball. M6 measures it; the registry could stay columnar (`reach` keeps it packed) if it grows.
- **The chart crowds near Sol:** 12 life worlds within 20 ly fill the list. That is honest, but it hides the map. M5's lenses and paging fix it. Since 2026-12-17 the chart also ranks by interest (see "The interest order" above).
- **Replay drift:** any change to population order changes a reach-100pc run. Runs record their catalogue id, and M2/M3 bump it (`reach-100pc-2`) so older measured runs keep replaying on the M1 rules.

## Open questions for Mark

1. **Telescope survey model.** Should the ship image all 2,241 systems within 59 ly at every look (RE1's model, kept in M1), or spend pointing time, so a look images some and the captain chooses where? *Recommendation:* keep "every system in the ball" for now (it is the published instrument's reach). Revisit in M7 if the chart feels too complete.
2. **Real chart by default.** M1 makes `make play` use `reach-100pc`, while goldens and agents stay embedded until M6. *Recommendation:* yes, as built. `STARS=embedded` is one word away if the start time bothers you before ailang#2797 is fixed.
3. **Names for unnamed stars.** Most stars are only a Gaia DR3 id (28 characters). *Recommendation:* cross-identifications from catalogue data only (HD, HIP, Gliese numbers in the source catalogues), shortened to "Gaia …1773" on narrow screens. Never invented names.
4. **Faster learning.** The ship now learns from 62 fair worlds at its first look, not a handful, so its estimate of the galaxy settles sooner. *Recommendation:* accept it as the physics of a real sky.
5. **The interim far field.** Until M2 and M3, technological lineages still sit at random positions beyond 81.5 ly of Sol, inside the registry's 100 pc. *Recommendation:* accept for one milestone. M2 removes them inside 326 ly.
6. **Measured exoplanets (M4) before or after the chart UI (M5)?** *Recommendation:* M5 first. The chart is what you see; M4 changes a few dozen worlds.

## Deliverables

M1: `sim/loop/catalogue.ail`, `sim/loop/chart_test.ail`, `sim/tools/loop_chart_probe.ail`, `mk/loop-chart.mk`; changes in `sim/loop/{types,state,step,truth,actions,look,knowledge,record,session,stars}.ail`, `sim/lab_source.ail` (two exports), `sim/tools/loop_play.ail`, `tools/loop_firewall.sh`, `mk/loop-tui.mk`, `mk/loop-pictures.mk`. This document.
