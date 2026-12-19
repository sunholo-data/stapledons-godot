# R3-LOOP-LANDING-CONTACT: landing and contact through the wall

**Status:** Approved 2026-12-17 (design only; nothing built): direction by **D-203**, the open questions by **D-207** (Mark, attended: *"yep sounds good"*; OQ-L1..OQ-L8 and OQ-L11 resolved as recommended, OQ-L9 and OQ-L10 deferred to stapledons-design PR #68). Direction approved by Mark (attended, 2026-12-17; ledger **D-203**): *"yeah - i mean it could be ultimate weapon. we should add that as an option"*, then, shown the physics limits and the at-rest rule, *"ok yeah this is great and opens up a new route for strategy. I can see it as a way to stop a destructive civ that would ruin the others etc. and of course makes it a lot more serious to give bubble ship tech to another civ - it would be guarded due to this"*. Before that, on landing: *"yep we do have option to land with bubble ship, right? even if we can't go out of the bubble. I guess in theory we could just fly right through the planet? I guess this does open up possibility we can interact but im unsure. if its more a pocket universe that can't interact at all, or an imprentrable barriar. I guess if later a high velcoty impact could be very destructive. pehraps this is another "dark" gameplay element"*. **D-202** keeps landing out of the view bank and names this design; **D-204** makes ground level the fourth altitude the ship offers, through this design (rung 10); **D-205** offers the buoyant float. Nothing here is built. **D-207 qualifies two parts of D-203:** "crew unharmed" is true of the deceleration only (canon's glow and the fireball's light cross the wall, §4.5), and the flash's "witnesses" are only the worlds watching that star when its light arrives (§4.7).
**Release:** R3, a slice of [R3-LOOP-LAB](loop-lab.md) (D-185: new rules go into the `sim/loop/` kernel and the TUI first). It is the L3 web's most intimate edge (loop-lab §3.1, D-191). No new roadmap row.
**Priority:** P1 for landing and being seen (Mark asked for them, and the view bank's rung 10 waits on them); P2 for the strike and for sharing the bubble, which need the web ([loop-world-minds.md](loop-world-minds.md), branch `design/world-minds`, D-206) to mean anything.

**Implements** (`sunholo-data/stapledons-design` at `37f233d`, and open PR #68):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- [features/next/galactic-web.md](https://github.com/sunholo-data/stapledons-design/blob/design/contact-and-landing/features/next/galactic-web.md) (PR #68, open) §5 "Landing: the limit of intimacy" (D-190): §5.1 the physics claim by claim, §5.2 the 200 m balloon, §5.3 what can be exchanged, §5.6 the physics questions (this doc answers question 1 within D-203, and leaves 4 and 5 open); §6.2 who can forge a bubble (OQ-W16) and the spire-less drive (OQ-W17); §6.4 a bubble ship's signatures; §6.5 "Share the drive".
- [features/next/contact-console.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md) §6 (what can be exchanged; nothing material), decisions 1 (option (c): the design can be passed on, a bubble forms only in a spinning hole's ergosphere), 2 (unauthorised transmissions, close to mutiny) and 5 (watching and revealing yourself to pre-technological minds).
- [features/next/bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) §4a (what m_eff is; ~200 t of contents; lowering m_eff below 1 kg is a discovery), RES-3, RES-9, RES-31, RES-33.
- [vision/design-decisions.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/design-decisions.md) "[2026-10-27] Earth Aims Only at Plans It Has Heard; Bubbles Form Only in an Ergosphere"; "Wanderer Mythology: One Consequence Among Many" (2025-12-02); "Player Role: Relativistic Perturbation Operator" (2025-12-02).
- Physics: `data/lore/physics/higgs-bubble.md` §1 (constants), §2 (the three properties), §3 (HB-18, HB-19), §4 (E_boost = m_eff c² φ), §5 (the elastic mirror; drag; the drive-hold limit), §6 (the glow, ε = 10⁻¹⁰, HB-111; HB-60), §7 (soft X-rays stopped by the glazing and hull, D-15), §9, §10 (P = m_eff a c), with HB-1 (R = 100 m). `data/lore/archive/nothing-crosses.md`.
- Ledger: D-7, D-11, D-15, D-21, D-68, **D-69** (m_eff 1 kg), D-185, D-187, D-190, **D-191** (the web; facilitate, ignore, broadcast, favour, steer), D-193, **D-194** (body plan and script), **D-197** (physics always), **D-198** (support per sender), D-200 (S1–S8), D-201, **D-202**, **D-203**, **D-204**, **D-205**, **D-206** (world minds), **D-207** (this doc's open questions).
- This repo: [loop-view-bank.md](loop-view-bank.md) §2.6.7 (the altitudes, OB-229..OB-232; reused here, not recomputed) and §7 (this design's pointer); [loop-world-minds.md](loop-world-minds.md) (D-206: how worlds react; branch `design/world-minds`); `design_docs/planned/r3/loop-tech.md` §3.6 (support σ; branch `design/loop-tech`); [loop-lab.md](loop-lab.md) §1.4, §1.8, §3.1; `sim/loop/CONTRACT.md` (arrival, survey, rest, study).
- Standing orders: visual UI first (2026-10-28); True and Processed (2026-10-30); physics departures documented with a pure option (2026-11-12, D-187, D-197); the Archive teaches the real physics of each feature (2026-10-28).

**Depends on:** AILANG v1.0.0. `sunholo/relativity` (new `bubble` functions and HB-150..HB-182, §9), `sunholo/observe` (OB-233..OB-235, §9; after the view bank's 0.9.0 rows), `sunholo/biosphere` 0.1.1 (the surface pressure, temperature and gravity of each living world, `traits.ail`). The view bank's M10 and M11 for rung 10 (§2.7). For the strike's and the landing's consequences: [loop-world-minds.md](loop-world-minds.md) (D-206) and its support and upheaval models.

**Estimated LOC:** 2,200–3,200 including tests, over ten milestones of 60–90 minutes each (§Sub-milestones). Planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-17. **ALIGNED.**

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | A landing is seen by everyone beneath it and cannot be unseen. A strike is a one-way leg with no brake: the ship ends at the struck world with the free mass it kept, and the flash travels outward at c to every world in range. A design given away cannot be recalled. |
| The Game Doesn't Judge | ++ | +2 | No screen calls a strike a crime or a landing a blessing. The card shows energies, times, masses and light delays; the world, its witnesses and the crew react through their own models (D-206), and the chronicle lists facts. A strike that stops a destructive civilisation and one that ends a harmless one look alike in the UI. |
| Time Has Emotional Weight | + | +1 | Light delay shapes every act: a target is struck as it was when its light left, perhaps decades ago, and the witnesses learn of it a light-year per year. A world that received the bubble is watched only through old light. |
| The Ship Is Home | ++ | +2 | Landing is the closest the crew ever come to another people: they can be seen and never touched. The ship that strikes is the same home that carries the children; its dome takes the strike's own glow (§4.5). |
| Grounded Strangeness | ++ | +2 | A 200 m balloon that floats at the edge of space at 1 kg and rests on the ground only when its inertia exceeds the air it holds back; a frictionless wall that skates in the wind; a strike whose energy comes from relativity, not explosives, and that cannot unbind a planet or move the hole. |
| We Are Not Built For This | + | +1 | Being worshipped or feared by people the crew can see and never touch; deciding to end a world; living with having given others the means. The crew's own cohesion and mutiny rules apply (contact-console decision 2). |
| Hard sci-fi authenticity (spec) | ++ | +2 | Every number is a check value from canon formulas (HB-150..HB-182, OB-233..OB-235) or labelled Design; the strike's effects are tied to Toon et al. 1997's energy thresholds; the unknowns (where a relativistic body's energy lands in air) are named, bounded and given a spike before anything relies on them. |
| **Net** | | **+12** | **Go.** No pillar is negative. |

**Decision quality (gate 7)** is designed in §7. In short: every act has a card with its variables bound before the key (D-21); the currencies are free mass, both clocks, the crew's cohesion, the world's evidence of the ship (which feeds support, D-198, through D-206) and the strike's damage to the ship itself; the right answer flips with the world's stage, its air, the light's age and who is watching; the strike is never cheap at scale, never selectable blind, and never the only way to change a world.

## Problem

1. **The ship cannot come down.** Mark asked (D-190, 2026-12-14; again 2026-12-17) whether the bubble can land. Galactic-web §5.2 showed that at m_eff 1 kg it floats about 105 km up, and left "may m_eff be raised, how far, at what price" as a canon question (§5.6, item 1). D-203 answered the price (none, at rest) but not the range, so no landing can be priced today.
2. **The view bank stops one rung short.** D-204 offers ground level, but rung 10 (eye level through the wall) has no keys, no earning rule and no physics behind the altitude (loop-view-bank §7, item 2).
3. **Nothing in the loop makes the ship visible.** `sim/loop` has no altitude, no contact act and no evidence a world could react to. The view bank records the altitude and what it sees, and says being seen is this design's (§2.6.7).
4. **The strike is approved and unspecified.** D-203 gives headline energies; there is no check value, no card, no rule for what it does to a world, how the ship ends up, or who sees it.
5. **Giving the bubble is unpriced.** Canon lets the design be taught (contact-console decision 1) and galactic-web §6.5 lists "Share the drive" as a decision, but nothing yet says that every recipient gains the strike.

## Goals and non-goals

**Goals.**
- A physics-priced **landing** on any world with air: buoyancy, the at-rest rule for m_eff (D-203), the descent, the touchdown, the resting load, the wind, what is crushed, the lift-off, every number a check value or labelled Design.
- **Rung 10**: ground views keyed and cached under the view bank's rules.
- **Being seen** at each altitude, and **signalling by light**, defined as evidence the ship puts into a world.
- **The strike**: energies, limits, where it stops, what it does to a world by energy band, the run-up card, the crew and the ship, the witnesses and Earth, and when it is wrong.
- **Sharing the bubble**: what giving it means, its gates in canon, and what the ship can see afterwards.
- An **interface** listing each act's evidence for [loop-world-minds.md](loop-world-minds.md) to consume (D-206).
- **Archive entries** for the real physics, and small kernel-first milestones.

**Non-goals.**
- **How worlds react.** Factions, trust, unrest, group influence and D-198 support are [loop-world-minds.md](loop-world-minds.md)'s (D-206). This doc names the evidence each act creates (§6) and stops there.
- Leaving the bubble, touch, sound through the wall, any exchange of matter (higgs-bubble §2 property 1).
- Sound by light (galactic-web §5.6 item 4) and mooring the wall from outside (item 5): unruled canon questions; listed, not designed (OQ-L9).
- The salvation paths (galactic-web §9). The strike cannot move the hole (§4.2), so it is not one.
- Godot's 3D renderer. The TUI and the companion page first (D-185).

## Design

### 0. What canon already fixes

| Fact | Source |
|---|---|
| The wall blocks every massive particle both ways; light and neutrinos cross both ways | higgs-bubble §2 property 1 |
| m_eff is tunable, never zero; 1 kg in play; below 1 kg is a discovery | higgs-bubble §2 property 2; D-69; bubble-resources §4a |
| The interior is its own frame: the pocket's acceleration is not felt inside | higgs-bubble §2 property 3 |
| m_eff changes **only at rest in the local frame, at no cost**; every cost comes through the boost, E_boost = m_eff c² φ | D-203 (2); higgs-bubble §4 |
| The wall is an elastic, specular mirror for matter (C_d 2 for a sphere) | higgs-bubble §5; the view bank's OB-228 and OB-231 use the same law |
| An inelastic fraction ε = 10⁻¹⁰ of the incident kinetic energy becomes glow, half of it inward | higgs-bubble §6, HB-111 |
| Soft X-rays are stopped by the dome glazing and hull, not by the wall | higgs-bubble §7, D-15 |
| No flying through a world: the wall stays absolute | D-203 (1) |
| The altitudes 1,000 km, 400 km, the buoyant float (104.9 km at 1 kg, OB-229) and ground level are offered | D-204, D-205; loop-view-bank §2.6.7 |
| The float's de-orbit (241 m/s, 0.80 mg), holding against a 50 m/s wind (5.4 g a day, a 5.6 GW beam), the climb back (7.37 km/s, 24.6 mg) | OB-230..OB-232 (reused, not recomputed) |
| The locals see the ship's lit contents hanging in the sky, not a sphere: the wall is clear | higgs-bubble §2; loop-view-bank §2.6.7 |

**Why m_eff may change only at rest (D-203), in one line each.** Raised at speed with the velocity kept, the pocket's kinetic energy (γ − 1) m_eff c² would grow for nothing; raised with the momentum kept, the ship would brake for nothing. Either would make the boost's price meaningless. At rest in the local frame the pocket carries no kinetic energy or momentum to multiply, so changing m_eff there creates nothing the ship could spend.

### 1. The range of m_eff: a floor, and a ceiling to rule

**The floor** is 1 kg (D-69), until the discovery that lowers it (bubble-resources §4a).

**The ceiling is not in canon.** Property 2 says "tiny but never zero" and nothing about a maximum. The landing needs one, because the choice decides what can land and what can be abused:

| Ceiling | Landing on living worlds | What it opens | Verdict |
|---|---|---|---|
| **(a) The ship's own contents**, M_true ≈ 200 t (bubble-resources §4a), falling as mass is spent | **None.** The thinnest living air the biosphere draws (0.32 bar at an Earth mass, §2.1) displaces 1,600 t. On an Earth twin the ship floats 23.9 km up (HB-152), a lit structure the size of the full Moon | Nothing new: a gravity drop from above an Earth twin's air is at most 1.25 × 10¹³ J (3 kt, HB-181) and spends itself in the upper air | Pure, but it rules out Mark's landing everywhere life is |
| **(b) No ceiling** | Everywhere | **Free weapons.** Raised at rest high above a world, a heavy pocket falls for nothing: m_eff × v_esc²/2, 6.26 × 10⁷ J per kg on an Earth twin (HB-181), so 10⁹ kg drops 15 Mt with no boost. On the ground, past about 1.3 × 10¹⁰ kg (rock's density times V) it sinks through the crust toward the core | Breaks "every cost comes through the boost" (D-203 (2)) |
| **(c) Recommended: the larger of M_true and twice the mass of the medium the pocket displaces where it rests**, m_eff ≤ max(M_true, 2 ρ_local V) | Everywhere with air: twice the ground air is enough to sit down and hold against ordinary wind (§2.3) | No free strike: in space or above the air the cap is M_true (200 t: 3 kt at most, and spent high in the air); on the ground it is twice the air, never near rock or water (the ship can float on an ocean but not dive) | A Design extension of property 2, not a departure: canon is silent on the range |

Under (c) the D-203 strike survives unchanged: its m_eff, 6,892 kg at most (HB-164), is far under M_true. **OQ-L1** asks Mark to rule; (c) is recommended, with the factor 2 labelled Design.

### 2. Landing

#### 2.1 Buoyancy: where the bubble floats, world by world

The pocket displaces V = 4/3 π R³ = **4.189 × 10⁶ m³** (HB-150). It floats where the air it displaces weighs as much as it does: ρ(h) V = m_eff (the gravitational mass taken equal to m_eff, as the view bank's OB-229 and loop-lab §1.4 already do). It rests on the ground only when m_eff exceeds the displaced mass at the ground, **ρ_ground V** (the touchdown mass).

**Earth twin, US Standard Atmosphere 1976** (densities read from the PDAS tables of the 1976 model, `pdas.com/bigtables.html` and `atmosTable1SI.html`, 2026-12-17; log-interpolated between tabulated altitudes):

| m_eff | Float altitude | Check |
|---|---|---|
| 1 kg (D-69) | 104.9 km | OB-229 (view bank) |
| 1 t | 62.06 km | HB-151 |
| 200 t (the ship's contents) | 23.89 km | HB-152 |
| 6,892 kg (the largest strike, §4.1) | 46.30 km | HB-153 |
| 5,131 t (sea-level air, 1.2250 kg/m³) | sea level: the touchdown mass | HB-150 |

**Other worlds.** The loop's living worlds carry `surfaceK`, `gravity` and `pressureBar` from `sunholo/biosphere` 0.1.1 (`traits.drawBiosphere`; the pressure is drawn log-uniform over a decade about Earth's, raised half a decade per decade of planet mass, Design in that package), and `airRel = airDensityRel(pBar, T)`. The touchdown mass is exact from those fields: **ρ_ground V = 1.225 airRel V**. The float altitude needs a profile the package does not have, so the kernel uses an **isothermal atmosphere** (Design): h = H ln(ρ_ground V / m_eff), H = R T / (μ g), μ = 0.02896 kg/mol (Earth air; Design for alien air). On Earth the isothermal model says 130 km where the 1976 profile says 104.9 km, because the real middle atmosphere is colder: a 24 % overestimate, shown as such on the card ("about 130 km, isothermal model"). The touchdown mass, which decides whether the ship can land, does not depend on the profile.

| World (inputs) | Ground density (kg/m³) | Touchdown mass | Isothermal scale height | Float at 1 kg (isothermal) |
|---|---|---|---|---|
| Earth twin (1 bar, 288 K, 1 g) | 1.225 | 5,131 t | 8.43 km | 130 km (104.9 km on the 1976 profile) |
| Thin air (0.32 bar, 288 K, 1 g; the biosphere's lowest at an Earth mass) | 0.382 | 1,600 t | 8.43 km | 120 km |
| Thick air (3.2 bar, 288 K, 1 g) | 3.82 | 16,000 t | 8.43 km | 140 km |
| Super-Earth (7.1 bar, 300 K, 1.9 g) | 8.21 | 34,400 t | 4.62 km | 80 km |
| Mars-like (0.020 kg/m³ as galactic-web §5.2; 210 K, 0.38 g, CO₂) | 0.020 | 84 t | 10.6 km | 121 km |
| Titan-like (5.4 kg/m³, 94 K, 0.14 g, N₂) | 5.4 | 22,600 t | 20.3 km | 344 km |
| Venus-like (65 kg/m³, 737 K, 0.9 g, CO₂) | 65 | 272,000 t | 15.8 km | 306 km |

(The last three are not loop worlds; they show the range. All rows come from the stated inputs; the scratch arithmetic is in the verification log.) **Hot worlds:** the wall is clear to thermal infrared, so a landed ship takes the ground's σT⁴ through it: 390 W/m² from a 288 K surface, 16.7 kW/m² from a 737 K one. Galactic-web §5.2 already shows that a landed ship on an Earth-like world must shade itself by day; on a hot world it cannot land for long at all (OQ-L8).

#### 2.2 The descent: a ballast ladder

The ship comes down in three stages. Each is either free or already priced by the view bank.

1. **To the float.** It de-orbits to the float at 1 kg: 241 m/s, 0.80 mg of free mass, the beam along the track and never at the ground. The air then brakes it for free, putting 2.9 × 10⁷ J into the upper air: a meteor-like streak (OB-230, view bank §2.6.7).
2. **Down the ladder.** At rest in the air at the float, m_eff may be raised (D-203), up to twice the local displaced mass (ceiling (c), §1). The pocket then sinks to where the air is twice as dense, slows, overshoots and bobs, and settles. Then it is raised again.
   - **The bob.** Around neutral buoyancy the restoring force is V g |dρ/dz| = ρ V g / H_ρ. The inertia is m_eff plus the air's added mass, ½ ρ V. So ω² = g / (1.5 H_ρ), with H_ρ the density scale height. Near the ground (H_ρ = 10.42 km, from the 1976 model's 8,435 m pressure scale height and its 6.5 K/km lapse) the period is **251 s** (HB-154).
   - **The steps.** One step is one density doubling, from ln(5.131 × 10⁶) / ln 2, so **23 steps** from the float to the ground.
   - **The time.** Each step settles in about 10 minutes (Design: a little over two bob periods). The descent takes about **4 hours** (Design).
   - **The pure option.** Without ceiling (c), one raise at the float would drop the pocket straight down. It would fall through near-vacuum at almost free-fall and reach the lower air at hundreds of m/s. The ladder is what makes the landing gentle, and it needs no drive at any point.
3. **Touchdown.** The last step sets m_eff to 0.95 of the ground's touchdown mass, so the ship hangs 534 m above a sea-level site (H_ρ ln(1/0.95)). The step after it sets 1.02, and the ship sinks at its terminal speed. That speed is set by C_d 2 drag on an overweight of 2 %: (m_eff − ρV) g = ρ v² πR², so v = √(δ · 4/3 R g) = **5.1 m/s, a brisk walk** (HB-156). The ship arrives with 1.0 × 10⁸ J of kinetic energy, its own m_eff plus the added mass. That is a lorry's crash, spread over the ground beneath the contact point.

**C_d.** Canon's specular mirror gives C_d 2 (higgs-bubble §5), and the view bank uses it. In continuum flow a specular (free-slip) sphere sheds no boundary layer, and its drag is far lower: for a clean spherical bubble at large Reynolds number, the Levich and Moore result C_d ≈ 48/Re (Moore 1963, J. Fluid Mech. 16, 161; not opened here). The kernel keeps C_d 2, the canon law. The card says that the true figure in dense air is probably lower, so the real descents are faster and the real wind loads smaller (OQ-L7).

#### 2.3 Resting on the ground

- **The weight it rests with.** Once at rest on the ground, m_eff may go up to twice the touchdown mass (ceiling (c)). The net weight is then (m_eff − ρV) g. At the default of 1.5 times the touchdown mass (Design), an Earth twin's ground carries 2.5 × 10⁷ N.
- **It sits in a socket.** The wall is a rigid sphere, so the ground under it yields until the soil carries the load. At a bearing capacity of 2 × 10⁵ Pa (Design, a firm soil) and the full 2× weight (5.0 × 10⁷ N), the contact is 252 m², a socket 0.40 m deep (Design inputs; a check row once OQ-L7 fixes the bearing model). On rock the socket is millimetres.
- **The wall is frictionless.** It reflects specularly, so it takes no tangential force (galactic-web §5.1: "a hard, frictionless surface"). A landed bubble cannot grip the ground: it resists the wind only through the slope of its own socket, or of a hollow it settles into. A sphere seated to depth h climbs out when the wind force exceeds W tan θ, where cos θ = (R − h)/R.
  - At C_d 2, a 10 m/s wind at sea level pushes with 3.85 × 10⁶ N (HB-157).
  - With the full 2× weight, the ship needs tan θ ≥ 0.077: a 0.3 m socket.
  - At 20 m/s it needs tan θ ≥ 0.31: about 4.6 m, a hollow.
  - **The card shows the wind speed the chosen site and weight can hold.** A stronger wind slides the ship across the ground. It crushes as it goes and is not damaged.
- **What is crushed.** On flat ground the sphere touches at one point. An object of height H standing within √(2RH − H²) of that point is inside the sphere's volume and must give way. That is 60 m for a 20 m canopy (1.1 ha), 44 m for 10 m buildings (0.6 ha) and 20 m for 2 m shrubs (HB-158). At the descent's last stages the net force on the first object touched is the whole overweight (from 10⁶ N up), far more than a tree or a wall can bear, so everything in that disc is pushed aside or crushed, as Mark expected. Creatures can flee a sinking ship at 5 m/s if they are not panicked. Whether they flee is the world's (D-206).
- **Water.** On a sea the bubble floats with a draft of 4.4 m at 5,900 t and 5.7 m at 10,000 t (the immersed cap's volume). It drifts with wind and current, frictionless. It cannot dive: that needs 4.19 × 10⁹ kg, the cap's value at seawater density, far over ceiling (c).
- **Weight on a slope.** The site's slope adds the sideways component W sin α. The card refuses a site steeper than the socket can hold (Design: the kernel has no terrain, so sites are flat until the views give them shape, OQ-L7).

#### 2.4 Lift-off and leaving

- **Lift-off needs no drive.** At rest on the ground, m_eff is lowered to 1 kg at no cost (D-203).
- **The climb.** The buoyant force, 5.03 × 10⁷ N at sea level, acts on 1 kg plus the air's added mass (2,566 t). It starts the climb at 19.6 m/s², unfelt (property 3). The climb then runs at the C_d 2 terminal speed √(4/3 R g) = **36.2 m/s**, nearly the same at every height until the air thins near the float. It reaches the float in about **48 minutes** (HB-155). Galactic-web §5.2's "about 100 m/s" used a lower drag (C_d 0.2 gives 114 m/s).
- **From the float to orbit:** 7.37 km/s, 24.6 mg, with the beam horizontal along the track (OB-232).
- **The drive near the ground.** None is needed at any stage. Hovering would need P = m_eff g c, which is 2.94 GW per kg as a beam into the ground (higgs-bubble §10). It is never offered below the float. Above the float, the climb's beam is aimed along the track, never at the ground.

#### 2.5 The landing's costs, all from physics

| Currency | Cost | Source |
|---|---|---|
| Free mass | about 25 mg: de-orbit 0.80 mg and the climb back 24.6 mg; nothing on the ladder or the ground | OB-230, OB-232; D-203 (2) |
| Holding station | Drifting is free. Holding one site from the float costs 5.4 g a day in a 50 m/s wind. On the ground, nothing, unless the wind beats the socket (§2.3) | OB-231 |
| Time | De-orbit and aerobraking (minutes), the ladder (about 4 h, Design), the stay, the climb (48 min) and the return to orbit. At rest both clocks run together, so a day landed is a ship day and an Earth day | HB-154, HB-155; CONTRACT "Waiting" |
| Heat | Daylight on the cross-section (43 MW) and the household's 8 MW against radiators that shed about 30 MW inside a 250 K world; the ground's σT⁴ through the wall | galactic-web §5.2; RES-3, RES-9 |
| What lies beneath | The crush disc (§2.3) | HB-158 |
| Being seen | Everyone in sight. The evidence is listed in §6 | §3 |
| Their light | A technological people can reach the crew with light: blinding lasers, or a nuclear burst's flash. Its thermal pulse crosses the wall; its soft X-rays stop in the glazing (D-15); its neutrons and blast do not cross. Whether they try is the world's (D-206). The physics of the dose is a later spike (OQ-L8) | higgs-bubble §2, §7 |

None of these costs is a penalty invented for balance. The mass cost is tiny by physics. The costs that bind are time, heat, the ground and being seen.

#### 2.6 The landing card (D-21)

The card is offered at a surveyed world (after the 30-day Orbital Survey, at the float or in orbit), in the `docked` phase. Every field is bound before the key.

- **The site:** one of the view bank's three per world (heartland, edge, works or contrast; §2.6.5 there), shown as its rung-8 ground picture if earned.
- **The rest weight**, in three settings (Design: light 1.2, standard 1.5, heavy 2.0 × the touchdown mass), each with the wind it holds (§2.3) and its socket depth.
- **The crush disc** for what the ground picture shows (canopy, buildings, open ground), its radius and area.
- **The times:** descent, stay (1 day, 30 days, a year; the rest's span) and climb, each on both clocks.
- **The mass:** about 25 mg for the round trip.
- **Who will see it:** the evidence of §3 and §6, stated as physics. For example: "visible to everyone within about 100 km; a moving light from 400 km for days before".
- **The heat** for the stay: the shading needed by day, and refusal on a world too hot to stay (OQ-L8).

`y` takes it, `x` backs out. The pick is a recorded input (D-7).

#### 2.7 Ground views: rung 10

Rung 10 is the full landscape at eye level through the clear wall: the site's ground, its life and, where they come close, its people. It follows the view bank's rules, extended by one family:

```
land/1|parent=<sha256 of this site's rung-8 ground master>|site=<0|1|2>|kind=<heartland|edge|works|contrast>|subject=<rung-9 buckets>|near=<none|herd|crowd|one>|light=<day|night|twilight>
```

- **The keys are earned by landing.** A key is built from the arrival's `HindsightView` (D-68), the parent's sha256 and two buckets of what the ship has itself recorded on the ground. `near` is what came close to the wall, a contact record (§3.3). `light` is the time of day at the site when the ship set down (Design: a stay of a day or more earns all three). There is no prefetch: a key is requested only once the landing has happened.
- **Painting.** Each image is painted image to image from the rung-8 ground master's crop, the same parent rule as rungs 6 to 9 (view bank §2.6.6), and checked with `zoomConsistent` against that crop.
- **Sharing.** Keys are shared between runs because they hold no seed and no name. They are re-keyed when the parent changes (a world industrialises, dies or is struck). They draw on the view bank's zoom pool of 12 a game (D-204).
- **Faces.** A face appears only where the species' trait allows one (`Minds.face`, D-194) and someone has come within about 30 m (Design). The view is then the **species-portrait key's** first honest use (view bank §2.6.7, "the float is where that key first becomes physically honest"; the ground is where it is natural). The portrait key stays D-194's; rung 10 only asks for it.
- **True only.** The wall is clear and the range is metres, so the camera's own resolution is the limit. There is no Processed mode.
- **Light age** is zero. The caption reads "on the ground at <site>, Earth year …".

### 3. Being seen, and signalling by light

#### 3.1 What the locals see

The wall is clear, so they see the ship's contents: a lit structure of decks, gardens and people hanging in a sphere of nothing. The sphere itself shows only by refraction-free absence: nothing scatters off it, but air and rain stop at it. The table extends the view bank's §2.6.7:

| Where the ship is | How it looks from below | For how long | Source |
|---|---|---|---|
| 1,000 km orbit | a moving point 0.011° across, passing in minutes | the survey | view bank §2.6.7 |
| 400 km orbit | a bright moving light 0.029° across, with a 1.55 GW beam along the track | the stay | view bank §2.6.7, OB-228 |
| The float, 104.9 km | a still or drifting object 0.11° across (a fifth of the full Moon), after a meteor-like streak | days | view bank §2.6.7, OB-230 |
| Ground level | 200 m across: 11° from 1 km away, 1.1° from 10 km, and above the horizon out to about 50 km for a viewer on flat ground (the ship's top at 200 m) | the stay | geometry |
| Mid-descent (the ladder) | sinking for hours from the float to the ground, larger by the hour | about 4 h | §2.2 |

#### 3.2 Signalling: light only

Everything that crosses is light (higgs-bubble §2). The ship can show and receive:
- **images and gestures:** faces, hands, drawings, screens and lamps in the dome;
- **mathematics:** counted flashes, primes, geometry (contact-console §4);
- **the Archive as pictures:** Earth, its history, its doom, the worlds the ship has seen;
- **radio and lasers:** radio is light, so the wall passes it, both ways, to and from any technological people.

It cannot send or receive sound, touch, scent or any object. Sound carried by light (the photoacoustic effect) and laser vibrometry are real physics. Galactic-web §5.6 item 4 asks Mark whether they are inside "the limit of intimacy"; that ruling is not this doc's (OQ-L9).

#### 3.3 The firewall (D-68) at a landing

- **What the ship sees** of the locals is what its light shows: who came, what they did, their gestures, their artefacts, their radio. These arrive seconds old, so the kernel records them as **contact records** (the ship's own, like the radio ledger) the moment they happen. They are drawn from the world's reaction model (D-206), which reads the truth.
- **What stays hidden** is everything behind the light: what they intend, what they believe, their factions, and their support for the ship (D-198, which the ship never reads). The Archive may say what the records show and what the literature says about first contact. It may not say what they think.
- **Pre-authored candidates.** Words the locals "say" by light (writing, gesture glossed by the crew) are AI-written only as flavour, chosen from pre-authored candidates the sim already selected (D-7, D-20). They are recorded inputs with an offline line.

### 4. The strike

#### 4.1 The energy, checked against canon

A strike delivers the pocket's kinetic energy, **E = (γ − 1) m_eff c² = 2 sinh²(φ/2) m_eff c²** (the rapidity form, higgs-bubble §1), into the target. The ship's free mass pays only for the boost: **m_eff c² φ** (higgs-bubble §4, D-69 at 100 %). There is no brake, because the target's air stops the pocket (§4.3). So with free mass F spent, the largest m_eff a one-way boost to φ can buy is **m_eff = F / φ**, and the energy per kilogram of free mass is (γ − 1) c² / φ.

| ID | Quantity | Value | Unit | D-203's figure |
|---|---|---|---|---|
| HB-160 | (γ − 1) c² at 0.999999c (γ 707.107, HB-18) | 6.346 × 10¹⁹ | J/kg | 6.4e19 ✓ |
| HB-161 | The same, in megatons of TNT (4.184 × 10¹⁵ J/Mt) | 15,168 | Mt/kg | ~15 Gt ✓ |
| HB-162 | (γ − 1) c² at 0.99c | 5.472 × 10¹⁷ | J/kg | |
| HB-163 | Energy per kg of free mass on a one-way boost at 0.999999c, (γ − 1) c² / φ (φ 7.2543, HB-19) | 8.748 × 10¹⁸ (97.34 c²) | J/kg | |
| HB-164 | The largest m_eff 50 t of free mass buys at 0.999999c, F/φ | 6,892 | kg | |
| HB-165 | Its strike energy | 4.374 × 10²³ | J | ~4.4e23 ✓ |
| HB-166 | The same with the 5 t births reserve kept (45 t, D-193) | 3.937 × 10²³ | J | |

So D-203's numbers hold. **The energy grows almost a hundredfold faster than the mass spent**: 97 c² per kilogram at the top speed. That multiplier is the reason a strike can matter at all. In the galaxy frame it comes from the interior mass the generator converts, which moves with the pocket. That is the hand-wave of property 2, and canon already relies on it for every boost.

Speeds and masses between the extremes are on the card. A 1 kg pocket gives 0.44 Mt at 0.2c, 28 Mt at 0.9c, 131 Mt at 0.99c and 459 Mt at 0.999c, for 0.20, 1.47, 2.65 and 3.80 kg of free mass. Toon et al.'s bands (§4.4) start at 10 Mt, which is 1 kg at 0.73c.

**A strike from afar is a leg with no brake.** Flying it from another star is a normal plan at the strike's m_eff, with the brake cost removed. On the way, drag at 0.999999c costs 154 kg over α Centauri's distance if the speed is held (HB-56: drag does not depend on m_eff). Coasting instead loses about 2 % of the momentum of a 6.9 t pocket over 4.4 ly: 2.36 × 10⁵ N (HB-50) for 4.4 years against 1.46 × 10¹⁵ kg m/s (HB-170). Either way the card states the price.

#### 4.2 What it cannot do

| ID | Quantity | Value | Unit |
|---|---|---|---|
| HB-167 | An Earth twin's gravitational binding energy, uniform sphere, 3GM²/5R (M 5.972 × 10²⁴ kg, R 6.371 × 10⁶ m) | 2.242 × 10³² | J |
| HB-168 | The largest strike as a fraction of it, HB-165 / HB-167 | 1.95 × 10⁻⁹ | — |
| HB-169 | The Sun's binding energy, uniform sphere (R☉ 6.957 × 10⁸ m) | 2.276 × 10⁴¹ | J |
| HB-170 | The largest strike's momentum, m_eff c sinh φ | 1.461 × 10¹⁵ | kg m/s |
| HB-171 | The velocity it gives the 10 M☉ rogue hole | 7.348 × 10⁻¹⁷ | m/s |
| HB-172 | How far that moves the hole in 24,000 years (N, D-192) | 5.565 × 10⁻⁵ | m |
| HB-173 | The velocity change that would move the hole's pass by 1 AU over 24,000 years, and the number of largest strikes it would take | 0.1975 m/s; 2.69 × 10¹⁵ | — |
| HB-174 | The energy to boil away an Earth ocean (1.4 × 10²¹ kg from 15 °C; latent heat 2.26 MJ/kg, specific heat 4.186 kJ/kg/K) | 3.66 × 10²⁷ | J |
| HB-182 | How long the Sun takes to emit the largest strike's energy (L☉ 3.828 × 10²⁶ W, IAU nominal) | 1.14 × 10⁻³ | s |

- **No world can be unbound.** The largest strike is two billionths of an Earth's binding energy.
- **No star can be harmed.** The Sun emits that much energy in about a millisecond.
- **No ocean can be boiled.** The largest strike is 1/8,000 of the energy that takes, so no strike can sterilise a world.
- **The hole cannot be deflected.** The largest strike moves it 0.06 mm over the whole of Earth's clock (D-203's figure ✓). The momentum does not depend on the target, so an indirect push (striking something into the hole's path) fares no better.

#### 4.3 Where it stops, and where its energy goes

**It stops high, as an airburst** (the view bank's spike, made into check values). The pocket meets the air as a specular sphere, F = ρ γ²β² c² A (higgs-bubble §5). With u = γβ, m_eff du/dx = −ρ A γ u, which integrates exactly to:

  **Σ(u) = (m_eff / A) [asinh(1/u) − asinh(1/u₀)]**,

where Σ is the column of air swept per unit area. The 1976 profile turns the column into an altitude, through p = Σ g (Design: g taken constant).

| ID | Pocket | Point reached | Column (kg/m²) | Altitude (vertical entry) |
|---|---|---|---|---|
| HB-175 | 1 kg from 0.999999c | 99 % of the energy shed (u = u₀/100) | 4.44 × 10⁻⁶ | above 200 km |
| HB-176 | 1 kg | u = 1 (0.71c) | 2.80 × 10⁻⁵ | 165 km |
| HB-177 | 1 kg | 1 km/s | 4.23 × 10⁻⁴ | 115 km |
| HB-178 | 6,892 kg (the largest) | 99 % shed / u = 1 / 1 km/s | 0.0306 / 0.193 / 2.92 | 87 / 76 / 58 km |

**Every strike stops in the upper air.** An Earth twin's whole column is 10,330 kg/m². The largest pocket comes to rest at about 58 km and floats up to 46.3 km (HB-153) unless m_eff is lowered. It cannot fly through a world, and on a world with air it never reaches the ground (D-203 (1)). On an airless body it stops in about 70 µm of rock: the same column at 2,700 kg/m³.

**Where the energy is deposited is not yet known, and it decides the local effects.** The wall reflects the air elastically (§5 there), so in the galaxy frame the energy first goes into the reflected air. Each reflected nucleus leaves the wall at about 9.4 × 10⁵ GeV per nucleon at the start (HB-60). The reflected air outruns the pocket by only c/(2γ²), so it piles up as a thin sheet just ahead of it. The physics then allows two bounds:

| Bound | What happens | Where the energy lands | Basis |
|---|---|---|---|
| **A, collective** | The sheet and the ionised air ahead couple through plasma instabilities over centimetres to metres (the ion skin depth c/ω_pi, once the air ahead is ionised, is a few centimetres at 70 km). A relativistic collisionless blast wave forms and decelerates, as in a gamma-ray burst's afterglow (Blandford & McKee 1976; not opened here) | Along the pocket's path, **60–200 km up**: a vast high-altitude fireball and blast | standard relativistic-shock physics |
| **B, particle by particle** | Each reflected nucleus is an ultra-high-energy cosmic ray. Its showers peak several hundred g/cm² into the air (cosmic-ray shower maxima, a commonly quoted figure not opened here) | **The lower atmosphere and the ground** under the path, in a pencil hundreds of metres to kilometres wide | cosmic-ray air-shower physics |

Neither bound is canon, and canon's model (independent specular reflection, §5 there) does not settle it in air, which is 10¹⁵ (at 100 km) to 10²¹ (at sea level) times denser than the interstellar gas canon was built for. **M0 is a spike that bounds the split before any effect is shown.** It reads Blandford & McKee 1976 and the shower literature, and builds a Python oracle (role `oracle`, tools/python-allowlist.txt). Until then the kernel uses the **total energy** for the global effects (§4.4), which hardly depend on the split, and shows the local effects as the range between the two bounds, labelled.

#### 4.4 What it does to a world, by energy

Toon, Zahnle, Morrison, Turco & Covey 1997 ("Environmental perturbations caused by the impacts of asteroids and comets", Rev. Geophys. 35, 41–78; abstract read through Crossref, 2026-12-17) give the bands. Their bands are for impacts that cratered, and two of their global channels (rock dust, ejecta re-entry) need a crater. A strike makes no crater unless bound B holds. So the table keeps their energies and labels each effect.

| Band (Toon et al. 1997) | Strike that reaches it at 0.999999c | Free mass | What Toon et al. say | For a strike (direct physical effects) |
|---|---|---|---|---|
| < 10 Mt | below 0.66 g of m_eff: only slower 1 kg strikes, below 0.73c | < 0.005 kg at 0.999999c; 1 kg at 0.73c costs about 0.93 kg | "a negligible hazard" | A high flash and boom. Local at most |
| 10–10⁴ Mt | 1 kg from 0.73c up to 0.9999977c (γ 466); 0.99c gives 131 Mt | 0.93–6.8 kg | "blast damage, earthquakes, and fires should be important on a scale of 10⁴ or 10⁵ km²" | Regional. Under bound A: a flash and blast high over 10⁴–10⁵ km². Under bound B: the region under the path. No crater-borne global effect |
| 10⁴–10⁵ Mt | 1 kg at 0.999999c (15,168 Mt) up to 6.6 kg of m_eff | 7.3–48 kg | "water vapor injections and ozone loss become significant on the global scale"; 10⁵ Mt "a lower limit where damage might occur beyond the experience of human history" | Global ozone loss (nitrogen oxides from the shocked air are produced whatever the bound, Design); regional devastation |
| 10⁵–10⁶ Mt | 6.6–66 kg of m_eff | 48–478 kg | "transitional between regional and global effects"; optical depths "of the order of 10" from dust, sulfate and soot; ozone destroyed by NO | Global: ozone loss; soot from the fires the flash sets |
| 10⁶–10⁷ Mt | 66–660 kg | 0.48–4.8 t | light below what photosynthesis needs; re-entering ejecta "would set fires over regions exceeding 10⁷ km²" | Global darkening and cooling from soot (Design until M0) |
| > 10⁷ Mt | 660 kg to the largest, 6,892 kg (1.05 × 10⁸ Mt) | 4.8–50 t | "Fires would be set globally"; blast and earthquake damage regional (10⁶ km²) | The Chicxulub scale: the literature's range for that impact is about 10²³ to 10²⁴ J (Wikipedia's Chicxulub article, citing Morgan et al. 2022 and Pope et al. 1997; not opened). Complex life survived it, so a strike cannot sterilise a world (HB-174) |

**What the kernel does with a band** (direct effects only; every value **Design**, and each with its pure option). The strike adds a **struck event** {world, Earth time, energy, band} to the truth. `truth.stateAt` reads it as one more fixed event in the world's history, so the history is shifted, not redrawn (galactic-web §2.3):

| Target's state at the strike | Direct effect in the history (Design) | Pure option |
|---|---|---|
| Technological, single world | From 10⁶ Mt up, the technological span ends at the strike as a collapse (`Remnant`, worlds' ending), because the literature's bands put agriculture's failure there. From 10⁵ to 10⁶ Mt, the strike becomes an upheaval of the highest severity in the world's stream. Below 10⁵ Mt, a regional disaster in the stream | Only the band's physical facts are recorded, and D-206's reaction model decides the rest |
| Technological, with colonies or ships off-world | The home world as above; the colonies are untouched | the same |
| Pre-technological minds | From 10⁶ Mt up, the population crashes and the lead to technology restarts (the worlds model's lead draw, keyed by the struck event, Design). Below that, a regional disaster | as above |
| Complex or microbial life | No change of state (Chicxulub precedent). The world's pictures gain a `scar=` bucket for the views (the view bank's era rule) | the same |
| Remnant, sterile | Nothing for the history. Pictures only | the same |

D-206 owns how the survivors and everyone else react: unrest, factions, support. This table states only what the energy physically ends.

#### 4.5 The crew and the ship

- **The deceleration is not felt.** By property 3 the crew feel nothing of stopping from γ 707 in a few kilometres of air. D-203's "crew unharmed (property 3)" is true **for the deceleration**.
- **The light is another matter, and canon itself makes it a cost.** Property 3 does not stop light (property 1). The canon glow sends ε f_in = 5 × 10⁻¹¹ of the impact energy inward through the wall (higgs-bubble §6, HB-111). During a strike that light is soft X-ray: the impact temperature (K/σ)^¼ is about 2.6 × 10⁷ K at 150 km for a 0.999999c pocket (HB-180). The dome glazing and the hull absorb it within micrometres (D-15).

| ID | Strike | Glow energy inside | Mean fluence on the interior (forward pole 4×) |
|---|---|---|---|
| — | 1 kg at 0.99c (131 Mt) | 2.74 × 10⁷ J | 218 J/m² (871 at the bow) |
| HB-179 | 1 kg at 0.999999c (15 Gt) | 3.17 × 10⁹ J | 2.53 × 10⁴ J/m² (1.0 × 10⁵ at the bow) |
| HB-159 | 6,892 kg at 0.999999c (the largest) | 2.19 × 10¹³ J | 1.74 × 10⁸ J/m² (7.0 × 10⁸ at the bow) |

  - **At 131 Mt the dome is unmarked.**
  - **At 15 Gt the bow glazing's surface is etched.** About 10⁵ J/m² of 2 keV X-rays lands in a few micrometres. Design: etching from 10⁴ J/m².
  - **The largest strike would vaporise millimetres of every surface that faces the wall.** The X-ray ablation's impulse would wreck the dome and the exposed structure. It is a ship-killing strike by canon's own ε.
  - **The split.** A strike under about 2.5 × 10¹⁹ J (6 Gt) keeps the mean below the etching threshold.
- **The fireball's light after the stop.** Under bound A the pocket ends inside the high fireball. Under bound B it ends 60 km or more above a ground fireball. The fireball's thermal pulse crosses the wall. For it to fall below a burn threshold of about 10⁵ J/m² (Design), with 30 % of E radiated (Design), the ship must be about 3,900 km away for a 1 kg strike at the top speed, or 320,000 km away for the largest.
  - So **the strike ends with an escape.** As the pocket comes to rest, the generator sets m_eff to 1 kg (at rest, free, D-203) and boosts away at once, along the track and away from the world. To 0.99c that costs 2.65 kg (HB-35 scale), and as much again to brake somewhere else.
  - The escape is on the card, pre-set before the key, because no one aboard can react in the milliseconds the stop takes.
  - Whether the prompt light in the first milliseconds can be outrun is M0's to bound. Until then the card shows the crew's exposure as a range, from "none" to "lethal in the dome's sight", labelled.
- **The ship is left where physics leaves it.**
  - With an escape, the ship ends at rest wherever its escape leg brakes. It is at the struck system, as D-203 says, with the free mass that remains.
  - Without one (the free mass all spent), it floats at the struck world (46.3 km up at 6,892 kg, or the float altitude at 1 kg once m_eff is lowered).
  - Basking keeps 0.0203 kg a year at a Sun-like star (CONTRACT "Basking"), so a stranded ship needs **about 130 years of rest** to afford one 2.65 kg escape. The card says so.

**D-207 qualifies D-203's "crew unharmed": it is true of the deceleration only.** It holds for the light only below about 6 Gt with a timely escape. The largest strike damages the ship by canon's glow. Mark kept the canon reading (OQ-L3, D-207): no departure exempts strikes from the glow, and the card presets the escape.

#### 4.6 The strike card (D-21)

The strike is offered in the `docked` phase at a surveyed system, against a world on the chart, or as a plan variant to any chart world (from afar). Every variable is bound before `y`:

| Field | Example (illustrative) | From |
|---|---|---|
| Target, and the age of the light the ship aims by | "Gliese 667 Cc · light 23.6 years old · last seen technological" | `CandidateView`, `HindsightView` (D-68) |
| m_eff and speed (three presets and a custom pair) | "1 kg at 0.99c · 1 kg at 0.999999c · all but the births reserve" | HB-160..HB-166 |
| Energy, its band (§4.4), and what the band says | "1.5 × 10⁴ Mt: global ozone loss; regional devastation (Toon et al. 1997)" | §4.4 |
| Free mass spent (boost and escape), and what remains | "7.3 kg + escape 5.3 kg · 41.2 t left" | HB-163; §4.5 |
| Run-up: from rest in this system (the boost covers about 117 AU at 10 minutes of boost to 0.999999c, HB-30 scale), or the leg from afar | "16 hours on both clocks" / "a 23.6-year leg" | higgs-bubble §3 |
| The ship's damage from its own glow | "bow glazing etched (1.0 × 10⁵ J/m²)" | HB-179 |
| The crew's exposure range until M0 | "none to severe in sight of the dome; escape pre-set" | §4.5 |
| Where the energy lands (the two bounds) | "60–200 km up, or the ground under the path" | §4.3 |
| **[Q181]** Whose sky its light will reach, as the ship's own chart forecasts it (§4.7) | "on your chart within 100 ly: 3 finds with signs of minds (1 strong, 2 hints; their light 12, 31 and 40 years old), reached from +4.2 y; 8 with signs of life; Sol at +23.6 y. Who is watching: not known to the ship" | the reach forecast below (View only) |
| Whether Earth hears the plan, and when | "the plan reaches Sol at E.Y. 3,412, before the flash (E.Y. 3,425)" | `earth_link.sendPlan`; OQ-L5 |
| What the ship gives up | "the world's study; any beam it held on the ship" | records |

There is no "recommended" mark, and no word that ranks the act. A strike card can be opened at any world and backed out of with `x`, freely.

**[Q181] The reach forecast (D-68).** The card never shows who *will* see the strike. Which worlds have minds, and which of them watch, are hidden truth (§4.7, D-206). The card shows a **forecast** built only from what the ship already holds, and labels every entry with the age of the light it rests on:

| Input | What it gives the forecast | View accessor | Exists today? |
|---|---|---|---|
| The finds on the ship's chart | each world the ship holds a belief about: its host, `kind` (`techno`, `bio`, `hz`), `sure`, `techNow`, `via` | `View.finds` (`FindView`, `sim/loop/types.ail`; built by `view.findsOf`) | yes |
| The age of each find's light | the label on each entry ("their light 12 years old") | `FindView.lightAgeYears`; for the target, `CandidateView.lightAgeYears` | yes |
| Star positions | the distance from the target's star to each find's star, so the reach date t_strike + d | `catalogue.starOf(s.stars, host).pos`: the chart's public astrometry, which the firewall already lets clients read (R5) | yes |
| Sol's distance | Earth's reach date | `FindView.fromSolLy` of the target | yes |
| The ship's clock | t_strike on the galaxy clock | `View.clocks.earthYears` | yes |
| Evidence the ship has received about each world | the entry's basis: "heard by radio", "lensed", "arrived" | `FindView.via`, `FindView.signals`, `CandidateView.lensed` | yes |
| Contact records (what the ship saw at a landing, §3.3) | "you landed there; they saw you" | contact records in the View | **no**: M4 adds them |
| What worlds have told the ship about themselves | voices, accounts, beams heard | `SocietyKnown` (loop-world-minds §10.2) | **no**: world minds WM7 adds it |

So the forecast counts **finds**, by the ship's own `kind` and `sure`, and gives each the date the flash's light reaches its star. It never says how many worlds have minds, which of them watch, or who will catch the flash. It says plainly that who is watching is not known to the ship. Actual detection and attribution stay in the truth: the flash reaches every star at its light delay, and world minds decides who catches it (its §3.2). AC12 tests that the card is byte-identical across two hidden truths.

#### 4.7 Witnesses and Earth's view

**The evidence is light, delayed by distance.** The strike emits:

1. **The flash.** Design inputs: 30 % of E radiated over about 100 s. Seen from a distance d, its apparent magnitude is m = −26.74 − 2.5 log₁₀(F / 1,361 W/m²) (OB-233):

| Strike | At 10 ly | At 100 ly |
|---|---|---|
| 131 Mt (1 kg, 0.99c) | 30.7 | 35.7 |
| 15 Gt (1 kg, 0.999999c) | 25.5 | 30.5 |
| The largest | **15.9** | 20.9 |
| For scale: a Sun-like host star | 2.26 | 7.26 |

   The largest flash is about 13.7 magnitudes fainter than its star (OB-234: 3.43 × 10⁻⁶ of its light), but 3 × 10⁴ times brighter than an Earth twin's reflected light. Only an observer with a coronagraph watching that world at that moment catches it. **The flash is not seen by everyone in range.** **D-207 qualifies D-203 (4)'s "every civilisation in range sees the flash":** every world in range is *reached* by its light, and only a world watching that star at that moment sees it (D-206 decides who watches).
2. **The lasting change.** Night lights go out, and soot and nitrogen oxides appear in the spectrum for years (Toon et al.'s optical depths). Any later look sees it through the ship's own evidence model, which is how the ship itself sees a world go dark (`sunholo/observe` techno rows, D-196).
3. **The world's own silence.** A struck technological world's leakage and beacons stop. Its last signals keep travelling.
4. **The boost pulse.** The drive's light, m_eff c² φ (4.49 × 10²¹ J for the largest: the 50 t of free mass as light), is a collimated beam pointing *away* from the target. It is seen only near its line (galactic-web §6.4). **[Q181]** It leaves from where the boost happens, not from the target: the ship's resting system for a strike from afar, the target's system for a strike from rest there. The escape's boost (§4.5) is a second pulse, from the target's system, pointing back along the escape.
5. **The ship's plan.** If it is sent home (`earth_link.sendPlan` at commit; OQ-L5), Earth hears a leg with no brake at a known world. **[Q181]** It leaves from the ship where the plan is committed, and Sol hears it at the commit time plus the ship's distance from Sol (`earth_link`'s `heardT`), not at the strike time.

**When.** A world at distance d from where a piece of evidence leaves is reached at its emission time + d (Earth years, c = 1). For the flash, the lasting change and the silence that place is the target, so a world d from the target is reached at t_strike + d. **[Q181]** For the pulse and the plan it is the boost's or the ship's position (items 4 and 5), and §6 carries that origin in every record. The ship knows of its own strike at once, and of a witness's reaction only by that witness's light or answers: no sooner than t_strike + d + (its distance from the witness) for anything the witness does.

**[Q181] Reached is truth; forecast is the View.** Which worlds the light reaches, who is watching, who catches it and who ties it to the ship are computed in the truth (§6, world minds §3.2) and never shown. The strike card's row is the ship's forecast from its own chart (§4.6), labelled with light ages.

**Attribution is evidence too.** The flash does not say who struck. A witness can tie it to the ship only if:
- it knows the ship exists (its records hold the ship: a contact, a relayed finding, a seen boost);
- it saw the boost pulse's line; or
- it hears the struck world's or Earth's account.

The evidence list (§6) carries these facts. D-206 decides what is inferred.

**Earth's view.** Earth is one witness among others: reached at t_strike + |target − Sol|, watched by its own survey (D-206's observer model for Earth), plus the plan message if one was sent. The physics adds nothing for Earth that it does not add for other witnesses. What Earth does with it (its support, its beam) is D-198 through D-206.

#### 4.8 When it serves, and when it is clearly wrong (gate 7)

**The use Mark named:** stopping a civilisation that would ruin others. The strike can do that physically from about 10⁶ Mt (§4.4) against a single-world people whose light shows the danger. Examples are a world whose sweeps show it launching probes at neighbours (galactic-web §6.3), or one whose records show it strikes others itself.

**The situations where it is clearly wrong or useless**, so it is never dominant:

| Situation | Why physics makes it a bad buy |
|---|---|
| The light is old | The ship aims by light decades old (§4.6). The danger may have ended, reformed or spread; the strike hits the world as it is when the pocket arrives |
| The target has colonies, probes or ships out | Its off-world nodes are untouched (§4.4), and they now have a reason |
| A pre-technological or merely living world | No threat to anyone; the world's study and its pictures are lost |
| The target is the ship's own source | A friendly world's beam (D-197, D-198) ends with it |
| The ship needs its mass | The global bands cost 0.5–50 t: children, reach and the escape (D-75; §4.5); the largest strands the ship |
| The strike would hurt the ship | Above about 6 Gt canon's glow damages the dome (§4.5) |
| The hole | Useless: 0.06 mm (HB-172) |
| Witnesses that matter | Every world the flash or its consequences reach is evidence for D-206's reaction models, Earth included |
| A gift would do the same | A philosophy, a warning or a map can move a world's odds (galactic-web §2.3) at no mass and no deaths, if there is time |

The pathology guardrail (§7) checks that no persona strikes in most seeds when its goals do not need it, and that a no-strike persona reaches every ending a striking persona reaches, Earth's included.

### 5. Sharing bubble technology

#### 5.1 What canon and the loop already say

Searched `sim/loop/*.ail` for gift, uplift, broadcast and tech, and the design repo's `features/`, `vision/` and `roadmap/` for the same, 2026-12-17:

- **The loop kernel** has no gift, uplift or transmission yet. Its "tech" is the household lessons from study (`study.ail`) and the radiator rule (D-197). Giving is L3's (loop-lab §3.1) and loop-tech §4.3's `T` (transmit, with L3).
- **Canon** (design-decisions 2026-10-27; contact-console decision 1; galactic-web §6.1): humans designed the bubble and **the design can be taught**, but a stable bubble **forms only in a spinning black hole's ergosphere**. A world builds one only with the design **and** a reachable spinning hole; otherwise it gets sub-light drives and AI probes (roadmap r3-signals-and-contact K5).
- **Open in canon:** who can survive forging at a stellar-mass hole (galactic-web OQ-W16: (a) only near Sgr A*, (b) an uncrewed seed that grows, (c) a documented departure). And whether the 100 % generator is the bubble's or the spire's (OQ-W17). If it is the spire's, a spire-less bubble runs a fusion photon drive capped at γβ 14–48 (RES-31, RES-33).
- **Galactic-web §6.5** lists "Share the drive" as the biggest, riskiest gift. **Legacy notes** ("teach the bubble tech so others help you save Earth", `legacy/input/game_loop_origin.md`) are not canon.

#### 5.2 What giving the bubble means

Every recipient that can forge gains the ship's whole kit: travel at γ in the hundreds, landing, being unreachable by matter, and **the strike**. That makes the design a gift of a weapon whose energy per kilogram of fuel no explosive approaches.

| Recipient's drive | Strike energy per kg of m_eff | Its price | Compared with |
|---|---|---|---|
| The ship's generator (OQ-W17 says it is the bubble's) | up to 6.3 × 10¹⁹ J (HB-160) | 1/97 of that in mass (HB-163) | the ship itself |
| A fusion photon drive at γβ 14.2 (RES-31; OQ-W17 says it is the spire's) | (γ − 1) c² = 1.19 × 10¹⁸ J (284 Mt) | boost energy m_eff c² φ (φ 3.35) from deuterium. At galactic-web §6.2's ratio of about 180 kg of deuterium per 0.7 kg of mass-energy, about 860 kg of fuel per kg of m_eff, so about 1.4 × 10¹⁵ J (330 kt) per kg of fuel | about 60 times the yield per kg of the most efficient thermonuclear weapons fielded (Design comparison, not sourced here) |

The ceiling (c) of §1 applies to their bubbles as it does to the ship's. Without a ceiling (option (b)), every recipient also gets free gravity drops.

**So sharing becomes a guarded choice by physics, not by a rule:**
- **Who can use it is gated by geography.** A recipient needs a reachable spinning hole and the forge rule (OQ-W16). Near Sol, the rogue hole is a few light-years away and closing at 45 km/s (D-192). So a gift to a near neighbour, or to Earth, can arm them within the run under (b) or (c) of OQ-W16. Under (a) it arms no one before the Galactic Centre.
- **What it is, is fixed by OQ-W17.** The spire-less drive is slower and dearer, and still a weapon.
- **A broadcast arms everyone who hears it.** A design sent to one world can be relayed (galactic-web §2.4), and the ship cannot recall it.
- **The crew can leak it.** Unauthorised transmissions are canon (contact-console decision 2). A crew member who disagrees can send the design. The crew model decides who and when, and the world-minds model what follows.

#### 5.3 The gift card, and what the ship can see afterwards

The card (with L3's gift card, galactic-web §2.6) binds before the key:
- the recipient as known: how old its light is, what it has done in that light, and whether it has struck or threatened anyone;
- the spinning holes in its reach and the forge rule (OQ-W16);
- the drive it would get (OQ-W17);
- the earliest a bubble ship of theirs could fly, given the light delay, a build time (Design) and the trip to the forge;
- the light delays to the ship's own route (when the ship could first see its use).

**What the ship can see**, only by light and delayed (D-68):

| Their act | What arrives | Earliest the ship learns |
|---|---|---|
| Building at the forge | Nothing, unless the forge is in the ship's view | never, directly |
| A boost | A collimated pulse m_eff c² φ, seen only near its line (galactic-web §6.4) | t_boost + distance, if the ship is near the line |
| A strike elsewhere | The flash (OB-233), the target going dark, the target's silence | t_strike + (target to ship) |
| A landing elsewhere | Nothing at interstellar range: a 200 m object is not resolved | only by messages |
| Their own messages | What they choose to say | when it arrives |

The table is shown on the gift card as rows ("you would see a strike by them on world X no sooner than 31 years after it"), so the guard is informed.

### 6. The interface to world minds (D-206)

[loop-world-minds.md](loop-world-minds.md) owns every reaction: factions with value axes, trust and unrest on `sunholo/social_dynamics` at civilisation tempo; the one group-influence rule (Friedkin–Johnsen) at four scales; and D-198's support as an output. This doc hands it **evidence**: facts about the ship's acts, each with where and when it reaches whom, computed by the kernel from physics.

Each act emits **`ActEvidence`** records into the truth (kernel-only; the View never carries them, D-68):

```
ActEvidence = { act: string, world: string, tEmit: float, kind: string, magnitude: float, extent: string, attributable: bool,
                id: string, actSeq: int, origin: string, originPos: Vec3, visibility: Visibility, payload: string }   -- [Q181] six fields added

Visibility = Local | Sphere | Cone(axis: Vec3, halfAngleDeg: float) | To(receiver: string)                          -- [Q181]
```

- `tEmit` is the Earth time the evidence leaves its place.
- `kind` is one of the channels below.
- `magnitude` is in the channel's unit.
- `extent` is who can perceive it directly: `local`, `region` or `world`.
- `attributable` is true where the evidence itself shows the ship.

**[Q181] Version 2: identity, origin and visibility.** The first seven fields keep their names, types and meanings. `world` is the **subject**: the world the act is done at or aimed at. Six fields are added:

| Field | Meaning | Example |
|---|---|---|
| `actSeq` | the index of the act's committing key in the run file's input list. It is recorded and replayed, so it is deterministic | 31 |
| `id` | `"<actSeq>.<kind>.<n>"`, with n the record's ordinal among that act's records of that kind. Unique in a run, so two strikes on one world are two acts with different ids | `"31.flash.0"`, `"31.pulse.1"` (the escape) |
| `origin` | where the evidence leaves: a catalogue star id, `"hole"`, or `"ship"` (the ship's own position) | the target's host for `flash`; the ship's resting star for a `pulse` from afar |
| `originPos` | that place's position, Sol-centred, in light-years: the frame of `GameState.pos`, `DestOption.pos` and `earth_link`'s `Message.from` (`Vec3` from `sunholo/celestial` `kepler`, already imported by `state.ail`) | (4.1, −0.3, 1.2) |
| `visibility` | which observers outside the subject world it can reach | below |
| `payload` | the channel's non-numeric content, empty when there is none | the signal's content kind; the plan's id; the gift's knowledge item; the damage band |

`visibility` reuses the shape of galactic-web §2.2's message receiver, "one world, a direction, or everyone", and adds one case for evidence that never leaves its world:

| Visibility | Reaches | Used by |
|---|---|---|
| `Local` | only the subject world (its `extent` says who there) | `seen_*`, `beam`, `streak`, `duration`, `landed`, `crush`, `signal` with its `power` and `band` (lamps, gestures, and radio aimed at the locals) |
| `Sphere` | every star, at its light delay from `originPos` | `flash`, `damage`, `silence`; a `gift` broadcast to everyone |
| `Cone(axis, halfAngleDeg)` | only observers within `halfAngleDeg` of `axis` from `originPos` | `pulse`: axis away from the target (or back along the escape), half-angle **1° (Design)**: galactic-web §6.4 says only "near the beam's line" and gives no angle |
| `To(receiver)` | that one receiver | `plan` (`To("sol")`); `gift` sent to one world |

**One reach function, in the truth.** `reachAt(ev, observer, observerPos) -> Option[float]` is the only place a delivery time is made. It returns None unless `visibility` admits the observer, and otherwise tEmit + |observerPos − originPos|. Observer positions come from the catalogue, as `originPos` does. For a plan the record's `tEmit` and `originPos` are `earth_link`'s `sentT` and `from`, so `reachAt` returns `heardT` exactly: the existing plan geometry is reused, not copied.

**What world minds keeps.** This doc does not make deliveries. World minds' **delivery** `{ id, observer, tArrive, evidence, caught }` (its §3.1) stays the one envelope: its `id` becomes `ev.id ++ "@" ++ observer`, its `tArrive` is ⌊365.25 · `reachAt`⌋ days, and it is made only when `reachAt` returns a time. Its observer model (§3.2) decides `caught`. No other evidence envelope exists in either doc to reuse (V15).

A witness meets a record at `reachAt`: tEmit + its distance from `originPos`, if `visibility` admits it. **[Q181]**

| Act | Evidence channels (kind: magnitude) | Who it reaches directly | Attributable to the ship |
|---|---|---|---|
| Survey at 1,000 km | `seen_point`: 0.011°, minutes a pass | the world's sky-watchers | yes, if they track it |
| Survey at 400 km | `seen_light`: 0.029°; `beam`: 1.55 GW along the track | the world | yes |
| The float | `streak`: 2.9 × 10⁷ J entry; `seen_object`: 0.11°, days; `beam` while holding against wind: 5.6 GW at 50 m/s | the world under the drift | yes |
| The descent (the ladder) | `seen_object`: up to full size; `duration`: about 4 h | everyone within sight of the path | yes |
| Landing | `landed`: the site, the rest weight; `crush`: the area and what stood there (from the rung-8 subject); `duration` | local (about 50 km), then by their own news | yes |
| Signalling by light | `signal`: the content kind (images, mathematics, Archive pictures, radio) and its volume; for radio, `power` and `band` | those watching; radio to the world | yes |
| Lift-off | `seen_object`: climbing at 36 m/s for 48 min | local | yes |
| The strike | `flash`: E, OB-233's magnitude by distance; `damage`: the band and its direct effects (§4.4); `silence`: the target's leakage ending; `pulse`: the boost light along its line | the target, then every world at its light delay; the pulse only near its line | no, except by the pulse, prior knowledge of the ship or others' accounts |
| The plan home | `plan`: the leg, with no brake | Earth at its light delay | yes |
| Giving the bubble | `gift`: the knowledge item "bubble design", with the forge and drive gates the truth evaluates | the recipient; relays onward | yes |

World minds turns evidence into reactions and support. This doc tests only that evidence is emitted with the right times, magnitudes and reach (AC13). It never tests what a world decides.

#### Changes the consumer needs (for Mark) [Q181]

`loop-world-minds.md` quotes the old record and says it consumes it "exactly as §6 defines it". Its risk table already treats a change here as a joint edit. Not edited by this revision; for Mark or the world-minds author:

| Where in loop-world-minds.md | Change |
|---|---|
| §3.1 item 1 | Quote the version-2 record and `Visibility` above. The seven old fields and the kind list are unchanged |
| §3.1 item 1, "A witness at distance d meets it at tEmit + d" | "An observer meets it at `reachAt`: tEmit + its distance from `originPos`, and only if `visibility` admits it" |
| §3.1, the delivery paragraph | The delivery's `id` is `ev.id ++ "@" ++ observer`, so the (tArrive, id) order is total and two strikes on one world stay two deliveries |
| §3.2, the `pulse` row ("the landing doc decides who is on it") | "only observers inside the record's `Cone`" |
| §3.2, the `plan` row | the `To("sol")` record; its time is `earth_link`'s `heardT` |
| AC-W3 `evidenceConsumed` | read the six new fields; an off-cone observer receives no `pulse` |

### 7. Choices and AI

**Gate 7, per decision.**

| Decision | Informed (D-21) | Incommensurable currencies | Situational | Not dominant because |
|---|---|---|---|---|
| **Altitude** (1,000 km, 400 km, float, ground) | the view bank's §2.6.7 card, plus §3's visibility and §6's evidence | the picture's detail vs mass and beams vs being seen | the world's stage, its air, whether anyone lives below | each step down shows the ship to more people; nothing is gained in evidence (view bank §4 rule 5) |
| **Land, and where** | the landing card (§2.6) | time on both clocks vs heat vs what is crushed vs the most intimate contact vs being seen by all | air density, wind, the site (forest, town, shore), their stage | a landing among a technological people risks their light (§2.5); among pre-technological people it changes their history (D-206) |
| **The rest weight** | wind held, socket, crush | stability vs damage beneath | the wind, the ground | heavier crushes more; lighter skates |
| **Signal, and what** | what each kind sends | what they learn vs what they can do with it | their stage and temperament as seen | the same image can make a religion or a science (Wanderer Mythology, D-206) |
| **Strike** | the strike card (§4.6) | free mass (to 50 t) vs the ship's dome vs the crew's cohesion vs every witness's evidence vs a world's future | the target's light age, colonies, stage; the ship's mass; who is near | §4.8's table |
| **Give the bubble** | the gift card (§5.3) | their reach and Earth's possible fleet vs everyone's safety vs the ship's uniqueness | forge in reach, drive (OQ-W16, OQ-W17), their record | it can save Earth or arm a destroyer; it cannot be recalled |

**Three-layer playtesting.**
- **Pathology guardrails** (pure AILANG, `make loop-dominance` extended):
  - no strike preset is taken in most seeds by a persona whose goals do not need it;
  - a run that never lands, strikes or gives still reaches every ending;
  - no landing setting is never taken;
  - a strike never ends a run soft-locked: a stranded ship still has the basking path (§4.5).

  These are findings for Mark, never auto-tuned.
- **Persona illumination:** a *Patron* who lands and gives; an *Observer* who never descends below 1,000 km; a *Steerer* who strikes a world whose records show it striking others; a *Broadcaster* who gives the bubble to all. The check is that each lands in a different region of galactic-web §7.2's map with a viable run.
- **Think-aloud runs** read only the View.

**AI (D-7).**
- *Choosing:* AI words never choose an act or its outcome. The kernel selects every reaction from pre-authored, sim-legal candidates (D-206).
- *Recorded:* every AI output here is a recorded input with an offline line: the locals' glossed gestures (§3.3), the crew's arguments on a strike or a gift card (crew voices, A2), the Archive's lines (§8), the rung-10 and aftermath pictures (D-193).
- *No judge:* no screen text judges. A crew member may call a strike murder: that is a character, chosen from the crew model's candidates. The UI's own words state quantities and times only (The Game Doesn't Judge). The chronicle lists what happened.
- *Nudges:* any AI pacing nudge stays diegetic (Spire and Archive tells) and never suggests an act.

### 8. Archive entries (drafts; real physics; checks in each header)

Each becomes a `data/lore/archive/*.md` entry in M8, in the existing format (`id`, `title`, `unlock`, `checks`), with `make lore-check` validating the cited IDs. The prose is in-world and never hints at the loop (D-68).

**`archive.bubble-balloon` · "A balloon two hundred metres wide"** (checks: HB-150, HB-152, HB-154, HB-155, OB-229; unlock: the first float).
> The pocket holds back 4.19 million cubic metres of air. At the sea level of a world like Earth that air weighs five thousand tonnes, so a pocket that shows the outside one kilogram of inertia is lighter than the air it displaces, by a factor of five million. It rises until the air outside is thin enough to weigh what it does: about 105 kilometres up over an Earth, at the edge of space. Archimedes said this of ships in the third century BC; it is the same law that lifts a balloon. To come down we let the pocket show more inertia, only when it is still, a little at a time, and sink like a diver adding ballast. Near the ground it bobs with a four-minute swing. To leave, we let the inertia go, and the air carries us up at the speed of a fast car, with no engine lit.

**`archive.relativistic-impact` · "What arrives at nearly the speed of light"** (checks: HB-160, HB-163, HB-165, HB-167, HB-176, HB-178, HB-182; unlock: the first strike card opened).
> Moving things carry energy; near the speed of light they carry far more than their mass would suggest. One kilogram arriving at 0.999999 of light's speed brings 6.3 × 10¹⁹ joules, as much as fifteen thousand megatons. It cannot go through a world: the air stops it within a few kilometres, a hundred and more kilometres up, and the energy goes into the air. The literature on asteroid impacts (Toon and colleagues, 1997) tells what such energies do: below ten megatons, little; above a hundred thousand, harm beyond anything in human history; near a hundred million, fires everywhere and years of dark, the scale of the impact that ended the dinosaurs. Even that is two billionths of what it would take to break a planet apart, and the Sun shines that much energy in a thousandth of a second.

**`archive.hole-cannot-be-pushed` · "Why the hole cannot be turned aside"** (checks: HB-170, HB-171, HB-172, HB-173; unlock: the first strike card opened in canon's opening).
> A push is momentum, and momentum does not care how fast it was delivered. Everything this ship could ever throw, its whole store of mass sent at the fastest speed it can reach, carries 1.5 × 10¹⁵ kilogram-metres per second. The hole weighs ten Suns: 2 × 10³¹ kilograms. The push would change its speed by less than a ten-thousandth of a billionth of a millimetre per second, and in the twenty-four thousand years before it passes the Sun it would drift six hundredths of a millimetre. To move its pass by the Earth's distance from the Sun would take a thousand million million such pushes. Whatever saves the Earth, it will not be force.

### 9. Check values and package functions

**HB rows** (bubble physics; `data/lore/physics/higgs-bubble.md` and the design repo's copy, after HB-149, the highest in use, checked 2026-12-17). All are computed from canon's constants (higgs-bubble §1), R = 100 m (HB-1) and the 1976 profile where stated. Each row holds one number, in the registry format `ID | Quantity | Value | Unit`. The tables in §4.1, §4.2, §4.3 and §4.5 give HB-159 and HB-160..HB-182 in full. The landing rows:

| ID | Quantity | Value | Unit |
|---|---|---|---|
| HB-150 | Displaced volume V = 4/3 π R³ | 4.189 × 10⁶ | m³ |
| HB-151 | Float altitude at m_eff 1 t, Earth twin (US Standard Atmosphere 1976, exact layers, 1.01325 bar surface) [I182] | 62.06 | km |
| HB-152 | Float altitude at m_eff 200 t [I182] | 23.89 | km |
| HB-153 | Float altitude at m_eff 6,892 kg [I182] | 46.30 | km |
| HB-154 | Bob period at neutral buoyancy near sea level, 2π √(1.5 H_ρ / g), H_ρ 10.42 km | 251 | s |
| HB-155 | Lift-off terminal climb speed at m_eff ≪ ρV, √(4/3 R g), C_d 2 | 36.2 | m/s |
| HB-156 | Touchdown speed at 2 % overweight, √(δ 4/3 R g), C_d 2 | 5.11 | m/s |
| HB-157 | Wind force at 10 m/s on the landed sphere at sea level, ρ w² πR² (C_d 2) | 3.85 × 10⁶ | N |
| HB-158 | Crush radius for a 20 m canopy, √(2RH − H²) | 60.0 | m |
| HB-180 | Glow temperature (K/σ)^¼ at the wall during a 0.999999c strike at 150 km (ρ 2.075 × 10⁻⁹ kg/m³) | 2.65 × 10⁷ | K |
| HB-181 | Gravity-drop energy per kg of m_eff from rest far above an Earth twin, v_esc²/2 (11.186 km/s) | 6.256 × 10⁷ | J/kg |

HB-159 and HB-179 are the strike's glow fluences (§4.5). Rows that hold several values here (HB-173, HB-178) are split into one-number rows with fresh IDs when they move into the registry in M1, as the registry's one-number-per-row rule requires.

**OB rows** (observation; after the view bank's OB-232):

| ID | Quantity | Value | Unit |
|---|---|---|---|
| OB-233 | Apparent magnitude of the largest strike's flash at 10 ly (30 % of 4.374 × 10²³ J over 100 s, both Design) | 15.9 | mag |
| OB-234 | The same flash over a Sun-like host's light (power ratio, L☉ 3.828 × 10²⁶ W) [I182] | 3.428 × 10⁻⁶ | — |
| OB-235 | Apparent magnitude of a 15 Gt flash at 10 ly (same Design inputs) | 25.5 | mag |

**Proposed `sunholo/relativity` functions** (package first, gate 3): `bubble.displacedVolume(r)`, `bubble.floatDensity(mEff, r)` (shared with observe's OB-229), `bubble.isothermalFloatAltitude(rhoGround, tK, g, mu, mEff, r)`, `bubble.bobPeriod(hRho, g)`, `bubble.terminalSpeed(overweightFrac, r, g)`, `bubble.windForce(rho, w, r)`, `bubble.crushRadius(r, h)`, `bubble.strikeEnergy(mEff, phi)` = 2 sinh²(φ/2) m c², `bubble.strikeMomentum(mEff, phi)` = m c sinh φ, `bubble.strikeMeffFor(freeKg, phi)` = F/φ, `bubble.stopColumn(mEff, r, u0, u1)` = (m/A)(asinh(1/u₁) − asinh(1/u₀)), `bubble.strikeGlowFluence(eps, fIn, e, r)`, `bubble.gravityDropEnergy(mEff, vEsc)`. `sunholo/observe`: `flash.apparentMagnitude(e, fRad, tau, dLy)`. Each function is tested against its rows, gets a CHANGELOG entry and a `[release] kind`, and passes `ailang pkg quality` before the sim pins it.

### 10. The kernel (D-185: mechanics first)

| Piece | Where | Pure? |
|---|---|---|
| `meffKg` in `GameState` (1 kg default) and `ShipView`; changed only by actions taken at rest; the ceiling (c) | `sim/loop/state.ail`, `types.ail`, `actions.ail` | yes, strict |
| `altitude` (`orbit1000`, `orbit400`, `float`, `ground`, `descending`) in `ShipView`; the view bank's altitude pick reuses it | `types.ail`, `step.ail` | yes |
| Land, lift (one key each, proposed `L`; legal only at a surveyed world with air), the ladder as a rest of fixed span, the landing card | `actions.ail`, `step.ail` | yes |
| The strike (proposed `K` at a system; a no-brake variant of a plan from afar), its card, the escape, the struck event in the truth, the ship's end state | `actions.ail`, `step.ail`, `truth.ail` | yes |
| `ActEvidence` (version 2, §6) emitted per act into the truth, for world minds, and **[Q181]** `reachAt` | `truth.ail` (kernel-only) | yes |
| **[Q181]** The strike card's reach forecast, from `View.finds`, light ages and the catalogue (§4.6) | `view.ail` | yes |
| The struck event read by `stateAt` (the history shifted, not redrawn) | `truth.ail` | yes |
| Contact records the ship makes at a landing (what it saw) | `state.ail`, `view.ail` | yes |
| The gift item "bubble design" with its gates (with L3) | `truth.ail`, the L3 web | yes |
| Rung 10 keys (`land/1`) and their earning | `sim/loop/viewbank.ail` (view bank M10) | yes, strict |
| Physics | `sunholo/relativity`, `sunholo/observe` (§9) | package |

**Determinism and replay.** Every act is a key in the run file; every draw (which site, the crush's subjects) is keyed by the seed and the world id. A replay is byte-identical (`make loop-replay-test`, `make loop-parity`). Runs recorded before this slice replay unchanged: m_eff stays 1 kg, no act exists, and a run header field (`"contact_rules":1`) marks new games, as `survey_rules` does.

**The firewall.** `ActEvidence`, struck events and gift gates live in the truth. The View gets only the ship's own records: what it did, what it saw, and the evidence arriving at it by light. `make loop-firewall` gains a control for each.

### 11. Screens (visual first)

Pictures, diagrams and motion first; one caption line; words last (standing order 2026-10-28).

- **The altitude strip** (TUI and companion). A vertical bar from orbit to ground, with the ship's mark, the float line and the ladder's steps lit as it sinks. Beside it, the rung the ship can now earn. On the companion page it is the ladder panel's left edge.
- **The landing card.** The site's ground picture with the crush disc drawn over it to scale. Three weight chips, each with a wind arrow showing the wind it holds. The descent and climb as two time bars on both clocks.
- **Being seen.** A small sky-dome glyph that fills as the ship descends: a point, a light, a disc, the whole sky. It shows how many people can see the ship, never a judgement.
- **The strike card.** A light-cone diagram: the target at the centre, rings at the light delays to each witness and to Earth, each ring dated. An energy bar on Toon et al.'s log bands. The free mass bar with the spend cut out. The dome icon tinted by its glow fluence. No red "danger" styling: colours encode the band's physical scale, as the deep survey's do.
- **The gift card.** The recipient with its light-age ring, the nearest spinning hole drawn with its distance, and a timeline to the earliest bubble ship of theirs.
- **Rung 10** on the companion: the ground picture full width, with the crew's dome edge at the frame's margin, so it reads as seen from inside.

The 60- and 100-column mock-ups are drawn in M9 against the view bank's §5 frames. Every key stays reachable from the action bar at 48 to 160 columns (`screens_test actionBar`).

## Acceptance criteria

Every row names its command. None of these is run before approval.

| # | Criterion | Command |
|---|---|---|
| AC1 | HB-150..HB-182 hold to 4 significant figures in AILANG, VM = interpreter; the package passes its gate | `cd packages/relativity && ailang test && ailang pkg quality` (ailang-packages) |
| AC2 | OB-233..OB-235 hold, VM = interpreter | `cd packages/observe && ailang test && ailang pkg quality` |
| AC3 | The sim pins both; the loop's strict and parity checks stay green | `make loop-test loop-parity` |
| AC4 | m_eff changes only at rest: every action that would change it in flight or mid-descent is refused with its reason; its floor is 1 kg; ceiling (c) holds in space (M_true) and on the ground (2 ρV) | `make loop-test` named check `meffAtRestOnly`, `meffCeiling` |
| AC5 | The landing: an Earth twin touches down only above 5,131 t; the ladder takes 23 steps from the float; the touchdown speed at 2 % is 5.11 m/s; lift-off climbs at 36.2 m/s; no drive is used below the float | `make loop-test` `landingLadder`, `liftNoBeam` |
| AC6 | The landing card binds every field of §2.6 before `y`, and its mass equals OB-230 + OB-232 | `make loop-test` `landingCardBound` |
| AC7 | The ground: the socket holds the stated wind and slides past it; the crush disc matches HB-158 for the site's subject heights; a sea landing floats and cannot dive | `make loop-test` `restingOnGround` |
| AC8 | The strike's energy, mass and momentum equal HB-160..HB-170 for each preset; the leg has no brake cost; an unaffordable preset is refused with the mass it needs | `make loop-test` `strikeEnergy` |
| AC9 | The strike card binds every field of §4.6 before `y`, including the light age, the glow fluence and the reach forecast's dates **[Q181]** (each entry labelled with its light age); no field ranks the act | `make loop-test` `strikeCardBound`; `make loop-screens-check` (no judging words in card text: a word-list control) |
| AC10 | After a strike the ship is at rest where its escape (or the struck world) leaves it, with free mass equal to before minus the boost and escape; with none left, the card's basking time to escape is right | `make loop-test` `strikeLeavesShip` |
| AC11 | A struck event shifts the target's history at the strike time only, by the band table (§4.4); a remnant or sterile world's history is unchanged; replay is byte-identical | `make loop-test` `strikeHistory`; `make loop-replay-test` |
| AC12 | The firewall: no View field carries ActEvidence, a struck event's effect before its light reaches the ship, or a gift's gates; a planted leak trips each control. **[Q181]** Two games with identical ship records (same seed, inputs, finds, lens looks and catalogue) but different hidden truths (a different universe, so different worlds with minds; from world minds WM2 on, also a different `tr.society`: watch lists, rivalries and catch draws) give **byte-identical strike cards** (`encodeView` of the card, and of the whole View) at the same target. A planted leak (the card counting the truth's technological worlds) fails the check. Extends the existing `sameViewWithoutTruth` pattern; lands with M5 | `make loop-firewall`; `make loop-test` `strikeCardTruthBlind` |
| AC13 | Evidence: each act emits §6's channels with the right tEmit and magnitude; a witness at d meets it at tEmit + d; the strike's flash magnitude matches OB-233/OB-235. **[Q181]** Also, with stars placed for the test (Sol-centred ly): (a) **off-axis pulse**: a strike from afar boosts at A (10, 0, 0) toward a target T (10, 20, 0); its pulse's axis is (0, −1, 0); an observer at (15, −5, 0), 45° off the axis, gets no delivery (`reachAt` = None); (b) **on-axis pulse**: an observer at (10, −5, 0) gets tEmit + 5 y, timed from the boost origin A, not tEmit + 25 y from T; (c) **two strikes on one world** (acts 12 and 31) give disjoint ids (`12.flash.0`, `31.flash.0`) and two deliveries to the same witness, in (tArrive, id) order; (d) **a plan from the ship**: committed at t = 100 y from a ship at (3, 4, 0) for a target 20 ly from Sol, it reaches Sol at 105 y (`reachAt` = `earth_link` `heardT`), not at 120 y; (e) every record's `id` is unique in a run, and replay gives the same ids | `make loop-test` `actEvidence`, `pulseOffAxis`, `pulseOnAxis`, `twoStrikesOneWorld`, `planFromShip`, `evidenceIds` |
| AC14 | Rung 10: `land/1` keys exist only after a landing, descend from the site's rung-8 master's sha256, and re-key when it changes; no key holds a seed or a name | `make loop-test` `groundKeys` (with the view bank's `zoomKeys`) |
| AC15 | Gate 7 pathology: over 16 seeds and the personas, no strike preset is dominant, every persona reaches an ending, and a no-contact run reaches every ending a contact run reaches | `make loop-dominance` (a finding, not a gate) and `make loop-agents PROVIDER=stub` |
| AC16 | Archive entries: the three entries cite only existing check IDs and never hint at the loop | `make lore-check` and `make loop-archive-leak` |
| AC17 | Old runs replay unchanged; a new game's header says `"contact_rules":1` | `make loop-replay-test` and `make play-replay` |
| AC18 | Screens: the altitude strip, the landing, strike and gift cards render from 48 to 160 columns with every key on the action bar; the companion shows rung 10 | `make loop-test` `contactCardWidths`; `make companion-test` case `groundView` |

## Sub-milestones and estimates

Kernel first (D-185). Each milestone is 60–90 minutes and merges on the fast tier and its targeted gates; the visible ones need Mark's OK in play.

| M | What | LOC | Depends on |
|---|---|---|---|
| **M0** ✅ (iteration 181: see "M0 finding") | Spike: where a relativistic pocket's energy lands in air (bounds A and B, §4.3), and the prompt light at the stop (§4.5). It reads Blandford & McKee 1976, the shower literature, and Collins et al. 2005 (unopened here), and writes a Python oracle (allow-listed, role `oracle`). The output is a finding for Mark, not code in the sim | 150–250 (oracle) | none |
| **M1** ✅ (iteration 182: relativity 0.15.0, observe 0.9.0 published; sim pin AC3 open) | `sunholo/relativity` `bubble` functions and HB-150..HB-182; `sunholo/observe` OB-233..OB-235; publish; the sim pins them (AC1–AC3) | 300–450 | none |
| **M2** | Kernel: `meffKg`, the at-rest rule, the ceiling, `altitude`; header field; replay of old runs (AC4, AC17) | 200–300 | M1 |
| **M3** | Kernel: land and lift; the ladder; resting (socket, wind, crush, water); the landing card (AC5–AC7) | 300–450 | M2; the view bank's altitude pick |
| **M4** | Kernel: `ActEvidence` (version 2: `id`, `actSeq`, `origin`, `originPos`, `visibility`, `payload`) and `reachAt` for survey altitudes, float, descent, landing, signalling and lift-off; contact records; firewall controls (AC12, AC13) | 200–300 | M3; D-206's consumer stub; **[Q181] the §6 version-2 contract, and world minds' matching edit (§6 "Changes the consumer needs") agreed before code** |
| **M5** | Kernel: the strike: presets, the no-brake leg, the escape, the struck event in `stateAt`, the ship's end state, the strike's evidence (AC8–AC11), **[Q181]** the card's reach forecast and `strikeCardTruthBlind` (AC12). Local effects are shown as M0's range | 350–500 | M1, M2, M4; M0 for labels |
| **M6** | Gate 7: personas and pathology probes for landing and strike (AC15) | 150–250 | M3, M5 |
| **M7** | Sharing the bubble: the knowledge item, the forge and drive gates as data rows, the gift card's rows, its evidence (with L3 and D-206) | 200–300 | L3 web; D-206; Mark's OQ-W16/W17; **[Q181] the §6 version-2 contract (a `gift` is `To(receiver)` or `Sphere` for a broadcast, with its id and origin)** |
| **M8** | Archive entries and lore registry rows (AC16) | 100–150 | M1 |
| **M9** | Screens: the altitude strip, the cards, rung 10 on the companion; rung 10 keys with the view bank's M10/M11 (AC14, AC18) | 300–450 | M3, M5; view bank M10, M11 |

Order: M0 and M1 in parallel; then M2, M3, M4; then M5 (after M0's finding) and M8; M6 after M5; M9 after M3 and M5; M7 last, with L3.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The strike's local effects rest on an unresolved deposition (bounds A/B) | M0 before any local effect is shown; until then the range, labelled; global effects use total energy, which barely depends on it |
| Toon et al.'s crater-based bands overstate dust effects for an airburst | Each effect labelled by channel; only channels that do not need a crater are applied until M0 says otherwise |
| The m_eff ceiling becomes an exploit | Ceiling (c) closes the gravity drop and sinking; AC4 tests both; Mark rules (OQ-L1) |
| C_d 2 overstates drag in dense air | Labelled on the cards; it only slows descents and overstates wind loads (safe side); OQ-L7 |
| The strike becomes the default answer to every threat | §4.8's situations, the card's light age, the glow damage, the mass; the pathology probe (AC15) reports any dominance to Mark, never auto-tuned |
| The UI reads as judging | Word-list control on card text (AC9); crew voices are characters with recorded candidates; the chronicle states facts |
| A rung-10 picture shows more than the ship saw (faces, crowds) | Keys use only contact records; a face only where the trait allows one and someone came close (§2.7) |
| D-206's reaction rules lag this doc | The interface (§6) is evidence only; M4 ships with a consumer stub that records evidence and changes nothing |
| **[Q181]** The version-2 record and world minds' quoted copy drift apart | §6 lists the consumer's edits; M4 waits on them; AC13's named checks and world minds' `evidenceConsumed` both enumerate the fields |

## Open questions for Mark

**Answered 2026-12-17 (D-207, Mark, attended: "yep sounds good").** OQ-L1..OQ-L8 and OQ-L11 are resolved as recommended; OQ-L9 and OQ-L10 are deferred to stapledons-design PR #68, where their canon questions live.

| # | Question | Recommendation and ruling |
|---|---|---|
| OQ-L1 | **The ceiling on m_eff.** Canon has none. (a) The ship's own contents (~200 t): no living world allows a touchdown. (b) None: free gravity-drop strikes (15 Mt for 10⁹ kg on an Earth twin) and sinking through rock. (c) The larger of the contents and twice the displaced medium where the ship rests. | **(c)**, with the factor 2 labelled Design. It allows every landing, keeps every cost in the boost (D-203 (2)), and leaves the D-203 strike unchanged. **Resolved (D-207): accepted as recommended.** |
| OQ-L2 | **The ladder's pace.** One density doubling a step, about 10 minutes a step (Design): about 4 hours to the ground. | Accept. A faster single drop is physically possible only without ceiling (c), and it arrives at hundreds of m/s. **Resolved (D-207): accepted as recommended.** |
| OQ-L3 | **Is the crew unharmed by a strike?** The stop is unfelt (property 3). But canon's glow (ε 10⁻¹⁰) sends 2.5 × 10⁴ J/m² of soft X-rays into the ship at 15 Gt and 1.7 × 10⁸ J/m² at the largest strike. The fireball's light crosses too. | **Keep canon:** strikes over about 6 Gt etch or wreck the dome; the escape is pre-set on the card; the crew's exposure is shown as M0's range. The alternative, a documented departure that exempts strikes from the glow, is not recommended (D-197: physics always). **Resolved (D-207): accepted as recommended.** |
| OQ-L4 | **The direct effect thresholds.** A single-world technological span ends (collapse) at ≥ 10⁶ Mt; 10⁵–10⁶ Mt is the stream's worst upheaval; below that a regional disaster (all Design, from Toon et al.'s bands). | Accept, with the pure option (record the band only and let D-206 decide) available as a setting for the lab. **Resolved (D-207): accepted as recommended.** |
| OQ-L5 | **Does a strike plan go home?** Today every commit sends the plan to Earth (`earth_link.sendPlan`), and Earth aims only at plans it has heard. | Let the captain withhold it on the card, at the price canon already sets: Earth then cannot aim a beam at that leg's port. **Resolved (D-207): accepted as recommended.** |
| OQ-L6 | **May the ship strike any world, Earth and pre-technological worlds included?** | Yes. The game doesn't judge. The card shows the same physics, and the world, the witnesses and the crew react through their models. **Resolved (D-207): accepted as recommended.** |
| OQ-L7 | **Drag and ground models.** C_d 2 (canon's specular law) vs continuum flow; a flat site and a 2 × 10⁵ Pa bearing capacity until the views give terrain. | Keep C_d 2 and flat sites for M3, labelled; revisit after M0's spike and with rung-8 terrain. **Resolved (D-207): accepted as recommended.** |
| OQ-L8 | **Hostile light and hot worlds.** A technological people's lasers or a nuclear flash cross the wall; a hot surface radiates into the ship. | Refuse landings where the ground's σT⁴ plus daylight exceeds the heat ceiling for the stay (galactic-web §5.2's numbers); treat hostile light as a risk the world model may choose (D-206), with its dose computed in a later spike. **Resolved (D-207): accepted as recommended.** |
| OQ-L9 | **Sound by light, and mooring the wall** (galactic-web §5.6 items 4 and 5). | Rule them in PR #68, not here. Item 4: yes, as a blueprint (galactic-web's recommendation). **Deferred (D-207) to stapledons-design PR #68.** |
| OQ-L10 | **The bubble's gates for recipients:** who can forge at a stellar-mass hole (OQ-W16) and whose generator it is (OQ-W17). They decide whether a gift arms anyone within the run. | Rule them in PR #68 before M7; the gift card works under any ruling as data. **Deferred (D-207) to stapledons-design PR #68.** |
| OQ-L11 | **The flash's radiated share and duration** (30 %, 100 s; Design). | Accept until M0, which may replace them with the bound-A/B physics. **Resolved (D-207): accepted as recommended.** |

## Deliverables

- This document, approved (D-203, D-207). Nothing is built yet.
- On approval: a sprint plan (`sprint-planner`); the package rows (HB-150..HB-182, OB-233..OB-235); M0's finding; then M1–M9.
- To the design repo: the HB rows in `physics/higgs-bubble.md` (with M1), and the answers to OQ-L9 and OQ-L10 in PR #68.

## Verification log

| # | What was checked | How |
|---|---|---|
| V1 | D-202..D-206 wording | `git show origin/main:design_docs/stapledon-mission.md`, rows D-202..D-205, 2026-12-17; D-206 as relayed by the coordinator (the world-minds scope). **[Q181]** For §6, superseded by V14: the world-minds doc itself was read |
| V2 | Bubble canon: the three properties, E_boost, the specular drag, ε, the soft X-ray rule, P_hover; HB-18, HB-19, HB-35, HB-50, HB-56, HB-60, HB-111; the highest HB is HB-149 | `data/lore/physics/higgs-bubble.md` on `play/loop-lab` 19a56d1f; `git grep -ohE "HB-[0-9]+"` here and in stapledons-design 37f233d (HB-404, HB-999 and HB-99999 are test controls) |
| V3 | The view bank's altitude rows OB-229..OB-232 and its §7 pointer; the highest OB is OB-232 | `design_docs/planned/r3/loop-view-bank.md` at 19a56d1f §2.6.7, §2.6.8, §7 |
| V4 | Galactic-web §5, §6 (PR #68, branch `design/contact-and-landing`, head 487efd5) | `git show origin/design/contact-and-landing:features/next/galactic-web.md` |
| V5 | Contact-console decisions; design-decisions 2026-10-27; bubble-resources §4a, RES-3, RES-9, RES-31, RES-33 | stapledons-design 37f233d |
| V6 | Loop kernel: arrival, survey (`surveyDilemma`), rest, basking (0.0203 kg/yr), study; no gift, uplift or transmit in `sim/loop/*.ail` | `sim/loop/step.ail`, `sim/loop/CONTRACT.md`, `grep -rn -i "gift\|uplift\|broadcast" sim/loop/*.ail` (no hits), 19a56d1f |
| V7 | The biosphere's air: `pressureBar` log-uniform over a decade about Earth's, raised half a decade per decade of mass; `airDensityRel` = p/1.01325 × 288/T | `~/.ailang/cache/registry/sunholo/biosphere/0.1.1/traits.ail`, `physics.ail` |
| V8 | Loop-tech §3.6 (support σ, events, thresholds) | `design/loop-tech` 60f83a0e `design_docs/planned/r3/loop-tech.md` |
| V9 | US Standard Atmosphere 1976 densities and pressures at 0–200 km; sea-level pressure scale height 8,435 m; molar mass 28.964 | PDAS tables of the 1976 model, `https://www.pdas.com/bigtables.html` and `atmosTable1SI.html` (read by a fetch agent, 2026-12-17); not checked against the NASA report itself |
| V10 | Toon et al. 1997's energy bands, quoted | the abstract via `https://api.crossref.org/works/10.1029/96RG03038`, 2026-12-17 (the paper itself not opened; Wiley blocked) |
| V11 | Chicxulub's literature range (~10²³–10²⁴ J) | Wikipedia "Chicxulub crater" (citing Morgan et al. 2022, Pope et al. 1997), via a fetch agent's summary; not the papers |
| V12 | Collins, Melosh & Marcus 2005 | **Not opened**: every route failed (404, 403). Nothing here depends on its equations; M0 opens it |
| V13 | Every number in §1, §2, §4 and §9 | Python arithmetic in scratch (role: oracle, untracked, not committed), reproducing the view bank's 104.9 km float (OB-229) and D-203's 6.4e19 J, 4.4e23 J, 2.2e32 J, 1.5e15 kg m/s and 0.06 mm first |
| V14 | **[Q181]** The world-minds design is on this branch and consumes §6 verbatim, wrapping each piece in a delivery `{ id, observer, tArrive, evidence, caught }`. Supersedes V1's "relayed" for D-206 | `git log --oneline -2 -- design_docs/planned/r3/loop-world-minds.md` → `4587bd93 Record Mark's ruling on world minds (D-208)`, `374707b2 Design world minds: …`; `grep -n` in that file → line 191 "exactly as `loop-landing-contact.md` §6 defines it", line 201 "each piece becomes a **delivery** `{ id, observer, tArrive, evidence, caught }` … ordered by (tArrive, id)". Sections read: §2.3, §3.1, §3.2, §4.1, §10.1, §10.2, sub-milestones, risks (2026-12-17, at 4587bd93) |
| V15 | **[Q181]** World minds has no evidence envelope with origin, identity or visibility to reuse; its delivery is the one envelope, reused | `grep -c -E 'originPos\|visibility\|Cone\|halfAngle\|actSeq' design_docs/planned/r3/loop-world-minds.md` → **0**; same file, controls: `grep -c 'delivery'` → **16**, `grep -c 'id, observer'` → **1** |
| V16 | **[Q181]** Galactic-web §2.2's message receiver is "one world, a direction, or everyone" (reused as `To`, `Cone`, `Sphere`); §6.4 gives no beam angle, so the 1° half-angle is Design | in `stapledons-design-observe`: `git fetch -q origin design/contact-and-landing; git rev-parse --short FETCH_HEAD` → `487efd5`; `git show FETCH_HEAD:features/next/galactic-web.md > /tmp/gw.md`; `grep -n 'a receiver (one world, a direction, or everyone)' /tmp/gw.md` → line 83; `grep -c -i -E 'half-angle\|beam.s spread\|beam width' /tmp/gw.md` → **0**; control `grep -c "near the beam's line" /tmp/gw.md` → **1** |
| V17 | **[Q181]** The plan's existing geometry: Sol hears a plan at `sentT + norm(from)`, and the loop sends it from the ship's position at the commit | `grep -n 'heardT: if atHome(from) then sentT else sentT + norm(from)' sim/earth_link.ail` → line 80; `grep -n 'sendPlan(s.link, idx, o.world, s.pos, o.pos, s.t' sim/loop/step.ail` → line 637 |
| V18 | **[Q181]** The forecast's View inputs exist: `FindView` (with `lightAgeYears`, `fromSolLy`, `techNow`, `via`, `distanceLy`), `CandidateView.lightAgeYears`, `ShipView` x, y, z, `View.clocks`, `View.finds` from `findsOf`, `catalogue.starOf` returning `ReachStar.pos`, and R5 letting clients import `catalogue` | `grep -n -E '^export type (FindView\|CandidateView\|ShipView) =' sim/loop/types.ail` → 345, 313, 242; `grep -n -E '^  (lightAgeYears\|fromSolLy\|techNow\|via\|distanceLy\|x\|y\|z\|finds\|clocks): ' sim/loop/types.ail` → `lightAgeYears` 322 and 356, `fromSolLy` 355, `techNow` 326 and 358, `via` 352, `clocks` 676, `finds: [FindView]` 695; `sim/loop/view.ail` 237 `finds: findsOf(s)`, 275 `findsOf`; `sim/loop/catalogue.ail` 105 `starOf`; `sim/reach.ail` 49 `ReachStar = { id, pos: Vec3, … }`; `tools/loop_firewall.sh` 66 `allowed="… catalogue"` |
| V19 | **[Q181]** Contact records, `SocietyKnown`, `ActEvidence` and `tr.society` do not exist in the kernel yet (M4 and WM1/WM7 add them) | `cat sim/loop/*.ail \| grep -c -E 'ActEvidence\|contactRecord\|ContactRecord\|SocietyKnown\|tr\.society'` → **0**; control `cat sim/loop/*.ail \| grep -c 'FindView'` → **26** |
| V20 | **[Q181]** The truth-swap test AC12 extends exists | `grep -n 'pure func sameViewWithoutTruth\|truth: other })' sim/loop/loop_test.ail` → 237, 239 (`encodeView(observe(s)) == encodeView(observe({ s \| truth: other }))`), 289 |
| V21 | **[Q181]** World minds' milestones: WM1 adds `society.ail` (`tr.society`), WM2 the `ActEvidence` consumer, WM7 `SocietyKnown` | `grep -n -E '^\| \*\*WM(1\|2\|7)\*\*' design_docs/planned/r3/loop-world-minds.md` → lines 621, 622, 627 |
| V22 | **[Q181]** AC13's test geometry: the off-axis observer is 45° off, the on-axis one 5 ly from the origin and 25 ly from the target; the plan is heard at 105 y | Python arithmetic in scratch (role: oracle, not committed): `(15,-5,0) angle 45.0 dA 7.07 dT 25.50`; `(10,-5,0) angle 0.0 dA 5.0 dT 25.0`; `plan heardT 105.0` |
| V23 | **M0.1** Pre-allocation G4 HB-ID audit: raw max HB-99999; physics max excluding unresolved-ID controls (HB-404, HB-999, HB-99999) is HB-182; all 58 allocated IDs (HB-183..HB-240) absent everywhere before use | `git grep -ohE "HB-[0-9]+" \| sort -t- -k2 -n \| tail -5` → `HB-99999`; excluding controls → `HB-182`; `git grep -nw -E 'HB-(18[3-9]\|19[0-9]\|2[0-3][0-9]\|240)'` → exit 1 (0 hits), 2026-12-17 |
| V24 | **M0.1** US Standard Atmosphere 1976 profile (0–200 km, sea-level $p_0 = 101{,}325$ Pa, $T_0 = 288.15$ K, $\rho_0 = 1.2250$ kg/m³, constant $g = 9.80665$ m/s²) | **Originals not opened** directly (network blocked); web-search secondary extracts of PDAS `atmosTable1SI.html` / `bigtables.html` and NASA TM-X-74335 read 2026-12-17. 0–86 km (2 km grid) generated from COESA 1976 piecewise layers ($r_0=6356.766$ km, $M_0=28.9644$, $R^*=8314.32$) and cross-checked against extracts; 90–200 km (10 km grid) pinned from extracts and cross-checked against OB-229 (100/110 km) and HB-180 (150 km: $2.076\times 10^{-9}$ vs $2.075\times 10^{-9}$ kg/m³) |
| V25 | **M0.1** Blandford & McKee (1976, *Phys. Fluids* 19, 1130–1138): relativistic blast-wave self-similar scaling $E \sim \Gamma^2 M c^2$, transrelativistic transition at swept mass $M \sim E/c^2$ | **Original paper not opened**; web-search secondary summaries of AIP/arXiv/Caltech references read 2026-12-17. Order-unity profile coefficient kept as an explicit sensitivity parameter (`SWEEP_FACTOR`, Design range 1–3) |
| V26 | **M0.1** Heitler–Matthews (Matthews 2005, *Astropart. Phys.* 22, 387–397), Gaisser–Hillas (1977), Pierre Auger Observatory $X_{\max}(E)$ | **Original papers not opened**; web-search secondary summaries (arXiv/KIT/Auger/NTUA) read 2026-12-17. Supports nuclear superposition ($A$ nucleons at $E_0/A$), Gaisser–Hillas profile ($\lambda \approx 70$ g/cm²), and Auger/MC reference $\langle X_{\max}\rangle \approx 730/780/875$ g/cm² (p) and $630/680/750$ g/cm² (Fe) at $10^{17.5}/10^{18}/10^{19}$ eV (elongation rate $\sim 50$–$70$ g/cm²/dec). Extrapolation to 0.99c (~93 GeV/nucleon) flagged as extrapolated |
| V27 | **M0.1** Collins, Melosh & Marcus (2005, *Meteoritics & Planetary Science* 40, 817–840): Earth Impact Effects Program airburst and thermal radiation equations | **Original paper not opened**; web-search secondary summaries (ADS/arXiv/Imperial) read 2026-12-17. Supports hypervelocity comparison ($v \sim 15$–$70$ km/s, $R_{\text{fb}} \approx 0.002 E^{1/3}$ m, luminous efficiency $\chi = 3\times 10^{-3}$ [range $10^{-4}$–$10^{-2}$], pancake breakup $\rho_a v^2 \ge Y$). Extrapolation to a rigid relativistic specular mirror fails; cited strictly as impact-regime contrast |
| V28 | **M0.1** Collisionless relativistic Weibel-mediated ion shock formation (Spitkovsky 2008; Martins et al. 2009; Marcowith et al. 2016) | **Original papers not opened**; web-search secondary summaries (arXiv) read 2026-12-17. Supports Weibel filamentation shock thickness $\sim 10$–$50\,c/\omega_{pi}$ in electron-ion plasma; wider saturation/formation bracket ($10$–$300\,c/\omega_{pi}$, secondary/from memory, not opened) and weakly ionised air dilution carried as Design ranges; pair-plasma scalings flagged as non-transferable to $m_i/m_e \approx 2.6\times 10^4$ air |
| V29 | **M0.1** Oracle atmosphere, entry controls (HB-160/162/163/165, HB-175..178), 1.00000 vs 1.01325 bar pressure side check (OB-229, HB-151..153), allowlist | `python3 -I tools/landing_m0_ref.py --check` → `7 passed, 0 failed`; M0.1 G2 drills (`C_LIGHT`, `GRAVITY`, `P_REF_BAR`, `EMPTY`) each failed with named `FAIL` and passed on restore; `make python-guard` → `python-guard: ok (26 allowlisted, 0 awaiting AILANG port)`. Residuals noted: HB-176 10 km knot height 162.8 km vs 50 km knot 165.0 km (−2.2 km); HB-175 exact 99% energy loss $3.924\times 10^{-6}$ vs $u_0/100$ $4.442\times 10^{-6}$ kg/m² |
| V30 | **M0.2** Bound A driven-shell transition (fixed area vs 15° lateral spread, zero-spread limit, snowplow conservation), reflected sheet density ratio and thickness, ion skin depth and Weibel shock formation length (fully and weakly ionised) | `python3 -I tools/landing_m0_ref.py --check` → `10 passed, 0 failed`; M0.2 G2 drills (`SWEEP_FACTOR`, `SKIN_COUNT`, `SHEET_FACTOR`) each failed with named `FAIL` and passed on restore. Fixed-area transition altitudes: 122.5 km (1 kg @ 0.99c), 89.0 km (1 kg @ 0.999999c), 28.4 km (6,892 kg @ 0.999999c); 15° spread lifts them to 163.7 / 173.8 / 74.3 km. At 70 km ($\text{N}_2^+$, $f_{\text{ion}}=1$): $c/\omega_{pi}=2.84$ cm, $L_{\text{form}}=37.8$ m ($3{,}782$ m at $f_{\text{ion}}=10^{-4}$) |
| V31 | **M0.3** Bound B reflected nucleon/nucleus energies (HB-60, pole vs sphere vs track-weighted, energy closure), superposition $X_{\max}$ (N/O), normalized Gaisser–Hillas ground tail, pencil widths, and altitude-binned A/B discriminator | `python3 -I tools/landing_m0_ref.py --check` → `14 passed, 0 failed`; M0.3 G2 drills (`PROTON_GEV`, `PROFILE_SCALE`, `LATERAL_SCALE`, `INTERACTION_DEPTH`) each failed with named `FAIL` and passed on restore. Track-weighted 0.999999c: $X_{\max}=551.7$ g/cm² (4.98 km), calorimetric ground tail $3.91\%$ (pole $598.3$ g/cm², $5.99\%$); 0.99c (extrapolated below Auger band): $X_{\max}=314.3$ g/cm² (8.98 km), tail $0.19\%$; $R_{\text{pencil}}=199$ m (heavy), $278$ m (1 kg @ 0.999999c), $23.7$ km (1 kg @ 0.99c). Discriminator confirms both orderings: 70 km ionised $L_{\text{form}}=37.8\text{ m} < H=7.15\text{ km} \ll L_{\text{nuc}}=5.43\times 10^6\text{ m}$; 150 km weakly ionised ($f_{\text{ion}}=10^{-4}$) $H=17.6\text{ km} < L_{\text{form}}=3.78\times 10^5\text{ m} \ll L_{\text{nuc}}=2.17\times 10^{11}\text{ m}$ |
| V32 | **M0.4** Post-stop escape premise (§4.5): V9 columns at 58/76/87 km, zero-column/inverse/closure/overflow checks, 1 kg 0.99c launch upward & downward from every stop, directional $m_{\text{exit}}$, ceiling (c), canon drive-hold limit, wake tolerance, and basking claims | `python3 -I tools/landing_m0_ref.py --check` → `17 passed, 0 failed`; M0.4 G2 drills (`EXIT_U`, `BASK_RATE`) each failed with named `FAIL` and passed on restore. Exact 2 km US 1976 $\Sigma_{\text{up}}$ at 58/76/87 km = $2.929 / 0.2073 / 0.0319$ kg/m² (reconciling HB-178's $2.92/0.193/0.0306$ at $58.0/76.4/87.2$ km; note controller scratch ~2.9/0.25/0.034). A 1 kg, 0.99c launch drops to $u=1$ in $2.353\times 10^{-5}$ kg/m²: upward from 115.2 km exits at $848$ m/s ($< v_{\text{esc}}$; needs $18.02$ kg / $47.7$ kg boost / $2{,}350$ yr basking for $u\ge 1$, or $1.24$ kg for $v_{\text{esc}}$); upward from 58.0 km stops in $1.06$ m re-depositing 100% of 131 Mt (needs $124.5$ t / $329.4$ t boost $> 50$ t reserve / $16.2$ Myr basking for $u\ge 1$, or $8.56$ t / $22.7$ t boost for $v_{\text{esc}}$); downward needs $438{,}902$ t ($> 2{,}000\times$ ceiling (c)). Canon drive hold cap at 1 kg ($7.5\times 10^5 g$): $769$ m/s at 58 km, $71.8$ km/s at 115.2 km |
| V33 | **M0.5** Glow controls (HB-111, HB-159, HB-179, HB-180) vs ship-frame proper-time integral, prompt first-millisecond external light (A and B, staying vs attainable vs idealized 0.99c), doc-table parity for all 58 new rows (HB-183..HB-240), and full G1–G5 gates | `python3 -I tools/landing_m0_ref.py --check` → `78 passed, 0 failed` (19 physics checks + 1 doc coverage + 58 per-row checks `row.HB-183..HB-240`); full G2 mutation drill block (all 14 input constants + `EMPTY`) → every drill failed with its exact named `FAIL` and passed on restore; G3 `make python-guard` → `python-guard: ok (26 allowlisted, 0 awaiting AILANG port)`; G4 per-ID audit (HB-183..HB-240 > physics max HB-182, absent from base `1b8a4012` and everywhere outside this doc and `tools/landing_m0_ref.py`) → exit 0; G5 `git status --short --untracked-files=all` → only permitted paths plus `.snap/` |

## Change log

| Date | Change |
|---|---|
| 2026-12-17 | Proposed. Landing (buoyancy, the ladder, resting, lift-off), rung 10, being seen and signalling, the strike (checked against D-203, its stop, its effects by band, the crew and ship, the card, witnesses), sharing the bubble, the evidence interface to world minds (D-206), Archive drafts, check rows HB-150..HB-182 and OB-233..OB-235 |
| 2026-12-17 | Approved by Mark (D-207): *"yep sounds good"*. OQ-L1..OQ-L8 and OQ-L11 resolved as recommended; OQ-L9 and OQ-L10 deferred to stapledons-design PR #68. D-207 qualifies D-203: "crew unharmed" is true of the deceleration only, and the flash's witnesses are only the worlds watching that star |
| 2026-12-17 | **Quorum revision 2026-12-17 (mission iteration 181).** The pick-time quorum blocked the doc; two objections, applied additively. Direction, rulings, physics numbers, M0 and M1 unchanged. Every revised passage is tagged **[Q181]**. (1) From **codex:gpt-6.3-astra** (D-68): the strike card's witness field becomes a **reach forecast** from View inputs only (chart finds, light ages, catalogue positions, evidence received), each entry labelled with its light age and each input traced to its accessor or the milestone that adds it (§4.6, V18, V19); detection and attribution stay in the truth (§4.7); AC12 gains `strikeCardTruthBlind`, byte-identical cards across two hidden truths (V20); AC9 reworded to match. (2) From **oc-kimi-k3-1-pro**: §6's record becomes version 2, adding `id`, `actSeq`, `origin`, `originPos`, `visibility` (`Local`, `Sphere`, `Cone`, `To`, reusing galactic-web §2.2's receiver shape) and `payload`, plus one `reachAt` function; world minds' delivery is reused as the one envelope, and the plan reuses `earth_link`'s `heardT` (V14–V17); the pulse and the plan are timed from their origins (§4.7); a "Changes the consumer needs (for Mark)" list; AC13 gains the off-axis and on-axis pulse, two strikes on one world, and the plan from the ship (V22); M4 and M7 now depend on the contract, and M5 carries the forecast. A third reviewer's empty reply was not an objection |
| 2026-12-17 | **M1 check-value corrections (mission iteration 182, LL-2; marked [I182]).** Measured while planning M1, which AC1 asks to hold to 4 significant figures. (1) HB-151..HB-153 were read off a 10 km log-interpolated sampling of the 1976 tables; the exact US Standard Atmosphere 1976 (hydrostatic layers to 86 km, geopotential altitude, 101,325 Pa and 288.15 K at the surface) gives 62.06 / 23.89 / 46.30 km (were 62.0 / 23.9 / 46.5; the M0 finding's finer grid already read 62.06 / 23.89 / 46.31). (2) OB-234 was formed from two rounded magnitudes (15.9 − 2.26 = 13.6 mag → 3.6 × 10⁻⁶); the power ratio of the flash to the Sun-like host, L☉ 3.828 × 10²⁶ W, is 3.428 × 10⁻⁶ (13.66 mag). Direction, rulings and every other row unchanged; `sunholo/relativity` 0.15.0 and `sunholo/observe` 0.9.0 assert the corrected values. |

## M0 finding

**Completed 2026-12-17** · Independent stdlib oracle: `tools/landing_m0_ref.py` (`oracle` role in `tools/python-allowlist.txt`; V23–V33). All rulings (**D-203**, **D-207**) are preserved; this section reports the physics findings and flags a conflict with the post-stop escape premise in §§4.5–4.6, AC10 and OQ-L3 for Mark before M5.

**Sources (judge note, iteration 181):** none of the originals (Blandford & McKee 1976, the air-shower papers, Collins, Melosh & Marcus 2005) was opened in this spike; network fetches were blocked, and V24–V28 name the secondary sources used. `LATERAL_SCALE` (80 m) and `INTERACTION_DEPTH` (45 g/cm²) are from memory; they set the 199–278 m pencil and the 5.43 × 10⁶ m interaction length below. Treat those as provisional until the originals are read. The escape result (item 1) rests only on the 1976 atmosphere and §4.3's drag law, and an independent judge reproduced it.

### Plain-English conclusions for Mark

1. **The preset 1 kg, 0.99c post-stop escape (§4.5, §4.6, AC10, OQ-L3) does not work in intact air — for any strike preset.** Because §4.3's specular drag is symmetric, the air column still above the stopped pocket is the same column that just stopped it: **2.929 kg/m²** at 58.0 km (HB-217; compare 0.2073 at 76.0 km and 0.0319 at 87.0 km, HB-218..HB-219; the review's "~0.03 at 58 km" confused the 87 km 99%-energy-loss mark with the 58 km stop; note the controller's coarse-knot scratch check gave ~2.9 / 0.25 / 0.034 kg/m²). A fresh **1 kg, 0.99c** pocket decelerates to $u=1$ ($0.71c$) in just **$2.353 \times 10^{-5}$ kg/m²** (HB-220).
   - **After the heavy strike (stop at 58.0 km):** a 1 kg, 0.99c upward launch stops dead in **1.06 m** (HB-226) and re-deposits **100% of its 131 Mt** into the mesosphere. To exit upward with $u \ge 1$ takes **$m_{\text{exit}} = 124.5\text{ t}$** (HB-223; under ceiling (c)'s 200 t cap, but costing **329.4 t** of free mass for the boost alone, HB-224 — 6.6× the entire 50 t reserve, or **16.2 Myr** of basking, HB-232). Even just clearing gravitational escape ($11.19$ km/s) takes **8,562 kg** (HB-225; 22.7 t boost). Worse, canon's photon drive at 1 kg ($7.5\times 10^5 g$, higgs-bubble §5) hits its drive-hold drag cap at **769 m/s** at 58 km (HB-228) — less than Mach 2.5.
   - **After either 1 kg strike (stop at 115.2–115.3 km):** a 1 kg, 0.99c upward launch exits intact air at **848.5 m/s** (HB-221) — below Earth's 11.19 km/s escape speed. Retaining $u \ge 1$ needs **18.02 kg** (HB-222; 47.7 kg boost + 15.9 kg brake, **2,350 yr** of basking, HB-231), and the canon drive-hold cap at 115.2 km is **72.1 km/s** (HB-229).
   - **Downward from any stop:** reaching the ground with $u \ge 1$ needs **$4.389 \times 10^8$ kg** (HB-227, >2,000× ceiling (c)).
   - **Depleted wake and buoyant climb:** a 1 kg, 0.99c upward escape from 58 km works only if the entry wake is **99.9992% evacuated** ($\Sigma_{\text{wake}} \le 2.353\times 10^{-5}$ kg/m²). Climbing buoyantly to the 104.9 km float takes ~22 min (far too slow to dodge the flash) and still leaves $1.56\times 10^{-3}$ kg/m² overhead (66× too thick for a relativistic boost). By contrast, a *slow* post-flash climb to orbit (OB-232: 24.6 mg, **0.44 days** of basking) leaves the world cleanly once the ship survives — so the `2.65 kg` / `5.3 kg` / `130.4 yr` basking figures (HB-230) describe a vacuum 0.99c boost only, not an atmospheric escape.
2. **Light cannot be outrun, so staying at the stop exposes the ship to the fireball's first milliseconds.** Even under OQ-L11's slow uniform 30%-over-100 s rate (a lower bound on the early pulse; total radiated share alone cannot fix the first-millisecond power), the heavy strike delivers **$3.72 \times 10^7$ J/m²** in 1 ms from Bound B's 53 km shower maximum (HB-235) and **$1.04 \times 10^{11}$ J/m²** from Bound A at 1 km (HB-236; 1 km is a worst-case placeholder, since Bound A's shells sit 28–74 km from a 58 km stop, and the fluence falls as the inverse square of that distance), while canon's finite acceleration moves the ship only **3.68 m** in 1 ms. Even an impossible instantaneous 0.99c escape still absorbs **$1.77 \times 10^6$ J/m²** under Bound A (HB-240; $3.34\times 10^4$ J/m² under Bound B, HB-239). For canon's own unavoidable glow: §4.5's galaxy-frame $\varepsilon f_{\text{in}} E$ gives HB-179 ($2.53\times 10^4$ J/m²) and HB-159 ($1.74\times 10^8$ J/m²), whereas the literal ship-frame proper-time integral $\varepsilon f_{\text{in}} \int K A\,d\tau = \varepsilon f_{\text{in}} m c^2 \ln((\gamma_0+1)/2)$ is 120× lower (**209.9 J/m²** for 1 kg @ 0.999999c, HB-233; **$1.447 \times 10^6$ J/m²** for 6,892 kg, HB-234). Under *both* readings, the largest strike wrecks the dome; under the ship-frame reading, the 15 Gt etching threshold moves upward.
3. **Where the energy lands (Bounds A & B remain an explicit range).**
   - **Bound A (collective relativistic blast wave):** even if a collisionless shock forms immediately, the driven shell carries $E/c^2$ of relativistic inertia and punches far deeper than where the pocket stopped: fixed-area transition ($M = E/c^2$) lands at **122.5 km** (1 kg @ 0.99c, HB-194), **89.0 km** (1 kg @ 0.999999c, HB-196) and **28.4 km** (6,892 kg, HB-198); 15° lateral spreading lifts these to **163.7 / 173.8 / 74.3 km** (HB-195, HB-197, HB-199). At 70 km in pre-ionised $\text{N}_2^+$ air ($f_{\text{ion}}=1$), $c/\omega_{pi}=2.84$ cm (HB-202) and Weibel shock formation takes **37.8 m** (HB-203; 3,782 m at $f_{\text{ion}}=10^{-4}$, HB-204), far shorter than both the 7.15 km scale height and the **$5.43\times 10^6$ m** nuclear interaction length (HB-216). That favours **Bound A** once the beam reaches $\le 90$ km with pre-ionisation ($f_{\text{ion}} \gtrsim 10^{-4}$).
   - **Bound B (particle-by-particle cosmic-ray air showers):** at 150 km in weakly ionised air ($f_{\text{ion}}=10^{-4}$), $L_{\text{form}} = 378\text{ km} \gg H = 17.6\text{ km}$, so shock formation fails locally and reflected nuclei stream downward until denser air or hadronic showering. For 0.999999c $^{14}\text{N}$ (track-weighted sphere mean **$1.566\times 10^5$ GeV/nucleon**, HB-206; pole $9.38\times 10^5$ GeV, HB-60), superposition showers peak in the troposphere at **4.98 km** ($X_{\max}=551.7$–$598.3$ g/cm², HB-208..HB-210), putting ~94–96% of calorimetric energy into the lower atmosphere and **3.91%–5.99%** directly on the ground (HB-211..HB-212; plus 5–25% Design penetrating muon/neutrino share) in a pencil of radius **199–278 m** (HB-213..HB-214). At 0.99c (track mean **17.31 GeV/nucleon**, HB-207 — extrapolated below Auger's $10^{17}$–$10^{19}$ eV band), the shower peaks near 9 km with <0.2% ground calorimetric fraction and a **23.7 km** wide cone (HB-215).
   - **Comparison with Collins, Melosh & Marcus (2005, V27):** their hypervelocity rock-vapor plume ($R_{\text{fb}} \approx 0.002 E^{1/3}$ m, $\chi = 3\times 10^{-3}$, pancake breakup $\rho_a v^2 \ge Y$) does not extrapolate to a rigid specular mirror at $\beta \to 1$; it serves only as a contrast showing why Toon et al.'s crater-borne dust/ejecta channels must stay labelled as absent under Bound A and minimal under Bound B.
4. **Pressure side check (1.00000 vs 1.01325 bar, 288 K) and HB-176 residual:** scaling US 1976 density via biosphere 0.1.1's `airDensityRel` (`0.9869` at 1.00000 bar, HB-183) changes the Earth-twin touchdown mass by −1.3% (`5,064 t`, HB-184, vs `5,131 t`, HB-150) and lowers floats by only **0.08–0.10 km** (`104.8 / 61.96 / 46.21 / 23.81 km`, HB-185..HB-188), leaving OB-229 and HB-151..HB-153 unchanged. HB-176's `165 km` reproduces on a 50 km knot step (150–200 km); on the 10 km US 1976 grid it is **162.8 km** (HB-190, residual −2.2 km). On HB-175, exact 99% energy loss is **$3.924\times 10^{-6}$ kg/m²** (HB-189) vs $u_0/100$'s $4.442\times 10^{-6}$ kg/m² (−11.7%).

### Preset summary tables

**Deposition (Bounds A and B) and discriminator:**

| Preset | Pocket stop (1 km/s) | Bound A shell transition (fixed / 15° spread) | Bound B shower peak & ground calorimetric tail | Ground pencil radius | Regime status |
|---|---|---|---|---|---|
| 1 kg @ 0.99c (131 Mt) | 115.3 km (HB-192) | 122.5 / 163.7 km (HB-194..195) | 8.98 km (extrap.); 0.19% | 23.7 km (HB-215) | Unconstrained ($f_A \in [0,1]$) |
| 1 kg @ 0.999999c (15 Gt) | 115.2 km (HB-177) | 89.0 / 173.8 km (HB-196..197) | 4.98 km; 3.91%–5.99% (HB-210..212) | 278 m (HB-214) | Unconstrained at 150 km; A favoured below 90 km if ionised |
| 6,892 kg @ 0.999999c (105 Tt) | 58.0 km (HB-178) | 28.4 / 74.3 km (HB-198..199) | 4.98 km; 3.91%–5.99% (HB-210..212) | 199 m (HB-213) | Bound A favoured ($L_{\text{form}} \ll H \ll L_{\text{nuc}}$) if $f_{\text{ion}} \ge 10^{-4}$; keep full A–B label until kinetic PIC |

**Post-stop escape (intact air) and prompt light:**

| Preset (stop height) | $\Sigma_{\text{up}}$ (kg/m²) | 1 kg, 0.99c upward result | $m_{\text{exit}}$ upward ($u\ge 1$) / boost cost | Canon drive $v_{\text{hold}}$ (1 kg) | Glow mean: §4.5 gal / ship-proper (J/m²) | 1 ms external fluence B / A (30%/100 s, J/m²) |
|---|---|---|---|---|---|---|
| 1 kg @ 0.99c (115.3 km) | $4.19\times 10^{-4}$ (HB-191) | Exits <860 m/s (<$v_{\text{esc}}$) | ~18 kg / ~47 kg | 72 km/s | 218 / 50.0 | $11.6$ / $1.3\times 10^5$ |
| 1 kg @ 0.999999c (115.2 km) | $4.23\times 10^{-4}$ (HB-177) | Exits 848.5 m/s (HB-221) | 18.02 kg (HB-222) / 47.7 kg (2,350 yr, HB-231) | 72.1 km/s (HB-229) | $2.53\times 10^4$ (HB-179) / 209.9 (HB-233) | $1.25\times 10^3$ (HB-237) / $1.52\times 10^7$ (HB-238) |
| 6,892 kg @ 0.999999c (58.0 km) | 2.929 (HB-217) | Stops in 1.06 m (HB-226), 100% 131 Mt re-deposited | 124.5 t (HB-223) / 329.4 t > 50 t (16.2 Myr, HB-232) | 769 m/s (HB-228) | $1.74\times 10^8$ (HB-159) / $1.45\times 10^6$ (HB-234) | $3.72\times 10^7$ (HB-235) / $1.04\times 10^{11}$ (HB-236) |

**Pressure side check (Earth twin, 288 K, V7 `airDensityRel`):**

| Case | `airDensityRel` | Touchdown mass | 1 kg float | 1 t float | 6,892 kg float | 200 t float | Isothermal 1 kg |
|---|---|---|---|---|---|---|---|
| 1.01325 bar, 288 K (native ref, 288.15 K) | 1.0000 | 5,131 t (HB-150) | 104.9 km (OB-229) | 62.06 km (HB-151) | 46.31 km (HB-153) | 23.89 km (HB-152) | 130.3 km |
| 1.00000 bar, 288 K (side check) | 0.9869 (HB-183) | 5,064 t (HB-184) | 104.8 km (HB-185) | 61.96 km (HB-186) | 46.21 km (HB-187) | 23.81 km (HB-188) | 130.1 km |

### Recommendations for the kernel through M5 and open ruling for Mark

- **Local effects in M5:** display the labelled **Bound A–Bound B range** ("high-altitude blast 28–174 km up, or tropospheric shower peaking near 5 km with 4–6% ground energy in a 200–280 m pencil"). Do not claim a single split or cratering without further kinetic plasma simulation.
- **Global effects in M5:** continue using total strike energy on Toon et al. (1997)'s bands, keeping explicit caveats that crater-only channels (silicate dust, ballistic ejecta) do not apply under Bound A and are minimal under Bound B.
- **Decision needed from Mark on §§4.5–4.6, AC10, basking and D-207/OQ-L3:** because the preset 1 kg, 0.99c escape cannot clear intact air from 58 km or 115 km (and light from the fireball reaches the ship in <0.2 ms), Mark must rule before M5 whether (a) a deep atmospheric strike is physically a ship-ending act above the thermal threshold (unless the ship stays outside the atmosphere, e.g. strikes an airless body or releases a detached/uncrewed mass — which would need a separate canon ruling), or (b) the strike card drops the invalid `2.65 kg / 5.3 kg / 130 yr` escape preset and shows the true post-stop exposure and slow buoyant/OB-232 departure path (`24.6 mg`, 0.44 days basking) for low-yield strikes that the ship survives.

### M0 check values

All 58 new scalars below are checked individually by `python3 -I tools/landing_m0_ref.py --check` (`row.HB-183..HB-240`). Existing canon rows (OB-229, HB-60, HB-111, HB-150..HB-153, HB-159..HB-165, HB-175..HB-180) are asserted in the same run without editing them.

| ID | Quantity | Value | Unit |
|---|---|---|---|
| HB-183 | Biosphere 0.1.1 `airDensityRel` at 1.00000 bar, 288 K (V7) | 0.9869 | — |
| HB-184 | Earth-twin touchdown mass at 1.00000 bar, 288 K | 5.064 × 10⁶ | kg |
| HB-185 | Float altitude at 1 kg, 1.00000 bar, 288 K (scaled US 1976) | 104.8 | km |
| HB-186 | Float altitude at 1 t, 1.00000 bar, 288 K (scaled US 1976) | 61.96 | km |
| HB-187 | Float altitude at 6,892 kg, 1.00000 bar, 288 K (scaled US 1976) | 46.21 | km |
| HB-188 | Float altitude at 200 t, 1.00000 bar, 288 K (scaled US 1976) | 23.81 | km |
| HB-189 | 1 kg @ 0.999999c exact 99%-energy-loss column (distinct from HB-175 $u_0/100$) | 3.924 × 10⁻⁶ | kg/m² |
| HB-190 | 1 kg @ 0.999999c $u=1$ altitude on 10 km US 1976 grid (−2.2 km vs HB-176 50 km grid) | 162.8 | km |
| HB-191 | 1 kg @ 0.99c vertical stop column to 1 km/s | 4.190 × 10⁻⁴ | kg/m² |
| HB-192 | 1 kg @ 0.99c vertical stop altitude at 1 km/s | 115.3 | km |
| HB-193 | Exact 1D relativistic snowplow swept-mass ratio $M c^2/E$ at $u_{\text{cm}}=1$ ($\sqrt{2}-1$) | 0.4142 | — |
| HB-194 | Bound A driven-shell transition altitude, 1 kg @ 0.99c, fixed area (`SWEEP_FACTOR = 1`) | 122.5 | km |
| HB-195 | Bound A driven-shell transition altitude, 1 kg @ 0.99c, 15° lateral spread | 163.7 | km |
| HB-196 | Bound A driven-shell transition altitude, 1 kg @ 0.999999c, fixed area | 88.97 | km |
| HB-197 | Bound A driven-shell transition altitude, 1 kg @ 0.999999c, 15° lateral spread | 173.8 | km |
| HB-198 | Bound A driven-shell transition altitude, 6,892 kg @ 0.999999c, fixed area | 28.41 | km |
| HB-199 | Bound A driven-shell transition altitude, 6,892 kg @ 0.999999c, 15° lateral spread | 74.33 | km |
| HB-200 | Ideal head-on reflected-to-ambient sheet density ratio at 0.999999c ($\cosh 2\phi$, lab frame) | 1.000 × 10⁶ | — |
| HB-201 | Ideal head-on reflected-to-ambient sheet density ratio at 0.99c ($\cosh 2\phi$, lab frame) | 99.50 | — |
| HB-202 | Ion skin depth $c/\omega_{pi}$ at 70 km ($\text{N}_2^+$, $Z=1$, $f_{\text{ion}}=1$) | 0.02844 | m |
| HB-203 | Relativistic Weibel shock formation length at 70 km ($\text{N}_2^+$, $\gamma=707$, $50\,c/\omega_{pi}$, $f_{\text{ion}}=1$) | 37.82 | m |
| HB-204 | Relativistic Weibel shock formation length at 70 km, weakly ionised ($f_{\text{ion}}=10^{-4}$) | 3,782 | m |
| HB-205 | Relativistic Weibel shock formation length at 150 km ($\text{N}^+$, $\gamma=707$, $50\,c/\omega_{pi}$, $f_{\text{ion}}=1$) | 3,777 | m |
| HB-206 | Track-energy-weighted sphere-mean reflected nucleon kinetic energy at 0.999999c | 1.566 × 10⁵ | GeV |
| HB-207 | Track-energy-weighted sphere-mean reflected nucleon kinetic energy at 0.99c | 17.31 | GeV |
| HB-208 | Superposition $X_{\max}$ for $^{14}\text{N}$ at 0.999999c track-mean nucleon energy | 551.7 | g/cm² |
| HB-209 | Superposition $X_{\max}$ for $^{14}\text{N}$ at 0.999999c head-on pole nucleon energy | 598.3 | g/cm² |
| HB-210 | Altitude of Bound B shower maximum, 0.999999c track-mean | 4.98 | km |
| HB-211 | Normalized Gaisser–Hillas calorimetric ground energy fraction, 0.999999c track-mean ($\lambda=70$ g/cm²) | 0.03914 | — |
| HB-212 | Normalized Gaisser–Hillas calorimetric ground energy fraction, 0.999999c pole ($\lambda=70$ g/cm²) | 0.05994 | — |
| HB-213 | Bound B ground pencil containment radius, 6,892 kg @ 0.999999c (87.2 km injection) | 199.0 | m |
| HB-214 | Bound B ground pencil containment radius, 1 kg @ 0.999999c (162.8 km injection) | 278.2 | m |
| HB-215 | Bound B ground pencil containment radius, 1 kg @ 0.99c (167.7 km injection) | 23.66 | km |
| HB-216 | $^{14}\text{N}$ nuclear interaction length in air at 70 km ($\lambda_{\text{int}}=45$ g/cm², secondary) | 5.433 × 10⁶ | m |
| HB-217 | Vertical column above 58.0 km ($\Sigma_{\text{up}}=p/g$, US 1976 2 km grid) | 2.929 | kg/m² |
| HB-218 | Vertical column above 76.0 km ($\Sigma_{\text{up}}=p/g$, US 1976 2 km grid) | 0.2073 | kg/m² |
| HB-219 | Vertical column above 87.0 km ($\Sigma_{\text{up}}=p/g$, US 1976) | 0.03188 | kg/m² |
| HB-220 | Column for a 1 kg, 0.99c pocket to decelerate to $u=1$ ($m\Delta/A$; maximum tolerable wake) | 2.353 × 10⁻⁵ | kg/m² |
| HB-221 | Residual speed of 1 kg, 0.99c upward launch from 115.2 km stop through intact air | 848.5 | m/s |
| HB-222 | Minimum $m_{\text{eff}}$ to retain $u\ge 1$ upward from 115.2 km (0.99c launch) | 18.02 | kg |
| HB-223 | Minimum $m_{\text{eff}}$ to retain $u\ge 1$ upward from 58.0 km (0.99c launch) | 1.245 × 10⁵ | kg |
| HB-224 | Free-mass boost cost for HB-223 upward from 58.0 km ($m_{\text{exit}}\phi$) | 3.294 × 10⁵ | kg |
| HB-225 | Minimum $m_{\text{eff}}$ to reach gravitational escape ($11.19$ km/s) upward from 58.0 km | 8,562 | kg |
| HB-226 | Renewed stopping distance of 1 kg, 0.99c upward launch from 58.0 km (100% 131 Mt re-deposited) | 1.057 | m |
| HB-227 | Minimum $m_{\text{eff}}$ for downward surface arrival ($u\ge 1$) from 58.0 km | 4.389 × 10⁸ | kg |
| HB-228 | Canon photon-drive hold speed limit at 58.0 km ($1$ kg, $a=7.5\times 10^5 g$, higgs-bubble §5) | 768.6 | m/s |
| HB-229 | Canon photon-drive hold speed limit at 115.2 km ($1$ kg, $a=7.5\times 10^5 g$) | 7.205 × 10⁴ | m/s |
| HB-230 | Basking time for 2.65 kg vacuum 0.99c boost at 0.0203 kg/yr | 130.4 | yr |
| HB-231 | Basking time for 47.7 kg boost (HB-222 upward $u\ge 1$ from 115.2 km) | 2,350 | yr |
| HB-232 | Basking time for 329.4 t boost (HB-224 upward $u\ge 1$ from 58.0 km) | 1.623 × 10⁷ | yr |
| HB-233 | Ship-frame proper-time integrated inward glow mean fluence, 1 kg @ 0.999999c ($\varepsilon f_{\text{in}} m c^2 \ln((\gamma_0+1)/2)/(4\pi R^2)$) | 209.9 | J/m² |
| HB-234 | Ship-frame proper-time integrated inward glow mean fluence, 6,892 kg @ 0.999999c | 1.447 × 10⁶ | J/m² |
| HB-235 | First-millisecond external fluence at 58 km stop, heavy strike, Bound B ($53$ km, 30%/100 s) | 3.717 × 10⁷ | J/m² |
| HB-236 | First-millisecond external fluence at 58 km stop, heavy strike, Bound A ($1$ km, 30%/100 s) | 1.044 × 10¹¹ | J/m² |
| HB-237 | First-millisecond external fluence at 115 km stop, 1 kg @ 0.999999c, Bound B ($110$ km, 30%/100 s) | 1,252 | J/m² |
| HB-238 | First-millisecond external fluence at 115 km stop, 1 kg @ 0.999999c, Bound A ($1$ km, 30%/100 s) | 1.515 × 10⁷ | J/m² |
| HB-239 | Idealized instantaneous 0.99c escape ship-frame integrated external fluence, heavy strike, Bound B ($53$ km, 30%/100 s) | 3.336 × 10⁴ | J/m² |
| HB-240 | Idealized instantaneous 0.99c escape ship-frame integrated external fluence, heavy strike, Bound A ($1$ km, 30%/100 s) | 1.768 × 10⁶ | J/m² |
