design_docs/planned/r3/loop-landing-contact.md — Milestone M1 (AC1, AC2)

# LL-2 · Landing and contact package arithmetic

Iteration 182 · R3-LOOP-LANDING-M1 · approved R3-LOOP-LANDING-CONTACT, local copy `mission/loop-landing-contact.md` (D below). D-212 answer A, Mark, 2026-12-17 releases this work now. The M0 intact-air finding at D805–816 affects M5. It does not change the entry, fluence or flash inputs.

Deliver additive sunholo/relativity 0.15.0 and sunholo/observe 0.9.0. Preserve every old export, test, pin and effect ceiling. Per controller, observe 0.8.0 is the registry high and the unshipped view bank also claims 0.9.0. The controller re-checks availability before publishing. Use 0.9.0 only if free, otherwise return the collision for version coordination and rerun release gates after renumbering. No publication by the executor.

**Excluded** — AC3, the sim pin and `make loop-test loop-parity` belong in an attended PR against `play/loop-lab`. Leave the game’s `data/lore/physics/higgs-bubble.md`, all design repo and registry edits, OB-218..OB-232, kernel code, escape and later milestones alone.

## Controller amendments (iteration 182, binding; they override the text below where they differ)

**A1 · The Earth reference is the exact US Standard Atmosphere 1976, not a 10 km lookup.** V8 shows the doc's 62.0 / 23.9 / 46.5 km reproduce only on a coarse 10 km log-interpolated grid; the plan's own 2 km grid already gives 62.06 / 23.89 / 46.31. The controller measured the exact layered model (geopotential H = r0 z/(r0 + z), r0 = 6,356,766 m; g0 = 9.80665; R* = 8.31432 J/(mol K); M0 = 0.0289644 kg/mol; base 101,325 Pa and 288.15 K; layers at H = 0, 11, 20, 32, 47, 51, 71 km with lapse rates −6.5, 0, +1.0, +2.8, 0, −2.8, −2.0 K/km; the hydrostatic closed forms, power law for L ≠ 0 and exponential for L = 0; valid to 86 km geometric): **62.0648 / 23.8921 / 46.3006 km** for 1 t / 200 t / 6,892 kg, and densities 1.22500 (0 km), 0.413510 (10 km), 1.02688e−3 (50 km), 3.09678e−4 (60 km), 1.84580e−5 (80 km) kg/m³, which match the PDAS table to its printed digits. Implement `standardDensity1976(zM)` (exact layers, 0 ≤ z ≤ 86,000 m) and `standardFloatAltitude1976(mEff, r)` (invert it by bisection to < 1e−6 m, or analytically per layer, your choice; no lookup table, no extrapolation above 86 km: require floatDensity ≥ ρ(86 km)). HB-151 / HB-152 / HB-153 are asserted to **4 significant figures as AC1 requires: 62.06 / 23.89 / 46.30 km** (half a unit in the 4th figure, 0.005 km). Add density rows as named companions inside HB-151's test (0, 10, 50, 60, 80 km to 6 significant figures, the values above). Drop the 10 km knot table and the HB-153 "density at 50 km 1.027e−3 → 1.127e−3" mutation; use instead "the 47–51 km layer's base temperature 270.65 → 280.65" for HB-153 and "lapse −6.5 → −6.0 K/km" for HB-152. The doc's rows are corrected by the controller in the design doc (not your job).

**A2 · OB-234 is the physical ratio.** Assert the flash's flux over a Sun-like host's flux at the same distance, L☉ 3.828e26 W over 4πd², = **3.428e−6** (4 significant figures; 3.427899687e−6 to 1e−9 relative is the companion). Do not assert the display-rounded 3.6e−6; the doc's row is corrected by the controller. Mutation: "L☉ 3.828e26 → 3.928e26" in the function or helper that forms the ratio (add `flash.fluxOverHost(e, fRad, tau, hostLumW)` or equivalent if a ratio function is cleaner; justify in a comment).

**A3 · Gates per milestone are targeted.** The rig is at load 60–80; a full relativity `ailang test` did not finish in 20 minutes on the baseline. Per milestone run ONLY: the milestone's test file(s) on the interpreter, the same with `--strict-bytecode`, the smoke-probe byte comparison, and `ailang check --package .`. Do NOT run the whole-package `ailang test` or `ailang pkg quality`; the controller runs both outside your sandbox at the end.

**A4 · No commits, no git writes, no `ailang publish`, no network.** Snapshots to `mission/.snap/M<k>/` as written.

## Execution agreement

Four sequential runs, 225 minutes estimated engineering time plus gate runtime. Each heading gives a change budget including tests and docs. Run commands separately from the workspace. Require exit 0, actual named test execution, zero failures or skips on new cases, unchanged prior tests and zero quality gates. Inspect totals, smoke and any PUB codes. Run the full package gates each time. Compare with the controller baseline before sign-off. Any pre-existing red gate is a **FINDING** with package, code, rc and log line. Keep it visible and require a clean rerun for acceptance. Missing evidence is **UNINFORMATIVE UNDER SANDBOX**.

1. Add the named tests first, with literal independent expectations. Run the first two commands red, recording the missing API or failed assertion. After implementation require both green. Use typed pure check helpers called by `test "HB-150" { ... }` etc. See V2–V4. No inline-only coverage. Use sibling imports. Re-run cumulative checks at package close.
2. Append pure `bubbleDigest(n: int)` or `flashProbe(n: int)` to `_smoke.ail`, preserving existing entries. Return a deterministic flat float vector with full unrounded results in table order, derived values and finite boundary samples. Include n deterministic interior samples per API. Compare nonempty stdout byte for byte with both subprocess statuses checked. Keep smoke probes outside manifest exports.
3. Controller mutation protocol for each table row — on a disposable copy change **one** indicated expression in the production function, run the two named-suite commands, require that exact ID to fail numerically on each engine, restore and re-run green. A load error, a skipped body or a different failed test alone proves nothing. Other rows may also fail. Mutations never enter snapshots. Where a mutation targets existing code, only the controller’s temporary copy changes.
4. No commits. After **each** run copy every file created or modified so far, cumulatively, to `mission/.snap/M<k>/`. Use M1, M2, M3, M4 respectively for M1.1 through M1.4, retaining workspace-relative `rel/packages/relativity/...` and `obs/packages/observe/...`. M4 includes both packages. Verify copies byte for byte.

## Accuracy, contracts and identifiers

Each printed scalar uses half a unit in the last displayed place, inclusive, in the listed units. Thus 6.346e19 allows 5e15, 2.80e−5 allows 5e−8, 62.0 allows 0.05 km and 15,168 allows 0.5. Use the printed digits even when more than four are supplied. Compare raw results before rounding, except for the explicit OB-234 display calculation. No global relative fudge. Only HB-175’s altitude is an inequality.

Use finite SI float inputs and outputs unless marked otherwise. Proposed numerical safety envelope for contracts, independent of game limits — bound positive dimensional inputs (including μ in kg/mol) to [1e−12,1e40], permit exact zero for numerators where meaningful, take signed wind by magnitude, fractions in [0,1], positive flash fraction ≥1e−12, speeds expressed as rapidities in [0,20] for strikes (φ ≥1e−12 for division), 1e−12 ≤ u₁ ≤ u₀ ≤ 1e12. Enforce the narrower per-function conditions below. These bounds leave ample float64 headroom even for r³, m²/r and reciprocal squares. Use meaningful requires/ensures, document out-of-domain rejection as a caller responsibility. Guard NaN before comparisons (V4). No effects, randomness, time or platform tables.

In the named rows include finite checks for **each** new function at both permitted endpoints, a typical input and any special boundary (zero, equal u, knot or clamp). Use `x == x` and `absf(x) < 1e300` with expected signs and identities. Exercise any private helpers through their callers. For a finite-only control, replacing the tested return with `1e301` must fail the bound. Keep row mutations below independent of those guards.

**ID allocation** — D624, D850–911 and V7. Keep HB-173 for Δv and HB-178 for the first heavy column. Assign HB-241 to strike count, HB-242 and HB-243 to the other two columns, HB-244, HB-245 and HB-246 to the three heavy altitudes in order. Other table cells stay assertions of their parent ID. No other new IDs. Reserve HB-183..HB-240 for M0 and leave HB-404, HB-999 and HB-99999 unresolved.

## M1.1 · Landing and Earth reference profile · 60 min

Budget about 195 changed lines. Files under `rel/packages/relativity/`

`bubble_landing_test.ail`, `bubble.ail`, `_smoke.ail`, `ailang.toml`, `README.md`, `AGENT.md`, `CHANGELOG.md`

Start the feature release, version 0.15.0, `[release] kind = "feature"`, append `sunholo/relativity/bubble` to `[exports].modules`, extend description and ai_summary, README, AGENT and CHANGELOG with these functions, units, examples, domains, model limits and checks. Extend the same entries in the next two runs. Keep all other manifest settings.

Implement `displacedVolume(r)`, `floatDensity(mEff,r)`, `bobPeriod(hRho,g)`, `terminalSpeed(overweightFrac,r,g)` (absolute imbalance, unit deficit for lift), `windForce(rho,w,r)` and `crushRadius(r,h)` for 0 ≤ h ≤ 2r using √[h(2r−h)]. Permit zero wind, wind-load density, scale height or imbalance. Positive r, mass and g. Return metres from both float APIs. Clamp at zero on ground contact.

- `isothermalFloatAltitude(rhoGround,tK,g,mu,mEff,r)` for alien profiles, positive arguments. H = 8.31432 T/(μg), height = max(0,H ln(ρground/floatDensity)). Include 72.03041069 km at 1 t with D115/119 inputs to 1e−8 relative in HB-151 and test the zero clamp. Mutating T to 2T kills this companion.
- `standardFloatAltitude1976(mEff,r)` for the Earth reference, native **1.01325 bar**, 288.15 K, no biosphere scaling. Invert descending log density using V8’s 10 km knots and `floatDensity`. Use the complete uniform 0..80 km subset with documented minimum supported density 1.845e−5 kg/m³, including the endpoint. Require target ≥ that minimum. No extrapolation. Test ground contact, each knot and continuity across a bracket. This covers all three requested floats. A 1 kg float at 100 m is outside this table and belongs to OB-229.

| Named test | Production path and expected result | One mutation in bubble |
|---|---|---|
| HB-150 | displacedVolume(100) → 4.189e6 m³, also ρ₀V → 5131 t | V factor 4/3 → 3/3 |
| HB-151 | standardFloatAltitude1976(1000,100)/1000 → 62.0 km | floatDensity mEff/V → 2mEff/V |
| HB-152 | same at 200000 kg → 23.9 km | interpolation zLo + Δz·fraction → zLo − Δz·fraction |
| HB-153 | same at 6892 kg → 46.5 km | density at 50 km 1.027e−3 → 1.127e−3 |
| HB-154 | bobPeriod(10420,g) = 2π√(1.5Hρ/g) → 251 s | 1.5 → 1 |
| HB-155 | terminalSpeed(1,100,g) = √(δ·4rg/3) → 36.2 m/s | 4/3 → 3/3 |
| HB-156 | terminalSpeed(0.02,100,g) → 5.11 m/s | δ → δ² |
| HB-157 | windForce(1.225,10,100) = ρw²πr² → 3.85e6 N | w² → w |
| HB-158 | crushRadius(100,20) → 60.0 m | 2r−h → 2r+h |

### M1.1 gates

```sh
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test bubble_landing_test.ail
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test --strict-bytecode bubble_landing_test.ail
cd <work>/rel/packages/relativity && python3 -IB -c 'import subprocess as s,sys; x=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --entry bubbleDigest --args-json 64 _smoke.ail".split()); y=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --bytecode --strict-bytecode --entry bubbleDigest --args-json 64 _smoke.ail".split()); sys.exit(0 if x.strip() and x==y else 1)'
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang check --package .
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang pkg quality
```

## M1.2 · Boost, momentum and physical comparisons · 55 min

Budget about 185 changed lines. Files under `rel/packages/relativity/`

`bubble_strike_test.ail`, `bubble.ail`, `_smoke.ail`, `ailang.toml`, `README.md`, `AGENT.md`, `CHANGELOG.md`

Set φ = `kinematics.rapidityOfOneMinusBeta(1e−6)`, ψ from 0.01 by the same API. Pass the gaps directly. Never form 1 − β from a near-light speed. Reuse `dust.grainKinetic(mEff,phi)` for `strikeEnergy(mEff,phi)` = 2 sinh²(φ/2) m c². Use `hyper.sinh` for `strikeMomentum(mEff,phi)` = m c sinh φ. `strikeMeffFor(freeKg,phi)` = F/φ. Include zero energy and momentum at rest, zero free mass at positive φ, and a tiny φ = 1e−9 check against mc²φ²/2 within 1e−12 relative. Use unrounded M = strikeMeffFor(50000,φ), E = strikeEnergy(M,φ), P = strikeMomentum(M,φ) throughout this table.

Add two small pure comparison functions in bubble so the standalone §4.2 rows exercise mutable production arithmetic. `uniformBindingEnergy(massKg,radiusM)` = 3GM²/(5R) and `vaporizationEnergy(massKg,specificHeat,deltaK,latentJkg)` = m(cp ΔT + L). Use nonnegative heat inputs and positive radius. Use positive masses for binding and vaporization. Document these additions alongside §9’s functions. Time t = 24000 Julian years. v = P/(10 M☉).

| Named test | Production path and expected result | One mutation |
|---|---|---|
| HB-160 | strikeEnergy(1,φ) → 6.346e19 J/kg | strikeEnergy delegate mEff → 2mEff |
| HB-161 | same divided by 4.184e15 → 15168 Mt/kg | delegate φ → φ/2 |
| HB-162 | strikeEnergy(1,ψ) → 5.472e17 J/kg | delegate φ → φ/2 |
| HB-163 | strikeEnergy(1,φ)/φ → 8.748e18 J/kg and 97.34 c² | delegate mEff → 2mEff |
| HB-164 | M → 6892 kg | strikeMeffFor F/φ → F/(2φ) |
| HB-165 | E → 4.374e23 J | strikeMeffFor F/φ → F·φ |
| HB-166 | strikeEnergy(strikeMeffFor(45000,φ),φ) → 3.937e23 J | strikeMeffFor F/φ → F·φ |
| HB-167 | uniformBindingEnergy(Earth) → 2.242e32 J | numerator 3 → 2 |
| HB-168 | E / Earth binding → 1.95e−9 | binding denominator 5 → 4 |
| HB-169 | uniformBindingEnergy(Sun) → 2.276e41 J | binding numerator 3 → 2 |
| HB-170 | P → 1.461e15 kg m/s | strikeMomentum sinh(φ) → φ |
| HB-171 | v → 7.348e−17 m/s | strikeMomentum m → 2m |
| HB-172 | vt → 5.565e−5 m | strikeMomentum sinh(φ) → sinh(φ/2) |
| HB-173 | medium.astronomicalUnitM()/t → 0.1975 m/s | medium.ail:37 AU 149597870700 → 14959787070 |
| HB-241 | (AU/t)/v → 2.69e15 strikes | strikeMomentum m → 2m |
| HB-174 | vaporizationEnergy(1.4e21,4186,85,2.26e6) → 3.66e27 J | cp ΔT + L → cp ΔT + 2L |
| HB-182 | E/L☉ → 1.14e−3 s | strikeEnergy delegate mEff → 2mEff |

### M1.2 gates

```sh
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test bubble_strike_test.ail
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test --strict-bytecode bubble_strike_test.ail
cd <work>/rel/packages/relativity && python3 -IB -c 'import subprocess as s,sys; x=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --entry bubbleDigest --args-json 64 _smoke.ail".split()); y=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --bytecode --strict-bytecode --entry bubbleDigest --args-json 64 _smoke.ail".split()); sys.exit(0 if x.strip() and x==y else 1)'
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang check --package .
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang pkg quality
```

## M1.3 · Stopping columns, glow and gravity drop · 65 min

Budget about 190 changed lines. Files under `rel/packages/relativity/`

`bubble_stop_test.ail`, `bubble.ail`, `_smoke.ail`, `ailang.toml`, `README.md`, `AGENT.md`, `CHANGELOG.md`

Complete the relativity release notes, manifest summary, API documentation, probe and cumulative gate. `stopColumn(mEff,r,u0,u1)` returns m/(πr²) × [asinh(1/u₁) − asinh(1/u₀)]. Use the positive log1p identity at medium.ail:233–234 (private, V3), with bounded reciprocal arguments. Assert zero for equal u and nonnegative columns. Use u₀ = sinh φ and the three u₁ markers a = u₀/100, b = 1, d = 1000/c (M0 stop proxy). D815 distinguishes marker a from exact 99% loss. Use 6892 kg literally here.

For altitudes invert pressure at p = gΣ by the same log interpolation formula as V8, in test helpers. Use fixed Pa brackets in V9. Check each derived altitude against its own printed precision. For HB-175 compare pressure with p(200). For the three split altitude tests require p inside the indicated bracket before inversion, so a wrong column cannot pass by clipping.

`strikeGlowFluence(eps,fIn,e,r)` returns mean f = ε fIn E/(4πr²), nonnegative E, positive r. Use §4.5 galaxy-frame strikeEnergy, independent of post-stop escape. Assert mean, inward joules f·4πr² and bow 4f. `gravityDropEnergy(mEff,vEsc)` = mv²/2 for nonnegative speed. Test zero glow fraction and zero speed. HB-180 goes through the existing pole temperature with n = ρ/protonMassKg(), without the glow attenuation.

| Named test | Production path and expected result | One mutation |
|---|---|---|
| HB-175 | stopColumn(1,100,u₀,a) → 4.44e−6 kg/m² and >200 km | stopColumn πr² → 2πr² |
| HB-176 | same at b → 2.80e−5 kg/m² and 165 km | stopColumn difference → reversed difference |
| HB-177 | same at d → 4.23e−4 kg/m² and 115 km | stopColumn m → 2m |
| HB-178 | stopColumn(6892,100,u₀,a) → 0.0306 kg/m² | stopColumn m → 2m |
| HB-242 | heavy b → 0.193 kg/m² | stopColumn πr² → 2πr² |
| HB-243 | heavy d → 2.92 kg/m² | stopColumn m → 2m |
| HB-244 | g·heavy column a inverted → 87 km | stopColumn m → 2m |
| HB-245 | g·heavy column b inverted → 76 km | stopColumn m → 2m |
| HB-246 | g·heavy column d inverted → 58 km | stopColumn m → 2m |
| HB-159 | f at 6892 kg → 1.74e8 J/m², 2.19e13 J inside, bow 7.0e8 J/m² | strikeGlowFluence 4π → 2π |
| HB-179 | f at 1 kg → 2.53e4 J/m², 3.17e9 J inside, bow 1.0e5 J/m² | strikeGlowFluence fIn → fIn² |
| HB-180 | medium.glowTemperatureAt(2.075e−9/mₚ,φ,1) → 2.65e7 K | medium.ail:142 sqrt(sqrt(x)) → sqrt(x) |
| HB-181 | gravityDropEnergy(1,11186) → 6.256e7 J/kg | factor 1/2 → 1 |

### M1.3 gates

```sh
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test bubble_landing_test.ail bubble_strike_test.ail bubble_stop_test.ail
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test --strict-bytecode bubble_landing_test.ail bubble_strike_test.ail bubble_stop_test.ail
cd <work>/rel/packages/relativity && python3 -IB -c 'import subprocess as s,sys; x=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --entry bubbleDigest --args-json 64 _smoke.ail".split()); y=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --bytecode --strict-bytecode --entry bubbleDigest --args-json 64 _smoke.ail".split()); sys.exit(0 if x.strip() and x==y else 1)'
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang check --package .
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang test
cd <work>/rel/packages/relativity && <stapledons-godot>/runtime/bin/ailang pkg quality
```

## M1.4 · Strike flash and host contrast · 45 min

Budget about 120 changed lines. Files under `obs/packages/observe/`

`flash_test.ail`, `flash.ail`, `_smoke.ail`, `ailang.toml`, `README.md`, `AGENT.md`, `CHANGELOG.md`

Add `sunholo/observe/flash` as the domain-specific sibling of photon, link and wasteheat (V2). A transient energy flux with a solar magnitude reference needs no bandpass or detector budget. Keep relativity pinned at 0.14.1 and pass energies as fixtures. Set version 0.9.0 subject to the collision check, `[release] kind = "feature"`, update its comment, exports, description, ai_summary, README, AGENT and CHANGELOG. Document the magnitude convention, units, contrast rounding, limits and examples.

`apparentMagnitude(e,fRad,tau,dLy)` takes positive joules, fraction, seconds and light-years. With `constants.pi` and `constants.lightYearM`, F = e fRad / [4π(dLy·ly)² τ] in W/m². Return −26.74 − 2.5 log10(F/1361). Keep the raw magnitude. Test the smallest and largest flux corners, and +5 mag at 10× distance. No log of zero. Use fRad = 0.30, τ = 100, dLy = 10 throughout.

| Named test | Production path and expected result | One mutation in apparentMagnitude |
|---|---|---|
| OB-233 | e = 4.374e23 → 15.9 mag | 4π → π |
| OB-234 | same call, round m to tenths, subtract 2.26, round contrast to tenths → 13.6 mag, 10^(−Δm/2.5) → 3.6e−6 | zero point −26.74 → −25.74 |
| OB-235 | e = 6.346e19 (D398’s 1 kg top-speed strike) → 25.5 mag, also check literal 15000 Mt | d² → d |

**FINDING on OB-234** — D402’s display convention is essential. Also assert the unrounded magnitude (15.92729324 to 1e−7) and reconstruct F from it with the fixed reference. Divide by L☉/(4πd²) to check 3.427899687e−6 to 1e−9 relative. This separate physical ratio rounds to 3.4e−6. Never label 3.6e−6 as the raw power ratio or loosen tolerance to span both.

### M1.4 gates

```sh
cd <work>/obs/packages/observe && <stapledons-godot>/runtime/bin/ailang test flash_test.ail
cd <work>/obs/packages/observe && <stapledons-godot>/runtime/bin/ailang test --strict-bytecode flash_test.ail
cd <work>/obs/packages/observe && python3 -IB -c 'import subprocess as s,sys; x=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --entry flashProbe --args-json 64 _smoke.ail".split()); y=s.check_output("<stapledons-godot>/runtime/bin/ailang run --quiet --relax-modules --bytecode --strict-bytecode --entry flashProbe --args-json 64 _smoke.ail".split()); sys.exit(0 if x.strip() and x==y else 1)'
cd <work>/obs/packages/observe && <stapledons-godot>/runtime/bin/ailang check --package .
cd <work>/obs/packages/observe && <stapledons-godot>/runtime/bin/ailang test
cd <work>/obs/packages/observe && <stapledons-godot>/runtime/bin/ailang pkg quality
```

## Verification log

Commands ran from `~/dev/sunholo-data/ll2-iter182`. Observations below are excerpts. D line references and package facts elsewhere refer to these command results. The release decision, queue collision and snapshot instructions come from the mission brief.

### V1 · Design and runner

```sh
nl -ba mission/loop-landing-contact.md | sed -n '101,119p;238,290p;328,352p;393,402p;606,634p;675,677p;700,701p;763p;778p;797,911p' | cut -c1-95
nl -ba mission/loop-landing-contact.md | sed -n '675,677p;701p;839,840p'
<stapledons-godot>/runtime/bin/ailang version
<stapledons-godot>/runtime/bin/ailang test --help 2>&1 | head -110
<stapledons-godot>/runtime/bin/ailang run --help 2>&1 | grep -Ei 'bytecode|vm|engine|entry|interp'
<stapledons-godot>/runtime/bin/ailang pkg quality --help 2>&1 | head -65
```

Observed D675–677 separate package tests and quality from AC3, D701 bundles publication and pinning in M1, D799–846 record M0 and D850–911 reserve 58 scalars. D839–840 report 62.06/46.31/23.89 vs 61.96/46.21/23.81 km. The executable printed `AILANG v1.0.0`, commit `32083c8`. Test help distinguishes default evaluator, `--bytecode` with fallback and `--strict-bytecode` failing unsupported named bodies. Inline tests and properties always use the evaluator. Run help says strict implies bytecode and refuses runtime contract validation with it (CTR004). Quality help gives 0 clean, 2 PUB gates, 1 usage/infra. Strict quality promotes badges, so match the controller’s normal quality invocation.

### V2 · Package surfaces

```sh
rg -n 'version =|kind =|modules =|description =|ai_summary =|^max =|"sunholo/relativity" =' rel/packages/relativity/ailang.toml obs/packages/observe/ailang.toml | cut -c1-91
cat rel/packages/relativity/ailang.toml obs/packages/observe/ailang.toml
rg -n '^module |^import ./|^test "' obs/packages/observe/survey_test.ail | head -10; head -6 rel/packages/relativity/{README.md,CHANGELOG.md} obs/packages/observe/{README.md,CHANGELOG.md}
```

Observed relativity version 0.14.1 at line 3, description 6, modules 10 including hyper, kinematics, medium and dust, IO ceiling 48, ai_summary 52, kind fix 61. Observe 0.8.0 at 3, description 6, modules 10–24 including constants, photon, link, wasteheat and survey, exact relativity 0.14.1 at 27, IO ceiling 30, ai_summary 34, feature 43. Both README openings describe the maths, CHANGELOG headings at line 3 match the versions. Observe survey_test:15–17 imports siblings, line 44 names OB-207.

### V3 · Numerical primitives

```sh
rg -n 'func (cSI|julianYearS|astronomicalUnitM|protonMassKg|standardGravity|accelSI|rapid[[:alpha:]]+OneMinusBeta|sinh|log1p|grainKinetic|kineticFlux|glowTemperatureAt|asinhPos|stefanBoltzmannSI|lightYearM|pi)\(' rel/packages/relativity/{medium,kinematics,hyper,dust,blackbody}.ail obs/packages/observe/constants.ail
nl -ba rel/packages/relativity/medium.ail | sed -n '135,143p;233,234p'
nl -ba rel/packages/relativity/dust.ail | sed -n '37,41p'
nl -ba rel/packages/relativity/kinematics.ail | sed -n '92,102p'
```

Observed hyper.ail:39 log1p and :46 sinh, kinematics.ail:95–99 gap-to-rapidity via half the log difference, dust.ail:37–41 grainKinetic using `2.0 * h * h * m * c * c`, medium.ail:63 kineticFlux, :135–143 glowTemperatureAt via double square root, :234 unexported asinhPos. Constant hits are transcribed in the ledger below.

### V4 · Engine and test precedents

```sh
rg -n 'bytecode|interpreter|NaN >=|reject|unsupported' rel/packages/relativity/AGENT.md obs/packages/observe/AGENT.md; rg -n 'dustDigest|fadeProbe|cmp\)|strict-bytecode|func printed|1456|func svRow' rel/packages/relativity/{_smoke.ail,medium_test.ail,CHANGELOG.md,tools/test_kerr_mutations.sh} obs/packages/observe/{_smoke.ail,survey_test.ail} | cut -c1-134
nl -ba rel/packages/relativity/AGENT.md | sed -n '388,394p'
nl -ba obs/packages/observe/AGENT.md | sed -n '352,358p'
```

Observed relativity AGENT:391–394 warns that NaN >= x differs (#1419) and lists bit checks. Neither AGENT search identified a rejected language construct. Relativity _smoke:275 dustDigest and CHANGELOG:130 specify strict VM equality. tools/test_kerr_mutations.sh:18 runs strict named tests. medium_test:13 notes a whole-number float literal issue (#1456), :26 uses half-unit printed checks. Observe AGENT:324,356–358 lists package tests and identical probe bytes, _smoke:19–21 gives strict and interpreter commands with cmp, :124 returns a float list, survey_test:27 has svRow.

### V5 · Reuse search with controls

```sh
rg -n 'func airDensityRel|module sunholo/relativity/medium$|standard.?atmos|us76|ussa76|coesa|atmos.*1976|1976.*atmos|densityAtAlt|atmosphericDensity|floatAltitude|6356\.766' -i rel/packages obs/packages ~/.ailang/cache/registry/sunholo -g '*.ail' | cut -c1-160 | head -40
nl -ba ~/.ailang/cache/registry/sunholo/biosphere/0.1.1/physics.ail | sed -n '121,137p'
```

Observed both clones’ medium.ail:17 and cached medium modules, biosphere 0.1.0:116 and 0.1.1:128 as positive controls. Only these controls matched. Biosphere physics:131 computes `pressureBar / 1.01325 * 288.0 / surfaceK`. No standard vertical profile surfaced in either clone or cached Sunholo sources. Reuse the scaling only for the side calculation and keep the new density lookup local to bubble.

### V6 · Inputs and their provenance

```sh
rg -n '1\.98847|6\.6743' rel/packages/celestial/habitability.ail; rg -n 'HB-111 \||f_in = ½, ε|1\.98847|6\.67430' ../stapledons-godot/data/lore/physics/higgs-bubble.md
nl -ba ../stapledons-godot-iter181/tools/landing_m0_ref.py | sed -n '60,74p;734,755p'
rg -n -i '373\.15|100 ?°C|boiling point|boil.*100|func airDensityRel' rel/packages obs/packages ~/.ailang/cache/registry/sunholo -g '*.ail' | cut -c1-180 | head -22
```

Observed celestial/habitability.ail:51–52 gives 1.98847e30 and 6.6743e−11, matching game higgs-bubble.md:28–29. Game lines 54 and 388 give ε and fIn. The final search returned only airDensityRel at 116 and 128. HB-174’s normal boiling endpoint is implicit in D269. The M0 oracle lines 62–73 give upper pressures and :734–755 identify u₀/100, 1000/c, coarse 150–200 km and rounded heavy mass.

| Input in SI unless indicated | Source line |
|---|---|
| c 299792458 m/s, mₚ 1.67262192369e−27 kg, Julian year 31557600 s, AU 149597870700 m, π 3.141592653589793 | relativity medium.ail:25,28,34,37,43 (V3) |
| g 9.80665 m/s² | D778, kinematics.ail:20 via medium.ail:47 |
| Earth reference 101325 Pa, 288.15 K, 1.2250 kg/m³, gas constant 8314.32 J/(kmol K) = 8.31432 J/(mol K) | D778,839. Isothermal 288 K, μ 0.02896 kg/mol from D115,119. Side pressure 1.00000 bar D840 |
| r 100 m, 1 t = 1000 kg, 200 t = 200000 kg, 6892 kg | D608,613–615 |
| Hρ 10420 m, inertia factor 1.5, drag coefficient 2, lift deficit 1, overweight 0.02, w 10 m/s, canopy 20 m | D616–620 |
| 1 kg, β 0.999999 and 0.99, TNT 4.184e15 J/Mt, F 50000 or 45000 kg | D244–250,336 |
| G 6.67430e−11 m³/(kg s²), M☉ 1.98847e30 kg | celestial/habitability.ail:52,51 and game canon:28–29 |
| M⊕ 5.972e24 kg, R⊕ 6.371e6 m, R☉ 6.957e8 m, hole 10 M☉, 24000 yr, 1 AU, L☉ 3.828e26 W | D262,264,266–268,270 |
| ocean 1.4e21 kg, cp 4186 J/(kg K), L 2.26e6 J/kg, 15 °C to normal boiling (assume 100 °C, ΔT 85 K) | D269, normal boiling interpretation explicit here |
| 100 divisor, u = 1, 1000 m/s, p = gΣ | D281–290, M0 oracle:736–755 |
| ε 1e−10, fIn 0.5, product 5e−11, forward factor 4 | game canon:54,388 and D331–337 |
| ρ at 150 km 2.075e−9 kg/m³, σ 5.670374419e−8 W/(m² K⁴), pole cosine 1, vEsc 11186 m/s | D621–622, D778 notes the density difference, blackbody.ail:158 and medium.ail:135–142 |
| ly 9460730472580800 m, π | observe constants.ail:31,13 and relativity medium.ail:31,43 |
| 0.30, 100 s, 10 ly, 4.374e23 J, 6.346e19 J, 15 Gt, −26.74 mag, slope 2.5, 1361 W/m², host 2.26 mag, displayed gap 13.6 mag | D244–245,249,393–402,630–632 |

### V7 · Reserved controls

```sh
rg -n 'HB-404|HB-999' ../stapledons-godot -g '*test*' | head -8 | cut -c1-160
```

Observed sim/tools/lore_values_test.ail:28 HB-404, sim/tools/lore_test.ail:113 HB-999 and tests/test_lore_check.sh:21 HB-99999. See V1 for M0’s range.

### V8 · Float reconstruction

D105,763,778 specify the 1976 tables. I opened the [PDAS SI table](https://www.pdas.com/atmosTable1SI.html), line 16, columns alt, press and dens. The bigtables page was inaccessible. Use V6’s M0 upper knots for pressure. From PDAS, 0,10,…,80 km densities in kg/m³ are 1.225, 0.4135, 0.08891, 0.01841, 0.003995, 0.001027, 0.0003096, 0.00008281, 0.00001845. The additional 2 km brackets are in the calculation below. The 10 km sampling is a reconstruction of §9.

Observed V = 4188790.20478639 m³, ρ₀V = 5131268.00086 kg, H = 8431.405761 m. Use x = m/V, isothermal z = H ln(1.225/x), and log interpolation z = a + (b−a) ln(x/ρa)/ln(ρb/ρa). Scaling density by 1/1.01325 at 288 K is equivalent to multiplying x by 1.01325.

| Mass kg | x kg/m³ | Isothermal km | Native 10 km grid | Native 2 km grid | 1 bar 10 km grid | 1 bar 2 km grid |
|---|---|---|---|---|---|---|
| 1000 | 0.000238732415 | 72.03041 | 61.97112 | 62.06368 | 61.87130 | 61.96156 |
| 200000 | 0.0477464829 | 27.35815 | 23.94810 | 23.89284 | 23.86451 | 23.81004 |
| 6892 | 0.00164534380 | 55.75475 | 46.53043 | 46.31032 | 46.43353 | 46.21040 |

Only the native 10 km sampling rounds to **62.0 / 23.9 / 46.5**. D839’s finer grid rounds to 62.1 / 23.9 / 46.3. Its 1 bar side check drops about 0.08–0.10 km as in D840. Grid spacing explains the remaining discrepancy. Do not adjust the pressure or tolerances.

### V9 · Independent arithmetic and pressure brackets

The following read-only command produced V8 and these observations. Pressure pairs are Pa, from PDAS line 16 at 58/60, 76/78 and 86 km plus V6 oracle:62,64–65,68,73 at 90,110,120,150,200 km. HB-176 uses 150–200 km to match D815’s coarse value, leaving the finer 162.8 km to HB-190.

```sh
python3 -IB - <<'PY'
from math import *
V=4*pi*100**3/3; g=9.80665; H=8.31432*288/(.02896*g)
def inv(x,a,b,l,h): return a+(b-a)*log(x/l)/log(h/l)
print(V,H,1.225*V)
for m,a,l,h,b,p,q in [(1000,60,3.096e-4,8.281e-5,62,2.407e-4,1.86e-4),(200000,20,.08891,.01841,22,.06451,.04694),(6892,40,.003995,.001027,46,.001714,.001317)]:
 x=m/V
 print(m,x,H*log(1.225/x)/1000,inv(x,a,a+10,l,h),inv(x,b,b+2,p,q),inv(x*1.01325,a,a+10,l,h),inv(x*1.01325,b,b+2,p,q))
c=299792458; f=log(1999999)/2; u=sinh(f); M=50000/f; E=2*sinh(f/2)**2*c*c; P=M*c*u
G=6.67430e-11; S=1.98847e30; B=lambda m,r:.6*G*m*m/r
t=24000*31557600; v=P/(10*S); dv=149597870700/t
print(2*pi*sqrt(1.5*10420/g),sqrt(400*g/3),sqrt(.02*400*g/3),1.225e6*pi)
print(f,u,E,E/4.184e15,2*sinh(log(199)/4)**2*c*c,E/f,E/f/c**2,M,E*M,E*M*.9)
print(B(5.972e24,6371000),M*E/B(5.972e24,6371000),B(S,6.957e8),P,v,v*t,dv,dv/v,1.4e21*(2.26e6+4186*85),E*M/3.828e26)
for m in (1,6892):
 for w in (u/100,1,1000/c):
  col=m/(pi*1e4)*(asinh(1/w)-asinh(1/u)); p=col*g
  print(m,col,p,[inv(p,a,b,l,h) for a,b,l,h in [(150,200,4.5422e-4,8.4736e-5),(110,120,.0071042,.0025382),(86,90,.3732,.18359),(76,78,2.033,1.467),(58,60,28.72,21.96)] if h<=p<=l])
 j=E*m*5e-11; print(j,j/(4*pi*1e4),j/(pi*1e4))
print((2.075e-9*u*(cosh(f)-1)*c**3/5.670374419e-8)**.25,11186**2/2)
for e in (4.374e23,6.346e19,15e3*4.184e15):
 mag=-26.74-2.5*log10(e*.003/(4*pi*(10*9460730472580800)**2*1361))
 print(mag,e*.003/3.828e26,10**((2.26-mag)/2.5),10**(-13.6/2.5))
PY
```

Observed grouped output (rounded for readability)

```text
154–157   250.84129   36.160107   5.113811   3848451.001
φ,u       7.254328619262047   707.106250856351
160–166   6.346172852e19   15167.71714   5.472351362e17   8.748118793e18 (97.33595 c²)
          6892.436588   4.374059396e23   3.936653457e23
167–173   2.241759233e32   1.951172692e−9   2.276004189e41   1.461094004e15
          7.347830263e−17   5.565117319e−5   0.197519603
241,174,182  2.688135076e15   3.662134e27   0.001142648745
mass kg    Σ kg/m²           p Pa             altitude km
1          4.44169728e−6     4.35581706e−5    [] below p(200) = 8.4736e−5
1          2.80099768e−5     0.00027468404    164.97760
1          0.00042343423     0.00415247130    115.21732
6892       0.03061217764     0.30020291189    87.22725
6892       0.19304475998     1.89312239550    76.43694
6892       2.91830871568     28.6188321667    58.02630
179 J,mean,bow    3.173086426e9   25250.61948   101002.47791
159 J,mean,bow    2.186891165e13  174027269.44  696109077.78
180,181           26488411.23   62563298
233,234           15.92729324   3.427899687e−6 (power)   3.412578923e−6 (raw m vs 2.26)
                  3.630780548e−6 (display gap 13.6)
235               25.52324002   literal 15 Gt 25.53528285
```

HB-158 also follows directly from √(20 × (200 − 20)) = 60 m. The numbers above are planning calculations. Engine equality and acceptance require the future gates.

### V10 · Controller baseline

```sh
cat mission/baseline.sh
ls -l mission/base; for f in mission/base/*; do echo "$f"; tail -12 "$f"; done
```

Observed the controller script runs plain test then pkg quality for relativity and observe, writing per-gate logs and rc files followed by DONE. The last inspection showed only `mission/base/relativity.test.log` (23 bytes), containing `→ Running tests in .`. No rc or quality result was available for either package. **UNINFORMATIVE UNDER SANDBOX** for all four outcomes. No red gate can be identified from that partial line. Before execution and at each package close repeat the second command above, record each available rc, totals and gate messages, and report any base failure as a **FINDING** without waiving it.
