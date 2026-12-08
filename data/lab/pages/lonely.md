# Universe Lab Scenario: `lonely` (v1)

> **Status:** **PROVISIONAL** (uses interim far field beyond measured 326 ly Gaia sphere) | **World source:** 326.2 ly Gaia Reach (`sim/reach.ail` + `reach_100pc.bin`) (`stars.json-81.5ly+reach-326ly+provisional-far-field`) | **Seeds:** 8

Lonely, the fixed median universe. Every unmeasured value sits at the middle of its published range instead of being drawn, so this universe is the same in every run. It is the reference for tests and for teaching.

## What a player hears from Sol

From Sol, the radio band is silent (0.00 signals per Ranger voyage). A captain leaves on biosignatures alone: 32.12 true living worlds and 14.38 sterile false positives cleared by the 10 m coronagraph.

Under the binding **Ranger** strategy (3000 ly play area, 100000 yr Earth clock), an average voyage achieves **0.00 living contacts** and **0.00 late contacts**, paying **43.1 ship years** aboard and **116 Earth years** at home.

## A typical voyage, leg by leg

Representative Ranger voyage (seed 0, nearest the median): 6 arrivals out to 34.1 ly, ended away from Sol after 39.5 ship years and 82.0 Earth years (0 living contacts, 0 late contacts, 0 Collapse / 0 Ecocide / 0 Transcended ruins).

- **Stop 1 — Gaia DR3 762815470562110464 (8.3 ly):** heard `bio` at SNR 177.3 (emitted state `complex`); arrived to find `complex`. Leg cost: 4.6 ship years, 10.1 Earth years.
- **Stop 2 — Gaia DR3 1237090738916392832 (18.2 ly):** heard `bio` at SNR 64.9 (emitted state `complex`); arrived to find `complex`. Leg cost: 5.9 ship years, 20.1 Earth years.
- **Stop 3 — Gaia DR3 4358031335898505472 (18.5 ly):** heard `bio` at SNR 169.5 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 5.9 ship years, 20.3 Earth years.
- **Stop 4 — Gaia DR3 4365609170043180416 (4.9 ly):** heard `bio` at SNR 280.3 (emitted state `microbial`); arrived to find `microbial`. Leg cost: 3.7 ship years, 6.5 Earth years.
- **Stop 5 — Gaia DR3 4358031335898505472 (4.9 ly):** heard `bio` at SNR 282.7 (emitted state `complex`); arrived to find `complex`. Leg cost: 3.7 ship years, 6.5 Earth years.
- **Stop 6 — Gaia DR3 4364480521350598144 (4.8 ly):** heard `bio` at SNR 180.3 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 3.7 ship years, 6.5 Earth years.

## How often it goes badly

- **Empty voyages (0 arrivals):** 0.0% of Ranger seeds.
- **Returned to Sol within the Earth clock:** 0.0% of Ranger seeds.
- **Abiotic false positives recorded:** 14.38 per Ranger voyage (shown on the map beside 32.12 true biosignatures).
- **Late contacts (died in transit):** 0.00 per Ranger voyage (closed-form transit-loss share at 3000 ly: 3.0%).

## Strategy comparison (8 paired seeds)

| Strategy | Range | Arrivals (mean ± SE) | Bio True (FP) | Signals | Living Contacts (mean ± SE) | Late Contacts | Ruins (Col / Eco / Trn) | Ship yr | Earth yr | Max reach |
|---|---|---|---|---|---|---|---|---|---|---|
| Ranger | 3000 ly | 6.00 ± 0.00 | 32.12 (14.38 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 43.1 yr | 116 yr | 36.4 ly |
| Surveyor | 1000 ly | 6.00 ± 0.00 | 29.25 (12.88 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 45.6 yr | 86 yr | 34.6 ly |
| Beacon-hunter | 10000 ly | 6.00 ± 0.00 | 32.12 (14.38 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 40.1 yr | 113 yr | 36.4 ly |
| Homebody | 326 ly | 6.00 ± 0.00 | 29.25 (12.88 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 57.6 yr | 98 yr | 34.6 ly |

## Target verdicts (binding Ranger mean, 95% t-interval)

| Target | Band | Mean | 95% CI | Verdict |
|---|---|---|---|---|
| `ranger_living_contacts` | [0.50, 4.00] | 0.00 | [0.00, 0.00] | **missed** |
| `ranger_biospheres_visited` | [2.00, 10.00] | 3.50 | [2.61, 4.39] | **met** |
| `ranger_late_or_remnants` | [0.10, 5.00] | 0.00 | [0.00, 0.00] | **missed** |

## How lucky this universe is & closed-form reference

- **Luck over prior medians:** 0.00 dex (mean draw index: 0.0).
- **Disc stars within 3000 ly:** 104260698 stars (20852140 habitable-zone worlds).
- **Closed-form expected living technological worlds at t = 0:** 0.83; **Collapse remnants at t = 0:** 6.79.

### Relativistic leg-cost reference (`planBurnCoastBurn`, 1 g, γ ≤ 707)

| Distance | Ship time | Earth time | Peak γ |
|---|---|---|---|
| 100 ly | 9.02 yr | 101.9 yr | 52.6 |
| 1000 ly | 13.45 yr | 1001.9 yr | 517.1 |
| 10000 ly | 26.26 yr | 10001.9 yr | 707.0 |

## Assumptions, departures & DESIGN values

### Scenario departures from registry baseline (`baseline-2026.11`)

- `universe_rule` (Ledger D-156, OQ10 (Lonely stays the fixed median universe); sim/data/presets.ail, the lonely preset): The values are fixed at the prior medians (a dial of zero) instead of drawn from the priors: a fixed reference universe is worth keeping for tests and for teaching.

### Active DESIGN and PROVISIONAL values

- radar_share=0.10 (DESIGN)
- stop_look_s=2592000 (DESIGN)
- ending_shares=0.75/0.15/0.10 (DESIGN)
- interim_far_field (PROVISIONAL)

## Provenance & Digest Binding

- `scenario_id`: `lonely`
- `scenario_digest`: `e35f70919f545472524f079313812f2fb1e157d3f9b6ca05f5a6c76604814dc7`
- `result_digest`: `cd4594356746a4daccb3d3394a40bbeb704cec28e81afee71bcde6873dbabf58`
- `inputs_digest`: `4826bcc503f1acb1f5cfa33cba1331a5642a9ec23973e7a3d5fdb72e52f9b6fd`
- `mode`: `reach326_full`
- `seeds`: `8`
