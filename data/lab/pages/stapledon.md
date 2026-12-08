# Universe Lab Scenario: `stapledon` (v1)

> **Status:** **PROVISIONAL** (uses interim far field beyond measured 326 ly Gaia sphere) | **World source:** 326.2 ly Gaia Reach (`sim/reach.ail` + `reach_100pc.bin`) (`stars.json-81.5ly+reach-326ly+provisional-far-field`) | **Seeds:** 8

Stapledon's Voyage, the canonical calibrated-candidate universe (+2.75 dex above prior medians: minds +1.25, tech +1.25, lifetime +0.25). Rich enough for rare living contacts and haunting late contacts across a 100,000-year Earth clock while keeping silence the rule between stars.

## What a player hears from Sol

From Sol, the radio band is silent (0.00 signals per Ranger voyage). A captain leaves on biosignatures alone: 54.25 true living worlds and 15.88 sterile false positives cleared by the 10 m coronagraph.

Under the binding **Ranger** strategy (3000 ly play area, 100000 yr Earth clock), an average voyage achieves **0.00 living contacts** and **0.00 late contacts**, paying **41.2 ship years** aboard and **103 Earth years** at home.

## A typical voyage, leg by leg

Representative Ranger voyage (seed 0, nearest the median): 6 arrivals out to 32.3 ly, ended away from Sol after 45.0 ship years and 118.8 Earth years (0 living contacts, 0 late contacts, 0 Collapse / 0 Ecocide / 0 Transcended ruins).

- **Stop 1 — Gaia DR3 762815470562110464 (8.3 ly):** heard `bio` at SNR 177.3 (emitted state `complex`); arrived to find `complex`. Leg cost: 4.6 ship years, 10.1 Earth years.
- **Stop 2 — Gaia DR3 1872046609345556480 (15.3 ly):** heard `bio` at SNR 84.6 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.6 ship years, 17.1 Earth years.
- **Stop 3 — Gaia DR3 2261614264931057664 (11.2 ly):** heard `bio` at SNR 83.6 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.0 ship years, 13.0 Earth years.
- **Stop 4 — Gaia DR3 425040000962559616 (11.2 ly):** heard `bio` at SNR 83.7 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.0 ship years, 13.0 Earth years.
- **Stop 5 — Gaia DR3 1237090738916392832 (31.5 ly):** heard `bio` at SNR 64.9 (emitted state `complex`); arrived to find `complex`. Leg cost: 6.9 ship years, 33.4 Earth years.
- **Stop 6 — Gaia DR3 4358031335898505472 (18.5 ly):** heard `bio` at SNR 169.5 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 5.9 ship years, 20.3 Earth years.

## How often it goes badly

- **Empty voyages (0 arrivals):** 0.0% of Ranger seeds.
- **Returned to Sol within the Earth clock:** 0.0% of Ranger seeds.
- **Abiotic false positives recorded:** 15.88 per Ranger voyage (shown on the map beside 54.25 true biosignatures).
- **Late contacts (died in transit):** 0.00 per Ranger voyage (closed-form transit-loss share at 3000 ly: 1.7%).

## Strategy comparison (8 paired seeds)

| Strategy | Range | Arrivals (mean ± SE) | Bio True (FP) | Signals | Living Contacts (mean ± SE) | Late Contacts | Ruins (Col / Eco / Trn) | Ship yr | Earth yr | Max reach |
|---|---|---|---|---|---|---|---|---|---|---|
| Ranger | 3000 ly | 6.00 ± 0.00 | 54.25 (15.88 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 41.2 yr | 103 yr | 32.5 ly |
| Surveyor | 1000 ly | 6.00 ± 0.00 | 49.75 (12.12 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.12 | 44.8 yr | 83 yr | 33.2 ly |
| Beacon-hunter | 10000 ly | 6.00 ± 0.00 | 54.25 (15.88 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 38.2 yr | 100 yr | 32.5 ly |
| Homebody | 326 ly | 6.00 ± 0.00 | 49.75 (12.12 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.12 | 56.8 yr | 95 yr | 33.2 ly |

## Target verdicts (binding Ranger mean, 95% t-interval)

| Target | Band | Mean | 95% CI | Verdict |
|---|---|---|---|---|
| `ranger_living_contacts` | [0.50, 4.00] | 0.00 | [0.00, 0.00] | **missed** |
| `ranger_biospheres_visited` | [2.00, 10.00] | 4.25 | [3.01, 5.49] | **met** |
| `ranger_late_or_remnants` | [0.10, 5.00] | 0.00 | [0.00, 0.00] | **missed** |

## How lucky this universe is & closed-form reference

- **Luck over prior medians:** 2.50 dex (mean draw index: 0.0).
- **Disc stars within 3000 ly:** 104260698 stars (20852140 habitable-zone worlds).
- **Closed-form expected living technological worlds at t = 0:** 263.62; **Collapse remnants at t = 0:** 1207.04.

### Relativistic leg-cost reference (`planBurnCoastBurn`, 1 g, γ ≤ 707)

| Distance | Ship time | Earth time | Peak γ |
|---|---|---|---|
| 100 ly | 9.02 yr | 101.9 yr | 52.6 |
| 1000 ly | 13.45 yr | 1001.9 yr | 517.1 |
| 10000 ly | 26.26 yr | 10001.9 yr | 707.0 |

## Assumptions, departures & DESIGN values

### Scenario departures from registry baseline (`baseline-2026.11`)

- `universe_rule` (sim/data/presets.ail (D-144 development candidate); Ledger D-156): Development calibration candidate for the flagship Stapledon's Voyage setting: raises technological incidence so voyages within 3,000 ly encounter biospheres, ruins, and occasional living or late contacts.

### Active DESIGN and PROVISIONAL values

- radar_share=0.10 (DESIGN)
- stop_look_s=2592000 (DESIGN)
- ending_shares=0.75/0.15/0.10 (DESIGN)
- interim_far_field (PROVISIONAL)

## Provenance & Digest Binding

- `scenario_id`: `stapledon`
- `scenario_digest`: `63ebb08d49bafd445876502f8aed4b8f0104276cca8ac1993dbaffcd87a02ee5`
- `result_digest`: `b986ed2520b854031839d910fe9e44df07baf987da6de50431fb4b298d286747`
- `inputs_digest`: `8136265c58b07316a74ec7a739d9de43059c720bedc9226d4fb99cf209ad0767`
- `mode`: `reach326_full`
- `seeds`: `8`
