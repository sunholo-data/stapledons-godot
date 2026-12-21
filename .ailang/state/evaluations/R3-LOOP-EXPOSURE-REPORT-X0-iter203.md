# Evaluation: R3-LOOP-EXPOSURE-REPORT milestone X0 (observe 0.12.0, commit 508a71d)

Evaluator: Claude Sonnet 5.5 (generator was Gemini via agy). Verdict: **PASS**. Score **93 / 100**.

| Area | Max | Score |
|---|---|---|
| Correctness | 30 | 29 |
| Tests and drills | 25 | 22 |
| Spec conformance | 20 | 19 |
| Gates | 15 | 14 |
| Docs | 10 | 9 |

## Blocking findings
None.

## Non-blocking findings
1. `photonRateMono` requires `eirpW > 0.0`, stricter than `fluxWm2` (`>= 0`). A caller modelling a silent transmitter (Earth not sending) must guard, or it trips the contract under --verify-contracts. This follows the design ("all inputs > 0"), so I record it only so X2b guards it.
2. OB-249 tolerance is 1e-3, so it cannot tell 1.22 from 1.21967 (ratio 1.00027). OB-248 (1e-12) covers that, so no gap overall.
3. OB-247 checks only the distance exponent. Constant errors (h c, lambda, area, tau) are caught by OB-245/246 and the scaling asserts, not by OB-247.
4. The ailang.toml `ai_summary` and `description` are very long single lines, as in earlier versions. The 0.12.0 additions are accurate.
5. PATH `ailang` (used for publish --dry-run, as instructed) is v1.2.0, not the pinned v1.0.0. Only the dry-run used it. Tests, smoke and VM parity used v1.0.0.

## 1. Physics (recomputed with python3 -I, h = 6.62607015e-34, c = 299792458, ly = c*365.25*86400)
| Row | Spec | Recomputed |
|---|---|---|
| OB-245 | 3.4694e5 /s | 346939.4537 /s |
| OB-246 | 2.1684e8 /s | 216837158.585 /s |
| OB-247 | (40/1000)^2 | 0.0016 vs 0.0016 (equal) |
| scaling | tau 0.04, area x 0.25 | 0.04 (0.039999999999999994) and 0.25 exactly |
| OB-248 | 1.21967e-7 rad | first zero of J1 = 3.831705970207511; /pi = 1.219669891; rounds to 1.21967 |
| OB-249 | 230.8 km | 230.779 km (relative error 9e-5, inside 1e-3) |

Formula in link.ail: `fluxWm2(eirpW, distanceM) * areaM2 * throughput * lambdaM / (planckJs() * lightSpeedMs())` is exactly flux x A x tau x lambda/(hc). It reuses `fluxWm2` and the constants module. The Airy function is `1.21967 * lambdaM / apertureM`. Contracts are present and the dry-run verifier refuted none. No existing export changed.
The throughput/area scaling assertion does test what it claims: OB-245 asserts rTau = 0.04 r1000 and r5m = 0.25 r1000 at 1e-12. The no_tau, tau_squared and area_ignored mutations each turned OB-245 red.

## 4. Gates
- `$AILANG test` (v1.0.0) at base 4db680b: exit 1, 1084 tests, 488 passed, 3 failed: astrometricPassages_property_5, passagesAt_property_6, expectedFindsWithin_property_8. This confirms the claim.
- At HEAD: exit 1, 1099 tests, 494 passed, 3 failed with the identical set. +6 passed and +15 skipped property tests for the new functions. OB-245..OB-249 are 5 new named tests, all passing.
- `$AILANG run --quiet --relax-modules --caps IO --entry main _smoke.ail` prints `OK: ... laser 346939.4537363005 photons/s airy 0.000000121967 rad`.
- Strict VM `linkProbe 64` vs interpreter: both exit 0, `cmp` identical (9692 bytes).
- `ailang publish --dry-run`: "no gates"; compile 34 files; contracts 107/190 verified, 0 refuted; release kind feature, changelog_section true; tests [attested] 378 passed, 0 failed; smoke attested; interface v2 hash b7361e23...; only PUB011/PUB016 warnings, which are not gates.
- `git diff --name-only 4db680b HEAD` lists exactly CHANGELOG.md, _smoke.ail, ailang.toml, link.ail and link_test.ail.

## 3. Mutation table (link.ail, run with `$AILANG test link_test.ail`; cmp showed each file changed, restored and cmp-identical at the end, git status clean)
| # | Mutation | Red rows | Killed |
|---|---|---|---|
| 1 | hc replaced by h | OB-245, OB-246 | yes |
| 2 | distance in ly passed as metres (distanceM * 9.4607e15) | OB-245, OB-246 | yes |
| 3 | distance linear (no square) | OB-245, OB-246, OB-247 | yes |
| 4 | area replaced by sqrt(area) (diameter-like) | OB-245, OB-246 | yes |
| 5 | drop lambda factor | OB-245, OB-246 | yes |
| 6 | lambda squared | OB-245, OB-246 | yes |
| 7 | throughput dropped | OB-245 (scaling assert) | yes |
| 8 | throughput squared | OB-245 | yes |
| 9 | area ignored (constant) | OB-245 | yes |
| 10 | Airy constant 1.22 | OB-248 | yes |
| 11 | Airy constant 1.2197 | OB-248 | yes |
| 12 | Airy constant dropped | OB-248, OB-249 | yes |
| 13 | aperture treated as radius (D/2) | OB-248, OB-249 | yes |
Two early attempts (distance mutation hitting linkSnrSefd, and a constant edit that hit a comment) did not mutate the new functions. I discarded them and redid them with targeted anchors (rows 2 and 11). 13 of 13 valid mutations were killed.
