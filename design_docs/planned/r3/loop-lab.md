# R3-LOOP-LAB: one rules kernel, played in a terminal by Mark and by AI agents

**Status:** Direction approved 2026-12-13 (Mark, attended). OQ1–OQ5 answered (see [Open questions](#open-questions)), recorded as ledger **D-185**. Origin: *"we need to get a quick iteration of game mechanics going, to verify the game loops. no UI or 3D or godot getting in the way, so we can work on an interesting game loop that keeps in place all our vision and decisions"*. Scope widened the same day: *"we want to make this an agent AI sim that can be used to test game effects, the AI interaction, corpus, decisions the player makes, what info a player should have on screen and how they decide"* , *"honestly if the CLI with TUI graphics is good enough maybe this is the preferred way to play the game, and we bolt on 3D graphics for impact later"*, and *"a text based game with some occasional enhancements such as images, pictures, sound etc. could actually be releasable, or at least another way to run a client using same underlying game engine"*. OQ6–OQ8 are open. **L0, L1 and A1 built** (sprint [R3-LOOP-LAB](loop-lab-sprint.md), the night of 2026-12-13): playable start to an ending with `make play`, agent captains on the stub provider. Cross-family evaluation round 1: Codex 73/100 PASS ([evaluation](../../../.ailang/state/evaluations/eval_R3-LOOP-LAB_round_1.json)); its four code findings fixed on `loop/eval-fixes`. **L2 (ship life) and A2 (Archive and crew voices) built** the same day on `loop/ship-life`; the live voice smoke is Mark's. Waiting on Mark's first session (PAUSE_A) and his ruling on the push-burn finding ([morning notes](../../playtests/loop-lab/morning-2026-12-14.md)).
**Release:** R3, cross-cutting. It serves G3 of R2 Voyage Life and the gameplay-evaluation discipline of [strategy and Spire](strategy-playtest-and-spire-director.md) (layers 1–3). No new roadmap row.
**Priority:** P0 for game design. Every mechanic after this one is tried here first, then given TUI or 3D presentation.

**Implements** (`sunholo-data/stapledons-design` at `37f233d`):
- [vision/premise-and-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/premise-and-loop.md) §§1–7: the three clocks, the goal and the salvation paths (§3), the run's end, the Spire reset, selection and carry-over.
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- [features/next/destination-finder.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/destination-finder.md), [signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §7, [bubble-resources.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/bubble-resources.md) §§2, 5, [voyage-life-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/voyage-life-loop.md) §§1–4, [crew-scenario-library.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/crew-scenario-library.md) §§1–4, [inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §§1–5, [archive-voice.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/archive-voice.md), [narrative-orchestrator.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/narrative-orchestrator.md), [spire-mystery.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/spire-mystery.md), [endgame-legacy.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/endgame-legacy.md).
- Physics: [relativity-spec.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md) §§2–7 (proper time, Earth time and the light cone, unchanged). This design adds no formula.
- Ledger: D-7 (AI output enters only as a recorded input, with an offline fallback), D-11 (only light crosses the wall), D-21 (numbers only from sim fields, bound before confirming), D-67 and D-68 (in-world voice; never show what the ship cannot know), D-69 (the drive spends mass), D-153 and D-156 (honest draws; one model, two uses), D-185 (this design's rulings).
- Standing orders: visual UI before text (2026-10-28), now applied to the TUI; True and Processed (2026-10-30); real physics in the Archive (2026-10-28); physics departures documented with a pure option (2026-11-12).

**Depends on:** AILANG v1.0.0 (pinned), including `std/terminal` and `std/process.exec`. New dependency: `sunholo/terminal_ui` 0.3.0. Packages at today's pins: relativity 0.14.1, observe 0.2.2, celestial 0.7.1, worlds 0.3.1, crew_core 0.6.1, social_dynamics 0.4.1, decisions 0.4.0. The `ai/` service for model calls. No package bump and no protocol change.

**Estimated LOC:** 6,600–9,400 across L0–L5, the agent track (A1–A3) and enhancements (E1), including tests. That's a gross figure: retiring the runners removes about 4,400. Planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-13. **ALIGNED.**

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | `commit` is final: no undo key and no save. Replay exists only for designers and re-feeds the same inputs. Agents see no outcome previews. Regret is computed offline from `truth.ail` and never shown in play. |
| The Game Doesn't Judge | ++ | +2 | The run ends with a chronicle of facts: who aged, what Earth became, which salvation path (if any) the ship completed. There's no score and no best route. The sweep and playtest reports deliberately have no fun number (gate 7). |
| Time Has Emotional Weight | ++ | +2 | All three clocks and the date of the newest light from home are always on screen. A skip plays out as a time ribbon, year by year, showing who aged, what news arrived and what was missed (§2). |
| The Ship Is Home | + | +1 | Named crew members with faces in the TUI bring dilemmas and holds, and a decision comes back after a skip (L2). +1 until Mark has played it, because a terminal must earn this pillar. |
| Grounded Strangeness | ++ | +2 | Detections come from the existing photon budgets. A world can turn out to be silent, dead or late. Universes are honest draws (D-153). The Archive can be wrong. |
| We Are Not Built For This | + | +1 | Crew holds can stop a skip, and mutiny ends the run (L2). The deeper generational arc comes with the chronicle (L3). |
| Hard sci-fi authenticity (spec) | ++ | +2 | Every cost comes from `sunholo/relativity` and `sunholo/observe` through existing pure modules. The kernel orchestrates them and never derives a formula. |
| **Net** | | **+12** | **Go.** No pillar is negative. Because the TUI may become the main way to play, the visual-UI standing order applies to it: pictures, colour and faces first, words last. |

**Decision-quality check (gate 7).** These are what the lab exists to test, not things it assumes:
- **Informed:** every legal action carries its costs, bound from sim fields, before `commit` (D-21; AC4). Whether a player *uses* that information is what the screen experiments measure (§6).
- **Incommensurable:** costs are kept apart, never summed into one currency. They are crew proper years, free mass, Earth years, the age of the newest light, crew mood and trust, and progress on a salvation path.
- **Situational:** the sweep must show whether the option chosen flips with ship and star state (AC9). A dominant option is a design finding, never tuned away silently.
- **Persona diversity:** the six personas, `UniformRandom` and the LLM agent captains play the same kernel and the same screens as Mark. MAP-Elites style illumination reports how far apart their voyages end up.
- **0 ms access:** every screen is one key away (gate 7 strategy-first UX). Nothing animates in the way of a decision.
- **AI pacing:** L5 only, choosing among sim-legal, pre-written candidates. Each choice is recorded (D-7) and its tells are diegetic Spire and Archive signs.

## Problem

1. **There's no fast way to play the game's decisions.** A design question ("does a harder burn ever pay?") has to go through Godot, a dev build and Mark's laptop. The live session steps at 20 Hz (V2), and a full replay takes 50–100 s (V3). That cycle is too slow for game design.
2. **Self-play and live play disagree.** Five campaign drivers each run their own copy of the economy (V1). The R0 review found self-play skimming ice for 1,200 kg 44 times while live flight offers no such action. The Spire turned up in 0 of 56 campaign schedules. Changing the seed changed the crew but left all five civic cards the same (V4). A green self-play gate doesn't show that the player's game works.
3. **The pieces exist but aren't joined into one run.** Evidence and the finder, hindsight, burn profiles, stopovers, crises, blueprints, contact, universe selection and the chronicle all exist as pure modules (V5). Nothing plays them in order, as one captain, with each decision feeding the next.
4. **The goal isn't modelled.** "What you build changes the odds" (premise §3) has no state. Blueprints are recorded (V5), but no salvation path draws on them, so a run has no direction beyond its next leg.
5. **Nobody has tested how a player decides.** The bots read structured state. Nothing tests what a player sees on a screen, what they look at, what they wish they knew, how the Archive's voice sways them, or which written content a run actually reaches. Layer 3 of the strategy discipline (think-aloud runs) only exists for Godot, where each run is expensive.

## Goals and non-goals

**Goals:**
1. **One pure, turn-based rules kernel** (`sim/loop/`). Mark, bots, LLM agent captains and, later, the live session all use the same `legal`, `step` and `observe`.
2. **A full-screen TUI client that could ship.** Mark plays it in a herdr session on the Studio, with hotkeys, colour, charts and crew faces, plus a `note` key for feedback tied to the exact game state. Occasional pictures and sound from the game's existing assets are added where the terminal allows, with text always as the fallback (§4.1). Whether it is released, or stays a second client beside the 3D game, is decided after L3.
3. **One engine, several clients.** The kernel plus a small client contract (§8) is the game engine. The TUI, the Godot 3D game and the agent captains are clients of it, and none of them holds a rule.
4. **An agent AI sim:** LLM captains play the same screens with think-aloud. Screen variants can be compared on the same seed. The in-world Archive and crew voices take part through recorded inputs (D-7). Corpus coverage is reported. Every decision is logged with what was shown, what was chosen, why, and what the player wished they knew.
5. **Bots on the same kernel**, with a sweep report agents can compare between changes.
6. **One complete run** (L0–L3), with a few salvation paths worked out here, then **the loop** (L4): the Spire reset into a new universe.
7. **Retire the five campaign drivers** onto the kernel, one per slice (§9).

**Non-goals:**
- No Godot scenes and no protocol change in this design. 3D comes later "for impact" (§8). No new art or sound either: the TUI's enhancements reuse existing assets (§4.1).
- No new physics. A gap goes into the package first (gate 3) under its own change.
- No player-facing save or undo, and no hidden difficulty adjustment.
- No single fun KPI and no automatic tuning towards one, including from agent playtests: an agent's opinion is evidence, not a target.
- The kernel never gets network or AI effects. Model calls live in a separate agent process (gate 4).

## Design

### 1. The kernel

```
sim/loop/            pure; --strict-bytecode; VM = interpreter
  state.ail          GameState: the clocks (ship, Earth, captain's age, newest light from home),
                     the 8 bubble resources and free mass, crew and cohorts, the evidence ledger,
                     contacts, blueprints and salvation progress, the universe, the run log, the RNG key
  actions.ail        legal(state) -> [Action]; each Action carries its bound costs and reasons
  step.ail           step(state, action) -> Result[(GameState, [Event]), Refusal]
  view.ail           observe(state) -> View; the D-68 firewall: every player sees only View
  truth.ail          hidden truth; read only by step, hindsight and the offline evaluator
  screens.ail        View -> Screen (pure): named screen profiles, cells, colour, charts, faces
sim/tools/loop_play.ail  the shell (sunholo/terminal_ui on std/terminal; IO, FS, Env): draw, keys, record;
                         a machine step mode for agents
sim/loop_bots.ail    personas as View -> Action policies, the sweep, its report
ai/tools/loop_agent.ail  LLM agent captains (ai package; Process, Net, AI): read the Screen, answer with an action
```

- `step` is total. An action that isn't legal is refused with a reason, and the state is unchanged.
- **Determinism:** seed plus input log gives a byte-identical run (gate 6). An AI reply (an agent's choice, an Archive line) is an input like any other: recorded, replayable offline, with a deterministic fallback when no model is present (D-7).
- **The firewall is checked twice.** `View` has no truth fields, so no policy or screen can ask for them. A grep guard, like `lab-one-model`, also fails if `view.ail`, `screens.ail`, `loop_bots.ail`, `tools/loop_play.ail` or `ai/tools/loop_agent.ail` import `truth.ail`, `stateAt` or `pkg/sunholo/worlds/history`. An agent's prompt is built only from a rendered Screen (AC12).

#### 1.1 Universe modes (Playtest 1: "minds 0%")

The kernel draws its universe the way the design already rules (`sim/universe.ail`, `sunholo/worlds` 0.3.1 `selection`; `life-and-intelligence-parameters.md`; `seti-factors.md` §5.8; the standing rule that a departure from physics is documented and pure physics stays playable). `Setup.universe`, chosen with `make play UNIVERSE=...`:

| Mode | Universe | Far field |
|---|---|---|
| `select` (default) | Honest 1-in-N selection: keyed draws from the literature's priors until `stapledon3000LySetting` accepts one (3 to 800 living civilisations a ship could detect within 3,000 ly, at least 10 ended, at least 0.25 late arrivals). Acceptance p = 0.0374: one draw in 27 (pinned; `make loop-test` checks it against the package). Seeds 1..16 take draws 2 to 54 | 3,000 ly |
| `pure` | Draw #1, unselected (hardcore) | 3,000 ly |
| `dial:<preset>` | A preset dial; `dial:stapledon` is the kernel before the modes, and old run files (no universe in the header) replay as it | 326 ly (Gaia sphere) |

The universe is hidden truth until the end; the chronicle then says which universe it was ("draw 4 ... one draw in 27 does"; for pure, "an ordinary draw" and whether the selection would have kept it; for a dial, how kind it is), with the setting's expected counts and the luck over the priors' medians. Selection is cheap (0.25 s for 8 seeds on the VM); only the acceptance probability's quadrature is slow (3 s VM, 40 s interpreter), and it depends on the setting alone, hence the pin.

**Measured** (`make loop-minds`, seeds 1..16, from the opening at Sol; a finding, not a gate):

| | select | pure | dial:stapledon |
|---|---|---|---|
| expected detectable living civilisations within 3,000 ly (setting's count) | 3.2 to 668 | 0 to 1,193 (11 of 16 below 1) | 178 |
| minds among living worlds, the universe's prior | 1 in 3,100,000 to 1 in 24,000 | 1 in 40 billion to 1 in 14,000 | 1 in 48,000 |
| minds worlds in the truth within Earth's clock | 3,283 (16 of 16 seeds) | 1,640 (5 of 16) | 19 |
| of those, reachable alive within the captain's life | 1,935 | 1,273 | 11 |
| radar-loud ones (heard from within 168 ly) | 307; the nearest per seed 236 to 2,947 ly | 151 | 2 |
| within radio reach of Sol | 2 | 0 | 3 |
| candidates from Sol whose light shows minds | 0 of 192 | 0 | 1 |
| largest chance of minds on the chart | 0.005 % | 0.010 % | 0.003 % |
| radio heard after one push and a 30-day look | 0 | 0 | 11 (seed 11, faint) |

Over 200 select seeds: one (seed **126**) shows a minds candidate from Sol, a radio-leaking world at 135 ly ("1 in 11k" on the chart); flying there (`1p`, `y`) finds active technological minds on arrival. Seed 35 hears a faint leak after one push.

**Findings for Mark (gate 7; nothing tuned):**

1. *Reach.* The selection counts civilisations a ship could detect by the design's beacons (5e13 W, about 3,665 ly) and 30-day radar stares (about 6,750 ly) (`detect.targetedBeaconLeak`, `radarStopover30dLeak`, DESIGN rows). The loop's ship suite has neither: it hears only a planetary radar's 1-second sweep, to 168 ly (OB-51), and TV much closer. So the selected universe's civilisations are in the truth, at its density, out to 3,000 ly, but a ship hears one only by stopping within 168 ly of a radar-loud one (one in ten) while its light shows it. In practice that is almost never by chance. Bringing the setting's beacon channel into the kernel's evidence would let the loop meet the setting; that is a mechanic and a ruling.
2. *Belief.* Even a world heard loud and clear does not read as minds. `sunholo/observe`'s leakage row (0.10 for a technological world, 1e-4 for interference) with the 0.999 confidence cap gives a likelihood ratio of about 170 for the strongest leak, and almost 1 for a faint one (SNR 8). Against a prior of 1 in 24,000 to 1 in 3 million, a strong leak reads about 1 in 300 at best (measured: SNR 354, O2+CH4 and red edge, 0.3 %). The ship's belief used the universe's own prior (the "hidden session prior"), so this number also leaked a little of the universe's luck; since D-187 it starts from the literature's prior instead (below).
3. *Pure* universes are mostly empty: 11 of 16 expect less than one detectable civilisation in 3,000 ly, as the standing rule expected (the selection keeps one draw in 27).

#### 1.2 Interstellar medium costs (D-187 item 1): what the literature says, and what the bubble leaves of it

D-187 asked for fast burns to be priced by what the literature says limits relativistic flight: gas and dust dose, heating and shield wear. Each source was read before anything entered the rules (2026-12-14). **Result: under the game's canon none of these costs exists, so the rules are unchanged, and push stays dominant.** The literature treats a *material* hull. The Higgs bubble's wall reflects every massive particle elastically, gas and dust alike, and admits only light (`stapledons-design physics/higgs-bubble.md` §2 property 1, §5, §6b; D-11). That rule removes the dose and the wear. Nothing was scaled to make push cost more. The choice between the options below is Mark's (OQ9).

**The sources, as read:**

| Source | What it says (the parts that bear on this) |
|---|---|
| Semyonov, "Radiation hazard of relativistic interstellar flight", *Acta Astronautica* 64 (2009) 644–653, doi:10.1016/j.actaastro.2008.11.003, arXiv:physics/0610030 | Each nucleon of the oncoming gas arrives with E = m₀c²(γ−1) (eq. 1). Unshielded tissue dose is D (rem/s) = 1.67×10⁻⁸ Q n S β c H(β) d(β) / M (eq. 2): the dose is flux × stopping power × path in tissue (Q = 10, S ≈ 1 m², torso d ≈ 35 cm). It is *not* the full kinetic energy: above about 0.6c the protons pass through the body. Thousands to hundreds of thousands of rem per second, "virtually instantly" lethal. A hull 1–2 cm thick suffices below 0.3c. At 0.8–0.9c the windward shield is several metres of titanium or tens of metres of water, and its secondary muons and gamma rays add their own dose. At 0.995c even the cosmic rays (about 10 GeV) need about 40 m of water: "out of reasonable scale". Dust: more than 100 grains m⁻² s⁻¹ above 0.3c, each over 0.1 J, eroding the bow. Local gas n(H) ≈ 0.2 cm⁻³ plus n(H⁺) ≈ 0.1 cm⁻³. The paper covers β ≤ 0.995 only. |
| Hoang, Lazarian, Burkhart & Loeb, "The interaction of relativistic spacecrafts with the interstellar medium", *ApJ* 837 (2017) 5, doi:10.3847/1538-4357/aa5da6, arXiv:1608.05284 | A gram-scale Starshot probe at 0.05–0.4c. Gas: heavy-ion damage tracks to about 0.1 mm in quartz after N_H ≈ 2×10¹⁸ cm⁻²; graphite much less. Dust at 0.2c erodes about 0.5 mm after N_H ≈ 3×10¹⁷ cm⁻² (standard gas-to-dust ratio), with melting. The column to α Cen is log N_H = 17.80 ± 0.30 (Linsky & Wood 1996). Surface temperature comes from collisional heating. |
| Yurtsever & Wilkinson, "Limits and signatures of relativistic spaceflight", *Acta Astronautica* 142 (2018) 37–44, doi:10.1016/j.actaastro.2017.10.014, arXiv:1503.05845 | Thresholds for a baryonic hull: pion production in nucleon collisions at γ 1.3 ("safe speed" below it), antiprotons at γ 9.1, CMB nucleus-mediated pair production at γ ≈ 10⁸, Schwinger pair creation at γ ≈ 4×10²⁷. Drag from scattering CMB photons grows as γ²(1+β)² and matters near γ ≈ 10⁸. |
| Local ISM densities: Slavin & Frisch 2008, A&A 491, 53, arXiv:0704.0657; Redfield & Linsky 2008; Snowden et al. 2014, ApJ 791, L14 | LIC n(H⁰) 0.19–0.20 cm⁻³, n_e 0.07 ± 0.01 cm⁻³ at the Sun. The kernel already flies `lism-1` (`sim/ism.ail`, `ism-structure.md` IS-16…IS-26): warm clouds n_H 0.247 cm⁻³ (n_eff 3.476×10⁵ m⁻³), hot gas n_H 3.9×10⁻³ cm⁻³ (5.48×10³ m⁻³). These densities agree with the sources. |

**Where the brief differed from the sources.** The brief expected deposited power to grow as γ². That holds for the kinetic-energy flux K = n γβ(γ−1) m_p c³ (`relativity.medium.kineticFlux`), which is what a thick shield must stop and radiate. The dose to an unshielded crew grows only with the flux, because protons pass through the body losing about the minimum-ionising 2 MeV per cm. Neither applies inside the bubble.

**The numbers at the kernel's three profiles** (γ 2.31, 7.09 and 148.0 from `burnProfilePhi`). They were computed with `sunholo/relativity` 0.14.1 `kineticFlux`, `glowInwardFlux` and `glowTemperatureAt`, with ε = 10⁻¹⁰ (HB-111), f_in = ½ and R = 100 m:

| | conserve | cruise | push |
|---|---|---|---|
| K on a material bow, warm cloud | 4.30×10⁴ W/m² (32 suns) | 6.69×10⁵ W/m² (492 suns) | 3.41×10⁸ W/m² (250,000 suns) |
| K on a material bow, hot gas | 678 W/m² (0.5 sun) | 1.06×10⁴ W/m² (7.8 suns) | 5.37×10⁶ W/m² (3,900 suns) |
| Canon: the wall's inward glow, warm cloud (whole wall) | 0.068 W, 933 K | 1.05 W, 1,854 K | 535 W, 8,805 K |
| Canon: ionising dose to the crew | 0 | 0 | 0 |
| Canon: wall wear | 0 | 0 | 0 |

- **A material hull rules out every profile, not just push.** Even conserve, at 0.90c through the LIC, would face 32 suns on the bow. That is above Yurtsever's pion threshold and beyond Semyonov's 0.3c limit for a thin hull. Without the bubble there is no relativistic game, so this is not a playable "pure" variant.
- **What crosses the wall is light** (property 1). The glow at push is an 8,800 K greybody, near-visible and not ionising, and its 535 W is a hundred-thousandth of the wall's 57.7 MW heat ceiling (bubble-resources RES-3). Forward starlight blueshifted to about 2γ eV is a few hundred eV at push: soft X-rays that the glazing absorbs (higgs-bubble §7, D-15). The CMB limits begin at γ ≈ 10⁸.
- **The ISM's real cost is already on the card.** The drag energy n γβ m_p c² A d is in the leg's mass, and the drive-hold limit refuses any plan whose peak density the drive cannot hold (§5, HB-130…137). Push dominates because the mass is cheap: m_eff = 1 kg (D-69), so push costs a median 0.43 % of free mass. The ISM is not what makes it cheap.

**Options for Mark (OQ9; nothing is built until he rules):**

| Option | Physics | Effect on the choice |
|---|---|---|
| A. Keep canon (the default; what the kernel does now) | The wall mirrors all matter. The ISM costs drag energy and sets the drive-hold limit. | Push stays dominant, so the remaining lever is m_eff (D-69's documented departure). |
| B. The inelastic fraction is radiation, not a glow | The D-30 glow is a labelled stand-in ("real GeV impacts … make hadronic cascades, pion-decay gamma rays", higgs-bubble §6). Taken at face value, the ε share of impact energy enters as gamma rays. Per ly, the leg's dose is ε f_in n(γ−1) m_p c² / 4 × (absorbed fraction × body area / mass): at most 13 Gy per warm-cloud ly at push, 0.54 at cruise, 0.12 at conserve, and 0.2 / 0.008 / 0.002 Gy per hot-gas ly (a 70 kg, 1 m² body absorbing everything). | Push turns lethal through a few ly of warm cloud, and the dose is route-dependent, which makes it a real incommensurable currency. But it puts the whole cost on ε, a value chosen in D-29/D-30 for how the glow looks, and it removes the visible glow. That needs a canon ruling and a check value for the absorbed fraction. |
| C. Price push by m_eff instead | Revisit D-69's m_eff = 1 kg, the documented departure that makes the drive cheap | The drive's mass cost, 2 φ m_eff c² plus the drag, grows with m_eff. That lever is the drive, not the ISM. |

`make loop-dominance` is unchanged by this section: push is fastest and under 1 % of free mass on 165 of 192 destinations (seeds 1–16, from Sol).
#### 1.3 Hearing and believing (D-187: pure physics first)

Mark (ledger D-187): "the choices should always be pure physics based as much as possible". The loop's radio follows the registry (`stapledons-design/physics/observation.md` §2.12, §2.13, §7) and SETI practice, with every number from a source and the formulas in `sunholo/observe` 0.3.2 (`ladder`, `seti`, `belief`; tests and check values OB-119..OB-167; packages PR #230, design PR #66).

**Sources (each opened for this section; DOIs checked).**

| What | Number | Source |
|---|---|---|
| Narrowband radiometer | SNR = F/(SEFD·B)·√(n_pol·B·t) | Enriquez et al. 2017, ApJ 849, 104, [doi:10.3847/1538-4357/aa8d1b](https://doi.org/10.3847/1538-4357/aa8d1b), §6 |
| Nothing natural is that narrow | natural Δν/ν 1e-3–1e-4, masers 1e-6, technology 1e-12 | Tarter 2001, ARA&A 39, 511, [doi:10.1146/annurev.astro.39.1.511](https://doi.org/10.1146/annurev.astro.39.1.511) |
| Reference search | 1.1–1.9 GHz, 2.79 Hz channels, ±4 Hz/s, 300 s, **S/N ≥ 10**; 1,327 stars, zero candidates | Price et al. 2020, AJ 159, 86, [doi:10.3847/1538-3881/ab65f1](https://doi.org/10.3847/1538-3881/ab65f1) |
| The one false signal of interest | blc1, 1 of 4,172,702 hits in 26 h of Proxima; the only event to pass every filter | Smith et al. 2021, Nat Astron 5, 1148, [doi:10.1038/s41550-021-01479-w](https://doi.org/10.1038/s41550-021-01479-w) |
| It was interference; not there again ±2 kHz | intermodulation of local transmitters; re-observations empty | Sheikh et al. 2021, Nat Astron 5, 1153, [doi:10.1038/s41550-021-01508-8](https://doi.org/10.1038/s41550-021-01508-8) |
| Target observations in those searches | 692 + 2,076 + 1 = 2,769 → false SOI rate 1/2,769 per look (an upper bound for a ship: it includes Earth's interference) | Enriquez 2017; Price 2020; Smith 2021 (OB-156) |
| Leakage is weak | Earth's broadband ~4 GW leakage undetectable beyond ~10 ly by a GBT-class dish | Saide et al. 2023, MNRAS 522, 2393, [doi:10.1093/mnras/stad378](https://doi.org/10.1093/mnras/stad378) |
| Drift | up to ~200 nHz (Hz/s per Hz) for planets in our catalogues | Sheikh et al. 2019, ApJ 884, 14, [doi:10.3847/1538-4357/ab3fa8](https://doi.org/10.3847/1538-4357/ab3fa8) |
| How long a radar is on the ship | 217.6 s per crossing (Arecibo tracking an asteroid), at most 4,968 s; crossings for a random direction 6.795e-6 per 30 days per transmitter | registry §2.12, §7.1, OB-127, OB-150 (Arecibo 1997–2020 programme) |

**What the dish hears at rest** (`evidence.observeAtRest`; every look at rest: the opening at Sol, an arrival, a survey, a wait, a stare):

- *TV-class carriers* are always on (§7.2) and integrate the whole look: reach ∝ t^¼. At the search threshold, S/N 10: 0.30 ly in an hour, 0.66 ly in a day, **1.54 ly in 30 days, 2.87 ly in a year, 5.11 ly in ten** (Alpha Centauri's 4.37 ly needs about six years of listening).
- *Radars* are on the ship only while a beam crosses it: one crossing integrates 217.6 s whatever the look, so a long stare buys crossings, not reach: **457 ly** at S/N 10 (646 ly at a hint), with a chance of 1 in 147,170 per 30 days per radar programme (1 in 12,088 per year). The old kernel's 1-second look with a flat 10 % "radar-loud" share is retired. "Programmes per world" is Design (`detect.radarProgrammesPerWorld`, 1; registry range 1 to 1,000; only Mark sets it).
- *Threshold.* A hit is S/N 10 or more (Price 2020). The search has 2.5 × 10¹¹ trials, so it crosses SNR 5 by chance almost surely (OB-152): the hint is no threshold for a narrowband search. A transmitter expected at SNR y is a hit with chance Q(10 − y), keyed per world and look.
- *False candidates.* A known world (catalogued or seen) gives a false signal of interest at 1/2,769 per look, recorded at S/N 10. A world nobody knows gets none, and no silence either (D-68).

**What a hit is worth** (`sunholo/observe` `belief` through `seti`; no 0.999 cap for narrowband):

- First hit: likelihood ratio 2,769 (the measured false-SOI rate; OB-159). Against 1 in 24,000 minds that is a one-in-ten **candidate** (OB-162); against 1 in 3 million, one in a thousand (OB-164).
- Seen again in its window (4 kHz of 800 MHz, the blc1 re-observation): ratio 1.5 × 10¹² (OB-161): **confirmed**, minds certain to eight figures (OB-163).
- Not seen again: the re-look is a miss at the S/N a steady transmitter at the first hit's flux would give over the new look. As deep as the first, it only halves the candidate (OB-165: at the threshold a real signal is missed half the time); twice as deep (SNR 14) cuts it by 6 × 10⁴; four times (SNR 20) by 10²³ (OB-167). A day's re-look of a 30-day candidate says almost nothing.
- Leakage is technology in use: only a Technological world has it (presence 1), every other state 0 (observe 0.3.2; 0.3.1 gave Transcended worlds 0.005 and read a confirmation, under the stapledon prior, as 77 % Transcended).
- A radar candidate almost never repeats (another crossing is 1 in 147,170 per 30 days), so it falls back, like the Wow! signal. That is SETI practice, not a tuning.

**The choice** (D-21: cost and reach on the card before the key): at rest, `d` listens a day and `a` 30 days; `w` and `W` now listen their whole year or ten. Each costs its span on both clocks; the card lists the TV reach, the radar reach and its crossing chance for that span, and how many candidates it looks at again. Events: `stare`, `observe`, and `signal` when a world's status changes (candidate, confirmed, not seen again). The ship keeps every narrowband record (`GameState.radioLedger`, kernel-only); the View carries beliefs only.

**Finding for Mark (gate 7; nothing tuned).** Under the registry's physics the loop almost never hears real minds: TV reaches less than the nearest star in anything under six years, and radars cross the ship about once per 10⁵ stares. What the captain will mostly hear are false candidates at the measured rate (about one per 2,769 known-world looks), which a deeper re-look rules out. Hearing real minds needs a Design lever, each a ruling: more radar programmes per world (registry range 1 to 1,000), or beacons (prevalence 0 in the literature scenario; the selection counts the design's 5 × 10¹³ W beacons to 3,665 ly, which the ship suite lacks). The universe selection (`universe.stapledon3000LyReachKnots`) still counts DESIGN duty shares (`radarStopover30dLeak`), so "detectable civilisations within 3,000 ly" overstates what this ship can hear.

**Measured** (`make loop-minds`, seeds 1..16, after this section; the §1.1 table was before it):

| | select | pure | dial:stapledon |
|---|---|---|---|
| narrowband candidates at the first stops (every push from Sol; the stop's look and a 30-day stare) | 0 | 0 | 0 (was 11 "radio heard", 1-second radar looks) |
| of them confirmed / real minds | 0 / 0 | 0 / 0 | 0 / 0 |
| from Sol, the opening look and a ten-year wait (`W`): candidates / confirmed | 0 / 0 | 0 / 0 | 0 / 0 |
| candidates from Sol whose light shows minds | 0 of 192 | 0 | 0 (was 1: the 168 ly radar leaker, no longer heard) |
| largest chance of minds on the chart, after a push, a look and a stare | under 1 % on every seed | under 1 % | under 1 % |

So no voyage in 48 hears real minds, which is what the registry's physics says (finding above). What a captain does meet is the false candidate: over select seeds 1..60 one opening look raises one (seed 39, Kapteyn's Star world 3, at the measured 1 in 2,769 per known world), and the chart puts it first: `[1]` Kapteyn's Star world 3, techno, minds 11 %. A 30-day stare (`a`) does not see it again: 6.0 %; another: 3.1 %; a ten-year wait (`W`) instead, a re-look 120 times as deep: about 1e-310. Each re-look as deep as the first halves it, as OB-165 says; only a deeper one rules it out. (Measured before the ship's own prior was merged, under the universe's prior. Under the ship's prior, §1.1, Kapteyn's Star world 3 is outside the habitable-zone slot, so the habitability veto makes it sterile in every universe and the chart reads minds 0 % throughout; the `signal` events still say candidate, then not there. Open: a narrowband signal is localised to the star, not to one planet; attributing it to the system's habitable world, or to the star, is a model change for Mark.)

##### The ship's prior (D-187)

**Source, verified 2026-12-14** against the preprint: Anders Sandberg, Eric Drexler and Toby Ord, "Dissolving the Fermi Paradox", Future of Humanity Institute, University of Oxford, arXiv:1806.02404 (v1, 6 June 2018; submitted to Proc. R. Soc. A). Table 1, "a simple sketch of current knowledge", puts a distribution on each Drake factor instead of a point:

| Factor | Paper (Table 1) | `sunholo/worlds` baseline |
|---|---|---|
| R* (star formation, per year) | log-uniform 1 to 100 | fixed astrophysics (the disc model) |
| fp (stars with planets) | log-uniform 0.1 to 1 | fixed (SAG13 occurrence) |
| ne (habitable planets per system) | log-uniform 0.1 to 1 | fixed (conservative HZ occurrence) |
| fl (life) | log-normal abiogenesis rate per habitable planet, sd 50 orders of magnitude (§3.1.1): fl = 1 − exp(−λVt), median 0.63, mean 0.5 | the same: x = log10(λVt) ~ N(0, 50²) |
| fi (intelligence) | log-uniform 0.001 to 1 | the same (`minds`) |
| fc (communication) | log-uniform 0.01 to 1 | the same (`tech`) |
| L (years) | log-uniform 100 to 10,000,000,000 | log-uniform 100 to 100,000,000 (canon D-144 caps it) |

Headline result (§3.2): with this uncertainty the expected number of civilisations in the galaxy is large (mean N about 27 million) but the median is 0.32, and P(N < 1), alone in the galaxy, is 52 %; P(N < 1e-10), alone in the observable universe, about 38 %. Updating on the Fermi observation (§4, Table 2) raises the 52 % to between 53 % (random sampling) and 99.6 % (settlement), depending on the model of how we would have noticed others.

**In the kernel.** The ship's prior is that uncertainty, never the hidden universe's parameters. `sunholo/worlds` 0.4.0 `ensemble` turns the baseline's four dialled factors into a fixed, seed-independent set of 1,080 weighted universes (Gauss-Legendre in each factor's quantile, the life factor in nine panels of log10 rate so its 50-dex spread and its saturation are both resolved, minds split at the complex-life kink). Every universe's eight-state shares are `epoch_statistics.stateShares`. Measured (CHANGELOG 0.4.0): the predictive law gives a habitable world the ship knows nothing about a 50.1 % chance of life and a 1 in 44,000 chance of a technological civilisation now; P(no technological world among the galaxy's 4e10 habitable worlds) = 49 % (the paper's 52 % counts civilisations, not worlds, with free astrophysics and L to 1e10); within 3,000 ly (2.1e7 habitable worlds) it is 71 %, and the mean is 470 worlds with minds.

`sim/loop/knowledge.ail` holds the weights (`GameState.knowledge`):

- *Every chance on screen is predictive.* A world's belief is its records' Bayes update of the mixture's law; its chance at arrival is the mixture over universes of each one's exact propagation from its own posterior (`propagate.propagateGroups`, worlds 0.5.0: the universes collapse to one group per lifetime, so a prediction costs six row sets, not 1,080 propagations). The hidden universe enters only the truth (what the ship's instruments record and what it finds on arrival). `strategy_decisions` still prices each burn (costs, affordability); the kernel hands it a fixed preset and replaces its prediction with the ship's.
- *Learning.* After each look the weights are multiplied by each fair census world's marginal likelihood under each universe (its records' evidence summed over that universe's shares); after each arrival, by the probability of the records and the state found, propagated over the years since the light left. Exact and deterministic: a sum of logs per universe, then normalised. A world's own records are left out of the prior they update (leave-one-out), so nothing is counted twice. Fair means a sample the universe did not select by state: catalogued core habitable-zone worlds (`synth:` ids, the hz slot) with a planet census detection. Radio-only worlds (found because they are technological), the far field (instantiated only when living or technological) and non-HZ SAG13 slots are not learned from.
- *Outside the habitable zone* a SAG13 slot is sterile in every universe (the habitability veto is observable from the catalogue), so the chart now shows it as sterile instead of the universe's prior.
- *Show it.* `View.galaxy` (Bridge, "the galaxy"): habitable worlds within 3,000 ly, the expected living and technological worlds now, the chance there are none with minds, and how many worlds and arrivals the estimate rests on.
- *Measured* (`make loop-minds`, seeds 1..16 from Sol, after the opening look). The ship's minds share among living worlds is 8.7e-5 to 1.1e-4 in select (the hidden universes' own: 3.3e-7 to 4.1e-5), 2.8e-6 to 1.0e-4 in pure, and 1.4e-5 to 9.6e-5 under dial:stapledon (hidden 2.1e-5). The largest chance of minds on the chart is 0.008 to 0.013 % in select (was at most 0.005 %), and up to 0.021 % for dial seed 11's radio world. The ship's chance that no world within 3,000 ly has minds now is 28 to 33 % in select, 29 to 98 % in pure, and 31 to 47 % under dial:stapledon, starting from the literature's 71 %. Seed 7 (select), from Sol: minds at the strong-biosignature HZ worlds read 1 in 9,200 to 1 in 14,000 (was 1 in 760,000 to 1 in 1.2 million), life near 100 % as before. Seed 126 (select): the radio-leaking world at 135 ly reads 1 in 5,200 for minds (was 1 in 11,000). Nothing reaches 1 %: a radio leak is still weak evidence (finding 2). Who heard what is unchanged, since detection is the truth's.
- *Cost.* On the VM the whole belief update is lost in process start-up: opening, first leg and three waits each run in about 2.1 s, before and after. The `loop-step-test` round trip is 2.7 s per call. On the interpreter, `literature()` costs about 0.7 s per new game and a relearn about 0.4 s per look (7 census worlds, each with its own leave-one-out groups; built from contiguous runs, a groups build is about 30 ms). `ailang test loop/loop_test.ail` takes 3 min 42 s, up from 1 min 20 s.
- *Firewall.* `loop-test` `shipsOwnChances`: with the same observations, the View is byte for byte the same under select, pure and every dial. `loop-firewall` R7: the knowledge, the chart's chances and the View name no hidden prior or preset (three controls).

##### Star ages (D-193)

Mark (ledger D-193, attended 2026-12-14): "star age is a big factor". Before this, `sunholo/worlds` never read a star's age or lifetime, so any habitable-zone world from 2,380 to 7,220 K could hold complex life, including a world at a 0.3 Gyr star. Sources were read before anything entered the rules. Pure physics comes first (D-187); departures are listed with their pure option.

*The gates* (`sunholo/worlds` 0.6.0 `age`; package PR sunholo-data/ailang-packages#235):

- **Habitable years.** A world's habitable years are h = max(0, min(age, t_MS) − settle).
  - Settle is 0.163 Gyr: from the Sun's formation (4.5673 Ga, Connelly et al. 2012) to the oldest evidence of liquid water (Jack Hills zircons, 4.404 Ga, Wilde et al. 2001).
  - The main-sequence lifetime t_MS comes from Rushby et al. 2013 (Astrobiology 13, 833) Table 3, interpolated log-log from 0.2 to 1.2 suns (10.9 Gyr for the Sun; 2.64 Gyr for 1.6 suns, extrapolated).
  - Earth's own habitable time is hE = 4.404 Gyr.
- **Life.** Life follows the Sandberg, Drexler & Ord 2018 rate model with time scaled: fl(h) = 1 − (1 − fl)^min(1, h/hE).
- **Complex life and minds.** Both follow the hard-steps model (Carter 1983; Watson 2008; Snyder-Beattie et al. 2021, four transitions). Each waits for the oxygenation delay first: 1.974 Gyr, from water to the Great Oxidation Event at 2.43 Ga (Gumsley et al. 2017; Bekker et al. 2004). Catling et al. 2005: a delayed oxygen rise "could preclude complex life" at short-lived stars; no mass limit is given.
  - The gate is G(h) = clamp((h − d)/(hE − d), 0, 1)^n.
  - Complex life uses n = 2, minds n = 3.
- **Probabilities, not walls.** Every gate is a probability shaped by age. The only zero is below the oxygenation delay, where the record and the literature agree complex life had not begun.
- **Earth as the cap.** Every gate is capped at Earth's time, so a world as old as Earth or older keeps the ageless model bit for bit.
- **Check values** (package tests):
  - A 0.3 Gyr star: complex life and minds 0; life between 0 and 5 % of its ageless chance.
  - An F star of 1.6 suns at 2.6 Gyr (near its end): the complex gate is 0.0363 and the minds gate 0.0069.
  - The same star at 1.5 Gyr: complex life 0.
  - A 2-sun star: never complex life.

*Ages* (`sim/data/star_ages.ail`). Each row was opened at its source on 2026-12-14; the method and citation sit beside the value. Split literature is bracketed.

| Star | Age | Source |
|---|---|---|
| Epsilon Eridani | 1.1 ± 0.1 Gyr | Sanghi et al. 2026; the literature splits 0.4 to 0.8 Gyr against 1.1 Gyr |
| Tau Ceti | 4 to 10 Gyr | Sahlholdt et al. 2019 |
| Alpha Centauri A, Proxima | 5.3 ± 0.3 Gyr | Joyce & Chaboyer 2018; Proxima coeval (Kervella 2017) |
| Wolf 359 | 0.1 to 1.5 Gyr | Bowens-Rubin et al. 2023 |
| 40 Eri, 82 Eri, Zeta Tuc | 5.6, 6.1, 2.1 Gyr | Mamajek & Hillenbrand 2008 Table 13 |
| Sirius | 0.225 to 0.25 Gyr | Liebert et al. 2005 |

Mamajek & Hillenbrand 2008 give no per-star error, so those three rows take the paper's stated typical precision, ~0.2 dex (abstract). Twenty-three stars have a literature age; six, and the three synthetic stand-ins, are unknown and take the thin disc's ages (uniform 0 to 10 Gyr, cut at the star's main sequence).

*In the truth.* Each catalogue star's hidden true age is a keyed draw from its estimate (`lab_source.trueAgeYr`, domain "starage"). The universe's parameters at that star are gated by it (`agedParamsFor`).

In the far field, only lineages and biospheres the truth instantiates exist. A tech lineage or a living world is kept with the share of its chance its star's age leaves: a keyed age from the disc's distribution, at a template mass of 1.0 sun (FGK) or 0.35 sun (M). Its history is then drawn from the aged parameters.

The frozen runners' sources (`makeCoreSource`) carry no ages and are unchanged.

*The selection.* The setting's counts are over habitable-zone worlds that can host a lineage. With ages, each count is the HZ worlds times the thin disc's lineage share, κ = `age.discLineageShare` at the life prior's median rate: 0.5997. Over every fLife κ runs from 0.5973 to 0.6040, so a constant κ is within 0.7 % of the exact count in every universe.

`universe.stapledon3000LyAgedSetting`, used by select, pure and dial; the frozen runners keep `stapledon3000LySetting`. **The acceptance moved and is re-pinned:** p = 0.027619 (1 in 36.2), was 0.037413 (1 in 26.7). `loop-test` `selectionPinVm` checks the pin against the package.

*The ship (D-68).* The ship knows a star's age as the literature does: the estimate, never the draw. The Sun's age is exact; a far star's age is unknown. Every universe's parameters at a star are `age.paramsWith(p, ageFactors(fLife, the estimate's nodes))`. This is the exact mixture over the estimate, since `stateShares` is linear in fLife, fLife·fComplex and fLife·fMinds.

Stars whose ages are known the same way share an age class (22 among the loop's stars), plus the base class of unknown age, which is also the galaxy's average world. A class is built when a star's worlds are first believed (`knowledge.classesFor`, in `learn`), about 0.2 s on the interpreter. Its shares are a linear sum of three `stateShares` parts per universe, checked against `stateShares` to 1e-12 (`shipKnowsStarAge`). Learning and propagation use each world's own class.

The literature's predictive law at an unknown age has sterile 0.50763 (was 0.49790) and minds 1.36e-5 (was 2.25e-5). The ship's chance that no world within 3,000 ly has minds now rises from 71.2 % to 73.1 %. A world at the Sun's age keeps the old law exactly.

*Show it.* `CandidateView.ageNote` (JSON `age_note`) is shown on the reason card under "the light says now", at most 52 columns. It is set where the age matters, from the estimate:

| Star | Note |
|---|---|
| Epsilon Eridani | "young star, 1.1 Gyr: too young for complex life" |
| Wolf 359 | "young star, 0.10-1.5 Gyr: too young for complex life" |
| Epsilon Indi | "star 3.5 Gyr: complex life 35 % of Sol's chance" |
| 61 Cygni | "star 1.0-7.0 Gyr: complex life 54 % of Sol's chance" |
| Delta Pavonis | "star's age unknown: 0 to 10 Gyr" |

The chart's life and minds columns are the ship's aged chances; Epsilon Eridani's world reads minds 0.

*Measured* (`make loop-minds`, seeds 1 to 16 from Sol, before → after).

- **Select.**
  - The ship's minds share among living worlds is 1.6e-5 to 6.6e-5 (was 8.7e-5 to 1.1e-4).
  - The ship's chance that no world within 3,000 ly has minds is 32 to 55 % (was 28 to 33 %).
  - The largest chance of minds on the chart from Sol is at most 0.013 %. Before, seeds 10 and 13 each had a radio candidate at 1.1 to 1.2 %; after, none.
  - Minds worlds in the hidden truth number 4,622 (was 3,283), and 4,090 are reachable (was 2,472). The selection now has to find universes whose minds clear the counts on fewer lineages, so it keeps richer ones.
  - Narrowband candidates at first stops: 1 (was 13), all confirmed and real.
- **Pure.** Minds worlds in the truth: 996 (was 1,640). The radio candidate is gone: 0 seeds hear one (was 1).
- **Dial:stapledon.** Minds worlds in the truth: 13 (was 19).
- **Physics.** Nothing was tuned. The drop in heard candidates is what the gates say.

*Checks* (`loop-test`, all in `loopVm`):
- `starAgeTruth`: true ages come from the estimates, keyed by seed and star; Epsilon Eridani is too young in every seed; the source carries the ages.
- `shipKnowsStarAge`: Epsilon Eridani's prior has no complex states; Sol's has more than an unknown age's; the notes; the View's note is the same in every seed.
- `agedSelection`: κ.
- `literaturePrior`: the new check values.

*Open (for Mark).*
1. The cap at Earth's time. The pure option lets an older world's chances keep rising past Earth's (hard steps, Carter's t^n).
2. The oxygenation delay. Catling's 3.9 Gyr is stricter than the 1.97 Gyr used here.
3. Eps Eri's and Tau Ceti's split ages.
4. The constant κ, and the disc's flat age distribution against an age-metallicity history (e.g. Mor et al. 2019).
5. A world's late entry into a brightening star's habitable zone is ignored.
6. Rushby's lifetimes are extrapolated above 1.2 suns.
7. M dwarfs get no extra penalty for their long pre-main-sequence phase or for flares.

#### 1.4 Matter, light and time at rest (Mark, 2026-12-14: Deep Harvest out, basking in)

Mark (2026-12-14, "yes proceed"; standing order D-187: pure physics first, departures documented with a pure option). Canon read at `stapledons-design` `37f233d`: `physics/higgs-bubble.md` §2 property 1 (D-11: no massive particle crosses the wall, either way), §8 (the closed mass budget; "Slow Mass Absorption" superseded); `features/next/bubble-resources.md` §3 "The wall and heat" (RES-1..RES-5) and §4b, the tech-tree row "Energy | **Basking** | Absorbed light adds mass-energy, never atoms | Near a star, refills the drive's energy: about 1.5 kg a year at 0.1 AU from a Sun-like star | Heat ceiling; storing energy densely needs antimatter-scale storage".

**Deep Harvest is gone from the loop.** The arrival survey offered `[3] Deep Harvest (90d)` (`strategy_decisions.stopoverDilemma`, `deep_harvest_90d`: +1,200 kg, +18 % water, garden, cohesion from "skimming icy bodies"). Under D-11 that made matter inside a sealed bubble (Mark's Bridge read "21.1 t free of 20.0 t"). The kernel offers `step.surveyDilemma`: the same dilemma without that option, and a brief that no longer promises a harvest. `strategy_decisions.ail` is unchanged, so the frozen campaign drivers (D-185) and their goldens are too. The flyby and the 30-day survey add no mass or water (`loop-test noMatterFromOutside`).

**Other effects the loop can apply that move matter across the wall or out of nothing** (found, not changed; the in-flight crises of `strategy_decisions.checkMidVoyageCrisis`, the only other dilemmas the loop raises):

| Crisis, option | Effect | Problem |
|---|---|---|
| ISM Dust Shielding, "Ration Shielding Mass" | +900 kg, +15 d | Reclaiming interior mass is fine in itself, but the premise (forward dust-shielding baffles) contradicts §1.2: the wall mirrors dust, so there is no shield to shave |
| ISM Dust Shielding, "Drop Cruise Rapidity" | +450 kg, +128 d | A refund from nothing: the kernel books the whole leg's mass at commit and the trip is not re-flown slower, so the 450 kg appear |
| ISM Dust Shielding, "Hold Relativistic Push" | −650 kg, −4 % water | Spends mass for "shielding" that the wall makes unnecessary (same premise) |
| Sanctuary Detour, "Deploy Relay & Hold Course" | −300 kg | A probe released outside: atoms leaving the bubble, which D-11 forbids in both directions |
| Sanctuary Detour, "Detour for Technosignature" | −800 kg, +55 d | The detour's mass is a fixed number, not the drive's (`strategy_decisions` burn pricing) for a real change of course |

**Basking: every rest** (Mark, 2026-12-14, ruling on OQ10: "continue" to the three recommendations; CONTRACT.md "Basking"; `sim/loop/bask.ail`). There are no bask keys. Every rest near a star keeps the star's light: a wait (`w`, `W`), a study (`z`, `Z`, §1.9) and a listen (`d`, `a`) credit the light absorbed over the time actually rested to the free mass the drive spends, and their cards, the action bar (`Wait here a year · ☀ +0.02 kg`) and the Bridge (`radiator 300 K · ☀ +0.02 kg a year at rest · 0.20 kg kept`) show it before the key (`Study its life ten years · ☀ +0.20 kg` at Lalande 21185). A wait is no longer dominated (gate 7). The arrival survey does not bask: the ship holds at the world it surveys, not 0.1 AU from the star (its 30 days would add 0.002 kg at 300 K).

- *Physics.* P = a L πR² / (4π d²), gain = P t / c². In the kernel: the insolation `celestial.habitability.insolationEarth(L, d)` × S₀ = 1,361 W/m² (`core.solarConstantWM2`, IAU 2015 B3) × πR² (R = 100 m, `core.defaultParams`), a = 1 (a black absorber, as the canon figure assumes); c and the Julian year from `relativity.medium`; the heat ceiling σT⁴·4πR² (`relativity.blackbody.stefanBoltzmannSI`). Where the light would exceed the ceiling the ship backs off to the distance at which it equals it: the insolation there is 4σT⁴/(a S₀), so d = `habitability.hzDistanceAu(L, 4σT⁴/(a S₀))`, the same for every R (it is where a black sphere sits at the radiators' temperature).
- *Radiators at 300 K* (ruled). The ship starts at canon's RES-3 baseline: the whole wall at 300 K sheds 57.7 MW, so a rest keeps **0.0203 kg a year at every star above 0.0135 suns** (it sits 0.861 AU × √L out), whatever the star: the Sun, Alpha Centauri A and Lalande 21185 alike. Below 0.0135 suns the canon's 0.1 AU is closer than the ceiling needs and the star decides: Proxima Centauri 0.0022 kg, TRAPPIST-1 0.0010. Mark's "about 0.02 kg a year at any star" holds for every star above that line (item 3 below is the pure option that makes it hold for all).
- *The discovery: hot radiators* (**withdrawn from new games by D-197**, item 8; runs recorded before it replay with it) (ruled: "a discovery; basking is worth doing only after it"). Canon (bubble-resources §4b) lists **Hot radiators** (σT⁴; more `heat` headroom; catch: materials) and **Antimatter storage** (dense storage for basked energy; catch: very low production efficiency) as tech-tree rows; every discovery "arrives as information (a blueprint, a map, a spire reading)", and "building it costs `mass` and `fabrication`"; inner-shapes-outer §3 names "a radiator coating (`heat`)" as a blueprint. The loop has no contact yet, so the smallest canon-consistent unlock is **a ship project** (`u`, kind `build`, while docked, once): **20 kg of free mass** becomes radiators and an energy store that run at **1,000 K** (RES-5, 7.13 GW, the only canon ceiling under which the canon's own 1.5 kg a year at 0.1 AU holds) **one ship year later**, whatever the ship does meanwhile. No clock moves at the key; nothing enters the bubble (the mass is free mass made into structure, D-11, D-188). The card (D-21) shows the mass, the build time, the heat ceiling before and after, a year's basking here (away from Sol), at a Sun-like star and at a red dwarf before and after, and how long each takes to repay the mass:

  ```
  [u] Build hot radiators                                    20 kg
      20 kg of free mass made into radiators and an energy store
      online 1 ship year after the start, at rest or in flight
      radiators 300 K → 1,000 K: heat ceiling 57.7 MW → 7.13 GW
      a Sun-like star: +0.02 kg → +1.5 kg a year
      a red dwarf, Lalande 21185: +0.02 kg → +0.03 kg a year
      repays its mass by a Sun-like star in 14 years at rest; by a red dwarf never within a life
  ```

  It is situational: legs in the loop cost 7 to 25 kg (m_eff 1 kg), so after it ten years by a Sun-like star pay for a stop, while a captain who hops between red dwarfs never gets the 20 kg back. A rest across the start keeps the years before at 300 K and the years after at 1,000 K (`restGainKg`; `loop-test hotRadiators`).
- *Where the formula lives.* In the kernel, with check values in `loop-test baskPhysics`, composed from package functions. The canon (bubble-resources §8) puts `heatCeiling` and `massEnergy` in `sunholo/relativity`; adding them means relativity 0.15, which `sunholo/observe` 0.3.2 pins at 0.14.1 and `sunholo/worlds` 0.5.0 through celestial, so a republish of three packages and a lock bump for one product of package outputs. Disproportionate today; a follow-up when relativity next moves.
- *Check values* (`baskPhysics`): the canon's 1.5 kg a year at 0.1 AU from the Sun (1.5013 kg); RES-3 57.7 MW (300 K), RES-4 924 MW (600 K), RES-5 7.13 GW (1,000 K); heat-limited distance 0.0775 AU from the Sun at 1,000 K, 0.861 AU at 300 K, R-independent; at 300 K 0.02027 kg a year at the Sun and at Lalande 21185, 0.002185 at Proxima Centauri; a rest across the hot radiators' start split at it.
- *Luminosity.* `stars.starLuminositySun`: Sol 1; the 32 embedded stars their row's `lSun` (inferred from V, distance and the bolometric correction by `inferred_stars.inferStar`, as the worlds model uses it); the far field the template the truth puts there (`lab_source.templateHostRow`: FGK 1 sun, M dwarf 0.015). The star is the host of the world the ship arrived at (its position record).
- *What a rest keeps* (`make loop-bask`, every embedded star; seed-independent):

| Star | L (suns) | 300 K: AU | 300 K: a year | 1,000 K: AU | 1,000 K: a year | 1,000 K: ten years |
|---|---|---|---|---|---|---|
| the Sun | 1.00 | 0.861 | 0.020 kg | 0.10 | 1.50 kg | 15.0 kg |
| Alpha Centauri A | 1.54 | 1.07 | 0.020 kg | 0.10 | 2.31 kg | 23.1 kg |
| Beta Hydri | 3.64 | 1.64 | 0.020 kg | 0.148 | 2.50 kg | 25.0 kg |
| Tau Ceti | 0.52 | 0.622 | 0.020 kg | 0.10 | 0.78 kg | 7.8 kg |
| Epsilon Eridani | 0.36 | 0.514 | 0.020 kg | 0.10 | 0.54 kg | 5.4 kg |
| Lalande 21185 | 0.022 | 0.129 | 0.020 kg | 0.10 | 0.034 kg | 0.34 kg |
| Kapteyn's Star | 0.012 | 0.10 | 0.018 kg | 0.10 | 0.018 kg | 0.18 kg |
| Proxima Centauri | 0.0015 | 0.10 | 0.0022 kg | 0.10 | 0.0022 kg | 0.022 kg |
| TRAPPIST-1 | 0.00067 | 0.10 | 0.0010 kg | 0.10 | 0.0010 kg | 0.010 kg |

  Ten of the 32 embedded stars are under 0.0135 suns (the red dwarfs Proxima, Barnard's, Wolf 359, Ross 154, Ross 128, Teegarden's, Kapteyn's, Wolf 1061, TRAPPIST-1, LHS 1140) and keep less than 0.020 kg a year at either temperature; the hot radiators change nothing there.
- *The telescope at rest.* A wait now gives the telescope its whole span (never less than the routine 30-day look); a stare still leaves it alone. The evidence model already credits a longer look: direct imaging's photon S/N grows with it, and a transit is seen only when whole orbits fall inside the look. Seed 7 from Sol: the 30-day look sees 34 worlds (6 transit records), a year's 37 (7), ten years' 37 (7) (`loop-test restLooksLonger`). It keeps the stop look's simplification that every target gets the whole span; a real telescope would share it. A longer *baseline* in the astrometric and radial-velocity sense is not modelled: the model finds planets only by direct imaging and transit. It would take new `sunholo/observe` physics: the astrometric signal α = (m_p/M★)(a/d) and the RV semi-amplitude (`celestial.habitability.rvSemiAmplitude` exists) against a per-epoch precision, with a detection requiring the baseline to cover the period, and check values; then evidence would record those methods.

**Departures and findings for Mark (OQ10; built as listed, each with its pure option).** Answered by Mark's 2026-12-14 ruling: items 2 and 5, and the discovery in item 1. Open: the rest, and item 9 (a study's rest, added 2026-12-15).

1. *Storage (part answered, part departure).* Canon: storing basked energy densely "needs antimatter-scale storage", itself a later discovery with "very low production efficiency". **Ruled:** the dense store comes with the hot radiators, as one discovery; after it the store is assumed lossless (the canon's 1.5 kg figure assumes it). **Still a departure:** before it, the 300 K rest keeps 0.02 kg a year, 1.8 × 10¹⁵ J, with no dense store to hold it (chemical storage at ~10⁷ J/kg would need ~180,000 t). Pure options: before the store, keep only what the household uses in place of fusion fuel (8 MW, RES-9: 0.0028 kg a year at most); after it, keep only the store's efficiency, the rest as heat against the ceiling.
2. *The radiators (answered).* 300 K at the start (RES-3); 1,000 K (RES-5) after the discovery.
3. *The 0.1 AU distance (open).* Physics lets the ship approach any star until the light reaches the heat ceiling (every star hotter than √2 times the radiator temperature allows it outside its surface, so every real star). There, the yield is σT⁴·4πR²·t/c² whatever the star: 0.020 kg a year at 300 K, 2.50 at 1,000 K, at a distance ∝ √L. At 300 K this already holds above 0.0135 suns; the canon row's fixed 0.1 AU is what makes the dimmest red dwarfs (Proxima 0.0022, TRAPPIST-1 0.0010) and, after the discovery, every star under about 1.7 suns give less. Pure option: bask at the heat-limited distance at every star (then the radiators alone decide the gain, and Mark's "0.02 kg at any star" holds everywhere).
4. *Radiation pressure on the pocket (finding, not modelled).* The absorbed light pushes the pocket with P/c, and the star's gravity pulls on m_eff with GMm/d² (the HB-90 hover physics). Their ratio, a L R² / (4 c G M m_eff), does not depend on the distance: 24 for the Sun at m_eff 1 kg (14.3 N against 0.59 N at 0.1 AU), 34 for Alpha Centauri A, 0.29 for Proxima. A 1 kg pocket cannot orbit a Sun-like star while it basks; holding station with the photon drive costs (F_light − F_gravity)·c, 96 % of what it absorbs at the Sun. If m_eff can be raised at rest (property 2) to 24 kg and more, it orbits and keeps everything, but canon does not say what retuning m_eff costs. This is real, pure physics that would make bright stars pay less (at 300 K the ship sits far out, so the push is the same 24 ratio but on 57.7 MW: 0.19 N against 0.008 N), and it needs a canon ruling.
5. *Waits were dominated (answered).* Every rest basks; `k` and `K` are gone.
6. *Free mass stands for atoms and energy (open, eased).* The gain still goes to `freeMassKg`, the budget the drive spends. The Bridge now says what rests have kept (`ShipView.baskedKg`, "0.20 kg kept" on the radiator line), so a free mass a few hundred grams above the start no longer reads as unexplained matter, but the mass gauge itself does not split atoms from energy.
7. *Data (fixed 2026-12-14, by the arrival-births change).* The embedded Sirius A row was V 1.4, 6,100 K (the real star is V −1.46, 9,940 K) and inferred 1.57 suns instead of about 25; it also made an F-type host with a synthetic habitable world (Mark found complex life there, seed 126, around a star about 0.24 Gyr old). The loop's own copy (`sim/loop/stars.ail`) now has the real values: about 25 suns, outside the dwarf table, so no synthetic world; the frozen drivers' copy is unchanged. Its bask is heat-limited (about 0.39 AU at 1,000 K).
8. *The discovery's mechanism and price.* **Closed by D-197** (Mark, 2026-12-15: "keep the physics, always"; "if radiators are now essentially worthless, we remove and think of something else"). At the physics price (demonstrated carbon-carbon radiators, 2.9 kg/m², NASA TM-4555) 1 % of the wall is 3.6 t and repays in about 173,000 years of rest, and the canon's 1.5 kg a year needs 70 % of the wall, 256 t, so the `u` project leaves new games (`Setup.hotRadiators`; the header's `"no_hot_radiators":true`) and runs recorded before it replay with it (`loop-test noHotRadiators`, `hotRadiators` replay-only). Basking stays the 300 K trickle. Where discoveries come from instead is [loop-tech.md](loop-tech.md). Before D-197 this item read: *The discovery's mechanism and price (departure).* Canon has discoveries arrive as information (a civilisation's blueprint, a map, a spire reading) and lists Hot radiators and Antimatter storage as two rows; the loop has no contact yet (L3), so the crew build one project from what the Archive holds. The 20 kg (two crew-scale 10 kg mass blocks, bubble-resources §6) and one ship year are design values: canon gives no figure. Physics would put the price far higher if the hot radiators must cover the wall the ceiling assumes: 1.257 × 10⁵ m² (RES-1) at even 0.1 kg/m² is 12.6 t, most of the free mass, and the ceiling formula only holds with the whole wall radiating at T. Pure options: gate the project on a blueprint from contact or Earth's beam (the repo's `sim/blueprints` registry already has `BpFromEarthBeam`), and price it from a radiator areal density with a check value; or let the radiated fraction of the wall scale the ceiling (canon: "the game's `heat` capacity starts well below RES-3").
9. *Where a study rests (departure, small).* A study looks at the world by its light (§1.9), so the loop keeps the ship where every rest keeps it, at the star's basking distance, and the study basks as a wait of the span does (coordinator, 2026-12-15: "the ship is in orbit of the world's star"). A ship parked beside the world would sit at the world's distance instead: for a habitable-zone world at 300 K that is about √L AU against the heat-limited 0.861 √L, so about 0.74 of a wait's gain; after the hot radiators, whose ship sits at 0.1 AU, it is about 1 % of it. Pure option: bask a study at the studied world's orbital distance. Open for Mark.

#### 1.5 Ship life between the stars (L2; Mark, 2026-12-14: "the trips seem to be instantaneous")

Mark: *"the trips seem to be instantaneous, so we don't get to work on the internal ship politics in between star destinations"*. Built in `sim/loop/life.ail` (pure, strict VM = interpreter), stepped by the kernel on every whole ship year a leg or a rest crosses (`step.runLife`). Canon read at `stapledons-design` main: `features/next/voyage-life-loop.md`, `crew-scenario-library.md`, `bubble-resources.md` §§2, 5 (RES-43), D-71, D-74, D-75.

- **People aboard (D-75).** The `crew_core` 0.6.1 `cohorts` model: about 1,000 founders in seven departments plus their children (990 at seed 7), ages by year, births, deaths, mood and trust per department, weekly drift. The five featured officers (engineer, medic, analyst, pilot, counselor) are the faces: their names come from the crew names table (D-74), they age with the ship and die at a seeded age, and a successor is promoted from their department (`promote`).
- **Births cost the drive.** Every person aboard beyond the most the ship has carried costs 70 kg (RES-43) of the free mass the drive spends: the peak ratchets, so a death frees nobody's mass for the drive. While free mass is under a 5,000 kg reserve, births only replace the dead (up to the peak). Under "hold" births exceed deaths early (about 27 a year, about 1.9 t of free mass a year), then slow as the founders age past having children: seed 7 waiting at Sol reaches about 1,370 aboard and 23.4 t free by ship year 31 (ten-year waits at Sol, each card answered with its first option, births held, births following the mood). The loop starts with canon's 50 t of free mass (D-75, RES-38; Mark, 2026-12-14: "lets move to 50t to be consistent"); at the former 20 t (before births followed the mood) the same voyage hit the reserve at ship year 9 and held 1,214 aboard. The 5 t reserve is kept: at 50 t it binds only past the canon's growth (RES-44 leaves 15 t after 1,000 to 1,500 people), under "encourage" or on long fast legs.
- **The captain's lever is the birth policy (D-71).** A birth council at year 2 and every 20 years after offers encourage, hold or restrict; each card shows the births a year and the drive mass a year before the key. `crew_core`'s own grievances follow: restricting births, or encouraging them while the mass is short, sours trust.
- **Births follow the people's mood** (Mark, 2026-12-14: *"births I guess should match the mood of the people"*). The policy sets the most; the people decide how many of those they have. `crew_core` already had births at the policy's rate times the calm share (adults content or uneasy). 0.7.0 adds an opt-in trust weighting (`cohorts.yearsToTrusting`), which the loop uses: the year's births are the policy's rate × the calm share × the share of adults who trust the captain (high or fair), per fertile adult (20 to 44). Adults under strain, and adults who have lost faith in the ship's leadership, defer children; a settled, trusting ship has the policy's births and never more. Literature, for the direction only (no number is fitted): fertility falls with economic and political insecurity (Sobotka, Skirbekk & Philipov 2011, *Population and Development Review* 37(2); Comolli 2017, *Demographic Research* 36) and is lower where trust in others and in institutions is low (Aassve, Billari & Pessin 2016, *Social Forces* 95(2); Aassve, Le Moglie & Mencarini 2021, *Population Studies* 75(1)). The shape is crew_core's own: a share that defers, with no new constant. `View.crew.birthRate` and `moodBirthRate` carry the rates per 1,000. The Bridge's crew line reads `births: hold · mood lowering them: 43 of 48 a year per 1,000 adults 20-44`, and every policy option on a birth council or a mutiny warning carries `[the people's mood: 43 of 48 per 1,000]` (`loop-test birthsFollowMood`). Seed 7 after a year at Sol: 43 of 48.
- **Crew cards from canon.** Ten authored templates of `voyage_events` (commons and crew scenarios: the red-edge harvest, the nitrate blight, coming of age, the Earth vigil, the market dispute, the birth-permit ring, high-gamma fatigue, the guild rivalry, starbow vertigo, the linguists' feud) are raised by the department whose mood they speak to, bound to department calm and trust, the speaker's trust and the water, garden and archive stocks. Each option's badge shows its effects before the key (`[engineering +14 trust] [Isha Rao -10 trust]`). Cards move no clock and no free mass. A card in flight holds the leg (the ribbon stops, the action bar shows the options); at rest the ship waits for the answer (phase `decision`, the `Council` phase).
- **Cards the ship's state raises** (Mark, 2026-12-14: four cards never came in 8 corpus seeds). Four cards left the lottery and come when their situation holds, past the lottery's pacing gap but within their templates' minimum ship year and cooldown (`life.stateCard`; `loop-test stateCards`):
  - *Relativistic Starbow Awe & Vertigo*: the first whole ship year of a leg cruising at 0.9c or more (γ ≥ 2.294), where the sky crowds forward into the starbow (canon `lore/archive/starbow.md`, unlocked at `cruise_above_0.9c`).
  - *Earth-Link Cultural Grief*: the newest news reaching the ship crosses into a canon home tier of loss (`home_tiers.tierLine16`: 35 Earth years, "your parents' generation is passing"; 55, "gone"; 90, "everyone you knew is gone, or nearly"; then 130, 250 and on), once a tier. It is what the crew hear, not Earth's clock, so a fast leg away delays it and a leg home brings tiers in a rush. The card quotes the tier's line. It replaces the former 150 Earth years since the last grief.
  - *Founder Earth-Remembrance Vigil*: a founding officer (one who left Earth with the ship) has died since the last vigil; the card names them.
  - *Illicit Birth-Permit Registry*: births are restricted while the people want more children than the quota allows (the charter's rate × the calm share exceeds the restricted rate). Restricting births sours trust fast (crew_core's tension), so the mutiny warning usually comes first.
  None of their options moves a clock or the free mass; they move people, the speaker's trust and the stocks inside the bubble (D-11, D-188). `make loop-corpus` (8 seeds, 60 ship years) went from 8 to 11 of 12 cards: the vigil 18 times, grief 13, the permit registry 6. The starbow is still unreached there because the corpus captain only flies the standard cruise, below 0.9c; a push or a long leg reaches it.
- **Mutiny.** Unrest is the share of the crew whose trust has fallen below the band. At 35 % the crew raise a warning card that names the cause and offers to hold births; at 50 %, two years or more after a warning, the crew take the ship and the voyage ends ("mutiny").
- **The Crew panel (`f`)** shows the five faces as they feel now (`(^_^)` happy, `(°_°)` worried, `(;_;)` sad, `(>_<)` angry), each department's calm and trust as strips, births, deaths, the shipborn and the oldest aboard. The Bridge shows the crew line and the faces under the clocks.

**Canon-clean (D-11, D-188).** With ship life on, the loop no longer raises `strategy_decisions.checkMidVoyageCrisis`: the ISM Dust Shielding and Sanctuary Detour crises (§1.4 table) made or destroyed matter across the wall. Earth grief (a card when 150 Earth years have passed since the last) is kept and rebound to the people, with no clock or mass effect. Pure option for each departure: the reserve rule (pure: births go on until the mass is gone); the 70 kg peak ratchet (pure: a death returns the dead's 70 kg to the ship's mass, but not to the drive, since recycling is a separate canon question).

**Replay.** The run header carries `"life":true`; a header without it replays with no ship life, so every run recorded before L2 replays unchanged (`loop-test lifeOffReplays`).

#### 1.6 Beacons and the lens (Mark, 2026-12-14: "aiming beacons at us specifically or all directions?")

Mark: *"would we need aliens to be aiming beacons at us specifically or all directions? can we also investigate the gravitational lensing ideas … perhaps we may need some kind of advance that is feasible but another hand wave for alien civ detection that we are upfront with if it gets unplayable. but lets see how far we can get?"* Pure physics first (D-187). The maths is in `sunholo/observe` 0.4.0 (`lens`, `beacon`; rows OB-168..OB-196, stapledons-design#67). Every source below was opened on 2026-12-14.

**Who aims at whom.** Benford, Benford & Benford 2010 (Astrobiology 10, 491, arXiv:0810.3966) is the cost-optimum beacon paper:
- Eq. 6: a beacon with beam θ that sweeps a share F of its sky dwells τ_d on each target and returns after τ_r, with τ_d/τ_r = θ²/16F.
- The cheapest galactic beacon is a narrow searchlight with short dwells (§3.3: "EIRP >10¹⁷ W … narrow 'searchlight' beams and short 'dwell times'"). At 1000 ly its spot "illuminates at most one star".
- §3.2: the targets are "preselected based on existing observational information".
- §3.3: a beacon "targets our region in part because they have detected signs of life in Earth's atmosphere such as out-of-equilibrium chemistry (oxygen, ozone)".

So beacons point **at stars, not in all directions, and not at the ship**. The game's beacon lists the living-world stars nearest its builder. The registry's beacon (§7.3: θ = F = 10⁻⁴, 1 s visits) holds 160,000 = 16F/θ² of them and returns every 1.852 days. The list radius is where the local disc holds 160,000 living-world stars: about 464 ly in a selected universe, and the whole galaxy where life is rare. Sol is on every list in reach: its oxygen has shown for about two billion years, far longer than any light-travel time here. A ship hears a beacon only where its beam points:
- at a living star on the list (Sol, or a star with a living world);
- or on that star's focal line opposite the builder, which is the line a lens look uses anyway.

The beam is 632 AU across at 100 ly, so 550 AU abeam of the star is outside it.

**Built (beacons).**
- One visit is 10¹⁷ W in 1 Hz for 1 s: S/N 10 out to 8,415 ly. A 30-day look expects 16 visits and misses one with chance 9 × 10⁻⁸.
- A world that is technological when the light leaves builds one with chance **0.1 (Design)**: the top of the registry's range; the literature scenario's value is 0. It is on for the builders' whole technological life and stops with them (§7.3 "persists: no"; seti-factors §3.2: "none (stops with the power)").
- Heard, it is a `beacon` record and a candidate ("A beacon pulse from …"). It is confirmed when heard again. A setup flag `beacons` is on in standard and recorded in the header; old runs replay without it.
- The paper's own beacons are broadband pulses wider than 1 MHz (§3.1). One such 1 s pulse reaches the hint at only 376 ly. The registry's narrowband budget is the game approximation it already lists.

**The gravitational lens (signals-and-instruments §4.4).**

| Lens | Focal distance (rays at the limb) | Gain at 1 µm | Practical line (1.05 R) |
|---|---|---|---|
| Sun | 547.8 AU | 1.166 × 10¹¹ | 603.9 AU |
| K dwarf 0.7 R☉, 0.75 M☉ | 357.9 AU | 8.74 × 10¹⁰ | 394.6 AU |
| M dwarf 0.2 R☉, 0.2 M☉ | 109.6 AU | 2.332 × 10¹⁰ | 120.8 AU |
| Proxima Centauri | 106.7 AU | 1.42 × 10¹⁰ | 117.6 AU |
| Sirius A | 777.3 AU | 2.405 × 10¹¹ | 857.0 AU |

A telescope collects less than the on-axis gain, μ̄ = μ₀[J₀² + J₁²] over its aperture: a 1 m telescope at 600 AU collects 2.87 × 10⁹, the same as an unlensed 53.6 km telescope (Hippke 2017 prints 75.75 km, twice his own Eq. 8).

**Radio gains nothing at the optical focus.** The Sun's corona bends radio away, and below a critical frequency (121.9 GHz at the limb) rays never focus (Turyshev & Andersson 2003). At the hydrogen line the nearest focus is 3.82 × 10⁴ AU, **0.60 ly** out. At 10 GHz, Benford's cost optimum, it is 3,388 AU. A lens look therefore buys imaging and spectra, not deeper radio.

**Built (the lens look, `<n>g`; the TUI's `g` after picking a star).**
- At rest at a star, the ship flies to the focal point opposite world n, holds 90 days (Design: the canon's "months"; a spectrum needs far less, an image years), and flies back.
- From Sol the trip is 604 AU each way. Before D-200 it was priced as a conserve-mass leg (1.7 ship days and 3.9 Earth days each way; the whole look **93 ship days, 98 Earth days, 5.9 kg**). Since D-200 it is a short leg at physics, and since D-201 the captain picks its speed on the card (departure 10, *Short legs: the captain's speed*).
- The card shows the distance, the gain, the S/N an Earth twin there would reach, and that radio gains nothing.
- On the line the dish listens, and the telescope records the world's planet, oxygen or oxygen-methane, and red edge at the lensed S/N. The reference is Turyshev et al. 2018: S/N 10³ in 1 s, 1 m, Earth twin at 30 pc. The scaling to other planets and lenses is a game approximation.
- An Earth twin 4.3 ly away reaches S/N 4.5 × 10¹⁰. At 3,000 ly behind a 0.2 M☉ star it reaches 1.9 × 10⁴.

**Measured** (`make loop-minds`, second table; a finding, nothing tuned; seeds 1..16, beacon prevalence 0.1):

| | select | pure |
|---|---|---|
| Technological lineages within the list radius of Sol, on in the light reaching Sol now (each would be heard from Sol if it built a beacon) | 20 (7 seeds) | 11 (1 seed) |
| …of them building one (the truth's draw at 0.1) | 2 | 1 |
| Beacons heard from Sol, opening look (30 days) | 2 (seeds 10, 13) | 1 (seed 1) |
| …within a ten-year wait | 2 | 1 |
| Beacon hearings at first stops (push to each destination, a look and 30 days) | 13 (2 seeds) | 8 (1 seed) |
| Heard and reachable alive from Sol (found minds) | 2 worlds (2 seeds) | 3 worlds (1 seed) |
| Cheapest flight to one | 1.36 ship y, 202 Earth y, 1,497 kg (seed 10) | 1.87 ship y, 277 Earth y, 2,048 kg (seed 1) |
| Lens look at the least-certain destination: P(life) moved | by ≤ 0.006 | by ≤ 0.006 |

Over 200 seeds (same table, `MINDS_SEEDS=200`):

| | select | pure |
|---|---|---|
| Would be heard from Sol if every one built a beacon | 335 (115 seeds) | 476 (19 seeds) |
| Building one (0.1) | 36 | 46 |
| Heard from Sol, opening look (= within ten years) | 36 (30 seeds) | 46 (9 seeds) |
| Beacon hearings at first stops | 253 (33 seeds) | 426 (10 seeds) |
| Heard and reachable alive from Sol | 47 worlds (33 seeds of 200) | 138 worlds (11 seeds) |
| Cheapest flights to one | 0.90 to 3.4 ship y, 134 to 503 Earth y, 1.0 to 3.7 t (the push) | 0.89 to 4.9 ship y, 132 to 722 Earth y, 1.0 to 5.3 t |
| Lens look moved P(life) by 0.05 or more | 3 seeds (1 up from 0.165 to 0.894, 2 down) | 1 seed (up 0.74) |

For comparison, leakage alone gives one seed in 200 a minds candidate from Sol (§1.3).

**What a player does to find minds** (seed 10, `make play SEED=10`):
1. The opening look at Sol hears "A beacon pulse from far star 0-3 · HZ world", 202 ly away, star 1 on the chart.
2. `a` listens 30 days: "The beacon at far star 0-3 comes round again", confirmed.
3. `1` then `p` then `y`: the push, 1.36 ship years, 202 Earth years, 1.5 t.
4. The truth has the builders still technological on arrival.

The belief after confirmation reads Transcended 0.90 and Technological 0.065 (techNow 6.5 %). The cause is `sunholo/observe`'s beacon row (below, OQ11), not the truth.

**Findings.**
1. **Pure physics reaches minds through beacons, in about one selected universe in six.** At the registry's top prevalence (0.1), 30 of 200 selected universes hear a beacon aimed at Sol in the opening look, and 33 of 200 have one they can fly to and find alive (pure: 9 and 11). Hearings scale with prevalence p as about p × (the first row): at p = 1, 115 of 200 selected seeds would hear one from Sol. Leakage alone gives one seed in 200 (§1.3).
2. **The lens settles life, not minds.** Detections are records of what the light shows, and most worlds on the chart are already imaged. So a lens look usually sharpens the S/N without changing what is seen: P(life) moved by 0.05 or more in 3 of 200 selected seeds (once from 0.165 to 0.894, a world not imaged before) and 1 of 200 pure. It would matter more for a world outside imaging reach (more than about 59 ly) or for a minds signature the ship cannot yet read (night lights, industrial gases); neither is built.
3. **The radio lens is 0.6 ly out.** A dish on the Sun's hydrogen-line focus, 0.60 ly opposite a target, would gain up to 5.5 × 10⁵ in vacuum. That would take a 30-day TV reach from 1.5 ly to about 1,100 ly. Turbulent scattering in the corona at 8 R☉ reduces it by an amount not in the package. This is physics, not a hand-wave, but it is unmeasured here and is option C below.

**Options for Mark (OQ11, OQ12; none built).**
- **A. Beacon prevalence (Design).** Today 0.1, the registry's sweep top; 0 is the literature scenario. Measured above: each step of p scales the beacon hearings about linearly. It never makes a quiet civilisation loud: a beacon is a choice its builders made, and the dial does not set p.
- **B. A lens look at any star, not only charted worlds.** Physics: the lens images a planet 10³ ly away (S/N 10⁴ in 90 days). Effect: the lens finds life far outside imaging reach, and with minds signatures (option D) it finds minds. Needs the truth to answer for an uncharted star (the far field holds them).
- **C. The radio lens at 0.6 ly.** Physics premise above; needs a corona-scattering check value before it is honest. Effect if the vacuum gain held: TV leakage heard to about 1,100 ly toward one chosen target per look, at a cost of about 0.6 ly each way.
- **D. Minds signatures through the lens** (night lights, industrial gases; seti-factors §3.2 lists both). Physics: the lens resolves a planet's dark side; NO₂ and CFC bands need new `sunholo/observe` rows. Effect: a lens look at a technological world would read minds, not only life.
- **E. Earth's own lens observatories.** Earth builds what the ship can do (canon's Earth link), sends their candidates on the light cone. A hand-wave only in timing; it adds no physics.

**The deep survey and the hole as the observatory (D-196; Mark, 2026-12-15: "if minds are found that often we tweak that anthropic luck constant. issue is currently its too hard to find minds and this is a realistic way to make it easier"; then "a black hole is the galaxy's observatory").** Options B and D above are built, as physics first, then measured; nothing is tuned to a rate.

- **Technosignatures through the lens (D).** `sunholo/observe` 0.5.0 `techno`: CF4 (half-life 50,000 years, so it outlives its makers), CFC-11 (only while they make it) and night lights at Earth's level, each with its reading time through a star's corona-limited lens or a dark lens. A lens look reads them with the world (`cf4`, `cfc11`, `night_lights` records), and they join the radio ledger: one reading is a candidate, a second at another time confirms (`evidence.technoStatus`). The truth makes a technological world pollute with chance 0.40 and light up with chance 0.50, the belief model's own likelihoods.
- **Holds sized by physics.** A look holds as long as its slowest affordable reading: at least 10 minutes (Design), at most 90 days. Through the Sun gases read in seconds and night lights need centuries, so a look is 10 minutes on the line; at the hole night lights at Earth's level read in about 12 hours at 100 ly and fit the 90 days out to about 1,400 ly.
- **The hole without the fall.** The lens's gain does not depend on where on the focal line the ship is, so it hovers 2.69 AU out (the top of the old 90-day fall): 8.2e-3 m/s², 709 m/s a day, 2.4e-6 kg a day at m_eff 1 kg (`sunholo/observe` 0.6.0, OB-210). An orbit there (57.45 km/s, 1.39 years a turn, OB-211) would sweep a great circle of focal lines for free, but changing its plane by 90° costs 81 km/s (2.7e-4 kg). Both cost under a gram a year, so the hover is modelled. The 180-day fall and its 0.043 kg flip are gone. Physics never asked for them: "hovering would cost tonnes" was wrong under the loop's own m_eff pricing.
- **`G` at a star** tours every chart world through that star's lens (nearest-neighbour order, each leg the conserve-mass profile), one card with the stops, what each adds, the totals and the radio line.
- **`G1`–`G3` at the hole: a blind sweep of the catalogue.** With no corona the dark lens finds a star's habitable zone in its image plane in 0.0094 s at 100 ly and 0.94 s at 1,000 ly (OB-213), so the ship need not know a world to look. It sweeps every FGK star the catalogue holds within a radius (`actions.catalogueStars`, today `canonDisc` × 0.20), hovering on each star's focal line and hopping between them at the preset's speed, priced at the photon drive's 2 atanh β per hop, not the 0.9 c cruise floor:

| Preset | Radius, hop speed | FGK stars | Tour (estimated) | Ship y | Earth y | Mass |
|---|---|---|---|---|---|---|
| `G1` | 300 ly, 0.01 c | 46,036 | 1,826 AU | 3.8 | 3.8 | 921 kg |
| `G2` | 1,000 ly, 0.005 c | 1,339,732 | 9,828 AU | 56.6 | 56.6 | 13.4 t |
| `G3` | 1,000 ly, 0.01 c | 1,339,732 | 9,828 AU | 41.0 | 41.0 | 26.8 t |

At 1,000 ly the 10-minute settle at each star is 25.5 of those years; hops at 0.003 c would cost 8 t but 77 ship years, more than the captain's 70, so no such preset is offered. The coordinator's estimate (300 ly: a few ship years, under 1 t; 1,000 ly: 20–60 ship years, 8–27 t) holds.

**Measured** (`make loop-survey MINDS_SEEDS=200`; canon's opening, the ship flies to the hole, each preset from the same state, crew life off so no card stops a sweep; a find is confirmed by a single look `<n>g` afterwards):

| 200 seeds | select | pure |
|---|---|---|
| `G1` 300 ly: universes with ≥ 1 find | 17 (20 worlds) | 7 (17) |
| `G2`/`G3` 1,000 ly: universes with ≥ 1 find | 130 | 18 |
| … with ≥ 5 finds | 30 | 9 |
| … worlds found: median per universe, total | 1, 420 | 0, 335 |
| … real (technological, or a remnant with CF4 ≥ 1 PAL, when the light left) | 420 of 420 | 335 of 335 |
| … remnant-only | 7 | 0 |
| … confirmed by a single look afterwards | 415 | 96 (the chart lists the nearest; the rest wait) |

By selection strength (select; finds within 1,000 ly): found3k ≥ 3 (1 in 36.2): ≥ 1 find in 130 of 200, median 1; ≥ 10 (1 in 44.0): 124 of 165, median 1; ≥ 30 (1 in 56.7): 110 of 134, median 2; ≥ 100 (1 in 86.9): 82 of 85, median 4. `G2` and `G3` find the same worlds: the speed buys time with mass and nothing else.

For comparison, from Sol `G` over the chart's worlds made 10 (select) and 11 (pure) technosignature candidates in 200 seeds, and the seeds with any minds stayed 26 and 8. The chart's worlds are within 59 ly and the minds are not there. The lensable ceiling (truth, select) is a median of 6 technological worlds within 1,000 ly, with ≥ 1 in 156 of 200 universes; the sweep finds 130 of those 156. The gap is the 0.40 polluter share and night lights, which the sweep does not read.

**Findings.**
1. **The hole is where minds are found.** Without retuning anything, the 1,000 ly sweep finds at least one world with makers in 65 % of selected universes (130 of 200). From Sol, beacons plus the chart's survey give 26 of 200 (13 %). It costs 41 to 57 of the captain's 70 ship years, and 13 to 27 t of the 50 t.
2. **No change to the luck constant is needed for "found at all".** The selection at 1 in 36.2 already gives a find in most universes. A stronger setting (found3k ≥ 100, 1 in 86.9) gives a median of 4 and a find in 82 of 85.
3. **Pure physics finds minds in 9 % of universes** (18 of 200). Where it does, there are many (335 in 18).
4. **The cost of the sweep is time.** The settle floor and the hops are most of it. A cheaper floor than 10 minutes would shorten the 1,000 ly sweep by up to 25 years. That floor is Design and is listed below.

**Departures (D-196), each with its pure option.**

1. **Who pollutes, who lights.** A technological world makes industrial gases with chance 0.40 and lights its night side with chance 0.50. These are the belief model's own likelihoods (observe belief, IndustrialGas and NightLights for a technological world, Design), so the ship's beliefs stay calibrated against the truth. *Pure:* 1, every technological world like Earth.
2. **Earth's levels.** CFC-11 at 1 PAL and night lights at Earth's present contrast (1 in 6e5, Loeb & Turner 2012) while technological. CF4 is made at Earth's 1950–2007 mean rate (35 ppt in 57 years, Lin et al. 2014) for the whole technological era. Earth's record is the only one we have. *Pure:* the same; the departure is holding one planet's 57-year rate for up to 10^8 years.
3. **Closed by D-200** (Mark, 2026-12-16: the pure option): `sunholo/observe` 0.7.0 adds the belief row `ShortLivedGas` (Technological 0.40, Remnant 0.002, Ecocide 0.01, Transcended 0.01, natural 0.001; OB-214), and `evidence.signalOf` reads CFC-11 through it. A world showing CF4 and CFC-11 now reads as makers there when the light left; CF4 alone, as possibly a remnant. The row is read independently of CF4's (a polluter shows both with 0.40, the product says 0.16): it understates the evidence for makers, never overstates it. Before D-200: **CFC-11 has no belief row.** The belief model has one IndustrialGas row (read from CF4). CFC-11 is recorded, shown and makes a candidate, but it adds nothing to the posterior, so a CF4-only world and a CF4-plus-CFC-11 world weigh alike (minds "now" about 2 % until a look hears radio). *Pure:* a row for a short-lived gas (technological only).
4. **Other stars' coronas.** A star's lens uses the Sun's corona model in the star's own units (observe lens.starCoronaSnrPerRootS: S/N scales as sqrt(M/R)/(T/5772)^2 at the same b/R). *Pure:* a measured corona for each star. None exists, so the pure option is no lens at other stars.
5. **The hold's floor and cap.** A hold lasts at least 10 minutes (Design: braking onto the line, pointing and settling; the readings themselves take seconds). No feature is read that would take more than 90 days (Design: the canon's "months"). *Pure:* a floor sized from the drive's settling, which is not modelled, and a hold as long as the slowest reading, however long (centuries for night lights through the Sun).
6. **The hold is sized for an Earth twin** at the world's distance, not for the world itself (D-68: the ship does not know the world's size before it looks). *Pure:* the same. It is noted because a larger world is read in less time than the hold.
7. **The hole's observing radius.** The ship hovers at 2.69 AU, the top of what was the 90-day fall. The gain does not depend on the radius beyond the minimum focal distance, so the radius is Design; this one is chosen because an Earth twin at 100 ly images to 2.7 m there, inside a 10 m telescope. Hovering costs 709 m/s a day, or 2.4e-6 kg a day, and it is charged. *Pure:* the same hover. Orbiting at 57 km/s (1.39 yr a turn) instead would cost nothing to hold but 2v sin(Δ/2) to change plane (81 km/s, 2.7e-4 kg, for 90°). Either is under a gram a year, so the departure is only which one is modelled. The fall is gone: physics never needed it.
8. **Station keeping at a star is not charged.** Holding the image costs under 0.1 m/s a day (the Sun's reflex from Jupiter, 12.5 m/s; observe survey.holdDvPerDayMs), or 2.4e-10 kg per kg a day for the photon drive. *Pure:* charge it (under a gram over every hold of a tour).
9. **Tour order by repeated nearest neighbour** (observe survey.tourOrder), a heuristic, labelled on the card. *Pure:* the shortest tour (Held–Karp over 12 stops).
10. **Closed by D-200** (Mark, 2026-12-16: "every short leg is priced at physics"): a lens look's trip out and back, a survey tour's legs and its way back fly at the speed that takes 30 days (Design), no slower than 0.01 c, and cost m_eff · 2 atanh β each (`actions.shortLeg`); a leg that would need more than the profile's 0.9 c keeps the profile. The Sun's focal line (604 AU) is 0.116 c, 0.23 kg each way and 30 days, where the floor charged 2.96 kg and a few days. New games' run headers say `"survey_rules":1`; a header without it was recorded before D-200 and replays at the floor (`Setup.surveyRules` 0). Before D-200: **Hops at the hole are priced at physics, not at `cruiseMinBeta`.** A star-to-star leg elsewhere flies the conserve-mass profile, which never cruises below 0.9 c (2.96 kg a leg, whatever its length). The sweep's hops are 0.04 AU (G1) and 0.007 AU (G2, G3) at the preset's speed, costing m_eff · 2 atanh β (0.020 kg at 0.01 c). *Pure:* the same everywhere. The single-look legs at a star should also price at the speed the player picks; that is not changed here (closed by D-201, below).

    **Short legs: the captain's speed (D-201, Mark, 2026-12-16).** The 30-day rule was a design placeholder, not physics, so the speed is the captain's, on the card, as the hole's sweep offers G1–G3. Every lens look and a star's deep survey are offered at three speeds, each a rule for a leg (fly it in so many days, no slower than a floor) and each priced at physics, m_eff · 2 atanh β a leg, L / βc on Earth's clock and that over γ on the ship's (`actions.hopSpeeds`, `shortLegAt`):

    | Speed | Keys | A leg in | No slower than | Sun look (604 AU each way) | Sun tour (12 worlds, seed 7) | Hole look (2.69 AU) |
    |---|---|---|---|---|---|---|
    | fast | `<n>gf`, `Gf` | 10 days | 0.03 c | 0.349 c: 18.8 ship d, 20.0 Earth d, 1.46 kg | 89 ship d, 95 Earth d, 6.33 kg | 0.03 c: 1.1 d, 0.12 kg |
    | **Design** (default) | `<n>g`, `G` | 30 days | 0.01 c | 0.116 c: 59.6 ship d, 60.0 Earth d, 0.47 kg | 282 ship d, 283 Earth d, 2.02 kg | 0.01 c: 3.1 d, 0.040 kg |
    | slow | `<n>gs`, `Gs` | a year | 0.001 c | 0.0095 c: 2.00 y on both clocks, 0.038 kg | 9.37 y on both clocks, 0.17 kg | 0.001 c: 31 d, 0.004 kg |

    Mass and ship time trade almost one for one at these speeds (2 atanh β ≈ 2β); Earth's clock runs about 7 % past the ship's at the fast speed and with it at the slow one. The card (D-21) lists the three with both clocks and the mass before the key, the open one marked; `1` `2` `3` switch while it is open, `y` takes the one shown. The pick is the recorded key (D-7). New games' run headers say `"hop_speeds":true` (`Setup.hopSpeeds`, its own field so it moves apart from `survey_rules`); a header without it was recorded before D-201, is offered Design alone under the same key at the same price, and replays byte for byte. A leg the speed would fly faster than 0.9 c keeps the conserve-mass profile, as before (the fast tour's longest chords).
11. **The sweep's tour length is estimated, not flown.** 0.8905 √(n · 4πr²) plus out and back: Beardwood–Halton–Hammersley 0.7124 for points on a sphere (Percus & Martin 1996), × 1.25 for nearest neighbour (Johnson & McGeoch 1997). *Pure:* order a million stars, which is not affordable inside a step.
12. **Legs priced as flights.** Each leg between reading points at a star is a straight flight along the chord (since D-200 at the 30-day speed, item 10; before it the conserve-mass profile of burnProfilesForTarget); the Sun's gravity over the leg is ignored. *Pure:* the flight in the lens's potential (at 604 AU the Sun's escape speed is 1.7 km/s, against legs of hundreds of km/s).
13. **Closed by D-200** (Mark, 2026-12-16: "sweeps record absences so the galaxy estimate learns from nulls"): each sweep's record (`GameState.sweeps`, `SweepDone`) keeps the stars it checked and the worlds it kept, and `knowledge.learnAll` weighs them: per universe, the stars that showed no gas each with 1 − η · (the IndustrialGas row · the universe's state shares), η = 0.2 habitable worlds per FGK star, and each find with its own records. A sweep picks its stars without regard to what lives there, so finds and absences together are a fair sample; its finds are not also learned one by one. The View still carries only the ship's records (D-68). Measured below (item 19); from D-201 the row is faded per universe (item 19). Before D-200: **The sweep keeps detections only.** A star whose light shows no industrial gas is not recorded. The ship's knowledge gains no "looked, nothing there" for a million stars, so the belief cannot learn from absences. *Pure:* a null record per star, and the galaxy estimate (`View.galaxy`) updated on a million nulls. That needs a compact form of the ledger.
14. **Superseded in part by D-209** (Mark, 2026-12-17: "yes it shoudl be a general scan, but obviously minds are primary goal"): the sweep reads every sign its settle reads, oxygen or oxygen with methane, a red edge, CF4 and CFC-11 (`truth.lensSweepWith`, general). Every world showing makers' gases is a find with all its records; the living worlds within 100 ly of the hole (Design, `truth.sweepLifeChartLy`) are finds too, and every living world read is counted by the signs it showed (`SweepDone.signs`). Measured (seed 7, select, measured catalogue): G1 reads 13,423 living worlds within 300 ly, 537 within 100 ly; a chart of 13,000 beliefs would make every step and screen slow, so the rest are counted, not charted (*Pure:* every one a find; needs a compact belief store). The estimate learns from all of them: a makers' find by its records, a counted living world by η · (its signs' rows, the rest absent, no gas), a null (a star that showed none) by 1 − η (1 − Π(1 − row)), the belief model's rows read as independent, as it reads them (`knowledge` signsOf, signsRow). Only the measured catalogue's stars are nulls for life: beyond its edge the disc model draws only makers (item 20), so a star there that shows nothing is a null for makers' gases alone, as before (`SweepDone.lifeChecked`). Over the measured catalogue every star whose worlds can ever hold life is populated (`lab_source.lifePossible`). The finds lists rank minds first (the interest order). New games' headers say `"sweep_cards":true`; a header without it replays with the gases-only sweep. What stands: **night lights and radio are not read.** Night lights at 1,000 ly take about 50 days through the hole, so they would cost 1.3 million × 50 days. Radio is also not read. Both are left to a single look at a candidate. *Pure:* the same choice; it is the player's (a single look reads them).
15. **Star-light masking (Turyshev et al. 2018, "Image recovery with the solar gravitational lens").** Through a dark lens the planet's light is not the only light in the image plane: its host star, focused 64 km from the planet's image at 100 ly and 6.4 km at 1,000 ly (1 AU × 2.69 AU / d), sits beside the telescope. Its PSF wings (∝ 1/ρ) add photon noise to every pixel. The sweep and the single look at the hole count only the planet's own photons (shot noise). *Pure:* model the host star's leakage into the telescope at the planet's offset (the same PSF envelope as observe survey.offImageDwellS uses, with the star 10^9–10^10 times brighter). Expected effect: longer readings at small offsets, which is mostly the far stars. Not built: no check value yet.
16. **A card mid-tour or mid-sweep.** **For sweeps, closed by D-209** (Mark, 2026-12-17: "crew cards I guess we shoudl go back to the list, but have a way to abort - and those crew card events will let you take that option"): a crew card pauses the sweep at the share of the sky flown (its mass charged pro rata), and answering the card resumes it at once for the share left at the cost left; the card carries one more option, "Stop the sweep here", which ends it there (its share kept, the card still waiting), after which `G` continues it ("Continue the sweep (98% left, 55.6 y)"). Progress and the share swept are always shown (kind `sweep` events with their result line, marks "sweep 12% · 49.8 y to go"). The length and cost are not rebalanced (D-209 item 3). For **tours** at a star it stands: the tour stops at the card, and the stops read so far are kept; the way back is charged in full without a rest. *Pure:* run the way back as a rest after the card is answered, and resume the tour likewise (not built: a tour's pause would have to carry its remaining stops and the way back through the card; listed for Mark). **D-213** (Mark, 2026-12-17): tours stay as they are for now.
17. **No radio at the Sun or other stars** (the corona moves the hydrogen line's focus to 0.60 ly; at other stars there is no corona model). The hole focuses radio as before.
19. **Closed by D-201** (Mark, 2026-12-16: the pure option): `sunholo/observe` 0.8.0 fades an ended world's long-lived gas with the time since its end (`belief.GasFade`, OB-215..OB-217). CF4 is read at ≥ 1 PAL, so after L years of industry it shows for V(L) = `techno.cf4LastsYr(L, 1)` = t½ log₂((C(L) − C₀)/(C_E − C₀)) years (40,498 for a century, 206,145 for a millennium, 515,276 at the steady state) and then not at all; the row's numbers stand at t = 0 and fall to the misread rate (0.001) after V. A belief does not know t, so each of the ship's universes reads the row marginalised under its own prior on it (`belief.gasFadeOf`, worlds' epoch model: t uniform on [0, W/2 − L], a collapse's traces log-uniform on [10³, 10⁷] years, after which it is Complex again with its gas perhaps still there). In the literature's universes a remnant keeps its gas 2.6–20.4 % of the time and an ecocide at most 0.022 %, so the ecocide entry falls from 0.30 to under 0.0011. `knowledge.learnAllWith` reads a sweep's absences and finds, and a census world's CF4 records, under each universe's fade (truth-free: only the universes' parameters and shares, D-68). New games' headers say `"survey_rules":2`; a run recorded with 1 replays with the constant row (`loop-test sweepNulls`, `gasFade`). Measured (`make loop-sweep-learn`, seeds 1–8, select; before → after): at the hole the estimate is 900–1,351; after G1 (no finds in 46,036 stars) 45–92 → 201–289; after G2, 9 finds 236 → 1,560 and 5 finds 133 → 555 (the hidden universes hold 1,493 and 1,473), 1 find 10–19 → 31 (hidden 28–64), none 2.4 and 5.8 → 15 and 17 (hidden 26 and 200). In pure universes with no minds G2 now leaves 0.3–14 (was 0.04–5; the prior there 1.4–760). Left as they were: the t = 0 entries are the row's design values (Remnant 0.15, Ecocide 0.30, Transcended 0.05), where the truth makes every ended polluter (0.40) show its CF4 until V; a technological polluter's first ~57 years, before CF4 reaches 1 PAL, still count as 0.40; and a single world's displayed belief (`believe`, the predictive prior) still reads the constant row. Before D-201: **The gas row's remnants and ecocides are constants** (found measuring D-200's absences). A sweep's absences are weighed with the IndustrialGas row, which gives a remnant 0.15 and an ecocide 0.30 whenever it ended; the truth shows CF4 only for the 50,000 or so years after the makers stop. A million absences multiply that difference, so universes with many dead civilisations are ruled out too hard and the estimate reads low. Over 8 selected universes (`make loop-sweep-learn`) the minds expected within 3,000 ly, from about 1,300 at the hole, falls after G1 (no finds in 46,036 stars) to 45–92, and after G2 to 236 and 133 (9 and 5 finds; the hidden universes hold about 1,490 each), 10–19 (1 find; hidden 28–64) and 2–6 (none; hidden 26 and 200). With the remnant and ecocide entries set to 0 the 9-find universe reads 961. In pure universes with no minds the estimate falls from 1–760 to 0.04–5. *Pure:* a remnant row that falls with the time since the end, at CF4's lifetime, in `sunholo/observe`. Not built: it needs the worlds package's time-since-end in the belief.
18. **The catalogue is the disc model.** Targets are canonDisc starsWithin(r) × the FGK share 0.20 (the worlds baseline), not a real catalogue. *Pure:* the REACH catalogue (loop/real-chart) and Gaia DR4 (data/gaia-dr4) through `actions.catalogueStars`.
20. **Life beyond the catalogue** (D-209). The far field beyond the measured catalogue (326 ly of Sol) draws only technological lineages, so a sweep wider than the catalogue keeps living worlds only within it; beyond it, only makers. *Pure:* draw the far field's living worlds too (the cells source, `lab_source` SourceReach3000Cells); not affordable inside a step today. **Kept as a noted departure by D-213** (Mark, 2026-12-17).
21. **The captain's years** (D-209; rulings D-213, Mark, 2026-12-17). The captain's ageing raises crew cards (`life.captainCard`; CONTRACT "The captain's years"). D-213 rules: (1) the captain's death ends the run as canon says (the spire resets); the ending names the successor the captain chose, and no successor plays on; (2) ageing leaves ship years and canon's 100-year end age alone; (3) the Design numbers stand as confirmed: milestone cards at 50, 70 and 90; the successor card from 60, asked again every 20 years while no one is named; health cards from 75, every 8 years; 400 kg of free mass for the captain's care; living worlds within 100 ly of the hole on the chart (every living world read still counts toward the estimate, item 14); (4) "Train a ship-born apprentice" sours only the founders the choice passes over, navigation's and engineering's (bind target `founders:<department>`), not every department; the ship-born are lifted.

#### 1.7 The rogue black hole and the canon opening (D-192; Mark, 2026-12-14: "lets add the black hole")

Canon read at `stapledons-design` `37f233d`: `vision/premise-and-loop.md` §1 (the rogue hole, 10 M☉, the tidal kick table, OGLE-2011-BLG-0462 at 45 km/s, distance = speed × N, the Penrose throw, "Welcome back. We lost contact four years ago…") and §2 (difficulty); `features/future/earth-fate-home.md` R1 (N per difficulty) and §2 (the outcome rules); `physics/higgs-bubble.md` §9 (tides, HB-75); `features/next/signals-and-instruments.md` §4.4 (gain ≈ 4π² r_s/λ, a dark lens has no corona). The physics is in `sunholo/observe` 0.4.1 (`lens.darkLensFocusImpactRs`, `darkLensGainAt`, `freeFallProperTimeS`, `freeFallStartRs`, `freeFallBetaAt`; the new `encounter.earthKickFraction`) and `sunholo/relativity` 0.14.1 (`schwarzschild.tidalSafeRadius`), with check values in their tests; the loop only places it (`sim/loop/hole.ail`, `lens.darkLens`).

**The opening.** `make play` now starts as canon does. The ship tumbles out of the ergosphere of a spinning 10 M☉ black hole (spin 0.9, the main game's `solar_departure.ergosphereRogueMassMsun`/`ergosphereRogueSpin`), is thrown towards Earth by the hole's own spin (the main game's `escapeReturnTiming` and direction), arrives at Sol to canon's greeting, and tells Earth. Earth's greeting follows the throw: "We lost contact four years ago" at 24,000 (3.6 years, rounded to whole years), "two years" at 16,000 and 10,000. Earth's clock is N, the Earth year the hole passes the Sun, chosen at setup. Since D-195 the default is the longest canon clock, because the luck is the same at every clock (measured below):

| `DIFFICULTY` (setup id) | N (Earth years) | The hole at emergence | Throw: Earth years / ship time |
|---|---|---|---|
| `standard` (`canon-standard`, the default) | 24,000 | 3.60 ly | 3.6 y / 4 hours |
| `hard` (`canon-hard`) | 16,000 | 2.40 ly | 2.4 y / 4 hours |
| `harshest` (`canon-harshest`) | 10,000 | 1.50 ly | 1.5 y / 4 hours |

The first labels (2026-12-14, earth-fate-home R1 as it then read: Gentle 24,000, Standard 16,000, Hard 10,000) remain as setup ids `hole-gentle`, `hole-standard` and `hole-hard`, so runs recorded under them replay from their header with the clock and the words they were played with (`loop-test holeReplays`).

The distance is 45 km/s × N (premise §1). `SETUP=sol` plays the start before §1.7 (Sol, 100,000 years). Every run recorded before it names setup `standard`, which is still the Sol start, so old runs replay unchanged; a replay takes its setup from the run header (`loop_play` no longer applies the command line's). Universe selection, the ship's prior and the chart's worlds are as from Sol: the throw lands the ship at Sol before its first look. The far field is drawn with Earth's clock N (`makeCoreSource` reads `earthClockYears`), so a canon run's hidden universe differs from the Sol start's at the same seed.

**What the ship knows (D-68).** The hole's mass, spin, speed and track from the ship's records of the emergence and the lensed sky astern; Earth's astrometric confirmation once the news has reached Earth and a year of astrometry has had time to come back (`View.hole.seenBy`). The pass distance q and the fate draw are hidden in the truth (`loop-test holeHidesPass`); the Archive's replies may not name them (`truth.secretPhrases`).

**The hole as a destination.** Destination 1 on the chart (◉), priced by `burnProfilesForTarget` to where the hole will be after a standard-cruise leg; no world, so no prediction or offer. The ship rests with the hole as it moves.

**The hole as a lens.** The strongest lens in reach and a dark one: no surface to clear, no corona. The ship falls freely down the focal line opposite the target, which keeps it on the axis at no cost, and is stopped only by the tides:

| | Value | Source |
|---|---|---|
| Tide limit (0.1 g across the ship's 100 m) | 2,190 r_s = 64,700 km | `tidalSafeRadius(10, 100 m, 0.1 g)`; HB-75 (Gaia BH1: 2,248 r_s) |
| Top of a 90-day (proper time) fall to it | 1.36 × 10⁷ r_s = 2.69 AU | `freeFallStartRs` (exact radial geodesic, cycloid) |
| Speed at the bottom; the flip there | 0.0214 c; m_eff × 2 atanh β = 0.043 kg | `freeFallBetaAt`; `medium.photonDriveEnergy` (m_eff 1 kg) |
| Gain at 1 µm, top of the fall | 1.17 × 10¹² (10 × the Sun's), 1.1 % more at the bottom | `darkLensGainAt` (exact deflection, stationary phase); weak field 4π² r_s/λ |
| Radio gain at 21 cm | 5.5 × 10⁶ | the same; no plasma to defocus it |
| Time on the line | 90 days down, 90 days back up: 180 days | |

The card shows all of it before the key (D-21). A look from the hole costs about 180 days and 6 kg (the trip to the top of the fall both ways, priced as a leg, is most of the mass). An Earth twin at 6 ly reads S/N 3.3 × 10¹¹; the dish on the line hears the world 5.5 million times louder (`evidence.lensRadio`: the receiver's area times the gain; its records join the radio ledger). The Sun's lens look is unchanged (about 97 days and 6 kg, priced honestly).

**At N.** Earth's fate follows canon's rules (earth-fate-home §2) from the hidden q, revealed in the chronicle of any canon run (the run ends at N; a run that ends earlier says how long after it the pass came):

- *Saved* needs a salvation path. The loop has none, so it never occurs.
- *Captured* via the Sargasso path is not modelled; capture happens only in a chaotic pass (below).
- q ≤ 3 AU: chaotic. Earth is ejected or captured into orbit around the hole, from a hidden even draw.
- Otherwise the kick decides. Earth's velocity change over its orbital speed is `encounter.earthKickFraction` (impulse approximation, 2GM/(qV)). At 10 % or more Earth is ejected (no longer habitable, premise §1); below it the orbit turns eccentric and Earth is scorched, still bound.
- q is log-uniform from 1 to 30 AU. At 45 km/s the 10 % kick falls at 11.5 AU, so about 32 % of seeds are chaotic, 40 % ejected outright and 28 % scorched (`loop-test fateRules`).

**Measured: how far each N stretches the luck (D-195; `make loop-minds MINDS_SEEDS=16 MINDS_UNIVERSES='"select"' MINDS_SETUPS='"sol","hole-gentle","hole-standard","hole-hard"'`, the first labels; `canon-standard`, `canon-hard`, `canon-harshest` now, about 2 minutes each).** Mark (2026-12-15): "it depends on how much we need to stretch the anthropic luck constant. I favour epicness if it makes sense but 24k years is still epic."

| Earth's clock | Acceptance (1 in N universes) | Draw per seed 1..16 | Ship's prior: minds per living world; no minds within 3,000 ly | Minds worlds within the clock (16 seeds) | Reachable alive | Run (16 seeds) |
|---|---|---|---|---|---|---|
| 100,000 (Sol start) | 0.0276: 1 in 36.2 | 1, 15, 96, 17, 37, 6, 4, 23, 8, 2, 50, 125, 2, 128, 8, 6 | 1.6e-5 to 6.6e-5; 32 to 55 % | 4,622 | 4,090 | 111 s |
| 24,000 (now standard) | the same | the same | the same | 4,235 | 4,110 | 118 s |
| 16,000 (now hard) | the same | the same | the same | 4,190 | 4,103 | 122 s |
| 10,000 (now harshest) | the same | the same | the same | 4,152 | 4,095 | 125 s |

- **No N stretches the luck.** The selection setting (`universe.stapledon3000LyAgedSetting`: 3 to 800 living detectable civilisations within 3,000 ly, at least 10 remnants, at least 0.25 late arrivals over a 3,000-year gap) has no Earth-clock term, so the acceptance (pinned 0.0276 since star ages, D-193; 0.0374 before) and every seed's universe are the same at every N. So are the ship's prior and its chances.
- **The far field changes little.** It is drawn with `earthClockYr` = N (`lab_source.farOnsetHi`): fewer lineages arise during a shorter clock, so minds worlds technological at some time within the clock fall 8 % from 100,000 to 24,000 and 2 % more to 10,000. Those the captain can reach alive barely move (4,090 to 4,110): the captain's 70 years bind, not the clock, since every world in the 3,000-ly sector is there and back within 6,000 Earth years.
- **Why the premise wanted 100,000.** A clock buys range, and range lowers the luck (`seti-factors.md` §5.8: at the median values 3 living contacts need a tilt of 10^0.56 at 3,000 ly and about none at 5,000 ly). The loop's sector stops at 3,000 ly, and its honest selection already costs only 1 in 36 there, so N between 10,000 and 24,000 costs no extra luck. A wider sector is what a 100,000-year clock would buy; the loop does not model it.
- **The default is 24,000 (D-195).** The numbers give no clock an edge in luck, so the more epic clock costs nothing: Mark, "I favour epicness if it makes sense but 24k years is still epic" (coordinator, 2026-12-15: "With identical luck it makes sense"). The levels were renamed so the default reads as Standard: Standard 24,000, Hard 16,000, Harshest 10,000. Its 3.6-ly hole fits canon's "we lost contact four years ago".
- **Open: a sector wider than 3,000 ly.** The only way a longer clock would lower the luck is a wider sector, which the loop does not model (the far field and the selection stop at 3,000 ly). Not built; for Mark.

**Departures from canon, each with its pure option:**

1. *N.* Premise §2 (2026-11-12) sets Standard at 100,000 years with a slow hole (12 km/s, 4 ly); D-192, D-195 and earth-fate-home R1 set 10,000 to 24,000, and D-195 makes 24,000 the default (design PR sunholo-data/stapledons-design#70 brings the premise into line and renames the levels). Pure option: N = 100,000 at 12 km/s.
2. *The hole's speed.* The measured 45 km/s (OGLE-2011-BLG-0462), so the distance follows from N. Pure option: fix the distance (canon's "a few ly", e.g. 4 ly) and derive the speed.
3. *The pass distance law.* Log-uniform 1 to 30 AU (Design). Canon gives the kick table, not a distribution.
4. *Capture only when chaotic, and ejection for a large non-chaotic kick.* Canon says "ejected or captured" above 10 %. Pure option: a three-body integration per seed.
5. *The impulse approximation* fails when the pass lasts as long as Earth's year (10 AU at 45 km/s already takes about a year). The table's values are estimates. Pure option: integrate the encounter.
6. *The throw.* The main game's timing and direction. Canon says only that the ship is flung towards Earth.
7. *The dark lens.* (Superseded by D-196, §1.6: the ship now hovers 2.69 AU out and does not fall; the tide limit still sets where it could go.) The ship's 100 m span and the 0.1 g tide limit (HB-75) set the bottom of the fall. Coordinate time on the line is taken equal to proper time. The difference is about a second each way (π √R r_s/c for a fall from R, R in r_s), so it is left out. Pure option: add it.
8. *Fate at N.* D-192 drafts Earth's fate and salvation paths "in the L3 sketch for approval". This section builds only canon's physical outcomes, with no salvation path, until Mark rules.

#### 1.8 Biospheres: what life is like on each living world (D-194)

Mark (attended 2026-12-14): *"we could do some kind of seeded random seeding of what life evolves like in each place, given what exobiology we know and can speculate upon?"* Canon: `living-worlds.md` §2–4 (approved 2026-10-27: pigment under the host star, Kiang et al. 2007; species that present without faces; each civilisation's communication system from its seed and species traits), `art/worlds-civilizations-blender-brief.md` §2 (real constraints, faces may not exist, expression by posture, colour, pattern or an interpreter device).

**Where it lives.** The physics and the draw are the new package `sunholo/biosphere` 0.1.1 (PR sunholo-data/ailang-packages#234): pure, no RNG, 23 tests, strict VM = interpreter. The kernel keys 18 uniforms by the run's seed and the world's id (`sim/loop/biosphere.ail`, domain `bio`), so a world in a run is always the same biosphere. Only `truth.ail` calls it, handing it the life stage it reads from the history (`truth.biosphereAt`). The host's age is the star's hidden true age (D-193, `lab_source.trueAgeYr`), the same age that gated the world's life, so a young star's world is less often locked; the stage comes from the history.

**What the ship sees (D-68).** Built: arrival gives everything, `HindsightView.biosphere` (CONTRACT.md), and nothing of it is in any View before (`loop-test biosphereHidden`). Not built yet (next): a remote spectrum's red edge gives the pigment's edge and so its colour, the oxygen and methane records already give the gases; a lens look gives a coarse map (ocean fraction, the lit band of a locked world).

**The trait schema.** K: Known (physics, or Earth's record). S: Speculation (a design value; where it follows a paper, the paper is named). Every literature value was opened and checked on 2026-12-14 (verification log V17–V27).

| Trait | Values | Label | Rule and source |
|---|---|---|---|
| insolation, climate | cold, temperate, hot | K, S | L = R²(T/5772)⁴ over a²; climate by where the world sits in Kopparapu et al. 2014's conservative zone (design thresholds 0.2 and 0.95) |
| gravity | g | K | M/R² (mass from `worlds.planet_model.massForRadius`, keyed) |
| air | pressure, density | S, K | pressure log-uniform over a decade about Earth's, +0.5 dex per dex of mass (design); density by the ideal gas at Earth's molecular mass |
| water | ocean, dune, Earth-like; ocean fraction | S | class shares by stellar mass from Tian & Ida 2015 (0.3 suns: 31 / 23 / 1 of 55; 0.5: 60 / 220 / 12 of 292; 1.0: 91 / 45 / 271 of 407); fraction within a class is design |
| tidal lock, day | locked, day length | S | Barnes 2017 constant-phase-lag despin, rate 3Gk₂M*²R³/(2M r_g² Q a⁶), k₂ 0.3, Earth's r_g² 0.3307; initial spin 10 h to 40 d (his "approximately equally likely"), Q 12 (modern Earth) to 100 (Kasting et al. 1993); the constant-time-lag model's ~50× slower lock at even odds (his §3). Check: an Earth from a 3-day spin at Q 12 locks in 6.6 Gyr (Barnes: about 4.5 Gyr from his full runs) |
| biome | terminator, substellar sea, day side, under ice, oases, poles, global | S | the eyeball state (open water under the star of a frozen locked world, Pierrehumbert 2011, via Shields 2019); the rest design |
| chemistry, chirality | carbon-water (ammonia-water under ice); Earth-handed or mirror | K, S | carbon and water is the only biochemistry known; either hand equally likely (design) |
| energy | oxygenic; into the near-infrared; anoxygenic near-infrared; chemosynthetic | S | Kiang et al. 2007 (M stars: harvest 0.4–1.1 µm, multi-photosystem schemes); at or below 0.2 suns the visible may not feed an Earth-like biosphere (Lingam & Loeb 2019); dark under-ice worlds run on chemistry, as Earth's vents do (Corliss et al. 1979) |
| peak photon flux | nm | K | Kiang et al. 2007 Table 2a, middle of each range: F2V 450.9, G2V 677.0, K2V 667.2, M1V 753.9, M5V 1043.2 (Teffs: Pecaut & Mamajek 2013 for F2V, G2V, K2V; Kiang's 3650 K and 3100 K) |
| pigment, red edge, colour | nm; amber, blue-tinted, green, olive, red-purple, dark red, near-black, dark purple, pale | S | Kiang's rule: absorbance at the peak photon flux; F stars may look amber or blue-tinted (a screening pigment), K stars like Earth, M-dwarf plants "might even look black" (Kiang 2008, Scientific American); red edge 45 nm past the peak (design) |
| visible light | × Earth's | K | Kiang Table 2a PAR 400–700 nm: M5V 0.14, M1V 0.55, K2V 1.05, F2V 1.49 |
| size | largest land mass limit | K | square-cube: 83 t (Argentinosaurus, Sellers et al. 2013) × g⁻³ |
| flight | none, gliders, small, fliers, giants | S | induced power ∝ (Mg)^1.5/√(ρS), S ∝ M^⅔, available power ∝ M: the largest flier ∝ ρ³/g⁹ from 250 kg (Witton & Habib 2010) |
| body plan, largest | bilateral, radial, modular colonial | S | design weights 0.6 / 0.25 / 0.15 (most animals on Earth are bilateral); largest within three orders of the limit |
| vision | violet-blue, visible, deep red, infrared, none | S | at the human eye's ratio to its star's Wien peak (555.17 nm, the candela's 540 THz, over the Sun's 502 nm); none under ice |
| minds | sociality; signal mode (sound, light, electric, scent, touch); rhythm; face; expression; script (linear, radial, branching, time-sequence); carrier (radio, optical, occulter) | S | design weights conditioned on realm and air (no light under ice, little sound in thin air); script fitted to the body (`living-worlds.md` §4: radial bodies write radially, rhythm-thinkers in time); faces only on some two-sided bodies (canon brief); carriers from §4 |

**The arrival report** (built). The Hindsight panel shows the life below what was found, in lines of at most 48 columns (`loop-test biosphereArrival`, 48 to 160 columns). Seed 126, the first push leg:

```
Thickets in scattered oases; leaves green,
drinking the orange star's red light.
Branching colonial walkers up to 822 kg under
0.94 g; fliers in the air.
Eyes see much as ours do.
```

**Variety** (`make loop-biospheres`, seeds 1–16 and 200, every world about Sol and in the far field alive at Earth year 0, star ages on): 5,484 living worlds, 961 distinct content keys (1,511 counting chirality, water class and climate); per seed from 40 of 40 (seed 3) to 972 living with 435 kinds (seed 1). Per bucket: star M 3,218, G 2,217, K 49; stage minds 4,962, complex 455, microbial 36, minds ended 25, ecocide 6; energy oxygenic 3,855, into the near-infrared 1,603, chemosynthetic 23, anoxygenic 3; colour near-black 2,274, green 1,389, dark purple 936, olive 438, red-purple 417, pale 23, dark red 7; realm ocean 2,269, land 1,621, land and sea 1,571, under ice 23; biome terminator 2,543, global 1,716, day side 1,019, oases 178, under ice 23, substellar sea 5; body bilateral 3,258, radial 1,322, modular 868, cells 36; flight gliders 2,260, fliers 1,568, giants 1,507, small 95, none 54; signal mode sound 1,828, light 1,584, touch 762, scent 413, electric 400; script linear 2,341, radial 1,192, branching 791, time-sequence 663. The far field's hosts are two templates (a Sun and a 3,200 K dwarf), so the star buckets are coarse there; the 32 embedded stars give the K stars. No embedded F star has a living world in these seeds; `make loop-biospheres` prints an F5 illustration ("Forests over land and sea; leaves amber, drinking the white star's violet light.").

**For the other branches (sketches; the content key is stable from schema `biosphere-0.1.1`).**

- *Pictures (D-193, built).* `picture.pictureOf` fills the key's trait slot from `HindsightView.biosphere` (its `schema` and the orbit-visible buckets energy, colour, realm, biome; `traits=none` without one); seed 126's Tau Ceti picture key (prompt `world-picture/3`) is now `8ee8d5d9…`. Beyond the key, join `BiosphereView.key` (ten closed buckets: star, stage, energy, colour, realm, biome, body, flight, signal mode, script) to the picture's content key, so one picture serves every world with that key. Prompt fields: the host's colour (star class), the surface colour and what drinks the light (colour, energy, pigment nm), land and sea and where life lives (realm, biome, ocean fraction, locked), gravity and air (stockier bodies at high g, giant fliers in thick air), the body plan and the largest size, eyes or none, and for minds how they show state (face or posture, colour, pattern, interpreter) and their script.
- *Study (`loop/study`, D-190).* What studying teaches can key on the traits: a near-infrared or near-black photosynthesis teaches a better photosynthetic pigment for the garden under the ship's lamps (`inner-shapes-outer.md`'s light-to-food blueprint, RES-8); chemosynthesis teaches water and nutrient recycling; mirror-handed chemistry teaches that its life cannot feed or infect the crew (the canon's biochemical incompatibility); a giant-flier biosphere in thick air teaches aerodynamics (Archive lore); minds teach their signal mode and script, which shortens decoding later.
- *Contact and the web (L3, D-191).* The minds' fields are the communication system `living-worlds.md` §4 asks for: carrier (radio, optical pulses, a starlight occulter) for the Listen pane, script (linear, radial, branching, time-sequence) for the glyph grammar, signal mode and rhythm for sonification and for how fast replies come (a slow, cyclic species answers late), sociality for whether one voice or a chorus replies, face and expression for the portrait. Exchange can price what each side can use: a mirror-handed species gains nothing edible from us, a chemosynthetic one values chemistry over light.

**Departures and open questions (OQ11).** (1) The age uses the source's own host mass (the catalogue row's, or the far field's template), so it is the age that gated the world's life; the biosphere's physics uses the dwarf table's mass for the star's temperature, which can differ slightly from the row's. (2) A world's mass is drawn from its radius, not measured. (3) The design weights (body plans, signal modes, scripts, colours) are placeholders to tune against Mark's play, not literature. (4) The eye rule (the human eye's ratio to the Wien peak) is design; Earth's eyes are one data point. (5) Locking: Barnes's two tide models disagree by about 50× for Sun-like stars; the draw gives each even odds, so about half of Earth twins are locked.
#### 1.9 Studying a living world (D-190; Mark, 2026-12-14: "yes study the biosphere")

The arrival report said a living biosphere "can steadily improve garden and water recovery aboard", and nothing acted on it. Now `z` (a year) and `Z` (ten years; z for zoology, since `g` is the lens look's) keep the ship in orbit of a world whose arrival confirmed life to study it (`sim/loop/study.ail`; CONTRACT.md "Studying a living world"). Canon read at `stapledons-design` main: `physics/higgs-bubble.md` §2 property 1 (D-11), `features/next/bubble-resources.md` "Proto-Tech via Information" and §4b's Household rows (brine membranes, electro-food), RES-8.

- **Only light crosses.** The ship images the world and reads its spectra, seasons and gases; no sample comes aboard. What it learns is a blueprint, and canon's rule applies: blueprints cross, building them costs the ship's own mass. Water is never made: better recovery gives back water already in the brine pool (D-188).
- **Where.** Only where the arrival confirmed life: the kind is the hindsight's actual state, which the View already shows (D-68). `microbial`; `complex` (also pre-technological, technological and transcended worlds: their biospheres are complex, and contact is L3); `remnant` (`sunholo/worlds` lets a remnant fade back to complex life). Sterile and ecocide worlds teach nothing, and the keys are refused with that reason. Before the survey, in flight and at Sol, likewise.
- **Shape (diminishing returns).** Learning from orbit is treated as discovering a finite set of things light can show, each at a steady rate, so the share learned after Y years of a kind is 1 − exp(−Y/τ). Years pool by kind across worlds. The whole lesson closes a share of each gap (the water still in the brine pool, the garden short of full) and takes a whole-lesson mass, both built in proportion to what is learned.
- **Design values (no measurement exists; for Mark).** Microbial τ 2 y, water 0.5 (brine membranes), garden 0.15 (electro-food), 400 kg. Complex τ 6 y, water 0.2, garden 0.5 (light to food), 600 kg. Remnant τ 4 y, water 0.35, garden 0.4 (their water works and crops), 500 kg. None is tuned to a target.
- **The trade.** It is a rest: both clocks run, the crew's year steps and cards come (a card stops it, and it keeps what it learned in the time studied), births take mass, news and Earth's answer arrive, and the dish and the telescope integrate the span, as for waits. Every rest basks (§1.4), so a study does too: the ship rests at the world's star, at the rest's distance from it, and keeps the same drive energy as a wait of the span; the card shows the gain as the wait cards do and the free mass falls by the build less that gain (`studyBasks`).
- **The card (D-21).** Before the key: the span on both clocks, the free mass the build takes (the cost's mass), the share learned before and after, water and garden before and after with the canon item, then a wait's lines. At Tau Ceti's HZ world on seed 126 (star 1; complex life): `z` 0 → 15 % learned, water 85.0 → 85.5 %, garden 77.0 → 78.8 %, 92 kg; `Z` 0 → 81 %, water 85.0 → 87.4 %, garden 77.0 → 86.3 %, 487 kg.
- **The arrival's sentence** is now true in the loop: `truth.arrivalReport` says what the study is ("the ship can stay in orbit to study it, and what it learns, built from the ship's own mass, improves water recovery and the gardens aboard"); other outcomes at worlds with life add that it can be studied. `sim/hindsight.ail`, shared with the frozen drivers, is unchanged.
- *Simplification.* The loop's water and garden are fractions with no running drain; a built gain returns the pool's water once, and later losses to the pool are not re-recovered automatically (no running recycling model yet).
- *Checks.* `loop-test studyOnlyWhereLife`, `studyCostsBound`, `studyDiminishes`, `studyIsARest`, `studyBasks`.

### 2. Time: decision to decision, with a sense of time

Mark's ruling (D-185): decision to decision for now, *"but we will see how that goes and what tick of time we may need, i do want to get a sense of time"*. So:

- **No ticks in the rules.** A cruise is one closed-form jump using the existing burn–coast–burn planner. During it the kernel gathers events in time order: crew monthly checks (summarised), Earth signals arriving on the light cone, and dilemmas and holds. It **stops early at the first event that needs the captain**, so a skip can never pass a decision (the 1.82 s question in R0 can't happen here).
- **The skip is felt, not just jumped.** The TUI plays it as a **time ribbon**: one line per ship month or year, depending on the leg's length, scrolling at a pace Mark can set or interrupt. Each line shows the three clocks advancing, who aged or died, news that arrived (dated when it was sent), and quiet stretches marked as quiet. The ribbon is presentation over the same events. It doesn't change the rules or the replay.
- **A tick is an experiment, not a commitment.** `wait <span>` advances by a chosen span. A `watch tick` setting (week, month or year) makes the ribbon stop at each tick to let the player look around. The sweep reports pacing facts per run: decisions per ship year, the longest stretch without a decision, and how many ribbon lines carried news. Mark's notes then decide whether the game needs a real tick.

### 3. The loop it plays

| Stage | Player does | Kernel uses |
|---|---|---|
| Look | reads the sky (evidence, its age) and the ship (its needs) | `evidence`, `finder`, `crew_resources` |
| Choose a destination | picks from reason cards: Earth years, ship years, mass, light age on arrival | `finder`, core plan view |
| Choose a burn | trades life aboard against mass against Earth's clock | `strategy_decisions` burn profiles |
| Cruise | watches the ribbon; answers dilemmas, holds, news from home; may ask the Archive | `voyage_events`, crew_core, `earth_link`, Archive voice |
| Arrive | reads hindsight; picks survey depth (flyby / 30 d / 90 d) | `hindsight`, stopover triage |
| Contact | receives efficiencies, minds and blueprint pieces (never atoms, D-11) | `contact_exchange`, `blueprints` |
| Build | puts pieces towards a salvation path; sees what each path still lacks | salvation paths (L3, new) |
| Next | another leg, or home | |
| End | the captain dies at 100 ship years, a mutiny, or Earth's fate is sealed (100,000 Earth years at Standard; saved, lost or settled) | `endgame_chronicle` output functions |
| Reset (L4) | the Spire takes the ship to a new universe; selection weights and content carry over, memories don't | `universe` |

**Salvation paths (L3).** Mark (D-185): *"yes we can have a few salvation paths, that is one of the outcomes and needs for this to flesh out how this actually works"*. Working out how saving Earth works is one of this lab's outputs, not an input to it. L3 opens with a canon sketch in the design repo (`endgame-legacy.md`, ruled by Mark before code) of three paths from premise §3, for example moving Earth, evacuation, and countering the hole. Each needs blueprint pieces from more than one contact plus Earth time to build, so a path is a voyage-long plan the player can see filling in. It can still fail if Earth's clock runs out first. The lab then tests whether the paths are reachable, distinct and not dominated, and whether players understand what each still lacks.

#### 3.1 L3 canon sketch: the galactic web (D-190, D-191, D-192; for Mark's ruling)

Mark (D-191, 2026-12-14): the aim of the game is to simulate what the web between worlds becomes under the ship's influence. Worlds, Earth among them, send knowledge to each other on the light cone; gifts change where each world's history goes; the ship starts as the only traveller fast enough to see it come together, and worlds may later build ships of their own. The sketch is stapledons-design `features/next/galactic-web.md` (PR #68), with D-191 recorded in `vision/design-decisions.md`. It goes to Mark for approval before L3 is planned.

- **Model (kernel, pure, deterministic).** Worlds join the web when a message reaches them. Messages travel at c through an event queue that is delivered whenever the kernel moves time. A gift multiplies the ending rates of `sunholo/worlds` (collapse, ecocide, transcendence); those multipliers are labelled Design values, each with a pure option. Worlds answer, relay and contact each other by seeded rules with a cascade bound. Earth is a node too.
- **Informed uncertainty (D-21, D-68).** The gift card shows outcome ranges from the ship's own knowledge (D-187): wide for old light, narrow after a visit. That range is the only "risk" term; nothing extra is invented.
- **Seed and return.** Out and back at Push, 2,000 Earth years costs about 13.5 ship years and 14.7 t (the kernel's own profiles, 1,000 ly each way). A world with lifetime L ends within 2,000 years with chance min(1, 2000/L): 2 % at the canon median.
- **Landing, the limit of intimacy (D-190).** The bubble floats like a balloon: about 24 km up on Earth-like worlds, the size of the full Moon in their sky, resting on the ground only where the air is thin. No touch and no infection; sound only by light. The drive must never fire at inhabited worlds.
- **Other travellers.** The rogue hole stays the ship's forge. Forming a bubble at a stellar-mass hole means about 10⁹ g of tide, so who else can forge is Mark's choice among three options (OQ-W16): the spire carried the ship (others fly sub-light), an uncrewed seed that is then grown (Earth could forge near home), or a documented departure. Sub-light ships and probes are the rivals and partners under every option.
- **Salvation paths (D-192).** Move the Sun, move Earth, counter the black hole and the Sargasso path are goals built from pieces the web supplies. Earth builds only plans it has heard, by the deadline N − build − run. The hidden pass distance decides which paths are open, the ship's lens looks at the hole narrow its band, and the paths can conflict. The opening, N and Earth's fate come from `loop/rogue-hole`, which this does not redesign.
- **Play styles** (facilitator, observer, broadcaster, patron, steerer) are persona bots, illuminated on breadth × the ship's share of edges, never scored.
- **Proposed slices:** L3a the first web, L3b answers and relays, L3c Earth in the web and the salvation paths (needs `loop/rogue-hole`), L3d landing, L3e illumination, L3f other travellers. 28 open questions (OQ-W1 to OQ-W28), each with a recommendation.

### 4. The TUI

Mark: *"if the CLI with TUI graphics is good enough maybe this is the preferred way to play the game"*. So the TUI is built to the standard of a game interface from L0, and whether it becomes the main way to play is decided after Mark has played L3.

- **Built on `sunholo/terminal_ui` 0.3.0** (V11: pure rendering, selection and confirmation, paging, versioned event transcripts, deterministic replay, native, line and plain adapters) over `std/terminal` (V7: alternate screen, raw keys, resize, host-owned cleanup). The game's own drawing (`screens.ail`: View → cells) is pure and testable headless. What the game needs that the package lacks goes back into the package (contribute), not into a private copy.
- **I/O stays at the edge** (gate 4): the kernel and screens are pure in `sim/loop/`; the shell is a tool, `sim/tools/loop_play.ail`, like the other FS tools.
- **Visual first** (standing order 2026-10-28): colour, Unicode block and braille charts, a star chart of candidates by distance and light age, the three clocks as bars, resources against needs as gauges, crew as small faces with an emotion colour. Words come last and are short.
- **0 ms, one key per screen** (gate 7). Six screens and Help (D-234, Mark 2026-12-20: *"I think we need a screen for what we are orbiting... consolidate the screens a bit, to much info still... notes is not used. I think we should instead have conversation history?"*; *"yes to six screen"*):
  - `b` **Bridge**, the ship: the clocks, the mass, the crew's mood line, the alerts (a decision, the plan to commit, the arrival waiting, the hole, the minds), what's due.
  - `o` **Orbit**, where the ship is now: the arrival's picture and report (what the light said, what was predicted, what was there), and every action at this node (the survey's options, ask the Archive, the waits and the listening, the deep survey, the watch, the end). An arrival opens here. In flight it shows the leg under way and what the ship is bound for. It replaces the Hindsight panel.
  - `m` **Chart**, where to go: the lenses, the picked star's card with its burns and their costs, and the plan with its commit and cancel (the Plans panel folded in).
  - `f` **Crew**: the crew card waiting, the faces, the departments' mood and trust.
  - `T` **Talk**, the conversation, newest last: the Archive's answers, the crew's words and the captain's answers, Earth's replies, each with where the ship was and both clocks. `T` because `t` stays the watch tick. The history is the UI's own (`Ui.talk`, gathered from each step's events by `tui.talkOf`), so GameState is unchanged and a replay rebuilds it.
  - `l` **Log**, the voyage record: every stop (the last arrival's report under it), the last stretch's rows (the Timeline folded in; it plays out here after time passes), and the log with the notes in it. It becomes the Chronicle when the voyage ends.
  - The Notes panel is gone; `n` still writes a note, which lands in the Log.

  Every decision card lists its actions with their costs, each on a key. There's no modal you can't leave.
- **Plays in herdr on the Studio over Tailscale** (D-185). It needs a 256-colour, UTF-8 terminal and degrades to plain line mode when there's no TTY, which is also what logs and tests use.
- **`note` (key `n`)** records a comment into the run, tied to the game state and the screen shown. The sim never sees it.
- **One action bar** (Mark, 2026-12-14: *"can we have a more consistent place where we see what we can do next?"*). The bottom rows of every panel, in every phase, list exactly the actions open now, each as its key and what it does (`[1-12] pick a star`, `[c] conserve to star 3`, `[y] commit: final, nothing undoes it`, an arrival's `[1] Flyby Scan [2] Orbital Survey (30d) [3] Deep Harvest (90d)`, a dilemma's options), then how to move about (`[←→] panels`, `[Esc] Bridge`, `[n] note`, `[q] quit`, dim on a row of their own). Every key in it works from whichever panel is open. It is the one list of what can be done (Mark, 2026-12-15: *"we dont need 'what you can do now' in the bridge screen anymore? we will always use bottom footer?"*): the Bridge has no list and no cursor; ↑↓ step through the stars from any panel and Enter opens the picked star's card (on the Bridge with nothing picked it only points at the bar). The items are grouped by the kind of the kernel action behind them (Mark, 2026-12-15: *"we can style and tidy up the footer a bit as well"*): `GO`, `LOOK` (any kind the bar does not know is a look, so the deep survey joins it), `REST`, `LISTEN`, `BUILD`, `DECIDE`, `SURVEY`, `END`, `ASK`, each a one-cell icon in its colour and a dim name, then its keys as solid keycaps in that colour with short words (Mark, 2026-12-15: *"the footer could use more icons instead of text? and one group per line? or two?"*): `▶ GO [1-12] star [h] home`, `◉ LOOK [1-12 g] lens`, `◷ REST [w] 1 y [W] 10 y`, `≈ LISTEN [d] 1 day [a] 30 d`, `✉ ASK [v] Archive`. The groups stand in aligned columns of at least 40 cells: one to a row on a phone, two at 80 and 100 columns; a group too wide for its column (a picked star's burns) wraps within it. The moving-about keys (`←→ panels  n note  q quit`, the keys alone where narrow) take a free cell of the last row, or a dim row of their own. The full words, and the rests' ☀ gains, are on the card and in Help's "open now" (`screens.nowItems`, `groupOfKind`, `groupIcon`; `screens_test actionBar`, `barColumns`).
- **The Bridge's global status, one line each** (Mark, 2026-12-15: *"the bridge has 'the rogue black hole' and 'the galaxy' - are these status for global game goals? just reminders? we can try to be more concise and visual here?"*). `☄ hole  10 M☉ · here · Sun 3.6 ly  ▕██░░░░▏ reaches the Sun in 23,993 y · Earth unconfirmed`: the bar is the share of Earth's N gone. `◎ minds  ~1,163 worlds within 3,000 ly · 34% none  ▂▇▇ · life ~20.4 M · 4 seen`: the sparkline is the ship's own estimate over the voyage (`GalaxyView.mindsTrail`, from its knowledge, never the truth), on a log scale at least a factor of ten tall. At 48 to 60 columns each takes two rows. No hole, no hole line. The hole's speed and difficulty and the prior's citation (Sandberg, Drexler & Ord 2018) moved to Help. The Bridge no longer repeats the strip: the docked "at Sol · 0.00 ly from Sol" line keeps only the legs flown, the clocks' readouts say what is left, the mass gauge its start, and "while away" drops home's light (the LIGHT clock has it) (`screens_test bridgeStatus`).
- **The lens look in the bar, behind a card** (Mark, 2026-12-15: *"I don't see g hotkey in the bottom rail next to other hotkeys? does it make sense to be there?"*; then g went straight back to the Bridge, the whole look taken, and he took three looks at one star). With a look open and no star it can look at picked, the bar shows one hint: `[2-13 then g] look through this star's lens` (`the hole's lens` at the hole; since the grouped bar, `LOOK [2-13 then g] this star's lens`). After a pick, `[g] look at world 3 through this star's lens` (now `[g] world 3, this star's lens`). `g` opens the look's card on Plans and steps nothing (the lens, both clocks, the free mass, every reason); the bar then offers only `[y] take the lens look (final)` (now `[y] take it (final)`) and `[x] back out` (Enter and Esc too). After the look the world stays picked and the message says where the results are ("while away" on the Bridge, the world's card, the Log). A world the ship has looked at is marked `◉ lensed · the Sun, Earth year 4` on the Chart and Plans lists, on its card with the S/N its look read, and on `g` (`◉ lensed: world 3 again, this star's lens`), from the ship's own log of its looks (`CandidateView.lensed`, never the truth). A repeat look's card opens with what the last look read and that the same lens reads it again at about that S/N, its records replacing the last look's (nothing is added); through another lens it says what is new (the hole: 10 times the gain, and radio). The repeat stays open. Every legal key is reachable from the bar, directly or by a pick then a letter (`screens_test actionBar`, `lensBar`, `lensCard`, `lensed`; `loop-test lensFlow`).
- **Phone width** (Blink over Tailscale: about 60 columns portrait, 100 landscape). From 48 columns up nothing is clipped: a line that does not fit wraps between words, the bar and the status strip wrap by item, the tabs take short names (`r Time`, `i Hind`), the chart's plot stacks over its list, and burns and destinations take two rows. At 100 to 160 columns the layout is as before, except the bar and the few lines that used to be cut off, which now wrap.
- The time ribbon plays on the Log (D-234; it was the **Timeline** panel, key `r`); "ribbon" stays the code's name for it.
- **An arrival opens on its report** (Mark, 2026-12-14: *"when we fly to a world I guess it should open on the report"*). When the ribbon of a leg that arrives has played, Orbit (`o`; the Hindsight panel `i` until D-234) opens instead of the Bridge: what was there (`◉ Complex life · Living biosphere confirmed`) and its summary first, then the kinds table (what the light said at commit, what was predicted for arrival, where the world was), then how old the light was, then the survey's options; the action bar lists them too, and Esc goes to the Bridge. Each column of the table is one belief over the eight kinds and sums to one; every chance is shown whole (a 10-cell column; below 72 columns the bars are dropped). A 9-cell column had cut "1 in 1.3k" to "1 in 1.3" (Mark, seed 126, read as 77 % beside an empty bar).

Each session writes `playtests/runs/<date>-<seed>.ndjson` (seed, kernel commit, inputs, AI replies, notes) and a readable `.md` transcript of the screens. `playtests/runs/` is gitignored. `make play-replay RUN=<file>` re-feeds a run and checks that every Screen is byte-identical.

#### 4.1 Pictures and sound, where the terminal allows

Mark: *"a text based game with some occasional enhancements such as images, pictures, sound etc. could actually be releasable"*. Enhancements are occasional and placed where they matter: a crew face when someone speaks, a world's picture at arrival, the home tier picture when news from Earth arrives, the Spire, the home beacon's tone. The game already has these assets (crew portraits, home tiers, planet and feed pictures, the `sunholo/audio` sounds).

- **The Screen names an enhancement, and the client decides how to show it.** `screens.ail` emits a reference ("portrait: crew 4, worried"; "sound: beacon, True"), never pixels. So replays and agent prompts stay text, and a client without the capability loses nothing the rules need.
- **Pictures, three tiers:** (1) inline images on terminals with a graphics protocol (kitty, iTerm2, sixel), probed at start; (2) otherwise, block-character art of the same picture (24-bit colour half-blocks); (3) otherwise, a one-line caption. The cell art is baked offline from the existing images by a Godot headless script (image I/O is Godot's job here), and stored with its source hash so it rebuilds when the picture changes.
- **Sound:** short cues and the beacon tone, played by the client through the host's player via `std/process` (`afplay` on macOS), off by default in herdr and over SSH, and always paired with an on-screen line. True and Processed stay labelled (standing order 2026-10-30). For the browser Mark plays in, §4.3 does this instead: the page plays the sound, and pictures there are sharp.
- **Which tier herdr passes through** is the first thing L0 probes (OQ8). Tier 2 works in any 256- or true-colour terminal.

#### 4.2 Pictures of worlds (D-193)

Mark, 2026-12-14 (attended, D-193): *"the new worlds and complex bios are places where we can use the ai image generation … those assets are to be saved in a shared corpus so we can build it up and use cached versions as we need. with seeds, that means the same conditions show the same images?"* Canon rules where a picture may come from ([living-worlds.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/living-worlds.md) §1, approved 2026-10-27): from light-years away a world is a point and its spectrum, never a picture; through the lens, an instrument product (noisy, low resolution, measured bands); the full picture only at the world, in orbit, drawn photometric ("true sky"). Every generated asset is labelled as generated and recorded with its seed (acceptance 5).

**What the ship records in orbit.** An arrival's hindsight carries `look: WorldLookView` (`sim/loop/look.ail`, filled by `truth.arrivalReport` only, so D-68 holds: nothing before arrival, nothing on the chart). Its fields are the world's own: the host star (Teff, radius, mass, luminosity from the star's row or the far field's host template; its age when the star-age work lands), the orbit and radius, the starlight (`celestial.habitability.insolationEarth`) and equilibrium temperature (Bond albedo 0.3), the tidal-locking time (Gladman et al. 1996, the one formula of the module, interim until D-194's traits carry rotation), the state found, and what the air and surface show at arrival (`evidence.emissionAt`: oxygen, the oxygen-methane pair, the red edge).

**Step 0: is there enough to make the pictures distinct?** `make loop-pictures` (seeds 1 to 16, `select`, every world the census holds near Sol and in the far field, with life at Earth year 0):

| Population | Living worlds | Distinct keys | What varies | What does not |
|---|---|---|---|---|
| All | 2,789 | 104 (3.7 %) | life state, air, red edge | size: every world is Earth-sized |
| Far-field template (95 %) | 2,649 | 44 | life state (2,480 technological), air, red edge | the star (two templates: 5,778 K and 3,200 K), the light (all temperate), the size |
| Real stars within 100 ly (synthesised HZ worlds) | 140 | 60 (43 %) | the star (six classes), the light (cool 89, temperate 33, frozen edge 18), rotation (49 locked), air, red edge | the size; the life state is complex in 135 of 140 |

The pictures can honestly use the star's colour, the light, tidal locking, the life state, the air and the red edge. The data is too thin for: oceans and land (no ocean fraction, no topography), clouds and albedo beyond the light bucket, the planet's size (always one Earth radius), axial tilt, moons, and the star's age (pending). The far field is the thinnest: two template stars, one orbit and one size, so its worlds differ only by their life. D-194's seeded biosphere traits (pigment under the host star, biomes, body-plan limits, terminator life) are the next source of variety, and the key has a versioned slot for them.

**Same conditions, same picture.** The picture's key is the sha256 of the canonical text of its conditions, never of the seed or the world's name (`sim/loop/picture.ail`):

```
world-picture/3|star=K-early|tint=#ffefe2|age=unknown|light=cool|size=earth|spin=spinning|life=complex|air=o2-ch4|cover=vegetation|traits=none
```

Buckets: the star by Teff (M late, mid, early; K late, early; G; F; A), the light by insolation (frozen edge below 0.35, cool, temperate 0.8 to 1.1, warm, scorched above 2; Kopparapu et al. 2013), the size by radius (the radius gap at 1.75, Fulton et al. 2017), the spin (locked when the locking time is shorter than the star's age, a billion years until that is known), the star's age (young, middle, old), the life state, the air, the red edge, and `traits`, D-194's biosphere (`sunholo/biosphere`, schema `biosphere-0.1.1`, ten closed buckets). The trait slot carries the schema id and the four buckets a camera in orbit can see: `traits=biosphere-0.1.1/energy:oxygenic,colour:near-black,realm:land,biome:terminator`. Body plan, flight, signalling mode and script are invisible from orbit, so worlds that differ only there share a picture; they belong to the key of a landing or a species portrait. A world without a biosphere reads `traits=none`, so keys made before traits stay valid, and a later biosphere schema can never collide with cached pictures. When the slot is filled, the prompt draws the biosphere's pigment colour and spread (where life is, and how it lies across the disc) in place of the star-class guess. The other trait fields (pigment and red-edge wavelengths, ocean fraction, gravity, largest body) stay out of the prompt until they are bucketed, because one key must mean one prompt. The prompt is built from the buckets alone, so one key is one prompt; changing a bucket edge or the prompt's words bumps the schema version, which changes every key (old pictures stay under their old keys). Two worlds in two games that meet the same conditions share one picture; the corpus grows by one picture per new combination.

**The prompt.** A true-colour photograph from orbit, photometric (no added saturation, glow, text or spacecraft), the camera balanced for sunlight on Earth so the star's true colour tints the lit side (the Sun white, M dwarfs orange). Vegetation follows the light that reaches it (Kiang et al. 2007): near black under M dwarfs, dark olive to red-brown under late K, green under G, blue-green to yellow under F; labelled as predictions. A locked world shows a cloud bank at the substellar point (Yang et al. 2013), a cold one an "eye" of open water (Pierrehumbert 2011); an anoxic world may carry a faint organic haze (Arney et al. 2016). City lights on the night side only, for a technological world (canon §2); dark scars for a remnant; burned land and haze for ecocide.

**The corpus.** Shared: `data/pictures/index.ndjson` (key, canonical conditions, the PNG's sha256, model, seed, prompt sha256, `generated: true`) and `data/pictures/SHA256SUMS`, tracked; the PNGs at `gs://stapledons-voyage-assets/pictures/<sha256>.png`, public and immutable, fetched by `make pictures-assets` (anonymous HTTPS, sha256-checked) as the sky is (D-18). Local (untracked, `data/raw/pictures/`): the blobs, their bakes and `local.ndjson`, the pictures painted on this machine; `make pictures-publish` (maintainers) scans them for secret values with `tools/evidence_secret_guard.sh` (the environment's key-like variables and the app's saved keys), uploads them without overwriting, and adds them to the index and pins for a commit.

**Painting a missing picture.** Only in an attended native game with `VOICES=live`: the TUI asks the same `ai/` service the voices use, a new image kind `world` (the image route, Gemini; key `world/world/-/0/<16 hex of the content key>`; the prompt is the request's `scene`, the service adds nothing), inside the game's spend ceiling (US$0.039 a picture at the listed price) and at most 8 a game. If the Gemini key is missing or rejected, the second hop is OpenRouter's `google/gemini-2.5-flash-image` (US$0.039 a picture: 1,290 image tokens at US$30 a million, OpenRouter's model list, 2026-12-14), under the same ledger and recording. A provider that refuses the key (401 or 403, or a Gemini 400 whose body says `API_KEY_INVALID`) is dropped for the rest of the game: the service logs the provider and the status (never the key), answers `key_rejected` naming the provider, or tries the next hop, and the TUI stops waiting at once and says "picture: key rejected (gemini), using block art". The TUI copies the PNG into the corpus and the voices script's baker bakes it for the terminal; the TUI waits a few seconds for the bake, so the arrival shows the art. An image takes 20 to 60 s and a 1K PNG answer is about 2 MB, so the service runs with `--net-timeout 120s --net-max-bytes 24MB`. Gemini answers a world picture as a JPEG (about 3 MB at 1K), not a PNG, so world pictures are stored as `<sha256>.jpg` or `.png` as they come; the corpus pins, the fetch and the Godot bake take either (portraits and sprite sheets stay PNG, for their alpha). The picture's age bucket uses the host star's published age (`stars.starAgeEstimate`, never the hidden true age). The first live pictures found two more faults, both fixed: Gemini refuses `imageConfig.task: "DEFAULT"` (400 INVALID_ARGUMENT; the default task is now left out), and a prompt that only said "Earth's size" drew Earth itself, with Africa, Europe and city lights on a world without minds (schema `world-picture/2` says the world is not Earth and which night sides are dark). The second live picture (Gemini, Tau Ceti) was right in shape but lit Sun-white, so schema `world-picture/3` adds the daylight's colour: the star's blackbody colour at its bucket's typical temperature, as a camera white-balanced for the Sun records it (Mitchell Charity's blackbody table, CIE 1964 10° observer, sRGB, through Tanner Helland's fit; each channel divided by the Sun's), from #ffaf61 at 2,700 K through #ffefe2 for a K-early star and white for the Sun to #c2d7ff at 8,500 K. It is a condition of the key (`tint=`) and a sentence of the prompt (clouds, ice and snow carry the tint, never pure white). Offline, without a key or past the cap: the corpus's nearest picture that may stand in (the same life and the same star class, the fewest differing buckets), labelled "a similar world's picture", or the caption alone.

**Recorded inputs (D-7).** Every arrival with life records one picture line in the run file (`{"kind":"picture","after":n,"key":…,"sha256":…,"via":"corpus|live|nearest|none","shown":…,"world":…}`) and the key log (`<picture {…}>`), and a line in the transcript. `make play-replay` reproduces the run offline; `decodeRun` skips the lines, so pictures never reach `step` (AC15).

**Showing it.** On the Hindsight panel, which an arrival opens on, the panel gives its last 13 rows to the picture when the terminal has 30 rows or more: `PICTURES=cells` (the default; 24 × 12 half-block cells in 24-bit colour, which xterm.js, tmux and every true-colour terminal show), `PICTURES=sixel` (192 × 192 px; xterm.js with ttyd's `-t enableSixel=true`, which also turns on the iTerm2 image protocol; tmux 3.4+ passes sixel on when it knows the outer terminal has it), or `PICTURES=off` (the caption). The bakes are made by `tools/picture_bake.gd` (Godot headless, deterministic). The caption line (`▣ picture: … from orbit · complex world · K-early star · cool · spinning`) is always on the panel, so 48 to 60 columns lose nothing.

#### 4.3 The companion page: pictures sharp and sound in the browser (D-195)

Mark, 2026-12-15 (attended, D-195): *"ok lets make the method to show audio/image as needed in tui"*. He plays in a browser, on the phone (about 60 columns) and the laptop, through ttyd (`~/.local/bin/stapledon-web`) attached to the tmux session `stapledon`; he also plays in herdr and plain terminals, where anything added must be harmless.

**What he sees.** The page is the same terminal with a panel beside it on the laptop (the right column, foldable to a strip) and a bar above it on the phone. At an arrival with life the panel shows the world's picture, sharp (a 512 px JPEG of the same picture the terminal draws in cells), with its name, its conditions and the label "a generated picture, from orbit at arrival" (or "a similar world's picture, not this world"). On the phone the bar shows a thumbnail; a tap opens the picture over the terminal and a second tap closes it. The bar's note button reads "tap to hear" until the first tap anywhere (browsers allow no sound before one, and the game never plays a missed cue late), then "on"; tapping it mutes. The page remembers mute, the fold and the last picture.

**How (the design, and why).** Three parts, none of them a new server written for the game:

1. *The game says what to show, in the terminal stream.* With `MEDIA=osc` the TUI writes each picture and cue as a private OSC, `ESC ] 7690 ; {json} BEL` (CONTRACT.md "Pictures and sound in the browser"). Terminals ignore OSCs they do not know; inside tmux the message is wrapped for passthrough (`ESC P tmux; …`), which tmux forwards only with `allow-passthrough on` and drops silently otherwise (both checked: through a tmux client the four messages arrive; with passthrough off none does and the screen is the same). `MEDIA` is off by default, so tests, goldens, the agent and every other way of playing are untouched.
2. *The page is ttyd's own.* ttyd 1.7.7's built web client is vendored byte for byte (`tools/play/companion/vendor/ttyd-1.7.7/`, sha256-pinned, MIT, with its bundled licences) and the panel's CSS and script are spliced in by `make companion-page` (shell glue: byte offsets, no Python). ttyd serves it with `-I`. ttyd exposes its xterm.js terminal as `window.term`, so the script registers an OSC 7690 handler on the terminal's own parser; the WebSocket protocol, reconnect, flow control and renderer are exactly ttyd's, so nothing re-implements its protocol (the fragile alternative). No CDN; the page fetches only its own media.
3. *The files are content-addressed and served read-only.* The TUI copies each file it names (`<sha256>.web.jpg`, `<sha256>.wav`) into `MEDIA_DIR` (`data/raw/media`, untracked) before it sends the message; `make media-serve` runs `ailang serve-api --static` on loopback 7691 with immutable caching and CORS (one health route, `tools/play/media/media_route.ail`, no introspection). The page reads the media address from ttyd's `-t mediaUrl=…` (or `?media=`). The phone fetches each picture and sound once and keeps it.

**The cues (few, from recorded events).** All five are scores over sounds already rendered by `sunholo/audio` and tracked: the game's own Godot sounds where they exist, so the browser matches the Godot game, at Godot's levels.

| Cue | When | Sound |
|---|---|---|
| The Spire's hum | from the start, a quiet loop | Godot's `spire_hum` at −24 dB; canon: the Spire always hums |
| The drive | a commit | the commit seal, then the drive rising, pitched up with the leg's cruise rapidity (400 cents per unit of acosh γ, at most an octave) |
| The lens look | a lens look | `lens_ring`, new: a tone rising a fifth as the ring comes into focus |
| Arrival | every arrival | Godot's `arrived`, the understated suspended chord |
| A world's signal | an arrival at a world with minds | the signal sonified (living-worlds.md §4): from the sha256 of the world's id and its biosphere (D-194), one of three voices (sine, bell, pluck, new), a root, a pentatonic motif and a rhythm, pulsing as counting or the prime ladder, then the held carrier. The same world always sounds the same; it judges nothing (sound.md) |

Canon (sound.md): nothing outside the bubble is heard, so these are the ship's own sounds and its instruments making a signal audible. The new sounds are recipes in `data/audio/companion_recipes.json`, rendered to `assets/audio/companion/` and pinned in `data/audio/assets_companion.json`; `make companion-sounds-check` checks every pin and that each sample a cue names is pinned.

**Recorded (D-7).** A cue is chosen purely from the step's events and Views (`cuesOf`), and with media on each is recorded as a `cue` line in the run file; `decodeRun` skips them and a replay regenerates them. Nothing the page does reaches the game. The key log and transcript are unchanged, and with media off the run file is too (named checks `mediaOscBytes`, `mediaDriveCents`, `mediaWorldSignal`, `mediaCuesOfSteps`, `mediaOffSameScreens`).

**Voices (proposed, not built).** Crew and Archive lines could be spoken through the same channel: the `ai/` service renders a line with a TTS model into `<sha256>.wav` (keyed by the voice's canonical text and the speaker's voice id), the TUI records it as a voice-audio input beside the reply (D-7, so a replay speaks the same words offline), and the page plays it under the cues, ducking the hum (sound.md: voices win). It needs a TTS route and a spend line in the voices ceiling; a decision for Mark.

**Installing.** `tools/play/stapledon-web.example` and `tools/play/stapledon.example` are the launchers' new versions: the web launcher starts the media route with ttyd and serves the companion page; the game launcher adds `MEDIA=osc` and `allow-passthrough on` on the game's tmux window. The media route needs its own tailnet address (register.py id `stapledons-media`, loopback 7691); its address is `STAPLEDON_MEDIA_URL`.

### 5. Bots and the sweep

The six personas and `UniformRandom` move from `strategy_runner` into `loop_bots.ail` as `View -> Action` policies. `make loop-sweep` plays 7 policies × 64 seeds and writes `design_docs/playtests/loop-lab/sweep-<commit>.{md,json}` containing:
- **pathology flags:** options never chosen, options always chosen, early soft-locks, firewall or physics violations;
- **choice tables:** what each persona chose at each kind of decision, split by ship and star state;
- **illumination:** a MAP-Elites style grid over two descriptors (for example ship years used against Earth years used), showing which cells each persona reaches;
- **pacing facts** (§2) and **corpus coverage** (§6.4);
- **a diff** against the previous sweep, so a change shows what it did to decisions.

There's no total, no ranking and no target percentage (gate 7).

### 6. The agent AI sim

The same kernel and the same screens, played and voiced by models, so we can test effects, AI interaction, corpus, decisions and information design without Mark having to play every variant.

**6.1 Agent captains.** `ai/tools/loop_agent.ail` runs in the `ai` package and drives the game through `loop_play`'s machine step mode with `std/process.exec`: the run file is the whole state, so each step replays it (a run takes seconds) and prints the next Screen. No pipes are held open and no kernel code is imported across packages. Each turn it receives the **rendered Screen as text, exactly what Mark would see**, plus the list of legal action keys. It answers with:

```json
{"action": "c2", "think": "…in-character reasoning…", "used": ["clock bar", "reason card 2"], "wish": "how much mass is left after braking at the second star"}
```

A captain is given a brief in plain words (values, temperament, what they care about), never formulas and never truth. The briefs start from the six personas, plus a "first-time player" with no brief. The choice is recorded as an input. `think`, `used` and `wish` go to the decision log, not to the sim.

**6.2 Screen experiments: what a player should see.** Screens come from named profiles in `screens.ail` (which fields, in what order, as which picture). `make loop-screens A=<profile> B=<profile> SEEDS=…` plays the same seeds and briefs under two profiles and reports:
- how the decisions changed;
- whether the captain can explain its choice from what was on screen, the Dispatch test ("explain the sacrifice"), checked by a second model (generator ≠ judge);
- what was used and never used;
- a tally of wishes: information players asked for that wasn't there.

A field that's never used is a candidate to cut, and a frequent wish is a candidate to add. Mark rules on either. This is how we decide what goes on screen before any 3D is built.

**6.3 AI interaction in the world.** The Archive and crew speak through the existing `ai/` prompt modules and the `ai/` service, in-world only (D-67), never revealing what the ship can't know (D-68), and unreliable on purpose where the Archive design says so. In the TUI the player can ask the Archive (`v`; `a` is "listen 30 days"), and a crew member answers the captain's choice on their card. An agent captain can too. **Cloud voices, not a local model** (Mark, 2026-12-14): the voices go through the game's `ai/` service with the OpenRouter and Gemini keys, exactly as the Godot Live AI panel does (the saved app key wins over the environment's, W16-1), only when `make play VOICES=live` is asked for in a terminal, under a US$2 per-game ceiling; otherwise every voice is the speaker's offline line. The lab measures, from the decision log, how often the Archive's words changed a decision, whether it ever leaked truth (a check against `truth.ail`, offline), and whether players trusted it more or less over a run. Every reply is a recorded input with a deterministic offline line as the fallback.

*As built (A2, 2026-12-14).* `v` asks the Archive in every phase but the end; it moves no clock, and the question may be typed (blank asks "What do you see?"). Answering a crew card lets its speaker answer back, pleased, accepting or displeased by how the choice sat with them. The kernel (`sim/loop/voice.ail`, reached through `step.voiceFor` and `step.stepVoice`) decides everything heard. The client gets only a `VoiceAsk`: the purpose (`archive` or `crew_reply`), the ship's own facts (ship and Earth years, where, legs flown, the newest news from home, the crew line, and for a reply the matter and what was decided) and the offline line, chosen by seed and input count. A reply is heard only if it parses as a marked line (8 emotions), has no figure, fits the length, has no out-of-world words (ai/reply.ail's list, kept equal by `make loop-voices-test`) and names none of the run's secrets (`truth.secretPhrases`: how this universe was drawn or selected). Otherwise the offline line is heard and marked "transmission damaged" (archive-voice.md §4). The Archive's eight offline lines are unreliable on purpose: thin records, conflicting entries, "trust the instruments over me". The Bridge shows the last voice on top: face, name, words, and whether they were live, an archived line or damaged.

Live voices: `make play VOICES=live` (optionally `CEILING=2.00`) wraps the TUI in `tools/loop_voices.sh`, which starts the unchanged `ai/service.ail --entry live` as a co-process. It is the same route as the Godot Live AI panel: the saved app key file wins over `GOOGLE_API_KEY` or `OPENROUTER_API_KEY` (W16-1), keys are passed as 0600 files and never printed, the Vertex fences are on, and only the two provider hosts are allowed. `AI_LIVE=1` is set for that one process, and only when stdin and stdout are a terminal and a key exists. Every other recipe line keeps `env -u AI_LIVE`, and `ai-live-guard` rule F holds all of this. Spend goes to the service's usage ledger under the ceiling, and the build line shows "voices live US$x of y". While a voice is fetched the screen shows "◌ … is answering… (any key: don't wait)", and after 12 s, on a key, or on any error, the offline line is heard. The reply is recorded on the input (`ask`, `reply`, `via`) and in the key log, so `make play-replay` and the kernel replay reproduce a live game offline byte for byte. Agent captains stay on the stub. Line mode (`make play` piped, the agent's step mode) is always offline.

Checks: `loopVm` archiveOffline, voiceRecorded, voiceRefused, voiceFeedKnown, crewReplies; `sessionVm` (ask on one line; live wait, record and replay; the service's wire); `make loop-voices-test` (a request through the real service on its stub provider, heard, recorded and replayed); `make loop-archive-leak` (recorded replies against each run's own truth, with a planted control); `make loop-corpus` (§6.4: which crew cards and offline lines seeded voyages reach). Departures: Memory Health and the model ladder are not built; the leak check knows the truth's reveal phrases, not every possible paraphrase; live voices need the native terminal.

**6.4 Corpus.** By "corpus" this design means the written content a run can draw on: event and dilemma templates, crew scenarios, Archive entries, blueprint descriptions and Earth news. If Mark meant something else, this section changes. Each sweep and agent run reports coverage: what was reached, what repeated, and what is never reached (the Spire's 0 in 56 is exactly this kind of finding). Coverage is evidence for writing or cutting content, never a target.

**6.5 The decision log and the playtest report.** Every decision by anyone (Mark, a bot, an agent) is logged with the screen shown, the legal options and their costs, the choice, and, where present, `think`, `used`, `wish` and any Archive exchange. `make loop-playtest` turns a batch of agent runs into `design_docs/playtests/loop-lab/playtest-<commit>.md`. It holds no score: just the decisions, the explanations, the wishes, the surprises and the moments a captain said it was torn, with seeds to replay each one.

**6.6 Cost and models.** Agent runs go through the `ai/` service's routing, spend ledger and reply cache, so a re-run of the same prompts costs nothing and replays offline. OQ6 sets which models play.

### 7. How we develop: the play loop (D-186)

Mark, 2026-12-14, after his first full game: "very easy to iterate and change this game without needing to worry too much about VFX. I like this strategy - get a great game loop with text based, then we add the beauty." Then: "write this all down as the way we will develop. Then as we lock down features and game loop we can have parallel agents work on the UIs."

**The order.** The game loop is made good first, in the kernel and played in the terminal. Beauty comes after: pictures and sound in the TUI (§4.1), then Godot 3D (§8). A mechanic does not get a VFX, a Godot screen or a dev build while it is still changing.

**Mark plays from source.** `make play` in a herdr session on the Studio compiles the play clone `../stapledons-godot-loop-lab` at launch. Nothing is downloaded and CI isn't involved, so a change is in his next game as soon as it is in that folder. A game already running isn't affected.

**The cycle**, every step headless and quick:

1. Mark plays. Every game writes `playtests/runs/<date>-<seed>.{keys,md,ndjson}` in the play clone: every key he pressed, every screen he saw and every move. Notes (`n`) go into the same files. Agents read these directly; what he reached for (arrows, Tab, a key that did the wrong thing) is evidence, not just what he wrote.
2. Agents change rules or screens in their own side clones (`../stapledons-godot-loop-<topic>`), test-first, on a branch off the play branch.
3. **The quick check:** `make play-quick` (about 25 s): the loop's modules type-check and every named kernel check passes on the strict VM. That is all that stands between a change and Mark's next game. If he is waiting, nothing slower runs first.
4. **Fast-forward the play clone** to the change and tell Mark in a line or two what is new and which seed shows it. The title bar shows the build, so he knows what he is playing.
5. **Afterwards, in the background:** the play gates (`make loop-test loop-firewall loop-replay-test loop-tui-test loop-step-test loop-agent-test ai-live-guard-static`, all on the strict VM; they regenerate nothing, so a screen change updates its goldens on purpose), push, the GitHub fast tier, the cross-family evaluation, and merging to `main`. Since D-218 (2026-12-18) a loop PR's GitHub checks are strict-VM only (`make ci-loop`, parallel jobs beside the core tier); the engine comparisons (`loop-parity`, `loop-tui-parity`, `loop-chart-parity`) and the named tests on the interpreter (`loop-interp-test`) run nightly on `play/loop-lab` and open a `loop-nightly` issue when red. These keep `main` healthy and feed the Godot dev build; they never hold up the next game.
6. Rulings he states go into the decision ledger as usual, and into this doc's change log.

The play clone never holds uncommitted work and only ever moves by fast-forward. A bad change is undone by moving it back one commit.

**Locking, then parallel UIs.** When Mark says a mechanic or screen is right, it is **locked**: it goes into the table below with the `View` fields and actions it uses, and that part of the client contract (§8) is frozen. A locked part is the spec for its presentations. Agents can then build the Godot views, the TUI's pictures and sound, and any other client for it in parallel, against the contract and the recorded games, while the loop keeps changing everything that is not locked. Changing a locked part needs Mark's ruling and a contract version bump.

| Locked part | View fields and actions | Locked on | Ruling |
|---|---|---|---|
| (none yet) | | | |

#### Playtest 1 (Mark, 2026-12-14, seed 7, run `20261214-115841-7`)

- Pushed on every leg: the dominance finding (`make loop-dominance`) seen in real play.
- He reached for arrows, Tab and Enter before any letter key. Wants one main screen with the key data, with side panels to go into; the Bridge's facts should always be on screen.
- No clear sign of being underway or docked.
- Legs are instant, so there is no time aboard between stars for ship politics (the crew slice, L3).
- After arrival the chart was empty, and a star's number was taken as a survey choice (screen 105).
- "Minds 0%" almost everywhere: the loop uses the uncalibrated `stapledon` dial preset over a small core of stars, not honest 1-in-N selection over 3,000 ly (`sim/universe.ail` `stapledon3000LySetting`). He wants to see that minds are possible at the selected setting, and very unlikely at plain settings.
- Good: the event about 100 years after passing Earth.
- He asked why both clocks fall with faster burns: answered with the reason card's new Earth-per-ship-year column (×2.3, ×7, ×150).

### 8. One engine, several clients

The kernel is the game engine. A client is anything that shows `View`, offers the legal actions and sends back a choice:

| Client | What it is for | In this design |
|---|---|---|
| TUI (`loop_play`) | Mark's playtests; possibly a released text game with pictures and sound | built from L0 |
| Agent captains (`ai/tools/loop_agent`) | think-aloud playtests, screen experiments, voice tests | built from A1 |
| Bots (`loop_bots`) | sweeps, pathology guardrails, calibration | built from L2 |
| Godot 3D | the high-impact views: the relativistic sky, arrival at a world, the Spire, the bridge as home | later, own design |

**The client contract** is the only thing a client may depend on: `View`, `Screen` (with enhancement references), the legal actions with their costs, events in time order, and the input record format. It is versioned like the protocol. No client holds a rule, so a released TUI and the 3D game can't disagree about the game.

**3D for impact** is not in this design. When it comes, `protocol.ail` hands its decisions to `step` and serves the contract, and Godot's 20 Hz motion stays for presentation only. That needs its own design doc, a protocol minor, a replay re-record, and an amendment to ADR 0001, which today says Godot renders the game. Nothing is removed from Godot until Mark rules on it.

**A released text client** would need its own design for packaging (a single binary with the bundled AILANG runtime, as the macOS app already does), the enhancement assets, settings and accessibility. That's after the L3 decision.

### 9. Retiring the campaign drivers

A driver goes in the slice that reproduces it. Its eval's checks either pass against the kernel or get a written reason they no longer apply. The driver, its test and its make target are removed in the same PR. **A driver doesn't outlive its replacing slice by more than one slice.** Until then it is frozen: a header comment says so (landed with this doc), and it gets fixes only.

| Driver | Lines | Make targets | In `make test` | Replaced in | Keeps |
|---|---:|---|---|---|---|
| `sim/strategy_runner.ail` | 1,190 | `strategy-guardrails`, `strategy-illumination-*` (`mk/strategy-eval.mk`); `dispatch_eval` | no | L2 | personas and evaluators move to `loop_bots` |
| `sim/inner_outer_runner.ail` | 1,355 | `inner-outer-*` (`mk/contact-network.mk`) | no | L3 | |
| `sim/endgame_chronicle.ail` (campaign driver part) | 1,060 | `endgame-generations-*` | no | L3 | pure chronicle output functions, if the kernel uses them |
| `sim/epic_campaign.ail` | 893 | `epic-voyage-*` | no | L4 | |
| `sim/lab_voyage.ail` + `sim/lab_strategy.ail` | 923 | `lab-test`, `lab-agree`, `lab-determinism`, … (`mk/lab.mk`) | **yes** | L4 | see below |

`lab_voyage` and `lab_strategy` are also the voyage the universe lab's calibration flies (V6). Mark approved moving the calibration onto kernel bots in L4 (D-185, OQ5). That is D-156's "one model, two uses" done directly. The old and new calibration results are compared in that PR. The rest of the universe lab (`lab_scenario`, `lab_source`, `lab_stats`) is calibration, not a campaign driver, and stays.

The rules modules (`strategy_decisions`, `voyage_events`, `orchestrator`, `blueprints`, `universe`, `evidence`, `finder`, `hindsight`, `contact_exchange`) are live in the session and the UI (V5). The kernel imports them; nothing here retires them.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC1 | The kernel and `screens.ail` pass the strict VM, and VM equals interpreter on the loop tests | `make loop-test` (strict VM, per PR) · `make loop-parity` (nightly, D-218) |
| AC2 | A run replays byte-identically from seed and inputs (including recorded AI replies), and notes don't change it | `make loop-replay-test` |
| AC3 | Firewall: no player, screen, bot, TUI or agent module imports truth, and the failing control is caught | `make loop-firewall` |
| AC4 | Every legal action carries bound costs: ship years, Earth years, mass, light age; screens print only sim fields | `make loop-test` (named check `costsBound`) |
| AC5 | A skip never passes a decision: a seeded dilemma halfway through a cruise stops the jump at its ship date | `make loop-test` (`skipStops`) |
| AC6 | A full L0 leg plays in the TUI's line mode from a key script, `note` appears in the transcript, and every screen is reachable in one key | `make loop-tui-test` (golden transcript) |
| AC7 | A full run reaches one of the endings for every persona on 64 seeds, with no soft-lock (L3) | `make loop-sweep-check` |
| AC8 | The sweep runs 7 × 64 runs in under 60 s on the Studio, CPU only | `make loop-sweep` (timed in the report) |
| AC9 | Each slice's sweep report lists dead and dominant options, whether choices flip with state, pacing facts and corpus coverage; the slice is reviewed with those findings, not tuned to hide them | `make loop-sweep-check` (report fields present) |
| AC10 | Each retired driver's eval checks pass on the kernel or have a written reason; the driver, test and target are gone in the same PR | `make loop-retire-check` |
| AC11 | `make loop-test`, `loop-firewall` and `loop-tui-test` (strict VM) are in `ci-fast` (as `ci-loop`) and `make test`; `loop-parity` is in `make test` and the nightly loop run (D-218) | `make ci-fast` · `make -n test` |
| AC12 | An agent captain's prompt is built only from a rendered Screen and the legal keys; its reply is recorded, and a cached run replays with no network | `make loop-agent-test` (stub provider, then offline replay) |
| AC13 | A screen experiment on fixed seeds reports decision changes, explanation checks (second model), used fields and wishes per profile | `make loop-screens A=… B=… SEEDS=… PROVIDER=stub` (report fields present) |
| AC14 | The Archive's in-run replies never contain truth the ship can't know, checked offline against `truth.ail` over an agent batch | `make loop-archive-leak` |
| AC15 | An enhancement is a reference in the Screen: a run plays identically with pictures and sound on or off, and every picture has its block-art and caption fallbacks | `make loop-tui-test` (`enhancementsOff` = `enhancementsOn` inputs and events) · `make loop-cellart-check` |

## Sub-milestones and estimates

| # | Slice | LOC (incl. tests) | Depends on |
|---|---|---:|---|
| L0 | Kernel skeleton, one leg (Sol → a star → arrival; clocks, mass reserve, 2–3 burn profiles); TUI on `std/terminal` with the clock bars and the time ribbon; line mode; replay, firewall, `make play` | 1,300–1,800 | — |
| L1 | Destination choice from evidence and the finder (star chart, reason cards); hindsight; survey depth | 700–1,000 | L0 |
| A1 | Machine mode; `ai/tools/loop_agent.ail` with the stub provider and briefs; decision log; screen profiles and `loop-screens` | 700–1,000 | L1 |
| L2 | Ship life: crew faces, cohorts, dilemmas, holds, captain ageing, mutiny; personas move to `loop_bots`; **retire `strategy_runner`** | 1,000–1,400 | L1 |
| A2 | Archive and crew voices in the run (recorded, offline fallback); `a` key; leak check; corpus coverage | 500–700 | A1, L2 |
| L3 | Contact payoffs, **the salvation paths** (canon sketch first), Earth's fate sealed, the chronicle; **retire `inner_outer_runner` and the chronicle driver** | 1,000–1,400 | L2 |
| A3 | `loop-playtest` reports from live model batches (OQ6); generator ≠ judge on explanations | 300–500 | A2, OQ6 |
| E1 | Enhancements (§4.1): picture tiers with baked cell art, sound cues, the client contract written down and versioned | 600–900 | L2, OQ8 |
| L4 | Spire reset, the next universe, carry-over, the luck reveal; calibration on kernel bots; **retire `epic_campaign`, `lab_voyage`, `lab_strategy`** | 700–1,000 | L3 |
| L5 | Spire-led pacing among pre-written candidates, recorded (D-7); Spire coverage per campaign | 400–500 | L4 |

The first sprint is L0, L1 and A1 with the stub provider only (no spend). Every slice ends with Mark playing a few runs and leaving notes before the next slice is planned. **The TUI decision** (release it, keep it as a second client beside 3D, or keep it as a lab) is taken with Mark after L3 and E1.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The lab drifts from live play, as the runners did | The kernel is the one place the rules live. The 3D build hangs on it (§8), and live-only mechanics are listed as gaps in each sweep report. |
| A terminal can't carry the Ship Is Home or Time pillars | Judged by Mark from L2 (faces, the ribbon), not assumed. If it fails, the TUI stays a lab and 3D carries those pillars. |
| Agents' taste replaces Mark's | Agent reports are evidence with seeds to replay. They never tune anything by themselves, and rulings are Mark's. |
| Tuning towards the sweep (Goodhart) | No total score. Pathology flags are findings for a design discussion, never targets (gate 7). |
| Model spend runs away | Stub provider by default; live batches only with OQ6's models, under the `ai/` spend ceiling; the reply cache makes re-runs free. |
| Recalibration changes the universe lab's results | Old and new results compared in the L4 PR before `lab_voyage` goes. |
| Kernel orchestration hides a physics shortcut | Gate 3: the kernel calls packages and existing modules only. A new formula is refused in review. |
| `std/terminal` gaps or bugs on the bytecode VM | Probed first in L0. A gap is reported upstream with a repro (standing rule), never worked around in Python. |
| Running performance on the strict VM | AC8 measures it each slice. A VM slowdown is reported upstream, not worked around. |

## Open questions

**Answered** (Mark, attended 2026-12-13; ledger D-185):

| # | Question | Ruling |
|---|---|---|
| OQ1 | New kernel, or a text client on today's 20 Hz session? | **New kernel.** |
| OQ2 | Time decision to decision? | **Yes, for now**: *"we will see how that goes and what tick of time we may need, i do want to get a sense of time"* (§2: the time ribbon, `wait`, `watch tick`, pacing facts). |
| OQ3 | Where does Mark play? | **A herdr session** on the Studio. No web terminal. |
| OQ4 | Salvation paths in L3? | **Yes, a few**: *"that is one of the outcomes and needs for this to flesh out how this actually works"*. |
| OQ5 | Calibration on kernel bots in L4? | **Yes.** |
| — | Scope | **An agent AI sim** for game effects, AI interaction, corpus, player decisions and on-screen information (§6). **The TUI may become the main way to play**, with 3D added for impact later (§4, §8); to be decided after L3. |

**Open:**

| # | Question | Recommendation |
|---|---|---|
| OQ6 | Which models play the agent captains and judge their explanations in live batches (A3)? | A cheap model through OpenRouter for volume under a per-batch ceiling (US$2 default). A different family from the judge (generator ≠ judge). A local model through `sunholo/ollama_stream` when one is good enough. Stub until then. |
| OQ7 | Is "corpus" the written content a run draws on (§6.4), or something else (for example the semantic-memory library, or a set of recorded playthroughs)? | The written content, as §6.4 says. |
| OQ8 | Pictures in herdr: does it pass a terminal graphics protocol through to your laptop's terminal, and which terminal do you run herdr in? | Probe in L0. Block-character art works everywhere, so nothing waits on the answer. |
| OQ9 | D-187 item 1: under canon the bubble wall removes the literature's ISM dose and wear (§1.2). Keep canon (A), make the inelastic fraction gamma radiation (B), or price push through m_eff (C)? | A for now: the kernel is unchanged. B is the only option that makes the ISM a cost, and it needs a canon ruling on ε and an absorbed-fraction check value first. |
| OQ10 | §1.4 basking. **Answered (Mark, 2026-12-14, "continue"):** radiators start at 300 K (RES-3); hot radiators and the dense store are a discovery (built: the `u` project, 20 kg, one ship year, to 1,000 K); every rest basks (`k`/`K` gone; waits and listens show the gain). **Open:** the 0.1 AU distance or the heat-limited distance (item 3); storage before and after the discovery (item 1); the light's push on the 1 kg pocket (item 4); a separate drive-energy line (item 6); the discovery's mechanism and price (item 8); the crises' matter effects (§1.4 table, off with ship life on). | Keep the built model while playtesting. Rule next on radiation pressure and m_eff retuning (it reverses which stars pay), then the discovery's price: a whole-wall 1,000 K radiator is tonnes, not 20 kg, unless only part of the wall runs hot. |
| OQ11 | §1.8 biospheres: are the design weights (body plans, signal modes, scripts, colours) and the eye rule right for play; should locking keep even odds between the two tide models; and which comes next, the remote spectrum's colour on the chart or the lens's coarse map? | Keep the weights while Mark plays and tune them from his games; keep the even odds (the literature disagrees); the red edge's colour on the chart next, since the ship already records the edge. |
| OQ11 | §1.6 a confirmed beacon reads as mostly transcended (0.90; technological 0.065), because `sunholo/observe`'s beacon row gives Remnant 0.01 and Transcended 0.02 (the package's own, "a fallen one may leave a beacon running"). The registry (§7.3 "persists: no") and seti-factors §3.2 ("none (stops with the power)") say a beacon stops with its builders; the truth follows them. Align the row (Technological only, as leakage was in observe 0.3.2), or make persistence a labelled departure in both truth and belief? | Align the row: the canon and the truth agree, and 0.3.2 fixed the same mismatch for leakage. A one-line `observe` fix release. |
| OQ12 | §1.6 beacon prevalence (0.1 Design, 0 in the literature scenario) and the options B to E: which, if any? | Keep 0.1 while playtesting; try B with D next (the lens is the canon's instrument for exactly this), C only after a corona-scattering check value. |

## Deliverables

- `sim/loop/` (state, actions, step, view, truth, screens), `sim/tools/loop_play.ail`, `sim/loop_bots.ail`, `ai/tools/loop_agent.ail` and their tests.
- `mk/loop.mk`: `play`, `play-replay`, `loop-test`, `loop-parity`, `loop-replay-test`, `loop-firewall`, `loop-tui-test`, `loop-cellart-check`, `loop-sweep`, `loop-sweep-check`, `loop-screens`, `loop-agent-test`, `loop-archive-leak`, `loop-playtest`, `loop-retire-check`.
- `design_docs/playtests/loop-lab/`: kept runs with notes, sweep reports, screen experiments and playtest reports.
- A salvation-paths sketch in the design repo (`endgame-legacy.md`), ruled by Mark before L3 code.
- Frozen headers on the five drivers (landed with this doc), then their removal per §9.
- The client contract (§8), versioned, and baked cell art for the enhancement pictures (E1).

## Change log

| Date | Change | Why |
|---|---|---|
| 2026-12-13 | Proposed | Mark's request for a fast mechanics loop without Godot |
| 2026-12-13 | OQ1–OQ5 answered (D-185); the agent AI sim (§6) and the TUI as a candidate main interface (§4, §8) added; time ribbon (§2) | Mark, attended |
| 2026-12-13 | One engine, several clients (§8); pictures and sound in the TUI (§4.1, E1, AC15) | Mark, attended: a text game with occasional enhancements could be releasable, or another client on the same engine |
| 2026-12-14 | §7 rewritten as the development process (D-186): text first, play from source, play gates, fast-forward the play clone, CI in the background, lock then parallel UIs; Playtest 1 findings | Mark, attended, after his first full game |
| 2026-12-14 | §1.1 universe modes: `select` (honest 1-in-N, default), `pure`, `dial:<preset>`; far field to 3,000 ly; the chronicle reveals the universe; `make loop-minds` and its findings (reach, belief) | Mark's Playtest 1, "minds 0%" |
| 2026-12-14 | §1.2 interstellar medium costs: Semyonov 2009, Hoang et al. 2017, Yurtsever & Wilkinson 2018 and the local ISM densities read and recorded. Under canon (the wall mirrors all matter) there is no dose and no wear, so the rules are unchanged; options A/B/C go to Mark as OQ9 | D-187 item 1, "pure physics based as much as possible" |
| 2026-12-14 | §1.1 the ship's prior: the literature's uncertainty (Sandberg, Drexler & Ord 2018, verified), learned from census worlds and arrivals; `View.galaxy`; firewall R7 and `shipsOwnChances` | D-187 (4), Mark, attended |
| 2026-12-14 | §1.4 Deep Harvest removed from the loop (D-11: it made matter inside a sealed bubble); basking (`k`, `K`): absorbed starlight as drive energy, the canon's 1.5 kg a year at 0.1 AU, the heat ceiling; waits and basks give the telescope their whole span; departures and the crises' matter effects listed as OQ10 | Mark, 2026-12-14 ("yes proceed"), D-187: pure physics first |
| 2026-12-14 | §1.4 Mark's ruling on OQ10: radiators start at 300 K (0.020 kg a year at rest at every star above 0.0135 suns); hot radiators (1,000 K) and the dense store are a ship project (`u`: 20 kg, one ship year); every rest basks and shows its gain, and `k`/`K` are gone (a wait was dominated); OQ10 split into answered and open, with the discovery's mechanism and price as item 8 | Mark, 2026-12-14 ("continue"), D-187, D-188 |
| 2026-12-15 | §1.4, §1.9 a study rests at the world's star and basks like a wait of its span; the study cards show the gain (`· ☀ +0.20 kg`) and the free mass falls by the build less it; departure item 9 (a study parked beside the world would keep less) | coordinator, merging D-190 with the OQ10 ruling |
| 2026-12-14 | §1.3 star ages: life's stages gated by the host star's age and main-sequence lifetime (`sunholo/worlds` 0.6.0 `age`); literature ages for 23 stars; hidden ages in the truth, estimates in the ship's prior; selection over aged worlds, acceptance re-pinned 0.0374 → 0.0276; the reason card's age note | D-193, Mark: "star age is a big factor" |
| 2026-12-14 | §1.3 hearing and believing: radio by the registry's ladder (TV over the look, a radar per crossing), the search threshold S/N 10, false candidates at the measured 1/2,769, confirmation looks; stares `d` `a`; `sunholo/observe` 0.3.2 | Mark, D-187: pure physics first |
| 2026-12-14 | §1.5 ship life (L2): people aboard, births against reach, ten canon crew cards, the birth council, mutiny; ISM and sanctuary crises filtered | Mark, attended: "yes lets build this now" |
| 2026-12-14 | §6.3 voices as built (A2): `v` asks the Archive, crew answer back, cloud voices through the `ai/` service on `VOICES=live`, recorded and replayed offline; leak and corpus checks | Mark, attended: cloud AI via the existing service and keys, not a local model |
| 2026-12-14 | §4 one action bar on every panel and phase, the Bridge's list the same items with costs; phone widths (48 to 70 columns) wrap instead of clipping; the Ribbon panel renamed Timeline | Mark, attended: "a more consistent place where we see what we can do next", play on the phone, "what is ribbon?" |
| 2026-12-14 | §1.6 beacons and the lens: beacons aimed at living stars (Benford et al. 2010), heard where the ship rests; the lens look `<n>g`; `sunholo/observe` 0.4.0; measured in `make loop-minds`; OQ11, OQ12 | Mark, attended: "aiming beacons at us specifically or all directions?", the lens, "lets see how far we can get" |
| 2026-12-14 | §4 an arrival opens on its report (Hindsight), what was there first; the kinds table's chances shown whole (seed 126's "1 in 1.3k" was cut to "1 in 1.3"); the loop's Sirius A row corrected (V −1.46, 9,940 K: an A star, no synthetic HZ world) | Mark, attended, after playing seed 126 |
| 2026-12-14 | §1.5 births follow the people's mood (crew_core 0.7.0 trust-weighted births, demography cited); the loop starts with canon's 50 t (D-75, RES-38; the L2/A2 departure note dropped); four crew cards (starbow, Earth-link grief, founders' vigil, permit registry) raised by the ship's state; corpus 8 to 11 of 12 | Mark, attended (2026-12-14) |
| 2026-12-14 | §1.7 the rogue black hole and the canon opening: emergence and the throw, N by difficulty (24,000, 16,000, 10,000), the hole on the chart, the dark lens (fall down the focal line to the tide limit, light and radio gain), Earth's fate at N from the hidden pass; `sunholo/observe` 0.4.1 | D-192, Mark, attended |
| 2026-12-14 | §4.2 pictures of worlds (D-193): the look in orbit, content keys from bucketed conditions, the prompt from the buckets, the shared corpus in the public bucket, live painting through the `ai/` service's new `world` kind, recorded and replayed offline, half-block and sixel tiers; step 0 measured (`make loop-pictures`) | Mark, attended (D-193); canon living-worlds.md §1 |
| 2026-12-14 | §1.8 biospheres (D-194): every living world's life drawn by `sunholo/biosphere` 0.1.1 from its physics and seeded by the world; the arrival report describes it in 48-column lines; hidden until arrival; `make loop-biospheres` (5,484 living worlds, 961 kinds over seeds 1–16 and 200); the picture key's trait slot filled from it; sketches for pictures, study and contact; OQ11 | Mark, attended (2026-12-14) |
| 2026-12-14 | §1.8 studying a living world (`z`, `Z`): only light crosses; what is learned is built from free mass into water recovery and garden yield, diminishing by kind of life (Design values); the arrival's sentence made true; `View.biology` | Mark, attended (D-190): "yes study the biosphere" |
| 2026-12-14 | §3.1 the L3 canon sketch summarised: the galactic web (D-191), landing as the limit of intimacy, seed and return, other travellers, the salvation paths (D-192), 28 open questions and a slice plan (stapledons-design PR #68) | Mark, attended (D-190, D-191) |
| 2026-12-15 | §1.7 measured how far each Earth clock N stretches the 1-in-N luck: no N does (the selection has no clock term; acceptance 1 in 36.2 and every seed's universe identical at 10,000, 16,000, 24,000 and 100,000); minds within the clock −8 to −10 %, reachable alive unchanged; default kept at Standard 16,000; `make loop-minds MINDS_SETUPS=` | D-195, Mark, attended |
| 2026-12-15 | §1.7 the default clock is 24,000 years (D-195: the luck is equal at every clock); levels renamed Standard 24,000, Hard 16,000, Harshest 10,000 (`canon-*`), the first labels kept as `hole-*` for replay; Earth's greeting follows the throw ("four years" at 24,000) | D-195, Mark, attended; coordinator |
| 2026-12-15 | §4.3 the companion page (D-195): the game names pictures and sound cues in a private OSC 7690 (`MEDIA=osc`, tmux passthrough); ttyd 1.7.7's own client with a panel spliced in shows the picture sharp and plays five cues over the game's rendered sounds (the Spire's hum, the drive pitched by rapidity, the lens look, arrival, a world's signal from its id and biosphere); files content-addressed and served read-only on loopback by `ailang serve-api --static`; cues recorded as run-file lines; voices by TTS proposed | Mark, attended: *"ok lets make the method to show audio/image as needed in tui"* |
| 2026-12-15 | §4 the lens look in the action bar: a hint before a pick (`[2-13 then g] look through this star's lens`, the hole's at the hole), `g` for the picked world after; `g` opens the look's card and steps nothing until `y` (`x` backs out); lensed worlds marked from the ship's own log of its looks (`CandidateView.lensed`), a repeat look's card says what the last one read and that the same lens adds nothing new; every legal key reachable from the bar | Mark, attended: *"I don't see g hotkey in the bottom rail next to other hotkeys? does it make sense to be there?"*; g had taken the whole look with no card; three looks at one star |
| 2026-12-15 | §1.4 item 8 closed: hot radiators and the `u` project leave new games (`Setup.hotRadiators`, header `no_hot_radiators`); runs recorded before replay with them; basking stays the 300 K trickle; see [loop-tech.md](loop-tech.md) | D-197, Mark, attended: "keep the physics, always"; "if radiators are now essentially worthless, we remove" |
| 2026-12-15 | §4 the Bridge's "what you can do now" list and its ↑↓/Enter cursor removed: the action bar is the one list (Enter opens a picked star's card; ↑↓ step through the stars as on every panel); the bar grouped by action kind (`GO` `LOOK` `REST` `LISTEN` `BUILD` `DECIDE` `SURVEY` `END` `ASK`), short words, a build's mass, dim moving-about row; the hole and the galaxy one line each with a bar and the ship's own sparkline (`GalaxyView.mindsTrail`); the Bridge's repeats of the strip removed; Help lists the open actions in full and the sources | Mark, attended: *"we dont need 'what you can do now' in the bridge screen anymore? we will always use bottom footer?"*; *"we can style and tidy up the footer a bit as well. the bridge has 'the rogue black hole' and 'the galaxy' - are these status for global game goals? just reminders? we can try to be more concise and visual here?"* |
| 2026-12-16 | §4 the action bar with icons in aligned columns: each group a one-cell icon and its colour (▶ GO, ◉ LOOK, ◷ REST, ≈ LISTEN, ◆ DECIDE, ⊙ SURVEY, ■ END, ✉ ASK), solid keycaps, short words (`1 y`, `30 d`, `lens`); columns of at least 40 cells, one group a row on a phone and two at 80 and 100 columns; the moving-about keys in a free cell or dim on their own row; the 80×24 Plans list fits again | Mark, attended: *"the footer could use more icons instead of text? and one group per line? or two?"* |
| 2026-12-16 | §1.6 D-201: a short hop's speed is the captain's, on its card: fast (a leg in 10 days), Design (30 days, the default) or slow (a year), each at physics; keys `<n>gf`/`<n>gs`, `Gf`/`Gs`; run headers say `"hop_speeds":true`, older runs are offered Design alone | D-201, Mark, 2026-12-16 |
| 2026-12-17 | D-214: the interest order in bands (`destRank` `interest2`): a heard technosignature, then the minds odds in factor-of-two bands of the shown figure, nearest first within a band in 5-ly steps with named stars first in a step, then life, then id; games begun with `interest` keep it and replay as played (CONTRACT, "The interest order") | Mark, 2026-12-17: "yes on the interest order"; Alpha Centauri B (4.3 ly, 1 in 15k) sat at #23 behind far stars a digit likelier |
| 2026-12-17 | §1.6 D-213: the D-209 follow-ups ruled (item 21: canon death with the successor named, the 100-year end age unchanged, the Design numbers confirmed, the apprentice option sours only navigation's and engineering's founders); item 20 stays a noted departure; tours stay as item 16 says |
| 2026-12-17 | §1.6 D-209: the hole's sweep a general scan (items 14, 20), a crew card pauses it and its card offers to stop it (item 16), progress and the finds by kind always shown; the captain's ageing raises crew cards (CONTRACT "The captain's years"); versioned `"sweep_cards":true` |
| 2026-12-16 | §1.6 departure 19 closed: an ended world's long-lived gas fades with the time since its end (`sunholo/observe` 0.8.0 `GasFade`, OB-215..OB-217), read per universe in the galaxy estimate under its own prior on that time; new games' headers say `"survey_rules":2`, runs recorded with 1 replay with the constant row; re-measured with `make loop-sweep-learn` (G2 with 9 finds: 236 → 1,560 against 1,493 hidden) | D-201, Mark, 2026-12-16 |
| 2026-12-16 | §1.6 D-200 follow-ups: short legs (a lens look's trip, a tour's legs) priced at m_eff · 2 atanh β at the 30-day speed, versioned in the run header (`survey_rules`); sweeps record what they checked and the galaxy estimate learns from their absences; CFC-11 read through `sunholo/observe` 0.7.0's ShortLivedGas row; canon's opening builds the catalogue's FGK rows inside the real sky's loading screen, which says so; departures 3, 10, 13 closed, 19 added (the gas row's remnants read the estimate low) | D-200, Mark, 2026-12-16: "ok yes you can work on these" |
| 2026-12-15 | §1.6 the deep survey and the hole as the observatory (D-196): technosignatures through the lens (CF4, CFC-11, night lights; `sunholo/observe` 0.5.0), holds sized by the reading (10 minutes to 90 days), the hole's hover replacing the 180-day fall (0.6.0), `G` at a star and the blind catalogue sweep `G1`–`G3` at the hole; measured over 200 seeds (select: a find in 130 universes; pure: 18); 18 departures with their pure options | D-196, Mark, 2026-12-15: "too hard to find minds and this is a realistic way to make it easier"; "a black hole is the galaxy's observatory" |
| 2026-12-17 | §4 arrival results on the chart: a visited world's life and minds show what its arrival found (life ✓ / none seen; minds found / gone / none seen; `◎ visited`) in the finds list, the strip, the destinations' plot and a picked find's lines ("what arriving found" beside "the light says now"); the interest order puts a world where minds were found first and one where none were seen after every unvisited world; versioned `"voyage_view":true` (CONTRACT "What arriving found") | Mark, 2026-12-17: "does the star chart etc update so we know e.g minds % go to 0 when we know there isn't - and we get an icon saying we visited?" |
| 2026-12-17 | §4 the voyage lens (`k`, `V`): what has been searched, the route and each sweep's reach on two top-down maps, every stop, sweep and lens look with both clocks; sweeps record where and when they began, lens looks the ship's clock; from the ship's records only (CONTRACT "The voyage") | Mark, 2026-12-17: "I guess we need a way to track the ships route over time to get an idea on what we have surveyed or not" |
| 2026-12-18 | §7 gates: a loop PR's GitHub checks run on the strict VM only (`loop-test` through `ailang test --strict-bytecode`, 1h38m on the interpreter to minutes), as parallel jobs (`make ci-loop` beside the core tier); the engine comparisons (`loop-parity`, `loop-tui-parity`, `loop-chart-parity`) and the interpreter run of the named tests (`loop-interp-test`) move to a nightly run on `play/loop-lab` that opens a `loop-nightly` issue; nothing dropped | D-218, Mark, 2026-12-18: "this needs to be fixed, fast iteration is needed" |
| 2026-12-20 | §4 D-234: six screens and Help (Bridge, Orbit, Chart, Crew, Talk, Log): Orbit replaces Hindsight and takes the node's actions, the Chart folds in Plans, the Log folds in the Timeline and Hindsight's per-stop reports, Talk (`T`) is the conversation history, Notes goes (notes land in the Log). Tern mode draws each screen from its own rich parts, each piece once (no instruments text card), sends only the blocks that changed, and opens on a loading card | Mark, attended: six screens, a loading screen for Tern, "tailor, don't stack" |

## Verification log

At game `4a2a3afe` (`origin/main`), canon `37f233d`, AILANG v1.0.0.

| # | Claim | Evidence |
|---|---|---|
| V1 | Five campaign drivers, line counts and targets as in §9; only the lab's are in `make test` | `wc -l sim/{strategy_runner,inner_outer_runner,endgame_chronicle,epic_campaign,lab_voyage,lab_strategy}.ail`; `grep -n '^test:' mk/lab.mk` (lines 20, 50, 149); no `test:` line in `mk/strategy-eval.mk`, `mk/epic-voyage.mk`, `mk/contact-network.mk`, `mk/endgame-generations.mk` |
| V2 | The live session is a line-by-line NDJSON server; Godot drives it at 20 Hz | `sim/ship.ail` `loop` → `protocol.serve`; R0 report, second paragraph ("Keep the 20 Hz physical steps") |
| V3 | A full session replay takes 103.3 s, or 50.8 s with the planet index reused | `design_docs/reports/voyage-rewrite-r0.md`, second paragraph (local branch `backup/dispatch-review-20261212` @ `0c790290`; not yet on `origin`) |
| V4 | Ice skimming in self-play only (44 times); the Spire in 0 of 56 schedules; seed changes left five civic cards unchanged | `design_docs/planned/r3/voyage-rewrite.md` Problem table (V6–V8 rows); R0 report "The strongest strategy moment" (same branch as V3) |
| V5 | The rules modules feed the live session and the UI | `git grep -l`: `orchestrator` and `voyage_events` in `sim/protocol_civic.ail` and `ui/voyage_event_deck.gd`; `blueprints` in `ui/town_council_panel.gd`, `ui/resource_top_bar.gd`; `universe` in `ui/title_screen.gd`, `ui/spire_endgame_panel.gd` |
| V6 | `lab_voyage` and `lab_strategy` are the universe lab's calibration voyage | `sim/tools/lab_main.ail` lines 14, 19 import them; `mk/lab.mk` `lab-determinism` runs `lab_main.ail --entry shard` |
| V7 | AILANG has a native terminal module: raw keys, alternate screen, resize, host-owned cleanup | `std/terminal.ail` (`withTerminal`, `readEvent`, `TerminalKey`, `TerminalEvent`), ailang `2f807c563` |
| V8 | The six personas plus `UniformRandom` exist | `sim/strategy_runner.ail` lines 160–167 `PersonaKind` |
| V9 | The `ai/` service has stub, Gemini and OpenRouter providers, a spend ledger and a cache | `ai/provider.ail` `providerOf` (lines 41–45); `ai/spend.ail`; `ai/cache.ail` |
| V10 | A local-model client package exists | `sunholo/ollama_stream` 0.1.0 (`ailang-packages/packages/ollama-stream`) |
| V11 | A terminal UI package exists | `ailang pkg info sunholo/terminal_ui`: 0.3.0 (2026-10-11), modules `ui`, `events`, `widgets`, `transcript`, `adapter`, `text_field`; effects IO, Env |
| V12 | `std/process` reads output only from a finished command | `exec` returns `ProcessOutput`; `spawnProcess` offers `writeProcessStdin` and `closeProcessStdin`, no read (ailang `std/process.ail`) |
| V13 | §1.2: Semyonov's dose is flux × stopping power × tissue path (eq. 2), not the full (γ−1) m_p c² | arXiv:physics/0610030v2 §2.1 eqs. (1), (2); journal doi:10.1016/j.actaastro.2008.11.003 (Crossref) |
| V14 | §1.2: the canon wall mirrors every massive particle and admits only light | `stapledons-design` @ `37f233d` `physics/higgs-bubble.md` §2 property 1, §5, §6b |
| V15 | §1.2 profile table | `sunholo/relativity` 0.14.1 `medium.kineticFlux`, `glowInwardFlux`, `glowTemperatureAt` at φ = 0.56, 1, 2.15 × atanh 0.99, n_eff = IS-25 / IS-26, ε = 10⁻¹⁰, f_in = ½, R = 100 m (scratch AILANG run, not tracked) |
| V16 | §1.2: push fastest and under 1 % of free mass on 165 of 192 destinations | `AILANG=runtime/bin/ailang make loop-dominance` on `loop/ism-dose` @ `59d2c4e5` |
| V17 | §1.8: surface peak photon flux 450.8–451.0 (F2V), 668.5–685.5 (Sun), 666.6–667.8 (K2V), 753.5–754.3 (M1V 3650 K), 1042.8–1043.6 nm (M5V 3100 K, 1 PAL); PAR 400–700 nm 16.4, 11.0, 11.5, 6.1, 1.5 × 10²⁰ photons m⁻² s⁻¹; "M star planets could be a half to a tenth as productive as Earth in the visible"; rule a: peak absorbance at the peak incident photon flux | Kiang et al. 2007, arXiv:astro-ph/0701391 (Astrobiology 7(1):252), Table 2a and §2.2.1, opened |
| V18 | §1.8: M-dwarf plants "might even look black"; F-star plants may reflect blue with a screening pigment; K-star peak at 667 nm, "colors just like those on Earth" | Kiang 2008, *Scientific American* 298(4), opened |
| V19 | §1.8: F2V 6820 K, G2V 5770 K, K2V 5100 K; M4V 0.23 and M4.5V 0.184 suns | Pecaut & Mamajek 2013 dwarf table, version 2022.04.16, opened |
| V20 | §1.8: the CPL spin equation (eqs. 2–3); Earth k₂ 0.3, Q 12; Kasting et al. used Q 100; initial periods 10 h to 40 d "approximately equally likely"; CTL locks about 50× more slowly for an Earth; an Earth from a 3-day spin synchronises after 4.5 Gyr | Barnes 2017, arXiv:1708.02981 (Celest. Mech. Dyn. Astr. 129:509), §2.1, §2.4, §3, abstract, opened |
| V21 | §1.8: HZ Earth-mass planets by water content, 0.3 / 0.5 / 1.0 suns: 31/23/1, 60/220/12, 91/45/271 (ocean / dune / Earth-like) | Tian & Ida 2015, Nature Geoscience 8:177, doi:10.1038/ngeo2372, abstract and results, opened |
| V22 | §1.8: at or below 0.2 suns the 400–750 nm photons may not sustain Earth-like biospheres | Lingam & Loeb 2019, arXiv:1901.01270 (MNRAS 485:5924), abstract, opened |
| V23 | §1.8: an "Eyeball Earth" state: open water at the substellar point of an otherwise frozen synchronous planet | Shields 2019, arXiv:1909.04046 (ApJS 243:30), citing Pierrehumbert 2011 (ApJL 726:L8; the original was not reachable) |
| V24 | §1.8: vent communities "utilize chemosynthesis by sulfur-oxidizing bacteria to derive their entire energy supply" | Corliss et al. 1979, Science 203:1073, USGS abstract, opened |
| V25 | §1.8: Argentinosaurus 83,230 kg | Sellers et al. 2013, PLoS ONE 8:e78733, opened |
| V26 | §1.8: "masses of 200–250 kg are the most reliable upper estimates of known pterosaur size" | Witton & Habib 2010, PLoS ONE 5:e13982, abstract, opened |
| V27 | §1.8: the candela's 540 THz is 555.17 nm in vacuum; Wien's b = 2.897771955 × 10⁻³ m K | SI definition; CODATA 2018 (check values in `physics_test.ail`) |
