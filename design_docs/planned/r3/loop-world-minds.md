# R3-LOOP-WORLD-MINDS: a society that reacts

**Status:** Approved 2026-12-17 (design only; nothing built): direction by **D-206**, the open questions by **D-208** (Mark, attended: *"I accept all 17"*; OQ-M1..OQ-M17 resolved as recommended). Publishing `sunholo/social_dynamics` 0.5.0 awaits a separate yes. Earlier: Direction approved by Mark (attended, 2026-12-17; ledger **D-206**): *"I guess we also need to start modelling the planet reactions to us - do we have that covered anywhere yet? we were htinking for minds it would follow a similar process as internal social dynamics, to stress the internal vs external aspects"*, then *"and does this take account of social grousp influence on each other? both internal and external"*, then, shown the gaps and the proposal, *"yes great - please continue"*. Widened the same day: *"so we will also have inter-galactic relationships and attidudes, once we have connected groups"*, corrected to interstellar (*"interstella not inter galactic"*): relationships between the civilisations of our galaxy, the interworld web of D-191. That is §7.
**Release:** R3, a slice of [R3-LOOP-LAB](loop-lab.md) (D-185: new rules go into the `sim/loop/` kernel and the TUI first). It fills the node of the L3 web (loop-lab §3.1, D-191). No new roadmap row.
**Priority:** P1. The strike, landing and bubble-sharing acts of [loop-landing-contact.md](loop-landing-contact.md) and the support measure of `loop-tech.md` §3.6 (D-198) have no consequences without it.

**Implements** (`sunholo-data/stapledons-design` at `b5efb7a`, and open PR #68 at `487efd5`):
- [vision/core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md) §§1–6.
- [features/next/inner-shapes-outer.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/inner-shapes-outer.md) §1 ("one engine, two tempos"), §3, §4 (the civilisation model: values, stability, trust towards the ship and each other civilisation), decision 3 (civilisations talk once they know of each other).
- [features/next/civ-mirror.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/civ-mirror.md) §1 (the mirror table), §2 (tiers T1–T3; deterministic statistics), §3 (what reaches a world, and when), §4 (a world's simulation), open question 2 (Earth as a world: answered yes here).
- [features/next/contact-console.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/contact-console.md) §3 (the contact ladder), §5 (voice and consent), §7 (alien values in the same engine; a declared table from value axes to engine parameters), decisions 1 (a bubble forms only in a spinning hole's ergosphere), 2 (unauthorised transmissions), 5.
- [features/future/bubble-society.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/bubble-society.md) (factions, tension, the society state spectrum; consequences visible, mechanics hidden).
- [vision/premise-and-loop.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/premise-and-loop.md) §1 (the ship brings the news), §3 ("what you build changes the odds"), §4 (the loop is the secret).
- [features/next/galactic-web.md](https://github.com/sunholo-data/stapledons-design/blob/design/contact-and-landing/features/next/galactic-web.md) (PR #68, open): §2.1 nodes, §2.2 messages on the light cone and the event queue, §2.3 gift multipliers, §2.4 answer/relay/contact rules and the cascade bound, §2.5 Earth as a node, §2.6 the firewall, §2.7 cost, §6.2–§6.5 other travellers and the forge, §7 play styles, §8 the web panel, OQ-W14–OQ-W17, OQ-W25. §16 below lists where this doc builds on it, extends it, or disagrees.
- Ledger: D-7, D-11, D-20, D-21, D-68, D-71, D-75, D-185, D-187, D-191, D-197, **D-198** (support per sender), **D-203** (the strike; sharing the bubble is guarded), **D-206**.
- This repo: [loop-landing-contact.md](loop-landing-contact.md) §3.1, §4.7, §5, **§6 (`ActEvidence`, the interface this doc consumes)**; `loop-tech.md` §3.6 and OQ-S1–OQ-S8 (branch `design/loop-tech`, `60f83a0e`); [inner-outer-town-and-contact.md](inner-outer-town-and-contact.md) IO1.3b (the unauthorised escalation ladder), IO2 (the contact ladder; the perturbation network, `sim/contact_network.ail`), IO3; [loop-lab.md](loop-lab.md) §1.5 (ship life), §3.1; `sim/loop/CONTRACT.md`; `tools/loop_firewall.sh`.
- Packages: `sunholo/social_dynamics` 0.4.1 (evidence an observer must actually receive: `relationships.deliver` refuses a delivery before its `notBefore`, and `appraisalContext` shows an observer only what it knows); `sunholo/crew_core` 0.7.0 `cohorts` (integer mood and trust bands, seeded draws, a cohort swayed only by its own voice); `sunholo/worlds` 0.6.0 `history` (epochs and endings; no upheavals yet). All three are the registry's latest (`ailang pkg info`, 2026-12-17).
- Standing orders: visual UI first (2026-10-28); the Archive teaches the real science of each feature (2026-10-28); physics and departures documented with a pure option (2026-11-12, D-187, D-197).

**Depends on:** AILANG v1.0.0. `sunholo/social_dynamics` 0.5.0 with the new `influence` module (§15; WM0). `sunholo/worlds` 0.7.0 with the keyed upheaval stream `history.upheavalsIn` that `loop-tech.md` OQ-S4 proposes (WM3). `sunholo/crew_core` 0.8.0 for the ship's cohorts (WM6). The D-198 scalar (`loop-tech.md` T2s) or this doc's WM1, whichever lands first (§5.3). The L3 web's message queue (galactic-web §2.2, slice L3a) for §7.

**Estimated LOC:** 2,400–3,400 including tests over ten milestones of 60–90 minutes each, plus about 450 in the package. Planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-17. **ALIGNED** (net +9, no pillar negative): go.

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | ++ | +2 | Every act becomes evidence that reaches a world at its light delay and moves its people's anchors; nothing recalls it. A world remembers the landing for a century, a strike for longer, and tells its neighbours. |
| The Game Doesn't Judge | ++ | +2 | No reputation, no karma, no "the galaxy approves". The same strike is relief to a faction that feared the target and horror to one that traded with it. Support is never shown (D-198, D-68); the ship sees beams start and stop, voices, and news. |
| Time Has Emotional Weight | ++ | +2 | Friends forget on a half-life. A bloc 25 light-years across needs 50 years for one round of council. The people who asked the question are not the ones who hear the answer, and the faction that loved the ship may have lost power by the time its light says so. |
| The Ship Is Home | + | +1 | The ship's cohorts sway each other with the same rule (scale a), a civilisation's philosophy can move a cohort (scale c), and the crew's voice colours how a world hears the ship. |
| Grounded Strangeness | + | +1 | Influence follows the most tested model of group opinion (Friedkin–Johnsen, validated on small and medium groups); alien temperaments are value axes with a declared mapping (contact-console §7); nothing crosses faster than light. |
| We Are Not Built For This | + | +1 | The ship never knows what a world thinks, only what its light said years ago. Its own people can be swayed by a world it will never see again. |
| **Net** | | **+9** | **Go.** |

**Decision quality (gate 7)** is §11. In short: every act's card shows what the ship knows of the receiving society and how old that knowledge is (D-21); the currencies are free mass, both clocks, the crew's cohesion and each world's attitudes (which the ship sees only as effects); the right act flips with the world's factions as last heard, its neighbours and its distance; the four loop personas and the five galactic-web styles must land in different places, and a pathology guardrail flags any act that is always right.

## Problem

1. **Worlds do not react.** The loop kernel has no contact yet (L3 is planned). `loop-landing-contact.md` §6 emits `ActEvidence` for every act, and its M4 ships "a consumer stub that records evidence and changes nothing". The strike (D-203) and sharing the bubble have no consequence beyond physics.
2. **Support is a lone number.** D-198's σ (`loop-tech.md` §3.6) is one scalar per sender: contacts raise it, a half-life and upheavals lower it. Mark asked the same day for "a similar process as internal social dynamics" and for groups influencing each other. A scalar cannot schism, cannot hold two opinions of the ship at once, and cannot be argued round by a neighbour.
3. **The galactic web's node is statistical.** PR #68 §2.1 makes a world "its history plus its knowledge, temperament and trust" with seeded rules, and says "civ-mirror can replace the rules without changing the web" (OQ-W15). Nothing designs that replacement.
4. **The old perturbation network decides in one message.** `sim/contact_network.ail` (IO2, read 2026-12-17, not ported): `stepInterCivLinks` makes a League or a War from a single introduction by fixed float thresholds (`pairCompatible`: consensus sum ≥ 0.70 or reverence ≥ 0.75, expansion < 0.78; war if either expansion ≥ 0.70); a world's state is one `CivStatus` enum; league relays fire every 1,500 years. It has the right ingredients (arrival times, sub-light probes at 0.1c, leagues, wars, relays toward Sol) and the wrong dynamics.
5. **The ship's cohorts do not sway each other.** `crew_core` 0.7.0 `drift` moves each cohort's trust toward a target set only by its own voice and grievance (`driftOne`). The engine the world model should share has no group influence at all.
6. **No package holds a group-influence rule.** `social_dynamics` 0.4.1 has directed relationships and evidence-gated appraisal but no opinion dynamics, and its sessions are bounded ("century-long unbounded campaigns are outside this experimental release", AGENT.md). `worlds` 0.6.0 has no events inside a technological span.

## Goals and non-goals

**Goals.**
1. Each touched civilisation is a **society**: 2–5 factions with a temperament (value axes), a share of power, attitudes (trust and fear of the ship, openness, attitudes to known worlds) and unrest. Pre-technological minds have a simpler form. Earth is a society.
2. **One influence rule at every scale**, Friedkin–Johnsen, in integer arithmetic, in `sunholo/social_dynamics` first: cohort ↔ cohort, faction ↔ faction, ship ↔ world, world ↔ world. Between bodies, influence travels as evidence delivered at light delay.
3. **Lazy and cheap.** A world is computed only when something reaches it or someone looks at it; between events it moves in closed form. Untouched worlds stay at their history.
4. **Support is an output.** D-198's σ is the factions' trust weighted by power; a one-faction world reproduces D-198 bit for bit.
5. **Outputs** worlds do back: beaming or silence, answers, schisms and upheavals, blocs, arms races, guarding or spreading bubble technology, and unauthorised acts by a faction.
6. **The web** (§7): attitudes between worlds built only from evidence that has arrived, blocs nested on the same rule, the ship's place in it, bounded edges, and a picture of it from the ship's knowledge.
7. **D-68 holds:** all of it lives in the truth; the View carries only what light brought the ship.

**Non-goals.**
- Physics of the acts (owned by `loop-landing-contact.md`), the message queue's geometry (galactic-web §2.2), salvation paths (galactic-web §9), and support's thresholds and gains (D-198: kept, not re-tuned).
- Individuals on worlds (civ-mirror T1). A faction is T2; populations (T3 compartments) are not modelled yet.
- Repulsive influence. It is the pure option, off by default (§2.4; the evidence for it is weak).
- AI deciding anything. Words only (D-7, D-20).

## Design

### 0. The model on one page

| Piece | Rule | Where |
|---|---|---|
| Opinion | Each faction holds attitudes in ppm (0 to 10⁶): trust in the ship τ, fear of the ship φ, openness ω, and τ_k, φ_k toward up to 8 known worlds k | §1 |
| Influence | **x(t+1) = Λ W x(t) + (I − Λ) u**, W row-stochastic, λ_i = 1 − w_ii (FJ's coupling condition), applied per attitude | §2 |
| Own experience | Delivered evidence moves the faction's **anchor** u_i: gain u += g·r·(1 − u) for a welcome act, hit u −= g·|r|·u for an unwelcome one, where r is the faction's appraisal | §3 |
| Others' opinion | A neighbour's account, Earth's beam, a bloc's word: a **stubborn virtual agent** in W whose value is the last delivered message | §2.3, §7 |
| Forgetting | Anchors and attitudes halve every H years (one H per world, D-198); upheavals multiply by (1 − h). Both are uniform scalings, so they need no re-settling | §4 |
| Support | **σ = Σ p_i τ_i** (power-weighted trust). Beam while σ ≥ 0.2, answer while σ ≥ 0.5 (D-198) | §5 |
| Tempo | State is committed only at events (deliveries, upheavals); between them a view is computed, never stored. Rounds are a month; any start settles within 64 rounds | §4 |
| Web | Worlds keep attitudes only toward worlds they have heard; alliances by offer and acceptance across light-years; a bloc acts as one only after a council round of 2 × its diameter | §7 |

### 1. A world's minds

#### 1.1 Temperament: the engine's five axes

Contact-console §7 asks each species to declare its own value axes "plus a published mapping from those axes to the engine's parameters". The engine reads five axes, the five already seeded per world by IO2 (`contact_network.seedAlienValueProfile`) and named in contact-console §7's examples. A species' own named axes (its words, D-7) map onto these five by a declared table per species; the engine never sees the words.

| Engine axis (ppm) | What it means | Engine parameter it sets (all Design) |
|---|---|---|
| `consensusTempo` | decides together, slowly | susceptibility λ_i = 0.2 + 0.6·c (0.2–0.8, so ρ(ΛW) ≤ 0.8); a world's quorum for joint acts = 0.5 + 0.25·c of power |
| `silenceCourtesy` | silence is courtesy; contact is intrusion | openness anchor ω₀ = 1 − s; appraisal of being seen and landed on is lowered (§3.3) |
| `entropyDread` | fear of ending | every fear gain ×(0.5 + e) |
| `expansionDrive` | appetite for risk and reach | maps and drives welcomed; lower threshold for rivalry; spreads what it is given to allies |
| `archivalReverence` | memory and commitments | the world's half-life **H = 10^(1 + 2·a) years**: 10 to 1,000 years, exactly loop-tech's per-civilisation range (OQ-S8), from the power-weighted mean at seeding |

Human factions use the same five axes; Earth's are authored (§1.4).

#### 1.2 Factions of a technological world

A society is **seeded the first time evidence about the ship reaches the world** (its first touch), never before. Every draw is keyed by (run seed, world id, purpose), as `lab_source` keys its draws.

- **Count:** n = 2 + a keyed integer in 0..3 (2–5, Design, from D-206).
- **Temperament:** the world's own five axes (IO2's range 0.05–0.95) plus a keyed offset per faction per axis in ±0.3, clamped. One species' factions are kin, not clones.
- **Power p_i:** keyed weights apportioned to sum exactly 10⁶ (`crew_core` `apportion`, largest remainder).
- **Anchors at the first touch:** τ from the world's first-contact σ₀ (loop-tech §3.6: "from L3's contact openness and trust towards the ship; until L3, from a keyed Design draw"), shifted per faction by its openness: u_τ,i = σ₀ + (ω_i − ω̄)/2, clamped. φ starts at 0; ω at ω₀.
- **Unrest ν_i** starts at 0.
- **History state** gates which form applies: `PreTech` → §1.3; `Technological` → this section; `Transcended` → one faction, λ = 0 (Design: inscrutable, galactic-web OQ-W9); `Remnant`, `Ecocide`, `Sterile`, `Microbial`, `Complex` → no society (nobody to react). When a history ends (`endT`), the society ends with it: σ = 0, no transmitter (D-198).

#### 1.3 Pre-technological minds

Two or three **communities** (Design), attitudes **awe** (stored as τ) and **fear** (φ) only, no σ (they cannot beam), and only the channels a pre-technological people can perceive: `seen_*`, `streak`, `landed`, `crush`, `signal` by images and lamps (`loop-landing-contact.md` §3). A magnitude 15.9 flash is not among them.

What it changes: when the world's history reaches `techT`, the technological society is seeded from its communities' state. Their awe and fear become the first factions' anchors toward the ship (a remembered visitor), and the myth class is recorded: **Renaissance** (awe ≫ fear), **Wanderer cult** (awe and fear both high), **Schism** (two communities ≥ 0.6 apart): IO2's `PreTechEvolution` classes, kept. The lead to technology may shift per galactic-web §2.3's last row (Design, pure option: no shift). Wanderer Mythology holds: no canonical reaction.

#### 1.4 Earth's society

Earth is touched from the first tick. Its factions are authored, not drawn; their names are words (D-7 fallback names below), their numbers Design:

| Faction (offline name) | Leans toward | Power at start | Temperament sketch |
|---|---|---:|---|
| **Builders** | stay and engineer a salvation path | 0.35 | consensus mid, dread mid, expansion mid, reverence high |
| **Leavers** | diaspora and arks | 0.25 | expansion high, reverence low |
| **Doubters** | the doom is the ship's word alone (premise §1: the ship's records are the only evidence until Earth's astrometry confirms) | 0.25 | dread low, silence high, reverence mid |
| **Listeners** | the wider web; other minds' philosophies | 0.15 | silence low, consensus high |

All anchors start at τ = 1, so Earth's σ starts at 1 (D-198). Its H is 100 years (D-198 OQ-S1), set directly, not from reverence. What the ship beams home is appraised per faction (§3.4), which is how IO2.1's effects ("bolsters SargassoShelter", "risks Earth political fracture unless paired with technical hope") become reactions rather than switches. Which salvation path Earth builds follows its ruling faction's stance (an extension of galactic-web OQ-W25 "by its seeded temperament": OQ-M11).

#### 1.5 The scalar form

A world with no society (untouched) has no σ that matters: nobody there is sending to the ship. A world **can be run as one faction** (p = 10⁶, λ = 0). That is D-198's scalar exactly (§5.2), and it is galactic-web's statistical node (§2.1, OQ-W15): one temperament, one trust. L3a can be built on one-faction societies and switched to factions by a setting.

### 2. The rule: Friedkin–Johnsen

#### 2.1 The equations

DeGroot (1974) has each member revise toward a weighted average of the others: x(t+1) = W x(t). In a connected group that ends in consensus. Friedkin and Johnsen (1990) added a pull back toward each member's own starting position, set by exogenous conditions: in the paper's notation **Y_t = α W Y_{t−1} + β X B** (their eq. 5), with the reduced form **Y_∞ = [I − αW]⁻¹ β Y_1** (their eq. 6), and the constraints "β_t = 1 − α_t" and "Σ_j w_ij = 1" for proportionate effects. The later form gives every member its own susceptibility (Friedkin & Johnsen 2011; as stated by Proskurnikov & Tempo 2017, §6):

    x(t+1) = Λ W x(t) + (I − Λ) u,        Λ = diag(λ_1 … λ_n), λ_i ∈ [0, 1]
    x*     = (I − Λ W)⁻¹ (I − Λ) u         (when ρ(ΛW) < 1)

- **W** is row-stochastic: w_ij ≥ 0, each row sums to 1. Row i is whom faction i listens to.
- **u** is each member's anchor (FJ's "prejudice"); FJ traditionally take u = x(0). Proskurnikov & Tempo note the prejudice "may be independent of the initial opinion x(0) and caused by media or some other communication sources". Here u is the faction's own appraisal of the evidence it has received (§3), which is exactly that.
- **The coupling condition** 1 − λ_i = w_ii ("the levels of agents' anchorage to the initial opinions are determined by their self-confidence weights", Proskurnikov & Tempo §6) is adopted. It is what makes a lone faction exact: w_11 = 1 gives λ = 0 and x ≡ u.
- **Convergence:** ρ(ΛW) < 1 whenever every member is anchored (λ_i < 1) or influenced by one who is (Proskurnikov & Tempo, Theorem 21). Here λ ≤ 0.8 for every faction, so ρ(ΛW) ≤ 0.8.
- **No consensus:** with anchors the group settles into lasting disagreement, every settled opinion a convex combination of the anchors (Proskurnikov & Tempo: "V is stochastic").

Each attitude (τ, φ, ω, τ_k, φ_k) runs the same W and Λ with its own anchors. Temperament axes are fixed per faction except under a philosophy (§3.4), which moves them by the same rule with self-weight 0.9 (Design).

#### 2.2 How W is built in a world (similarity-biased, Design)

For faction i with temperament v_i and the world's other factions j:
- **Kinship** K_ij = 10⁶ − mean over the five axes of |v_i − v_j| (ppm).
- **Self-weight** w_ii = 1 − λ_i (§1.1), unless no other faction passes the cut below, in which case w_ii = 1.
- **Off-diagonal** w_ij ∝ p_j · (K_ij − κ_cut) for K_ij > κ_cut = 0.6, else 0, scaled to fill 1 − w_ii, apportioned in integers so the row sums exactly 10⁶.
- **Virtual agents** (§2.3) take a share of the off-diagonal budget, at most 0.3 of it in total (Design).

The cut is Flache et al.'s second class, similarity-biased influence: factions too unlike each other stop listening. That keeps factions apart; it never pushes them apart (§2.4).

#### 2.3 Influence from other bodies: delivered evidence as stubborn virtual agents

Proskurnikov & Tempo show how fixed outside positions enter the model: "virtual" agents that are stubborn (w = 1 on themselves), whose opinions never move. Every influence from outside a body enters that way:

| Virtual agent in a world's network | Its value | Updated when | Weight from faction i |
|---|---|---|---|
| A neighbour world k's account | k's attitudes in its last account (its σ-like trust of the ship, its fear, its attitudes to third worlds) | an account from k is **delivered** (sent + d_ik) | ∝ τ_i,k (i's trust of k) |
| Earth's word (for worlds Earth has reached) | as above, Earth's account | delivery | ∝ τ_i,Earth |
| A bloc's word (§7.3) | the bloc's stance as the member last heard it | delivery | ∝ membership |
| On the ship: a world's philosophy | the philosophy's position | delivery to the ship | ∝ the cohort's porosity (IO1 curricula) |

So **influence between bodies is only delivered evidence.** Between deliveries the virtual agent holds the last value it received. This is the same rule as `social_dynamics`'s `deliver` (a delivery before `notBefore` is refused) and galactic-web §2.2 (messages arrive at sentT + distance). The world ↔ world network is therefore never a delayed continuous system: each body runs a finite, delay-free FJ whose outside inputs change only at arrivals.

#### 2.4 Why groups polarise instead of averaging (and what this model does)

Pure averaging (DeGroot) cannot polarise: opinions "will never move outside of the range of initial opinions", and a connected group reaches consensus (Flache et al. 2017). Anchoring (FJ) keeps disagreement alive but still narrows it. In this model polarisation comes from three honest sources:
1. **The same news, read through different values.** A landing is welcome to an open faction and an intrusion to a reticent one (§3.3), so anchors move apart even though influence only pulls together. SD-10: three factions at 0.5 see a landing; their anchors go to 0.82, 0.58 and 0.26 (spread 0.56); influence brings the settled spread to 0.40, or 0.44 when the open and reticent factions no longer listen to each other.
2. **Similarity bias** (§2.2): ties break when kinship falls below the cut, and a schism (§6.2) cuts them on purpose.
3. **Power moves at upheavals** (§6), so the faction that rules can change suddenly even when opinions drift slowly.

Repulsion (moving away from a disliked source) is **off**: an experiment designed to find it "do[es] not support the existence of negative social influence" (Takács, Flache & Mäs 2016), and Flache et al. call its micro-evidence the class's main limitation. It stays a pure option for the lab (OQ-M5).

#### 2.5 Integer arithmetic

- All opinions, weights, anchors and powers are integers in ppm (S = 10⁶). One step: `x_i ← (λ_i · ⌊Σ_j w_ij x_j / S⌋ + (S − λ_i) · u_i) / S`, integer division, all values non-negative, so floor is the only rounding. VM and interpreter agree bit for bit.
- **Settling:** iterate until x is unchanged or 64 rounds (Design cap). From any start the error after k rounds is at most 0.8^k · S; 0.8^64 · S = 0.63 ppm (SD-7).
- **Rounding bound:** the integer map is a contraction with factor λ_max ≤ 0.8 and adds at most 1 ppm per step, so its fixed point lies within ⌈1/(1 − λ_max)⌉ = 5 ppm of the exact x* (SD-6). SD-1 lands within 1 ppm.
- **Half-lives:** `decay(v, Δd, Hd)` = ⌊v · L[q mod 256] / S⌋ >> ⌊q / 256⌋ with q = ⌊256 Δd / Hd⌋ (days), L[k] = round(S · 2^(−k/256)): a 256-entry table, finite over its whole range (gate 5), lagging the continuous curve by at most H/256 (SD-8).

### 3. Evidence in

#### 3.1 What this doc consumes

1. **`ActEvidence`**, exactly as `loop-landing-contact.md` §6 defines it:

        ActEvidence = { act: string, world: string, tEmit: float, kind: string, magnitude: float, extent: string, attributable: bool }

   with its kinds `seen_point`, `seen_light`, `beam`, `streak`, `seen_object`, `duration`, `landed`, `crush`, `signal`, `power`, `band`, `flash`, `damage`, `silence`, `pulse`, `plan`, `gift`. A witness at distance d meets it at tEmit + d. `extent` (`local`, `region`, `world`) says who perceives it directly; others hear only through news and accounts.
2. **Messages** on the L3 queue (galactic-web §2.2): sender, receiver (one, a direction, everyone), content (knowledge items, maps, philosophies, warnings, requests), send time. This doc adds one field, **`voice`**: the speaker's five axes and whether the crew were divided (inner-shapes-outer §2), because the receiver appraises the voice as well as the content. `ActEvidence` `signal` carries no voice (OQ-M13).
3. **Earth's beams** and the ship's plans home (`earth_link.sendPlan`; loop-tech §3.3).
4. **Accounts**: a world's message to another that carries its attitudes (§7.1).
5. **The world's own history**: epochs and endings (`worlds.history`), upheavals (`history.upheavalsIn`, §6.1).

The consumer replaces `loop-landing-contact.md` M4's stub. Internally each piece becomes a **delivery** `{ id, observer, tArrive, evidence, caught }` with times as integer days on the galaxy clock (⌊365.25 · t⌋), ordered by (tArrive, id).

#### 3.2 Witnessing is a chance, not a certainty

`loop-landing-contact.md` §4.7: the largest strike's flash is magnitude 15.9 at 10 ly, 13.6 magnitudes under its star; "every world in range is *reached* by its light, and only watchers catch it (D-206 decides who watches)". The observer model, all Design, keyed by (seed, act, observer):

| Channel | Caught by a technological world with probability | Caught when |
|---|---|---|
| `flash` | 0.9 if the target is on its **watch list** and the two are in rivalry or alliance (§7); 0.5 if on its watch list; 0.02 otherwise | tEmit + d |
| `damage` (night lights out, soot and NOx for years) | 1.0 if on its watch list; 0.3 otherwise | tEmit + d + its survey revisit (Design: 5 years) |
| `silence` (the target's leakage stops) | 1.0 for a world in contact with the target (its next expected message fails); else as `damage` | tEmit + d + the target's usual cadence |
| `pulse` (the boost beam) | only near its line (the landing doc decides who is on it); then 0.9 | tEmit + d |
| `plan` | Earth only, if sent (OQ-L5) | tEmit + d |
| local channels (`seen_*`, `landed`, `crush`, `signal`, `streak`) | 1.0 for the world where they happen, weighted by `extent` (a `local` act reaches the factions in proportion to their presence there: Design, by power) | tEmit (+ seconds) |

**The watch list** of a world: the stars of every world it has a web edge to (§7), plus every star within 20 ly (Design). **Earth's watch list** (the observer model the landing doc defers here): every star on a plan Earth has heard (0.9), every star within 20 ly (0.5, modern surveys), else 0.05.

**Attribution** (the landing doc: "the flash does not say who struck"): a caught strike is tied to the ship only if the record is `attributable`, or the observer holds the ship already (any prior delivery about the ship), or it caught the `pulse`, or an account names the ship. Unattributed, it is a disaster at a neighbour: it moves fear of the unknown (φ toward the target's region, Design) and nothing about the ship.

#### 3.3 Appraisal: how each faction reads an act

A delivery caught by faction i moves its anchors: for each attitude a, r_i,a = base_a(kind) + Σ_axes m_a,axis(kind) · (v_i,axis − 0.5), clamped to [−1, 1], then

    welcome (r > 0):  u ← u + g · r · (1 − u)          (D-198's contact gain, scaled by r)
    unwelcome (r < 0): u ← u − g · |r| · u              (D-198's upheaval hit, scaled by |r|)

with **g by kind from D-198 where D-198 has one** (plan 0.25, relayed finding 0.5, the ship's arrival 0.8) and Design otherwise. The table gives bases and the axis that matters most (all Design, set once, never tuned to a target):

| Evidence (kind) | g | Trust τ base | Fear φ base | Axis that bends it |
|---|---:|---:|---:|---|
| The ship's arrival in system (`seen_point`, `seen_light`; D-198 "the ship at X's port") | 0.8 | +1.0 | +0.1 | silence − (intrusion) |
| The float, descent, landing (`seen_object`, `landed`) | 0.8 | +0.5 | +0.3 | silence −, expansion + |
| What the landing crushed (`crush`) | 0.5 | −0.4 | +0.4 | reverence − (a sacred grove) |
| Signalling (`signal`), by content: images, mathematics, the Archive | 0.5 | +0.6 | 0 | silence −; the voice's kinship × (0.5 + 0.5 K) |
| A plan heard (Earth: `plan`) | 0.25 | +1.0 | 0 | none (D-198) |
| A relayed finding or gift (message) | 0.5 | +1.0 | 0 | by item (galactic-web §2.3 directions) |
| A philosophy | 0.5 | +0.3 or −0.3 by kinship | 0 | moves temperament (§2.1) of accepting factions |
| A warning (Earth's doom, a dangerous neighbour) | 0.5 | +0.3 | +0.3 toward the subject | dread + |
| **A strike caught and attributed** (`flash`, `damage`) | 0.8 | **−0.6 + 0.9 · F_target − 0.6 · T_target** | **+0.8** | dread × fear gain |
| A strike on oneself (survivors) | 1.0 | −1.0 | +1.0 | none |
| The bubble design (`gift`) | 0.5 | +0.6 | +0.4 (the giver could strike) | expansion +, dread + on fear |
| A hedged message (the crew divided) | ×0.5 | | | |

F_target and T_target are the witness's own fear and trust **of the struck world, as the witness last knew it**: zero if it had no edge to it. So a strike on a world a witness feared can raise its trust in the ship (D-203's "a way to stop a destructive civ"), and a strike on its friend makes an enemy. SD-15 works one.

#### 3.4 What the ship beams to Earth

| Beamed home | Builders | Leavers | Doubters | Listeners |
|---|---|---|---|---|
| A salvation piece (galactic-web §9.2) | +0.8 | +0.2 | +0.4 | +0.3 |
| Habitable coordinates, ark schematics | +0.1 | +0.8 | +0.1 | +0.3 |
| Doom records alone, without hope (IO2.1) | −0.2 | +0.3 | −0.6 | −0.2 |
| A measurement of the hole that confirms it | +0.4 | +0.4 | **+0.7** (the doubt answered) | +0.2 |
| An alien philosophy | 0 | 0 | −0.2 | +0.7 |
| Silence (years with nothing new) | the D-198 half-life alone | | | |

These are trust appraisals (r), applied with g = 0.5 (a relayed finding, D-198). Unrest follows from the gap between each faction's stance and what Earth does (§6.1).

### 4. Tempo and cost

#### 4.1 Commits only at events; views are never stored

A world's society state is **committed only at events**: a delivery caught there, an upheaval, a schism, a coup, the end of its history. Each commit stores `{ tCommit, anchors, x (pre-settle), x (settled), powers, unrest }`. Events are inputs (deliveries scheduled by light, upheavals keyed by the seed), so the committed states depend on the seed and the inputs alone.

A **view** at time t (what the world is like when the light that reaches the ship left it, or when a message leaves it) is computed from the last commit at or before t and **never stored**:
1. scale anchors and x by `decay(·, t − tCommit, H)` (forgetting);
2. iterate the FJ step min(⌊(t − tCommit)/30 days⌋, 64) rounds from the pre-settle x (a round is a month of argument, Design);
3. unrest decays by its own half-life (25 years, Design, a generation).

Step 1 is exact because decay is a uniform scaling and FJ is linear: scaling u and x by the same factor scales x* by it. One H per world (not per faction) is what makes that so (OQ-M2). Upheaval hits (×(1 − h)) are uniform too.

**Path independence** is a gate (AC-W4): the committed states of every world after a run are byte-identical whether the ship looked at the world every day, once, or never.

**Light-delayed reads.** The ship reads world X as it was at the emission time t_e = t − |p − X|. For a ship slower than light t_e never decreases (dt_e/dt = 1 − v·r̂ ≥ 1 − β > 0), so a view never needs a commit later than the last one already processed. Commits older than the earliest open read (the ship's current t_e for that world, and the send time of any message in flight from it) are dropped.

#### 4.2 Who has a society at all

Only worlds the ship has touched (evidence about the ship has arrived) or that the web has touched (a message from a touched world has arrived), and Earth. Everything else is its `historyOf` draw, as today (galactic-web §2.1). **Cap: 48 societies a run** (Design; galactic-web: "a run touches tens at most"). Past the cap a newly touched world runs as one faction (§1.5), so the game never refuses a contact.

#### 4.3 The cost bound

| Item | Bound (Design) | Why |
|---|---|---|
| Societies | 48 | §4.2 |
| Factions per society | 5 | D-206 |
| Virtual agents per society | 10: the ship's account is not one (the ship acts through anchors), Earth, a bloc, and 8 worlds | §7.1 |
| Agents in one FJ network | ≤ 15 | 5 + 10 |
| Rounds per settle | ≤ 64 | SD-7 |
| Attitudes a delivery touches | ≤ 5 (τ, φ, ω, and τ_k, φ_k for the subject world) | §3.3 |
| Multiply-adds per commit | ≤ 64 × 15² × 5 = 72,000 | |
| Commits per run | deliveries (galactic-web's cascade bound: "a few hundred") + revolutions and coups; plain upheavals and decay are scalings, not settles | §6 |

So a run's society work is tens of millions of integer operations at most, not per tick and not per world in the catalogue. WM2 measures it on the VM with `make loop-society-probe` and the persona sweep (WM8) holds it under a budget (Design: 2 s of VM time per run).

### 5. Support as an output (D-198)

#### 5.1 The definition

    σ_X(t) = Σ_i p_i · τ_i(t) / S          (ppm; the view of §4.1 at t)

D-198's rules are unchanged and read σ: X keeps its beam on the ship while σ ≥ 0.2 (200,000 ppm) and its transmitter exists; it answers requests while σ ≥ 0.5; a civilisation's programme starts when σ first reaches 0.5; the end of the sender sets σ = 0 for good. D-198's three kinds of event act on the anchors: contact gains (§3.3), upheaval hits (§6.1), ends. The half-life acts on anchors and attitudes alike (§4.1). The ship never reads σ.

#### 5.2 A world with one faction is the D-198 scalar, bit for bit

With one faction: W = [1], so by the coupling condition λ = 0 and every FJ step returns x = u. Power p = S, so σ = S · u / S = u. Each D-198 event maps to the same integer operation on u:
- a contact of kind g with appraisal r = 1 (a one-faction world appraises the three D-198 kinds at r = 1 and ignores every other kind): u + g(S − u)/S, D-198's σ + g(1 − σ);
- an upheaval: u(S − h)/S, D-198's σ(1 − h);
- the half-life: `decay(u, Δd, Hd)`, the same function D-198's scalar uses (§5.3).

So the σ trace of a one-faction world equals the scalar's trace for any stream of events (AC-W2, SD-5). A multi-faction world whose factions share one temperament, power and anchor also settles to u (every row averages equal values), which is a second control.

#### 5.3 Versions and replay

- `Setup.societyRules` (header `"society_rules"`, absent = 0), versioned the way `Setup.surveyRules` is: **0** is D-198's scalar alone, **1** is this doc. A run recorded under 0 replays under 0.
- D-198's scalar is not built yet (`loop-tech.md` T2s). It must use this doc's fixed point and `decay` so that 0 and 1 agree on one-faction worlds. Whichever of T2s and WM1 lands first builds it in `sunholo/social_dynamics` `influence` (§15).
- The fixed point moves D-198's check values by at most 0.01 (SD-9): SUP-1 reads 0.84 / 0.78 for 0.83 / 0.78. SUP-5's crossing of 0.2 comes at 232.4 years, not 232.2 (the table's 1/256 of a half-life). OQ-M1 asks Mark to accept that.

### 6. Unrest, upheavals, schisms and acts no one authorised

#### 6.1 Unrest and upheavals

- **Policy.** On each matter a world decides (beam to the ship, answer a request, join a bloc, guard or spread a design), its stance is the power-weighted mean of its factions' attitudes. Beaming and answering use σ and D-198's thresholds; the others need the world's quorum (§1.1).
- **Unrest.** At each commit where a decision is taken, ν_i ← ν_i + 0.3 · |stance_i − policy| · (S − ν_i)/S (Design), decaying with a 25-year half-life. Bands as `crew_core` cohorts use them: content < 0.25 ≤ uneasy < 0.5 ≤ strained < 0.75 ≤ breaking.
- **Upheavals** come from `worlds.history.upheavalsIn(h, key, t0, t1)`, the keyed constant-hazard stream `loop-tech.md` OQ-S4 proposes for the package (Earth's base rate one severe upheaval per 200 years, Design there). A world with a society draws the **same** stream (so U = 0 reproduces it exactly) plus an **unrest stream** with its own key: candidates at 3 × the base rate, each kept with probability U(t)/S (thinning; U = power-weighted unrest at the candidate time, from the view). The total rate is base × (1 + 3U/S), at most 4 × base (SD-14).
- **What an upheaval does.** Every anchor × (1 − h): D-198's h, 0.3 for a disaster, 0.5 for a revolution. A revolution also moves 0.3 of the ruling faction's power to the faction with the most unrest, and halves the winners' unrest. That changes W, so a revolution is a settling commit; a disaster is a scaling.
- **The strike's own world.** `loop-landing-contact.md` §4.4 sends a strike of 10⁵–10⁶ Mt into the struck world's stream as its worst upheaval and ends a single world's span at ≥ 10⁶ Mt (OQ-L4). Survivors appraise at −1 trust, +1 fear (§3.3).

All these events feed `sunholo/worlds`' upheaval stream as records `{ world, t, kind: disaster|revolution|schism|coup|strike, h }`, which the ship sees only as news when their light arrives (§10).

#### 6.2 Schisms

Checked at every commit: if two factions i and j differ on the matter decided by more than 0.6, their kinship is below κ_cut, and the smaller holds at least 0.2 of power, the world schisms: their mutual weights are cut (they stop listening, §2.2) until kinship recovers above 0.7 (hysteresis, Design), an upheaval of kind `schism` (h = 0.3, Design) goes into the stream, and from then on the world acts by its ruling faction alone while the other may act on its own (§6.3). No new factions are made; the cap of five holds.

#### 6.3 The faction's escalation ladder

It mirrors the ship's own (IO1.3b), by the faction's unrest band, each step a keyed draw per commit (Design probabilities):

| Band | Tier | What the faction does | Draw per commit |
|---|---|---|---|
| uneasy | 1. **Defiance** | Hedges the world's messages: a second voice is heard in them (the ship hears the hedge, contact-console §5) | 0.3 |
| strained | 2. **Its own broadcast** | Beams against policy: to the ship while the world is silent, to a rival, a warning about the ship to its neighbours, or **a leak of a design the world guards** (the bubble included) | 0.2 |
| breaking | 3. **Sabotage** | The transmitter is wrecked (the beam stops for a keyed 5–50 years whatever σ says), an envoy is killed, or **hostile light at a landed ship** (`loop-landing-contact.md` OQ-L8: the world chooses; the dose is that doc's) | 0.1 |
| breaking, and power ≥ 0.35 | 4. **Coup** | Takes power: its power becomes the largest (Design: 0.5 of the total, the rest scaled), policy flips, an upheaval of kind `coup` (h 0.5) | 0.05 |

Every act is an output the ship may see later by light (a second voice, a beam that stops without news, a leaked design arriving from an unexpected sender).

### 7. The web: relationships between worlds, and blocs

Mark, 2026-12-17: *"so we will also have [interstellar] relationships and attitudes, once we have connected groups"*. This builds on galactic-web §2 (nodes, messages, answer/relay/contact, the cascade bound, Earth as a node) and replaces IO2's one-message outcomes.

#### 7.1 Attitudes between worlds

- **An edge exists only after delivery.** World i holds attitudes toward world k only once a message from or about k has been delivered to i. Two worlds can hold different, out-of-date pictures of each other, and usually do: each knows the other as it was d years ago, through whatever the other chose to say.
- **What i holds about k**, per faction (FJ opinions with anchors moved by appraisal, §3.3): **trust τ_k** and **fear φ_k**. Per world, computed: **kinship K_ik** = 10⁶ − mean |v̄_i − v̂_k| over the axes, where v̂_k is k's temperament **as k's messages have revealed it** (each decoded message reveals its sender's axes with an error that narrows with translation confidence, IO2 step A; Design), and **i's view of the ship as k reported it** (k's account).
- **Accounts.** When a world's attitude to the ship, or to a third world it shares an edge with, has moved by ≥ 0.1 since its last account to a neighbour, it sends an account (within galactic-web's cascade bound of two messages per delivery). An account carries its σ-like trust of the ship, its fear of the ship, the facts it witnessed (a strike it caught, a gift it received) and its stance toward third worlds. At the receiver it is a virtual agent (§2.3): **neighbours' accounts of the ship move a world even if the ship never went there.**
- **Edge cap:** each society keeps attitudes toward at most 8 worlds (Design): those with the largest |τ| + |φ|, ties by id. Earth and the ship are always kept. So the web has at most 48 × 10 = 480 directed edges.

#### 7.2 Blocs: nested on the same rule

The nesting is faction → world → bloc, and it is one rule: a world's factions listen to each other (W inside the world) and to other worlds through their delivered accounts (virtual agents). Seen from above, worlds in a bloc are FJ agents at the world level, each anchored on what its own factions would settle to alone, and listening to the others at the weights trust gives. SD-12 works a two-world case: anchors 0.9 and 0.2 for the ship settle at 0.845 and 0.415.

- **Forming.** An alliance edge needs an offer and an acceptance across light-years: i offers when its power-weighted τ_k ≥ 0.6 and kinship K_ik ≥ 0.6; k accepts on delivery if its own τ_i ≥ 0.6. The alliance exists at k from acceptance and at i when the acceptance arrives, d later. **A bloc is a connected set of alliance edges** (Design thresholds).
- **Holding together.** Members keep the bloc's word as a virtual agent; it pulls their attitudes together, slowly.
- **Splitting.** A member leaves when its trust of the bloc (power-weighted τ to the members it knows) falls below 0.4 (hysteresis below the 0.6 to join), and sends a leave message. A revolution or coup that brings a faction with low trust to power is the usual cause.
- **Rival camps.** A **hostility edge** when φ_k ≥ 0.6 and τ_k ≤ 0.3. Two blocs (or a bloc and a world) joined by mutual hostility edges are **rivals**, and rivals **arm** (§7.4).

**What a bloc does as one** (each a member's act taken when its own view of the bloc's stance crosses the threshold):
1. **A relay league** (IO2: "Relay & Research Leagues"): members relay knowledge items to each other and toward Earth or the ship's announced plan (galactic-web §2.4 relay, within the cascade bound).
2. **A shared stance on the ship:** a league for the ship (members' τ_ship ≥ 0.6: they beam to its plan, relay for it, answer its requests through the nearest member) or **against it** (φ_ship ≥ 0.6: they warn others, refuse its introductions, go silent).
3. **Guarding a design:** spread inside the bloc, never outside (§9).
4. **Arming** against a rival (§7.4).
5. **One answer:** a request to one member may be answered by the bloc, after the member has consulted it.

**A bloc spread over light-years cannot act faster than its members can talk.** A question raised at one member reaches the farthest member after the bloc's diameter D and its answer returns after another D, so **one council round takes 2D**. Its stance settles to within 1 % after k rounds where 0.5^k ≤ 0.01 at ρ = 0.5: k = 7. A bloc of three worlds 12, 20 and 25 ly apart has D = 25 ly: one council 50 years, a settled common stance about 350 years (SD-13). Members facing anything faster act alone, and may contradict each other while messages are in flight.

#### 7.3 The ship's place in the web

- **Introductions and maps** start edges (galactic-web §2.4 "contact worlds it learned of from a map"; inner-shapes-outer decision 3). The first message between the two worlds is a delivery like any other, appraised by its sender's revealed temperament: a map can begin a league or a rivalry, depending on what each finds in the other's words. IO2's `pairCompatible` thresholds become kinship and trust, worked over several messages rather than one.
- **Gifts** move anchors (§3.3) and the receiver's ending rates (galactic-web §2.3). This doc adds one thing: the gift multiplier applies through the faction in power when it lands (a drive given to an expansionist ruling faction pushes ecocide harder than the same drive given to a reticent one; Design shape, pure option: the plain galactic-web multiplier; OQ-M14).
- **A strike** is witnessed by chance (§3.2) and read through each witness's view of the target (§3.3). It moves fear of the ship everywhere it is caught and attributed, and trust up or down by who the target was to the witness.
- **Bubble technology** (D-203): see §9.
- **Blocs around or against the ship** form from all of this. A ship that gives widely and never strikes tends to be the hub of leagues; one that strikes, or shares the design with one side of a rivalry, tends to unite a camp against it. Neither is scored.
- **Earth is a node** (galactic-web §2.5). It holds edges only to worlds whose messages have reached it, and joins a bloc only after it has contacts. Its accounts of the ship travel to its contacts like any world's.

#### 7.4 Arms races (Design, with the pure option)

Rivals arm: each raises an armament level by one step per committed hostility event (Design). Armament multiplies its ending rates as galactic-web §2.3 multiplies them for gifts: ecocide ×(1 + 0.5), collapse ×(1 + 0.25) per level, capped at 3 levels (Design; the pure option is no multiplier, rivalry changes attitudes only). An armed world guards every design, watches its rival (flash catch 0.9, §3.2), and is more likely to launch probes (galactic-web OQ-W18's per-millennium chance ×2, Design).

#### 7.5 What the old design got right (IO2 §3, `sim/contact_network.ail`)

| Kept | Changed |
|---|---|
| Introductions as links with `arriveGalaxyYr = sent + d` (light) or `d / 0.10` (sub-light probes) | One introduction no longer decides; trust and kinship build over several messages |
| Leagues that relay science toward Sol (`emitLeagueRelayBeams`) | Relays follow σ and bloc stance, not a 1,500-year timer |
| Wars and induced ecocide from careless maps to expansionists | Rivalry and arms races from fear and trust, feeding galactic-web's rate multipliers |
| Pre-technological outcomes (`PreTechRenaissance`, `WandererCult`, `SchismCollapse`) | Kept as the myth classes of §1.3, chosen from communities' awe and fear |
| Seeded alien value axes per world | Kept as the engine's five axes (§1.1), now per faction |
| `advanceGalacticNetwork(net, toYr)` steps everything to a time | Lazy commits at events; nothing is stepped to a time it is not needed at |
| `CivStatus` (one enum per world); float thresholds | Factions, powers, attitudes and blocs, in ppm |

#### 7.6 How the web is advanced

With the world societies, on the same event queue (galactic-web §2.2): when the kernel moves time (a leg, a wait, a study), it delivers every message, act and account that arrives in the span, in order, committing each receiver. Each commit may schedule new messages (cascade bound two). Bloc membership changes only at commits. Nothing is computed for a world between its events.

### 8. The ship's own society (scales a and c)

#### 8.1 Cohort ↔ cohort (scale a)

Today `crew_core` `driftOne` moves a cohort's trust toward a target band from its own voice's signal and its grievance. With influence:
- each cohort's **trust opinion** is its mean band in ppm (band centres 0.875, 0.625, 0.375, 0.125);
- its **anchor** is today's target (voice and grievance), as a band centre;
- **W** among cohorts (Design): self 0.6; the rest by contact: the cohort's ship-born or founder split, then other adult cohorts by headcount;
- the settled opinion's band (`band`) becomes the target the integer drift moves toward, exactly as today.

With W = I the targets are today's, so 0.7.0 behaviour is the control. SD-13b: three cohorts whose own targets are high, low and fair (0.875, 0.375, 0.625) settle at 0.814, 0.539 and 0.627, and the low cohort's target rises to fair. A cohort is no longer swayed only by its voice: its neighbours' mood reaches it too.

#### 8.2 Ship ↔ world (scale c)

- **A world moves the crew:** a philosophy delivered to the ship (galactic-web: a message arriving at the ship) is a virtual agent in the cohort network on two attitudes, the cohort's trust of that world and its openness (ω). Weight by the cohort's porosity (IO1's curricula: Xenolinguistics-trained cohorts listen more; Design). Its effects reach crew cards through consent (inner-shapes-outer §2: who will share).
- **The crew moves a world:** the voice of each message (§3.1) is appraised by every receiving faction by kinship with the voice; a hedged message halves the gain (§3.3).

### 9. Outputs: what worlds do back

| Output | Rule | Seen by the ship as |
|---|---|---|
| **Beaming or silence** | σ ≥ 0.2 and a transmitter (D-198) | the beam on or off, at light delay (loop-tech `sendingAt(t_e)`) |
| **Answering a request** | σ ≥ 0.5 when it arrives (D-198); a bloc may answer for a member | an answer, or none after the round trip |
| **A programme for the ship** | σ first reaches 0.5 (D-198) | its announcement, when it arrives |
| **Schisms and upheavals** | §6.1–§6.2 → the `worlds` upheaval stream | news, if the ship decodes the world's broadcasts; else a change of pattern |
| **Leagues, alliances, rival camps** | §7.2 | what members say ("we speak for…"), coordinated beams |
| **Arms races** | §7.4 | probes launched (galactic-web §6.4), warnings |
| **Guarding or spreading bubble technology** | A world given the design (D-203: every recipient that can forge gains the strike) **guards** it (keeps it from every world outside its bloc) when its power-weighted fear of others or of the ship ≥ 0.5, or it is arming; else it **spreads** it to allies when its expansion and openness are high; a strained faction may **leak** it (§6.3). Whether a recipient can use it is the forge and drive data rows of galactic-web OQ-W16 and OQ-W17, evaluated in the truth; the guard/spread rule works under any ruling | a bubble ship's signatures, strikes elsewhere, its own messages (`loop-landing-contact.md` §5.3) |
| **Unauthorised acts** | §6.3 | a second voice, a beam cut without news, a design from an unexpected sender, hostile light at a landing |
| **Words** | AI-written in the faction's voice from the decision already made (§12) | messages |

### 10. The firewall (D-68), and what the ship can read

#### 10.1 Where it lives

`sim/loop/society.ail` (new, kernel, truth-side) holds societies, the event queue's society side and bloc relations inside `Truth` (`tr.society`). It reads histories, so `tools/loop_firewall.sh` lists it beside `truth.ail` as a truth module: R1 extended to its name, R3's "only truth.ail reads histories" to "only truth.ail and society.ail". Controls: a client importing `society`; a View field named like σ, support, faction power, unrest or bloc; a world's upheaval in the View before its light arrives; an account between two other worlds in the View when it was not addressed to the ship.

#### 10.2 What the ship actually receives

Only what light brought, each with the Earth year its light left:
- **beams**: on or off, and why (loop-tech `BeamView`);
- **messages addressed to it**: each from a **voice**. When a world's factions disagree, more than one voice can reach the ship (a hedge, a faction's own broadcast). So the ship learns that factions exist by hearing different voices, and never learns their powers;
- **accounts** of itself and others, from worlds that chose to tell it, as old as their light;
- **news** of upheavals, schisms and coups in broadcasts it can decode, when the light arrives;
- **what it sees**: a world gone dark, a boost pulse along its line, probes launched;
- **contact records** at a landing (`loop-landing-contact.md` §3.3).

The ship keeps these in its knowledge module (`knowledge.ail`'s rules: D-187, held to R7) as `SocietyKnown` per world: voices heard (an id the ship gives them, their last stance by content: answered, refused, warned, threatened, hedged), last beam, last message, news, and the light age of each. Blocs appear only as named in messages, or as the ship's own inference from coordinated acts, marked as inference.

#### 10.3 Honest uncertainty and age

The ship does not know a world's half-life. Its Archive knows the literature's range (loop-tech §3.6: a firm's half-life about a decade, Daepp et al.; a state programme about a century, 40 CFR 191). So each world's strip carries a **fading fan**: how much of what the light showed could still hold now, drawn from that prior (log-uniform H between 10 and 1,000 years), as a band that widens with the light's age. It is the ship's model, labelled as the Archive's guess, never σ (OQ-M12, which updates loop-tech OQ-S6).

#### 10.4 The TUI (sketches, 60 columns; every number a View field, D-21)

A world's **society strip** on its card:

```
◎ Tau Ceti e · minds · light 11.9 y old
  voices heard   ● A ▲ answered   E.Y. 1,204  ▓▓▓▒░
                 ● B ▼ warned     E.Y. 1,198  ▓▒░░░
                 ○ ?  (no word since 1,150)   ░░░░░
  beam ▮▮▮▯ to us · last light 1,204 · our word reached 1,190
  news ✶ upheaval seen 1,201          still so? ▓▓▒▒░░░
```

- `●`/`○` a voice heard, or a gap where one used to speak; `▲▼◆` the stance of its last message (answered, refused or warned, threatened); the bar fades with the light's age (▓ fresh, ░ old). Colour carries the stance; the glyph is the fallback.
- "still so?" is §10.3's fan: it fades from left (the light's date) to right (now) as fast as the Archive's prior says institutions forget. No figure is printed. No word in the strip judges ("hostile", "friendly"): the stances are what the messages did.

The **web panel** (galactic-web §8's panel; `@` proposed there):

```
 THE WEB AS WE HAVE HEARD IT          ages: ▓ <20 y ▒ <100 y ░ older
   Sol ●━━━━━━━━━━━━━● Tau Ceti      ━ we sent and heard   ┄ heard of
    ┃ 12 y            ┃▓  (League?)   ⇢ one way   ✶ flash caught
    ┃           ┄┄┄┄┄┄● 82 Eri ▒      ( ) a bloc named in a message
   ● ε Eri ▓ ━━━━━━━━━⇢● Gl 1061 ░    ?  our inference, not their word
```

#### 10.5 The companion picture

The companion page (loop-lab §4.3) draws the same graph as a star-map projection: worlds as discs sized by how much the ship has heard from them, with a ring whose thickness is the light's age; edges the ship has evidence of, solid for what it sent or heard, dashed for what others told it; bloc hulls only where a message named the bloc, dotted where the ship infers one; a flash it caught as a star burst at its date. A time slider replays the web **as the ship knew it at each date**, never as it was. At the end, the chronicle draws the true web beside it (galactic-web §8), with the counterfactual web.

### 11. Gate 7: choices, and four captains

#### 11.1 The decisions, against Meier and Johnson

| Decision | Informed before the key (D-21) | Incommensurable currencies | Flips with | Never dominant because |
|---|---|---|---|---|
| **Go in person or send from afar** | the world's voices heard, light age, the fan | ship years and mass vs a 0.8 gain vs being seen (fear for reticent factions) | the world's silence axis, its distance | arrival raises trust most and frightens the reticent most |
| **Land, and where** | the landing card plus who has spoken | intimacy vs `crush` and fear vs heat (landing doc) | the factions' temperaments as revealed | a landing can raise one faction and break another |
| **Introduce two worlds** | both as known, their light ages | the web's growth vs a rivalry the ship cannot stop | kinship as revealed, each one's fears | the same map makes a league or a war |
| **Give the bubble design** | forge and drive rows, the recipient's bloc and rivals as known | allies' reach vs arming a rival camp vs the ship's own fear rating | OQ-W16/W17, the recipient's neighbours | it is guarded or spread by their politics, not the ship's wish |
| **Strike** | the strike card plus every world that might catch it and what each last said of the target | the target's danger vs fear of the ship everywhere it is seen | who feared the target | relief to some is horror to others, decades later and partly unseen |
| **Keep a sender's support** | the beam's last light, when its last word arrived | time near one world vs finding others | half-lives (D-198 SUP rows) | relativity makes every long leg a long absence |
| **Beam home what** (Earth) | Earth's voices heard | Builders vs Leavers vs Doubters | what Earth already has | every message strengthens someone and unsettles someone |

#### 11.2 Personas (MAP-Elites, illumination not a score)

The loop's four persona bots, mapped to galactic-web §7.1's styles, should land in different regions on two **behaviour descriptors**: the share of worlds in blocs that formed around the ship versus against it, and breadth (societies touched). Facts recorded per run (never fitness): σ-years per sender, schisms that followed a contact, designs spread or guarded, strikes caught.

| Persona (style) | How it plays | What should follow (a hypothesis the sweep tests) |
|---|---|---|
| **Beacon-Sprinter** (Broadcaster) | fast, far, short stops, sends widely | many societies touched once; σ decays everywhere (SUP-3); worlds know it mostly by neighbours' accounts; leagues rare, its fear rating driven by rumour |
| **Ark-Shepherd** (Patron) | slow, few long stays, births | deep bonds with few worlds; a regional league around the ship; Earth's Leavers grow if it beams arks home |
| **Earth-Tethered** (Observer, near Sol) | stays in Earth's beam | Earth's factions well fed and contested; few alien edges; the counterfactual web mostly unchanged |
| **Archive-Skeptic** (Steerer, without the Archive's ranges) | acts against the Archive's estimates, withholds or warns | more surprises: rivalries it did not foresee, and blocs against the ship in some seeds |

**Pathology guardrails** (`make loop-society-guard`, a gate): any act whose expected σ change is positive for every faction kind and every world kind (a dominant act); a persona that keeps every sender above 0.5 in most seeds (dominant) or none above 0.2 (dead); a world whose society never changes after a touch (dead mechanic); a σ, power or unrest value in any View (leak). Findings go to Mark; no number is nudged to hit a share.

### 12. AI (D-7)

- **Numbers always come from the sim.** Every decision (beam, answer, schism, bloc, leak, coup) is a pure function of the seed and the inputs.
- **Faction voices and message prose** are AI-written from the decision already made, in the faction's temperament, through the pipeline the loop's voices already use (A2: a recorded `VoiceReply`, the kernel's screen, `loop-archive-leak`). Each is a recorded input with a **deterministic pure fallback**: a pre-authored line chosen by (the faction's stance band, the evidence kind, the decision), keyed by seed.
- **Names** of species, factions and blocs are words: generated and recorded, with fallbacks (the Earth names of §1.4; "the second voice of Tau Ceti").
- The model never chooses among outcomes. Where the kernel offers alternatives (a faction's tier-2 broadcast content), it selects among pre-authored, sim-legal candidates (D-7).

### 13. Archive entries (drafts; real science; the checks they quote are in each header)

1. **"How a crowd makes up its mind"** (SD-1, SD-3, SD-4). DeGroot's averaging and why it ends in agreement; Friedkin and Johnsen's anchor, which keeps people where their own experience put them; the model "has been experimentally validated for small and medium-size groups" (Proskurnikov & Tempo 2017). The Archive says the ship uses it for its own people too.
2. **"Why groups split instead of averaging"** (SD-10). Averaging never leaves the range people started in (Flache et al. 2017); people listen most to those like them; the same news read through different values pushes groups apart; and the much-cited idea that people move away from those they dislike has weak support in experiments (Takács, Flache & Mäs 2016).
3. **"News travels at the speed of its carrier"** (SD-15, SD-13). The Treaty of Ghent was signed on 24 December 1814; the Battle of New Orleans was fought on 8 January 1815 before the news reached America, though the British had orders to fight until ratification, so the news might not have stopped it (US National Park Service, Jean Lafitte NHP). Between stars the carrier is light: a world 40 light-years away learns of what the ship did 40 years after, and a league 25 light-years across needs 50 years to hold one council.

### 14. Check values (SD rows)

**Prefix.** `SD-n`, for social dynamics. Checked 2026-12-17 that it is unused: no `SD-<digits>` id in this repo's design docs or code (only `BSD-3-Clause` licence strings matched), the design repo at `b5efb7a`, or the cached `social_dynamics`, `crew_core` and `worlds` packages. The repo's other prefixes (OB, HB, RS, RES, SUP, LW, …) are untouched; SUP rows stay `loop-tech.md`'s and are quoted here as SD-9.

All rows below were computed in exact rational arithmetic and, for the integer rows, by the integer map of §2.5 (a scratch oracle, not committed). ppm values are integers.

| ID | Case | Inputs | Expected |
|---|---|---|---|
| SD-1 | FJ, two factions | W = [[0.6, 0.4], [0.2, 0.8]], λ = 1 − diag(W) = (0.4, 0.2), u = (0.9, 0.1) | x* = (583/790, 103/790) = (0.737975, 0.130380); integer settle (737974, 130379) in 10 rounds from u, 12 from 0 |
| SD-2 | Support from SD-1 | p = (0.7, 0.3) | σ = 439/790 = 0.555696; the anchors alone would give 0.66 |
| SD-3 | FJ, three factions; influence crosses a threshold | W = [[0.5, 0.3, 0.2], [0.25, 0.5, 0.25], [0, 0.1, 0.9]], u = (0.8, 0.5, 0.1), p = (0.5, 0.3, 0.2) | x* = (1009/1580, 3611/7900, 821/7900) = (0.638608, 0.457089, 0.103924); σ = 0.477215 (integer 477214): **below** the 0.5 answer threshold though the anchors' weighted mean is 0.57 |
| SD-4 | DeGroot limit | Λ = I, W of SD-1, x(0) = (0.9, 0.1) | consensus 11/30 = 0.366667 (left eigenvector (1/3, 2/3)) |
| SD-5 | One faction = D-198 | W = [1] ⇒ λ = 0 | x ≡ u every round; σ trace identical to the scalar for any event stream |
| SD-6 | Rounding bound | λ_max = 0.8 | integer fixed point within 5 ppm of x* |
| SD-7 | Settle cap | ρ(ΛW) ≤ 0.8 | 0.8⁶⁴ · 10⁶ = 0.63 ppm: 64 rounds settle from any start |
| SD-8 | Half-life table | H = 100 y (36,525 d), from 10⁶ | 500,000 after 100 y exactly; 709,024 after 50 y (continuous 707,107); first below 200,000 on day 84,893 = 232.42 y (continuous 232.19) |
| SD-9 | D-198's SUP-1..4 in fixed point (steady state; after / before a contact) | g 0.25 and 0.5 every 10, 50, 200, 1,000 y | 10 y: 0.836 / 0.781 and 0.939 / 0.877; 50 y: 0.534 / 0.379 and 0.775 / 0.549; 200 y: 0.308 / 0.077 and 0.571 / 0.143; 1,000 y: 0.250 / 0.000 and 0.500 / 0.000; each within 0.01 of SUP-1..4 |
| SD-10 | Polarisation by appraisal | three factions at 0.5; a landing (g 0.8) appraised r = (+0.8, +0.2, −0.6); p = (0.4, 0.4, 0.2) | anchors (0.82, 0.58, 0.26), spread 0 → 0.56; all-to-all W = [[0.6, 0.2, 0.2], …] settles (0.7438, 0.5724, 0.3438), spread 0.40, σ 0.5952; with the open and reticent factions cut, W = [[0.6, 0.4, 0], [0.2, 0.6, 0.2], [0, 0.4, 0.6]]: (0.7680, 0.5730, 0.3259), spread 0.4421, σ 0.6016; DeGroot (no anchors) would give consensus 0.5533 |
| SD-11 | A neighbour's account as a stubborn virtual agent | world B, factions with anchors (0.2, 0.6), W_B = [[0.6, 0.4], [0.3, 0.7]]; then A's account (0.9) takes 0.2 of faction 1's row: [[0.6, 0.2, 0.2], [0.3, 0.7, 0], [0, 0, 1]] | without: (0.276451, 0.563140); with: (0.312340, 0.567229) |
| SD-12 | Two worlds at the world level | anchors 0.9 and 0.2 toward the ship; W = [[0.7, 0.3], [0.5, 0.5]] | (321/380, 473/1140) = (0.844737, 0.414912) |
| SD-13 | A bloc's council | members pairwise 12, 20, 25 ly; ρ = 0.5 | one council 2D = 50 y; 7 rounds to 1 % (0.5⁷ = 0.0078); about 350 y to a settled common stance |
| SD-13b | Cohorts sway each other | anchors (0.875, 0.375, 0.625); W = [[0.6, 0.2, 0.2], [0.3, 0.4, 0.3], [0.1, 0.1, 0.8]] | (0.813535, 0.538650, 0.627433): the second cohort's target rises from low to fair |
| SD-14 | Upheavals with unrest | Earth's base rate 1/200 y | U = 0: the base stream exactly; U = 10⁶: 4/200 = 1/50 y |
| SD-15 | A strike, witnessed | target T; witness W at 10 ly; ship at 30 ly from W | W reached at t₀ + 10 y; caught with 0.9 / 0.5 / 0.02 (§3.2); if caught and W feared T (F = 0.8, T_target = 0): r_τ = −0.6 + 0.72 = +0.12, so W's trust rises a little and its fear (+0.8) more; W's reaction reaches the ship no sooner than t₀ + 40 y |
| SD-16 | Cost bound | §4.3 | ≤ 480 web edges; ≤ 15 agents a network; ≤ 72,000 multiply-adds a commit |

### 15. The package change: `sunholo/social_dynamics` 0.5.0, module `influence`

Package first (CLAUDE.md gate 3's pattern for physics, applied to the social rule; Mark's standing approval to publish sunholo packages, never `crew_lab`; the package AGENT.md's "never publish without separate explicit authorisation" is met by that standing approval, recorded in the publish commit).

```ailang
module sunholo/social_dynamics/influence    -- pure, integer ppm, strict-bytecode clean

export type Net = { n: int, w: [[int]], lambda: [int] }      -- rows sum to 1,000,000; lambda_i = S - w_ii
export pure func scale() -> int                                -- 1,000,000
export pure func rowStochastic(weights: [[int]]) -> Result[[[int]], string]   -- apportion each row to exactly S
export pure func coupled(w: [[int]]) -> Net                    -- lambda from the coupling condition
export pure func withSources(net: Net, values: [int], weights: [[int]]) -> Net  -- stubborn virtual agents
export pure func similarityWeights(kin: [[int]], power: [int], self: [int], cut: int) -> [[int]]
export pure func step(net: Net, u: [int], x: [int]) -> [int]
export pure func settle(net: Net, u: [int], x: [int], cap: int) -> { x: [int], rounds: int }
export pure func weighted(p: [int], x: [int]) -> int           -- sigma = sum p_i x_i / S
export pure func gain(v: int, g: int, r: int) -> int           -- welcome / unwelcome appraisal (D-198 at r = S)
export pure func hit(v: int, h: int) -> int
export pure func decay(v: int, days: int, halfLifeDays: int) -> int   -- the 256-entry table
export pure func halfLifeTable() -> [int]
```

Contracts (`ensures`): rows sum to S; outputs in [0, S]; `settle` never exceeds `cap`; `decay` is non-increasing in days. Tests: SD-1 to SD-8, SD-10 to SD-13b, the table's finiteness and monotonicity, and the one-faction identity over a random event stream (keyed). CHANGELOG entry, `[release] kind = "minor"`, `ailang pkg quality` with no gates, publish. It needs no session, so the "century-long campaigns" limit of the engine does not apply.

Then: **`crew_core` 0.8.0** adds `driftWith(p, day, signals, short, net)` (drift with a cohort network; `drift` unchanged); **`worlds` 0.7.0** adds `history.upheavalsIn` (loop-tech OQ-S4) and a keyed second stream for unrest thinning; the loop pins all three.

### 16. Alignment with the galactic web (PR #68) and earlier designs

| Point | PR #68 / earlier | This doc | Kind |
|---|---|---|---|
| The node | statistical node first; civ-mirror later "behind the same interface" (§2.1, OQ-W15) | a one-faction society **is** the statistical node (§1.5); factions are a setting | builds on |
| Temperament, trust | "a few value axes … openness, appetite for risk, how it keeps commitments, how fast trust moves" (§2.1) | the five engine axes with a declared mapping (§1.1) | names aligned |
| Messages and the queue | event queue, delivered when time moves (§2.2); cascade bound two (§2.4) | the same queue; accounts count against the bound | builds on |
| Gift multipliers | on the receiver's ending rates (§2.3, OQ-W14) | applied through the faction in power; arms races use the same shape (§7.3, §7.4) | extends (OQ-M14) |
| Answer, relay, contact | seeded authored rules keyed on temperament and trust (§2.4) | rules read FJ-settled attitudes and D-198's σ | builds on |
| Earth as a node | sends by a seeded rule; builds plans it has heard (§2.5, OQ-W11, OQ-W25) | Earth is a four-faction society; its ruling faction picks the path | extends (OQ-M11) |
| Blocs | none | §7.2 | extends |
| What the ship sees | only messages towards the ship, as they arrive (§2.6) | the same, plus voices as the only sign of factions (§10.2) | builds on |
| A message's fields | sender, receiver, content, send time (§2.2) | adds `voice` | extends (OQ-M13) |
| The forge | OQ-W16, OQ-W17 | the guard/spread rule works under any ruling; whether a recipient can fly is their data rows | depends on |
| Play styles | five styles (§7.1); descriptors breadth × the ship's share of edges (§7.2) | mapped to the four loop personas; descriptors breadth × blocs for/against the ship | aligned; descriptor added |
| D-203 (4) "every civilisation in range sees the flash" | landing doc: reached, not necessarily seen | a keyed chance by watch list (§3.2) | follows the landing doc |
| IO2 network | leagues and wars in one message | §7.5 | replaces |

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-W1 | `influence` reproduces SD-1 to SD-8 and SD-10 to SD-13b; rows sum to S; the half-life table is finite and monotone; strict VM = interpreter | `cd ailang-packages/packages/social-dynamics && ailang test` · `ailang pkg quality` |
| AC-W2 | A one-faction society's σ trace equals the D-198 scalar's, byte for byte, over keyed event streams (contacts, upheavals, ends, decay); SUP-1..5 hold to 0.01 (SD-9) | `make loop-society-test` (`scalarReduction`, `supRows`) |
| AC-W3 | Every `ActEvidence` kind of `loop-landing-contact.md` §6 is consumed; the witness chance, watch list and attribution follow §3.2 (a flash at 10 ly is caught at t₀ + 10 by watchers only) | `make loop-society-test` (`evidenceConsumed`, `witnessChance`) |
| AC-W4 | Path independence: the committed states after a run are byte-identical whether the ship looked every day, once or never | `make loop-society-test` (`pathIndependent`) |
| AC-W5 | Outputs: beam and answer follow σ's thresholds; schisms, coups and upheavals enter the stream with their kinds; the escalation ladder fires by band; guard/spread follows §9 under each OQ-W16/W17 data row | `make loop-society-test` (`outputs`, `ladder`, `bubbleGuard`) |
| AC-W6 | The web: no edge before delivery; alliances need offer and acceptance; a bloc's council takes 2D (SD-13); edges never exceed 480 | `make loop-society-test` (`webEdges`, `blocCouncil`) |
| AC-W7 | D-68: `society.ail` is a truth module; no View field carries σ, power, unrest, bloc membership or another pair's accounts; controls trip | `make loop-firewall` |
| AC-W8 | The kernel stays pure; strict VM = interpreter on the society entries | `make loop-society-parity`, `make loop-parity` |
| AC-W9 | Runs recorded before `society_rules` replay unchanged | `make loop-replay-test` |
| AC-W10 | Cohorts: with W = I `driftWith` equals `drift`; SD-13b holds | `cd ailang-packages/packages/crew-core && ailang test` · `make loop-society-test` (`cohorts`) |
| AC-W11 | Words are recorded inputs with offline fallbacks; no figure or truth term in a voiced line | `make loop-voices-test`, `make loop-archive-leak` |
| AC-W12 | Pathology guardrails pass (§11.2); the persona sweep's report exists (a finding, not a gate) | `make loop-society-guard` · `make loop-society-personas` |
| AC-W13 | Cost: a run's society work under 2 s of VM time (Design) | `make loop-society-probe` |

## Sub-milestones and estimates (60–90 minutes each; D-185 kernel first, package first)

| M | What | LOC | Depends |
|---|---|---:|---|
| **WM0** | Package: `social_dynamics` 0.5.0 `influence`, tests SD-1..SD-13b, CHANGELOG, quality, publish | 350 + 250 tests | — |
| **WM1** | Kernel: `sim/loop/society.ail` with the scalar σ in the package's fixed point (or T2s's, ported), `Setup.societyRules`, the one-faction reduction, firewall rules; `mk/loop-society.mk` | 300–400 | WM0; coordinate with loop-tech T2s |
| **WM2** | Factions: seeding, appraisal table, commits and views, the `ActEvidence` consumer (replaces the landing doc's M4 stub), witness chances, path independence, the cost probe | 450–600 | WM1; landing M4 |
| **WM3** | Unrest, upheavals with thinning (`worlds` 0.7.0 `upheavalsIn` first), schisms, the escalation ladder | 300–400 | WM2 |
| **WM4** | Earth's society and its reactions to what the ship beams | 200–300 | WM2; loop-tech T2 |
| **WM5** | The web: edges, accounts, alliances, blocs, rivals, arms races, bubble guard/spread | 450–650 | WM3; L3a, L3b |
| **WM6** | The ship: `crew_core` 0.8.0 `driftWith`, philosophies to cohorts, the voice in messages | 250–350 | WM0 |
| **WM7** | The View and screens: `SocietyKnown`, the society strip, the web panel, the companion picture, firewall controls | 400–550 | WM5 |
| **WM8** | Persona sweep and guardrails | 200–300 | WM7 |
| **WM9** | Archive entries and the D-7 voices with fallbacks | 150–250 | WM7 |

Each slice ends with Mark playing it (D-186) before the next is planned.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| The Design numbers (appraisals, thresholds, rates) produce a dominant act | Set once from the stated arguments; the guardrail (AC-W12) flags dominance as a finding for Mark, never a tune |
| Support becomes a hidden score the player learns to farm | Never shown (D-68); only voices, beams and news; the persona report counts σ-years, it does not reward them |
| Cost grows with long runs (upheavals over 100,000 years) | Decay and plain upheavals are scalings, not settles (§4.1); only deliveries and revolutions settle; the probe gate (AC-W13) |
| Lazy views leak into state and make the world depend on when the ship looked | Commits only at events; AC-W4 |
| The package and the D-198 scalar diverge | One `decay` in the package used by both; AC-W2 |
| `ActEvidence` changes on the landing doc's side | This doc consumes its §6 record as written; a change there is a joint edit, and `evidenceConsumed` enumerates its kinds |
| Too many voices make the TUI unreadable | At most five per world; the strip shows the last three heard, the rest folded |

## Open questions for Mark

| # | Question | Recommendation |
|---|---|---|
| OQ-M1 | **Fixed point.** σ and all opinions in ppm with a 256-step half-life table: D-198's SUP-1..4 move by at most 0.01 and SUP-5's 0.2 crossing comes at 232.4 years rather than 232.2 (SD-8, SD-9). | Accept. It keeps the VM and interpreter bit-identical and costs nothing a player can see |
| OQ-M2 | **One half-life per world**, not per faction, so forgetting is an exact scaling. | Accept. Per-faction memory is a later refinement if play asks for it |
| OQ-M3 | **Factions:** 2–5 per technological world, a keyed count; Earth's four authored factions (Builders, Leavers, Doubters, Listeners) with powers 0.35 / 0.25 / 0.25 / 0.15. | Accept; the names are words and can be regenerated |
| OQ-M4 | **The engine's five axes** are IO2's (`consensusTempo`, `silenceCourtesy`, `entropyDread`, `expansionDrive`, `archivalReverence`), with each species' own named axes mapped onto them by a declared table (contact-console §7). | Accept |
| OQ-M5 | **Similarity bias on, repulsion off.** Factions too unlike stop listening; none pushes away (Takács et al. 2016). | Accept; repulsion stays a lab option |
| OQ-M6 | **Witnessing:** a flash caught with 0.9 / 0.5 / 0.02 by watch list and rivalry; lasting damage caught at the next survey (5 years). | Accept (all Design), as the landing doc's "reached, not seen" |
| OQ-M7 | **Caps:** 48 societies a run, 8 world edges each; a world past the cap runs as one faction. | Accept |
| OQ-M8 | **Unrest raises upheavals** up to 4 × the base rate, through a second keyed stream (needs `worlds` 0.7.0 `upheavalsIn`, loop-tech OQ-S4). | Accept; package first |
| OQ-M9 | **The faction's ladder**: defiance, its own broadcast (leaks included), sabotage (hostile light at a landed ship included), coup. | Accept. It mirrors the ship's own ladder (IO1.3b, Mark 2026-12-09: "unauthorised events can happen a lot") |
| OQ-M10 | **Blocs:** join at mutual trust ≥ 0.6 and kinship ≥ 0.6, leave below 0.4, rivals at fear ≥ 0.6 and trust ≤ 0.3; a bloc acts as one only after a council of 2 × its diameter. | Accept |
| OQ-M11 | **Earth's salvation path** chosen by its ruling faction's stance (extends galactic-web OQ-W25 "by its seeded temperament"). | Yes: Earth's politics become what the ship argues with |
| OQ-M12 | **The fading fan** (§10.3): show how much of what the light said could still hold, from the Archive's literature prior on half-lives, never σ. Updates loop-tech OQ-S6 ("not yet"). | Yes, as a picture labelled the Archive's guess; no number in it |
| OQ-M13 | **A `voice` field on L3 messages** (galactic-web §2.2), since `ActEvidence` `signal` carries none. | Yes; propose it on PR #68 |
| OQ-M14 | **Gift multipliers through the ruling faction** (and arms races reusing the shape). | Yes, Design, with the plain galactic-web multiplier as the pure option |
| OQ-M15 | **Bubble guard/spread** before OQ-W16/W17 are ruled. | Build the rule now as data (§9); rule W16/W17 in PR #68 before WM5 |
| OQ-M16 | **Where the rule lives:** `social_dynamics` 0.5.0 `influence`, rather than civ-mirror's proposed new `sunholo/society` package (C1, unbuilt). | `social_dynamics`: D-206 names it, and its delivery and appraisal rules are already this model's rules for evidence |
| OQ-M17 | **Personas:** the four loop bots mapped to galactic-web's styles, with descriptors breadth × blocs for/against the ship. | Accept; add the Facilitator as a fifth bot when L3e runs |

## Deliverables

- This document.
- WM0: `packages/social-dynamics/influence.ail`, `influence_test.ail`, CHANGELOG, version 0.5.0 (ailang-packages).
- WM1–WM9: `sim/loop/society.ail`, `sim/loop/society_test.ail`, `mk/loop-society.mk` (`loop-society-test`, `loop-society-parity`, `loop-society-probe`, `loop-society-guard`, `loop-society-personas`; `loop-minds` is taken), changes in `sim/loop/{types,state,step,truth,knowledge,view,screens}.ail`, `tools/loop_firewall.sh`, `sim/loop/CONTRACT.md`; `crew_core` 0.8.0 and `worlds` 0.7.0 package changes; Archive entries under `data/lore/archive/`.

## Verification log

| # | What | How, 2026-12-17 |
|---|---|---|
| V1 | D-206 and the rows it cites | `git show origin/main:design_docs/stapledon-mission.md`, rows D-7, D-68, D-185, D-191, D-197, D-198, D-203, D-204, D-205, D-206 |
| V2 | Friedkin & Johnsen 1990, eqs. 1–7 and the constraints β = 1 − α, Σw = 1; DeGroot 1974 listed as a special case | the paper, opened at https://escholarship.org/uc/item/2r82w1vs (J. Math. Sociology 15(3–4), 193–205, doi:10.1080/0022250x.1990.9990069), pp. 193–198 |
| V3 | The per-agent form x(k+1) = ΛWx(k) + (I − Λ)u, the coupling condition, Theorem 21, virtual stubborn agents | Proskurnikov & Tempo, "A tutorial on modeling and analysis of dynamic social networks. Part I", Annual Reviews in Control 43 (2017) 65–79, arXiv:1701.06307, §6, opened |
| V4 | Friedkin & Johnsen 2011 | *Social Influence Network Theory: A Sociological Examination of Small Group Dynamics*, Cambridge University Press, Structural Analysis in the Social Sciences 33, doi:10.1017/CBO9780511976735: the publisher's page opened; the book itself not opened, so its equations are cited through V3 |
| V5 | DeGroot 1974 | "Reaching a consensus", JASA 69(345), 118–121, JSTOR 10.2307/2285509: citation confirmed; the original not opened (an archive copy refused automated access); its rule is cited through V2 and V3 |
| V6 | Polarisation and repulsion | Flache et al., "Models of social influence: towards the next frontiers", JASSS 20(4) 2 (2017), doi:10.18564/jasss.3521, opened at https://www.jasss.org/20/4/2.html; Takács, Flache & Mäs, PLoS ONE 11(6): e0157948 (2016), arXiv:1406.0900 abstract opened |
| V7 | Ghent and New Orleans | https://www.nps.gov/jela/learn/historyculture/the-treaty-of-ghent.htm (via search excerpt: the British "had orders to fight until the treaty was ratified") |
| V8 | Check values | exact rational arithmetic and the §2.5 integer map in a scratch oracle (Python, not committed) |
| V9 | Packages | `~/.ailang/cache/registry/sunholo/{social_dynamics/0.4.1, crew_core/0.7.0, worlds/0.6.0}`; latest per `ailang pkg info`, 2026-12-17 |
| V10 | The evidence interface | `loop-landing-contact.md` §6 at `73a88312` on `play/loop-lab`; §3.1, §4.7, §5 read |
| V11 | PR #68 | `git fetch origin design/contact-and-landing` (`487efd5`), `features/next/galactic-web.md` §2, §6, §7, §8, §11, §12 read |
| V12 | `SD-` unused | `git grep` over this repo, grep over the design repo and the three cached packages |

## Change log

| Date | Change | Why |
|---|---|---|
| 2026-12-17 | Proposed: societies with factions; Friedkin–Johnsen at four scales in integer ppm, influence between bodies as delivered evidence; lazy commits; D-198's σ as an output with an exact one-faction reduction; unrest, upheavals, schisms and a faction escalation ladder; the web of attitudes and blocs (§7); the firewall and the screens; gate 7 and personas; AI; Archive drafts; SD-1..SD-16; the `influence` package module; open questions OQ-M1..OQ-M17 | Mark, attended: D-206, and the same day's widening to interstellar relationships and blocs |
