# R3-LOOP-ALIEN-TEMPERAMENT: one mind scale for crew, Earth and aliens; who signals, who hides, and who heard us

**Status:** Planned (design only; nothing built). Direction approved by Mark (attended, 2026-12-19): *"this is an interesting area that in-game could be reasoned and explored by the characters, players, crew and archive. lets give them a good basis and simualtion to work from."* Earlier the same session: *"ok so this depends on the civ to want to contact other life. we could perhaps model this to alient psychology - they may be dark forest fearful etc?"*, *"Is OCEAN human specific or is there allien friendly psyc we can use?"*, and then the direction this doc is built round: *"I would prefer is aliens and internal humans keep on same psychology scales - is that too much a rewrite for us or can we have a base that is the same, with human ocean added on top?"* Answer, §9: no rewrite. Published packages are untouched; about 3,500 lines of new kernel code, tests and oracle over ten headless slices, and about 100 changed lines in existing code. Ruled the same day as D-221 (darkness as a hidden universe parameter, harm inside the light-cone, the selection aligned, a 2100 start, Earth's leak history): §3.5, §4.2.1–§4.5, §6.1; the plan grows to about 4,300–5,500 lines over thirteen headless slices, and still no package changes.
**Release:** R3, a slice of [R3-LOOP-LAB](loop-lab.md) (D-185: new rules go into the `sim/loop/` kernel and the TUI first). It fills the "quiet minds" ladder variant and the dark-forest extension UL-D of [universe-lab.md](universe-lab.md), and gives [loop-world-minds.md](loop-world-minds.md) §1.1 its foundations. No new roadmap row.
**Priority:** P1 for the signalling half (it decides which minds the ship can hear at all, so it is upstream of every contact count), P2 for the exposure and response half.

**Implements** (`sunholo-data/stapledons-design` at `b5efb7a`; galactic-web at PR #68's branch `design/contact-and-landing`):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6; [vision/design-decisions.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/design-decisions.md) 2025-11-30 "OCEAN Personality System for Crew", "Player OCEAN Is Emergent", "OCEAN Values Drift Over Time" (all kept: OCEAN stays the crew's truth).
- [features/next/contact-console.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md) §7: *"Each species declares its own value axes, not OCEAN, plus a published mapping from those axes to the engine's parameters"* and AC4 ("Each species' value axes map to engine parameters through a declared table"). This doc supplies the engine side of that table, and makes human OCEAN one more declared mapping onto it.
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §1 ("one engine, two tempos") and §4 (each civilisation has "values and a philosophy", "contact openness").
- [features/next/seti-factors.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/seti-factors.md) §5 scenario table, row "Dark forest: minds choose silence, and being heard carries a risk" (`seti-factors.md:677`); §5.5 "the dial never makes a quiet civilisation loud" (`:509`).
- [physics/observation.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/observation.md) §7.3 beacon row "Prevalence: 0 in the literature scenario; sweep 0 to 0.1; Design. No source." (`observation.md:972`).
- [features/next/archive-voice.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/archive-voice.md) §§4–5 (evidence only, inference said as inference; Memory Health picks how reliable the Archive is) and `lore/archive/README.md` (entry format, check ids in the header).
- galactic-web (PR #68) §2.1 (a node's temperament), §2.4 ("stay silent: silence can be courtesy"), §7.1 (five play styles: Facilitator, Observer, Broadcaster, Patron, Steerer).
- Ledger: D-7, D-21, D-68, D-185, D-187, D-191, D-197, D-206, D-208, D-217, **D-219** (instrument reach from link budgets; LL-18 first).
- This repo: [loop-world-minds.md](loop-world-minds.md) §1.1 (the five engine axes; `:83-97`), §1.2 (societies seeded at first touch; `:99-108`), §1.4 (Earth's factions; `:116-127`), §3.1 (a message's `voice` carries "the speaker's five axes"; `:204`), §9 ("Beaming or silence"; `:461`), §10 (firewall); [loop-lab.md](loop-lab.md) §1.6 (beacons aimed at the 160,000 nearest living-world stars; `:428-438`); [universe-lab.md](universe-lab.md) `:183` (quiet minds as a ladder variant), `:202` (a class's prevalence may depend on a civilisation's age, never on the universe's parameters), `:208` (UL-D: listeners, exposure, response, consequence); [loop-search-and-advisors.md](loop-search-and-advisors.md) §B2–§B3 and `sim/loop/counsel.ail` (advisors read the View; their OCEAN shapes guard, candour and confidence).
- Code read for this doc (branch `play/loop-lab` at `79dea7ba`): `sim/evidence.ail:452` (`radioRestReachLy`), `:557-563` (`beaconPrevalence` 0.1, `hasBeacon` a keyed uniform), `:579-585` (`beaconAimed`); `sim/loop/truth.ail:76-88` (`Truth`), `:549` (`beaconListRadiusLy`); `sim/loop/state.ail:106-155` (`GameState`, 42 fields); `sim/loop/knowledge.ail:86` ("GameState keeps its 42 fields (one more puts lensStep past the VM's 256 registers)"); `sim/loop/types.ail:127-148` (`Setup`); `sim/loop/record.ail:84-100` (the run header); `sim/universe.ail:140-179` (`stapledon3000LyReachKnots`, `stapledon3000LySetting`); `sim/contact_network.ail:292-299` (IO2's `seedAlienValueProfile`, uniform 0.05–0.95 per axis); `tools/loop_firewall.sh` (rules R1–R10).
- Packages read: `sunholo/social_dynamics` 0.5.0 `personality.ail` (`:10` `MajorEvent = FirstContact | Loss | DeepTime | Betrayal`; `:77` "Demonstration response policy, not a clinical OCEAN claim"); `sunholo/crew_core` 0.7.0 `cohorts` (via [loop-world-minds-cohorts.md](loop-world-minds-cohorts.md) V2: `Cohort = {id, department, mix, …}`).

**Depends on:** AILANG v1.0.0. **LL-18** (the dish at its physics reach, D-219) lands first: every measurement here is taken after it. [loop-world-minds.md](loop-world-minds.md) WM1 (LL-14) for the answering half of responses (AM8); nothing else here waits for it.

**Estimated LOC:** 4,300–5,500 including tests, the oracle and the attended screens, over thirteen headless slices of 60–90 minutes and six attended ones (§10; D-221 added the harm slice, Earth's leak history and harmful decoding). Planning ranges only.

---

## What the player experiences (for Mark, plain words first)

Every mind in the game, from the ship's medic to a faction on Earth to a people 300 light-years away, now sits on **the same five dials**: how much risk they will take, how far ahead they think, how curious they are, whether they meet strangers with trust or suspicion, and how tightly their group holds together. For the crew those dials come from the personalities they already have (OCEAN); for aliens they are drawn when their world first becomes technological. So the game can put a crew member, an Earth faction and an alien people on one chart and compare them.

Those dials decide **what each civilisation does with its voice**. A curious, trusting, far-sighted people builds a beacon and aims it at living stars, which is why the ship can hear them from hundreds of light-years away. A short-sighted people simply leaks radio and never thinks about it. A wary, far-sighted people leaks for a few decades and then deliberately goes quiet; a very wary one goes quiet almost at once. In a middling galaxy about one in ten builds a beacon (the literature's top value, the one the game already uses), about three in four just leak, and about one in seven hides. But **how dark the galaxy is varies from universe to universe** (Mark's ruling, D-221): in some, a quarter of all peoples build beacons; in others, almost none do and nearly a third hide. The game never says which kind of universe this is until the end.

What the captain actually sees is **evidence, never the dials**. A beacon means someone chose to be found. Waste heat and industrial gases with no radio, at a distance where the dish should hear ordinary chatter, mean someone stopped talking, or is gone, or switched to cables. Radio heard on one visit and absent on the next, a few years after the ship's own transmission would have reached them, is a coincidence the crew will argue about. The Archive lays out the real theories (the Great Silence, the dark forest, the arguments for and against messaging the stars), says which ones the evidence fits, and can be wrong when its memory is damaged. Each crew member reads the same evidence through their own temperament: a crew member whose years aboard have made them anxious hears a threat in every silence; the curious archivist hears a people who moved to fibre.

Over the voyage the Archive builds an estimate of **how dark this forest is**: what share of the minds the ship has met chose to hide. That estimate firms up as the ship hears more worlds, and it is the main thing the captain weighs before **transmitting**. Sending is now a real choice with real risk: the card shows the cone the message will sweep, which known stars lie in it and when the light reaches each. Listeners who hear it may reach out, may go quiet (and the ship loses a world it could have found), or may warn their neighbours about the ship. Nothing can be recalled once sent.

**And some listeners can hurt us.** The voyage begins in 2100, so Earth has been leaking television and radar for well over a century: a shell of loud twentieth-century radio now lies between about 90 and 164 light-years from home, with a quieter, cabled Earth behind it. A rare kind of mind (deeply suspicious and bold) that hears Earth or the ship may launch something back: a slug pushed to half the speed of light by a giant laser, where one tonne carries the energy of about three gigatonnes of TNT. It can never arrive sooner than light allows, Earth may see the launch years before the impact, and a hit changes Earth's fate. The ship is a hard target while it moves and while its bubble is up; it is vulnerable when it rests near a hostile world, to a beam, or to a lure: a beacon that seems to welcome it from a world that otherwise stays silent. Decoding an unknown message can harm the Archive. And the crew must face the mirror: to everyone else, the relativistic ship is the most dangerous thing in the sky, so a people who hide from it are being sensible.

At the end, the chronicle shows **what each mind really was**: its five dials, whether it beaconed, leaked or hid, who heard Earth and the ship, and what they did about it, beside what the ship believed.

---

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-19. **ALIGNED** (net +10, no pillar negative): go. One note under Grounded Strangeness, answered in the design (§1.4).

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | A transmission's light keeps travelling after the ship regrets it; every listener it reaches is exposed for good. A world that hid because of us does not come back. |
| The Game Doesn't Judge | ++ | +2 | Beaconing, leaking and hiding are each rational under some temperament and some belief (§3); the game never calls the fearful cowardly or the open naive. The chronicle shows reasons, not a score. |
| Time Has Emotional Weight | ++ | +2 | A hush shows as a date: leakage heard in one light and gone in later light. Exposure arrives centuries after a careless word. Patient minds are the ones who fear most, because they care about the far future (§3.1). |
| The Ship Is Home | + | +1 | The crew read the same silence differently, by their own temperament, through counsel; the crew sit on the same chart as the aliens they argue about. |
| Grounded Strangeness | ++ | +2 | The scale is built from what any goal-directed agent has (decision theory) and what behavioural ecology measures across species, not from human questionnaires; aliens span the whole of every dial, while humans mapped from OCEAN cluster near the middle (§1.4), so the strangeness shows on the chart. Signalling follows a published expected-value framing of the messaging debate (Haqq-Misra et al. 2013). |
| We Are Not Built For This | + | +1 | Fear of the silence is a real crew pressure; an anxious advisor's reading is coherent, not a bug, and the ship cannot know who is right. |
| **Net** | | **+10** | **Go.** |

**Gate 7 (mechanics and decision quality).**
- *Informed (D-21):* the transmit card shows the cone, the known stars in it with the year the light reaches each, the Archive's darkness estimate as a range with how many worlds it rests on, and each advisor's stance; every number is a View field.
- *Incommensurable:* contact and answers (Earth's salvation pieces, D-191 gifts) against being found by the fearful (lost worlds, warnings that spread) against ship years spent waiting for an answer against the crew's cohesion when they disagree.
- *Situational:* the right choice flips with the darkness estimate, the local evidence (a beacon nearby means at least one open listener), the cone's crowding and the distance (a near listener's stakes are larger, §4.3).
- *No dominant strategy:* silence earns no answers and no contacts the ship did not fly to; broadcasting reaches open and fearful listeners alike. §7.3's guardrails measure this; nothing is tuned to a share.
- *Three-layer playtesting:* pathology guardrails (§7.3), the persona sweep (§6.2), and think-aloud runs on the TUI (AM-A1).
- *Diegetic AI pacing:* no director; the Archive's hypotheses and the crew's readings are View-only (§5), words are recorded inputs with pure fallbacks (§5.5).

---

## Problem

1. **Two psychologies that cannot be compared.** The crew run on OCEAN (`social_dynamics` 0.5.0 `personality`, `crew_core` cohort mixes, `counsel.ail`). Aliens are designed on five cultural axes (`loop-world-minds.md` §1.1: consensusTempo, silenceCourtesy, entropyDread, expansionDrive, archivalReverence) seeded uniformly per world, inherited from IO2 (`contact_network.ail:292`). Nothing maps one onto the other, yet world-minds needs exactly that: a message's `voice` carries "the speaker's five axes" (§3.1) and alien factions appraise it "by kinship with the voice" (§8.2). A human voice has no five axes today. Earth's factions (§1.4) are authored as free-hand "temperament sketches".
2. **OCEAN is a poor base for aliens.** It is lexical: it was found in how humans describe humans. Even among humans it does not always replicate: among Tsimane forager-farmers the five-factor model "failed to find robust support" and two factors emerged (Gurven et al. 2013). HEXACO adds a sixth factor (Ashton & Lee 2007). Across 12 animal species only Extraversion, Neuroticism and Agreeableness generalise broadly (Gosling & John 1999). Contact-console §7 already rules "not OCEAN" for aliens.
3. **Signalling is a flat coin.** A technological world builds a beacon with flat chance 0.1 (`evidence.ail:557-563`), independent of anything about it, and every technological world leaks its TV-class carrier for its whole life (`evidence.ail:44-45`). So no world ever chooses silence, the "quiet minds" ladder variant (universe-lab `:183`) does not exist, and a heard beacon says nothing about the people who built it.
4. **Being heard carries no risk.** UL-D (universe-lab `:208`) names the four missing pieces: listeners, exposure, response, consequence. The ship sends its plan home at every commit (`earth_link.ail`), Earth beams to the ship's port and beyond, and none of that light ever reaches anyone in the simulation. D-191's "broadcast" play style has no downside except cost.
5. **The crew and the Archive have nothing to reason with.** The ship records beacons, leakage and technosignatures (`evidence.ail`, `knowledge.ail`), but no model turns "heat and no radio" or "a beacon that stopped" into hypotheses about minds, and no advisor has a stance on transmitting.

## Goals and non-goals

**Goals.**
1. **One base scale for every mind** (§1): five substrate-neutral decision traits, defined from decision theory and behavioural ecology. Every engine parameter that concerns a mind reads only the base.
2. **OCEAN as a human overlay** (§2): a declared, cited, pure mapping from OCEAN to the base, with check values. Published packages unchanged. Earth's factions get their base from OCEAN cohorts through the same mapping.
3. **An explicit signalling decision** (§3): a contact appetite from the published expected-value framing, four outcomes (beacon, leak, hush, quiet), and an aggregate beacon share pinned to the ruled prevalence, honestly.
4. **The dark forest as mechanics** (§4): listeners and exposure as pure geometry from link budgets run from the listener's side, Earth's real leakage history from 1936 to a 2100 start; responses (reach out, hide, warn, strike, lure, watch); harm computed inside the light-cone (D-221 A2); the ship's transmissions as a deliberate, risky choice.
5. **Reasoning from records** (§5): per-world hypotheses and a galaxy darkness estimate built from the ship's records only (D-68); each advisor's reading through their base; the Archive's theories as sourced hypotheses; the chronicle's reveal.
6. **Replay and the VM** (§8): versioned by a Setup field and a run-header key; old runs replay byte-identically; GameState stays at 42 fields; integer ppm maths on the strict VM.

**Non-goals.**
- Self-replicating probes and other species' own relativistic ships: they need "other species have the drive" (universe-lab, not built). Kinetic strikes need only a launcher and are in (§4.5, D-221 A2).
- Changing the selection bands (`found ∈ [3, 800]`) or any dial. The selection's knots are aligned with the truth (§6.1, D-221 A3); the bands stay.
- Rewriting `social_dynamics`, `crew_core` or the counsel rules. OCEAN effects already built keep working (§2.4).
- Temperament changing a world's history (its lifetime, its ending). Not in v1: it would couple temperament to the selection's lifetime factor (§6.1).
- AI deciding anything (D-7). Words only.

---

## Design

### 0. The model on one page

| Piece | Rule | Label | § |
|---|---|---|---|
| Base | five traits in ppm (0..10⁶): **boldness** b, **horizon** h, **curiosity** x, **stranger trust** t, **cohesion** k | definitions: literature; values: Design | 1 |
| Human overlay | base = M(OCEAN): a fixed linear map with signs from published correlations, clamped to [0.05, 0.95] | signs: literature; weights: Design | 2 |
| Alien draw | each trait keyed-uniform in [0.05, 0.95] at technological onset, keyed (run seed, world, "mind", trait) | Design (IO2's range) | 1.3 |
| Contact appetite | **S = t · β · x · d(h, 2R\*) − (1 − t) · (1 + 2(1 − b)) · d(h, R\*(1 + 1/v_w))**, d(h, T) = H(h)/(H(h) + T), H(h) = 10^(1+2h) years, β = 11/14 so S = 0 at the midpoint | form: Haqq-Misra et al. 2013, Kahneman & Tversky 1979; constants Design | 3.1 |
| Policy | **beacon** if S > c; **hush** if S < −c; **leak** otherwise; c = 39,957 ppm (the cost of a beacon or of a hush, pinned so 10.0 % beacon at neutral darkness) | Design, calibrated to the ruled prevalence as a median | 3.2, 3.5 |
| Hush timing | a_hush = 50 (1 − h) + 10^(0.7 + 1.6 k) years after radio onset; **quiet** = a hush before 25 years; leakage after a hush × 10^(−1−2k) | Design | 3.3 |
| Listeners | every technological world; dish area A_L = A_ship · 10^(3x) | Design | 4.1 |
| Exposure | first galaxy time an emission's light reaches a listener above S/N 10 in its dish, while it is technological | Physics (sunholo/observe link budgets) | 4.2 |
| Darkness | per universe Δ ~ uniform [−0.35, +0.35] added to every stranger trust; hidden; revealed in the chronicle | Design (no data) | 3.5 |
| Earth's leakage | per class from its real start (TV 1936, radar 1938–40, Moon 1946, planets 1961) to a voyage start of 2100; analogue TV ends, Arecibo ends 2020 | dates: sources; ends and EIRPs after them: Design | 4.2.1–4.2.2 |
| Response | S recomputed at the real distance: reach out / hide / warn / strike / lure / watch | Design | 4.3 |
| Harm | arrival = t_emit + d/c + τ + d/v; kinetic E = (γ−1)mc²; beams bounded by diffraction; lures; harmful decoding; hits feed Earth's fate | Physics (light-cone, relativity, diffraction); who and how much: Design | 4.5 |
| Reading | per-world hypotheses from records; darkness estimate; advisors tilt by their own base | Design, View only | 5 |
| Versions | `Setup.mindRules` 0 (today), 1 (§1–§3, darkness, aligned selection), 2 (+§4.1–§4.4), 3 (+§4.5 harm, Earth's leak history); header key `"minds"` | — | 8 |

### 1. The base: five traits every mind has

#### 1.1 The five traits

Each trait is something any goal-directed agent that acts under uncertainty must have a value for, whatever its substrate, and each has a measured counterpart in animal behaviour. They are stored in ppm (10⁶ = 1).

| Trait (symbol) | Meaning, in one line | Decision-theory anchor | Behavioural-ecology anchor |
|---|---|---|---|
| **boldness** (b) | how much loss it will risk for a gain | risk attitude; loss aversion: the value function is "generally steeper for losses than for gains" (Kahneman & Tversky 1979) | shyness–boldness (Réale et al. 2007) |
| **horizon** (h) | how far ahead it values outcomes | time preference and discounting, which vary "spectacularly" across studies (Frederick, Loewenstein & O'Donoghue 2002) | pace of life: slow types invest in survival over early reproduction (Réale et al. 2010) |
| **curiosity** (x) | how much it values the unknown over the known | the explore–exploit trade-off of "adaptive agents" (Cohen, McClure & Yu 2007) | exploration–avoidance (Réale et al. 2007) |
| **stranger trust** (t) | whether a stranger is first read as benign or as a threat | the prior on another agent's type in a signalling game (de Vladar 2013: communicative vs belligerent types) | aggressiveness and sociability toward non-group members (Réale et al. 2007) |
| **cohesion** (k) | how tightly the group decides and holds to a decision | collective choice: slow consensus that binds versus fast choice that leaks | sociability (Réale et al. 2007); behavioural syndromes as limited plasticity across contexts (Sih, Bell & Johnson 2004) |

Réale et al. 2007 proposed exactly five temperament categories for animals: shyness–boldness, exploration–avoidance, activity, aggressiveness and sociability. The base keeps boldness and exploration, splits sociability into its in-group side (cohesion) and its out-group side (stranger trust, which also carries aggressiveness), and replaces activity with horizon, because a civilisation's decisions about signals that take centuries to answer turn on time preference, which is the decision-theory quantity behind the pace-of-life idea (Réale et al. 2010). That substitution is Design, said here.

Why consistent temperaments at all? Dall, Houston & McNamara 2004 argue that consistent individual differences are adaptive, through state-dependence and frequency-dependence, not noise; for a civilisation the same holds for its culture. Values of the traits for real aliens: **no data exists.** Every number about an alien trait is Design.

#### 1.2 What reads the base (every engine parameter)

| Engine parameter | Reads | Rule | Where defined |
|---|---|---|---|
| FJ susceptibility λ | cohesion k | λ = 0.2 + 0.6 k | world-minds §1.1 (was consensusTempo) |
| Quorum for joint acts | cohesion k | 0.5 + 0.25 k of power | world-minds §1.1 |
| Openness anchor ω₀ | stranger trust t | ω₀ = t | world-minds §1.1 (was 1 − silenceCourtesy) |
| Fear gain multiplier | boldness b | × (1.5 − b) | world-minds §1.1 (was × (0.5 + entropyDread)) |
| Rivalry threshold, map appetite | curiosity x | as world-minds' expansionDrive | world-minds §1.1 |
| Memory half-life H | horizon h | H = 10^(1+2h) years | world-minds §1.1 (was archivalReverence) |
| Kinship K_ij | all five | 10⁶ − mean |v_i − v_j| | world-minds §2.2 |
| A message's voice | all five | the speaker's base; for the ship, the speaking cohort's base via §2 | world-minds §3.1 |
| Contact appetite S, policy | b, h, x, t | §3 | here |
| Hush timing, residual leak | h, k | §3.3 | here |
| Listener dish | x | §4.1 | here |
| An advisor's reading and stance | b, h, x, t | §5.3 | here |

#### 1.3 Aliens: base only, drawn once

A lineage's base is a pure function of (run seed, world id, trait): `ppm = 50,000 + (keyed(world's own uniform, 0x6d696e64 "mind", trait, 0) mod 900,001)`, the same keyed scheme as `beaconUniform` (`evidence.ail:562`), in its own domain so it is independent of every existing draw. Range 0.05–0.95, uniform per trait, independent across traits: IO2's range (`contact_network.ail:294-298`), kept.

It is conceptually drawn **when the lineage becomes technological** (its `techT`) and never changes in v1; because it is a pure function nothing is stored, and a world nobody looks at costs nothing. At first touch (world-minds §1.2) it is the world's own temperament from which the founding factions are drawn (±0.3 per faction per trait, clamped), exactly as world-minds already specifies with IO2's profile. Pre-technological minds have no base used in v1.

**Pace of life (the pure option; off).** Réale et al. 2010 hypothesise that personality covaries with life history (proactive types: bold, aggressive, active, fast-growing; reactive: shy, thorough explorers), and warn that "no general pattern regarding the direction of the association between many of the traits seems to emerge yet". A switch `paceOfLife` (Setup, default off) would draw one latent pace P per lineage and blend b' = (b + P)/2, x' = (x + P)/2, h' = (h + 1 − P)/2. It is a sweep variant for §6.2, not a default.

**Species' own words.** A species' named axes are generated words (D-7) with a declared table onto these five (contact-console §7). The engine never sees the words.

#### 1.4 Humans and aliens on one chart, and the strangeness that shows

Humans reach the base through §2's linear map of OCEAN, which averages several traits per base trait; so human bases cluster near the middle of every dial. Aliens are drawn over the whole range. On the shared chart a crew department, an Earth faction and an alien people are directly comparable, and an alien people with stranger trust 0.92 and horizon 0.08 is visibly unlike anyone aboard. That is pillar 5's "maximum diversity", made visible rather than asserted, and it is why the shared scale does not make aliens "humans with funny faces": the scale is not human; humans occupy a corner of it.

### 2. The human overlay: OCEAN to base

#### 2.1 What stays OCEAN

OCEAN stays the authored truth for every human: `social_dynamics` `personality` (traits, major events FirstContact, Loss, DeepTime, Betrayal), `crew_core` cohort `mix`, `life.founders()`, and `counsel.ail`'s guard, candour and confidence rules, which shape **how** an advisor speaks. The design decisions of 2025-11-30 (OCEAN for the crew; drift over time; the player's OCEAN emergent from choices) stand.

#### 2.2 The mapping

With each OCEAN trait T in 0..100 (the packages' scale), z_T = (T − 50)/50 in [−1, 1], and

    base_j = clamp(0.5 + 0.5 · Σ_T w_jT · z_T, 0.05, 0.95)

in integers: `base_ppm = clamp(500,000 + Σ w_milli · (T − 50) · 10, 50,000, 950,000)`, with the weights in thousandths. **Signs come from the literature; magnitudes are Design**, set in proportion to the reported effect sizes where there are any, and kept small where the evidence is weak. Σ|w| sets how far humans can spread on a dial.

| Base trait | O | C | E | A | N | Σ\|w\| | Evidence (signs; sizes where reported) |
|---|---:|---:|---:|---:|---:|---:|---|
| boldness | +0.32 | −0.13 | +0.25 | −0.17 | −0.13 | 1.00 | meta-analysis of risk propensity, 133 samples, N = 69,125: O ρ +.30, E +.24, A −.16, C −.12, N −.13 (Highhouse, Wang & Zhang 2022); the same pattern in Nicholson et al. 2005 ("high extraversion and openness with low neuroticism, agreeableness, and conscientiousness") |
| horizon | +0.10 | +0.10 | −0.05 | 0 | −0.05 | 0.30 | lower discounting with higher O and C, lower E and N, each explaining "between 0.3 and 1% of variance" (Mahalingam et al. 2014, N = 5,888); no N or C link in a replication (Yeh, Myerson & Green 2021) |
| curiosity | +0.50 | 0 | +0.30 | 0 | 0 | 0.80 | Plasticity, "the shared variance of Extraversion and Openness/Intellect", reflects dopamine's role "to promote exploration" (DeYoung 2013; theory, no effect sizes) |
| strangerTrust | +0.25 | 0 | +0.15 | +0.25 | −0.25 | 0.90 | prejudice falls with O and A (Sibley & Duckitt 2008: ρ −.30 and −.22, values as quoted by a secondary source); general trust rises with E and falls with N (Evans & Revelle 2008: N r −.57, A r +.27) |
| cohesion | −0.15 | +0.20 | −0.15 | +0.20 | −0.20 | 0.90 | conformity rises with Stability (A, C, low N; β +.69 to +.98) and falls with Plasticity (E, O; β −.42 to −.48) (DeYoung, Peterson & Higgins 2002); the two metatraits from Digman 1997 |

**Caveats, carried into the design.**
- *Boldness is adaptive risk-taking.* For reckless, maladaptive risk the signs differ: N is positive there (ρ +.17, Highhouse et al.; risky driving r +.16, Akbari et al. 2019). The base's boldness is the considered appetite for risk, so it uses the adaptive pattern; an anxious person who acts rashly under stress is a crew event (`personality`'s responses), not a bold trait.
- *Horizon barely varies with personality*, and the map says so: humans span only 0.35–0.65 on it. Aliens span 0.05–0.95. "They think in millennia" is a genuinely non-human trait in this game.
- *Stranger trust mixes two constructs*: low prejudice (O, A) and general trust (E, low N). The weights take both; the two halves are not separated in v1.
- *Cohesion's evidence is at the metatrait level*, and the two-metatrait structure is debated (Digman 1997's factors; later reanalyses both failed to replicate and re-supported them, as the verification log notes).
- *Personality changes slowly*: life events shift traits by about 0.06 standard deviations on average (Haehner et al., a coordinated analysis of seven panels, as indexed with Bleidorn, Hopwood & Lucas 2018's review). `personality`'s major events move OCEAN by 2 to 10 points; through the map that moves a base trait by at most about 0.03.

**Ranges.** Over every OCEAN profile in 0..100, humans reach boldness 0.05–0.95, horizon 0.35–0.65, curiosity 0.10–0.90, stranger trust 0.05–0.95, cohesion 0.05–0.95. The crew's departments (`counsel.ail:122-131`) all land within 0.43–0.66 (AT-16).

#### 2.3 Earth's factions through the same map

World-minds §1.4 authored Earth's four factions with "temperament sketches". Here each faction is a human cohort with an authored OCEAN mix (Design; the sketch's intent in OCEAN terms), and its base comes from §2.2. Power shares and the rest of §1.4 are unchanged.

| Faction | OCEAN (O, C, E, A, N) | boldness | horizon | curiosity | stranger trust | cohesion |
|---|---|---:|---:|---:|---:|---:|
| Builders (stay and engineer) | 60, 80, 50, 60, 45 | 0.4825 | 0.5425 | 0.5500 | 0.5625 | 0.5750 |
| Leavers (diaspora and arks) | 75, 50, 70, 45, 50 | 0.6385 | 0.5150 | 0.6850 | 0.5800 | 0.4225 |
| Doubters (the doom is the ship's word alone) | 35, 65, 45, 40, 35 | 0.4565 | 0.5100 | 0.4100 | 0.4675 | 0.5700 |
| Listeners (the wider web) | 80, 55, 55, 75, 40 | 0.5725 | 0.5375 | 0.6650 | 0.6700 | 0.5275 |

So the Leavers are the boldest and least cohesive, the Listeners the most trusting of strangers, the Doubters the most wary and least curious; all four sit near the middle on horizon. On one chart beside a beacon-builder (stranger trust 0.8, horizon 0.76 on average) every Earth faction looks parochial and short-sighted, which is the point of the comparison.

#### 2.4 OCEAN effects that already exist keep working

- A major event moves OCEAN (`personality.ail:80-83`), and the base moves through §2.2 on the next read. Nothing in the package changes.
- Counsel's wording rules (guard, candour, confidence; `counsel.ail:17-26`) keep reading OCEAN: they are about how a person talks to the captain, which is a human-specific overlay. The **stance** an advisor takes on a mind question (§5.3) reads the base.
- The player's own base can be shown the same way once the emergent player OCEAN of 2025-11-30 exists (a hook; not in scope).

### 3. Signalling: who beacons, who leaks, who hides

#### 3.1 Contact appetite

Haqq-Misra, Busch, Som & Baum 2013 write the value of messaging as an expected value: the mean consequence of contact ⟨M⟩ = p_B M_B + p_H M_H (beneficial and harmful, neutral counting zero), times the probability of being detected, plus the message's own value, minus its cost; for messaging louder than existing leakage they argue it "should continue if U_M > 0 and cease if U_M < 0", and that the probabilities and magnitudes are "unconstrainable" for us. A civilisation in the game is in the same position, and its temperament supplies the numbers it cannot measure. Per unit of detection probability:

    S = t · β · x · d(h, T_b)  −  (1 − t) · λ(b) · d(h, T_h)

| Term | Meaning | Value | Label |
|---|---|---|---|
| t | its prior that a hearer is benign (p_B); 1 − t that it is hostile and able (p_H) | the trait | Design reading of the trait |
| β · x | the benefit of contact relative to the harm (M_B / |M_H|); curiosity values the unknown | β = 11/14 | Design: fixed so a mind with every trait at 0.5 is indifferent (S = 0), so the default universe is neither a dark forest nor a chorus |
| λ(b) = 1 + 2(1 − b) | loss weighting, 1 to 2.9; losses weigh more than gains (Kahneman & Tversky 1979) | | form: literature; slope Design |
| d(h, T) = H/(H + T), H = 10^(1+2h) years | hyperbolic discount of an outcome T years away; H runs 12.6 to 794 years, the same half-life world-minds gives memory | | form: Design; range shared with world-minds §1.1 |
| T_b = 2R\* | a reply's round trip | R\* = 500 ly | Design: about the beacon list radius in a selected universe (loop-lab §1.6, 464 ly), **fixed** so that no universe parameter enters (universe-lab `:202`) |
| T_h = R\*(1 + 1/v_w) | the earliest harm: being heard, then something sent back at v_w | v_w = 0.1 c (IO2's probes; galactic-web §6.3's AI probes 0.1–0.2 c) | Design |

What falls out (AT-5..AT-9):
- **Impatient minds barely care either way.** With h = 0.05 both discounts are tiny (0.0124 and 0.0023), so |S| is small: they neither beacon nor hide, they leak. This is the plain answer to "why would anyone leak?": they do not think that far ahead.
- **Patient minds are the ones who decide**, and they split on trust: trusting, curious, patient minds beacon; wary patient minds hide. Harm arrives later than a reply (T_h > T_b), so impatience tilts slightly toward talking and patience toward caution; a long-termist argument for silence, as the messaging critics make it.
- **Boldness matters less than trust.** A bold, wary mind (b = 0.9, t = 0.2, h = 0.9) still hides (S = −0.068).
- **Cohesion does not enter S**: it decides *when* and *how completely* a decision holds (§3.3).

This is one reading of the published framing, not a result of it; de Vladar 2013 shows the equilibrium depends on the types and the reward/cost ratio (silence dominates in the plain game; with uncertainty about the other's type a small mixed broadcast rate is optimal), and Korhonen 2013 argues from deterrence that unprovoked attacks are irrational, which is why stranger trust varies here instead of being fixed at the dark forest's extreme.

#### 3.2 Four outcomes, one constant, and the literature's range

    beacon   if S >  c          builds a beacon (loop-lab §1.6's: 10¹⁷ W, aimed at the 160,000 nearest living-world stars)
    hush     if S < −c          suppresses its leakage at a_hush (§3.3)
    leak     otherwise          leaks freely for its whole technological life (today's behaviour)

**c is the cost of a deliberate act** (building a beacon, or quieting a civilisation), the M_C of Haqq-Misra et al., in units of the harm. Its true value is unknown. The game fixes it by **one ruled number**: the share of technological worlds that build a beacon, today **0.1** (Design, the top of the registry's range 0–0.1, `observation.md:972`; Mark kept it while playtesting, loop-lab OQ12). c is the 90th percentile of S over the trait distribution: **c = 0.039957** (39,957 ppm, pinned from the oracle's 18⁴ midpoint lattice; AT-10). The same c is used for hushing (a beacon and a hush are both deliberate, costly, civilisation-scale acts: Design, symmetric).

| Outcome | Share of technological worlds (lattice, AT-11) | Mean traits (b, h, x, t) (spike, 4 × 10⁵ random draws) | What the ship can hear of it |
|---|---:|---|---|
| beacon | **0.100** | 0.54, 0.76, 0.70, 0.80 | its beacon where aimed (to 8,415 ly), and its leakage |
| leak | 0.760 | 0.51, 0.41, 0.49, 0.51 | its leakage, as today |
| hush | 0.140 (of which **quiet** 0.035) | 0.41, 0.80, 0.43, 0.24 | its leakage for a_hush years, then a trace; heat and gases as before |

**How the beacon share stays honest.** The temperament decides *which* worlds beacon; the ruled prevalence decides *how many*. The kernel keeps two constants, c_B for beacons and c_H for hushes, both 39,957 ppm today. If Mark sets another prevalence p (0 to 0.1), only c_B is re-pinned, at the (1 − p) quantile, by the same oracle; c_H stays, so the hush share does not move with the beacon ruling. p = 0 (the literature scenario) switches beacons off and leaves leak and hush as they are. The dial and the selection never change c (universe-lab `:202`): c depends on nothing in the universe. A beacon is on from a_beacon = 50 + 10^(0.7 + 1.6 k) years after radio onset (it takes a consensus to build one) until the lineage ends (`observation.md:973-974`: whole life, persists no), so the prevalence depends on age only, which universe-lab `:202` allows.

**The dark-forest scenario** (seti-factors `:677`) is the same model with every stranger trust shifted down by 0.3 (clamped): beacon 0.012, hush 0.284 (AT-12). A milder shift of −0.15 gives 0.046 and 0.213; +0.15 gives 0.163 and 0.075. It is a start-up scenario with its own selection run (§6.1), never a dial.

#### 3.3 When a hush happens, and how complete it is

- **Awareness.** At about 50 years after radio onset (Design) a civilisation knows its leakage can be heard.
- **Hush age** a_hush = 50 (1 − h) + 10^(0.7 + 1.6 k) years. Far-sighted minds anticipate (the first term shrinks); cohesive minds take longer to agree (the second grows: 5 years at k = 0.05, 182 years at k = 0.95). Range 8.5 to 213 years (AT-13); median among hushers 42 years.
- **Quiet** is a hush before 25 years: the minds that listened before they spoke. It is a label for evidence and the chronicle, not a separate rule.
- **Completeness.** After the hush the leak classes' EIRP is multiplied by 10^(−1−2k): 0.079 at k = 0.05, 0.0013 at k = 0.95 (AT-14). A fast-deciding, loosely held world hushes early but leaks a trace (factions that do not comply); a consensus world hushes late and completely. By the link budget the reach scales as the square root: 28 % to 3.5 % of the unhushed reach.
- **Waste heat and industrial gases are not hushed.** Wright et al. 2014's waste-heat approach assumes only energy conservation and thermodynamics, with "a small number of assumptions about ETI behavior"; a civilisation that uses a lot of energy cannot hide it. CF4 (half-life 50,000 years) and night lights stay as `sunholo/observe` 0.5.0 `techno` gives them. So "heat and gases, no radio" is the signature of a hush (or an ending, or fibre: §5.2).

#### 3.4 Why the leakage of most worlds stays on

A natural quieting with age, regardless of fear, would be a ladder row (universe-lab: "loudness changes with age"), not a temperament; it is not in v1. It matters to the reasoning (§5.2): the Archive must offer it as a hypothesis for any silence, and must never be sure. (Earth's own changing leakage is modelled as physics now: §4.2.2.)

#### 3.5 How dark is this galaxy? A hidden parameter of the universe (D-221 A1)

**The galaxy's darkness is not fixed.** Each universe draws a **darkness offset Δ** added to every mind's stranger trust (t' = clamp(t + Δ, 0.05, 0.95)), the same for every civilisation in that universe: a shared cultural climate, not a law of nature. No physical data constrains it.

**The prior: Δ uniform on [−0.35, +0.35]**, median 0 (neutral), keyed by (run seed, the universe's draw index, "darkness"), drawn with the universe's other parameters.
- *Why uniform:* no data says anything about its sign or size, and a flat prior over a bounded offset is the least-informative choice; the median stays at the neutral point the ruled beacon share was calibrated on.
- *Why ±0.35:* it is about the widest offset that leaves most minds' trust unclamped (at ±0.35, 61 % of minds still sit strictly inside 0.05–0.95; at ±0.45 only half), so stranger trust still varies inside every universe; and it contains the named dark-forest scenario (−0.3) inside its dark tail, so "the dark forest" is a possible universe, not only a setting.
- *What it does* (lattice, c fixed; AT-26):

| Δ | −0.35 | −0.3 | −0.2 | −0.1 | 0 | +0.1 | +0.2 | +0.3 | +0.35 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| beacon share | 0.006 | 0.012 | 0.032 | 0.062 | **0.100** | 0.142 | 0.184 | 0.226 | 0.248 |
| hush share | 0.307 | 0.285 | 0.237 | 0.189 | **0.140** | 0.095 | 0.058 | 0.031 | 0.021 |

**The ruled 0.1 becomes the median, not a cap (recommended; OQ-A6).** c is the cost of a deliberate act; it should not depend on how trusting everyone else is. So c stays pinned at the 10 % share **at Δ = 0**, and bright universes have more beacons (up to a quarter of technological worlds), dark ones fewer (down to 0.6 %). A cap at 0.1 would need c to rise with Δ, making the price of a beacon depend on other minds' psychology, which has no physical meaning, and it would hide half the prior's effect on what the ship hears. The cost is honest: observation.md's beacon row sweeps 0 to 0.1 with "No source", so its range would widen to 0–0.25 (Design, still no source; an attended design-repo edit, AM-A5).

**Revealed in the chronicle**, with the universe's other parameters (D-68: never on the wire before the end). Until then the Archive's darkness estimate (§5.2) is a real discovery: the ship is estimating a number that exists and differs from universe to universe. The **dark-forest start-up scenario** stays, fixing Δ = −0.3 instead of drawing it.

### 4. The dark forest: listeners, exposure, response

#### 4.1 Listeners

Every world that is technological when light arrives listens (galactic-web §2.2: a message is heard only by a receiver "in a state that listens"). Its dish is an effective area **A_L = A_ship · 10^(3x)**: from the ship's own 100 m dish (efficiency 0.70, 25 K; `sim/data/detect.ail`) to 1,000 times that for the most curious (Design; arrays of that size are within the literature's ambitions but no source fixes a value). It looks at each target star for 30 days (Design; the ship's own look). Transcended worlds: unknown whether anything listens (galactic-web OQ-W9); not listeners in v1.

#### 4.2 Exposure (pure geometry, from the listener's side)

An **emission** is (source, start, end, EIRP, bandwidth, beam axis and width). Exposure of listener L to emission e is the earliest galaxy time t with:
1. t ≥ t_start(e) + |L − source| (light has arrived; `sunholo/observe` `lightcone.seenAt`);
2. L inside the beam (`observe beacon.insideBeam`, or isotropic for leakage);
3. the S/N in A_L over 30 days ≥ 10 (the radiometer equation in `observe link`, the same `leakSnr` the ship uses, with L's receiver);
4. L is technological at t (`stateAt`).

| Emission | Source and geometry | When |
|---|---|---|
| **Earth's leakage** (TV carrier, radar, planetary radar, mobile towers) | Sol, isotropic (radar by its beam fraction, as `evidence.ail` treats it) | a time series per class from its real start (§4.2.1), changing as Earth's technology changed (§4.2.2) |
| **Earth's beam** to the ship | Sol, aimed at the newest plan's port; the beam covers the ray through the port and beyond (`earth_link.ail`, `lightcone.onBeamLine`) | while Earth sends |
| **The ship's plans home** | the ship, aimed at Sol; the cone continues past Sol | each commit (`earth_link.ail`'s messages) |
| **The ship's deliberate transmissions** | the ship: one star, a direction, or all-sky; power and beam chosen on the card (§4.4) | when sent |

Exposure is computed lazily: for an emission, only listeners inside its cone and its light sphere, drawn from the rare technological layer LL-18 already slices and memoises. It is a report on its own (`make loop-exposure`, AM6): "by year t, how many minds could have heard Earth's leakage, Earth's beam, the ship's plans, the ship's broadcast". Under D-219 nothing is cut for cost.

##### 4.2.1 When Earth started leaking (D-221 A4)

**The voyage starts in 2100** (D-221; provisional until the premise fixes the ship's technology era). Each leak class is an emission row with its real start, so its shell's outer edge at the start is 2100 minus that year, in light-years:

| Class | Start | Edge of its shell in 2100 | Source |
|---|---|---:|---|
| Television carriers | regular high-definition (≥ 240-line) public service from Alexandra Palace, **2 November 1936**; Berlin's 180-line station from March 1935, the 1936 Olympics broadcast live | 164 ly (165 for Berlin's weaker service) | Science and Media Museum chronology; Bundesarchiv |
| Military radar | Chain Home's first five stations operational **August 1938**, 21 by September 1939; the US SCR-270 in service 1940 | 162 ly (Design rounds the class to 1940, 160 ly, as D-221 states it) | Wikipedia (Chain Home; SCR-270), the only pages that opened |
| Radar to space | Project Diana's echo off the Moon, **10 January 1946** | 154 ly | IEEE Milestone |
| Planetary radar | the first radar echo from Venus, Goldstone, **March–May 1961** | 139 ly | JPL; NASA SCaN history |

The loudest classes, per Sullivan, Brown & Wetherill 1978, are TV video carriers and "BMEWS-type radar systems"; their follow-up puts Earth's leakage within reach of an Arecibo-class receiver at about 30 ly and of a Cyclops-class array (1,000 dishes of 100 m) at about 500 ly (Sullivan & Knowles 1985, summarising the 1978 work). In the game the reach is never quoted: it is the radiometer equation with the listener's dish (§4.1).

##### 4.2.2 Earth's leakage changes with its technology (D-221 A5)

Physics, now; no Earth decision involved:
- **Television moves to cable, satellite and digital.** Forgan & Nichol 2011: improving communications make Earth "radio quiet", so an SKA-class eavesdropper struggles beyond about 100 pc; Saide, Garrett & Heeralall-Issur 2023: TV transmitters are "no longer a major contributor". A dated example: the US analogue switch-off of 12 June 2009 (the Federal Register's record of the DTV Delay Act). The analogue carrier row therefore runs 1936 to a Design end (2010, the decade of the big switch-offs), at its registry EIRP; after it, a digital-broadcast row at lower narrowband detectability (Design, flagged: no source quantifies the decline, and the text will not invent one).
- **Mobile towers.** Saide et al. 2023 model them from real tower locations: peak leakage "~4GW", not detectable "within 10 light years" by a GBT-class telescope; even a full SKA falls about 100 times short. A row from 1990 at that EIRP, so it barely matters, which is the finding.
- **Fewer planetary radars.** The Arecibo 305 m telescope collapsed on **1 December 2020**, and NSF's 2022 solicitation did not include rebuilding it (NSF). The planetary-radar row's duty steps down in 2020 (Design: one of the two radars in regular use, `observation.md:938`, left).
- **The result in the game:** in 2100 Earth's loud analogue shell is a band between about 90 and 164 light-years from Sol, with a quieter Earth behind it. A listener inside 90 ly hears today's quieter Earth; one between 90 and 164 hears the loud twentieth century; one beyond hears nothing yet. Exposure, and so every response, follows that band.

A deliberate Earth hush, Earth's factions choosing silence, waits for world-minds' Earth society (D-221 A5).

#### 4.3 Response

A listener exposed to an emission reruns §3.1 for the specific case: the source's real distance d in place of R\* (T_b = 2d, T_h = d(1 + 1/v_w)), with S' its appetite then:

| S' | Response | What changes in the truth | What the ship can see |
|---|---|---|---|
| S' > c | **reach out** | first touch: its society is seeded (world-minds §1.2), and it may answer or beam (world-minds §9) | an answer, a new beam, at light delay |
| S' < −c | **hide** | if leaking: hush now (a_hush = its present age; completeness as §3.3); if beaconing: the beacon stops | leakage or a beacon gone in later light |
| S' < −c and it has web edges | **hide and warn** | as hide, plus an account to its known worlds (world-minds §7.1): fear of the source, as delivered evidence | others' messages mention the ship or Earth with fear |
| S' < −c, t' ≤ 0.15, b ≥ 0.75, a launcher | **strike** (§4.5.1), and hide | a salvo launched at the source's predicted position | a launch flash or a beam's waste heat, if caught; the hit |
| S' < −c, b ≥ 0.6, not a striker | **lure** (§4.5.3), and hide | a false beacon aimed at the source, or false accounts to its known worlds | a beacon that contradicts the world's other signs |
| otherwise | **watch** | the source joins its watch list (world-minds §3.2) | nothing |

(t' is the listener's stranger trust after the universe's darkness offset, §3.5.) A nearer source has larger discounted stakes on both sides, so near listeners react more strongly than far ones: at 500 ly, 14 % of exposed minds hide and 0.7 % strike (neutral darkness); at 20 ly, 64 % hide and 2.5 % strike (AT-24).

**Who strikes is rare by construction, and the deterrence literature is why.** Only a mind that already wants to hide (S' < −c), reads strangers as threats (t' ≤ 0.15) and accepts risk (b ≥ 0.75) strikes, and only with a launcher (§4.5.1). Korhonen 2013 argues that "rational decision-makers should avoid unprovoked attacks, because their success would be very difficult to assure"; Jebari & Asker 2024 that many unseen neighbours make restraint the focal point; Dam 2026 (preprint) that with an unknown set of players a first strike pays only when the chance of an unseen agent is below a threshold "generally under one half". On the other side, Jebari & Olsson-Yaouzis 2018's Hobbesian trap (fear drives both sides to the risk-dominant strategy) is why the rule exists at all. The thresholds are Design; the darkness offset moves how many minds pass them (0 % in the brightest universes, 3.6 % of exposed far listeners in the darkest; AT-24).

**Earth's own choice** is not in v1: Earth leaks freely, changing only as its technology changes (§4.2.2). Earth's factions have bases (§2.3), so world-minds' Earth society can later let Earth hush by the same rule (D-221 A5).

#### 4.4 The ship's transmissions: a deliberate choice with risk

A **transmit** action (attended, AM-A1) at rest or under way: content (a primer, a plan, a gift; galactic-web §3.1), target (one star, a direction, all-sky) and power. The card shows only View fields (D-21):
- the cone drawn on the chart, the stars the ship knows inside it, and the Earth year the light reaches each;
- the known minds in the cone (beacons, leakers, quiet worlds the ship has read) and the Archive's estimate of **unknown listeners** in it, from its darkness estimate and its own galaxy estimate (the ship's prior and records only: R7, R11);
- each advisor's stance (§5.3);
- what cannot be undone: "the light will keep travelling".

The ship's automatic plans home stay automatic; they are emissions too, and the exposure report counts them.

#### 4.5 Harm (D-221 A2): what a listener can do, computed inside the light-cone

Every harm obeys one causal bound. A listener at distance d from a source hears an emission at t_emit + d/c, takes a decision time τ (Design: its consensus lag 10^(0.7 + 1.6k) years, §3.3) and sends something at speed v:

    t_arrive = t_emit + d/c + τ + d_target/v          (v = c for a beam)

with d_target measured to where the target will be at t_arrive (`sunholo/observe` `lightcone`; positions from the ship's committed plan, which is all a listener can know). Nothing reaches anyone sooner, and the kernel asserts it (AT-22).

##### 4.5.1 Relativistic kinetic strikes

- **What it takes: a launcher, not a drive.** A projectile is pushed from home and the driver stays behind: Breakthrough Starshot's system model accelerates a 4.1 m sail to 0.2 c "for 9 minutes" (Parkin 2018); Lubin 2016's 50–70 GW array pushes a wafer craft to "about 26% the speed of light in about 10 minutes", and the same driver pushes 10,000 kg past 1,000 km/s. A listener gets a launcher at a technological age of 200 years (Design). Self-replicating probes are different: they need "other species have the drive" and wait for it (D-221).
- **Energy:** E = (γ − 1) m c², with γ from `sunholo/relativity` 0.15.0 `kinematics.gammaOfBeta` (the pinned version; no copy elsewhere; at β ≥ 0.1 the subtraction loses nothing that matters). 1 t at 0.5 c: γ = 1.1547, **E = 1.390 × 10¹⁹ J ≈ 3.32 Gt TNT** (AT-21). Yurtsever & Wilkinson 2018 give 150 g at γ = 2 as about 36 Mt. Design salvo: n projectiles of 1 t at 0.5 c, n = 1 + ⌊999 · (b − 0.75)/0.2⌋, so 3.3 Gt to 3.3 Tt by the striker's boldness (OQ-A8). The medium erodes a projectile on the way (Hoang et al. 2017: dust erodes about 0.5 mm of a gram-scale craft over N_H ~ 3 × 10¹⁷ cm⁻²); a tonne-scale slug loses a negligible share (Design statement; the check is AM10's).
- **Earth is predictable**: it is where it always was. **The ship is a hard target**: a listener aims at old light, the ship moves, and a strike lands only if the ship stays put from the moment its light left until t_arrive (resting near the listener, or a long study). And while the bubble is up, the wall "reflects every massive particle, dust included" (`physics/higgs-bubble.md:230`); whether that holds for a tonne at 0.5 c is a physics-spec question (OQ-A9). Landed or docked with the bubble down, the ship is as exposed as a world.
- **Can Earth or the ship see it coming?** Only if they catch the launch or the projectile. The launch: a driver of tens of GW for a gram-scale sail, and far more for tonnes, is a bright, brief source of laser light and waste heat, caught by a target that watches the launcher's star (world-minds §3.2's watch list and its chances: Earth watches every star within 20 ly at 0.5). Its light arrives at t_launch + d/c; the projectile at t_launch + d/v; the **warning is d(1/β − 1)** years: 20 years for a strike at 0.5 c from 20 ly, 80 years at 0.2 c (AT-23). The projectile itself: Yurtsever & Wilkinson predict CMB photons scattered off a relativistic hull make a THz–infrared source with "a rapid drop in temperature accompanied by a rapid rise in intensity", unlike any natural source; they give no detection range ("we are currently working to predict how far can we see this signature"), so the game gives the projectile no detection chance until a source does (Design, pure option). What a warning buys: for Earth, news (fear, arks; the Leavers grow); for the ship, the chance to leave.
- **Hits feed Earth's fate track.** `earth-fate-home.md` §2 decides the fate at N from the run's state, and the kernel has it (`truth.ail:345-360`, `revealFate`). A hit before N adds a fate modifier by energy (Design tiers, OQ-A8): below 10²⁰ J *wounded* (Earth's factions' fear rises, its beam may pause); 10²⁰ to 10²² J *broken* (Earth's sending stops, salvation-path progress set back); above 10²² J *sterilised* (an outcome of its own, reached only by the boldest strikers, b ≳ 0.92). Every tier is Design (OQ-A8); a single tonne (1.4 × 10¹⁹ J) wounds. The ship learns of a hit only by light: a flash, a silence, the beam gone (`shown_fate`'s light gate, `earth-fate-home.md` §2).

##### 4.5.2 Directed-energy beams

- **Bounded by diffraction.** A driver of aperture d holds a target-sized spot only out to L₀ = dD/2λ (Lubin 2016); beyond, the spot grows linearly with range. For a 10 km aperture at 1 µm the Airy spot (first-null diameter 2.44 λL/d) is 231 km at 0.1 ly, 2,308 km at 1 ly and 23,084 km at 10 ly (AT-25). Matching sunlight (1,361 W/m²) over the 10 ly spot needs 5.7 × 10¹⁷ W; 1 MW/m² on the ship at 1 ly needs 4.2 × 10¹⁸ W.
- **Visible as waste heat.** A driver of 10¹⁷–10¹⁸ W radiates most of that as heat; Wright et al. 2014's waste-heat search assumes only conservation of energy and thermodynamics. The ship's mid-IR reading of a world (§3.3) shows a beam-builder.
- **No warning beyond the beam.** Light from the driver and the beam arrive together. So beams are a near-range harm: a listener within a few light-years of a resting ship, or a very large builder against Earth. Photons pass the bubble wall (the ship sees out), so the ship is exposed to beams while the bubble is up.

##### 4.5.3 Lures and false accounts (deception)

A hider that is bold but not a striker deceives (Design rule, §4.3): it aims a **false beacon** at the source's star (the ship rests where it is heard; Earth's survey hears it), or it sends **false accounts** of the source to its own known worlds (world-minds §7.1), lowering their trust in Earth and the ship. Korhonen 2013 already counts deception among the reasons a wary mind distrusts any message; Hippke & Learned 2018 (preprint) work a lure through: a message headed "We are friends. The galactic library is attached". The tell the crew can find: a beacon from a world whose leakage is hushed, or a beacon from a world that never leaked at all; a lure answers nothing it is asked. A ship that flies to a lure rests near a hostile listener (§4.5.1, §4.5.2).

##### 4.5.4 Harmful messages: a hazard of the ship's own choice

Decoding (contact-console §4) a message from an unknown sender can hurt the decoder. Carrigan 2006 asks whether SETI signals "need to be decontaminated" (his 2004 abstract: they "might also contain harmful information"); Hippke & Learned 2018 argue "a message from ETI cannot be decontaminated with certainty", that the risk is "small, but not zero", and that printing a message on paper removes code but not the hazard in its meaning. In the game: a decode card offers **sandboxed** (slower: Design × 3 the crew time; no compute damage) or **direct** decoding. Directly decoding a deceiver's message (§4.5.3) costs Archive Memory Health (archive-voice §5; Design hit) and may plant a false account in the ship's records, flagged only when contradicted. Nothing here is forced on the ship; every harm is a consequence of its decision to listen closely.

##### 4.5.5 The symmetry: the ship is a weapon too

The relativistic ship is itself the most dangerous object in a listener's sky: the bubble can strike (D-203; `loop-landing-contact.md` §4), and Korhonen 2013 notes that starfaring capability "might be seen as a threat". So "hide and warn about the ship" is the rational response of a wary mind, not hostility, and the Archive says so. A captain who strikes (D-203) confirms every wary listener's prior; the evidence of a strike reaches others as `flash` and `damage` (world-minds §3.2) and moves their fear.

### 5. Reasoning from records: the player, the crew and the Archive

#### 5.1 What the ship can record

All from records the ship already makes (`evidence.ail`, `knowledge.ail`), each with the year its light left:

| Evidence | Recorded as | What it suggests (never proves) |
|---|---|---|
| A beacon heard, confirmed | `beacon` record, confirmed (loop-lab §1.6) | someone chose to be found: costly signalling's logic (a signal that costs more at the margin to a dishonest signaller is honest, Grafen 1990; Zahavi 1975) says it is a promise of intent |
| A beacon heard, later not seen again | `beacon` then "not seen again" | they stopped: fear, ending, or something heard them |
| Leakage heard | leakage record | a people who do not mind being heard, or have not thought about it |
| Leakage heard, later absent at a look deep enough to hear it | two looks at different light ages | hush, ending, fibre |
| Heat, CF4 or night lights with no radio at a look deep enough for ordinary leakage | technosignature confirmed + radio "not seen" | quiet, hushed, or a different technology |
| A change dated just after our light reached them | the ship's own emission times and the world's distance (the ship knows both) | they heard us. Or a coincidence |
| A launch flash or a beam-builder's waste heat at a star that heard us | a `flash` or mid-IR record at a watched star | someone is sending something; the warning is d(1/β − 1) years for a projectile, none for a beam |
| A beacon from a world whose leakage is hushed, or that never leaked | a beacon record beside the world's radio and technosignature records | a lure (§4.5.3), or an unusual people; the crew should ask before flying there |

"Deep enough" is a View number: the look's leak reach (`radioRestReachLy`) against the world's distance.

#### 5.2 The ship's hypotheses and the darkness estimate

For each world with any minds evidence, the ship keeps a posterior over **hypotheses**: beacon-builder, leaker, hushed, quiet, and the explanations that are not temperament: ended, transcended, natural quieting (fibre), never used radio. The likelihoods are **the Archive's own table** (Design), written from the literature as the Archive knows it; they are not the truth's c or shares, and they assume the literature's middle beacon share (0.05), not the truth's 0.1. So the Archive is honestly uncertain and can be wrong in a principled way. Memory Health (archive-voice §5) can blur the table further.

**The darkness estimate** is a Dirichlet over (beacon, leak, hide) shares with the Archive's prior (1, 1, 1), updated by each world's posterior as soft counts. It is shown as a range with the number of worlds it rests on: "of the minds we have read, about one in five chose to hide (wide: 6 worlds)". It is the ship's own estimate, never a truth share (D-68).

The Archive presents the theories as hypotheses, sourced (§5.4), and states which ones the ship's evidence fits. Hart's "monocultural fallacy", named by Wright et al. 2014 (any "they all stay quiet" answer must hold for every civilisation), is one of its arguments against a universal dark forest; the game's own mix makes it observable.

#### 5.3 Each advisor's reading and stance

An advisor's base comes from their department's OCEAN mix through §2. On a minds question they:
- **read** each world's hypotheses with a tilt: the log-odds of "hide" against the others shifted by 0.5·(1 − 2t_i) + 0.5·(1 − 2b_i) (Design): wary or timid advisors see fear in silence; trusting, bold ones see fibre or an ending;
- **stand** on transmitting by the same S as a civilisation: S_i with their own b, h, x and with q_i = (1 − w)(1 − t_i) + w · q̂, where q̂ is the ship's darkness estimate's mean hide share and w = n/(n + 4) for n worlds read (Design). Positive S_i backs sending; negative backs silence.

So the crew and the aliens literally use one equation, and a crew argument over a broadcast is the same argument a civilisation had with itself. Counsel's existing rules (guard, candour, confidence) still decide how they say it (`counsel.ail:17-26`). The words have no digits (D-21).

#### 5.4 Archive entries (drafts; real science; each lists its sources)

1. **"The Great Silence"**: Brin 1983's survey of explanations, including his "approach and avoidance" list: if the "Deadly Probes" scenario held, "knowledgeable ETIS would be cautious about leaking too much electromagnetic radiation"; a survey, not a verdict.
2. **"The dark forest"**: Liu Cixin's novel (2008): survival first; civilisations expand while matter is finite; chains of suspicion and technological explosion; some will destroy a civilisation that reveals itself. Yu 2015's revised rule, "concealment to avoid unknown risks". Then the counter-arguments: Korhonen 2013 (deterrence), Jebari & Asker 2024 (many neighbours make restraint focal), de Vladar 2013 (with uncertainty about the other, a small broadcast rate is optimal). Said as a hypothesis the evidence can test.
3. **"Should we speak?"**: the messaging debate: Haqq-Misra et al. 2013's expected-value rule; Gertz 2016 ("unwise, unscientific, potentially catastrophic, and unethical"); Billingham & Benford's call for a moratorium until the risks are discussed; the 2015 statement that "a worldwide scientific, political and humanitarian discussion must occur before any message is sent".
4. **"Why a beacon is a promise"**: costly signalling (Zahavi 1975; Grafen 1990) and the cost-optimised beacon (Benford, Benford & Benford 2010): narrow searchlight beams, short dwells, stars covered rising as the square of cost.
5. **"Heat cannot hide"**: waste heat (Wright et al. 2014); loud and quiet civilisations (Hanson et al. 2021: quiet aliens "are much harder to see").
6. **"Minds on one scale"**: why the crew are measured by OCEAN and strangers are not: OCEAN's lexical origin, the Tsimane (Gurven et al. 2013), HEXACO (Ashton & Lee 2007), animal temperament (Réale et al. 2007; Gosling & John 1999); and the five dials every mind has.
7. **"Who could hurt us, and how fast"**: the light-cone bound on every harm; the kinetic energy of a relativistic slug ((γ − 1)mc²: a tonne at half light speed carries about 3.3 gigatonnes of TNT); Starshot-class launchers (Parkin 2018; Lubin 2016); diffraction and the limits of beams; the THz glow a relativistic hull might show (Yurtsever & Wilkinson 2018); why the ship is a hard target and Earth is not; and why the ship itself frightens others (Korhonen 2013).
8. **"Earth's radio shell"**: 1936, 1938, 1946, 1961; the loud analogue century now a shell between about 90 and 164 light-years out; cable, fibre and mobile towers (Saide et al. 2023); Arecibo's fall in 2020; how far a listener could hear us (Sullivan et al. 1978; Sullivan & Knowles 1985; Forgan & Nichol 2011).

Entries go to the design repo's `lore/archive/` in its format; the Archive speaks in-world (D-67); numbers only from check values.

#### 5.5 Words (D-7)

Numbers and decisions come from the sim. AI writes: a species' names for its own traits; its messages in its voice (world-minds §12); the Archive's phrasing of a hypothesis; an advisor's line. Each is a recorded input with a pure fallback chosen by (hypothesis or stance band, evidence kind), keyed by seed. The model never picks a hypothesis or an outcome.

#### 5.6 The chronicle's reveal

At the end (with the universe's reveal; the loop's chronicle): for every world the ship heard or touched, its true base (a five-spoke glyph beside the crew's and Earth's), its policy and hush age, every exposure (which emission, when) and the response, beside the ship's last posterior; the universe's darkness offset Δ and its true shares beside the Archive's estimate (§3.5); every strike, beam and lure with its launch, its arrival and what the ship or Earth saw of it. "They hid in E.Y. 1,148, four years after our beam reached them" is said only here as fact.

### 6. The selection and measurement

#### 6.1 Interaction with the selection bands

The selection (`universe.ail:171-179`; `found ∈ [3, 800]`, `ended ≥ 10`, `late ≥ 0.25`; acceptance p = 0.0276, one in 36.2, `truth.ail` `selectAcceptance`) counts living detectable civilisations with φ(L), the share of a lifetime during which at least one ladder class is on and in reach, built from the reach knots (`universe.ail:140-160`) with Design duty shares per lifetime: radar 0.05–0.20, beacon 0.02–0.40, mid-IR 0–0.80.

**Aligned now (D-221 A3: judge a universe by the rules it is played with).** Under mindRules ≥ 1 the selection uses a new setting whose knots carry the truth's own shares; mindRules 0 keeps today's setting and pin, so old runs replay.
- **Beacon column:** the truth's share at each lifetime knot: 0.1 × the share of a lifetime after the beacon is built (a_beacon = 50 + 10^(0.7 + 1.6k) years, k uniform), at the universe's Δ: 0.019, 0.090, 0.099, 0.100, 0.100, 0.100 for L = 10², 10³, 10⁴, 10⁵, 10⁶, 10⁸ years at Δ = 0. Today's knots use 0.02, 0.12, 0.30, 0.40, 0.35, 0.25.
- **Radar/TV column:** today's duty × (1 − f_hush + f_hush · min(1, a_hush/L)), the hushers' leakage on only until their hush (the residual trace after it is below 3 % of the volume and is left out): × 0.933, 0.868, 0.861, 0.860, 0.860, 0.860 at Δ = 0.
- **Mid-IR column:** unchanged (heat is not hushed). **Temperament never touches L or the ending**, so `ended` and `late` move only through φ.
- **Darkness enters the acceptance test** (the honest reading of "the rules it is played with", OQ-A7): the knots depend on Δ, so p is integrated over the prior by 5-point Gauss–Legendre on [−0.35, 0.35].
- **Volume factors are today's** (the beacon's reach covers the 3,000 ly sphere under both today's 5 × 10¹³ W design beacon and the truth's 10¹⁷ W one). That beacons aim only at listed living stars within about 464 ly of their builder is a further mismatch the closed form cannot see; AM5 measures it in voyages.

**How far one-in-N moves** (computed 2026-12-19 with the package's own `selection.acceptanceProbability`, grid 4, from a scratch module that reproduced today's pin p = 0.027618610155051158 exactly; AT-27):

| Setting | p | one in N |
|---|---:|---:|
| Today (`stapledon3000LyAgedSetting`, the kernel's pin) | 0.027619 | **36.2** |
| Beacon column aligned only (Δ = 0) | 0.023231 | 43.0 |
| Beacon and hush aligned, Δ = 0 | 0.022992 | 43.5 |
| Aligned, integrated over the darkness prior | **0.023094** | **43.3** |
| …at Δ = −0.317, −0.188, 0, +0.188, +0.317 (the quadrature nodes) | 0.02088 … 0.02564 | 47.9, 46.4, 43.5, 40.6, 39.0 |
| Dark-forest scenario (Δ = −0.3 fixed) | 0.020766 | 48.2 |

So aligning costs about **one fifth more luck (36.2 → 43.3 draws)**, almost all of it from the beacon column (the old knots assumed 30–40 % of long-lived worlds beaconing; the truth has 10 %). Hushing adds little because waste heat dominates long-lived worlds' detectability. The darkness prior tilts accepted universes only mildly toward brightness: acceptance at the brightest node is 1.23 times that at the darkest. New games pin the new p; the scratch module was deleted, and AM5 commits the computation and the pin and measures contacts per voyage.

#### 6.2 Measurement plan (after LL-18)

`make loop-minds` (existing), extended with a third table, seeds 1..12 × the four personas, mindRules 0 against 1, and the dark-forest scenario:
- **contacts per voyage**: beacons heard, leakers heard, quiet worlds read by heat or gases, minds reached alive;
- **evidence mix**: how many worlds give each evidence row of §5.1;
- **the darkness estimate** at the end against the truth's shares (|error|, and how many worlds it rests on);
- **exposure** (mindRules 2): listeners exposed by each emission kind by year; responses by kind;
- **the persona sweep** (MAP-Elites illumination, not a score): descriptors (a) emissions sent per ship year, (b) share of exposed listeners that hid. The Beacon-Sprinter (Broadcaster) should land high on both, the Archive-Skeptic (Steerer) mid, the Earth-Tethered (Observer) low. Facts recorded per run: answers, hidings, warnings, contacts lost to hiding.

### 7. Check values and guardrails

#### 7.1 Check values (AT; free ids, checked in both repos and all remote design branches)

Values from the scratch oracle (a throwaway spike in the session scratchpad, not committed; AM0 writes the committed oracle `tools/alien_temperament_ref.py`, role `oracle`, and reproduces each).

| Id | Quantity | Value | Tolerance |
|---|---|---|---|
| AT-1 | β, so that S(0.5, 0.5, 0.5, 0.5) = 0 | 11/14 = 0.785714… | exact |
| AT-2 | H(0.05), H(0.5), H(0.95) | 12.589, 100, 794.33 years | 0.7 % (the integer LUT's interpolation, §8.4) |
| AT-3 | d(0.5, 1000), d(0.5, 5500) | 0.090909, 0.017857 | 2 ppm |
| AT-4 | d(0.05, 1000), d(0.95, 1000) | 0.012433, 0.442688 | 0.7 % |
| AT-5 | S, open mind (b 0.5, h 0.9, x 0.9, t 0.9) | +0.225628 → beacon | 0.7 % |
| AT-6 | S, wary mind (b 0.2, h 0.9, x 0.5, t 0.1) | −0.225619 → hush | 0.7 % |
| AT-7 | S, short horizon (b 0.5, h 0.1, x 0.5, t 0.5) | +0.000191 → leak | 0.7 % |
| AT-8 | S, bold but wary (b 0.9, h 0.9, x 0.5, t 0.2) | −0.068400 → hush | 0.7 % |
| AT-9 | S at the midpoint | 0 → leak | exact |
| AT-10 | c, the 90th percentile of S over the 18⁴ midpoint lattice of [0.05, 0.95] | 0.039957 (39,957 ppm) | the integer pipeline's value is pinned |
| AT-11 | shares over the lattice: beacon, hush, quiet (a_hush < 25 y; cohesion is independent of S) | 0.1000, 0.1400, 0.035 | 0.001; quiet 0.003 |
| AT-12 | dark-forest shift −0.3 in t: beacon, hush | 0.0123, 0.2845 | 0.001 |
| AT-13 | a_hush at (k, h) = (0.05, 0.95), (0.5, 0.5), (0.95, 0.05), (0.5, 0.9) | 8.526, 56.623, 213.459, 36.623 years | 0.01 y |
| AT-14 | residual leak factor at k = 0.05, 0.5, 0.95 | 0.07943, 0.01, 0.001259 | 0.7 % |
| AT-15 | keyed draws: share of beacon among 10⁵ keyed worlds (the kernel's own draw) | 0.100 | ± 0.003 (3σ) |
| AT-16 | OCEAN map: neutral (50 ×5) → all 0.5; archive mix (85, 80, 30, 55, 40) → (0.5275, 0.5800, 0.6150, 0.5950, 0.5675); an anxious profile (N 90, rest 50) → (0.4480, 0.4800, 0.5000, 0.4000, 0.4200); extreme (O 100, C 0, E 100, A 0, N 0) → (0.95 clamped, 0.50, 0.90, 0.70, 0.25); the four Earth factions as §2.3; every department within 0.43–0.66; the stance S of the anxious profile −0.007458 (silence), of the archive +0.016138 (send) | bases exact in ppm; S within 0.7 % |
| AT-17 | exposure geometry: a listener 100 ly from Sol on the ray through a port, Earth beam sent at t = 10 | exposed at t = 110 | exact |
| AT-18 | exposure: a listener 100 ly from Sol, 5° off that ray, the same beam | never | exact |
| AT-19 | response: the AT-6 mind exposed at d = 50 ly | hide | — |
| AT-20 | twin truths with identical records give identical hypotheses, darkness and advisor stances | equal | exact |
| AT-21 | kinetic energy (γ − 1)mc², 1 t at 0.5 c (`sunholo/relativity`) | γ 1.154701, 1.3904 × 10¹⁹ J, 3.323 Gt TNT (4.184 × 10¹⁸ J/Gt); 1 t at 0.2 c: 1.853 × 10¹⁸ J | 10⁻⁶ relative |
| AT-22 | light-cone arrival: emission at t = 0 from Sol, listener 20 ly, τ = 10 y, return to Earth at 0.5 c | hears at 20, launches at 30, arrives at 70; and no harm ever arrives before t_emit + 2d/c (property test over random cases) | exact |
| AT-23 | warning time d(1/β − 1) from a caught launch: d 10, 20, 100 ly at β 0.5; 20 ly at 0.2 | 10, 20, 100 y; 80 y | exact |
| AT-24 | strike and hide shares among exposed listeners (lattice; strike: S' < −c, t' ≤ 0.15, b ≥ 0.75): at 500 ly / 20 ly, Δ = 0 | hide 0.1400 / 0.6391; strike 0.0072 / 0.0247; at Δ = −0.35: strike 0.0359 / 0.1111; at Δ = +0.35: 0 / 0 | 0.001 |
| AT-25 | Airy first-null spot 2.44 λL/d for λ = 1 µm, d = 10 km at 0.1, 1, 10 ly; power for 1,361 W/m² over the 10 ly spot | 230.8 km, 2,308 km, 23,084 km; 5.70 × 10¹⁷ W | 10⁻³ relative |
| AT-26 | beacon and hush shares against Δ (the §3.5 table) | as tabled | 0.001 |
| AT-27 | selection p: today's setting reproduces the kernel pin; aligned and integrated over the darkness prior | 0.027618610155051158 (exact); 0.023094 (one in 43.3) | pin exact; aligned 10⁻⁶ relative |
| AT-28 | Earth's leak shells in 2100: TV 1936, radar 1940, Moon 1946, planets 1961 | 164, 160, 154, 139 ly | exact |

#### 7.2 Firewall: rule R11 (or the next free number when it lands)

`tools/loop_firewall.sh` gains R11:
- `sim/loop/mind.ail` (the base, the OCEAN map, the appetite equation: public science, used by the crew too) may be imported by clients and by `counsel.ail`; `sim/loop/temper.ail` (alien draws, c, policies, listeners, exposures, responses) is a **truth module**, listed with `truth.ail` under R1 and R3.
- No View field is named like an alien trait, appetite, policy, hush age, listener dish, exposure, response, the darkness offset, a launch that has not been seen, or a lure flag; the chronicle's reveal is the one exception, after the end (as the universe reveal is today).
- `sim/loop/reading.ail` (hypotheses, darkness) imports neither `truth` nor `temper`, and reads only the View and the ship's records (like R9 for counsel). Twin-truth control AT-20.
- Controls (mutants the guard must catch): a client importing `temper`; a View field `appetite`; `reading.ail` reading `c`; the Archive's likelihood table importing the truth's shares.

#### 7.3 Pathology guardrails (`make loop-temper-guard`; findings go to Mark, nothing is tuned)

- **No dominant ship policy**: across the sweep, neither "transmit everything" nor "never transmit" is better on every recorded fact in most seeds.
- **Broadcast is a real gamble**: in a majority of seeds where the Broadcaster sends to at least 5 exposed listeners, at least one reaches out and at least one hides.
- **No dead outcome**: under mindRules 1 each outcome (beacon, leak, hush, quiet) occurs among heard or read worlds in at least one seed of 12; each response occurs in at least one seed under mindRules 2 (strike and lure across the darkness prior, or in the dark-forest scenario, since they are rare by construction).
- **Causality guard**: no harm arrives before t_emit + d/c + d_target/c (AT-22, a property test).
- **No dominant silence**: across the persona sweep, a ship that never transmits must not dominate one that does on every descriptor; if it does, the harm tiers are too high (finding, never auto-tuned).
- **No dead evidence**: every evidence row of §5.1 occurs in some seed.
- **Leak guard**: no truth value in any View (R11) and the darkness estimate never equals a truth share by construction (its prior and likelihoods are the Archive's).

### 8. Versions, state and the VM

#### 8.1 Versioning

`Setup.mindRules: int` (a new Setup field; Setup is not GameState): 0 = today (flat beacon 0.1, leakage always on, no exposure); 1 = §1–§3 (policies decide beacons and hushes); 2 = 1 plus §4.1–§4.4 (exposure and responses); 3 = 2 plus §4.5 (harm) and Earth's time-varying leakage. The darkness offset applies from 1; mindRules ≥ 1 also selects the aligned selection setting and its pin (§6.1). New games play the newest the kernel offers. The run header writes `"minds": n` only when n > 0 (`record.ail:84-100`'s pattern), so every run recorded before carries no key, decodes as 0, and replays byte-identically (`make replay`, the replay goldens).

#### 8.2 State: GameState stays at 42 fields

- Base, policy, hush age, the darkness offset: pure functions of (seed, world) or (seed, universe draw); nothing stored.
- Launches, projectiles in flight, lures and hits (mindRules 3): inside `Truth.minds`, committed at events; a projectile is (launch time, origin, target, aim point, mass, β), its arrival a pure function of those.
- Exposures and responses (mindRules 2): a new field `minds` inside `Truth` (`truth.ail:76`), not GameState. Committed only at events, like world-minds' commits.
- The ship's transmissions, hypotheses and darkness estimate: a new field `minds` inside `Knowledge` (`knowledge.ail:87`), the ship's own records, the same place the hunt's records went to keep 42 fields.

#### 8.3 Strict VM, integer maths

Every quantity is an int in ppm. Products are formed in int64 and divided stepwise (10¹²/10⁶). d(h, T) = H_milliyears · 10⁶ / (H_milliyears + 1000 T). H comes from a 21-knot LUT of 10^(1+2h) in milli-years with integer linear interpolation (relative error under 0.7 %, AT-2), shared with world-minds' half-life (one function). 10^(0.7+1.6k) and 10^(−1−2k) use the same LUT technique. c is pinned as the integer pipeline's own 90th percentile over the lattice, so the kernel and the oracle agree exactly on the threshold. No floats enter a policy. `make strict` covers `mind.ail`, `temper.ail` and `reading.ail`; `make parity` covers them.

#### 8.4 The world-minds change (a section the loop can apply to `loop-world-minds.md` §1.1)

**Recommendation: rename the five axes to the base, now, while nothing is built.** LL-14 (WM1) builds the one-faction σ and `Setup.societyRules`; it reads no axis except, possibly, the half-life. A one-to-one declared mapping would also work, but it would leave two vocabularies for the same five numbers in every later slice, every check value and every screen. Renaming costs one text pass over a design doc; a mapping costs a translation layer forever. Every formula keeps its meaning; three flip sign.

**Changes to `loop-world-minds.md`, ready to apply** (a later loop edit; this doc only adds a cross-reference note there):

1. §1.1, the table: replace the five rows with

   | Engine axis (ppm) | Was | Engine parameter it sets (all Design) |
   |---|---|---|
   | `cohesion` k | consensusTempo (same direction) | λ_i = 0.2 + 0.6·k; quorum 0.5 + 0.25·k of power |
   | `strangerTrust` t | silenceCourtesy, flipped: t = 1 − s | openness anchor ω₀ = t; appraisal of being seen and landed on raised by t (§3.3) |
   | `boldness` b | entropyDread, flipped: b = 1 − e | every fear gain × (1.5 − b) |
   | `curiosity` x | expansionDrive (same direction) | maps and drives welcomed; lower threshold for rivalry; spreads what it is given to allies |
   | `horizon` h | archivalReverence (same direction) | half-life H = 10^(1 + 2h) years, 10 to 1,000 |

   and the paragraph above it: "The engine reads the shared mind base of [loop-alien-temperament.md](loop-alien-temperament.md) §1, the same five traits the crew have through OCEAN (§2 there). A species' own named axes map onto them by a declared table per species."
2. §1.2 "Temperament": "the world's own base (`loop-alien-temperament` §1.3; range 0.05–0.95, keyed (seed, world, "mind", trait)) plus a keyed offset per faction per trait in ±0.3, clamped". IO2's `seedAlienValueProfile` is no longer the source.
3. §1.4 Earth's factions: replace the "Temperament sketch" column with each faction's OCEAN mix and its base by `loop-alien-temperament` §2.3.
4. §3.1 the `voice` field: "the speaker's base (five traits); for the ship, the speaking cohort's base by `loop-alien-temperament` §2".
5. §3.3's "Axis that bends it" column: "silence −" → "stranger trust +"; "dread +" → "boldness −"; "dread × fear gain" → "(1.5 − boldness) × fear gain"; "expansion +" → "curiosity +"; "reverence −" → "horizon −".
6. §6.3, §7 and §9: "expansion" → "curiosity" and "fear … dread" → "fear … low boldness" where they name the axes; "openness" (ω) is an attitude, not a trait, and keeps its name.
7. Check values SD-*: any row that states an axis value converts by t = 1 − s, b = 1 − e; the numbers that follow are unchanged.

LL-14's scope is untouched: σ, `Setup.societyRules` and the one-faction reduction read no trait, and H's formula is the same function (§8.3's LUT, shared).

### 9. Cost to us

Mark asked whether one scale for everyone is too much of a rewrite. **It is not: no published package changes, about 100 lines of existing kernel code change, and the rest is new code in new modules.** D-221's additions (harm, Earth's leak history, the aligned selection) add about 30 changed lines (the fate hook, the leak classes) and about 1,100 new ones; `sunholo/relativity` already exports what (γ − 1)mc² needs, so it too is unchanged.

| Where | What changes | Existing lines changed | New lines (code + tests) |
|---|---|---:|---:|
| `sunholo/social_dynamics` 0.5.0 (`personality`, `influence`) | nothing. OCEAN, major events and FJ stay as published | 0 | 0 |
| `sunholo/crew_core` 0.7.0 / 0.8.0 (`cohorts`, `driftWith`, LL-6) | nothing. Cohort W is built by contact, not by personality (`loop-world-minds.md` §8.1) | 0 | 0 |
| A later `social_dynamics` 0.6.0 `base` module (optional, after the kernel version settles; D-185 kernel first) | the base type and the OCEAN map, moved from the kernel so the crew lab can use it | 0 | 180 |
| `sim/loop/counsel.ail` | an advisor's base from the department mix (one call to `mind.fromOcean`); the reading tilt and the stance on minds cards (§5.3). Guard, candour, confidence untouched | 0 | 120 + 150 |
| `sim/loop/mind.ail` (new, public) | base type, LUTs, OCEAN map, appetite, policy, hush timing | — | 350 + 250 |
| `sim/loop/temper.ail` (new, truth) | alien draws, the two pinned constants, policies per world, listeners, exposure, responses | — | 650 + 400 |
| `sim/loop/reading.ail` (new, ship) | hypotheses, darkness estimate | — | 350 + 250 |
| `sim/loop/harm.ail` (new, truth) | strike and lure rules, salvo, light-cone arrival, warning, beam spot, hits to the fate modifier; harmful decoding | — | 450 + 300 |
| `sim/loop/truth.ail` fate (`:345-360`) | a pre-N hit modifier read by `revealFate`; old fates unchanged at mindRules < 3 | about 20 | 60 |
| `sim/universe.ail` | the aligned setting (a new exported setting; the old one stays) and the Δ quadrature; `combineIndependent`, `clampShare` reused in-module | 0 | 120 |
| `sim/evidence.ail` leak classes | per-class start dates and the post-2009/2020 rows (§4.2.2) under mindRules 3 | about 10 | 80 |
| `sim/evidence.ail` | `hasBeacon` asks the policy under mindRules ≥ 1; the leak classes scale after a hush | about 40 | 60 |
| `sim/loop/types.ail`, `record.ail`, `session.ail` | `Setup.mindRules`, the header key, its decode | about 30 | 20 |
| `sim/loop/truth.ail`, `knowledge.ail` | one field each (`minds`), wired through | about 20 | 40 |
| `tools/loop_firewall.sh` | R11 and its controls | about 10 | 40 |
| `tools/alien_temperament_ref.py` (oracle) and `tools/python-allowlist.txt` | the check values | — | 250 |
| `mk/loop-temper.mk` | `loop-temper-test`, `loop-temper-guard`, `loop-exposure` | — | 40 |
| `loop-world-minds.md` | §8.4's rename (a doc pass; WM is unbuilt) | — | — |
| Screens, TUI, companion, Archive entries (attended) | the minds strip, the five-dial chart, the transmit card, the reveal; six entries | — | 400–700 |
| **Total** | | **about 130** | **4,300–5,500** |

The world-minds design gains its foundations instead of losing work: its formulas are unchanged, three axes flip sign in the text, and the voice field it left undefined for humans is defined.

### 10. Milestones

Each slice is sized for a 60–90 minute executor run. **Loop** slices are pure kernel or measurement, headless, checked by commands; **attended** slices are anything seen or heard, Archive copy, and rulings (mission-loop routing).

| Id | Slice | LOC | Who | After | Checked by |
|---|---|---:|---|---|---|
| AM0 | The oracle `tools/alien_temperament_ref.py` (role `oracle`) reproducing AT-1..AT-14 and AT-16, and printing the integer pipeline's c | 250 | loop | — | `python3 tools/alien_temperament_ref.py --check`; `make python-guard` |
| AM1 | `sim/loop/mind.ail`: base, LUTs, `fromOcean`, `appetite`, `policyOf`, `hushAge`, `residual`; tests against the oracle | 600 | loop | AM0 | `make loop-temper-test`; `make strict`; `make parity` |
| AM2 | `sim/loop/temper.ail` draws and policies per Target; AT-15; R11 truth-module half and its controls | 350 | loop | AM1 | `make loop-temper-test`; `make loop-firewall` |
| AM3 | Kernel wiring under `mindRules` 1: beacons from the policy and `a_beacon`, leakage scaled after `a_hush`; Setup field, header key; old runs replay | 400 | loop | AM2, **LL-18** | `make loop-replay-test`; `make loop-test`; `make loop-tui-golden` unchanged at mindRules 0 |
| AM4 | Measurement: `make loop-minds` third table (§6.2) at mindRules 0, 1 and the dark-forest scenario; finding written into this doc | 150 | loop | AM3 | `make loop-minds` |
| AM5 | Aligned selection (D-221 A3): the new setting and the Δ quadrature in `universe.ail`, a new pin for mindRules ≥ 1 (AT-27: today's pin exact; aligned about 0.0231); then measure contacts per voyage against the old setting | 220 | loop | AM3 | `make loop-temper-test`; `make loop-minds` (a fourth table); `make loop-replay-test` |
| AM6 | Exposure (mindRules 2, part 1): emissions (Earth leakage, Earth beam, ship's plans), listeners, exposure times; AT-17, AT-18; `make loop-exposure` report | 650 | loop | AM3 | `make loop-temper-test`; `make loop-exposure` |
| AM7 | `sim/loop/reading.ail`: hypotheses and darkness from records; View fields; R11's reading half; AT-20 | 600 | loop | AM3 | `make loop-temper-test`; `make loop-firewall` |
| AM8 | Responses: hide and watch in the truth; reach out and warn as world-minds events (a recorded first-touch event until WM1 lands); AT-19; the guardrails | 450 | loop | AM6, AM7 | `make loop-temper-test`; `make loop-temper-guard` |
| AM9 | Counsel: advisors' base, reading tilt, stance (data only; counsel goldens); the persona sweep's descriptors | 270 | loop | AM7 | `make loop-counsel-test`; `make loop-temper-guard` |
| AM10 | **Strike and lure slice** (mindRules 3, headless): `harm.ail`; strike and lure responses; projectiles with light-cone arrival, warning from a caught launch, the bubble rule as ruled under OQ-A9; hits to Earth's fate modifier; AT-21..AT-25; a `make loop-harm` report ("by year t: launches, arrivals, warnings, hits, lures, by darkness") | 750 | loop | AM8 | `make loop-temper-test`; `make loop-harm`; `make loop-temper-guard`; `make strict`; `make parity` |
| AM11 | Earth's leak history (mindRules 3): per-class start dates, the analogue end and the Arecibo step; AT-28; exposure report shows the 90–164 ly shell | 200 | loop | AM6 | `make loop-temper-test`; `make loop-exposure` |
| AM12 | Harmful decoding: the sandboxed/direct decode choice as data, the Archive Memory Health cost, false accounts flagged on contradiction | 250 | loop | AM10 | `make loop-temper-test`; `make loop-firewall` |
| AM-A1 | The transmit action and card (TUI and companion); a think-aloud run with Mark | 250 | attended | AM8, AM9 | Mark's play; `make loop-tui-golden` |
| AM-A2 | The minds strip on world cards and the shared five-dial chart (crew, Earth, aliens as the ship estimates them); visual first | 250 | attended | AM7 | Mark's play; screen goldens |
| AM-A3 | Six Archive entries (§5.4) in the design repo's `lore/archive/`, each source re-opened by a second reader | docs | attended | — | design repo review |
| AM-A4 | The chronicle's reveal (§5.6) | 150 | attended | AM8 | Mark's play |
| AM-A5 | Rulings OQ-A6..OQ-A10; the observation.md beacon-row range (0–0.25) and earth-fate-home §2's pre-N hit modifier in the design repo; the physics spec's answer on macroscopic projectiles at the bubble wall | docs | attended | — | the ledger; design repo review |
| AM-A6 | Strike, beam and lure on screen: the launch flash, the warning, the hit seen from the ship, the lure's tell; Archive entries 7 and 8; visual first | 300 | attended | AM10, AM11 | Mark's play; screen goldens |

Order: AM0 → AM1 → AM2 → (LL-18) → AM3 → {AM4, AM5, AM6, AM7} → {AM8, AM9, AM11} → AM10 → AM12 → attended. AM10 waits on OQ-A9's ruling only for the bubble rule; until then it treats the wall as reflecting (the spec's text) and says so in its report.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-T1 | The oracle reproduces AT-1..AT-14 and AT-16 from this doc's text alone | `python3 tools/alien_temperament_ref.py --check` |
| AC-T2 | `mind.ail` matches the oracle on every AT row within its tolerance, on the strict VM and the interpreter, bit-identically | `make loop-temper-test`; `make strict`; `make parity` |
| AC-T3 | The kernel's keyed draws give a beacon share of 0.100 ± 0.003 over 10⁵ worlds (AT-15), and no universe parameter, dial or selection value enters a policy (a mutant that reads the list radius fails) | `make loop-temper-test` |
| AC-T4 | Every run recorded before mindRules replays byte-identically; at mindRules 0 every screen golden is unchanged | `make loop-replay-test`; `make loop-tui-golden` |
| AC-T5 | GameState still has 42 fields | `make loop-test` (a field-count check added in AM3) |
| AC-T6 | R11 holds and catches its four controls; twin truths with identical records give identical readings and stances (AT-20) | `make loop-firewall`; `make loop-temper-test` |
| AC-T7 | Exposure geometry: AT-17 and AT-18, and an exposure is never earlier than light allows (a property test over random listeners) | `make loop-temper-test` |
| AC-T8 | The guardrails of §7.3 run and report; a finding, not a tuning | `make loop-temper-guard` |
| AC-T9 | The measurements of §6.2 and §6.1 are in this doc, at mindRules 0 and 1 and the dark-forest scenario, after LL-18 | `make loop-minds` |
| AC-T10 | No digit in any generated word; every AI output is a recorded input with a fallback | `make loop-archive-leak`; `make loop-voices-test` |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The model looks measured when it is a reading of a debate | Every constant is labelled; §3.1 says it is one reading of Haqq-Misra et al.'s framing; the Archive presents rival theories; the dark-forest scenario and the pure option (mindRules 0) are always available |
| Hushing cuts what the ship can hear, so contacts per voyage fall | Measured first (AM4) after LL-18; heat and gases are not hushed; the selection is aligned (AM5, one in 43.3) and contacts per voyage measured against the old setting |
| Harm makes silence dominant: a captain who never transmits always does better | The no-dominant-silence guardrail (§7.3) on the persona sweep; strikes are rare by construction and Earth's leakage already exposes it whatever the ship does; a finding, never auto-tuned |
| Strike numbers look measured | Only the light-cone, (γ − 1)mc² and diffraction are physics; who strikes, salvo size and fate tiers are Design, labelled, and OQ-A8; no paper on relativistic kill vehicles exists to lean on (verification log) |
| The shared scale makes aliens look human | The scale is built from decision theory and behavioural ecology; humans cluster mid-scale, aliens span it (§1.4); species keep their own words |
| The OCEAN map over-claims | Signs only from published correlations; weights Design and small; check values pin the map; counsel's existing OCEAN rules are untouched |
| The Archive's reading leaks the truth | Its likelihoods and prior are its own (§5.2) and assume the literature's middle beacon share, not the truth's; R11; twin-truth control |
| Exposure costs minutes at a new position | Lazy, per emission, over the rare technological layer LL-18 already slices and memoises; measured in AM6 against the M6 budget; never cut by reach (D-219) |
| Two vocabularies drift (world-minds and this doc) | §8.4 renames world-minds' axes before WM is built |

## Open questions for Mark

Checked first against the design repo (contact-console §7 rules "not OCEAN" for aliens and a declared mapping; seti-factors lists the dark forest as a scenario; observation.md fixes the beacon range 0–0.1; galactic-web leaves transcended listeners and other travellers open). These are what remains.

**Ruled (D-221, Mark attended 2026-12-19):**

| Id | Question | Ruling | Where |
|---|---|---|---|
| OQ-A1 | How dark is the default galaxy? | Not fixed: a hidden per-universe parameter from a wide prior, neutral median, revealed in the chronicle; the dark forest stays a named scenario | §3.5 |
| OQ-A2 | Can listeners harm Earth or the ship? | Yes, computed exactly inside the light-cone: kinetic strikes, beams, lures, harmful decoding; self-replicating probes wait for "other species have the drive" | §4.3, §4.5 |
| OQ-A3 | Re-fit the selection? | Align the beacon and hush columns with the truth now; AM5 stays the measurement | §6.1 (one in 36.2 → 43.3) |
| OQ-A4 | Earth's radio age at the start | The voyage starts in 2100 (provisional until the premise fixes the ship's era); leak ages by class | §4.2.1 |
| OQ-A5 | Earth's own leakage | Changes with technology as physics now; a deliberate Earth hush waits for world-minds' Earth society | §4.2.2 |

**New:**

| Id | Question, in plain words | Options | Recommendation |
|---|---|---|---|
| OQ-A6 | **Is the ruled one-in-ten beacon share the median universe or a ceiling?** | (a) median: bright universes have up to a quarter beaconing, dark ones almost none; (b) cap: no universe exceeds one in ten | **(a).** The cost of a beacon stays one constant; a cap would make it depend on everyone else's psychology. The design repo's beacon row (0–0.1, "No source") widens to 0–0.25 (AM-A5). |
| OQ-A7 | **Does the selection of playable universes see the darkness offset?** Dark universes hold fewer beacons, so slightly fewer pass the "found" band. | (a) yes: integrate over the prior (accepted universes lean mildly bright: acceptance 1.23 × at the brightest node against the darkest); (b) no: select at neutral darkness, then draw Δ | **(a).** "Judge a universe by the rules it is played with" (D-221 A3); the lean is small and real, and the chronicle reveals both. |
| OQ-A8 | **How big are strikes, and what does a hit do to Earth?** | Design salvo 1 to 1,000 tonnes at 0.5 c by boldness; fate tiers wounded (< 10²⁰ J), broken (10²⁰–10²² J), sterilised (> 10²² J) | **Accept as Design for AM10,** then tune only on AM10's `loop-harm` report and Mark's play (never to a target number). Earth-fate-home §2 gains the pre-N modifier in the design repo. |
| OQ-A9 | **Does the bubble wall stop a tonne at half light speed?** The spec says the wall "reflects every massive particle, dust included" (`physics/higgs-bubble.md:230`), which would make the ship immune to slugs while the bubble is up. | (a) yes, the wall reflects it (the spec's reading); (b) the spec rules on macroscopic projectiles separately | **(a) until the physics spec says otherwise**: it is the spec's text, and it leaves the ship exposed where the story needs it (bubble down, landed, docked; beams always). A physics-spec question for AM-A5. |
| OQ-A10 | **Can anyone see a slug in flight?** Yurtsever & Wilkinson 2018 predict a distinctive THz–IR glow from a relativistic hull but give no detection range. | (a) no detection until a source gives a range (pure option); (b) a Design range | **(a).** Only the launch is seen. Revisit if the authors or another source publish a range. |

The pace-of-life coupling (§1.3) is built only as an off-by-default sweep variant and needs no ruling unless AM4 suggests it changes play.

## Verification log

Every external source cited above was opened on **2026-12-19** by a web-reading agent working for this session (WebSearch and WebFetch; PubMed HTML refuses automated fetches, so abstracts were read through Europe PMC's REST API, Crossref, PMC full text, arXiv, OpenAlex or the publisher). Nothing is cited from memory. "partial" means what was opened supports only part of the use made here, and the text above is worded to match.

**Literature**

| # | Source | Opened | What it says (as used here) | Verified |
|---|---|---|---|---|
| L1 | Réale, Reader, Sol, McDougall & Dingemanse 2007, *Biol. Rev.* 82:291–318, doi 10.1111/j.1469-185X.2007.00010.x | Europe PMC REST record PMID 17437562 | "Temperament describes the idea that individual behavioural differences are repeatable over time and across situations"; five categories: shyness–boldness, exploration–avoidance, activity, sociability, aggressiveness | yes |
| L2 | Réale, Garant, Humphries, Bergeron, Careau & Montiglio 2010, *Phil. Trans. R. Soc. B* 365:4051–4063, doi 10.1098/rstb.2010.0208 | PMC2992747 full text; Europe PMC PMID 21078657 | personality "covary with life history and physiological differences"; proactive = "high boldness, aggressiveness and activity", reactive = "low aggressiveness, low activity, thorough exploration and shyness"; caution: "no general pattern regarding the direction of the association between many of the traits seems to emerge yet" | yes (used as a hypothesis) |
| L3 | Gosling & John 1999, *Curr. Dir. Psychol. Sci.* 8:69–75, doi 10.1111/1467-8721.00017 | Crossref record with abstract | 19 studies, 12 species; Extraversion, Neuroticism, Agreeableness broadest, then Openness; Conscientiousness separate only in chimpanzees | yes |
| L4 | Gurven, von Rueden, Massenkoff, Kaplan & Lero Vie 2013, *JPSP* 104:354–370, doi 10.1037/a0030841 | PMC4104167 full text; Europe PMC PMID 23245291 | "We failed to find robust support for the FFM"; "2 principal factors", named in the body as prosociality and industriousness | yes |
| L5 | Ashton & Lee 2007, *PSPR* 11:150–166, doi 10.1177/1088868306294907 | Crossref record with abstract | "a new six-dimensional framework": Honesty-Humility added | yes |
| L6 | Sih, Bell & Johnson 2004, *TREE* 19:372–378, doi 10.1016/j.tree.2004.04.009 | Europe PMC PMID 16701288 | "suites of correlated behaviors across situations"; "limited (less than optimal) behavioral plasticity" | yes |
| L7 | Dall, Houston & McNamara 2004, *Ecol. Lett.* 7:734–739, doi 10.1111/j.1461-0248.2004.00618.x | Crossref record with abstract | consistent differences are not "non-adaptive noise"; state-dependence and frequency-dependence | yes |
| L8 | Frederick, Loewenstein & O'Donoghue 2002, *J. Econ. Lit.* 40:351–401, doi 10.1257/002205102320161311 | aeaweb.org article page | "spectacular variation in implicit discount rates across studies" | yes |
| L9 | Cohen, McClure & Yu 2007, *Phil. Trans. R. Soc. B* 362:933–942, doi 10.1098/rstb.2007.2098 | Europe PMC PMID 17395573 | how "adaptive agents choose between exploitation and exploration"; "There is no known generally optimal solution" | partial (abstract only; used only as the abstract words it) |
| L10 | Kahneman & Tversky 1979, *Econometrica* 47:263–291, doi 10.2307/1914185 | Econometric Society page; Crossref | value function "generally steeper for losses than for gains" | yes |
| L11 | Brin 1983, *QJRAS* 24:283–309 | davidbrin.com scan of the ADS original, pp. 283, 298–301 | "Approach and avoidance" list; "knowledgeable ETIS would be cautious about leaking too much electromagnetic radiation … selective about who they would contact" | yes |
| L12 | Yu 2015, *JBIS* 68:142–144, "The dark forest rule: one solution to the Fermi paradox" | bis-space.com product page with abstract | the dark forest rule as a Fermi answer, Hobbes's state of nature, a revised rule: "the use of concealment to avoid unknown risks"; author shown only as "C. Yu et al." | partial |
| L13 | Liu Cixin, *The Dark Forest* (2008) | en.wikipedia.org "Dark forest hypothesis" and "The Dark Forest" | axioms ("survival is the primary need"; civilisations expand, matter constant); chains of suspicion and technological explosion named; some "will then proceed to destroy" a civilisation that reveals itself | partial (a novel, read through its encyclopaedia pages) |
| L14 | Benford, Benford & Benford 2010, *Astrobiology* 10:475–490, doi 10.1089/ast.2009.0393; companion doi 10.1089/ast.2009.0394 | Crossref; NTRS 20100031221 and 20100031248; Semantic Scholar | narrow "searchlight" beams, short "dwell times", stars covered "increases as the square of cost"; the companion: look for intermittent pulses in the disk | partial (abstracts; loop-lab §1.6 opened the arXiv text on 2026-12-14) |
| L15 | Baum, Haqq-Misra & Domagal-Goldman 2011, *Acta Astronautica* 68:2114–2129 | arXiv 1104.4462 full text | scenarios "beneficial, neutral, or harmful"; many harmful scenarios but "this does not imply that contact with ETI is likely to harm humanity" | yes |
| L16 | Haqq-Misra, Busch, Som & Baum 2013, *Space Policy* 29:40–48 | arXiv 1207.5540 full text; sethbaum.com summary | ⟨M⟩ = p_B M_B + p_H M_H; U_M = p_d⟨M⟩ + M_M − M_C; "should continue if U_M > 0 and cease if U_M < 0"; inputs "unconstrainable" | yes |
| L17 | Korhonen 2013, *Acta Astronautica* 86:201–210 | arXiv 1302.0606; Semantic Scholar | "rational decision-makers should avoid unprovoked attacks"; contact "a relatively low-risk strategy"; starfaring capability "might be seen as a threat" | yes |
| L18 | Gertz 2016, *JBIS* 69 | arXiv 1605.05663 | "METI is unwise, unscientific, potentially catastrophic, and unethical" | yes (pages unknown) |
| L19 | Billingham & Benford, "Costs and difficulties of large-scale 'messaging'…" (JBIS 67:17–23, 2014, per OpenAlex) | arXiv 1102.1938; OpenAlex | "a moratorium on future METI transmissions until such issues are resolved"; listening has "no innate risk" | partial (journal details from OpenAlex only) |
| L20 | Hanson, Martin, McCarter & Paulson 2021, *ApJ* 922:182 | arXiv 2102.01522; Crossref | "'Quiet' aliens, in contrast, are much harder to see" | yes |
| L21 | Wright, Mullan, Sigurðsson & Povich 2014, *ApJ* 792:26 | arXiv 1408.1133 full text | needs "a small number of assumptions about ETI behavior"; energy used "must be expelled, usually as waste heat"; names the "monocultural fallacy" | yes |
| L22 | de Vladar 2013, *Int. J. Astrobiology* 12:53–62, doi 10.1017/S1473550412000407 | cambridge.org article and PDF | silence strictly dominant in the base game; with uncertainty about the other's type a mixed broadcast rate is optimal; "the more the communication would payoff, the less often we should broadcast" | yes |
| L23 | Jebari & Olsson-Yaouzis 2018, *Futures* 101:46–54 | Crossref; Semantic Scholar abstract | no way to build trust; a "Hobbesian Trap, where fear impels the players to a risk dominant strategy" | yes |
| L24 | Jebari & Asker 2024, *The Monist* 107:176–189 | academic.oup.com article | many unseen neighbours make mutual restraint a focal point; hiding implausible against neighbours a few hundred light-years away | yes |
| L25 | Grafen 1990, *J. Theor. Biol.* 144:517–546; Zahavi 1975, *J. Theor. Biol.* 53:205–214 | Grafen PDF (MIT media library); Crossref for both; Wikipedia "Handicap principle" | Grafen: an ESS signalling equilibrium exists under the handicap conditions; "the marginal cost of advertizing … should be greater for worse males" | yes (Grafen); partial (Zahavi through Grafen and Wikipedia) |
| L26 | "Statement Regarding METI" (2015) | setiathome.berkeley.edu/meti_statement_0.html | "A worldwide scientific, political and humanitarian discussion must occur before any message is sent" | yes |

Opened but not used in the text: Musso 2012 (*Acta Astronautica* 78:43–54; bibliography only, abstract not openable, so not cited); Kerins 2021 (*AJ*, arXiv 2010.04089, mutual detectability), a candidate for a later Archive entry; Friedkin & Johnsen 1990 (only through a citing paper; world-minds already cites the model).

**The OCEAN map (§2.2)**

| # | Source | Opened | What it says (as used here) | Verified |
|---|---|---|---|---|
| L27 | Nicholson, Soane, Fenton-O'Creevy & Willman 2005, *J. Risk Research* 8:157–176, doi 10.1080/1366987032000123856 | LSE Research Online eprint 25792; Crossref | N = 2,041: "high extraversion and openness with low neuroticism, agreeableness, and conscientiousness"; no r values in the abstract | yes (signs) |
| L28 | Highhouse, Wang & Zhang 2022, *J. Research in Personality* 98:104206 (preprint doi 10.31234/osf.io/vt3ky) | OSF preprint full text; Europe PMC; Crossref | 133 samples, N = 69,125; risk propensity O ρ +.30, E +.24, A −.16, C −.12, N −.13; maladaptive risk: N +.17, C −.27, A −.21 | yes (preprint; published abstract matches) |
| L29 | Akbari et al. 2019, *J. Injury & Violence Research* 11:107–122 | Europe PMC PMC6646834 | risky driving: A r −.27, N r +.16 | yes |
| L30 | Mahalingam, Stillwell, Kosinski, Rust & Kogan 2014, *Soc. Psychol. Personal. Sci.* 5:573–583, doi 10.1177/1948550613515007 | Crossref abstract; Cambridge repository accepted manuscript | N = 5,888: "Greater delay discounting was predicted by low Openness and Conscientiousness, and higher Extraversion and Neuroticism"; "between 0.3 and 1% of variance" | yes |
| L31 | Yeh, Myerson & Green 2021, *Psychon. Bull. Rev.* 28:686–694 | Europe PMC PMC8068578 | N = 1,206: "Discounting was not correlated with Neuroticism or Conscientiousness" | yes |
| L32 | DeYoung 2013, *Front. Hum. Neurosci.* 7:762 | Europe PMC PMC3827581 | dopamine's general function "is to promote exploration"; Plasticity is "the shared variance of Extraversion and Openness/Intellect" | yes (theory) |
| L33 | Sibley & Duckitt 2008, *PSPR* 12:248–279 | Europe PMC abstract PMID 18641385; ρ values from Ng 2023, JCU thesis quoting it | 71 studies, N = 22,068; O and A effects "robust and consistent"; ρ with prejudice O −.30, A −.22 (secondary) | partial |
| L34 | Evans & Revelle 2008, *J. Research in Personality* 42:1585–1593, doi 10.1016/j.jrp.2008.07.011 | personality-project.org full-text PDF | trust scale: A r .27, N r −.57, E .46 (table; .66 in the text), O .00; generalised trust, not out-group trust | yes |
| L35 | DeYoung, Peterson & Higgins 2002, *Pers. Individ. Differ.* 33:533–552, doi 10.1016/S0191-8869(01)00171-4 | Crossref; an abstract on a third-party index page | conformity: Stability β +.98 / +.69, Plasticity β −.48 / −.42 | partial (abstract via an index page) |
| L36 | Digman 1997, *JPSP* 73:1246–1256, doi 10.1037/0022-3514.73.6.1246 | Europe PMC PMID 9418278 | two higher-order factors: A, C, Emotional Stability (alpha); E, Intellect (beta) | yes |
| L37 | Bleidorn, Hopwood & Lucas 2018, *J. Personality* 86:83–96, doi 10.1111/jopy.12286; Haehner, Krämer, Wright & Bleidorn (PsyArXiv doi 10.31234/osf.io/jcbu4_v2) | Europe PMC PMID 27716921; Europe PMC preprint record | "some evidence that life events can lead to changes in personality traits", "still preliminary"; seven panels, N = 196,256, "average bstd = 0.06" | yes (Haehner a preprint) |

**Added for D-221** (opened 2026-12-19 by a second web-reading agent; same rules)

| # | Source | Opened | What it says (as used here) | Verified |
|---|---|---|---|---|
| L38 | Carrigan 2006, "Do potential SETI signals need to be decontaminated?", *Acta Astronautica* 58(2):112–117, doi 10.1016/j.actaastro.2005.05.004; companion Carrigan 2004, IAU Symp. 213:519–522, doi 10.1017/s0074180900193829 | Crossref; Semantic Scholar; centauri-dreams.org 2006-01-27 | 2004 abstract: signals "might also contain harmful information"; 2006 quoted: "It would help to understand the motivations of a message before reading too much of it" | partial (2006 abstract not served; argument via the 2004 abstract and quotes) |
| L39 | Hippke & Learned 2018, "Interstellar communication. IX. Message decontamination is impossible", arXiv 1802.02180 (preprint) | arXiv abstract; ar5iv full text | "a message from ETI cannot be decontaminated with certainty"; risk "small, but not zero"; the lure "We are friends. The galactic library is attached"; paper removes code but not meaning | yes (preprint) |
| L40 | Science and Media Museum, "A chronology of British television"; Bundesarchiv, the 1936 Olympics in radio, television and film | blog.scienceandmediamuseum.org.uk; bundesarchiv.de | "2 November 1936 – BBC Television begins broadcasting regular high-definition programmes from Alexandra Palace"; Berlin station on air 22 March 1935; Olympics opening broadcast live 1 August 1936 | yes |
| L41 | Wikipedia, "Chain Home" and "SCR-270" | en.wikipedia.org | Chain Home: first five stations operational August 1938, 21 by September 1939, 20–55 MHz; SCR-270 introduced 1940, first fixed unit October 1940 | partial (encyclopaedia; IWM and RAF Museum pages did not open) |
| L42 | IEEE Spectrum, "Project Diana honored with an IEEE Milestone" | spectrum.ieee.org | "On 10 January 1946 … reflected the first radar signals off the moon"; "the beginning of radar astronomy" | yes |
| L43 | JPL news (radar astronomy) and NASA SCaN history, March 1961 | jpl.nasa.gov; nasa.gov | the 1961 Goldstone tests "captured the first radar echo bounced off another planet, Venus"; campaign March–May 1961 | yes (exact day not on a page opened) |
| L44 | NSF, Arecibo Observatory page | nsf.gov/arecibo | "after its collapse on Dec. 1, 2020"; the 2022 solicitation "does not include rebuilding the 305-meter telescope" | yes |
| L45 | Saide, Garrett & Heeralall-Issur 2023, *MNRAS* 522(2):2393–2402, doi 10.1093/mnras/stad378, arXiv 2304.13779 | arXiv; ar5iv full text; Crossref | mobile-tower leakage peak "~4GW"; not detectable "within 10 light years" by a GBT-class telescope; TV transmitters "no longer a major contributor" | yes |
| L46 | Sullivan, Brown & Wetherill 1978, *Science* 199:377–388, doi 10.1126/science.199.4327.377; Sullivan & Knowles 1985, IAU Symp. 112:327–334, doi 10.1017/S0074180900146662 | Crossref; Europe PMC; the 1985 PDF | 1978: most detectable are "BMEWS-type radar systems" and TV; 1985 summarising it: Arecibo-like antenna "~30 light years", Cyclops-like array "~500 light years" | partial (1978 body not opened; distances from the 1985 paper) |
| L47 | Forgan & Nichol 2011, *Int. J. Astrobiology* 10(2):77–81, doi 10.1017/S1473550410000236, arXiv 1007.0850 | arXiv; Crossref | SKA could detect Earth-like leakage to about 100 pc, but improving technology makes Earth "radio quiet"; chance of accidental mutual detection about 10⁻⁷ | yes |
| L48 | Federal Register 74 FR 11299 (17 March 2009), FCC 09-19 | govinfo.gov PDF | "the DTV Delay Act … extended the DTV transition deadline from February 17, 2009, to June 12, 2009" | yes (fcc.gov refused the fetcher) |
| L49 | Parkin 2018, "The Breakthrough Starshot system model", *Acta Astronautica* 152:370–384, arXiv 1805.01306 | arXiv | a 4.1 m sail to 0.2 c "accelerated for 9 minutes"; the beam director stays on the ground | yes |
| L50 | Lubin 2016, "A roadmap to interstellar flight", *JBIS* 69:40–72, arXiv 1604.01356 | arXiv abstract; PDF pp. 1–8 | 50–70 GW to "about 26% the speed of light in about 10 minutes"; 10,000 kg past 1,000 km/s; L₀ = dD/2λ, beyond which the spot outgrows the sail | yes |
| L51 | Yurtsever & Wilkinson 2018, "Limits and signatures of relativistic spaceflight", *Acta Astronautica* 142:37–44, doi 10.1016/j.actaastro.2017.10.014, arXiv 1503.05845 | arXiv full text (11 pp.) | 150 g at γ = 2 about 36 Mt TNT; a THz–IR signature from CMB scattering, "a rapid drop in temperature accompanied by a rapid rise in intensity"; "We are currently working to predict how far can we see this signature" | yes (no detection range given) |
| L52 | Hoang, Lazarian, Burkhart & Loeb 2017, *ApJ*, doi 10.3847/1538-4357/aa5da6, arXiv 1608.05284 | arXiv abstract | gram-scale craft at 0.2 c: dust erodes about 0.5 mm after N_H ~ 3 × 10¹⁷ cm⁻² | partial (volume and article number not confirmed) |
| L53 | Dam 2026, arXiv 2609.12003 (preprint) | arXiv abstract | with an open, unknown set of players, a first strike is optimal only if the chance of an unseen agent is below a threshold "generally under one half" | yes (preprint) |

Re-read for D-221 (already logged): L17 Korhonen 2013 (deterrence; starfaring capability "might be seen as a threat"), L21 Wright et al. 2014 (waste heat), L23 Jebari & Olsson-Yaouzis 2018 and L24 Jebari & Asker 2024 (second agent re-confirmed both). No peer-reviewed paper on relativistic kill vehicles as such was found: the strike is a game concept built from L49–L52's physics and L17, L23, L24, L53's decision logic.

Opened and not relied on: Hirsh, Morisano & Peterson 2008 (*JRP* 42:1646–1650; finding known only through a citing paper).

**Count:** 53 literature sources opened and logged (L1–L37; L38–L53 for D-221), plus Musso 2012, Kerins 2021, Friedkin & Johnsen 1990 and Hirsh et al. 2008 opened and not relied on: 57 in all.

**Repository and design sources** (read in the clones named in the header, 2026-12-19)

| # | What | Command | Found |
|---|---|---|---|
| V1 | Beacon prevalence, `hasBeacon` | `sed -n 530,585p sim/evidence.ail` | `:558` `beaconPrevalence() = 0.1`; `:563` `hasBeacon` a keyed uniform |
| V2 | Leak reach | `sed -n 450,456p sim/evidence.ail` | `:452` `radioRestReachLy` |
| V3 | List radius | `sed -n 530,560p sim/loop/truth.ail` | `:549` `beaconListRadiusLy` from the universe's living share |
| V4 | Truth and GameState | `sed -n 76,88p sim/loop/truth.ail`; `sed -n 106,150p sim/loop/state.ail` | Truth 11 fields; GameState 42 fields |
| V5 | The 42-field reason | `grep -n "42 fields" sim/loop/knowledge.ail` | `:86` "one more puts lensStep past the VM's 256 registers" |
| V6 | Setup and header | `sed -n 127,172p sim/loop/types.ail`; `sed -n 63,110p sim/loop/record.ail` | flags written only when set; old headers decode to defaults |
| V7 | Selection | `sed -n 136,188p sim/universe.ail`; `grep -n selectAcceptance sim/loop/truth.ail` | knots with Design shares; bands [3, 800], ≥ 10, ≥ 0.25; p = 0.0276 |
| V8 | IO2 profile | `sed -n 291,299p sim/contact_network.ail` | five axes uniform 0.05–0.95 |
| V9 | Firewall rules | `grep -n "R[0-9]*)" tools/loop_firewall.sh` | R1–R10; no R11 claimed in any branch's design docs |
| V10 | OCEAN in packages | `grep -n` on `~/.ailang/cache/registry/sunholo/social_dynamics/0.5.0/personality.ail` | `:10` major events; `:77-83` the response policy |
| V11 | Counsel | `sed -n 1,40p sim/loop/counsel.ail` | OCEAN shapes guard, candour, confidence |
| V12 | Contact-console §7, seti-factors, observation §7.3, archive-voice, galactic-web | `grep`/`sed` in the design clone at `b5efb7a` and PR #68's branch | quoted in the header |
| V13 | Check-value ids | `git grep -E "\bAT-[0-9]+\b"` over this repo's branches and the design repo | free |
| V14 | Check values AT-1..AT-14 | a throwaway Python spike in the session scratchpad (`lattice.py`, `spike2.py`), not committed | the values in §7.1; AM0 commits the oracle |
| V15 | Earth's fate in the kernel and the design | `sed -n 340,362p sim/loop/truth.ail`; `grep -n "^##" features/future/earth-fate-home.md` | `:345-360` fate at N from passAu and fateDraw; §2 "How the sim decides the fate state" |
| V16 | The bubble wall and massive particles | `sed -n 225,235p physics/higgs-bubble.md` (design clone) | `:230` the wall "reflects every massive particle, dust included" |
| V17 | Earth's watch list, `flash` catch | `sed -n 215,225p design_docs/planned/r3/loop-world-minds.md` | `:217` 0.9 / 0.5 / 0.02; `:224` every star within 20 ly at 0.5 |
| V18 | One-in-N on aligned knots (AT-27) | a scratch AILANG module calling `selection.acceptanceProbability` (`sunholo/worlds` 0.6.0, AILANG v1.0.0, grid 4), deleted after | reproduced today's pin 0.027618610155051158 exactly; aligned 0.022992 at Δ = 0; 0.023094 over the prior |
| V19 | AT-21..AT-26 | throwaway Python spikes in the session scratchpad (`strike.py`, `dark.py`), not committed | the values in §7.1; AM0/AM10 commit the oracle rows |

## Change log

| Date | Change | Why |
|---|---|---|
| 2026-12-19 | Created | Mark, attended: "lets give them a good basis and simualtion to work from"; then one scale for humans and aliens with OCEAN on top |
| 2026-12-19 | D-221 rulings: darkness as a hidden per-universe prior (§3.5); harm inside the light-cone: kinetic strikes, beams, lures, harmful decoding, the ship as a weapon (§4.5); selection aligned, one in 36.2 → 43.3 (§6.1); start 2100 and Earth's leak history (§4.2.1–4.2.2); AT-21..AT-28; AM10–AM12, AM-A6; OQ-A6..A10; L38–L53 | Mark, attended, D-221 |
