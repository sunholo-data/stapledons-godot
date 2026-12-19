# R3-LOOP-SALVATION-BILLIARDS: what can really save Earth from the rogue black hole

**Status:** Planned (design only; nothing built). Mark asked (attended, 2026-12-19), after strikes were shown unable to deflect the hole: *"and is this a viable route to solving the bloack hole collision?"*, then *"cool - yeah write this up"*. The route he was shown was gravitational billiards: nudge a rogue planet or brown dwarf centuries ahead so it swings close past the hole. Also covered: moving Earth by repeated asteroid flybys (Korycansky, Laughlin & Adams 2001), and, for comparison, moving the Sun. **The physics changed the answer** (summary below): billiards works as mechanics but has no ball to play with, and an integration shows the hole is far less dangerous than the kernel's formula says, so smaller and different levers are enough.
**Release:** R3, a slice of [R3-LOOP-LAB](loop-lab.md) (D-185: new rules go into the `sim/loop/` kernel and the TUI first). It refines the salvation paths drafted in the galactic web (stapledons-design PR #68, `features/next/galactic-web.md` §9) and gives `earth-fate-home.md` §2 rule 4 ("shifted by any partial counter the black hole progress") its physics. No new roadmap row.
**Priority:** P1 for the pass outcome (§3.4, SB3): the kernel's fate rule is wrong by a large factor today. P2 for the paths.

**Implements** (`sunholo-data/stapledons-design` at `b5efb7a`; galactic-web at PR #68's branch `design/contact-and-landing`):
- [vision/premise-and-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/premise-and-loop.md) §1 (`:19-46`: the hole, OGLE-2011-BLG-0462 at 45 km/s, the tidal-kick table at `:27-37` and its "impulse approximation" label, "Why saving Earth is very hard" at `:39`), §2 (`:48-66`: the clocks; `:62` "at 12 km/s ... the approximation fails and the table must be recomputed by integration"), §3 (`:69-87`: "Saving Earth is a goal, not the goal", "meant to be very hard", the six paths, "come back to find Earth solved it without you", "What you build changes the odds"), §5 (`:97-105`: selection).
- [features/future/earth-fate-home.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/earth-fate-home.md) R1 (`:26`), §2 (`:63-93`; rule 1 "Saved, only if a salvation path completed", rule 4 "the pass distance q (a hidden world-gen draw from the seed, shifted by any partial counter the black hole progress)", the light gate `shown_fate`), §4b (`:133-155`: Roche limits of Earth at the hole), OQ1, OQ2 ("the loop varies q").
- [features/next/galactic-web.md](https://github.com/sunholo-data/stapledons-design/blob/design/contact-and-landing/features/next/galactic-web.md) §9.2 (six rules for paths: "Earth aims only at plans it has heard", the light-cone deadline `t_hear ≤ N − B − R`, "the ship cannot push anything big", "Earth solved it without you" by the same machinery), §9.3.1–§9.3.3, §9.4, OQ-W20, OQ-W21 (Caplan unchecked), OQ-W23 (the beaming technique), OQ-W25, OQ-W26 (slow hole). §11 below says where this doc agrees and where it corrects it.
- [vision/design-decisions.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/design-decisions.md) 2025-12-06 "Earth's doom is A goal, not THE goal" (`:353-361`); 2026-10-06 "The Player Brings the News" (`:1330-1339`); 2026-10-27 "Bubbles Form Only in an Ergosphere" (`:1586-1594`). [physics/higgs-bubble.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/higgs-bubble.md) §10 and HB-90 (`:676`, hover power m_eff a c: the bubble cannot push).
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6; [lore/archive/README.md](https://github.com/sunholo-data/stapledons-design/blob/main/lore/archive/README.md) (entry format, check ids); `roadmap/r3-signals-and-contact.md:93` (K5, emergent travel: others fly sub-light).
- Ledger (main's charter): D-7, D-21, D-68, D-87, D-185, D-187 ("pure physics based as much as possible"), D-191 (the interworld web), D-192 (the hole in the loop; "Salvation paths and Earth's fate at N are drafted ... for approval"), D-195 (the clocks), D-197 ("keep the physics, always"; a mechanic the physics makes worthless is removed), D-217 (the hole hunt), D-219 (reach from link budgets), D-220 (one mind scale), D-221 (harm inside the light-cone; the 2100 start), D-222 (strikes), D-224 (2026-12-19: no compatibility with old games; a rule change replaces the old rule; the header carries the kernel version and a rules fingerprint; loop row LL-21 removes the existing flags).
- This repo, branch `play/loop-lab` at `1513317e`: `sim/loop/hole.ail:8-25,36-56` (10 M☉, spin 0.9, 45 km/s, on a line through the Sun), `sim/loop/truth.ail:76-88` (`Truth`, `passAu`, `fateDraw`), `:322-372` (`chaoticPassAu` 3 AU, `habitableKick` 0.10, `revealFate`, `passDistanceAu` log-uniform 1–30 AU), `sim/loop/types.ail:127-200` (`Setup`, `difficultyYears`, `canonSetup`, `legacyHoleSetup`), `sim/loop/record.ail:58-68,84-100` (setup ids, the run header), `sim/loop/knowledge.ail:86-87` ("GameState keeps its 42 fields"), `sim/loop/hunt.ail:1-30` (the lone-hole watch); [loop-lab.md](loop-lab.md) §1.7 (`:582-647`: the opening, the measured clocks, the departures); [loop-alien-temperament.md](loop-alien-temperament.md) §1 (the five traits), §3.3 (consensus lag), §4.5 (harm, the causal bound, launchers; D-221, D-222), §8 (versioning pattern); [loop-world-minds.md](loop-world-minds.md) §1.4 (Earth's factions), §3.4 (what the ship beams to Earth), §9 (what worlds do back).
- Packages read (registry cache, read-only): `sunholo/observe` 0.11.0 `encounter.ail` (`tidalKickMs`, `earthKickFraction`; its header already says the impulse approximation fails "at 10 AU and 45 km/s" and slow passes "must be integrated"), `microlens.ail` (OB-236..OB-242: θ_E, passages), `lens.ail` (`solarGmM3S2`); `sunholo/relativity` 0.15.0 (`kinematics.gammaOfBeta`, `schwarzschild.tidalSafeRadius`, `medium.cSI`, `julianYearS`); `sunholo/celestial` 0.7.1 `kepler` (`Vec3`).

**Depends on:** AILANG v1.0.0. SB0–SB5 depend on nothing unbuilt. SB6–SB7 (paths with pieces from the web) need the L3 message queue and world-minds WM1, or record stub events until they land; the temperament base (AM1) for who gives what.

**Estimated LOC:** 2,600–3,400 including tests, the oracle and the package work, over eight headless slices of 60–90 minutes and four attended ones (§9). Planning ranges only.

---

## What the player experiences (for Mark, plain words first)

**First, the honest answer to "is billiards viable?": as physics, yes; in this sky, no.** A planet thrown past the hole really does pull it sideways, and it is a fantastic lever: a Jupiter that swings round the hole at 45 km/s moves it by up to 4 m/s, which is about 5 × 10²⁰ times what a one-tonne slug at half the speed of light does. The catch is finding the ball. A body heavy enough has to be *already* heading for a near-miss with the hole, because nobody can steer a planet by more than a few metres per second. Within the few light-years the hole crosses, the chance that such a body is there is about one in ten million per game, and the real sky's brown-dwarf census already rules out the warm ones. So billiards becomes something the Archive explains, not a path the captain can take (OQ-S2).

**Second, and bigger: the danger is narrower than the game says.** The kernel today uses the premise's back-of-envelope formula, which treats the pass as a quick kick. We integrated the actual pass (the Sun, Earth and a 10-sun hole at 45 km/s, 1,700 runs). A pass beyond about 9 AU barely changes Earth's orbit at all, because the hole goes by slowly enough that Earth's orbit rides it out. Inside about 5 AU Earth is ruined or thrown out; between 5 and 9 AU it depends on the angle and on where Earth is in its year. So saving Earth means **moving the pass out by a few AU, not by ninety**. That turns two paths from fantasy into hard-but-real.

What the captain then does:

- **Learns where the hole will really pass.** The ship's records of the emergence give a rough band. Earth's astrometry narrows it to about an AU after a decade. To know *when* it passes to within days, someone must sit with the hole and transmit, so Earth can time the signal: the ship itself (decades of Earth time spent parked beside the thing that will kill Earth, and a transmitter any listener can hear) or a probe Earth sends.
- **Carries the right knowledge to the right people.** The strongest path is **moving the Sun**: a Caplan-class stellar engine (a mirror swarm that heats one side of the Sun and fires the gas out as a jet) shifts the whole Solar System 4 AU sideways in about 1,200 years of thrust. Earth cannot invent it in time on its own; a megastructure-building civilisation might know how, if the ship finds one, earns its trust, and the answer reaches Sol thousands of years before the pass.
- **Or turns the hole against itself.** The hole spins, and its spin holds more energy than the Sun will emit in its whole life. Matter thrown into the ergosphere can come out faster than it went in (the Penrose process, the same physics that threw the ship home). Throwing about a sixtieth of an Earth mass of rock out one side at half the speed of light pushes the hole aside. Physics allows it; nobody knows how to do it at scale, and anyone who learns it has also learned to make relativistic slugs, the weapon of the dark forest (D-221). Sharing it is a real dilemma.
- **Or helps Earth help itself.** Earth, alone, can do a gentle version of Korycansky's trick: steer a few dozen Kuiper-belt bodies past Earth over ten thousand years to shift *where Earth is in its year* when the hole arrives by a few weeks. It costs little energy and it is cheap enough for Earth after 2100, but it only helps in the middle band (5 to 9 AU), each near-miss risks a world-sterilising collision, and it may cost the Moon.

Every card shows the band the ship believes, the dates Earth must hear by, and who holds each piece; never the truth. Most runs will still fail, and the chronicle shows why: the real pass distance, how far each effort moved it, and what Earth became.

---

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-19. **ALIGNED** (net +10, no pillar negative): go. One note under Choices Are Final, answered in the design (§6.3).

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | A technique sent home starts a project that runs for millennia; sharing the spin lever spreads a weapon for good; a ship that stays as the hole's beacon cannot have those decades back. The outcome card is a forecast from the ship's belief, not a preview of the truth (§6.3), so the pillar's "no branching previews" holds. |
| The Game Doesn't Judge | ++ | +2 | Saving Earth stays "a goal, not the goal". A captain who leaves Earth to its pass, or refuses to spread the spin lever, is not marked down; the chronicle shows the pass, the shift each effort made and what Earth became. |
| Time Has Emotional Weight | ++ | +2 | Every path is a light-cone deadline: Earth must hear the engine by year N − B − R. The ship's request reaches a far world, is debated for decades, and the answer crawls home. A shift made late is worth little: the lever arm shrinks with the time left. |
| The Ship Is Home | + | +1 | Staying at the hole as its beacon is decades of the crew's lives beside Earth's killer; advisors argue it (counsel), the medic for the crew, the analyst for the measurement. |
| Grounded Strangeness | ++ | +2 | Every lever is real physics with its cost on the card: two-body hyperbolas, a Penrose process, a stellar engine, Korycansky's flybys, and the integration that shows the threat is narrower than the folk formula. The one Design technique (the spin lever at scale) is labelled. |
| We Are Not Built For This | + | +1 | Humanity's best realistic contribution is to make Earth sit at the right point of its year, at the risk of losing the Moon. The real tools belong to minds far older than us. |
| **Net** | | **+10** | **Go.** |

**Gate 7 (mechanics and decision quality).**
- *Informed (D-21):* every card shows the ship's q band (and how it was measured), the integrated outcome shares for that band, each piece's holder as the ship knows it, the light-cone dates, and the costs; every number is a View field. Nothing on a card reads the truth (R12, §6.4).
- *Incommensurable:* ship years parked at the hole (and a transmitter heard by listeners, D-221) against far contacts that might hold techniques; the spin lever's rescue against spreading relativistic-slug capability; phase timing's cheap help against collision and Moon risk; Earth centuries of build against the lever arm lost.
- *Situational:* the right path flips with q (phase timing only matters for 5–9 AU; inside 5 AU only a large shift helps), with N (Caplan needs ~1,200 years of thrust plus the build, so it closes late on Harshest), with which civilisations exist near Sol, and with their temperament (a wary world will not hand over a weapon).
- *No dominant path:* the Sun engine is strongest but needs a rare technique heard early; the spin lever works at any q but is Design-rare and dual-use; phase timing is always available to Earth but rarely sufficient; billiards is closed and says why. The guardrails (§8) measure dominant and dead paths; nothing is tuned to a completion rate.
- *Three-layer playtesting:* pathology guardrails (`make loop-salvation-guard`, §8), the persona sweep (Earth-Tethered against Beacon-Sprinter: does staying home pay?), and think-aloud TUI runs (SB-A1).
- *Diegetic AI pacing:* no director. The Archive explains the physics from check values; crew words are recorded inputs (D-7) with pure fallbacks.

---

## Problem

1. **The fate rule is far too harsh.** `revealFate` (`truth.ail:343-367`) applies `earthKickFraction` (the impulse kick 2GMa/(q²V)) at 45 km/s: ejection at a kick ≥ 10 % (q < 11.5 AU), scorched out to 30 AU. With q log-uniform on 1–30 AU, about 32 % of seeds are chaotic, 40 % ejected and 28 % scorched (`loop-lab.md:619`). The package's own header (`encounter.ail:22-28`) says this fails at 10 AU and 45 km/s. Integrated, a pass beyond about 9 AU leaves Earth's eccentricity under 0.03 in every run (§3.4). So the game's threat is mis-sized by a factor of about four in distance.
2. **No salvation path exists.** `revealFate` always says "No way to save Earth had been completed before the pass" (`truth.ail:366`). D-192 asked for paths drafted for approval; galactic-web §9 drafted them with impulse-approximation numbers (a 90 AU shift, 10³² N·s) that this doc corrects.
3. **The numbers in the conversation need correcting.** The billiards estimate in the attended session assumed a 7 M☉ hole (the kernel's is 10), treated the Roche limit for a rigid body as the limit for a gas giant, counted the largest slingshot impulse in a direction that does not move the pass, and costed the steering of a Jupiter as if it were already on a near-miss. Each is recomputed in §3.
4. **The clocks are stated three ways.** Premise §2 (`:53`) says Standard 100,000 years; premise §8 (`:124`) and earth-fate-home R1 say Gentle 24,000 / Standard 16,000 / Hard 10,000; the kernel says Standard 24,000 / Hard 16,000 / Harshest 10,000. §2 states which is current.

## Goals and non-goals

**Goals.**
1. Every lever costed with recomputed, sourced numbers (§3), and a feasibility tier for each.
2. The pass outcome from integration, not the impulse formula (§3.4), as a package table with check values; a q law that keeps the doom real (OQ-S1).
3. Paths a captain can actually work on (§4–§5): move the Sun (Caplan-class), the spin lever, Earth's phase timing; the measurement and beacon pieces; partial progress that moves q or Earth's phase.
4. The game model (§6): hidden pass geometry in `Truth`, the ship's track knowledge in `Knowledge`, the new rules replacing the old ones outright (D-224), GameState at 42 fields, integer maths, firewall R12.

**Non-goals.**
- Billiards against the hole as a playable path (closed by physics, §3.3; OQ-S2). It stays as Archive content.
- Cancelling the kick by engines on Earth (§3.6: a solar year of energy in a few years; galactic-web §9.3.2 already says so), evacuation and the Sargasso path (galactic-web §9.3.4–§9.5; untouched).
- Other species' bubble ships (K5, galactic-web OQ-W16): not needed; every builder here flies sub-light.
- The giant planets' long aftermath (§3.4, finding 3): recorded for the epilogue, not modelled in play.

---

## Design

### 1. The model on one page

| Piece | Rule | Label | § |
|---|---|---|---|
| The hole | 10 M☉, 45 km/s at infinity, spin 0.9 (`hole.ail`); the pass is a Sun–hole hyperbola with μ = G(M☉ + M_h), a_h = μ/V² = 4.82 AU | kernel canon; physics | 3.1 |
| Pass geometry (truth) | q, plus orientation o (16 directions) and Earth's phase at the pass φ (16 phases), keyed per seed | q law: Design (OQ-S1); o, φ: isotropic/uniform | 6.1 |
| Outcome | a pinned table from integration: (q, o, φ) → Earth bound/unbound, e, Δa/a; tiers by Design thresholds | physics (integration); thresholds Design | 3.4 |
| What moves q | an impact-parameter shift Δb, applied along the ship's best estimate of b; q_eff = periapsis(b + Δb) | physics (angular momentum, r Δv⊥ = V Δb) | 3.2 |
| Levers | Sun engine Δb = ½ a t² (a ≈ 10⁻⁹ m/s²); spin lever Δb = (p/M) × lever; phase timing Δφ from Earth's Δv; billiards closed | physics; techniques Design | 3.3, 3.5–3.7 |
| Ship's knowledge | a band on b and on the pass epoch: emergence records, Earth's astrometry, beacon ranging | instrument physics; σ formulas Design | 3.8, 6.2 |
| Pieces and dates | galactic-web §9.2's rules: Earth builds only what it has heard; `t_hear ≤ N − B − R` | canon (PR #68) | 4 |
| Who helps | techniques from worlds by age and the five traits (D-220); dual-use gating for the spin lever | Design | 4 |
| Rules | each slice replaces the old rule outright (D-224: no compatibility with old games); the run header's kernel version and rules fingerprint name the rule set | — | 6.5 |

### 2. Which clock is current

| Source | Levels (Earth years) | Date, ruling | Status |
|---|---|---|---|
| Kernel `types.ail:177-182`, `record.ail:60-62` | Standard **24,000**, Hard **16,000**, Harshest **10,000** (`canon-*`) | **D-195**, Mark attended 2026-12-15: "I favour epicness if it makes sense but 24k years is still epic"; D-192 ("10,000 to 24,000") | **Current.** |
| Premise §8 (`:124`), earth-fate-home R1 / OQ1 (`:26`, `:195`) | Gentle 24,000, Standard 16,000, Hard 10,000 | D-87 (2026-10-19) | The same three clocks under the first labels; kept today as `hole-gentle/-standard/-hard` (`types.legacyHoleSetup`); under D-224 those legacy ids go with loop row LL-21. |
| Premise §2 (`:53`, `:61`) | Standard 100,000 with a slow hole (12 km/s, 4 ly); Hard 50,000, Gentle 200,000 proposed | Mark 2026-11-12 | **Superseded for the loop by D-195** ("not the premise's 100,000; the premise is to be brought into line"). Design PR sunholo-data/stapledons-design#70 does that; it is **open**. `loop-lab.md:638` keeps 100,000 at 12 km/s as the pure option. |

This doc uses 24,000 / 16,000 / 10,000 at 45 km/s (hole 3.60 / 2.40 / 1.50 ly out at emergence). §3.4 also checks 12 km/s: the outcome bands barely move.

### 3. The physics

Constants: G M☉ = 1.3271244 × 10²⁰ m³ s⁻² and L☉ = 3.828 × 10²⁶ W (IAU 2015 B3, V20); M_h = 10 M☉ = 1.988 × 10³¹ kg (`hole.ail:8`); Jupiter 1.89813 × 10²⁷ kg, 1,326 kg/m³, 69,911 km (V22); Earth 5.9722 × 10²⁴ kg, 29.78 km/s, e = 0.0167 (V22). The Sun's output is 1.208 × 10³⁴ J a year; Earth intercepts 1.735 × 10¹⁷ W (π R⊕² × 1,361 W/m²), 5.48 × 10²⁴ J a year. Every number here was recomputed by a throwaway spike (Python, scratch, not committed); SB0 turns it into the oracle.

#### 3.1 The pass is a hyperbola, and the lever is the impact parameter

The Sun and the hole meet on a hyperbola (Wikipedia, "Hyperbolic trajectory", V17): a = −μ/V², e = √(1 + b²/a²), periapsis r_p = √(a² + b²) − |a|, turning angle δ = 2 arcsin(1/e). With μ = 11 G M☉ and V = 45 km/s, |a| = a_h = **4.82 AU**, so b = √(q² + 2 a_h q):

| q (AU) | 2 | 3 | 5 | 7 | 8 | 9 | 10 | 11.5 | 20 | 30 |
|---|---|---|---|---|---|---|---|---|---|---|
| b (AU) | 4.82 | 6.16 | 8.56 | 10.79 | 11.88 | 12.95 | 14.01 | 15.59 | 24.35 | 34.48 |
| turn δ | 90° | 76° | 59° | 48° | 44° | 41° | 38° | 34° | 22° | 16° |
| speed at periapsis (km/s) | 109 | 92 | 77 | 69 | 67 | 65 | 63 | 61 | 55 | 52 |
| impulse kick (kernel) | 331 % | 147 % | 53 % | 27 % | 21 % | 16 % | 13 % | 10.0 % | 3.3 % | 1.5 % |

Two corrections follow. The pass is not a straight line (the hole turns by 16–76° round the Sun), and the speed at the pass is 50–90 km/s, not 45. And what a push changes is b: a sideways Δv⊥ applied at distance r gives r Δv⊥ = V Δb (angular momentum), so **Δb = Δv⊥ × (time left to the pass)**, and q_eff follows from b. Since dq/db = b/(q + a_h) < 1, a shift in b moves q by less near the Sun.

**Direction matters.** Δb is a vector in the plane across the hole's path. Aimed along the current b, a shift of |b(q') − b(q)| does it. Blind (the direction of b unknown), the worst case needs |Δb| ≥ b(q') + b(q). That is why the measurement pieces exist (§3.8).

| Shift (q → 9 AU, aimed) | from 2 | from 3 | from 4 | from 5 | from 6 | from 7 | from 8 |
|---|---|---|---|---|---|---|---|
| Δb aimed (AU) | 8.12 | 6.79 | 5.56 | 4.39 | 3.26 | 2.16 | 1.07 |
| Δb blind (AU) | 17.8 | 19.1 | 20.3 | 21.5 | 22.6 | 23.7 | 24.8 |

#### 3.2 Lever arms against the clock

Δv⊥ needed for Δb = 4.39 AU (q 5 → 9), by when it is applied:

| Applied with this long left | 24,000 yr (Standard, at once) | 16,000 | 10,000 | 5,000 | 1,000 | 100 |
|---|---|---|---|---|---|---|
| Δv⊥ on the hole (m/s) | 0.87 | 1.30 | 2.09 | 4.17 | 20.9 | 209 |
| impulse on 10 M☉ (N·s) | 1.7 × 10³¹ | 2.6 × 10³¹ | 4.2 × 10³¹ | 8.3 × 10³¹ | 4.2 × 10³² | 4.2 × 10³³ |

The bill doubles each time the time left halves (galactic-web §9.3.3 says the same). The 10,000-year sum the session used, 0.474 m/s per AU, is right; what changes is how many AU are needed (4, not 90; §3.4).

#### 3.3 Momentum per joule, and every push

| Lever | Momentum per joule | For 1.7 × 10³¹ N·s (q 5 → 9 at once, Standard) | Tier |
|---|---|---|---|
| Photons (a beam, a light sail) | 1/c = 3.3 × 10⁻⁹ s/m | 5.2 × 10³⁹ J: 430,000 years of the Sun's output | T0 |
| Relativistic slugs, 1 t at 0.5 c (D-222's salvo unit) | γβ/((γ − 1)c) = 3.73/c | p = 1.731 × 10¹¹ N·s and E = 1.390 × 10¹⁹ J each; **1.0 × 10²⁰ slugs, 1.4 × 10³⁹ J** (115,000 years of the Sun) | T0 |
| Slow ejecta at w (a rocket at the hole) | 2/w | w = 10 km/s: 1.7 × 10²⁷ kg thrown (0.9 Jupiter), 8.6 × 10³⁴ J; w = 1,000 km/s: 1.7 × 10²⁵ kg (2.9 Earths), 8.6 × 10³⁶ J (710 years of the Sun) | T0 (the mass, hauled light-years) |
| Gravity tractor (a mass hovering by the hole) | as slow ejecta: the tractor's thrust carries the whole impulse (Lu & Love 2005: thrust "to balance the gravitational attraction", V21) | the same mass and energy | T0 |
| The bubble ship | F·c of power (HB-90, `higgs-bubble.md:676`) | 1 kN costs 300 GW | T0 |
| **Billiards** (a body swung past the hole) | not a push: the body's own momentum is turned | up to (m/M) v_rel sideways; see below | **T0 by availability** |
| **The spin lever** (Penrose throws) | as 0.5 c slugs, but the energy comes from the hole's spin | **1.0 × 10²³ kg** (1.7 % of an Earth mass) at 0.5 c; 1.4 × 10³⁹ J, which is 5 × 10⁻⁹ of the spin energy (2.7 × 10⁴⁷ J at a* = 0.9) | **T2** (physics allows; technique Design) |

Correction to the session: relativistic slugs are not the *least* momentum per joule. Photons are worse (by 3.7×); slugs are worse than slow ejecta by about c/w. The corrected slug count for the session's sum (1 AU in 10,000 years, no focusing) on the kernel's 10 M☉ hole is 5.4 × 10¹⁹ slugs and 7.6 × 10³⁸ J, 63,000 years of the Sun (on 7 M☉: 3.9 × 10¹⁹, 5.4 × 10³⁸ J, 44,500 years, as the session had).

**Billiards, worked.** A body of mass m passing the hole at relative speed v_rel and impact parameter b_b turns by δ_b = 2 arctan(G M/(b_b v_rel²)) (V17: μ = b v∞² tan(δ/2)). The hole recoils by (m/(M + m)) |Δv_rel|, with |Δv_rel| = 2 v_rel sin(δ_b/2). Along the body's incoming direction the recoil is (m/M) v_rel (1 − cos δ_b); across it, (m/M) v_rel sin δ_b. A body at rest near the Sun meets the hole head-on, so only the cross part moves the pass, and it is largest at **δ_b = 90°: Δv⊥ = (m/M) v_rel**. The session's 2 (m/M) v_rel is the back-scatter (δ_b = 180°), which only slows the hole and changes its arrival date, not q.

| | 10 M☉ (kernel) | 7.1 M☉ (Sahu et al. 2022, V18) |
|---|---|---|
| Jupiter m/M | 9.55 × 10⁻⁵ | 1.34 × 10⁻⁴ |
| Δv⊥ at 45 km/s / 100 km/s (δ_b = 90°) | 4.30 / 9.55 m/s | 6.05 / 13.4 m/s |
| back-scatter 2 (m/M) v_rel at 45 / 100 km/s | 8.59 / 19.1 m/s | 12.1 / 26.9 m/s |
| b_b for δ_b = 90° at 45 km/s, and its periapsis | 4.38 AU, 1.82 AU | 3.11 AU, 1.29 AU |
| Roche limit, Jupiter's density: rigid 1.26 (3M/4πρ)^⅓ / fluid 2.44 (…)^⅓ (V16) | 1.93 × 10⁹ / 3.73 × 10⁹ m | 1.72 × 10⁹ / 3.33 × 10⁹ m |

The session's 1.7 × 10⁹ m is the rigid limit for 7 M☉; a gas giant is fluid, so the limit is about twice that. **The optimum swing passes at about 1.8 AU, 70 times outside the fluid limit**, so disruption never arises for the useful case. (A swing inside the limit would shred the body: roughly half the debris stays bound to the hole, Rees 1988 via V16; that debris would later accrete, a bright source that is not wanted 1 ly from Sol.) The optimum is also forgiving: sin δ_b ≥ 0.94 for δ_b in 70–110°, so b_b to about ±1 AU is enough.

**So one Jupiter at 45 km/s, swung at the hole 1 ly out, gives Δb = 4.3 m/s × 6,660 yr = 6.0 AU: enough to take a 5 AU pass to 9.** The lever is magnificent: the momentum delivered is v_rel/u times the momentum spent steering the body by u.

**But there is no ball.** The steering u that anyone can give a planet is metres per second (a Jupiter at 10 m/s, with 19 km/s ejecta, is 10²⁴ kg thrown and 1.8 × 10³² J, fifteen years of the Sun). A body steered by u from time t onward can fix a natural miss of D = u t. The expected number of bodies heavy enough whose natural course passes within D of the hole during the clock is ∫ n(≥ m_needed) π D² v_rel dt, with:
- brown dwarfs: n_BD = 0.026 pc⁻³ (540 objects within 10 pc, Reylé et al. 2021, V9; star-to-brown-dwarf ratio 4:1, Kirkpatrick et al. 2024, V8); the 20-pc census alone lists 525 L, T and Y dwarfs, 0.016 pc⁻³ (Kirkpatrick et al. 2021, V7);
- rogue planets of ≥ 1 Jupiter mass: 0.027 per star by Sumi et al. 2023's mass function (V6; integrated by the spike), 0.0028 pc⁻³; Mróz et al. 2017's 95 % limit is 0.25 per main-sequence star (V5).

| Steering u (m/s) | 1 | 10 | 100 | 1,000 | 10,000 |
|---|---|---|---|---|---|
| Expected usable bodies, Standard (24,000 yr) | 2 × 10⁻¹¹ | 2 × 10⁻⁹ | **2 × 10⁻⁷** | 2 × 10⁻⁵ | 2 × 10⁻³ |
| Harshest (10,000 yr) | 1.5 × 10⁻¹² | 1.5 × 10⁻¹⁰ | 1.5 × 10⁻⁸ | 1.5 × 10⁻⁶ | 1.5 × 10⁻⁴ |

(The count hardly depends on Δb, because brown dwarfs, the bulk, are all heavy enough.) The session's 0.06 m/s steering assumed a natural miss of 1.7 × 10⁹ m, a coincidence of about 3 × 10⁻¹⁶. And the measured sky makes it worse: no brown dwarf is known within the 3.6 ly the hole crosses (the nearest cold one, WISE 0855−0714, is 2.2 pc away, 3–10 Jupiter masses at 225–260 K, Luhman 2014, V11), and the 20-pc census is complete except for types ≥ T8 below 600 K (V7). Only a cold rogue planet could still hide there. **Verdict: billiards is real physics with no ball on the table; closed (OQ-S2).** The analogue that *does* work is Earth-side: the keyhole idea (Lu & Love 2005, V21: before Apophis's 2029 close approach "a deflection Δv of only ~10⁻⁶ m/s ... would prevent a later impact") and Korycansky's flybys (§3.6), where the balls exist.

**Finding a ball, for completeness.** A ≥ 1 Jupiter-mass body 1 ly out has θ_E = √(8.144 × 9.55 × 10⁻⁴ × 3,262) = 5.0 mas (OB-236), so the hole hunt's watch (`hunt.ail`; observe `microlens`) would see it shift background stars; a brown dwarf there would be a bright infrared source (WISE-class). The Archive can say both when it explains why the table is empty.

#### 3.4 How far the pass must move: integration, not the impulse formula

The spike integrated a massless Earth round the Sun with the hole on its exact two-body hyperbola, from 400 AU before the pass to 400 AU after (RK4, heliocentric with the indirect term), at 45 km/s for q = 2–30 AU, 16 random orientations × 8 phases of Earth each (1,664 runs). Controls: with no hole, Earth's orbit holds to 5 × 10⁻⁹; at 300 and 1,000 km/s the result matches the impulse formula (median e = 0.030 for an impulse kick of 2.0 %, max e 0.013 for 0.6 %, of order 2Δv/v, as an impulsive kick should give). The tiers use Design thresholds: *ruined* e ≥ 0.2 or |Δa/a| ≥ 10 %; *scorched* e ≥ 0.07 or |Δa/a| ≥ 2 % (0.07 is just above Earth's largest eccentricity of the last 250 Myr, 0.0679, Milankovitch cycles via Laskar, V23); *unharmed* otherwise.

| q (AU) | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11.5 | 15 | 20 | 30 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| unbound (ejected or captured) | 0.59 | 0.25 | 0.17 | 0.01 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| ruined | 0.41 | 0.64 | 0.64 | 0.69 | 0.30 | 0.05 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| scorched | 0 | 0.09 | 0.18 | 0.21 | 0.27 | 0.59 | 0.13 | 0 | 0 | 0 | 0 | 0 | 0 |
| unharmed | 0 | 0.02 | 0.01 | 0.09 | 0.42 | 0.36 | 0.87 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| median e after (bound runs) | 0.66 | 0.37 | 0.33 | 0.31 | 0.089 | 0.105 | 0.023 | 0.012 | 0.006 | 0.0034 | 0.0007 | 0.0004 | 0.0001 |
| kernel today (impulse, 10 % rule) | chaotic | chaotic | ejected | ejected | ejected | ejected | ejected | ejected | ejected | scorched | scorched | scorched | scorched |

(6 and 7 AU are not monotonic: 16 orientations is a small sample; SB2's table uses 16 × 16 and a finer q grid.) At the premise's slow hole (12 km/s; 160 runs) the bands barely move: unharmed 0.25 at 5 AU, 1.00 from 8 AU.

Findings:
1. **The danger zone is q ≲ 8–9 AU**, not 30. The impulse formula overstates the damage beyond ~8 AU by orders of magnitude at 45 km/s: at 11.5 AU it says a 10 % kick; integrated, e changes by 0.003. The pass takes longer than Earth's year, so the orbit averages the tide away (Heggie & Rasio 1996, V24: secular effects fall as a power law in periastron, the non-secular quadrupole part exponentially).
2. **Earth's phase matters in the middle band.** Taking the best of 8 phases instead of the median, the share of orientations left unharmed goes from 0.06 to 0.25 at 5 AU, 0.38 to 0.63 at 6 AU and 0.31 to 0.50 at 7 AU; at 3–4 AU only 0.13–0.19 have any safe phase, and from 8 AU nearly all do. That is the lever of §3.7.
3. **The giant planets are scrambled by any pass inside 30 AU.** The same spike with a test body at Jupiter's 5.2 AU: median e after 0.77 at 8 AU, 0.50 at 11.5, 0.30 at 20, 0.19 at 30 AU, and 47 %, 22 % and 3 % unbound at 8, 11.5 and 20 AU. Earth's orbit survives a 20 AU pass, but the Solar System does not stay as it was; passing stars already change Earth's long-term orbital evolution through the giant planets (Kaib & Raymond 2024, V25). What that does to Earth over a million years needs a full N-body run and a literature check (SB-A3); until then it is epilogue material, not play (OQ-S6).

Consequence for the game: with q log-uniform on 1–30 AU (`truth.ail:369-372`), about 35 % of seeds would leave Earth's orbit unharmed with no salvation at all, which contradicts canon's doom. OQ-S1 proposes drawing q where the doom is real.

#### 3.5 Move the Sun

A thrust on the Sun of acceleration a for a run time R moves it (and its planets, which follow: 10⁻⁹ m/s² is 1.7 × 10⁻⁷ of the Sun's pull on Earth) by ½ a R² sideways, which is Δb directly.

| Engine | a (m/s²) | Shift in 1,000 / 10,000 / 20,000 yr | Time for 4.4 AU / 8.1 AU | Tier |
|---|---|---|---|---|
| Shkadov (mirror: half the Sun's light one way) | 6.4 × 10⁻¹³ (Wikipedia "Stellar engine": thrust 1.28 × 10¹⁸ N, 20 m/s after 1 Myr; V3) | 0.002 / 0.2 / 0.9 AU | 45,000 / 61,000 yr | T0 for this |
| Caplan (mirrors heat the surface; the lifted gas is fused and fired as a jet) | ≈ 10⁻⁹ ("10¹² kg of solar material per second to produce a maximum acceleration of 10⁻⁹ m/s²", Wikipedia; "50 light-years in ... one million years", Centauri Dreams; V3, V4) | 3.3 / 333 / 1,331 AU | **1,150 / 1,560 yr** | **T1** (a stellar-scale mirror swarm) |

The Caplan paper itself (Acta Astronautica 165, 96, 2019) could not be opened (publisher 403, V4); its numbers come from two secondary sources that agree on 10⁻⁹ m/s² and roughly 30–50 ly per Myr, and Wikipedia calls them "rudimentary calculations assuming maximum efficiency". OQ-S4 asks for an attended primary check before SB6 lands. Galactic-web OQ-W21 asked exactly this; the answer is that Caplan-class acceleration is about 1,600 times the light-driven ceiling (6.4 × 10⁻¹³ m/s²), more than galactic-web's whole shortfall of 70–1,700, and with §3.4's smaller shift it is enough in about 1,200 years of thrust. Burning 10¹² kg/s for 1,200 years uses 4 × 10²² kg, 2 × 10⁻⁸ of the Sun.

#### 3.6 Move Earth: Korycansky, Laughlin & Adams 2001

What the paper says (V1, V2; full text read): a Kuiper-belt object or asteroid on an orbit of a ≈ 300 AU passes "close to the leading limb" of Earth, then Jupiter, ferrying orbital energy from Jupiter to Earth; "the Earth must experience roughly one encounter every 6000 years (for an object mass of 10²² g)"; "roughly 10⁶ passages (involving a cumulative flyby mass of approximately 1.5 Earth masses) would be needed to move the Earth out to 1.5 AU" over the Sun's remaining main-sequence life (about 6 Gyr). Each encounter gives up to "2.4 × 10¹² erg gm⁻¹" (10¹² for a rubble pile) at a closest approach near 10⁹ cm (1.6 Earth radii): about 10²⁷ J per encounter for a 10¹⁹ kg body, a change of Earth's speed of about 6 mm/s. Steering: "about 10³⁰ erg" (10²³ J) per encounter, "~10¹⁶ gm of ice" processed; arrival "accuracy of O(10–100) s", "arrival times scheduled to the minute". Risks: a collision "would sterilize the biosphere"; "the Moon will be lost from Earth orbit during this process"; Jupiter moves in by about 0.03 AU.

Against the hole:
- **Undoing the kick** (galactic-web §9.3.2) needs 1–4 km/s on Earth within years: about 2–7 × 10⁵ such encounters. **T0** by flybys; by engines, a solar year of energy (galactic-web's own number). Not a path.
- **Phase timing** (new here). Shift *where Earth is in its year* at the pass. A shift of a quarter orbit over T years needs Δa/a = (2/3)(¼)/T: over 10,000 years, Δa/a = 1.7 × 10⁻⁵, Δv = 0.25 m/s to start and 0.25 m/s to stop (0.5 m/s in all; a half orbit, 1.0 m/s); over 1,000 years, ten times that. Each leg moves 4.4 × 10²⁸ J of orbital energy, about 44 Korycansky encounters; both legs about 90, one every ~110 years for 10,000 years instead of one per 6,000 (so dozens of ferries in parallel). Steering about 9 × 10²⁴ J in all, 28 TW for 10,000 years, 1.6 × 10⁻⁴ of the sunlight Earth intercepts. **T3: within Earth's reach after 2100.** It helps only in the middle band (§3.4 finding 2), needs the pass epoch to days and the orientation (§3.8), and carries Korycansky's risks on every encounter.

#### 3.7 The spin lever: the hole's own energy

The hole's rotational energy is M c² (1 − √((1 + √(1 − a*²))/2)) = **2.7 × 10⁴⁷ J** at a* = 0.9 (with the kernel's spin, `hole.ail:10`), about 2 × 10¹³ years of the Sun's output. In the Penrose process a body that splits in the ergosphere can send one piece out with more energy than the whole had; canon's own throw home is "a Penrose-process slingshot out of the ergosphere" (premise `:14`). Throwing mass out on one side pushes the hole the other way. At 0.5 c the push for q 5 → 9 at Standard is 1.0 × 10²³ kg thrown (2.4 × 10²³ kg at Harshest; 1.8 × 10²³ kg for q 2 → 9), with 1.4–3.3 × 10³⁹ J supplied by the spin. The mass must be fed in: 1.7 % of an Earth mass, hauled from the Sun's Kuiper belt or the hole's own surroundings to 3.6 ly. Galactic-web §9.3.3 proposed one-sided *radiation* (10⁴¹ J); massive ejecta cost 3.7× less energy per momentum and the shift needed is 20–50× smaller, so the technique is the same Design leap at a fraction of the scale. **T2.** Its pure option is the path closed (galactic-web OQ-W23). And it is a mass driver at 0.5 c: the same capability as D-222's strikes.

#### 3.8 Precision, navigation, and who can measure

| What must be known | To what | Why | Who can measure it | Label |
|---|---|---|---|---|
| b (where the hole will pass), for aim | about ±1 AU | aimed shifts are 2–8 AU; blind ones cost 4–20× more (§3.1) | at 3.6 ly, ±1 AU in b is ±0.2 m/s in transverse velocity, a proper motion to 38 µas/yr. Earth's astrometric microlensing once it knows where to look (θ_E = 272 mas at 3.6 ly, OB-236; premise `:44`): Design σ_b ≈ 0.8 AU after a decade | astrometry: physics; σ: Design |
| The pass epoch, for phase timing | ±10 days (the spike sampled phase at 45°: Design until SB2's 16 phases) | the best phase is weeks wide | ±10 days is 3.9 × 10¹⁰ m along the track, 10⁻⁶ of the distance: **only light-time ranging to a transmitter riding with the hole** reaches it (Design: a VLBI-class fix of 10 µas would place it to about 1,600 km at 3.6 ly) | physics; transmitter Design |
| The orientation (which phase is best) | tens of degrees | the best phase depends on it | the same track fit | Design |
| A billiards ball's swing | b_b ±1 AU | sin δ_b ≥ 0.94 over 70–110° | its own transmitter | moot (closed) |

**The transmitter is a piece.** The bubble is closed (galactic-web §9.5: "nobody can leave it, ever", D-11): the ship cannot drop a probe. Either the ship itself rests with the hole and transmits (it already can rest there, `loop-lab.md` §1.7, "The ship rests with the hole as it moves") for the years the fit needs, or Earth sends a sub-light probe (3.6 ly at 0.1 c is 36 years, plus 3.6 years for the light). A transmitter at the hole is an emission that listeners can hear (temperament §4.2): the beacon pays for precision with exposure.

#### 3.9 The key numbers

| Method | What it delivers or needs (Standard, q 5 → 9 unless said) | Tier |
|---|---|---|
| Relativistic slugs (1 t, 0.5 c) | 8.7 × 10⁻²¹ m/s each; 1.0 × 10²⁰ slugs, 1.4 × 10³⁹ J (115,000 yr of the Sun) | T0 |
| Photon push | 5.2 × 10³⁹ J | T0 |
| Slow ejecta / gravity tractor | 1.7 × 10²⁵–10²⁷ kg thrown at the hole; 8.6 × 10³⁴–10³⁶ J | T0 |
| Billiards (Jupiter, 45 km/s, δ_b = 90°) | up to 4.3 m/s per swing, 6 AU from 1 ly out; but 2 × 10⁻⁷ usable bodies per run at u = 100 m/s | T0 (no ball) |
| Spin lever (Penrose throws) | 1.0 × 10²³ kg at 0.5 c; 1.4 × 10³⁹ J from the spin (5 × 10⁻⁹ of it) | T2 (Design technique) |
| Caplan-class Sun engine | 10⁻⁹ m/s²; 4.4 AU in 1,150 yr of thrust | T1 |
| Shkadov thruster | 6.4 × 10⁻¹³ m/s²; 0.2 AU in 10,000 yr | T0 here |
| Earth: undo the kick | 1–4 km/s within years; 10⁵–10⁶ Korycansky encounters | T0 |
| Earth: phase timing (Korycansky ferries) | 0.5–1.0 m/s over 10,000 yr; ~90 encounters; ~9 × 10²⁴ J of steering | T3 (helps only 5–9 AU) |
| The bubble ship pushing | 300 GW per kN | T0 |

Tiers: **T0** closed (more than a millennium of the Sun's output, mass on the scale of planets hauled light-years, or odds below 10⁻⁶ per run); **T1** Kardashev-II construction (a stellar-scale swarm, centuries); **T2** physics allows it, no known technique (Design); **T3** within Earth's reach after 2100 (≤ 10⁻³ of the sunlight Earth intercepts).

### 4. Who does it

#### 4.1 Pieces and their holders

| Path | Pieces (galactic-web §9.2 rule 4) | Holder | What the ship delivers |
|---|---|---|---|
| **Move the Sun** | (1) the track to ±1 AU; (2) the Caplan technique; (3) Earth's build B (Design 1,000–3,000 yr, a mirror swarm) and run R = √(2Δb/a) | (1) Earth's astrometry, or the beacon; (2) a technological world old enough to build at stellar scale (Design: techno age ≥ 2,000 yr) whose curiosity x ≥ 0.5 (D-220 base); a remnant archive may hold a partial piece; (3) Earth | the hole's track; contact and a request; persuasion (the integrated outcome table, §3.4, which tells Earth how little shift it needs) |
| **The spin lever** | (1) the track to ±1 AU; (2) the technique; (3) builders at the hole (sub-light ships, 3.6 ly) and 10²³ kg of feed | (2) a transcended world, or rarely a technological one (galactic-web §9.2's table); **dual-use**: given only by a world with stranger trust t ≥ 0.6 and boldness b ≥ 0.5 (Design), because whoever gives it hands Earth the slug launcher; (3) Earth or a helper within sub-light reach | the request; the decision whether to relay it to others (D-191: a gift of knowledge may be any size) |
| **Phase timing** | (1) the pass epoch to ±10 days and the orientation; (2) the ferry guidance (orbital mechanics: any technological world, or Earth's own); (3) Earth's ferries | (1) **the beacon at the hole** (the ship parked, or Earth's probe); (2) Earth (Korycansky's method is published human work); (3) Earth | staying as the beacon; the measurement |
| **Billiards** | — | — | the Archive's explanation |

Helpers are read from the shared five-trait base (D-220; temperament §1): curiosity x and horizon h raise the chance a world answers a request at all (a long horizon values Earth's long future); stranger trust t and boldness b gate dual-use gifts; cohesion k sets the consensus lag τ = 10^(0.7 + 1.6k) years before it acts (temperament §3.3). A world reaches out only when its appetite toward Earth is positive (temperament §4.3); a fearful one may instead hide or warn (and a world that hears the ship's beacon at the hole is exposed to it).

#### 4.2 Light-delay logistics

The ship carries a request to world W at distance d_W from Sol and hears or beams it at t₁. W answers after τ; its answer reaches Sol at t₁ + τ + d_W; Earth builds for B and runs for R. The path completes only if **t₁ + τ + d_W + B + R ≤ N** (galactic-web rule 2), and partial progress counts (§6.1).

Example, Standard (N = 24,000), q = 5 AU, Caplan: R = 1,150 yr (aimed; blind needs Δb 21.5 AU, R = 2,540 yr), B = 2,000 yr, τ = 50 yr (k = 0.5). Earth must hear by year 20,850; a world 3,000 ly away must be asked by about year 17,800. At Harshest (N = 10,000) Earth must hear by year 6,850, so a world 3,000 ly out must hear the request by about year 3,800, and the ship needs at least 3,000 of those years just to get there. The spin lever's builders need the time to reach the hole as well, and their lever shrinks the later they start (§3.2).

#### 4.3 Earth solved it without you, and Earth in 2100

The voyage starts in 2100 (D-221, provisional). Earth learns of the doom only from the ship (premise `:16`). After that, with no contact at all, Earth can: confirm and fit the track by astrometry (a decade); send a probe to sit with the hole (decades); run Korycansky ferries for phase timing (T3); and compute the integration itself (Earth does not need the Archive to know the danger zone). It cannot build a Caplan engine without the technique, and it cannot invent the spin lever. So "Earth solved it without you" is reachable only when q is already near the edge (7–8 AU, where phase timing alone suffices) or when Earth receives a technique beamed to Sol directly by a world that heard Earth (galactic-web rule 6). Earth's factions read the pieces through world-minds §3.4: a measurement that confirms the hole answers the Doubters (+0.7); a salvation piece lifts the Builders (+0.8).

### 5. Paths as the captain sees them

| Path | Open when (ship's band) | Moves | Partial progress | Fails when |
|---|---|---|---|---|
| Move the Sun | any q | b, by ½ a t_run² along the aim | yes: any run time shifts b | the technique arrives after N − B − R_min; the aim is blind (cost ×2–5); Earth's Builders lose to the Leavers |
| Spin lever | any q | b, by (thrown momentum/M) × time left | yes | no technique (most runs); feed or builders too late; the technique spreads as a weapon |
| Phase timing | 5–9 AU useful, the card says so | Earth's phase φ | yes (phase steps) | no beacon (epoch unknown); a ferry hits Earth (Design chance per encounter, labelled); q too small |
| Billiards | never | — | — | Archive only |

The card is visual first (standing order 2026-10-28): the hole's band as a ring on a small diagram of the Solar System, the shift each effort has made as an arrow, the outcome shares as four coloured segments (unharmed, scorched, ruined, unbound), the deadline as a bar. Words last.

### 6. Game model

#### 6.1 Truth: the pass and the progress

Inside `Truth` (`truth.ail:76-88`), not GameState, one new field `pass: PassTruth` replacing `passAu` (D-224: the old rule goes):

```
PassTruth = { qMilliAu: int, orient: int, phase: int, fateDraw: int,
              dbMilliAu: int, dPhase: int, events: [PassEvent] }
```

- `qMilliAu` keyed per seed by the new law (OQ-S1: log-uniform on [2, 8] AU, Design), drawn in its own domain (`0x70617373` "pass"); `passDistanceAu` and its 1–30 AU law are removed.
- `orient` in 0..15 and `phase` in 0..15: keyed uniforms (isotropic directions and Earth's phase are what physics gives for an unaimed hole); the same 16 orientations the table was integrated with.
- `dbMilliAu` (the signed shift along the true b achieved so far, from committed path events) and `dPhase` (phase steps achieved): committed only at events, like world-minds' commits. A shift applied along the ship's *estimated* direction contributes its projection on the true one, so an aim error costs what it should.
- Fate at N: q_eff from b_true + Δb (integer isqrt on milli-AU, b = √(q² + 2 a_h q)), then the table cell (q_eff interpolated between grid rows, `orient`, (`phase` + `dPhase`) mod 16) → unbound / ruined / scorched / unharmed. Unharmed with a completed path is **Saved** (earth-fate rule 1). Unharmed with no path is **Spared**: the geometry was kind (OQ-S1; about 15 % of seeds under a log-uniform 2–8 AU law, by the spike's shares). It is physics, not salvation, so it is not called Saved; it shows the saved pool and the chronicle says no path was needed. Unbound is ejected or captured by `fateDraw` as today; ruined and scorched map to scorched (one pool, earth-fate OQ5's pattern).

#### 6.2 Knowledge: what the ship knows of the track

Inside `Knowledge` (`knowledge.ail:87`), the ship's own records, one field `track: TrackRecord`: σ_b and σ_epoch in integers, updated only from events the ship witnessed or heard (its emergence records; Earth's reports at light delay; its own ranging while parked). Design σ: emergence σ_b = 50 % of b's prior range, no epoch; astrometry σ_b = 0.8 AU after 10 years of Earth's fit (heard at Sol + d); beacon ranging σ_b = 0.05 AU and σ_epoch = 1 day after 2 years. The View shows the band [b̂ − 2σ, b̂ + 2σ] and the outcome shares averaged over the band through the public table. The centre b̂ is a keyed draw around the truth with σ (so two twin truths with the same records give the same View: the draw is keyed on the records, not on q).

#### 6.3 The outcome card is a forecast, not a preview

The shares on the card are the public physics (the table) applied to the ship's band, never to the truth. With a wide band they stay vague; the beacon sharpens them. That is the informed choice D-21 asks for and not the "branching preview" Choices Are Final forbids: the truth can sit anywhere in the band.

#### 6.4 Firewall rule R12 (or the next free number)

No module but `truth.ail` and `step.ail` reads `PassTruth` or names `qMilliAu`, `orient`, `phase`, `dbMilliAu`, `dPhase`; the View, screens, counsel and the Archive read `Knowledge.track` and the public table only; the Archive's replies may not name q (extend `truth.secretPhrases`). Controls: a mutant View that reads `pass.orient`, a counsel line that quotes q, a card computed from the truth's q instead of the band: each must fail `make loop-firewall`. Twin truths differing only in `pass` with identical records give identical Views (`loop-test passHides`, extending `holeHidesPass`).

#### 6.5 Rules, state and the VM

- **No versioning (D-224, Mark, 2026-12-19).** The loop lab keeps no compatibility with old games: each slice's rule replaces the old one. SB3 deletes the impulse fate rule, `passDistanceAu`'s 1–30 AU law and `chaoticPassAu`/`habitableKick` as fate inputs; SB6 adds the paths to the current rules. There is no `Setup.salvationRules` and no `"salvation"` header key. What stays: determinism (the same seed and inputs give a byte-identical game); replay of runs recorded on the current kernel, named by the header's kernel version and rules fingerprint; and switches that are real player choices or ruled gates (the difficulty is one; nothing here adds another).
- **GameState stays at 42 fields** (`knowledge.ail:86`, the VM register limit): everything is in `Truth` and `Knowledge`.
- **Strict VM, integers.** q, b and Δb in milli-AU (int64), b by integer Newton isqrt; outcome cells as ppm ints; interpolation in integers; the Caplan shift as a pinned integer table of ½ a t² per decade; the spin lever's Δb as (thrown kg × 1,731 / M) × years in milli-AU with stepwise division. No float enters `revealFate`. `make strict` and `make parity` cover the new code.

#### 6.6 The package first (gate 3)

| Package | Version | New exports | Check values |
|---|---|---|---|
| `sunholo/observe` `encounter` | 0.12.0 | `hyperbolaA(muM3S2, vInfMs)`, `impactFromPeri(muM3S2, vInfMs, periM)`, `periFromImpact(...)`, `turnAngleRad(...)`, `periSpeedMs(...)`, `slingshotDvPerpMs(massRatio, vRelMs, impactM, muM3S2)`, `leverShiftM(dvPerpMs, yearsLeft)`, `rocheRigidM(massKg, rhoKgM3)`, `rocheFluidM(...)`, `phaseShiftDvMs(orbitFraction, years, orbitSpeedMs)`, `spinEnergyJ(massKg, spinA)`, `momentumPerJouleSlug(beta)` | SB-1..SB-16 |
| `sunholo/celestial` `flyby` (new module) | 0.8.0 | `integratePass(gmSun, massRatio, vInf, periM, orient, phase) -> PassOutcome` (RK4, the spike's scheme, pure); a tool that writes the table | SB-17..SB-20 (rows against the oracle) |
| `sunholo/observe` `encounter` data | 0.12.0 | `earthPassTable() -> [[[PassCell]]]` (q grid 2–12 AU at 0.25 AU plus 15, 20, 30; 16 × 16), pinned from celestial's tool, with a test that regenerates 8 cells | SB-17..SB-20 |
| `sunholo/relativity` | unchanged | `kinematics.gammaOfBeta` for the slug and spin-lever energies | — |

Publishing sunholo packages is a standing approval (memory: "Publish standing approval"); each goes with tests, CHANGELOG, `[release] kind` and `ailang pkg quality` with no gates. The kernel then pins them.

### 7. Check values (SB; free ids, checked in both repos)

Units SI unless stated; the hole 10 M☉ = 1.98841 × 10³¹ kg; tolerance 0.1 % for closed forms unless stated.

| Id | Quantity | Value |
|---|---|---|
| SB-1 | 1 t at 0.5 c: momentum, energy | 1.7309 × 10¹¹ N·s; 1.3904 × 10¹⁹ J |
| SB-2 | Δv on the hole per slug | 8.705 × 10⁻²¹ m/s (7.1 M☉: 1.226 × 10⁻²⁰) |
| SB-3 | 1 AU in 10,000 yr; slugs and energy for it (10 M☉) | 0.4740 m/s; 5.446 × 10¹⁹; 7.572 × 10³⁸ J (62,679 yr of L☉) |
| SB-4 | momentum per joule: photon, 0.5 c slug, 10 km/s ejecta | 3.336 × 10⁻⁹; 1.245 × 10⁻⁸; 2.0 × 10⁻⁴ s/m |
| SB-5 | Sun–hole a_h at 45 km/s | 4.82 AU |
| SB-6 | b(q) at q = 5, 9, 11.5 AU | 8.56, 12.95, 15.59 AU |
| SB-7 | turn angle and periapsis speed at q = 10 AU | 38.0°; 63.1 km/s |
| SB-8 | Δb aimed, q 5 → 9; blind | 4.39 AU; 21.5 AU |
| SB-9 | Δv⊥ for SB-8 with 24,000 / 10,000 / 1,000 yr left | 0.869 / 2.086 / 20.9 m/s |
| SB-10 | Jupiter at 45 km/s, δ_b = 90°: Δv⊥ on 10 M☉; b_b; periapsis | 4.30 m/s; 4.381 AU; 1.815 AU |
| SB-11 | Roche, Jupiter density, 10 M☉: rigid, fluid | 1.928 × 10⁹ m; 3.733 × 10⁹ m |
| SB-12 | spin energy, a* = 0.9 | 2.73 × 10⁴⁷ J |
| SB-13 | spin lever for SB-8 at Standard: kg at 0.5 c; energy | 9.98 × 10²² kg; 1.39 × 10³⁹ J |
| SB-14 | Caplan 10⁻⁹ m/s²: shift in 10,000 yr; time for 4.39 AU | 332.9 AU; 1,150 yr (±1 %) |
| SB-15 | phase timing: ¼ orbit in 10,000 yr, Δv per leg; energy per leg | 0.248 m/s; 4.41 × 10²⁸ J |
| SB-16 | θ_E: 10 M☉ at 3.6 ly; 1 M_J at 1 ly | 271.6 mas; 5.04 mas |
| SB-17 | integrated, 45 km/s, q = 8 AU: unharmed share (16 × 8 sample) | 0.87 ± 0.08 |
| SB-18 | integrated, q = 11.5 AU: largest e over the sample | ≤ 0.012 |
| SB-19 | integrated, 300 km/s, q = 10 AU: median e | 0.030 ± 0.004 (impulse kick 1.99 %) |
| SB-20 | integrated, test body at 5.2 AU, q = 30 AU: median e | 0.19 ± 0.05 |
| SB-21 | expected usable billiards bodies, Standard, u = 100 m/s | 2 × 10⁻⁷ (order of magnitude) |

### 8. Pathology guardrails (`make loop-salvation-guard`; findings go to Mark, nothing is tuned)

Over the persona sweep (Earth-Tethered, Beacon-Sprinter, Ark-Shepherd, Archive-Skeptic) and seeds 1–64 per difficulty: (1) a path that completes in most runs of every persona is a dominant-path finding; one that never completes in any is dead (billiards is excluded: it is closed by design and says so); (2) a Saved fate with no completed path, or any fate that differs between twin truths with the same records and choices, is a leak; (3) a shift that arrives after N, or an answer earlier than the light-cone allows, is a causality failure; (4) the share of Saved runs per difficulty, reported, never targeted.

### 9. Milestones

Each slice is 60–90 minutes. **Loop** slices are headless and checked by commands; **attended** slices are anything seen or heard, Archive copy, and rulings.

| Id | Slice | LOC | Who | After | Checked by |
|---|---|---:|---|---|---|
| SB0 | The oracle `tools/salvation_ref.py` (role `oracle`, allow-listed): SB-1..SB-21, including a 64-run integration sample | 300 | loop | — | `python3 tools/salvation_ref.py --check`; `make python-guard` |
| SB1 | `sunholo/observe` 0.12.0 `encounter` closed forms (§6.6), tests against SB-1..SB-16; publish | 350 | loop | SB0 | `ailang test` and `ailang pkg quality` in the package; the registry |
| SB2 | `sunholo/celestial` 0.8.0 `flyby` integrator and table tool; the table pinned in observe 0.12.x; rows against the oracle (SB-17..SB-20) | 450 | loop | SB1 | package tests; `python3 tools/salvation_ref.py --table-rows` |
| SB3 | The integrated fate replaces the impulse rule: `Truth.pass`, the q law as ruled (OQ-S1), `revealFate` from the table in integers; the old rule, its law and its tests removed; goldens re-recorded on the new kernel | 400 | loop | SB2, OQ-S1, LL-21 | `make loop-test`; `make loop-replay-test` (current kernel); `make strict`; `make parity`; `make loop-tui-golden` |
| SB4 | Measurement: `make loop-fate`, the fate shares per difficulty under the new rule (and, once, the old rule's shares from this doc's §3.4 for comparison), written into this doc | 120 | loop | SB3 | `make loop-fate` |
| SB5 | `Knowledge.track`, the beacon action (rest at the hole and transmit; an emission for temperament §4.2 when it lands), View fields, R12 and its controls, `passHides` | 450 | loop | SB3 | `make loop-test`; `make loop-firewall` |
| SB6 | The paths join the current rules: the three paths as data (Caplan Δb(t), spin-lever Δb, phase steps), the light-cone dates as View fields, partial progress into `Truth.pass`; stub piece events until the web lands | 600 | loop | SB5, OQ-S3, OQ-S4 | `make loop-test`; `make loop-salvation-guard` |
| SB7 | Pieces from worlds by age and the five traits (D-220), the dual-use gate, Earth's factions' appraisal; after world-minds WM1 and temperament AM1 | 400 | loop | SB6, WM1, AM1 | `make loop-test`; `make loop-salvation-guard` |
| SB-A1 | The path card and the track ring (TUI, companion), visual first; a think-aloud run with Mark | 300 | attended | SB6 | Mark's play; `make loop-tui-golden` |
| SB-A2 | Archive entries (design repo `lore/archive/`): "No ball on the table" (billiards, SB-10, SB-21), "The slow pass" (SB-17..19), "Engines for a star" (SB-14), "The spin of the hole" (SB-12, SB-13), "Earth's year" (SB-15, Korycansky); each source re-opened by a second reader | docs | attended | SB0 | design repo review |
| SB-A3 | Rulings OQ-S1..S6; premise §1 (`:27-39`) and earth-fate §2 rule 4 updated to the integrated outcome in the design repo; the Caplan primary check; the giant-planet N-body note | docs | attended | — | the ledger; design repo review |
| SB-A4 | The beacon choice on screen (parked at the hole, the transmitter's cone) with temperament's exposure | 200 | attended | SB5 | Mark's play |

Order: SB0 → SB1 → SB2 → (OQ-S1) → SB3 → {SB4, SB5} → SB6 → SB7; attended in parallel once their inputs exist.

## Acceptance criteria

This document's own gate is doc checks only (no kernel code): it exists, its tables parse, its links resolve. The rows below are for the slices.

| # | Criterion | Command |
|---|---|---|
| AC-S1 | The oracle reproduces SB-1..SB-21 from this doc's text | `python3 tools/salvation_ref.py --check` |
| AC-S2 | observe 0.12.0 and celestial 0.8.0 match the oracle on every SB row in tolerance, interpreter and strict VM identical | package `ailang test`; `ailang pkg quality` |
| AC-S3 | Determinism: the same seed and inputs give a byte-identical game, and runs recorded on the current kernel replay; the header carries the kernel version and the rules fingerprint (no salvation flag exists) | `make loop-replay-test`; `make loop-tui-golden` |
| AC-S4 | GameState still has 42 fields | `make loop-test` |
| AC-S5 | R12 holds and catches its three controls; twin truths with identical records give identical Views | `make loop-firewall`; `make loop-test` |
| AC-S6 | `revealFate` uses no float and agrees between the VM and the interpreter on seeds 1–200 | `make strict`; `make parity`; `make loop-test` |
| AC-S7 | No shift or answer arrives earlier than the light-cone allows (property test) | `make loop-test` |
| AC-S8 | The guardrails run and report | `make loop-salvation-guard` |
| AC-S9 | The fate shares per difficulty under the new rule are recorded in this doc | `make loop-fate` |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The integration is a spike with 16 orientations and no other planets, Moon or GR | SB2 integrates 16 × 16 per q on a finer grid, in the package, against the oracle; the giant planets are a recorded finding (OQ-S6), not a rule |
| The Caplan numbers are secondary | OQ-S4: attended primary check before SB6; until then labelled Design-from-secondary |
| The spin lever reads as magic | It is labelled Design (T2), its energy and mass are on the card, and its pure option is the path closed |
| A narrower doom makes saving Earth easy | The new q law keeps every seed in the doom band; the paths still need rare techniques, early, from far worlds; guardrails report Saved shares, nothing is tuned |
| The beacon at the hole becomes a must | It costs ship years and exposure; astrometry alone suffices for the Sun engine and the spin lever; only phase timing needs it |

## Open questions for Mark

Checked against the design repo first: earth-fate-home OQ1–OQ8 and galactic-web OQ-W20/W21/W23/W25/W26 cover the neighbourhood; none of these is ruled there.

| # | Question, in plain words | Recommendation |
|---|---|---|
| OQ-S1 | The integration says a pass beyond about 9 AU leaves Earth's orbit almost untouched. Today a third of games would therefore be safe with no rescue at all. Should the game draw the pass only where it is truly a doom? | **Yes: log-uniform from 2 to 8 AU** (Design), replacing the 1–30 AU law (D-224). Every seed is then a real threat and a shift of 1–8 AU saves Earth. About 15 % of seeds would still be spared by a kind geometry; show those as **Spared** (Earth's orbit unharmed with no rescue: physics, not a salvation), not as Saved. |
| OQ-S2 | Billiards against the hole works as physics, but the chance a usable planet or brown dwarf is passing is about one in ten million per game, and the real sky shows none nearby. Drop it as a path? | **Yes** (D-197's rule: remove what the physics makes worthless). Keep it as an Archive entry ("No ball on the table") with the keyhole and Korycansky as the version that works. |
| OQ-S3 | The hole's own spin could push it (Penrose throws: a sixtieth of an Earth mass thrown at half light speed). Physics allows it; no one knows how. Allow it as "counter the black hole", rare and dual-use? | **Yes, labelled Design**: a technique from a transcended world or, rarely, an old technological one; only trusting, bold minds give it, because it is also the slug launcher. Pure option: closed. This also answers galactic-web OQ-W23. |
| OQ-S4 | A Caplan-class engine moves the Sun far enough in about 1,200 years. Its paper is paywalled; two secondary sources agree on the speed. Use it for "move the Sun"? | **Yes, pending an attended check of the paper** before SB6 builds it. Earth's build B 1,000–3,000 years (galactic-web's Design range). |
| OQ-S5 | Should the ship be able to park at the hole as its beacon, giving Earth the pass date to the day (needed for the phase-timing path), at the cost of decades of Earth time and a transmitter any listener can hear? | **Yes**, as an action from SB5; an Earth probe does the same job decades later. |
| OQ-S6 | Every pass inside 30 AU leaves Jupiter and Saturn on wild orbits, even when Earth's own orbit is fine. Show that in the epilogue (the Solar System changed, comets, a long unsettled future)? | **Yes, epilogue only**, after a full N-body check (SB-A3); never a fate in play. |

## Deliverables

- This design doc.
- (Slices) `tools/salvation_ref.py`; `sunholo/observe` 0.12.0 and `sunholo/celestial` 0.8.0; kernel changes in `types.ail`, `record.ail`, `truth.ail`, `knowledge.ail`, a new `sim/loop/salvation.ail` (paths, public) and `sim/loop/pass.ail` (truth side); `mk/loop-salvation.mk` (`loop-salvation-test`, `loop-salvation-guard`, `loop-fate`); R12 in `tools/loop_firewall.sh`; Archive entries in the design repo.

## 11. Alignment with galactic-web §9 (PR #68)

| Galactic-web | Here | Why |
|---|---|---|
| §9.1, §9.3: push the pass from 10 to 100 AU (90 AU) | 1–8 AU (to 9 AU) | integration, §3.4 |
| §9.3.1 Move the Sun: light-driven engines 70–1,700× short; Caplan unchecked (OQ-W21) | Caplan-class ≈ 10⁻⁹ m/s² suffices in ~1,200 yr | §3.5 (secondary sources; OQ-S4) |
| §9.3.2 Move Earth: cancel the kick; Korycansky "far too slow" | agreed for cancelling; **phase timing** added, within Earth's reach | §3.6 |
| §9.3.3 Counter the hole: slingshots "No" (22 Jupiter masses) | billiards "No" for a different reason: no ball; one Jupiter would do | §3.3 |
| §9.3.3 one-sided radiation from the spin, 10⁴¹ J | Penrose throws of mass, ~10³⁹ J and 10²³ kg | §3.7 |
| §9.2 rules 1–6 | kept unchanged | — |

## Verification log

Every source below was opened on 2026-12-19 (by this design's author or a fetch agent it ran; quotes limited to short excerpts). Nothing above is taken from memory.

| # | Source | URL opened | What it says (used here) |
|---|---|---|---|
| V1 | Korycansky, Laughlin & Adams 2001, Ap&SS 275, 349 (abstract) | https://arxiv.org/abs/astro-ph/0102126 | gravity assists "transfer orbital energy from Jupiter to the Earth"; "roughly one encounter every 6000 years (for an object mass of 1E22 g)" |
| V2 | the same, full text | https://arxiv.org/html/astro-ph/0102126v1 (the PDF came back binary) | 10⁶ passages, 1.5 Earth masses, 1.5 AU; 2.4 × 10¹² erg/g; b ≈ 10⁹ cm; 10³⁰ erg steering per encounter; 10¹⁶ g of ice; timing to O(10–100) s; Moon lost; "sterilize the biosphere"; Jupiter moves ~0.03 AU |
| V3 | Wikipedia, "Stellar engine" | https://en.wikipedia.org/wiki/Stellar_engine | Shkadov: 1.28 × 10¹⁸ N, 20 m/s after 1 Myr, 0.03 ly; Caplan: 10¹² kg/s, "maximum acceleration of 10⁻⁹ m/s²", 200 km/s after 5 Myr, 10 pc in 1 Myr; Svoronos; cites Shkadov 1987, Badescu & Cathcart 2000, Caplan 2019 |
| V4 | Caplan 2019, Acta Astronautica 165, 96 | https://www.sciencedirect.com/science/article/pii/S0094576519312457 (HTTP 403); Google Drive copy (did not load); arXiv 1912.08337 (wrong paper); https://www.centauri-dreams.org/2026/04/30/moving-a-civilization-the-caplan-thruster/ (opened) | primary not read; Centauri Dreams: "move the star 50 light-years in a relatively swifter one million years"; passive design "10⁻¹² m/s²" |
| V5 | Mróz et al. 2017, Nature 548, 183 | https://arxiv.org/abs/1707.07634 | "95% upper limit ... 0.25 planet per main-sequence star" for Jupiter-mass free-floating or wide-orbit planets |
| V6 | Sumi et al. 2023, AJ 166, 108 | https://arxiv.org/abs/2303.08280 | 21 (+23/−13) per star for 0.33–6,660 M⊕; dN/dlogM = 2.18 (M/8 M⊕)^−0.96; "The Sumi(2011) large Jupiter-mass FFP population is excluded" |
| V7 | Kirkpatrick et al. 2021, ApJS 253, 7 | https://arxiv.org/abs/2011.11616; https://ar5iv.labs.arxiv.org/html/2011.11616 (two parts; no density table reached) | 525 L, T, Y dwarfs within 20 pc; complete "Except for types ≥ T8 and T_eff < 600K" |
| V8 | Kirkpatrick et al. 2024, ApJS | https://arxiv.org/abs/2312.03639 | "a star to brown dwarf number ratio of, currently, 4:1" |
| V9 | Reylé et al. 2021, A&A 650, A201 | https://arxiv.org/abs/2104.14972 | "540 stars, brown dwarfs, and exoplanets in 339 systems, within 10 pc" |
| V10 | Johnson et al. 2020, AJ 160, 123 | https://arxiv.org/abs/2006.10760 | Roman "will detect ~250 FFPs with masses down to that of Mars" |
| V11 | Luhman 2014, ApJ 786, L18 | https://arxiv.org/abs/1404.6501 | WISE 0855−0714: 2.20 pc, 225–260 K, 3–10 M_Jup, "the coldest known brown dwarf" |
| V12 | Sahu et al. 2022, ApJ 933, 83 | https://arxiv.org/abs/2201.13296 | OGLE-2011-BLG-0462: 7.1 ± 1.3 M☉, 1.58 kpc, "transverse space velocity of ~45 km/s" |
| V13 | Mróz, Udalski & Gould 2022, ApJL | https://arxiv.org/abs/2207.10729 | the same lens: 7.88 ± 0.82 M☉ at 1.49 kpc |
| V14 | (search) Caplan 2019 on arXiv | web search, two queries | no arXiv preprint found; DOI 10.1016/j.actaastro.2019.08.027 |
| V15 | (search) Heggie & Rasio 1996 | web search | arXiv id astro-ph/9506082 (astro-ph/9506052 is a different paper) |
| V16 | Wikipedia, "Roche limit"; "Tidal disruption event" | https://en.wikipedia.org/wiki/Roche_limit; https://en.wikipedia.org/wiki/Tidal_disruption_event | rigid d = R_M (2ρ_M/ρ_m)^⅓; fluid d ≈ 2.44 R (ρ_M/ρ_m)^⅓; R_T ≈ R_*(2M_BH/M_*)^⅓; "approximately half ... will remain bound" (Rees 1988) |
| V17 | Wikipedia, "Hyperbolic trajectory" (and "Orbital eccentricity") | https://en.wikipedia.org/wiki/Hyperbolic_trajectory | a = −μ/v∞²; e = √(1 + b²/a²); r_p = √(a² + b²) + a; δ = 2 arcsin(1/e); μ = b v∞² tan(δ/2) |
| V18 | = V12 (the 7.1 M☉ column) | | |
| V19 | Lu & Love 2005, Nature 438, 177 (abstract) | https://arxiv.org/abs/astro-ph/0509595 | gravity as a towline; hovering with canted thrusters |
| V20 | IAU 2015 Resolution B3 | https://arxiv.org/html/1510.07674v1 | L = 3.828 × 10²⁶ W; GM☉ = 1.3271244 × 10²⁰; GM_J = 1.2668653 × 10¹⁷; S = 1,361 W/m² |
| V21 | Lu & Love 2005, full text | https://arxiv.org/pdf/astro-ph/0509595 (text extracted locally with pdftotext) | thrust balances GMm/d²; 20 t tractor tows a 200 m asteroid with ~20 yr lead; Apophis: "a deflection Δv of only ~10⁻⁶ m/s a few years before the close approach in 2029 would prevent a later impact" |
| V22 | NASA Jupiter and Earth fact sheets | https://nssdc.gsfc.nasa.gov/planetary/factsheet/jupiterfact.html; https://nssdc.gsfc.nasa.gov/planetary/factsheet/earthfact.html | Jupiter 1,898.13 × 10²⁴ kg, 1,326 kg/m³, 69,911 km; Earth 5.9722 × 10²⁴ kg, 29.78 km/s, e 0.0167 |
| V23 | Wikipedia, "Milankovitch cycles" (and "Orbital eccentricity") | https://en.wikipedia.org/wiki/Milankovitch_cycles | "highest eccentricity was 0.0679 in the last 250 million years"; present 0.0167 |
| V24 | Heggie & Rasio 1996, MNRAS 282, 1064 | https://arxiv.org/abs/astro-ph/9506082 | for a zero-eccentricity binary δe "declines in general as a power-law" (octupole secular); non-secular quadrupole changes decline exponentially with periastron distance |
| V25 | Kaib & Raymond 2024, ApJL 962, L28 | https://arxiv.org/abs/2402.08734 (after a wrong id, 2406.09344) | passing stars "alter our entire planetary system's orbital evolution" through the giant planets; Earth's orbital evolution known for ~10 % less time |
| V26 | sunholo/observe 0.11.0 `encounter.ail`, `microlens.ail` (registry cache) | local | the impulse formula and its own warning (`:22-28`); θ_E = √(κ M π_rel), κ = 8.144 mas/M☉ |
| V27 | the integration spike (scratch, not committed) | local | 1,664 + 160 + 192 + 64 runs: §3.4's tables, the controls, Jupiter's orbit |

## Change log

| Date | Change |
|---|---|
| 2026-12-19 | First draft (Mark, attended: "cool - yeah write this up"). Billiards checked and closed by availability; the pass outcome integrated; move the Sun (Caplan), the spin lever and Earth's phase timing costed; the game model, check values, milestones and six open questions. |
| 2026-12-19 | D-224 applied (Mark: the loop lab keeps no compatibility with old games): no `Setup.salvationRules`, no header key; each slice replaces the old rule (§6.5); SB3, SB4, SB6 and AC-S3, AC-S6, AC-S9 adjusted. |
