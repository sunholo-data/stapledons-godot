# Wave 7 Slice 3: Honest `1-in-N` Anthropic Selection & 3,000 ly / 100,000 Earth-yr Epic Voyage Report

> **Standing Rule `D-153 (3)`:** *"we try to be as physics based as possible, and if not we have a real game reason."*
> **Firewall `D-68`:** Every Captain decision policy reads strictly player-visible cues & relativistic `TripPlan`s (`PublicUniverseView` only). `drawIndexN`, `expectedOneInN`, `luckDex`, and `WorldParams` remain sealed until the W4 Archive/Spire endgame reveal (`revealUniverseAtArchive(u, true)`).

## 1. Executive Summary: Distance, Time, and Honest `1-in-N` Anthropic Luck

- **Galactic Volume (`sunholo/worlds@0.3.1/disc`):** `3,000 ly` thin-disc sphere encloses **20852140 habitable-zone worlds** (0.20 HZ worlds/star × ~1.043×10^8 stars; zero magic numbers).
- **SI Observation Reach (`sim/data/detect.ail` & `sunholo/observe@0.2.2`):** 100 m dish (eff 0.70, 25 K) reaches **1303.6 ly** on a 1-hr planetary radar dwell (OB-33/OB-51) and **6752.7 ly** on a 30-day stopover dwell; targeted 5e13 W (0.1 Hz) beacons reach **3665.3 ly** (1 hr); Wright et al. (2014) 10 um mid-IR waste-heat excess (`mir-10m-10um`, T_w=300 K) for a K1.5 1% swarm is **3.27** (evaluated via `detect.mirWasteHeatSnr` shot noise + 5% SED floor across the full 3,000 ly sphere).
- **Exact Analytical `1-in-N` (`sunholo/worlds@0.3.1/selection`):** Under `stapledon3000LySetting()` (`found ∈ [3, 800]`, `ended ≥ 10`, `late ≥ 0.25`, `endedYr = 10 Myr`, `gapYr = 3,000 yr`), exact 2D Gauss-Legendre quadrature gives **`p = 0.037413`** (numerical change `0.000000`) → **Expected `1-in-N = 1 in 26.73` universes** drawn honestly from Sandberg's priors!
- **Empirical Honest Rejection Sampling (12 seeds):** Observed draw indices `N` span **`1` to `84`** with sample mean **`N = 22.9`** (geometric around `1/p = 26.73`). Zero parameter distortion, zero silent band relaxation.
- **Epic Scale & Guardrails (112 campaigns across `select`, `pure`, `dial`):** **`0` physics violations**, **`0` soft-locks**. `ModeSelect` voyages span up to **`2990 ly`** from Sol and **`10925` Earth years** in **`172.4` mean ship proper years** (via 1g relativistic `planBurnCoastBurn` up to `gamma ~ 70.7`).
- **Contact Richness (`ModeSelect`, 48 voyages):** **105 living civilizations met alive**, **1 poignant light-cone late contacts** (heard alive at emission, arrived after silence), and **53 silent mid-IR megastructures/remnants**.
- **Hardcore Mode (`ModePure` Draw #1, 32 voyages):** Takes Draw #1 unconditionally with zero tilting. Even in sterile-of-tech Draw #1 universes, voyages fly mean **`1824 ly`** (max **`2907 ly`**) across **`5.8`** legs (**54** biospheres + **102** deep astrophysical surveys) with **`0` soft-locks**.

## 2. `D-153 (3)` Physics-vs-Design Ledger

| Parameter | Value | Category | Package Source / Gameplay Reason |
|---|---|---|---|
| Thin-disc stellar density & scale height | `rho0 = 0.079 pc^-3, H = 300 pc` | **PHYSICS** | sunholo/worlds@0.3.1/baseline (Smart 2021, Juric 2008) via disc.starsWithin(3000 ly) ~ 1.043e8 stars |
| Habitable-zone worlds within 3,000 ly | `~2.085e7 HZ worlds (0.20 per star)` | **PHYSICS** | sunholo/worlds@0.3.1/baseline (fgkShare*etaFGK + mShare*etaM; Bryson 2021, Dressing 2015) |
| Unmeasured Drake priors & acceptance probability p | `Sandberg 2018 rate/log-uniform priors, canon lifetime 100..1e8 yr` | **PHYSICS** | sunholo/worlds@0.3.1/selection (acceptanceProbability exact 2D Gauss-Legendre quadrature, error < 1e-6*p) |
| Radio link budget (planetary radar & beacon reach) | `100 m dish (eff 0.70, 25 K), 1 hr radar ~1,303 ly; 30 d radar ~6,750 ly` | **PHYSICS** | sunholo/observe@0.2.2/link (Sheikh et al. 2025 radiometer eq., OB-30..OB-33, OB-51) |
| Mid-IR waste-heat photometry (10 um, T_w = 300 K) | `mir-10m-10um excess(gamma=0.01) + shot noise + 5% SED floor` | **PHYSICS** | sim/data/detect.mirWasteHeatSnr via sunholo/observe@0.2.2/wasteheat & photon (Wright et al. 2014, OB-38..OB-40) |
| Causal light-cone emission time & relativistic flight gap | `t_emit = t_obs - d/c; gapYr = 3,000 yr across 3,000 ly sphere` | **PHYSICS** | sunholo/observe@0.2.2/lightcone.seenAt + sunholo/relativity@0.14.1/journey.planBurnCoastBurn at 1g |
| Relativistic burn-coast-burn flight profiles (1g) | `phi in {2.65 (gamma~7.1), 3.80 (gamma~22.4), 4.95 (gamma~70.7)}` | **PHYSICS** | sunholo/relativity@0.14.1/journey.planBurnCoastBurn (exact proper vs coordinate time, zero 1-beta cancellation) |
| Targeted interstellar beacon EIRP & channel | `5.0e13 W (0.1 Hz narrowband; ~3,665 ly 1-hr reach on 100 m dish)` | **DESIGN** | D-153 (3) & sim/data/detect.targetedBeaconLeak: provides sparse kilolightyear navigational anchors across the 3,000 ly sphere so players face multi-millennium light-cone gambles |
| Age-dependent signature duty/beam/prevalence shares | `ReachKnot shares over L in [100, 1e8] yr` | **DESIGN** | D-153 (3) & seti-factors s5.4 (no empirical source exists): differentiates young radar civs, mature beacons, and ancient silent megastructures |
| Remnant & megastructure persistence horizon | `endedYr = 1.0e7 yr (baseline remnantHi)` | **DESIGN** | D-144 OQ8 / D-153 (3): preserves archaeological ruins and silent mid-IR artifacts within W/2 - yHi for non-radio discovery |
| Anthropic acceptance bands (found, ended, late) | `found in [3, 800], ended >= 10, late >= 0.25` | **DESIGN** | D-153 (3): guarantees an honest 1-in-N draw from Sandberg priors that is rare-not-crowded while preserving poignant late-arrival encounters; Hardcore Draw #1 bypasses bands completely |
| Epic campaign Earth clock budget | `100,000 Earth years (D-154)` | **DESIGN** | D-153 (3) / D-154: allows multi-leg kilolightyear arcs across the 3,000 ly sphere while making Earth-century divergence an acute irreversible cost |

## 3. Honest `1-in-N` Anthropic Draw Distribution (12 Seeds, `ModeSelect`)

| Seed | Draw Index `N` | Civilisation Lifetime `L` | Luck vs Median | Luck vs Mean | `E[found]` (3,000 ly) | `E[ended]` | `E[late]` |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 7 | **4** | 61751 yr | 1.49 dex | -1.27 dex | 15.2 | 4139 | 0.74 |
| 13 | **2** | 1343710 yr | 2.55 dex | -0.21 dex | 230.6 | 2180 | 0.51 |
| 19 | **3** | 319800 yr | 2.63 dex | -0.12 dex | 252.6 | 11120 | 2.37 |
| 29 | **84** | 135875 yr | 1.82 dex | -0.94 dex | 36.1 | 4021 | 0.80 |
| 42 | **25** | 118179 yr | 1.96 dex | -0.79 dex | 50.2 | 6507 | 1.27 |
| 53 | **52** | 113289 yr | 1.53 dex | -1.22 dex | 18.4 | 2503 | 0.49 |
| 71 | **6** | 1546729 yr | 2.35 dex | -0.40 dex | 147.4 | 1208 | 0.29 |
| 88 | **73** | 2200442 yr | 2.53 dex | -0.22 dex | 226.7 | 1297 | 0.31 |
| 101 | **7** | 150419 yr | 2.07 dex | -0.68 dex | 64.9 | 6477 | 1.29 |
| 137 | **4** | 52962 yr | 2.13 dex | -0.62 dex | 65.4 | 21321 | 3.71 |
| 173 | **14** | 199532 yr | 1.76 dex | -1.00 dex | 32.4 | 2377 | 0.49 |
| 211 | **1** | 54653 yr | 1.30 dex | -1.45 dex | 9.7 | 3057 | 0.53 |

## 4. Mode Comparison (`select` vs `pure` Hardcore vs `dial` Stapledon)

| Mode | Runs | Mean Legs | Max Radius from Sol | Mean Path Flown | Earth Years | Ship Proper Years | Mean Peak `γ` | Living / Late / Silent-IR | Bio / Astro | PhysViol / SoftLock |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Honest 1-in-N Select (`ModeSelect`) | 48 | 3.4 | 2424 (max 2990) ly | 6956 ly | 6966 (max 10925) yr | 172.4 yr | 61.5 | 105 / 1 / 53 | 4 / 0 | 0 / 0 |
| Hardcore Draw #1 (`ModePure`) | 32 | 5.8 | 1824 (max 2907) ly | 6003 ly | 6017 (max 10865) yr | 173.0 yr | 60.0 | 13 / 0 / 15 | 54 / 102 | 0 / 0 |
| Stapledon Preset (`ModeDial`) | 32 | 3.4 | 2497 (max 2990) ly | 6902 ly | 6912 (max 10846) yr | 171.9 yr | 63.1 | 69 / 3 / 33 | 3 / 0 | 0 / 0 |

## 5. Captain Persona Illumination (`ModeSelect`, 12 Seeds Each)

| Persona | Runs | Mean Legs | Max Radius from Sol | Mean Path Flown | Earth Years | Ship Proper Years | Mean Peak `γ` | Living / Late / Silent-IR | Bio / Astro | PhysViol / SoftLock |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Deep-Listener Archivist | 12 | 3.4 | 2859 (max 2990) ly | 10144 ly | 10152 (max 10925) yr | 175.6 yr | 70.6 | 1 / 0 / 40 | 0 / 0 | 0 / 0 |
| Relativistic Vanguard | 12 | 4.2 | 2627 (max 2975) ly | 9802 ly | 9811 (max 10523) yr | 170.9 yr | 70.6 | 48 / 0 / 2 | 0 / 0 | 0 / 0 |
| Generation Steward | 12 | 3.3 | 1739 (max 2254) ly | 2830 ly | 2842 (max 4235) yr | 171.8 yr | 46.5 | 25 / 1 / 10 | 4 / 0 | 0 / 0 |
| Hardcore Surveyor | 12 | 2.7 | 2469 (max 2891) ly | 5049 ly | 5058 (max 6880) yr | 171.1 yr | 58.5 | 31 / 0 / 1 | 0 / 0 | 0 / 0 |

## 6. Hardcore Draw #1 Persona Viability (`ModePure`, 8 Seeds Each)

| Persona | Runs | Mean Legs | Max Radius from Sol | Mean Path Flown | Earth Years | Ship Proper Years | Mean Peak `γ` | Living / Late / Silent-IR | Bio / Astro | PhysViol / SoftLock |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Deep-Listener Archivist (Pure #1) | 8 | 4.9 | 2060 (max 2907) ly | 7900 ly | 7911 (max 10865) yr | 172.9 yr | 70.6 | 2 / 0 / 7 | 9 / 21 | 0 / 0 |
| Relativistic Vanguard (Pure #1) | 8 | 5.1 | 2054 (max 2859) ly | 9381 ly | 9392 (max 9887) yr | 172.7 yr | 70.6 | 6 / 0 / 3 | 9 / 23 | 0 / 0 |
| Generation Steward (Pure #1) | 8 | 10.2 | 1142 (max 2137) ly | 2141 ly | 2166 (max 3893) yr | 171.2 yr | 40.4 | 2 / 0 / 3 | 31 / 46 | 0 / 0 |
| Hardcore Surveyor (Pure #1) | 8 | 2.8 | 2040 (max 2859) ly | 4590 ly | 4599 (max 5860) yr | 175.1 yr | 58.5 | 3 / 0 / 2 | 5 / 12 | 0 / 0 |

## 7. Sample Multi-Millennium Think-Aloud Voyage Logs

Every leg decision below was produced strictly from player-visible sensor cues and `planBurnCoastBurn` options (`D-68`); `emitted`/`arrival` states are appended strictly offline by the post-hoc evaluator.

### Generation Steward — Mode `select`, Seed `137` (Draw N=4, max r=2134 ly, Earth=3445 yr, Ship=176.5 yr, Living=2, Late=1, Silent-IR=0)

- **Leg 1** (`deep-30d` -> `phi2.65-0.99c`, gamma=7.1): Generation Steward selects syn1:0,0,0:4ee6d8f8fc [biosphere-o2, SNR=50.4, d=28 ly, light-age=28 yr] via phi2.65-0.99c (ship +7.4 yr, Earth +30 yr) -> Arrived at t_Earth=30 yr (ship=7.5 yr, r_Sol=28 ly): emitted `Complex`, arrived `Complex` [**biosphere**].
- **Leg 2** (`quick-1hr` -> `phi3.80-0.999c`, gamma=22.4): Generation Steward selects syn1:25,-5,13:91b7e1bd54 [radar-dwell, SNR=6.4, d=1155 ly, light-age=1155 yr] via phi3.80-0.999c (ship +57.2 yr, Earth +1158 yr) -> Arrived at t_Earth=1188 yr (ship=64.7 yr, r_Sol=1178 ly): emitted `Technological`, arrived `Technological` [**living-contact**].
- **Leg 3** (`quick-1hr` -> `phi3.80-0.999c`, gamma=22.4): Generation Steward selects syn1:42,-8,-21:a903bc9a9c [targeted-beacon, SNR=29.3, d=1513 ly, light-age=1513 yr] via phi3.80-0.999c (ship +73.2 yr, Earth +1516 yr) -> Arrived at t_Earth=2704 yr (ship=137.9 yr, r_Sol=1911 ly): emitted `Technological`, arrived `Ecocide` [**late-contact**].
- **Leg 4** (`quick-1hr` -> `phi3.80-0.999c`, gamma=22.4): Generation Steward selects syn1:47,9,-22:1f8da9d2e4 [targeted-beacon, SNR=123.2, d=738 ly, light-age=738 yr] via phi3.80-0.999c (ship +38.6 yr, Earth +741 yr) -> Arrived at t_Earth=3445 yr (ship=176.5 yr, r_Sol=2134 ly): emitted `Technological`, arrived `Technological` [**living-contact**].

### Deep-Listener Archivist — Mode `select`, Seed `7` (Draw N=4, max r=2841 ly, Earth=9140 yr, Ship=179.5 yr, Living=0, Late=0, Silent-IR=3)

- **Leg 1** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects syn1:-67,21,13:4fd02f2b4c [mid-ir-excess, SNR=408.5, d=2841 ly, light-age=2841 yr] via phi4.95-0.9999c (ship +47.9 yr, Earth +2843 yr) -> Arrived at t_Earth=2843 yr (ship=48.0 yr, r_Sol=2841 ly): emitted `Transcended`, arrived `Transcended` [**silent-megastructure**].
- **Leg 2** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects syn1:64,22,-11:5b9d070d65 [mid-ir-excess, SNR=181.8, d=5344 ly, light-age=5344 yr] via phi4.95-0.9999c (ship +83.4 yr, Earth +5347 yr) -> Arrived at t_Earth=8190 yr (ship=131.5 yr, r_Sol=2789 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].
- **Leg 3** (`deep-30d` -> `phi3.80-0.999c`, gamma=22.4): Deep-Listener Archivist selects syn1:58,1,-4:bb6f5603c0 [mid-ir-excess, SNR=442.1, d=947 ly, light-age=947 yr] via phi3.80-0.999c (ship +47.9 yr, Earth +950 yr) -> Arrived at t_Earth=9140 yr (ship=179.5 yr, r_Sol=2356 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].

### Relativistic Vanguard — Mode `select`, Seed `7` (Draw N=4, max r=2975 ly, Earth=9888 yr, Ship=163.1 yr, Living=3, Late=0, Silent-IR=0)

- **Leg 1** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Relativistic Vanguard selects syn1:-61,-23,4:671d1833b3 [targeted-beacon, SNR=265.7, d=2604 ly, light-age=2604 yr] via phi4.95-0.9999c (ship +44.6 yr, Earth +2607 yr) -> Arrived at t_Earth=2607 yr (ship=44.7 yr, r_Sol=2604 ly): emitted `Technological`, arrived `Technological` [**living-contact**].
- **Leg 2** (`quick-1hr` -> `phi4.95-0.9999c`, gamma=70.6): Relativistic Vanguard selects syn1:28,-13,-14:b35f60ee58 [targeted-beacon, SNR=5.1, d=3644 ly, light-age=3644 yr] via phi4.95-0.9999c (ship +59.3 yr, Earth +3646 yr) -> Arrived at t_Earth=6253 yr (ship=104.0 yr, r_Sol=1336 ly): emitted `Technological`, arrived `Technological` [**living-contact**].
- **Leg 3** (`quick-1hr` -> `phi4.95-0.9999c`, gamma=70.6): Relativistic Vanguard selects syn1:8,73,7:d23788a412 [targeted-beacon, SNR=5.1, d=3633 ly, light-age=3633 yr] via phi4.95-0.9999c (ship +59.1 yr, Earth +3635 yr) -> Arrived at t_Earth=9888 yr (ship=163.1 yr, r_Sol=2975 ly): emitted `Technological`, arrived `Technological` [**living-contact**].

### Hardcore Surveyor — Mode `pure`, Seed `13` (Draw N=1, max r=1463 ly, Earth=4610 yr, Ship=178.2 yr, Living=0, Late=0, Silent-IR=0)

- **Leg 1** (`deep-30d` -> `phi3.80-0.999c`, gamma=22.4): Hardcore Surveyor selects syn1:-4,32,16:351bf4e819 [exoplanet-survey, SNR=33.6, d=1463 ly, light-age=1463 yr] via phi3.80-0.999c (ship +71.0 yr, Earth +1466 yr) -> Arrived at t_Earth=1466 yr (ship=71.1 yr, r_Sol=1463 ly): emitted `Sterile`, arrived `Sterile` [**astrophysical-survey**].
- **Leg 2** (`deep-30d` -> `phi3.80-0.999c`, gamma=22.4): Hardcore Surveyor selects syn1:-25,-1,6:caccbcbcee [exoplanet-survey, SNR=33.1, d=1611 ly, light-age=1611 yr] via phi3.80-0.999c (ship +77.6 yr, Earth +1614 yr) -> Arrived at t_Earth=3081 yr (ship=148.8 yr, r_Sol=1005 ly): emitted `Sterile`, arrived `Sterile` [**astrophysical-survey**].
- **Leg 3** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Hardcore Surveyor selects syn1:10,13,0:70d5b41cbe [exoplanet-survey, SNR=53.0, d=1527 ly, light-age=1527 yr] via phi4.95-0.9999c (ship +29.3 yr, Earth +1529 yr) -> Arrived at t_Earth=4609 yr (ship=178.2 yr, r_Sol=684 ly): emitted `Sterile`, arrived `Sterile` [**astrophysical-survey**].
