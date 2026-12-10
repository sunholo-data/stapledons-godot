# ESA Gaia DR4 & NASA Nancy Grace Roman Space Telescope Survey Pack

This survey library incorporates December 2026 flagship astronomical releases alongside the Euclid DR1-Foundation starter pack (`data/observations/euclid_dr1/`).

## ESA Gaia Data Release 4 (DR4 — December 2, 2026)

- **Release:** European Space Agency (ESA) Gaia Data Release 4 (66-month astrometric, photometric, and spectroscopic baseline covering ~2.8 billion sources).
- **Attribution:** This work has made use of data from the European Space Agency (ESA) mission [Gaia](https://www.cosmos.esa.int/gaia), processed by the Gaia Data Processing and Analysis Consortium ([DPAC](https://www.cosmos.esa.int/web/gaia/dpac/consortium)).
- **Licence:** ESA Gaia catalogue and data products are distributed under [CC BY-SA 3.0 IGO](https://creativecommons.org/licenses/by-sa/3.0/igo/) and ESA Open Access data terms.
- **Included Science Highlights:**
  - **Dormant Stellar-Mass Black Hole Binaries (`< 3,000 ly`):** Gaia DR4 expanded the dormant non-accreting `Gaia BH` sample to 26 confirmed binaries, including benchmark systems **`Gaia BH1`** (`1,560 ly`, `9.62 M_sun`), **`Gaia BH3`** (`1,926 ly`, `32.7 M_sun`), **`Gaia BH21`** (`~650 ly`, white-dwarf + BH binary), **`Gaia BH15`** (`~37.4 M_sun`), and local-arm non-accreting binaries identified purely via 66-month astrometric reflex wobble (`f(M) > 3.0 M_sun`, zero optical/radio/X-ray accretion excess).
  - **Astrometric Exoplanet Wobble Hosts:** Nearby solar-type and M-dwarf stars with 66-month micro-arcsecond reflex orbits (`SNR >= 5` against Gaia DR4's 15–60 micro-arcsecond floor).

## NASA Nancy Grace Roman Space Telescope (Commissioning Release — December 7, 2026)

- **Release:** NASA / Goddard Space Flight Center / Space Telescope Science Institute (STScI) / IPAC Nancy Grace Roman Space Telescope First Commissioning Mosaics (December 7, 2026; 2.4 m L2 observatory).
- **Attribution:** Credit: NASA, Goddard Space Flight Center (GSFC), STScI, IPAC, and the Nancy Grace Roman Space Telescope Science Operations & Project Teams.
- **Licence:** Public Domain / NASA Open Data Policy ([https://roman.gsfc.nasa.gov/](https://roman.gsfc.nasa.gov/)).
- **Included Instrument Specifications:**
  - **Wide-Field Instrument (`WFI`):** 300-megapixel near-infrared camera (`0.8–2.0 µm`, `0.11"/px`, 100× Hubble Space Telescope field of view — Galactic Center & Carina commissioning mosaics). Near-IR extinction (`A_H / A_V = 0.178`) pierces low-Galactic-latitude dust lanes where optical `VIS` imaging is extinguished.
  - **Coronagraph Instrument (`CGI`):** Technology demonstration direct-imaging coronagraph achieving `10^-9` starlight glare suppression outside an inner working angle `IWA ~ 3 lambda / D` (`~148 mas` at `0.575 µm` for `D = 2.4 m`), enhanced aboard ship when adaptive nulling (`bp_coronagraph_nuller`) or high-R etalon (`bp_fabry_perot_etalon`) blueprints are fabricated.

## Canonical Generation & Provenance

`manifest.json` is generated deterministically from the pure `--strict-bytecode` AILANG module `sim/data/gaia_dr4_roman.ail` (`encodeRomanDr4SurveyJson()`), guaranteeing bit-identical SI Kepler mass functions, astrometric reflex wobbles, near-IR dust transmissions, and coronagraphic contrast SNRs across the AILANG VM, interpreter, and Godot client.
