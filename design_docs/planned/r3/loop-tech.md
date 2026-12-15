# R3-LOOP-TECH: science where the resources are, carried to the ship on beams

**Status:** Planned (design only). Direction ruled 2026-12-15 (Mark, attended; ledger **D-197**): *"keep the physics, always. planets and civs will obviously have more resources for science than the ship, but the ship can help communicate findings that will help. it makes getting on to the communication beams very important - and I guess other alien civs if friendly enough could also start broadcasting to us via the beams. and we have relativity to work on the time needed"*, then *"if radiators are now essentially worthless, we remove and think of something else"*. That closed the first draft's OQ-T1 to OQ-T5, OQ-T8 and OQ-T9 (see [Open questions](#open-questions-for-mark)). The `u` project leaves new games on branch `loop/no-hot-radiators` (§1). OQ-B1 to OQ-B12, about the beam model, are open.
**Origin:** Mark, 2026-12-15: *"im confused on the hot radiators discovery as I got them right away but you are saying it should be gated behind scientific discovery. we may need a tech resources screen that shows what we know vs what we are researching or discover from worlds"*.
**Release:** R3, a slice of [R3-LOOP-LAB](loop-lab.md). It is also the receiving end of the L3 web (loop-lab §3.1, D-191). No new roadmap row.
**Priority:** P1.

**Implements** (`sunholo-data/stapledons-design` at `37f233d`):
- [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §3 "Earth's signal" and §3.1 "Earth's link, strictly": space is the buffer and speed is the playback rate; received power ∝ D²/d²; "photon-counting optical links lose only time to speed, and information only to distance"; optical lasers are the real link and radio works only near; a comb of bands; Earth aims where the ship will be and loses every photon aimed at an abandoned plan; the triangle excess; "letters at the next port … worlds can act as relays once they know the route".
- [features/next/bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) §4b "Technology tree: first basis" (the 12 discoveries; "every discovery arrives as information"; "building it costs `mass` and `fabrication`"; "each one has a catch"; "Not in the tree"), §3 RES-1 to RES-5, §5 ("efficiencies are the upgrade path").
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §2 (what the ship can afford: "every transmission costs `signal` and `power`"), §3 (a civilisation's science arrives as a blueprint that raises one transfer; "the galaxy can never give the ship more atoms. It can only teach it to waste fewer"), §4 (each civilisation's "contact openness" and "trust towards the ship"), §7 decisions 1, 3 and 5.
- [features/future/spire-mystery.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/spire-mystery.md) "Tech Tree Integration" (spire upgrades stay spire readings).
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- This repo: [loop-lab.md](loop-lab.md) §1.4 (basking; item 8, now closed), §1.6 (beacons, the lens, D-196's deep survey), §1.8 and §1.9 (biospheres, study, D-190), §3.1 (the galactic web, D-191); [earth-link.md](../../implemented/r3/earth-link.md) (in-beam geometry, `linkWindow`); [inner-outer-town-and-contact.md](inner-outer-town-and-contact.md) IO2.1 (Earth-beam R&D, transmitting home); `sim/earth_link.ail`, `sim/earth_feed.ail`, `sim/blueprints.ail`, `sim/loop/CONTRACT.md`; `sunholo/observe` 0.4.1 `link` (the radiometer equation, OB-28 to OB-37), `lightcone` (`seenAt`, `onBeamLine`, `linkWindow`, `earthRate`), `beacon`.
- Ledger: D-7, D-11, D-21, D-68, D-187, D-190, D-191, D-196, **D-197**.
- Standing orders: visual UI before text (2026-10-28); real physics in the Archive (2026-10-28); physics departures documented with a pure option (2026-11-12).

**Depends on:** the loop kernel on `play/loop-lab`; `sim/earth_link.ail` (in beam, the triangle excess) and the loop's newest-light clock (`step.lightAt`); `sunholo/observe` 0.4.1 as pinned; ship life (L2). Civilisation beams and relaying need L3 (contact and the web). No package bump in T0–T3; a link-capacity function, if wanted, goes into `sunholo/observe` first (gate 3; OQ-B4).

**Estimated LOC:** 1,500–2,200 including tests (T0–T5). Planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode) against `vision/core-pillars.md` and the gate-7 rules, 2026-12-15, after D-197. **ALIGNED.**

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | A commit tells Earth (and any friend) where to aim. Change course, and every photon already aimed at the old plan is lost (signals §3.1); the new port waits the triangle excess. A building's mass is gone when the bay starts. |
| The Game Doesn't Judge | + | +1 | The screen shows what each finding does, what it costs, where it comes from and when it can arrive. It ranks nothing. Sitting on Earth's beam, or never getting on one, are both voyages. |
| Time Has Emotional Weight | ++ | +2 | The engine is relativity: a world's centuries of research arrive in the ship's months. Flying away freezes Earth's beam; flying home brings it in a torrent. Every Coming row carries both clocks. |
| The Ship Is Home | + | +1 | The crew carry findings between worlds and choose what to pass on; studying a living world feeds the gardens and the water. |
| Grounded Strangeness | ++ | +2 | Every number is a link budget, a Doppler factor or a σT⁴, from canon's own figures and opened sources. Removing the radiators is the physics speaking: a year of sunlight on 1 % of a hot wall is 21 grams. |
| We Are Not Built For This | + | +1 | The ship is small. A thousand people cannot out-research a planet; they wait on the light of others and live on what it brings. |
| Hard sci-fi authenticity | ++ | +2 | "Keep the physics, always" (D-197): beams, Doppler, inverse squares and the light cone decide what arrives and when. Nothing is tuned. |
| **Net** | | **+11** | **Go.** No pillar is negative. |

**Prior decisions checked:** Proto-Tech via Information Only (only light crosses; building costs the ship's own mass); "Earth Aims Only at Plans It Has Heard" (2026-10-27, the beam geometry); Finite Mass Budget; D-191 (the web; the ship as the only fast traveller at the start); D-197.

## Problem

1. **Hot radiators were a design value 18,000 times too cheap**, and at the physics price they are worthless (§1). D-197 removes them.
2. **Nothing says where knowledge comes from.** Mark's model (D-197) is that science happens where the resources are, at Earth and at civilisations, and reaches the ship as light. The loop has Earth's news on the light cone (`news`, `reply`) and in-beam geometry (`earth_link`) but carries no findings on it.
3. **The ship's part has no play yet.** Carrying findings between worlds (D-191) and getting onto beams (being where senders aim, at a rate the Doppler factor allows) are the decisions, and none is on screen.
4. **There is no screen for knowledge**: what the ship holds, what it can build, what is on its way and from whom, and what it has never heard of.

## Goals and non-goals

**Goals:**
1. Remove hot radiators from new games, with old runs replaying as recorded (§1; built on `loop/no-hot-radiators`).
2. Model discoveries as blueprints on beams: Earth's from the start, friendly civilisations' after contact, with the link physics canon already states (§3).
3. Make getting onto a beam a trade against travel (§3.4), and relativity the engine that makes waiting for others' science cheap in ship time (§3.5).
4. Make relaying findings between worlds the ship's contribution (§4.3).
5. A Tech panel (`k`), visual first, at 60 and 100 columns, with a "beams in reach" strip (§6).
6. Gate-7 guardrails and persona checks as a report (§7).

**Non-goals:**
- No ship research programme (§4.5 says why).
- No contact or civilisation model here: civilisation beams and relay returns are designed against L3's model and wait for it.
- No new physics formula outside `sunholo/observe` and `sunholo/relativity`.
- No edit to the frozen campaign drivers or `sim/blueprints.ail`.

## Design

### 1. Hot radiators leave the tree (D-197)

The first draft priced them from opened sources. The numbers that decided it:

| ID | Quantity | Value |
|---|---|---|
| TECH-1 | 1 % of the wall | 1,256.6 m² |
| TECH-2 | Mass of 1 % at 2.9 kg/m² (demonstrated carbon-carbon heat pipe, one-sided; Juhasz & Peterson 1994, NASA TM-4555, https://ntrs.nasa.gov/citations/19940032314) | 3,644 kg |
| TECH-4 | Heat ceiling added by 1 % at 1,000 K, ε 0.85 | +60.0 MW |
| TECH-6 | Basking it adds, wherever heat-limited | +0.021 kg a year |
| TECH-8 | The share a Sun-like star needs for canon's 1.5 kg a year | 70 % of the wall, 256 t (more than the whole ~200 t interior) |
| TECH-14 | Years of rest for 1 % to give back its mass | about 173,000 |
| TECH-15 | Radiator temperature at which 2.9 kg/m² repays itself in 60 years | 7,310 K (above every solid) |

Other sources opened for these: Diem-Kirsop 1985, NASA TM-87008 (moving radiators 0.6–1.3 kg/m², https://ntrs.nasa.gov/citations/19850015934); Knapp 1981, NASA CR-161943 (just under 5 kg/m² for the SPS radiator, https://ntrs.nasa.gov/citations/19820007493); the ISS ATCS overview (a radiator ORU is 23.3 × 3.4 m and 1,122.64 kg, https://www.nasa.gov/wp-content/uploads/2021/02/473486main_iss_atcs_overview.pdf). Even the lightest moving or droplet radiators (about 1 kg/m²) leave TECH-14 near 60,000 years.

**Ruled (D-197):** hot radiators go into canon's "Not in the tree, with reasons the Archive can give", beside zero-point energy and warp. The Archive's reason, in words: *"A radiator that hot sheds a year of sunlight as a few grams of mass. It would take a hundred and seventy thousand years to give back what it weighs."* Basking stays what every rest already keeps at the 300 K skin (about 0.020 kg a year above 0.0135 suns; loop-lab §1.4). No departure is taken.

**In the kernel** (branch `loop/no-hot-radiators`): new games have no `u` project (`Setup.hotRadiators` false; the run header says `"no_hot_radiators":true`). A header without that field was recorded before D-197 and replays with the project, as played. `loop-test noHotRadiators` checks both; `hotRadiators` is now replay-only.

Gone with them from this design: the dismantle key `U`, the energy-store row and the fabrication bay's radiator steps. Basking's storage remains loop-lab §1.4 item 1 (open there).

### 2. Where science happens

| Who | Resources for science | How it reaches the ship | In the loop |
|---|---|---|---|
| ☉ **Earth** | A planet: its people, industry and centuries | Its beam, aimed at the ship's announced port (signals §3.1) | From the start (T2) |
| ✧ **A friendly civilisation** | A world of its own, on its own clock | Its beam, once it knows the ship and chooses to send (§4.2) | After contact (L3) |
| ❀ **A living world** | Nothing sent: what its life shows | The ship studies it by its light (D-190, built) | Now |
| † **A remnant** | Nothing sent: what its ruins show | The ship studies it by its light (§4.4) | Now (study); salvage in T4 |
| ⇄ **Another world, through the ship** | The findings the ship carries | The ship relays them; the receiver may return the favour (§4.3) | With L3 |
| ◈ **The spire** | Not of this universe | Spire readings (spire-mystery) | L4/L5 |

The ship itself researches nothing of note (§4.5). Its part is to be where the light lands, and to pass findings on.

### 3. Getting onto the beams

#### 3.1 The geometry (built)

A sender aims where it believes the ship will be: the port of the newest plan it has heard (canon "Earth Aims Only at Plans It Has Heard"; `earth_link.inBeam`). The ship is in a sender's beam when:

1. it is at home (for Earth), or
2. it is on the leg of the newest plan the sender had heard when the light left, or
3. it is on that plan's ray from the sender (`lightcone.onBeamLine`): beyond the port, or back towards the sender.

A plan announced from port A to port B is heard at the sender |A − S| years later and its beam reaches B |B − S| years after that. So the ship waits the **triangle excess** at B (`lightcone.linkWindow`; canon's table: 60 years for a 30-ly sideways turn from a port 40 ly out, 0 anywhere on the beam line). Every photon aimed at a plan the ship abandoned is lost. This is the only true information loss (signals §3.1).

For a civilisation the sender is its world, not Sol, and it hears plans only if the ship sends them (§4.2).

#### 3.2 The link budget (canon's figures, recomputed)

Canon's link (signals §3.1) is a photon-counting optical laser: 1 GW at 1 µm from a 10 m aperture, received by a 10 m aperture, Friis with apertures, P_r = P_t A_t A_r D² / (λ² d²). Recomputed 2026-12-15 (A = π·5² m², hν at 1 µm):

| ID | Distance | Photons a second at rest | Earth time of beam for a 1 Tbit blueprint |
|---|---|---|---|
| BEAM-1 | 4.37 ly (α Cen) | 1.8 × 10¹⁰ | 55 s |
| BEAM-2 | 100 ly | 3.5 × 10⁷ | 8.0 hours |
| BEAM-3 | 202 ly | 8.5 × 10⁶ | 1.4 days |
| BEAM-4 | 1,000 ly | 3.5 × 10⁵ (canon: "~3 × 10⁵") | 33 days |
| BEAM-5 | 3,000 ly | 3.9 × 10⁴ | 300 days |
| BEAM-6 | Beam radius at 1,000 ly (1.22 λ/D · d) | 7.7 AU (canon: "~8 AU") | |

At one bit per detected photon (Design, conservative; OQ-B3) and a blueprint of 1 Tbit (Design; OQ-B3).

**What speed does** (canon: "photon-counting optical links lose only time to speed, and information only to distance"). The bits a blueprint needs are fixed by distance (above). Speed changes how long the ship takes to collect them: the light arrives at D sender-seconds per ship-second, D = 1/(γ(1+β)) receding and γ(1+β) approaching.

| ID | Motion | D | A 1 Tbit blueprint from 1,000 ly (33 Earth days of beam) takes |
|---|---|---|---|
| BEAM-7 | At rest | 1 | 33 ship days |
| BEAM-8 | Receding at the kernel's cruise, γ 7.09 | 0.071 | 1.3 ship years |
| BEAM-9 | Receding at push, γ 148 | 0.0034 | 27 ship years: in practice never on that leg |
| BEAM-10 | Approaching at γ 7.09 | 14.1 | 57 ship hours |
| BEAM-11 | Approaching at push, γ 148 | 296 | 2.7 ship hours |

**The band.** Receding, 1 µm arrives at 1/D µm (14 µm at γ 7, 296 µm at γ 148). The sender transmits a comb of bands so one lands in the receivers' range (signals §3.1, "pre-shifting has a floor" at 91.2 nm). The loop takes the comb as given; the pure option is to drop what no band of the comb can deliver (OQ-B4).

**Radio is for near stars only.** Canon: 1 MW X-band to a 70 m dish at α Cen is about 1 kbit/s, about 5 bit/s receding at 0.99c; a 1 Tbit blueprint over that link takes 32 years at rest. The radiometer equation (`sunholo/observe` `link`, OB-28 to OB-37) governs radio; noise-limited links also lose information to speed (signals §3.1). Beacons (loop-lab §1.6) are radio pulses aimed at living stars, not at the ship: they announce, they do not carry blueprints.

#### 3.3 Being on the schedule

A sender's beam is one channel; it carries news, answers and blueprints in turn. Each sender runs a **programme**: when a blueprint is ready (its `T_ready`, on the sender's clock), the sender beams it in a cycle with its other traffic until it hears the ship's acknowledgement (OQ-B6). The ship receives a blueprint when it has collected its bits from light the sender emitted at or after `T_ready` while the ship was in that beam. Light emitted while the ship was out of beam (off-plan) is lost; the next cycle sends it again.

In the kernel this is one sum per sender and item: over the spans where the ship is in beam, the emitted time covered (the newest-light clock `t − |p − S|` advances at D per ship second) times the photon rate at the distance then, until it reaches the blueprint's bits. Deterministic and closed-form per span, as the news is now.

#### 3.4 The trade: beams against travel

| What the captain does | On the beam? | What it means for findings in flight |
|---|---|---|
| Rest at a port the sender has heard | Yes, D = 1 | The newest light catches up one sender-year per year; a far port takes the inverse square in beam time (BEAM-4, BEAM-5) |
| Fly out along the sender's ray | Yes, but D ≪ 1 | Almost nothing arrives: the newest light from Sol barely moves on a push (a 202-ly push from Sol leaves it within a year of where it was) |
| Fly towards the sender | Yes, D ≫ 1 | The torrent: everything sent since, in hours to days (BEAM-10, BEAM-11) |
| Re-plan sideways | No, for the triangle excess | The photons aimed at the old plan are lost; wait at the new port, or go on without |
| Go far | Yes, if heard | Blueprints take sender-months of beam at 1,000 to 3,000 ly |
| Never tell a civilisation the plan | Never in its beam | Nothing from it, however friendly |

So the trade is real and situational: a captain who wants Earth's findings plans along Earth's rays, tells Earth early, rests at heard ports and comes home sometimes. A captain who roams sideways loses Earth's light and must live on what worlds show and what friends send.

#### 3.5 Relativity, the engine

At γ the galaxy's clock runs fast against the ship's. A push to a star 202 ly away costs 1.36 ship years and 202 Earth years (loop-lab §1.6): about 150 Earth years of everyone's research per ship year. The ship collects that research where the light has caught up with it:

- **at a port the sender aimed at**, if the sender finished it long enough ago (`T_ready + |port − S|` ≤ the arrival year): it is waiting in the beam (canon's "letters at the next port");
- **flying towards the sender**, in the torrent;
- **resting**, as the newest light catches up.

Every Coming row shows both clocks: the sender's ready year, how many sender years ago that is, and the ship time to collect it now, at rest and on the planned leg (§6).

### 4. The sources, as play

Deterministic throughout: keyed by the seed and world ids, recorded, no hidden state (gate 6). AI-written text (a bulletin, a civilisation's voice, the Archive) is flavour, recorded under D-7 with an offline line; it never decides what arrives or when.

#### 4.1 Earth's beam (T2)

- **Earth's programme.** When the ship's news of the hole reaches Earth (loop-lab §1.7), Earth answers with a research programme: each item and its `T_ready` in Earth years, keyed per seed inside Design ranges (OQ-B1). The programme arrives with the first answer, so the ship knows the dates (D-68 holds). First items with an effect in the kernel today: brine membranes (water) and electro-food (garden), the Household rows of canon §4b. Items without one yet (low-neutron fusion, torpor, antimatter storage) are listed, unbuildable.
- **Arrival:** §3.3 with S = Sol. Event `tech` ("Earth's beam carries brine membranes"), at the ship date the last bit arrives.
- **Requests** (OQ-B5): a commit already sends the plan home (`earth_link.sendPlan`); it may also carry one request, which Earth hears |p| later and moves to the front of its programme.
- **Earth's fate.** At N the run ends; Earth sends nothing after. A silence travels at c (signals §3.1).

#### 4.2 A friendly civilisation's beam (with L3)

- **Contact first.** D-196's deep survey and §1.6's beacons find minds; L3's contact model (loop-lab §3.1, D-191) makes them known to each other.
- **Friendliness gates broadcasting** (OQ-B2): a civilisation starts a programme for the ship when its contact openness and its trust towards the ship (inner-shapes-outer §4, the L3 model's own fields) are high enough. No new meter.
- **It must know where to aim.** The ship sends its plans to each contact it wants on its beam (a transmission: `signal` and `power`, inner-shapes-outer §2). A contact not told is a contact not heard.
- **Its clock is its own** (inner-shapes-outer decision 1): its research runs at its rate through the centuries the ship spends in flight.

#### 4.3 Relaying findings: the ship's part (with L3)

- The ship carries findings: Earth's blueprints, lessons from worlds it studied, a civilisation's gift, maps. It can send one to a world it knows (key `T`, transmit; OQ-B7 for the ship's transmitter).
- The receiver hears it |S − p| later. What it does with it is the L3 web's model (D-191: gifts change where a world's history goes; the less the ship knows of the receiver, the less it can foresee).
- **Returning the favour** (OQ-B8): a friendly receiver may add the ship to its programme, or move a blueprint for the ship forward. It is a deterministic rule of the web model, never guaranteed, and the card shows only what the ship can know (the receiver's last-seen state and how old that light is).
- Sending findings home also changes Earth's programme (IO2.1: biosphere proofs, alien physics).

#### 4.4 Lessons the ship observes (built; extended in T4)

- **Biospheres** (D-190): `z`/`Z` at a world whose arrival confirmed life; microbial worlds teach brine membranes and electro-food, complex worlds the light-to-food pigment (inner-shapes-outer §3). A world's traits (D-194) can add one more: a near-infrared photosynthesis teaches a far-red pigment, chemosynthesis teaches chemo-recycling (Design shares, OQ-B11).
- **Remnants:** a remnant's study teaches its water works and crops (built). Salvage adds what light shows of its engineering, keyed per world (OQ-B12). D-196's remnant gas finds are how a ship picks a remnant to visit.
- **Shared gaps.** A lesson and an Earth blueprint for the same item close the same gap; nothing is counted twice.
- **Relayable.** Every observed lesson is a finding the ship can send on (§4.3).

#### 4.5 Crew research: dropped

The first draft had a `K` action: a team of ten for years, paid in department calm, racing Earth's copy. After D-197 it no longer makes a real choice:
- **Resources.** About a thousand people and one fabrication bay against a planet or a civilisation. An honest research time for the ship is so long that the option is dead; a short one makes the ship a better laboratory than a world, which is a departure Mark has ruled out ("keep the physics, always").
- **Relativity.** In the time a ship team would need, the ship's flights let worlds' centuries pass; waiting for their light is cheap in ship time (§3.5).
- **Where the choice went.** The real choice is now how to get onto beams and whom to tell (§3.4), and what to carry (§4.3).

So it is dropped. The crew's part is the study of worlds and the relaying, both kept. `K` stays free.

### 5. The tree in the loop

| Item (canon row) | Comes from | Reachable now? | Effect in the kernel | Build | Catch |
|---|---|---|---|---|---|
| Basking (§4b Energy) | known physics | Built at the start | every rest keeps starlight at the 300 K ceiling | none | a trickle: about 0.02 kg a year |
| Brine membranes (§4b Household) | ❀ microbial study; ☉ Earth | Yes (study built; Earth in T2) | water: 0.5 of the brine-pool gap (study.ail's share) | the study's build; Earth's copy 270 kg (Design) | — |
| Electro-food (§4b Household) | ❀ microbial study; ☉ Earth | Yes | garden: 0.15 of the gap | the study's build; Earth's copy 130 kg (Design) | fabrication and mass |
| Light-to-food pigment (inner-shapes-outer §3) | ❀ complex study | Yes (built) | garden 0.5, water 0.2 (study.ail) | the study's build | only alien photosynthesis teaches it |
| Far-red pigment, chemo-recycling (loop-lab §1.8 sketch) | ❀ by traits | T4 | garden or water: a further 0.1 (Design) | Design | only some worlds |
| Hot-gas maps (Drag) | ✧ a civilisation; ☉ Earth for the nearest clouds | No: legs are straight lines | drag ~20× cheaper on routed legs | none (a map) | longer paths |
| Beamed boosts (Energy) | ✧ a civilisation's laser | No: contact | they pay a departure's boost | none | Doppler: 0.5 % at 0.99c |
| Superradiance (Energy) | ✧ a black-hole civilisation | No: contact | a power plant | their cavity | needs a mirror cavity |
| Antimatter storage (Energy) | ☉ Earth; ✧ | No: its effect waits on loop-lab §1.4 item 1 | real storage for basking | Design | very low efficiency |
| Low-neutron fusion (Household) | ☉ Earth; ✧ | No: no activation model | less activation | Design | ³He scarcity |
| Torpor / longevity (Crew) | ☉ Earth; ✧ | No: its effect has no measurement (OQ in §9) | canon: more ship-years | Design | crew psychology |
| Shaping the wall (Drag) | ◈ | No: spire | drag ÷16 at 10° | generator time | a spire clue |
| Lighter pocket (Drive) | ◈ | No: spire | m_eff 1 → 0.1 kg | generator time | lower hold limit |

**Not in the tree, with reasons the Archive can give:** zero-point energy, matter from virtual particles, atoms from light, warp, Unruh heating (canon), and now **hot radiators** (§1, D-197).

The catalogue is a new pure module, `sim/loop/tech.ail`, reusing `sim/blueprints.ail`'s `BlueprintOrigin` (`BpFromEarthBeam`, `BpFromBiosphere`, `BpFromAlienExchange`, `BpFromRemnantSalvage`) and its D-11 invariant, but not its rows: some contradict later canon (the Magnetic Dust Deflector cuts an ISM erosion that loop-lab §1.2 found is zero under the wall). `BpFromTownRnD` is unused (§4.5).

### 6. The screen

#### 6.1 Layout

A **beams strip** on top, then four sections: **Built / Can build / Coming / Not yet found**. Each row: section glyph, source glyph, name, effect, and either the cost (Can build) or a progress bar with both clocks (Coming).

**Glyphs:** ■ built · ◆ can build · ◷ coming · ○ not yet found; ☉ Earth · ✧ a civilisation · ❀ a living world · † a remnant · ⇄ relayed · ◈ spire. Beam state: ● in beam · ○ out of beam. Every glyph must be one cell in `draw.cells` (checked in `draw_test`).

**Colour roles** (`draw.ail` tones): in beam `Good`, out of beam `Warn`; sender clocks `Earth` (Earth) or `Light` (a civilisation); ship years `Ship`; kilograms `Mass`; Built `Good`; Can build `Key`; Not yet found `Dim`; spire `Spire`.

**60 columns (phone, portrait):**

```
 k Tech · what the ship knows               free 48.2 t
 BEAMS ☉ Earth ● in beam · D 1.00 · light E.Y. 212
       ✧ none yet: contact first
 ──────────────────────────────────────────────────────────
 ■ BUILT
   ■☀ basking        +0.020 kg a year here · 300 K
   ■❀ brine membr.   water 85→87 %   ▰▰▰▰▱▱▱▱ 48 %
 ◆ CAN BUILD
 ▶ ◆☉ electro-food   garden 77→79 %   130 kg
 ◷ COMING
   ◷☉ low-neutron    ready E.Y. 260 · in 48 y at rest
   ◷☉ torpor         ready E.Y. 900 · no effect yet
 ○ NOT YET FOUND
   ○✧ hot-gas maps   a civilisation (contact)
   ○✧ beamed boosts  a civilisation (contact)
   ○◈ shaping wall   a spire reading
   … 5 more ↓   no: hot radiators, warp, zero-point …
 ──────────────────────────────────────────────────────────
 [u] build electro-food · 130 kg   [↑↓] choose
 [←→] panels  [Esc] Bridge  [n] note  [q] quit
```

**A Coming row's detail, on two clocks** (the same at both widths):

```
 ◷☉ brine membranes, from Earth
   Earth's clock   ready E.Y. 260   (48 Earth y ago)
   in flight       ▰▰▰▰▰▰▱▱▱▱ 61 % of 1 Tbit received
   to finish       at rest here 13 d · flying home 2 h
                   on the planned leg: never (D 0.003)
   ● in Earth's beam: the port Earth heard is here
```

**100 columns (landscape):** the list left, the selected row's card right.

```
 k Tech · what the ship knows    ■ built ◆ can build ◷ coming ○ not yet found      free 48.2 t
 BEAMS  ☉ Earth ● in beam · D 1.00 · newest light E.Y. 212 · 8.5 M photons/s (202 ly)
        ✧ no civilisation broadcasts to the ship yet: contact first (minds believed: 1)
 ───────────────────────────────────────────────┬───────────────────────────────────────────────────
 ■ BUILT                                        │ ◆ ELECTRO-FOOD · from Earth's beam
   ■☀ basking       +0.020 kg/y here · 300 K    │   garden   77 → 79 %
   ■❀ brine membr.  water 85→87 % ▰▰▰▰▱▱▱▱ 48 % │   cost     130 kg free mass · about 2 people
 ◆ CAN BUILD                                    │   from     Earth, ready E.Y. 140, here E.Y. 211
 ▶ ◆☉ electro-food  garden 77→79 %  130 kg      │   catch    fabrication and mass to build
 ◷ COMING                                       │   shares   the garden gap with microbial study
   ◷☉ low-neutron   E.Y. 260 · 48 y at rest     │
   ◷☉ torpor        E.Y. 900 · no effect yet    │   Earth's clock ──●────────◆──────────▶
 ○ NOT YET FOUND                                │         light 212      ready 260
   ○✧ hot-gas maps  a civilisation (contact)    │   at rest here: 48 y · homeward: weeks
   ○✧ beamed boosts a civilisation (contact)    │
   ○✧ superradiance a black-hole civilisation   │   [y] build: final   [Esc] back
   ○◈ shaping wall  a spire reading             │
   ○◈ lighter pocket a spire reading            │
   the Archive says no: hot radiators, zero-point, virtual matter, atoms from light, warp, Unruh
 ───────────────────────────────────────────────┴───────────────────────────────────────────────────
 [u] build electro-food · 130 kg   [T] transmit (L3)   [↑↓] choose   [←→ Tab] panels  [Esc] Bridge
```

(Numbers in the mock-ups are examples. On screen every one is a `TechView` field, D-21. An Archive or civilisation line is words only: no figures, D-21.)

#### 6.2 Keys and the action bar

- **`k` opens the Tech panel.** `k` and `K` were freed when basking lost its keys; on `origin/play/loop-lab` neither is bound in `tui.ail` or `screens.ail`, and `loop-test` asserts the kernel offers no `k` or `K` action.
- **`u` builds** the selected Can-build row: it opens the card, `y` confirms. The kernel key carries the id (`u.<id>`), so it never collides with a recorded `u` (the old radiators, which only pre-D-197 runs offer).
- **`T` transmits** a finding to a known world (L3). Free today.
- **The bar** ("every open action is in the bar"): on every panel, `[k] tech ◆1 ◷2 ●☉` (counts, and Earth's beam state). On the Tech panel, the selected row's actions with their costs. Pressing `u` or `T` on another panel opens the Tech panel at that card.
- **Events:** `tech` (a blueprint received, a lesson learned), `beam` (into or out of a sender's beam, with the reason `earth_link.outOf` already gives), `build`.

#### 6.3 The View (D-68)

`View.tech: TechView { beams: [BeamView], items: [TechItemView] }`.
- `BeamView`: `sender`, `inBeam`, `reason`, `d` (Doppler), `newestLightYear`, `photonsPerS`, `windowYears` (the triangle excess if waiting).
- `TechItemView`: `id`, `name`, `section`, `source`, `effectNow`, `effectNext`, `massKg`, `readyYear` (sender's clock), `bitsShare`, `toFinishAtRestYears`, `toFinishOnLegYears` (None when it never finishes on the leg), `catchText`, `reachable`.

**Firewall.** `View.tech` holds the ship's knowledge only: the Archive's catalogue (canon's tree is the Archive's knowledge), programmes senders have announced, bits received, and lessons from worlds the ship has arrived at. A civilisation's programme exists in the View only after its announcement has reached the ship. `loop-firewall` gains a rule: `tech.ail`'s view builder may not read `truth.ail` (controls: a biosphere trait before arrival; a civilisation's programme before its announcement arrives).

### 7. Decision quality (gate 7)

**Informed.** Before `y` a build card binds mass and effect. A Coming row binds the sender's ready year, the share received and the ship time to finish at rest and on the planned leg. A plan's card gains one line: what the plan does to each beam ("leaves Earth's beam for 60 years: 2 findings delayed").

**Incommensurable currencies,** never summed:

| Choice | Pays in | Buys |
|---|---|---|
| Rest at a heard port | ship and Earth years together | findings in flight arrive; the newest light catches up |
| Plan along a sender's ray | freedom of route | staying in its beam |
| Turn sideways | the triangle excess, lost photons | a destination off the line |
| Fly home | Earth centuries spent on the way out | the torrent |
| Tell a civilisation the plan | `signal`, `power` (L3), and what it learns of the ship | its beam |
| Relay a finding | what the receiver does with it (D-191's risk) | perhaps its favour |
| Build | free mass (the same atoms as children and legs) | water, garden |

**Situational:** distance to each sender (inverse square), direction of the next leg (D), whether the next port is on a heard ray (triangle excess), which worlds are friendly, which lives the ship has studied.

**Pathology guardrails** (layer 1; `make loop-tech`, a report, never a target or a tune):
- dead options: an item no persona builds; a source no persona ever receives from over 64 seeds;
- dominant options: one route pattern (for example "always on Earth's ray") taken by every persona in every state;
- leaks: a Not-yet-found row or a beam strip that names something the ship has not received (D-68 controls);
- soft-locks: a blueprint that can never finish (its sender silent and nothing in flight) still shown as Coming.

**Persona checks** (layer 2; the six personas and `UniformRandom`, moving to `loop_bots`, loop-lab §5). Expected, to be measured: Earth-Tethered plans along Earth's rays and receives most of Earth's programme; Beacon-Sprinter outruns Earth's light and lives on lessons and friends; Ark-Shepherd spends mass on people and builds little; Adaptive Opportunist studies worlds and relays. Illumination descriptors: the share of findings from Earth, from civilisations and from observation, against Earth years spent in beam. Distinct personas should land in distinct cells; if they do not, that is a finding.

**Think-aloud** (layer 3): an agent captain plays from the rendered Tech panel and Bridge only; its wishes ("I wish I knew what turning here does to Earth's beam") are evidence for the screen.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-T1 | New games offer no hot radiators and refuse `u`; runs recorded before D-197 replay with them, byte for byte | `make loop-test` (`noHotRadiators`, `hotRadiators`) · `make loop-replay-test` (built on `loop/no-hot-radiators`) |
| AC-T2 | `tech.ail` and the Tech panel pass the strict VM; VM equals interpreter | `make strict` · `make loop-parity` · `make loop-tui-parity` |
| AC-T3 | The link check values BEAM-1 to BEAM-11 hold, from package constants | `make loop-test` (`beamBudget`) |
| AC-T4 | A blueprint completes exactly when its bits are collected from light emitted after `T_ready` while in beam; off-plan light is lost; an outbound push leaves it Coming; a homeward leg completes it | `make loop-test` (`beamDelivery`) |
| AC-T5 | The in-beam state and the triangle excess come from `earth_link` unchanged | `make loop-test` (`beamGeometry`) · `ailang test sim/earth_link_test.ail` |
| AC-T6 | Catalogue: canon's 12 rows plus the study lessons, each with source, section and catch; hot radiators listed under "Not in the tree" | `make loop-test` (`techCatalogueCanon`) |
| AC-T7 | A study lesson and an Earth blueprint for the same item close the same gap once | `make loop-test` (`techSharedGap`) |
| AC-T8 | Firewall: the View's tech carries no truth; controls fail as they should | `make loop-firewall` |
| AC-T9 | Every legal tech action carries bound costs and reasons (D-21) | `make loop-test` (`costsBound`, extended) |
| AC-T10 | The Tech panel renders at 48, 60 and 100 columns with nothing clipped, every glyph one cell, and every bar key works from any panel | `make loop-tui-test` · `ailang test sim/loop/screens_test.ail` |
| AC-T11 | A recorded run with tech on replays byte-identically | `make loop-replay-test` |
| AC-T12 | The report lists dead and dominant options, leaks and soft-locks per persona over 64 seeds, with no total score | `make loop-tech` (report fields present) |

## Sub-milestones and estimates

| # | Slice | LOC (incl. tests) | Depends on |
|---|---|---:|---|
| T0 | Hot radiators out of new games (built: `loop/no-hot-radiators`) | done, ~70 | — |
| T1 | `tech.ail` catalogue, `TechView`, the read-only Tech panel `k` with the beams strip (Earth only) | 450–650 | T0 |
| T2 | Earth's programme; delivery by bits on the newest-light clock while in beam (§3.3); `tech` and `beam` events; the build card for received items | 450–650 | T1 |
| T3 | The plan card's beam line; requests in the commit message (OQ-B5) | 150–250 | T2 |
| T4 | Trait-keyed lessons and remnant salvage | 150–250 | T1, D-194, D-196 |
| T5 | Civilisation beams and relaying (`T`) on L3's contact model | 300–450 | L3 |
| T6 | `make loop-tech` report | 100–150 | T2, `loop_bots` |

T1 and T2 come first and stop for Mark to play.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Earth's findings come too easily to a ship that stays home | That is physics; the persona report says how often, and Earth's dates are Design ranges Mark tunes from play, never to a sweep target. |
| Nothing arrives for a roaming ship, which then has no tree | A finding for Mark. Lessons from worlds stay; friends' beams come with L3. |
| Delivery maths drifts from the link physics | The photon rate is one function of `sunholo/observe` constants (or a new package function, gate 3); BEAM check values in `loop-test`. |
| Too much on a phone | The beams strip is two lines; sections fold to counts; the card replaces the list at 60 columns. |
| Replay breaks | Each new rule behind a header flag, as `life`, `beacons` and `no_hot_radiators` are. |

## Open questions for Mark

**Closed by D-197** (2026-12-15): OQ-T1 (A: keep the physics; then the radiators leave), OQ-T2 to OQ-T5 (radiator emissivity, areal density, step size, bay rate: moot), OQ-T8 (dismantling: moot), OQ-T9 (the energy-store row: removed; the storage question stays loop-lab §1.4 item 1). OQ-T7 (crew research costs): moot, research dropped (§4.5). OQ-T6 became OQ-B1 and OQ-B5. OQ-T10 to OQ-T12 carry over below.

| # | Question | Recommendation |
|---|---|---|
| OQ-B1 | **Who broadcasts, and when?** Earth from its first answer after the throw, with a programme of `T_ready` dates keyed per seed inside Design ranges, announced so the ship knows them? | Yes. Earth only until L3; dates announced, not hidden. |
| OQ-B2 | **What gates a civilisation's broadcasting?** | Its contact openness and trust towards the ship, from L3's civilisation model, over a Design threshold. No separate friendliness meter. |
| OQ-B3 | **Blueprint size against bandwidth.** 1 Tbit per blueprint, one bit per detected photon (Design)? | Yes. It makes distance matter (8 hours of Earth's beam at 100 ly, 300 days at 3,000 ly) without making blueprints rare. The pure option (pulse-position coding at more than a bit per photon) waits for an opened source. |
| OQ-B4 | **The link itself.** Canon's illustrative budget: 1 GW, 1 µm, 10 m apertures both ends, a band comb that always lands. Fixed, or does Earth's technology grow (canon §3.1 item 4)? And add `photonRate` to `sunholo/observe`? | Fixed for now; add the function to `sunholo/observe` with BEAM-1 to BEAM-6 as tests (gate 3) before T2 pins it. |
| OQ-B5 | **May the ship ask for specific research?** | Yes: one request per commit message, heard \|p\| later, moving that item to the front of Earth's programme. |
| OQ-B6 | **The schedule.** Does a sender repeat a blueprint until it hears an acknowledgement (which itself takes \|p\| to arrive)? | Yes: it is the physics of a one-way link, and it makes a long silence costly to the sender, not just the ship. |
| OQ-B7 | **The ship's transmitter** for plans to civilisations and relays: a laser terminal like its receiver (10 m), paid in `signal` windows and `power`? | Yes, the same class as canon's receiver; costs when L3 prices `signal`. |
| OQ-B8 | **Does relaying earn a return?** | Sometimes: a friendly receiver may add the ship to its programme or move an item forward, by the web model's rule (D-191), never guaranteed and never previewed beyond what the ship knows. |
| OQ-B9 | **Crew research dropped** (§4.5). Agree, or keep a token form? | Drop. |
| OQ-B10 | **Torpor and longevity**: canon's effect (more ship-years) has no measurement. Leave it unreachable until a source is opened? | Yes. |
| OQ-B11 | **Trait-keyed lessons** (far-red pigment, chemo-recycling), Design shares of 0.1? | Yes, small. |
| OQ-B12 | **Remnant salvage**: one keyed engineering finding per remnant study, limited to what light shows? | Yes, after D-196's deep survey lands. |

## Deliverables

- Branch `loop/no-hot-radiators` (T0): the setup flag, the gated `u`, `noHotRadiators`, CONTRACT.md and loop-lab.md §1.4 item 8.
- `sim/loop/tech.ail` and checks in `sim/loop/loop_test.ail`; `TechView`; the Tech panel in `screens.ail` and `tui.ail`; CONTRACT.md "Tech" and "Beams".
- `mk/loop.mk`: `loop-tech`.
- `design_docs/playtests/loop-lab/tech-<commit>.md`: the report.

## Change log

| Date | Change | Why |
|---|---|---|
| 2026-12-15 | Proposed: Tech panel, hot radiators at the physics price, sources by origin, crew research | Mark, attended: a tech screen; "ok" to radiators at a realistic price |
| 2026-12-15 | Revised: hot radiators out (Not in the tree; `loop/no-hot-radiators`); re-centred on beams (geometry, link budget, Doppler, schedule), relativity as the engine, relaying as the ship's part; crew research, dismantling and the energy store dropped; OQ-B1 to OQ-B12 | D-197, Mark, attended |

## Verification log

At game `164d5916` (`origin/play/loop-lab`), canon `37f233d`, AILANG v1.0.0-rc.5 (`runtime/bin/ailang`, the repo's pin).

| # | Claim | Evidence |
|---|---|---|
| V1 | Radiator areal densities and their limits | NASA TM-4555, TM-87008, CR-161943 and the ISS ATCS overview, opened 2026-12-15 (quotes in the first draft, commit `b06f09ed`) |
| V2 | TECH-1 to TECH-15 | computed 2026-12-15 from σ, c, the Julian year, S₀ = 1,361 W/m², R = 100 m |
| V3 | Canon's link: Friis with apertures, D²/d², "photon-counting optical links lose only time to speed", 1 GW at 1,000 ly ≈ 3 × 10⁵ photons/s, ~8 AU beam radius, radio ~1 kbit/s at α Cen | stapledons-design `features/next/signals-and-instruments.md` §3, §3.1 at `37f233d` |
| V4 | BEAM-1 to BEAM-11 | computed 2026-12-15 from canon's link (1 GW, 1 µm, 10 m apertures, h, c, the light-year); BEAM-4 and BEAM-6 reproduce canon's figures |
| V5 | In beam, triangle excess, newest light | `sim/earth_link.ail` (`inBeam`, `windowOf`, `outOf`), `sunholo/observe` 0.4.1 `lightcone`, `sim/loop/step.ail` `lightAt` |
| V6 | Optical deep-space links are photon-counting and work today | NASA, "NASA's Optical Comms Demo Transmits Data Over 140 Million Miles" (DSOC: "a maximum rate of 267 megabits per second (Mbps)" from 19 million miles; "25 Mbps over 140 million miles"), https://www.nasa.gov/centers-and-facilities/marshall/nasas-optical-comms-demo-transmits-data-over-140-million-miles/, opened 2026-12-15 |
| V7 | `k`/`K`/`T` unbound | `sim/loop/tui.ail`, `screens.ail`, `loop_test.ail` `noKeys` |
| V8 | A 202-ly push: 1.36 ship years, 202 Earth years | loop-lab §1.6 measured table |
