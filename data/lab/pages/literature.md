# Universe Lab Scenario: `literature` (v1)

> **Status:** **PROVISIONAL** (uses interim far field beyond measured 326 ly Gaia sphere) | **World source:** 326.2 ly Gaia Reach (`sim/reach.ail` + `reach_100pc.bin`) (`stars.json-81.5ly+reach-326ly+provisional-far-field`) | **Seeds:** 8

The literature-grounded baseline with no departures of its own. Each seed draws an unselected universe from the pinned prior ranges on a 100,000-year Earth clock and a 3,000 light-year play area, listening only for Earth-like radar and TV leakage. Most draws leave the local galaxy silent.

## What a player hears from Sol

From Sol, the radio band is silent (0.00 signals per Ranger voyage). A captain leaves on biosignatures alone: 16.88 true living worlds and 19.62 sterile false positives cleared by the 10 m coronagraph.

Under the binding **Ranger** strategy (3000 ly play area, 100000 yr Earth clock), an average voyage achieves **0.00 living contacts** and **0.00 late contacts**, paying **46.1 ship years** aboard and **151 Earth years** at home.

## A typical voyage, leg by leg

Representative Ranger voyage (seed 0, nearest the median): 6 arrivals out to 63.3 ly, ended away from Sol after 44.4 ship years and 134.9 Earth years (0 living contacts, 0 late contacts, 0 Collapse / 0 Ecocide / 0 Transcended ruins).

- **Stop 1 — Gaia DR3 1237090738916392832 (22.0 ly):** heard `bio` at SNR 46.8 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 6.2 ship years, 23.9 Earth years.
- **Stop 2 — Gaia DR3 4358031335898505472 (18.5 ly):** heard `bio` at SNR 169.5 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 5.9 ship years, 20.3 Earth years.
- **Stop 3 — Gaia DR3 4365609170043180416 (4.9 ly):** heard `bio` at SNR 280.3 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 3.7 ship years, 6.5 Earth years.
- **Stop 4 — Gaia DR3 4364480521350598144 (5.9 ly):** heard `bio` at SNR 180.3 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 4.0 ship years, 7.6 Earth years.
- **Stop 5 — Gaia DR3 6171375049483037696 (51.3 ly):** heard `bio` at SNR 104.5 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 7.8 ship years, 53.2 Earth years.
- **Stop 6 — Gaia DR3 6176833914259261568 (9.6 ly):** heard `bio` at SNR 154.3 (emitted state `sterile`); arrived to find `sterile`. Leg cost: 4.8 ship years, 11.4 Earth years.

## How often it goes badly

- **Empty voyages (0 arrivals):** 0.0% of Ranger seeds.
- **Returned to Sol within the Earth clock:** 0.0% of Ranger seeds.
- **Abiotic false positives recorded:** 19.62 per Ranger voyage (shown on the map beside 16.88 true biosignatures).
- **Late contacts (died in transit):** 0.00 per Ranger voyage (closed-form transit-loss share at 3000 ly: 100.0%).

## Strategy comparison (8 paired seeds)

| Strategy | Range | Arrivals (mean ± SE) | Bio True (FP) | Signals | Living Contacts (mean ± SE) | Late Contacts | Ruins (Col / Eco / Trn) | Ship yr | Earth yr | Max reach |
|---|---|---|---|---|---|---|---|---|---|---|
| Ranger | 3000 ly | 6.00 ± 0.00 | 16.88 (19.62 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 46.1 yr | 151 yr | 49.3 ly |
| Surveyor | 1000 ly | 6.00 ± 0.00 | 17.62 (15.25 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 49.5 yr | 116 yr | 43.4 ly |
| Beacon-hunter | 10000 ly | 6.00 ± 0.00 | 16.88 (19.62 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 43.1 yr | 148 yr | 49.3 ly |
| Homebody | 326 ly | 6.00 ± 0.00 | 17.62 (15.25 FP) | 0.00 | 0.00 ± 0.00 | 0.00 | 0.00 / 0.00 / 0.00 | 61.5 yr | 128 yr | 43.4 ly |

## Target verdicts (binding Ranger mean, 95% t-interval)

| Target | Band | Mean | 95% CI | Verdict |
|---|---|---|---|---|
| `ranger_living_contacts` | [0.50, 4.00] | 0.00 | [0.00, 0.00] | **missed** |
| `ranger_biospheres_visited` | [2.00, 10.00] | 2.00 | [0.05, 3.95] | **unsettled** |
| `ranger_late_or_remnants` | [0.10, 5.00] | 0.00 | [0.00, 0.00] | **missed** |

## How lucky this universe is & closed-form reference

- **Luck over prior medians:** -20.45 dex (mean draw index: 1.0).
- **Disc stars within 3000 ly:** 104260698 stars (20852140 habitable-zone worlds).
- **Closed-form expected living technological worlds at t = 0:** 0.00; **Collapse remnants at t = 0:** 0.00.

### Relativistic leg-cost reference (`planBurnCoastBurn`, 1 g, γ ≤ 707)

| Distance | Ship time | Earth time | Peak γ |
|---|---|---|---|
| 100 ly | 9.02 yr | 101.9 yr | 52.6 |
| 1000 ly | 13.45 yr | 1001.9 yr | 517.1 |
| 10000 ly | 26.26 yr | 10001.9 yr | 707.0 |

## Assumptions, departures & DESIGN values

### Scenario departures from registry baseline (`baseline-2026.11`)

- None (0 departures of its own beyond the 14 pinned registry baseline departures).

### Active DESIGN and PROVISIONAL values

- radar_share=0.10 (DESIGN)
- stop_look_s=2592000 (DESIGN)
- ending_shares=0.75/0.15/0.10 (DESIGN)
- interim_far_field (PROVISIONAL)

## Provenance & Digest Binding

- `scenario_id`: `literature`
- `scenario_digest`: `b910fd423df75b1068fd79bbb11fd29445116fe93c14ec6b5fa635f3a46ad1e7`
- `result_digest`: `17b7b8aa36fb7645fefdf603adcfec908894a094e435ebbf7af17ac4532f8623`
- `inputs_digest`: `a4713356c0c7f1a0d355ed14a3994395a7d46e73c86405b8556719294afa1669`
- `mode`: `reach326_full`
- `seeds`: `8`
