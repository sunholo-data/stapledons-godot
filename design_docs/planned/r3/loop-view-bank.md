# R3-LOOP-VIEW-BANK: a bank of views for each destination, from the archive's sky to orbit

**Status:** Approved by Mark 2026-12-16 (D-200: "ok yes you can work on these"). M1 (the paint protocol) is built on `loop/view-bank-m1`; M0 and M2 to M8 are not started. Origin (Mark, attended, 2026-12-16): *"when we select a destination/planet we should update the image then - when far away obviously this wont be very detailed and through a telescope (or even the real sky survey image) - but when we approach and orbit etc we update. we should start keeping a bank for each destination of views, that we will cache and use between runs. a cache that we will sometimes refresh and change such as when they industrialise, die etc. I'm looking to start making this corpus from real and ai generated imagery in an efficient way. we will share imagery between runs if they make sense"*.
**Release:** R3, loop lab ([loop-lab.md](loop-lab.md) §4.2, §4.3). It extends D-193 (pictures of worlds) and D-195 (the companion page). No roadmap row.
**Priority:** P1 for the loop lab's presentation. It also fixes today's lost-picture bug (§0), which is P0 and can land first on its own (M1).

**Implements** (`sunholo-data/stapledons-design` at `37f233d`):
- [features/next/living-worlds.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/living-worlds.md) §1 (light-years away: a point and its spectrum, no picture; through the lens: an instrument product, never a beauty shot; in orbit: the full picture), §2 "time layers" (the same world drawn at every era its history passes through; "what the light said" beside "what you found"), acceptance 3 (a lens image comes from the instrument model's resolution and noise, never from the full render at full resolution) and acceptance 5 (every generated asset labelled and recorded with its seed).
- [features/next/signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §4 (the instrument suite, reach from a photon budget), §4.4 (the lens; the image is built pixel by pixel), §5 (fine looks are rest-frame activities).
- [features/next/dark-lenses.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/dark-lenses.md) (the hole as a lens).
- Physics: [physics/observation.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/observation.md) (rows OB-168..OB-213 as published in `sunholo/observe` 0.6.0); the new rows this doc proposes are in §2.2. [relativity-spec.md](https://github.com/sunholo-data/stapledons-design/blob/main/physics/relativity-spec.md) §2 (Doppler and aberration; §2.4 below).
- Ledger: D-7 (AI output enters only as a recorded input, with an offline fallback), D-18 (large assets by sha256 from the public bucket), D-21, D-68 (never show what the ship cannot know), D-185, D-186, D-193, D-194, D-195, D-196.
- Standing orders: visual UI first (2026-10-28); True and Processed (2026-10-30); physics departures documented with a pure option (2026-11-12); public bucket standing approval.
- Related game design: [telescope-survey-inspection.md](../../implemented/r3/telescope-survey-inspection.md) (archival survey images carry their epoch, licence and credit, and are never presented as light the ship has just collected).

**Depends on:** AILANG v1.0.0. `sunholo/observe` 0.6.0 (installed; the sim pins 0.4.1), then 0.7.0 with this doc's rows (M2). The `ai/` service's `world` image kind and its multi-reference `inlineData` attachments (`ai/adapters.ail`, for era edits). Godot headless for image I/O (`tools/picture_bake.gd`'s pattern). CDS hips2fits for survey cutouts (anonymous HTTPS, no key).

**Estimated LOC:** 1,900–2,700 including tests, over nine milestones of 60–90 minutes each (§7). These are planning ranges only.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md`), 2026-12-16. **ALIGNED.**

| Pillar | Relevance | Score | What the captain experiences |
|---|---|---:|---|
| Choices Are Final | + | +1 | A view is what the ship has earned with time already spent: a lens look costs 98 Earth days and 5.9 kg before its image exists. Nothing previews an arrival. |
| The Game Doesn't Judge | + | +1 | A dead world is drawn as what the light shows. No rung ranks a destination or says it is worth going to. |
| Time Has Emotional Weight | ++ | +2 | Every view carries the Earth year its light left. The lens image of a world can show it before industry, while the ship knows the light is 40 years old. At arrival the album shows "what the light said" beside "what you found". |
| The Ship Is Home | + | +1 | The bank is the ship's own album of the places it has looked at and been. It is kept between runs as the Archive's memory, never as a spoiler. |
| Grounded Strangeness | ++ | +2 | Each rung's sharpness comes from the photon budget: 0.005 pixels across an Earth at 4 ly in the 10 m telescope, 122 pixels through the Sun's lens at 100 ly, 1,024 in orbit. The sky behind a star is a real survey plate with its epoch. |
| We Are Not Built For This | 0 | 0 | No crew mechanism. |
| Hard sci-fi authenticity (spec) | ++ | +2 | The pixel counts are new `sunholo/observe` rows with check values against Turyshev & Toth's published figures. Painted masters are labelled generated, and every far rung is degraded to what the instrument resolves. |
| **Net** | | **+9** | **Go.** No pillar is negative. |

**Decision quality (gate 7).** The bank is presentation, so it adds no choice. It does make one choice better informed. A lens look's card can show *what kind of picture it buys* (for example "about 122 pixels across at S/N 5"), bound from sim fields before the key (D-21). That is a real trade (98 Earth days and 5.9 kg against a picture and a spectrum), never a dominant one, because the picture adds no evidence the records lack (§4, rule 5).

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
- New evidence. A view never adds a record and never changes a belief.
- Species portraits and landings. They have their own keys (D-194 body plan and script), not this bank's.

## Design

### 1. The ladder

A destination's views, from far to near. "Earned" means the ship's records hold what the rung needs. The chart shows the **best earned rung** (§4, rule 4).

| # | Rung | Source | Earned when | What it shows |
|---|---|---|---|---|
| 1 | **The archive's sky** | Real: a survey cutout around the catalogued star (PanSTARRS DR1 or 2MASS through CDS hips2fits; §3.4) | Always, for a catalogued star | The star and its field as Earth's survey recorded them, with the plate's epoch. The planet is not visible: 7 × 10⁻⁵ of a survey pixel at 4 ly |
| 2 | **The ship's telescope** | Procedural, from the records: no image file | The census has the world (`CandidateView` exists) | The host star's Airy pattern and the planet as a point beside it, if it clears the coronagraph's inner working angle. Below that, the recorded spectrum as a chart: O₂ at 0.76 µm, CH₄, the red edge, each with its S/N |
| 3 | **The lens look** | Derived from a **record master** (§3.2), degraded to the look's pixels and S/N | A lens look at this world is logged (`CandidateView.lensed`) | A noisy, low-resolution disc in the look's bands, at the pixel count the look earned (§2.2). Labelled "the lens image, reconstructed (Processed)" |
| 4 | **Approach** | Derived from the orbit master at range (§2.3) | At the arrival, never before | The world growing from a point to a disc over the last braking: 7 px at one light-day, 127 px at 10 AU, the full master by 1.24 AU |
| 5 | **Orbit** | The **orbit master** (D-193's key) | At the arrival | The full picture, photometric ("true sky"), labelled generated |

The hole and other stars serve as lenses too. Their figures are in §2.2.

**Pushback on the proposal.**
- *Approach is not a separate paint or key.* The 10 m telescope out-resolves a 1,024 px master from 1.24 AU in, and the loop's arrival is one step. So approach is a derived sequence shown *with* the arrival, never before it: before arrival it would leak the state (§4).
- *The ship's telescope gives no picture of the planet.* At 4 ly an Earth is 0.005 of a resolution element of the 10 m mirror. That rung is drawn from the records (a point and a spectrum), not from any image. Canon §1 says exactly this.
- *A lens image must not be cut from the orbit master.* The orbit key encodes the hidden state at arrival, and the lens look happens years earlier, from light older still. A lens view is derived from a master keyed by the look's **records**. That master is a "record master" (§3.2): it shows only what the records show.
- *"Industrialised" is already a key.* `life=` in `world-picture/3` has all eight states: sterile, microbial, complex, pretech, technological, remnant, transcended, ecocide. "Industrialises" and "dies" already change the key. What is new is lineage (one world class's eras sharing geography, §3.3) and, later, *eras within a state*, once the sim exposes a quantity for them (OQ4).

### 2. Physics: what each rung resolves

#### 2.1 Inputs

- The planet is an Earth twin: R = 6,378.1 km (`observe.constants.earthRadiusM`).
- The ship's telescope is 10 m (`sim/loop/lens.ail` `lensApertureM`), at 0.55 µm for pictures and 1 µm for the lens (`lensWavelengthM`).
- The Sun's lens sits at 1.05 R☉, 603.9 AU (`lens.focusAtImpactM`). The look integrates for 90 days. The image's target is S/N 5 after deconvolution: Turyshev & Toth call 3.5 "tolerable", and 5 is used for their megapixel estimates.
- Distance means the distance from the lens to the target: from Sol for the Sun's lens, from the hole for the hole's.

#### 2.2 Pixels across the disc, by rung (proposed rows OB-214..OB-219)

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
- **The lens is the only far rung with a picture.** From the Sun's lens the ship's 10 m mirror earns about a thousand pixels at 4 ly and about 120 at 100 ly in a 90-day look. The ship's own mirror is the sampling element (one pixel per telescope position, Toth & Turyshev 2021, Fig. 1c). So at 100 ly the *sampling*, not the S/N, sets the size. A 1 m mirror would sample 1,218 pixels but reach only 84 at S/N 5 in 90 days.
- **The hole as built is a spectrum, not a camera.** The 90-day fall (D-192) puts the ship 2.7 AU behind the hole, where an Earth 100 ly away images to 5.4 m, inside one mirror. Hovering out at ~600 AU behind it costs almost nothing in Δv (the gain does not depend on z, observe 0.6.0) and gives the Sun's pixel counts with no corona. Whether to add that look is OQ2.
- **The lens's own diffraction never binds.** The Sun's lens resolves 0.79 km on a planet 100 ly away (1.22 λ over a 2b = 2.1 R☉ aperture: 16,146 elements across the disc). Sampling and the deconvolution penalty set the pixels.

##### 2.2.1 The lens image's pixel count (new formulas for `sunholo/observe` 0.7.0)

From Toth & Turyshev 2021 ("Image recovery with the solar gravitational lens", PRD 103, 124038, arXiv:2012.05477; opened 2026-12-16):

- Eq. 18, the deconvolution penalty: SNR_R / SNR_C ≈ 0.891 D / (N d). Here D is the image's linear size, d the telescope aperture (the sampling element), and N = n² the pixel count. Fully sampled (D = √N d), this gives 0.891/√N; their simulations measure (0.878 ± 0.003)/√N.
- Eq. 20, the per-pixel time for SNR_C (corona-limited) is the package's `coronaLimitedSnrPerRootS` (OB-197, OB-198), so t_pix = SNR_C² / S².
- Together, for an n × n image at SNR_R in total time T: **T = SNR_R² n⁶ d² / (0.891² D² S²)**, so **n_SNR = (T · 0.891² D² S² / (SNR_R² d²))^(1/6)**, and the earned **n = min(D/d, n_SNR)** with D = 2 R z / z₀ (`imageRadiusM` × 2).
- For a dark lens, S is the planet's shot noise, √(`blurPhotonRate`), and the blur's penalty is the same.

| Proposed row | Check value | Against |
|---|---|---|
| OB-214 `discResolutionElements(R, d, λ, D)` = (2R/d)/(1.22 λ/D) | Earth, 4 ly, 10 m, 0.55 µm: 0.005018; 1 AU: 1,270.8; 1,024 px at 1.2410 AU | geometry |
| OB-215 `deconvolutionPenalty(D_img, n, d)` = 0.891 D_img/(n² d) | n = 1,024 fully sampled: 8.70 × 10⁻⁴ (= 0.891/1024) | Toth & Turyshev 2021 Eq. 18 |
| OB-216 `lensImageTimeS(n, D_img, S, d, snrR)` | 30 pc, 1 m, 650 AU, 128 × 128, SNR_R 3.5: **0.78 years** (the paper: "~0.85 years"; R 6,378.1 km gives D_img 1,340 m against their 1,300 m) | §III, Fig. 4 |
| OB-216, second check | 30 pc, 2 m, 650 AU, 512 × 512 at SNR_C 50: **1.69 years** (the paper: "~1.7 years") | §III, Fig. 5 |
| OB-217 `lensImagePixels(T, D_img, S, d, snrR)` with the sampling cap | the Sun, 603.9 AU, 10 m, 90 d, S/N 5: 1,054 (4 ly), 361 (20 ly), 122 (100 ly) | this doc §2.2 |
| OB-218 the hole hovering at 603.9 AU, the same look | 3,045 / 609 / 122 (sampling-limited); hover Δv 1.264 m/s over 90 d | `blurPhotonRate`, `hoverAccelMs2` |
| OB-219 the hole as built, top of the fall | image diameter 5.42 m at 100 ly: 0.54 of a 10 m sample, so 1 px | OB-200 |

These values were computed by an independent Python spike (oracle role, scratch only, untracked). They are re-derived in AILANG in the package's tests in M2, published with `ailang publish` (standing approval), and pinned by the sim: CLAUDE.md gate 3.

**Canon fix found on the way.** signals-and-instruments §4.4 says an Earth 100 ly behind the Sun "images to a disc 0.65 km across at 650 AU". That 0.65 km is the radius: the disc is 1.31 km across (OB-201 makes the same correction for Turyshev & Toth's 30 pc figure). Its "13 km across" for a lens 5 ly from the planet is likewise a 26 km diameter. This needs a design-repo PR (D-1).

#### 2.3 The approach sequence

The arrival's approach frames come from the orbit master, downsampled to OB-214's count at four ranges: 173 AU (one light-day, 7 px), 50 AU (25), 10 AU (127) and 1.24 AU (1,024). On the companion page they play as a four-frame sequence. On the TUI only the last frame shows, the orbit picture. No paint is involved.

#### 2.4 Doppler and phase (True and Processed)

- The loop's legs end at rest, and fine looks are rest-frame activities (signals-and-instruments §5). Over the approach frames β < 0.01, so D = γ(1 + β cos θ) ≤ 1.0101: under a 1 % colour shift, below what an 8-bit JPEG carries. The approach is drawn at rest, which is True to that tolerance.
- A painted master cannot be relit or Doppler-shifted honestly, because it holds RGB, not spectra. The orbit picture keeps D-193's fixed phase (gibbous, or half for night-light states), and the caption says so.
- A lens view is drawn from the master's luminance as a stand-in for the look's band (1 µm for the lens). It is labelled **Processed**: "an illustration of the reconstructed lens image: the pixels, noise and blur are the look's; the surface is painted" (OQ5).

### 3. The bank

#### 3.1 Key families

Every key is the sha256 of a canonical text, never of a seed or a world's name (D-193's rule). A **master** is a stored image: painted, edited or real. A **view** is derived from a master or drawn from records. It is rebuilt locally and never painted.

```
Masters (stored, sha256-pinned)
  orbit    world-picture/3|star=…|tint=…|age=…|light=…|size=…|spin=…|life=…|air=…|cover=…|traits=…   D-193, unchanged
  record   world-record/1|star=…|tint=…|size=…|light=…|seen=<recorded signals, sorted, '+'-joined>|lights=<recorded|none>|gas=<recorded|none>
  sol      sol-body/1|body=<earth|mars|…>|state=<present|scorched|ejected|…>                          real today; a future Earth is an edit
  survey   sky-survey/1|hips=<CDS HiPS id>|ra=<deg, 6 dp>|dec=<deg, 6 dp>|fov=<deg>|px=<n>|epoch=<survey mean epoch>

Views (derived, deterministic, rebuilt; never uploaded)
  view/1|rung=scope|world=<record key>|signals=<o2:snr,…>|sep=<mas>|iwa=<mas>                       procedural
  view/1|rung=lens|master=<sha256>|px=<n>|snr=<x.x>|band=1um|psf=sgl                              noise seeded from this key
  view/1|rung=approach|master=<sha256>|range_au=<r>|px=<n>
```

- **The record key is built from the records only.** That means the census quantities the ship has (star class and tint from the catalogue's Teff, size from the transit or wobble radius, light from insolation) and the signals its looks detected (`o2`, `o2_ch4`, `red_edge`; `NightLights` and `IndustrialGas` once a look can record them, D-196). `spin` and `traits` are absent: they are known only at arrival (D-194). Two worlds whose records agree share a record master, so a record master can never say more than the records.
- **Derived views are keyed by their master's sha256, not its key.** If a master is superseded (§3.5), the view is rebuilt from the new blob, and the old view stays reproducible from the old blob.
- **Schema versions.** A change to a bucket edge or a prompt bumps that family's version. Old masters stay under their old keys (D-193's rule). `world-picture/3` is not bumped by this doc.

#### 3.2 Record masters

A record master is painted only when a lens look of that record key is first shown. Its prompt says what the records say and nothing more. Example for `seen=o2-ch4+red-edge`: "an Earth-sized rocky world under an orange star's light, oxygen-methane air, a vegetation red edge; no other feature is asserted: no lights, no haze, no artificial structures". It is painted at 1K and **never shown at full resolution**: only its derived lens views are shown (canon acceptance 3). Its geography does not have to match the orbit picture. At 122 to 1,054 noisy pixels the continents read as "a coastline", and the arrival then shows "what you found" beside it.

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
  data/pictures/SHA256SUMS        "<sha256>  pictures/<sha256>.<png|jpg>" (unchanged format)
  data/pictures/credits.md        the survey and agency credits, generated from the index's licence and credit fields
public bucket (standing approval)
  gs://stapledons-voyage-assets/pictures/<sha256>.<png|jpg>   immutable, never overwritten (unchanged)
untracked (PICTURES_DIR, default data/raw/pictures)
  blobs/<sha256>.<ext>            masters here
  derived/<view key 16 hex>.png   views; rebuilt from blobs, never uploaded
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

### 4. D-68 and light delay: the rules

1. **Views are built only from Views.** `sim/loop/viewbank.ail` is a client module like `picture.ail`. It imports the contract's types and std only (`make loop-firewall`) and is pure and strict-bytecode clean. It never sees the truth.
2. **Every key is built from records.**
   - A record key uses `CandidateView` fields (signals, census quantities) and `lensed`.
   - An orbit key uses `HindsightView.look` and `biosphere`, which exist only after an arrival (D-193, D-194).
   - No request names a key that encodes something the ship has not recorded. A request file, a log or a cache hit would otherwise be a leak channel. So there is **no prefetch of orbit keys before arrival**, which would also cost a paint for every state the world might be in. A record master may be requested in the background as soon as the look's records exist: during the flight back from the focal line.
3. **Every view carries its light's age.** Light leaves the world in Earth year t_emit = t_look − (light age at the lens position). The caption reads "as its light left it, Earth year 3.7 (light 8.3 years old when the ship looked)". A lens look therefore shows the world before it industrialised whenever the light predates industry, and the ship cannot know about any change since.
4. **The best earned rung** for a picked destination is the highest of the following, shown with its age:
   - an orbit view from an earlier visit in this run;
   - the newest lens view;
   - the telescope view (the census has it);
   - the archive's sky (a catalogued star).

   An old orbit view is labelled "in orbit, Earth year 120 · light since then: you are 8 ly away". Nothing is upgraded by guessing.
5. **A view never shows a feature the records lack.**
   - Night lights only with a `NightLights` record.
   - Haze only with an `IndustrialGas` record.
   - The record master's prompt says "no other feature is asserted".
   - So a lens image carries no evidence beyond what the chances already use. The picture and the belief never disagree.
6. **The album.** A world's views in a run are recorded lines in the run file, `{"kind":"view","after":n,"world":…,"rung":…,"key":…,"sha256":…,"emitted":<Earth year>,"via":…}`, like D-193's picture lines. `decodeRun` skips them (AC15), so replays reproduce them offline. At an arrival the Hindsight panel can show the newest far view beside the orbit picture: canon's "what the light said" beside "what you found".
7. **Sharing between runs is content-only.** A key never holds a seed, a world id or a name, so a master shown in another run says nothing about this run's hidden universe. It is the same picture for the same recorded conditions (D-193).

### 5. Screens

The numbers in these mock-ups are illustrative, except the pixel counts and the light arithmetic (a look at Earth year 4, 8.3 ly away: light left in Earth year −4.3).

#### 5.1 The TUI: a picked destination's card, 60 columns

```
◉ Lalande 21185 · HZ world        8.3 ly · light 8.3 y
VIEWS ▣ sky ● scope ◉ lens ○ approach ○ orbit
      ─────────────────────────────────────────────
▀▀▀▀▀▄▄▄▄▄▀▀▀▀▀▄▄▄▄▀▀▀▀  ◉ the Sun's lens · Earth yr 4
▀▀▄▄▄██████▄▄▄▀▀▀▀▀▀▀▀  122 px · S/N 5 · 105 km/px
▀▄██████████████▄▀▀▀▀▀  light left Earth yr −4.3
▄████████████████▄▀▀▀▀  O₂+CH₄ ▁▃▇ red edge ▂▅
▀██████████████████▀▀▀  reconstructed · Processed
  ▀▀██████████████▀▀▀▀
     ▀▀▀▀▀▀▀▀▀▀▀▀▀
[1-13] pick  [g] lens again  [p] plan  [v] views
```

#### 5.2 The TUI: 100 columns

```
◉ Lalande 21185 · HZ world · star 2 · 8.3 ly · light 8.3 y · life ~62 % · minds <1 %
VIEWS  ▣ archive sky   ● telescope   ◉ lens   ○ approach   ○ orbit        [v] step through views
─────────────────────────────────────────────────────────────────────────────────────────────
▀▀▀▀▀▄▄▄▄▄▀▀▀▀▀▄▄▄▄▀▀▀▀▀▀  ◉ THE LENS  the Sun, Earth year 4 · 98 Earth days · 5.9 kg
▀▀▄▄▄██████▄▄▄▀▀▀▀▀▀▀▀▀▀    earned 122 px across · S/N 5 · about 105 km a pixel
▀▄██████████████▄▀▀▀▀▀▀▀    light left the world in Earth year −4.3: what it shows is that old
▄████████████████▄▀▀▀▀▀▀    records  O₂+CH₄ ▁▃▇ · red edge ▂▅ · nothing else seen
▀██████████████████▀▀▀▀▀    a reconstructed image (Processed): pixels and noise are the look's,
  ▀▀██████████████▀▀▀▀▀▀    the surface is painted · record key 3f1c09a2
     ▀▀▀▀▀▀▀▀▀▀▀▀▀▀
  ▣ archive sky  PanSTARRS 2012 · the star 4.8″/yr since · Earth's survey, not this ship's view
  ● telescope    a point 0.005 px wide; 59 mas from its star, clear of the coronagraph (40 mas)
─────────────────────────────────────────────────────────────────────────────────────────────
▶ GO [p] plan  [y] commit     ◉ LOOK [g] world 2, this star's lens     ✉ ASK [v] Archive
```

The art is the derived lens view baked to 24 × 12 half-block cells (`tools/picture_bake.gd`). Below 30 rows the card shows the `VIEWS` line and the caption only, as D-193's picture does. `[v]` steps through the earned rungs. An unearned rung is dim (`○`) and says what earns it ("a lens look", "arriving").

#### 5.3 The companion page: the ladder panel

```
┌──────────────────────────────── Lalande 21185 · HZ world ┐
│ [▣ sky] [● scope] [◉ LENS] [○ approach] [○ orbit]        │  ← earned rungs lit; tap to switch
│ ┌───────────────────────────────────────────────┐        │
│ │                                               │        │
│ │      the lens image, 122 px, shown at 512     │        │  ← nearest-neighbour upscale: the
│ │      (each pixel a visible square)            │        │    pixels the look earned stay visible
│ │                                               │        │
│ └───────────────────────────────────────────────┘        │
│ the Sun's lens · Earth year 4 · light left −4.3          │
│ 122 px · S/N 5 · reconstructed (Processed) · painted     │
│ surface, record key 3f1c09a2                             │
│ ▸ provenance: model, seed, parent, licence               │
└──────────────────────────────────────────────────────────┘
```

On the phone the bar's thumbnail is the best earned rung, and a tap opens the ladder. At an arrival the approach plays as four frames (7, 25, 127, 1,024 px) in about two seconds, then settles on the orbit picture. "What the light said" (the newest far view) stays as a small inset in a corner. The message is D-195's OSC with a new kind, `{"v":1,"kind":"view","rung":"lens","key":…,"name":…,"label":…,"earned":"122 px · S/N 5","emitted":-4.3,"src":"<view16>.web.jpg"}`. A page that does not know `view` ignores it, so old pages keep working.

### 6. Building blocks

| Piece | Where | Pure? |
|---|---|---|
| Pixel counts, penalty, times (OB-214..OB-219) | `sunholo/observe` 0.7.0 `imaging` | yes, package |
| Rungs, record keys, view keys, best rung, captions, light age | `sim/loop/viewbank.ail` (client module) | yes, strict |
| The paint protocol: in flight, adoption, reasons | `sim/tools/loop_play.ail` (I/O edge) | no (tool) |
| Derivation: downsample, SGL blur, noise, bands | `tools/view_derive.gd` (Godot headless) | deterministic |
| Survey cutouts: proper motion to epoch, hips2fits, pins, credits | `tools/view_survey.sh` (curl glue; the epoch maths in AILANG) | glue |
| Index, publish, adopt orphans | `tools/picture_assets.sh` (extended), `make views-adopt` | glue |
| The companion's ladder | `tools/play/companion/companion.js` | page |

## Acceptance criteria

Every row names its command. None of these is run before approval.

| # | Criterion | Command |
|---|---|---|
| AC1 | OB-214..OB-219 hold to 4 significant figures in AILANG, VM = interpreter, and the package passes its quality gate | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC2 | The sim pins observe 0.7.0, and the loop's strict and parity checks stay green | `make loop-test loop-parity` (the kernel's strict-VM entries run inside `loop-test`) |
| AC3 | `viewbank.ail` imports only the contract and std, and is strict-bytecode clean | `make loop-firewall` and `make loop-test` (its `--strict-bytecode` entries) |
| AC4 | No view or request key changes when only hidden truth changes: two universes with the same records give byte-identical record keys, and orbit keys exist only after arrival | `make loop-test` named check `viewKeysFromRecords` |
| AC5 | The best rung follows the records: none before a census, sky for a catalogued star, scope after the census, lens after a look, orbit after arrival | `make loop-test` `viewBestRung` |
| AC6 | Every view's caption carries the Earth year its light left, equal to the look's year minus the light age | `make loop-test` `viewLightAge` |
| AC7 | A record master's prompt never names lights or haze without the matching record | `make loop-test` `recordPromptHonest` |
| AC8 | **The bug:** a scripted game whose key arrives mid-paint gets the picture adopted late (`via: live`, `late: true`), passes the key to the game, and records a reason for every `none` | `make loop-views-test` case `lateAdopt` (stub service, never live) |
| AC9 | `make views-adopt RUN=…` adds an orphaned answer to `local.ndjson` with its key, prompt sha256 and cost; run on a fixture `.voices` dir | `make loop-views-test` case `adoptOrphan` |
| AC10 | Derivation is deterministic: the same blob and view key give identical bytes twice, and the pixel count equals OB-217's | `make loop-views-test` case `deriveStable` |
| AC11 | Every survey and real blob in the index has `licence`, `credit`, `url`, `epoch`, and DSS2 blobs are refused outside dev mode | `sh tools/picture_assets.sh verify-licences` |
| AC12 | Pictures and views off: the inputs, screens and run file are byte-identical to before (AC15 extended) | `make loop-views-test` case `off` and `make play-replay` |
| AC13 | The 60- and 100-column cards render without clipping from 48 to 160 columns | `make loop-test` `viewCardWidths` |
| AC14 | The companion page shows a `view` message and ignores unknown kinds | `make companion-test` case `viewLadder` |
| AC15 | M0's census is written: distinct orbit and record keys over 200 seeds, and the hit-rate curve | `make loop-views-census VIEWS_SEEDS=200` |
| AC16 | Publishing keeps the pins append-only: no `SHA256SUMS` line is removed or changed, and the secret guard runs first | `sh tools/picture_assets.sh publish` dry run, `git diff --stat data/pictures/SHA256SUMS` |

## Sub-milestones and estimates

| M | What | LOC | Time | Depends on |
|---|---|---|---|---|
| **M0** | Census: extend `sim/tools/loop_pictures.ail` with traits and record keys; the hit-rate curve over 200 seeds (a finding, not a gate) | 150–250 | 60 min | none |
| **M1** | The paint protocol (fixes §0): in flight without blocking; keys go to the game; late adoption at each tick and at session start; reasons on every `none`; `make views-adopt`; fetch the shared corpus when empty | 250–350 | 90 min | none; can land first |
| **M2** | `sunholo/observe` 0.7.0 `imaging`: OB-214..OB-219 with tests and CHANGELOG, `ailang pkg quality`, publish; the sim pins it | 200–300 | 75 min | none |
| **M3** | `sim/loop/viewbank.ail`: rungs, record keys, view keys, best rung, light-age captions; `loop-test` checks AC4 to AC7 | 300–400 | 90 min | M2 |
| **M4** | `tools/view_derive.gd`: downsample, SGL blur, seeded noise, band luminance, approach frames; bakes; `deriveStable` | 200–300 | 75 min | M3 |
| **M5** | The survey rung: `tools/view_survey.sh` (proper motion to epoch in AILANG, hips2fits, pins, credits); licences in the index; `verify-licences` | 200–300 | 75 min | M3 |
| **M6** | Screens: the card's `VIEWS` line and art at 48 to 160 columns; `[v]`; the companion's `view` kind and ladder | 300–400 | 90 min | M3, M4 |
| **M7** | Record masters and era edits: the record prompt, edit requests with `parent`, `supersedes` and `rejected` lines, the per-game cap of 12 | 200–300 | 90 min | M1, M3 |
| **M8** | Sol's bodies: real NASA masters with provenance; Earth's future states as edits of the real Earth | 100–150 | 60 min | M5, M7 |

Order: M1 first (the bug costs money today), then M0 and M2 in parallel, then M3, then M4, M5 and M7, then M6 and M8. Each milestone merges on the fast tier and its targeted gates (CLAUDE.md, 2026-11-03). The visible ones (M6, M8) also need Mark's OK in play.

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

## Open questions (for Mark)

| # | Question | Recommendation |
|---|---|---|
| OQ1 | **DSS2 licence.** It is the prettiest all-sky survey, but commercial use is prohibited without permission (Caltech and UKSTU/AAO hold the plates). | Ship PanSTARRS north of −30° and 2MASS elsewhere. Keep DSS2 for dev and attended play. Ask STScI and Caltech for permission only if the survey rung earns its place in play |
| OQ2 | **The hole's lens gives one pixel as built.** The 90-day fall puts the ship 2.7 AU behind the hole, where an Earth 100 ly away images inside the 10 m mirror. | Add a second hole look, hovering about 600 AU out (observe 0.6.0 hover, D-196): 122 to 3,045 px, no corona, 1.3 m/s of hover. Keep the fall as the spectrum and radio look |
| OQ3 | **Lineage.** Should a world class's eras share continents (edits), or should each key be painted fresh? | Edits. Same price, and canon's time layers read far better when the same continents go dark |
| OQ4 | **Eras within a state** (early or late industry, fresh or overgrown ruins). | Not yet. Add an `era=` bucket only when the sim exposes a quantity for it (`techno.lightsContrast` level, CF4 PAL, years since the end) and a record can see it |
| OQ5 | **The lens view's colour.** An RGB master carries no 1 µm band. | Grey luminance in the look's band, labelled Processed. Offer false colour from three bands only once a look integrates three bands (n falls by 3^(1/6), 17 %) |
| OQ6 | **The seeding batch.** About US$9 to 14, once, to fill the near-Sol corpus. | Approve after M0 measures the key counts and the hit-rate curve |
| OQ7 | **The cap.** 8 orbit paints a game today. | 12 masters (8 orbit or edit, 4 record): at most US$0.47, 23 % of the US$2.00 ceiling |
| OQ8 | **Synthesised far-field stars.** No real sky exists behind them. | No survey rung. Their best far rung is the telescope's diagram |
| OQ9 | **The canon fix.** signals-and-instruments §4.4's "0.65 km across" is a radius. | A one-line design-repo PR: 1.31 km across, and 26 km for the lens 5 ly away |

## Deliverables

- This document. Only the check values (§2.2) are proposed now. Nothing is built until Mark approves.
- On approval: the nine milestones above, a sprint plan (`sprint-planner`), and the package rows in `sunholo/observe` 0.7.0.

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
