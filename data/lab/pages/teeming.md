# Universe Lab Scenario: `teeming` (v1)

> **Status:** **PROVISIONAL** (uses interim far field beyond measured 326 ly Gaia sphere) | **World source:** 326.2 ly Gaia Reach (`sim/reach.ail` + `reach_100pc.bin`) (`stars.json-81.5ly+reach-326ly+provisional-far-field`) | **Seeds:** 8

Teeming Galaxy (+3.75 dex above prior medians: life +0.25, minds +1.50, tech +1.50, lifetime +0.50). A bright upper-bound scenario where Sol hears multiple signals inside the 326 ly Gaia sphere and captains face rich trade-offs between living contacts, late contacts, and Earth-time cost.

## What a player hears from Sol

From Sol, the radio band is silent (0.00 signals per Ranger voyage). A captain leaves on biosignatures alone: 75.00 true living worlds and 13.75 sterile false positives cleared by the 10 m coronagraph.

Under the binding **Ranger** strategy (3000 ly play area, 100000 yr Earth clock), an average voyage achieves **0.00 living contacts** and **0.00 late contacts**, paying **41.9 ship years** aboard and **109 Earth years** at home.

## A typical voyage, leg by leg

Representative Ranger voyage (seed 0, nearest the median): 6 arrivals out to 41.7 ly, ended away from Sol after 41.0 ship years and 85.6 Earth years (0 living contacts, 0 late contacts, 0 Collapse / 0 Ecocide / 0 Transcended ruins).

- **Stop 1 — Gaia DR3 762815470562110464 (8.3 ly):** heard `bio` at SNR 177.3 (emitted state `complex`); arrived to find `complex`. Leg cost: 4.6 ship years, 10.1 Earth years.
- **Stop 2 — Gaia DR3 1872046609345556480 (15.3 ly):** heard `bio` at SNR 84.6 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.6 ship years, 17.1 Earth years.
- **Stop 3 — Gaia DR3 2261614264931057664 (11.2 ly):** heard `bio` at SNR 83.6 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.0 ship years, 13.0 Earth years.
- **Stop 4 — CNS5:4539 (7.9 ly):** heard `bio` at SNR 161.5 (emitted state `complex`); arrived to find `complex`. Leg cost: 4.5 ship years, 9.6 Earth years.
- **Stop 5 — Gaia DR3 2159844052779000064 (5.1 ly):** heard `bio` at SNR 214.6 (emitted state `complex`); arrived to find `complex`. Leg cost: 3.8 ship years, 6.7 Earth years.
- **Stop 6 — Gaia DR3 1637110042813188608 (15.2 ly):** heard `bio` at SNR 107.4 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.6 ship years, 17.1 Earth years.

## How often it goes badly

- **Empty voyages (0 arrivals):** 0.0% of Ranger seeds.
- **Returned to Sol within the Earth clock:** 0.0% of Ranger seeds.
- **Abiotic false positives recorded:** 13.75 per Ranger voyage (shown on the map beside 75.00 true biosignatures).
- **Late contacts (died in transit):** 0.00 per Ranger voyage (closed-form transit-loss share at 3000 ly: 0.9%).

## Strategy comparison (8 paired seeds)

| Strategy | Range | Arrivals (mean ± SE) | Bio True (FP) | Signals | Living Contacts (mean ± SE) | Late Contacts | Ruins (Col / Eco / Trn) | Ship yr | Earth yr | Max reach |
|---|---|---|---|---|---|---|---|---|---|---|
| Ranger | 3000 ly | 6.00 ± 0.00 | 75.00 (13.75 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.25 | 41.9 yr | 109 yr | 31.5 ly |
| Surveyor | 1000 ly | 6.00 ± 0.00 | 74.00 (12.12 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.38 | 44.1 yr | 79 yr | 30.6 ly |
| Beacon-hunter | 10000 ly | 6.00 ± 0.00 | 75.00 (13.75 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.25 | 38.9 yr | 106 yr | 31.5 ly |
| Homebody | 326 ly | 6.00 ± 0.00 | 74.00 (12.12 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.38 | 56.1 yr | 91 yr | 30.6 ly |

## Target verdicts (binding Ranger mean, 95% t-interval)

| Target | Band | Mean | 95% CI | Verdict |
|---|---|---|---|---|
| `ranger_living_contacts` | [0.50, 4.00] | 0.00 | [0.00, 0.00] | **missed** |
| `ranger_biospheres_visited` | [2.00, 10.00] | 4.75 | [3.88, 5.62] | **met** |
| `ranger_late_or_remnants` | [0.10, 5.00] | 0.00 | [0.00, 0.00] | **missed** |

## How lucky this universe is & closed-form reference

- **Luck over prior medians:** 3.20 dex (mean draw index: 0.0).
- **Disc stars within 3000 ly:** 104260698 stars (20852140 habitable-zone worlds).
- **Closed-form expected living technological worlds at t = 0:** 1318.81; **Collapse remnants at t = 0:** 3395.65.

### Relativistic leg-cost reference (`planBurnCoastBurn`, 1 g, γ ≤ 707)

| Distance | Ship time | Earth time | Peak γ |
|---|---|---|---|
| 100 ly | 9.02 yr | 101.9 yr | 52.6 |
| 1000 ly | 13.45 yr | 1001.9 yr | 517.1 |
| 10000 ly | 26.26 yr | 10001.9 yr | 707.0 |

## Assumptions, departures & DESIGN values

### Scenario departures from registry baseline (`baseline-2026.11`)

- `universe_rule` (sim/data/presets.ail (D-144 development candidate); Ledger D-156): Upper-bound development calibration candidate for the Teeming Galaxy setting: tests high-density multi-contact voyages and late-contact rates across all four captain strategies.

### Active DESIGN and PROVISIONAL values

- radar_share=0.10 (DESIGN)
- stop_look_s=2592000 (DESIGN)
- ending_shares=0.75/0.15/0.10 (DESIGN)
- interim_far_field (PROVISIONAL)

## Provenance & Digest Binding

- `scenario_id`: `teeming`
- `scenario_digest`: `81a96e7443580b16d8c2385efd668d4db198ad5a4755ba26dfbe446965b77f23`
- `result_digest`: `e94fe5cab7f3643eaf9aa0e71f2caa1aa4f76e5d4186684b8fa253afc3c79649`
- `inputs_digest`: `24e883668fa90294b111f6f690f9f87eb387e70d6e7c49e909fd29cd1ae3f284`
- `mode`: `reach326_full`
- `seeds`: `8`
