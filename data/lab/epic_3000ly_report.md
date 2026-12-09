# Wave 7 Slice 3: Honest `1-in-N` Anthropic Selection & 3,000 ly / 100,000 Earth-yr Epic Voyage Report

> **Standing Rule `D-153 (3)`:** *"we try to be as physics based as possible, and if not we have a real game reason."*
> **Firewall `D-68`:** Every Captain decision policy reads strictly player-visible cues & relativistic `TripPlan`s (`PublicUniverseView` only). `drawIndexN`, `expectedOneInN`, `luckDex`, and `WorldParams` remain sealed until the W4 Archive/Spire endgame reveal (`revealUniverseAtArchive(u, true)`).

## 1. Executive Summary: Distance, Time, and Honest `1-in-N` Anthropic Luck

- **Galactic Volume (`sunholo/worlds@0.3.1/disc`):** `3,000 ly` thin-disc sphere encloses **20852140 habitable-zone worlds** (0.20 HZ worlds/star × ~1.043×10^8 stars; zero magic numbers).
- **SI Observation Reach (`sunholo/observe@0.2.2`):** 100 m dish (eff 0.70, 25 K) reaches **1303.6 ly** on a 1-hr planetary radar dwell (OB-33/OB-51) and **6752.7 ly** on a 30-day stopover dwell; targeted 1e15 W beacons reach **9217.8 ly**; Wright et al. (2014) 12 um mid-IR waste-heat excess for a 1% swarm is **6.00** (distance-independent photometry across the full 3,000 ly sphere).
- **Exact Analytical `1-in-N` (`sunholo/worlds@0.3.1/selection`):** Under `stapledon3000LySetting()` (`found ∈ [3, 800]`, `ended ≥ 10`, `late ≥ 0.25`, `endedYr = 10 Myr`, `gapYr = 3,000 yr`), exact 2D Gauss-Legendre quadrature gives **`p = 0.037413`** (numerical change `0.000000`) → **Expected `1-in-N = 1 in 26.73` universes** drawn honestly from Sandberg's priors!
- **Empirical Honest Rejection Sampling (12 seeds):** Observed draw indices `N` span **`1` to `84`** with sample mean **`N = 22.9`** (geometric around `1/p = 26.73`). Zero parameter distortion, zero silent band relaxation.
- **Epic Scale & Guardrails (112 campaigns across `select`, `pure`, `dial`):** **`0` physics violations**, **`0` soft-locks**. `ModeSelect` voyages span up to **`2990 ly`** from Sol and **`10763` Earth years** in **`171.7` mean ship proper years** (via 1g relativistic `planBurnCoastBurn` up to `gamma ~ 70.7`).
- **Contact Richness (`ModeSelect`, 48 voyages):** **103 living civilizations met alive**, **3 poignant light-cone late contacts** (heard alive at emission, arrived after silence), and **55 silent mid-IR megastructures/remnants**.
- **Hardcore Mode (`ModePure` Draw #1, 32 voyages):** Takes Draw #1 unconditionally with zero tilting. Even in sterile-of-tech Draw #1 universes, voyages fly mean **`1771 ly`** (max **`2907 ly`**) across **`5.0`** legs (**35** biospheres + **97** deep astrophysical surveys) with **`0` soft-locks**.

## 2. `D-153 (3)` Physics-vs-Design Ledger

| Parameter | Value | Category | Package Source / Gameplay Reason |
|---|---|---|---|
| Thin-disc stellar density & scale height | `rho0 = 0.079 pc^-3, H = 300 pc` | **PHYSICS** | sunholo/worlds@0.3.1/baseline (Smart 2021, Juric 2008) via disc.starsWithin(3000 ly) ~ 1.043e8 stars |
| Habitable-zone worlds within 3,000 ly | `~2.085e7 HZ worlds (0.20 per star)` | **PHYSICS** | sunholo/worlds@0.3.1/baseline (fgkShare*etaFGK + mShare*etaM; Bryson 2021, Dressing 2015) |
| Unmeasured Drake priors & acceptance probability p | `Sandberg 2018 rate/log-uniform priors, canon lifetime 100..1e8 yr` | **PHYSICS** | sunholo/worlds@0.3.1/selection (acceptanceProbability exact 2D Gauss-Legendre quadrature, error < 1e-6*p) |
| Radio link budget (planetary radar & beacon reach) | `100 m dish (eff 0.70, 25 K), 1 hr radar ~1,303 ly; 30 d radar ~6,750 ly` | **PHYSICS** | sunholo/observe@0.2.2/link (Sheikh et al. 2025 radiometer eq., OB-30..OB-33, OB-51) |
| Mid-IR waste-heat excess (12 um, T_w = 300 K) | `excess(gamma=0.01) computed by exact Planck ratio` | **PHYSICS** | sunholo/observe@0.2.2/wasteheat (Wright et al. 2014 G-hat search, OB-38..OB-40) |
| Causal light-cone emission time & relativistic flight gap | `t_emit = t_obs - d/c; gapYr = 3,000 yr across 3,000 ly sphere` | **PHYSICS** | sunholo/observe@0.2.2/lightcone.seenAt + sunholo/relativity@0.14.1/journey.planBurnCoastBurn at 1g |
| Relativistic burn-coast-burn flight profiles (1g) | `phi in {2.65 (gamma~7.1), 3.80 (gamma~22.4), 4.95 (gamma~70.7)}` | **PHYSICS** | sunholo/relativity@0.14.1/journey.planBurnCoastBurn (exact proper vs coordinate time, zero 1-beta cancellation) |
| Targeted interstellar beacon EIRP | `1.0e15 W (1 Hz channel)` | **DESIGN** | D-153 (3): provides sparse kilolightyear navigational anchors across the 3,000 ly sphere so players face multi-millennium light-cone gambles |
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
| Honest 1-in-N Select (`ModeSelect`) | 48 | 3.9 | 2456 (max 2990) ly | 6909 ly | 6919 (max 10763) yr | 171.7 yr | 66.6 | 103 / 3 / 55 | 24 / 0 | 0 / 0 |
| Hardcore Draw #1 (`ModePure`) | 32 | 5.0 | 1771 (max 2907) ly | 4809 ly | 4821 (max 10865) yr | 151.4 yr | 57.0 | 15 / 0 / 12 | 35 / 97 | 0 / 0 |
| Stapledon Preset (`ModeDial`) | 32 | 3.7 | 2528 (max 2990) ly | 6915 ly | 6925 (max 10763) yr | 171.5 yr | 66.1 | 72 / 1 / 34 | 10 / 0 | 0 / 0 |

## 5. Captain Persona Illumination (`ModeSelect`, 12 Seeds Each)

| Persona | Runs | Mean Legs | Max Radius from Sol | Mean Path Flown | Earth Years | Ship Proper Years | Mean Peak `γ` | Living / Late / Silent-IR | Bio / Astro | PhysViol / SoftLock |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Deep-Listener Archivist | 12 | 4.3 | 2859 (max 2990) ly | 9062 ly | 9071 (max 10443) yr | 170.4 yr | 70.6 | 5 / 1 / 46 | 0 / 0 | 0 / 0 |
| Relativistic Vanguard | 12 | 3.8 | 2679 (max 2975) ly | 10164 ly | 10172 (max 10763) yr | 172.9 yr | 70.6 | 42 / 1 / 1 | 1 / 0 | 0 / 0 |
| Generation Steward | 12 | 4.9 | 1816 (max 2254) ly | 2863 ly | 2879 (max 4307) yr | 172.7 yr | 62.6 | 28 / 1 / 7 | 23 / 0 | 0 / 0 |
| Hardcore Surveyor | 12 | 2.4 | 2470 (max 2949) ly | 5546 ly | 5554 (max 7168) yr | 170.7 yr | 62.6 | 28 / 0 / 1 | 0 / 0 | 0 / 0 |

## 6. Hardcore Draw #1 Persona Viability (`ModePure`, 8 Seeds Each)

| Persona | Runs | Mean Legs | Max Radius from Sol | Mean Path Flown | Earth Years | Ship Proper Years | Mean Peak `γ` | Living / Late / Silent-IR | Bio / Astro | PhysViol / SoftLock |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Deep-Listener Archivist (Pure #1) | 8 | 3.6 | 2060 (max 2907) ly | 5999 ly | 6008 (max 10865) yr | 139.0 yr | 70.6 | 3 / 0 / 7 | 0 / 19 | 0 / 0 |
| Relativistic Vanguard (Pure #1) | 8 | 4.1 | 2054 (max 2859) ly | 7557 ly | 7566 (max 10459) yr | 139.1 yr | 70.6 | 5 / 0 / 2 | 2 / 24 | 0 / 0 |
| Generation Steward (Pure #1) | 8 | 9.8 | 1039 (max 2155) ly | 2299 ly | 2323 (max 4648) yr | 170.9 yr | 46.5 | 4 / 0 / 1 | 32 / 41 | 0 / 0 |
| Hardcore Surveyor (Pure #1) | 8 | 2.4 | 1930 (max 2841) ly | 3379 ly | 3387 (max 4204) yr | 156.7 yr | 40.4 | 3 / 0 / 2 | 1 / 13 | 0 / 0 |

## 7. Sample Multi-Millennium Think-Aloud Voyage Logs

Every leg decision below was produced strictly from player-visible sensor cues and `planBurnCoastBurn` options (`D-68`); `emitted`/`arrival` states are appended strictly offline by the post-hoc evaluator.

### Deep-Listener Archivist — Mode `select`, Seed `29` (Draw N=84, max r=2990 ly, Earth=9599 yr, Ship=167.0 yr, Living=0, Late=1, Silent-IR=3)

- **Leg 1** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-19 [mid-ir-excess, SNR=60.0, d=2990 ly, light-age=2990 yr] via phi4.95-0.9999c (ship +50.0 yr, Earth +2992 yr) -> Arrived at t_Earth=2992 yr (ship=50.1 yr, r_Sol=2990 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].
- **Leg 2** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects REM-5 [mid-ir-excess, SNR=60.0, d=1147 ly, light-age=1147 yr] via phi4.95-0.9999c (ship +23.9 yr, Earth +1149 yr) -> Arrived at t_Earth=4142 yr (ship=74.1 yr, r_Sol=2137 ly): emitted `Transcended`, arrived `Transcended` [**silent-megastructure**].
- **Leg 3** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-6 [targeted-beacon, SNR=539.4, d=4597 ly, light-age=4597 yr] via phi4.95-0.9999c (ship +72.8 yr, Earth +4600 yr) -> Arrived at t_Earth=8741 yr (ship=147.0 yr, r_Sol=2800 ly): emitted `Technological`, arrived `Remnant` [**late-contact**].
- **Leg 4** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-21 [mid-ir-excess, SNR=60.0, d=855 ly, light-age=855 yr] via phi4.95-0.9999c (ship +19.8 yr, Earth +857 yr) -> Arrived at t_Earth=9598 yr (ship=166.9 yr, r_Sol=2617 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].

### Deep-Listener Archivist — Mode `select`, Seed `7` (Draw N=4, max r=2841 ly, Earth=9686 yr, Ship=176.0 yr, Living=1, Late=0, Silent-IR=4)

- **Leg 1** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects REM-14 [mid-ir-excess, SNR=60.0, d=2841 ly, light-age=2841 yr] via phi4.95-0.9999c (ship +47.9 yr, Earth +2843 yr) -> Arrived at t_Earth=2843 yr (ship=48.0 yr, r_Sol=2841 ly): emitted `Transcended`, arrived `Transcended` [**silent-megastructure**].
- **Leg 2** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-10 [mid-ir-excess, SNR=60.0, d=1621 ly, light-age=1621 yr] via phi4.95-0.9999c (ship +30.7 yr, Earth +1623 yr) -> Arrived at t_Earth=4467 yr (ship=78.7 yr, r_Sol=2280 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].
- **Leg 3** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-15 [mid-ir-excess, SNR=60.0, d=1902 ly, light-age=1902 yr] via phi4.95-0.9999c (ship +34.6 yr, Earth +1904 yr) -> Arrived at t_Earth=6371 yr (ship=113.5 yr, r_Sol=1907 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].
- **Leg 4** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-3 [mid-ir-excess, SNR=60.0, d=2779 ly, light-age=2779 yr] via phi4.95-0.9999c (ship +47.0 yr, Earth +2781 yr) -> Arrived at t_Earth=9152 yr (ship=160.6 yr, r_Sol=1543 ly): emitted `Technological`, arrived `Technological` [**silent-megastructure**].
- **Leg 5** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Deep-Listener Archivist selects SIG-22 [radar-dwell, SNR=146643.8, d=532 ly, light-age=532 yr] via phi4.95-0.9999c (ship +15.2 yr, Earth +534 yr) -> Arrived at t_Earth=9686 yr (ship=175.9 yr, r_Sol=1617 ly): emitted `Technological`, arrived `Technological` [**living-contact**].

### Relativistic Vanguard — Mode `select`, Seed `7` (Draw N=4, max r=2975 ly, Earth=9888 yr, Ship=163.1 yr, Living=3, Late=0, Silent-IR=0)

- **Leg 1** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Relativistic Vanguard selects SIG-24 [targeted-beacon, SNR=1680.7, d=2604 ly, light-age=2604 yr] via phi4.95-0.9999c (ship +44.6 yr, Earth +2607 yr) -> Arrived at t_Earth=2607 yr (ship=44.7 yr, r_Sol=2604 ly): emitted `Technological`, arrived `Technological` [**living-contact**].
- **Leg 2** (`quick-1hr` -> `phi4.95-0.9999c`, gamma=70.6): Relativistic Vanguard selects SIG-23 [targeted-beacon, SNR=32.0, d=3644 ly, light-age=3644 yr] via phi4.95-0.9999c (ship +59.3 yr, Earth +3646 yr) -> Arrived at t_Earth=6253 yr (ship=104.0 yr, r_Sol=1336 ly): emitted `Technological`, arrived `Technological` [**living-contact**].
- **Leg 3** (`quick-1hr` -> `phi4.95-0.9999c`, gamma=70.6): Relativistic Vanguard selects SIG-5 [targeted-beacon, SNR=32.2, d=3633 ly, light-age=3633 yr] via phi4.95-0.9999c (ship +59.1 yr, Earth +3635 yr) -> Arrived at t_Earth=9888 yr (ship=163.1 yr, r_Sol=2975 ly): emitted `Technological`, arrived `Technological` [**living-contact**].

### Hardcore Surveyor — Mode `pure`, Seed `13` (Draw N=1, max r=1463 ly, Earth=3497 yr, Ship=162.5 yr, Living=0, Late=0, Silent-IR=0)

- **Leg 1** (`deep-30d` -> `phi3.80-0.999c`, gamma=22.4): Hardcore Surveyor selects SUR-108 [exoplanet-survey, SNR=8.5, d=1463 ly, light-age=1463 yr] via phi3.80-0.999c (ship +71.0 yr, Earth +1466 yr) -> Arrived at t_Earth=1466 yr (ship=71.1 yr, r_Sol=1463 ly): emitted `Sterile`, arrived `Sterile` [**astrophysical-survey**].
- **Leg 2** (`deep-30d` -> `phi3.80-0.999c`, gamma=22.4): Hardcore Surveyor selects SUR-102 [exoplanet-survey, SNR=8.5, d=1611 ly, light-age=1611 yr] via phi3.80-0.999c (ship +77.6 yr, Earth +1614 yr) -> Arrived at t_Earth=3081 yr (ship=148.8 yr, r_Sol=1005 ly): emitted `Sterile`, arrived `Sterile` [**astrophysical-survey**].
- **Leg 3** (`deep-30d` -> `phi4.95-0.9999c`, gamma=70.6): Hardcore Surveyor selects SUR-110 [exoplanet-survey, SNR=8.5, d=415 ly, light-age=415 yr] via phi4.95-0.9999c (ship +13.6 yr, Earth +417 yr) -> Arrived at t_Earth=3497 yr (ship=162.4 yr, r_Sol=1009 ly): emitted `Sterile`, arrived `Sterile` [**astrophysical-survey**].
