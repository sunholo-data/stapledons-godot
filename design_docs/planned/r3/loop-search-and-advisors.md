# R3-LOOP-SEARCH: finding minds beyond the hole's reach, and advisors who help the search

**Status:** Approved 2026-12-18 (D-217: all twelve recommendations; counsel on `C`). Origin, Mark on 2026-12-17, after a G1 sweep in seed 7 found 13,423 living worlds and no minds: *"a way to find minds in this instance for example would be ok we need to find a new blackhole in a sector we havent scanned yet?"* and *"can we have the archive interject events to help us search? or the crew - they are interested in helping so they can help with suggested best actions, and depending on relationship may give better or worse advice"*. Nothing is built. Open questions OQ-H1..OQ-H12 are at the end, each with a recommendation.
**Release:** R3, loop lab (`play/loop-lab`). It extends [loop-lab.md](loop-lab.md) §1.6 (the lens and the deep survey) and §6.3 (voices).
**Priority:** P0 for game design. Without a second sweep site, the search for minds ends at the hole.

**Implements** (`sunholo-data/stapledons-design` at `b5efb7a`):
- [features/next/dark-lenses.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/dark-lenses.md): "Hear, Go, See, Decide". This doc finds lone holes by their lensing of background stars, and weighs white dwarfs as lenses. The doc names Van Maanen's Star as a candidate.
- [signals-and-instruments.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/signals-and-instruments.md) §4.4 (the lens) and §7 (the evidence ledger).
- [archive-voice.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/archive-voice.md) §§4–7 and its decisions: the Archive keeps the secret, is wrong only when damaged, and never contradicts an instrument.
- [archive-crew-trust.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/future/archive-crew-trust.md): one trust scale from 0 to 100; trust numbers are never shown; words carry them.
- [crew-scenario-library.md](https://github.com/sunholo-data/stapledons-design/blob/main/features/next/crew-scenario-library.md), [core-pillars.md](https://github.com/sunholo-data/stapledons-design/blob/main/vision/core-pillars.md).
- Ledger:
  - D-7: AI only as recorded input, choosing among sim-legal candidates, with an offline fallback.
  - D-21: every number on a card comes from sim fields and is shown before confirm; generated text has no digits.
  - D-67 and D-68: in-world voice; never show what the ship cannot know.
  - D-191: the interworld web is the aim.
  - D-196 and D-197: physics first; a departure has a pure option.
  - D-200, D-201: sweeps record absences; short legs priced at physics, the captain picks the speed.
  - D-209 and D-213: the general sweep, cards pause it, the captain's years.
  - D-214: the interest order.
- Gate 7 of CLAUDE.md and [strategy-playtest-and-spire-director.md](strategy-playtest-and-spire-director.md) D2–D3.

**Depends on:**
- Packages at today's pins: `sunholo/observe` 0.8.0, `crew_core` 0.7.0, `social_dynamics` 0.4.1, `worlds` 0.6.0.
- New rows OB-236..OB-245 in the next `sunholo/observe` minor after 0.9.0. 0.9.0 is the flash module, OB-233..OB-235, PR open.
- The voyage view on `loop/voyage-view` draws the coverage map. It is built separately; this doc only fixes the data it reads (§A4).

**Estimated LOC:** about 3,400–4,600 including tests: packages 500–700, hole hunt 1,100–1,500, advisors 1,500–2,000, measurement tools 300–400. Planning range only.

## In plain words

**The problem.** The rogue hole is the only place the ship can sweep. Its reach is 300 ly in about 4 years, or 1,000 ly in 41–57 years. In every selected test universe the nearest world with minds is 254–578 ly from Sol. A near sweep often finds none, and the ship's estimate of minds then falls. That is honest, but it leaves nowhere to go.

**Part A: new sweep sites.**
1. **Ordinary stars can't sweep.** Their glowing corona swamps a faint planet unless the ship already knows exactly where the planet is. Finding a planet blind behind a Sun-like star 100 ly away takes **1.8 years per star**; behind a red dwarf, **55 days**. A 300-ly sweep would take thousands of years. A star's lens still reads worlds the ship has already located, in seconds to minutes, and that tour is already built.
2. **White dwarfs might sweep like the hole.** They have no corona: X-ray searches find none. If their own glare can be blocked, a blind look takes about **0.1 s per star at 100 ly**, and a 300-ly sweep about **a year**. They are common, about one per 220 cubic parsecs, so one lies within about **11 ly of almost anywhere**. The glare has not been measured, though. **This must not be built until a check value exists** (OQ-H3).
3. **Other black holes are common but dark.**
   - The literature puts **7 × 10⁻⁵ to 1.6 × 10⁻⁴ lone holes per cubic parsec** near the Sun. So the nearest is probably **33–43 ly away**, and **9–19 lie within 100 ly**.
   - They are found by the way they shift the stars behind them as they drift past (astrometric microlensing). A flash of brightening (photometric microlensing) is far too rare for a single nearby hole: about one event per **3,400 years** at 49 ly.
   - The ship watches the sky for years. With Gaia's precision, five years of watching expects **1–2 holes found within 100 ly**. With ten times Gaia's precision, **5–11**.
   - A found hole becomes a destination, and then a sweep site. A hole 300 ly from Sol opens **69 %** new stars to a 300-ly sweep; one 50 ly away only **12 %**.
4. **A coverage map** shows where the ship has swept and how deep it has watched. Only the ship's records go on it.

**Part B: advisors.**
1. The five featured crew offer **counsel** on search decisions. Each picks one of the legal actions, using only the ship's records. Each wants something different:
   - the pilot wants nearness;
   - the medic wants the crew's years spared;
   - the engineer wants mass kept;
   - the analyst wants knowledge;
   - the counselor wants peace aboard.
   
   Founders resist sweeps they won't live to see.
2. **Relationship changes the quality of advice, never the truth behind it.** A trusted advisor:
   - names the cost that hurts their own cause;
   - shares their department's own readings at once, such as navigation's star-tracker positions, where a hole's lensing first shows;
   - speaks with confidence that matches the ship's beliefs.

   A distrusted one:
   - argues only the upside;
   - sits on readings for a year or until asked;
   - sounds surer in words than the instruments are.

   The card always shows every number (D-21), so the omission can be noticed.
3. **The Archive interjects** at search moments:
   - it recalls real astronomy, such as how the first lone hole was weighed;
   - it points at the ship's own records, such as a gap on the coverage map;
   - when the Spire leans on it, it shows the in-world tell.

   It is wrong only when damaged, and never about an instrument.
4. With live AI, a model picks which pre-written interjection plays and words the lines. Each pick is a recorded input with an offline fallback.

## Game vision alignment

Scored with the `game-vision-designer` skill (feature-validation mode, against `vision/core-pillars.md` at `b5efb7a`), 2026-12-17. **ALIGNED.**

| Pillar | Score | What the captain experiences |
|---|---:|---|
| Choices Are Final | +2 | A watch costs years on both clocks. A flight to a found hole, and the sweep after it, are commitments. Counsel is an opinion and previews no outcome. Trust spent on ignoring someone stays spent. |
| The Game Doesn't Judge | +1 | The game never labels an option "recommended": every piece of advice comes from a named person with a visible stake. Risk: a trusted analyst reads as the right answer. Mitigation: each advisor maximises a different currency, so none is right in general (gate 7 check, AC-H17). |
| Time Has Emotional Weight | +2 | Watching for a hole takes years. Founders argue against sweeps that will outlast them. Advice changes as advisors age, die and are succeeded (D-209). |
| The Ship Is Home | +2 | The crew are part of the search: they hold readings, argue, and share more with a captain they trust. |
| Grounded Strangeness | +2 | Astrometric microlensing and literature hole populations. The doc is honest that star lenses can't sweep. White dwarfs are held back until a check value exists. |
| We Are Not Built For This | +1 | Agendas, withheld readings and over-confidence come from people under strain. The captain must govern people in order to search. |
| Hard sci-fi authenticity (spec) | +2 | Every reach is an OB row. Nothing is tuned to a find rate. |
| **Net** | **+12** | **Go.** No pillar negative. |

**Decision quality (gate 7):**
- **Informed:** the watch, flight and sweep cards show their costs and the ship's forecast before the key (D-21). The counsel strip shows who backs which key, what each person cares about, and which costs they did not mention.
- **Incommensurable:** each advisor's agenda is one currency:
  - crew proper years;
  - free mass;
  - Earth years and light age;
  - expected finds;
  - mood and trust.

  They are never summed.
- **Situational:** which advisor is right flips with the ship's state:
  - a near hole is cheap but adds little new sky;
  - a far one adds much but costs centuries of Earth time;
  - low mass favours the engineer;
  - an old captain favours the medic.

  The sweep checks it (AC-H17).
- **Personas:** new bots follow the most trusted advisor, the analyst, or nobody. MAP-Elites illumination shows whether they end in different places.
- **No director UI:** Archive interjections show only through in-world Archive and Spire tells (strategy doc D3.3).

## Problem

1. **One sweep site.** The hole is 3.6 ly from Sol at the standard clock and is the only sweep site (`actions.sweepPresets`, `truth.lensSweepWith`). Its spheres are fixed: G1 reaches 300 ly in about 3.8 years; G2 reaches 1,000 ly in 56.6 years at 0.005 c; G3 reaches 1,000 ly in 41.0 years at 0.01 c.
2. **The minds are beyond G1.** In the `select` universe, seeds 1–8:
   - the nearest minds world is 254–578 ly from Sol;
   - every seed has 15–939 minds worlds reachable alive in the captain's life;
   - none shows minds in its light from Sol at the start.

   Life is read only inside the measured catalogue (326 ly; D-209, D-213, loop-lab §1.6 items 14, 16, 20).
3. **Nulls drive the estimate down.** In seed 7, Mark's G1 read 13,423 living worlds and no makers' gas. The ship's minds estimate within 3,000 ly fell from about 589 to about 45. This is correct (D-200): the sphere really is empty. But the only next step is a 41–57-year sweep, and Mark (D-209) doubted that is a winning strategy.
4. **Star lenses exist but do not search.** `G` at a star tours located worlds. No mechanic says why the ship can't sweep from a star, and none offers a sweep site the ship has to find.
5. **No one helps.** The Archive answers questions; the crew raise dilemmas. Nobody aboard has a view on the search, though the founders' design gives them reasons to have one.

## Goals and non-goals

**Goals:**
1. Say with physics which lenses can sweep blind, and price each (A1, A2).
2. A hole hunt: a hidden, literature-grounded population of lone holes per seed, a watch action that finds them at the rate the physics gives, and a found hole as a destination and sweep site (A3).
3. The coverage data the voyage view draws (A4).
4. Advisors: crew counsel and Archive interjections, computed from the ship's records only. Their quality is set by relationship and personality, they are voiced through the existing voice path, and they are recorded (B1–B8).
5. Measurements for Mark: finds, timings and dominance flags. Never a fun number.

**Non-goals:**
- Retuning the luck constant, the sweep's settle, or prevalences (D-200, D-209 item 3).
- A Godot presentation.
- Neutron stars as lenses: their magnetospheres and the strong field are left for later.
- Earth's own hole surveys arriving on the beam. Gaia DR4's epoch astrometry, released on 2 December 2026, is the real-world route; it is listed as OQ-H12.

## Design

### Part A: new sweep sites

#### A1. Stars as lenses: they read, they can't search

A blind sweep must find a planet whose orbit it does not know. The planet's image lies somewhere within a disc of radius a·z/z₀ about the star's focal line, and off the image only the lens's point-spread wing reaches the telescope (`observe survey.offImageDwellS`, OB-213).

Through a star, the noise is the corona (`lens.starCoronaSnrPerRootS`, Turyshev & Toth 2020), so the time to reach the hint grows as the *square* of the share lost. Through a dark lens it grows linearly, because only the planet's own photons count.

Computed for this doc with the package's own functions at 0.8.0, on a read-only scratch run deleted afterwards. The target is an Earth twin on a 1 AU orbit, with the 10 m telescope, S/N 5, and rays at 1.05 radii:

| Lens (focal line) | 30 ly | 100 ly | 200 ly | 300 ly | Gases (CF4 at 1 PAL) of a *located* world at 100 ly |
|---|---|---|---|---|---|
| The Sun (603.9 AU) | 60 d | **1.82 y** | 7.3 y | 16.4 y | 22 s |
| K dwarf 0.7 R☉, 0.75 M☉ (394.5 AU) | 21 d | 229 d | 2.5 y | 5.6 y | 7.7 s |
| M dwarf 0.2 R☉, 0.2 M☉ (120.8 AU) | 5.0 d | **55 d** | 221 d | 1.36 y | 1.8 s |
| The hole, 10 M☉, hovering at 2.69 AU | 0.9 ms | **5.6 ms** | 22 ms | 51 ms | 0.1 ms |

So:
- **A star cannot sweep blind.** The G1 set is 46,036 FGK stars within 300 ly. Even if every star took the red dwarf's 55 days (as if all were 100 ly away), the whole set would take about 7,000 years; at their real distances it is about 38,000.
- **A star's lens is a reading instrument, not a search one.** It reads a world whose orbit is known in seconds. That is the existing `G` tour of chart worlds. Its reach is the census's imaging reach from where the ship rests (59 ly), so flying to a far star and touring its located neighbours covers that star's 59-ly bubble, not a sweep sphere.
- This only states what the physics already gives. No mechanic is removed and no star sweep is offered (OQ-H4).

Two caveats are inherited and labelled:
- Another star's corona is assumed to be the Sun's in its own units (loop-lab departure 4; its pure option is no lens at other stars).
- An M dwarf's active corona is probably worse than that, so the table flatters M dwarfs.

#### A2. White dwarfs: maybe the commonest dark lens

A white dwarf is a sun's mass in an Earth's size.
- **No corona has been detected.** Chandra found no X-rays from the cool white dwarf GD 356 to L_X < 6 × 10²⁵ erg/s, and a re-analysis of archival ROSAT and Chandra data confirmed non-detections for other single white dwarfs (Weisskopf et al. 2007).
- **The focal line starts close.** For Van Maanen's Star (0.68 M☉, 0.0111 R☉, 14.1 ly; the catalogue has it as a named row) it starts **0.109 AU** out at 1.05 radii. The gain at 1 µm is 7.9 × 10¹⁰, 0.68 of the Sun's.

If its only noise were the planet's own photons (the dark-lens bound), the package's dark-lens functions give:

| White dwarf (dark bound) | Blind HZ at 100 ly | 300 ly | 1,000 ly | Night lights at 100 ly |
|---|---|---|---|---|
| Van Maanen's Star, 0.109 AU | 0.107 s | 0.96 s | 10.7 s | 9.5 d |
| Sirius B (1.018 M☉, 0.0081 R☉), 0.039 AU | 0.146 s | 1.32 s | 14.6 s | 13 d |
| If instead it had a Sun-like corona in its own units (Van Maanen) | **12.7 d** | 114 d | 3.5 y | n/a |

The two bounds are seven orders of magnitude apart:
- **Dark bound.** A 300-ly sweep from a white dwarf works like G1 at the hole. The time goes to the 10-minute settle (46,036 × 10 min = 0.88 y), and the hops are short because the focal sphere is small: about 74 AU in all, so 43 days at 0.01 c. The mass is the hops' count × 2 atanh β (921 kg at 0.01 c, 92 kg at 0.001 c), plus hovering against 0.34 m/s² (29 km/s a day, **9.7 × 10⁻⁵ kg a day**).
- **Corona bound.** It is useless, like a star.

The real noise is the white dwarf's own photosphere diffracted into the Einstein ring, which sits about 5″ outside a 97″ disc. That is a coronagraph-contrast problem with no published check value that this doc found.

Two things make it matter:
- **How common they are.** The local density is (4.49 ± 0.38) × 10⁻³ pc⁻³: 139 systems within 20 pc (Hollands et al. 2018). The median distance from any point to the nearest white dwarf is **3.3 pc (11 ly)**.
- **What follows.** If the dark bound held, every region would have a sweep site a short hop away. The hole hunt (A3) would then matter only for radio and for its larger gain. That is a dominance risk the sweep must measure.

**Proposal (OQ-H3):**
1. Add the geometry rows now (OB-243, OB-244).
2. Write the leak model as a package function only with a source: the white dwarf's limb-darkened disc diffracted through a stated coronagraph.
3. Build no white-dwarf sweep until then.

The catalogue already holds white dwarfs as rows (Van Maanen's Star, Sirius B, 40 Eridani B). None is flagged: `stars.json` flag 1 counts 0. Flagging them from colour and absolute magnitude is milestone H8, and it is only needed if the leak model allows the sweep.

#### A3. Hunting another hole

**How many there are (the hidden truth's population).**
- Murchikova & Sahu 2025 (ApJL 988, L12): about 10⁸ stellar-mass holes in the Galaxy, "one IsoBH per ∼600 M⊙ of stellar mass", so "one IsoBH within each 15,000 pc³" (**6.7 × 10⁻⁵ pc⁻³**) and "about 35 IsoBHs within 50 pc".
- Wagg et al. 2026 (ApJ 1012, 271), "Charting the Galactic Underworld. I": about 1.7 × 10⁸ holes formed. Near the Sun the density is **1.6 × 10⁻⁴ pc⁻³**, and "the nearest BH to the Sun is, on average, 19 pc away" (their n^(−1/3)). Hole velocity dispersions are 50 % larger than stars'.

For a Poisson density n, the median nearest distance is (3 ln 2 / 4πn)^(1/3) (OB-240):

| Density | Nearest (median) | ≥ 1 within 30 ly | ≥ 1 within 50 ly | Within 100 ly | 200 ly | 300 ly | 1,000 ly |
|---|---|---|---|---|---|---|---|
| 7 × 10⁻⁵ pc⁻³ | 13.3 pc, **43 ly** | 20 % | 65 % | 8.5 | 68 | 228 | 8,450 |
| 1.6 × 10⁻⁴ pc⁻³ | 10.1 pc, **33 ly** | 41 % | 91 % | 19 | 155 | 522 | 19,300 |

The canon hole, 3.6 ly from Sol, would be a one-in-1,100 to one-in-2,500 draw at these densities. That is the premise, not this population. It stays as canon places it.

**Why a flash won't find a near hole.** The first lone hole, OGLE-2011-BLG-0462, was found by a brightening:
- Sahu et al. 2022 (ApJ 933, 83): 7.1 ± 1.3 M☉ at 1.58 ± 0.18 kpc, transverse speed about 45 km/s, t_E about 270 days, θ_E 5.18 ± 0.51 mas.
- Updated to 7.15 ± 0.83 M☉ at 1.52 kpc, 51 km/s (Sahu et al. 2025).
- Lam & Lu 2023 find 6.0 (+1.2/−1.0) M☉.

That find looked toward a billion bulge stars, 5,000 ly behind the hole. A near hole has a larger Einstein ring, θ_E = √(κ M π_rel), but crosses few stars. At sky-average Gaia density (1.8 × 10⁹ sources), a 7 M☉ hole moving at 50 km/s brightens a background star at u₀ < 1 this often (OB-238):

| Distance | θ_E | Proper motion | t_E | Brightenings per year |
|---|---|---|---|---|
| 33 ly (10 pc) | 75.5 mas | 1.06″/yr | 26 d | 5.4 × 10⁻⁴ |
| 49 ly (15 pc) | 61.6 mas | 0.70″/yr | 32 d | 2.9 × 10⁻⁴ |
| 98 ly (30 pc) | 43.6 mas | 0.35″/yr | 45 d | 1.0 × 10⁻⁴ |

**What does find it: the shift.** A star passing at angle θ ≫ θ_E is displaced by θ_E²/θ (δ(u) = θ_E u/(u² + 2), Dominik & Sahu 2000; OB-237). A star 10″ from a 7 M☉ hole at 49 ly moves by 0.38 mas, which Gaia measures for bright stars.

The model (OB-239, a first estimate) works as follows:
- A star counts when its shift, or the change in its shift over the watch T, exceeds five times its position precision σ.
- The expected number of such stars N(T) is the star density times the area the hole's track sweeps within that reach.
- Each Gaia magnitude band carries its own σ: about 0.02 mas at G < 15, 0.04 mas at 15–17, 0.12 mas at 17–19 and 0.5 mas at 19–21, over 4 × 10⁷, 1.1 × 10⁸, 3.5 × 10⁸ and 1.3 × 10⁹ stars.
- The density is the sky's mean. Near the Galactic plane, where stars are about ten times denser, holes are found sooner.

Expected finds (7 M☉, 50 km/s; population-integrated; the spike `/private/tmp/claude-501/s/293232181295/scratchpad/spike/events.py`, untracked and to be ported as OB-239's tests):

| Watch | Precision | Within 50 ly | 100 ly | 200 ly | 300 ly |
|---|---|---|---|---|---|
| 1 year | Gaia as flown | 0.09–0.21 | 0.21–0.49 | 0.45–1.0 | 0.69–1.6 |
| 5 years | Gaia as flown | 0.35–0.81 | **0.95–2.2** | 2.2–5.0 | 3.4–7.8 |
| 1 year | 10 × Gaia | 0.50–1.1 | 1.5–3.4 | 3.5–8.0 | 5.6–12.8 |
| 5 years | 10 × Gaia | 0.98–2.2 | **4.8–11** | 15–34 | 26–59 |

(The range is the two densities.)

What the tables say:
- **The honest answer is not "rarely".** Holes are common within reach and findable in years.
- Detection time grows about as D², so **the ship finds holes near where it watches**. A hole 300 ly from Sol is found by flying out first, then watching. That is a search ladder (go, watch, go, sweep), not a single key.
- The table's two precisions are the instrument question (OQ-H2):
  - Gaia's own precision is a measured instrument, so it is the pure option.
  - 10 × Gaia is Design: a 10 m telescope has 7 times Gaia's diffraction and, with a square-degree camera, about 80 times its étendue.
- **Caveats, labelled:**
  - N(T) is an expectation; the realised detections are Poisson draws over real passages (below).
  - Fitting a star's own motion absorbs some of the signal, which is not modelled; templates over many stars (Van Tilburg, Taki & Weiner 2018, JCAP 07, 041) recover some of it.
  - Holes and stars are assumed isolated.
  - The model needs a check row against a published sensitivity before its numbers stand. H1 does that, and the tables are first estimates until then.

**The truth (H2, pure, hidden).**
- Per seed, lone holes are drawn as a Poisson process in 40-ly cells, lazily, like the far field. The draw covers the cells within 1,000 ly of any point the ship has watched from, so a run never draws more than it needs.
- Per hole:
  - position;
  - mass, log-uniform 5–15 M☉ (Design, the measured range; pure: the population-synthesis mass function of Wagg et al. 2026);
  - velocity, Maxwellian with 1.5 × the local stellar dispersion (Wagg et al.);
  - its background-star passages, drawn as Poisson events along its track from the density by magnitude band, keyed by hole and year.
- The density is drawn per seed, log-uniform over the literature range (OQ-H1).
- The canon hole is kept as is.
- The firewall's rules apply: only `truth.ail` holds the population (`loop-firewall`).

**The watch (H3).**
- At rest anywhere, `H1`, `H5` or `H10` watch for 1, 5 or 10 years.
- It is a rest: both clocks run, no drive mass is spent, and basking continues.
- A card can pause it, as it pauses a sweep (D-209), with "Stop the watch here".

Every passage that crosses 5σ during the watch is a `dark_lens` record. Each record carries the shift seen, the star, and the epoch. The record says what the light showed, never the hole's mass:
- A **candidate** forms from a record's direction.
- A second passage confirms it. So does the lens's own parallax, which needs a year of baseline. Confirmation fits:
  - the hole's direction and distance from the parallax;
  - θ_E from the shift curve;
  - the mass from M = θ_E² / (κ π_rel), with errors from the records' S/N (OB-236);
  - its proper motion.
- The card shows the forecast before the key, from the ship's own prior over the literature densities: expected finds within 50, 100 and 300 ly with their range, and the years on both clocks.

**A found hole is a destination and a sweep site (H4).**
- It joins the chart with ◉ and its mass band.
- It is priced by `burnProfilesForTarget` to where it will be.
- At it, `G1`–`G3` work as at the canon hole, with that hole's mass in `darkLens(mSun)`. The observing radius scales with mass, and the gains, reading times and hover cost follow.
- A partly swept sphere keeps `sweepDone` per lens, keyed by lens id, not "the hole".

What a second hole adds depends on its distance:

| New stars a 300-ly sweep adds, by distance from the first sweep's centre | 50 ly | 100 ly | 150 ly | 300 ly | ≥ 600 ly |
|---|---|---|---|---|---|
| Share of its FGK stars not already swept | 12 % | 25 % | 37 % | 69 % | 100 % |
| The same for a 1,000-ly sweep | 4 % | 7 % | 11 % | 22 % | 44 % |

So a near hole is cheap to find and adds little. A far hole adds a whole new sphere, but costs Earth centuries to reach and is found only by watching near it.

The cost of reaching it is the kernel's own. For example, 202 ly at the push costs 1.36 ship years, 202 Earth years and 1.5 t (loop-lab §1.6). The minds are at 254–578 ly, so the interesting holes are there. Beyond the catalogue's 326 ly a sweep reads makers' gases only; life is not drawn there (departure 20, kept by D-213).

**Departures, each with its pure option (D-196 style).**
1. *Density.* Drawn from the literature range, not one value. Pure: a single published value.
2. *Masses and velocities.* Log-uniform 5–15 M☉, Maxwellian. Pure: Wagg et al.'s distributions.
3. *Star density by magnitude.* Sky mean from Gaia's counts, then the disc model's latitude dependence. Pure: Gaia's measured density along each track.
4. *Detection rule.* 5σ on one passage for a candidate, a second for confirmation. Pure: the same with the star's own motion fitted jointly, which needs epoch-level noise.
5. *Watching only at rest.* Pure: a moving ship corrects aberration exactly; this is left out because a cruise's light is Doppler-shifted and the ship's catalogue is Earth-frame.

#### A4. The coverage map (data for `loop/voyage-view`)

The voyage view draws the route and each sweep's reach. This doc adds to the View, from the ship's records only (D-68):
- **`CoverageView.sweeps`**: per sweep, the lens id and kind (hole, white dwarf), its centre, the radius, the share of longitude done (`SweepDone.done`), the stars checked, and the finds.
- **`CoverageView.watches`**: per watch, where from and how long, and the depth reached for a 7 M☉ hole at 5σ (the distance where the ship's own forecast reaches one expected passage). This is drawn as a soft shell, labelled "watched to about N ly for a hole like ours".
- **`CoverageView.unswept`**: within the 3,000-ly sector, the share of the catalogue's FGK stars and of the disc model's stars that no sweep has checked. The ship's expected minds in the unswept part comes from its posterior (B1).

Mark asked that the chart mark worlds as visited and that the minds share fall to 0 when a visit shows none. That is the voyage view's job, from the arrival records. This doc only requires that a sweep's nulls and a watch's depth are on the same map.

#### A5. New package rows (`sunholo/observe`, the next minor after 0.9.0)

IDs were checked free on 2026-12-17. The highest in use is OB-235 (flash, PR open); the view bank holds OB-218..OB-232.

The microlensing functions go in a new module, `observe/microlens`:

| Row | Function | Check value | Against |
|---|---|---|---|
| OB-236 | `einsteinAngleMas(M, π_rel)` = √(κ M π_rel), κ = 4G M☉/(c² AU) = 8.144 mas/M☉ | κ to 4 s.f. from G, c and the AU; 7.1 M☉ with π_rel 0.4634 mas (lens 1.58 kpc, source 5.9 kpc) gives **5.18 mas** | Sahu et al. 2022's θ_E = 5.18 ± 0.51 mas. The source distance is this doc's assumption, to confirm in their §5. |
| OB-237 | `astrometricShiftMas(θ_E, u)` = θ_E u/(u² + 2); far field θ_E²/θ | maximum θ_E/√8 at u = √2: 1.831 mas for 5.18 mas; at 10″ from 61.6 mas, 0.379 mas | Dominik & Sahu 2000 (standard; not opened here) |
| OB-238 | `photometricRatePerYr(θ_E, μ, Σ)` = 2 θ_E μ Σ (u₀ < 1) | 7 M☉, 15 pc, 50 km/s, 1.8 × 10⁹ / 4π sr: **2.92 × 10⁻⁴** | this doc §A3 |
| OB-239 | `astrometricPassages(θ_E, μ, T, bands)` = Σ_bands Σ_b · A_b(T) | 7 M☉, 15 pc, 50 km/s, 5 y, Gaia bands as §A3: 0.20; at 10 × precision 1.86 | this doc's model; needs a published sensitivity as a second check before its numbers stand (H1 AC) |
| OB-240 | `nearestMedianPc(n)` = (3 ln 2 / 4πn)^(1/3) | 7 × 10⁻⁵: 13.32 pc; 1.6 × 10⁻⁴: 10.11 pc | Poisson, exact |
| OB-241 | `lensMassSun(θ_E, π_rel)` = θ_E² / (κ π_rel) | the inverse of OB-236: 5.18 mas, 0.4634 mas gives 7.1 | exact |
| OB-242 | `shellNewShare(r, d)` = 1 − π(4r + d)(2r − d)² / (12 · 4/3 π r³) | r 300, d 300: 0.6875; d 50: 0.1247 | geometry |
| OB-243 | white-dwarf focal line and gain (existing `focusAtImpactM`, `onAxisGain`): check rows only | Van Maanen 0.68 M☉, 0.0111 R☉: 0.1094 AU, 7.928 × 10¹⁰ | Weisskopf et al. 2007 for "no corona" (X-ray) |
| OB-244 | white-dwarf hover (existing `hoverAccelMs2`) | 0.68 M☉ at 0.1094 AU: 0.3368 m/s², 9.71 × 10⁻⁵ kg a day at m_eff 1 kg | existing OB-210 formula |
| OB-245 | *(only with a source, OQ-H3)* `photosphereLeakSnrPerRootS`: a white dwarf's own disc through a stated coronagraph into the ring | none yet | to find |

CHANGELOG, `[release] kind = "minor"`, `ailang pkg quality` with no gates, then publish; the sim pins it. The Archive gets the real physics behind each row (standing order 2026-10-28): how a lone hole was first weighed by the shift it caused, Van Maanen's Star as the first polluted white dwarf, and why the Sun's corona blinds a blind search.

### Part B: advisors who help the search

#### B1. The ship's forecast for each search action (pure, knowledge only)

`knowledge.prospectOf(k, action)` gives, for each legal search action, what the ship's own beliefs expect. It is computed over the 1,080 weighted universes, never the truth:
- **Sweep** (any lens, any preset):
  - λ_u = (FGK stars in the sphere not yet checked by any sweep) × η × the universe's chance a world shows makers' gas (the same rows `learnAllWith` reads, faded per D-201).
  - The forecast is expected finds Σ w_u λ_u and P(≥ 1) = Σ w_u (1 − e^(−λ_u)).
- **Watch:** expected holes found within 50, 100 and 300 ly, over the ship's prior on the literature densities (OB-239).
- **Single look and flight:** the finder's existing prediction (`predictAt`).

It is shown as a forecast line on the action's card, a band word with the numbers bound from the field (D-21), like the finder's prediction. It is not a recommendation, and the game never sorts by it. Mark's earlier ruling against "recommended" labels (reasons-to-travel OQ3) stands.

#### B2. Counsel: who advises, and what they want

The five featured crew already carry a role, a department, an age, a trust in the captain (0..100) and their department's mood and OCEAN mix (`life.Featured`, `life.founders`). Each gets an **agenda**: the currency they judge by (Design, OQ-H5):

| Advisor (department) | Judges by | Typical pick |
|---|---|---|
| Pilot (navigation) | Earth years and the light's age on arrival; short legs | the nearest found hole; a watch from here |
| Medic (infirmary) | crew proper years and the captain's health (D-209 cards) | the shorter sweep; no watch past the captain's milestones |
| Engineer (engineering) | free mass against the 5 t reserve | slow hops; G2 over G3; a watch (no mass) |
| Analyst (archive) | expected finds per ship year (B1) | the action with the most new stars per year |
| Counselor (habitation) | mood and trust: who a choice sours (the card's own `Impact`) | whatever keeps the most people calm |

The cohorts add a voice through the counselor:
- **Founders** resist an action longer than their median remaining years, read from cohort ages.
- **The ship-born** favour long horizons.
- A named successor (D-209) is heard as a sixth voice when one exists.

Each advisor picks one legal action key by their agenda, over the B1 forecasts and the card's costs. The candidates are the kernel's `legal` list, so no advice can name an illegal or invented action (D-7's rule, applied to the pure pick).

#### B3. Relationship: what trust changes (and what it can't)

Trust uses the crew_core bands: high (70+), fair, low, none (archive-crew-trust's 0–100 scale; the numbers are never shown, only faces and words). Personality comes from the department's OCEAN mix.

As built (H9, `sim/loop/counsel.ail` `trustBand`): high 70+, fair 50+, low 25+, none below. crew_core's own band function puts high at 75+; the counsel keeps 70 as approved here (a new crew's 70 starts high), and the difference is deliberate. The personality tilts are read from the department's mix (Design): the guard holds at low trust when Conscientiousness is 75+, costs are named at low trust when Agreeableness is 75+, and words stay matched at fair trust when Openness is 60+.

Also Design, as built: a named ship-born apprentice speaks with trust 75; a cost is worth a word at 0.05 years or more on a clock or 50 kg or more of free mass (the card shows smaller ones); a crew card that pauses a sweep carries the rest of the sweep, and one find, on every answer but "stop here"; the engineer's reserve is 5 t of free mass. An unguarded advisor who backs a key because their own department gains from it, not the key their agenda would pick, opens with their department's pitch ("Navigation would welcome it."), so the words never contradict the pick.

| Channel | High or fair trust | Low or no trust | Personality tilt |
|---|---|---|---|
| **Domination guard** | picks the best action for their currency *among actions no other action beats on every currency* | may pick a dominated action their agenda prefers | high Conscientiousness keeps the guard at fair trust too |
| **Candour** | their line names the cost that hurts their own cause ("it is a lot of mass, I won't pretend otherwise") | argues only the upside | high Agreeableness names costs at low trust too |
| **Private readings** (B4) | shared at once | low: shared at the next year step or when asked; none: held until trust recovers or the advisor is succeeded | high Neuroticism shares sooner ("I'd rather you knew") |
| **Confidence** | words match the forecast's band | words overstate it ("it's there, Captain") | low Openness overstates at fair trust |

What trust never changes:
- **No number is false.** The card shows every cost and the forecast from sim fields (D-21).
- The counsel strip marks, beside each face, which costs that person named and which they left out (dimmed). A player can see an omission.
- Over-confidence is in words only, and the voice filter's no-digits rule holds it there.
- Nobody knows the truth (D-68). "Better advice" means non-dominated, candid, shared and calibrated, never right.

Answering moves trust the way cards already do (OQ-H10):
- Taking an advisor's pick lifts their department slightly. Passing them over sours it slightly, through `applyBind` with small rates. As built: 40‰ (Design: a third of a card's typical 120‰) and 2 trust points to the advisor, on search cards only; `C` on any other card is the captain's private question and moves nothing.
- A record that later contradicts their words (hindsight) moves the crew's trust in them, as `archive-crew-trust` moves trust in the Archive.

#### B4. Private readings

Departments make readings in the course of duty, and those readings are real ship records made by the kernel's physics:
- **Navigation's star trackers** measure star positions every year in any case. These are the passages of §A3 at the 5σ rule, made without a watch, at a lower precision (Design: 3 × the watch's σ, OQ-H6). That is where a hole's first sign usually appears.
- **The archive department re-reduces a finished sweep** at a lower threshold (S/N 3 instead of the hint, 5). It finds marginal makers' gas candidates, each carrying the belief model's false-positive rows, so they weigh little.

A reading exists in the ship's records from when it is made. What trust changes is **when the captain is shown it** (the record's `shared` epoch). The kernel holds it in the department's queue until the B3 rule releases it. A withheld reading's existence never leaks: the View hides queued records, and the firewall tests it.

Released, a reading arrives as news does ("while away"), voiced by its department's advisor. It can stop a skip only if it is a new candidate, as a heard beacon does. Replays stay byte-identical: the queue is state and its releases are deterministic.

#### B5. The Archive interjects

Triggers (pure, from the View; each kind cooled for at least 2 ship years, Design, OQ-H8):
- a sweep ends with no makers' finds;
- the minds estimate falls by half or more since the last interjection (`GalaxyView.mindsTrail`);
- the coverage map's unswept share crosses a quarter, a half or three quarters;
- a `dark_lens` candidate or confirmation;
- five ship years pass with no new candidate;
- the captain's milestone cards (D-209).

At a trigger the kernel lists 2 to 5 **pre-authored candidates**, each a template whose slots are sim fields:
- **recall:** an Archive entry about real physics that fits the moment, such as the first lone hole, the corona, or white dwarfs;
- **point:** the Archive points at the ship's own record, such as the emptiest sector on the map, a candidate's records, or a department's queued-reading count shown only as "navigation has logs you have not read";
- **doubt:** the Archive admits uncertainty ("my estimate leans on few worlds");
- **spire:** the Spire tell, at high resonance (strategy doc D3.3).

The pure fallback picks one, seeded by the run seed and the input count. With live AI (`VOICES=live`), a model picks a candidate id from the list, and its pick is a recorded input (D-7; the director's validation: an id outside the list falls back). The model may also word the line through the existing voice path (no digits, in-world, no secrets, `truth.secretPhrases`).

**Wrong only when damaged** (archive-voice decision 3). The Archive's recall can be smudged: it names the wrong one of the ship's own records or misdates one. That happens only when Memory Health is below the damage threshold, and the error is seeded from the records, never from the truth.

Memory Health is not in the loop kernel yet (only `ledger.archiveTrust`). Adding it, with D-113's events (−1 a decade of ship time, −10 at a hole's zone), is milestone H12 (OQ-H9). Until then the Archive is never wrong, only uncertain.

#### B6. Where and when (pacing)

**Cards.** Every search card has a **counsel strip** under the costs:
- one face per advisor with their emotion;
- an arrow to the key they back;
- their agenda's icon;
- the costs they named, the rest dimmed.

The Archive's face shows when an interjection is attached. The strip is a picture first (visual-UI standing order): faces, icons and arrows, with words last.

**On demand.** `C` (counsel, a free key; `k` is the chart lens key) opens the strip on any decision card in 0 ms. Other cards show it only on `C`.

**The Bridge.** The last voice stays on top, as now. A small "counsel" or "logs unread" mark appears when a released reading or an interjection is waiting.

**The ribbon.** Interjections and released readings appear in the ribbon. They stop a skip only when they carry a new candidate (B4).

**The log.** For every counsel given, the log keeps who backed what, what the captain chose, and (when a later record bears on it) what came of it, as hindsight from records only.

**Voices.** A new `VoiceAsk` purpose, `counsel`, with the agenda, the backed key's costs as fields, the candour and confidence bands, and the speaker's offline line. The offline lines are authored per agenda × candour × confidence, digit-free.

#### B7. AI: recorded, bounded, offline-first

- Counsel picks are **pure**. Only the words may be live.
- Archive interjection picks may be live, among candidate ids, recorded on the input. The offline pick is deterministic.
- Nothing a model says moves a number. Trust moves only from the bind rules (archive-crew-trust: "AI words never move trust").
- Agent captains (§6.1) see the counsel strip as text and log `used` and `wish`. The lab measures how often counsel was taken, by whom, at which trust, and what happened, from hindsight computed offline against the truth and never shown.

#### B8. The firewall

- `prospectOf`, counsel and interjections import nothing that holds the truth, and `loop-firewall` adds them to its allow-list checks.
- A **twin-truth test**: two truths that give the same records give identical counsel, interjection candidates and picks.
- A **queued-reading test**: a withheld record changes no View field but the department's count of unread logs, and even that count appears only through the B5 "point" line.

## Acceptance criteria

| # | Criterion | Command |
|---|---|---|
| AC-H1 | OB-236..OB-244 hold to 4 significant figures (values in §A5), VM = interpreter. OB-239 has a second check against a published astrometric-lensing sensitivity before its numbers are used in play. The package passes quality. | `cd packages/observe && ailang test && ailang pkg quality` (ailang-packages) |
| AC-H2 | The hole population: per seed, holes per volume match the drawn density within Poisson 3σ over 64 seeds; masses in [5, 15] M☉; the canon hole unchanged; only `truth.ail` holds them | `make loop-test` (`holePopulation`, `canonHoleKept`) · `make loop-firewall` |
| AC-H3 | A watch is a rest: both clocks run, no drive mass is spent; a card pauses it and "Stop the watch here" ends it; replays byte-identical; new games' headers say `"hole_hunt":1`, old runs replay unchanged | `make loop-test` (`watchRest`, `watchPause`, `holeHuntReplays`) · `make loop-replay-test` |
| AC-H4 | Every passage over 5σ during a watch becomes a `dark_lens` record; a second passage or a year of parallax confirms; the fitted mass is within the record's error of the hidden mass in ≥ 90 % of confirmations over 64 seeds (offline check against the truth, never shown) | `make loop-test` (`darkLensRecords`) · `make loop-holes` |
| AC-H5 | The watch card shows, before the key, both clocks and the ship's forecast of finds within 50/100/300 ly from its prior, every number bound from fields (D-21) | `make loop-test` (`watchCardBound`) · `make loop-tui-test` |
| AC-H6 | A confirmed hole is a destination and a sweep site: `G1`–`G3` there use its mass; `sweepDone` is per lens; the new-star share equals OB-242 within 2 % on the catalogue | `make loop-test` (`secondHoleSweep`, `sweepPerLens`) |
| AC-H7 | `make loop-holes` reports, per seed 1–16 (select, pure): holes within 50/100/300 ly, finds after 1, 5 and 10 years from Sol and from a star 300 ly out, the nearest found, and a G1 from the nearest found hole beyond 200 ly (new stars, makers' finds). A finding for Mark, not a gate. | `make loop-holes` |
| AC-H8 | `CoverageView` carries sweeps, watches and unswept shares from records only; the voyage view reads it | `make loop-test` (`coverageFromRecords`) · `make loop-firewall` |
| AC-H9 | `prospectOf` imports no truth; a fully swept sphere forecasts 0 new; a fresh sphere's forecast equals the posterior mixture computed by hand for a fixture | `make loop-test` (`prospectSwept`, `prospectFixture`) · `make loop-firewall` |
| AC-H10 | Counsel: every advisor picks a key in `legal`; at high or fair trust, never a dominated action; at low trust, possibly; candour and confidence follow §B3's table; deterministic | `make loop-test` (`counselLegal`, `counselGuard`, `counselBands`) |
| AC-H11 | Twin-truth: two truths with identical records give identical counsel, interjection candidates and fallback picks | `make loop-test` (`counselTwinTruth`) |
| AC-H12 | Private readings: navigation's tracker passages and the archive's re-reduction are records made by the kernel's physics; release follows trust bands (at once / next year or asked / held); a queued record changes no View field except via the Archive's "point" line | `make loop-test` (`readingQueue`, `queueHidden`) |
| AC-H13 | Archive interjections: triggers and cooldowns as §B5; 2–5 candidates; a live pick outside the list falls back; picks are recorded and replay offline byte for byte | `make loop-test` (`interjectTriggers`, `interjectFallback`) · `make loop-voices-test` |
| AC-H14 | The Archive's smudged recalls occur only below the damage threshold of Memory Health and are seeded from records, never the truth (with H12) | `make loop-test` (`archiveWrongOnlyDamaged`) |
| AC-H15 | Counsel voices: purpose `counsel` passes the reply screen (no digits, in-world, no secrets); recorded and replayed; leak check over recorded runs with a planted control | `make loop-voices-test` · `make loop-archive-leak` |
| AC-H16 | The counsel strip: faces, arrows to keys, agenda icons, named and dimmed costs, at 60, 80 and 160 columns; `C` opens it in one key | `make loop-tui-test` (`counselStrip`) · `make play-quick` |
| AC-H17 | Gate 7: in `make loop-sweep`, the bots `FollowTrusted`, `FollowAnalyst` and `IgnoreCounsel` join the personas; no action chosen > 80 % or < 5 % across them is unflagged; illumination shows where they end; no total or ranking | `make loop-sweep` |
| AC-H18 | Corpus: which counsel lines and interjection templates 64 seeds reach is reported, never a target | `make loop-corpus` |
| AC-H19 | Strict VM and parity for every new kernel module | `make play-quick` · `make loop-parity` |

## Sub-milestones and estimates

Each milestone is 60–90 minutes of work, run in order unless marked parallel. Physics goes first.

| # | Milestone | LOC | Depends on | ACs |
|---|---|---|---|---|
| H1 | `observe/microlens`: OB-236..OB-242 with tests; find a published sensitivity for OB-239's second check | 350–450 | — | AC-H1 |
| H2 | Truth: the lone-hole population (lazy cells, density per seed, masses, velocities, passages); firewall | 300–400 | H1 | AC-H2 |
| H3 | The watch action (`H1`/`H5`/`H10`), pause and stop, records and confirmation, rules-versioned header | 350–450 | H2 | AC-H3, AC-H4 |
| H4 | The watch card's forecast (D-21) and a found hole as destination and sweep site (`darkLens(mSun)`, `sweepDone` per lens) | 300–400 | H3 | AC-H5, AC-H6 |
| H5 | `make loop-holes`: the measurement for Mark | 200–250 | H4 | AC-H7 |
| H6 | `CoverageView` for the voyage view (parallel with H3) | 150–200 | — | AC-H8 |
| H7 | `knowledge.prospectOf` and the forecast line on sweep and watch cards | 250–350 | H4 | AC-H9 |
| H8 | *(only if OQ-H3 allows)* white-dwarf flags in the catalogue (Hollands' 139 within 20 pc as the check), OB-243/244 in play | 200–300 | H1 | listed under H8 if ruled |
| H9 | Counsel kernel: agendas, domination guard, candour and confidence bands, `C` | 350–450 | H7 | AC-H10, AC-H11 |
| H10 | Private readings: tracker passages and re-reduction; the release queue | 250–350 | H3, H9 | AC-H12 |
| H11 | Archive interjections: triggers, candidate pool, pure pick, D-7 live pick | 300–400 | H9 | AC-H13 |
| H12 | Memory Health in the loop (D-113 events) and smudged recalls | 200–300 | H11 | AC-H14 |
| H13 | Counsel voices and offline lines; leak and corpus checks | 200–300 | H9, H11 | AC-H15, AC-H18 |
| H14 | The counsel strip in the TUI (visual: Mark's look on the play clone) | 250–350 | H9 | AC-H16 |
| H15 | Bots and the sweep: `FollowTrusted`, `FollowAnalyst`, `IgnoreCounsel`; illumination | 150–250 | H9 | AC-H17, AC-H19 |

**Routing.**
- H1, H2, H3, H5, H6, H7, H9, H10, H11, H12, H13 and H15 can be verified headless, so the loop can take them once approved (mission-loop routing).
- H4's card and H14 are visible, so they go to Mark's play clone for his look.
- H8 waits on OQ-H3.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| OB-239's event model over- or under-states detection (star motions fitted, real epoch noise) | A second check against a published sensitivity before play uses it (AC-H1). `make loop-holes` reports the finds so Mark sees the consequence. Nothing is tuned to a target. |
| The hole hunt becomes dominant (watch then sweep every time) | It costs Earth and ship years; near holes add little sky (OB-242). The sweep flags dominance (AC-H17). |
| White dwarfs, if dark, make holes pointless | Not built until the leak row exists (OQ-H3). Then the sweep measures whether both still have a role (radio and gain favour holes). |
| Advice reads as the game's own verdict | Advice is always a named person with a stake. Agendas are different currencies. There is no game-level sort or label (B1). |
| A trusted advisor becomes an oracle | The domination guard only removes options beaten on every currency. Advisors still disagree by agenda (AC-H10, AC-H17). |
| Withheld readings leak through the View or counts | The queue is hidden, and the firewall test and twin-truth test cover it (AC-H11, AC-H12). |
| Interjections nag | Per-kind cooldowns of at least 2 ship years; no stop without a new candidate; corpus coverage reported (AC-H13, AC-H18). |
| Step cost of drawing holes | Lazy cells only around where the ship watched, and passages drawn per watched year (H2). |

## Open questions for Mark

- **OQ-H1. The density of lone holes.**
  - *Recommend:* draw it per seed, log-uniform over the literature range, 6.7 × 10⁻⁵ to 1.6 × 10⁻⁴ pc⁻³ (Murchikova & Sahu 2025; Wagg et al. 2026). The ship's prior is the same range, so its finds teach it the density.
  - The alternative is one value. Either way, nothing is tuned.
- **OQ-H2. The ship's astrometric precision.**
  - *Recommend:* start at Gaia's published precision, the pure option and a real instrument: 1–2 holes within 100 ly in five years from Sol.
  - Offer ten times Gaia's precision (5–11 holes) as a wide-field camera that Earth can design and send on the beam (D-197: science comes from worlds), rather than assuming the ship has it.
- **OQ-H3. White dwarfs as lenses.**
  - *Recommend:* add the geometry rows now (OB-243, OB-244) and find or derive a sourced leak model for the white dwarf's own glare (OB-245).
  - Build no white-dwarf sweep until then. If the dark bound holds, accept that sweep sites become common and let the sweep measure the hole hunt's role.
- **OQ-H4. Star lenses.** *Recommend:* no blind sweep at stars, because the physics forbids it (§A1). `G` tours of located worlds stay the star lens's use, and the Archive explains why.
- **OQ-H5. The advisors' agendas** (§B2 table: pilot nearness, medic the crew's years, engineer mass, analyst finds per year, counselor calm; founders and ship-born through the counselor; a named successor as a sixth voice). *Recommend:* as proposed, Design, labelled.
- **OQ-H6. Navigation's tracker precision.** *Recommend:* 3 × the watch's σ (Design). Holes reveal themselves slowly even without a watch, which gives the trusted pilot something real to share.
- **OQ-H7. Over-confidence and omissions.** *Recommend:* words only. Numbers are never false. Omitted costs are dimmed beside the speaker's face, so a careful captain can see them.
- **OQ-H8. Pacing.**
  - *Recommend:* counsel appears automatically on search cards only, and on `C` elsewhere.
  - Archive interjections are cooled for at least 2 ship years per kind.
  - Neither stops a skip unless it carries a new candidate.
- **OQ-H9. Memory Health in the loop.** *Recommend:* yes, with D-113's events (wear −1 a decade, −10 at a hole's zone). Errors only below a threshold that wear alone never reaches (archive-voice decision 3, the proposed reading). Until then the Archive is never wrong, only uncertain.
- **OQ-H10. Does taking or ignoring advice move trust?**
  - *Recommend:* yes, slightly, through the existing bind rules: taking it lifts the speaker's department and passing it over sours it, at about a third of a card's rates.
  - Hindsight records move crew trust in an advisor and in the Archive, per archive-crew-trust.
- **OQ-H11. The forecast line.** *Recommend:* show the ship's expected finds and P(≥ 1) on sweep and watch cards, as the finder shows its prediction. It is never sorted by and never labelled "recommended".
- **OQ-H12. Earth's surveys.** *Recommend:* later. Earth's own hole candidates (Gaia DR4's epoch astrometry, released 2 December 2026; Roman's microlensing) arrive on the light cone as news once the Earth-science path of D-197 exists.

## Deliverables

- This doc and the README index row (status: proposed).
- On approval:
  - a sprint plan `loop-search-and-advisors-sprint.md` and `.ailang/state/sprints/sprint_R3-LOOP-SEARCH.json`;
  - `sunholo/observe` `microlens` (OB-236..OB-242) and white-dwarf check rows (OB-243, OB-244);
  - the hole population, the watch, the second sweep site, `CoverageView`;
  - forecasts, counsel, private readings, Archive interjections, Memory Health;
  - counsel voices, the counsel strip, bots;
  - `make loop-holes`;
  - Archive entries for the real physics.

## Sources

Every source was opened on 2026-12-17 unless marked.

- Sahu et al. 2022, ApJ 933, 83, [arXiv:2201.13296](https://arxiv.org/abs/2201.13296): 7.1 ± 1.3 M☉, 1.58 ± 0.18 kpc, about 45 km/s, t_E about 270 d. The θ_E = 5.18 ± 0.51 mas value is as quoted by later papers ([arXiv:2207.10729](https://arxiv.org/abs/2207.10729)).
- Sahu et al. 2025, accepted ApJ, [arXiv:2503.07820](https://arxiv.org/abs/2503.07820): 7.15 ± 0.83 M☉, 1.52 ± 0.15 kpc, 51.1 ± 7.5 km/s.
- Lam & Lu 2023, ApJ 955, 116, [arXiv:2308.03302](https://arxiv.org/abs/2308.03302): 6.0 (+1.2/−1.0) M☉.
- Murchikova & Sahu 2025, ApJL 988, L12, ["Observability of Isolated Stellar-mass Black Holes"](https://iopscience.iop.org/article/10.3847/2041-8213/ade7f8): 10⁸ holes; one per about 600 M☉ of stars; one per 15,000 pc³; about 35 within 50 pc.
- Wagg et al. 2026, ApJ 1012, 271, ["Charting the Galactic Underworld. I"](https://iopscience.iop.org/article/10.3847/1538-4357/aeb6ae): about 1.7 × 10⁸ formed; 1.6 × 10⁻⁴ pc⁻³ near the Sun; "on average, 19 pc"; velocity dispersion 50 % above stars'.
- Nosirov et al. 2026, [arXiv:2601.14499](https://arxiv.org/abs/2601.14499): a Gaia DR3 search for accreting lone holes within 15 pc; five candidates, likely spurious. This is why accretion is not the route.
- Hollands et al. 2018, MNRAS 480, 3942, [arXiv:1805.12590](https://arxiv.org/abs/1805.12590): white dwarfs (4.49 ± 0.38) × 10⁻³ pc⁻³, 139 systems within 20 pc.
- Weisskopf et al. 2007, ApJ 657, 1026, [arXiv:astro-ph/0609585](https://arxiv.org/abs/astro-ph/0609585): no coronal X-rays from GD 356; archival non-detections of other single white dwarfs confirmed.
- Van Tilburg, Taki & Weiner 2018, JCAP 07, 041, [arXiv:1804.01991](https://arxiv.org/abs/1804.01991): correlated astrometric lensing of many background sources as a detection method.
- Van Maanen's Star: 0.67–0.68 M☉, 0.0113 R☉, 6,130 K, 4.31 pc ([summary](https://en.wikipedia.org/wiki/Van_Maanen_2); primary: Subasavage et al. 2017, Limoges et al. 2015, not opened).
- Gaia DR4 release, 2 December 2026, with epoch astrometry ([ESA](https://www.cosmos.esa.int/en/web/gaia/dr4)).
- Dominik & Sahu 2000, ApJ 534, 213: the astrometric shift formula (standard; not opened here).
- Already in `sunholo/observe` and loop-lab §1.6: Turyshev & Toth 2020 (the corona as noise), Toth & Turyshev 2021, Turyshev & Andersson 2003.

## Verification log

- 2026-12-17: the §A1 and §A2 lens tables were computed with `sunholo/observe` 0.8.0's own functions (`starCoronaSnrPerRootS`, `darkLensSnrPerRootS`, `offImageDwellS`, `orbitImageRadiusM`, `gasReadS`, `lightsReadS`, `focusAtImpactM`, `onAxisGain`). This was one read-only `ailang run` of a scratch module in this clone, deleted before commit.
- The hole hunt's numbers (§A3, OB-238..OB-242) come from a throwaway Python spike, `/private/tmp/claude-501/s/293232181295/scratchpad/spike/{bh,events}.py`. The spike is untracked; H1 ports it to AILANG rows.
- The sweep figures (G1–G3), the seed 7 estimate and the minds distances are from loop-lab §1.6 and the brief, not re-run. No Godot, no gates.
