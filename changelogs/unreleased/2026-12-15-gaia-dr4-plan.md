### Added

- Gaia DR4 plan (`design_docs/planned/r3/gaia-dr4.md`, R3-GAIA-DR4): what DR4 provides, the DR3 → DR4 comparison for the game's tiers, REACH, exoplanets, stellar parameters and binaries, the switch order and a repeatable refresh procedure. Nothing is switched; Mark rules on the plan first.
- `data/blackholes/dormant_bh.json` (`dormant-bh-2026.12`): the 9 confirmed dormant black holes within 3,000 ly from Gaia DR4 (nearest Gaia BH21, 650 ly), the nearest beyond (BH22), two unconfirmed DR4 candidates, the isolated OGLE-2011-BLG-0462, and the withdrawn "Gaia BH27" claim; checked against the pinned DR4 table by the oracle `tools/check_dormant_bh.py`. None can pass within 10 ly of the Sun in 24,000 years.
- `tools/gaia_dr4_fetch.sh` (download glue) and `tools/gaia_dr4_counts.tsv`: Gaia DR4 TAP queries run in HEALPix source_id ranges under the archive's anonymous 60 s / 50,000-row limits, with provenance (query, date, rows, bytes, sha256) in `data/gaia_dr4/PROVENANCE.tsv`.
