# LL-21 · R3-LOOP-ONE-RULE-SET-M2 · iteration 195

**Planned · M2 only · 20 December 2026** · [Approved design](loop-one-rule-set.md) · [Sprint state, commands and evidence](../../../.ailang/state/sprints/sprint_R3-LOOP-ONE-RULE-SET-M2.json)

## Findings for the controller

* **AC-7 needs a ruling.** The literal pattern gives 200 lines, including seven occurrences of `loop-far-beacons: ` in mk/loop-chart.mk. Keeping the public target and its diagnostics leaves seven, so the literal zero criterion stays open. I propose excluding only that prefix before the field-name alternative and additionally comparing the entire raw result with those seven base lines. This gives 193 today and must give zero in H. No change to the approved design is assumed. The controls give 10 testDilemmaAt matches and a real opening read at actions.ail:300 [P4–5, P19, P30, P33].
* **Base checks.** No executed product gate failed. The firewall passed with 63 controls and the literal and fixture comparisons passed [P19–20, P33]. **Dry-run failure** — `make -n loop-views-test` returned 2. Its recursive recipe runs the enclosing shell, prints the child recipe and then tries to read an uncreated orphan/pics/local.ndjson [P2–3, P30]. The target exists at mk/loop-views.mk:29. This gives no runtime verdict. Host rerun required. Other runtime suites and the controller's new quick timing are pending.
* **Scope corrections.** OR-14 must target the radiator helper in actions.ail. tech.ail:807 has a separate buildActions for qualified keys [P6]. The D-196 step ends at step.ail:1105. Lines 1107 onward describe D-209 [P13, P16]. The design calls learn test-only, but loop_chart_probe.ail:295 and loop_minds.ail:143,145 call it [P26]. Keep the API. The old header-only tests are gone [P27]. Two screen checks still assert earlier rules without reading Setup [P15, P30]. Trim those halves in B/C. Leave the unrelated residual hole- greeting at step.ail:155 for the controller's M1 follow-up [P21, P23].
* The controller-only TUI golden compares pure demos and the session transcript. The separate scripted recipe compares the Sol run file [P3, P23]. Keep the host boundary for both TUI and views. Any sandbox socket or tmux verdict is **UNINFORMATIVE UNDER SANDBOX**. The executor records that label and the controller checks on a tmux-capable host, including lateAdopt without a skip.

## Delivery boundary

D-224, D-218, D-185/D-186. All lines are at `3de0522d` on `origin/play/loop-lab`, M1 merge #564 [P1]. Paths without directories are in `sim/loop/`. Use the M1 planning format [P1, P28]. No gameplay, physics, visible costs, option order, immediate access, truth access, AI inputs, packages, View shape or replay format changes. Hold both literals fixed. R1 means a difference stops the slice for diagnosis. Never re-pin or refresh fixtures. Leave destRank, kindChart users and catalogue ids for M3. Keep all 45 GameState fields including hotRadiatorsAt [P5–6, P22, P32].

### Eight independently green executor runs

| Run | Slice | Changed lines | Minutes | Work | Additional gates |
|---|---|---:|---:|---|---|
| A | S1a | 175 | 24 | Remove the radiator project and prove refusal in every phase | X V |
| B | S1b | 105 | 25 | Fold reception, charting and voyage projection | M V J |
| C | S2 | 140 | 26 | Use physical short legs, speed choices and fading | L V H J |
| D | S3 | 145 | 26 | Keep general sweeps, card pauses and ageing | Y H J |
| E | S4a | 145 | 25 | Fold the hunt and counsel and remove the society selector | H K S Zs |
| F | S4b | 155 | 23 | Remove all contact version arguments in one change | T |
| G | S5a | 125 | 20 | Retire historical comments and document the fixed mechanics | H |
| H | S5b | 145 | 27 | Shrink Setup atomically and close the contract and guards | Z raw N M L R J |
| | **Total** | **1,135** | **196** | Controller time extra | |

All estimates count additions plus deletions. The design estimated about 660. This budget includes downstream arity edits, old screen assertions, focused checks, source guards and contract cleanup. S1 separates the complete project deletion from the other three flags. A runs slightly large to delete the offer, dispatch, event and UI together. S4 groups hunt, counsel and standalone society cleanup, isolating the four linked contact signatures in F. S5 separates historical prose from the structural change. Each row depends on the preceding green row.

**Why H is atomic.** The declaration, both complete literals, the diagnostic comparisons and eleven rejection fixtures reference the same fields [P4–5, P11, P16, P31–32]. Keep all 22 through G and reject overrides during the transition. A–F remove behavioral reads and obsolete test fixtures first. H moves every remaining consumer with the type, leaving 11 fields. No intermediate broken tree crosses a run boundary.

## Gate protocol

Run from `/Users/voightkampff/dev/sunholo-data/stapledons-godot-iter195` in bash with the pinned v1.0.0 runtime [P1]. Local runs unset CI to keep the bump guard read-only [P21]. Maximum 30 minutes per executor run and ten minutes of silence. Reserve about eight minutes for one quick run using the controller's prior 479 s as a planning input. Never run two in one executor budget. Use a separate heartbeat for every long command and keep its exit status.

```bash
export PATH=/Users/voightkampff/dev/sunholo-data/stapledons-godot/runtime/bin:$PATH
unset CI AI_LIVE
gate195() (
  (while sleep 60; do echo running; done) &
  hb=$!
  trap 'kill "$hb" 2>/dev/null || true' EXIT
  perl -e 'alarm shift; exec @ARGV' 900 "$@"
)
```

**Every row runs P I B G W C Q plus its additional gates.** Codes below identify commands, independent of run letters. Wrap each with gate195. For Q this expands to `perl -e 'alarm shift; exec @ARGV' 900 make play-quick` inside the heartbeat. The JSON spells out each invocation and embeds the heartbeat for quick. Use one heartbeat per command. Require rc 0 and the named verdicts. Use distinct logs. Parallelize only independent checks within host capacity. Keep mutation edits out of all concurrent gates. If time runs out, leave pending, save cumulative edits, deletion list, outputs, rc and next command in `/tmp/i195/ll21/<run>/` and resume with a fresh budget. No partial pass. Controller commits.

```bash
# P
gate195 bash -eo pipefail -c 'p=sim/loop/types.ail; grep -n "rulesFingerprint()" "$p"; git show 3de0522d:"$p" | grep -nE "(kernelVersion|rulesFingerprint)\(\)" | cmp - <(grep -nE "(kernelVersion|rulesFingerprint)\(\)" "$p")'
# I
gate195 sh tools/loop_one_rule.sh fingerprintStable
# B
gate195 bash -eo pipefail -c 'for f in tests/fixtures/loop/{tui_golden,canon_golden}.{md,ndjson} tests/fixtures/loop/voices_run.ndjson tests/fixtures/loop/views/20261216-105052-7.{ndjson,keys}; do git show "3de0522d:$f" | cmp - "$f"; echo "$f identical"; done; git diff --exit-code 3de0522d -- tests/fixtures/loop/views'
# G
gate195 bash -eo pipefail -c 'test "$(awk '\''/^export type GameState = \{/{f=1;next} f&&/^\}/{exit} f'\'' sim/loop/state.ail | grep -cE '\''^[[:space:]]+[a-zA-Z]+:'\'')" -eq 45'
# W
gate195 make loop-firewall
# C
gate195 make loop-canon-golden
# Q
gate195 make play-quick
# X
gate195 sh tools/loop_one_rule.sh noBuildProject
# V
gate195 bash -eo pipefail -c 'out=$(env -u AI_LIVE ailang run --quiet --strict-bytecode --package-dir sim --entry screensVm --args-json 0 sim/loop/screens_test.ail); echo "$out"; test "$out" = screens-ok'
# M
gate195 ailang check sim/tools/loop_minds.ail
# J
gate195 make loop-chart-test
# L
gate195 ailang check sim/tools/loop_sweep_learn.ail
# H
gate195 make loop-hunt-test
# Y
gate195 sh tools/loop_one_rule.sh sweepOnlyGeneral
# K
gate195 make loop-counsel-test
# S
gate195 make loop-society-test
# Zs
gate195 sh tools/loop_one_rule.sh society
# T
gate195 make loop-landing-test
# Z
gate195 sh tools/loop_one_rule.sh noLegacyBranches
# raw
gate195 bash -eo pipefail -c 'F="surveyRules|hopSpeeds|chartFinds|sweepCards|voyageView|holeHunt|counselRules|societyRules|contactRules|hotRadiators|beacons"; p="\.($F)\b|\b($F): "; git grep -nP "$p" -- sim/loop sim/tools mk tools | tee /dev/stderr | cmp - <(git show 3de0522d:mk/loop-chart.mk | grep -n "loop-far-beacons: " | sed "s@^@mk/loop-chart.mk:@")'
# N
gate195 bash -eo pipefail -c 'test "$(awk '\''/^export type Setup = \{/{f=1;next} f&&/^\}/{exit} f'\'' sim/loop/types.ail | grep -cE '\''^[[:space:]]+[a-zA-Z]+:'\'')" -eq 11'
# R
gate195 make loop-replay-test
```

P and I are OR-12. Require `grep -n 'rulesFingerprint()' sim/loop/types.ail` to print exactly `24:export pure func rulesFingerprint() -> string = "a529491958e80445"` and line 21 to remain `export pure func kernelVersion() -> string = "loop-kernel-0.2.0"` [P16, P19, P33]. Q independently computes OR-1 over both games and runs the named strict VM checks [P3, P22, P28, P32]. B checks AC-3 whole files including header and transcript identity, plus views sidecars. C plays canon again. W protects D-68. G checks AC-13. V exercises the pure screen assertions without a terminal [P31]. M/L check tools outside quick's type-check list [P3]. Each code is one invocation even when several criteria share it.

**Dry-run inventory** [P2–3]. Checked each with `make -n` under a 30-second alarm. `play-quick`, `loop-canon-golden`, `loop-firewall`, `loop-hunt-test`, `loop-counsel-test`, `loop-landing-test`, `loop-society-test`, `loop-chart-test`, `loop-tui-golden`, `loop-real-chart`, `loop-chart-parity`, `loop-archive-leak`, `loop-replay-test` all returned 0. The views exception is above. No new Make target is required.

For nearby historical wording also clean actions.ail:624,756,848,912, screens.ail:914,971–972 and knowledge.ail:486 in C [P7, P17, P30]. Preserve the hop-speed checks for actual offered choices. Leave the client guards for an absent crew and qualified tech keys intact.

**Forbidden** — `make loop-test`, `make loop-parity`, `make test`, `make golden`, `LONG=1`, GPU work, windows, publishing, live services and every Git write. No Godot needed. Any separately authorized Godot use must be headless.

## Checks and execution order

Write failing checks first. Add pure named test blocks and loopVm verdict entries for OR-13 and OR-14 at loop_test.ail:2821–2928 [P11, P22, P27]. Where existing behavior already passes, plant the specified regression for red. Add the shell checks as modes of `tools/loop_one_rule.sh`. Keep the script's own text free of field-shaped examples. Search tracked working files before commit and rerun after controller commit. Treat git grep status 1 as absence only after a successful control. Status above 1 fails the check. Never hide an error behind wc.

| Check | First run | Assertion |
|---|---|---|
| OR-14 noBuildProject | A | Six-phase behavioral check plus X. In actions.ail and step.ail reject whole identifiers buildActions, buildAction, buildKey, buildRadiators and radiatorsOnline. Require legal and stepVoice as controls. Exclude tech.ail [P6, P8, P25, P31]. |
| OR-12 fingerprintStable | A–H | I implements P on the working file with optional scratch input, requiring both exact numbered literals against M1. Run alongside rulesPinned. The ordinary committed bump guard alone cannot prove this invariant [P21, P28]. |
| OR-13 sweepOnlyGeneral | D | Current sweepGeneral becomes the behavioral check. Y rejects sweepStepD196, sweptNow and a direct lensSweep call in step.ail. Require sweepRun and lensSweepWith [P7, P13–16]. |
| Society cleanup | E | Zs rejects societyRulesScalar, societyRulesFactions, societyRulesNow, useFactions and effectiveSigma in society.ail with scalarAt and societySupportAt controls [P9, P25]. |
| OR-11 noLegacyBranches | H | Z runs the controlled search below and X, Y, Zs. Wire only structural checks into quick and ci-loop. Keep I and raw base comparisons outside permanent CI. |

Use the following search specification for Z, subject to the AC-7 ruling. Preserve the controls from both OR-11 and the acceptance table. Log the original result using raw above. The final original count must be reported even if the refinement is accepted.

```bash
F='surveyRules|hopSpeeds|chartFinds|sweepCards|voyageView|holeHunt|counselRules|societyRules|contactRules|hotRadiators|beacons'
git grep -nP '\.testDilemmaAt\b|\btestDilemmaAt: ' -- sim/loop
git grep -nP '\.setup\.opening\b' -- sim/loop
git grep -nP "\.($F)\b|(?<!loop-far-)\b($F): " -- sim/loop sim/tools mk tools
```

### S1a · A · Remove the radiator project and prove refusal in every phase

**hotRadiators = false** [P4–6, P8, P14, P22–23, P25, P27, P29, P31, P33]. Delete actions.ail:502–546 including buildKey, gainYear, beforeAfter, repayText, ceilF, buildAction and buildActions. Remove the Docked concatenation at 1185, powerText at 475 and project-only imports at 36. Keep kelvinText for 483. Delete step.ail:884–901 buildRadiators and radiatorsOnline, dispatch 1262 and call 1444. Feed evs0 directly at 1445 in both cases, preserving heed and voice order. Trim imports 41/46. Delete bask.ail:47–51 project constants and revise 23–27. Keep thermal calculations and the separate high-temperature physics checks. Preserve step.ail:100 None, state.ail:140, types.ail:461 and view.ail:72/604 including the JSON field.

Remove project rendering at screens.ail:349,354,357,364,721,873,2025,2076 and legal-key forwarding at tui.ail:313. Preserve the existing D-197 refusal at 334. Clear project prose at screens.ail:634,715–716,2002, types.ail:380,440–442 and state.ail:84–85. Leave build identity and tech actions alone.

**Tests** [P6, P11, P14, P19, P22, P25, P27]. Delete hotRadiators and noHotRadiators wholesale at loop_test.ail:1129–1179,2878–2879 and clean import 20. Install OR-14 there. Exercise seed 7 Sol and canon, planned 1s, testSetup 1s/y in flight, quietSetup 2s/y in survey, default W in council and Sol e over. Match the six Phase constructors individually before checking each state. Require no legal or observed bare u or build kind and stepKey(u) Err. Include a positive legal wait at Sol. Keep bask and baskPhysics.

### S1b · B · Fold reception, charting and voyage projection

**beacons = true** [P4, P11, P14, P24, P29, P31, P34]. Pass true at step.ail:263 and sim/tools/loop_minds.ail:142,144,271,272. Rename the unrelated boolean argument to includeBeacons in truth.ail:742,761–763 and loop_test.ail:1842–1844. Keep both low-level settings and beaconAimedAtSol:1850–1865/2900. Extend it to drive two 30-day stares (key a) at quiet Sol with the planted builder from 1838–1852. Require the candidate then confirmation for beacon-test in the ledger through stepKey, so disabling the game call cannot hide behind direct scans. M1 already removed lifeOffReplays and beaconsOffReplays [P27].

**chartFinds = true, voyageView = true** [P4, P11, P13, P15, P25, P30]. Inline the singleton chartAction from actions.ail:1168 at 1185–1186 in the same order, preserving phase and target validation. In view.ail:257 always emit Some(voyageOf(...)), at 308 map all hindsights by world. Preserve Option types, visit ordering and unknown-world refusals. Trim chartFinds at loop_test.ail:2713–17,2734,2744, keeping 2721–2755/2852 replay, free placement and newest-six assertions. Trim voyageView:1269–72,1277,1289–90,1295/2928 to both current seeds and positive JSON. Derive found from actualState, label and arrival time as at 1280–88. Reword its title to avoid the colon after voyageView. In screens_test.ail:735–758 remove old findsView-only cycle/Help/disabled V expectations at 742,746–749,754–755. Keep voyageLens six lenses, V toggle, widths and visitedFinds. Retain defensive Option handling and synthetic rendering fixtures. Reword the comments assigned to B in the hit ledger.

### S2 · C · Use physical short legs, speed choices and fading

**surveyRules = 2, hopSpeeds = true** [P4, P7–8, P10, P13, P15, P17–18, P26, P30]. In actions.ail:855–860 remove hopSpeedsOf and speedsOffered. Use hopSpeeds() at 759,768,776,993,1142. At 862–863,878 and callers 733,735,737,982,984 use sp.id, the parenthesised name and the speed reason unconditionally. Collapse 958–965/986 to one surveyReasons with that line. Drop 881's immediate profile return, retain 884's physical ceiling and affordability tests. Keep Design, fast, slow in that order. At 1115 pass true to sweepProspect. In step.ail:225 always map evidence, at 230 pass true to learnAllWith. Preserve its parameter and the lower-level controls at knowledge.ail:379,488–519. In sim/tools/loop_sweep_learn.ail:6–10,48–52,60 remove the rules argument, override and six-way report. Run each of G1 and G2 once on the current quiet fixture, with no legacy labels.

**Tests** [P7, P10–11, P15, P17, P26–27, P30]. In loop_test.ail trim shortLegsPhysics:1975–2002 (1981,1986–87,1992 old q only), hopSpeeds:2004–2052 (2014,2016,2018,2022–23 and old halves 2039–42). Keep 2850–51. Derive beta from distance / (c × leg duration), floored per speed, with the existing profile fallback. Check 30/10/365.25 days, cost via surveyHopKg, exact key order, choices, suffixes and reasons, mass/time trade and the charged slow step. In screens_test.ail:290–322 trim only lensView no-speed assertions at 300,303–304 and stale wording. Preserve the G2 preset and unavailable-speed cases.

Trim sweepNulls:2054–2077/2854 now, including the false sweepCards fixture at 2062. Use holeSetup("standard") from 2214 and only the live G1. Delete d200, old, the version assertion and all constant-row ratios. Use the independent evidence construction in D below immediately. This moves the shared fixture once. Keep prospectFixture controls.

### S3 · D · Keep general sweeps, card pauses and ageing

**sweepCards = true** [P4, P7, P13–17, P22, P28, P30–31]. In step.ail:99 pass setup.life for ageing, preserving quiet crews. At 204–221 unwrap 205–217, drop the gas-only else, retain wider-sweep deduplication at 197–203. At 1080 call sweepRun(s, pr, a.label, false) only. Delete 1083–1105, sweptNow:177 and the lensSweep import at 35. Keep sweptWith:180–184, resume at 774, lensSweepWith(...,true) at 1194–95 and pause at 1213. Keep the low-level measurement and chart callers. In actions.ail:1110–1112 keep general scan and pause copy, at 1128 remove only the switch, retaining progress and matching-lens/radius conditions.

**Tests** [P10–11, P13, P17, P21, P25–28]. Trim loop_test.ail holeSurvey:1938–1973,2210/2849. At 1943 use quiet holeSetup. Keep 46,036 FGK, 3.763±.002 ship years, 920.8±.5 kg, both clock deltas, position and completion. Replace 1956–57 with sweep start and done events (1177–81,1211) and detected non-planet, non-radio signs. Drop the automatic stop at 1960–71. Transfer the moving-hole assertion to the live G2 pause. Rename the retained sweepGeneral:2079–2138/2855 to sweepOnlyGeneral. Delete old/keptOld and comparisons at 2093–95,2097,2099. Keep the counted signs, minds-first result, pause, last stop_sweep:G2 badge, immediate resume, explicit stop leaving the original card, then Continue costing (1 − done) × full. Trim captainCards:2144–2170/2856 at 2166–67, dropping the old no-age assertions. Keep milestone, successor, health and badge checks plus ageing on for life and off for quiet.

**sweepNulls oracle for C and D** [P10, P13, P21, P25–26, P28]. From a completed first embedded G1 use checked = lifeChecked = preset FGK, left = 1, all found ids as kept, detected techno records among them as makers and the full sign histogram. Require all new positions in found and every found id in positions, allowing previously known worlds. Derive nulls = 0 and signNulls = max(0, checked − makers count − sum of signs). Build that single general evidence row with lens:radius id independently in the test. Compare the learned sweep log likelihood and galaxy estimate against learnAllWith on the pre-sweep knowledge and updated records with that row and fading true. Require an actual `sweep:` row, changed estimate and census exclusion per knowledge.ail:521–525,618. Do not copy a printed threshold.

### S4a · E · Fold the hunt and counsel and remove the society selector

**holeHunt = true** [P4, P12, P17, P21, P25, P29]. actions.ail:262 retain the nearest three found holes excluding the current one. At 1215 map watchPresets unconditionally at the existing call sites. view.ail:379 always supply Some(coverageOf(s)) and at 440 keep the Some hunt with options from legal actions. Delete holeHuntReplays at hunt_test.ail:123–133/516. Move its current quiet H1 replay witness to watchRest:77–96/514, comparing with the direct result and checking zero refusals, hunt and coverage present. Preserve watchCardBound and foundHoleDestination.

**counselRules = 1** [P4, P9, P12–13, P15, P24–25, P28]. Remove counselRulesNow at counsel.ail:54–55. In heed.ail:31 retain only the life guard before search-card lookup. At view.ail:168 use 1 with crew and 0 without. Keep client guards for an absent crew. Delete counselVersioned at counsel_test.ail:209–215,332,349 and clean import 16. In counselHeed:183–204,331,348 drop the off state at 188, paired step 191–92 and off assertions 194–197. Keep actual G1 event and burn negative. Assert live/quiet projection separately. For trust use heedLife on the same known Life with G1 advice at 39, independent ±2 clamped to 0–100 per featured role. Verify the population against applyBind with the backing and passed departments at 40 per mille, apprentice mapped to shipborn and the same card/key/year binding as heed.ail:55–64. Time advances before heed at step.ail:1438–45, so comparing the entire G1 step directly to pre-trip trust would confound crew changes.

**societyRules = 0** [P4–5, P9, P12, P25, P28–30, P32–33]. Remove society.ail:41–47 scalar/factions/now constants and useFactions, plus effectiveSigma:392–395. No kernel routing to replace. Preserve scalarAt and societySupportAt independently. Delete societyRulesVersioning/checkVersioning at society_test.ail:290–305,662,690 including its 0 vs 1 claims, clean imports 12,15,22. Retain sd5ScalarReduction and all model tests. Update the versioning description at mk/loop.mk:214.

### S4b · F · Remove all contact version arguments in one change

**contactRules = 1** [P4, P9, P12, P14, P17, P24–26, P29–32]. Remove contactRulesNow at landing.ail:38–41. Delete the first parameter at 136 checkAtRestForMeff, 146 validateMeffChange, 163 validateAltitudeAt and 383 validateAltitudeTransition, its forwarding at 147 and the disabled errors at 137,164,384. Update actions.ail:1269,1281 and step.ail:1475,1491 together. Remove disabled branches in step.ail:1534 landAt, 1593 liftOffFrom and 1625 signalAtRest. Preserve the following docked, altitude, physical and light-only guards. Clean landing.ail:135, step.ail:1465–66 and mk/loop-landing.mk:4 prose.

**Tests** [P9, P12, P18, P25–26, P30–31]. In landing_test.ail remove import 10's version helper and leading 1 at meffCeiling 84–99, checkAtRestPure 103–113 and checkAltitudeSetters 133–134 under meffAtRestOnly, landingLadder 233–235,239–241 and liftNoBeam 296,326. Delete contactVersioned:177–206,496,506. Carry the current default mass and orbit plus canonical W direct/file replay into meffAtRestOnly:154–175. Require successful Result arms, zero refusals, equal digest, 1 kg and orbit1000. Delete oldS and old-game refusal checks. Keep sound/touch refusal and images success in actEvidenceAndContact.

### S5a · G · Retire historical comments and document the fixed mechanics

**Documentation before the type edit** [P4, P15–17, P27, P31, P34]. No production branch or test deletion. Delete the switch histories in types.ail:50–76,85–121, including the actions.hopSpeeds prose at 70. Keep the 22 declarations through this gate. In life.ail:68,624,767 describe quiet test crews and succession. In CONTRACT.md:119–120,179–180,202–210,216–221,519,541 remove the build group, project and events. Preserve the 300 K rule and reserved None field. At 186–187,192,199–200,309,367 document current pricing, speed choices and profile fallback. Replace actions.hopSpeeds with plain speed wording. At 391–406 and 486 reconcile general scan, signs, gas-only outer nulls, pausing and ageing. Point the D-209 check reference at 432 to sweepOnlyGeneral. Reword 597,653,658,698,726,740,786 to describe the current voyage, finds and keys without switches. Keep the Setup table for H. Verify the documented pause against the running kernel.

### S5b · H · Shrink Setup atomically and close the contract and guards

**One type edit** [P4–5, P11, P16, P22, P27–32]. At types.ail:137–160 remove 145–149 and 151–156. Delete matching entries in defaultSetup:163–186 at 171–175,177–182 and holeSetupOf:201–224 at 209–213,215–220. Keep canonSetup:199. At record.ail:51–73 delete differingFields entries 59–63,65–70. Trim recordsCanonicalOnly at loop_test.ail:733–767,2825 by deleting only 748–752,754–759. Keep 753, all life/endAge and remaining rejection cases, five canonical successes and quiet unrecorded replay. Preserve runFor diagnostics and the seven-key header.

**Eleven fields** [P5, P16–17, P27, P31–32]. Finish types.ail:28–136 with one line per retained field in order, setupId, universe, earthClockYears, endAge, maxCandidates, testDilemmaAt, life, destRank, opening, difficulty, stars. Mark life true for canonical setups and false only as an unrecorded quiet-crew test/measurement hook. In CONTRACT.md:63–83 delete rows 76–77,79–80, retain 75 and 78, add stars and clarify catalogue supply. Keep the recording and bump policy. Add changelogs/unreleased/2026-12-20-loop-one-rule-set-m2.md covering LL-21 M2 and unchanged games. Finish OR-11 and wire its read-only structural checks into mk/loop.mk:182,205 alongside the bump guard. Keep the M1-specific pin comparison sprint-only.

## AC-7 hit ledger

P4 is the full search and P30 the per-file count. Every prose location in the last column goes with the named run. Remove obsolete comments and test titles or describe the current behavior without dotted switch names. Reword the two function references at screens.ail:961 and CONTRACT.md:192. Keep the hopSpeeds function and the synthetic voyageView helper [P24]. Rename the two independent boolean parameters in B. Remove the four contact parameters in F and the society selectors in E. All remaining code hits follow the branch, test and type instructions above. Leave the seven unrelated Make lines intact.

| File | Count | All matching base lines | Prose or labels to remove or reword |
|---|---:|---|---|
| mk/loop-chart.mk | 7 | 107, 109, 110, 113, 115, 116, 117 | Keep all seven. AC finding above. |
| CONTRACT.md | 14 | 179, 186, 192, 200, 202, 406, 486, 597, 653, 658, 698, 726, 740, 786 | G all |
| actions.ail | 18 | 252, 262, 541, 543, 827, 855, 858, 860, 881, 1110, 1112, 1115, 1128, 1168, 1207, 1215, 1269, 1281 | E 252,1207 · A 541 · C 827,855 |
| counsel.ail | 1 | 54 | E 54 |
| counsel_test.ail | 3 | 185, 188, 212 | E 185 |
| heed.ail | 2 | 9, 31 | E 9 |
| hunt_test.ail | 1 | 126 | — |
| knowledge.ail | 4 | 87, 387, 445, 517 | E 87 · C 387,517 · D 445 |
| landing.ail | 5 | 38, 136, 146, 163, 383 | F 38 |
| landing_test.ail | 3 | 179, 186, 187 | — |
| life.ail | 1 | 163 | D 163 |
| loop_test.ail | 29 | 748, 749, 750, 751, 752, 754, 755, 756, 757, 758, 759, 1135, 1137, 1269, 1277, 1295, 1842, 1943, 1960, 1981, 2014, 2062, 2064, 2065, 2068, 2093, 2167, 2713, 2734 | A 1135 · B 1269,1295,2713 |
| record.ail | 11 | 59, 60, 61, 62, 63, 65, 66, 67, 68, 69, 70 | — |
| screens.ail | 7 | 961, 1230, 1281, 1306, 1438, 1467, 1584 | C 961 · B 1230,1281,1306,1438,1467,1584 |
| screens_test.ail | 4 | 698, 735, 760, 782 | B 698,735,760,782 |
| society.ail | 5 | 14, 41, 47, 392, 393 | E 14,41,392 |
| society_test.ail | 5 | 4, 290, 298, 299, 662 | E 4,290,662 |
| state.ail | 2 | 93, 151 | B 93,151 |
| step.ail | 17 | 99, 193, 204, 225, 227, 230, 263, 1080, 1083, 1111, 1272, 1454, 1475, 1491, 1534, 1593, 1625 | C 193,227 · D 1083,1111 · B 1272 · E 1454 |
| truth.ail | 1 | 742 | — |
| tui.ail | 1 | 242 | B 242 |
| types.ail | 44 | 70, 145, 146, 147, 148, 149, 151, 152, 153, 154, 155, 156, 171, 172, 173, 174, 175, 177, 178, 179, 180, 181, 182, 209, 210, 211, 212, 213, 215, 216, 217, 218, 219, 220, 266, 272, 548, 568, 579, 599, 602, 670, 1000, 1001 | G 70 · B 266,272,548,568,579,1000 · E 599,602,670,1001 |
| view.ail | 10 | 168, 257, 308, 312, 330, 379, 383, 440, 639, 654 | B 312,330,639 · E 383,654 |
| sim/tools/loop_minds.ail | 4 | 142, 144, 271, 272 | — |
| sim/tools/loop_sweep_learn.ail | 1 | 49 | — |

## Mutation evidence

Apply each mutation separately to the green candidate, require the named failing assertion, restore the saved unmutated file by hand, rerun the same assertion green. Record edit, command, status and both outputs. A compiler failure, timeout, sandbox denial or unrelated red earns no credit. For focused VM runs add a temporary exported pure entry m2Drill taking integer 0 and returning a string with the exact check name followed by ok or FAIL. Invoke the owning predicate only, retain its seed and require successful execution and exact stdout. Remove the entry before final gates. Use this command with the owning test file specified below. Source drills use X, Y, Zs, I or Z directly. For I pass the scratch path after the mode. Do not edit the tracked pin.

```bash
gate195 env -u AI_LIVE ailang run --quiet --strict-bytecode --package-dir sim --entry m2Drill --args-json 0 sim/loop/loop_test.ail
```

| Run | Check | Mutation | Failure required |
|---|---|---|---|
| A | OR-14 | Restore the radiator helpers and dispatch from P6/P8 without the flag guard so a funded Sol game offers u. Run the VM predicate even if the source check already fails. | noBuildProject fails on Docked. The source guard names buildActions. Also plant a lone unused buildActions to exercise the guard separately. |
| A | OR-12 | In a scratch copy of types.ail change the last pin digit from 5 to 4, then separately change 0.2.0 to 0.2.1. Compare each with base using the same checker and explicit scratch path. | fingerprintStable rejects each changed line. Restore each copy and match both numbered lines. |
| B | chartFinds | Return no chart action for Docked at 1185 while keeping Planned intact. | chartFinds fails the initial @ placement. Separately return None at view:257 and require voyageView to fail. |
| B | beaconAimedAtSol | Pass false at step:263 while retaining the direct scan test. | The planted two-stare extension fails on the missing signal. |
| C | shortLegsPhysics | Return bp for the 604 AU trip before the beta test. Separately restrict lens offers to [designSpeed()]. | shortLegsPhysics fails the 30-day mass assertion. hopSpeeds fails the three-key list. |
| C | sweepNulls | Return [] at step:225, then independently pass false at 230. | sweepNulls loses its learned sweep row or disagrees with the faded likelihood. |
| D | OR-13 | Restore step:1083–1105 with sweptNow and the lensSweep import, route Some(pr) to sweepStepD196 even on canon, and run both checks. | sweepOnlyGeneral fails the G2 pause and stop option. The source guard finds the old path. Also suppress only pauseSweep at 1213 to test the predicate independently. |
| D | captainCards | Force false for ageing in newLifeWith at step:99. | captainCards rejects a live crew without ageing. |
| E | watchRest | Make watchActions always empty, then separately drop coverage at view:379. | watchRest loses H1 success or the coverage witness. |
| E | counselHeed | Return None for live G1 at heed:31. | counselHeed fails on missing advice/event. Separately force zero trust movement at heed:61 and require the independent +2 check to fail. |
| E | society | Restore effectiveSigma and its integer selector from society:392–395 on the old scalar route. | The society source check fails on effectiveSigma even though a dead helper cannot affect a replay. |
| F | meffAtRestOnly | Return the removed disabled error for a docked mass change at landing:137. Separately reject legal images at step:1625. | meffAtRestOnly fails dockedOk. actEvidenceAndContact fails images success. |
| G | pause | Against the newly documented rule, return a plain council without the stop option at step:1220–22. | sweepOnlyGeneral fails lastIsStop on current G2. |
| H | OR-11 | Reinsert beacons: bool and both true literals in types, restore the step:263 reader and its false alternative. Run the source check on the compiling tree. Repeat with the control pattern deliberately misspelled in a scratch checker. | noLegacyBranches identifies the reader and fields, then separately fails on a missing positive control. |
| H | recordsCanonicalOnly | Drop the life difference at record:58 so recording accepts the quiet hook. Separately force the false beacon argument at step:263 without any old field. | recordsCanonicalOnly fails the quiet rejection. beaconAimedAtSol catches the old receiver behavior even with a clean grep. |

E uses hunt_test.ail and counsel_test.ail. F uses landing_test.ail. Other behavioral drills use loop_test.ail. Repeat the relevant source checks at closure. If the planned witness survives a mutation, strengthen it against the rule and repeat both legs before moving on.

## Host acceptance and AC-14

Only the controller runs the following four targets. Run the TUI golden and fresh Sol game after every slice [P3, P21, P23]. Run views on the base and at milestone end, with tmux available. Run both chart gates at milestone end, keeping the parity comparison in the controller's D-218 host/nightly lane [P3, P21, P23, P27]. Recheck the pin and full files on each committed slice.

```bash
gate195 make loop-tui-golden
gate195 bash -eo pipefail -c 'd=$(mktemp -d /tmp/i195-sol.XXXXXX); f=tests/fixtures/loop; env -u AI_LIVE ailang run --quiet --bytecode --max-recursion-depth 1000000 --package-dir sim --caps IO,FS,Clock --entry play --args-json "{\"seed\":7,\"mode\":\"plain\",\"date\":\"golden\",\"pace\":0,\"cols\":100,\"rows\":30,\"out\":\"$d\",\"profile\":\"default\",\"setup\":\"sol\",\"universe\":\"select\",\"build\":\"golden\",\"voices\":\"\",\"ceiling\":2.0,\"pictures\":\"\",\"graphics\":\"off\",\"media\":\"\",\"mediaDir\":\"\",\"stars\":\"embedded\"}" sim/tools/loop_play.ail < "$f/tui_script.txt" > "$d/out" 2> "$d/err"; cmp "$d/golden-7.md" "$f/tui_golden.md"; cmp "$d/golden-7.ndjson" "$f/tui_golden.ndjson"'
gate195 make loop-views-test
perl -e 'alarm shift; exec @ARGV' 3600 make loop-real-chart
perl -e 'alarm shift; exec @ARGV' 3600 make loop-chart-parity
```

At the final committed tip also repeat I X Y Zs Z raw N G W C R M L J H K T S and the archive gate below. Require real comparison success and independent evaluation before landing. For AC-14 quote the exact scoped shortstat and real elapsed seconds before and after in the PR body. Use the controller's timed base measurement at 3de0522d and the identical timed command below at final HEAD. Keep the 479 s planning input separate from the measured pair.

```bash
gate195 make loop-archive-leak
gate195 git diff --shortstat 3de0522d..HEAD -- sim mk tools
gate195 /usr/bin/time make play-quick
```

## Plan-time verification

Measured at 3de0522d before plan edits. The companion JSON's `plan_time_verification` contains the exact zsh command for every row, including search controls. Line references within each slice use those rows. Gate assignments, expected results and budgets are prospective.

| Row | Observed output or source reading |
|---|---|
| P1 | 3de0522d13fce948a3d23bdc0d7c2d29e0b5cbc3, merge #564. Clean mission/stapledon-iter195-ll21m2 tracking origin/play/loop-lab at 3de0522d. Iter195 root, AILANG v1.0.0 32083c8. Design skill tracked, no tracked sprint-planner. |
| P2 | 13 dry runs rc 0. loop-views-test exists but rc 2, cat could not read orphan/pics/local.ndjson and make reported Error 1. |
| P3 | mk/loop-views.mk:29–51 recursive MAKE at 32/38, cat at 33, native smoke at 50. mk/loop.mk:199–215 quick checks sim/loop/*.ail and loop_play, runs loopVm and counselVm. Hunt uses huntVm. TUI mk:126–129 compares draw, screens, session. 139–141 plays Sol and compares md and NDJSON. |
| P4 | 200 matching lines in 25 files. Exact locations and dispositions in the slice inventory and AC-7 ledger in the plan. |
| P5 | 200 hits, 10 testDilemmaAt, opening at actions:300. GameState 45. Both Setup literals give false for hotRadiators, 2 survey, 1 counsel/contact, 0 society, true for the six remaining switches. record:51–85 differingFields controls runFor, life 58 and destRank 64. |
| P6 | actions:509–545 project, step:887–898 spend and events, screens:721 countdown, tui:313/334. state:140 and types:461 hotRadiatorsAt, step:100 None, view:72/604 carries it. Separate tech:807 buildActions, tech_test:211/214 uses u.brine_membranes and rejects bare u. |
| P7 | actions:858–881 speed guards, 986 and 1115. step:99,204,225,230,1080 and 1194. hunt_test:317–379 compares forecast variants. chart_test:2121/2127 uses lensSweepWith true and false. truth:854–858 and loop_sweep_real:58 still use gas-only API. |
| P8 | Build hooks in actions:36,502–546,1185, step:41,46,884–901,1262,1444, screens:349,354,357,364,634,721,873,2002,2025,2076 and types:380,441–442. loop_sweep_learn:48–60 sets rules and prints G1/G2 × 2,1,0. |
| P9 | Landing signatures 136,146,163,383 and forwarding 147. Actions 1269/1281, step 1475/1491/1534/1593/1625. Landing test version arguments 84–99,103–113,133–134,233–235,239–241,296,326. Counsel, hunt and society version helpers and registrations as in E/F. |
| P10 | loop_test:1942–1973 old G1/G2, 1979–2002 old profile, 2012–2052 old speed, 2061–2077 three rules, 2091–2138 general vs old plus pause/resume/stop, 2145–2170 ageing. G1 costs 3.763±.002 y and 920.8±.5 kg in assertions. |
| P11 | loop_test:737–767 eleven OR-17 overrides plus retained hooks. 1275–1295 on/off voyage, 1842–1865 receiver on/off, 2713–2755 @ and replay. holeSetup:2214 life false. loopVm:2821, registrations 2825–26,2849–56,2928. |
| P12 | hunt_test:123–133 H1 direct and replay, 516 verdict. counsel_test:183–215 compares G1 and off, 331–332/348–349. landing_test:177–206 includes current W replay, 496/506. society_test:662/690 versioning alongside SD tests. |
| P13 | heed:26–31,55–68 rates 40 and 2, applyBind and clamp. step:200–225 evidence, 1105 end of old body, 1190–1222 general credits and pause, 1435–1457 heed after apply. actions:733–776,960–993,1142 speed consumers,1185–86 chart. knowledge:515–525 learns with flag. |
| P14 | truth:742,761–763 local beacons argument. loop_test:1136–1179 and 2878–79 old project checks. screens_test:292/740/989 speed, voyage, Plans. mk/loop-landing.mk:8 runs landingVm and test blocks. mk/loop-society.mk:6 runs societyVm and cohortsVm. |
| P15 | actions:958,960,965,986 surveyReasonsIn false wrapper and conditional speed line, 884 beta cutoff. step:177,1098 sweptNow. life:161,682 ageing argument. counsel:693, advice:73, tui:304 crew guards. screens_test:290–322 and 735–758 include pre-rule cases. |
| P16 | types:21/24 literal definitions, Setup 137, default 163, canon 199 → holeSetupOf 201. CONTRACT:63–80 table, 119 BUILD, 202–219 project, 309/367 profiles, 391 gases, 519/541 kinds, 863 pin. Views ndjson, keys, voices and M1 changelog tracked. step:901 boundary and 1077–1084 dispatch. |
| P17 | Old prose and labels in actions:624,756,827,848,855–56,912, screens:785,914,972,1232,1282, life:68,624,767 and tests. actions:261–267 nearest three and 849–852 speed list, 1110–1129 scan and continuation. step:1172–1183 starts sweep. types:26–31,129–137 historical block. |
| P18 | surveyReasons only defined as false wrapper, hopSpeedsOf in actions. step:1236 thousandsWords shared at 1086/1178. mk/loop.mk:5 strict runner prefix and 110–115 canon comparisons. landing_test:115–151 phase, altitude and ceiling checks. state:74,107 Phase and GameState. |
| P19 | 193 narrowed hits. 10 testDilemmaAt and positive .setup.opening. Seven target strings in mk/loop-chart.mk. Six Phase variants, two called decision. Fingerprint line 24. Seven cmp successes and views directory diff rc 0. |
| P20 | rc 0, loop-firewall PASS, 63 controls caught. |
| P21 | tools/loop_rules_bump.sh:53,77–87 committed source and CI fetch. mk/loop.mk:21 strict flags, TUI runner :27. step:155 residual hole- greeting, 230 relearn. knowledge:519–534 excludes kept and makers from fair census. hunt_test:77–89 duplicate direct watch. M1 changelog names five ids. |
| P22 | loop_test:77–104 fixtures and settlement, 1052–1127 bask checks, 1448–54 status states, 1736–46 W decision, 2821–29 VM, 3251–56 survey. step:177 sweptNow delegates to sweptWith, 1238–1268 dispatch. actions:1183 legal, 1214 watchActions. |
| P23 | beaconAimedAtSol and recordsCanonicalOnly present, no lifeOffReplays or beaconsOffReplays. Project constants under bask:50–51. mk/loop-tui.mk:100–109 VM demos. mk/loop-chart.mk:21/26/42 chart targets. view:439–440 hunt guard. step:155 hole-. |
| P24 | Outside field-pattern lines, local beacons at truth:761–763 and loop_test:1843–44, landing guards and forwarder, society:394 selector. hopSpeeds and voyageView functions. counsel_test:17 imports heedLife, :39 atHole. step:109–111 meff, altitude, contact. |
| P25 | knowledge:618 excludes sweep: from worldsLearned. life:255 applyBind. view:428–450 coverage and hunt. society:181/314 scalarAt and societySupportAt. actions:1183–91 six phase arms. hunt_test:77–96 H1. step:1534–38,1592–96,1624–28 keep physical restrictions. |
| P26 | learn at loop_chart_probe:295 and loop_minds:143/145 via knowledge:379/515. knowledge:488–505 sweep: likelihood uses fading. landing_test:242,300–323,465–474 land/lift/signal flows. screens:973–975 and 1283–85 inspect View. types:164/202 scenario ids. |
| P27 | Four positive test/control lines and no old replay names. loop_test:1129 project begins, 2848–56 VM entries. types:143,169,207 hook. mk/loop-chart.mk:48–92 all four catalogue games, replay checks. |
| P28 | Plan inputs tracked. loop_test:770–786 final View/events/refusals, two seed-7 games, first 16 hex. society:392–395 selector chooses society at ≥1, scalar otherwise. counsel_test:324/331/348. step:180–184 cumulative evidence. |
| P29 | Five Setup beacon sites. bask:23–27,47–55 and 95–101 project constants and temperature integration. landing_test:154/177/213/288/351/390/430. society_test:292–305 asserts defaults 0 and Now 1. hunt_test:511/516. |
| P30 | Counts by file in AC-7 ledger. Outside scope sim/evidence:564 prose. screens_test:300,303–304,742,746–755 mixed assertions. step:35/41 imports. landing_test:102 checkAtRestPure. society_test:12/15 imports. Dry-run adopt.txt contains printed commands. |
| P31 | types:31–128 comment starts, including life 48. step:246–268 signal and look. actions:475 powerText and 511–524 project helpers. screens_test:1050 includes both affected checks. landing_test:154–175 docked success and refusal reasons. record:38–40 test-dilemma. |
| P32 | 22 Setup, 45 GameState assertion rc 0. 104 loopVm plus 15 counselVm. No .setup.societyRules, seven .setup.contactRules. step:1468,1474,1490,1523,1592,1624. Design last commit 615ea746. mk/loop.mk:182,205,245. |
| P33 | Pin comparison rc 0 with line 24 a529491958e80445. Seven base target lines match rc 0. society_test:160/655/678 SD-5 and VM. screens:715–723 separates hot countdown and gain. actions:483 still uses kelvinText. |
| P34 | actions:423 a = 30 days. step:872–879/1261 stare invokes lookAround. truth:595–596 beacon builders. loop_test:1838–1865 planted source. CONTRACT:432 sweepGeneral and 798 run record. step:187–198 signs and wider sweeps. |
