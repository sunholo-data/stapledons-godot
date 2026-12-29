# R3-GAIA-DR4: move the star data to Gaia DR4, and keep it current

**Status:** Planned, 2026-12-15. A plan for Mark to rule on; **nothing here is switched yet**. The tiers,
the sky textures, the REACH registry and the bucket are unchanged. Drafted from Mark's request of
2026-12-15 ("can we now import the new real data? … we can also keep up to date with advances in real
life as they find more") and his standing rule of 2026-11-12 (Archive entries are versioned against
the registry and kept current with research; `reasons-to-travel.md` line 163).
**Release:** R3. **Priority:** P1: no feature is blocked, but every day on DR3 the game's sky is
older than the real one, and one DR4 claim already in the game is wrong (Problem 5).
**Branch:** `data/gaia-dr4` (this doc, `data/blackholes/`, `tools/gaia_dr4_fetch.sh`,
`tools/gaia_dr4_counts.tsv`, `tools/check_dormant_bh.py`, `data/gaia_dr4/`).

**Implements** (design repo, `sunholo-data/stapledons-design`):
- `features/next/galaxy-beyond-measurement.md` lines 96–104: "Each row carries `provenance` and
  `data_version`"; "Gaia DR4 … enters as a **new data version**"; "A playthrough pins its data version at
  world generation."
- `physics/life-and-worlds.md` and `physics/observation.md`: their `baseline-YYYY.MM` version lines.
- Ledger: D-18 (large assets by sha in the public bucket), D-41 (new data versions apply to new runs only,
  as `reach.md` line 238 restates), D-51 (one position per star), D-68 (never show what the ship cannot
  know), D-192 (the rogue black hole), D-193 (star ages), D-196 (the deep survey).

**Builds on, in this repo:** `design_docs/implemented/r1/starmap-single-truth.md` (line 62 already promises
"A DR4 refresh is a re-run of the truth step plus the audit diff, with no code change"), its audit
`starmap-truth-audit.md` lines 72–79 (the re-run recipe), `design_docs/planned/r3/reach.md`,
`worlds.md`, `loop-lab.md` (on `play/loop-lab`).

**Estimated LOC:** about 2,400 over five sub-milestones (G1 300, G2 600, G3 700, G4 500, G5 300), plus
fetched data.

## Game vision alignment

Scored by the drafting agent against `vision/core-pillars.md` in the shape the `game-vision-designer`
skill uses; **to be re-scored with the skill before approval**.

| Pillar | Score | Rationale |
|---|---|---|
| Choices Are Final | +1 | A voyage pins its data version at world generation (D-41), so a refresh never changes a running voyage; new voyages get the new sky. |
| The Game Doesn't Judge | 0 | No new valuation of stars or worlds. |
| Time Has Emotional Weight | +1 | The Archive dates what is known ("data as of Gaia DR4, December 2026"); a voyage that started on DR3 keeps a sky that real astronomy has since revised. |
| The Ship Is Home | 0 | No change aboard. |
| Grounded Strangeness | +2 | Real orbits for real nearby planets, real dormant black holes at their measured places, real star ages: less synthesis, more measurement, and the edge of what is measured moves out. Removes invented "DR4" values already in the game. |
| We Are Not Built For This | +1 | Thousands of real Jupiters with known orbits around nearby stars, and still the habitable worlds stay unseen until the ship goes to look. |
| **Net** | **+5** | **Go.** No pillar is negative. |

## Problem

1. **The game's star data is DR3-era.** Every measured star comes from Gaia EDR3/DR3 through GCNS
   (J/A+A/649/A6, 331,312 rows), CNS5 (J/A+A/670/A19, built on EDR3) and Hipparcos (I/311, I/239). Gaia
   DR4 was released on 2026-12-02 from 66 months of data (DR3: 34).
2. **Known planets do not reach the loop.** The ship learns worlds only by imaging them within 59 ly
   (`sim/reach.ail:39`, OB-24); the loop's source gets `known = []` (`play/loop-lab`, `sim/loop/truth.ail:155`
   and every `rowOf(..., [])` in `sim/loop/stars.ail`). The game's exoplanet list stops at 100 pc and
   2026-11-02 (`data/planets/exoplanets.json`, `exoplanets-2026.11`).
3. **Stars are ageless and single.** `sim/worlds_model.ail` `StarRow` has no age, metallicity or
   multiplicity; Teff is a colour fit (`sim/tools/catalogue.ail:30`); a binary's components are separate
   rows and the worlds model treats each as single. D-193 asks for ages; `play/loop-lab` has literature ages
   for 23 stars only (`sim/data/star_ages.ail`).
4. **No real black holes are in the data.** The rogue hole of D-192 is fictional (correctly: it is
   undiscovered), but the real dormant ones, the nearest at 650 ly, are absent.
5. **A "Gaia DR4" pack already in the game is invented.** Commit `0bf82b25` (2026-12-10) added
   `data/observations/roman_dr4/manifest.json`, `sim/data/gaia_dr4_roman.ail` and their UI
   (`ui/observation_panel.gd`, "◉ DARK MASS · GAIA DR4"). Checked against `gaiadr4.bh_two_body_orbit`
   on 2026-12-15, its black holes do not match the release (table below); it gives each a Kerr spin
   that no observation measures, and it lists invented hosts ("Tau Ceti Outer-HZ", "Puppis Drift IR-25").
   Its Roman "commissioning release" of 2026-12-07 was not verified here either.

   | Object | In the pack | In DR4 (`bh_two_body_orbit`, distance from the bias-corrected parallax) |
   |---|---|---|
   | Gaia BH21 | 650 ly, 8.9 M☉, WD 0.62 M☉, P 0.78 yr, spin 0.42 | 650 ly, 10.24 M☉ (9.51–11.03), WD 0.37 M☉, P 172.8 d (0.47 yr), no spin |
   | Gaia BH4 | 1,120 ly, 11.4 M☉, K1V, P 1.24 yr | 2,458 ly, 8.29 M☉ (paper: 8.89), solar-like star, P 1.878 d |
   | Gaia BH7 | 1,385 ly, 14.2 M☉ | 6,910 ly, 14.30 M☉ |
   | Gaia BH26 | 1,810 ly, 7.6 M☉, M0V | 963 ly, 8.13 M☉, 0.83 M☉ star |
   | Gaia BH15 | 2,410 ly, 37.4 M☉ | 8,830 ly (paper: 2.76 kpc), 37.4 M☉ |
   | Gaia BH1 | 1,560 ly, 9.62 M☉, P 0.508 yr | 1,543 ly, 8.69 M☉ (DR4; 9.62 was El-Badry 2023), P 185.4 d |

   The BH21 mass in the pack (8.9 ± 0.3) is the withdrawn BH27 preprint's figure.

## What DR4 provides, and how to get it (measured 2026-12-15)

**Access.** ESA Gaia archive, TAP at `https://gea.esac.esa.int/tap-server/tap`, schema `gaiadr4`
(the archive lists 120 `gaiadr4` tables). Measured limits for an anonymous client: an async job is aborted
after **60 s**, and a result is capped at **50,000 rows** (both found the hard way; the first
`parallax >= 8` download came back with 17 chunks of exactly 50,000). `tools/gaia_dr4_fetch.sh`
therefore runs each query over `source_id` ranges that are HEALPix pixels (a source_id carries its
level-12 pixel in bits 35+), splits any range that times out or returns the cap, sorts rows by
source_id, gzips with `gzip -n`, and logs query text, date, URL, rows, bytes and sha256 to
`PROVENANCE.tsv`. Epoch astrometry, epoch photometry and spectra are DataLink products, not TAP tables.

**Volume.** About 400 TB in all, against 10 TB for DR3; most of it epoch data (epoch astrometry
129.6 × 10⁹ rows, 62 TB; epoch photometry 7.2 TB; RVS epoch spectra 49 TB). `gaia_source` has
2,000,033,276 rows (the "high-quality" subset); `all_source_astrometry` 2,793,009,568.

**Tables that matter to us.**

| Table | Rows | Use |
|---|---|---|
| `gaia_source` | 2.0 × 10⁹ | positions (ICRS, Gaia-CRF4, epoch **J2017.5**; DR3 was J2016.0), parallax, `tentative_parallax_bias`, proper motion, RV, G/BP/RP, `ruwe`, `unreliable_astrometry`, `astrometry_origin`, GSP-Phot Teff/logg/[M/H] |
| `dr3_neighbourhood` | 2.45 × 10⁹ | DR4 ↔ DR3 source_id links (ids can change: Barnard's Star is DR3 4472832130942575872, DR4 4472832822427129472) |
| `nearest_stars_dynamics` | 1,077 (359 stars × 3 models) | **the 10 pc census with DR4 astrometry**, names, masses, Teff, radii, multiplicity, accelerations, Hipparcos–Gaia proper-motion anomalies |
| `bh_two_body_orbit` | 126 | the dormant black holes (26 confirmed) |
| `gaia_exoplanet_candidates` | 9,595 | exoplanet and brown-dwarf candidates, with ids, origin and solution type; orbits in `nss_two_body_orbit`, masses in `nss_masses` |
| `nss_two_body_orbit` / `nss_acceleration_astro` / `nss_multiple_orbits` / `nss_resolved_pair` | 5.90 × 10⁶ / 3.37 × 10⁶ / 16,681 / 2.28 × 10⁷ | binaries and orbits (DR3: 443,205 two-body orbits) |
| `nss_masses` | 4.32 × 10⁶ | component masses, `exoplanet_candidate_hrd_proba` |
| `ap_xp` / `ap_rvs` / `ap_chem` | 1.0 × 10⁹ / 3.58 × 10⁷ / 3.58 × 10⁷ | GSP-Phot Teff, logg, [M/H], radius, mass, age; FLAME radius, luminosity, mass, age, evolutionary stage; GSP-Spec abundances |

**No DR4 GCNS.** There is no DR4 nearby-stars catalogue beyond `nearest_stars_dynamics` (10 pc). The
GCNS selection (ϖ > 8 mas, then a random-forest classifier, Gaia Collaboration, Smart et al. 2021) must be
re-done. DPAC's own flag gets most of the way: in DR4, `unreliable_astrometry` is set "when there is a risk
(higher than usual) that the solution is wrong" (R = σ5D,max / γ4(G) > 1.2 or too few visibility periods),
and the secondary sources of the new source-environment pipeline (`astrometry_origin =
gaia_source_environment`, `astrometric_params = 31`) carry underestimated errors (DR4 known issues).
Within 100 pc they are ⟨ENV⟩ of the ⟨POE10⟩ sources with corrected ϖ/σ ≥ 10, median G 21.7; a raw
ϖ/σ cut on DR4 is even less clean than on DR3.

**Parallax bias.** Corrected parallax = `parallax - tentative_parallax_bias` ("note the minus sign!",
ESA's dr4-parallax-bias-correction page). The global zero point is about −46 µas. About 3.5 million binaries
have no parallax in `gaia_source` (known issue); theirs is in the NSS tables.

## DR3 → DR4 for the game

All counts are measured from the downloads (`data/raw/gaia_dr4/`, provenance below) or by `COUNT(*)` on
the archive (`data/gaia_dr4/counts.jsonl`).

⟨COMPARISON⟩

## Dormant black holes (`data/blackholes/dormant_bh.json`, `dormant-bh-2026.12`)

Built from `gaiadr4.bh_two_body_orbit` (126 rows: 26 confirmed, the paper's "solid" sample, confidence
level 1; 29 uncertain candidates, level 2; 71 refuted, level 3 with a `refute_reason`) and the papers in
`data/blackholes/README.md`. Distances use the bias-corrected parallax; every row here has ϖ/σ > 10.
Mass ranges are DR4's 16th–84th percentiles. `tools/check_dormant_bh.py` re-checks every value against the
pinned raw table.

**Confirmed, inside the 3,000 ly mission sphere (9), and the nearest beyond:**

| Name | Distance, ly (±1σ) | BH mass, M☉ | Visible companion | Period, d | v_tan, km/s | Systemic RV, km/s | RA, Dec (J2017.5) | μα*, μδ (mas/yr) |
|---|---|---|---|---|---|---|---|---|
| Gaia BH21 | 650 (635–665) | 10.24 (9.51–11.03) | white dwarf, 0.37 M☉ (assumed), G 18.3 | 172.8 | 52.4 | none | 32.1482, −37.3758 | 49.32, −25.38 |
| Gaia BH26 | 963 (959–967) | 8.13 (7.34–9.00) | star, 0.83 M☉, G 13.4 | 1,984 | 46.8 | +41.7 | 306.6240, −8.8344 | −32.82, −6.30 |
| Gaia BH1 | 1,543 (1,535–1,552) | 8.69 (8.49–8.89) | Sun-like star, 0.93 M☉, G 13.8 | 185.4 | 60.4 | +48.4 | 262.1712, −0.5811 | −7.70, −25.82 |
| Gaia BH12 | 1,794 (1,789–1,799) | 9.40 (8.98–9.82) | star, 1.15 M☉, G 12.1 | 1,790 | 35.9 | −5.6 | 97.0012, −28.0512 | 4.15, −13.15 |
| Gaia BH3 | 1,902 (1,889–1,916) | 31.11 (30.50–31.73) | metal-poor halo giant, 0.81 M☉, G 11.2 | 4,400 | 436.6 | −357.0 (Panuzzo et al. 2024: −333.2) | 294.8279, 14.9309 | −28.21, −155.36 |
| Gaia BH4 | 2,458 (2,437–2,480) | 8.29 (8.01–9.00); paper Table 1: 8.89 | solar-like star, 1.12 M☉, G 13.4 | 1.878 | 29.2 | −6.5 | 199.5608, −49.6459 | −7.94, 1.93 |
| Gaia BH17 | 2,546 (2,527–2,565) | 7.82 (6.52–9.29) | star, 2.18 M☉, G 12.6 | 21.6 | 9.7 | +6.7 | 285.4554, 6.6767 | 2.15, −1.50 |
| Gaia BH6 | 2,607 (2,566–2,648) | 9.80 (8.23–11.47) | hot subdwarf (sdB), 0.45 M☉, G 14.8 | 2,951 | 50.7 | none | 72.5424, 65.9343 | −3.61, 12.89 |
| Gaia BH16 | 2,640 (2,607–2,674) | 7.59 (6.71–8.57) | star, 0.91 M☉, G 14.3 | 925.5 | 95.9 | none | 298.1779, −0.2320 | −15.67, −19.46 |
| *Gaia BH22 (nearest beyond)* | 3,124 (3,090–3,159) | 12.14 (10.36–14.14) | star, 0.93 M☉, G 14.7 | 104.2 | 49.1 | none | 123.1019, −56.8800 | −8.00, 7.27 |

**Candidates inside the sphere, not confirmed (DR4 level 2):** Gaia-BHOI-099 (685 ly, 2.67 M☉ (1.97–3.57),
in the neutron-star/black-hole mass gap; M dwarf companion, P 101 d) and Gaia-BHOI-123 (1,662 ly, 4.46 M☉
(3.85–5.14); P 125 d). They are in the file, labelled, and should not be shown as black holes.

**Further out:** Gaia BH2 (3,845 ly, 8.89 M☉); Gaia BH15, the second 30+ M☉ hole (37.4 M☉, 8,830 ly from the
corrected parallax; the paper gives 2.76 kpc, about 9,000 ly; giant companion). The press "37 M☉ at about
9,000 ly" is BH15; "32.70 ± 0.82 M☉ at about 590 pc" is BH3's pre-release value (DR4 now: 31.11).

**The isolated black hole.** OGLE-2011-BLG-0462 (MOA-2011-BLG-191), the only confirmed isolated stellar
black hole: 7.15 ± 0.83 M☉ at 1.52 ± 0.15 kpc (4,958 ly), lens proper motion (−5.117, +3.217) mas/yr,
transverse speed 43.6 km/s heliocentric and 51.1 ± 7.5 km/s against its neighbours (Sahu et al. 2025,
ApJ 983, 104; the canon's "45 km/s" is Sahu et al. 2022's value). No radial velocity (nothing to measure it
from). Beyond the sphere.

**Excluded: "Gaia BH27".** El-Badry, arXiv:2612.05617, posted 2026-12-03 a black hole of 8.9 ± 0.3 M☉ at about
129 pc (420 ly) with a magnetic white-dwarf companion, P = 16.3 yr. v2 on 2026-12-07 withdrew it:
"Temporarily withdrawn pending consultation with collaborators". It is not in `bh_two_body_orbit` (the DR4
candidate Gaia-BHOI-027 is a different object, level 2, about 3,800 ly). Recorded in the file's
`excluded_claims`, with the date to re-check.

**Could any pass near the Sun within 24,000 years?** No. Reaching within 10 ly of the Sun in 24,000 years
needs (d − 10 ly)/24,000 yr: about 8,000 km/s for BH21, 62,000 km/s for OGLE-2011-BLG-0462. The local
Galactic escape speed is 580 ± 63 km/s (Monari et al. 2018). The measured motions agree: where DR4 has a
systemic velocity, BH26 and BH1 are receding; BH3 (564 km/s, a halo orbit) comes closest in 640,000 years at
1,470 ly; BH12 in 2.3 million years at 1,770 ly; BH4 and BH17 never come much closer than now. So canon's
rogue hole (D-192: 10 M☉ at 45 km/s, 3.6 ly out at the Standard clock) is consistent with the data: it must
be an isolated hole nobody has found, which is what isolated holes are.

## What each DR4 product changes in the game

### 1. Exoplanets: the deep survey gets known orbits (the biggest change)

**What DR4 gives.** `gaia_exoplanet_candidates` has 9,595 rows (9,581 sources): 8,225 astrometric
(`Gaia-ASOI-…`), 1,309 transit (`Gaia-TROI-…`) and 61 spectroscopic (`Gaia-RVOI-…`) candidates; 14 carry a
confirmed name, Gaia-1 to Gaia-14 (Gaia-7 b to Gaia-14 b are new in DR4; Gaia-3 b is now flagged
SPURIOUS). The paper (Gaia Collaboration, Sozzetti et al. 2026, arXiv:2612.15775) summarises about 8,200
astrometric entries, about 3,600 below 13 M_J and about 2,800 with exoplanet probability above 50 %.
After dropping rows marked REJECTED, SPURIOUS or SB2 (117), 9,478 remain.

**Orbit elements.** For 9,388 orbit rows (`nss_two_body_orbit`, joined by source_id): period, eccentricity,
ω and T₀ in every row; inclination (9,170), Ω (9,166), the photocentre semi-major axis in mas (9,166), the
Thiele–Innes constants A, B, F, G for the 2,732 `OrbitalAlternative` solutions; RV semi-amplitude and γ for
239 spectroscopic ones. `nss_masses` gives the host mass m1 for 7,625, and for the companion either m2
(1,559) or a lower limit `m2_lower` (all; the dark-companion case) with `exoplanet_candidate_hrd_proba`.
Solution types: Orbital 5,352, OrbitalAlternative 2,732, OrbitalPoorlyConstrained 1,062, SB1 199, others 43.
An astrometric orbit with inclination gives the companion's **true mass**, not m sin i, and the full
orientation of the orbit on the sky.

**How many, and how near** (distance from the bias-corrected parallax, or the orbit's parallax when
`gaia_source` has none; 520 rows have neither):

| Within | DR4 candidates (hosts) | astrometric | with an orbit | m2 or its lower limit < 13 M_J | 13–80 M_J (brown dwarfs) | exoplanet probability > 0.5 and < 13 M_J | hosts not in the NASA archive | NASA confirmed planets (hosts), 2026-12-15 |
|---|---|---|---|---|---|---|---|---|
| 59 ly (imaging reach) | 49 (48) | 46 | 33 | 36 | 5 | 22 | 33 | 284 (158) |
| 300 ly | 1,227 (1,222) | 1,193 | 1,070 | 754 | 362 | 371 | 1,103 | 1,547 (1,038) |
| 100 pc (326 ly) | 1,450 (1,444) | 1,410 | 1,272 | 894 | 431 | 443 | 1,321 | 1,618 (1,096) |
| 1,000 ly | 5,912 (5,901) | 5,609 | 5,203 | 2,856 | 2,424 | 1,692 | 5,588 | 2,981 (2,159) |
| 3,000 ly | 8,762 (8,749) | 7,699 | 7,192 | 3,178 | 4,084 | 1,893 | 7,952 | 5,152 (3,785) |

The NASA archive snapshot (`pscomppars`, 6,477 planets, fetched 2026-12-15) already carries `gaia_dr4_id`
for 5,877 planets; within 3,000 ly, 4,598 of its 5,152 planets have a period and semi-major axis and 3,857
an inclination. Only 699 of those planets orbit a star that DR4 also lists: **DR4 and the archive are
mostly different stars**. Hosts with a known orbit go from 1,096 to about 2,400 within 100 pc (archive
plus 1,321 DR4-only hosts) and from 3,785 to about 11,700 within 3,000 ly (plus 7,952).

**What it changes in play.**
1. **The deep survey (D-196) and the lens (D-192 step 3).** Today the ship knows a world only after imaging
   it within 59 ly (OB-24), and the loop passes `known = []`. With DR4 and the archive, the chart starts
   with ~1,400 hosts within 100 pc whose giant companions have measured orbits, and ~5,900 within 1,000 ly:
   the survey can choose targets by what is already known (a Jupiter at 3 au says the inner system is
   dynamically quiet; an eccentric brown dwarf says it is not), and point and time a lens look at a known
   orbit's phase. Inside 59 ly, 33 hosts gain a companion orbit that no archive planet had.
2. **Worlds model.** A measured giant becomes an `ObservedPlanet` with true mass and orbit; `systemFrom`
   keeps synthesised planets outside its Hill zone. Habitable-zone Earths stay unobserved (DR4's floor is
   Jupiter-class), so the reason to travel stays.
3. **D-68.** The ship knows what Earth published before launch: candidates appear as candidates with their
   probability; a REJECTED or SPURIOUS row never appears.

### 2. Precision and how far the measured tier can go

Measured on the same stars: 307,617 GCNS stars matched to a clean DR4 source (position within 0.5″ after
moving GCNS's J2016.0 position to J2017.5 with its proper motion). Errors are DR4's formal errors against
GCNS's (EDR3) ones; σμ is the total proper-motion error.

| G | stars | σϖ DR3, mas | σϖ DR4, mas | DR4/DR3 | σμ DR3, mas/yr | σμ DR4, mas/yr |
|---|---|---|---|---|---|---|
| 8–10 | 18,769 | 0.018 | 0.0094 | 0.51 | 0.025 | 0.0071 |
| 10–12 | 27,746 | 0.019 | 0.0085 | 0.46 | 0.025 | 0.0062 |
| 12–14 | 49,449 | 0.018 | 0.0099 | 0.55 | 0.025 | 0.0072 |
| 14–16 | 86,739 | 0.031 | 0.020 | 0.65 | 0.043 | 0.015 |
| 16–17 | 38,541 | 0.058 | 0.038 | 0.66 | 0.081 | 0.028 |
| 17–18 | 28,367 | 0.10 | 0.065 | 0.64 | 0.14 | 0.047 |
| 18–19 | 20,974 | 0.18 | 0.12 | 0.64 | 0.26 | 0.086 |
| 19–20 | 17,179 | 0.36 | 0.23 | 0.64 | 0.51 | 0.17 |
| 20–21 | 10,579 | 0.76 | 0.49 | 0.64 | 1.11 | 0.35 |
| all | 307,617 | 0.042 (median) | 0.025 | 0.61 | | |

Parallaxes are 1.5–2× better, proper motions about 3× better (66 months of data against 34; proper-motion
error falls as t^−1.5).

**How far the measured tier can honestly go at the same cut (ϖ/σ ≥ 10).** The distance out to which a star
of absolute magnitude M_G still has ϖ/σ ≥ 10, from the median errors above at its apparent G:

| Star (M_G) | DR3 reach | DR4 reach |
|---|---|---|
| Sun-like (4.7) | 2,170 pc | 2,540 pc |
| K7 / M0 (8) | 960 pc | 1,120 pc |
| M2 (10) | 540 pc | 630 pc |
| M4 (12) | 315 pc | 395 pc |
| M6–M7 (14) | 180 pc | 195 pc |
| M9 / L, cool white dwarfs (16) | 95 pc | 100 pc |

The census is limited by the faintest objects, not by precision: an M_G 16 object reaches G ≈ 21, Gaia's
limit, at 100 pc in both releases. So **a census complete for every kind of star stays at 100 pc**. DR4
moves the edge for "every star down to M6" from about 180 to about 195 pc, and for everything brighter than
M4 from 315 to 395 pc. Sampled counts of ϖ/σ ≥ 10 stars inside 150, 200 and 300 pc are in the comparison
table above. The recommendation (OQ4) is to keep tier A at 100 pc and add a second measured shell, not to
stretch tier A.

### 3. Astrophysical parameters (Teff, radius, luminosity, mass, age, metallicity)

DR4 has two sets: `ap_xp` (about 10⁹ stars, from the low-resolution BP/RP spectra: GSP-Phot Teff, log g,
[M/H], radius, mass, age; FLAME radius, luminosity, mass, age and evolutionary stage; ESP-UCD for ultracool
dwarfs) and `ap_rvs` / `ap_chem` (3.6 × 10⁷ stars with RVS spectra: GSP-Spec parameters, FLAME from
spectroscopy, 21 abundances). Coverage of the 297,892 clean stars with corrected ϖ ≥ 10 mas and ϖ/σ ≥ 10:

| Parameter | Stars inside 100 pc | Share |
|---|---|---|
| any `ap_xp` row | 288,342 | 97 % |
| GSP-Phot Teff, log g, [M/H], radius, age | 278,866 | 94 % |
| FLAME radius and luminosity | 264,966 | 89 % |
| FLAME mass | 228,730 | 77 % |
| FLAME age (with evolutionary stage) | 228,695 | 77 % |
| ESP-UCD Teff (ultracool dwarfs) | 44,161 | 15 % |
| ESP-ELS spectral class | 252,229 | 85 % |

Of the 940 NASA planet hosts inside 100 pc that carry a DR4 id, 925 are in the clean set, 766 have a FLAME
radius and 754 a FLAME age.

**The ages are not ready to replace the literature.** FLAME ages from XP are wide (median 16–84 % range
74 % of the age) and pile up old (median 9.1 Gyr); for M dwarfs they are meaningless (Ross 128: 11.9 Gyr;
Ross 154, a young flare star: 11.7 Gyr), and for named stars they disagree with the literature (ε Eri, about
0.4–0.8 Gyr in the literature, is 6.8 Gyr here; δ Pav 5.3 Gyr). GSP-Phot also fails on some bright stars
(61 Cyg A, a K5 dwarf near 4,400 K, gets 6,011 K). What DR4 does give reliably for the worlds model: radius
and luminosity for 89 % of stars inside 100 pc, which set the habitable zone directly, and Teff/[M/H] for
94 %.

**For D-193.** Keep literature ages first (as on `play/loop-lab`); use FLAME-RVS ages for FGK stars with
clean flags where the literature has none; never use XP ages for M dwarfs (they keep the thin-disc prior).
Each age names its source in the Archive (OQ6).

### 4. Binaries (non-single stars)

⟨NSS⟩

### 5. Epoch photometry and astrometry

Epoch astrometry (about 1.3 × 10¹¹ CCD measurements, 62 TB), epoch photometry (7.2 TB; 23 TB per CCD) and
RVS epoch spectra (49 TB) are DataLink products per source, not TAP tables. They matter to science that
fits its own orbits; the game needs the fitted products (orbits, accelerations, variability classes),
which are in the tables above. One later use: the light curve of a named star (a flare star, an eclipsing
binary) as an Archive or bridge-display picture, fetched for a handful of stars by id. **Not needed now.**

## Design

### G1. Freeze the DR4 inputs (data only, no game change)

- `tools/gaia_dr4_fetch.sh` (shell glue, this branch) fetches the queries listed in it; the DR4 raw files go
  to the public bucket under new pins in `data/sky/SHA256SUMS` (D-18; the sky inputs file already pins every
  catalogue download). `make catalogue-inputs` learns the DR4 files the same way it fetches GCNS.
- The GCNS-equivalent selection becomes an AILANG tool (`sim/tools/gcns4.ail`): corrected ϖ ≥ 10 mas
  (with a margin input set at ϖ ≥ 8), ϖ/σ ≥ 10, `unreliable_astrometry` not true, `astrometry_origin` not
  `gaia_source_environment`, NSS-origin astrometry kept, and RUWE kept as the label it is today
  ("probable binary"). Its output replaces `gcns.csv` as `gcns4.csv`, with the DR3 id carried beside the
  DR4 id (from `dr3_neighbourhood`) so every old id still resolves.
- The 10 pc census takes `nearest_stars_dynamics` (DR4 astrometry plus names, masses and multiplicity).

### G2. Rebuild the tiers, in this order

1. **Truth table** (`make starmap-truth`, `starmap-truth-audit`): truth-1 is unchanged in form, "Gaia
   first, distance 1/ϖ", but Gaia now means DR4 with the bias subtracted. The audit lists every star whose
   position moves by more than 1 % (expected: ⟨MOVE1⟩ of the 100 pc stars, see above) and every id change;
   each disagreement is resolved in the audit, as for DR3.
2. **Companions** (`make companions`), then **quick** (CNS5 rows re-pointed at DR4 positions where DR4
   is good; CNS5 itself has no DR4 edition), **medium** and **large** (from `gcns4.csv`), **bright**
   (HIP V < 7: the Hipparcos rows stay, their Gaia match re-done against DR4), then `stars.json`,
   `names.json` (ids re-keyed through `dr3_neighbourhood`), `make catalogue-verify` re-pinned.
3. **REACH registry** (`reach_100pc.bin`), then `data/reach/gaia_counts.json` (a DR4 sibling file; the DR3
   one stays for old voyages).
4. **Sky textures** (`make destar`, `sky-model`): the destar mask is built from the shipped point layers, so
   a changed star set means new textures and new shas in `data/sky/SHA256SUMS`, uploaded to the bucket
   (`make sky-publish`).
5. **Worlds**: `world-hosts`, census and calibration inputs, then the exoplanet snapshot (G4).

Each step is a new data version, never an in-place edit: `stars.json` `version` 3, registry sha, sample
sha, `exoplanets-2026.12`, `baseline-2026.12`.

### G3. The goldens, the GUI and the loop

- **Starmap goldens.** `catalogue-verify`, `catalogue-bytes`, `catalogue-parity`, `catalogue-stats`,
  `starmap-consistency(-large)`, `star-names`, `truth-test` and about 25 Godot tests that read the tiers
  (`test_star_catalogue.gd`, `test_galaxy_map.gd`, `test_map_registry.gd`, …) pin bytes, counts (331,311 /
  302,239 / 297,123 / 5,685 / 50,000) and ids. They are re-recorded once, in one PR per tier, each with the
  audit diff that explains every moved count. The GPU goldens (`make golden`) that draw named stars (α Cen
  A stand-off, the faint-star cull) re-run on the GPU when it is free, not as a merge gate (CLAUDE.md,
  Merges). The renders are opened and looked at before Mark's dev-build review.
- **Sky assets (D-18).** New textures and tiers are uploaded under new sha pins; the old pins stay in the
  bucket so a voyage started on DR3 can still load its sky (`starmap-assets` fetches by sha).
- **REACH.** The registry is rebuilt from `gcns4.csv`; ⟨REACHDELTA⟩. Tier B's ϖ/σ ≥ 5 counts change as in
  the table above (`gaia_counts.json` gets a DR4 sibling). The cell model (`cells-1`) does not change, but
  the selection function it uses to drop synthesised stars (Cantat-Gaudin et al. 2023) is DR3's; DR4's is
  not yet published, so tier B stays on DR3 until it is (OQ3).
- **The loop lab.** The loop is moving onto the REACH registry on `loop/real-chart` (another agent, in
  flight; not pushed as of this writing). This plan changes nothing on that branch: the loop reads the
  registry through `sim/lab_source.ail`, so it inherits DR4 when the registry is rebuilt, as a new data
  version. The 32 hand-copied rows of `sim/loop/stars.ail` carry no ids; when the loop moves to the
  registry they should be keyed by catalogue id, so the DR4 refresh re-points them automatically.
  Ages (`sim/data/star_ages.ail`) are keyed by those short names; G5 adds DR4 ages beside them.

### G4. Exoplanets: known orbits for the deep survey (first in gameplay value)

- **New snapshot.** `exoplanets-2026.12`: NASA Exoplanet Archive `ps` with `default_flag=1`, widened from
  `sy_dist<=100` to the mission sphere (`sy_dist <= 919.8` pc), plus the DR4 candidate catalogue as a
  separately labelled source ("Gaia DR4 candidate", never "confirmed"). The archive already carries
  `gaia_dr4_id`, so hosts cross-match by id first, then by position.
- **Orbits.** An astrometric orbit gives P, e, i, ω, Ω, T₀ and the photocentre semi-major axis (or the
  Thiele–Innes constants), and with the host mass a true companion mass, not m sin i. These go into
  `ObservedPlanet` rows, so `systemFrom` places a measured giant where it is and keeps synthesised planets
  out of its Hill zone.
- **The deep survey (D-196) and the lens.** A star with a known giant planet has a known orbit plane and
  phase: the lens look and the imaging queue can be pointed and timed, and a habitable-zone world is
  constrained by the known giant's dynamics. This is the evidence the survey lacks: today it knows only
  what it imaged within 59 ly.
- **D-68.** A candidate is shown as a candidate, with its probability; a rejected or spurious one
  (`comments` REJECTED / SPURIOUS / SB2) is not shown. Gaia-3 b is flagged SPURIOUS in DR4.

### G5. Star parameters, ages and binaries

- **Precedence per field** (D-193's rule, extended): curated literature row > DR4 spectroscopic
  (GSP-Spec / FLAME-spec) > DR4 XP (GSP-Phot / FLAME) > today's colour fit and Pecaut–Mamajek inference.
  Each value carries its source tag, so the Archive can say where it came from.
- **Ages.** FLAME ages are model ages for FGK stars on or near the main sequence; they are unreliable for M
  dwarfs and young stars. They fill D-193's `AgeUnknown` rows only where FLAME's flags are clean;
  otherwise the thin-disc prior stays.
- **Binaries.** `StarRow` gains `companions: [Companion]` (period, e, mass ratio or m2, source) from
  `nss_two_body_orbit` / `nss_masses` / `nss_resolved_pair`; `sunholo/worlds` gets the circumbinary and
  S-type stability limits (Holman & Wiegert 1999) in the package first, with check values, before the sim
  uses them (CLAUDE.md gate 3 applies the same rule to physics).

### The Archive

- Every Archive entry that cites star data names the data version it was written against:
  "Data as of Gaia DR4 (released 2 December 2026)". The vendor manifest (`data/lore/manifest.json`) already
  pins each file by sha; the version line is added to the entry front matter (`data_version:`), and
  `make lore-check` fails an entry whose numbers no longer match the registry (the 2026-11-12 rule).
- New entries, each written from check values first (the 2026-10-28 standing order): the dormant black
  holes (nearest BH21; BH3's 31 M☉ halo binary; the isolated OGLE-2011-BLG-0462; BH27's withdrawal as an
  example of science correcting itself); astrometric planets; the parallax bias.
- A running voyage keeps the version it started with (D-41).

### Refresh procedure (when a new release or paper comes)

1. `tools/gaia_dr4_fetch.sh <new raw dir>` (or its successor for DR5, with the schema renamed) and
   `COUNTS=1 tools/gaia_dr4_fetch.sh … > counts.jsonl`; NASA Exoplanet Archive snapshot by date.
2. Diff against the pinned inputs: rows added, removed, moved > 1 %, ids changed, masses changed;
   the dormant-BH file rebuilt and `tools/check_dormant_bh.py` run.
3. Upload the raw files to the public bucket under new pins (standing approval for public assets).
4. Rebuild in G2 order under a new data version; re-record goldens with the audit diff.
5. Archive entries whose numbers moved fail `lore-check` until revised; each revised entry names the new
   data version and the year of each source.
6. Changelog entry and the design repo's roadmap row. New voyages get the new version; old ones keep theirs.

Cadence: on each Gaia release (DR5 is expected near the end of the decade), on each NASA archive quarterly
snapshot for planets, and on any paper that confirms or withdraws a nearby object (BH27 is the example:
withdrawn four days after release).

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC1 | Every DR4 input is pinned and re-fetchable byte for byte from the bucket | `make catalogue-inputs` + `make sky-verify` |
| AC2 | `gcns4.csv` is built by AILANG on the VM, equals the interpreter's bytes, and its counts match `counts.jsonl` | `make gcns4` + `make gcns4-parity` |
| AC3 | The truth audit resolves every DR4 disagreement over 1 % | `make starmap-truth-audit` |
| AC4 | quick, medium, large, bright and `stars.json` rebuild identically and pass their stats | `make catalogue-verify` + `make catalogue-stats` |
| AC5 | Every destination is in the sky once at its navigation position | `make starmap-consistency` + `make starmap-consistency-large` |
| AC6 | The REACH registry rebuilds and agrees with the truth table | `make reach-registry` + `make reach-agree` |
| AC7 | The dormant-BH file matches the pinned DR4 table, and none can pass within 10 ly in 24,000 years | `python3 tools/check_dormant_bh.py` |
| AC8 | The exoplanet snapshot regenerates and its oracle agrees | `make exoplanets-check` |
| AC9 | A DR3 voyage replays byte-identically after the switch (old data version still loads) | `make replay` |
| AC10 | Archive entries citing star data carry `data_version` and pass | `make lore-check` |
| AC11 | The invented DR4 pack is replaced: every black hole the UI shows is in `dormant_bh.json` | `godot --headless … tests/test_dr4_roman_telescope.gd` (rewritten) |

## Sub-milestones

| Id | What | LOC | Depends |
|---|---|---|---|
| G0 | Replace the invented DR4 pack with `dormant_bh.json` (small, can go first) | 200 | this branch |
| G1 | Inputs, `gcns4.ail`, pins | 300 | Mark's ruling (OQ1) |
| G2 | Truth table and tiers, goldens re-recorded per tier | 600 | G1 |
| G3 | REACH registry, counts, sky textures, bucket | 700 | G2 |
| G4 | Exoplanet snapshot to 3,000 ly with DR4 orbits; loop `known` | 500 | G1 |
| G5 | Star parameters, ages, binaries (`sunholo/worlds` first) | 300 | G1, D-193 landed |

## Risks

- **Selection drift.** A DPAC flag is not GCNS's classifier: the 100 pc census could lose real stars or gain
  spurious ones. Mitigation: the audit lists both sets, and the counts are reported against GCNS.
- **Id churn.** DR4 ids differ from DR3 for some stars; every id the game stores (names, ages, worlds hosts,
  saves) is re-keyed through `dr3_neighbourhood`, and an old id is kept as an alias.
- **Golden churn.** Many pinned counts move at once; one PR per tier keeps each diff reviewable.
- **Archive limits.** The 60 s / 50,000-row anonymous limits make a full refresh slow (hours, thousands
  of jobs). Registration would lift them but needs an account (not done: no personal details sent).

## Open questions for Mark

| # | Question | Recommendation |
|---|---|---|
| OQ1 | **Order.** Switch everything at once, or in pieces? | In pieces, each its own data version: **G0 now** (the invented DR4 pack shows wrong black holes today); **G4 next** (exoplanet orbits: the biggest gain in play, independent of the tiers); **G1–G3 after `loop/real-chart` lands**, so the loop moves to the REACH registry once, then the registry moves to DR4 once; G5 with D-193. |
| OQ2 | **The 100 pc census without a DR4 GCNS.** Build our own from DPAC's flags (corrected ϖ ≥ 10 mas, ϖ/σ ≥ 10, `unreliable_astrometry` not true, no source-environment secondaries), or keep GCNS until the community publishes a DR4 nearby-star catalogue? | Build our own now, as an AILANG tool, with the audit listing every star gained or lost against GCNS; replace it if an official DR4 census appears (a new data version). |
| OQ3 | **Completion of synthesised stars** uses the DR3 selection function (Cantat-Gaudin et al. 2023). | Keep tier B (its measured sample, when RE2c builds it, and the completion) on DR3 and its selection function until a DR4 selection function is published, so the sample and the completion agree; mixing a DR4 sample with DR3's function would keep synthesised stars where DR4 has measured real ones. Tier A (100 pc, complete without completion) moves to DR4. |
| OQ4 | **Extend the measured tier beyond 100 pc?** | ⟨OQ4⟩ |
| OQ5 | **Which DR4 exoplanet candidates enter the game?** | All that DR4 does not mark REJECTED, SPURIOUS or SB2, each labelled "candidate" with its probability and mass range; the worlds model treats a candidate with probability > 0.5 as present when it places synthesised planets. Confirmed archive planets win where both exist. |
| OQ6 | **Ages for D-193 from DR4.** | Literature first (as on `play/loop-lab`), then FLAME from RVS spectra for FGK stars with clean flags. Not the XP ages: they put ε Eri at 6.8 Gyr and young M dwarfs at 12 Gyr. M dwarfs keep the thin-disc prior. Take DR4's radius and luminosity (89 % coverage) for the habitable zone. Each age names its source in the Archive. |
| OQ7 | **Black holes on the chart.** | The 9 confirmed ones within 3,000 ly appear as dark chart objects at their DR4 positions with their visible companions; the two level-2 candidates only in the Archive; BH27 nowhere until it is re-submitted. |
| OQ8 | **Old voyages.** Keep the DR3 tiers and textures in the bucket? | Yes, indefinitely (a few hundred MB): D-41 means a voyage started on DR3 must still load its sky. |
| OQ9 | **Archive date line.** "Data as of Gaia DR4 (released 2 December 2026)" on every entry that cites star data, plus one entry on what changed from DR3 (the BH21 discovery, BH27's withdrawal)? | Yes. |
| OQ10 | **ESA archive account.** Anonymous access is limited to 60 s jobs and 50,000 rows, so a full refresh is thousands of jobs over hours. An account lifts that, but it is registered to a person. | Not needed now; decide before the G1 bulk fetch whether a project account is wanted. |

## Deliverables on this branch

- `data/blackholes/dormant_bh.json` and `README.md` (version `dormant-bh-2026.12`).
- `tools/gaia_dr4_fetch.sh` (downloads, shell), `tools/gaia_dr4_counts.tsv` (count queries),
  `tools/check_dormant_bh.py` (oracle, allowlisted).
- `data/gaia_dr4/PROVENANCE.tsv` and `counts.jsonl`: what was fetched on 2026-12-15, with query text, sizes
  and sha256. The files themselves are in the main checkout's untracked `data/raw/gaia_dr4/` and
  `data/raw/exoplanets_nasa/`, not yet in the bucket.
- This plan.
