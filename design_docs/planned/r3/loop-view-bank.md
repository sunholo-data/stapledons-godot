# R3-LOOP-VIEW-BANK: a bank of views for each destination, from the archive's sky to orbit

**Status:** Approved by Mark 2026-12-16 (D-200: "ok yes you can work on these"). M1 (the paint protocol) is built on `loop/view-bank-m1`; M0 and M2 to M8 are not started. **Extended 2026-12-17** (Mark, attended, approved: "yes write them in - lets do it"): rung 2b, the light-curve map, and rungs 6 to 9 below orbit (§1, §2.5, §2.6, §3.8), with milestones M9 to M12. The landing is a later design (§7). **Questions resolved 2026-12-17:** D-204 approved the zoom pool (OQ7) and several altitudes (OQ10: 1,000 km, 400 km, a buoyant float, and ground level through the landing design; §2.6.7), and answered that the individual rung needs no landing; D-205 accepted the recommendations for OQ11–OQ16 and offered the float. Origin (Mark, attended, 2026-12-16): *"when we select a destination/planet we should update the image then - when far away obviously this wont be very detailed and through a telescope (or even the real sky survey image) - but when we approach and orbit etc we update. we should start keeping a bank for each destination of views, that we will cache and use between runs. a cache that we will sometimes refresh and change such as when they industrialise, die etc. I'm looking to start making this corpus from real and ai generated imagery in an efficient way. we will share imagery between runs if they make sense"*. The extension (Mark, attended, 2026-12-17): *"when we do a scan can we add views closer and closer - like google map overheads? and all the way down to possible seeing individual animals/minds etc? would be very immersive and follow same caching etc. rules. i guess its adding more tiers to scan depth of a planet? so we will go from remote star to closer and closer views to orbit, lands, individuals? and of course if we 'land' a full detailed landscape - good fun for the ai generation"*; and, on the proposed levels, *"yes write them in - lets do it. I guess we have a few levels inbetween point in the sky and orbit as well, such as when we can see through a telescope. what are sensible levels?"*
**Release:** R3, loop lab ([loop-lab.md](loop-lab.md) §4.2, §4.3). It extends D-193 (pictures of worlds) and D-195 (the companion page). No roadmap row.
**Priority:** P1 for the loop lab's presentation. It also fixes today's lost-picture bug (§0), which is P0 and can land first on its own (M1).

**Implements** (`sunholo-data/stapledons-design` at `37f233d`):
- [features/next/living-worlds.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/living-worlds.md) §1 (light-years away: a point and its spectrum, no picture; through the lens: an instrument product, never a beauty shot; in orbit: the full picture), §2 "time layers" (the same world drawn at every era its history passes through; "what the light said" beside "what you found"), acceptance 3 (a lens image comes from the instrument model's resolution and noise, never from the full render at full resolution) and acceptance 5 (every generated asset labelled and recorded with its seed). §3 for the rungs below orbit: "A body is seen only in orbit, and only if it can be resolved, or if they choose to show themselves."
- [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §4 (the instrument suite, reach from a photon budget), §4.4 (the lens; the image is built pixel by pixel), §5 (fine looks are rest-frame activities).
- [features/next/dark-lenses.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/dark-lenses.md) (the hole as a lens).
- Physics: [physics/observation.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/observation.md) (rows OB-168..OB-213 as published in `sunholo/observe` 0.6.0; OB-214 in 0.7.0 and OB-215..OB-217 in 0.8.0 are the gas rows of D-200 and D-201); the new rows this doc proposes, OB-218..OB-228, are in §2.2, §2.5 and §2.6. [relativity-spec.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md) §2 (Doppler and aberration; §2.4 below).
- Ledger: D-7 (AI output enters only as a recorded input, with an offline fallback), D-18 (large assets by sha256 from the public bucket), D-21, D-68 (never show what the ship cannot know), D-69 (m_eff 1 kg), D-185, D-186, D-190 (study; landing as the limit of intimacy), D-191 (the interworld web), D-193, D-194, D-195, D-196, D-200 (this doc; the cap of 12), D-201.
- Bubble canon for the rungs below orbit and the landing pointer: `data/lore/physics/higgs-bubble.md` §2 (the wall, tunable m_eff, never zero), §4 (the photon drive), §10 (hovering); `data/lore/archive/nothing-crosses.md`.
- Standing orders: visual UI first (2026-10-28); True and Processed (2026-10-30); physics departures documented with a pure option (2026-11-12); public bucket standing approval.
- Related game design: [telescope-survey-inspection.md](../../implemented/r3/telescope-survey-inspection.md) (archival survey images carry their epoch, licence and credit, and are never presented as light the ship has just collected).

**Depends on:** AILANG v1.0.0. `sunholo/observe` 0.8.0 (the sim pins it), then 0.9.0 with this doc's rows (M2, M9). 0.7.0 and 0.8.0 were taken by the gas rows of D-200 and D-201 after this doc was first written, so its rows moved up a version and up four IDs (§2.2). `sunholo/biosphere` 0.1.1 (D-194) for the subjects below orbit. The `ai/` service's `world` image kind and its multi-reference `inlineData` attachments (`ai/adapters.ail`, for era edits). Godot headless for image I/O (`tools/picture_bake.gd`'s pattern). CDS hips2fits for survey cutouts (anonymous HTTPS, no key).

**Estimated LOC:** 1,900–2,700 including tests, over nine milestones of 60–90 minutes each (Sub-milestones); the 2026-12-17 extension adds 1,100–1,600 over four more (M9 to M12). These are planning ranges only.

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

## Problem

1. **Picking a destination shows nothing but text.** The chart card names the star, its distance and its chances (`CandidateView`). The only picture is the arrival's (D-193), so a destination is a row of numbers until the ship is in orbit.
2. **Canon already allows more, but nothing draws it.** living-worlds.md §1 allows a point and its spectrum from afar, an instrument image through the lens, and the full picture in orbit. Only the last exists.
3. **The corpus is thin and has no notion of state over time.** It holds one local picture (`data/raw/pictures/local.ndjson` in the play clone, 61 Cygni). `data/pictures/index.ndjson` does not exist yet. A world that later industrialises or dies does get a new key, because `life=` is a condition of `world-picture/3`, but nothing ties the new picture to the old one, and no other rung exists to show "before".
4. **A paid picture was lost today** (§0): the Lalande 21185 arrival recorded `"via":"none"`, although the paint succeeded and was billed.

### 0. Diagnosis: the Lalande 21185 picture (run `20261216-105052-7`, read-only)

**The timeline**, from file birth and modification times (`stat`, to the second):

| Time | Evidence | What happened |
|---|---|---|
| 10:50:52 | `requests.ndjson`, `out.ndjson`, `bake.log` born | The voices script starts the service and the baker |
| 10:51:31 | `cache/inflight.json` born; the drive and arrival `.wav`s published to `data/raw/media` | Commit, arrival, and `paint` appends request `1000002` (variant `b85af35c…`, the key of `synth:Lalande21185:hz`) |
| 10:51:54 | `cache/blobs/b2/b2ded896….jpg` written; `out.ndjson` gets `status: ok` for `1000002`; `usage.ndjson` books US$0.039 | Gemini answered in **23 s**, well inside `paintPolls()` (900 × 150 ms = 135 s) |
| (none) | the run file's picture line: `"via":"none"`, **no `note`** | The arrival was resolved without the picture |
| 11:00:44 to 11:01:04 | request `1000005` and its answer 20 s later; `data/raw/pictures/` **born 11:01:04**, with the 61 Cygni blob and `local.ndjson` | The second paint succeeded and is the first to create the corpus directory |

**The cause.** `resolvePicture` writes `via: none` with an empty note only when `paint` returned `Err("")`, and `nearestOf` found nothing:
- A timeout records `note: "picture: not painted (timeout)"`. A refusal records its code. A copy failure records `bad_output`. The line has no note, so none of these happened (`paintRefusal("") == ""`).
- `paint` was called, because the request line exists. So the empty error came from `pollPicture`'s event branch: `match normalize(e) { NoInput => …, Sized(_, _) => …, _ => Err("") }`, or `readEvent` returning `Err(_) => Err("")`. In other words, **a key press or any other non-idle terminal event between 10:51:31 and 10:51:54 ended the wait.**
- That is likely, because at that moment the arrival screen showed the *Stopover Triage* decision (`[1] Flyby Scan [2] Orbital Survey (30d)`, transcript §5), with "◌ painting … (any key: don't wait)" only in the message line. The natural move, answering the decision, cancels the paint. The poll also consumes the key without passing it on: the key log shows `"2"` twice after the picture line while the run has one `2` input, which fits a swallowed first press but does not prove it.
- `nearestOf` had no stand-in, because no corpus existed yet: `data/raw/pictures` was born nine minutes later.
- Nothing ever adopts the late answer. `wantPicture` is cleared by `answerPicture`, and nothing reads `out.ndjson` for request `1000002` again. The JPEG stays orphaned in the voices cache, paid for and unused.

**What is *not* the cause.**
- Load 20 at most made the wait feel long; 23 s is normal for the image model.
- `bake.log` is empty because the baker loop truncates it (`> bake.log`) on every two-second pass and `bake-missing` prints nothing when there is nothing to bake. The second picture was baked at 11:01:07, 3 s after its copy, so the baker works.
- The missing `data/raw/pictures` explains why nothing could stand in. It does not explain the loss itself: `paint` creates the directory only after a successful wait.

**Does the view bank fix it?** Not by keying, which is unchanged in this respect. It fixes it through **M1**, the paint protocol this doc adopts for every master:
1. **Never block, never swallow.** A paint is a request in flight. The game loop goes on. A key goes to the game, as it would with no paint pending.
2. **Adopt late answers.** On every loop tick and at the start of every session, answered requests for keys the run still lacks are adopted, copied into the corpus and recorded. The record is a picture line at the tick it lands, `via: "live"`, `late: true`. The Hindsight panel and the companion update in place.
3. **Say why.** Every `none` records its reason (`skipped`, `pending`, `timeout`, `no_corpus`), so a `none` can always be explained from the run file alone.
4. **Rescue orphans.** `make views-adopt RUN=…` scans a run's `.voices/` for answered world requests whose key is missing from the corpus and adds them with their provenance. Today's blob `b2ded896…` and key `b85af35c…` are the first case; the request line carries the full key in `context.conditions` and the prompt as `scene`.
5. **Fetch the shared corpus before play.** `make play` fetches the shared corpus when `PICTURES_DIR` is empty, so `nearest` has something to offer.

## Goals and non-goals

**Goals.**
- A **ladder of views** for every destination. Each rung's sharpness (pixels across the disc) comes from the physics of the instrument that earned it, with check values.
- **Masters.** One master per world-state key, painted or real, shared between runs. Every far view is *derived* from a master by the instrument's resolution and noise, so it costs no paint.
- **State over time.** A state change makes a new key and a new master. Old masters stay. Masters of one world class can share their geography through image edits (§3.3).
- **Real imagery first:** survey cutouts of the real sky behind catalogued stars, and the Solar System's real bodies. Paint only what no one has photographed.
- **D-68 and light delay by construction.** Every view's key is built from the ship's records alone, and every view carries the Earth year its light left.
- **Efficient and measured.** The doc gives a cost model and a cross-run hit-rate measurement (M0). The paint protocol loses nothing (M1).

**Non-goals.**
- Godot's 3D renderer. The bank serves the TUI and the companion page now. Godot can read the same index later (loop-lab §8), but this doc changes nothing there.
- Relighting a painted master to a new phase angle, or Doppler-shifting it. An RGB painting carries no spectrum, so neither can be done honestly (§2.4).
- New evidence. A view never adds a record and never changes a belief. The one new record, rung 2b's light curve (§2.5), carries no belief weight: the posterior is unchanged by it.
- Species portraits and landings. A portrait (a face, an expression, a communication-quality variant; living-worlds §3) has its own key (D-194 body plan and script), not this bank's. Rung 9 is not a portrait: it is a creature seen from orbit at the resolution the mirror and the air allow (§2.6). Landing is a later design (§7).

## Design

### 1. The ladder

A destination's views, from far to near. "Earned" means the ship's records hold what the rung needs. The chart shows the **best earned rung** (§4, rule 4).

| # | Rung | Source | Earned when | What it shows |
|---|---|---|---|---|
| 1 | **The archive's sky** | Real: a survey cutout around the catalogued star (PanSTARRS DR1 or 2MASS through CDS hips2fits; §3.4) | Always, for a catalogued star | The star and its field as Earth's survey recorded them, with the plate's epoch. The planet is not visible: 7 × 10⁻⁵ of a survey pixel at 4 ly |
| 2 | **The ship's telescope** | Procedural, from the records: no image file | The census has the world (`CandidateView` exists) | The host star's Airy pattern and the planet as a point beside it, if it clears the coronagraph's inner working angle. Below that, the recorded spectrum as a chart: O₂ at 0.76 µm, CH₄, the red edge, each with its S/N |
| 2b | **The light-curve map** (exo-cartography, §2.5) | Procedural, from a new record: the world's brightness as it turns, inverted to albedo by longitude. No image file, no paint | A rest look covers enough turns of the world at its distance: three turns within about 9 ly, a 30-day look out to about 25 ly, a year's wait out to about 58 ly (Earth twin, 24 h day; §2.5) | A band of 8 grey cells, one per 45° of longitude, each with its error, and the turn period ("turns in 26.4 h"). A locked world: the day side's 8 slices from terminator to terminator, over one orbit. Labelled **Processed**: "the world's brightness as it turns, inverted to a map" |
| 3 | **The lens look** | Derived from a **record master** (§3.2), degraded to the look's pixels and S/N | A lens look at this world is logged (`CandidateView.lensed`) | A noisy, low-resolution disc in the look's bands, at the pixel count the look earned in its own time on the line (§2.2, §2.2.2 [Q184]). Labelled "the lens image, reconstructed (Processed)" |
| 4 | **Approach** | Derived from the orbit master at range (§2.3) | At the arrival, never before | The world growing from a point to a disc over the last braking: 7 px at one light-day, 127 px at 10 AU, the full master by 1.24 AU |
| 5 | **Orbit** | The **orbit master** (D-193's key) | At the arrival | The full picture, photometric ("true sky"), labelled generated |
| 6 | **Region**, about 1,000 km across | A **zoom master** (§3.8), painted image-to-image from the orbit master's crop at the site | 1 day in orbit (§2.6.4): within the 30-day Orbital Survey, never on a flyby | The site's land and sea, cloud and the colour of its life, about 1 km a pixel: "the twilight band, 1,000 km" |
| 7 | **Landscape**, about 10 km | A zoom master from the region's crop | 4 days in orbit | Forest edges, rivers, ice, and for minds their fields, roads and towns, about 10 m a pixel |
| 8 | **Ground**, about 100 m | A zoom master from the landscape's crop | 10 days in orbit | Single trees and stones, tracks, herds as dots; buildings and machines for minds. About 10 cm a pixel, at the limit of what the mirror and the air resolve |
| 9 | **Individual**, about 4 times the subject's length (11 m for a 2.7 m walker) | A zoom master from the ground's crop, of one creature drawn from the world's own biosphere | The 30-day survey's whole stay: a subject in frame on a clear pass gives True, and the short exposures on that pass give Processed | **True:** the creature at the real resolution: a 1.7 m, human-sized creature is about 21 resolution elements tall from 1,000 km. **Processed:** multi-frame recovery toward the mirror's diffraction limit (25 elements from 1,000 km, 63 from 400 km), labelled. Never sharper than physics allows (§2.6.3) |

The hole and other stars serve as lenses too. Their figures are in §2.2. Each close site (rungs 6 to 9) is one of a small set per world (§3.8); a longer stay opens the others.

**Pushback on the proposal.**
- *Approach is not a separate paint or key.* The 10 m telescope out-resolves a 1,024 px master from 1.24 AU in, and the loop's arrival is one step. So approach is a derived sequence shown *with* the arrival, never before it: before arrival it would leak the state (§4).
- *The ship's telescope gives no picture of the planet.* At 4 ly an Earth is 0.005 of a resolution element of the 10 m mirror. That rung is drawn from the records (a point and a spectrum), not from any image. Canon §1 says exactly this.
- *A lens image must not be cut from the orbit master.* The orbit key encodes the hidden state at arrival, and the lens look happens years earlier, from light older still. A lens view is derived from a master keyed by the look's **records**. That master is a "record master" (§3.2): it shows only what the records show.
- *"Industrialised" is already a key.* `life=` in `world-picture/3` has all eight states: sterile, microbial, complex, pretech, technological, remnant, transcended, ecocide. "Industrialises" and "dies" already change the key. What is new is lineage (one world class's eras sharing geography, §3.3) and, later, *eras within a state*, once the sim exposes a quantity for them (OQ4).

**Pushback on the extension (2026-12-17).**
- *Between the point and the lens there is only one honest rung.* A telescope cannot resolve the disc at any distance a star is (rung 2: 0.005 of a resolution element at 4 ly), so "closer through the telescope" is not a sharper picture. What a telescope *can* add is time: the brightness of a turning world maps its albedo by longitude (Cowan et al. 2009 did it for Earth from EPOXI). That is rung 2b. Everything else between the point and orbit is the lens (rung 3) and the approach (rung 4).
- *Below orbit the air, not the mirror, sets the limit.* The 10 m mirror resolves 2.7 cm from 400 km, but turbulence over the ground blurs a long exposure to about 4.6 cm whatever the telescope (Fried 1966). The often-quoted 10 to 30 cm for reconnaissance satellites is their aperture and pixel, not the air (§2.6.2).
- *A 1.7 m creature is a small figure, not a portrait.* About 21 resolution elements tall in True from a drag-free orbit. A Processed recovery helps (25 elements from 1,000 km; 63 from 400 km, at a price in drag), but no processing goes past the mirror's diffraction limit. A face is a portrait's key, not this bank's.
- *"1.7 t" is a mass.* The Barnard's Star text says "walkers up to 1.7 t". Its length is about 2.7 m (§2.6.3, Design), so the 1.7 m figure used below is a human-sized mind, and the 1.7 t walker comes out larger.
- *The ship has no lander.* Nothing massive crosses the wall (higgs-bubble §2, nothing-crosses), so the full ground landscape needs the bubble itself to come down, the crew still inside. That is its own design, "Landing and contact through the wall" (§7).

### 2. Physics: what each rung resolves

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

#### 2.3 The approach sequence

The arrival's approach frames come from the orbit master, downsampled to OB-218's count at four ranges: 173 AU (one light-day, 7 px), 50 AU (25), 10 AU (127) and 1.24 AU (1,024). On the companion page they play as a four-frame sequence. On the TUI only the last frame shows, the orbit picture. No paint is involved.

#### 2.4 Doppler and phase (True and Processed)

- The loop's legs end at rest, and fine looks are rest-frame activities (signals-and-instruments §5). Over the approach frames β < 0.01, so D = γ(1 + β cos θ) ≤ 1.0101: under a 1 % colour shift, below what an 8-bit JPEG carries. The approach is drawn at rest, which is True to that tolerance.
- A painted master cannot be relit or Doppler-shifted honestly, because it holds RGB, not spectra. The orbit picture keeps D-193's fixed phase (gibbous, or half for night-light states), and the caption says so.
- A lens view is drawn from the master's luminance as a stand-in for the look's band (1 µm for the lens). It is labelled **Processed**: "an illustration of the reconstructed lens image: the pixels, noise and blur are the look's; the surface is painted" (OQ5).

#### 2.5 Rung 2b: the light-curve map (exo-cartography)

**What it is.** An unresolved world brightens and dims as it turns, because land, sea, ice and cloud reflect differently. Inverting that light curve gives albedo by longitude: a map with no picture behind it. It is the only honest step between "a point" and "the lens", because no telescope resolves the disc from light-years away (rung 2), but a telescope can watch it turn.

**The precedents** (both opened 2026-12-17):

| Paper | What was done | Figures used here |
|---|---|---|
| Cowan et al. 2009, "Alien maps of an ocean-bearing world", ApJ 700, 915 (arXiv:0905.3742) | EPOXI (Deep Impact) watched the whole disc of Earth for 24 h in seven bands from 300 to 1,000 nm, on two days at phase angles 57° and 77°. They used hourly points (25 a day), with a photometric error of about 0.1 %. | Rotation changes the albedo by 15 to 30 %, most in the red. Fits use 7- and 9-slice maps (sinusoids up to n = 3 or 4). "The EPOXI map has a longitudinal resolution of approximately 60°; it has no latitudinal resolution." The smoothing kernel's FWHM is 76° (March) and 67° (June). The result is "essentially unchanged for photometric uncertainties smaller than 2–3 %". They estimate that a 16 m coronagraph would reach 2 % in 1-hour exposures of an Earth analogue at 10 pc |
| Kawahara & Fujii 2010, "Global mapping of Earth-like exoplanets from scattered light curves", ApJ 720, 1333 (arXiv:1004.5152v2) | Adds the orbit to the spin (spin–orbit tomography), so latitude is recovered too, along with the obliquity. The model Earth is cloudless, on a face-on orbit, observed for a year by a 1.1 m telescope (the O3 occulter concept). Exposures of 24/23 h are folded over 14 days | 23 longitude × 9 latitude pixels (their appendix's fiducial). Per-epoch S/N is 3.3 to 4.9 at 5 pc (Case A) and 0.83 to 1.3 at 10 pc (Case B). The mean prediction errors are 0.53 and 0.85 of the mean signal. Their conclusion holds "at least for cloudless Earth-like planets within 5 pc" |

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
| 50 ly | 0.0154 | 0.0539 | 3.38 | 219.1 | 220 days [C184: whole turns, max(3, ⌈turns⌉); was 219] |

- **The threshold is Cowan's regime.** S/N 50 per hourly point means 2 % photometry, with 24 points per turn. With a 15 to 30 % swing, every point sees the swing at 7.5 to 15σ. Turns beyond the first are folded on the period.
- **There is a floor of 3 turns (Design).** The period is found from the light curve itself by periodogram, the method Kawahara & Fujii assume, citing Pallé et al. 2008 (not opened here).
- **Reach for an Earth twin with a 24 h day.** A 3-turn look reaches out to 9.2 ly; the routine 30-day stop look (`stopLookS`) to 25.2 ly; a year's wait to 58.4 ly. The coronagraph's inner working angle (3.5 λ/D = 39.8 mas at 0.551 µm) caps a 1 AU orbit at 82.0 ly.
- **A turn is one rotation as the ship sees it.** For a tidally locked world that is one orbit. The day side shows different longitudes only as the phase changes ("only the planet's permanent day-side could be mapped", Cowan §4.2). Design: 8 slices of the day side from terminator to terminator, earned after the same number of orbits. The Barnard's Star world, locked with twilight forests on the terminator, would get this version if it could be separated from its star. [Q184] It cannot. With the real star's luminosity (about 0.0035 L☉; not checked against the sim's catalogue) its habitable zone lies about 0.059 AU out, which is 32 mas at 5.96 ly and inside the 39.8 mas inner working angle. So it earns no map. **Rung 2b needs the recorded separation to clear the inner working angle**, as rung 2 does (`lightCurveEarned`, AC18).
- **Latitude (later; OQ13).** Kawahara & Fujii need a whole orbit and some obliquity. At 20 ly the ship's 10 m mirror collects 55 times their Case A signal (1,374 times at 4 ly), so the photons are there. What binds is the orbit (a year for a Sun-like habitable zone) and the clouds, which they leave out. Design: an 8 × 3 map (three latitude bands), from a look of at least one orbit at a spinning world. It is not in M9.

**Which look earns it.** Any rest look that covers the needed turns:
- the routine 30-day look at a stop;
- a wait (`w`, `W`);
- the arrival's survey of the other worlds in a system;
- a study stay.

The sim credits every census target with the whole look (`evidence.observeTargetAtRest` runs with the same `imagingLookS` for every target), and 2b inherits that. *Departure, with its pure option:* share the telescope's time between targets. A cruise look (1 hour) never earns it. A lens look (rung 3) earns far more and supersedes it as the best rung.

**What the sim must hold (D-68).** The truth has no geography today, so M9 adds a coarse hidden surface:
- **The surface.** Each world gets 8 × 3 albedos, drawn by the kernel under the domain `geo`, keyed by the run's seed and the world's id, as the biosphere's 18 uniforms are. They follow the biosphere's water class and ocean fraction (Tian & Ida shares, D-194) and a cloud cover (Design).
- **The record.** A qualifying look records `LightCurveRecord {world, turnHours, locked, slices: [(albedo, sigma)], snrPerHour, turns, lastLightYear}`. It is the hidden albedos smoothed by the kernel, plus noise from the photon budget (seeded from the record key) and a few percent of cloud noise per day (Cowan: "Our 24-hour cloud variability of a few percent").
- **No belief weight.** The belief model does not read the record: no `sunholo/observe` row ties an albedo map to a life state, so the posterior does not change.
- **The turn period becomes known before arrival.** Disc-integrated light gives it (Pallé et al. 2008, as cited above). The orbit key's `spin=` still comes from the arrival look, unchanged. The record key gains a `turn=` bucket (§3.1).

**How it is shown.** A band of 8 grey cells (24 in the later 8 × 3 version). Each slice's error is drawn as a dither, and beside it go the turn period, the S/N and the number of turns. The label is **Processed**: "the world's brightness as it turned, inverted to a map: 8 slices of about 45°, from 17 turns". It is drawn from the record alone, never from a painting. At arrival the album shows it beside the orbit picture. The painted continents need not agree with it (OQ14).

#### 2.6 Rungs 6 to 9: below orbit

##### 2.6.1 The survey orbit (Design; the drag is OB-228)

The game has no orbit altitude. A search of `sim/loop`, loop-lab and the design repo's physics and features found none, so the altitude is **Design**.

The bubble's m_eff is 1 kg (D-69), and its 200 m wall reflects air (galactic-web §5.1, stapledons-design PR #68), so drag matters even far up:
- **The drag.** F = ρ v² πR², with C_d = 2 for a specular sphere, as higgs-bubble §5 uses for the interstellar medium.
- **The drive cancels it.** The photon drive pays for it at F/c kilograms of mass-energy per second (higgs-bubble §4: momentum m c dφ carries energy m c² dφ).
- **The density** is the US Standard Atmosphere 1976 for an Earth twin (not opened here). It is Design for alien air.

| Altitude | Air density (kg/m³) | Orbital speed | Drag on the bubble | Mass per day | Per 30-day survey | Per year | Beam power, along the track |
|---|---|---|---|---|---|---|---|
| 400 km | 2.803 × 10⁻¹² | 7.669 km/s | 5.18 N: 5.2 m/s² on 1 kg, so it falls in minutes without thrust | 1.49 g | 45 g | 0.55 kg | 1.55 GW |
| 1,000 km | 3.561 × 10⁻¹⁵ | 7.350 km/s | 6.0 mN | 1.7 mg | 52 mg | 0.64 g | 1.8 MW (C184: the three mass cells read µg, µg and mg, 1,000 times too small; 6.044 mN / c × 86,400 s = 1.742 × 10⁻⁶ kg a day, as AC17 states) |

**Design: the survey orbit is 1,000 km** (period 105 min, ground speed 6.35 km/s). Its drag costs about 0.64 g a year [C184: was "under a milligram a year", the same 1,000× unit slip]. Whether 0.64 g a year still sits below the station keeping that loop-lab §1.6 departure 8 leaves uncharged is open (asked of Mark, mission iteration 184). It also keeps a gigawatt beam out of a living world's sky ("The drive must never fire towards them", galactic-web §5.2). A low orbit at 400 km is sharper (§2.6.2) and costs 1.5 g a day. Since D-204 the ship offers it, with a buoyant float and ground level beside the default (§2.6.7).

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

##### 2.6.3 The Individual rung: True and Processed

A 1,024 px master at about 1 cm a pixel is far sharper than physics allows, so **it is never shown at full resolution**, as with the record master (§3.2; canon acceptance 3). Two views are derived from it, each labelled:

| | **True** | **Processed** |
|---|---|---|
| What | The master blurred to the True resolution (a Gaussian whose FWHM is the resolution; Design kernel) and resampled at half a resolution element. Shown with nearest-neighbour upscaling, so the earned pixels stay visible | The same, at the diffraction limit: multi-frame recovery of the seeing from short exposures on one pass |
| Pixels across an 11 m field | 270 (1,000 km); 413 (400 km) | 328 (1,000 km); 820 (400 km) |
| A 1.7 m, human-sized mind is tall | **21** resolution elements (1,000 km); 32 (400 km); 11 in thick air (×3) | **25** (1,000 km); **63** (400 km) |
| The Barnard's Star 1.7 t walker (about 2.7 m long: Design, a body three times as long as it is wide at water's density) | **33**; 50 | **40**; 100 |
| Label | "seen from orbit, 1,000 km: about 8 cm a resolution element (True)" | "recovered from 64 short exposures toward the mirror's limit, 6.7 cm (Processed): the pixels are the instrument's; the creature is painted" |
| Its real limits | Long-exposure seeing (Fried) | No detail past the 10 m mirror's cutoff. The subject must hold still on the pass, or be registered frame to frame. 64 frames (Design) on one clear, daylit pass |

So **11 to 63 elements tall** for a 1.7 m creature, depending on the air, the orbit and the mode. That is a figure with a shadow, posture and colour, never a face. A face, an expression or a portrait belongs to the species-portrait key (D-194) and to contact, or to a landing (§7). **No view is sharper than its label says.**

##### 2.6.4 How the rungs are earned (Design)

The imaging itself is quick. With a 100,000-column detector (Design; WorldView-3's panchromatic array is 35,000, per ESA's mission page), the swath at each rung's pixel is:
- at region scale, 97,700 km: the whole lit disc at once;
- at landscape scale, 977 km: a region in one 2.6-minute pass at 6.35 km/s;
- at ground scale, 9.8 km: a landscape in 1.6 s.

So the time goes on choosing each site from its parent and waiting for it to pass under the ship in clear daylight. The Design inputs are about one pass over a chosen site a day, with off-nadir pointing, and a one in three chance that the sky is clear. Earth's cloud fraction is about two thirds, a commonly quoted MODIS figure not opened here; it is Design for alien skies.

| Rung | What must be searched to choose the site | Physics floor (Earth twin, 1,000 km) | Design time in orbit (cumulative, this visit) | Earned by |
|---|---|---|---|---|
| 6 Region | the lit disc at 1 km | one turn of the world brings the site into daylight: at most 1 day. Clouds are part of the picture | **1 day** | the 30-day Orbital Survey |
| 7 Landscape | the region (10⁶ km²) at 10 m: one pass | one clear daylit pass: 3 days expected | **4 days** | the survey |
| 8 Ground | the landscape (100 km²) at 10 cm: one pass | a second clear pass: 3 more days | **10 days** | the survey |
| 9 Individual, True and Processed | the 1 ha ground site, on clear passes, until a subject is in it; the short exposures for Processed come from that same pass | depends on how many creatures live there, which is not modelled | **30 days** (the survey's end) | the survey |
| Sites 2 and 3, rungs 6 to 9 each | the same ladder at the other sites | | **30 more days each** | a study year (`z`) or a wait (`w`) at the world |

- **Orbit time** is time at rest at the world's star after arriving there: the survey, study and waits. It adds up over one visit and starts again on the next. A flyby (0 days) earns none of rungs 6 to 9.
- **Locked worlds** have no daylit pass on the night side, so sites lie on the day side or on the terminator, which is lit low (Design: allowed).
- **Scaling.** The times grow with the number of clear passes each rung needs (one more per rung), not with pixels. That is the honest scale: pixels are cheap; clear daylight over a chosen spot is not.

##### 2.6.5 Subjects come from the world's own data

Every rung's prompt is built from the arrival's `HindsightView` alone, the same source as the orbit master (D-68): `look` (the star's tint, the light, the air, `life=`) and `biosphere` (`BiosphereView.buckets` and `traits`). It is the state at arrival. A long stay does not refresh it; a revisit re-keys (§3.8).

| Rung | Drawn from | Barnard's Star world, from the text the game shows ("Twilight forests along the terminator; leaves near-black, drinking the red star's scarce visible light. Two-sided walkers up to 1.7 t under 0.84 g; giant fliers ride the thick air. Eyes see in the near-infrared, blind to our blue.") |
|---|---|---|
| 6 Region | the site's kind (below), biome, realm, colour, energy, air, `life=`, the star's tint | the terminator band: 1,000 km of near-black forest between the glare of the day side and the night side's ice, under an orange-red light |
| 7 Landscape | the above, plus the life state's works: fields, roads and towns (technological), ruins (remnant), burned land and haze (ecocide); the D-193 prompt words | forest broken by clearings and rivers, the low star's long shadows; no works (no minds) |
| 8 Ground | the above, plus gravity (stockier bodies at high g, taller at low), largest size, flight, the body plan's tracks | single near-black trees, trampled paths a few metres wide, the shadow of a giant flier |
| 9 Individual | the body plan (bilateral, radial, modular, cells), the largest size as a length (§2.6.3), gravity, flight, vision; for minds, sociality, and a face only where the trait allows one *and* the resolution would show it (never, at these figures) | one two-sided walker, about 2.7 m long, seen from above: a 33-element silhouette with its shadow, dark against the forest floor |

**Sites (Design).** Each world has three:
- **0, the heartland:** where the biome puts life (the terminator, the substellar sea, the oases, …);
- **1, the edge:** a shore, an ice edge or a desert margin;
- **2, their works** at a world with minds (a town; ruins for a remnant; a burned city for ecocide); elsewhere, the contrasting realm (open sea beside land, land beside sea).

The run's seed picks which site the first survey images (kernel domain `site`, keyed by the seed and the world's id). Later stays take the others in order. A microbial world's site 9 shows mats and stromatolite-like mounds, not an individual. A sterile world has no rung 9 ("nothing moves").

##### 2.6.6 Consistency between rungs

Each zoom master is painted **image to image**. The reference is the parent's crop at the site, attached as `inlineData` as era edits are (§3.3).

| Rung | The parent crop it is painted from |
|---|---|
| Region | 80 px of the orbit master (1,000 km at 12.46 km a pixel) |
| Landscape | 10 px of the region |
| Ground | 10 px of the landscape |
| Individual | about 110 px of the ground (11 m at 9.77 cm a pixel) |

The prompt says: "the same place, seen closer; keep every coastline, colour and shape the reference shows; add only what is smaller than its pixels", then the subject's words.

**Where the site lies in the parent: the box (Design, `boxv=1`) [Q184].** The seed chooses only *which* site a survey takes first (§2.6.5). *Where* that site lies in the parent's pixels is a pure function of the parent's decoded pixels, the rung and the site's kind. It uses no seed, no randomness and integer arithmetic only. `tools/view_derive.gd` computes it at the I/O edge, in the pinned Godot, and the key holds the result (§3.8):
1. **Size.** The box is a square of w = round(field / the parent's pixel) parent pixels: 80 for the region, 10 for the landscape and for the ground, and round(4 L / 9.766 cm) for the individual, where L is the subject's size bucket's length (111 for a 2.7 m walker).
2. **Candidates.** Every top-left corner on a lattice of stride ⌈w/2⌉ whose square lies wholly inside the parent. On the orbit master, at least 90 % of the square must also be lit: an 8-bit luminance (77 R + 150 G + 29 B) >> 8 of at least 24 (Design).
3. **Score by kind**, from integer sums over the square:
   - *heartland*: the least squared distance between the square's mean RGB and the reference RGB of the subject's `colour` bucket (a fixed table in `viewbank.ail`, Design);
   - *edge*: the greatest variance of luminance (a shore, an ice edge, a terminator);
   - *works* and *contrast*: the greatest distance from the heartland box's mean RGB, among squares that do not overlap it.
4. **Ties.** The smallest y wins, then the smallest x.
5. **The reference.** It is the box's pixels, cut with no resampling and sent as a lossless PNG. Its sha256 (`ref_sha256`) goes on the child's index line. The PNG is kept and published beside the child (an 80 × 80 crop is a few kilobytes), so the exact pixels the model was given can be audited.

Any change to steps 1 to 4, or to the decoder's output on the fixtures, bumps `boxv`. Because `boxv` is in the key, old children keep their boxes. If a recomputed box differs from the one a cached child was painted from, the lookup misses and the child is repainted; it is never placed in the wrong spot. `zoomBoxStable` (AC28) catches decoder drift.

**The check (`zoomConsistent`).** The child, downsampled to the crop's size, must match the crop within a mean colour difference of ΔE76 ≤ 12 and a luminance correlation of at least 0.6 (both Design). On a failure the child is repainted once, with a `rejected` line. A second failure is shown with the label "the closer picture disagrees with the wider one". A 100× step pins only colour and the largest shapes. If the jumps lose continuity in play, intermediate rungs at 10× steps (100 km, 1 km, 10 m) double the paints (OQ15).

A zoom rung descends only from a master painted for this world's own key: from the corpus or live, never from a `nearest` stand-in. While the true parent is pending, the child waits, and the page shows the telescope focusing (§5.4).

##### 2.6.7 How close the ship goes: the altitude choice (D-204, D-205)

**Does the individual rung need a landing? No** (Mark's question, 2026-12-17: "for indiviudal zoom, do we need a landing - if following physics?"; answered in D-204). From the 1,000 km orbit a 2.7 m creature is already 33 resolution elements tall in True, because looking down the air, not the distance, sets the limit (Fried's ~4.6 cm, §2.6.2). Going lower adds detail and visibility, not the creature itself. Ground level is a different thing: eye-level views through the wall, rung 10, which the landing design owns.

**The choice.** Mark: "offer 400 km and even ground level" (D-204); the buoyant float between them is offered too (D-205). The altitude applies to rungs 8 and 9 only. Rungs 6 and 7 are pixel-limited at any of them. It is picked on the survey card after the 30-day Orbital Survey is chosen, in the pattern of the short-leg speeds (D-201). The options are listed with every variable bound before the key (D-21): the resolution and a 2.7 m creature's size in True and Processed, the mass, the beam, and who can see the ship. `1` `2` `3` switch while the card is open, and `y` takes the one shown. The pick is a recorded input (D-7). Ground level is not on this card: it is the landing's own action.

| Altitude | A 2.7 m creature, True | Processed | Cost | Visibility to the people below |
|---|---|---|---|---|
| **1,000 km** (Design default) | 8.1 cm a resolution element: **33** tall | 6.7 cm: **40** | drag 1.7 mg a day [C184: was µg]; none to reach | a moving point 0.011° across, passing over in minutes; the drag beam along the track is 1.8 MW |
| **400 km** | 5.3 cm: **50** | 2.7 cm: **100** | drag 1.5 g a day (45 g a 30-day survey); from 1,000 km, a Hohmann transfer of 318 m/s in two burns: 1.06 mg | a moving point 0.029° across, plainly seen; a **1.55 GW** beam along the track for the whole stay |
| **Buoyant float, ~105 km** (Earth-like air at 1 kg) | 4.65 cm: **58** | the diffraction limit, 7.0 mm: 382 elements, shown at most at the master's own 1.07 cm pixel: **250**, portrait scale | de-orbit **241 m/s** from 1,000 km: 0.80 mg of free mass and 7.2 × 10¹⁰ J of light along the track (25 s at 1 g, 2.94 GW). Then the air brakes it for free, putting 2.9 × 10⁷ J (about 7 kg of TNT) into their upper air. Drifting with the wind is free. Holding over one site against a 50 m/s wind costs 5.4 g a day and a 5.6 GW beam into the wind. Back to orbit: 7.37 km/s, **24.6 mg** and 2.2 × 10¹² J of light | a still or drifting object 0.11° across from directly below (a fifth of the full Moon), for days, and a meteor-like streak as it brakes: unmistakable |
| **Ground level** | eye level through the wall: rung 10 | n/a | per the landing design: m_eff is raised at rest at no cost (D-203 (2)); the crushing beneath and the beams on the way are that design's | seen by everyone near; contact in full |

- **The float, in physics.** The bubble hangs where the air it displaces weighs as much as m_eff: ρ = m_eff / V = 1 kg / 4.189 × 10⁶ m³ = 2.39 × 10⁻⁷ kg/m³. That is about **105 km** on an Earth twin (US Standard Atmosphere 1976 densities at 100 and 110 km, log-interpolated; not opened here). At rest in the air it needs no drive. The wind carries it, and the site beneath changes at the wind's speed unless it pays to hold (OB-231). What the locals see is the ship's contents: the wall itself is clear to light (higgs-bubble §2), so they see a lit structure hanging in the sky, not a sphere.
- **Seeing at the float.** At 105 km the 10 m mirror diffracts to 7.0 mm, below the air's limit, so True is the air's 4.65 cm. Processed recovers toward 7.0 mm, which is portrait scale: a 20 cm face would be about 28 elements across. The painted master's 1.07 cm pixel (an 11 m field) is the cap actually shown. A tighter crop, a face, belongs to the portrait key (D-194). The float is where that key first becomes physically honest; the portrait and contact designs decide when it is used.
- **Earning at the float.** The site stays in view while the ship is over it, so rungs 8 and 9 at the float are earned one clear day after the ship arrives over the site (Design), instead of waiting for passes.
- **Every step down is a contact act.** At 1,000 km the ship is a point among the stars. At 400 km it is a bright moving light with a gigawatt beam. At the float it is a thing in their sky for days. The view bank records only the altitude and what it sees. Being seen is the contact design's: "Landing and contact through the wall" (branch `design/landing-contact`, D-203) turns it into the world's support for the ship, the measure of D-198 that decays without contact and is struck by the world's own history. It also turns it into the web's reaction at light delay (D-191). A captain who drops to the float to watch one creature is also showing the ship to everyone beneath it.
- **The check rows** for this section, OB-229..OB-232, are in §2.6.8.

##### 2.6.8 Check rows for the altitudes (OB-229..OB-232)

These IDs were checked free on 2026-12-17. The highest in use is still this doc's OB-228, after `sunholo/observe` 0.8.0's OB-217. The contact design's branch `design/landing-contact` (the local clone `stapledons-godot-contact`, head `020fec5a`, not yet on origin) has written no doc and claims no OB id. It should start after OB-232.

| Proposed row | Check value | Against |
|---|---|---|
| OB-229 `floatDensity(m_eff, R)` = m_eff / (4/3 π R³) and the altitude where an Earth-twin atmosphere has it | 1 kg, R 100 m: 2.387 × 10⁻⁷ kg/m³; 104.9 km on the US Standard Atmosphere 1976 (5.604 × 10⁻⁷ at 100 km, 9.708 × 10⁻⁸ at 110 km, log-interpolated) | galactic-web §5.2 (about 105 km, 2.4 × 10⁻⁷) |
| OB-230 `deorbitToFloat(h₁, h_f)`: the Hohmann burn from a circular orbit to a perigee at the float, its mass m_eff Δv / c and its light m_eff c Δv | from 1,000 km: 241.3 m/s, 8.049 × 10⁻⁷ kg, 7.234 × 10¹⁰ J; from 400 km: 85.81 m/s, 2.862 × 10⁻⁷ kg, 2.573 × 10¹⁰ J; the kinetic energy the air takes at perigee (minus the air's rotation): 2.901 × 10⁷ J per kg of m_eff | vis-viva; higgs-bubble §4 |
| OB-231 `holdAgainstWind(ρ, w, R)` = ρ w² πR² (C_d 2), its mass F/c a second and its beam F c | at the float, a 50 m/s wind: 18.75 N, 5.404 × 10⁻³ kg a day, 5.621 GW; 20 m/s: 3.000 N, 8.646 × 10⁻⁴ kg a day | higgs-bubble §4, §5 |
| OB-232 `groundResolution` at the float, and the climb back to orbit | 105 km: diffraction 7.037 mm; with 4.6 cm, 4.654 cm; a 2.7 m creature 57.81 True and 382.3 at the diffraction limit; back to orbit 7,368 m/s, 2.458 × 10⁻⁵ kg, 2.209 × 10¹² J | OB-226; vis-viva |

The values come from the same scratch spike (oracle role, untracked). They join OB-218..OB-228 in `sunholo/observe` 0.9.0 (M2).

### 3. The bank

#### 3.1 Key families

Every key is the sha256 of a canonical text, never of a seed or a world's name (D-193's rule). A **master** is a stored image: painted, edited or real. A **view** is derived from a master or drawn from records. It is rebuilt locally and never painted.

```
Masters (stored, sha256-pinned)
  orbit    world-picture/3|star=…|tint=…|age=…|light=…|size=…|spin=…|life=…|air=…|cover=…|traits=…   D-193, unchanged
  record   world-record/1|star=…|tint=…|size=…|light=…|turn=<locked|short|day|long|unknown>|seen=<recorded signals, sorted, '+'-joined>|lights=<recorded|none>|gas=<recorded|none>
  sol      sol-body/1|body=<earth|mars|…>|state=<present|scorched|ejected|…>                          real today; a future Earth is an edit
  survey   sky-survey/1|hips=<CDS HiPS id>|ra=<deg, 6 dp>|dec=<deg, 6 dp>|fov=<deg>|px=<n>|epoch=<survey mean epoch>
  zoom     zoom/2|parent=<sha256 of the parent rung's master>|pw=<parent W>x<parent H>|box=<x>,<y>,<w>|boxv=<n>|tpl=<n>|rung=<region|landscape|ground|individual>|site=<0|1|2>|kind=<heartland|edge|works|contrast>|subject=<bucketed subject, §3.8>   [Q184]

Views (derived, deterministic, rebuilt; never uploaded)
  view/1|rung=scope|world=<record key>|signals=<o2:snr,…>|sep=<mas>|iwa=<mas>                       procedural
  view/1|rung=map|world=<record key>|slices=<8 or 24 albedos, 2 dp>|sigma=<2 dp>|turns=<n>|locked=<y|n>   procedural, from the light-curve record
  view/1|rung=lens|master=<sha256>|px=<n>|snr=<x.x>|band=1um|psf=sgl                              noise seeded from this key
  view/1|rung=approach|master=<sha256>|range_au=<r>|px=<n>
  view/1|rung=<region|landscape|ground>|master=<sha256>|res_cm=<n>                                  blurred to what resolves (§2.6.2)
  view/1|rung=individual|master=<sha256>|mode=<true|processed>|res_cm=<n>|px=<n>                    True and Processed (§2.6.3)
```

`turn=` is set only by a light-curve record (§2.5; buckets Design: locked; short under 10 h; day 10 to 48 h; long over 48 h), else `unknown`. The record family is not yet built (M3), so it is added to `world-record/1` without a bump.

- **The record key is built from the records only.** That means the census quantities the ship has (star class and tint from the catalogue's Teff, size from the transit or wobble radius, light from insolation) and the signals its looks detected (`o2`, `o2_ch4`, `red_edge`; `NightLights` and `IndustrialGas` once a look can record them, D-196). `spin` and `traits` are absent: they are known only at arrival (D-194). Two worlds whose records agree share a record master, so a record master can never say more than the records.
- **Derived views are keyed by their master's sha256, not its key.** If a master is superseded (§3.5), the view is rebuilt from the new blob, and the old view stays reproducible from the old blob.
- **Schema versions.** A change to a bucket edge or a prompt bumps that family's version. Old masters stay under their old keys (D-193's rule). `world-picture/3` is not bumped by this doc.

#### 3.2 Record masters

A record master is painted only when a lens look of that record key is first shown. Its prompt says what the records say and nothing more. Example for `seen=o2-ch4+red-edge`: "an Earth-sized rocky world under an orange star's light, oxygen-methane air, a vegetation red edge; no other feature is asserted: no lights, no haze, no artificial structures". It is painted at 1K and **never shown at full resolution**: only its derived lens views are shown (canon acceptance 3). Its geography does not have to match the orbit picture. At 25 to 218 noisy pixels in today's 10-minute hold (122 to 1,054 in a 90-day one; §2.2.2 [Q184]) the continents read as "a coastline" at best, and the arrival then shows "what you found" beside it.

#### 3.3 State transitions and lineage

The world's state comes from `sunholo/worlds` and the history (`truth.ail`), and the ship sees it only at an arrival (D-68). A state change changes `life=`, and so the orbit key:

| From → to | Key change | Master |
|---|---|---|
| sterile → microbial → complex → pretech | `life=` | new key. If a sibling (same key except `life=`) exists, painted as an **edit** of it ("the same planet, now …"), so the geography carries over |
| pretech → technological ("industrialises") | `life=technological` | an edit adding night-side lights and haze (D-193 prompt words) |
| technological → remnant / ecocide ("dies") | `life=remnant` or `ecocide` | an edit: dark scars, no lights; or burned land and haze |
| technological → transcended | `life=transcended` | an edit: faint geometric traces, no lights |
| remnant → complex (a remnant fading back; `sunholo/worlds`) | `life=complex` | the existing complex master, if any; else an edit of the remnant |

- **Lineage is provenance, not part of the key.** The index line records `parent` (the sibling's sha256) and `edit_prompt_sha256`. A key always means the same conditions. How it was painted is history.
- An edit costs the same as a paint (US$0.039 at the listed price; the input image adds about 1,290 tokens). It buys continuity: the same continents before and after.
- **Old masters stay.** The album of a world in a run (§4, rule 6) lists every key the ship has seen there, each with its Earth year.

#### 3.4 Sources and licences

| Source | Used for | Licence and credit (as read 2026-12-16) | Verdict |
|---|---|---|---|
| CDS **hips2fits** service (alasky / alaskybis) | cutting any HiPS to JPEG or PNG: `hips`, `ra`, `dec`, `fov`, `width`, `height`, `projection`, `format`; at most 50 Mpx | No formal terms on the page. Asks for "This research made use of hips2fits, a service provided by CDS." The survey's own licence governs the pixels | Use, with credit |
| **PanSTARRS DR1** colour HiPS (`CDS/P/PanSTARRS/DR1/color-z-zg-g`; dec > −30°, 0.25″/px, epoch about 2010–2014) | the archive's sky, north | MAST/STScI public data; acknowledgement and the PS1 papers (Chambers et al. 2016, Flewelling et al. 2016) requested. Image-specific commercial terms **to confirm** (MAST Data Use Policy) | Default north of −30° |
| **2MASS** colour HiPS (`CDS/P/2MASS/color`; all sky, 1″/px, near-infrared JHK, epoch 1997–2001) | the archive's sky, everywhere; the south | IPAC: the standard acknowledgement ("…a joint project of the University of Massachusetts and IPAC/Caltech, funded by NASA and the NSF"). Image-use terms **to confirm** on IPAC's page | Default south of −30°, labelled "near-infrared" |
| **DSS2** colour HiPS (`CDS/P/DSS2/color`; all sky, about 1″/px, plates 1980s–1990s) | the prettiest all-sky option | **STScI: "commercial use of these data is prohibited without permission"**; POSS-II plates © Caltech, southern plates © UKSTU/AAO; per-plate notices in the FITS headers | **Dev and attended play only** until permission (OQ1) |
| **SDSS** (`CDS/P/SDSS9/color`; about a third of the sky) | an alternative north | Current sdss.org image policy: any purpose, commercial included, with the credit "Sloan Digital Sky Survey" (CC BY). Older pages required ARC approval | Optional |
| **NASA** planetary imagery (DSCOVR EPIC Earth, Viking/MRO Mars, Juno/Cassini giants, New Horizons Pluto) | `sol-body` masters | "Generally not subject to copyright in the United States". Third-party images are marked. Commercial use follows NASA's advertising and merchandise guidelines (no implied endorsement) | Default for Sol's bodies, per-image provenance |
| **ESA** imagery | where better than NASA's | **Case by case.** CC BY-SA 3.0 IGO only where stated, and its share-alike then binds our derived views. Otherwise ESA's standard terms exclude commercial use | Only images marked CC BY-SA 3.0 IGO, with a per-blob licence |
| Gemini image (`gemini-nano-banana-3`; OpenRouter `google/gemini-2.5-flash-image` as the second hop) | orbit, record and edit masters | Generated, labelled, recorded with model, seed and prompt (canon acceptance 5) | Default where nothing real exists |

- **The epoch matters.** Lalande 21185 moves 4.8″ a year. On a 1990s DSS2 plate it sits about 150″ from where it is in 2026, which is off a 0.25° cutout's centre mark. The survey tool propagates the catalogue position to the survey's mean epoch with the star's proper motion before it cuts and marks.
- **What the archive's sky is not.** It is Earth's picture, from Earth, at the plate's epoch. Seen from the ship, field stars a thousand light-years away shift by up to 0.23° after a 4 ly trip, as much as the whole field. So the caption names the survey and the epoch, never "the view from here" (telescope-survey-inspection's rule).
- **Synthesised far-field stars get no survey rung.** They have no real counterpart, so a cutout of their direction would show a real field around a star that is not there. Their best far rung is the telescope's (OQ8).

#### 3.5 Storage layout

Generalise D-193's corpus rather than add a second one:

```
tracked
  data/pictures/index.ndjson      one line per master: family, key, canonical, sha256, ext, source (generated|edit|real),
                                  model, seed, prompt_sha256, parent, edit_prompt_sha256, licence, credit, url, retrieved,
                                  epoch, usd, generated; and the state lines: supersedes, rejected
                                  zoom lines also: box [x, y, w], parent_px [W, H], boxv, tpl, ref_sha256   [Q184]
  data/pictures/SHA256SUMS        "<sha256>  pictures/<sha256>.<png|jpg>" (unchanged format)
  data/pictures/credits.md        the survey and agency credits, generated from the index's licence and credit fields
public bucket (standing approval)
  gs://stapledons-voyage-assets/pictures/<sha256>.<png|jpg>   immutable, never overwritten (unchanged)
untracked (PICTURES_DIR, default data/raw/pictures)
  blobs/<sha256>.<ext>            masters here
  derived/<view key 16 hex>.v<derive version>.png   views; rebuilt from blobs, never uploaded   [Q184: the version is in the name]
  refs/<ref_sha256>.png           the reference crops zoom masters were painted from; published with the child   [Q184]
  baked/<sha256 or view16>.cells|.six|.web.jpg                 tools/picture_bake.gd's tiers
  local.ndjson                    masters painted or fetched on this machine, not yet published
```

- An index line without `family` reads as `orbit`, so the existing corpus and `nearestOf` keep working unchanged.
- **The pins never change.** A better master for a key is a new blob plus a `supersedes` line. The index picks the newest line for a key that is neither superseded nor `rejected`. A run file records the sha256 it showed, so an old run replays its old picture.
- **Derived views are not uploaded.** They are deterministic from the blob, the view key and `tools/view_derive.gd`'s version (CPU image ops, PCG32 noise seeded from the view key's sha256). They are cheap to rebuild.

#### 3.6 Refresh policy

| Trigger | What happens | Paid? |
|---|---|---|
| A world's state changes (industrialises, dies, transcends, fades back) | A new key at the next arrival. Painted as an edit of its sibling if one exists, else fresh. The old master stays | Yes, once per new key, ever |
| A miss with a stand-in available | `nearest` stands in, labelled, and the paint goes on in flight (M1). Adopted when it lands | Yes, unless over the cap |
| The prompt or a bucket edge improves (schema bump) | New keys. Old masters stay. Repainted lazily, on the first miss of each new key | Yes, lazily |
| A reviewer rejects a master (Mark, or a check such as "Earth's continents") | A `rejected` line. The next miss repaints | Yes |
| A real image appears for a key (a `sol-body`, a survey re-release) | A `supersedes` line pointing to the real blob | No |
| The image model changes | Nothing automatic. The model is provenance; a new model repaints only on rejection or a schema bump | No |
| A derivation improves (`view_derive.gd` version) | Every view rebuilds locally | No |

#### 3.7 Cost model

**Prices and caps.** The price is US$0.039 a paint or edit (`data/ai/prices.json`; `usage.ndjson` books exactly this). The game's ceiling is US$2.00 by default (`CEILING`, shared with the voices). `paintCap()` = 8 orbit paints a game. The proposal is 12 masters a game: 8 orbit or edit, plus 4 record.

| Per game | Count (estimate) | US$ | Share of the US$2.00 ceiling |
|---|---|---|---|
| Survey cutouts (hips2fits, free; about 100 to 300 KB each) | 1 per catalogued destination picked | 0 | 0 % |
| Telescope views (procedural) | every candidate | 0 | 0 % |
| Lens and approach views (derived) | every look; every arrival | 0 | 0 % |
| Orbit masters, cold corpus (today) | 2 to 6 living arrivals a game (today's run: 2) | 0.08 to 0.23 | 4 to 12 % |
| Record masters, cold | 0 to 4 lens looks | 0 to 0.16 | 0 to 8 % |
| Era edits | 0 to 2 revisits that find a change | 0 to 0.08 | 0 to 4 % |
| **Worst case at the proposed cap** | 12 masters | **0.47** | **23 %** |
| Light-curve maps (procedural, 2b) | every world a rest look covers | 0 | 0 % |
| Zoom masters, cold (rungs 6 to 9; 2026-12-17) | 4 per site surveyed: 0 to 6 surveys a game, 1 site each, plus 2 sites per study year | 0 to over 0.94 uncapped | 0 to over 47 % |
| **Worst case at the caps (D-204)** | 12 masters + 12 zoom masters | **0.94** | **47 %** |

**Per world, all the way down** (the per-paint price US$0.039; cold corpus):

| What the ship does at one living world | Paints | US$ |
|---|---|---|
| Arrives (flyby): the orbit master | 1 | 0.039 |
| …plus the 30-day Orbital Survey: one site, region to individual (True and Processed are views of one master) | 1 + 4 = 5 | **0.195** |
| …plus a study year: sites 2 and 3, all four rungs each | 1 + 12 = 13 | **0.507** |
| …plus a lens look before arrival (its record master) | 14 | 0.546 |
| A later visit finds the state changed (industrialised, dead): a new orbit master (an edit) and the children again, only where earned | up to 13 more | up to 0.507 |

The 2b map, the approach, and every True and Processed view are derived and cost nothing.

**The cap (D-200) broke, and D-204 resolved it.** The approved cap is 12 masters a game (8 orbit or edit, 4 record). One surveyed world adds 4 zoom masters, so three surveys fill the cap with zoom paints alone and starve the orbit pictures. *Approved (D-204, OQ7):* a separate pool of **12 zoom masters a game** (three sites down to a creature), on top of the 12. Worst case: 24 masters, US$0.94, 47 % of the US$2.00 ceiling that the voices share. Past the pool, a zoom rung shows its parent's crop at the parent's own resolution, labelled "not yet painted closer: the wider picture, enlarged". That adds no new pixels, so it is honest. It is never another world's zoom master: a place is not "similar" the way a world class is.

**Cross-run sharing (the hit rate).** What is measured so far is loop-lab §4.2, step 0, without traits: 140 living worlds near Sol over 16 seeds gave 60 distinct orbit keys, so a fresh corpus would have hit 57 % of those arrivals. All 2,789 worlds gave 104 keys (96 % hits): the far field's two template stars make its worlds alike. The trait slot (D-194) splits keys further. The biosphere's own 10-bucket key gives 961 kinds over 5,484 worlds, and the picture key uses only 4 of those 10 buckets, so its count lies between 104 and 961. **M0 measures it** (`make loop-views-census`): the distinct orbit and record keys over 200 seeds, and the hit-rate curve when the corpus grows game by game in seed order.

**Seeding the corpus once (a maintainer batch; spend needs Mark's approval, OQ6).**

| Batch | Estimated keys | US$ |
|---|---|---|
| Orbit keys of the near-Sol living worlds (real stars within 100 ly), traits on | 180 to 300 (60 without traits; ×3 to ×5 with them; M0 gives the number) | 7.00 to 11.70 |
| Record keys reachable by a lens look near Sol | about 60 | 2.34 |
| Survey cutouts of the catalogued destination stars within 100 ly | the chart's real stars | 0 |
| Sol's bodies | about 10, real | 0 |
| **Total** | | **about US$9 to 14, once** |

After the seed, a near-Sol arrival should hit the corpus at about 90 % or more. That figure is an estimate: M0's curve replaces it before any batch is approved. The marginal cost of a game then falls to cents.

**Zoom masters are not seeded.** Each orbit key can have at most 3 sites × 4 rungs = 12 zoom keys. Over 180 to 300 near-Sol orbit keys that is 2,160 to 3,600 possible masters, US$84 to 140 if every one were painted. They are painted only when a game earns them, so the spend follows play. M0 adds the zoom keys a 200-seed sweep would earn, under the bots' survey and study choices.

#### 3.8 Zoom masters: keys, sharing and re-keying

```
zoom/2|parent=3f1c…(64 hex)|pw=1024x1024|box=512,300,10|boxv=1|tpl=1|rung=landscape|site=0|kind=heartland|subject=biome:terminator,colour:near-black,realm:land,works:none
```

- **What the key holds** [Q184: rewritten for `zoom/2`]. The key names the whole image-to-image input, so two runs that share a key gave the model the same reference and the same prompt:
  - the parent master's **sha256**, not its key. So the region's parent is the orbit master's blob, the landscape's is the region's, and so on down;
  - `pw`, the parent's size in pixels, and `box`, the crop as integers in the parent's pixels (top-left x, y and side w; §2.6.6);
  - `boxv`, the version of the box rule;
  - `tpl`, the version of the prompt template ("the same place, seen closer; …"). The prompt is a pure function of the key's fields, and its sha256 goes on the index line as `prompt_sha256`, as for every master.

  The reference crop's own sha256 (`ref_sha256`) goes on the index line, not in the key. It is fixed by `parent`, `pw`, `box` and `boxv` through the pinned decoder, and keeping it out of the key means a lookup needs no decoding. `zoomBoxStable` checks that it reproduces. Then come the rung; the site index and its kind (§2.6.5); and the subject's buckets for that rung, from `HindsightView.biosphere.buckets` and `look`:
  - region: biome, colour, realm;
  - landscape: those, plus `works` (none, settled, industrial, ruins, burned, from `life=`);
  - ground: those, plus a gravity bucket (low under 0.8 g, Earth, high over 1.25 g; Design), the largest-size bucket and flight;
  - individual: body plan, a size bucket, gravity, flight, vision, and for minds, sociality.

  One key is one prompt (D-193's rule). Nothing in the key names a seed, a world or a run. The seed picks only *which* of the three sites a survey takes first. *Where* the site lies is the box, computed from the parent's pixels (§2.6.6) [Q184].
- **Placing a cached child** [Q184]. The key and the index line both carry `box` and `pw`, so a child fetched from the corpus is placed on its parent from its own record, and nothing is recomputed. The `view` message's `box` (§5.4) is this box, scaled to the size the parent is drawn at.
- **The old family** [Q184]. `zoom/1` was never issued: M10 and M11 have not started, and no code names it. No master carries it, so `zoom/2` replaces it with no migration. If a `zoom/1` line ever appears in an index, it is kept (old keys stay, D-193's rule) but never looked up, because it has no box to place it by.
- **Re-keying.** When the parent changes, the children's keys change, because the parent's sha256 is in them. This happens when a world industrialises, dies, transcends or fades back (a new orbit key, so a new orbit master, §3.3), when the parent is superseded or rejected (§3.6), or when the prompt schema bumps. Old children stay under their old keys, so an old run replays its pictures. New children are painted lazily, only when a visit earns them again. A child of an edited parent is itself painted as an edit of the old child at the same site and rung ("the same place, now …"). That costs the same as a fresh paint, and it keeps the forest where it was when the lights come on.
- **Sharing.** The rules are the master's (§4, rule 7). Two games that reach the same orbit master, survey the same site index and meet the same subject buckets share every zoom master down the ladder. They are kept in the corpus with `family: zoom` and `parent` on the index line (§3.5). They are uploaded, pinned and published like any master (standing approval).
- **Light age and D-68.** Rungs 6 to 9 are seen from orbit, so their light is seconds old: the world as it is now. Their keys come only from the arrival's `HindsightView`, the same source and the same moment as the orbit master. There is no prefetch: a child is requested only once its orbit time is earned, and its parent is in hand.

### 4. D-68 and light delay: the rules

1. **Views are built only from Views.** `sim/loop/viewbank.ail` is a client module like `picture.ail`. It imports the contract's types and std only (`make loop-firewall`) and is pure and strict-bytecode clean. It never sees the truth.
2. **Every key is built from records.**
   - A record key uses `CandidateView` fields (signals, census quantities) and `lensed`.
   - An orbit key uses `HindsightView.look` and `biosphere`, which exist only after an arrival (D-193, D-194).
   - A map view (2b) uses the light-curve record alone: the truth's coarse surface reaches it only through the record's smoothing and noise.
   - A zoom key uses its parent's sha256, the box computed from the parent's pixels (§2.6.6 [Q184]) and the arrival's `HindsightView`, and is requested only once its orbit time is earned (§3.8). The parent has already been shown, so the box tells the ship nothing new.
   - No request names a key that encodes something the ship has not recorded. A request file, a log or a cache hit would otherwise be a leak channel. So there is **no prefetch of orbit keys before arrival**, which would also cost a paint for every state the world might be in. A record master may be requested in the background as soon as the look's records exist: during the flight back from the focal line.
3. **Every view carries its light's age.** Light leaves the world in Earth year t_emit = t_look − (light age at the lens position). The caption reads "as its light left it, Earth year 3.7 (light 8.3 years old when the ship looked)". A lens look therefore shows the world before it industrialised whenever the light predates industry, and the ship cannot know about any change since.
4. **The best earned rung** for a picked destination is the highest of the following, shown with its age:
   - an orbit view from an earlier visit in this run;
   - the newest lens view;
   - the light-curve map (a look covered its turns);
   - the telescope view (the census has it);
   - the archive's sky (a catalogued star).

   An old orbit view is labelled "in orbit, Earth year 120 · light since then: you are 8 ly away". Nothing is upgraded by guessing. From orbit, the best rung is the deepest one earned at the current site (§2.6.4); the chart's card still shows the orbit view.
5. **A view never shows a feature the records lack.**
   - Night lights only with a `NightLights` record.
   - Haze only with an `IndustrialGas` record.
   - The record master's prompt says "no other feature is asserted".
   - Works, ruins or burned land below orbit only with the arrival's `life=` state; a face only where the biosphere's trait allows one *and* the resolution would show it.
   - So a lens image carries no evidence beyond what the chances already use. The picture and the belief never disagree. The light-curve record adds a turn period and an albedo map, which no belief row reads.
6. **The album** [Q184: rewritten; the earlier text claimed more than replay gives]. There are two layers, and they reproduce different things.
   - **What the sim's replay reproduces: the state and the view keys, not the pixels.** `decodeRun` reads only input lines and skips every other kind (`record.decodeLines`), so the game replays byte for byte from its inputs alone. Every view key is a pure function of the View at a step (§3.1; rule 2), so the replay also reproduces *which keys* each world earned and when. It does not reproduce which blob was shown for a key, whether a stand-in was shown first, when a late paint replaced it, or which derivation drew the pixels. Those depend on the corpus and the service at play time, and the sim never sees them (D-7). A paint, a stand-in or a crop is presentation. It never enters the sim as an input and nothing in the sim reads it (AC12: with pictures and views off the run file is byte-identical).
   - **What makes the album reproducible: the view lines, read by the session rebuild.** Every time a view is shown or replaced, the I/O edge (`loop_play`) writes one line:

     `{"kind":"view","after":n,"world":…,"rung":…,"key":<view key>,"master":<master key>,"sha256":<blob shown>,"via":"corpus|live|nearest|crop|procedural|none","shown":<stand-in's key, if any>,"late":true?,"replaces":<sha256 it replaced>?,"derive":<view_derive version>,"emitted":<Earth year>,"why":…?}`

     A late paint that replaces a stand-in is a second line for the same key, with `late: true` and `replaces` set, written after the input during which it landed. So the order of the lines is the album's history. The consumer is the session rebuild, as for D-193's picture lines today. `loop_play`'s `rebuildWith` puts each `picture` line back after the input it followed, and `session.pictureIn` applies it (a late line goes through `adoptLate`). M6 adds the same for `view` lines: a `ViewRec` read by the rebuild (names proposed, not built), so a rebuilt session shows the same sequence of (key, blob, via, late) and `runText` still equals the run file. The pixels follow from the blob (pins never change, §3.5) and the `derive` version. `view_derive.gd` keeps its earlier versions selectable (Design). If a version is gone, the replay draws with the current one and its caption names both ("derived with v1 in the run; drawn with v2").
   - At an arrival the Hindsight panel reads the album to show the newest far view beside the orbit picture: canon's "what the light said" beside "what you found". AC29 checks the album's replay.
7. **Sharing between runs is content-only.** A key never holds a seed, a world id or a name, so a master shown in another run says nothing about this run's hidden universe. It is the same picture for the same recorded conditions (D-193).

### 5. Screens

[Q184: rewritten; round 1 found the lens caption and the look's cost wrong.] **Derived numbers**, computed from §2 and shown in the Verification log (V27, V33):
- Lalande 21185's lens view, through the Sun's lens 8.3 ly away in the 10-minute hold: 134 px, S/N 5, 95 km a pixel (§2.2.2);
- the look's cost at the Design speed: 60 Earth days and 0.47 kg;
- the telescope's point: 0.0024 of a resolution element;
- the light arithmetic: a look at Earth year 4, 8.3 ly away, so the light left in Earth year −4.3;
- the close rungs' scales and resolutions (§2.6.2, §2.6.3).

**Illustrative numbers:** the chances (life ~62 %, minds <1 %), the record key's hex, the survey's epoch, the Earth year of the look, and the separation from the star (59 mas). The separation depends on the catalogue luminosity the sim holds for the host, which was not checked here: 0.020 L☉ would give about 55 mas. Screens number sites from 1 (site 1 is index 0, the heartland); the keys keep 0 to 2.

#### 5.1 The TUI: a picked destination's card, 60 columns

```
◉ Lalande 21185 · HZ world        8.3 ly · light 8.3 y
VIEWS ▣ sky ● scope ◉ lens ○ approach ○ orbit
      ─────────────────────────────────────────────
▀▀▀▀▀▄▄▄▄▄▀▀▀▀▀▄▄▄▄▀▀▀▀  ◉ the Sun's lens · Earth yr 4
▀▀▄▄▄██████▄▄▄▀▀▀▀▀▀▀▀  134 px · S/N 5 · 95 km/px
▀▄██████████████▄▀▀▀▀▀  light left Earth yr −4.3
▄████████████████▄▀▀▀▀  O₂+CH₄ ▁▃▇ red edge ▂▅
▀██████████████████▀▀▀  reconstructed · Processed
  ▀▀██████████████▀▀▀▀
     ▀▀▀▀▀▀▀▀▀▀▀▀▀
[1-13] pick  [g] lens again  [p] plan  [+-] views
```

#### 5.2 The TUI: 100 columns

```
◉ Lalande 21185 · HZ world · star 2 · 8.3 ly · light 8.3 y · life ~62 % · minds <1 %
VIEWS  ▣ archive sky   ● telescope   ◉ lens   ○ approach   ○ orbit      [+ -] step through views
─────────────────────────────────────────────────────────────────────────────────────────────
▀▀▀▀▀▄▄▄▄▄▀▀▀▀▀▄▄▄▄▀▀▀▀▀▀  ◉ THE LENS  the Sun, Earth year 4 · 60 Earth days · 0.47 kg · 10 min held
▀▀▄▄▄██████▄▄▄▀▀▀▀▀▀▀▀▀▀    earned 134 px across · S/N 5 · about 95 km a pixel
▀▄██████████████▄▀▀▀▀▀▀▀    light left the world in Earth year −4.3: what it shows is that old
▄████████████████▄▀▀▀▀▀▀    records  O₂+CH₄ ▁▃▇ · red edge ▂▅ · nothing else seen
▀██████████████████▀▀▀▀▀    a reconstructed image (Processed): pixels and noise are the look's,
  ▀▀██████████████▀▀▀▀▀▀    the surface is painted · record key 3f1c09a2
     ▀▀▀▀▀▀▀▀▀▀▀▀▀▀
  ▣ archive sky  PanSTARRS 2012 · the star 4.8″/yr since · Earth's survey, not this ship's view
  ● telescope    a point, 0.0024 of a resolution element · 59 mas from its star · coronagraph 40 mas
─────────────────────────────────────────────────────────────────────────────────────────────
▶ GO [p] plan  [y] commit     ◉ LOOK [g] world 2, this star's lens     ✉ ASK [v] Archive
```

The art is the derived lens view baked to 24 × 12 half-block cells (`tools/picture_bake.gd`). Below 30 rows the card shows the `VIEWS` line and the caption only, as D-193's picture does. `+` steps one rung closer and `-` one rung farther (2026-12-17: `v` is now Ask the Archive, `actions.ail`, so the views moved to the map keys; both are free in every phase). An unearned rung is dim (`○`) and says what earns it ("a lens look", "arriving").

#### 5.3 The companion page: the ladder panel

```
┌──────────────────────────────── Lalande 21185 · HZ world ┐
│ [▣ sky] [● scope] [◉ LENS] [○ approach] [○ orbit]        │  ← earned rungs lit; tap to switch
│ ┌───────────────────────────────────────────────┐        │
│ │                                               │        │
│ │      the lens image, 134 px, shown at 536     │        │  ← nearest-neighbour upscale: the
│ │      (each pixel a visible square)            │        │    pixels the look earned stay visible
│ │                                               │        │
│ └───────────────────────────────────────────────┘        │
│ the Sun's lens · Earth year 4 · light left −4.3          │
│ 134 px · S/N 5 · reconstructed (Processed) · painted     │
│ surface, record key 3f1c09a2                             │
│ ▸ provenance: model, seed, parent, licence               │
└──────────────────────────────────────────────────────────┘
```

On the phone the bar's thumbnail is the best earned rung, and a tap opens the ladder. At an arrival the approach plays as four frames (7, 25, 127, 1,024 px) in about two seconds, then settles on the orbit picture. "What the light said" (the newest far view) stays as a small inset in a corner. The message is D-195's OSC with a new kind, `{"v":1,"kind":"view","rung":"lens","key":…,"name":…,"label":…,"earned":"134 px · S/N 5","emitted":-4.3,"src":"<view16>.web.jpg"}`. A page that does not know `view` ignores it, so old pages keep working. [Q184: 134 px, the 10-minute hold's count (§2.2.2). Upscaling uses a whole multiple, 4 × 134 = 536, so every earned pixel is the same size.]

#### 5.4 The light-curve map and the rungs below orbit (2026-12-17)

Visual first (standing order 2026-10-28): each rung is a picture or a diagram, with one caption line and its label. Words come last.

**The TUI, 60 columns: the map on a destination's card.** The 8 slices are 8 cells of grey, each with its error as a dither. The turn period, the S/N and the turns are on the caption line. [Q184: the example was Barnard's Star. By §2.5's own rule it earns no map, because its habitable zone lies inside the coronagraph's inner working angle (V34). The example is now Lalande 21185 at 8.3 ly. Its one-hour S/N is about 32 (interpolated from §2.5's table), so 2.4 turns would reach S/N 50 per point and the floor of 3 binds. That the world is locked is illustrative.]

```
◉ Lalande 21185 · HZ world            8.3 ly · light 8.3 y
VIEWS ▣ sky ● scope ◑ MAP ○ lens ○ approach ○ orbit
MAP  ▕▒▓██▓▒░░▏ day side, terminator to terminator
     locked · 3 orbits · S/N 50/h · Processed
     the world's brightness as it turned, as a map
[1-13] pick  [g] lens look  [p] plan  [+-] views
```

**The TUI, 60 columns: in orbit.** After the survey, `+` and `-` walk down and up the ladder. The art is the rung's derived view, baked to 24 × 12 half-block cells as the orbit picture is. The `VIEWS` line splits at the orbit mark, so 48 columns still show which rungs are earned:

```
◉ Barnard's Star · HZ world · in orbit · day 12 of 30
VIEWS ▣●○○○● │ ◈ region ◈ land ◈ GROUND ○ life
▀▀▄▄▄██▓▓▒▒▓██▄▄▀▀▀▀▀▀▀▀  ◈ GROUND · site 1, heartland
▄██▓▒▒░░▒▓██▓▓▒▒▓██▄▀▀▀  100 m · 9.8 cm a pixel
███▓▒░  ░▒▓██▓▒░░▒▓██▄▀  resolves 8 cm (True)
▀▀██▓▒▒▓██▓▒▒░░▒▓█▀▀▀▀  painted, generated
○ life: a creature in frame by day 30
[+] closer [-] wider  [z] study a year  [p] plan
```

**The individual rung, True and Processed.** Both are earned together (§2.6.3). `+` from True goes to Processed, and the label changes with the picture:

```
◈ LIFE · site 1 · one two-sided walker, ~2.7 m
  TRUE  8.1 cm a resolution element · 33 tall
  [+] Processed: 64 short exposures, 6.7 cm · 40 tall
```

**The companion page.** The ladder panel (§5.3) gains a second row of rungs below the orbit. On each picture a small square marks where the next rung looks, and a tap on the square zooms in, as on a map. The bar's buttons send `+` and `-`, from the same items the footer is drawn from (`screens.barItems`), so a tap and a key cannot disagree.

```
┌──────────────────────────────────── Barnard's Star · in orbit ┐
│ far:   [▣] [●] [○ map] [○ lens] [○ approach]                │
│ close: [● orbit] [◈ region] [◈ land] [◈ GROUND] [○ life]    │ ← tap a rung; − / + buttons
│ ┌───────────────────────────────────────────────┐           │
│ │   the ground at 100 m, shown at 512           │           │
│ │        ┌─┐  ← where "life" will look (tap)    │           │
│ │        └─┘                                    │           │
│ └───────────────────────────────────────────────┘           │
│ site 1 · heartland · 9.8 cm a pixel · resolves 8 cm (True)  │
│ painted, generated · from the landscape above it            │
└─────────────────────────────────────────────────────────────┘
```

**While a picture is pending.** The page already shows "focusing the telescope on …" while a world's picture is on its way. The `bar` message's `waiting` field carries the world's name, and `companion.js`'s `focusing(name)` shows it in the frame and the subtitle (play branch `f54579aa`). The closer rungs reuse it, with the rung and the site in the name, so nothing new is needed on the page:
- "focusing the telescope on Barnard's Star · the twilight band, 1,000 km…"
- "… · 10 km of forest…"
- "… · the ground, 100 m…"
- "… · waiting for something to move…" (the individual rung, before a subject is in frame)

The terminal shows the same words on the message line. The game never waits for the picture: a key goes to the game as usual (M1's protocol). A late picture is adopted at the tick it lands, and the panel updates in place.

**The messages.** D-195's `view` kind gains:
- the rungs `map`, `region`, `landscape`, `ground` and `individual`;
- `site` and `kind`;
- `mode` (`true` or `processed`) for the individual;
- `box`, the child's square in the parent's pixels, so the page can draw the tap target. [Q184] It is the `box` of the child's `zoom/2` key and index line (§3.8), so a child fetched from the corpus carries its own placement. The page scales it by the drawn size over `pw`: the individual's 111 px square on a 1,024 px ground master is drawn about 56 px wide at 512.

An old page ignores fields it does not know.

[Q184] In the two in-orbit mock-ups the map's mark is `○`, not earned: Barnard's Star's habitable zone lies inside the inner working angle (§2.5). The close rungs' figures (9.8 cm a pixel, 8 cm True, 33 and 40 elements tall, 6.7 cm Processed) are §2.6.2's and §2.6.3's for 1,000 km.

### 6. Building blocks

| Piece | Where | Pure? |
|---|---|---|
| Pixel counts, penalty, times (OB-218..OB-223) | `sunholo/observe` 0.9.0 `imaging` | yes, package |
| Rungs, record keys, view keys, best rung, captions, light age | `sim/loop/viewbank.ail` (client module) | yes, strict |
| The paint protocol: in flight, adoption, reasons | `sim/tools/loop_play.ail` (I/O edge) | no (tool) |
| Derivation: downsample, SGL blur, noise, bands | `tools/view_derive.gd` (Godot headless) | deterministic |
| Survey cutouts: proper motion to epoch, hips2fits, pins, credits | `tools/view_survey.sh` (curl glue; the epoch maths in AILANG) | glue |
| Index, publish, adopt orphans | `tools/picture_assets.sh` (extended), `make views-adopt` | glue |
| The companion's ladder | `tools/play/companion/companion.js` | page |
| Light-curve photometry, kernel, ground resolution, pixel scale, drag (OB-224..OB-228) | `sunholo/observe` 0.9.0 `imaging` and `survey` | yes, package |
| The hidden coarse surface (8 × 3 albedos, domain `geo`) and the light-curve record | `sim/loop/truth.ail`, `sim/evidence.ail` (the record type in the contract) | yes, strict |
| Zoom keys, sites, orbit-time earning, subjects, best rung in orbit | `sim/loop/viewbank.ail` | yes, strict |
| Zoom paints: parent crop as `inlineData`, the consistency check, the zoom pool | `sim/tools/loop_play.ail`, `ai/` (world kind, as era edits), `tools/view_zoom_check.gd` | no (tool) |
| True and Processed blur and resampling for rungs 8 and 9 | `tools/view_derive.gd` | deterministic |
| [Q184] The zoom box (§2.6.6, `boxv`) and the reference crop with its `ref_sha256` | `tools/view_derive.gd` (integer arithmetic, the pinned Godot) | deterministic |
| [Q184] The album's `view` lines, and putting them back when a session is rebuilt (§4, rule 6) | `sim/tools/loop_play.ail` and `sim/loop/session.ail`, following D-193's picture lines | no (tool); never a sim input |
| [Q184] `holdYears` on `LensLook` and `LensedView`, and the lens view's pixel count from it (§2.2.2) | `sim/loop/state.ail`, `sim/loop/types.ail` (the contract), `sim/loop/viewbank.ail` | yes, strict |

### 7. Later: Landing and contact through the wall (a pointer, not a design)

Mark asked for "if we 'land' a full detailed landscape" (2026-12-17), and then whether the bubble ship itself can land. It can, in principle; there is no lander. Landing stays **out of scope** here, as it was (D-194 keys landings and portraits apart from this bank). It needs its own design doc, "Landing and contact through the wall", now being written on branch `design/landing-contact` (D-203: the bubble as a weapon, landing, ground views, being seen). It builds on galactic-web §5 ("Landing: the limit of intimacy", D-190; stapledons-design PR #68, open). That doc must decide:

1. **The cost of raising m_eff.** The bubble displaces 4.19 × 10⁶ m³, about 5,131 t of Earth-like sea-level air (1.225 kg/m³). At m_eff 1 kg (D-69) it floats near 105 km (galactic-web §5.2). To rest on the ground, m_eff must exceed the air it displaces. Even the ship's true contents (about 200 t) float about 24 km up on an Earth-like world, so only thin-aired worlds allow a touchdown at that mass. D-203 has since ruled that m_eff changes only at rest in the local frame, at no cost; every cost comes through the boost. How far it may be raised is left to the landing design (galactic-web §5.6 question 1, OQ-W4).
2. **The ground views, rung 10, and the eye-level altitude of §2.6.7.** A full landscape seen through the wall at eye level, with individuals close enough for faces where a species has them. It would be the species-portrait key's first real use (D-194), under this bank's caching rules (a `land/1` family keyed by the parent ground master).
3. **Being seen.** Light crosses both ways (higgs-bubble §2 property 1), so the locals see the crew and the ship as long as it is there. A pocket floating 24 km up is 0.48° across, the size of the full Moon (galactic-web §5.2). What a pre-technological or technological people makes of it is the contact design's, not this bank's.
4. **The dark options** (Mark, 2026-12-17: "perhaps this is another 'dark' gameplay element"), each with its physics:
   - *A relativistic impact.* The pocket brings (γ − 1) m_eff c²: **6.35 × 10¹⁹ J** for 1 kg at γ 707.107 (HB-18), about 15 Gt of TNT. It cannot "fly right through the planet". The wall shoves aside whatever it meets (the mirror force of higgs-bubble §5, ρ γ²β² c² A), and a 1 kg pocket loses its speed in the upper air. Spike: 1/γ grows by A/m_eff times the air column swept, so it is down to γ ≈ 2 after 0.5 m_eff/A = 1.6 × 10⁻⁵ kg of air per m². An Earth twin has far more than that above 100 km (about 3 × 10⁻³ kg/m²). The whole energy is released high in the air as an airburst, unless m_eff is raised first. This needs a check value before anyone relies on it.
   - *The drive as a weapon.* Hovering takes P = m_eff g c (higgs-bubble §10): **2.94 GW per kg at 1 g**, as a beam aimed at the ground. The rule "the drive must never fire towards them" (galactic-web §5.2) applies at every inhabited world, landing or not.
   - *Crushing.* The wall pushes matter aside, so whatever lies under the 200 m sphere as it settles is crushed or shoved away: forest, a herd, a town.
5. **How the interworld web reacts** (D-191). A landing, an impact or a beam is seen by that world at once, and by every other world only as its light arrives, years to centuries later. The galactic-web model must say what each of them makes of it, and when.
6. **Heat and wind.** Daylight overheats a landed ship, and holding station against wind costs tens of kilograms a day (galactic-web §5.2, §5.5).

## Acceptance criteria

Every row names its command. None of these is run before approval.

| # | Criterion | Command |
|---|---|---|
| AC1 | OB-218..OB-223 hold to 4 significant figures in AILANG, VM = interpreter, and the package passes its quality gate | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC2 | The sim pins observe 0.9.0, and the loop's strict and parity checks stay green | `make loop-test loop-parity` (the kernel's strict-VM entries run inside `loop-test`) |
| AC3 | `viewbank.ail` imports only the contract and std, and is strict-bytecode clean | `make loop-firewall` and `make loop-test` (its `--strict-bytecode` entries) |
| AC4 | No view or request key changes when only hidden truth changes: two universes with the same records give byte-identical record keys, and orbit keys exist only after arrival | `make loop-test` named check `viewKeysFromRecords` |
| AC5 | The best rung follows the records: none before a census, sky for a catalogued star, scope after the census, lens after a look, orbit after arrival | `make loop-test` `viewBestRung` |
| AC6 | Every view's caption carries the Earth year its light left, equal to the look's year minus the light age | `make loop-test` `viewLightAge` |
| AC7 | A record master's prompt never names lights or haze without the matching record | `make loop-test` `recordPromptHonest` |
| AC8 | **The bug:** a scripted game whose key arrives mid-paint gets the picture adopted late (`via: live`, `late: true`), passes the key to the game, and records a reason for every `none` | `make loop-views-test` case `lateAdopt` (stub service, never live) |
| AC9 | `make views-adopt RUN=…` adds an orphaned answer to `local.ndjson` with its key, prompt sha256 and cost; run on a fixture `.voices` dir | `make loop-views-test` case `adoptOrphan` |
| AC10 | Derivation is deterministic: the same blob and view key give identical bytes twice, and the pixel count equals OB-221's for the look's recorded hold (`holdYears`; 134 px for an Earth twin 8.3 ly behind the Sun in 10 minutes, 648 in 90 days; [Q184]) | `make loop-views-test` case `deriveStable` |
| AC11 | Every survey and real blob in the index has `licence`, `credit`, `url`, `epoch`, and DSS2 blobs are refused outside dev mode | `sh tools/picture_assets.sh verify-licences` |
| AC12 | Pictures and views off: the inputs, screens and run file are byte-identical to before (AC15 extended) | `make loop-views-test` case `off` and `make play-replay` |
| AC13 | The 60- and 100-column cards render without clipping from 48 to 160 columns | `make loop-test` `viewCardWidths` |
| AC14 | The companion page shows a `view` message and ignores unknown kinds | `make companion-test` case `viewLadder` |
| AC15 | M0's census is written: distinct orbit and record keys over 200 seeds, and the hit-rate curve | `make loop-views-census VIEWS_SEEDS=200` |
| AC16 | Publishing keeps the pins append-only: no `SHA256SUMS` line is removed or changed, and the secret guard runs first | `sh tools/picture_assets.sh publish` dry run, `git diff --stat data/pictures/SHA256SUMS` |
| AC17 | OB-224..OB-228 hold to 4 significant figures, VM = interpreter: OB-224 S/N in 1 h 67.89 (4 ly) and 12.17 (20 ly), turns to S/N 50 0.5425 and 16.88; OB-225 FWHM 76.84° (57°), 67.20° (77°), 60.00° (90°); OB-226 2.684 and 6.710 cm, combined with 4.6 cm 5.326 and 8.135 cm; OB-227 976.6 m, 9.766 m, 9.766 cm at 1,024 px; OB-228 1.492 × 10⁻³ kg a day at 400 km, 1.742 × 10⁻⁶ at 1,000 km | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC18 | Rung 2b is earned by turns: an Earth twin with a 24 h day at 4 ly records a light curve after a 3-day look; at 20 ly after a 17-day look but not a 10-day one; a cruise look never; a locked world after the same number of orbits; [Q184] never when the recorded separation is inside the inner working angle (39.8 mas) | `make loop-test` named check `lightCurveEarned` |
| AC19 | The light-curve record changes no belief: the posterior with and without it is byte-identical; two universes with the same records give the same map view key; the hidden surface never reaches a View except through the record | `make loop-test` `lightCurveNoBelief` and `make loop-firewall` |
| AC20 | Zoom keys come only from the arrival's `HindsightView`, the parent master's sha256 and the box (given as an argument; [Q184]): none exists before arrival or before its orbit time, none descends from a `nearest` stand-in, a changed parent changes every child key, and [Q184] a changed `box`, `boxv` or `tpl` changes the key; the prompt is a pure function of the key | `make loop-test` `zoomKeys` |
| AC21 | Rungs 6 to 9 are earned at 1, 4, 10 and 30 days in orbit at the first site; a flyby earns none; a study year (or a year's wait) opens sites 2 and 3; a sterile world has no rung 9 | `make loop-test` `zoomEarned` |
| AC22 | A True or Processed view is never sharper than its label: its pixel count is the field over half the resolution (270 and 328 px for an 11 m field from 1,000 km) and its blur FWHM equals the labelled resolution | `make loop-views-test` case `individualNeverSharper` |
| AC23 | Image-to-image consistency: a child downsampled to its parent's crop matches it within ΔE76 ≤ 12 and luminance correlation ≥ 0.6 on the fixtures; a failing fixture is rejected and repainted once, then shown labelled | `make loop-views-test` case `zoomConsistent` (stub service, never live) |
| AC24 | The zoom pool (D-204): the 13th zoom paint of a game is not requested, the parent's crop is shown with its label, and the orbit and record cap of 12 is untouched | `make loop-views-test` case `zoomCapPool` |
| AC25 | Screens: the map band and the close rungs render without clipping from 48 to 160 columns; `+` and `-` move along the ladder; the companion shows the rungs below orbit, the tap box, both modes of rung 9, and "focusing the telescope on …" with the rung while a zoom is pending | `make loop-test` `viewCardWidths` and `make companion-test` case `viewZoom` |
| AC26 | The altitude card (D-204, D-21): after the 30-day survey is chosen, the card lists 1,000 km, 400 km and the float with resolution, a 2.7 m creature's True and Processed size, mass, beam and visibility bound before the key; `1` `2` `3` switch, `y` takes; the pick is recorded and replays byte for byte; a run without the card's header field replays at 1,000 km | `make loop-test` named check `altitudeCard` and `make play-replay` |
| AC27 | OB-229..OB-232 hold to 4 significant figures (float density 2.387 × 10⁻⁷ kg/m³; de-orbit 241.3 m/s and 8.049 × 10⁻⁷ kg from 1,000 km; holding against 50 m/s 5.404 × 10⁻³ kg a day; at the float 4.654 cm True and 57.81 elements) | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC28 | [Q184] The zoom box is stable and placed from the record. On the parent fixtures each site kind gives the same box twice, equal to the fixture's recorded box, and the reference crop hashes to the recorded `ref_sha256`. A child fetched from the corpus is placed at its index line's `box` with no recomputation, and a `zoom/1` line is never looked up | `make loop-views-test` case `zoomBoxStable` (stub service, never live) |
| AC29 | [Q184] The album replays from the run file. A scripted game in which a stand-in is shown and then replaced by a late paint writes two `view` lines for the key (the second with `late` and `replaces`). A session rebuilt from the run file alone, offline, shows the same sequence of (key, sha256, via, late) and reproduces the run file byte for byte. Deleting every `view` line leaves the game's replay unchanged (`replayDigest` equal) | `make loop-views-test` case `albumReplay` and `make play-replay` |

## Sub-milestones and estimates

| M | What | LOC | Time | Depends on |
|---|---|---|---|---|
| **M0** | Census: extend `sim/tools/loop_pictures.ail` with traits and record keys; the hit-rate curve over 200 seeds (a finding, not a gate) | 150–250 | 60 min | none |
| **M1** | The paint protocol (fixes §0): in flight without blocking; keys go to the game; late adoption at each tick and at session start; reasons on every `none`; `make views-adopt`; fetch the shared corpus when empty | 250–350 | 90 min | none; can land first |
| **M2** | [Split 2026-12-18 to loop-view-bank-imaging.md, observe 0.10.0] `sunholo/observe` 0.9.0 `imaging`: OB-218..OB-223, and the extension's OB-224..OB-232, with tests and CHANGELOG, `ailang pkg quality`, publish; the sim pins it (AC1, AC2, AC17, AC27) | 300–420 | 90 min | none |
| **M3** | `sim/loop/viewbank.ail`: rungs, record keys, view keys, best rung, light-age captions; [Q184] `holdYears` on `LensLook` and `LensedView`, and the lens view's pixels from it (§2.2.2); `loop-test` checks AC4 to AC7 | 300–400 | 90 min | M2 |
| **M4** | `tools/view_derive.gd`: downsample, SGL blur, seeded noise, band luminance, approach frames; bakes; `deriveStable` | 200–300 | 75 min | M3 |
| **M5** | The survey rung: `tools/view_survey.sh` (proper motion to epoch in AILANG, hips2fits, pins, credits); licences in the index; `verify-licences` | 200–300 | 75 min | M3 |
| **M6** | Screens: the card's `VIEWS` line and art at 48 to 160 columns; `+` and `-`; the companion's `view` kind and ladder; [Q184] the album's `view` lines and their rebuild (§4, rule 6; AC29) | 300–400 (+50–80 for the album) | 90 min | M3, M4 |
| **M7** | Record masters and era edits: the record prompt, edit requests with `parent`, `supersedes` and `rejected` lines, the per-game cap of 12 | 200–300 | 90 min | M1, M3 |
| **M8** | Sol's bodies: real NASA masters with provenance; Earth's future states as edits of the real Earth | 100–150 | 60 min | M5, M7 |
| **M9** | Rung 2b, the light-curve map: the hidden coarse surface (domain `geo`), `LightCurveRecord` from rest looks that cover the turns, `turn=` in the record key, the map view (AC18, AC19) | 300–400 | 90 min | M2, M3 |
| **M10** | Rungs 6 to 9, pure: zoom keys and sites, orbit-time earning, subjects from `HindsightView`, best rung in orbit; the altitude card and its prices (D-204: 1,000 km, 400 km, the float), recorded and replayed (AC20, AC21, AC26) | 250–350 | 90 min | M2, M3 |
| **M11** | Zoom paints: the parent's crop as reference, [Q184] chosen by the box rule (§2.6.6) and kept with its `ref_sha256`, placed from the index line; the consistency check and one repaint, the zoom pool and its labelled fallback, re-keying on a changed parent; True and Processed derivations (AC22 to AC24, AC28) | 300–450 (+80–120 for the box) | 90 min | M1, M4, M7, M10 |
| **M12** | Screens for 2b and rungs 6 to 9: the map band, the split `VIEWS` line, `+` and `-`, the companion's close row, tap box and focusing text (AC25) | 250–400 | 90 min | M6, M9, M11 |

Order: M1 first (the bug costs money today), then M0 and M2 in parallel, then M3, then M4, M5 and M7, then M6 and M8. The extension follows M2 and M3: M9 and M10 in parallel, then M11, then M12. Each milestone merges on the fast tier and its targeted gates (CLAUDE.md, 2026-11-03). The visible ones (M6, M8, M12) also need Mark's OK in play. M0's census adds the zoom keys a 200-seed sweep would earn.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| A painted master reads as real | Every label says "generated" or "painted surface". Lens views are labelled Processed. Survey views name the survey and its epoch |
| Licence drift (DSS2, ESA share-alike) | A per-blob licence field; `verify-licences` refuses unknown or non-commercial licences outside dev mode (OQ1) |
| The record master contradicts the orbit picture (other continents) | Accepted and labelled. The two are different looks at different times. OQ3 offers lineage if Mark wants continuity |
| The corpus grows without bound | One paint per key ever. Survey cutouts are 100 to 300 KB, fetched lazily. Derived views are never uploaded |
| Spend surprises | The game ceiling and the cap stay authoritative. A seeding batch only after M0's numbers and Mark's OK |
| Non-determinism in derivation (GPU, float) | CPU image ops only, with noise seeded from the view key; `deriveStable` |
| hips2fits is down or rate-limited | Survey blobs are pinned in our bucket after the first fetch, so play never calls CDS |
| A 100× zoom step loses the parent's coastline or colour | The parent's crop is the reference; `zoomConsistent` rejects and repaints once, then labels; OQ15 offers 10× steps |
| A close picture shows more than physics allows (a face, writing, fine texture) | The 1 cm masters are never shown at full resolution; True and Processed are derived at the labelled resolution (AC22); the prompt names a face only where the trait allows one |
| Zoom paints crowd out orbit pictures | A separate zoom pool (D-204); the orbit and record cap of 12 is untouched (AC24) |
| The light-curve map and the painted continents disagree at arrival | Accepted and labelled: one is "what the light said", the other is painted (OQ14) |
| [Q184] A mock-up's number drifts from the physics (round 1 found a 90-day pixel count and a pre-D-200 cost on the lens card) | §5 lists which numbers are derived and which are illustrative; every derived one has its arithmetic in the Verification log; AC10 pins the lens count to OB-221 at the recorded hold |
| [Q184] A new JPEG decoder moves a zoom box | `zoomBoxStable` (AC28) fails on the fixtures, and the fix is a `boxv` bump. A moved box only misses the cache and repaints; it never places a child wrongly, because the box is in the key |

## Open questions (for Mark)

| # | Question | Recommendation |
|---|---|---|
| OQ1 | **DSS2 licence.** It is the prettiest all-sky survey, but commercial use is prohibited without permission (Caltech and UKSTU/AAO hold the plates). | Ship PanSTARRS north of −30° and 2MASS elsewhere. Keep DSS2 for dev and attended play. Ask STScI and Caltech for permission only if the survey rung earns its place in play |
| OQ2 | **The hole's lens gives one pixel as built.** The 90-day fall puts the ship 2.7 AU behind the hole, where an Earth 100 ly away images inside the 10 m mirror. | Add a second hole look, hovering about 600 AU out (observe 0.6.0 hover, D-196): 122 to 3,045 px in a 90-day hold (a shorter hold earns fewer wherever the S/N binds, §2.2.2; [Q184]), no corona, 1.3 m/s of hover. Keep the fall as the spectrum and radio look |
| OQ3 | **Lineage.** Should a world class's eras share continents (edits), or should each key be painted fresh? | Edits. Same price, and canon's time layers read far better when the same continents go dark |
| OQ4 | **Eras within a state** (early or late industry, fresh or overgrown ruins). | Not yet. Add an `era=` bucket only when the sim exposes a quantity for it (`techno.lightsContrast` level, CF4 PAL, years since the end) and a record can see it |
| OQ5 | **The lens view's colour.** An RGB master carries no 1 µm band. | Grey luminance in the look's band, labelled Processed. Offer false colour from three bands only once a look integrates three bands (n falls by 3^(1/6), 17 %) |
| OQ6 | **The seeding batch.** About US$9 to 14, once, to fill the near-Sol corpus. | Approve after M0 measures the key counts and the hit-rate curve |
| OQ7 | **The cap.** 8 orbit paints a game today. *Revisited 2026-12-17:* the rungs below orbit break the 12 approved with D-200 (4 paints per surveyed site). | **Resolved (D-204): approved.** 12 masters (8 orbit or edit, 4 record), plus a separate pool of 12 zoom masters: at most US$0.94, 47 % of the US$2.00 ceiling shared with the voices. Past the pool, the parent's crop, labelled (§3.7) |
| OQ8 | **Synthesised far-field stars.** No real sky exists behind them. | No survey rung. Their best far rung is the telescope's diagram |
| OQ9 | **The canon fix.** signals-and-instruments §4.4's "0.65 km across" is a radius. | *Closed:* stapledons-design PR #71, merged 2026-12-16 |
| OQ10 | **The survey orbit.** The game has none; at m_eff 1 kg the 200 m bubble feels air drag far up (§2.6.1). | **Resolved (D-204, D-205): several altitudes are offered**, not one: 1,000 km (the default), 400 km, the buoyant float and ground level through the landing design, each bound on the survey card (§2.6.7). The recommendation was: 1,000 km (Design): under a milligram a year, no gigawatt beam in their sky; True 8.1 cm. Do not offer the 400 km low orbit yet (Processed 2.7 cm, a 1.7 m creature 63 elements tall, at 1.5 g a day and a 1.55 GW beam along the track); revisit if the creatures look too small in play |
| OQ11 | **Ever show the 1 cm painted creature?** It is sharper than any instrument. | **Resolved (D-205): accepted as recommended.** No. True and Processed only (standing order 2026-10-30). A face is for the portrait key and a landing (§7) |
| OQ12 | **A hidden coarse surface in the truth** (8 × 3 albedos, from the biosphere's water class and ocean fraction). Rung 2b needs it, since the truth has no geography today. | **Resolved (D-205): accepted as recommended.** Yes, in M9: pure, keyed, and seen only through the light-curve record |
| OQ13 | **Latitude in the map** (Kawahara & Fujii's spin–orbit tomography, an 8 × 3 map after a whole orbit). | **Resolved (D-205): accepted as recommended.** Later, after M9 plays; the photons are there, and the binding costs are a year's wait and clouds |
| OQ14 | **Should the orbit picture follow the light-curve map** (a continent where the map is bright)? | **Resolved (D-205): accepted as recommended.** Not now. It would split orbit keys by map pattern and multiply paints. Show them side by side, labelled |
| OQ15 | **Zoom steps.** 1,000 km → 10 km → 100 m is 100× a step. | **Resolved (D-205): accepted as recommended.** Ship the four rungs; add 10× intermediate rungs (100 km, 1 km, 10 m) only if continuity suffers in play (it doubles the paints) |
| OQ16 | **Sites per world.** Three (heartland, edge, their works or a contrast), with the seed picking the first. | **Resolved (D-205): accepted as recommended.** Three. More sites mean more paints and more cross-run variety; revisit after M0's census |
| OQ17 | [Q184] **A longer hold for the lens picture?** A look holds only as long as its readings need: 10 minutes at the Sun. That earns 134 px for a world 8.3 ly away. Holding the full 90 days would earn 648, for 90 more days on both clocks and no extra mass at a star (§2.2.2). | Not in M3 to M6. The picture follows the hold the readings need, so the bank adds no new choice (gate 7). If the 10-minute pictures read too poorly in play, offer an "image hold" on the look's card, with both pixel counts and the days bound before the key (D-21). That would be a kernel change, played in the terminal first |

## Deliverables

- This document. Only the check values (§2.2) are proposed now. Nothing is built until Mark approves.
- On approval: the nine milestones above, a sprint plan (`sprint-planner`), and the package rows in `sunholo/observe` 0.9.0.
- 2026-12-17 extension (approved): milestones M9 to M12 and rows OB-224..OB-228 in the same 0.9.0 release. The landing is a pointer only (§7).

## Open quorum objections (round 2, mission iteration 184)

Round 2 (2026-12-18, after the [Q184] revision) BLOCKED. GLM 5.4 and Kimi K3.1 were unreachable, so Gemini 4 Neon sat as reserve beside Astra. Both objections sit outside M2, which is split out to [loop-view-bank-imaging.md](loop-view-bank-imaging.md) (`sunholo/observe` 0.10.0, queue row LL-4). M3 onward cannot start until these are answered. Verbatim:

- **codex:gpt-6.3-astra:** "§4 rule 6 claims input-only replay reproduces every view key, but §3.8 makes zoom keys depend on the parent blob's SHA256 and a crop computed from its decoded pixels. Neither is determined by the simulation View. Superseding a parent master changes the zoom key for an identical input replay."
- **gemini-4-neon:** "§2.6.7, M10, and AC26 violate Minimal Frozen Core and directly contradict the doc's own Decision Quality claim ('The bank is presentation, so it adds no new choice', repeated in OQ17) and AC12 ('Pictures and views off: the inputs, screens and run file are byte-identical to before'). Injecting a mandatory recorded interactive altitude picker (1/2/3/y after Orbital Survey) with real ship fuel expenditure (up to 45 g at 400 km; ~25 mg plus 5.4 g/day at the 105 km float) and an undefined run-file header field ('a run without the card's header field replays at 1,000 km') mutates the core simulation loop, yet §6 (Building blocks) omits every core module it touches (step.ail, state.ail, record.ail, actions.ail, CONTRACT.md, and OB-229..OB-232), specifies neither the header field nor the input encoding, and provides no conflict-surface analysis against surveyDilemma, stopoverDilemma, or play-replay."

Artifacts: `loop-view-bank-2026-12-18T00-42-15Z.json` (round 1), `loop-view-bank-2026-12-18T00-55-33Z.json` (round 2).

## Verification log

| # | What was checked | How |
|---|---|---|
| V1 | The §0 timeline | `stat -f "%SB \| %Sm" -t %H:%M:%S` on the run's `.voices` files, `data/raw/media` and `data/raw/pictures` in the play clone (read-only), 2026-12-16 |
| V2 | The code paths behind `via: none` | `sim/tools/loop_play.ail` `resolvePicture`, `paint`, `pollPicture`, `waitBaked`, `paintPolls`; `sim/loop/session.ail` `paintRefusal`, `picJson`; `tools/loop_voices.sh`'s baker loop; at `ee659bd0` |
| V3 | The 10 m aperture, 1 µm, 1.05 R☉ | `sim/loop/lens.ail` |
| V4 | OB-197/198 reproduced (1.2385, 31.674 per root second) before use | spike against `observe` 0.6.0 `coronaLimitedSnrPerRootS` |
| V5 | Eq. 18 and Eq. 20, Fig. 4 (128 × 128, ~0.85 y) and Fig. 5 (512 × 512, 2 m, ~1.7 y) | Toth & Turyshev 2021, arXiv:2012.05477v2, pp. 7–10, opened 2026-12-16 |
| V6 | "A 1-m telescope … can image an exoplanet at 30 pc with 10-kilometer resolution" | Turyshev et al. 2020, NIAC Phase II report, arXiv:2002.11871, abstract |
| V7 | hips2fits parameters and its acknowledgement | alasky.cds.unistra.fr/hips-image-services/hips2fits, 2026-12-16 |
| V8 | DSS commercial restriction; SDSS, NASA, ESA, 2MASS, PS1 terms | STScI DSS copyright pages; sdss.org image use policy; nasa.gov images and media guidelines; esa.int copyright notice; IPAC 2MASS acknowledgement; MAST PS1 pages (search, 2026-12-16; PS1 and 2MASS image terms to confirm) |
| V9 | Canon: no picture from light-years away; lens product never a beauty shot; time layers | stapledons-design `37f233d` `features/next/living-worlds.md` §1, §2, acceptance 3 and 5 |
| V10 | The 0.65 km figure is a radius | `observe` 0.5.0 CHANGELOG (OB-201), against signals-and-instruments §4.4 |
| V11 | Cowan et al. 2009: the observations (two 24 h days, phase 57° and 77°, hourly points, ~0.1 % error), 15–30 % diurnal swings, 7- and 9-slice fits, kernel FWHM 76° and 67°, ~60° longitudinal resolution, robust to 2–3 % errors, 2 % in 1 h at 10 pc with a 16 m | arXiv:0905.3742 PDF, text extracted and read, 2026-12-17 |
| V12 | Kawahara & Fujii 2010: 1.1 m (O3), a year of 24/23 h exposures folded over 14 days, 23 × 9 pixels, per-epoch S/N 3.3–4.9 (5 pc) and 0.83–1.3 (10 pc), cloudless, "within 5 pc" | arXiv:1004.5152v2 PDF, text extracted and read, 2026-12-17 |
| V13 | Fried 1966: the long-exposure limit looking down is about 4.6 cm on the ground, constant with height | JOSA 56, 1380, the abstract only (via the OSA listing), 2026-12-17; full text not opened |
| V14 | Reconstruction-based super-resolution is "very limited in practice" | Lin & Shum 2004, IEEE PAMI 26(1) 83–97, abstract; numerical magnification limits not verified |
| V15 | WorldView-3: 31 cm panchromatic from 617 km; 35,000-pixel panchromatic array | ESA EO Gateway mission pages (search results), 2026-12-17; its aperture not verified, so not used |
| V16 | OB-224..OB-228 values and the §2.5 and §2.6 tables | Python spike (oracle role, scratch only, untracked), which first reproduced OB-3 (1.157 × 10⁻¹⁰), OB-10 (2.215 × 10⁻³ s⁻¹) and OB-15 (20.68 h) with the reference instrument and zodi; densities from the US Standard Atmosphere 1976 (not opened) |
| V17 | The highest OB id in use is OB-217 | `observe` 0.8.0 source and tests (`belief_test.ail` OB-214..OB-217, `survey_test.ail` OB-210..OB-213) in the registry cache; stapledons-design main `b5efb7a` `physics/observation.md` (to OB-150); `git grep` in this repo, 2026-12-17 |
| V18 | The census look credits every target with the whole look; the stop look is 30 days and the cruise look 1 hour; the census band is 0.551 ± 0.044 µm | `sim/evidence.ail` `observeTargetAtRest`, `observeTarget`; `sim/data/detect.ail` `shipSuite`, `referenceTelescope` |
| V19 | The survey card: flyby (0 d) and the Orbital Survey (30 d, 0.082 ship years); study `z` a year | `sim/loop/step.ail` `surveyDilemma`, `survey`; `sim/strategy_decisions.ail` `stopoverDilemma`; CONTRACT.md phases |
| V20 | `v` is Ask the Archive; `+`, `-` are free | `sim/loop/actions.ail:1041`, `sim/loop/tui.ail:218`, a grep of `tui.ail` and `actions.ail` |
| V21 | The focusing placeholder | `tools/play/companion/companion.js` `focusing(name)`; `sim/tools/loop_play.ail` `pictureWait`, `barJson` `waiting`, at play `f54579aa` |
| V22 | Bubble canon for §2.6.1 and §7: the wall, tunable m_eff never zero, E_boost, P_hover = m_eff a c; (γ − 1) m_eff c² = 6.346 × 10¹⁹ J at γ 707.107 and 1 kg; m_eff g c = 2.940 × 10⁹ W per kg; 4.189 × 10⁶ m³ of air is 5,131 t at 1.225 kg/m³ | `data/lore/physics/higgs-bubble.md` §2, §4, §5, §10, HB-18; `data/lore/archive/nothing-crosses.md`; galactic-web §5 (stapledons-design PR #68, branch `design/contact-and-landing`) |
| V23 | The canon fix of OQ9 is merged | stapledons-design main `b5efb7a`, signals-and-instruments §4.4 |
| V24 | [Q184] A Sol lens look at the Design speed costs 59.6 ship days, 60.0 Earth days and 0.47 kg for its two 30-day legs (0.23 kg each way) | `design_docs/planned/r3/loop-lab.md:564` (D-201's speed table) and departure 10 (D-200); `sim/loop/screens_test.ail:305,313` assert "▸ [2] Design +60 days +60 days 0.47 kg"; read 2026-12-18 at `cb1ce6c0` |
| V25 | [Q184] The Sun's hold is the 10-minute floor: the hold is the longest reading that fits 90 days, at least `lensSettleYears`; night lights are not read through the Sun's corona; a crew card cuts the integration to the time held | `sim/loop/lens.ail:20-27` (header), `:83-84` (`lensSettleYears`, `lensMaxHoldYears`), `:99-105` (`holdFor`); `sim/loop/loop_test.ail:1704-1723` `checkLensLook` asserts "10 min on the line" and "night lights would take 202 days: not read" for seed 7's world 4.3 ly away; `sim/loop/CONTRACT.md:285` (crew card). About 750 days at 8.3 ly is 202 × (8.3/4.3)², assuming the reading time scales as distance squared (not run) |
| V26 | [Q184] The stale "98 Earth days · 5.9 kg" came from the rules before D-196 and D-200 | **Inferred, not verified from history:** 5.92 kg = 2 × 2.96 kg, the conserve-mass leg the floor charged (loop-lab §1.6 departure 10); 98 days ≈ the 90-day hold before D-196 (`lens.ail:46-47`, `:78`) plus about 4 days a leg. No commit was traced |
| V27 | [Q184] The recomputed lens pixel counts | awk, scratch, nothing written to the repo: D_img = 2R z/z₀ with R 6,378.1 km and z 603.9 AU; S = 31.674 per root second at 30 pc (OB-197/198, V4), taken ∝ 1/z₀; n_SNR = (T · 0.891² D_img² S² / (5² · 10²))^(1/6); n = min(D_img/10 m, n_SNR). It reproduces §2.2's 90-day row exactly: 1,054.5 / 360.6 / 123.3 against the caps 3,045.3 / 609.1 / 121.8. At 8.3 ly: D_img 14,676 m, cap 1,467.6; 90 days (7,776,000 s): n_SNR 648.2, 19.7 km/px; 10 minutes (600 s): n_SNR 133.7, 95.4 km/px (= 648.2 / 12,960^(1/6) = 648.2 / 4.847). The 10-minute row: 4 ly 217.6 (58.6 km/px), 20 ly 74.4 (171.4), 100 ly 25.4 (501.3). km/px = 12,756.2 km / n. The S ∝ 1/z₀ scaling is inferred from the table's n ∝ d^(−2/3) and was not read in the package source |
| V28 | [Q184] Neither the look's log nor the View carries the hold today | `sim/loop/state.ail:93` (`LensLook`: world, lensAt, lens, earthYears, shipYears, snr, gainRelSun, radio); `sim/loop/types.ail:576` (`LensedView`: earthYears, lens, at, snr, radio) |
| V29 | [Q184] `decodeRun` reads only input lines and skips every other kind | `sim/loop/record.ail:116-123` (`decodeLines`: a line whose `inputOf` is None is skipped), `:125-148` (`decodeRun`) |
| V30 | [Q184] D-193's picture lines already have a replay consumer, the model for the `view` lines | `sim/tools/loop_play.ail` `picturesAfter`, `rebuildWith`, `runPictures`, `rebuildFromRecord` (`runText(s) == runFile`), around lines 1150-1175; `sim/loop/session.ail:76` (`PictureRec`: at, key, sha256, via, shownKey, world, note, why, late), `:323` (`pictureIn`: a late line goes through `adoptLate`), `:364-368` (`pictureRunLine`, "decodeRun skips them, so they never reach step"). `ViewRec` and the `view` line's `replaces` and `derive` fields are proposed, **not built** |
| V31 | [Q184] The make targets named in AC28 and AC29 | `mk/loop-views.mk:5,29` (`loop-views-test`, `views-adopt` exist; the cases `zoomBoxStable` and `albumReplay` are proposed, not written); `mk/loop-tui.mk:89` (`play-replay`); `sim/loop/record.ail:171` (`replayDigest`). `tools/view_derive.gd` does not exist yet (`ls`; it is M4's). Whether the Godot binary is pinned to one version was **not verified** |
| V32 | [Q184] No `zoom/1` key was ever issued | `git grep -n "zoom/1\|zoom/2" -- ':!design_docs'`: no hits, 2026-12-18 at `cb1ce6c0`; M10 and M11 not started (Status) |
| V33 | [Q184] §5's other derived numbers | Rung 2 at 8.3 ly: 0.005018 × 4 / 8.3 = 0.002418 of a resolution element (OB-218 scales as 1/d). 1 AU at 8.3 ly subtends 1,000 / (8.3 / 3.2616) = 393 mas. The 59 mas HZ separation is **illustrative**: the sim catalogue's luminosity for Lalande 21185 was not read (0.020 L☉ would give √0.020 AU = 0.141 AU, 55 mas). The light age adds 603.9 AU = 0.0095 ly, so −4.3 stands to 0.1 y. The 536 px display is 4 × 134. The map's one-hour S/N at 8.3 ly is 67.9 × (8.3/4)^(−1.027) = 32.1, a log-log interpolation of §2.5's 4 ly and 10 ly rows, so (50/32.1)² = 2.4 turns and the floor of 3 binds. Line widths were counted with `wc -m`: the 100-column lens line is 100 characters, the telescope line 100 |
| V34 | [Q184] Barnard's Star's habitable zone is inside the inner working angle | √0.0035 = 0.059 AU; 5.96 ly = 1.827 pc; 0.059 / 1.827 = 32.4 mas, against 39.8 mas (§2.5). The luminosity 0.0035 L☉ is the published value from memory; **not verified** against the sim's catalogue |
| V35 | [Q184] The box sizes | 1,000 km / 12.457 km = 80.3, so 80; 10 km / 976.6 m = 10.2, so 10; 100 m / 9.766 m = 10.2, so 10; 4 × 2.7 m / 9.766 cm = 110.6, so 111 (§2.6.2's pixel scales) |

## Change log

| Date | Change |
|---|---|
| 2026-12-16 | Proposed: a ladder of views per destination, the bank, the paint protocol and the Lalande 21185 diagnosis |
| 2026-12-16 | Approved by Mark (D-200: "ok yes you can work on these"); M1 built on `loop/view-bank-m1` |
| 2026-12-17 | Extended at Mark's request (attended): *"when we do a scan can we add views closer and closer - like google map overheads? and all the way down to possible seeing individual animals/minds etc? … so we will go from remote star to closer and closer views to orbit, lands, individuals?"*, and on the proposed levels, *"yes write them in - lets do it. I guess we have a few levels inbetween point in the sky and orbit as well, such as when we can see through a telescope. what are sensible levels?"* Added: rung 2b, the light-curve map (§2.5); rungs 6 to 9 below orbit, with the survey orbit, the resolution and the True/Processed individual (§2.6); zoom keys and re-keying (§3.8); the per-world cost and the cap revisited (§3.7, OQ7); screens (§5.4); the landing pointer, "Landing and contact through the wall" (§7); AC17 to AC25; M9 to M12; OQ10 to OQ16. Renumbered this doc's rows OB-214..OB-219 to OB-218..OB-223 and moved them to `sunholo/observe` 0.9.0 (0.7.0 and 0.8.0 took OB-214..OB-217). The views' key moved from `v` (now Ask the Archive) to `+` and `-`. OQ9 closed |
| 2026-12-17 | Mark's rulings recorded. D-204: *"for indiviudal zoom, do we need a landing - if following physics? ok do he spending cap changes. offer 400 km and even gorund level?"* The zoom pool of 12 is approved (OQ7). The ship offers 1,000 km, 400 km, a buoyant float near 105 km and ground level through "Landing and contact through the wall" (OQ10, §2.6.7). The individual rung needs no landing. D-205: *"I accep the recommendations"*, so OQ11–OQ16 are resolved as recommended and the float is offered. Added: the altitude table and card (AC26), being seen as a contact act feeding D-198's support measure through the contact design, check rows OB-229..OB-232 (AC27) |
| 2026-12-18 | [Q184] Mission iteration 184, revised after the round-1 design quorum (blocked 3/3). (1) The lens figures in §5 are recomputed from §2.2.1. A look's pixels now come from its own recorded hold, which is 10 minutes at the Sun today: Lalande 21185 at 8.3 ly earns 134 px, 95 km a pixel, against 648 px in 90 days. The cost on the card is now the D-200/D-201 figure, 60 Earth days and 0.47 kg; the old "98 Earth days · 5.9 kg" was stale. Also new: §2.2.2, `holdYears` on `LensLook` and `LensedView`, OQ17 (an image hold, for Mark), and a list in §5 of which numbers are derived and which illustrative. The map example moved from Barnard's Star, whose habitable zone is inside the inner working angle, and AC18 now applies the inner working angle. (2) The zoom key is now `zoom/2`. It names the crop box in the parent's pixels, the box rule's version and the prompt template's version. §2.6.6 gives a deterministic site-to-pixel rule, the index line keeps the box and the reference crop's sha256, and a cached child is placed from its record. `zoom/1` was never issued (AC28). (3) §4 rule 6 now separates two things. Replay reproduces the sim state and the view keys. The pixels shown come from `view` lines (blob, stand-in replaced late, derive version), and the session rebuild reads them as it reads D-193's picture lines. They are never a sim input (AC29). Verification log V24 to V35 |
