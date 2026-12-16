# Dormant black holes near the mission sphere

**Version:** `dormant-bh-2026.12`. Data as of Gaia DR4 (released 2026-12-02); literature checked 2026-12-15.

`dormant_bh.json` lists every confirmed dormant stellar black hole within 3,000 ly of the Sun (the mission
sphere), the nearest confirmed one beyond it, the DR4 candidates inside the sphere that are **not** confirmed,
the one confirmed isolated black hole (outside the sphere), and the claims that were excluded and why.
It is curated data, like `data/starmap/names.json`: every value is transcribed from a primary source, and
`tools/check_dormant_bh.py` (oracle) re-checks each DR4 value against the pinned raw table.
No game code reads it yet; the plan is [`design_docs/planned/r3/gaia-dr4.md`](../../design_docs/planned/r3/gaia-dr4.md).

## Sources

| What | Source |
|---|---|
| Binaries with a dormant BH (26 "solid", plus candidates and refuted ones) | Gaia DR4 table `gaiadr4.bh_two_body_orbit` (126 rows), ESA Gaia archive TAP; paper: Gaia Collaboration, Mazeh et al. 2026, *Gaia Data Release 4: Dormant black holes discovered in binaries*, [arXiv:2612.04279](https://arxiv.org/abs/2612.04279) (accepted, A&A) |
| Earlier papers on BH1, BH2, BH3 | El-Badry et al. 2023, MNRAS 518, 1057 ([doi:10.1093/mnras/stac3140](https://doi.org/10.1093/mnras/stac3140)); El-Badry et al. 2023, MNRAS 521, 4323 ([doi:10.1093/mnras/stad799](https://doi.org/10.1093/mnras/stad799)); Gaia Collaboration, Panuzzo et al. 2024, A&A 686, L2 ([doi:10.1051/0004-6361/202449763](https://doi.org/10.1051/0004-6361/202449763)) |
| The isolated BH OGLE-2011-BLG-0462 | Sahu et al. 2025, ApJ 983, 104 ([doi:10.3847/1538-4357/adbe6e](https://doi.org/10.3847/1538-4357/adbe6e)), with Sahu et al. 2022 (ApJ 933, 83), Mróz, Udalski & Gould 2022 (ApJL 937, L24) and Lam & Lu 2023 (ApJ 955, 116) as earlier values |
| Gaia BH27 (excluded) | El-Badry, [arXiv:2612.05617](https://arxiv.org/abs/2612.05617): v1 2026-12-03, **withdrawn** in v2 on 2026-12-07 ("Temporarily withdrawn pending consultation with collaborators") |

Raw inputs live untracked in the main checkout's `data/raw/gaia_dr4/`, fetched by
`tools/gaia_dr4_fetch.sh data/raw/gaia_dr4 bh_two_body_orbit bh_xmatch`; their sha256 are recorded in
`dormant_bh.json` (`raw_inputs`) and every fetch is logged in `data/raw/gaia_dr4/PROVENANCE.tsv`.

## Rules

- **Distance:** `1000 / (parallax - tentative_parallax_bias)` pc × 3.261563777 ly/pc. The minus sign is DR4's
  convention ([dr4-parallax-bias-correction](https://www.cosmos.esa.int/web/gaia/dr4-parallax-bias-correction)).
  Every row here has corrected parallax / error > 10, so no prior is needed. The ±1σ range is from the
  parallax error alone.
- **Position:** ICRS (Gaia-CRF4) at epoch J2017.5; `xyz_ly_galactic` in the game's frame (x to the Galactic
  centre, y along rotation, z to the north Galactic pole).
- **Mass:** DR4's `m2` (black hole) and `m1` (visible star), with the 16th and 84th percentiles.
  For Gaia BH4 the archive row (8.29 M☉) and the paper's Table 1 (8.89 M☉) disagree; both are kept.
- **Velocity:** the systemic velocity (`center_of_mass_velocity`) where DR4 fitted one; otherwise none.
  A Gaia mean radial velocity of a binary is not a systemic velocity and is not used.
- **"Confirmed"** means DR4 `confidence_level` 1 (the paper's "solid" sample). Level 2 rows are listed as
  candidates; level 3 rows (refuted, with a `refute_reason`) are only counted.

## Could any pass near the Sun within 24,000 years?

No. To come within 10 ly of the Sun in 24,000 years, the nearest (Gaia BH21, 650 ly) would need about
8,000 km/s, more than ten times the Galaxy's local escape speed (580 ± 63 km/s, Monari et al. 2018,
A&A 616, L9, [doi:10.1051/0004-6361/201833748](https://doi.org/10.1051/0004-6361/201833748)). Every object here needs more
(`kinematics.speed_needed_km_s`). Where DR4 gives a systemic velocity, the straight-line closest approach is
also listed: BH26 and BH1 are receding, BH3 (564 km/s, a halo star) passes 1,470 ly from the Sun in
640,000 years, BH12 1,770 ly in 2.3 million years. The game's rogue hole (D-192) is an undiscovered isolated
black hole, which none of these is.

## Updating

When a new release or paper arrives: re-fetch, rebuild this file under a new `version`, run
`python3 tools/check_dormant_bh.py data/blackholes/dormant_bh.json <raw dir>`, and record what changed in
the changelog. The file a voyage started with stays the one it uses (D-41).
