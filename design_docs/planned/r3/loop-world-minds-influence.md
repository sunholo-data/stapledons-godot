# R3-LOOP-WORLD-MINDS-INFLUENCE: the group-influence rule in `sunholo/social_dynamics` 0.5.0 (milestone WM0)

**Status:** Approved as part of its parent (D-206 direction; D-208 accepted OQ-M1..OQ-M17; D-210 approved publishing 0.5.0). **Split from the parent by the mission controller, iteration 183 (2026-12-17)**, under the quorum's decomposition rule: the parent's pick-time quorum blocked in round 1 on objections across the package and the kernel (all answered in the parent's [Q183] revision), then in round 2 one reviewer (oc-glm-5-4) passed while the two rejects (gemini-4-neon, oc-kimi-k3-1-pro) landed only on the kernel's state rules (parent §1–§4.1: initial opinion vectors at seeding; virtual-agent values under lazy decay views). Neither touches this module's API. Those two objections stay in the parent, verbatim, under "Open quorum objections (round 2, iteration 183)", to be answered before WM1/WM2. This doc holds only the package surface, **extracted verbatim from the parent at `dd8b782d`** (sections §2.1–§2.3, §2.5, the gain/hit formula of §3.3, §14, §15, AC-W1, the WM0 row and the verification rows they cite). Nothing in it is new design.
**Release:** R3, slice of R3-LOOP-LAB; parent: [loop-world-minds.md](loop-world-minds.md).
**Priority:** P1 (queue row LL-3; the parent's WM1/WM2 and crew_core 0.8.0 `driftWith` build on it).

**Implements:** parent §2 (the Friedkin–Johnsen rule in integer ppm), §14 (check values), §15 (the package change). Ledger: D-198, D-206, D-208, D-210. Package: `sunholo/social_dynamics` 0.4.1 → 0.5.0 (ailang-packages).

**Depends on:** AILANG v1.0.0 (the game's pin). Nothing else.

## Game vision alignment

Inherited from the parent (scored ALIGNED, net +9, no pillar negative, `game-vision-designer`, 2026-12-17). This module is pure arithmetic with no player-facing surface; it is what makes a society's support an output of argument between factions rather than a hidden score (parent §5, D-68).

## Problem

The parent design needs one pure, deterministic rule for how groups influence each other, at every scale (factions in a world, worlds in a bloc, cohorts on the ship). It lives in the package so the kernel, crew_core and any later consumer share one copy, and so the strict bytecode VM and the interpreter agree bit for bit.

## Design (verbatim from the parent at `dd8b782d`)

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
- [Q183] **The cap is a contract, and the package owns it.** For faction i the off-diagonal budget is B_i = S − w_ii. `influence.withSources` (§15) takes the cap as an argument and refuses (`Err`) any request whose source weights for one faction sum to more than ⌊cap · B_i / S⌋. The kernel always passes cap = 300,000. The self-weight w_ii, and so λ_i, never changes. The faction's in-world weights shrink to fill B_i minus the sources' share, and are apportioned so the row still sums to exactly S. A faction with w_ii = S has B_i = 0, so no virtual agent reaches it: a lone faction is moved only through its anchor (§5.2). SD-11 works the cap.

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

#### 2.5 Integer arithmetic

- All opinions, weights, anchors and powers are integers in ppm (S = 10⁶). One step: `x_i ← (λ_i · ⌊Σ_j w_ij x_j / S⌋ + (S − λ_i) · u_i) / S`, integer division, all values non-negative, so floor is the only rounding. VM and interpreter agree bit for bit.
- [Q183] **The integer map need not converge.** An earlier draft said the integer map is a contraction that always settles within 64 rounds. That is false. Flooring can leave it in a cycle. SD-17 is a two-cycle inside this doc's own domain (coupled, λ ≤ 0.8). The integer map can also have more than one fixed point: SD-3 from u and from 0 stop 1 ppm apart. So `settle` promises a bounded, deterministic iteration and an error bound, not convergence.
- [Q183] **Settling (the contract).** `settle(net, u, x, cap)` applies `step` at most `cap` times (the kernel passes 64, Design). For k = 1 … cap it computes y = step(x). If y = x it returns `{ x, rounds: k − 1, status: Converged }`. Otherwise it sets x ← y and goes on. After `cap` steps without a repeat it returns `{ x: x_cap, rounds: cap, status: CapReached }`. **`rounds` counts the steps that changed x.** The confirming step is evaluated but not counted, so a converged settle evaluates rounds + 1 steps. **On `CapReached` the iterate after exactly `cap` steps (x_cap) is returned and governs policy.** It is a pure function of (net, u, x, cap), so it is identical on both backends and in every replay. The error bound below holds for it as for a fixed point, so the kernel treats both statuses alike and records the status only as a diagnostic (the persona sweep counts `CapReached` settles).
- [Q183] **Rounding bound, with both floors.** Write F for the exact map, F(x)_i = λ_i (Wx)_i / S² + (S − λ_i) u_i / S, and G for the integer step. The inner floor drops a fraction f_i ∈ [0, 1) of ⌊(Wx)_i / S⌋, which costs λ_i f_i / S < 0.8 ppm after the outer multiply. The outer floor drops up to another 1 ppm. So 0 ≤ F(x)_i − G(x)_i < e = 1 + λ_max/S ≤ 1.8 ppm, and G never rounds up. ΛW/S is non-negative with row sums λ_i, so its ∞-norm is λ_max ≤ 0.8 (§1.1). With x* = F(x*):
  - above x*: x_k − x* ≤ ΛW(x_{k−1} − x*)/S, so max_i (x_k − x*)_i ≤ 0.8^k · max(0, max_i (x_0 − x*)_i);
  - below x*: x* − x_k < ΛW(x* − x_{k−1})/S + e, so max_i (x* − x_k)_i < 0.8^k · S + e/(1 − 0.8) = 0.8^k · S + 9.
  - After 64 rounds 0.8^64 · S = 0.63 ppm, so every component of x_64 lies in (x*_i − 9.7, x*_i + 0.7) from any start in [0, S]. Every integer fixed point and every point of a cycle repeats forever, so it lies in **(x*_i − 9, x*_i]** (SD-6). Converged or not, a settle of 64 rounds ends within 10 ppm of x*. SD-1 lands 0.68 and 0.75 ppm under x*; SD-17's cycle lies 0.86 and 1.86 ppm under x*; 4,000 random coupled networks (1–5 factions, 0–3 virtual agents, random starts) stayed within (x* − 5.0, x*] (V24).
- **Half-lives:** `decay(v, Δd, Hd)` = ⌊v · L[q mod 256] / S⌋ >> ⌊q / 256⌋ with q = ⌊256 Δd / Hd⌋ (days), L[k] = round(S · 2^(−k/256)): a 256-entry table, finite over its whole range (gate 5), lagging the continuous curve by at most H/256 (SD-8).
- [Q183] **The shift is clamped.** `decay` returns 0 when ⌊q/256⌋ ≥ 20, with no shift evaluated. Inputs are in [0, S], so ⌊v · L[k] / S⌋ ≤ 10⁶ < 2²⁰ = 1,048,576, and a shift of 20 or more already gives 0 (2⁻²⁰ · 10⁶ = 0.95 < 1). The clamp therefore changes no value. It makes the result independent of how an engine treats a shift of 64 or more. That case is reachable: at H = 10 y (3,652 d) a gap of 640 y (233,760 d) gives q = 16,386, a shift of 64. The controller measured `>> 64`, `>> 70` and `>> 10000` as 0 on AILANG v1.0.0's three backends (V25), so this is not a live bug. SD-8 now carries the boundary and the long gap. `decay` also requires 0 ≤ v ≤ S, Δd ≥ 0 and Hd ≥ 1 (a `requires` contract on the caller).

#### From §3.3 (appraisal): the gain and hit formulas `gain` and `hit` implement

A delivery caught by faction i moves its anchors: for each attitude a, r_i,a = base_a(kind) + Σ_axes m_a,axis(kind) · (v_i,axis − 0.5), clamped to [−1, 1], then

    welcome (r > 0):  u ← u + g · r · (1 − u)          (D-198's contact gain, scaled by r)
    unwelcome (r < 0): u ← u − g · |r| · u              (D-198's upheaval hit, scaled by |r|)


### 14. Check values (SD rows)

**Prefix.** `SD-n`, for social dynamics. Checked 2026-12-17 that it is unused: no `SD-<digits>` id in this repo's design docs or code (only `BSD-3-Clause` licence strings matched), the design repo at `b5efb7a`, or the cached `social_dynamics`, `crew_core` and `worlds` packages. The repo's other prefixes (OB, HB, RS, RES, SUP, LW, …) are untouched; SUP rows stay `loop-tech.md`'s and are quoted here as SD-9.

All rows below were computed in exact rational arithmetic and, for the integer rows, by the integer map of §2.5 (a scratch oracle, not committed). ppm values are integers. [Q183] WM0 commits that oracle as `tools/world_minds_ref.py` (role `oracle`): it recomputes every SD row, exact and integer, and the package's tests must agree with it (Deliverables, V24). For integer settles, "rounds" counts the steps that changed x (§2.5); the start is stated in each row, because the integer map can have more than one fixed point.

| ID | Case | Inputs | Expected |
|---|---|---|---|
| SD-1 | FJ, two factions | W = [[0.6, 0.4], [0.2, 0.8]], λ = 1 − diag(W) = (0.4, 0.2), u = (0.9, 0.1) | x* = (583/790, 103/790) = (0.737975, 0.130380); integer settle (737974, 130379), `Converged`, in 10 rounds from u and 12 from (0, 0) (11 and 13 step evaluations) [Q183: rounds defined] [C183, codex:gpt-6.3-astra] Regression: settle from u with cap = 10 → `CapReached`, cap = 11 → `Converged`; both return (737974, 130379) with rounds = 10, on the oracle and both backends |
| SD-2 | Support from SD-1 | p = (0.7, 0.3) | σ = 439/790 = 0.555696; the anchors alone would give 0.66 |
| SD-3 | FJ, three factions; influence crosses a threshold | W = [[0.5, 0.3, 0.2], [0.25, 0.5, 0.25], [0, 0.1, 0.9]], u = (0.8, 0.5, 0.1), p = (0.5, 0.3, 0.2) | x* = (1009/1580, 3611/7900, 821/7900) = (0.638608, 0.457089, 0.103924); σ = 0.477215 (integer 477214): **below** the 0.5 answer threshold though the anchors' weighted mean is 0.57. [Q183] Integer settle from u: (638607, 457088, 103924), `Converged`, 13 rounds. From (0, 0, 0) it stops at a different fixed point, (638606, 457087, 103923), `Converged`, 14 rounds: both within (x* − 9, x*] |
| SD-4 | DeGroot limit | Λ = I, W of SD-1, x(0) = (0.9, 0.1) | consensus 11/30 = 0.366667 (left eigenvector (1/3, 2/3)) |
| SD-5 | One faction = D-198 | W = [1] ⇒ λ = 0 | x ≡ u every round; σ trace identical to the scalar for any event stream |
| SD-6 | Rounding bound [Q183: re-derived with both floors, §2.5] | λ_max = 0.8; per-step loss e < 1 + λ_max = 1.8 ppm | every integer fixed point and every point of a cycle lies in (x*_i − 9, x*_i]; checked on SD-1, SD-3 (both starts), SD-11, SD-17 and 4,000 random coupled networks (worst seen x* − 5.0) |
| SD-7 | Settle cap [Q183: claims only what holds] | ‖ΛW/S‖∞ = λ_max ≤ 0.8, cap 64 | `settle` evaluates at most 64 steps. The returned x, `Converged` or `CapReached`, lies in (x*_i − 9.7, x*_i + 0.7) from any start in [0, S] (0.8⁶⁴ · 10⁶ = 0.63 ppm). Convergence is **not** promised (SD-17) |
| SD-8 | Half-life table | H = 100 y (36,525 d), from 10⁶ | 500,000 after 100 y exactly; 709,024 after 50 y (continuous 707,107); first below 200,000 on day 84,893 = 232.42 y (continuous 232.19). [Q183] Clamp boundary: decay(10⁶, 19·Hd, Hd) = 1 (shift 19); decay(10⁶, 20·Hd, Hd) = 0 (clamped). Long gap: H = 10 y (Hd = 3,652), Δd = 233,760 (640 y): q = 16,386, ⌊q/256⌋ = 64 → 0 by the clamp, with no shift evaluated |
| SD-9 | D-198's SUP-1..4 in fixed point (steady state; after / before a contact) | g 0.25 and 0.5 every 10, 50, 200, 1,000 y | 10 y: 0.836 / 0.781 and 0.939 / 0.877; 50 y: 0.534 / 0.379 and 0.775 / 0.549; 200 y: 0.308 / 0.077 and 0.571 / 0.143; 1,000 y: 0.250 / 0.000 and 0.500 / 0.000; each within 0.01 of SUP-1..4 |
| SD-10 | Polarisation by appraisal | three factions at 0.5; a landing (g 0.8) appraised r = (+0.8, +0.2, −0.6); p = (0.4, 0.4, 0.2) | anchors (0.82, 0.58, 0.26), spread 0 → 0.56; all-to-all W = [[0.6, 0.2, 0.2], …] settles (0.7438, 0.5724, 0.3438), spread 0.40, σ 0.5952; with the open and reticent factions cut, W = [[0.6, 0.4, 0], [0.2, 0.6, 0.2], [0, 0.4, 0.6]]: (0.7680, 0.5730, 0.3259), spread 0.4421, σ 0.6016; DeGroot (no anchors) would give consensus 0.5533 |
| SD-11 | A neighbour's account as a stubborn virtual agent [Q183: brought inside the 0.3 cap of §2.2] | world B, factions with anchors (0.2, 0.6), W_B = [[0.6, 0.4], [0.3, 0.7]]; faction 1's budget B_1 = 0.4, so A's account (0.9) may take at most 0.3 × 0.4 = 0.12: `withSources` gives [[0.6, 0.28, 0.12], [0.3, 0.7, 0], [0, 0, 1]], u = x₀ = (0.2, 0.6, 0.9) | without: (0.276451, 0.563140); with the account at the cap: (0.298089, 0.565605), integer settle from u (298088, 565604, 900000), `Converged`, 10 rounds. Asking for 0.2 (the earlier draft's weight; exact result (0.312340, 0.567229)) is refused with `Err` |
| SD-12 | Two worlds at the world level | anchors 0.9 and 0.2 toward the ship; W = [[0.7, 0.3], [0.5, 0.5]] | (321/380, 473/1140) = (0.844737, 0.414912) |
| SD-13 | A bloc's council | members pairwise 12, 20, 25 ly; ρ = 0.5 | one council 2D = 50 y; 7 rounds to 1 % (0.5⁷ = 0.0078); about 350 y to a settled common stance |
| SD-13b | Cohorts sway each other | anchors (0.875, 0.375, 0.625); W = [[0.6, 0.2, 0.2], [0.3, 0.4, 0.3], [0.1, 0.1, 0.8]] | (0.813535, 0.538650, 0.627433): the second cohort's target rises from low to fair |
| SD-14 | Upheavals with unrest | Earth's base rate 1/200 y | U = 0: the base stream exactly; U = 10⁶: 4/200 = 1/50 y |
| SD-15 | A strike, witnessed | target T; witness W at 10 ly; ship at 30 ly from W | W reached at t₀ + 10 y; caught with 0.9 / 0.5 / 0.02 (§3.2); if caught and W feared T (F = 0.8, T_target = 0): r_τ = −0.6 + 0.72 = +0.12, so W's trust rises a little and its fear (+0.8) more; W's reaction reaches the ship no sooner than t₀ + 40 y |
| SD-16 | Cost bound [Q183: redone in §4.3] | §4.3 | ≤ 480 web edges; ≤ 15 agents a network; ≤ 182,400 multiply-adds a settling commit, ≤ 190 a scaling commit; ≤ 2.52 × 10⁸ a run before ship acts, ≤ 8,755,200 per ship act; C1–C4 never exceeded on the cap-saturating fixture |
| SD-17 | [Q183] The integer two-cycle (codex:gpt-6.3-astra) | W = [[0.2, 0.7, 0.1], [0.7, 0.2, 0.1], [0, 0, 1]]; λ = (800000, 800000, 0); u = (500000, 500000, 500003); x₀ = (499999, 500000, 500003) | `step` alternates (500000, 499999, 500003) ↔ (499999, 500000, 500003) forever. `settle(cap 64)` returns x = (499999, 500000, 500003) (x₆₄, an even number of steps), rounds 64, `CapReached`. x* = (500000.857, 500000.857, 500003): the cycle lies 0.86 and 1.86 ppm under it, inside SD-6. Control: from x₀ = u, `Converged` in 0 rounds at (500000, 500000, 500003) |
| SD-18 | [C183] Integer `gain` and `hit` (gemini-4-neon) | the Integer rules of §15 | gain(333333, 250000, 700000) = 449999 (exact 449999.725); gain(777777, 500000, −333333) = 648148 (exact 648147.63; the floor is on the subtracted term); hit(333333, 300000) = 233334 = gain(333333, 300000, −S); gain(0, S, S) = S; hit(S, S) = 0 |
| SD-19 | [C183] Largest remainder, ties and errors (gemini-4-neon) | `rowStochastic`, `similarityWeights` | rowStochastic([[1, 1, 1]]) = [[333334, 333333, 333333]] (the tie goes to j = 0); [[2, 1]] → [[666667, 333333]]; [[0, 0]], [[1, −1]] and [] → `Err`. A faction with w_ii = 899,999 and two equal claimants (same power and kinship above the cut) → [899999, 50001, 50000] (the leftover ppm to the lower index) |

### 15. The package change: `sunholo/social_dynamics` 0.5.0, module `influence`

Package first (CLAUDE.md gate 3's pattern for physics, applied to the social rule). [Q183] The package AGENT.md's requirement of separate explicit authorisation to publish is met by **D-210** (Mark, attended 2026-12-17: *"yes you cna publish"*; V14), which the publish commit cites.

```ailang
module sunholo/social_dynamics/influence    -- pure, integer ppm, strict-bytecode clean

export type Net = { n: int, w: [[int]], lambda: [int] }      -- rows sum to 1,000,000; lambda_i = S - w_ii
export pure func scale() -> int                                -- 1,000,000
export pure func rowStochastic(weights: [[int]]) -> Result[[[int]], string]   -- apportion each row to exactly S
export pure func coupled(w: [[int]]) -> Net                    -- lambda from the coupling condition
export type Sourced = { net: Net, u: [int], x: [int] }         -- [Q183] the values travel with the net
export pure func withSources(net: Net, u: [int], x: [int], values: [int], weights: [[int]], cap: int) -> Result[Sourced, string]
                                                               -- stubborn virtual agents; Err past the cap (§2.2)
export pure func similarityWeights(kin: [[int]], power: [int], self: [int], cut: int) -> [[int]]
export pure func step(net: Net, u: [int], x: [int]) -> [int]
export type SettleStatus = Converged | CapReached              -- [Q183]
export type Settled = { x: [int], rounds: int, status: SettleStatus }
export pure func settle(net: Net, u: [int], x: [int], cap: int) -> Settled   -- §2.5: rounds = steps that changed x; x_cap on CapReached
export pure func weighted(p: [int], x: [int]) -> int           -- sigma = sum p_i x_i / S
export pure func gain(v: int, g: int, r: int) -> int           -- welcome / unwelcome appraisal (D-198 at r = S)
export pure func hit(v: int, h: int) -> int
export pure func decay(v: int, days: int, halfLifeDays: int) -> int   -- the 256-entry table
export pure func halfLifeTable() -> [int]
```

Contracts (`ensures`): rows sum to S; outputs in [0, S]; `settle` never exceeds `cap`; `decay` is non-increasing in days. [Q183] Added:
- `settle`: 0 ≤ rounds ≤ cap. [C183, codex:gpt-6.3-astra, verbatim] "Converged iff an unchanged step was observed within the evaluation budget. CapReached means all cap evaluations changed x, even if x_cap is itself fixed." On `CapReached`, rounds = cap and x is the iterate after exactly `cap` steps. No convergence is promised (SD-17).
- `withSources`: n grows by len(values); the returned u and x are the inputs with `values` appended to both, so a virtual agent's value cannot be lost; each source row is stubborn (w = S on itself, λ = 0); for each faction i, w_ii and λ_i are unchanged, its source weights sum to at most ⌊cap · (S − w_ii) / S⌋ or the call returns `Err`, and its in-world weights are rescaled (largest remainder) so the row sums to S; values in [0, S]. **Owner of the cap: the package enforces it; the caller chooses it** (the kernel passes 300,000, §2.2).
- `decay`: returns 0 when ⌊q/256⌋ ≥ 20 (§2.5), requires 0 ≤ v ≤ S, days ≥ 0, halfLifeDays ≥ 1.

**Publish gate [C183, oc-kimi-k3-1-pro, verbatim]:** "Make §15's publish step conditional on a new verification-log row recording that amendment and its ledger commit." "restore SD-9/14/15/16 to the pre-publish acceptance gate rather than publishing under the current approval." Until then WM0 builds, tests and opens its ailang-packages PR, and does not publish. **Met 2026-12-18 (iteration 189):** D-215 = A amends D-210 to this set; its ledger commit is recorded in V31, so 0.5.0 publishes with SD-1..SD-8, SD-10..SD-13b and SD-17..SD-19, and SD-9, SD-14, SD-15 and SD-16 join the WM1/WM2 kernel's acceptance gate.

#### Integer rules [C183]

Applied verbatim from gemini-4-neon (split-doc quorum, iteration 183): 1. Add an Integer Rules subsection under section 15 pinning exact integer formulas and deterministic tie-breaking: define gain(v, g, r) with requires 0 <= v, g <= S and -S <= r <= S as v + (g * r * (S - v)) / (S * S) for r >= 0 and v - (g * (-r) * v) / (S * S) for r < 0 using integer floor division; define hit(v, h) as v - (h * v) / S (equivalent to gain(v, h, -S)); define largest-remainder apportionment in rowStochastic, similarityWeights, and withSources to break equal-remainder ties by lowest column index j; document exact Err cases for rowStochastic (negative entry, zero-sum row, empty matrix) and withSources (dimension mismatch, negative weight, out-of-range value or cap) and requires contracts for coupled, similarityWeights, and weighted.

In ppm terms: `gain(v, g, r)` = v + ⌊g·r·(S − v) / S²⌋ for r ≥ 0 and v − ⌊g·(−r)·v / S²⌋ for r < 0; `hit(v, h)` = v − ⌊h·v / S⌋ = `gain(v, h, −S)`. The largest products are below 10¹⁸, inside a 64-bit int. Largest remainder: floor every share, then give the leftover ppm one each to the largest fractional remainders, ties to the lowest column index j. `rowStochastic` returns `Err` on an empty matrix, a negative entry or a zero-sum row; `withSources` on a dimension mismatch, a negative weight, a value or cap outside [0, S], or source weights past the cap (§2.2).

Tests: SD-1 to SD-8 (SD-1 with its cap cases), SD-10 to SD-13b, SD-17, SD-18 and SD-19 [C183], the table's finiteness and monotonicity, and the one-faction identity over a random event stream (keyed); each run under `ailang test` and `ailang test --strict-bytecode`, and each value equal to `tools/world_minds_ref.py`'s. CHANGELOG entry, `[release] kind = "minor"`, `ailang pkg quality` with no gates, publish. It needs no session, so the "century-long campaigns" limit of the engine does not apply.

Then: **`crew_core` 0.8.0** adds `driftWith(p, day, signals, short, net)` (drift with a cohort network; `drift` unchanged); **`worlds` 0.7.0** adds `history.upheavalsIn` (loop-tech OQ-S4) and a keyed second stream for unrest thinning; the loop pins all three.

### 17. Conflict surface: what the kernel reuses from `social_dynamics` 0.4.1, and what it does not [Q183]

The kernel does **not** call `relationships.deliver` or `appraisalContext`. It reuses their rules, not their code.

| 0.4.1 piece | Reused? | Why |
|---|---|---|
| `relationships.deliver(c, p, s, principal, d)`: refuses a delivery before its `notBefore` | The rule, yes (§2.3, §3.1: nothing acts before it arrives). The function, no | It runs inside the engine's session: a `Config`, `Policies` and a principal, with `notBefore` compared to the session's integer `tick`. The kernel's events are galaxy-clock days spread over up to 100,000 years. Its deliveries are already ordered by (tArrive, id) and checked by AC-W3 and AC-W4 |
| `appraisalContext(s, observer, evidence)`: an observer sees only what it knows | The rule, yes (§3.2 attribution, §10's firewall). The function, no | It reads the session `State`. The kernel's knowledge is the truth's delivery log, and the ship's is `knowledge.ail` (D-187, R7) |
| The engine's session and retention caps | No | AGENT.md: "Exhausted immutable retention requires a new session; save/reload migration and century-long unbounded campaigns are outside this experimental release." It caps evidence at 512 and knowledge at 2,048 per session. A run's societies outlive both |
| The new `influence` module (§15) | Yes, the code | Pure and integer, with no session, tick or retention. It is the only new package surface WM1+ calls (plus `crew_core` 0.8.0 and `worlds` 0.7.0) |

**Files WM1+ touch** (V22: every existing one is tracked): `sim/loop/types.ail`, `state.ail`, `step.ail`, `truth.ail`, `knowledge.ail`, `view.ail`, `screens.ail`, `sim/loop/CONTRACT.md` and `tools/loop_firewall.sh` (all exist); `sim/loop/society.ail`, `sim/loop/society_test.ail` and `mk/loop-society.mk` (new). WM0 adds `tools/world_minds_ref.py` and its line in `tools/python-allowlist.txt` (new). Nothing else in `sim/`, `ui/` or `tools/` changes.

## Scope

**In:** the module `sunholo/social_dynamics/influence` and its tests (SD-1 to SD-8, SD-10 to SD-13b, SD-17, SD-18, SD-19), CHANGELOG, `ailang.toml` (0.5.0), README/AGENT.md module docs, `_smoke.ail`, `ailang pkg quality` with no gates, publish (only after the D-210 amendment, §15 [C183]); in the game repo the oracle `tools/world_minds_ref.py` (role `oracle`). **Out:** SD-9, SD-14, SD-15, SD-16 (kernel and other-package rows); everything in the parent's §1, §3.1–§3.4 beyond the two formulas, §4–§13, §16–§17; the kernel `sim/loop/society.ail` (WM1); `crew_core` 0.8.0 and `worlds` 0.7.0; the sim pin.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-W1 | [Q183] `influence` reproduces SD-1 to SD-8 (with SD-1's cap cases), SD-10 to SD-13b, SD-17, SD-18 and SD-19 [C183], as values, `rounds` and `status`; `settle` never exceeds `cap` and returns x_cap on `CapReached`; every returned x lies within SD-6's and SD-7's bounds (no claim of convergence); `withSources` keeps the values in u and x and refuses past the cap (SD-11); `decay` is clamped (SD-8); rows sum to S; the half-life table is finite and monotone; the same results on the interpreter and the strict VM; every value equals the committed oracle's | `cd ailang-packages/packages/social-dynamics && ailang test && ailang test --strict-bytecode` · `ailang pkg quality` · `python3 tools/world_minds_ref.py --check` (this repo) |

## Sub-milestones and estimates

| M | What | LOC | Depends |
|---|---|---:|---|
| **WM0** | Package: `social_dynamics` 0.5.0 `influence`, tests SD-1..SD-13b and SD-17 on both backends, CHANGELOG, quality, publish (only after the D-210 amendment, §15 [C183]). [Q183] In this repo: the oracle `tools/world_minds_ref.py` (role `oracle` in `tools/python-allowlist.txt`) recomputing every SD row | 350 + 250 tests; oracle about 150 | — |

## Verification log (rows carried from the parent, plus the controller's)

| # | What | How, 2026-12-17 |
|---|---|---|
| V2 | Friedkin & Johnsen 1990, eqs. 1–7 and the constraints β = 1 − α, Σw = 1; DeGroot 1974 listed as a special case | the paper, opened at https://escholarship.org/uc/item/2r82w1vs (J. Math. Sociology 15(3–4), 193–205, doi:10.1080/0022250x.1990.9990069), pp. 193–198 |
| V3 | The per-agent form x(k+1) = ΛWx(k) + (I − Λ)u, the coupling condition, Theorem 21, virtual stubborn agents | Proskurnikov & Tempo, "A tutorial on modeling and analysis of dynamic social networks. Part I", Annual Reviews in Control 43 (2017) 65–79, arXiv:1701.06307, §6, opened |
| V4 | Friedkin & Johnsen 2011 | *Social Influence Network Theory: A Sociological Examination of Small Group Dynamics*, Cambridge University Press, Structural Analysis in the Social Sciences 33, doi:10.1017/CBO9780511976735: the publisher's page opened; the book itself not opened, so its equations are cited through V3 |
| V5 | DeGroot 1974 | "Reaching a consensus", JASA 69(345), 118–121, JSTOR 10.2307/2285509: citation confirmed; the original not opened (an archive copy refused automated access); its rule is cited through V2 and V3 |
| V6 | Polarisation and repulsion | Flache et al., "Models of social influence: towards the next frontiers", JASSS 20(4) 2 (2017), doi:10.18564/jasss.3521, opened at https://www.jasss.org/20/4/2.html; Takács, Flache & Mäs, PLoS ONE 11(6): e0157948 (2016), arXiv:1406.0900 abstract opened |
| V8 | Check values | exact rational arithmetic and the §2.5 integer map in a scratch oracle (Python, not committed) |
| V9 | Packages | `~/.ailang/cache/registry/sunholo/{social_dynamics/0.4.1, crew_core/0.7.0, worlds/0.6.0}`; latest per `ailang pkg info`, 2026-12-17 |
| V12 | `SD-` unused | `git grep` over this repo, grep over the design repo and the three cached packages |
| V13 | [Q183] D-208 resolved | `git show origin/main:design_docs/stapledon-mission.md \| grep -E '^\| D-(208\|210) '` (origin/main `e0954cbd`): `\| D-208 \| RESOLVED \| World minds: … **ANSWERED — APPROVED (Mark, attended 2026-12-17):** "I accept all 17", after OQ-M1..OQ-M17 were listed with recommendations.` |
| V14 | [C183] D-210 and the reduced scope (oc-kimi-k3-1-pro, verbatim) | “D-210's quoted SD-1..SD-16 test condition is not satisfied by the reduced WM0 scope. Publication is blocked until an attended D-210 amendment explicitly authorizes the test set SD-1..SD-8, SD-10..SD-13b and SD-17 and defers SD-9/14/15/16 to their owning milestones.” Context, measured by the controller: the ledger row reads "Publish after tests (SD-1..SD-16)"; the §15 Mark approved under D-208 (`git show 4587bd93:design_docs/planned/r3/loop-world-minds.md`, the Contracts paragraph) listed "Tests: SD-1 to SD-8, SD-10 to SD-13b". D-210 also reads `verdict=fleet` in `mission_ledger_provenance.sh`. Asked as a new ledger row |
| V23 | [Q183] social_dynamics 0.4.1 surface (§17) | `grep -n` in `~/.ailang/cache/registry/sunholo/social_dynamics/0.4.1/`: `relationships.ail:13 export pure func appraisalContext(s: State, observer: string, evidence: string)`; `relationships.ail:53 export pure func deliver(c: Config, p: Policies, s: State, principal: Principal, d: Delivery)`; line 60 refuses `d.notBefore > s.tick`; `AGENT.md:49–50` "Exhausted immutable retention requires a new session; save/reload migration and century-long unbounded campaigns are outside this experimental release"; line 44 lists the caps evidence512, knowledge2048 |
| V24 | [Q183] Integer rows and the bound (scratch oracle in /tmp, not committed; WM0 commits its successor) | `python3 -I /tmp/wm183/o.py`: SD-1 `([737974, 130379], 10, True)` from u, `([737974, 130379], 12, True)` from 0; SD-3 `([638607, 457088, 103924], 13, True)` from u, `([638606, 457087, 103923], 14, True)` from 0, σ_int 477214; SD-17 λ `[800000, 800000, 0]`, six steps alternate `[500000, 499999, 500003]` ↔ `[499999, 500000, 500003]`, settle(64) `([499999, 500000, 500003], 64, False)`, from u `([500000, 500000, 500003], 0, True)`, x* 500000.857; SD-11 at 0.12 exact (0.298089, 0.565605), integer `[298088, 565604, 900000]` 10 rounds; at 0.2 (0.312340, 0.567229); fuzz 4,000 networks: error in [−5.004, 0], `CapReached` 0, max rounds 57; SD-8 500000, 709024, day 84893; H10: q 16386, shift 64, decay 0; decay(10⁶, 19·Hd) = 1, decay(10⁶, 20·Hd) = 0; 2⁻²⁰ · 10⁶ = 0.954 |
| V25 | [Q183] Shifts of 64 or more (attributed to the mission controller, not re-run here) | The controller measured on AILANG v1.0.0: `1000000 >> 64`, `>> 70` and `>> 10000` print 0, and `>> 3` prints 125000, on the interpreter, `--bytecode` and `--strict-bytecode`. Not re-run in this pass: the clone has no `runtime/bin/ailang`, and the `ailang` on PATH is v1.0.2-37, not the pin |
| V26 | [Q183] `ailang test --strict-bytecode` (AC-W1) | `ailang test --help \| grep -n -i bytecode` (PATH ailang v1.0.2-37): `--bytecode` (line 14), `--strict-bytecode` "As --bytecode, but a body the VM cannot run fails its test" (line 17). Not checked on the v1.0.0 pin |
| V27 | [Q183] `SD-17` was free; the oracle role exists | `git grep -l 'SD-17'` outside this doc: 0 files; this doc at HEAD: `SD-17` 0, control `SD-16` 2. `grep -c -P '\toracle$' tools/python-allowlist.txt` = 14; `world_minds_ref` = 0 (WM0 adds it) |
| V28 | The pinned toolchain has `--strict-bytecode` on `ailang test`, and large shifts give 0 on every engine (answers oc-glm-5-4's round-2 catch; measured by the mission controller, iteration 183) | `runtime/bin/ailang --version` → `AILANG v1.0.0` (commit 32083c8); `runtime/bin/ailang test --help \| grep -i bytecode` → `--bytecode` and `--strict-bytecode  As --bytecode, but a body the VM cannot run fails its test`; a scratch module printing `1000000 >> 3`, `>> 63`, `>> 64`, `>> 70`, `>> 10000` gives `125000 0 0 0 0` under `run`, `run --bytecode` and `run --strict-bytecode` on that same v1.0.0 binary. With §2.5's clamp no shift of 20 or more is evaluated, so this is documentation, not a dependency |
| V29 | [C183] Contracts under the pinned test runner (gemini-4-neon) | `runtime/bin/ailang test --help \| grep -iE "contract\|verify"` → no output (control: the same help lists `--strict-bytecode`); `runtime/bin/ailang run --help` → "-verify-contracts … Evaluator only; refused with --bytecode/--strict-bytecode (CTR004)". So `requires`/`ensures` are not executed by `ailang test` on either backend; `ailang pkg quality` proves what Z3 can (18/48 at 0.4.1 base, PUB016 for the rest). WM0's tests therefore assert each contract as an explicit check, on both backends |
| V30 | [C183] Kimi's premise | `git show origin/main:design_docs/stapledon-mission.md \| grep "^\| D-210 "` → "Publish after tests (SD-1..SD-16)"; the D-208-approved §15 at `4587bd93` → "Tests: SD-1 to SD-8, SD-10 to SD-13b" |
| V31 | D-210 amended by D-215 (the Publish gate's row, §15 [C183]) | `scripts/mission_ledger_provenance.sh --id D-215 --file design_docs/stapledon-mission.md` on record branch `mission/stapledon-iter158` at `4286b31e` → `verdict=attended flip=5225d359 creation=0dbd0051`; the row reads "ANSWERED — A (Mark, attended 2026-12-18: \"yes A\"): amend D-210; publish sunholo/social_dynamics 0.5.0 now with the tests it can have today (SD-1..SD-8, SD-10..SD-13b, SD-17..SD-19 …); SD-9, SD-14, SD-15 and SD-16 land with the WM1/WM2 kernel". Read by the mission controller, iteration 189 |

## Change log

| Date | Change | Why |
|---|---|---|
| 2026-12-17 | Split from `loop-world-minds.md` at `dd8b782d` by the mission controller (iteration 183): verbatim extraction of the package surface plus V28 | Round-2 quorum objections localised on the parent's kernel sections while oc-glm-5-4 passed; the package surface is reviewer-clean, so it is re-quorummed alone (Gate 2 decomposition rule) |
| 2026-12-17 | [C183] **Narrow-refinement carve-out (iteration 183).** The split doc's own quorum (oc-kimi-k3-1-pro, codex:gpt-6.3-astra, gemini-4-neon; GLM reserve) blocked 3/3, every objection a determinism, completeness or attribution fix with a reviewer-authored `proposed_fix`, none disputing the direction. The controller applied the three fixes verbatim: Astra's settle status rule and SD-1 cap cases; Neon's integer rules, tie-breaks, Err cases, SD-18, SD-19, §17 re-included and V29; Kimi's publish gate (V14) pending a D-210 amendment. Routed to the planner without a further quorum | Gate 2 narrow-refinement carve-out (used before in this mission, iteration 165) |
| 2026-12-18 | Publish gate met: V31 records D-215 (attended, flip `5225d359`), which amends D-210 to the tested set. Judge Sonnet 91 PASS on publish readiness; `sunholo/social_dynamics@0.5.0` published from ailang-packages #246 at `c228ec0a` (content `sha256:3f13fa0d…`) | Mission controller, iteration 189 |
