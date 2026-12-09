# R3-INNER-OUTER-PLAY: Small-Town Bubble Governance, Education Policies, Orbital Contact (`Track K`), and the Inner-Shapes-Outer Playable Loop

**Status:** **Approved** 2026-12-09 (Mark, attended: *"yes and unauthorised events can happen a lot, up to and including mutiny and murder etc. having a peaceful interior ship has galaxy wide consequences etc"*; **OQ1–OQ4 approved as recommended, OQ5 approved and expanded to the full Unauthorized Escalation Ladder through sabotage, frequent rogue broadcasts, political murder aboard, and mutiny**). Created 2026-12-09 from Mark's attended direction: *"how do we play a fun game?"*, *"I take it these are just mockups and we will have it more in game graphics"*, *"the comms and earth communication - does that have impact on our journey other than seeing how alien we are becoming? the crew and cohorts imagine should have a lot of politics and biodome crises management and gardening/curation aspects? the telescope ledger is nice, and I guess as we get upgrades we get more options and things we can do in each of these screens? i guess the starting star chart should be linked to the telescope surveys - it would start there then we examine on the map to get the physical distances involved? there is this interior vs exterior I want to stress. I also dont see what happens when we arrive at a planet so much? where do we exchange or discover or interact or learn from the inhabitants?"*, and *"yes and education policies - we are a government of a small town... internal external means the things we decide within the bubble impacts the universe outside. introspection vs external forces."*
**Release:** R2 / R3 cross-cutting · **Milestone:** Track **K** (`K2`–`K5`) of [R3 Signals and Contact](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r3-signals-and-contact.md) + in-game civic display of [R2-CREW-POP](../../planned/r2/crew-population.md) + live playable unification of Waves 4–7 (`RE1`–`RE3`, `UL2`, `SD1`–`SD3`).
**Priority:** P0 for playable fun. Unifies the verified physics, reach, selection, and strategy engines into one cohesive, in-engine 3D Godot strategy-and-society game (`make run` / `make publish-dev`).

**Implements** (`sunholo-data/stapledons-design`):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6 and [vision/premise-and-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/premise-and-loop.md) §§1–7: three clocks (`100` ship yr, `100,000` Earth yr, `1,000,000` epilogue), salvation paths, hidden `1-in-N` anthropic luck unsealed at the Spire endgame.
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §§1–7: *"one engine, two tempos — micro internal influencing macro external"*; crew voice and consent shaping outbound transmissions; efficiencies and philosophies returning across the Higgs wall (`D-11`).
- [features/next/contact-console.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md) §§1–8: 5-pane Contact Console (`Listen`, `Decode`, `Compose`, `Exchange log`, `Worlds`), in-system vs. interstellar light-lag regimes, Lincos mathematical primers, alien value axes, blueprints/maps/philosophies/warnings/favours, and unauthorized near-mutiny transmissions.
- [features/future/bubble-society.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/bubble-society.md) and [features/next/bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) §§2–6: ~1,000 → 1,500 multi-generational town (`Founders`, `Ship-Born`, `Ship-Native`), faction value drift, civic rituals against the Meaning Crisis, and the 8 closed-loop Bubble resources.
- [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §§2–7 and [features/next/destination-finder.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/destination-finder.md) §§1–8: light-cone observation, Earth beam `triangleExcess`, and time-led journey costs.
- Ledger (`design_docs/stapledon-mission.md`): **D-7** (AI words/choices recorded as sim inputs), **D-11** (only light crosses the bubble wall; zero material trade), **D-20 / D-21** (sim owns decisions and numbers; model writes words), **D-67 / D-68** (in-world voice; information firewall; loop & `1-in-N` luck kept secret until reveal), **D-69** (closed 8-resource ledger), **D-71 / D-73 / D-75** (births as captain's duty; ~1,000 → 1,500 cohorts; galaxy runs on its own clock; worlds talk once introduced), **D-100 / D-103 / D-135 / D-141** (painted 3D Bridge & Commons civic level with open-rim starbow and painted townsfolk), **D-150** (`0 ms` seated/dock strategy access), **D-153 (3) / D-154** (`100,000-yr` clock; SI physics first, explicit `DESIGN` reasons for every departure).

**Depends on** (measured on `main` @ `215a9928`):
- AILANG `v1.0.0-rc.5` (`runtime/bin/ailang`), `sunholo/relativity` `0.14.1`, `sunholo/celestial` `0.7.1`, `sunholo/worlds` `0.3.1`, `sunholo/observe` `0.2.2`, `sunholo/crew_core` `0.6.1`, `sunholo/social_dynamics` `0.4.1`.
- Existing sim & 3D Godot modules (`V1`–`V12`): `sim/crew.ail`, `sim/crew_resources.ail`, `sim/earth_link.ail`, `sim/finder.ail`, `sim/data/offers.ail`, `sim/signature_ladder.ail`, `sim/cells.ail`, `sim/universe.ail`, `sim/strategy_decisions.ail`, `sim/orchestrator.ail`, `demos/ship_geometry_demo.tscn`, `demos/ship_commons.gd`, `ui/observation_panel.gd`, `ui/galaxy_map.gd`, `ui/comms_station.gd`, `ui/crew_console.gd`, `ui/strategy_dock.gd`.

**Estimated:** ~3,600 LOC (pure AILANG town governance, blueprint progression & contact-network perturbation modules, protocol `2.21` sidecar wiring, 3D Godot Bridge/Commons/Orbit UI panels, Gate 7 `Inner ↔ Outer` self-play illumination, and headless playthrough tests), 5 sub-milestones (`IO1`–`IO5`).
**Evidence:** every codebase claim is backed by a row in the [Verification log](#verification-log), pinned to `main` @ `215a9928`.

---

## Game vision alignment

Scored with `.claude/skills/game-vision-designer/SKILL.md` against [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md), the normative specs (`relativity-spec.md`, `higgs-bubble.md`), and Gate 7 ([strategy-playtest-and-spire-director.md](strategy-playtest-and-spire-director.md)).

| Pillar | Relevance | Score | Notes |
|---|---:|---:|---|
| **1. Choices Are Final** | ++ | +2 | A curriculum taught for 25 ship-years reshapes `Ship-Born` and `Ship-Native` cohorts irreversibly; a Lincos primer, star map, or unauthorized faction leak sent at $c$ cannot be recalled and evolves external civilizations across millennia (`civ-mirror`). No save/reload or outcome preview. |
| **2. The Game Doesn't Judge** | ++ | +2 | No curriculum, birth policy, or contact stance is labelled "optimal" or morally scored. Educating a cautious `Preserver` town keeps the Commons biodome thriving while letting distant beacons die unanswered; educating daring `Wanderer` linguists seeds an interstellar league while alien philosophies fracture Earth loyalty. |
| **3. Time Has Emotional Weight** | ++ | +2 | Couples the two tempos physically: while your town debates school curricula, garden blight, and birth permits over `20` proper years, `1,500` years pass outside (`planBurnCoastBurn`). Staying in or leaving Earth's heard beam (`earth_link.inBeam`) determines whether centuries of human R&D reach you or vanish into `linkWindow` silence. |
| **4. The Ship Is Home** | ++ | +2 | Grounds governance visually in the painted 3D **Commons** (`+57 m` court, planted alcoves, 42 painted townsfolk under the open-rim starbow, `D-135`/`D-141`) and **Bridge** (`+82 m` bow glass). You govern a 1,000-person town—schools, gardens, births, rituals—not abstract spreadsheets. |
| **5. Grounded Strangeness** | ++ | +2 | Strict `D-11` physics: zero ore mining or drag-and-drop cargo. Worlds exchange *only light*—noisy spectra, mathematical Lincos primers with partial translation confidence (`0..100%`), efficiency blueprints that save internal waste, and non-human value axes that can convert youth cohorts. |
| **6. We Are Not Built For This** | ++ | +2 | Models generational alienation (`Founders` → `Ship-Born` → `Ship-Native`), the Meaning Crisis on multi-millennium legs, philosophical contagion from `Remnant` grief broadcasts, and dissident cohorts hijacking an antenna window (`signal`) to beam unauthorized transmissions when pushed into `breaking`. |
| **Hard sci-fi authenticity (spec)** | ++ | +1 | Every distance, SNR, light-cone epoch, Doppler factor, Earth beam angle (`1e-7 rad`), and $E/c^2$ mass bill flows unaltered from `sunholo/relativity` `0.14.1`, `sunholo/observe` `0.2.2`, and `sunholo/worlds` `0.3.1`. Every `DESIGN` prevalence or policy rate carries an explicit gameplay `reason` (`D-153 (3)`). |
| **Net** | | **+13** | **Go.** Zero negative pillars. Five concrete calibration/canon touchpoints are surfaced in **OQ1–OQ5**. |

---

## Problem

1. **Waves 4–7 built the epic `3,000 ly` / `1-in-N` engines in pure AILANG, but the live 3D Godot sidecar (`protocol 2.20`) does not yet expose them in play.**
   - `bridge/sim_bridge.gd` (`SESSION_MINOR = 20`, `V1`) and `sim/protocol.ail` (`V2`) wire up to Wave 4's passive `326 ly` / `1 s` radar finder (`sim/finder.ail`, `456` LOC, `V3`).
   - Wave 5's `sim/strategy_decisions.ail` (`681` LOC, `V4`), Wave 6's `sim/orchestrator.ail` (`789` LOC, `V5`), and Wave 7's `sim/signature_ladder.ail` (`608` LOC, `V6`), `sim/cells.ail` (`633` LOC, `V6`), and `sim/universe.ail` (`494` LOC, `V6`) run in standalone headless gates and browser harnesses (`:8479`), not yet in the live `make run` 3D ship session.
2. **Telescope observation and 3D Star Chart planning are inverted in player flow.**
   - `ui/observation_panel.gd` (`439` LOC, `V7`) inspects live finite stars and offline Euclid plates, while `ui/galaxy_map.gd` (`2,341` LOC, `V8`) opens straight into a 3D dot cloud without active `1 hr` / `30 d` sky-survey dwells that discover `syn1:` anomalies through the exterior bow first and then project them onto the 3D map to reveal physical distance and relativistic time cost.
3. **Earth Comms (`sim/earth_link.ail`, `192` LOC, `V9`) is atmospheric rather than strategically load-bearing.**
   - `earth_link.inBeam` and `linkWindow` compute exact `RS-26..37` beam geometry (`ui/comms_station.gd`, `330` LOC, `V9`), but staying in Earth's beam delivers no human R&D blueprints, stepping out of beam carries no tech/cohort penalty, and the ship cannot beam discoveries or warnings back along Sol's ray to shift Earth's 100,000-year survival odds.
4. **The ship's ~1,000-person society lacks small-town civic governance (Education, Commons Biodome curation, Birth politics).**
   - `sim/crew_resources.ail` (`44` LOC, `V10`) defines the 8 physical Bubble resources (`mass`, `water`, `power`, `heat`, `garden`, `fabrication`, `compute`, `signal`) and `demos/ship_commons.gd` (`V11`) renders the painted 3D Commons court and alcoves under the open-rim starbow (`design_docs/levels/commons.md`), yet players cannot set **Education curricula**, curate **Commons garden beds**, enact **Birth policy** (`D-71 (2)`), or hold **Civic rituals** that shape how `Ship-Born` and `Ship-Native` cohorts behave.
5. **Arriving at a planet has no interactive Contact, Study, Exchange, or Blueprint-Upgrade loop (`Track K`).**
   - `sim/data/offers.ail` (`81` LOC, `V12`) declares what each `PlanetState` *could* teach (`garden`, `water`, `power`, `mass`, `compute`, `signal`, `ideas`), and `design_docs/planned/r3/reasons-to-travel.md` §Non-goals explicitly deferred Track K: *"This design shows what a world might teach; it delivers nothing."* Today, arriving at an inhabited or living system provides no orbital study, no Lincos primer decoding, no dialogue/exchange with alien inhabitants, no galaxy-network perturbation, and no blueprint upgrades expanding what each bridge/commons screen can do.

---

## Goals and non-goals

**Goals:**
1. **In-engine 3D Godot Interior ↔ Exterior gameplay (zero standalone HTML mockups in play):** every governance, telescope, map, and contact panel frames diegetically (`StapledonTheme`) over the live 3D painted **Bridge** (`+82 m` bow window) and **Commons Biodome** (`+57 m` planted court + gantry balcony overlooking the exterior starbow and orbital target body).
2. **Small-Town Civic Governance (`IO1`):** govern the ~1,000 → 1,500 Bubble town via **Education Curricula**, **Birth Policy** (`encourage / hold / restrict`), **Commons Biodome Curation** (`100 m²` lit bed allocation & alien cultivar trials), and **Civic Rituals**, driving generational cohort mood/trust buckets and department politics.
3. **Two-Way Inner ↔ Outer Perturbation & Track K Contact (`IO2`):**
   - *Inner → Outer:* town education, featured speaker traits, and cohort unity determine what transmissions you can compose (or what a `breaking` faction leaks without authorization!), perturbing `PreTech` worlds, `Technological` civilizations, inter-civilization contact networks, and Earth's 100,000-year salvation trajectory across millennia.
   - *Outer → Inner:* staying in `earth_link.inBeam` delivers centuries of Earth R&D blueprints; orbital study and alien exchanges deliver **Efficiency & Instrument Blueprints** (fabricated aboard to unlock new options on Telescope, Biodome, Drive, and Archive screens) bundled with **Alien Philosophies & Cosmic Grief** that shift cohort values.
4. **Telescope-First Sky Survey → `3,000 ly` 3D Star Chart (`IO3`–`IO4`):** start from the Bridge bow Telescope (`1 hr` Sweep vs. `30 d` Deep Listen, upgraded by blueprints), inspect `True` vs. `Processed` spectra/pulses, and click **"Examine on Star Chart"** to project discoveries onto the `3,000 ly` 3D `GalaxyMap` (`syn1:` cells, Earth beam cones, doom horizon, `BurnProfilePicker`).
5. **Gate 7 `Inner ↔ Outer` Self-Play Verification & Combined macOS `--dev` Build (`IO5`):** prove via pure-AILANG pathology guardrails and `MAP-Elites` illumination that distinct town governance policies produce distinct external galactic histories with zero dominant strategy, and publish one combined macOS app (`make publish-dev`).

**Non-goals:**
- Planetary landing, EVA, or physical cargo/ore transfer (strictly forbidden by `D-11`: *only light crosses the wall*).
- Direct mind-control over faction formation, cohort moods, or alien replies (*"the captain influences; the society lives"*).
- Fourth-wall morality scores, scalar "fun KPIs", or save/reload undo (Pillars 1 & 2, Gate 7).
- Full 1,000-agent 3D crowd pathfinding (cohorts run in constant $O((N_{\text{crew}} + N_{\text{cohorts}})^2)$ time in AILANG and drive the existing painted Commons NPC vignettes, `D-139`/`D-141`).

---

## Design

One sentence: **Inside the painted 3D Bridge and Commons Biodome, the player governs a multi-generational 1,000-person town—setting education curricula, garden ecology, birth policy, and blueprint fabrication—whose internal culture shapes the light it beams across kilolightyears to perturb alien civilizations and Earth's survival while external physics, blueprints, and alien ideas press back through the Higgs wall.**

```mermaid
flowchart LR
  subgraph INNER["INTERIOR · Sealed 100 m Bubble Town (Days to Proper Decades)"]
    GOV["Town Governance (Commons +57 m)\n• Education Curriculum (4 pillars)\n• Birth Policy & Housing (1,000→1,500)\n• Biodome Beds & Civic Rituals"]
    FAB["Blueprint Fabrication & Archive\n• 8 Closed-Loop Bubble Resources\n• Telescope / Array / Biodome / Drive Upgrades\n• Spire Resonance & Memory Health"]
    COH["Cohorts & Featured Voices\n• Founders / Ship-Born / Ship-Native\n• Content / Uneasy / Strained / Breaking\n• Consent vs. Rogue Unauthorized Leaks"]
    GOV --> COH
    FAB --> GOV
  end

  subgraph WALL["HIGGS BUBBLE WALL (D-11: Only Light Crosses)"]
    TEL["Bow Telescope → 3D Star Chart\n• 1 hr Sweep vs. 30 d Deep Array Dwell\n• Spectra / Beacons / 10 µm Waste Heat\n• Examine on 3,000 ly Map + Burn Profile"]
    CON["Orbital Arrival & Contact Console\n• Listen / Decode (Lincos) / Compose\n• Biosphere Study & Pre-Tech Witness/Reveal"]
  end

  subgraph OUTER["EXTERIOR · Relativistic Cosmos (Centuries to 100,000 Earth Years)"]
    EARTH["Earth Beam (RS-26..37)\n• In-Beam Human R&D Stream\n• Outbound Warnings & Physics\n• Salvation Path Readiness"]
    NET["Galactic Civ Network (civ-mirror)\n• Pre-Tech Myth / Science Evolution\n• Alien Values, Maps & Relay Leagues\n• Remnant Warnings & Light-Cone Fate"]
  end

  COH -->|"Voice, Ethos & Rogue Leaks"| CON
  TEL -->|"1g Relativistic Flight (γ ~ 7..70)"| CON
  CON -->|"Maps, Primers, Drives, Warnings"| NET
  CON -->|"Alien GR/Stellar Science & News"| EARTH
  EARTH -->|"In-Beam R&D Blueprints & History"| FAB
  NET -->|"Blueprints + Contagious Philosophies"| FAB
  NET -->|"Grief, Wonder & Value Drift"| COH
```

---

### IO1. Small-Town Civic Governance & Commons Biodome (`sim/town_governance.ail`, `sim/blueprints.ail`)

Pure AILANG (`--strict-bytecode` clean, `VM == interpreter`), building directly on `sim/crew_resources.ail` (`bubbleResources`: `mass`, `water`, `power`, `heat`, `garden`, `fabrication`, `compute`, `signal`) and `R2-CREW-POP`'s constant-time cohort buckets (`[content, uneasy, strained, breaking]`).

#### 1. Population Cohorts (`~1,000 → 1,500`, `D-75`)
Eight deterministic town cohorts cross **Generation** (`Founders`, `ShipBorn`, `ShipNative`) with **Civic Guild** (`Gardeners`, `Engineers`, `LinguistsArchivists`, `Navigators`), each voiced on the videocom and in the Commons court by a featured crew member (`crew.ail`). Yearly demographic ticks transfer aging youth into adult cohorts according to `birth_policy` and current education.

#### 2. The Four Education Curricula (`TownCurriculum`)
Set in the Commons Town Council (`0 ms` via Strategy Dock or Commons notice board). Takes effect smoothly over proper years as `Ship-Born` and `Ship-Native` youth graduate—never an instant respec toggle:

| Curriculum | Internal Town Effect (Commons & Crew) | External Cosmic Effect (`Inner → Outer`) | Vulnerability / Trade-off |
|---|---|---|---|
| **`EarthHeritage`** | Stabilizes `Founder`–`ShipNative` trust; +50% adoption efficiency of incoming `earth_link` R&D packets | Outbound beams to Sol carry high political legitimacy, boosting Earth's coordinated salvation progress | Deep Earth-clock jumps (`>2,000` Earth yr) or `out_of_beam` silence hit morale twice as hard |
| **`ClosedLoopEcology`** | +25% Commons `garden` & `water` recovery resilience; halves biodome blight loss; unlocks fast alien biosphere synthesis | Transmissions emphasize ecological stewardship, earning high trust with long-lived/consensus species | Grows cautious `Preserver` majorities that resist `RelativisticPush` ($\gamma > 30$) and risky `PreTech` reveals |
| **`XenolinguisticsPhilosophy`** | Trains Linguist/Philosopher cohorts; `2.0×` Lincos primer & `Remnant` archive decoding speed; raises translation confidence ceiling | Unlocks nuanced multi-axiom `Compose` framing that bridges alien value axes without misreading | Youth cohorts become porous to **alien philosophical contagion** (persuasive alien fatalism or collectivism shifts town values) |
| **`RelativisticSpireScience`** | +1 effective `compute`/`signal` throughput; lowers crew strain during high-$\gamma$ transits and Spire anomalies | Unlocks high-precision astrometric/GR technical exchanges with advanced `Technological` & `Transcended` traces | Empowers `Wanderer` factions who may resist returning to Sol and risk Spire resonance obsession |

#### 3. Commons Biodome Curation, Birth Policy (`D-71 (2)`) & Civic Rituals
- **Commons Bed Allocation (`garden` units of `100 m²` lit beds):** Distributed across four visual zones in the Commons (`StapleCrops`, `MembraneWaterLoop`, `XenobiologyTrialBeds`, `CivicParklands`). Pushing `StapleCrops` to 90% supports rapid population growth (`BirthEncourage`) but triggers nitrogen/blight crises and erodes `CivicParklands` morale; dedicating `XenobiologyTrialBeds` tests alien `Microbial`/`Complex` blueprints (`second_genesis`) with bounded risk of temporary crop shock before yielding permanent efficiency gains.
- **Birth Policy (`Encourage`, `Hold`, `Restrict`):** Directly implements `R2-CREW-POP` (`D-71 (2)`, `D-75`). `Restrict` conserves `water`/`garden`/`mass` on long legs while steadily accumulating grievance in 20–44-year-old cohorts; `Encourage` grows the town toward `1,500` (expanding labor for `fabrication` and `decoding`) while tightening `water` and drive `mass` margins (`inner-shapes-outer` §2: *"a ship that has spent its mass on children cannot also visit three more stars"*).
- **Civic Rituals:** Periodic town observances (*Founding Day*, *Garden Renewal*, *Light-Watch Memorial* after a dead `Remnant` visit) cost a brief crew shift and `garden`/`power` headroom to arrest the **Meaning Crisis** on multi-millennium crossings.

#### 3b. The Unauthorized Escalation Ladder & The Galaxy-Wide Peace Dividend (Mark, 2026-12-09)
Unrest inside a sealed 1,000-person town is not a passive meter waiting for a single game-over threshold: **unauthorized events happen frequently whenever cohorts slide into `uneasy`, `strained`, and `breaking`, and keeping a peaceful interior town has direct galaxy-wide consequences:**

| Tier | Town State Trigger | Unauthorized Internal & External Events (`UnauthorizedAct`) | Macro / Galactic Consequence (`Inner → Outer`) |
|---|---|---|---|
| **1. Civic Defiance** | Significant `uneasy` / early `strained` share or harsh `BirthRestrict` | Illicit birth rings, Commons garden bed seizures, ration hoarding, unauthorized Archive memory queries, guild work stand-downs | Erodes `fabrication`/`compute` throughput and injects visible factional hedging into outbound Contact messages |
| **2. Frequent Rogue Broadcasts** | High `strained` / `breaking` cohort + unaligned contact/Earth policy | Dissident factions frequently hijack `signal` antenna windows without captain authorization—beaming ideological manifestos into `PreTech` skies, leaking Earth's coordinates or sub-light drive physics to untested worlds, or transmitting panic back to Sol | **Directly perturbs the galaxy against your wishes:** sparks `PreTech` schisms, tips off expansionist civilizations, or destabilizes Earth's salvation coalition |
| **3. Sabotage & Political Murder** | Acute `breaking` split + bitter guild feud (contact schism, resource famine, alien philosophy rift) | Biodome cultivar sabotage (`XenobiologyTrialBeds` burned), Archive slot corruption, and **political murder / assassination of a featured crew voice, chief linguist, or rival guild leader** (`Dead("murdered")`) | **Irreversible loss (Pillar 1):** permanently destroys that voice's diplomatic/decoding craft, triggers multi-decade blood-feud trauma across cohorts, and leaves the ship unable to translate or calm volatile alien encounters |
| **4. Coup & Mutiny** | Majority faction opposition + sustained `breaking` / post-murder spiral | Violent seizure of the Bridge; ends the captain's story (`premise-and-loop.md` §4 → Spire reset) | Year `1,000,000` epilogue simulates and reveals what the mutineer regime went on to broadcast and inflict across the `3,000 ly` sector |

**The Galaxy-Wide Peace Dividend:** Because unauthorized broadcasts, murders of key linguists/scientists, and hedged transmissions actively poison external diplomatic networks, **maintaining a peaceful, well-governed interior Commons is itself galactic statecraft.** Only a peaceful ship keeps its wisest voices alive, maintains radio silence past dangerous worlds, and speaks with the un-hedged moral clarity needed to forge multi-civilization **Relay & Earth-Salvation Leagues**.

#### 4. Blueprint Fabrication & Screen-Unlocking Progression (`sim/blueprints.ail`, `D-11`)
Every blueprint learned from **Earth's beam**, **Town R&D**, **Biosphere Synthesis**, or **Alien Exchange** sits in the ship's Blueprint Registry until fabricated using internal `fabrication` bay-shifts + `mass` blocks (`D-69`). Fabricating blueprints **visibly expands what each game screen can do**:

| Screen / Domain | Starter Capability | Fabricated Blueprint Upgrades (learned from Earth, Biospheres, Remnants, or Civs) |
|---|---|---|
| **Bow Telescope & Finder** | `10 m` coronagraph (`59 ly` O₂), `100 m` dish (`168 ly` 1s → `1,303 ly` 1hr → `6,752 ly` 30d) | **Virtual Phased-Array Feed (`1 km²` equiv)** · **10 µm Mid-IR Nulling Interferometer** (cuts 5% SED floor to 0.5%, separating quiet Dyson swarms from dust) · **Lincos Pulse Auto-Correlator** |
| **Commons Biodome** | Baseline Earth hydroponics & `96%` brine loop | **Second-Genesis Red-Edge Pigments** (+30% `garden` per kW) · **Extremophile Membrane Loop** (+`water` headroom) · **Closed-Cycle Mycelial Soil** (blight immunity) |
| **Drive & Engineering** | Baseline `1g` `planBurnCoastBurn` reaction-mass curve & ISM shield | **Low-Neutron Catalyst** (-18% leg boost mass bill within relativistic energy bounds, `OQ4`) · **Magnetic Dust Deflector** (cuts high-$\gamma$ ISM erosion) |
| **Archive, Comms & Spire** | 2 Archive Compute Slots; baseline Lincos decoder | **3rd & 4th Quantum-Lattice Compute Slots** · **Spire Harmonic Baffle** (upgrades `OQ3` `SpireDamping`) · **Deep-Beam Optical Relay** (extends Sol return-beam reach) |

---

### IO2. External Galaxy & Earth Perturbation Engine (`sim/contact_network.ail`, `Track K`)

Pure AILANG (`--strict-bytecode` clean) implementing `inner-shapes-outer.md` §§2–4 and `contact-console.md` §§1–8.

#### 1. Active Earth-Beam R&D & Two-Way Sol Coupling (`earth_link.ail` extension)
- **Receiving from Earth (`Outer → Inner`):** While `earth_link.inBeam == true`, every `250` Earth-years of received light (`newestLightT`) delivers a deterministic **Earth Historical Packet**: cultural history *plus* a human scientific blueprint (early centuries: closed-loop recycling & signal processing; millennia out: deep-time astrophysics—provided Earth itself remains stable!). Veering off Earth's heard ray (`inBeam == false`, `Out.reason == "off_line"` or `"not_heard"`) halts this R&D stream for `linkWindow` galaxy-years and triggers `Founder` / `EarthHeritage` unrest.
- **Transmitting to Earth (`Inner → Outer`):** From the Contact Console, the town can spend `signal` + `power` to beam findings home (arrival at Sol at `t_galaxy + |pos|`):
  - *Biosphere / Second-Genesis proof & closed-loop ecologies* → bolsters Earth's `SargassoShelter` & biosphere resilience;
  - *Alien GR / megastructure physics* → advances Earth's `StellarEngine` / `BlackHoleCounter` salvation odds;
  - *Habitable `syn1:` coordinates & sub-light ark schematics* → advances Earth's `DiasporaArks` path;
  - *Unfiltered `Ecocide`/`Remnant` doom records from a despairing crew* → risks Earth political fracture unless paired with technical hope.

#### 2. Orbital Arrival & The Contact Ladder (`Track K`)
When the ship completes braking into a destination system (`phase == "arrived"`), `contact_network.ail` resolves the target world's true light-cone state at arrival (`history.stateAt(t_arrive)` — never leaked beforehand, `D-68`) and opens the matching **Orbital Contact Regime**:

1. **Living Biosphere (`Microbial` / `Complex`):**
   - **Orbital Spectroscopy & Commons Trial:** Assign Scientists + `compute` over `30–90` ship-days to sequence pigments/membranes, unlocking a **Xenobiology Blueprint** for the Commons `XenobiologyTrialBeds` plus a `"second_genesis"` wonder event across cohorts.
2. **Pre-Technological Minds (`PreTech`):**
   - **The Witness vs. Sky-Reveal Choice:** Observe silently (`culture_to_witness`, restoring town purpose against the Meaning Crisis) **or** spend `power` to illuminate their night sky with a geometric primer (`whether_to_speak`).
   - **Macro Consequence:** If revealed (or if a `Wanderer` cohort leaks a signal!), `contact_network.ail` seeds a perturbation on that world. Advancing `500–5,000` galaxy-years on later legs evolves that `PreTech` society deterministically into an early radio civilization carrying *Wanderer Mythology*, a scientific leap, or a doctrinal schism.
3. **Technological Civilization (`Technological` / active `Transcended` interface):**
   - **Step A — Lincos Primer & Decoding (`Decode` pane):** Assign Linguists + `compute` over weeks/months (`contact-console.md` Decision 4). Builds `translationConfidence` (`0..100%`), accelerated by `XenolinguisticsPhilosophy` education and decoder blueprints. Below `65%` confidence, decoded alien value axes carry explicit ambiguity bars!
   - **Step B — Alien Value Axes (`civ-mirror` actor):** Each civilization has seeded non-human value axes (e.g., *Consensus-Tempo*, *Silence-As-Courtesy*, *Entropy-Dread*, *Expansion-Drive*, *Archival-Reverence*) mapped cleanly to `crew_core`-compatible trust/commitment rules (`contact-console.md` §7).
   - **Step C — Composing & Voice (`Compose` pane):** Choose payload blocks (`BlueprintOffer`, `StarMapShare`, `PhilosophyArgument`, `EarthDoomWarning`, `RelayOrEarthFavour`) **and** choose which featured crew/cohort voice transmits it.
     - *Consent & Rogue Leaks:* If the town opposes sharing (e.g., `Preservers` refusing to share drive physics or Earth's location), ordering the transmission spends cohort trust and marks the message *hedged*; conversely, if a `breaking` faction overrides a silence order, an **Unauthorized Transmission** fires automatically at light speed!
   - **Step D — In-System vs. Interstellar Replies:** In-system (`minutes..hours` light-lag), exchange rounds play out live at orbit; once you depart, interstellar replies propagate at $c$ along your declared flight ray (`t_reply = t_send + 2 d` or catching up at `delta / (1 - beta)` via `observe.lightcone.catchUp`!), arriving decades later in mid-cruise as transformative ship events!
4. **Remnant / Ecocide / Silent Megastructure (`Remnant`, `Ecocide`):**
   - **Archaeological Beacon / Structure Excavation:** No dialogue is possible. Spending `compute` + Linguist/Engineer shifts decodes loop archives or thermal collector geometry—recovering damaged **Salvage Blueprints** alongside `"light_from_the_dead"` grief/warning philosophies that test town resilience.

#### 3. Seeding the Interstellar Network (`Perturbation Operator`, `D-71`)
Whenever the ship shares a **Star Map** (+ optional sub-light drive/probe blueprint) with Civilization A naming Neighbor B at distance $d_{AB}$:
- Civilization A's `civ-mirror` actor queues a light-speed greeting ($+d_{AB}$ galaxy-years) or sub-light probe ($+d_{AB}/v_{\text{probe}}$ galaxy-years).
- Across the thousands of galaxy-years you spend flying elsewhere, `advanceNetwork(net, targetGalaxyYear)` steps all known civilizations deterministically: compatible neighbors form **Relay & Research Leagues** (amplifying beacons across `3,000 ly` and beaming salvation physics toward Earth under `Favours`!), while handing expansionist maps to fearful neighbors can spark arms races or `Ecocide`.

---

### IO3. Meier/Johnson Decision Structure & Gate 7 Guardrails

Every new player choice satisfies `CLAUDE.md` Gate 7 without a scalar "fun KPI":

| Decision Surface | Informed Variables Shown Before Confirm (`D-21`) | Incommensurable Currencies Traded | Situational Flip (Why No Dominant Strategy Exists) |
|---|---|---|---|
| **Education Curriculum** (Commons Council) | Current cohort skill mix, youth graduation pipeline (`yr`), ideological porosity, Earth-beam status | Decoding/Contact mastery vs. Biodome resilience vs. Earth legitimacy vs. Alien philosophy resistance | Early Sol-beam legs reward `EarthHeritage` / `Ecology`; deep `1,500 ly` beacon chases need `Xenolinguistics` / `RelativisticSpireScience`, which become dangerous if a nihilistic `Remnant` broadcast hits youth cohorts |
| **Telescope Dwell** (`1 hr` vs. `30 d`) | Expected SI reach by channel (`1,303` vs. `6,752 ly`), ship-days spent, `compute`/`signal` slot cost | Proper crew days & resource draw vs. Kilolightyear detection horizon & SNR certainty | Unnecessary inside rich local clusters or low `water` reserves; essential when hunting sparse `1-in-27` civilizations across `1,000–3,000 ly` |
| **Contact Compose** (Share Map / Drive / Earth Doom) | Translation confidence `%`, speaker voice traits, cohort consent/dissent counts, light-lag reply date | Immediate Alien Blueprint/Favour gain vs. Cohort fracture/mutiny risk vs. Centuries-later Galactic Network danger | High-confidence Consensus allies turn shared maps into an Earth-saving Relay League; low-confidence Expansionist contacts turn careless maps into regional collapse |

---

### IO4. Additive NDJSON Protocol `2.21` (`CONTACT_TOWN_MINOR = 21`)

All sessions requesting minor `<= 20` remain **100% byte-identical** (`make replay`, `make parity-v2`, `make worlds-leak`). Minor `21` (`SimBridge.SESSION_MINOR = 21`, updated atomically with `make session-minor-guard`) adds:
1. **`new_game` options:** `universe_mode: "select" | "pure" | "preset"` (wiring `sim/universe.ail` + `100,000` Earth-yr budget; keeping `drawIndexN`, `1/p`, and `luckDex` strictly off the wire until `spire_endgame_reached == true`, `D-68`).
2. **New deterministic intents (`GInput`):**
   - `listen_dwell` (`mode: "sweep_1hr" | "deep_30d"`) → runs `signature_ladder` over Tier-A `reach` + Tier-B `cells.ail` (`syn1:` stars up to `3,000 ly`), appending observations to the evidence ledger and advancing ship/Earth clocks honestly.
   - `plan` with `syn1:<cx>,<cy>,<cz>:<10-hex>` IDs + `burn_profile` (`conserve_mass | standard_1g | relativistic_push`) → resolves the synthetic star on demand via `cells.cellStarById` (`< 1 ms`) and computes exact `planBurnCoastBurn` costs.
   - `town_policy` (`curriculum`, `birth_policy`, `garden_mix`, `ritual`, `fabricate_blueprint`, `archive_slots`).
   - `contact_action` (`biosphere_study`, `pretech_action`, `decode_assign`, `compose_send`, `beam_earth`).
3. **New change-set sections:** `town` (cohorts, curriculum, birth policy, Commons bed states, available/fabricated blueprints), `contact` (orbital target availability, Lincos decoding state, decoded alien value axes with confidence, exchange log, known network links, Earth salvation readiness clues), and `spire_cue` (diegetic Spire resonance state from `sim/orchestrator.ail`—zero fourth-wall strings).

---

### IO5. In-Game 3D Godot Interior ↔ Exterior UI Architecture

Zero standalone web pages in gameplay; every panel uses `StapledonTheme` (`make ui-theme-check`) and keeps the 3D painted ship + live exterior cosmos visible:

1. **Title Screen → New Voyage Drawer (`ui/title_screen.gd`):**
   - Clean 2-choice selector over the live Milky Way sky: **Standard Voyage** (*Anthropic Selection · 100,000 Earth Years*) vs. **Hardcore Pure Physics** (*First Draw · Unfiltered Cosmos*), plus optional seed.
2. **Bridge Bow (`+82 m`): Telescope-First Sky Survey → 3D Star Chart (`ui/observation_panel.gd` → `ui/galaxy_map.gd`):**
   - Looking out the painted Bridge bow window, the **Telescope Survey** strip shows live directional detections on the sky (`O₂`, narrowband carriers, beacons, `10 µm` mid-IR excess), `True` noisy counts vs. `Processed` fit, and the **1-hr Sweep / 30-day Deep Listen** controls (with locked slots visibly lighting up as Phased-Array / Mid-IR Nuller blueprints are fabricated!).
   - Clicking **"Examine on Star Chart"** transitions smoothly into `GalaxyMap` zoomed to that target (`50 ly` → `3,000 ly` `FarFieldMapLod`), highlighting Earth's beam cone (`in_beam` vs. `linkWindow` wait), the doom-clock ring, and `BurnProfilePicker`.
3. **Commons Biodome (`+57 m`): Small-Town Council & Garden Curation (`demos/ship_commons.gd` + `ui/town_council_panel.gd`):**
   - Accessible via `0 ms` Strategy Dock hotkey or walking down the lift into the painted Commons court (where painted townsfolk mingle under planted alcoves and the relativistic starbow arcs over the open outer rim).
   - Translucent side cards frame directly over the 3D garden beds and notice board: **Education Curriculum**, **Birth Policy & Cohort Mood Split Bars**, **Commons `100 m²` Bed Sliders & Cultivar Trials**, **Civic Rituals**, and **Blueprint Fabrication Bay**. Visual props in the 3D Commons respond (garden bed foliage density/tint for alien red-edge pigments, lamp warmth during rituals, crowd posture under strain).
4. **Orbital Arrival & 5-Pane Contact Console (`ui/contact_console.gd` on Bridge Comms/Contact Station):**
   - On arrival at a stop, the alien host star and target world/megastructure sit framed outside the Bridge bow and Commons gantry balcony (`30°` off bow).
   - Opens the **Arrival Hindsight Banner** (*What last light said [age] → What we predicted at commit → What survived*) into the **5-Pane Contact Console** (`Listen`, `Decode`, `Compose`, `Exchange Log`, `Worlds`), with live crew voice portraits arguing over primer readings, philosophy adoption, and map/drive sharing.
5. **Spire Endgame Reveal (`ui/crossing_review.gd` / `ui/legacy_screen.gd`):**
   - When Earth's fate seals, captain lifespan ends, or mutiny fires, the Spire pulls the bubble back—unsealing `revealUniverseAtArchive(u, true)` (*"This neighbourhood was 1 in 26.7 against the baseline priors — Draw #25"*) alongside the Year `1,000,000` epilogue of both **your Bubble Town's culture** and **the Galactic & Earth Civilization Network your transmissions shaped**.

---

## Acceptance criteria

Every criterion is verified by an automated headless command (Gates 1–7):

| # | Criterion | Command |
|---|---|---|
| **AC1** | `sim/town_governance.ail`, `sim/blueprints.ail`, and `sim/contact_network.ail` compile under `--strict-bytecode` with zero evaluator fallbacks and bit-identical `VM == interpreter` parity | `PATH=$PWD/runtime/bin:$PATH make strict town-contact-parity` |
| **AC2** | **Strict `D-11` Material Firewall:** enumerating every `contact_action`, `earth_link` packet, and `blueprint` effect transfers `0.0 kg` of external mass into the ship's closed ledger (`availableKg` never increases from outside) | `PATH=$PWD/runtime/bin:$PATH make town-contact-test` |
| **AC3** | **Strict `D-68` Information Firewall:** protocol `2.21` leaks zero `PlanetState` before arrival, zero `syn1:` candidate-layer bits, and zero `drawIndexN` / `1-in-N` luck fields while `spire_endgame_reached == false`; sessions at `<= 2.20` stay byte-identical | `PATH=$PWD/runtime/bin:$PATH make worlds-leak replay parity-v2 town-d68-test` |
| **AC4** | **Constant-Time Cohort Scaling (`R2-CREW-POP AC9`):** advancing town governance + `8` cohorts (`1,000 → 1,500` people) over a `30`-ship-year skip takes within `10%` of a `100`-person town and `< 25 ms` on the strict VM | `PATH=$PWD/runtime/bin:$PATH make town-perf-test` |
| **AC5** | **Gate 7 `Inner ↔ Outer` & Peace-Dividend Proof (`MAP-Elites` & Guardrails):** running the 4 Town Curricula × Peaceful vs. Fractured Governance Personas on identical seeds proves (a) zero curriculum or contact option is `> 80%` dominant or `< 5%` dead, (b) `0` physics/resource violations, and (c) **a peaceful interior town vs. a fractured town (suffering frequent unauthorized broadcasts, sabotage, political murder of featured voices, or mutiny) on the *exact same universe seed* produces markedly divergent galaxy-wide civilization survival, Relay League formation, and Earth salvation odds** | `PATH=$PWD/runtime/bin:$PATH make inner-outer-illumination-test` |
| **AC6** | **Telescope → `3,000 ly` Map & Blueprint Upgrade Flow (Headless Godot):** starting at the Bridge Telescope, executing a `30 d` Deep Listen discovers a `syn1:` far-field lead, `"Examine on Star Chart"` focuses that exact `syn1:` star on `GalaxyMap` with matching `planBurnCoastBurn` time/mass costs, and fabricating the Phased-Array / Mid-IR blueprint unlocks its Telescope controls | `PATH=$PWD/runtime/bin:$PATH make telescope-to-map-ui-test` |
| **AC7** | **Commons Town Council & Orbital Contact Playthrough (Headless Godot + Replay):** complete multi-leg headless Godot playthrough sets Education & Commons garden beds, flies to a `syn1:` / catalogue world, completes Lincos decoding + `Compose` exchange (and tests a negative-control `breaking`-cohort unauthorized leak), fabricates the earned blueprint, and replays byte-identically on the strict VM | `PATH=$PWD/runtime/bin:$PATH make playable-inner-outer-test ui-theme-check in-world-voice-check` |
| **AC8** | **Combined Native macOS `--dev` Build (`CLAUDE.md` One Playable Dev Build):** builds, passes `export-filter-audit` + `export-pack-check-strict`, and publishes to `gs://stapledons-voyage-dev-builds` for `tools/install_review_build.sh --dev` | `PATH=$PWD/runtime/bin:$PATH make ci-fast publish-dev` |

---

## Sub-milestones and estimates

| ID | Slice | Files / Scope | Est. LOC | Depends |
|---|---|---|---:|---|
| **IO1** | Town Governance, 4 Education Curricula, Commons Biodome & Blueprint Registry | `sim/town_governance.ail`, `sim/blueprints.ail`, tests, `mk/town-governance.mk` | ~850 | `crew_resources.ail`, `crew.ail` |
| **IO2** | External Perturbation, Earth-Beam R&D/Feedback & `Track K` Contact Engine | `sim/contact_network.ail`, `sim/earth_link.ail` (additive), tests, `mk/contact-network.mk` | ~950 | `IO1`, `signature_ladder.ail`, `cells.ail`, `universe.ail` |
| **IO3** | Protocol `2.21` Sidecar Integration (`SESSION_MINOR = 21`) | `sim/protocol.ail`, `sim/core.ail`, `bridge/sim_bridge.gd`, minor-guard updates & replay tests | ~550 | `IO1`, `IO2` |
| **IO4** | 3D Godot Interior ↔ Exterior UI (Telescope → 3D Map, Commons Town Council, Orbital Contact Console, New Voyage & Spire Reveal) | `ui/observation_panel.gd`, `ui/galaxy_map.gd`, `ui/town_council_panel.gd`, `ui/contact_console.gd`, `demos/ship_commons.gd`, `ui/title_screen.gd`, headless UI tests | ~900 | `IO3` |
| **IO5** | Gate 7 `Inner ↔ Outer` Self-Play Illumination, Full Playthrough Bot & `publish-dev` | `sim/tools/inner_outer_eval.ail`, `tests/test_playable_inner_outer.gd`, `data/lab/inner_outer_report.md` | ~350 | `IO1`–`IO4` |

---

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Bumping `SimBridge.SESSION_MINOR` (`20 → 21`) trips `make session-minor-guard` or breaks `2.01..2.20` replay goldens | Follow `7al`/`7ao` discipline: keep every `<= 20` encoder path untouched (`make replay`, `make similar-test`, `make worlds-leak`), update `SESSION_MINOR` and its pinned floor assertions in one atomic commit (`IO3`). |
| Town governance turns into fiddly spreadsheet micro-management | Policy-level levers only (`1` active Curriculum, `1` Birth stance, `4` visual Commons bed sliders, discrete Blueprint fabrications)—no daily crop-clicking; cohorts run autonomously between major decisions. |
| Alien philosophical contagion or unauthorized leaks feel arbitrary/unfair | Strictly `D-21` informed: cohort `breaking` counts, ideological porosity, and dissent warnings from featured crew voices appear on the Commons/Contact cards well before a leak or mutiny threshold fires. |
| AI-generated alien/crew text leaks lore secrets (`loop`, `multiverse`, `anthropic`, `1-in-N`) before the Spire endgame | Route all new `"contact_reply"` and `"cohort_voice"` prompts through `sim/ai.ail` (`D-7`, `noNumerals`) and extend `make in-world-voice-check` (`SANDBOX_RE`, `SPOILER_RE`, `VOICE_RE`) to scan every new template and prompt golden. |

---

## Open questions for Mark

**All answered by Mark, attended 2026-12-09:** **OQ1–OQ4** approved as recommended; **OQ5** approved and explicitly expanded (*"yes and unauthorised events can happen a lot, up to and including mutiny and murder etc. having a peaceful interior ship has galaxy wide consequences etc"*), encoded in §IO1.3b and **AC5**.

1. **OQ1. The Four Town Education Curricula (`IO1`).**
   - *Proposal:* Ship four distinct civic curricula in the Commons Town Council—**Earth Heritage**, **Closed-Loop Ecology**, **Xenolinguistics & Philosophy**, and **Relativistic & Spire Science**—that take effect gradually as `Ship-Born` / `Ship-Native` youth come of age, shaping both internal town skills and outbound contact voices.
   - *Recommendation:* Approve the four curricula above (optionally allowing a `Primary + Minor` 70/30 split once the 3rd Archive Compute Slot blueprint is fabricated).
   - *Cost of choosing otherwise:* An instant-respec tech toggle loses the generational "small-town government" feel; more than 4–5 curricula dilutes cohort identity.
   - *Default if unanswered:* The four curricula above, with `Primary + Minor` unlocked by Archive upgrade.

2. **OQ2. Two-Way Earth Beam Impact (`IO2`).**
   - *Proposal:* Make `earth_link.inBeam` mechanically active in both directions: (a) staying `in_beam` delivers periodic **Earth R&D Blueprints** across the centuries while stepping `out_of_beam` pauses them and stresses `Founder`/`EarthHeritage` cohorts; and (b) beaming alien physics, biosphere proofs, or warnings *back* to Sol shifts Earth's macro readiness across its salvation paths.
   - *Recommendation:* Yes to both directions, keeping Earth's exact state uncertain by `2 × |pos|` round-trip light-lag (`D-68`).
   - *Cost of choosing otherwise:* If Earth link stays read-only flavour, `triangleExcess` beam geometry never creates a real strategic trade-off against chasing off-axis beacons.
   - *Default if unanswered:* Two-way Earth R&D + light-lagged Earth salvation trajectory enabled.

3. **OQ3. Telescope-First Discovery → 3D Star Chart Workflow (`IO4`).**
   - *Proposal:* Make the **Bridge Bow Telescope Survey** the primary discovery surface (`1 hr` Sweep vs. `30 d` Deep Listen over live exterior sky spectra/pulses), with an **"Examine on Star Chart"** action that smoothly pulls out into the `3,000 ly` 3D `GalaxyMap` to inspect physical distances, Earth beams, and burn profiles (while still allowing `M` to open the Star Chart directly for known leads).
   - *Recommendation:* Telescope-first discovery with `0 ms` 1-click handoff (`T` ↔ `M`), never locking `M` behind a mandatory tutorial gate.
   - *Cost of choosing otherwise:* Opening straight into a 3,000 ly 3D point cloud skips the visceral Interior-vs-Exterior wonder of spotting a spectral line or narrowband pulse in the sky first.
   - *Default if unanswered:* Telescope-first discovery linked 1-click to `GalaxyMap`, `M` always available.

4. **OQ4. Drive Blueprints Under Normative Physics (`D-11` / `higgs-bubble.md`).**
   - *Proposal:* Under `D-11` and `relativity-spec.md`, $E = (\gamma - 1) m c^2$ is inviolable physics (no blueprint can cheat special relativity!), whereas thruster/conversion overhead and high-$\gamma$ ISM dust shielding (`Low-Neutron Catalyst` / `Magnetic Dust Deflector`) *can* legitimately improve toward the ideal photon-rocket thermodynamic limit.
   - *Recommendation:* Keep relativistic photon-rocket $E/c^2$ lower bounds strictly inviolable, and restrict drive/engineering blueprints to reducing ISM drag/shielding overhead and internal reactor/heat waste.
   - *Cost of choosing otherwise:* Any blueprint reducing boost mass below the relativistic momentum-energy conservation floor would violate `relativity-spec.md` and Gate 2/3.
   - *Default if unanswered:* Strictly respect the relativistic $E/c^2$ conservation floor; blueprints improve ISM shielding and internal `power`/`heat`/`fabrication` conversion only.

5. **OQ5. Unauthorized Cohort Transmissions (`contact-console.md` Decision 2).**
   - *Proposal:* When a cohort's `breaking` bucket exceeds a visible warning threshold *and* the captain suppresses contact (or orders a message against the majority guild's core value), a dissident voice can hijack an open `signal` window to transmit an irreversible unauthorized message (warning, map, or ideology) into the system/network.
   - *Recommendation:* Enable with clear prior warning on the Commons & Contact panels (`D-21` dissent indicator + featured crew confrontation hold first, never a silent ambush).
   - *Cost of choosing otherwise:* Without unauthorized transmissions, internal town politics only ever threaten game-over mutiny rather than actively perturbing the external galaxy in unexpected ways.
   - *Default if unanswered:* Enabled after one explicit crew confrontation warning hold.

---

## Design-repo changes this needs

No pillar or physics-spec change is required (`inner-shapes-outer.md`, `contact-console.md`, `bubble-society.md`, and `D-11`/`D-71`/`D-75` already establish every canon rule above). Once Mark ratifies **OQ1–OQ2**, one additive subsection in `sunholo-data/stapledons-design` (`features/future/bubble-society.md` §Governance) should record the four Town Education Curricula and two-way Earth R&D beam coupling so the canon repo stays synchronized with implementation.

---

## Deliverables

- Pure AILANG modules `sim/town_governance.ail`, `sim/blueprints.ail`, `sim/contact_network.ail` (+ unit & strict-VM parity tests) and `mk/town-governance.mk`, `mk/contact-network.mk`.
- Protocol `2.21` (`SimBridge.SESSION_MINOR = 21`) wiring `universe.ail` (`1-in-N` / Hardcore Draw #1), active Telescope dwells, `3,000 ly` `syn1:` planning, Town Governance, Blueprint Fabrication, and `Track K` Contact Console.
- In-engine 3D Godot UI (`ui/town_council_panel.gd` over painted Commons `demos/ship_commons.gd`, `ui/contact_console.gd` on Bridge + orbital arrival framing, Telescope → `GalaxyMap` `3,000 ly` handoff, New Voyage mode drawer, and Spire `1-in-N` endgame reveal).
- Gate 7 `Inner ↔ Outer` self-play illumination report (`data/lab/inner_outer_report.md`), headless Godot playthrough test, and one combined macOS review build (`make publish-dev`).

---

## Verification log

Pinned to `sunholo-data/stapledons-godot` `main` @ `215a9928` (2026-12-09).

| # | Claim | Command | Result |
|---|---|---|---|
| **V1** | Live Godot sessions currently ask protocol minor `20` (`REACH_MINOR = 20`) | `grep -n 'SESSION_MINOR' bridge/sim_bridge.gd` | Line 88: `const SESSION_MINOR := 20` (`REACH_MINOR := 20` on line 83). |
| **V2** | `sim/protocol.ail` currently terminates `helloFor` at `reachMinor()` (100 pc measured hosts + passive finder) without `cells.ail`, `universe.ail`, `strategy_decisions.ail`, or `Track K` contact | `sed -n '49,58p;92,96p' sim/protocol.ail` | Imports `finder` and `reach`; `helloFor` tops out at `reachMinor()`. |
| **V3** | `sim/finder.ail` (`456` LOC) computes single-shot `propagateExact` arrival predictions and `core.planView` time-first `LegCost`, with no delivery of offers on arrival | `wc -l sim/finder.ail` | `456 sim/finder.ail`; delivery explicitly deferred to Track K (`reasons-to-travel.md:60`). |
| **V4** | `sim/strategy_decisions.ail` (`681` LOC) implements the 3 relativistic burn profiles, stopover triage, and 2-slot Archive compute (`OQ3` `SpireDamping`) as a pure module | `wc -l sim/strategy_decisions.ail` | `681 sim/strategy_decisions.ail`. |
| **V5** | `sim/orchestrator.ail` (`789` LOC) implements `R2-VOYAGE-LIFE G3` beat pacing and diegetic Spire resonance cues (`D-7` recorded) | `wc -l sim/orchestrator.ail` | `789 sim/orchestrator.ail`. |
| **V6** | Wave 7 landed pure SI long-range sensing (`sim/signature_ladder.ail`, `608` LOC), `3,000 ly` `40 ly` Poisson cells (`sim/cells.ail`, `633` LOC), and honest `1-in-N` selection (`sim/universe.ail`, `494` LOC) | `wc -l sim/signature_ladder.ail sim/cells.ail sim/universe.ail` | `608`, `633`, and `494` LOC respectively; all pass `ailang check --package sim` (`219/219`). |
| **V7** | `ui/observation_panel.gd` (`439` LOC) provides `Live` finite-star and `Survey archive` views inside Navigation without active `1 hr`/`30 d` technosignature dwells | `wc -l ui/observation_panel.gd` | `439 ui/observation_panel.gd`. |
| **V8** | `ui/galaxy_map.gd` (`2,341` LOC) supports `3,400 ly` zoom (`FarFieldMapLod`, `EPIC_RINGS_LY`) and catalogue/reach selection | `wc -l ui/galaxy_map.gd ui/far_field_map_lod.gd` | `2341 ui/galaxy_map.gd`, `95 ui/far_field_map_lod.gd`. |
| **V9** | `sim/earth_link.ail` (`192` LOC) and `ui/comms_station.gd` (`330` LOC) compute exact `inBeam`, `linkWindow`, and `earthRate`, with no R&D blueprint packets or outbound Sol trajectory effects | `wc -l sim/earth_link.ail ui/comms_station.gd` | `192 sim/earth_link.ail`, `330 ui/comms_station.gd`. |
| **V10** | `sim/crew_resources.ail` (`44` LOC) defines the 8 closed-loop physical Bubble units (`mass`, `water`, `power`, `heat`, `garden`, `fabrication`, `compute`, `signal`) on `sunholo/crew_core` `0.6.1` | `wc -l sim/crew_resources.ail` | `44 sim/crew_resources.ail`. |
| **V11** | Painted 3D Commons (`demos/ship_commons.gd`, `assets/levels/painted/commons/`, `design_docs/levels/commons.md`) exists at `+57 m` with planted alcoves, painted NPCs (`D-141`), and open-rim starbow / `30°` stop balcony framing | `git ls-files 'demos/*commons*' 'design_docs/levels/commons.md'` | `demos/ship_commons.gd`, `demos/commons_painted_finish.gd`, `demos/commons_life_pilot.gd`, `design_docs/levels/commons.md` present on `main`. |
| **V12** | `sim/data/offers.ail` (`81` LOC) maps all 8 `PlanetState`s to resource weights and crew ideas under `D-11` (`0.0` mass on non-tech biospheres), awaiting Track K delivery | `wc -l sim/data/offers.ail` | `81 sim/data/offers.ail`. |
