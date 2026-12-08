# R3-STRATEGY-SPIRE: Autonomous Self-Play Illumination, Decision-Quality Discipline, and the Spire-Coupled AI Director

**Status:** **Approved** 2026-12-08 (Mark, attended: *"great yes these all look good - proceed with the swarm"*; **OQ1–OQ5 answered as recommended**). Created 2026-12-08 from Mark's attended direction: *"a key thing will be that you can run simulations and game runs yourself, so we can optimise for physical accuracy, fun, strategy and interesting choices"*, *"im not sure you can kpi 'game fun' - perhaps look online for measures that may help you?"*, and *"write up a design doc for this and lets make sure we encode it in every game mechanics decision we do. we have also spoke about using ai to help guide the events of the game in an interesting direction - and link this to the spire influencing the game?"*
**Release:** R2 / R3 cross-cutting · **Milestone:** G3 of [R2 Voyage Life](https://github.com/sunholo-data/stapledons-design/blob/main/roadmap/r2-voyage-life.md) (*"The orchestrator draws library scenarios by beat and tension"*) plus a new project-wide gameplay-evaluation discipline row (no R3 roadmap row yet).
**Priority:** P1. Establishes how every strategy/event mechanic is evaluated without Goodharting a single "fun KPI", and unifies the canon Narrative Orchestrator with the Spire mystery.

**Implements** (`sunholo-data/stapledons-design`, pinned at `37f233d`):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6: non-negotiable pillar constraints on irreversibility, non-judgment, deep time, ship society, grounded strangeness, and human frailty.
- [features/future/narrative-orchestrator.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/narrative-orchestrator.md) (`M-NARRATOR`): `Quiet / Rising / Crisis / Resolution` beat pacing, multi-axis tension bands (`0..100`), thematic arcs, and candidate event selection that never overrides player choice.
- [features/future/spire-mystery.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/spire-mystery.md): the Higgs Generator Spire as the cross-universe constant; the Archive's core fused into the Spire's base (D-7 (5)); Archive confusion (`temporal calibration failure`, `self-referential error`, `causality violation warning`) as diegetic clues; *"Never Fully Explicit"*.
- [features/future/archive-crew-trust.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/archive-crew-trust.md) and [features/next/archive-voice.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/archive-voice.md): 0–100 trust scale (50 neutral, never shown as numbers), Archive integrity and witnessable confusion, captain–Archive dispute holds.
- [features/next/voyage-life-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/voyage-life-loop.md) §§1–4 and [features/next/crew-scenario-library.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/crew-scenario-library.md) §§1–4: Live/Skip pacing, standing orders, template slot-binding, and writing claims before tuning (*"a failing claim is a finding about the design"*).
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §§1–5 and [features/next/semantic-memory.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/semantic-memory.md) §5: inner crew state shaping outer contact, efficiencies/minds returning across light-lag, and cross-run déjà vu.
- Ledger (`design_docs/stapledon-mission.md`): **D-7** (every AI output recorded as a sim input; Archive fused into Spire base), **D-21** (numbers on screen only from sim fields; `noNumerals` in generated text), **D-67 / D-68** (in-world voice; never show what the ship cannot know; seed-replayable), **D-69** (closed 8-resource bubble; drive turns mass into light), **D-113** (`archive.memory_health` driving Spire sound degradation), **D-153 / D-156** (honest draws; *"one model, two uses"*).

**Depends on** (measured on `main` @ `46a421f4`):
- AILANG `v1.0.0-rc.5` (`runtime/bin/ailang`), `sunholo/relativity` `0.14.1`, `sunholo/celestial` `0.7.1`, `sunholo/worlds` `0.3.1`, `sunholo/observe` `0.2.2`, `sunholo/crew_core` `0.6.1`, `sunholo/social_dynamics` `0.4.1`, `sunholo/decisions` `0.4.0`.
- Wave 4 (`#526`) & Wave 5 (`#528`): `sim/lab_voyage.ail`, `sim/lab_strategy.ail`, `sim/strategy_decisions.ail`, `sim/ai.ail`, `ui/strategy_dock.gd`, `ui/archive_presence_view.gd`, `demos/ship_waypoints.gd`, `mk/m45.mk`.

**Estimated:** ~2,450 LOC (pure AILANG runner, Spire-coupled orchestrator, Godot headless playtest bot, tests, and Tailscale run-inspector artifact), 4 sub-milestones (`SD1`–`SD4`).
**Evidence:** every codebase claim has a row in the [Verification log](#verification-log), pinned to `46a421f4` (`stapledons-godot`) and `37f233d` (`stapledons-design`).

---

## Game vision alignment

Scored against [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) and the normative physics specs (`relativity-spec.md`, `higgs-bubble.md`).

| Pillar | Relevance | Score | Notes |
|---|---|---|---|
| **1. Choices Are Final** | ++ | +2 | Neither the self-play runner nor the Spire-coupled AI Director ever undoes, previews, or overrides a committed course or dilemma choice. Counterfactual regret is computed strictly offline in the developer evaluation harness (`make strategy-guardrails`), never exposed in-game as a branching preview. Every AI Director selection is recorded via `IRecord` (`D-7`) into `session.ndjson`, preserving irreversible seed replay. |
| **2. The Game Doesn't Judge** | ++ | +2 | Rejects a single scalar "fun" or "victory" KPI (Goodhart's Law). Uses Togelius's Quality-Diversity (`MAP-Elites`) illumination across 6 distinct Captain Personas (*Beacon-Sprinter*, *Ark-Shepherd*, *Earth-Tethered*, *Archive-Loyalist*, *Archive-Skeptic*, *Opportunist*) so wildly different value systems remain viable without moral scoring. |
| **3. Time Has Emotional Weight** | ++ | +2 | Evaluates decisions specifically on incommensurable temporal currencies: crew proper years (`shipYears`, aging featured households) vs. galaxy/Earth centuries (`earthYears`, losing Earth's living conversation on `comms_station` and risking late contact via `propagateExact`). |
| **4. The Ship Is Home** | + | +1 | Couples outer-voyage flight profiles (`sim/lab_voyage.ail`) to inner-ship life (`sim/strategy_decisions.ail`, `crew_core` cohorts, 2-slot Archive compute, and Archive trust disputes), closing the *Inner Shapes Outer* loop across multi-leg runs. |
| **5. Grounded Strangeness** | ++ | +2 | Replaces a disembodied fourth-wall "AI Storyteller" with **diegetic Spire resonance**: the Spire is already the one multicausal cross-universe structure (`spire-mystery.md`), and the Archive's core is fused to its base (`D-7 (5)`). When the AI Director biases candidate selection toward uncanny thematic echoes, the footprint appears only through Spire lighting, Spire hum (`D-113`), and `ArchivePresenceView`'s `"the_spire"` confusion clues—never explicit meta-UI. |
| **6. We Are Not Built For This** | + | +1 | Pacing beats (`Quiet → Rising → Crisis → Resolution`) prevent numb crisis spam while ensuring long skips and deep-time legs surface genuine psychological strain, Archive misremembering, and cohort fracture—including refusal and mutiny paths (`D-71`). |
| **Hard sci-fi authenticity (spec)** | ++ | +1 | All kinematics, $\gamma$, `oneMinusBeta`, and $E/c^2$ mass bills come unaltered from `sunholo/relativity` `0.14.1` and `core.planView`; all detections come from `sim/evidence.observeAtStop` (`shipSuite`, light-cone `seenAt`); all arrival world predictions use single-shot `propagateExact`. AI Director picks *only* from sim-verified legal candidates and can never fabricate atoms, alter $\beta$, or peek at `Target.history` (`D-68`). |
| **Net** | | **+11** | **Go.** Zero negative pillars. Two canon touchpoints (diegetic Spire tells on `M-NARRATOR` and bounded AI candidate selection under `D-7`) are surfaced explicitly as **OQ1** and **OQ2** below. |

---

## Problem

1. **Outer-voyage simulation and inner-ship strategy decisions are not yet closed into one self-play loop.**
   - `sim/lab_voyage.ail` (`544` LOC, V2) and `sim/lab_strategy.ail` (`379` LOC, V2) fly multi-stop 326 ly campaigns using the real passive detector (`observeAtStop` + `shipSuite`), but use one fixed `cruisePhi` and one fixed `stayYr` per strategy, with no finite reaction-mass reserve, Archive slot allocation, or crew/cohort crisis state.
   - `sim/strategy_decisions.ail` (`651` LOC, V3) models the 3 Relativistic Burn Profiles (`ConserveMass`, `StandardCruise`, `RelativisticPush`), Stopover Triage (`flyby_scan`, `orbital_survey_30d`, `deep_harvest_90d`), 2-Slot Archive Compute Allocation + Dispute Override, and mid-voyage crises, but has no multi-leg autonomous campaign driver over `lab_source`.
2. **Real Godot playthrough automation runs a static script, not an autonomous strategic player.**
   - `mk/m45.mk` (`make playthrough`, V4) drives Godot + `sim/ship.ail` over NDJSON on `tests/playthrough_min.json`, proving protocol/display parity, but cannot explore multi-leg strategic choices through `ui/strategy_dock.gd` (`235` LOC, V5) or produce qualitative think-aloud playtest diaries.
3. **Naive "fun KPIs" fail under Goodhart's Law.**
   - Optimizing a single scalar proxy (e.g., maximizing 33/33/33 choice entropy or average resource tension) rewards degenerate designs—turning decisions into uniform coin flips or repetitive upkeep taxes rather than *informed, situational, incommensurable trade-offs* (Meier/Johnson; Togelius MAP-Elites).
4. **The canon Narrative Orchestrator (`M-NARRATOR`) is unbuilt and disconnected from the Spire.**
   - Canon `narrative-orchestrator.md` (V7) defines beat/tension drama management (`R2-VOYAGE-LIFE G3`) as a purely disembodied backend meta-system, while `spire-mystery.md` (V8), `ui/archive_presence_view.gd` (`270` LOC, 5 states including `"the_spire"`, V6), and `D-113` Spire hum sit on the bridge without mechanical coupling to dramatic event curation.

---

## Goals and non-goals

**Goals:**
1. **Encode a project-wide Decision-Quality & Playtest Discipline** (no single "fun KPI") that governs every game-mechanics design doc, sprint, and evaluation round.
2. **Fast pure-AILANG multi-leg self-play & pathology guardrails (`SD1`):** couple `lab_voyage.ail` + `strategy_decisions.ail` so 6 procedural Captain Personas run 64+ multi-leg campaigns in `<15 s` on the strict VM, flagging dominant/dead choices, coin-flip lack of skill separation, early lock-in, and any physics/light-cone violation.
3. **Quality-Diversity (`MAP-Elites`) Persona Illumination (`SD1`):** map a 2D behavioral grid proving distinct human playstyles produce distinct, viable voyage trajectories and endings.
4. **Spire-Coupled AI Event Director (`SD2`–`SD3`):** implement `R2-VOYAGE-LIFE G3` in pure AILANG (`sim/orchestrator.ail`) with optional `D-7`-recorded Live AI curation (`purpose: "director"`) whose high-resonance interventions manifest *only* as diegetic Spire physical tells (light, hum, `ArchivePresenceView` `"the_spire"` confusion clues).
5. **Headless Godot Strategy Bot & "Think-Aloud" Persona Playtester (`SD4`):** drive the real Godot UI (`StrategyDock` + `ShipConsoles`) and `sim/ship.ail` strictly from player-visible state (`D-68`), emitting replayable `session.ndjson` files plus think-aloud Captain diaries for qualitative critique on the Studio Tailscale hub.

**Non-goals:**
- Any single numerical "Fun Score" gate that blocks CI or drives automated parameter hill-climbing without human/design review.
- Any fourth-wall UI exposing `"Orchestrator tension"`, `"Arc name"`, or `"AI Director picked X"` to the player (`D-68`).
- Any AI power to mutate physics, grant free resources (`D-69`), invent unauthored state transitions, or override a player's committed choice (Pillar 1).
- Save/load, undo, or in-game counterfactual branching previews (forbidden by Pillar 1).
- Explaining the Spire's origin explicitly (forbidden by `spire-mystery.md`, *"Never Fully Explicit"*).

---

## Design

One sentence: **Pure AILANG simulates and illuminates multi-leg strategic play across diverse personas while a Spire-coupled, `D-7`-recorded Director curates legal dramatic beats whose only in-world trace is the Spire's own anomalous resonance with the Archive.**

### D1. Package maths (`sunholo/*` — Gate 3)

No physics or probability formula is duplicated in GDScript, shaders, or the AI service:
- Relativistic leg durations, $\gamma$, `oneMinusBeta`, and $E/c^2$ mass consumption come strictly from `sunholo/relativity` `0.14.1` (`planBurnCoastBurn`, `kinematics.oneMinusBeta`, `medium.tripEnergy`) through `sim/core.planView`.
- Light-cone visibility and SNR budgets come strictly from `sunholo/observe` `0.2.2` (`lightcone.seenAt`, `photon`, `link`, `belief`) through `sim/evidence.observeAtStop`.
- Arrival world-state laws come strictly from `sunholo/worlds` `0.3.1` (`propagate.propagateExact` in a single unchained call over `lightAge + legEarthYears`).
- If multi-criteria utility helper primitives are generalized beyond `stapledons/sim`, they belong in `sunholo/decisions` (`0.4.0` → `0.5.0`) before reuse elsewhere; for `SD1` no upstream package change is required.

### D2. The Four Laws of Game-Mechanics Evaluation (Encoded Project-Wide)

Every feature that introduces or tunes a player choice, resource rate, or event trigger is evaluated through **four layers** grounded in computational game-design research—never a single scalar "fun KPI":

#### 1. Structural Decision Heuristics (Sid Meier & Soren Johnson)
Every player-facing decision card or console action must satisfy four structural checks at design and review time:
1. **Informed, not blind:** Every variable governing the trade-off (e.g., `shipYears`, `earthYears`, `massKg`, SNR/confidence, Archive slot opportunity cost) is visible on the player's card via `DisplayBinding` / `ComposedBinding` (`D-21`) *before* the `1.5 s` hold / double-press confirm.
2. **Incommensurable trade-offs (Apples vs. Oranges):** Options trade across genuinely distinct currencies (crew proper lifespan vs. reaction mass vs. Earth centuries vs. Archive trust/cohesion), never two differently priced bundles of the same scalar.
3. **Situational, not global:** Which option is strongest must flip across realistic board states (e.g., a close faint M-dwarf O₂ hint at low free mass favors *Conservative Drift* or remote scan; a high-SNR radio leakage at 28 ly with ample mass favors *Hard Relativistic Push*).
4. **Protected against dominant-strategy collapse:** (*"Given the opportunity, players will optimize the fun out of a game."*)

#### 2. Layer 1 — Pathology Guardrails (`sim/strategy_runner.ail`, Negative Red-Flag Checks)
Quantitative metrics in `make strategy-guardrails` test for **degeneracy**, not "fun":
- **G-PHYS (Hard CI gate):** 100% of simulated steps obey `oneMinusBeta > 0`, non-negative closed mass/resource bounds (`D-69`), light-cone `seenAt` (`0` reads of `Target.history` by any policy), and `VM == interpreter` byte parity.
- **G-DOM (Dominance & Dead-Option Flag):** Flags any burn profile, stopover stance, or Archive compute program chosen `> 80%` (dominant) or `< 5%` (dead) across the 6-persona × 4-preset matrix.
- **G-AGENCY (Anti-Coin-Flip Separation):** Compares situational personas against a seeded `UniformRandom` baseline; flags if informed play fails to separate from random clicking on its target survival/contact axis (proving decisions reflect board reading, not coin flips).
- **G-DRAMA (Browne *Ludi* Drama/Uncertainty & Iida Information Acceleration):** Tracks mid-voyage plan reversals (legs where fresh `observeAtStop` detections or shipboard crises change the next ranked target or burn profile) and flags early soft-locks (runs decided or stranded on Leg 1–2).

#### 3. Layer 2 — Quality-Diversity Persona Illumination (Togelius `MAP-Elites`)
`sim/strategy_runner.ail` defines 6 pure procedural Captain Personas reading *only* observable `Lead` + `StrategyLedger` state:
1. `BeaconSprinter` — prioritizes `LeadTechno`, spends mass on `RelativisticPush` to beat signal extinction, overrides Archive holds.
2. `ArkShepherd` — prioritizes `cohortCohesion`, `gardenYield`, and low crew proper-time strain; favors `DeepHarvest90d` when reserves dip below `45%`.
3. `EarthTethered` — minimizes cumulative `earthYears` per contact to keep `earth_link` alive across early home tiers.
4. `ArchiveLoyalist` — backs the Archive in disputes, prioritizes Archive integrity and calibration slots (`DeepSkyAstrometry` + `SignalDecryption`).
5. `ArchiveSkeptic` — refuses Archive recommendations when `confidence` is `unsure`, favoring empirical `OrbitalSurvey30d` and local `ConservativeLocal` stars.
6. `AdaptiveOpportunist` — dynamically switches burn profile and stopover stance from marginal mass/SNR/cohesion ratios.

Instead of ranking one persona "best", `sim/tools/strategy_eval.ail` projects all runs onto a **2D Behavior Illumination Grid** (*Temporal Divergence: Earth centuries spent* × *Voyage Character: Biological/Social Sanctuary vs. High-Risk Technosignature Chase*) and checks **niche coverage**: healthy mechanics illuminate distinct cells per persona with counterfactual regret (where swapping `Drift ↔ Push` on key legs materially alters whether a contact is caught alive or whether mass runs short).

#### 4. Layer 3 — Player-Visible-Only "Think-Aloud" Agent Playtests (`tools/strategy_game_bot.gd`)
A headless Godot script drives `ship_geometry_demo.gd` through `StrategyDock` (`open_strategy_station`, `ReasonCard`, `BurnProfilePicker`, `StrategyDecisionCard`) over a live `SimBridge` (`sim/ship.ail`) session:
- **Strict Information Firewall (`D-68`):** The bot reads *only* what a human player sees on HUD/cards/protocol view sections—never internal universe dials or hidden world histories.
- **Think-Aloud Protocol:** In persona-agent runs, at each leg commit and dilemma card the agent records a 2–4 sentence first-person decision diary (*what I noticed on the card, what sacrifice hurt, what felt confusing or repetitive*), followed by an independent **Design Critic** pass summarizing qualitative UX/narrative friction alongside the saved `session.ndjson` replay.

---

### D3. Pure Sim & AI Layer — The Spire-Coupled Event Director (`sim/orchestrator.ail`)

#### 1. Pure AILANG Candidate Pool & Beat State (`sim/orchestrator.ail`, `--strict-bytecode` clean)
The pure simulation owns all legality, state, and consequences:
- **State (`OrchestratorState`):**
  - `beat: Beat` (`Quiet | Rising | Crisis | Resolution`), advancing on cruise check-in boundaries and stopovers;
  - `tension: TensionAxes` (`faction: int`, `resource: int`, `archive: int`, `deepTime: int`, `discovery: int`, each `0..100`, derived deterministically from `CrewState`, `StrategyLedger`, `earthYears`, and `memoryHealth`);
  - `activeArc: Option[ArcKind]` (`ArcFaction | ArcArchiveDoubt | ArcSignalChase | ArcGenerations | ArcSpireEcho`);
  - `cooldowns: Map[string, int]` (ship-day / leg cooldowns per event template);
  - `spireResonance: float` (`0.0..1.0`, rising with cumulative relativistic crossings, proximity to `similar` déjà-vu worlds from protocol `2.14`, low Archive `memory_health`, and Spire tech-tree inspection).
- **Legal Candidate Generation (`legalCandidates`):**
  - Filters authored event/dilemma templates (`crew-scenario-library` + `strategy_decisions`) by hard state preconditions and cooldowns, yielding **2 to 5 legal `EventCandidate`s**, each with pre-authored pure-AILANG outcome tables and a computed `candidateResonance: float` (`0.0..1.0`).
  - Computes a deterministic pure-AILANG fallback pick (`seededPick`) using the dedicated `SAi` / `SOrchestrator` PRNG stream so offline runs (`AI=stub` or no key) require zero external service.

#### 2. Recorded Live AI Dramatic Curation (`sim/ai.ail` + `ai/service.ail`, Gate 4 & `D-7`)
When Live AI is enabled:
- `sim/ai.ail` adds `"director"` to `aiPurposes()` (with `kind: "text"`, `noNumerals: true` relaxed *only* to enum `candidate_id` token validation, or pure identifier matching `validEntityId`).
- At a `Rising` or `Crisis` beat with $\ge 2$ legal candidates, `sim` opens an `ai_request` (`purpose: "director"`) whose `context` carries *only* compact structural tags: current `beat`, `activeArc`, recent 3 choice tags, and the 2–5 legal `candidate_id`s with their trade-off axes.
- `ai/service.ail` prompts the configured fast model as a **dramatic story-editor constrained by Meier/Johnson & *Ludi* drama principles**: *"Select the single `candidate_id` from the legal list that creates the sharpest situational contrast with the Captain's recent pattern without repeating the last beat, and tag resonance (`calm | subtle | spire_echo`)."*
- The client sends the reply back as a standard `IRecord` intent (`session.ndjson`, `D-7`).
- **Validation & Replay Invariant (`sim/orchestrator.ail`):**
  - If `IRecord.body` names a `candidate_id` in the open request's legal set before `expiresTick`, that candidate fires (`ai_accepted`).
  - If `IRecord` is missing, cancelled (`offline`, `no_key`, `budget`, `timeout`), or names any ID outside the legal set, `sim` deterministically fires `seededPick` (`ai_fallback`).
  - Therefore: **AI can never hallucinate mechanics, break physics, or force outcomes, and `make replay` reproduces every recorded session byte-for-byte on both VM and interpreter.**

#### 3. Diegetic Link to the Spire ("Spire Influence" In-World)
Why does an AI guiding dramatic resonances make physical sense in *Stapledon's Voyage*?
- In canon (`spire-mystery.md`, `D-7 (5)`), **the Spire is a multicausal structure invariant across the recursion loop**, and **the Archive's core is fused directly into the Spire's base**.
- In-world, the Archive schedules ship maintenance diagnostics, flags deep-sky anomalies from sensor buffers, and surfaces historical recalls. When `spireResonance` is elevated (`>= 0.45`) and the Director selects a high-resonance candidate (`ArcSpireEcho`, `ArcArchiveDoubt`, a déjà-vu world echo, or an uncanny timely crisis):
  1. **No fourth-wall UI ever appears.** The player never sees words like *"Director"*, *"Orchestrator"*, or *"AI pacing"*.
  2. **Archive Presence Tell (`ui/archive_presence_view.gd`):** For that event's briefing or terminal interaction, `ArchivePresenceView` shifts to `"unsure"` (`0.45..0.75`) or `"the_spire"` (`>= 0.75`, counter-rotating basalt aurora in `interior/archive_presence.gdshader`).
  3. **Spire Light & Hum Tell (`demos/ship_lighting.gd`, `D-113` sound):** The Spire's bridge key-light and constant tonal hum briefly shift harmonic phase (`spire.pulse`), matching `D-101`'s diegetic interior sound rules.
  4. **Archive Confusion Clue (`spire-mystery.md` §Clue Taxonomy):** The Archive's in-world log notes a faint anomaly (*"Spire baseline drift preceded this diagnostic flag; compensating"* or *"Self-referential index collision in spire buffer"*), letting observant players piece together over decades—and across playthroughs—that **the Spire itself is leaning on the Archive's attention at pivotal forks in fate**.

---

### D4. NDJSON Protocol (Additive `2.21` in `SD3`)

- **`SD1` and `SD2`** require **no protocol wire change** (`SESSION_MINOR` stays `20`); self-play and guardrail tools run directly on `stapledons/sim`.
- **`SD3`** bumps `DIRECTOR_MINOR := 21` (`SESSION_MINOR := 21` via `7al`'s single-constant rule in `bridge/sim_bridge.gd` and `sim/protocol.ail`):
  - Adds `"director"` to `sim/ai.ail` `aiPurposes()`.
  - Adds an optional change-set section `"spire": {"resonance_band": "calm" | "attentive" | "echo", "presence_hint": "listening" | "unsure" | "the_spire", "clue_id": "" | "temporal_drift" | "self_ref" | ...}` containing **only diegetic presentation cues** (no raw floats that aren't bound, no hidden tension integers or candidate lists, honoring `D-21` and `D-68`).
  - Sessions requesting `2.1..2.20` omit `"spire"` and remain byte-identical.

---

### D5. Godot Presentation & Tailscale Run Inspector (`SD3`–`SD4`)

- **Bridge & Archive Terminal (`SD3`):**
  - `ArchivePresenceView` (`ui/archive_presence_view.gd`) and `ShipLighting` read `world.spire.presence_hint` / `resonance_band` when present, smoothly easing the Spire's aurora shader and bridge key-light pulse without blocking `0 ms` `StrategyDock` actions.
- **Headless Playtest Bot & Tailscale Run Explorer (`SD4`):**
  - `tools/strategy_game_bot.gd` runs headless (`--headless --script tools/strategy_game_bot.gd`) for N legs under a chosen persona seed, writing `session.ndjson` + `voyage_diary.json`.
  - `sim/tools/strategy_eval.ail` generates `data/lab/strategy_illumination_report.md` (and JSON for `build/tailnet_preview/runs/`): the 6×4 Persona Illumination Grid, Pathology Guardrail verdicts (`G-PHYS`, `G-DOM`, `G-AGENCY`, `G-DRAMA`), Counterfactual Regret highlights, and linked Think-Aloud Captain Diaries.

---

## Acceptance criteria

Every row is verified by an automated headless command (no GPU required for merges).

| # | Criterion | Command |
|---|---|---|
| **AC1** | Pure self-play runner (`sim/strategy_runner.ail`) and Spire orchestrator (`sim/orchestrator.ail`) pass type-check and `--strict-bytecode` with `VM == interpreter` bit-identical output | `PATH=$PWD/runtime/bin:$PATH make strict strategy-guardrails-parity` |
| **AC2** | Layer 1 physics & causality guardrail (`G-PHYS`): across 24 multi-leg runs (6 personas × 4 presets), `0` `oneMinusBeta <= 0` errors, `0` negative resource stocks, and `0` reads of `Target.history` by any policy (verified with a negative-control mutant check) | `PATH=$PWD/runtime/bin:$PATH make strategy-guardrails` |
| **AC3** | Layer 1 anti-coin-flip & non-dominance detector (`G-DOM`, `G-AGENCY`, `G-DRAMA`): negative-control fixtures (a rigged dominant-option table and a zero-effect coin-flip table) are deterministically flagged by `strategy_eval_test.ail` | `PATH=$PWD/runtime/bin:$PATH runtime/bin/ailang test --package sim` |
| **AC4** | Layer 2 Quality-Diversity illumination: across the 6 procedural Captain Personas on preset `stapledon`, at least 4 distinct cells of the 2D Behavior Grid are illuminated and `BeaconSprinter` vs. `ArkShepherd` diverge measurably on mean `earthYears` and `cohortCohesion` | `PATH=$PWD/runtime/bin:$PATH make strategy-illumination-check` |
| **AC5** | `D-7` AI Director determinism & sandboxing: an out-of-set or malformed `director` `IRecord` is refused into `ai_fallback` (`seededPick`), and a recorded `director` session replays byte-identically on VM and interpreter | `PATH=$PWD/runtime/bin:$PATH make orchestrator-replay-test` |
| **AC6** | Information firewall (`D-68`) & `D-21` binding audit: protocol `2.21` `"spire"` section exposes zero hidden universe dials, raw un-bound numerals, or candidate weights; `ui-theme-check` and `in-world-voice-check` pass | `make ui-theme-check in-world-voice-check` |
| **AC7** | Diegetic Spire coupling: elevated `spire.presence_hint == "the_spire"` transitions `ArchivePresenceView` to state `4` (`the_spire`) without blocking `StrategyDock` `0 ms` console switching | `make archive-npc-ui-test strategy-dock-test` |
| **AC8** | Layer 3 real Godot headless game run: `tools/strategy_game_bot.gd` completes a $\ge 3$-leg free-navigation campaign via `StrategyDock` + `SimBridge`, producing a valid `session.ndjson` that passes `replay.py --sim-only --vm-only` and emits a structured voyage diary | `PATH=$PWD/runtime/bin:$PATH make strategy-game-run` |
| **AC9** | Repo policy gates remain 100% green (`uid-guard`, `script-gate-lint`, `lint-precision`, `python-guard`, `session-minor-guard`, `ci-fast`) | `PATH=$PWD/runtime/bin:$PATH make ci-fast` |

---

## Sub-milestones and estimates

| ID | Sub-milestone | Est. LOC | Depends on | Deliverable |
|---|---|---|---|---|
| **SD1** | Pure AILANG Multi-Leg Self-Play Runner, Pathology Guardrails & `MAP-Elites` Persona Grid (`sim/strategy_runner.ail`, `sim/tools/strategy_eval.ail`, tests, `mk/strategy-eval.mk`) | ~850 | Wave 4 + Wave 5 (`46a421f4`) | `make strategy-guardrails`, `make strategy-illumination-check`, `data/lab/strategy_illumination_report.md` |
| **SD2** | Pure AILANG Spire-Coupled Event Orchestrator & `D-7` `"director"` AI Purpose (`sim/orchestrator.ail`, `sim/ai.ail`, `ai/prompt.ail`, strict parity + fallback tests) | ~650 | `SD1` | `sim/orchestrator.ail`, `make orchestrator-replay-test` (still on protocol `2.20` or gated behind `SD3`) |
| **SD3** | Protocol `2.21` (`spire` diegetic cues) + Bridge Spire / `ArchivePresenceView` Resonance Coupling (`sim/protocol.ail`, `bridge/sim_bridge.gd`, `ui/archive_presence_view.gd`, `demos/ship_lighting.gd`) | ~400 | `SD2` | Live Spire light/presence tells on high-resonance beats; `session-minor-guard` green at `21` |
| **SD4** | Headless Godot Autonomous Strategy Bot + Think-Aloud Playtest Diary & Tailscale Run Explorer (`tools/strategy_game_bot.gd`, `build/tailnet_preview/runs/`) | ~550 | `SD1`, `SD3` | `make strategy-game-run`, replayable bot `session.ndjson` + browseable diaries on `:8479` |

---

## Risks and mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| **Goodharting the guardrails:** agents tune numbers blindly just to clear a dominance percentage, flattening thematic flavour | Medium | High | Encode the `crew-scenario-library.md` §4 rule in `CLAUDE.md` and `SD1`: `G-DOM` / `G-DRAMA` emit diagnostic design findings in `REVIEW.md` (not silent auto-tuning targets), and every balance change must cite a Think-Aloud playtest diary + preserve pure-physics hardcore playability (`D-153 (3)`). |
| **AI Director latency or non-determinism stalling gameplay** | Medium | Medium | Follow `7av O3` (`D-180`) + `sim/ai.ail`: Director `ai_request` opens *ahead* of the beat boundary (during cruise chunk / approach) and never blocks `0 ms` UI or tick pacing; missing/late replies deterministically take `seededPick` (`ai_fallback`), and accepted picks are recorded via `IRecord` (`D-7`). |
| **Over-explaining the Spire or breaking the fourth wall** | Low | High | Enforce `in-world-voice-check` and `AC6`: zero meta-words (`orchestrator`, `director`, `arc`, `tension`) in any UI/lore string; Spire influence is felt *only* as subtle light/hum shifts and Archive sensor-confusion lines (`spire-mystery.md`). |
| **Protocol `2.21` minor bump breaking hard-coded minor-99 cap tests** | Medium | Low | Follow `7al` (`SimBridge.SESSION_MINOR`) and update the 6 protocol minor-cap test sites in one atomic commit checked by `make session-minor-guard`. |

---

## Open questions for Mark

1. **OQ1 — Diegetic Spire tells on the Narrative Orchestrator (canon amendment to `narrative-orchestrator.md`):**
   Canon `design-decisions.md` (`2025-12-06`) states *"The Narrative Orchestrator is pure backend; player never sees it or knows it exists."* May we amend this so the **orchestrator machinery** remains completely invisible (zero fourth-wall UI), while its high-resonance event selections cast **subtle diegetic physical tells through the Spire** (Spire bridge light/hum phase shift + `ArchivePresenceView` `"the_spire"` / `"unsure"` sensor-confusion clues)?
   - *Recommendation:* **Yes (invisible machinery, diegetic Spire tells).** Turns drama pacing from fourth-wall magic into a slow-burn physical clue to `spire-mystery.md`.
   - *Cost of choosing otherwise:* The Director remains purely disembodied backend logic with no physical link to the Spire.
   - *Default if unanswered:* **Yes**, behind a clean `spire_tells_enabled` parameter defaulting to `true`.

2. **OQ2 — Bounded AI candidate selection under `D-7` (canon clarification to `crew-scenario-library.md`):**
   Canon `crew-scenario-library.md` §2 states *"The model writes words, never outcomes."* May Live AI (`purpose: "director"`) **choose which of 2–5 sim-legal, pre-authored candidate events fires next** (recorded via `IRecord` for byte-identical replay, with deterministic pure-AILANG `seededPick` offline), while every outcome, resource delta, and physics number stays 100% authored in pure AILANG?
   - *Recommendation:* **Yes (bounded selection among sim-legal candidates; authored outcomes; `D-7` recorded).**
   - *Cost of choosing otherwise:* Event selection uses only pure-AILANG heuristic weights (`seededPick`), and Live AI only writes prose after selection.
   - *Default if unanswered:* **Yes** when Live AI is opted-in, identical `seededPick` fallback when offline/`AI=stub`.

3. **OQ3 — Can the Captain push back on Spire resonance via Archive compute slots?**
   In `SD3`/later, should assigning one of the ship's **2 Archive Compute Slots** to *Spire Baseline Damping* quiet volatile Spire-resonated events (giving a stressed crew calmer `Quiet` beats, at the opportunity cost of losing `SignalDecryption` / `BiosphereOptimization` throughput and suppressing rare Spire clues)?
   - *Recommendation:* **Yes (add `SpireDamping` as a 5th Archive program once Spire confusion has been witnessed at least once).** Creates a sharp Meier/Johnson situational trade-off between shipboard calm and cosmic discovery.
   - *Cost of choosing otherwise:* The player experiences Spire resonance passively until late-game Spire tech-tree upgrades.
   - *Default if unanswered:* **Defer `SpireDamping` to `SD3`**, keeping the current 4 Archive programs in `SD1`.

4. **OQ4 — CI enforcement vs. Design Review Findings for `G-DOM` / `G-DRAMA`:**
   Should `make ci-fast` hard-fail **only** on `G-PHYS` (physics/causality/truth-leak/crash/determinism) and negative-control unit tests (`AC1`–`AC3`, `AC5`), while dominance and persona-spread measurements (`G-DOM`, `G-DRAMA`, `MAP-Elites` grid) write to `data/lab/strategy_illumination_report.md` as required review evidence (never blocking CI on a design-taste threshold)?
   - *Recommendation:* **Yes (hard-fail invariants & negative controls; report balance/illumination as explicit review evidence).** Prevents agents from Goodharting numbers silently to appease CI.
   - *Cost of choosing otherwise:* Hard CI thresholds on choice percentages risk brittle false-reds and incentivize artificial 33/33/33 flattening.
   - *Default if unanswered:* **Yes.**

5. **OQ5 — Execution order (`SD1` self-play & bot before `SD3` protocol `2.21` bump):**
   Should we execute `SD1` + `SD2` + `SD4` (self-play runner, Persona Illumination Grid, pure Spire Orchestrator, and Godot headless Strategy Bot on current protocol `2.20`) first so we immediately get real campaign runs and playtest diaries, then wire protocol `2.21` live Spire shader/hum cues in `SD3`?
   - *Recommendation:* **Yes (self-play + headless Godot runs first on `2.20`, then `2.21` wire cues).** Gets autonomous game runs working immediately with zero protocol churn.
   - *Cost of choosing otherwise:* Bumping `SESSION_MINOR` to `21` up front touches protocol guards before the orchestrator's resonance distribution is measured across real runs.
   - *Default if unanswered:* **Yes.**

---

## Design-repo changes this needs

Once Mark confirms **OQ1** and **OQ2**, one small follow-up PR to `sunholo-data/stapledons-design` updates:
1. `features/future/narrative-orchestrator.md` & `vision/design-decisions.md` (§ *Narrative Orchestrator: Behind the Scenes*): note that while orchestrator machinery never breaks the fourth wall, high-resonance selections manifest diegetically through the Spire–Archive interface (`spire-mystery.md`).
2. `features/next/crew-scenario-library.md` §2: clarify *"The model writes words and may select among sim-legal candidate IDs (recorded via D-7), never unauthored outcomes or numbers."*

---

## Deliverables

- `sim/strategy_runner.ail` + `sim/strategy_runner_test.ail` (multi-leg closed-loop campaign runner coupling `lab_voyage` + `strategy_decisions` across 6 procedural personas).
- `sim/orchestrator.ail` + `sim/orchestrator_test.ail` (pure beat/tension/Spire-resonance event director + `D-7` `"director"` AI candidate validation and `seededPick` fallback).
- `sim/tools/strategy_eval.ail` + `sim/tools/strategy_eval_test.ail` + `mk/strategy-eval.mk` (Layer 1 Pathology Guardrails + Layer 2 `MAP-Elites` Persona Illumination report generator).
- `tools/strategy_game_bot.gd` (+ `.uid`) (Layer 3 headless Godot autonomous Captain bot driving `StrategyDock` + `SimBridge` from player-visible state, outputting replayable `session.ndjson` + voyage diaries).
- Protocol `2.21` `"spire"` diegetic cues wired to `ui/archive_presence_view.gd` and `demos/ship_lighting.gd` (`SD3`).
- Project-wide rules encoded in `CLAUDE.md`, `.agents/skills/stapledons-design-doc/SKILL.md`, and `.claude/skills/game-vision-designer/SKILL.md`.

---

## Verification log

Pinned to `stapledons-godot` @ `46a421f4` and `stapledons-design` @ `37f233d` (measured 2026-12-08).

| # | Claim | Command | Result |
|---|---|---|---|
| V1 | Repo HEAD is `46a421f4` on AILANG `v1.0.0-rc.5` with `relativity 0.14.1`, `celestial 0.7.1`, `worlds 0.3.1`, `observe 0.2.2` | `git rev-parse --short HEAD && runtime/bin/ailang --version` | `46a421f4`, `AILANG v1.0.0-rc.5`, `sim/ailang.toml` pins `0.14.1 / 0.7.1 / 0.3.1 / 0.2.2` |
| V2 | `sim/lab_voyage.ail` (544 LOC) and `sim/lab_strategy.ail` (379 LOC) run passive-detector voyages (`observeAtStop` + `shipSuite`) with fixed `cruisePhi` / `stayYr` per strategy | `wc -l sim/lab_voyage.ail sim/lab_strategy.ail` & `read_file` ll. 1–90 | `544` and `379` lines; `Strategy` record carries fixed `cruisePhi` and `stayYr`, uncoupled from `StrategyLedger` |
| V3 | `sim/strategy_decisions.ail` (651 LOC) implements 3 burn profiles, stopover triage, 2-slot Archive compute + dispute hold, and 3 mid-voyage crises | `wc -l sim/strategy_decisions.ail` | `651` lines; strict-VM clean, 20/20 unit tests passing in `#528` |
| V4 | `mk/m45.mk` drives Godot + `sim/ship.ail` playthroughs on static `tests/playthrough_min.json` and verifies `session.ndjson` via `tools/replay.py` | `read_file mk/m45.mk` ll. 1–50 | `scene-session-fixture` runs `SCRIPT=tests/playthrough_min.json`; `replay-scene` checks byte-exact VM replay |
| V5 | `ui/strategy_dock.gd` (235 LOC) and `demos/ship_consoles.gd` expose `0 ms` `open_strategy_station()` across Bridge and Commons | `wc -l ui/strategy_dock.gd` | `235` lines; `strategy-dock-test` 56/56 passing on `46a421f4` |
| V6 | `ui/archive_presence_view.gd` (270 LOC) implements all 5 canonical non-human Spire states including `"unsure"` and `"the_spire"` | `wc -l ui/archive_presence_view.gd` & `read_file` ll. 17–49 | `270` lines; `STATES = ["listening", "answering", "unsure", "failing", "the_spire"]` |
| V7 | `sim/ai.ail` (317 LOC) opens PRNG-seeded `ai_request`s and validates `IRecord` replies with `ai_accepted` / `ai_fallback`; current `aiPurposes()` has 6 purposes without `"director"` | `read_file sim/ai.ail` ll. 73–82 | `317` lines; `aiPurposes() = ["line", "news", "archive", "probe", "crew_reply", "feed"]` |
| V8 | `bridge/sim_bridge.gd` current `SESSION_MINOR` is `20` (`REACH_MINOR := 20`), and minor `15` (`ARCHIVE_MINOR`, `D-113`) already carries `archive.memory_health` for Spire sound degradation | `read_file bridge/sim_bridge.gd` ll. 61–89 | `ARCHIVE_MINOR := 15`, `REACH_MINOR := 20`, `SESSION_MINOR := 20` |
| V9 | Canon `narrative-orchestrator.md` (`R2-VOYAGE-LIFE G3`) specifies `Quiet/Rising/Crisis/Resolution` beats and backend invisibility (`design-decisions.md:563`), while `spire-mystery.md` specifies the Spire as cross-universe constant with Archive confusion clues | `git -C /tmp/ctx/stapledons-design rev-parse --short HEAD` & `read_file` | Canon SHA `37f233d`; both docs Planned, cross-referenced in `Design-repo changes this needs` |
