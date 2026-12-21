# LL-19 · R3-LOOP-EXPOSURE-REPORT · iteration 202

Build the approved [exposure report design](loop-exposure-report.md): package-first optical photon arithmetic, an independent Python oracle, a pure integration-aware AILANG core, the 12-seed offline report, and the measured finding. Check rows EX-1..EX-16 and EX-14b, acceptance AC1..AC14, and milestones X0, X1, X2a, X2b, X3 and X4 retain their design ids. OQ-E1..OQ-E8 use their defaults; there is no human-decision gate. Machine state: [sprint JSON](../../../.ailang/state/sprints/sprint_R3-LOOP-EXPOSURE-REPORT.json).

## Delivery order and budget

**First executable batch: X0 ∥ X1 → X2a.** X0 and X1 start in parallel; X2a is X1's immediate follow-on in the same batch. X1 needs only Python and the design formulas; it does not need observe 0.12.0. **X2a also does not depend on X0:** it starts as soon as X1 is green, even if package publication is still pending. X2b is the first slice that needs X0. Thus the design order is exactly `X0 ∥ X1 → X2a → X2b → X3 → X4`, with no accidental package blockage of X1 or X2a.

| Run | Id | LOC | Depends on | Executor gates (each command < 7 min) | Controller gates, never executor gates |
|---|---|---:|---|---|---|
| A0 | **X0** package 0.12.0 | 110 | — | package tests, quality, scoped diff | **publish (standing approval)**, game pin/install/lock, AC2–AC3, `make play-quick` |
| A1 | **X1** independent oracle | 240 | — | AC4: oracle 13/13 + Python guard | review independence evidence |
| A2 | **X2a** leakage + overlaps | 240 | X1, **not X0** | focused AC5/AC6 on both engines: 9/9 | — |
| C | **X2b** voyage + optical | 230 | X0, X2a | full AC5/AC6 on both engines: 13/13 | — |
| D | **X3** truth tool + report | 240 | X2b | AC7–AC11, AC14; seed 7 only | AC12's `make play-quick` and `make loop-replay-test`; regression list below |
| E | **X4** 12-seed finding | 40 | X3 | documentation/diff checks only | **AC13:** full `make -j4 loop-exposure`, every oracle dump, final regression list |
| | **Total** | **1,100** | | **220 min serial executor estimate** | controller time additional |

No id exceeds 250 LOC, so none is split. The 1,100 total is the sum of the design's sub-milestone table; its earlier “about 1,070 over five milestones” summary is not used as an arithmetic total.

### Executor boundary (binding)

- Work from the controller's execution worktree. Set `R=$(git rev-parse --show-toplevel); cd "$R"; export AILANG="$R/runtime/bin/ailang"`. The absolute value is deliberate: AC5 does `cd sim`, so the design's relative `runtime/bin/ailang` would otherwise stop resolving. The controller must provision and version-check the pinned **v1.0.0** binary before any AILANG command.
- **Every individual executor shell command has a hard 400-second alarm**, leaving margin below seven minutes. A timeout is `blocked`, not a pass and not a licence to drop a seed, ball, check or tolerance. The canonical commands below are wrapped as `perl -e 'alarm shift; exec @ARGV' 400 sh -c '<command>'`; each command is run separately.
- **Controller-only, regardless of measured duration:** `make play-quick`; `make loop-replay-test`; the default/full 12-seed `make loop-exposure` (including `make -j4 loop-exposure`); `make loop-test`; `make loop-parity`; and `make test`. Also controller-only: `make loop-tui-test`, `make strict`, `make parity`, `make deps`, package publication, and the final GitHub/evaluation gates. An executor may run **only the seed-7 specialisation** `make loop-exposure EXPOSURE_SEEDS=7 ...`.
- `make deps` is controller-only for an additional reason: its recipe restores lockfiles with `git checkout` [P5]. Neither planner nor executor runs git writes. The controller commits each green milestone and performs the package publish/pin handoff.
- Snapshots and logs go under `.godot/tmp/snap/<id>/`; mutation scratch goes under `.godot/tmp/`, never `/tmp` (the planner's `/tmp` write was sandbox-denied). No Godot window, GPU job, live service, background process, or new CI/nightly entry is needed.

## Plan-time verification

All source inspection was read-only at the detached planning HEAD. “Absent” searches below have a known-positive control in the same command. No make target was run; the pinned runtime was absent. The one executable guard run was the shell-only firewall, using in-repo scratch.

| Id | Verified: command run | Observed output used by this plan |
|---|---|---|
| P1 | `pwd; git log --oneline -3; git log -1 --format='%H %s' -- design_docs/planned/r3/loop-exposure-report.md; if [ -x runtime/bin/ailang ]; then runtime/bin/ailang --version; else echo MISSING; fi` | root `/Users/voightkampff/.ailang-slots/stapledons-godot/stapledon/plan-1`; HEAD/design head `de88d1d04de9dbf36b711a67192fbdac46666306`; design commits `de88d1d0`, `e3ba039f`, `7621b163`; **`runtime/bin/ailang: MISSING`**, so no AILANG command or teaching-prompt load occurred |
| P2 | `git rev-parse --short origin/play/loop-lab; git merge-base --is-ancestor 2e1d242e HEAD; echo $?` | `origin/play/loop-lab` = `2e1d242e`; ancestor status `0` |
| P3 | `for f in sim/exposure.ail sim/exposure_test.ail sim/tools/loop_exposure.ail tools/loop_exposure_ref.py; do if [ -e "$f" ]; then echo "PRESENT $f"; else echo "ABSENT $f"; fi; done; for f in sim/evidence.ail sim/loop/chart_test.ail sim/tools/loop_minds.ail tools/rng_ref.py; do test -f "$f" && echo "CONTROL present $f" \|\| echo "CONTROL MISSING $f"; done` | all four planned source files **ABSENT**; all four controls present |
| P4 | `git grep -n -E '^(loop-exposure\|loop-exposure-seed-\|loop-firewall\|play-quick\|loop-replay-test\|loop-test\|loop-parity\|loop-chart-test\|deps\|python-guard\|test)(:\|[[:space:]]*:)' -- Makefile 'mk/*.mk'` | no `loop-exposure` target; positive controls include `mk/loop.mk:33` loop-test, `:44` loop-parity, `:58` loop-replay-test, `:128` loop-firewall, `:208` play-quick, `mk/loop-chart.mk:21` loop-chart-test, `Makefile:79` deps and `:1179` python-guard |
| P5 | `git grep -n -A4 -E '^(deps\|python-guard):' -- Makefile` | deps `:80–83` locks sim/audio then uses `git diff --exit-code -I '"generated_at"'` **and `git checkout -q` on both lockfiles**; python-guard runs `sh tools/python_guard.sh` |
| P6 | `O=$HOME/.ailang/cache/registry/sunholo/observe/0.11.0; ls "$O"; test -d $HOME/dev/sunholo-data/ailang-packages/packages/observe; git -C $HOME/dev/sunholo-data/ailang-packages show origin/main:packages/observe/ailang.toml \| grep version` | published registry 0.11.0 source is present with all five planned edit files; `packages/observe` is **ABSENT** in the local packages checkout; its fetched `origin/main` manifest says `0.2.2`. The controller must therefore materialise the authoritative 0.11.0 source before X0 |
| P7 | `grep -n -E '^export (pure )?func (referenceDishAreaM2\|referenceTsysK\|largeArrayAreaM2\|fluxWm2\|linkSnr\|integratedSnr\|reachM\|eirpFromErpW)\|^version\|^\[release\]\|^kind' "$O/link.ail" "$O/ailang.toml"` | existing `fluxWm2`, `linkSnr`, `integratedSnr`, `reachM`, receiver constants are exported; manifest `version = "0.11.0"`, `[release] kind = "feature"` |
| P8 | `grep -l -E 'photonRateMono\|airyFirstNullRad' "$O"/*.ail \| wc -l`; positive control `grep -n -E '^export pure func (photonRate\|darkRate\|snr\|timeToSnrS\|referenceInstrument\|resolutionElement\|sunBlackbody)' "$O/photon.ail"`; OB maximum scan with OB-127 control | mono/Airy files = **0**; controls find `photonRate:137`, `darkRate:286`, `snr:297`, `timeToSnrS:307`, `referenceInstrument:318`; highest existing test id **OB-244**, control OB-127 present |
| P9 | `git grep -n -E 'sunholo/(observe\|relativity)\|tools/(rng_ref\|loop_exposure_ref)\.py' -- sim/ailang.toml tools/python-allowlist.txt` | `sim/ailang.toml:54–55` pins relativity 0.15.0 and observe **0.11.0**; allowlist `:21` has `tools/rng_ref.py oracle`, and no exposure oracle entry |
| P10 | `git grep -n -E '^export (pure )?func (referenceDish\|largeArray\|radarLeak\|tvLeak\|shipSuite\|radarProgrammesPerWorld\|leakSnr\|leakReachLy\|referenceTelescope)\|^export type (Receiver\|Leak)' -- sim/data/detect.ail; git grep -n -E '^export pure func (radarOnS\|radarCrossingChance\|radarReachLy\|radarHintReachLy\|tvReachLy\|radioRestReachLy\|radarCrossingSnr\|tvLookSnr\|narrowbandThreshold)\|^pure func (radarCrossing\|tvOver)' -- sim/evidence.ail` | `referenceDish:38`, `largeArray:39`, `radarLeak:41`, `tvLeak:43`, `shipSuite:44`; private `radarCrossing:438` and `tvOver:439`; exported `radarCrossingSnr:440`, `tvLookSnr:441`, `radarOnS:433`, `radarCrossingChance:436`, `radarHintReachLy:448` |
| P11 | `git grep -n -E '^export (pure )?func (emptyLink\|beamTolRad\|atHome\|sendPlan\|beamFrom\|aimAt)' -- sim/earth_link.ail; grep -n -E '^export pure func (seenAt\|onBeamLine)' "$O/lightcone.ail"; grep -n -E '^export pure func (apertureGain\|eirpOfW\|typicalRadarOnS\|areciboRandomLitShare\|julianYearS)' "$O/ladder.ail"` | earth-link exports at `:59`, `:63`, `:73`, `:78`, `:87`, `:119`; `seenAt:30`, `onBeamLine:64`; `apertureGain:46`, `eirpOfW:62`, `julianYearS:225`, `typicalRadarOnS:233`, `areciboRandomLitShare:238` |
| P12 | `git grep -n -E '^export type (Measured\|GateStar)\|^export pure func (newTruthIn\|cellCandidatesShellAged\|cellTargetsInBallAged)' -- sim/loop/truth.ail sim/lab_source.ail; git grep -n -A12 'func gateSpansOf' -- sim/loop/truth.ail` | `GateStar:73`, `Measured:76`, `newTruthIn:181`; `cellTargetsInBallAged` lab_source `:718`, `cellCandidatesShellAged:737`; **`gateSpansOf:259` is private**, so the tool reads exported `Measured.radio` and `GateStar.spans`, not that helper |
| P13 | `git grep -n -E 'reach_100pc.bin\|measuredCatalogue\|withPlanets\|newTruthIn\|^export (pure )?func main\|^func main\|^export (pure )?func summary\|^func summary' -- sim/tools/loop_chart_probe.ail sim/tools/loop_minds.ail sim/tools/loop_holes.ail; git grep -n -E '^LOOP_RUN\|^SCRATCH' -- Makefile mk/loop.mk` | probe loads `reach_100pc.bin`, measured catalogue and planets at `:356–366`, builds truth at `:107`, and has `main ! {IO, FS}` at `:356`; `LOOP_RUN` is `mk/loop.mk:5`, scratch default `Makefile:13` = `.godot/tmp` |
| P14 | `git grep -n -E 'Aldebaran\|TRAPPIST-1' -- sim/data/stars.ail; git grep -n -E 'checkEx6\|gateSpansForId\|popSpansForHost\|EX-6 the gate' -- sim/loop/chart_test.ail` | Aldebaran `:31` (`CNS5:1142`), TRAPPIST-1 `:41` (`Gaia DR3 2635476908753563008`); existing `checkEx6:1956`, span comparison `hostsOk:1993`, named `test "EX-6 the gate":2108` |
| P15 | `git grep -n '^render=' -- tools/loop_firewall.sh; git grep -n -A13 '^r5()' -- tools/loop_firewall.sh; git grep -n -A7 '^control()' -- tools/loop_firewall.sh` | render list at `:73` includes `sim/tools/loop_play.ail`; R5 rejects non-allowlisted game imports generically; controls increment `n` dynamically. No exposure-specific R5 code change is needed, only the new failing control |
| P16 | `perl -e 'alarm shift; exec @ARGV' 120 sh tools/loop_firewall.sh .godot/tmp/ll19-plan-firewall` | **PASS, 63 controls caught**. Therefore AC10's post-change expected count is **64**, not the stale “18” in the make-target comment |
| P17 | `for p in sim/loop sim/earth_link.ail sim/evidence.ail sim/data sim/cells.ail sim/lab_source.ail playtests tests/fixtures/loop; do if [ -e "$p" ]; then echo "present $p"; else echo "MISSING $p"; fi; done; git diff --stat 2e1d242e -- sim/loop sim/earth_link.ail sim/evidence.ail sim/data sim/cells.ail sim/lab_source.ail playtests tests/fixtures/loop` | all frozen implementation paths exist except `playtests` (absent at this HEAD); the read-only diff against `2e1d242e` was empty, rc 0; `tests/fixtures/loop` is the positive golden-fixture path |
| P18 | `git grep -n -E 'v1\.0\.0' -- .github/workflows Makefile`; `grep -n '^AILANG_RELEASE' Makefile` | CI v1.0.0 at workflow `:24`, `:88`; `Makefile:17 AILANG_RELEASE ?= v1.0.0`. The historical commit `32083c8` is recorded by the design/prior plans but was **not** revalidated without the binary |
| P19 | `grep -n -E 'YYYY-MM-DD\|### Added' changelogs/unreleased/README.md; test ! -e changelogs/unreleased/2026-12-21-loop-exposure-report.md; test -f changelogs/unreleased/README.md` | convention is `changelogs/unreleased/YYYY-MM-DD-<slug>.md` with `### Added`/`### Changed`/`### Fixed`; `2026-12-21-loop-exposure-report.md` was absent, README present |
| P20 | `jq -c '{id:.sprint_id,status,total_planned_loc:(.milestones\|map(.estimated_loc)\|add),minutes:(.milestones\|map(.estimate_min)\|add),all_passed:(.milestones\|all(.passes==true))}' .ailang/state/sprints/sprint_R3-LOOP-ONE-RULE-SET-M3B.json .ailang/state/sprints/sprint_R3-LOOP-DISH-PHYSICS-REACH.json; git diff --shortstat b71562e9^1 b71562e9^2 -- sim mk tools; git diff --shortstat f47f0078^1 f47f0078^2 -- sim mk tools` | LL-18 planned 565 LOC/7 slices and landed **754 insertions, 65 deletions in 8 files**; LL-21 M3b planned 1,147 LOC/217 min/8 slices and is implemented/all passed. Its first landing was deletion-heavy (373 insertions, 626 deletions), so gross changed lines, not insertions alone, calibrate this plan |

## Velocity, reuse and test protocol

**Velocity calibration.** LL-18's landed insertion count was 1.33× its 565 planned LOC; LL-21's eight focused slices budgeted about 27 min each and completed across the recorded implementation work. This plan likewise keeps six slices at 40–240 LOC, budgets 220 serial executor minutes, and leaves publication, long replay/parity/full-suite work and the 12-seed measurement to the controller. It does not inflate a milestone past 250 LOC merely to match historical insertion ratios.

**Registry reuse audit.** X0 = **contribute** to `sunholo/observe` 0.12.0 (the missing monochromatic rate and Airy helper). X1 = **none** (independence requires separate Python arithmetic). X2a = **depend** on observe 0.11.0 and existing game radio functions only. X2b = **depend** on observe 0.12.0 photon/link/ladder/lightcone functions and existing `earth_link`. X3 = **depend** on existing measured truth/catalogue/cell APIs; no new truth export. X4 = **none** (report and documentation).

**Test first.** Write the listed rows and run them before the corresponding production implementation. A missing symbol/target is acceptable for the initial red; mutation evidence is not. Existing regression pins (the R5 control and EX-14b) may be green on the parent and are labelled as such. For every listed production mutation: plant one compiling mutation, require the named behavioural row/command to go red, restore by hand from scratch, and rerun green. A compile error, timeout or unrelated red is not a kill. Never leave a mutant or weakened expectation behind.

**AILANG syntax gate.** No showcase/demo module is planned. X0 contracts are included: positive inputs and `throughput <= 1`; X2's core stays pure; X3 entries alone carry `! {IO, FS}`. Inline named tests are included as below. **Prompt version loaded: none at planning** because the pinned binary is absent [P1]. Before executing any `.ail` slice, the controller/executor must load `ailang prompt` on the provisioned v1.0.0 runtime and record its active version; this plan does not pretend that step happened.

## X0 · observe 0.12.0, controller publish and pin (110 LOC)

**Files.** In the controller-materialised `ailang-packages` source: edit `packages/observe/link_test.ail`, `packages/observe/link.ail`, `packages/observe/CHANGELOG.md`, `packages/observe/ailang.toml`, `packages/observe/_smoke.ail`. After publication, controller edits `sim/ailang.toml` and regenerates `sim/ailang.lock`. **Verified:** P6–P9 found every existing path, the absent worktree package, the 0.11.0 registry source and the current game pin.

**Test-first task order.**

1. Controller materialises the published 0.11.0 bytes as a package worktree and supplies its base SHA. Executor writes OB-245..OB-249 first: the five design values/tolerances, plus same-row OB-245/246 scaling assertions for non-unit throughput and a second receiver area (no new check ids). Run `ailang test`; require red on the two missing functions.
2. Add only `link.photonRateMono` and `link.airyFirstNullRad`, with the design contracts. Run until OB-245..249 and all existing package tests pass.
3. Update the smoke reference, package changelog, version 0.12.0 and `[release] kind = "feature"`; run quality and the scoped diff. **The executor writes and tests package code only. The controller publishes 0.12.0 under standing approval; there is no executor publish step.**
4. After publication, the controller pins the game, runs install/lock, commits the regenerated lock, then AC2, AC3 and `make play-quick`.

**Acceptance (design commands and expected results).**

```sh
# AC1, cwd = the authoritative packages/observe source; executor tests, controller audits
"$AILANG" test
"$AILANG" pkg quality
git diff --name-only --relative "$PKG_BASE" -- .
# Expected: all tests pass; quality reports 0 gates; diff names only
# link.ail, link_test.ail, CHANGELOG.md, ailang.toml and _smoke.ail.

# AC2, from the game root after the controller pins; one grep line, exit 0
grep -n '"sunholo/observe" = "0.12.0"' sim/ailang.toml && $AILANG check --package sim

# AC3, CONTROLLER ONLY; exit 0, committed lock unchanged apart from ignored generated_at
make deps

# X0 design gate, CONTROLLER ONLY; green
make play-quick
```

“Nothing else changes” is observed with the scoped git diff, not by writing old files. Existing export behaviour is covered by the complete package suite plus the later replay gates.

**Mutations (X0's own `link.ail`).**

- Replace inverse-square distance with linear distance → **OB-245/246 numeric values and OB-247 inverse-square ratio red**.
- Omit the photon-energy factor `lambdaM / (h*c)` → **OB-245 and OB-246 red**.
- Ignore the throughput argument → the added same-row **OB-245** non-unit-throughput scaling assertion red (and later EX-11/EX-16 provide integration coverage).
- Change `1.21967 * lambdaM / apertureM` to `lambdaM / apertureM` → **OB-248**, and the AT-25 spot **OB-249**, red.

## X1 · independent Python oracle (240 LOC)

**Files.** Create `tools/loop_exposure_ref.py`; add exactly `tools/loop_exposure_ref.py<TAB>oracle` to `tools/python-allowlist.txt`. **Verified:** P3 found the new file absent with four present controls; P9 found the allowlist's existing oracle row and no exposure entry; P5 found the guard command.

**Test-first task order.**

1. Add the allowlist entry and the CLI's independent 13-case table for EX-1..EX-11, EX-15 and EX-16, including the design's S_full/t_req/overlap expectations. EX-8 also gets a same-row assertion of lit seconds at sub-millisecond tolerance, because its probability tolerance alone cannot detect omission of one 217.6 s crossing. Stub the computations so `--check` fails; do not derive expectations from AILANG output.
2. Implement radio radiometer arithmetic and reaches (EX-1/2), photon arithmetic (EX-9/11/16), light-time/ray geometry, the scripted voyage, §4.1 overlaps/completion, and radar probability. Turn all 13 rows green independently of X0.
3. Implement `--dump`: parse the documented JSON, recompute every cell from positions/spans/emissions, and report row count and first discrepancy. Before X3's real dump exists, use a scratch synthetic dump and a perturbed copy to obtain one agreement and one intentional disagreement; no tracked fixture is added.
4. Run AC4 and the mutation drills. Python remains oracle-only, never a pipeline step.

**Acceptance.**

```sh
# AC4; expected exactly `loop-exposure-ref: 13/13 rows ok`; guard passes
python3 tools/loop_exposure_ref.py --check && make python-guard
```

The real-dump acceptance is AC8 in X3 and all-dump acceptance is AC13 in X4.

**Mutations (X1's own oracle).**

- Replace `sqrt(integration_time)` scaling with linear time → **EX-1..EX-7 and EX-15 red**.
- Report light-arrival time instead of overlap start + required integration → **EX-3, EX-4, EX-5, EX-6, EX-11, EX-15 and EX-16 red** (EX-7/EX-9's tolerances are too loose for this mutation and are not claimed as kills).
- Ignore technological-span clipping for a plan → **EX-16 red**.
- Omit the one-crossing subtraction from radar lit time → **EX-8's same-row exact-lit-seconds control red**.

## X2a · pure leakage core and integration-aware hearing (240 LOC)

**Files.** Create `sim/exposure.ail` and `sim/exposure_test.ail`. Do not edit `sim/ailang.toml` in this slice. **Verified:** P3 confirmed both paths absent; P10/P11 verified every existing radio and year-conversion function used here. The current 0.11.0 pin is sufficient [P9], so X2a has no X0 dependency.

**Test-first task order.**

1. Create named tests **EX-1, EX-2, EX-3, EX-4, EX-5, EX-6, EX-7, EX-8 and EX-15** with the design's exact values/tolerances, including `radarHintReachLy` equality in EX-2 and both technological spans in EX-15. EX-6 also gets a same-row technological overlap shorter than 217.6 s whose result must be `never`; EX-8 gets the same sub-millisecond lit-seconds assertion as the oracle. Run strict tests against the not-yet-created core; capture the intended missing-module/symbol red.
2. Implement pure `Listener`, `Emission`, `Heard` data, all leakage-related DESIGN functions, the receiver-suite override, TV/radar S/N through exported wrappers, reaches, full-look S/N, required seconds, span/light/horizon intersections, completion year, whole-crossing rule, and `radarCrossingChance` expectation. Do not import truth/history or add optical package calls.
3. Run strict and interpreter tests separately; require identical 9/9 results. Then drill the mutations and rerun both.

**Acceptance.**

```sh
# Focused AC5/AC6 boundary; both engines exit 0 and report the same 9/9 count.
# Full AC5 remains open until X2b adds EX-9..11 and EX-16.
cd sim && $AILANG test --strict-bytecode exposure_test.ail && $AILANG test exposure_test.ail
```

**Mutations (X2a's own core).**

- Use `t_look * (10/S_full)` instead of its square → **EX-3/EX-4/EX-15 red**.
- Drop the listener-span intersection → **EX-5 and EX-15 red**.
- Remove the whole-217.6 s crossing requirement → **EX-6's same-row short-overlap control red**.
- Always use the dish suite instead of the requested receiver → **EX-4 and EX-7 array cases red**.

## X2b · scripted voyage, beams and plans (230 LOC)

**Files.** Edit only `sim/exposure.ail` and `sim/exposure_test.ail`. **Verified:** P10/P11 verified the reference telescope, link, lightcone, photon and aperture helpers; P14 verified both catalogue port ids. P8 verified the two new package names were absent from 0.11.0, which is why this slice alone waits for X0.

**Test-first task order.**

1. Append **EX-9, EX-10, EX-11 and EX-16** with the design's signal/background/S_full/t_req values and exact heard/never expectations. Run the strict suite; require red on the missing voyage/optical implementation before writing it.
2. Build the scripted voyage with existing `emptyLink`, `sendPlan`, `beamFrom` and `aimAt`; derive all port positions at run time. Add Earth beam segments, moved-origin plan rays, the optical receiver/band, observe 0.12.0 `photonRateMono`, Sol background/dark noise, `timeToSnrS`, 30-day plan clipping and the Airy sensitivity input. Every Design value remains a named, source-tagged function, including `opticalResolution`.
3. Require the same 13/13 on strict VM and interpreter, then drill and restore each mutation.

**Acceptance.**

```sh
# AC5 and AC6 complete: both exit 0, same 13/13 count, no evaluator fallback
cd sim && $AILANG test --strict-bytecode exposure_test.ail && $AILANG test exposure_test.ail
```

**Mutations (X2b's own core).**

- Aim a plan along the port vector instead of the moved-origin `Sol - from` ray → **EX-11 and EX-16 red**.
- Ignore the receiver throughput in the optical signal → **EX-11 and threshold-limited EX-16 red**.
- Let a plan integrate after the listener's technological span ends → **EX-16's 10-day and 15-day cases red**.
- Replace the Earth segment's actual `beamFrom`/heard time with `t_on = 0` → **EX-9 red**.

## X3 · measured-truth report, make targets and firewall (240 LOC)

**Files.** Create `sim/tools/loop_exposure.ail`; edit `mk/loop.mk` (append exposure variables, per-seed pattern and summary driver) and `tools/loop_firewall.sh` (one R5 control). Read-only outputs are only `.godot/tmp/loop-exposure/seed-<n>.{txt,json}` and summary logs. **Verified:** P3/P4 confirmed the tool/targets absent with positive controls; P12–P15 verified the truth/cell/report/firewall APIs. `gateSpansOf` is private and is not called [P12].

**Bytecode deviation (N4).** The `loop-exposure` and `loop-exposure-seed-%` make targets run `--bytecode` rather than `--strict-bytecode` because `std/fs` `readFile`/`readFileRaw`/`writeFile`/`mkdirAll` are BC001 "evaluator-only under `--strict-bytecode`" on AILANG v1.0.0 (reported upstream in iteration 204); the pure core `sim/exposure.ail` stays strict (`--strict-bytecode`, AC5/AC6). Re-probe `--strict-bytecode` on the tool at the next AILANG bump.

**Test-first task order.**

1. Before implementation, run the AC7 seed-7 command, AC8 dump command and AC9 checks command; capture intended red for missing target/dump/checks. Add the R5 scratch client importing `stapledons/sim/tools/loop_exposure (main)` and require the firewall to catch it. This control is a regression pin and may already be green because R5 is generic [P15].
2. Implement catalogue loading/measured truth and listener extraction from `Measured.radio` spans plus `cellCandidatesShellAged`; filter spans overlapping `[-164,10000]`. Build sorted rows, all counts/expectations, deterministic text and complete JSON, the per-seed entry and make pattern. Re-run AC7/AC8.
3. Implement EX-13's three independent 59 ly full-leaf ball comparisons and EX-14's exact `(star id, techT, endT)` multiset reconciliation. `EXPOSURE_CHECKS=drop1` must remove one gate-derived span only in that check's input and return nonzero; a real miss still lists/adds the world but fails as the design requires. Add `summary` and its FS count-line reader.
4. Run the normal and dropped-span AC9 commands separately, AC10, AC14 and all unchanged observations. Do not run the default 12-seed target.

**Acceptance.** AC7 below is the design command made sandbox-safe **and completed for EX-12**: it preserves both text and JSON before the second run. The doc's literal `/tmp/e7a` form compares text only and is not sufficient evidence for EX-12.

```sh
# AC7 + EX-12, executor, one seed twice; expected about 3 min, both cmp commands silent
mkdir -p .godot/tmp/ll19-ac7 && \
  make loop-exposure EXPOSURE_SEEDS=7 && \
  cp .godot/tmp/loop-exposure/seed-7.txt .godot/tmp/ll19-ac7/seed-7.txt && \
  cp .godot/tmp/loop-exposure/seed-7.json .godot/tmp/ll19-ac7/seed-7.json && \
  make loop-exposure EXPOSURE_SEEDS=7 && \
  cmp .godot/tmp/ll19-ac7/seed-7.txt .godot/tmp/loop-exposure/seed-7.txt && \
  cmp .godot/tmp/ll19-ac7/seed-7.json .godot/tmp/loop-exposure/seed-7.json

# AC8; expected `loop-exposure-ref: seed 7 all <n> rows agree`, n > 0
python3 tools/loop_exposure_ref.py --dump .godot/tmp/loop-exposure/seed-7.json

# AC9 normal; exit 0 and both exact evidence lines
make loop-exposure EXPOSURE_SEEDS=7 EXPOSURE_CHECKS=1
# Expected: EX-13 balls=3 missing=0; EX-14 missing=0 extra=0 mismatched=0

# AC9 injected control; expected EX-14 missing=1 and make nonzero. The shell passes only
# when nonzero AND the line are observed. Run separately under the same 400 s alarm.
rc=0; make loop-exposure EXPOSURE_SEEDS=7 EXPOSURE_CHECKS=drop1 > .godot/tmp/ll19-drop1.log 2>&1 || rc=$?; \
  cat .godot/tmp/ll19-drop1.log; test "$rc" -ne 0 && grep -F 'EX-14 missing=1' .godot/tmp/ll19-drop1.log

# AC10; expected PASS and 64 controls caught (63 baseline + this control)
make loop-firewall

# AC14 / EX-14b, executor, strict VM, under the 400 s alarm
AILANG="$AILANG" make loop-chart-test
# Expected: loop-chart-test all pass, including `EX-6 the gate`.

# AC11 verbatim design observation; expected empty output
 git diff --stat origin/play/loop-lab -- sim/loop sim/earth_link.ail sim/evidence.ail sim/data sim/cells.ail sim/lab_source.ail playtests
# Fixed-base, read-only strengthening; expected empty diff and exit 0. Never writes those paths.
git diff --exit-code 2e1d242e -- sim/loop sim/earth_link.ail sim/evidence.ail sim/data sim/cells.ail sim/lab_source.ail playtests tests/fixtures/loop

# AC12, CONTROLLER ONLY; expected green. Executors never run either command.
make play-quick
AILANG="$AILANG" make loop-replay-test loop-firewall
```

**Mutations (X3's own tool/shell production).**

- Restrict the cell scan so the outer sample ball is omitted → **EX-13 / AC9 reports missing > 0 and exits nonzero**.
- Disable dropped-span detection in the reconciliation → **AC9's `drop1` control red** because it returns success or fails to print `missing=1`.
- Add a wall-clock timestamp to either report file → **EX-12/AC7 `cmp` red**.
- Add 1 year to a reported JSON year cell while leaving its text cell unchanged → **AC8 oracle disagreement red**.

## X4 · full 12-seed measurement and finding (40 LOC)

**Files.** Edit only `design_docs/planned/r3/loop-exposure-report.md` §Finding and create `changelogs/unreleased/2026-12-21-loop-exposure-report.md` with `### Added` and the measurement/report summary. The latter supplies the design Deliverables' changelog entry, which its conflict surface omitted. **Verified:** P19 verified the fragment convention and prior absence; P2/P17 fixed the comparison base and frozen paths.

**Task order and mutation evidence.** X4 adds no permanent production file, but it owns acceptance of the full-report **summary/aggregation production path** in `sim/tools/loop_exposure.ail` built in X3. Before accepting the report, drill two compiling mutations in that path: (1) skip seed 12's count line → **AC13 must go red / produce 11 rows instead of 12 + sum**; (2) omit the sum row → **AC13 must go red because its required sum is absent**. Also perturb one year in a copied seed JSON → **AC13's oracle must disagree** (a data negative control). Restore code by hand and regenerate scratch; never edit expected numbers to agree. Then transcribe the actual 12 rows and sum into §Finding with two or three plain sentences, without tuning any value or making a ruling.

**Acceptance.**

```sh
# AC13, CONTROLLER ONLY, full default 12 seeds; never an executor gate
make -j4 loop-exposure
for n in 1 2 3 4 5 6 7 8 9 10 11 12; do
  python3 tools/loop_exposure_ref.py --dump ".godot/tmp/loop-exposure/seed-$n.json" || exit 1
done
# Expected: summary has 12 seed rows and sum; every dump says all <n> rows agree;
# the design's Finding contains that measured table and no placeholder expectation as its result.

# Executor documentation checks only; expected no whitespace errors and no placeholder marker
git diff --check
grep -n 'to be filled by X4' design_docs/planned/r3/loop-exposure-report.md && exit 1 || true
```

## Controller closeout

After committed X3, and again after X4 if docs/report wiring changed, the controller runs the design's unchanged-outcome gates: `make play-quick`, `make loop-replay-test`, `make loop-tui-test`, `make loop-chart-test`, `make strict`, `make parity`, `make loop-test`, `make loop-parity`, and `make test`. All are **controller-run**, even if a particular invocation is short. Observe no-change with the fixed-SHA diffs in X3 and with replay/golden commands; never touch fixtures to make them green. Run AC13's full report and all 12 oracle dumps, record timings and counts in the sprint JSON/PR, then run the GitHub fast tier and independent generator≠judge evaluation. The new report target is not added to CI or nightly.

If any executor command reaches 400 s, a package premise differs, a frozen diff is nonempty, EX-13/EX-14 misses, or an oracle disagrees, stop at the current milestone with `passes: false`; preserve logs and the exact red row. Do not silently reduce scope or convert an observed regression into a new expectation.
