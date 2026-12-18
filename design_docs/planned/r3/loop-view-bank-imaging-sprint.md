design_docs/planned/r3/loop-view-bank-imaging.md on branch `play/loop-lab` of `sunholo-data/stapledons-godot`  
Milestone M2 (AC1, AC17, AC27, AC-I1, AC-I2)

# LL-4 · R3-LOOP-VIEW-BANK-M2 · iteration 184

Deliver additive `sunholo/observe` 0.10.0 in four sequential executor runs, 130 minutes total including checks. Use `mission/loop-view-bank-imaging.md` §§2.2–2.2.2, 2.5, 2.6.1–2.6.2 and 2.6.8. The split's **Conflict surface and settled decisions [C184]** overrides older figures, including the parent's AC27. Use `mission/loop-view-bank.md` only for context. The controller owns unresolved values below. Keep the physics raw, capture the decision alongside each disputed oracle fixture and mirror it in the named package test.

## Execution and acceptance

- `obs/` is under `/Users/voightkampff/dev/sunholo-data/ll4-iter184`. `game/` maps to `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184`. See V1 for branches. All file lists are relative to these aliases. Never commit in the executor. After **each** run copy every created or modified file so far, including the controller-generated lock once available, into `mission/.snap/M<k>/` with k=1,2,3,4 (M2.1 → M1, …, M2.4 → M4). Preserve `obs/packages/observe/…` and `game/tools/…`. Include unchanged earlier deliverables. Compare each copy to its source. Exclude caches, mutation edits and logs.
- M2.1 supplies the expected values first. In each following run add the named tests first, capture the missing export or failing assertion, implement, then gate. Keep tests as short `test "OB-… name" { check…() }` bodies with pure helpers, local `./` imports and explicit external `pkg/sunholo/relativity/…` imports. Use SI and meaningful domain contracts. Validate positive lengths, masses, GM, required S/N, nonnegative time, seeing and density, positive S for inversion, nonnegative S for pixels. No rounding inside physics.
- Each ledger line is **one named test**. Assert every listed component separately inside that test, including every distance and both caps. Use the same ID prefixed by `oracle ` for M2.1. **4** means apply V4's lnRow rule to every numeric component. For nonzero x let q = 10^(floor(log10(abs(x))) − 3). Require finite x and abs(round(x/q)·q − expected) ≤ 1e−9·abs(expected), half away from zero. For **5** use exponent −4 instead of −3. Trailing zeroes count. **E** means exact zero, integer days, boolean, constructor or direct float equality for positive finite reuse values. **4+E** checks both, including the payload to four figures. **4+5** adds the altitude's fifth figure. † flags controller review. Never tune tolerances to hide disagreements.
- For each row the controller changes **only** the indicated production expression in a disposable copy, runs that file's interpreter and strict commands, observes that named test fail, restores and verifies green. Compile errors, other failures alone or a red baseline do not count. An unqualified mutation refers to the function named in the row's milestone. Existing module mutations are temporary. Each oracle row also has a single independent negative control in M2.1. Keep the check constants untouched throughout.
- Run each gate line independently and record rc and totals. Require matching names, positive counts, no skipped/failed new tests and zero strict fallbacks. Expect 307 + cumulative named additions in package discovery (V3). No new regressions in full discovery. **Finding** — full discovery was red at base. Report its actual rc, diff failing/skipped names and reasons against `mission/base/test_full.out`, specifically the seven missing Vec3 generators. Keep the raw command and continue to quality even on rc=1. Never use skip overrides. New contract-generated skips need explicit attribution and review. With 25, 20 and 9 successive new named tests, expect 332, 352 and 361 package passes. A matching baseline remains a finding. Quality must return 0 and “no gates”, with PUB016 and PUB011 deltas recorded. Label inaccessible checks **UNINFORMATIVE UNDER SANDBOX** and have the controller rerun them before acceptance.

## Check-value discrepancies

The ledgers below give the four-figure calculation alongside this reconciliation. Preserve the split's rounded text as a second check at its displayed precision where compatible. A two- or three-digit display cannot determine the missing digits. Literal fixtures and unrounded model fixtures get distinct labels. Controller adjudication is required before freezing conflicting expectations. No silent switches or expected failures.

1. **OB-223 / AC1.** OB-200 uses z = 13617733·2·10GM☉/c² = 2.68831173 AU (V5). At 100 ly, Rz/L = 2.71126328 m, so 2Rz/(10L) = 0.542252657 → **0.5423** and D → 5.423 m. The revised **0.5422** follows exactly from 2·2.711/10. The §2.2 heading's 2.685 AU yields 5.41584656 m and 0.5416. At 4 ly OB-200 yields 135.563 m, 13.56 vs the table's 135 and 13.5. At 20 ly it yields 27.1126 m and 2.711. Retain the mandated 0.5422 printed-input test and the independent WholeDisc test. Controller must settle the raw comparison. Never round imageRadiusM in production.
2. **OB-218–222 precision.** 2R/(6.71e−8 AU) = 1270.78883 → 1271, divided by 1024 gives 1.24100471 AU. 0.891/1024 = 0.000870117188 → 8.701e−4 (printed 8.70e−4). Fig. 4/5 give 0.780834896 and 1.69233071 Julian years vs 0.78 and 1.69. The paper's approximate 0.85/1.7 and 1300 m are comparisons. §2.2's 361 and 122 mean 360.624242 and 121.811709 at full precision. V27's 1054.5 is 1054.47168 before display. Never double round. Use focusAtImpactM = 603.902703 AU per §2.1. Literal 603.9 gives 1054.46537, 360.622083, cap 121.811163, same four figures. Archive, IWA, approach, dwarf, hover and hold table displays expand in M2.2. The printed 173.1 AU and a literal light-day 173.144633 AU give 7.341 and 7.339 respectively. Use labelled inputs.
3. **OB-224.** At 50 ly, 2500/3.37777486² = 219.11828 turns. 219 days as printed gives S/N 49.9865. Requiring complete turns gives 220 via max(3,ceil(turns)). Controller to decide displayed 219 vs required complete days. The other three dates agree. Do not feed rounded S/N back into timeToSnrS.
4. **OB-227.** 11/1024 m gives 1.074 cm as implied by 1.07 cm. A literal 4·2.7/1024 gives 1.055 cm. Preserve both fields pending a choice for the walker. 12756 km and 2R = 12756.2 km both give 12.46 km/px.
5. **OB-228.** At 1000 km, 0.00604386959·86400/c = 1.74183946e−6 kg/day, **1.742 mg**, 52.26 mg/30 d and 0.6362 g/Julian year. §2.6.1 says 1.7 µg, 52 µg and 0.64 mg, a factor of 1000 in the unit labels. AC17 agrees with SI. Controller to correct the table. At 400 km 1.49243633e−3 kg/day gives 44.77 g and 0.5451 kg for the same spans.
6. *(Controller ruling D6 supersedes "exactly 104870 m" below: the build chains the unrounded 104,867.4 m from `floatAltitudeM`.)* **OB-229–232.** Interpolation gives 104867.378 m → 104.9 km at four figures and 104.87 at five. Use exactly 104870 m for burns and optics. The split omits the air rotation input. Assuming equatorial prograde co-rotation with period 86164 s gives 472.74618 m/s, ½(8090.41445−472.74618)² = 2.90144349e7 J/kg from 1000 km and √(GM/rf)−472.74618 = 7368.4421 m/s to local orbit. A solar day gives 2.90242725e7 and 7369.73339. Confirm the former assumption. Pass air speed explicitly.
7. **OB-221 class input.** Seconds, diameter and sample alone determine the branch but cannot determine earned n, which also varies with S and target. Proposed three-argument binding below groups the integration inputs in T. Confirm this type choice with the controller. No hidden default S, assumed target or replacement of n by the sampling cap.

## M2.1 · Freeze the independent OB-218–232 oracle and reconcile the printed checks

**35 minutes** · target 210 changed lines · first run

Files include `game/tools/view_bank_imaging_ref.py`, `game/tools/python-allowlist.txt`.

Make the oracle a permanent game-repo deliverable for the controller to commit. Add exactly one tab-separated line `tools/view_bank_imaging_ref.py	oracle` (V2). Give the PR reason as independent numeric checks for both engines. No Makefile changes, runtime imports, third-party packages, shelling out to the package or generated golden file.

Use stdlib Python. Plan `lens_rows() -> dict`, `surface_rows() -> dict`, `flight_rows() -> dict`, `budget(distance_m: float, centre_m: float, width_m: float) -> tuple`, `check(rows: dict) -> int` and `main() -> int`. Recompute **all** numerical and class rows of M2.2–M2.4, including every column, using the arithmetic below. Use independent quadrature for both the Planck band and, for OB-200, the integer Bessel integral Jₖ(x) = ∫₀^π cos(kθ−x sinθ)dθ/π (check convergence at 32768 and 65536 panels). Store expected tuples by name, original precision and units from the split, plus controller resolutions of † items. Print raw values by default. `--check` compares the complete key set, cardinality, finiteness, units, display checks and four-figure entries and returns nonzero with ID, actual and expected on any mismatch. No computation of expected values from the result under test. While decisions remain open, surface discrepancies and keep the affected checks red.

Single negative control **for each** `oracle <ID>` in the three ledgers below, including reuse rows using independent formulas, is to negate that ID's first positive numeric output expression in its row builder (for rows with no numeric field or only a zero and a class, swap the constructor). Its matching production mutation is the last column of the same ledger line once AILANG exists. For E reuse rows compare exact model relationships within Python, and verify actual delegation only in AILANG and source review. No cross-language bit assertion.

For density provenance, try the published NOAA/NASA/USAF *U.S. Standard Atmosphere, 1976*, Table I during the build if reachable. Record source, table, units and four supplied densities in oracle comments, or retain **not opened**. Treat differences as findings. No atmosphere extrapolation or model in observe.

### M2.1 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 && python3 -B tools/view_bank_imaging_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 && make python-guard
```

## M2.2 · Disc geometry, lens integration and resolution class (AC1)

**30 minutes** · target 215 changed lines · after M2.1

Files include `obs/packages/observe/imaging_test.ail`, `obs/packages/observe/imaging.ail`.

Add pure `sunholo/observe/imaging`. In signatures below and throughout the plan, untyped scalars and omitted returns mean `float`. Lengths are metres, times seconds, angles radians. Use `imaging_test.ail` for this ledger. Export the types and functions below.

- `discResolutionElements(radiusM, distanceM, lambdaM, apertureM)` = (2R/L)/(1.22·photon.diffractionRad(λ,D)). Use photon.separationRad, innerWorkingAngleRad and observable for sky and IWA controls. Compute the Rayleigh angle from disc geometry. Use 10 m at 550 nm, IWA factor 3.5. Compare separation at 1 AU to the visible IWA. Compute inverse range from the 1 AU count.
- `deconvolutionPenalty(imageM,n,sampleM)` = 0.891D/(n²d). `lensImageTimeS(n,imageM,sPerRootS,sampleM,snrR)` = snrR² n⁶ d²/(0.891²D²S²). For Fig. 5 feed 50·penalty(D,512,2) as snrR. Also check T = 512²(50/S)². S at 650 AU is 1.23851243 for 1 m and 3.50304216 for 2 m. D = 1339.94906 m at 30 pc.
- `snrPixels(tS,imageM,sPerRootS,sampleM,snrR)` = [T·(0.891DS/(snrR·d))²]^(1/6). `lensImagePixels(tS,imageM,sPerRootS,sampleM,snrR)` = min(D/d,snrPixels). No floor, discrete pixel conversion or minimum of one.
- `Exposure = {seconds:float, sPerRootS:float, snrR:float}`, `ImagingClass = WholeDisc | Resolved(float)`, `imagingClass(t:Exposure,imageM,sampleM) -> ImagingClass`. Return WholeDisc iff t.seconds = 0 or D/d < 1. Otherwise return Resolved(lensImagePixels(…)). For the cap boundaries use d=10, S=10 and target 5. Check constructors by match and check n separately, including zero and the low-S case.
- Use V4–V6. Earth radius 6378100, AU 149597870700, ly 9460730472580800, pc 648000 AU/π, Julian year 31557600 s. Let L be target distance, D = 2·imageRadiusM(R,z,L). At impact 1.05, z = (1.05·695700000·c)²/(4GM☉). Set r=z/(650 AU). Use coronaLimitedSnrPerRootS with both Earth factors 1, S = 1.68 d^1.5 (30 pc/L) r^1.7 / √(1+0.79/r^5.1+0.05r^2.65). This gives 31.6739885 at 30 pc for 10 m. Use d = 10 m except where specified, T = 600 and 7776000, target 5, km/px = 12756.2/n. For the dwarf use starCoronaSnrPerRootS and z/5, S scaled by (5772/3100)². For hover use √blurPhotonRate = √[80100 d² √(10/r) (30 pc/L)], Δv = hoverAccelMs2(10GM☉,z)·T, photonDriveMassKg(1,Δv).
- For the fall, feed darkLensSnrPerRootS and compare darkLensPhotonRate to the OB-200 point-limited value. Oracle uses min(blur, 0.0354 d² (30 pc/L)²·4π²rs/λ·(J₀²+J₁²)), x=πd√(2rs/z)/λ at 1 µm and rs=20GM☉/c². The printed input and raw OB-200 checks stay separate.

| Named test | Inputs and outputs in order | Expected | Rule | Single production mutation |
|---|---|---|---|---|
| OB-218 sky4 | 4 ly, archive 1″ and 0.25″ px, disc mas, ship elements, 1 AU mas, clears IWA | 6.953e-5, 2.781e-4, 0.06953, 0.005024, 815.4, yes | 4+E | discResolutionElements numerator 2R → R |
| OB-218 sky20 | 20 ly, same columns | 1.391e-5, 5.562e-5, 0.01391, 0.001005, 163.1, yes | 4+E | discResolutionElements denominator 1.22 → 1 |
| OB-218 sky100 | 100 ly, same columns | 2.781e-6, 1.112e-5, 0.002781, 2.009e-4, 32.62, no | 4+E | photon.observable comparison ≥ → < |
| OB-218 angles | Rayleigh mas, IWA mas at 550 and 1000 nm | 13.84, 39.71, 72.19 | 4 | photon.innerWorkingAngleRad drop iwaScales |
| OB-218 approach | elements at 1, 1270.8, 173.1, 50, 10, 1.2410 AU, inverse AU at 1024 px and elements at a light-day | 1271, 1.000, 7.341, 25.42, 127.1, 1024, 1.241, 7.339 | 4 | discResolutionElements aperture D → D/2 |
| OB-219 sampled | D=10240 m, n=1024, d=10 m | 8.701e-4 | 4 | deconvolutionPenalty 0.891 → 1 |
| OB-220 fig4 | 30 pc, 650 AU, 1 m, 128, reconstructed 3.5. Diameter m, S, Julian years | 1340, 1.239, 0.7808 | 4 | lensImageTimeS n⁶ → n⁴ |
| OB-220 fig5 | same plane, 2 m, 512, convolved 50. S, reconstructed target, years | 3.503, 0.1139, 1.692 | 4 | lensImageTimeS d² → d |
| OB-221 sun4 | 4 ly. solar focus AU, S at 30 pc, cap, 600 s n and km/px, 90 d uncapped, earned n and km/px | 603.9, 31.67, 3045, 217.6, 58.63, 1054, 1054, 12.10 | 4 | snrPixels sixth root → fifth |
| OB-221 sun8p3 | 8.3 ly, same columns | 1468, 133.7, 95.38, 648.2, 648.2, 19.68 | 4 | snrPixels T → 2T |
| OB-221 sun20 | 20 ly, same columns | 609.1, 74.41, 171.4, 360.6, 360.6, 35.37 | 4 | lensImagePixels round final n |
| OB-221 sun100 | 100 ly, same columns | 121.8, 25.45, 501.3, 123.3, 121.8, 104.7 | 4 | lensImagePixels return uncapped n |
| OB-221 optics | 100 ly, 1 m sampler cap and n at 90 d. Solar 2.1 R☉ pupil at 1 µm, m and elements | 1218, 84.02, 790.0, 1.615e4 | 4 | snrPixels drop S² |
| OB-221 dwarf | 0.2 solar mass and radius, 3100 K. AU then n at 4,20,100 ly | 120.8, 609.1, 121.8, 24.36 | 4 | lensImagePixels cap D/d → 2D/d |
| OB-221 zero | T=0, D/d=2, n and class | 0, WholeDisc | E | imagingClass delete zero-time branch |
| OB-221 below | T=600, D/d=0.999, n and class | 0.9990, WholeDisc | 4+E | imagingClass threshold 1 → 0.99 |
| OB-221 equal | T=600, D/d=1 | Resolved(1.000) | 4+E | imagingClass < → ≤ |
| OB-221 above | T=600, D/d=1.001 | Resolved(1.001) | 4+E | imagingClass round payload |
| OB-221 faint | T=1, D=d=10 m, S=1, target=5. Class follows geometry even below one earned element | Resolved(0.5627) | 4+E | imagingClass test n<1 instead of D/d<1 |
| OB-222 dark | hover 10 M☉, 4,20,100 ly, √blur per √s and earned n for each | 2.535e4/3045, 1.134e4/609.1, 5071/121.8 | 4 | lensImagePixels min → max |
| OB-222 hold | 90 d, Δv m/s and kg for 1 kg | 1.264, 4.218e-9 | 4 | survey.hoverAccelMs2 denominator r² → r |
| OB-223 fall | OB-200 start AU, D m and ratio at 4,20,100 ly | 2.688, 135.6/13.56, 27.11/2.711, 5.423/0.5423 † | 4 | lens.imageRadiusM R → 2R |
| OB-223 printed geometry | §2.2 literal 2.685 AU, D m and ratio at 4,20,100 ly | 135.4/13.54, 27.08/2.708, 5.416/0.5416 † | 4 | lens.imageRadiusM z → z/2 |
| OB-223 ratio | AC1 printed radius 2.711 m, d=10, OB-200 S, 90 d. Check D/d and earned n individually | 0.5422, 0.5422 † | 4 | lensImagePixels clamp minimum to 1 |
| OB-223 spectrum | OB-200 raw 100 ly, radius m, dark photons/s, S, class separately from ratio | 2.711, 2.089e8, 1.445e4, WholeDisc | 4+E | imagingClass remove sub-aperture branch |

### M2.2 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 && python3 -B tools/view_bank_imaging_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test imaging_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode imaging_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
```

## M2.3 · Photometry, kernel, surface resolution and orbital transfers (AC17, AC27)

**30 minutes** · target 235 changed lines · after M2.2

Files include `obs/packages/observe/imaging_surface_test.ail`, `obs/packages/observe/imaging.ail`, `obs/packages/observe/survey.ail`.

Add the following pure exports and use `imaging_surface_test.ail` for this ledger. Keep imaging independent of survey. Compose both modules in tests.

- **imaging** — `lightCurve(b:Budget,targetSnr) -> {hourSnr:float, turns:float, wholeTurns:float}` uses photon.snr(S,B,dark,3600) and timeToSnrS(target,S,B,dark)/3600 for unrounded turns. Require positive signal. Check wholeTurns = max(3,ceil(turns)) subject to the 50 ly decision. One turn is 24 h for these fixtures. Use planetBudget(sunBlackbody(), planetContrast(0.2,R,AU,π/2), L, 551e−9, 551/88, referenceInstrument(), referenceZodi()) and cross-check signal via photonRate with bandOf(551e−9,88e−9). O₂ controls take 760 nm, resolving power 140, threshold 5. For reach use test-only bisection on raw turns (1–100 ly, 40 iterations or verify the four-figure rounding interval ends). Test the IWA separately.
- Independent arithmetic (V7) integrates 2c/[λ⁴ expm1(hc/(λk·5772))] over the top hat by Simpson's rule, 512 panels. Multiply by π(R☉/L)²·π·25·0.04 to obtain star rate P. With arc = π/648000, Ω = π(0.7λ₀/(10 arc))², S = P·0.2(R/AU)²/π and B = 1e−10 P + P(10 pc)·10^1.924·Ω·(10^−9.2+4.5·10^−8.8). Keep dark 0.00576 separate. S/N = 60S/√(S+B+dark), turns = (50/SNR)². Raw S/N for 4,10,20,50 ly = 67.8873075, 26.4551016, 12.1681357, 3.37777486. Turns = 0.542453904, 3.57207971, 16.8846446, 219.11828.
- **imaging** — `kernelWeight(longitudeRad,phaseRad)` = max(0,cos φ)·max(0,cos(φ−α)). Use φ = α/2 at peak, 135° hidden and −45° unlit for quadrature. `kernelFwhmRad(phaseRad)` = acos((1−cos α)/2) on [0,π]. Convert to degrees only in tests. Raw widths 76.8394496°, 67.1994477°, 60°. Only the mathematical light-curve kernel belongs here.
- **imaging** — `groundResolution(heightM,lambdaM,apertureM,airM) -> {diffractionM:float,trueM:float}`. Use δ = 1.22·λh/D and √(δ²+air²). For 550 nm, 10 m and 0.046 m air the 400/1000 km sums give 0.0532577281/0.0813536109 m. Optical cutoff λh/D serves as a control. Processed stops at δ. `pixelScaleM(fieldM,widthPx)` = field/width for positive width. At 1024 px the 1000 km, 10 km and 100 m fields give 976.5625, 9.765625 and 0.09765625 m. Check which limit binds, including pixel dominance for orbit, region and landscape versus both True values.
- **survey** — `Burn = {dvMs:float,massKg:float,lightJ:float}`, private `burn(mEffKg,dvMs) -> Burn` reuses photonDriveMassKg, light = m·c·Δv. `deorbitToFloat(gmM3S2,radiusM,h1M,hfM,mEffKg,airMs) -> {burn:Burn,airJPerKg:float}`, `climbFromFloat(gmM3S2,radiusM,hfM,mEffKg,airMs) -> Burn`. For h1 > hf, a = radius+h1, f = radius+hf, μ = 3.986004418e14 supplied by tests (V4). Use circularSpeedMs and Δv = √(μ/a)·(1−√(2f/(a+f))). Air takes ½(√(2μa/[f(a+f)])−airMs)² per kg. Climb Δv = √(μ/f)−airMs for 0 ≤ airMs ≤ circular speed. Use the co-rotation fixture above and 1 kg. Burns yield 241.292423 and 85.8136672 m/s. At the float δ=0.007036777, RSS=0.0465351075 m. Divide 2.7 by each unrounded value.

| Named test | Inputs and outputs in order | Expected | Rule | Single production mutation |
|---|---|---|---|---|
| OB-224 controls | OB-3, OB-10 signal/s, OB-15 hours at 10 pc in O₂ | 1.157e-10, 2.215e-3, 20.68 | 4 | photon.planetContrast drop Lambert factor |
| OB-224 at4 | 4 ly, signal/s, background/s, S/N per hour, raw turns, whole days | 2.411, 2.124, 67.89, 0.5425, 3 | 4+E | lightCurve remove floor of 3 |
| OB-224 at10 | 10 ly, same columns | 0.3858, 0.3740, 26.46, 3.572, 4 | 4+E | lightCurve ceil → floor |
| OB-224 at20 | 20 ly, same columns | 0.09644, 0.1239, 12.17, 16.88, 17 | 4+E | lightCurve pass zero dark to snr |
| OB-224 at50 | 50 ly, same columns, include achieved S/N at 219 turns | 0.01543, 0.05394, 3.378, 219.1, 220 † vs 219, 49.99 | 4+E | lightCurve timeToSnrS divisor 3600 → 360 |
| OB-224 reach | 3,30,365.25 continuous turns, limit ly. Census IWA mas and reach ly, 0.059 AU at 5.96 ly mas and visible | 9.207, 25.19, 58.36, 39.78, 81.99, 32.29, no | 4+E | lightCurve halve target in timeToSnrS |
| OB-225 width57 | phase 57°, width ° and weight at peak | 76.84, 0.7723 | 4 | kernelFwhmRad halve result |
| OB-225 width77 | phase 77°, width ° | 67.20 | 4 | kernelFwhmRad minus cos → plus cos |
| OB-225 width90 | phase 90°, width °, weight at 45°, hidden and unlit weights | 60.00, 0.5000, 0, 0 | 4+E | kernelWeight omit visibility clip |
| OB-226 low | 400 km, diffraction, RSS, optical cutoff cm | 2.684, 5.326, 2.200 | 4 | groundResolution omit air² |
| OB-226 high | 1000 km, same, vacuum equals diffraction | 6.710, 8.135, 5.500, 6.710 | 4 | groundResolution Rayleigh 1.22 → 1 |
| OB-227 orbit | 2R and printed 12756 km at 1024, km/px, master width recovered from 2R | 12.46, 12.46, 1024 | 4 | pixelScaleM divide by width−1 |
| OB-227 region | 1000 km, m/px | 976.6 | 4 | pixelScaleM halve field |
| OB-227 landscape | 10 km, m/px | 9.766 | 4 | pixelScaleM divide by 1000 |
| OB-227 ground | 100 m, cm/px, pixel exceeds True at both heights | 9.766, yes/yes | 4+E | pixelScaleM multiply by width |
| OB-227 individual | 11 m and 4×2.7 m fields, cm/px. True/pixel at 1000,400 km for 11 m, diffraction exceeds pixel at both | 1.074, 1.055 †, 7.573, 4.958, yes/yes | 4+E | pixelScaleM round field before dividing |
| OB-230 from1000 | 1000 km to 104870 m. Δv m/s, mass kg, light J, air J/kg | 241.3, 8.049e-7, 7.234e10, 2.901e7 | 4 | deorbitToFloat omit air speed subtraction |
| OB-230 from400 | 400 km to same perigee, Δv m/s, mass kg, light J | 85.81, 2.862e-7, 2.573e10 | 4 | deorbitToFloat replace apogee transfer speed by circular speed |
| OB-232 float | 104870 m, diffraction mm, RSS cm, 2.7 m True and diffraction counts | 7.037, 4.654, 58.02, 383.7 | 4 | groundResolution RSS → sum |
| OB-232 climb | local circularisation from co-rotation, m/s, kg, J | 7368, 2.458e-5, 2.209e12 | 4 | climbFromFloat omit air speed |

### M2.3 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 && python3 -B tools/view_bank_imaging_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test imaging_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode imaging_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test imaging_surface_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode imaging_surface_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
```

## M2.4 · Relativity 0.15.0, drag, float, wind and observe 0.10.0 release checks (AC1, AC17, AC27, AC-I1, AC-I2)

**35 minutes** · target 230 changed lines · after M2.3

Files include `obs/packages/observe/ailang.toml`, `obs/packages/observe/ailang.lock`, `obs/packages/observe/imaging_test.ail`, `obs/packages/observe/survey.ail`, `obs/packages/observe/_smoke.ail`, `obs/packages/observe/CHANGELOG.md`, `obs/packages/observe/README.md`, `obs/packages/observe/AGENT.md`.

1. **Dependency first.** Change only the manifest pin to exactly 0.15.0 at first. The **controller outside the sandbox** runs the first four commands in order, regenerating the tracked registry lock and checking the pre-wrapper suite against M2.3. The first command is controller-only. Confirm only expected resolver metadata and dependency hashes/exports changed, and that all original 307 tests still pass. No manual hash, path substitution or sibling package edit. A resolution failure blocks bubble verification. The executor continues with independent release edits and snapshots the controller's lock with the rest.
2. Add the ledger rows first to `imaging_test.ail` (AC-I1). In **survey**, export `floatDensityKgM3(mEffKg,rM)` delegating directly to bubble.floatDensity and `floatAltitudeM(rho,rho100,rho110)` = 100000+10000·log(rho100/rho)/log(rho100/rho110), with positive bracketing densities and rho100 > rho110. Pass 5.604e−7 and 9.708e−8. The independent oracle uses 3m/(4πR³). No call to standardDensity1976 above 86 km (V8).
3. In **survey**, export `Load = {forceN:float,kgPerS:float,beamW:float}`, `orbitDrag(rho,vMs,rM) -> Load` and `holdAgainstWind(rho,wMs,rM) -> Load`. Each passes its speed unchanged to bubble.windForce, then to private `driveLoad(forceN) -> Load` for F/c and F·c. No extra physics in either wrapper. Use 100 m, 1 kg, c=299792458. For 400 and 1000 km pass 2.803e−12 and 3.561e−15 kg/m³, v=circularSpeedMs(μ,R+h) = 7668.57911 and 7350.15706 m/s. Use orbitPeriodS and vR/(R+h) for controls. For wind use the raw float density. Oracle F=ρv²πr². Multiply rates by 86400, 30·86400 and 31557600 only in tests. Review the three source calls as well as equality tests, since equal bits alone cannot detect an identical reimplementation.
4. Finish `ailang.toml` with version 0.10.0, retain the pin, update dependency comment, append `"sunholo/observe/imaging"` to [exports].modules, preserve survey and all prior modules and the IO ceiling, extend description and ai_summary. Set [release] kind = **"feature"** (mission directive, V9). Replace the stale flash release comment. Lead CHANGELOG with 0.10.0, additive APIs, pin, limits, oracle and VM checks. Document both modules, SI units, domains, exposure/class example, continuous caps, short holds, photometry, density provenance, supplied GM, rotation, test files and probe in README and AGENT.md.
5. In `_smoke.ail` add pure `imagingProbe(n:int) -> [float]` with 24 fixed values (first OB-218 Earth at 4 ly, at least one per OB, include class tags/payloads, both loads and burn), then n deterministic four-float samples of continuous n, turns, RSS and beam. Use small pure helpers and a flat list. **imagingProbe parity** requires both successful executions, equal bytes and numeric sentinel. Its mutation is discResolutionElements 2R → R, which fails the sentinel even if both engines agree. **smoke main imaging** adds a private `imagingOk() -> bool` checking the same first value to four figures and length 56 for n=8 to the existing main verdict. Require stdout beginning `OK:` and reject `FAIL:` even on rc=0. Mutate imagingProbe's fixed first entry to zero. Use main on the interpreter and the pure probe on both engines (V10). Keep the probe independent of main. Report strict VM rejections, factor large bodies into small named helpers and rerun. Never permit evaluator fallback.

| Named test | Inputs and outputs in order | Expected | Rule | Single production mutation |
|---|---|---|---|---|
| OB-228 low | 400 km. m/s, N, m/s² for 1 kg, kg/s, kg/day, kg/30 d, kg/Julian year, W | 7669, 5.178, 5.178, 1.727e-8, 1.492e-3, 0.04477, 0.5451, 1.552e9 | 4 | driveLoad kg/s F/c → F/(2c) |
| OB-228 high | 1000 km, same columns plus period min, ground km/s | 7350, 6.044e-3, 6.044e-3, 2.016e-11, 1.742e-6, 5.226e-5, 6.362e-4, 1.812e6, 105.1, 6.354 † | 4 | driveLoad power F·c → F/c |
| OB-228 reuse | both input densities and circular speeds, force and both conversions versus direct bubble call | exact N, kg/s, W | E | orbitDrag pass v/2 |
| OB-229 buoyancy | 1 kg, 100 m, kg/m³ then km, also check 104.87 to printed precision | 2.387e-7, 104.9 and 104.87 | 4+5 | floatAltitudeM log ratio → linear density fraction |
| OB-229 anchors | ρ=5.604e-7, 9.708e-8, km | 100.0, 110.0 | 4 | floatAltitudeM replace 10000 by 1000 |
| OB-229 reuse | 1 kg/100 m and 1.37 kg/93 m versus bubble.floatDensity | exact kg/m³ | E | floatDensityKgM3 pass r+1 |
| OB-231 wind50 | 50 m/s. N, kg/s, kg/day, W | 18.75, 6.254e-8, 5.404e-3, 5.621e9 | 4 | holdAgainstWind pass w/2 |
| OB-231 wind20 | 20 m/s, same | 3.000, 1.001e-8, 8.646e-4, 8.994e8 | 4 | driveLoad kg/s F/c → F·c |
| OB-231 reuse | both winds plus ρ=2.4e-7, w=−13, r=93. Compare N to bubble.windForce and both conversions to direct expressions | exact N, kg/s, W | E | holdAgainstWind pass 2ρ |

### M2.4 gates

```sh
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang lock
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang lock --check
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && grep -F '"sunholo/relativity" = "0.15.0"' ailang.toml && grep -F '"sunholo/relativity/bubble"' ailang.lock && grep -F '"version": "0.15.0"' ailang.lock
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 && python3 -B tools/view_bank_imaging_ref.py --check
cd /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 && make python-guard
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang check --package .
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test imaging_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode imaging_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test imaging_surface_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode imaging_surface_test.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --caps IO --entry main _smoke.ail
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && python3 -B -c 'import subprocess as s, json, math; run=lambda flags:s.check_output(["/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang","run","--quiet","--relax-modules",*flags,"--entry","imagingProbe","--args-json","64","_smoke.ail"]); x=run([]); y=run(["--bytecode","--strict-bytecode"]); v=json.loads(x); assert x==y and len(v)==280 and all(map(math.isfinite,v)) and abs(v[0]-0.00502358943)<1e-10; print(len(x),"identical bytes")'
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe && /Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang pkg quality
```

## Verification log

Commands below start at the mission workspace unless marked **P**, which means `cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe` first. Observations apply to the base only. Gate blocks above are future commands. Numeric re-derivations used an in-memory `python3 -B -` calculation with math, the inputs and equations in the milestone sections, and no generated source files. These are independent model results, not runs of future APIs.

**V1 · Identity.** `git -C obs rev-parse --short HEAD` → `9f872ba`. `git -C obs branch --show-current` → `feat/observe-0.10.0-imaging`. `git -C /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184 branch --show-current` → `mission/stapledon-iter184-ll4`. P `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang version` → `AILANG v1.0.0`, `Commit: 32083c8`. `sed -n '76,98p' mission/loop-view-bank-imaging.md` → continuous cap, 0.5422 and WholeDisc, both holds. `grep -nE 'AC17|7,368|2.901|perigee|OB-22[45]' mission/loop-view-bank.md` → parent §§2.5/2.6.8 and AC17 at line 821.

**V2 · Game oracle.** `cat /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184/tools/python-allowlist.txt | head -55` → `tools/rng_ref.py	oracle` and PR reason requirement. `grep -A7 '^python-guard:' /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184/Makefile` → `@sh tools/python_guard.sh`. `cat /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184/tools/python_guard.sh | head -55` → tracked Python via git ls-files, tab fields, file existence and role checks. Check the new path explicitly before the controller tracks it. `grep -nE 'censusBand|0\.000000551|0\.551' /Users/voightkampff/dev/sunholo-data/stapledons-godot-iter184/sim/evidence.ail` → line 238 passes tel.censusBand to photonRate.

**V3 · Controller baseline.** `for f in mission/base/*.out; do echo $f $(cat ${f%.out}.rc); tail -6 "$f"; done` and `grep -E 'tests:|never ran' mission/base/test*.out | tail -6` → the following recorded results at 9f872ba. These commands label the controller's runs in P.
- `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --package .` → rc=0, 307 tests, 307 passed, 0 failed, 0 skipped.
- `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test` → **rc=1**, 892 tests, 411 passed, 0 failed, 481 skipped, “7 properties never ran (no generator)”. `sed -n '1608,1640p' mission/base/test_full.out` → Vec3 in lightcone.ail at 31, 53, 65, 79, 80, 98 and 99 (seenAt, triangleExcess, onBeamLine, linkWindow twice, earthRate twice).
- `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang pkg quality` → rc=0, “no gates”, PUB016 28 skipped contracts, PUB011 118 exports without contracts. `head -20 mission/base/quality.out` → 97/155 verified, 0 refuted, release feature, 14 test files.

**V4 · Conventions and constants (P).** `head -40 lens_test.ail` → lnRoundSf zero guard, power-of-ten quantum, lnRow residual ≤1e−9·abs(printed). `head -42 flash_test.ail` and `cat flash.ail` → named helpers to avoid #1456, ./constants, pure functions, domain contracts. `cat constants.ail` → SI h=6.62607015e−34, k=1.380649e−23, c=299792458, AU, parsec and Julian ly as used above. `grep -niE 'earthGm|gmEarth|3\.986|3986004|solarGmM3S2\(\) ->|earthRadiusM\(\) ->' *.ail` → only constants.ail:45 earthRadiusM 6378100 and lens.ail:76 solarGmM3S2 1.3271244e20. No Earth GM found. `grep -n 'OB-\(21[89]\|22[0-9]\|23[0-5]\)' *.ail | head -15` → only flash OB-233–235 references (positive control). `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang docs std/math` → acos radians, ceil, floor and round half away from zero.

**V5 · Lens (P).** `sed -n '84,96p;155,172p' lens.ail` and `grep -nE 'weakDeflection\(' -A6 ../relativity/schwarzschild.ail | head -10` → R/weakDeflection(R/rs), 2/b and aperture argument. `sed -n '380,$p' lens.ail` → Eq.126 coefficient 1.68, powers 1.5 and 1.7, blur normalization 80100, point coefficient 0.0354, dark minimum, radius Rz/L. `sed -n '149,216p' lens_test.ail` → OB-197/198 S 1.239/31.67, OB-200 uses 13617733 rs and checks 2.711 m, 2.089e8 and 1.445e4.

**V6 · Survey (P).** `sed -n '189,247p' survey.ail` → photonDriveMassKg mΔv/c, hoverAccelMs2 GM/r², circularSpeedMs √(GM/r), orbitPeriodS 2πr/v. `grep -niE 'snr|ms|geometry' survey_test.ail | tail -9` → svRow checks including 2.688 AU and 708.9 m/s/day at the fall start.

**V7 · Photons (P).** `grep -vE '^--|^$' photon.ail` → photonRate integrates Planck photons via planckTail, planetBudget takes resolving power and returns separate signal/background/dark, snr and timeToSnrS as in M2.3. `sed -n '14,92p' photon_test.ail` → phVBand 551/88 nm, 0.2 Lambert albedo, phO2M 760 nm, OB-10 2.215e−3. `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --entry referenceInstrument photon.ail` → 10, 0.04, 1e−10, 3.5, 192, 3e−5, 0.7. `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --entry referenceZodi photon.ail` → local 1 at 23, exo 4.5 at 22, host 4.81.

**V8 · Pin risk.** `git -C obs show origin/main:packages/relativity/ailang.toml | grep -E '^version|^  ".*bubble'` → 0.15.0, sunholo/relativity/bubble. P `grep -E '^version' ../relativity/ailang.toml` → 0.14.1. `git -C obs show origin/main:packages/relativity/bubble.ail | sed -n '29,41p;62,68p;207,220p'` → mEff/displacedVolume, 0≤zM≤86000, rho·speed²·π·r². P `grep -hn '^import pkg/' *.ail | cut -d' ' -f2 | sort -u` → geodesic, hyper, kinematics, optics, schwarzschild. P `for f in geodesic hyper kinematics optics schwarzschild; do git show origin/main:packages/relativity/$f.ail | cmp - ~/.ailang/cache/registry/sunholo/relativity/0.14.1/$f.ail && echo "$f identical"; done` → all five identical. No direct source break predicted.

P `git ls-files ailang.lock` → ailang.lock. `cat ailang.toml ailang.lock` → dependency and registry lock 0.14.1, old content and interface hashes, no bubble export. `ls ~/.ailang/cache/registry/sunholo/relativity` → includes 0.14.1, no 0.15.0. `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang lock --help` → lock resolves and writes, --check verifies without writing. The lock must change. Actual 0.15.0 resolution and post-pin regression tests are **UNINFORMATIVE UNDER SANDBOX** under the two-file restriction and absent cache. No lock command executed beyond help.

**V9 · Release (P).** `head -23 CHANGELOG.md` → 0.9.0 feature, additive flash, 0.14.1 retained. `grep -nE '^(#|.*strict-bytecode)|flash|0\.9\.0' README.md AGENT.md CHANGELOG.md | head -85` → README module list at 32, AGENT usage at 176 and tests at 340–380. `cat ailang.toml ailang.lock` → 0.9.0, description, ai_summary, exports through survey/flash, max IO, kind feature.

**V10 · Engine evidence (P).** `sed -n '16,26p' _smoke.ail` and `sed -n '195,225p' _smoke.ail` → pure float vector sweep, main IO. Ran these invocations via subprocess, capturing raw stdout.

```sh
cd /Users/voightkampff/dev/sunholo-data/ll4-iter184/obs/packages/observe
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode lens_test.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode flash_test.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode photon_test.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang test --strict-bytecode survey_test.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --entry flashProbe --args-json 64 _smoke.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --bytecode --strict-bytecode --entry flashProbe --args-json 64 _smoke.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --caps IO --entry main _smoke.ail
/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --bytecode --strict-bytecode --caps IO --entry main _smoke.ail
```

Tests passed 48, 3, 51 and 13 respectively, zero fallbacks. Each flashProbe returned 5387 bytes, Python byte comparison True. Interpreter main printed `OK: sunholo/observe`, hint 20.67615322209714 h and corona 1.2385124317011358. **Finding** — strict main rc=1, BC001 at _smoke.ail:224, “register allocator: contiguous block of 3 would exceed 256”. This is a pre-existing oversized entry body. Inline tests and properties run on the evaluator per the strict test diagnostic. Require native named tests and independently invocable probe parity. P `/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin/ailang run --quiet --relax-modules --entry imageRadiusM --args-json '[6378100,402160000000,946073047258080000]' lens.ail` → CLI entry takes 3 parameters, supports 0 or 1. This is a CLI limitation on direct calls. The probe takes one integer.

## Out of scope

- Sim pin and attended parent AC2 PR.
- All game kernel, screen, key and replay rules from parent M3 onward.
- LL-5.
- LL-6.
- Publishing (controller only after judge).
