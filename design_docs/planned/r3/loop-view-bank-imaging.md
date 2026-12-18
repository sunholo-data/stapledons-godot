# R3-LOOP-VIEW-BANK-IMAGING: the view bank's package rows, `sunholo/observe` 0.10.0 `imaging` (OB-218..OB-232)

**Status:** Split out of [loop-view-bank.md](loop-view-bank.md) by the mission loop, iteration 184 (2026-12-18), under gate 2's decomposition rule. The parent doc's milestone M2 (approved by Mark: D-200, D-202, D-204, D-205; queue row LL-4) is moved here unchanged in scope. The parent blocked twice at the design quorum (round 1 on §5's captions, §3.8's zoom key and §4's replay claim; the [Q184] revision answered those; round 2 on §4/§3.8 replay of zoom keys and on §2.6.7/M10's altitude card in the core loop). No objection in either round touched the package arithmetic below, so this half ships while the parent keeps its objections on record for M3 onward.
**Release:** R3, loop lab. Headless package work (charter queue row LL-4).
**Version.** The parent names `sunholo/observe` 0.9.0. Mission iteration 182 published 0.9.0 with the contact design's `flash` rows (OB-233..OB-235), so these rows ship as **0.10.0**, built on `feat/observe-0.9.0-strike-flash` (ailang-packages #244). Wherever an extracted passage below says 0.9.0, read 0.10.0.
**Scope:** pure functions and their check rows in `sunholo/observe`: OB-218..OB-223 (§2.2, the module `imaging`), OB-224..OB-228 (§2.5, §2.6: light-curve photometry and kernel, ground resolution, pixel scale, orbit drag) and OB-229..OB-232 (§2.6.8: the float, the de-orbit, holding against wind, resolution at the float). Tests first, CHANGELOG, `[release] kind`, `ailang pkg quality` with no gates, publish (standing approval for sunholo packages). **Out of scope:** the sim pin (the parent's AC2: an attended PR against `play/loop-lab`), every kernel, screen, key and replay rule (parent M3 onward).
**Depends on:** AILANG v1.0.0; `sunholo/observe` 0.9.0 (published); `sunholo/relativity` 0.14.1 (observe's pin) or 0.15.0 (published, adds `bubble`).

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-16; rescored for the 2026-12-17 extension. **ALIGNED.**

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | + | +1 | A view is what the ship has earned with time already spent: a lens look from Sol costs two 30-day legs and 0.47 kg at the Design speed (D-200, D-201), plus its hold (10 minutes on the line through the Sun's corona, D-196; [Q184]), before its image exists; the ground and the life below orbit cost days to a year in orbit, spent before they show. Nothing previews an arrival. |
| The Game Doesn't Judge | + | +1 | A dead world is drawn as what the light shows, and a burned forest from 10 km up is drawn as plainly as a living one. No rung ranks a destination or says it is worth going to. |
| Time Has Emotional Weight | ++ | +2 | Every view carries the Earth year its light left. The lens image of a world can show it before industry, while the ship knows the light is 40 years old. At arrival the album shows "what the light said" beside "what you found". A year spent watching one creature through the wall of the sky is a year of Earth's clock too. |
| The Ship Is Home | + | +1 | The bank is the ship's own album of the places it has looked at and been, down to the one walker it watched cross a clearing. It is kept between runs as the Archive's memory, never as a spoiler. |
| Grounded Strangeness | ++ | +2 | Each rung's sharpness comes from physics: 0.005 pixels across an Earth at 4 ly in the 10 m telescope, an 8-slice band map from its brightness as it turns, about 134 pixels through the Sun's lens for a world 8.3 ly away in the 10-minute hold a look takes today (648 if it held the longest 90 days; [Q184], §2.2.2), 1,024 in orbit, and then the ground at the 10 m mirror's limit through the world's own air: a 1.7 m walker about 21 resolution elements tall from 1,000 km. The sky behind a star is a real survey plate with its epoch. |
| We Are Not Built For This | 0 | 0 | No crew mechanism. |
| Hard sci-fi authenticity (spec) | ++ | +2 | The pixel counts are new `sunholo/observe` rows with check values against Turyshev & Toth, Cowan et al. 2009 (EPOXI) and Fried 1966. Painted masters are labelled generated, every far rung is degraded to what the instrument resolves, and the close rungs to the mirror and the air: True, with Processed labelled. |
| **Net** | | **+9** | **Go.** No pillar is negative. |

**Decision quality (gate 7).** The bank is presentation, so it adds no new choice. It makes existing choices better informed and gives them a visible price.
- A lens look's card can show *what kind of picture it buys* (for example "about 134 pixels across at S/N 5" for Lalande 21185 in the 10-minute hold; [Q184], §2.2.2), bound from sim fields before the key (D-21).
- The arrival's survey card (`step.surveyDilemma`: flyby or the 30-day Orbital Survey) and the study card (`z`, a year) can show which rungs they earn ("30 days: the region, a 10 km landscape, the ground, a glimpse of life"; "a study year: two more sites, each down to a creature"), bound from §2.6's table before the key.
- Orbit time spent zooming is a real trade. Each day in orbit is a ship day and an Earth day (and Earth's clock runs out, D-192); a study year is a crew year. Mass and visibility enter through the altitude, chosen on the survey card (§2.6.7, D-204): nothing at 1,000 km, 1.5 g a day of drag at 400 km, a fraction of a milligram to reach the buoyant float and about 25 mg to climb back to orbit, and at each step down the ship is seen more plainly by the people below. Earth time, crew years, mass and the next destination's light age are incommensurable, so no rung is a dominant buy.
- The pictures add no evidence the records lack (§4, rule 5), so a captain who never zooms loses no information. Zooming is never the "correct" move, and it cannot be farmed.


## Physics (extracted verbatim from the parent; [Q184] passages are the parent's round-1 revision)

#### 2.1 Inputs

- The planet is an Earth twin: R = 6,378.1 km (`observe.constants.earthRadiusM`).
- The ship's telescope is 10 m (`sim/loop/lens.ail` `lensApertureM`), at 0.55 µm for pictures and 1 µm for the lens (`lensWavelengthM`).
- The Sun's lens sits at 1.05 R☉, 603.9 AU (`lens.focusAtImpactM`). The table's look integrates for 90 days: the longest hold the sim allows (`lens.lensMaxHoldYears`) and the case OB-221's check values use. [Q184] A look in play earns the pixels of its own time on the line, which through the Sun's corona is 10 minutes today (§2.2.2). The image's target is S/N 5 after deconvolution: Turyshev & Toth call 3.5 "tolerable", and 5 is used for their megapixel estimates.
- Distance means the distance from the lens to the target: from Sol for the Sun's lens, from the hole for the hole's.

#### 2.2 Pixels across the disc, by rung (proposed rows OB-218..OB-223)

*Renumbered 2026-12-17.* This doc first proposed these rows as OB-214..OB-219 for observe 0.7.0. Since then observe 0.7.0 used OB-214 (`ShortLivedGas`, D-200; ailang-packages PR #238) and 0.8.0 used OB-215..OB-217 (`GasFade`, D-201; PR #239; loop-lab §1.6 departure 19). The highest OB id anywhere (observe 0.8.0's source and tests, stapledons-design `physics/observation.md` on main, which stops at OB-150, this repo) is OB-217, so the rows move to OB-218..OB-223 and to observe 0.9.0, in the same order. The extension's rows follow as OB-224..OB-228 (§2.5, §2.6).

| Rung | Formula | 4 ly | 20 ly | 100 ly | At the hole (10 M☉) |
|---|---|---|---|---|---|
| 1. Archive sky, 1″/px (DSS2, 2MASS) | disc 2R/d over the pixel scale | 7.0 × 10⁻⁵ px | 1.4 × 10⁻⁵ | 2.8 × 10⁻⁶ | n/a |
| 1. Archive sky, PanSTARRS 0.25″/px | same | 2.8 × 10⁻⁴ | 5.6 × 10⁻⁵ | 1.1 × 10⁻⁵ | n/a |
| 2. Ship's telescope, 10 m, 0.55 µm | (2R/d) / (1.22 λ/D); 1.22 λ/D = 13.84 mas | **0.0050** (disc 0.0695 mas) | **0.0010** | **0.00020** | n/a |
| 2. Is the planet separable from its star? | 1 AU at d against the IWA 3.5 λ/D = 39.7 mas at 0.55 µm (72.2 at 1 µm) | 815 mas: yes | 163 mas: yes | 32.6 mas: **no** for a 1 AU orbit | n/a |
| 3. The Sun's lens, 603.9 AU, 10 m sampling, 90 d, S/N 5 | n = min(D_img/d, n_SNR), §2.2.1 | **1,054 px** (12 km/px; SNR-limited, sampling cap 3,045) | **361 px** (35 km/px; cap 609) | **122 px** (105 km/px; sampling cap 122, SNR 123) | n/a |
| 3. An M-dwarf lens (0.2 R☉, 0.2 M☉, 3,100 K), 120.8 AU | same; corona from `starCoronaSnrPerRootS` | 609 (sampling-limited) | 122 | 24 | n/a |
| 3h. The hole as built: falling from 2.685 AU | image diameter 2Rz/z₀ against the 10 m mirror | 13.5 px (image 135 m) | 2.7 px (27 m) | **1 px**: the image (5.42 m) fits inside the mirror, a whole-disc spectrum only (OB-200) | at its distances from the hole |
| 3h. The hole hovering at 603.9 AU (0.6.0 `hoverAccelMs2`) | dark lens, shot noise only, §2.2.1 | 3,045 (sampling-limited) | 609 | 122 | 1.26 m/s of hover Δv for 90 days, 4.2 × 10⁻⁹ kg |
| 4. Approach, 10 m at range r | (2R/r) / (1.22 λ/D) | 1,270.8 AU: 1 px · 173.1 AU (a light-day): 7.3 · 50 AU: 25.4 · 10 AU: 127.1 · **1.241 AU: 1,024** | | | |
| 5. Orbit | the master | 1,024 px (Gemini's 1K answer, `out.ndjson`: 1024 × 1024) | | | |

**What the table says.**
- **The far rungs really are points.** No survey and no ship's mirror shows the planet. Rung 2 is a diagram of records, as canon says.
- **The lens is the only far rung with a picture.** From the Sun's lens the ship's 10 m mirror earns about a thousand pixels at 4 ly and about 120 at 100 ly in a 90-day look. [Q184] A look in play today holds 10 minutes at the Sun and earns about a fifth of these (218 at 4 ly, 25 at 100 ly; §2.2.2). The ship's own mirror is the sampling element (one pixel per telescope position, Toth & Turyshev 2021, Fig. 1c). So at 100 ly the *sampling*, not the S/N, sets the size. A 1 m mirror would sample 1,218 pixels but reach only 84 at S/N 5 in 90 days.
- **The hole as built is a spectrum, not a camera.** The 90-day fall (D-192) puts the ship 2.7 AU behind the hole, where an Earth 100 ly away images to 5.4 m, inside one mirror. Hovering out at ~600 AU behind it costs almost nothing in Δv (the gain does not depend on z, observe 0.6.0) and gives the Sun's pixel counts with no corona. Whether to add that look is OQ2.
- **The lens's own diffraction never binds.** The Sun's lens resolves 0.79 km on a planet 100 ly away (1.22 λ over a 2b = 2.1 R☉ aperture: 16,146 elements across the disc). Sampling and the deconvolution penalty set the pixels.

##### 2.2.1 The lens image's pixel count (new formulas for `sunholo/observe` 0.9.0)

From Toth & Turyshev 2021 ("Image recovery with the solar gravitational lens", PRD 103, 124038, arXiv:2012.05477; opened 2026-12-16):

- Eq. 18, the deconvolution penalty: SNR_R / SNR_C ≈ 0.891 D / (N d). Here D is the image's linear size, d the telescope aperture (the sampling element), and N = n² the pixel count. Fully sampled (D = √N d), this gives 0.891/√N; their simulations measure (0.878 ± 0.003)/√N.
- Eq. 20, the per-pixel time for SNR_C (corona-limited) is the package's `coronaLimitedSnrPerRootS` (OB-197, OB-198), so t_pix = SNR_C² / S².
- Together, for an n × n image at SNR_R in total time T: **T = SNR_R² n⁶ d² / (0.891² D² S²)**, so **n_SNR = (T · 0.891² D² S² / (SNR_R² d²))^(1/6)**, and the earned **n = min(D/d, n_SNR)** with D = 2 R z / z₀ (`imageRadiusM` × 2).
- For a dark lens, S is the planet's shot noise, √(`blurPhotonRate`), and the blur's penalty is the same.

| Proposed row | Check value | Against |
|---|---|---|
| OB-218 `discResolutionElements(R, d, λ, D)` = (2R/d)/(1.22 λ/D) | Earth, 4 ly, 10 m, 0.55 µm: 0.005018; 1 AU: 1,270.8; 1,024 px at 1.2410 AU | geometry |
| OB-219 `deconvolutionPenalty(D_img, n, d)` = 0.891 D_img/(n² d) | n = 1,024 fully sampled: 8.70 × 10⁻⁴ (= 0.891/1024) | Toth & Turyshev 2021 Eq. 18 |
| OB-220 `lensImageTimeS(n, D_img, S, d, snrR)` | 30 pc, 1 m, 650 AU, 128 × 128, SNR_R 3.5: **0.78 years** (the paper: "~0.85 years"; R 6,378.1 km gives D_img 1,340 m against their 1,300 m) | §III, Fig. 4 |
| OB-220, second check | 30 pc, 2 m, 650 AU, 512 × 512 at SNR_C 50: **1.69 years** (the paper: "~1.7 years") | §III, Fig. 5 |
| OB-221 `lensImagePixels(T, D_img, S, d, snrR)` with the sampling cap | the Sun, 603.9 AU, 10 m, 90 d, S/N 5: 1,054 (4 ly), 361 (20 ly), 122 (100 ly) | this doc §2.2 |
| OB-222 the hole hovering at 603.9 AU, the same look | 3,045 / 609 / 122 (sampling-limited); hover Δv 1.264 m/s over 90 d | `blurPhotonRate`, `hoverAccelMs2` |
| OB-223 the hole as built, top of the fall | image diameter 5.42 m at 100 ly: 0.54 of a 10 m sample, so 1 px | OB-200 |

These values were computed by an independent Python spike (oracle role, scratch only, untracked). They are re-derived in AILANG in the package's tests in M2, published with `ailang publish` (standing approval), and pinned by the sim: CLAUDE.md gate 3.

**Canon fix found on the way.** signals-and-instruments §4.4 says an Earth 100 ly behind the Sun "images to a disc 0.65 km across at 650 AU". That 0.65 km is the radius: the disc is 1.31 km across (OB-201 makes the same correction for Turyshev & Toth's 30 pc figure). Its "13 km across" for a lens 5 ly from the planet is likewise a 26 km diameter. *Done:* stapledons-design PR #71 (`fix/lens-image-diameter`, merged 2026-12-16; main `b5efb7a` reads "1.31 km across (radius 0.65 km)" and "26 km across").

##### 2.2.2 What a look in play earns, and what it costs [Q184]

*Added 2026-12-18 (quorum round 1).* The §2.2 table and OB-221's check values are for a 90-day integration. The sim never holds that long at the Sun: a look's hold is the time its slowest reading needs, at least 10 minutes and at most 90 days (`lens.holdFor`, D-196). Through the Sun's corona the gases read in seconds, and night lights at Earth's level do not fit the 90 days (202 days for a world 4.3 ly away, so about 750 at 8.3 ly), so they are not read. The hold is the 10-minute floor (`loop-test` `checkLensLook` asserts "10 min on the line").

**The rule.** A lens view's pixel count is OB-221's `lensImagePixels` evaluated with T = the look's own time on the line: n = min(D_img/d, n_SNR(T)). From §2.2.1, n_SNR ∝ T^(1/6) and, at the Sun, ∝ distance^(−2/3), while the sampling cap D_img/d ∝ 1/distance. A crew card that cuts the hold short cuts T with it (CONTRACT: "A crew card that stops the rest early cuts the integration to the time held on the line"). The check rows and M2 are unchanged: the sim calls the same function with a different T.

| The Sun's lens, 10 m, S/N 5, an Earth twin | 4 ly | **8.3 ly (Lalande 21185)** | 20 ly | 100 ly |
|---|---|---|---|---|
| Sampling cap D_img/d | 3,045 | 1,468 | 609 | 122 |
| **10-minute hold (today's look)** | 218 px, 59 km/px | **134 px, 95 km/px** | 74 px, 171 km/px | 25 px, 501 km/px |
| 90-day hold (the table, OB-221) | 1,054 px, 12 km/px | 648 px, 20 km/px | 361 px, 35 km/px | 122 px, 105 km/px |

All are SNR-limited except the 90-day look at 100 ly. A km/px figure is the disc's 12,756 km over n. The arithmetic is in the Verification log (V27).

**The record the view needs.** `viewbank.ail` imports only the contract (§4, rule 1), so T must reach it through the View. Today neither `state.LensLook` nor `LensedView` carries the hold. M3 adds `holdYears` to both. It is the time actually held on the line, after any crew card. It is computed at the look, so a replay recomputes it and no run file changes.

**The cost: which figure is right.** A look from Sol at the Design speed costs **60.0 Earth days, 59.6 ship days and 0.47 kg** for the two 30-day legs (loop-lab §1.6, D-201's table; `screens_test` asserts "Design +60 days +60 days 0.47 kg"), plus the 10-minute hold, which costs no mass at a star (departure 8). The Game-vision row and D-200/D-201 are right. The earlier §5.2 card's "98 Earth days · 5.9 kg" was stale. It matches the rules before D-196 and D-200: a 90-day hold and two legs on the conserve-mass profile at 2.96 kg each (2 × 2.96 = 5.92 kg). That origin is inferred from the departure notes, not traced in history. §5 now uses the Design-speed figures. A captain who picks the fast or slow speed sees that speed's figures on the card (D-201).

**Whether a look should hold longer for its picture** (648 px instead of 134 at 8.3 ly, for 90 more days on both clocks) is a new choice. It is asked as OQ17, not decided here.


#### Rung 2b photometry and kernel (parent §2.5, the OB-224 and OB-225 paragraphs)

**The kernel (OB-225).** A patch of surface counts only when it is both lit and in view. For an equatorial view at phase angle α, the weight across longitude is cos φ cos(φ − α) = ½[cos(2φ − α) + cos α]. Its full width at half maximum is **arccos((1 − cos α)/2)**: 76.8° at α = 57° and 67.2° at 77°, against Cowan's 76° and 67°; 60.0° at quadrature. That smoothing is why a rotation map stops at about 8 slices. **Design: N = 8** (45° each), inside Cowan's 7 to 9.

**The photon budget (OB-224).** This uses the sim's own telescope:
- the reference instrument (10 m, τ 0.04, ζ 10⁻¹⁰, X 0.7, n_pix 192, dark 3 × 10⁻⁵ s⁻¹);
- the census band (the V-like top hat 0.551 ± 0.044 µm, `detect.censusBand`);
- the reference zodi;
- an Earth twin at quadrature (contrast 1.157 × 10⁻¹⁰, OB-3).

The spike first reproduced OB-10 (2.215 × 10⁻³ s⁻¹) and OB-15 (20.68 h).

| Distance | Planet S (counts/s) | Background B | S/N in one hour | Turns to reach S/N 50 per hourly point | Look time, 24 h day |
|---|---|---|---|---|---|
| 4 ly | 2.411 | 2.124 | 67.9 | 0.54, so the floor of 3 | 3 days |
| 10 ly | 0.386 | 0.374 | 26.5 | 3.6 | 4 days |
| 20 ly | 0.0964 | 0.124 | 12.2 | 16.9 | 17 days |
| 50 ly | 0.0154 | 0.0539 | 3.38 | 219 | 219 days |

- **The threshold is Cowan's regime.** S/N 50 per hourly point means 2 % photometry, with 24 points per turn. With a 15 to 30 % swing, every point sees the swing at 7.5 to 15σ. Turns beyond the first are folded on the period.
- **There is a floor of 3 turns (Design).** The period is found from the light curve itself by periodogram, the method Kawahara & Fujii assume, citing Pallé et al. 2008 (not opened here).
- **Reach for an Earth twin with a 24 h day.** A 3-turn look reaches out to 9.2 ly; the routine 30-day stop look (`stopLookS`) to 25.2 ly; a year's wait to 58.4 ly. The coronagraph's inner working angle (3.5 λ/D = 39.8 mas at 0.551 µm) caps a 1 AU orbit at 82.0 ly.
- **A turn is one rotation as the ship sees it.** For a tidally locked world that is one orbit. The day side shows different longitudes only as the phase changes ("only the planet's permanent day-side could be mapped", Cowan §4.2). Design: 8 slices of the day side from terminator to terminator, earned after the same number of orbits. The Barnard's Star world, locked with twilight forests on the terminator, would get this version if it could be separated from its star. [Q184] It cannot. With the real star's luminosity (about 0.0035 L☉; not checked against the sim's catalogue) its habitable zone lies about 0.059 AU out, which is 32 mas at 5.96 ly and inside the 39.8 mas inner working angle. So it earns no map. **Rung 2b needs the recorded separation to clear the inner working angle**, as rung 2 does (`lightCurveEarned`, AC18).
- **Latitude (later; OQ13).** Kawahara & Fujii need a whole orbit and some obliquity. At 20 ly the ship's 10 m mirror collects 55 times their Case A signal (1,374 times at 4 ly), so the photons are there. What binds is the orbit (a year for a Sun-like habitable zone) and the clouds, which they leave out. Design: an 8 × 3 map (three latitude bands), from a look of at least one orbit at a spinning world. It is not in M9.

**Which look earns it.** Any rest look that covers the needed turns:
- the routine 30-day look at a stop;

##### 2.6.1 The survey orbit (Design; the drag is OB-228)

The game has no orbit altitude. A search of `sim/loop`, loop-lab and the design repo's physics and features found none, so the altitude is **Design**.

The bubble's m_eff is 1 kg (D-69), and its 200 m wall reflects air (galactic-web §5.1, stapledons-design PR #68), so drag matters even far up:
- **The drag.** F = ρ v² πR², with C_d = 2 for a specular sphere, as higgs-bubble §5 uses for the interstellar medium.
- **The drive cancels it.** The photon drive pays for it at F/c kilograms of mass-energy per second (higgs-bubble §4: momentum m c dφ carries energy m c² dφ).
- **The density** is the US Standard Atmosphere 1976 for an Earth twin (not opened here). It is Design for alien air.

| Altitude | Air density (kg/m³) | Orbital speed | Drag on the bubble | Mass per day | Per 30-day survey | Per year | Beam power, along the track |
|---|---|---|---|---|---|---|---|
| 400 km | 2.803 × 10⁻¹² | 7.669 km/s | 5.18 N: 5.2 m/s² on 1 kg, so it falls in minutes without thrust | 1.49 g | 45 g | 0.55 kg | 1.55 GW |
| 1,000 km | 3.561 × 10⁻¹⁵ | 7.350 km/s | 6.0 mN | 1.7 µg | 52 µg | 0.64 mg | 1.8 MW |

**Design: the survey orbit is 1,000 km** (period 105 min, ground speed 6.35 km/s). Its drag costs under a milligram a year, below the station keeping that loop-lab §1.6 departure 8 leaves uncharged. It also keeps a gigawatt beam out of a living world's sky ("The drive must never fire towards them", galactic-web §5.2). A low orbit at 400 km is sharper (§2.6.2) and costs 1.5 g a day. Since D-204 the ship offers it, with a buoyant float and ground level beside the default (§2.6.7).

##### 2.6.2 What resolves (OB-226)

- **The mirror.** The 10 m mirror's diffraction at 0.55 µm, 1.22 λh/D, is 2.684 cm from 400 km and 6.710 cm from 1,000 km.
- **The air.** Looking down, the turbulence sits next to the target, so it blurs far less than it does for a telescope looking up through it. Fried 1966, "Limiting resolution looking down through the atmosphere" (JOSA 56, 1380; abstract read 2026-12-17), puts the long-exposure limit at **about 4.6 cm on the ground**. He adds that "as an observer goes higher, this limiting ground resolution remains constant".
- **The brief's 10 to 30 cm is not the air's limit.** Reconnaissance resolution is classified. Commercial imagery (WorldView-3: 31 cm from 617 km, per ESA's EO Gateway) is set by its aperture and its pixel, not by the air.
- **Other worlds' air.** Design, until the sim models a world's turbulence: Earth's 4.6 cm, with a range of ×0.5 to ×3 (2.3 to 14 cm), thicker air toward the top. The air's blur is a view parameter, not a master's, so changing it repaints nothing.
- **True** combines the two as a root sum of squares (a Design approximation): **5.33 cm from 400 km, 8.14 cm from 1,000 km** in Earth-like air.
- **Processed.** Fried's limit is for long exposures. Many short exposures on one pass (speckle, lucky imaging, multi-frame blind deconvolution) can undo most of the seeing. Nothing recovers detail beyond the mirror's optical cutoff (λh/D: 2.2 cm from 400 km, 5.5 cm from 1,000 km). Reconstruction-based super-resolution is "very limited in practice" (Lin & Shum 2004, IEEE PAMI 26(1), 83–97, abstract; the magnification figures often quoted from it were not verified here). So **Processed stops at the diffraction limit, 1.22 λh/D**: 6.71 cm from 1,000 km, 2.68 cm from 400 km.

**Pixel scale and resolution by rung (OB-227).** Masters are 1,024 px (Gemini's 1K).

| Rung | Field (Design) | Pixel at 1,024 px | True resolves (1,000 km; 400 km) | So True is limited by | Processed (1,000 km; 400 km) |
|---|---|---|---|---|---|
| 5 Orbit | the disc, 12,756 km | 12.46 km | the pixel | the pixel | none |
| 6 Region | 1,000 km | 977 m | the pixel | the pixel | none |
| 7 Landscape | 10 km | 9.77 m | the pixel | the pixel | none |
| 8 Ground | 100 m | 9.77 cm | 8.1 cm; 5.3 cm | the pixel and the air together | none: the pixel binds first |
| 9 Individual | 4 × the subject's length (11 m for a 2.7 m walker) | 1.07 cm | 8.1 cm; 5.3 cm | the air and the mirror, by 5 to 8 times | 6.7 cm; 2.7 cm |


##### 2.6.8 Check rows for the altitudes (OB-229..OB-232)

These IDs were checked free on 2026-12-17. The highest in use is still this doc's OB-228, after `sunholo/observe` 0.8.0's OB-217. The contact design's branch `design/landing-contact` (the local clone `stapledons-godot-contact`, head `020fec5a`, not yet on origin) has written no doc and claims no OB id. It should start after OB-232.

| Proposed row | Check value | Against |
|---|---|---|
| OB-229 `floatDensity(m_eff, R)` = m_eff / (4/3 π R³) and the altitude where an Earth-twin atmosphere has it | 1 kg, R 100 m: 2.387 × 10⁻⁷ kg/m³; 104.9 km on the US Standard Atmosphere 1976 (5.604 × 10⁻⁷ at 100 km, 9.708 × 10⁻⁸ at 110 km, log-interpolated) | galactic-web §5.2 (about 105 km, 2.4 × 10⁻⁷) |
| OB-230 `deorbitToFloat(h₁, h_f)`: the Hohmann burn from a circular orbit to a perigee at the float, its mass m_eff Δv / c and its light m_eff c Δv | from 1,000 km: 241.3 m/s, 8.049 × 10⁻⁷ kg, 7.234 × 10¹⁰ J; from 400 km: 85.81 m/s, 2.862 × 10⁻⁷ kg, 2.573 × 10¹⁰ J; the kinetic energy the air takes at perigee (minus the air's rotation): 2.901 × 10⁷ J per kg of m_eff | vis-viva; higgs-bubble §4 |
| OB-231 `holdAgainstWind(ρ, w, R)` = ρ w² πR² (C_d 2), its mass F/c a second and its beam F c | at the float, a 50 m/s wind: 18.75 N, 5.404 × 10⁻³ kg a day, 5.621 GW; 20 m/s: 3.000 N, 8.646 × 10⁻⁴ kg a day | higgs-bubble §4, §5 |
| OB-232 `groundResolution` at the float, and the climb back to orbit | 105 km: diffraction 7.037 mm; with 4.6 cm, 4.654 cm; a 2.7 m creature 57.81 True and 382.3 at the diffraction limit; back to orbit 7,368 m/s, 2.458 × 10⁻⁵ kg, 2.209 × 10¹² J | OB-226; vis-viva |

The values come from the same scratch spike (oracle role, untracked). They join OB-218..OB-228 in `sunholo/observe` 0.9.0 (M2).


## Build-time corrections owed (controller, mission iteration 184) [C184]

These were found by the controller's own scratch spike (`/tmp`, stdlib, untracked) before the quorum. They do not change the design; the build must settle each one and record its answer here, as iteration 182 did for the landing rows ([I182]).

1. **OB-229's altitude lies above the US Standard Atmosphere 1976's layer model.** The float density 2.387 × 10⁻⁷ kg/m³ reproduces exactly (1 kg over (4/3)π(100 m)³). Its altitude, "104.9 km", is a log-interpolation between the 1976 tables at 100 and 110 km (the spike gives 104.87 km from the doc's two densities). `sunholo/relativity` 0.15.0's `bubble.standardDensity1976` is defined only for 0–86 km (`requires zM <= 86000.0`). The build must either implement the 1976 model's 86–1,000 km part (its published tables; the layers above 86 km are not barometric), or state the interpolation as the row's definition. OB-228's densities at 400 km (2.803 × 10⁻¹²) and 1,000 km (3.561 × 10⁻¹⁵) have the same source question.
2. **Two formulas already exist in `sunholo/relativity` 0.15.0:** OB-229's float density is `bubble.floatDensity(mEff, r)`, and OB-231's drag ρ w² πR² is `bubble.windForce(rho, w, r)` (C_d 2). The package rule (CLAUDE.md gate 3) is one copy of the maths. Either bump observe's relativity pin to 0.15.0 and call them, or say why observe keeps its own (and test that the two agree).
3. **OB-218's 4 ly value** reads 0.005024 with R 6,378.1 km, ly 9.4607 × 10¹⁵ m, 10 m and 0.55 µm, against the row's 0.005018 (a 0.1 % gap, visible at 4 s.f.). The 1 AU value (1,270.8) and the 1,024 px range (1.2410 AU) reproduce. Settle which constant differs.
4. **OB-232's element count**: 2.7 m over the row's own 4.654 cm is 58.0, not 57.81. The diffraction term 7.037 mm reproduces at 104.87 km, not at 105 km (7.046 mm); the row should name the altitude it uses, and the count must follow whatever OB-229's altitude becomes under item 1.
5. **OB-230** reproduces 241.3 m/s from 1,000 km with R 6,378.1 km and GM 3.986004418 × 10¹⁴ to a 105 km perigee; from 400 km the spike gives 85.77 against the row's 85.81. Both depend on the float altitude (item 1) and the planet radius used; state them.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC1 | OB-218..OB-223 hold to 4 significant figures in AILANG, VM = interpreter, and the package passes its quality gate | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC17 | OB-224..OB-228 hold to 4 significant figures, VM = interpreter: OB-224 S/N in 1 h 67.89 (4 ly) and 12.17 (20 ly), turns to S/N 50 0.5425 and 16.88; OB-225 FWHM 76.84° (57°), 67.20° (77°), 60.00° (90°); OB-226 2.684 and 6.710 cm, combined with 4.6 cm 5.326 and 8.135 cm; OB-227 976.6 m, 9.766 m, 9.766 cm at 1,024 px; OB-228 1.492 × 10⁻³ kg a day at 400 km, 1.742 × 10⁻⁶ at 1,000 km | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC27 | OB-229..OB-232 hold to 4 significant figures (float density 2.387 × 10⁻⁷ kg/m³; de-orbit 241.3 m/s and 8.049 × 10⁻⁷ kg from 1,000 km; holding against 50 m/s 5.404 × 10⁻³ kg a day; at the float 4.654 cm True and 57.81 elements) | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC-I1 [C184] | Every [C184] item above has a recorded answer in this doc, with the check value the package asserts | `grep -c '\[C184\]' design_docs/planned/r3/loop-view-bank-imaging.md` and reading §"Build-time corrections owed" |
| AC-I2 | The full observe suite has no new failures against the 0.9.0 base; VM = interpreter on every new test file (`--strict-bytecode`) | `cd packages/observe && ailang test --package . && ailang test --strict-bytecode <each new test file>` (ailang-packages) |

## Milestone

## Sub-milestones and estimates

| M | What | LOC | Time | Depends on |
| **M2** | `sunholo/observe` 0.9.0 `imaging`: OB-218..OB-223, and the extension's OB-224..OB-232, with tests and CHANGELOG, `ailang pkg quality`, publish; the sim pins it (AC1, AC2, AC17, AC27) | 300–420 | 90 min | none |

## Verification log

| # | What was checked | How |
|---|---|---|
|---|---|---|
| V1 | The §0 timeline | `stat -f "%SB \| %Sm" -t %H:%M:%S` on the run's `.voices` files, `data/raw/media` and `data/raw/pictures` in the play clone (read-only), 2026-12-16 |
| V2 | The code paths behind `via: none` | `sim/tools/loop_play.ail` `resolvePicture`, `paint`, `pollPicture`, `waitBaked`, `paintPolls`; `sim/loop/session.ail` `paintRefusal`, `picJson`; `tools/loop_voices.sh`'s baker loop; at `ee659bd0` |
| V16 | OB-224..OB-228 values and the §2.5 and §2.6 tables | Python spike (oracle role, scratch only, untracked), which first reproduced OB-3 (1.157 × 10⁻¹⁰), OB-10 (2.215 × 10⁻³ s⁻¹) and OB-15 (20.68 h) with the reference instrument and zodi; densities from the US Standard Atmosphere 1976 (not opened) |
| V17 | The highest OB id in use is OB-217 | `observe` 0.8.0 source and tests (`belief_test.ail` OB-214..OB-217, `survey_test.ail` OB-210..OB-213) in the registry cache; stapledons-design main `b5efb7a` `physics/observation.md` (to OB-150); `git grep` in this repo, 2026-12-17 |
| V-I1 [C184] | relativity 0.15.0's `standardDensity1976` stops at 86 km; `floatDensity` and `windForce` exist | `git show origin/main:packages/relativity/bubble.ail` (ailang-packages), lines 36, 60–67, 207 |
| V-I2 [C184] | observe 0.9.0 pins relativity 0.14.1; the 0.9.0 branch head is `9f872ba` | `packages/observe/ailang.toml` line 28 on `feat/observe-0.9.0-strike-flash` |
| V-I3 [C184] | OB-218, OB-219, OB-229, OB-230, OB-231, OB-232 re-derived | controller spike, stdlib Python in `/tmp`, untracked (mission iteration 184) |

## Change log

| Date | Change |
|---|---|
| 2026-12-18 | Split from loop-view-bank.md (mission iteration 184) after two blocked quorum rounds whose objections all sat outside M2. Version moved to 0.10.0 (0.9.0 went to `flash`). [C184] build-time corrections added from the controller's spike. |
