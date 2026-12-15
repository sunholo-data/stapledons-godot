# R3-LOOP-TECH: what the ship knows, what it can build, what is on its way

**Status:** Planned (design only; no code). Mark asked for it on 2026-12-15 and approved the design step: *"im confused on the hot radiators discovery as I got them right away but you are saying it should be gated behind scientific discovery. we may need a tech resources screen that shows what we know vs what we are researching or discover from worlds"*. To the proposal "hot radiators buildable from the start at a realistic price, the rest of the tree gated by where each discovery comes from" he said *"ok"*. OQ-T1 to OQ-T13 are open.
**Release:** R3, a slice of [R3-LOOP-LAB](loop-lab.md) (the loop lab's kernel and TUI). No new roadmap row.
**Priority:** P1. It answers a confusion Mark hit in play, and it is the home for every blueprint the L3 web (D-191) will deliver.

**Implements** (`sunholo-data/stapledons-design` at `37f233d`):
- [features/next/bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) §4b "Technology tree: first basis" (the 12 discoveries, their physics, effect and catch; the rules "every discovery arrives as information", "building it costs `mass` and `fabrication`", "each one has a catch"; the "Not in the tree" list), §3 "The wall and heat" (RES-1 to RES-5), §5 ("efficiencies are the upgrade path"), §6 (crew-scale units: the 10 kg mass block, one bay for one shift), §7 decision 3 (kilograms, with people's worth as the gloss).
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §2 ("what the Archive holds": blueprints exist only if the Archive kept them), §3 (a civilisation's science "arrives as a blueprint that raises one transfer"; "building the blueprint costs `mass` and `fabrication`"; "the galaxy can never give the ship more atoms. It can only teach it to waste fewer"), §7 decision 5 (efficiency blueprints are the main reward).
- [features/future/mass-budget.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/mass-budget.md) (the ~200 t interior: equipment 50 t, crew 70 t, stores 30 t, free 50 t; "Dismantling": 100 kg returns 70 kg).
- [features/future/spire-mystery.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/spire-mystery.md) "Tech Tree Integration" (spire upgrades reveal clues), and `vision/design-decisions.md` "Proto-Tech via Information Only" (superseded in part by D-11: information crosses as light, nothing else).
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- This repo: [loop-lab.md](loop-lab.md) §1.4 (basking, the `u` project, departure items 1, 3 and 8), §1.6 (beacons and the lens; D-196's deep survey), §1.8 (biospheres, D-194), §1.9 (study, D-190), §3.1 (the galactic web, D-191); [inner-outer-town-and-contact.md](inner-outer-town-and-contact.md) IO1.4 and IO2.1 (the blueprint registry and Earth-beam R&D); `sim/blueprints.ail` (origins, the D-11 invariant); `sim/loop/CONTRACT.md` (View, actions, events, the D-68 firewall).
- Ledger: D-7 (AI output enters only as a recorded input), D-11 (only light crosses the wall), D-21 (numbers only from sim fields, bound before confirming), D-68 (never show what the ship cannot know), D-69 (the drive spends mass), D-187 (pure physics first; departures documented with a pure option), D-188 (no matter from outside), D-190 (study), D-191 (the web), D-196 (the deep survey).
- Standing orders: visual UI before text (2026-10-28); physics departures documented with a pure option (2026-11-12); real physics in the Archive (2026-10-28).

**Depends on:** the loop kernel on `play/loop-lab` (`sim/loop/`), ship life (L2, for departments and their calm), `sim/earth_link.ail` and `sim/earth_feed.ail` (the newest light from home), `sim/loop/study.ail` (D-190), `sim/loop/bask.ail`. No package bump, no new physics formula: every number below is σT⁴, an area, a mass per area or E = mc², already composed in `bask.ail` from `sunholo/relativity` and `sunholo/celestial`.

**Estimated LOC:** 1,700–2,400 including tests (T0–T6 below). Planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode) against `vision/core-pillars.md` and the gate-7 decision-quality rules, 2026-12-15. **ALIGNED**, with one finding that needs Mark (OQ-T1).

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | A build is final: its mass becomes structure the moment the bay starts. Dismantling gives back 70 % (mass-budget "Dismantling"), so it is a second choice with a loss, never an undo. A research team's years are spent whether or not Earth's copy arrives first. |
| The Game Doesn't Judge | + | +1 | The screen shows what each item does now, what it costs and its catch. It never ranks items or marks one "recommended". A captain who never builds anything is a valid voyage. |
| Time Has Emotional Weight | ++ | +2 | Earth's blueprints come on the light cone. Fly away and Earth's newest light barely moves, so what Earth finished centuries ago is still "Coming"; fly home and it arrives in a rush. The Coming section puts Earth's clock beside the ship's on every line. |
| The Ship Is Home | + | +1 | Crew research is people: a named department works for years, and its calm pays for it. Studying a living world (D-190) feeds the gardens and the water the crew live on. |
| Grounded Strangeness | ++ | +2 | Every price comes from a measured radiator, a σT⁴ or an E = mc². The honest price shows something strange and true: a year of sunlight on 1 % of a 1,000 K wall is 21 grams of mass-energy. |
| We Are Not Built For This | + | +1 | A research team burns out (department calm falls while it works); the tree's long lines (torpor, longevity) are listed as ideas the ship may never reach in a lifetime. |
| Hard sci-fi authenticity | ++ | +2 | Pure physics first (D-187). The canon's own basking row is shown to be out of reach of any real radiator, and that is stated, not tuned away (OQ-T1). |
| **Net** | | **+11** | **Go.** No pillar is negative. |

**Prior decisions checked:** Proto-Tech via Information Only (blueprints cross as light; building costs the ship's own mass); Finite Mass Budget (tech and population compete for the same atoms); the Spire's tech-tree clues (spire discoveries stay spire readings); D-69 decision 5 ("the energy options form the first basis of a discoverable tech tree"); D-190 (study is the biosphere origin, already built).

**Decision quality (gate 7)** is §5 below. In short: informed (the card binds every number before `y`), incommensurable (free mass, crew years and department calm, Earth centuries of light delay, ship years at a world), situational (a red dwarf saturates hot radiators at 0.61 % of the wall; distance from Sol decides between Earth's copy and the crew's), and the one dead option the honest price creates is reported as a finding (OQ-T1).

## Problem

1. **The hot radiators read as a contradiction.** Mark built them at once, while the design says canon gates them behind discovery. The loop shipped them as a ship project the crew build "from what the Archive holds" (loop-lab §1.4 item 8), a stand-in because there is no contact yet. Nothing on screen says where a discovery comes from, so the rule is invisible.
2. **Their price is a design value 18,000 times too low.** `u` turns 20 kg into radiators that run the whole wall at 1,000 K (RES-5, 7.13 GW). A whole-wall radiator at the best demonstrated carbon-carbon areal density (2.9 kg/m², §1.1) is 364 t: 1.8 times the ship's entire ~200 t interior (mass-budget) and 7.3 times its 50 t of free mass. 20 kg covers 6.9 m², 0.0055 % of the wall.
3. **There is no screen for knowledge.** The ship learns things (study's lessons, the Archive's known physics, the basking rule), Earth will send things, and L3 contact will send more, but the TUI has no place that says what the ship knows, what it can build, what is on its way and what it has never heard of.
4. **The registry the loop could use is not canon-clean.** `sim/blueprints.ail` (IO1) has the right shape (origins, discover = 0 kg, build = re-allocate 10 kg blocks, one bay at a time) but some rows contradict later canon: the Magnetic Dust Deflector "cuts high-γ ISM erosion", which loop-lab §1.2 found is zero under the wall (D-11). The loop needs a catalogue built from bubble-resources §4b.

## Goals and non-goals

**Goals:**
1. A Tech panel (key `k`) with four sections, **Built / Can build / Coming / Not yet found**, drawn visual-first at 60 and 100 columns.
2. Hot radiators buildable from the start, priced from measured radiator areal densities, in steps of 1 % of the wall, with check values.
3. Each discovery reaches the ship through a named source that is play: Earth's beam (light-cone arrival), crew research (crew years), biosphere study (D-190, extended by traits), remnant salvage, alien exchange. Sources the loop lacks are listed, not faked.
4. Old runs replay unchanged (a setup flag).
5. Gate-7 guardrails and persona checks as a report, never a target.

**Non-goals:**
- No contact, no spire, no routed legs. Discoveries that need them are shown as "not yet found" with where they could come from.
- No household power or heat model. Items whose canon effect needs one (low-neutron fusion) wait for it.
- No new physics in a package. Areal densities and emissivities are data with sources, not formulas.
- No change to `sim/blueprints.ail`, `sim/loop/study.ail`'s numbers, or the frozen campaign drivers.
- No edit to `loop-lab.md` (others are changing it); this doc stands beside it.

## Design

### 1. Hot radiators, buildable from the start, at a realistic price

#### 1.1 Sources (each opened 2026-12-15)

| Source | What it says (quoted) |
|---|---|
| A. J. Juhasz and G. P. Peterson, *Review of Advanced Radiator Technologies for Spacecraft Power Systems and Space Thermal Control*, NASA TM-4555, June 1994. https://ntrs.nasa.gov/citations/19940032314 | State of the art: "the 5 to 8 kg/m2 space-constructable heat pipe radiator at both 300 and 1000 K". The program's goal: "lower radiator mass (specific mass of 5 kg/m 2 or lower) at a surface emissivity of at least 0.85 over the entire operating temperature range". Demonstrated carbon-carbon heat pipe: "reducing the specific mass (for one-sided heat rejection) to 2.9 kg/m2, in comparison to 4.2 kg/m2 for the T-300 composite. For two-sided heat rejection, as occurs with flat plate radiators, the above specific mass values are effectively cut in half". Droplet radiators: "liquid tin, 550 to 1000 K"; their problems: "inventory losses due to vaporization, aiming inaccuracies, and splashing on the collector—which tend to increase the total system mass", and "not suitable for missions requiring high maneuverability during full-power operation". Heat pipe radiators work "at surface emissivities of 0.85 to 0.9". |
| P. S. Diem-Kirsop, *Advanced Radiator Concepts*, NASA TM-87008 (E-2552), 1985. https://ntrs.nasa.gov/citations/19850015934 | Moving (liquid-belt) radiators: "LBR system mass is 0.6 to 1.3 kg/m 2 , about 20 to 50 percent that of heat pipe radiators" (300 to 650 K). Droplet radiators: "a radiator with a very low specific mass (radiator mass/area)". |
| K. Knapp, *Lightweight Moving Radiators for Heat Rejection in Space*, Astro Research Corp. ARC-TN-1107, NASA CR-161943, 1981. https://ntrs.nasa.gov/citations/19820007493 | Boeing's Solar Power Satellite radiator: "a specific mass of slightly less than 5 kg/m2 of radiating surface", "probably ... the lightest mass achievable for a very large system using this type of technology". A particle-stream radiator: "a heat-rejection system specific mass below 1.5 kg/m2 is potentially achievable". |
| NASA / Boeing, *Active Thermal Control System (ATCS) Overview* (ISS). https://www.nasa.gov/wp-content/uploads/2021/02/473486main_iss_atcs_overview.pdf | "Each Radiator ORU measures 76.4 feet (23.3 meters) by 11.2 feet (3.4 meters) and weighs 2,475 pounds (1,122.64 kilograms)"; "The EATCS is designed to provide 35 kW of heat rejection per loop for a total capability of 70 kW" over six ORUs. That is 14.2 kg per m² of panel (7.1 kg per m² of each radiating face) at about room temperature: today's flown hardware, for scale. |

**The pick (Design, from the sources):** the ship's first hot radiator is the demonstrated carbon-carbon heat-pipe panel, **2.9 kg/m², one-sided** (it lines the wall and faces out; its back must not heat the habitat), at **1,000 K** with **emissivity 0.85** (the program's floor). The pure option is the state of the art, 5 to 8 kg/m² (OQ-T3). The 300 K baseline (the whole wall at 300 K, ε = 1, RES-3) stays as Mark ruled: it is the ship's own room-temperature skin, not a build.

#### 1.2 A fraction of the wall runs hot

The radiators replace a share f of the 300 K skin. The heat ceiling is

  P(f) = σ · 4πR² · [ (1 − f) · 300⁴ + f · ε · 1000⁴ ]

so each 1 % of the wall adds σ · 1,256.6 m² · (0.85 · 10¹² − 8.1 × 10⁹) = **+60.0 MW**. Basking keeps the smaller of what the ship absorbs at the canon 0.1 AU and this ceiling (the ship backs off to where they are equal, `bask.heatLimitAu`, unchanged), times t / c². That is §1.4's model with RES-5's whole wall replaced by f. The player builds in 1 % steps (OQ-T4), one at a time on the fabrication bay.

**Check values** (R = 100 m, σ = 5.670374419 × 10⁻⁸, c and the Julian year from `relativity.medium`; computed 2026-12-15, to go in `loop-test hotRadiatorShare`):

| ID | Quantity | Value |
|---|---|---|
| TECH-1 | 1 % of the wall | 1,256.6 m² |
| TECH-2 | Mass of 1 % at 2.9 kg/m² | **3,644 kg** (about 52 people's worth) |
| TECH-3 | Mass of 1 % at 5 / 8 kg/m² (state of the art, pure option) | 6,283 / 10,053 kg |
| TECH-4 | Heat ceiling added by 1 % (ε 0.85, replacing 300 K skin) | +59.99 MW |
| TECH-5 | Heat ceiling at 0 % / 1 % / 10 % | 57.7 / 117.7 / 657.6 MW |
| TECH-6 | Basking per 1 %, wherever heat-limited | +0.02106 kg a year |
| TECH-7 | A Sun-like star (L = 1): a year's rest at 0 / 1 / 2 / 5 / 10 % | 0.0203 / **0.0413** / 0.0624 / 0.126 / 0.231 kg |
| TECH-8 | The share at which a Sun-like star saturates (absorbed 4.28 GW at 0.1 AU) | 70.3 % of the wall: **256 t** |
| TECH-9 | A red dwarf, Lalande 21185 (L 0.022): 0 % / 1 % | 0.0203 / **0.033** kg a year (saturated at 0.61 %) |
| TECH-10 | Proxima Centauri (L 0.0015) | 0.0022 kg a year at any share (below the 300 K ceiling already) |
| TECH-11 | Whole wall at 1,000 K, ε 0.85 (ε 1: RES-5) | 6.06 GW (7.13 GW) |
| TECH-12 | Whole wall at 2.9 kg/m² | 364 t (the old project: 20 kg, 18,221 times less) |
| TECH-13 | Mass-energy a hot m² keeps a year, heat-limited | 1.676 × 10⁻⁵ kg |
| TECH-14 | Years of heat-limited rest for 1 % to give back its own mass | **173,000** (counting only the 30 % a dismantling loses: 51,900) |
| TECH-15 | Radiator temperature at which 2.9 kg/m² repays itself in 60 years | 7,310 K (above every solid; tungsten melts at 3,695 K, RES-33) |

**Item 8 recomputed.** The old card said "repays its mass by a Sun-like star in 14 years at rest". At the honest price, 1 % repays in 173,000 years and the canon's 1.5 kg a year needs 70 % of the wall (256 t, more than the whole interior). Legs cost 7 to 25 kg (m_eff 1 kg): after building 1 %, a 7 kg leg takes 169 years of rest by a Sun-like star (345 at 300 K alone), a 25 kg leg 605. **So under pure physics, basking cannot pay for a leg within a captain's life, with or without hot radiators.** That is a finding, not a tuning target: the canon row "about 1.5 kg a year at 0.1 AU from a Sun-like star" assumes a radiator no material can supply, the same kind of finding as bubble-resources §4 ("No material can radiate it"). Options for Mark are OQ-T1.

**Why it is so small.** E = mc²: a 1,000 K surface sheds 48 kW per m², which over a year is 1.5 TJ, 17 milligrams of mass-energy per m². The radiator itself weighs 2.9 kg. This is the line the Archive gives when asked (standing order: real physics in the Archive).

**What the card shows (D-21, before `y`):** the share before and after, the mass and its people's worth, the bay years, the heat ceiling before and after, a year's rest here, at a Sun-like star and at a red dwarf before and after, and the repayment time, in red when it exceeds the captain's remaining life. The numbers are `TechItemView` fields; the screen formats them.

#### 1.3 Building, the bay, dismantling

- **One fabrication bay, one build at a time** (the IO1 registry's rule). The bay converts free mass into parts at **4 t a ship year** (Design: the IO1 registry's own rows average about 4 kg of mass per bay-shift; three shifts a day). So 1 % takes 0.91 ship years. The build runs whatever the ship does (as `u` did): at rest, in flight, through waits. The mass leaves `freeMassKg` when the build starts (it becomes structure, D-11; nothing enters the bubble).
- **Dismantling** (`U`): a built step returns 70 % of its mass to free mass over the same bay time (mass-budget "Dismantling": 100 kg returns 70 kg, "some mass is lost to inefficiency"). It is a new choice with a loss, not an undo.
- The hot share switches on when the step is finished; a rest across the switch keeps the time before at the old ceiling and after at the new (as `restGainKg` does today).

#### 1.4 Games already holding the 20 kg radiators

- **A setup flag**, `"tech":1` in the run header (as `"life"` and `"beacons"` were added). A header without it replays with today's rule: `u` alone is the 20 kg, one-year, whole-wall project, and its effects are unchanged (`loop-test techOffReplays`, every recorded run byte-identical).
- New runs start with `tech` on. In them, `u` alone is refused with a reason ("pick an item on the Tech panel, k"); builds are the keys of §4.2.
- A game in progress continues under its header's rules until it ends; nothing is migrated. A captain who wants the new rules starts a new run.

### 2. The tree in the loop

**The catalogue** is a new pure module, `sim/loop/tech.ail` (strict VM = interpreter). It reuses `sim/blueprints.ail`'s `BlueprintOrigin` and its D-11 invariant (discovering adds 0 kg; building re-allocates free mass) but not its rows, so the frozen IO1 runner is unchanged. Every row cites the canon row it implements. Two items are not among canon's 12 and are marked so: the droplet radiator (the IO1 registry's "Closed-Cycle Droplet Radiators", Earth's beam; it is the efficiency upgrade bubble-resources §5 asks for) and the light-to-food pigment (inner-shapes-outer §3).

Origins and glyphs: ▣ the Archive at departure, ☉ Earth's beam, ⌂ crew research (the IO1 "Town R&D"), ❀ biosphere study, † remnant salvage, ✧ alien exchange (contact), ◈ the spire.

#### 2.1 Reachable in the loop as it is

| Item (canon row) | Origin | How the player gets it now | Build cost | Effect in the kernel's numbers | Catch |
|---|---|---|---|---|---|
| **Basking** (§4b Energy) | ▣ | Built at the start: every rest keeps starlight (D-188, loop-lab §1.4) | none | `baskKgPerYear` at the current heat ceiling | The heat ceiling; the store (next row) |
| **Energy store** (§4b "Antimatter storage", assumed) | ▣ | Built at the start, marked **departure** (loop-lab §1.4 item 1: kept as ruled) | none | Basked energy is kept losslessly | It is a hand-wave; the pure option is the real Antimatter storage row (§2.2) |
| **Hot radiators** (§4b Household) | ▣ | Can build from the start, in 1 % steps (§1) | 3,644 kg and 0.91 ship y per 1 % | Heat ceiling +60.0 MW per 1 %; basking per TECH-6..10 | Materials: 2.9 kg/m² carbon-carbon; never repays (TECH-14) |
| **Droplet radiators** (IO1 registry; §5 efficiency) | ☉, ⌂, † | Earth sends it (§3.1); or the crew research it (§3.2); or a remnant's study shows it (§3.5) | a one-off rig of 500 kg (Design), then **1,257 kg** and 0.31 ship y per 1 % at 1.0 kg/m² (Design inside Diem-Kirsop's 0.6–1.3 and Knapp's < 1.5) | Later hot steps cost a third; TECH-14 becomes 59,700 years | Juhasz: "inventory losses due to vaporization, aiming inaccuracies, and splashing"; Design: 0.1 % of the droplet inventory a year goes to the scrap pool |
| **Brine membranes** (§4b Household) | ❀, ⌂ | Study a microbial world (`z`/`Z`, D-190, built); or crew research | The study's build, as now (microbial lesson: water share 0.5 of 400 kg); research route 270 kg (Design) | Water: closes 0.5 of the brine-pool gap (study.ail's microbial share) | — (canon lists none) |
| **Electro-food** (§4b Household) | ❀, ⌂, ☉ | Study a microbial world; or crew research; or Earth sends it | The study's build; research or Earth route 130 kg (Design) | Garden: closes 0.15 of the gap (study.ail's microbial share) | "Fabrication and mass to build" |
| **Light-to-food pigment** (inner-shapes-outer §3, RES-8) | ❀ | Study a world with complex life (`z`/`Z`, built) | The study's build (complex lesson, 600 kg) | Garden 0.5, water 0.2 of the gaps (study.ail) | Only alien photosynthesis teaches it; slow (τ 6 y) |
| **Fabrication recycler** (IO1 registry "Zero-Slag") | ☉, ⌂ | Earth sends it; or the crew research it | 400 kg, 0.1 ship y (registry: 4 blocks) | Every later build's bay time × 0.75 (the registry's value); dismantling returns 80 % instead of 70 % (Design) | It takes the bay while it is built |

The study items keep `study.ail`'s numbers exactly (D-190). A gap closed by one source is closed for all: if the crew's research built brine membranes, a microbial world's study teaches only what is left of the water gap. Nothing is counted twice (`loop-test techSharedGap`).

#### 2.2 Listed but not yet reachable

These appear under **Not yet found** with where they could come from. Their rows exist in the catalogue, unbuildable, so the screen and the report see them.

| Item (canon row) | Could come from | Why not yet | Effect when it is | Catch |
|---|---|---|---|---|
| Hot-gas maps (Drag) | ✧ a civilisation (canon); ☉ Earth for the nearest clouds | Legs are straight lines: no routed legs to choose a path through hot gas | Route through 0.005 cm⁻³: drag ~20× cheaper, reach ×4.5 | Longer paths |
| Shaping the wall (Drag) | ◈ a spire reading | No spire in the loop until L4/L5 | Drag ÷16 at a 10° bow, ÷65 at 5° | Generator time to reshape; a spire clue (spire-mystery) |
| Lighter pocket (Drive) | ◈ a spire reading | As above | m_eff 1 → 0.1 kg: stops 10× cheaper | Lower hold limit in dense gas |
| Beamed boosts (Energy) | ✧ a civilisation's laser | No contact until L3 | They pay a departure's boost | Doppler: at 0.99c 0.5 % of the beam arrives |
| Superradiance (Energy) | ✧ a black-hole civilisation | No contact; needs a mirror cavity around a black hole | A power plant | Needs their cavity |
| Antimatter storage (Energy) | ☉ Earth; ✧ a civilisation | Its kernel effect replaces the energy-store departure, which needs Mark's ruling on item 1 (OQ-T9) | Real storage, at its efficiency | Very low production efficiency |
| Low-neutron fusion (Household) | ☉ Earth; ⌂ crew research | No household power or activation model | Less activation of the ship | Fuel scarcity (³He) |
| Torpor / longevity (Crew) | ☉ Earth; ⌂ crew research; ❀ a world whose life sleeps | Its effect is Speculation: metabolic suppression saves consumables; slower ageing has no measurement (OQ-T10) | Canon: more ship-years, reach grows with √T | Crew psychology |
| A far-red pigment (§1.8 sketch; Kiang et al. 2007 via loop-lab §1.8) | ❀ a world whose life drinks near-infrared light | Needs the trait-keyed study (T5) | Garden: a further 0.1 of the gap (Design) | Grows only under far-red lamps |
| Chemo-recycling (§1.8 sketch) | ❀ a world whose life runs on chemistry | As above | Water: a further 0.1 of the gap (Design) | Needs `power` the loop does not price yet |

Canon's "Not in the tree" (zero-point energy, matter from virtual particles, atoms from light, warp, Unruh heating) is shown at the foot of the panel as one dim line, "the Archive says no: zero-point, virtual matter, atoms from light, warp, Unruh", and the Archive explains each when asked.

### 3. The sources, as play

Every source is deterministic: keyed by the seed and the world's id, with no hidden state (gate 6). AI-written text (an Earth bulletin, an Archive line, a crew remark) is flavour only, recorded under D-7 with an offline line; it never decides what arrives or when.

#### 3.1 Earth's beam

- **Earth's programme.** At the throw (§1.7), the ship tells Earth what happened; Earth answers with its research programme, a list of items with the Earth year each will be ready, `T_ready`. The dates are keyed per seed inside Design ranges (Earth years after the throw): fabrication recycler 80–200, electro-food 100–300, droplet radiators 150–400, low-neutron fusion 200–600, torpor 300–1,000, antimatter storage 2,000–5,000. The programme is in the opening news, so the ship knows the dates (nothing is hidden; D-68 is untouched).
- **Arrival is the light cone.** Earth broadcasts a finished blueprint with its news. It reaches the ship when the newest light from home passes `T_ready`: the kernel's `lightAt(c) = t − |p|` (`step.lightAt`, the same clock that times `news`). At rest at distance D from Sol it arrives at Earth year `T_ready + D`. Flying away, the newest light hardly moves: a 202-ly push from Sol (1.36 ship years, 202 Earth years) leaves it within a year of where it was, so a blueprint Earth finished meanwhile stays "Coming". Flying home, the light rushes in and several can arrive in one leg. The event is `tech` ("Earth's beam carries droplet radiators"), at the ship date the light crosses, found by the bisection `step` already uses for Earth's reply.
- **What the ship sees.** On the Coming line: Earth's ready year, the Earth year of the newest light reaching the ship now, and "at rest here: N years" (exact, since at rest both clocks run together); in flight, "sooner homeward, later outward" instead of a number, because it depends on the next plans.
- **Ties to the Earth link.** Earth's news already arrives on this clock; blueprints ride it. Earth's beam aiming (`earth_link.inBeam`) is not applied to news in the loop today, so it is not applied to blueprints either; the pure option (blueprints only in beam) waits for the loop's link model. Later (L3, D-191) the ship's own transmissions can ask Earth to reorder its programme, heard at `t + |p|` (OQ-T6).
- **Earth's fate.** At N the run ends (loop-lab §1.7), so Earth never sends after its fate.

#### 3.2 Crew research (the IO1 "Town R&D")

- **An action, `K`, on an item the Archive knows as an idea** (the ⌂ rows of §2.1 and §2.2), one at a time. A team (10 researchers, Design) works for the item's **research years** (Design: fabrication recycler 6, electro-food 10, brine membranes 8, droplet radiators 12 ship years). It runs in the background, like a build, across legs and rests. Its cost is **crew years** (the card says "10 people × 12 ship years = 120 crew years") paid as the working department's calm, which falls by a Design 3 points a year while the team works (crew_core's department calm, the L2 model). When it finishes the item moves to Can build. Stopping it keeps nothing.
- **How it relates to study (D-190).** Study is research *at a world*: the ship rests (both clocks run, the ship basks), learns from light the world shows, fast (τ 2 to 6 years) and only where life is. Crew research is *aboard*, from the Archive alone: no world needed, slower, paid in people instead of rest time. Both close the same gaps (§2.1), so they race; neither double-counts.
- **How it relates to Earth.** The same droplet radiators come from Earth for nothing but the wait. Near Sol, Earth's copy is the cheap one; far out, Earth's light is centuries behind and the crew's years are the only way. That flip is the item's situational core (§5).

#### 3.3 Biosphere study (D-190, built; extended in T5)

- As built: `z`/`Z` at a world whose arrival confirmed life; the kind of life (microbial, complex, remnant) decides the lesson; diminishing returns, 1 − exp(−Y/τ). On the Tech panel the lessons are Built rows with their share learned as a bar.
- **Trait-keyed extras (T5).** The world's biosphere (`sunholo/biosphere` 0.1.1, D-194: energy, colour, chemistry) is drawn from its seed, as now. Its traits select at most one extra lesson: a near-infrared or near-black photosynthesis teaches the far-red pigment; chemosynthesis teaches chemo-recycling; mirror-handed chemistry teaches only lore ("its life cannot feed or infect us"). The extra is known only after arrival reveals the biosphere (`HindsightView.biosphere`); before, the Not-yet-found line names only the idea and the kind of world it would take.

#### 3.4 Alien exchange (not yet reachable)

Contact is L3 (loop-lab §3.1, D-191). The way to it in the loop is D-196's deep survey and the beacons of §1.6: a confirmed minds world on the chart. Until contact exists, Not-yet-found rows whose source is ✧ say "a civilisation (contact)", and the panel's header counts the minds worlds the ship believes in (from `View.candidates`' beliefs, which the ship holds). What a civilisation would give is never shown before it gives it.

#### 3.5 Remnant salvage

A remnant world's study is built (D-190: their water works and crops). Salvage adds engineering, but only what light can show from orbit: radiator fields seen in the infrared, cooled reactor sites. Design: when a remnant study passes half learned, a keyed draw (seed, world id) may reveal one ⌂/☉ item early (droplet radiators or the fabrication recycler, one in three). D-196's remnant gas finds (the deep survey's industrial-gas readings) are how the ship would pick a remnant to visit; no salvage happens before arrival.

### 4. The screen

#### 4.1 Layout (visual first)

Four sections, each item one row: section glyph, origin glyph, name, then **effect now → after**, **cost**, **date or source**. The catch is on the card and, at 100 columns, on the row.

**Colour roles** (`draw.ail` tones): Built `Good`; Can build `Key`; Coming dates `Earth`, ship years `Ship`; kilograms `Mass`; catches `Warn`; "never repays" `Bad`; Not yet found `Dim`; spire rows `Spire`. Bars are `pips`/`gauge`.

**Legend** (top row at 100 columns; `?` Help at 60): ■ built · ◆ can build · ◷ coming · ○ not yet found; ▣ Archive · ☉ Earth · ⌂ crew · ❀ world · † remnant · ✧ contact · ◈ spire. Every glyph must be one cell in `draw.cells` (checked in `draw_test`).

**60 columns (phone, portrait):**

```
 k Tech · what the ship knows               free 48.2 t
 ■ built  ◆ can build  ◷ coming  ○ not yet found
 ──────────────────────────────────────────────────────────
 ■ BUILT
   ■▣ basking        ☀ +0.020 kg a year here · 300 K
   ■▣ energy store   assumed · departure (§1.4 item 1)
   ■❀ brine membr.   water 85→87 %   ▰▰▰▰▱▱▱▱ 48 %
 ◆ CAN BUILD
 ▶ ◆▣ hot radiators  wall 0→1 %   3.6 t · 0.9 y
   ◆❀ electro-food   garden 77→79 %  0.1 t · 0.1 y
 ◷ COMING              newest light here: E.Y. 212
   ◷☉ droplet rad.   ready E.Y. 340 · here in 128 y
   ◷⌂ fab recycler   ▰▰▰▱▱▱ 2.1 of 6 ship y
 ○ NOT YET FOUND
   ○✧ hot-gas maps   a civilisation (contact)
   ○◈ shaping wall   a spire reading
   ○☉ torpor         Earth or crew · effect unruled
   … 7 more ↓
 ──────────────────────────────────────────────────────────
 [u] build 1 % hot radiators · 3.6 t   [K] research
 [U] dismantle  [↑↓] choose  [←→] panels  [Esc] Bridge
```

**The card** (`u` on a Can-build row; D-21: every number bound before `y`), 60 columns:

```
 ┌ build hot radiators: 1 % more of the wall ─────────────┐
 │ wall hot  ■□□□□□□□□□  0 → 1 %       (a cell is 1 %)    │
 │ cost      3,644 kg free mass · about 52 people         │
 │ bay       0.9 ship y · one build at a time             │
 │ heat      57.7 → 117.7 MW                              │
 │ ☀ here    Tau Ceti        +0.020 → +0.041 kg a year    │
 │ ☀ Sun-like               +0.020 → +0.041 kg a year     │
 │ ☀ red dwarf (Lalande)    +0.020 → +0.033 kg a year     │
 │ repays    never: 173,000 y of rest                     │
 │ catch     carbon-carbon, 2.9 kg/m², ε 0.85             │
 │ [y] build: final   [Esc] back                          │
 └────────────────────────────────────────────────────────┘
```

**Coming, on two clocks** (the selected Coming row's detail; the same at both widths):

```
 ☉ droplet radiators: Earth's clock, E.Y.
   200        250        300        350
   ●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━◆
   light here 212                  ready 340
   at rest here: 128 y (both clocks) · outward later
   · homeward sooner
```

**100 columns (landscape):** the list on the left, the selected row's card on the right, the catch on each row.

```
 k Tech · what the ship knows   ■ built ◆ can build ◷ coming ○ not yet found   free 48.2 t
 ▣ Archive ☉ Earth ⌂ crew ❀ world † remnant ✧ contact ◈ spire   newest light home: E.Y. 212
 ───────────────────────────────────────────────┬───────────────────────────────────────────────────
 ■ BUILT                                        │ ◆ HOT RADIATORS · 1 % more of the wall
   ■▣ basking       ☀ +0.020 kg/y here · 300 K  │   wall hot ■□□□□□□□□□ 0 → 1 %
   ■▣ energy store  assumed · departure         │   cost     3,644 kg · about 52 people
   ■❀ brine membr.  water 85→87 % ▰▰▰▰▱▱▱▱ 48 % │   bay      0.9 ship y
 ◆ CAN BUILD                                    │   heat     57.7 → 117.7 MW
 ▶ ◆▣ hot radiators wall 0→1 %  3.6 t · 0.9 y   │   ☀ here (Tau Ceti)  +0.020 → +0.041 kg/y
   ◆❀ electro-food  garden 77→79 %  0.1 t       │   ☀ Sun-like         +0.020 → +0.041 kg/y
 ◷ COMING                                       │   ☀ red dwarf        +0.020 → +0.033 kg/y
   ◷☉ droplet rad.  ready E.Y. 340 · here 128 y │   repays   never: 173,000 y of rest
   ◷⌂ fab recycler  ▰▰▰▱▱▱ 2.1 of 6 ship y      │   catch    carbon-carbon 2.9 kg/m², ε 0.85
 ○ NOT YET FOUND                                │   source   the Archive, known at departure
   ○✧ hot-gas maps  a civilisation (contact)    │
   ○◈ shaping wall  a spire reading             │   Archive: "A year of sunlight on it is
   ○◈ lighter pocket  a spire reading           │   twenty grams. The rest is heat."
   ○✧ beamed boosts  a civilisation (contact)   │
   ○☉ torpor        Earth or crew · unruled     │
   ○☉ low-neutron   Earth or crew · no model    │
   … 4 more ↓                                   │
   the Archive says no: zero-point, virtual matter, atoms from light, warp, Unruh
 ───────────────────────────────────────────────┴───────────────────────────────────────────────────
 [u] build 1 % hot radiators · 3,644 kg  [K] research droplet radiators · 120 crew y
 [U] dismantle  [↑↓] choose  [←→ Tab] panels  [Esc b] Bridge  [n] note  [q] quit
```

(The Archive line is an offline line chosen by seed, as every Archive line is; a live reply replaces it only through the D-7 recorded path, and it may not contain a figure: D-21. The figure in the mock-up's quote is written in words for that reason.)

#### 4.2 Keys and the action bar

- **`k` opens the Tech panel.** `k` and `K` were freed when basking stopped having keys; checked on `origin/play/loop-lab`: no binding in `sim/loop/tui.ail`, none in `screens.ail`'s key map or help, and `loop-test` asserts the kernel offers no action whose key is `k` or `K` (`noKeys`, loop_test.ail line 894). The panel joins the tab row (`k Tech`; short name at narrow widths).
- **Kernel actions** carry the item id, so keys are stable for a state (CONTRACT.md "Phases and keys"): `u.<id>` build the next step, `U.<id>` dismantle the last step, `K.<id>` start research, `K.-` stop it. In the TUI: choose a row with `↑↓`, then `u`, `U` or `K`; `u` opens the card and `y` confirms (a build costs tonnes, so it gets the confirm a plan gets); `K` likewise. Pressing `u`, `U` or `K` on another panel opens the Tech panel at that card, so every key in the bar works from any panel.
- **The bar** ("every open action is in the bar"): on every panel, when anything is buildable or researchable, `[k] tech ◆2 ◷1` (counts of Can build and Coming). On the Tech panel the bar lists the selected row's legal actions with their cost, as in the mock-ups. The Bridge's "what you can do now" list gains the same item with the counts.
- **Events** for the Timeline: `tech` (arrived: Earth's beam, research done, a lesson), `build` (started, finished; as the radiators' events now), `research` (started, stopped, a year's progress on yearly rows).

#### 4.3 The View (D-68)

`View.tech: TechView { items: [TechItemView], wallHotShare, bay: Option[{id, yearsLeft}], research: Option[{id, yearsDone, yearsNeeded, team}], newestLightYear, mindsBelieved }`. `TechItemView`: `id`, `name`, `section` (`built` `can` `coming` `unfound`), `origins`, `effectNow`, `effectNext` (bound lines, like an action's `reasons`), `massKg`, `bayYears`, `crewYears`, `readyEarthYear`, `arriveAtRestYears`, `source`, `catchText`, `departure`, `reachable`.

**Firewall.** `View.tech` is built from the ship's knowledge only: the Archive's catalogue (canon's tree is the Archive's knowledge, so listing an idea is fine), Earth's announced programme, the ship's own research, and lessons from worlds the ship has arrived at. A remnant's or a biosphere's extra lesson enters only after the arrival that revealed it. `loop-firewall` gains a rule: `tech.ail`'s view builder may not read `truth.ail` (two failing controls: a biosphere trait before arrival, a remnant draw before study).

### 5. Decision quality (gate 7)

**Informed.** Every build and research card binds its numbers before `y` (D-21): mass, bay years, crew years, effect before and after here and at the reference stars, repayment time, the catch. Coming rows put Earth's ready year beside the newest light and the years at rest.

**Incommensurable currencies,** never summed:

| Choice | Pays in | Buys |
|---|---|---|
| Build hot radiators | free mass (tonnes, the same atoms as children and legs), bay time | grams of basking a year; heat headroom (when the household model exists) |
| Crew research | crew years and a department's calm | a blueprint now, independent of distance |
| Wait for Earth | Earth centuries of light delay, decided by where the ship is | the same blueprint, free |
| Study a world | ship years and Earth years at rest, the build's mass | water and garden, with diminishing returns |
| Dismantle | 30 % of the mass, bay time | free mass back for births or the drive |

**Situational,** each flip measured, not assumed:
- Star brightness: at a red dwarf hot radiators saturate at 0.61 % (TECH-9); at Proxima they do nothing (TECH-10).
- Distance from Sol: Earth's copy arrives at `T_ready + D` at rest and almost never on an outbound push; research does not care.
- Ship history: which kinds of life the ship has met decide which lessons are open; remnants are rare.
- Births: a growing ship wants its free mass for people (70 kg each), and a build of 3.6 t is 52 of them.

**Pathology guardrails** (layer 1; a report, never a target or an auto-tune). `make loop-tech` plays the personas on 64 seeds with `tech` on and reports:
- *Dead options:* an item no persona builds, or one whose effect never reaches its own cost in its own currency within the run (hot radiators will be flagged: TECH-14. The finding goes to Mark as OQ-T1; nothing is tuned to hide it).
- *Dominant options:* an item every persona builds first in every state; a research target chosen in every seed regardless of distance.
- *Leaks:* a Not-yet-found row whose text names a world or star (a D-68 control).
- *Soft-locks:* a bay or research slot occupied forever (a build that cannot finish), free mass below the 5 t reserve because of tech.

**Persona checks** (layer 2, MAP-Elites style; the six `strategy_runner` personas and `UniformRandom`, moving to `loop_bots` per loop-lab §5). Expected, to be measured: Beacon-Sprinter flies outward and gets nothing from Earth, so it researches or does without; Earth-Tethered stays within reach of Sol's light and takes Earth's blueprints; Ark-Shepherd spends free mass on births and builds little; Adaptive Opportunist studies worlds. Illumination descriptors: the share of the ship's tech from Earth against crew research against worlds, and the free mass spent on tech against on people. Distinct personas should land in distinct cells; if they all land in one, that is a finding.

**Think-aloud** (layer 3): an agent captain plays the Tech panel from the rendered screen only (AC12 of loop-lab), and its wishes ("I wish I knew when Earth's copy would come") are evidence for the screen, never a target.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-T1 | `tech.ail` and the Tech panel pass the strict VM; VM equals interpreter | `make strict` · `make loop-parity` |
| AC-T2 | The hot-radiator check values TECH-1 to TECH-15 hold, from package constants | `make loop-test` (named check `hotRadiatorShare`) |
| AC-T3 | A run header without `tech` replays every recorded run byte-identically, with `u` as the 20 kg project | `make loop-replay-test` · `make loop-test` (`techOffReplays`) |
| AC-T4 | Catalogue: all 12 canon §4b rows present with origin, section and catch; the reachable rows are exactly §2.1's | `make loop-test` (`techCatalogueCanon`) |
| AC-T5 | Building takes free mass at the start, one at a time, finishes after its bay years in flight or at rest; dismantling returns 70 %; no build adds mass (D-11) | `make loop-test` (`techBuildClosedMass`, `techDismantle`) |
| AC-T6 | Earth's blueprint arrives exactly when the newest light passes `T_ready` (at rest: `T_ready + D`); an outbound push leaves it Coming | `make loop-test` (`earthBeamLightCone`) |
| AC-T7 | Research progresses by ship years in the background, lowers its department's calm, and a gap closed by one source is not closed again by another | `make loop-test` (`techResearch`, `techSharedGap`) |
| AC-T8 | Firewall: the View's tech carries no truth; a biosphere or remnant lesson appears only after its arrival or study; two controls fail as they should | `make loop-firewall` |
| AC-T9 | Every legal tech action carries its bound costs and reasons (D-21) | `make loop-test` (`costsBound`, extended) |
| AC-T10 | The Tech panel renders at 48, 60 and 100 columns with nothing clipped, every glyph one cell, and every key in the bar works from any panel | `make loop-tui-test` (golden transcripts) · `ailang test sim/loop/screens_test.ail` |
| AC-T11 | The report lists dead and dominant options, leaks and soft-locks per persona over 64 seeds, with no total score | `make loop-tech` (report fields present) |
| AC-T12 | `loop-test`, `loop-firewall`, `loop-parity` and `loop-tui-test` stay in `ci-fast` | `make ci-fast` |

## Sub-milestones and estimates

| # | Slice | LOC (incl. tests) | Depends on |
|---|---|---:|---|
| T0 | `tech.ail` catalogue (reachable and listed rows), `TechView`, the read-only Tech panel `k` at 48–100 columns | 450–600 | — |
| T1 | The `tech` setup flag; hot radiators in 1 % steps with the share-based ceiling; TECH-1..15; old runs replay | 250–350 | T0 |
| T2 | The bay: builds in the background, dismantling, the card and `y`; the bar and the Bridge list | 300–400 | T1 |
| T3 | Earth's programme in the opening news; arrival on the newest light; `tech` events | 200–300 | T0 |
| T4 | Crew research `K`: team, years, department calm; the shared gaps with study | 250–350 | T2, L2 |
| T5 | Trait-keyed lessons (far-red pigment, chemo-recycling) and remnant salvage | 150–250 | T4, D-194; D-196 for remnant finds |
| T6 | `make loop-tech`: guardrails and persona report | 100–150 | T2–T4, `loop_bots` |

T0 to T2 first: they answer Mark's confusion (the panel, the honest price) and stop there for him to play before T3.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Honest prices make hot radiators dead, and basking with them | Reported as a finding (OQ-T1); options for Mark; nothing tuned. Waits keep their news, telescope and study value. |
| Design values (bay rate, research years, Earth's dates) feel arbitrary | Each is labelled Design on the card's source line and in this doc; Mark's play tunes them, never a sweep target. |
| A key log from before the bask ruling with `k` would now open a panel | The run record is authoritative; a key log that disagrees with it is refused (CONTRACT "run record"). Panel keys are not kernel inputs. |
| The catalogue drifts from canon | `techCatalogueCanon` checks the 12 rows by name and catch against a copy of §4b kept beside the test. |
| Too many rows on a phone | Sections fold to their counts when empty; Not yet found shows three rows and "… n more"; the card replaces the list at 60 columns. |

## Open questions for Mark

| # | Question | Recommendation |
|---|---|---|
| OQ-T1 | **Under honest prices, hot radiators never repay basking** (TECH-14: 173,000 years per 1 %; the canon's 1.5 kg a year needs 70 % of the wall, 256 t). Options: **A** keep the physics: hot radiators buildable from the start at 3.6 t per 1 %, basking a trickle, the item flagged dead for basking until the household heat model gives it its canon role; **B** a documented departure gated on the spire, "the wall radiates" (the wall itself sheds heat at the radiators' temperature, for no mass), restoring the canon row once the spire exists; **C** keep the 20 kg project as a labelled departure (1/18,221 of the physics price). | **A now.** It is what Mark approved ("a realistic price") and what D-187 asks. Consider B with the spire (L4), where a wall that does what no material can is a clue, not a cheat. |
| OQ-T2 | Emissivity 0.85 (Juhasz's program floor) or canon's black 1.0? | 0.85; RES-5 stays as the black-body bound. |
| OQ-T3 | Areal density: 2.9 kg/m² (demonstrated carbon-carbon, one-sided) or the state of the art 5–8 kg/m²? | 2.9: the Archive carries the best Earth had demonstrated. |
| OQ-T4 | Step size: 1 % (3.6 t, 0.9 ship y), or finer? | 1 %. A red dwarf saturates at 0.61 %, which the card shows. |
| OQ-T5 | Bay rate 4 t a ship year (Design, from the IO1 registry's own ratio), one bay? | Yes; more bays can be a later build. |
| OQ-T6 | Earth's programme: fixed, announced dates keyed per seed (Design ranges), or hidden with delays? May the ship's transmissions reorder it? | Fixed and announced now; reordering by the ship's messages with the L3 web. |
| OQ-T7 | Research cost: 10 researchers × the item's years, paid as 3 points of department calm a year (Design)? | Yes, measured in play before tuning. |
| OQ-T8 | Dismantling at 70 % (mass-budget) as an action? | Yes: it turns a build into a reversible-with-loss choice and gives births a way back to mass. |
| OQ-T9 | The energy store: keep it as a Built departure (loop-lab §1.4 item 1, as ruled), or make basking keep only what a real store holds until Antimatter storage arrives? | Keep as ruled while basking is a trickle (OQ-T1 A makes the difference grams). |
| OQ-T10 | Torpor and longevity: canon's effect (more ship-years) has no measurement. Leave it Not yet found until a source, or a labelled Speculation effect? | Leave it unreachable until a source is found and opened. |
| OQ-T11 | Trait-keyed lessons (far-red pigment, chemo-recycling) with Design shares of 0.1? | Yes, small; they make different worlds teach different things. |
| OQ-T12 | Remnant salvage: one keyed engineering blueprint (one in three) from a remnant's study, limited to what light shows? | Yes, after D-196's deep survey lands. |
| OQ-T13 | With basking a trickle again, waits earn almost no drive energy (0.20 kg in ten years). Leave them valued for news, the telescope and study? | Yes; `make loop-dominance` measures whether they are dominated, and that is a finding for Mark, not a tuning. |

## Deliverables

- `sim/loop/tech.ail` and its checks in `sim/loop/loop_test.ail`; `TechView` in `sim/loop/types.ail` and `view.ail`; the Tech panel in `screens.ail` and `tui.ail`; the `tech` flag in `record.ail`; CONTRACT.md sections "Tech" and "Phases and keys" updated.
- `mk/loop.mk`: `loop-tech`.
- `design_docs/playtests/loop-lab/tech-<commit>.md`: the guardrail and persona report.
- A changelog line in `loop-lab.md` (by whoever next owns it) pointing here.

## Change log

| Date | Change | Why |
|---|---|---|
| 2026-12-15 | Proposed | Mark, attended: a tech screen; hot radiators buildable from the start at a realistic price, the rest gated by source ("ok") |

## Verification log

At game `164d5916` (`origin/play/loop-lab`), canon `37f233d`, AILANG v1.0.0.

| # | Claim | Evidence |
|---|---|---|
| V1 | Juhasz & Peterson 1994: 5–8 kg/m² at 300 and 1,000 K; 2.9 kg/m² one-sided C–C; goal ≤ 5 kg/m², ε ≥ 0.85; LDR problems | NASA TM-4555, opened 2026-12-15 (pp. 9–10, 14–15 of the PDF text) |
| V2 | Diem-Kirsop 1985: LBR 0.6–1.3 kg/m², 20–50 % of heat-pipe radiators | NASA TM-87008, opened 2026-12-15 |
| V3 | Knapp 1981: SPS radiator just under 5 kg/m²; particle stream below 1.5 kg/m² | NASA CR-161943, opened 2026-12-15 |
| V4 | ISS radiator ORU 23.3 × 3.4 m, 1,122.64 kg; EATCS 70 kW | NASA ATCS overview, opened 2026-12-15 |
| V5 | TECH-1..15 | computed 2026-12-15 from σ, c, the Julian year, S₀ = 1,361 W/m² and R = 100 m (the constants `bask.ail` uses); to be asserted by `hotRadiatorShare` |
| V6 | `k`/`K` unbound | `sim/loop/tui.ail` key map, `screens.ail` help, `loop_test.ail` `noKeys` |
| V7 | Newest light `t − |p|` times news and Earth's reply | `sim/loop/step.ail` `lightAt`, `newsEvent`, the reply bisection |
| V8 | The IO1 registry averages about 4 kg per bay-shift | `sim/blueprints.ail` rows (fabricationShifts against internalMassBlocks × 10 kg) |
