# R3-LOOP-EXPOSURE-REPORT: who could have heard Earth and the ship, and when (EX-1..EX-14)

**Status:** Planned (design only; nothing built). Written by the mission loop in iteration 202 (2026-12-21) for charter row **LL-19 · Exposure report: who could have heard Earth and the ship, and when** (Mark, attended 2026-12-19, approving the alien-temperament design work: "lets give them a good basis and simulation to work from").
**Release:** R3, loop lab. Branch `mission/stapledon-iter202-ll19` from `origin/play/loop-lab` `2e1d242e`; the PR targets `play/loop-lab`.
**Priority:** P2. It is a measurement, not a game rule. It feeds [loop-alien-temperament.md](loop-alien-temperament.md) §4.2 (exposure) and its AM6 report (`make loop-exposure`, the same target name).
**Implements:** [universe-lab.md](universe-lab.md) **UL-D** step 2 (line 208: exposure "is pure geometry and can be reported by the lab on its own"; table row line 380, "about 800 for exposure"); [loop-alien-temperament.md](loop-alien-temperament.md) §4.1 (listeners, line 288), §4.2 (exposure conditions 1–4, line 292), §4.2.1 (Earth's leak start dates, D-221 A4, line 309) and check rows AT-17, AT-18 and AT-28 (lines 510, 511, 521). Design repo (`sunholo-data/stapledons-design`): [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §3.1 (Earth's link is an optical beam; the illustrative 1 GW, 1 µm, 10 m budget; "the ship's much smaller transmitter") and §4.3 (leakage: weak TV, strong planetary radar); [physics/observation.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/observation.md) §2.6 (the radiometer equation, rows OB-28..OB-37, OB-51) and §7.1 (the radar ladder, OB-127..OB-150); [physics/relativity-spec.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md) RS-26..RS-37 (the light cone at c = 1, the convention `sim/earth_link.ail` cites); [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md). Ledger: D-68 (the View never shows the truth), D-185 (loop first), D-219 (reach comes from link budgets), D-221 A4/A5 (Earth's leak history; the voyage starts in 2100, provisional), D-224 (no compatibility switches).
**Scope:** a report tool. For each of 12 named seeds' truth on the measured sky (`reach-100pc-4`), it takes every world within 3,000 ly of Sol that is technological at some time in the report window. For each one it gives the galaxy year at which (1) Earth's leakage (TV carriers and planetary radar), (2) Earth's beam to the ship, and (3) the ship's plans home from a scripted voyage first reach it above threshold in a Design receiver. It adds a counts table by year 500, 1,000, 5,000 and 10,000, and an independent oracle.
**Out of scope:** listeners' behaviour, responses and harm (UL-D steps 1, 3 and 4; temperament AM8 and AM10); any game rule or `Setup` field; the transmit action (temperament AM-A1); leak classes with no registry EIRP (military radar from 1938, Moon radar from 1946, mobile towers, digital TV; OQ-E5); Earth's fate switching the beam off; the `embedded` sky; the `pure` and `dial:` universes (OQ-E6); the GUI and the protocol.
**Depends on:** `2e1d242e` (LL-18 and LL-21 M3b merged: the measured sky, the radio gate, the aged cell scan); starmap assets (`make starmap-assets`); AILANG v1.0.0 as pinned; `sunholo/observe` **0.12.0** (built by milestone X0: two additive functions; §4).
**Estimated LOC:** about 1,000 over five milestones: package ~110 (observe 0.12.0: `link.ail` ~25, `link_test.ail` ~45, CHANGELOG/toml ~15, smoke ~5; game pin ~5), oracle `tools/loop_exposure_ref.py` ~220, `sim/exposure.ail` ~260, `sim/exposure_test.ail` ~190, `sim/tools/loop_exposure.ail` ~200, `mk/loop.mk` ~30, `tools/loop_firewall.sh` ~6, `tools/python-allowlist.txt` 1. These are planning ranges. The row's "about 800" did not include the oracle or the package change.

## Game vision alignment

Scored with the `game-vision-designer` skill's pillar rubric (feature-validation mode, against `vision/core-pillars.md`), 2026-12-21. The work is a measurement that feeds a mechanic, so the pillars it touches are the ones that mechanic will touch (temperament §4). **ALIGNED** (net +5, no pillar negative): go.

| Pillar | Relevance | Score | What the captain experiences (once temperament AM6/AM-A1 use it) |
|---|---|---:|---|
| Choices Are Final | + | +1 | Every commit sends a plan home and turns Earth's beam onto a new port. This report shows which worlds that light reaches and when. It is the basis for "the light will keep travelling" on the transmit card. |
| The Game Doesn't Judge | 0 | 0 | Nothing is ranked or scored. It is a developer report. |
| Time Has Emotional Weight | ++ | +2 | Exposure is a date. Earth's 1936 television shell is 164 ly out at the start, and a world 2,000 ly away hears planetary radar 1,861 years into the voyage. The table shows the delay in numbers. |
| The Ship Is Home | 0 | 0 | No ship mechanism. |
| Grounded Strangeness | ++ | +2 | Every number is a real link budget: TV carriers are nearly inaudible, Arecibo-class radar carries hundreds of light-years, and a diffraction-limited beam exposes almost nobody beyond its target. The Archive can later teach this as it stands (standing order 2026-10-28). |
| We Are Not Built For This | 0 | 0 | No crew mechanism. |
| **Net** | | **+5** | **Go.** |

**Decision quality (CLAUDE.md gate 7).** The report adds no choice, so it creates no dominant option and tunes no number. It informs the later transmit card (D-21), whose View fields will be the ship's estimate, never this table. Hidden truth cannot leak (D-68) because the report lives in `sim/tools/` as an offline evaluator, like `loop_minds.ail` (§5). It is a finding for the design, not a KPI, and nothing gates on its counts (Goodhart).

## Problem

1. **No light in the simulation reaches anyone.** `sim/earth_link.ail` stores the ship's plans home and Earth's aim (`sendPlan`, `aimAt`; V14). `sim/evidence.ail` hears other worlds' leakage from the ship's side (`radioRestReachLy`, `radarCrossingChance`; V13). Nothing runs the same budgets from a listener's side (temperament §Problem item 4: "none of that light ever reaches anyone in the simulation").
2. **The temperament design needs numbers before rules.** Its exposure section (§4.2) and the response shares (AT-24) depend on how many minds are exposed, how far away and how early. UL-D says this can be measured alone. Without it, AM6's rules would be designed blind.
3. **One budget is missing from the packages.** Earth's link is an optical beam (signals-and-instruments §3.1: "Optical and near-UV lasers … are the real link"). `sunholo/observe` 0.11.0 has the radio radiometer equation and blackbody photon rates, but no photon rate for a monochromatic transmitter at a given EIRP (V5). CLAUDE.md gate 3 puts that formula in the package first.

## Goals and non-goals

**Goals.** (G1) A pure, tested core `sim/exposure.ail`: emissions, listeners and the earliest galaxy year each emission reaches each listener above threshold. (G2) A report tool `sim/tools/loop_exposure.ail` and `make loop-exposure`: per-seed tables and the counts by year over 12 seeds. (G3) An independent Python oracle that reproduces the check rows and recomputes every table cell from the tool's listener dump. (G4) The finding written into this doc. (G5) The missing optical budget in `sunholo/observe` 0.12.0.

**Non-goals.** No change to `sim/loop/` (kernel, View, screens), no `GameState` field, no rules version, no golden or fingerprint change (D-224). No tuning: Design values are stated and swept only where §6 says.

## Design

### 1. Conventions

- **Units and frame:** c = 1, light-years and years, galaxy rest frame, Sol at the origin. Sources are static, so light from S at emission time t_e reaches L at t_e + |L − S| (the inverse of `lightcone.seenAt`, V9). Stars do not move (the kernel's convention, V9).
- **Galaxy year:** galaxy time t in years with **t = 0 at the voyage start from Sol**. This is the kernel's Sol opening ("Earth year 0", `loop_minds.ail` header, V23) and the time base of `stateAt` and of the gate spans (V16). Calendar mapping (D-221 A4, provisional): **AD = 2100 + t**. Earlier events have negative t (TV from 1936 is t = −164).
- **Report horizon:** t ≤ 10,000. "never" means not above threshold by t = 10,000. "By year Y" means first heard at t ≤ Y, including negative t.
- **Seeds and universe:** seeds **1–12** in the `select` universe (the play default). Truth comes from `newTruthIn(seed, { canonSetup("standard") | universe: "select" }, cat4)` on the measured catalogue with planets, exactly as `loop_chart_probe`'s `farbeacons` entry builds it (V19). The universe draw does not depend on the opening. The scripted voyage below starts at Sol at t = 0 whatever the setup's opening.

### 2. Listeners: who is counted

A **listener** is a world within 3,000 ly of Sol that is Technological at some time in [−164, 10,000]. That is the earliest any emission here exists, up to the horizon (temperament §4.2 condition 4: it listens only while technological). Each listener has a position and its technological spans [techT, endT) from its history's `mind`:

- **Catalogue tier (≤ 326 ly):** every `GateStar` of the truth's radio gate (`Measured.radio`), which already holds `(techT, endT)` per drawn world of every catalogue star (`truth.gateSpansOf`, V16). A catalogue listener's id is `<star id>#<k>`, where k is the span's index. The tool needs no new truth export.
- **Cell tier (326–3,000 ly):** `lab_source.cellCandidatesShellAged(seed, p, Sol, 0, 3000)`, the aged rare candidate layer clipped to 3,000 ly (V17). Spans are `[(m.techT, m.endT)]` from each Target's `history.mind`. The layer is complete for this report. It keeps every world whose trace overlaps the play window [−3,000, 100,000] (`cells.ail:52`–`:53`, V17). The report needs technological time inside [−164, 10,000], which lies within that window, so every listener is in the layer (the cells-doc argument, loop-real-chart-cells §1). Check EX-13 tests it on one seed.
- **Archive-planet hosts** (`Measured.catalogued`) are catalogue stars, so the gate covers them. EX-14 checks that every technological catalogued world's star is in the gate. If it is not, the tool adds the missing worlds and says so in the summary.

Cost: drawing the 3,000 ly rare layer takes about 33–73 s per seed on the VM (loop-dish-physics-reach V13, quoted as V18). The truth adds a few seconds. Twelve seeds therefore take about 10–15 min of CPU, so the target runs one process per seed (§7).

### 3. The emitters

Each emission is a record **(source position, on-interval [t_on, t_off], geometry, budget class)**. Geometry is either isotropic, or a ray with an angular tolerance.

**(1) Earth's leakage (Sol, isotropic, radio).** Both classes use the registry's existing transmitters (`sim/data/detect.ail`, V12) and the start dates the temperament doc already uses (D-221 A4, AT-28):

| Class | EIRP | Channel B | Look (integration) | On-interval | Source |
|---|---|---|---|---|---|
| TV video carrier | `tvLeak()`: 1.64 × 0.4 × 1 MW ERP = **656 kW** | 0.1 Hz | **30 days** (2,592,000 s), the listener's look, as `evidence.tvOver(s, stopLookS)` | t ∈ [**−164**, **−90**]: 2 Nov 1936 (Alexandra Palace) to the analogue end, Design 2010 (temperament §4.2.2) | OB-34/OB-35; D-221 A4/A5 |
| Planetary radar | `radarLeak()`: **2 × 10¹³ W** | 1 Hz | one crossing, `radarOnS()` = `typicalRadarOnS()` = **217.6 s** (OB-127) | t ∈ [**−139**, horizon]: Venus echo, Goldstone 1961 (AT-28). The registry's single radar class is used from 1961 (flagged, Risks) | OB-31/OB-51/OB-127 |

Radar is a sweeping beam, not an isotropic carrier. A listener is lit only during crossings, at the registry's rate for a random direction: `radarProgrammesPerWorld() × areciboRandomLitShare() / radarOnS()` per second (`evidence.radarCrossingChance`, V13). That is **8.272 × 10⁻⁵ crossings a year** (litShare 5.704 × 10⁻¹⁰; V26). The report gives radar two columns:
- **radar first possible:** the earliest t at which a crossing would clear threshold (light has arrived, within budget, listener technological). This is an envelope: "could have heard".
- **P(radar by 10k):** for a listener that stares at Sol whenever it is technological and in the radar's light, P = `radarCrossingChance(T_lit × yearS)`, where T_lit is the length of that overlap up to t = 10,000. At most 1 − e^(−0.8272) = **0.5627** (V26). Counts also show the sum of P, which is the expected number of listeners that actually caught a crossing. The 30-day look's chance (6.79 × 10⁻⁶) is printed in the header as the other extreme.

**(2) Earth's beam to the ship (Sol, a ray, optical).** The geometry is the kernel's own rule. Earth aims at the port of the newest plan it has heard (`earth_link.aimAt`), and the beam covers the ray from Sol through that port and beyond (`lightcone.onBeamLine(port, L, beamTolRad())`, tolerance **10⁻⁷ rad**; V14, V9). The tool builds the scripted voyage's `Link` with `earth_link.sendPlan`. Each beam segment is [`beamFrom`/heard time of plan k, heard time of plan k+1), as `aimAt` returns it. A listener on segment k's ray hears at max(t_on + |L|, techT) if that is before min(t_off + |L|, endT, 10,000). The budget is Design, from signals-and-instruments §3.1's illustrative link: **1 GW at λ = 1 µm through a 10 m aperture** (gain 4πA/λ² = 9.8696 × 10¹⁴ by `ladder.apertureGain(1.0, π·25, 1e-6)`; EIRP 9.8696 × 10²³ W by `ladder.eirpOfW`). Earth sends for the whole horizon (`emptyLink().sending = true`; Earth's fate is out of scope).

**(3) The ship's plans home (each port, a ray, optical), from a scripted voyage.** At each commit the ship sends its plan to Sol (`earth_link.sendPlan`; temperament §4.2 table: "the cone continues past Sol"). The plan from port A covers the ray from A through Sol and beyond: `onBeamLine(Sol − A, L − A, beamTolRad())`. That is the kernel's predicate with the origin moved to A, so no new geometry is introduced. Budget (Design, OQ-E2): **1 MW at 1 µm through the ship's 10 m aperture** (the reference telescope, `photon.referenceInstrument().apertureM` = 10; V11). This is 1/1,000 of Earth's, following §3.1's "much smaller transmitter". Each plan transmits for **30 days** from the commit (Design). A plan sent from home (inside 120 AU, `earth_link.atHome`) is not an interstellar emission, because Earth tracks the ship directly.

**The scripted voyage (Design; the same for every seed).** Ports are real catalogue stars, and the tool reads their positions from the measured catalogue at run time:
- P1 = TRAPPIST-1 (`Gaia DR3 2635476908753563008`), P2 = Aldebaran (`CNS5:1142`), the game's two curated destinations (`sim/data/stars.ail:31`, `:41`; V28).
- **Leg time rule:** legT(A→B) = 1.1 × |B − A| (a mean speed of c/1.1, about 0.909 c). The rule is causal and simple. The report does not model the ship's kinematics.
- t = 0: commit 1 at home, Sol → P1 (plan 1, heard at once; Earth's beam is on P1's ray from t = 0).
- Arrive at P1 at a1 = 1.1|P1|. Stay 10 years. Commit 2 at c2 = a1 + 10, P1 → P2 (plan 2 from P1; Earth hears it at c2 + |P1| and turns its beam to P2's ray).
- Arrive at P2 at a2 = c2 + 1.1|P2 − P1|. Stay 10 years. Commit 3 at c3 = a2 + 10, P2 → P1 (plan 3 from P2; Earth hears it at c3 + |P2| and turns back to P1's ray until the horizon).
- That gives three Earth-beam segments and two plans-home emissions. The tool prints the voyage's times and positions in the report header so the oracle can check them.

### 4. The Design receiver and the link budgets, from the listener's side

The report uses two receivers, each an existing package receiver, never a new one (OQ-E1):

| Receiver | Area | T_sys | n_pol | Where from |
|---|---|---|---|---|
| **dish** | `referenceDish()`: 100 m, efficiency 0.70, **5,497.8 m²** | **25 K** | 1 | observe `link.referenceDishAreaM2`, `referenceTsysK` (registry ruling 3); the ship's own dish = temperament A_L at x = 0 |
| **array** | `largeArray()`: **10⁶ m²** | 25 K | 1 | observe `link.largeArrayAreaM2` (registry's "later, large receiver") |
| **optical** (beams) | `photon.referenceInstrument()`: **10 m**, throughput **0.04**, 192 pixels, dark 3 × 10⁻⁵ s⁻¹ per pixel | — | — | observe `photon.referenceInstrument` (the ship's telescope), read in one resolution element at R = 140 about 1 µm (`photon.resolutionElement(1e-6, 140)`, as `detect.referenceTelescope` reads O₂ A) |

**Threshold:** S/N **10** (`seti.searchThresholdSnr()` = `evidence.narrowbandThreshold()`, V8). **Integration:** the class's look (table in §3); 30 days for the optical beams.

**Radio (leakage), existing functions only:** `snr = detect.leakSnr(receiver, leak, d)` (= `integratedSnr(linkSnr(EIRP, d, A, B, T_sys), n_pol, B, t)`, i.e. EIRP / (4π d² · 2kT_sys/A · B) · √(n_pol B t)). An emission is above threshold at L when snr ≥ 10. The equivalent reach is `detect.leakReachLy(receiver, leak, 10)`. Scratch-oracle values (V26), reproduced as EX-1 and EX-2:

| | dish | array |
|---|---:|---:|
| TV carrier, 30 days, S/N 10 | **1.538 ly** | **20.74 ly** |
| radar crossing, 217.6 s, S/N 10 | **457.05 ly** | **6,164.2 ly** |
| (radar crossing at S/N 5, the ship's hint: `radarHintReachLy`) | 646.37 ly (= the dish's rest radius 646.36, V18) | 8,717 ly |

**Optical (beams): needs the package (milestone X0).** The signal rate in the listener's aperture is a monochromatic photon rate:

    N_sig = fluxWm2(EIRP, d) × A_rx × τ × λ / (h c)        [photons s⁻¹]

The background is Sol's blackbody in the same band: `photon.photonRate(sunBlackbody(), d_Sol, 10, band, 0.04)`. Sol sits behind Earth's beam, and behind the plans for a listener past Sol. That is conservative for listeners between the port and Sol. Dark noise is `photon.darkRate(192, 3e-5)`. S/N = `photon.snr(N_sig, N_bg, N_dark, 30 d)`. The first expression is not in `sunholo/observe` 0.11.0 or `sunholo/relativity` 0.15.0 (V5), so **X0 adds to `sunholo/observe` 0.12.0 (additive minor, `[release] kind = "feature"`)**:

- `link.photonRateMono(eirpW, distanceM, lambdaM, areaM2, throughput) -> float`: the expression above, with contracts (all inputs > 0, throughput ≤ 1).
- `link.airyFirstNullRad(lambdaM, apertureM) -> float`: 1.21967 λ / D, the half-angle of a uniformly lit circular aperture's first null. It is used only for the sensitivity line (OQ-E3), and it also serves temperament AT-25 later.
- Check rows (next free ids; the highest in 0.11.0's tests is OB-244, V27): **OB-245** `photonRateMono` for 1 GW × `apertureGain(1, π·25, 1e-6)` at 1,000 ly into a 10 m aperture, τ = 1: **3.4694 × 10⁵ s⁻¹** (signals-and-instruments §3.1: "~3 × 10⁵ photons/s"); **OB-246** the same at 40 ly: **2.1684 × 10⁸ s⁻¹**; **OB-247** inverse-square: the ratio of OB-245 to OB-246 is (40/1000)² exactly to 10⁻¹²; **OB-248** `airyFirstNullRad(1e-6, 10)` = **1.21967 × 10⁻⁷ rad**; **OB-249** AT-25's spot 2 × `airyFirstNullRad(1e-6, 1e4)` × 0.1 ly = **230.8 km** (10⁻³ relative).

The game then pins `sunholo/observe` 0.12.0 (`sim/ailang.toml`, `ailang install`, `ailang lock`). Every existing export is unchanged, so every existing output is byte-identical (§8).

The scratch values show that beam budgets are not the binding limit within 3,000 ly. Earth's beam at 3,000 ly gives N_sig = 1,542 s⁻¹ at τ = 0.04 (1 GW), and the ship's plans give 1.54 s⁻¹ at 3,000 ly from the port (1 MW; V26). Both clear S/N 10 in 30 days against Sol's background. The tool still evaluates the budget for every pair, because the report must not assume it.

### 5. The firewall: a tool, never a View

- `sim/exposure.ail` (the pure core) imports no truth module and no world history. It takes listeners as plain records `{ id, pos, spans }` and emissions as data. It is physics and geometry over package functions, safe for the kernel's future `temper.ail` to call (temperament §7.2 lists `temper.ail` as a truth module).
- `sim/tools/loop_exposure.ail` imports `stapledons/sim/loop/truth` and reads `Measured.radio`, cell histories and spans. It is an offline evaluator like `sim/tools/loop_minds.ail` and `loop_holes.ail` (V21). It is not on the firewall's client list (`render`, `tools/loop_firewall.sh:73`), and it must never be.
- **Guards that keep it out of every View:** R1 (no client imports a truth module) does not apply to it because it is not a client. **R5** (a rendering client imports from the game only the contract's whitelist) fails any client that imports `loop_exposure` or `exposure`. X3 adds one **control** to `tools/loop_firewall.sh`: a scratch copy of `sim/tools/loop_play.ail` plus `import stapledons/sim/tools/loop_exposure (main)` must fail R5. The firewall's control count goes up by one.
- Nothing from the report enters `GameState`, the View, records or replays. The tool writes only under `$(SCRATCH)/loop-exposure/`.

### 6. Output

**Per seed** (`$(SCRATCH)/loop-exposure/seed-<n>.txt`): a header (seed, universe draw, listener counts by tier, the voyage's ports, times and positions, the receivers, every Design value with its source tag) and one row per listener, sorted by distance and then by id:

    id | d ly | tech span(s) | TV dish | TV array | radar dish | radar array | P(radar≤10k) array | beam | plans

Each year cell is a galaxy year to 0.01 or `never`. `beam` and `plans` name the segment or plan that is heard first (`beam:P1@<t>`, `plan2@<t>`). There is also a machine line `exposure-counts seed=<n> …` and a JSON dump (`seed-<n>.json`: every listener's id, position and spans, the voyage, and every cell's value) for the oracle.

**Summary** (`make loop-exposure`, last block): counts of **distinct listeners** first heard by t ≤ 500 / 1,000 / 5,000 / 10,000 for each column (TV dish, TV array, radar-possible dish, radar-possible array, beam, plans, any leakage on the array, any emission). The radar expectation (ΣP) is shown per receiver. There is one row per seed, then a sum over the 12 seeds. One sensitivity line repeats the beam and plans counts with the Airy half-angle (`airyFirstNullRad(1e-6, 10)` = 1.22 × 10⁻⁷ rad) in place of `beamTolRad()` (OQ-E3).

### 7. Running it, determinism and parity

- `make loop-exposure`: for each seed in `EXPOSURE_SEEDS` (default `1 2 3 4 5 6 7 8 9 10 11 12`), the target `loop-exposure-seed-<n>` runs `$(LOOP_RUN) --bytecode --strict-bytecode --caps IO,FS --max-recursion-depth 1000000 --entry main --args-json '{"seed":<n>,"out":"…"}' sim/tools/loop_exposure.ail`. Then `--entry summary` reads the per-seed count lines (FS) and prints the table. Per-seed targets run in parallel under `make -j`. One seed takes about 1–1.5 min, so `make -j4 loop-exposure` takes about 4–5 min of wall time on an idle host (an estimate from V18; X4 measures it). The whole serial run is a **controller-run** report.
- **Determinism:** the tool is pure apart from file I/O, and the truth and cells are keyed draws. Running seed 7 twice gives byte-identical `seed-7.txt` and `seed-7.json` (EX-12).
- **Engines:** the pure core's named tests run on the strict VM and on the interpreter, and must give the same results (`sim/exposure_test.ail`, small and fast). The truth sweep itself is not run on the interpreter. Its inputs (cells, gate) are already compared engine against engine by `loop-chart-parity` (nightly), so a second comparison would add about 10× the runtime and no independent signal. The independent check is the oracle (§9).
- Every Design value is a named function in `sim/exposure.ail` (`earthBeamPowerW`, `shipPlanPowerW`, `beamLambdaM`, `beamApertureM`, `planSendDays`, `legTimeFactor`, `portStayYears`, `tvStartT`, `tvEndT`, `radarStartT`, `horizonT`, `startYearAd`). Each carries a `DESIGN` comment and its source, following `data/detect.ail`'s convention (V12).

### 8. No game rule, nothing byte-changes

No change to `sim/loop/**`, `sim/earth_link.ail`, `sim/evidence.ail`, `sim/data/**`, `sim/cells.ail` or `sim/lab_source.ail`. No new `Setup` field, rules version, header key or catalogue id (D-224). The observe bump is additive, and no replay or record names a package version (V30). These must stay byte-identical: `make loop-replay-test`, `make loop-tui-test` (screen goldens), `make loop-chart-test`, `make loop-test`, `make strict` and `make parity` (core). The new `make loop-exposure` is not added to `ci-loop`, `make test` or any nightly: it is a report.

## Check rows

Each row is checkable by hand. X1's oracle reproduces all of them, and X2's named tests assert them on the strict VM and the interpreter. The listener positions here are synthetic (they do not come from a seed). "Dish" and "array" are §4's receivers.

| Id | Case | Expected | Tolerance |
|---|---|---|---|
| EX-1 | Reaches at S/N 10: TV carrier over 30 days, dish / array | 1.5378 / 20.740 ly | 10⁻⁴ relative |
| EX-2 | Reaches at S/N 10: radar crossing 217.6 s, dish / array; and the dish's S/N 5 radar reach equals `radarHintReachLy(shipSuite())` | 457.05 / 6,164.2 ly; 646.37 ly | 10⁻⁴ relative; exact equality for the last |
| EX-3 | TV: listener at 1.0 ly, technological throughout; dish | heard at t = −163.00 | exact |
| EX-4 | TV: listener at 10 ly, technological throughout; dish / array | never / −154.00 | exact |
| EX-5 | TV shell end: listener at 10 ly, technological from t = −50 / from t = −85; array | never (the shell passed 10 ly during [−154, −80]) / −85.00 | exact |
| EX-6 | Radar: listener at 100 ly, technological from −500; dish | first possible −39.00 | exact |
| EX-7 | Radar: listener at 500 ly, technological throughout; dish / array | never (500 > 457.05) / 361.00 | exact |
| EX-8 | Radar expectation: a staring listener lit for 10,000 years | λ = 8.2721 × 10⁻⁵ per year; P = 0.56273 | 10⁻⁴ relative |
| EX-9 | Earth's beam (AT-17 form): a beam on a port 40 ly out on +x from t = 10; listener 100 ly out on +x, technological throughout | heard at t = 110.00 | exact |
| EX-10 | Earth's beam (AT-18 form): the same, listener 100 ly from Sol 5° off the ray; and 10⁻⁶ rad off (still beyond the 10⁻⁷ tolerance) | never; never | exact |
| EX-11 | Plans home: a plan sent at t = 55 from a port 40 ly out on +x, for 30 days; listener 100 ly out on −x (beyond Sol on the ray from the port), technological throughout | heard at t = 55 + 140 = 195.00 | exact |
| EX-12 | Determinism: `seed-7.txt` and `seed-7.json` from two runs | byte-identical (`cmp`) | exact |
| EX-13 | Completeness of the cell tier (seed 7): every world of `cellTargetsInBallAged(seed, p, 3000, (1000,0,0), 59)` (the full leaf, both layers) that is Technological at some t in [−164, 10,000] is among the listeners | 0 missing | exact |
| EX-14 | Archive hosts: every Technological-in-window world of `Measured.catalogued` (seed 7) has its star among the gate's stars | 0 missing (else listed and added, §2) | exact |

## Acceptance criteria

Every command runs in the worktree with `AILANG=runtime/bin/ailang` (v1.0.0). Times are expectations. Anything over about 7 min is marked **controller-run**.

| # | Criterion | Command | Expected |
|---|---|---|---|
| AC1 | observe 0.12.0 adds the two functions with OB-245..OB-249, and nothing else changes | in the package source: `ailang test` and `ailang pkg quality` | all tests pass; 0 gates; `git diff` touches only `link.ail`, `link_test.ail`, `CHANGELOG.md`, `ailang.toml`, `_smoke.ail` |
| AC2 | The game pins observe 0.12.0 and still type-checks | `grep -n '"sunholo/observe" = "0.12.0"' sim/ailang.toml && $AILANG check --package sim` | one line; exit 0 |
| AC3 | The committed lock matches the pin and resolves reproducibly | `make deps` (Makefile:79–83: `ailang lock`, then `git diff --exit-code` on `sim/ailang.lock` ignoring `generated_at`) | exit 0, after the X0 commit includes the regenerated `sim/ailang.lock` |
| AC4 | The oracle reproduces EX-1..EX-11 and is allowlisted | `python3 tools/loop_exposure_ref.py --check && make python-guard` | `loop-exposure-ref: 11/11 rows ok`; guard passes |
| AC5 | The pure core's named tests pass on the strict VM and on the interpreter | `cd sim && $AILANG test --strict-bytecode exposure_test.ail && $AILANG test exposure_test.ail` | both report the same pass count, 0 failures |
| AC6 | The pure core runs on the strict VM (no evaluator fallback) | included in AC5's `--strict-bytecode` run | exit 0 |
| AC7 | One seed's report runs and is deterministic (EX-12) | `make loop-exposure EXPOSURE_SEEDS=7 && cp .godot/tmp/loop-exposure/seed-7.txt /tmp/e7a && make loop-exposure EXPOSURE_SEEDS=7 && cmp /tmp/e7a .godot/tmp/loop-exposure/seed-7.txt` | about 3 min; `cmp` silent |
| AC8 | The oracle recomputes every cell of seed 7 from the dump | `python3 tools/loop_exposure_ref.py --dump .godot/tmp/loop-exposure/seed-7.json` | `loop-exposure-ref: seed 7 all <n> rows agree` |
| AC9 | EX-13 and EX-14 hold | `make loop-exposure EXPOSURE_SEEDS=7 EXPOSURE_CHECKS=1` | the tool prints `EX-13 missing=0` and `EX-14 missing=0` |
| AC10 | The firewall keeps the tool out of every client | `make loop-firewall` | passes, with one more failing control than before (the R5 control of §5) |
| AC11 | No kernel, data or golden change | `git diff --stat origin/play/loop-lab -- sim/loop sim/earth_link.ail sim/evidence.ail sim/data sim/cells.ail sim/lab_source.ail playtests` | empty |
| AC12 | Loop play gates unchanged | `make play-quick`; `AILANG=runtime/bin/ailang make loop-replay-test loop-firewall` | green (`loop-replay-test`: controller-run if it exceeds 7 min) |
| AC13 | The full report over 12 seeds, and the finding in this doc | **controller-run:** `make -j4 loop-exposure`; then `python3 tools/loop_exposure_ref.py --dump` over each `seed-<n>.json` | a summary with 12 seed rows and the sum; the oracle agrees on all 12; §Finding filled with the table |

## Sub-milestones and estimates

| Id | Work | LOC | Gates (each ≤ ~7 min unless marked) | After |
|---|---|---:|---|---|
| **X0** | **Package first:** `sunholo/observe` 0.12.0: `link.photonRateMono`, `link.airyFirstNullRad`, OB-245..OB-249 tests, CHANGELOG, `[release] kind = "feature"`, `ailang pkg quality`, publish (standing approval). Then the game pins it (`sim/ailang.toml`, `ailang install`, `ailang lock`) | ~110 | AC1, AC2, AC3; `make play-quick` | — |
| **X1** | Oracle `tools/loop_exposure_ref.py` (role `oracle`, in `tools/python-allowlist.txt`): independent radiometer and photon-rate arithmetic, light-time and ray geometry, the scripted voyage's times. `--check` covers EX-1..EX-11; `--dump` recomputes a seed file | ~220 | AC4 | — (parallel with X0) |
| **X2a** | `sim/exposure.ail` part 1: types (`Listener`, `Emission`, `Heard`), Design values, the leakage emitters, the receivers' S/N via `detect.leakSnr`, interval logic (first heard = max(t_on + d, techT) inside min(t_off + d, endT, horizon)), the radar expectation via `evidence.radarCrossingChance`. Tests EX-1..EX-8 in `sim/exposure_test.ail` | ~230 | AC5, AC6 | X1 |
| **X2b** | `sim/exposure.ail` part 2: the scripted voyage on `earth_link` (`emptyLink`, `sendPlan`, `aimAt`, `beamFrom`), Earth's beam segments, plans home with the moved-origin `onBeamLine`, the optical budget (observe 0.12.0 `photonRateMono`, `photon.photonRate`, `darkRate`, `snr`), the Airy sensitivity. Tests EX-9..EX-11 | ~220 | AC5, AC6 | X0, X2a |
| **X3** | `sim/tools/loop_exposure.ail` (catalogue load as in `loop_chart_probe`, truth, listeners from gate and cells, table, counts, JSON dump, `summary` entry, EX-13/EX-14 under `checks`); `mk/loop.mk` targets `loop-exposure` and `loop-exposure-seed-%`; the firewall R5 control | ~240 | AC7, AC8, AC9, AC10, AC11, AC12 | X2b |
| **X4** | The full 12-seed run, the oracle over every dump, and the finding written into this doc's §Finding (numbers only, no ruling) | docs ~40 | AC13 (**controller-run**) | X3 |

Order: X0 ∥ X1 → X2a → X2b → X3 → X4.

## Finding (to be filled by X4)

X4 replaces this section with the summary table (12 seeds and the sum) and two or three plain sentences. **What the formulas already say (expectations, not measurements):** the dish hears Earth's TV carriers within 1.54 ly, closer than any star, so in the dish column only radar can expose anyone, and only within 457 ly. A km² array hears TV within 21 ly and radar crossings across the whole 3,000 ly sphere, so the radar column is bounded by light travel (Sol + 2,861 years for the sphere's edge) and by each world's technological span. Even then, a staring listener catches a crossing in 10,000 years with probability at most 0.56. The two beams' budgets clear threshold everywhere inside 3,000 ly. Their 10⁻⁷ rad rays hold essentially no listener unless a port star hosts one, so the expected finding is that **aimed light exposes almost nobody and leakage is what exposes Earth**. Temperament §4.4 and the AM-A1 card should weigh exactly this. If the measurement disagrees, the doc says so.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The 3,000 ly cell sphere costs 33–73 s per seed, so 12 seeds exceed one gate's 7 min | One process per seed, `make -j`; the executor's gates use seed 7 only (AC7–AC9); the full run is controller-run (AC13) |
| The source of observe 0.11.0 is not on the ailang-packages checkout's fetched `main` (V31), so X0 might start from the wrong tree | X0 starts from the registry copy of 0.11.0 (`~/.ailang/cache/registry/sunholo/observe/0.11.0`, the published bytes) or the branch `gh` shows published it; AC1's diff check proves only the five files changed |
| The single registry radar class (Arecibo's 2 × 10¹³ W) from 1961 overstates early radar, and Arecibo's 2020 loss is ignored | Flagged in the header and here. Temperament AM11 owns the per-class history (D-221 A5); the report's emitters are data rows, so AM11 adds or changes rows without new code |
| Optical receivers on alien worlds are an assumption | Stated as Design; the beam and plans columns are labelled "optical, 10 m"; OQ-E1 |
| D-221's AD 2100 start is provisional | The calendar appears only in the header and EX-3..EX-7's t values; `startYearAd` is one function |
| A reader takes the counts as a target | The doc and header say "a finding, not a gate". It is not in any CI tier or nightly (§8) |
| The gate's spans diverge from populated worlds' histories | EX-14, plus the gate's own lossless rule (loop-real-chart-radio M2) |

## Conflict surface

New files: `sim/exposure.ail`, `sim/exposure_test.ail`, `sim/tools/loop_exposure.ail`, `tools/loop_exposure_ref.py` and their `.uid` files if Godot writes any (none: `.ail` and `.py` are not Godot resources). Edited: `sim/ailang.toml`, `sim/ailang.lock`, `mk/loop.mk` (append only), `tools/loop_firewall.sh` (one control), `tools/python-allowlist.txt` (one line), and this doc. No edit to any kernel module. Temperament AM6 will later import `sim/exposure.ail` from `temper.ail` and add emitter rows. That is additive.

## Open questions (each with the default the loop proceeds on)

| Id | Question | Default |
|---|---|---|
| OQ-E1 | Which receiver is "the" listener's? Temperament §4.1 has a continuum A_L = A_ship · 10^(3x) | **Both existing package receivers (dish and 1 km² array)** for radio, and the 10 m reference telescope for the optical beams. AM6 adds the continuum |
| OQ-E2 | The ship's plan transmitter: power and band | **1 MW at 1 µm through 10 m (Design)**, 1/1,000 of Earth's §3.1 link. A single named function; the report header prints it |
| OQ-E3 | Beam width: the kernel's 10⁻⁷ rad tolerance or the Airy half-angle of the Design aperture (1.22 × 10⁻⁷ rad)? | **The kernel's `beamTolRad()`**, so the report agrees with the in-beam rule the ship lives by. The Airy count is printed as a sensitivity line |
| OQ-E4 | Radar: "could have heard" or "did hear"? | **Both:** first-possible year (envelope) and P for a staring listener (expectation); the 30-day look's chance in the header |
| OQ-E5 | Leak classes with no registry EIRP (military radar 1938/1940, Moon radar 1946, mobile towers 1990, digital TV after 2010) | **Excluded** until a registry row exists; AM11 adds them as data rows |
| OQ-E6 | Universes: `select` only, or also `pure`? | **`select` seeds 1–12** (the play default; matches `loop-far-beacons`' seeds). `EXPOSURE_UNIVERSE=pure` is a variable, not a default |
| OQ-E7 | Does Earth keep beaming to the horizon? | **Yes** (`emptyLink().sending`); Earth's fate is out of scope |
| OQ-E8 | The calendar: AD 2100 at t = 0 | **D-221's provisional 2100** |

## Deliverables

`sunholo/observe` 0.12.0 published and pinned; `sim/exposure.ail` and `sim/exposure_test.ail`; `sim/tools/loop_exposure.ail`; `make loop-exposure` and `loop-exposure-seed-%` in `mk/loop.mk`; the firewall control; `tools/loop_exposure_ref.py` (oracle) and its allowlist line; the sprint JSON; a changelog entry; this doc's §Finding filled by X4.

## Verification log

Commands run in the worktree at `2e1d242e` (unless another path is shown), 2026-12-21. `O=~/.ailang/cache/registry/sunholo/observe/0.11.0`, `R=~/.ailang/cache/registry/sunholo/relativity/0.15.0`. Scratch files are only in `/tmp/ll19spike/` (a throwaway spike, not tracked).

| # | Claim | Command | Observed |
|---|---|---|---|
| V1 | Which AILANG was available | `ls runtime/bin`; `which ailang; ailang --version` | `runtime/bin`: No such file or directory; `/Users/…/go/bin/ailang`, `AILANG v1.2.0`, commit `4d26ca1`, which is not the pinned v1.0.0. No `ailang` command was run for this doc; the executor uses the pin |
| V2 | The base | `git log --oneline -1` | `2e1d242e Merge pull request #572 into play/loop-lab` |
| V3 | Package pins | `grep -n 'observe\|relativity' sim/ailang.toml` | `:54` `"sunholo/relativity" = "0.15.0"`; `:55` `"sunholo/observe" = "0.11.0"` |
| V4 | The radio link budget in observe | `cat $O/link.ail` | exports `dishAreaM2`, `sefdWm2Hz`, `fluxWm2`, `linkSnr`, `integratedSnr`, `reachM`, `eirpFromErpW`; `referenceDishAreaM2() = dishAreaM2(100.0, 0.70)`, `referenceTsysK() = 25.0`, `largeArrayAreaM2() = 1000000.0` |
| V5 | No monochromatic photon rate or laser link in either package (negative, with control) | `grep -l -i 'laser\|friis\|photonRateMono\|monochromatic' $O/*.ail $R/*.ail \| grep -v _test \| wc -l`; control `grep -c 'export pure func photonRate' $O/photon.ail` | `0 files`; control `1` |
| V6 | Ladder functions used | `grep -n 'export' $O/ladder.ail`; `sed -n 157,162p; 225,240p` | `:46` `apertureGain` (4π·eff·A/λ²), `:62` `eirpOfW`, `:157` `litShare = fTx*fBeam/fSky`, `:233` `typicalRadarOnS`, `:238` `areciboRandomLitShare` |
| V7 | 217.6 s and 646.4 ly in the registry rows | `grep -n '217\.' $O/ladder_test.ail` | `:66` "OB-127: on signal 217.6 s"; `:68` "OB-129: a hint at 646.4 ly for 217.6 s" |
| V8 | Threshold S/N 10 | `grep -n 'func searchThresholdSnr' -A1 $O/seti.ail`; `grep -n export $O/constants.ail` | `:145` `= 10.0`; `constants.ail:53` `snrHint() = 5.0`, `:54` `snrStrong() = 10.0`; `evidence.ail:443` `narrowbandThreshold() = searchThresholdSnr()` |
| V9 | Light-cone functions and conventions | `sed -n 1,100p $O/lightcone.ail` | header: c = 1, ly and years, Sol origin, "sources are static … the light-travel time is the distance exactly"; `:30` `seenAt`; `:64` `onBeamLine(port, p, angTol)` = `dot > 0 && atan2(|p×port|, dot) <= angTol` |
| V10 | Beam helpers | `grep -n export $O/beacon.ail` | `:76` `insideBeam(offAxisM, beamRad, distanceM)`; `:112` `designBeaconEirpW() = 1e17` (not used here) |
| V11 | Photon functions and the reference telescope | `grep -n 'export' $O/photon.ail`; `sed -n 186,197p; 318,320p` | `:56` `sunBlackbody`, `:77` `resolutionElement`, `:137` `photonRate`, `:189` `diffractionRad = λ/D`, `:286` `darkRate`, `:297` `snr`; `referenceInstrument() = { apertureM: 10.0, throughput: 0.04, …, nPix: 192.0, darkPerPixS: 3e-5, … }` |
| V12 | The game's receivers and leak classes | `cat sim/data/detect.ail`; `grep -n 'func referenceDish\|…' sim/data/detect.ail` | `:28` `Receiver`, `:30` `Leak`; `:38` `referenceDish`; `:39` `largeArray`; `:41` `radarLeak` 2e13 W, 1 Hz, 1 s; `:43` `tvLeak` `eirpFromErpW(1000000.0,0.4)`, 0.1 Hz, 3600 s; `:44` `shipSuite` `stopLookS:2592000.0`; `:57` `radarProgrammesPerWorld() = 1.0`; `:86` `leakSnr`; `:88` `leakReachLy`; DESIGN-tag convention in the header |
| V13 | Ship-side radio functions | `grep -n 'func radarOnS\|func radarCrossingChance\|…' sim/evidence.ail`; `sed -n 168,186p` | `:433` `radarOnS() = typicalRadarOnS()`; `:436` `radarCrossingChance(lookS)`; `:446` `radarReachLy`; `:447` `tvReachLy`; `:452` `radioRestReachLy`; `:175`–`:185` `emissionAt`: `tv: s == Technological` ("Only a technological world leaks") |
| V14 | Earth's link | `cat sim/earth_link.ail`; `grep -n 'func beamTolRad\|…'` | `:59` `emptyLink` `sending: true`; `:63` `beamTolRad() = 0.0000001`; `:73` `atHome` (120 AU); `:78` `sendPlan` (heardT = sentT + |from|, at once from home); `:87` `beamFrom`; `:119` `aimAt`; `inBeam` uses `onBeamLine(m.port, p, beamTolRad())` |
| V15 | A world sits at its star's position | `sed -n 159,164p sim/evidence.ail` | `targetOf` … `pos:row.pos` |
| V16 | The radio gate's spans and the truth's shape | `grep -n 'func gateSpansOf' -A12 sim/loop/truth.ail`; `grep -n 'export pure func newTruthIn\|export type Measured\|…'`; `sed -n 181,215p` | `:73` `GateStar = { row, spans: [(float, float)] }`; `:259`–`:263` spans = `(m.techT, m.endT)` from `historyOf(…).mind`; `:76` `Measured`; `:181` `newTruthIn`; `:191` `farPool = if measured then [] …`; `:221` `populated` is private (`pure func`, no export); `:302` `radioGateIn` |
| V17 | The cell scan and its window | `grep -n 'func cellCandidatesShellAged\|func cellCandidatesNearAged' sim/lab_source.ail`; `grep -n 'playWindow\|3000.0' sim/cells.ail` | `lab_source.ail:733`, `:737` (both clipped to `re3RadiusLy()`); `cells.ail:34` `re3RadiusLy() = 3000.0`; `:52` `playWindowLoYr() = 0.0 - 3000.0`; `:53` `playWindowHiYr() = 100000.0` |
| V18 | The sphere's cost and the dish's rest radius | `grep -n -i 'farcost\|seconds\|3,000 ly' design_docs/planned/r3/loop-dish-physics-reach.md`; `sed -n 5p` | `:41` seed 7 select: 284 rare candidates to 3,000 ly; `:43` "1,000 ly ~3 s, 2,000 ly ~23 s, 3,000 ly ~65 s"; `:93` seed 7 select 73.1 → 60.9 s, pure 34 → 33.2 s; `:5` "the dish's leak radius, 646.36 ly" |
| V19 | How the probe builds a measured truth for seeds 1–12 | `sed -n 100,143p; 356,375p sim/tools/loop_chart_probe.ail` | `farRow`: `newTruthIn(seed, { canonSetup("standard") \| universe: mode }, cat)`, seeds `[1..12]`; `main` loads `data/starmap/reach_100pc.bin`, `measuredCatalogue(…)`, `withPlanets(…)` under `{IO, FS}` |
| V20 | The report-target pattern | `sed -n 140,185p mk/loop.mk`; `grep -n '^LOOP_RUN\|^SCRATCH\|^AILANG' mk/*.mk Makefile` | `loop-minds` (`:154`), `loop-holes` (`:171`–`:173`, `--strict-bytecode --caps IO`) "a finding for Mark, not a gate"; `mk/loop.mk:5` `LOOP_RUN = env -u AI_LIVE $(AILANG) run --quiet --package-dir sim`; `Makefile:13` `SCRATCH := .godot/tmp` |
| V21 | The firewall's clients and R5 | `sed -n 1,30p; 66,92p tools/loop_firewall.sh`; `grep -n '^loop-firewall:' mk/loop.mk` | R1 (`:11`), R5 whitelist (`:20`–`:25`); `:73` `render=…` lists `sim/tools/loop_play.ail` and no other `sim/tools/` file; `mk/loop.mk:128` "18 failing controls" |
| V22 | Python policy | `head -12 tools/python-allowlist.txt; grep -n oracle …`; `git grep -n -A4 '^python-guard:' Makefile` | roles `oracle`, `harness`, `spike`, `evidence`, `port`; oracle examples `tools/rng_ref.py` (`:21`); `Makefile:1179` `python-guard` runs `tools/python_guard.sh` |
| V23 | Galaxy time zero | `sed -n 1,12p sim/tools/loop_minds.ail`; `sed -n 25,100p sim/loop/types.ail` | loop_minds: "from the opening at Sol (Earth year 0)"; `types.ail:82` `canonSetup`; canon's clocks 24,000 / 16,000 / 10,000 |
| V24 | Temperament's exposure and check rows | `grep -n '^#### 4.1\|^#### 4.2 \|^##### 4.2.1\|^| AT-17\|^| AT-18\|^| AT-28\|^| AM6\|^| AM11' design_docs/planned/r3/loop-alien-temperament.md` | `:288`, `:292`, `:309`, `:510`, `:511`, `:521`, `:625`, `:630` |
| V25 | UL-D | `grep -n 'Dark forest, precisely (UL-D)\|^\| UL-D' design_docs/planned/r3/universe-lab.md` | `:208`; `:380` "about 800 for exposure" |
| V26 | Scratch-oracle numbers (throwaway spike, the formulas of V4, V6, V12) | `python3 -I /tmp/ll19spike/r.py`; `python3 -I -c '…litShare…'` | dish A 5,497.787 m² (12.556 Jy); TV 30 d S/N 10: dish 1.5378 ly, array 20.740 ly; radar 217.6 s S/N 10: dish 457.054 ly, array 6,164.15 ly; S/N 5: dish 646.372 ly, array 8,717.43 ly; 1 GW·(π10/1µm)² EIRP 9.8696e23 W: 3.4694e5 s⁻¹ at 1,000 ly, 2.1684e8 at 40 ly, ×0.04 at 3,000 ly 1.5420e3; ship 1 MW at 3,000 ly ×0.04 1.542; litShare 5.70386e-10, λ 8.27206e-5 yr⁻¹, P(10k) 0.562731, P(30 d) 6.794e-6; shells 164 and 139 ly |
| V27 | Highest OB id in observe 0.11.0's tests | `grep -o 'OB-[0-9]*' $O/*_test.ail \| sed 's/.*OB-//' \| sort -n \| tail -1` | `244` |
| V28 | The ports | `grep -n -o '{ id: "[a-z0-9-]*", name: "[^"]*", catalogueId: "[^"]*"' sim/data/stars.ail` | `:31` Aldebaran `CNS5:1142`; `:41` TRAPPIST-1 `Gaia DR3 2635476908753563008` |
| V29 | Where D-221 is recorded on this branch (negative on the charter, with control) | `grep -n 'D-221\b' design_docs/stapledon-mission.md`; `git grep -l 'D-221'` | charter: no lines; control: `loop-alien-temperament.md`, `loop-salvation-billiards.md`; temperament `:311` "The voyage starts in 2100 (D-221; provisional …)". The ledger row lives on the record branch, so this doc cites the temperament doc |
| V30 | No replay or record names a package version (negative, with control) | `git grep -n '0\.11\.0\|interface_hash' -- 'sim/loop/*.ail'`; control `grep -c '0.11.0' sim/ailang.toml` | only comments (`viewbank.ail:5`, `:8`, `:553`; `viewbank_test.ail:267`); control `1` |
| V31 | The observe source location | `ls -d ~/dev/sunholo-data/ailang-packages/packages/observe`; `git -C ~/dev/sunholo-data/ailang-packages show origin/main:packages/observe/ailang.toml \| grep version`; `sed -n 45,47p $O/ailang.toml` | the directory is absent in that checkout; its fetched `origin/main` shows `version = "0.2.2"` (stale fetch); the registry copy is 0.11.0 with `[release] kind = "feature"` |
| V32 | The design repo's §3.1 numbers (the design repo is not at `../stapledons-design`; read from a side clone's `origin/main`, `37f233d`, 2026-12-03) | `ls ~/dev/sunholo-data \| grep -i stapl`; `git -C ~/dev/sunholo-data/stapledons-design-observe show origin/main:features/next/signals-and-instruments.md \| grep -n '1 GW laser\|Friis\|much smaller transmitter'` | only `stapledons-design-{biospheres,hole,observe}` side clones; `:110` "Friis with apertures …, 10 m apertures"; `:115` "1 GW laser at 1 µm, at 1,000 ly \| ~3 × 10⁵ photons/s"; `:141` "the ship's much smaller transmitter" |
| V33 | Laser vs radio for Earth's link | same file, `sed -n 95,142p` | "Radio: nearby stars, ship at rest. Effectively useless beyond that." "Optical and near-UV lasers from large apertures in Earth orbit are the real link." |
| V34 | The lock gate's name | `sed -n 76,83p Makefile` | `:79` `deps:` "fetch locked AILANG packages into the cache; fail if the resolution would change"; `:80` `cd sim && $(AILANG) lock`; `:83` `git diff --exit-code -I '"generated_at"' sim/ailang.lock …` |
