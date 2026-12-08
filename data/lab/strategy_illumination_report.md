# Strategy Self-Play Illumination & Pathology Guardrails Report (Wave 6 SD1)

Generated deterministically from pure AILANG (`sim/strategy_runner.ail` + `sim/tools/strategy_eval.ail`) on the strict bytecode VM (`VM == interpreter`).
This report enforces **Goodhart-safe negative pathology guardrails** (Layer 1) and **Quality-Diversity (`MAP-Elites`) persona illumination** (Layer 2)—never a single scalar "fun KPI".

- **Matrix:** 6 informed Captain Personas + `UniformRandom` baseline × 4 presets (`literature`, `lonely`, `stapledon`, `teeming`) × 2 seeds = **56 multi-leg campaigns** (`272` total relativistic legs).
- **G-PHYS (Hard Gate):** **PASS** — `0` physics errors (`oneMinusBeta <= 0`), `0` negative/out-of-bounds stocks, `0` hidden-truth reads by policies.
- **G-DOM (Dominance / Dead-Option Diagnostic):** PASS (0 dominant, 0 dead)
- **G-AGENCY (Anti-Coin-Flip Separation):** **PASS** — 3/4 target axes beat `UniformRandom` (`healthy_agency`).
- **G-DRAMA (Plan Reversals & Early Soft-Locks):** **PASS** — reversal rate `28.3%` (52/184 post-Leg-1 legs), early soft-locks `0.0%` (0/48 runs), crises triggered: `46`.
- **Layer 2 Illumination (`stapledon` 4×4 `MAP-Elites` Grid):** **6/16 cells illuminated** (`AC4`: PASS). `BeaconSprinter` mean Earth years `255.6 yr` / cohesion `0.00` vs. `ArkShepherd` mean Earth years `96.5 yr` / cohesion `0.99`.

## Layer 1 — Choice Distribution (`G-DOM` Diagnostic across Informed Runs)

| Category | Option | Picks | Share | Verdict |
|---|---|---:|---:|---|
| burn_profile | `conserve_mass` | 118 | 50.9% | healthy |
| burn_profile | `standard_cruise` | 70 | 30.2% | healthy |
| burn_profile | `relativistic_push` | 44 | 19.0% | healthy |
| stopover_stance | `flyby_scan` | 100 | 43.1% | healthy |
| stopover_stance | `orbital_survey_30d` | 88 | 37.9% | healthy |
| stopover_stance | `deep_harvest_90d` | 44 | 19.0% | healthy |
| archive_compute | `slots_signal_biosphere` | 108 | 46.6% | healthy |
| archive_compute | `slots_mediation_astrometry` | 60 | 25.9% | healthy |
| archive_compute | `override_archive_dispute` | 16 | 6.9% | healthy |
| archive_compute | `slots_spire_damping` | 48 | 20.7% | healthy |

## Offline Counterfactual Regret (Evaluator-Only, Never Seen by Policies)

| Metric | Count | Interpretation |
|---|---:|---|
| Total informed legs evaluated | 232 | Every leg evaluated across Drift / Cruise / Push post-hoc |
| Push beats extinction over Drift | 0 | Legs where `RelativisticPush` arrived at a living Technological world that `ConserveMass` would have missed |
| ConserveMass preserved critical mass | 2 | Legs where `ConserveMass` saved >=200 kg across reserve threshold vs `RelativisticPush` |
| Missed living contact by not pushing | 0 | Legs where a slower profile arrived late while an affordable `RelativisticPush` would have caught life |
| Overpaid mass without state gain | 0 | Legs where `RelativisticPush` drained mass reserve without improving arrival world state over `ConserveMass` |

## Layer 2 — 4×4 `MAP-Elites` Persona Illumination Grid (`stapledon` Preset)

Axis X: Earth-Century Divergence (`earthYears`) · Axis Y: Shipboard Sanctuary/Cohesion vs. High-Risk Signal Sprint

| Sanctuary \ Earth Divergence | <75y Home-Tethered | 75-145y Century-Drift | 145-250y Deep-Leap | >=250y Millennial |
|---|---|---|---|---|
| **Sanctuary-Ark** | archive_loyalist (3) | ark_shepherd (3) | — | — |
| **Balanced-Expedition** | earth_tethered (1) | archive_loyalist (3) | — | — |
| **Strained-Frontier** | — | — | — | — |
| **Signal-Sprint** | — | — | beacon_sprinter (1) | beacon_sprinter (1) |

## Persona Summary (All 4 Presets Combined)

| Persona | Mean Legs | Ship Yr | Earth Yr | Max Reach (ly) | Living | Late | Biospheres | Cohesion | Archive Trust | Free Mass (kg) | Spire Damping |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **Beacon-Sprinter** | 5.0 | 2.9 | 234.6 | 155.3 | 0.00 | 0.00 | 3.88 | 0.00 | 0.63 | 16977.5 | 0 |
| **Ark-Shepherd** | 5.0 | 24.9 | 72.5 | 25.4 | 0.00 | 0.00 | 2.00 | 0.94 | 0.99 | 22971.0 | 10 |
| **Earth-Tethered** | 4.0 | 10.5 | 57.4 | 15.3 | 0.00 | 0.00 | 1.25 | 0.78 | 0.90 | 19892.9 | 0 |
| **Archive-Loyalist** | 5.0 | 7.1 | 66.4 | 26.1 | 0.00 | 0.00 | 1.88 | 0.89 | 1.00 | 19817.4 | 0 |
| **Archive-Skeptic** | 5.0 | 24.8 | 62.2 | 19.3 | 0.00 | 0.00 | 1.62 | 0.98 | 0.76 | 21701.8 | 24 |
| **Adaptive-Opportunist** | 5.0 | 20.2 | 75.5 | 28.7 | 0.00 | 0.00 | 2.00 | 0.74 | 0.98 | 21404.3 | 14 |
| **Uniform-Random** | 5.0 | 23.9 | 113.6 | 50.3 | 0.00 | 0.00 | 1.50 | 0.66 | 0.99 | 20346.6 | 8 |

## Preset Breakdown (Informed Personas)

| Preset | Runs | Mean Legs | Mean Earth Yr | Mean Living | Mean Late | Mean Biospheres | Mean Cohesion | Illuminated Cells (4×4) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `literature` | 12 | 4.8 | 67.2 | 0.00 | 0.00 | 0.33 | 0.72 | 3/16 |
| `lonely` | 12 | 4.8 | 108.6 | 0.00 | 0.00 | 2.08 | 0.69 | 7/16 |
| `stapledon` | 12 | 4.8 | 109.8 | 0.00 | 0.00 | 3.00 | 0.72 | 6/16 |
| `teeming` | 12 | 4.8 | 93.4 | 0.00 | 0.00 | 3.00 | 0.76 | 4/16 |

## Closed-Loop Balance Pass (Before -> After Evidence)

The initial baseline self-play pass (`sim/strategy_decisions.ail` @ `de2baeb7`: `ConserveMass = 0.60*nom`, `RelativisticPush = 1.45*nom` / `gamma = 23.2`, `ismShieldingCrisis < 4000 kg`) exposed two genuine mechanical pathologies under Layer 1 & Layer 2:
1. **Dead `RelativisticPush` & flat mass economy (`G-DOM` finding):** At `gamma = 23.2`, a 40 ly push burned only `53.8 kg` (`0.27%` of the `20,000 kg` bubble reserve), so `relativistic_push` sat at `3.0%` (dead `<5%`), `conserve_preserved_mass = 0`, and mean final mass stayed `19,620..21,620 kg` across all personas.
2. **Insufficient Earth-century divergence (`AC4` finding):** `BeaconSprinter` (`90.6 yr`) and `ArkShepherd` (`95.2 yr`) overlapped on local stars (`maxReach <= 28.7 ly`), illuminating only `4/16` cells and missing the `BeaconSprinter` deep-leap niche.

**One transparent, physics-honest tuning pass** in `sim/strategy_decisions.ail` (all 21 unit tests in `strategy_decisions_test.ail` green, zero physics formulas altered — all drag/energy from `sunholo/relativity 0.14.1`):
- Widened `burnProfilePhi`: `ConserveMass` `0.60 -> 0.56 * nom` (`beta ~ 0.902`, `gamma ~ 2.31`), `StandardCruise` unchanged (`1.00 * nom`, `beta = 0.99`, `1 - beta = 0.01`), `RelativisticPush` `1.45 -> 2.15 * nom` (`beta ~ 0.999977`, `1 - beta = 2.29e-5 > 0`, `gamma ~ 148.0`, where mirror drag `~ gamma^2` produces a real `~2,080 kg` / 40 ly and `~5,650 kg` / 120 ly mass bill).
- Raised `checkMidVoyageCrisis` ISM shielding threshold from `4,000 kg` to `6,000 kg` (30% reserve margin on the `20,000 kg` bubble budget) and aligned the runner's `FarFieldSpec` window to `2,500 yr` with frontier-seeking `BeaconSprinter` scouting.

| Metric | Before Tuning | After Tuning | Status |
|---|---:|---:|---|
| `G-PHYS` (physics / resource / truth-leak errors) | `0 / 0 / 0` | `0 / 0 / 0` | Hard gate PASS |
| `burn_profile`: `conserve_mass` / `standard_cruise` / `relativistic_push` | `53.4% / 43.5% / 3.0% (DEAD)` | `50.9% / 30.2% / 19.0%` | `G-DOM` 0 dead, 0 dominant |
| `stopover_stance`: `flyby` / `survey_30d` / `harvest_90d` | `53.4% / 37.9% / 8.6%` | `43.1% / 37.9% / 19.0%` | Balanced triage |
| `archive_compute`: `sig+bio` / `med+astro` / `override` / `spire_damping` | `51.3% / 24.1% / 6.9% / 17.7%` | `46.6% / 25.9% / 6.9% / 20.7%` | All 4 programs active (`OQ3`) |
| `G-DRAMA` plan reversal rate (post-Leg-1) | `16.3%` (`30/184`) | `28.3%` (`52/184`) | Stronger mid-voyage pivots |
| Mid-voyage crises triggered (across 48 informed runs) | `11` | `46` | Real strain across legs |
| `stapledon` 4x4 `MAP-Elites` illuminated cells | `4/16` (`AC4` FAIL) | `6/16` (`AC4` PASS) | 6 distinct niches covered |
| `BeaconSprinter` vs `ArkShepherd` mean Earth years (`stapledon`) | `90.6 yr` vs `95.2 yr` | `255.6 yr` vs `96.5 yr` | Clean `+159.1 yr` divergence |
| `BeaconSprinter` vs `ArkShepherd` mean cohesion (`stapledon`) | `0.40` vs `0.95` | `0.00` vs `0.99` | Clean `-0.99` divergence |
| Counterfactual `conserve_preserved_mass` legs | `0` | `2` | Mass trade-off now real |

*Note on rare living contacts inside 168 ly:* Under the un-doctored `sunholo/worlds` + `sunholo/observe` passive radio detector (`radarShare = 0.10`, 168 ly radar horizon), active radar-loud civilizations within 168 ly are genuinely sparse (`0` in this 2-seed 326 ly slice while finding `2.08..3.00` biospheres per voyage). Knife-edge living-vs-extinction burn-profile counterfactuals (`RelativisticPush` catching a Technological world at `24.02 yr` that `ConserveMass` misses at `26.1 yr`) are additionally verified deterministically in `sim/strategy_runner_test.ail` test `03`.
